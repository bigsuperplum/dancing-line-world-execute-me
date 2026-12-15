extends Node3D

const CLEARANCE: float = 0.7
const THICKNESS: float = 0.12
const SEMANTIC_CACHE_PATH: String = "res://Levels/WorldExecuteMe/SemanticRouteCache.gd"

var routePoints: PackedVector3Array = []
var corridorRectangles: Array[Rect2] = []
var corridorHalfWidths: PackedFloat64Array = []
var obstacleBodies: Array[StaticBody3D] = []
var obstaclePolygons: Array[PackedVector2Array] = []
var exclusions: Array[Dictionary] = []
var semanticGroups: Array[Dictionary] = []

func setRoute(points: PackedVector3Array, halfWidths: PackedFloat64Array = PackedFloat64Array()) -> void:
	routePoints = points
	corridorRectangles.clear()
	corridorHalfWidths = halfWidths.duplicate()
	if corridorHalfWidths.is_empty():
		corridorHalfWidths.resize(points.size() - 1)
		corridorHalfWidths.fill(CLEARANCE)
	for index: int in range(points.size() - 1):
		var a: Vector2 = Vector2(points[index].x, points[index].z)
		var b: Vector2 = Vector2(points[index + 1].x, points[index + 1].z)
		corridorRectangles.append(Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), Vector2(absf(b.x - a.x), absf(b.y - a.y))))

func polygonBounds(polygon: PackedVector2Array) -> Rect2:
	var result: Rect2 = Rect2(polygon[0], Vector2.ZERO)
	for vertex: Vector2 in polygon:
		result = result.expand(vertex)
	return result

func polygonArea(polygon: PackedVector2Array) -> float:
	var area: float = 0.0
	var origin: Vector2 = polygon[0]
	for index: int in range(polygon.size()):
		area += (polygon[index] - origin).cross(polygon[(index + 1) % polygon.size()] - origin)
	return area * 0.5

func triangulate(polygon: PackedVector2Array) -> PackedInt32Array:
	var local: PackedVector2Array = []
	for point: Vector2 in polygon:
		local.append(point - polygon[0])
	return Geometry2D.triangulate_polygon(local)

func clipHalfPlane(polygon: PackedVector2Array, origin: Vector2, normal: Vector2) -> PackedVector2Array:
	var result: PackedVector2Array = []
	if polygon.size() < 3:
		return result
	var previous: Vector2 = polygon[-1]
	var previousDistance: float = (previous - origin).dot(normal)
	for point: Vector2 in polygon:
		var distance: float = (point - origin).dot(normal)
		if (distance >= 0.0) != (previousDistance >= 0.0):
			result.append(previous.lerp(point, previousDistance / (previousDistance - distance)))
		if distance >= 0.0:
			result.append(point)
		previous = point
		previousDistance = distance
	return result

func subtractConvex(polygon: PackedVector2Array, cutout: PackedVector2Array) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	if not polygonBounds(polygon).intersects(polygonBounds(cutout)):
		result.append(polygon)
		return result
	var remaining: PackedVector2Array = polygon
	var orientation: float = 1.0 if polygonArea(cutout) >= 0.0 else -1.0
	for index: int in range(cutout.size()):
		if remaining.size() < 3:
			break
		var origin: Vector2 = cutout[index]
		var edge: Vector2 = cutout[(index + 1) % cutout.size()] - origin
		if edge.length_squared() < 0.0000000001:
			continue
		var normal: Vector2 = Vector2(-edge.y, edge.x) * orientation
		var outside: PackedVector2Array = clipHalfPlane(remaining, origin, -normal)
		if outside.size() >= 3 and absf(polygonArea(outside)) > 0.00001:
			result.append(outside)
		remaining = clipHalfPlane(remaining, origin, normal)
	return result

func rectanglePolygon(rectangle: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rectangle.position, Vector2(rectangle.end.x, rectangle.position.y), rectangle.end, Vector2(rectangle.position.x, rectangle.end.y)])

func clipObstaclePolygon(polygon: PackedVector2Array, clearance: float = -1.0) -> Array[PackedVector2Array]:
	var pieces: Array[PackedVector2Array] = []
	if polygon.size() < 3:
		return pieces
	var indices: PackedInt32Array = triangulate(polygon)
	for index: int in range(0, indices.size(), 3):
		pieces.append(PackedVector2Array([polygon[indices[index]], polygon[indices[index + 1]], polygon[indices[index + 2]]]))
	var bounds: Rect2 = polygonBounds(polygon)
	for segment: int in range(corridorRectangles.size()):
		var rectangle: Rect2 = corridorRectangles[segment]
		var expanded: Rect2 = rectangle.grow(corridorHalfWidths[segment] if clearance < 0.0 else clearance)
		if not bounds.intersects(expanded):
			continue
		var next: Array[PackedVector2Array] = []
		var cutout: PackedVector2Array = rectanglePolygon(expanded)
		for piece: PackedVector2Array in pieces:
			next.append_array(subtractConvex(piece, cutout))
		pieces = next
		if pieces.is_empty():
			break
	return pieces

func intersectConvex(polygon: PackedVector2Array, cutout: PackedVector2Array) -> PackedVector2Array:
	var result: PackedVector2Array = polygon
	var orientation: float = 1.0 if polygonArea(cutout) >= 0.0 else -1.0
	for index: int in range(cutout.size()):
		if result.size() < 3:
			return PackedVector2Array()
		var edge: Vector2 = cutout[(index + 1) % cutout.size()] - cutout[index]
		if edge.length_squared() > 0.0000000001:
			result = clipHalfPlane(result, cutout[index], Vector2(-edge.y, edge.x) * orientation)
	return result

func surfacePoint(point: Vector2, face: PackedVector3Array, height: float) -> Vector3:
	var normal: Vector3 = (face[1] - face[0]).cross(face[2] - face[0])
	var y: float = face[0].y - (normal.x * (point.x - face[0].x) + normal.z * (point.y - face[0].z)) / normal.y
	return Vector3(point.x, y + height, point.y)

func addTriangle(builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, center: Vector3, color: Color) -> void:
	var normal: Vector3 = (b - a).cross(c - a)
	if normal.length_squared() < 0.0000000001:
		return
	normal = -normal.normalized()
	for vertex: Vector3 in [a, b, c]:
		builder.set_normal(normal)
		builder.set_color(color)
		builder.add_vertex(vertex - center)

func addPrism(builder: SurfaceTool, polygon: PackedVector2Array, face: PackedVector3Array, center: Vector3, color: Color, height: float = THICKNESS) -> void:
	var indices: PackedInt32Array = triangulate(polygon)
	for index: int in range(0, indices.size(), 3):
		var a: Vector3 = surfacePoint(polygon[indices[index]], face, height)
		var b: Vector3 = surfacePoint(polygon[indices[index + 1]], face, height)
		var c: Vector3 = surfacePoint(polygon[indices[index + 2]], face, height)
		if (b - a).cross(c - a).y > 0.0:
			addTriangle(builder, a, c, b, center, color)
		else:
			addTriangle(builder, a, b, c, center, color)
	for index: int in range(polygon.size()):
		var a: Vector3 = surfacePoint(polygon[index], face, 0.0)
		var b: Vector3 = surfacePoint(polygon[(index + 1) % polygon.size()], face, 0.0)
		var c: Vector3 = a + Vector3.UP * height
		var d: Vector3 = b + Vector3.UP * height
		addTriangle(builder, a, b, c, center, color.darkened(0.35))
		addTriangle(builder, b, d, c, center, color.darkened(0.35))

func buildWorld(level: Node3D) -> void:
	var started: int = Time.get_ticks_usec()
	var semanticCache: Script = load(SEMANTIC_CACHE_PATH) as Script
	if "--rebuild-semantic-cache" not in OS.get_cmdline_user_args() and semanticCache != null and semanticCache.tryLoad(self, level):
		set_meta("build_seconds", float(Time.get_ticks_usec() - started) / 1000000.0)
		print("SEMANTIC_ROUTE_CACHE_LOADED groups=%d parts=%d seconds=%.3f" % [semanticGroups.size(), obstacleBodies.size(), get_meta("build_seconds")])
		return
	set_meta("semantic_cache_hit", false)
	for footprint: PackedVector2Array in level.worldArt.get("floorFootprints"):
		if footprint.size() >= 3:
			exclusions.append({"polygon": footprint, "bounds": polygonBounds(footprint)})
	var provider: RefCounted = load("res://Levels/WorldExecuteMe/SemanticCorridorPatterns.gd").new()
	var definitions: Array[Dictionary] = provider.build(level)
	var groups: Dictionary = {}
	for definition: Dictionary in definitions:
		var id: String = str(definition["id"])
		if not groups.has(id):
			var group: Dictionary = definition.duplicate()
			group["polygons"] = []
			group["bounds"] = polygonBounds(definition["polygon"])
			groups[id] = group
		groups[id]["polygons"].append(definition["polygon"])
		groups[id]["bounds"] = groups[id]["bounds"].merge(polygonBounds(definition["polygon"]))
	for id: String in groups:
		buildSemanticGroup(level, groups[id])
	updateWorld(0.0, level.player.position)
	set_meta("build_seconds", float(Time.get_ticks_usec() - started) / 1000000.0)
	print("SEMANTIC_ROUTE_BUILT groups=%d parts=%d seconds=%.3f" % [semanticGroups.size(), obstacleBodies.size(), get_meta("build_seconds")])

func revealSlice(group: Dictionary, polygon: PackedVector2Array, ordinal: int) -> int:
	var point: Vector2 = Vector2.ZERO
	for vertex: Vector2 in polygon:
		point += vertex
	point /= polygon.size()
	var bounds: Rect2 = group["bounds"]
	var local: Vector2 = (point - bounds.position) / bounds.size.max(Vector2(0.001, 0.001))
	var progress: float = (local.x + local.y) * 0.5
	match str(group["revealMode"]):
		"arc":
			progress = fposmod((point - bounds.get_center()).angle() / TAU + 0.25, 1.0)
		"split":
			progress = absf(local.x - 0.5) * 2.0
		"digital":
			progress = float((ordinal * 37) % 8) / 8.0
	return clampi(int(progress * 8.0), 0, 7)

func buildSemanticGroup(level: Node3D, group: Dictionary) -> void:
	var center: Vector3 = level.routePosition(float(group["time"]))
	var theme: Dictionary = level.artDirectionAt(float(group["time"]))
	var connection: bool = str(group["kind"]).ends_with("-connection")
	var height: float = 0.045 if connection else THICKNESS
	var color: Color = (theme["floor"] as Color).lerp(theme["obstacle"], 0.32) if connection else group["color"]
	if not connection and str(group["kind"]) not in ["countdown", "semantic-word"]:
		color = (theme["floor"] as Color).lerp(theme["ink"], 0.26)
	group["revealDuration"] = float(theme["obstacleRevealDuration"])
	group["revealLead"] = float(theme["obstacleRevealLead"])
	var builders: Array[SurfaceTool] = []
	var counts: PackedInt32Array = []
	for index: int in range(8):
		var builder: SurfaceTool = SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		builders.append(builder)
		counts.append(0)
	var pieces: Array[PackedVector2Array] = []
	for polygon: PackedVector2Array in group["polygons"]:
		pieces.append_array(clipObstaclePolygon(polygon))
	var clippedPieces: Array[Dictionary] = []
	for piece: PackedVector2Array in pieces:
		var bounds: Rect2 = polygonBounds(piece)
		var remaining: Array[PackedVector2Array] = [piece]
		for exclusion: Dictionary in exclusions:
			if not bounds.intersects(exclusion["bounds"]):
				continue
			var next: Array[PackedVector2Array] = []
			for fragment: PackedVector2Array in remaining:
				next.append_array(subtractConvex(fragment, exclusion["polygon"]))
			remaining = next
		for fragment: PackedVector2Array in remaining:
			clippedPieces.append({"polygon": fragment, "bounds": polygonBounds(fragment)})
	var ordinal: int = 0
	for chunk: Dictionary in level.floorSurfaceChunks:
		for face: PackedVector3Array in chunk["faces"]:
			var outline: PackedVector2Array = PackedVector2Array([Vector2(face[0].x, face[0].z), Vector2(face[1].x, face[1].z), Vector2(face[2].x, face[2].z)])
			var bounds: Rect2 = polygonBounds(outline)
			if not bounds.intersects(group["bounds"]):
				continue
			for fragment: Dictionary in clippedPieces:
				if not bounds.intersects(fragment["bounds"]):
					continue
				var polygon: PackedVector2Array = intersectConvex(fragment["polygon"], outline)
				if polygon.size() < 3 or absf(polygonArea(polygon)) < 0.00001:
					continue
				var slice: int = revealSlice(group, polygon, ordinal)
				addPrism(builders[slice], polygon, face, center, color, height)
				counts[slice] += 1
				ordinal += 1
				obstaclePolygons.append(polygon)
	var parts: Array[StaticBody3D] = []
	for slice: int in range(8):
		if counts[slice] == 0:
			continue
		var mesh: ArrayMesh = builders[slice].commit()
		var body: StaticBody3D = StaticBody3D.new()
		body.name = "Semantic_%s_%d" % [str(group["id"]), slice]
		body.position = center
		body.collision_layer = 4
		body.collision_mask = 0
		body.set_meta("polygonCount", counts[slice])
		body.set_meta("revealSlice", slice)
		body.set_meta("semanticKind", group["kind"])
		var view: MeshInstance3D = MeshInstance3D.new()
		view.mesh = mesh
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		view.material_override = material
		body.add_child(view)
		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.shape = mesh.create_trimesh_shape()
		body.add_child(collider)
		add_child(body)
		parts.append(body)
		obstacleBodies.append(body)
	group["parts"] = parts
	semanticGroups.append(group)

func updateWorld(time: float, playerPosition: Vector3) -> void:
	for group: Dictionary in semanticGroups:
		var end: float = float(group["time"]) - float(group["revealLead"])
		var progress: float = smoothstep(end - float(group["revealDuration"]), end, time)
		for body: StaticBody3D in group["parts"]:
			var shown: bool = progress >= float(int(body.get_meta("revealSlice")) + 1) / 8.0 and body.position.distance_squared_to(playerPosition) < 23000.0
			if body.visible != shown:
				body.visible = shown
				body.collision_layer = 4 if shown else 0
