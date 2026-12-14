extends RefCounted

const SCHEMA: int = 1
const CACHE_PATH: String = "res://Levels/WorldExecuteMe/generated/lyric_layout.res"
const MANIFEST_PATH: String = "res://Levels/WorldExecuteMe/generated/lyric_layout_inputs.json"
const SOURCE_PATHS: Array[String] = ["res://Levels/WorldExecuteMe/MVLyrics.gd", "res://Levels/WorldExecuteMe/LyricLayoutCache.gd", "res://Levels/WorldExecuteMe/WorldExecuteMe.gd", "res://Levels/WorldExecuteMe/WorldArt.gd"]
const DATA_PATHS: Array[String] = ["res://Levels/WorldExecuteMe/chart.json", "res://Levels/WorldExecuteMe/art_direction.json", "res://Levels/WorldExecuteMe/lyric_cues.json", "res://Levels/WorldExecuteMe/lyric_glyphs.json", "res://Levels/WorldExecuteMe/song_cues.json"]

static func inputState(lyrics: Node3D, manifest: Dictionary = {}) -> Dictionary:
	var sources: Dictionary = {}
	var data: Dictionary = {}
	var valid: bool = true
	for path: String in SOURCE_PATHS:
		var digest: String = FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
		sources[path] = digest if not digest.is_empty() else str((manifest.get("sources", {}) as Dictionary).get(path, ""))
		valid = valid and not str(sources[path]).is_empty()
	for path: String in DATA_PATHS:
		data[path] = FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
		valid = valid and not str(data[path]).is_empty()
	var level: Node3D = lyrics.get_parent()
	var state: Dictionary = {"schema": SCHEMA, "sources": sources, "data": data, "route": lyrics.get("route"), "routeTimes": lyrics.get("routeTimes"), "segmentCorridors": lyrics.get("segmentCorridors"), "floorChunks": level.get("floorSurfaceChunks"), "artFootprints": lyrics.get("reservedFootprints")}
	var context: HashingContext = HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(var_to_bytes(state))
	return {"hash": context.finish().hex_encode(), "sources": sources, "data": data, "valid": valid}

static func tryLoad(lyrics: Node3D, path: String = CACHE_PATH, manifestPath: String = MANIFEST_PATH) -> Dictionary:
	lyrics.set_meta("lyric_layout_cache_hit", false)
	if not FileAccess.file_exists(path) or not FileAccess.file_exists(manifestPath):
		return {}
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(manifestPath))
	var inputs: Dictionary = inputState(lyrics, manifest)
	var cache: Resource = ResourceLoader.load(path, "Resource", ResourceLoader.CACHE_MODE_IGNORE)
	if cache == null or int(cache.get_meta("schema", -1)) != SCHEMA or not inputs["valid"] or str(cache.get_meta("inputHash", "")) != str(inputs["hash"]):
		return {}
	var rows: Dictionary = cache.get_meta("rows", {})
	var expected: int = 0
	for cue: Dictionary in lyrics.get("cueData"):
		if float(cue["start_seconds"]) < float(lyrics.get("songDuration")):
			expected += 1
			if not rows.has(str(cue["word_id"])):
				return {}
	if rows.size() != expected:
		return {}
	lyrics.set_meta("lyric_layout_cache_hit", true)
	return rows

static func restoreWord(lyrics: Node3D, group: Node3D, body: AnimatableBody3D, cue: Dictionary, rows: Dictionary) -> bool:
	var id: String = str(cue["word_id"])
	if not rows.has(id):
		return false
	var row: Dictionary = rows[id]
	var view: MeshInstance3D = body.get_node("TextMesh") as MeshInstance3D
	var fontScale: float = float(row["fontScale"])
	view.mesh = lyrics.call("textMesh", str(cue["text"]), 1.05 * fontScale, 5.2 * fontScale)
	group.global_transform = row["transform"]
	for key: String in row["metadata"]:
		group.set_meta(key, row["metadata"][key])
	body.set_meta("routeClearance", row["routeClearance"])
	lyrics.set("minimumClearance", minf(float(lyrics.get("minimumClearance")), float(row["routeClearance"])))
	lyrics.set("minimumRouteMargin", minf(float(lyrics.get("minimumRouteMargin")), float(group.get_meta("routeMargin"))))
	lyrics.set("maximumFloorError", maxf(float(lyrics.get("maximumFloorError")), float(group.get_meta("floorError"))))
	lyrics.floorFootprints.append(group.get_meta("floorFootprint"))
	if bool(row["overlapException"]):
		lyrics.overlapExceptions.append(int(cue["word_id"]))
	return true

static func save(lyrics: Node3D, path: String = CACHE_PATH, manifestPath: String = MANIFEST_PATH) -> Dictionary:
	if (path.begins_with("res://") or manifestPath.begins_with("res://")) and (OS.has_feature("web") or OS.has_feature("standalone")):
		return {"ok": false, "error": "readonly_res"}
	if not (lyrics.get("unsupportedWords") as Array).is_empty():
		return {"ok": false, "error": "unsupported_words"}
	var inputs: Dictionary = inputState(lyrics)
	if not inputs["valid"]:
		return {"ok": false, "error": "missing_input_hash"}
	var rows: Dictionary = {}
	for group: Node3D in lyrics.get("cueNodes"):
		var cue: Dictionary = group.get_meta("cue")
		var bodies: Array = group.get_meta("bodies")
		var body: AnimatableBody3D = bodies[0]
		var metadata: Dictionary = {}
		for key: StringName in group.get_meta_list():
			if key != &"bodies":
				metadata[str(key)] = group.get_meta(key)
		rows[str(cue["word_id"])] = {"transform": group.global_transform, "metadata": metadata, "fontScale": group.get_meta("fontScale"), "routeClearance": body.get_meta("routeClearance"), "overlapException": int(cue["word_id"]) in lyrics.get("overlapExceptions")}
	var cache: Resource = Resource.new()
	cache.set_meta("schema", SCHEMA)
	cache.set_meta("inputHash", inputs["hash"])
	cache.set_meta("rows", rows)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var result: Error = ResourceSaver.save(cache, path, ResourceSaver.FLAG_COMPRESS)
	if result != OK:
		return {"ok": false, "error": "resource_save", "code": result}
	var output: FileAccess = FileAccess.open(manifestPath, FileAccess.WRITE)
	if output == null:
		return {"ok": false, "error": "manifest_save"}
	output.store_string(JSON.stringify({"schema": SCHEMA, "sources": inputs["sources"], "data": inputs["data"], "inputHash": inputs["hash"]}, "\t"))
	output.close()
	return {"ok": true, "words": rows.size(), "path": path, "input_hash": inputs["hash"]}
