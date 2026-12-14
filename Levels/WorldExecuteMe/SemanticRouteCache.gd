extends RefCounted
class_name SemanticRouteCache

const SCHEMA: int = 1
const CACHE_PATH: String = "res://Levels/WorldExecuteMe/generated/semantic_route_cache.scn"
const MANIFEST_PATH: String = "res://Levels/WorldExecuteMe/generated/semantic_route_inputs.json"
const SOURCE_PATHS: Array[String] = ["res://Levels/WorldExecuteMe/RouteTable.gd", "res://Levels/WorldExecuteMe/SemanticCorridorPatterns.gd", "res://Levels/WorldExecuteMe/WorldExecuteMe.gd", "res://Levels/WorldExecuteMe/WorldArt.gd", "res://Levels/WorldExecuteMe/SemanticRouteCache.gd"]
const DATA_PATHS: Array[String] = ["res://Levels/WorldExecuteMe/chart.json", "res://Levels/WorldExecuteMe/art_direction.json", "res://Levels/WorldExecuteMe/lyric_cues.json", "res://Levels/WorldExecuteMe/song_cues.json"]

static func resolveSourceHashes(actual: Dictionary, manifest: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var stored: Dictionary = manifest.get("sources", {})
	for path: String in SOURCE_PATHS:
		var digest: String = str(actual.get(path, ""))
		result[path] = digest if not digest.is_empty() else str(stored.get(path, ""))
	return result

static func actualSourceHashes() -> Dictionary:
	var result: Dictionary = {}
	for path: String in SOURCE_PATHS:
		result[path] = FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
	return result

static func readManifest(path: String = MANIFEST_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return value if value is Dictionary else {}

static func inputState(table: Node3D, level: Node3D, manifest: Dictionary = {}) -> Dictionary:
	var sources: Dictionary = resolveSourceHashes(actualSourceHashes(), manifest)
	var data: Dictionary = {}
	var valid: bool = true
	for path: String in SOURCE_PATHS:
		valid = valid and not str(sources[path]).is_empty()
	for path: String in DATA_PATHS:
		data[path] = FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
		valid = valid and not str(data[path]).is_empty()
	var footprints: Array = [level.worldArt.get("floorFootprints")]
	var state: Dictionary = {"schema": SCHEMA, "sources": sources, "data": data, "route": table.routePoints, "halfWidths": table.corridorHalfWidths, "floorChunks": level.floorSurfaceChunks, "footprints": footprints}
	var context: HashingContext = HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(var_to_bytes(state))
	return {"hash": context.finish().hex_encode(), "sources": sources, "data": data, "valid": valid}

static func setOwners(node: Node, owner: Node) -> void:
	for child: Node in node.get_children():
		child.owner = owner
		setOwners(child, owner)

static func meshAndCollisionMatch(body: StaticBody3D) -> bool:
	var view: MeshInstance3D
	var collision: CollisionShape3D
	for child: Node in body.get_children():
		if child is MeshInstance3D:
			view = child as MeshInstance3D
		elif child is CollisionShape3D:
			collision = child as CollisionShape3D
	return view != null and view.mesh != null and collision != null and collision.shape is ConcavePolygonShape3D and view.transform.is_equal_approx(collision.transform) and view.mesh.get_faces() == (collision.shape as ConcavePolygonShape3D).get_faces()

static func save(table: Node3D, level: Node3D, path: String = CACHE_PATH, manifestPath: String = MANIFEST_PATH) -> Dictionary:
	if (path.begins_with("res://") or manifestPath.begins_with("res://")) and (OS.has_feature("web") or OS.has_feature("standalone")):
		return {"ok": false, "error": "readonly_res"}
	var inputs: Dictionary = inputState(table, level)
	if not inputs["valid"]:
		return {"ok": false, "error": "missing_input_hash"}
	var cache: Node3D = Node3D.new()
	cache.name = "SemanticRouteCache"
	var paths: Dictionary = {}
	for body: StaticBody3D in table.obstacleBodies:
		if not meshAndCollisionMatch(body):
			cache.free()
			return {"ok": false, "error": "mesh_collision_mismatch"}
		var copy: StaticBody3D = body.duplicate() as StaticBody3D
		copy.hide()
		copy.collision_layer = 0
		cache.add_child(copy)
		copy.owner = cache
		setOwners(copy, cache)
		paths[body.get_instance_id()] = NodePath(str(copy.name))
	var groups: Array[Dictionary] = []
	for group: Dictionary in table.semanticGroups:
		var data: Dictionary = group.duplicate(true)
		var partPaths: Array[NodePath] = []
		for part: StaticBody3D in group["parts"]:
			if not paths.has(part.get_instance_id()):
				cache.free()
				return {"ok": false, "error": "missing_group_part"}
			partPaths.append(paths[part.get_instance_id()])
		data["parts"] = partPaths
		groups.append(data)
	cache.set_meta("semantic_cache", {"schema": SCHEMA, "inputHash": inputs["hash"], "groups": groups, "obstaclePolygons": table.obstaclePolygons, "exclusions": table.exclusions})
	var packed: PackedScene = PackedScene.new()
	var result: Error = packed.pack(cache)
	if result == OK:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		result = ResourceSaver.save(packed, path, ResourceSaver.FLAG_COMPRESS)
	cache.free()
	if result != OK:
		return {"ok": false, "error": "resource_save", "code": result}
	var manifest: Dictionary = {"schema": SCHEMA, "sources": inputs["sources"], "data": inputs["data"], "inputHash": inputs["hash"]}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(manifestPath.get_base_dir()))
	var output: FileAccess = FileAccess.open(manifestPath, FileAccess.WRITE)
	if not output:
		return {"ok": false, "error": "manifest_save"}
	output.store_string(JSON.stringify(manifest, "\t"))
	output.close()
	return {"ok": true, "path": path, "manifest": manifestPath, "input_hash": inputs["hash"], "groups": groups.size(), "parts": table.obstacleBodies.size(), "polygons": table.obstaclePolygons.size()}

static func tryLoad(table: Node3D, level: Node3D, path: String = CACHE_PATH, manifestPath: String = MANIFEST_PATH) -> bool:
	var started: int = Time.get_ticks_usec()
	if not FileAccess.file_exists(path):
		table.set_meta("semantic_cache_seconds", {"file_found": false, "total": float(Time.get_ticks_usec() - started) / 1000000.0})
		return false
	var packed: PackedScene = ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if not packed:
		return false
	var loaded: int = Time.get_ticks_usec()
	var cache: Node3D = packed.instantiate() as Node3D
	var instantiated: int = Time.get_ticks_usec()
	var metadata: Dictionary = cache.get_meta("semantic_cache", {})
	var inputs: Dictionary = inputState(table, level, readManifest(manifestPath))
	var hashed: int = Time.get_ticks_usec()
	var timings: Dictionary = {"file_found": true, "resource_load": float(loaded - started) / 1000000.0, "instantiate": float(instantiated - loaded) / 1000000.0, "input_hash": float(hashed - instantiated) / 1000000.0}
	if int(metadata.get("schema", -1)) != SCHEMA or not inputs["valid"] or str(metadata.get("inputHash", "")) != str(inputs["hash"]):
		cache.free()
		timings["valid"] = false
		timings["total"] = float(Time.get_ticks_usec() - started) / 1000000.0
		table.set_meta("semantic_cache_seconds", timings)
		return false
	var groups: Array[Dictionary] = []
	var bodies: Array[StaticBody3D] = []
	for stored: Dictionary in metadata.get("groups", []):
		var group: Dictionary = stored.duplicate(true)
		var parts: Array[StaticBody3D] = []
		for partPath: NodePath in stored["parts"]:
			var body: StaticBody3D = cache.get_node_or_null(partPath) as StaticBody3D
			if not body or not meshAndCollisionMatch(body) or not body.has_meta("semanticKind") or not body.has_meta("revealSlice"):
				cache.free()
				return false
			body.hide()
			body.collision_layer = 0
			parts.append(body)
			bodies.append(body)
		group["parts"] = parts
		groups.append(group)
	if groups.is_empty() or bodies.size() != cache.get_child_count():
		cache.free()
		return false
	var polygons: Array[PackedVector2Array] = []
	polygons.assign(metadata.get("obstaclePolygons", []))
	var exclusions: Array[Dictionary] = []
	exclusions.assign(metadata.get("exclusions", []))
	var verified: int = Time.get_ticks_usec()
	table.add_child(cache)
	table.semanticGroups = groups
	table.obstacleBodies = bodies
	table.obstaclePolygons = polygons
	table.exclusions = exclusions
	table.set_meta("semantic_cache_hit", true)
	table.updateWorld(float(level.get("songTime")), level.player.global_position)
	timings["valid"] = true
	timings["restore_metadata_and_verify_same_faces"] = float(verified - hashed) / 1000000.0
	timings["add_to_physics_and_apply_phase"] = float(Time.get_ticks_usec() - verified) / 1000000.0
	timings["total"] = float(Time.get_ticks_usec() - started) / 1000000.0
	table.set_meta("semantic_cache_seconds", timings)
	return true
