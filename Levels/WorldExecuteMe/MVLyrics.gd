class_name WorldExecuteLyrics
extends Node3D

const LYRIC_PATH: String = "res://Levels/WorldExecuteMe/lyric_cues.json"
const GLYPH_PATH: String = "res://Levels/WorldExecuteMe/lyric_glyphs.json"
const HALF_DEPTH: float = 0.0175
const LAYOUT_CACHE: Script = preload("res://Levels/WorldExecuteMe/LyricLayoutCache.gd")

var route: PackedVector3Array = []
var routeTimes: PackedFloat64Array = []
var songDuration: float = 212.362
var cueNodes: Array[Node3D] = []
var wordBodies: Array[AnimatableBody3D] = []
var minimumClearance: float = INF
var cueData: Array[Dictionary] = []
var glyphData: Dictionary = {}
var kerning: Dictionary = {}
var floorFootprints: Array[PackedVector2Array] = []
var reservedFootprints: Array[PackedVector2Array] = []
var unsupportedWords: Array[int] = []
var overlapExceptions: Array[int] = []
var maximumFloorError: float = 0.0
var meshCache: Dictionary = {}
var floorCache: Dictionary = {}
var segmentClearances: PackedFloat64Array = []
var segmentCorridors: Array[Rect2] = []
var minimumRouteMargin: float = INF
var layoutRecords: Dictionary = {}

func buildWorld(routePoints: PackedVector3Array, turnTimes: PackedFloat64Array, duration: float) -> void:
	var started: int = Time.get_ticks_usec()
	route = routePoints.duplicate()
	routeTimes = PackedFloat64Array([0.0])
	routeTimes.append_array(turnTimes)
	routeTimes.append(duration)
	songDuration = duration
	var table: Node3D = get_parent().get("routeTable") as Node3D
	var halfWidths: PackedFloat64Array = table.get("corridorHalfWidths")
	for index: int in range(route.size() - 1):
		segmentClearances.append(halfWidths[index] + 0.78)
		var from: Vector2 = Vector2(route[index].x, route[index].z)
		var to: Vector2 = Vector2(route[index + 1].x, route[index + 1].z)
		segmentCorridors.append(Rect2(Vector2(minf(from.x, to.x), minf(from.y, to.y)), Vector2(absf(to.x - from.x), absf(to.y - from.y))).grow(segmentClearances[index]))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LYRIC_PATH))
	cueData.assign(data["cues"])
	var fontData: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GLYPH_PATH))
	glyphData = fontData["glyphs"]
	kerning = fontData["kerning"]
	var art: Node3D = get_parent().get("worldArt") as Node3D
	if is_instance_valid(art):
		reservedFootprints.assign(art.get("floorFootprints"))
	if "--rebuild-lyric-layout" not in OS.get_cmdline_user_args():
		layoutRecords = LAYOUT_CACHE.tryLoad(self)
	for cue: Dictionary in cueData:
		if float(cue["start_seconds"]) >= duration:
			continue
		buildWord(cue)
	updateWorld(0.0, route[0], 0.0)
	set_meta("lyric_build_seconds", float(Time.get_ticks_usec() - started) / 1000000.0)

func pointAt(time: float) -> Vector3:
	var index: int = 0
	while index < routeTimes.size() - 2 and routeTimes[index + 1] < time:
		index += 1
	index = mini(index, route.size() - 2)
	var progress: float = clampf((time - routeTimes[index]) / maxf(0.0001, routeTimes[index + 1] - routeTimes[index]), 0.0, 1.0)
	return route[index].lerp(route[index + 1], progress)

func makeMaterial(color: Color) -> StandardMaterial3D:
	var surface: StandardMaterial3D = StandardMaterial3D.new()
	surface.albedo_color = color
	surface.roughness = 0.75
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.emission_enabled = true
	surface.emission = color
	surface.emission_energy_multiplier = 0.14
	return surface

func addTriangle(builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	builder.set_normal((c - a).cross(b - a).normalized())
	builder.add_vertex(a)
	builder.add_vertex(b)
	builder.add_vertex(c)

func textMesh(text: String, height: float, maximumWidth: float) -> ArrayMesh:
	var key: String = text + ":%.3f:%.3f" % [height, maximumWidth]
	if meshCache.has(key):
		return meshCache[key]
	var positions: PackedFloat64Array = []
	var cursor: float = 0.0
	var minimum: Vector2 = Vector2(INF, INF)
	var maximum: Vector2 = Vector2(-INF, -INF)
	for index: int in range(text.length()):
		var glyph: Dictionary = glyphData[text.substr(index, 1)]
		var bounds: Array = glyph["bounds"]
		positions.append(cursor)
		minimum = minimum.min(Vector2(cursor + float(bounds[0]), float(bounds[1])))
		maximum = maximum.max(Vector2(cursor + float(bounds[2]), float(bounds[3])))
		cursor += float(glyph["advance"]) + float(kerning.get(text.substr(index, 2), 0.0))
	var factor: float = minf(height / (maximum.y - minimum.y), maximumWidth / (maximum.x - minimum.x))
	var offset: Vector2 = Vector2(-(minimum.x + maximum.x) * 0.5, -minimum.y)
	var builder: SurfaceTool = SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in range(text.length()):
		var glyph: Dictionary = glyphData[text.substr(index, 1)]
		var triangles: Array = glyph["triangles"]
		for triangle: int in range(0, triangles.size(), 6):
			var a: Vector3 = Vector3((float(triangles[triangle]) + positions[index] + offset.x) * factor, (float(triangles[triangle + 1]) + offset.y) * factor, HALF_DEPTH)
			var b: Vector3 = Vector3((float(triangles[triangle + 2]) + positions[index] + offset.x) * factor, (float(triangles[triangle + 3]) + offset.y) * factor, HALF_DEPTH)
			var c: Vector3 = Vector3((float(triangles[triangle + 4]) + positions[index] + offset.x) * factor, (float(triangles[triangle + 5]) + offset.y) * factor, HALF_DEPTH)
			addTriangle(builder, a, b, c)
			a.z = -HALF_DEPTH
			b.z = -HALF_DEPTH
			c.z = -HALF_DEPTH
			addTriangle(builder, c, b, a)
		for contour: Array in glyph["contours"]:
			for edge: int in range(0, contour.size() - 2, 2):
				var a: Vector3 = Vector3((float(contour[edge]) + positions[index] + offset.x) * factor, (float(contour[edge + 1]) + offset.y) * factor, HALF_DEPTH)
				var b: Vector3 = Vector3((float(contour[edge + 2]) + positions[index] + offset.x) * factor, (float(contour[edge + 3]) + offset.y) * factor, HALF_DEPTH)
				var c: Vector3 = Vector3(b.x, b.y, -HALF_DEPTH)
				var d: Vector3 = Vector3(a.x, a.y, -HALF_DEPTH)
				addTriangle(builder, a, b, c)
				addTriangle(builder, a, c, d)
	var result: ArrayMesh = builder.commit()
	meshCache[key] = result
	return result

func addGlyph(parent: Node3D, text: String, at: Vector3, height: float, width: float, color: Color, overhead: bool = false) -> AnimatableBody3D:
	var body: AnimatableBody3D = AnimatableBody3D.new()
	body.name = "Glyph_" + text.validate_node_name()
	body.position = at
	body.collision_layer = 4
	body.collision_mask = 0
	body.sync_to_physics = false
	body.set_meta("lyricObstacle", true)
	body.set_meta("overhead", overhead)
	body.set_meta("ink", color)
	parent.add_child(body)
	var view: MeshInstance3D = MeshInstance3D.new()
	view.name = "TextMesh"
	view.mesh = textMesh(text, height, width)
	view.material_override = makeMaterial(color)
	body.add_child(view)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.name = "GlyphCollision"
	collider.shape = view.mesh.create_trimesh_shape()
	body.add_child(collider)
	wordBodies.append(body)
	return body

func routeFrame(time: float, side: float, normal: Vector3) -> Basis:
	var index: int = 0
	while index < routeTimes.size() - 2 and routeTimes[index + 1] < time:
		index += 1
	var forward: Vector3 = route[index + 1] - route[index]
	forward.y = 0.0
	forward = forward.normalized()
	var longAxis: Vector3 = -side * (forward - normal * forward.dot(normal)).normalized()
	return Basis(longAxis, normal, longAxis.cross(normal).normalized())

func queryFloor(position: Vector3) -> Dictionary:
	if not get_parent().has_method("floorSurfaceAt"):
		return {}
	var key: Vector2 = Vector2(position.x, position.z)
	if not floorCache.has(key):
		floorCache[key] = get_parent().call("floorSurfaceAt", position)
	return floorCache[key]

func footprint(view: MeshInstance3D) -> PackedVector2Array:
	var bounds: AABB = view.mesh.get_aabb()
	var corners: PackedVector2Array = []
	for x: float in [bounds.position.x, bounds.end.x]:
		for y: float in [bounds.position.y, bounds.end.y]:
			for z: float in [bounds.position.z, bounds.end.z]:
				var world: Vector3 = view.global_transform * Vector3(x, y, z)
				corners.append(Vector2(world.x, world.z))
	return Geometry2D.convex_hull(corners)

func applyPlanarPose(body: Node3D, cue: Dictionary, progress: float, amplitude: float) -> bool:
	var eased: float = smoothstep(0.0, 1.0, progress)
	var remaining: float = 1.0 - eased
	var side: float = float(cue["side"])
	var scaleX: float = 1.0
	var scaleY: float = 1.0
	var angle: float = 0.0
	var slide: Vector2 = Vector2.ZERO
	var shown: bool = true
	match str(cue["style"]):
		"terminal-scan":
			scaleX = lerpf(0.035, 1.0, eased)
		"parameter-slide":
			slide.x = side * remaining * 0.65 * amplitude
		"geometry-turn":
			angle = side * remaining * PI * 0.5 * amplitude
			scaleX = lerpf(0.52, 1.0, eased)
			scaleY = scaleX
		"wave-stretch":
			scaleY = lerpf(0.45, 1.0, eased)
			slide.y = sin(progress * TAU) * remaining * 0.18 * amplitude
		"unite-slide":
			scaleX = lerpf(0.7, 1.0, eased)
			slide.x = -side * remaining * 0.60 * amplitude
		"organic-stamp":
			scaleX = lerpf(0.75, 1.0, eased) + sin(eased * PI) * remaining * 0.06
			scaleY = scaleX
		"isolation-flicker":
			shown = progress >= 0.18 and not (progress >= 0.32 and progress < 0.42) and not (progress >= 0.57 and progress < 0.64)
		"fragment-jitter":
			slide.x = sin(progress * PI * 6.0) * remaining * 0.22 * amplitude
			slide.y = sin(progress * PI * 4.0) * remaining * 0.10 * amplitude
		"execution-cut":
			shown = progress >= 0.64
		"heart-pulse":
			scaleX = lerpf(0.72, 1.0, eased) + sin(progress * TAU) * sin(progress * PI) * 0.08
			scaleY = scaleX
	body.basis = Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.BACK, angle) * Basis.from_scale(Vector3(scaleX, scaleY, 1.0))
	body.position = Vector3(slide.x, 0.0, -slide.y)
	return shown

func animationFootprint(view: MeshInstance3D, cue: Dictionary, amplitude: float) -> PackedVector2Array:
	var body: Node3D = view.get_parent() as Node3D
	var original: Transform3D = body.transform
	var points: PackedVector2Array = []
	for sample: int in range(33):
		applyPlanarPose(body, cue, float(sample) / 32.0, amplitude)
		points.append_array(footprint(view))
	body.transform = original
	var hull: PackedVector2Array = Geometry2D.convex_hull(points)
	var padded: PackedVector2Array = []
	for point: Vector2 in hull:
		for offset: Vector2 in [Vector2(-0.012, -0.012), Vector2(-0.012, 0.012), Vector2(0.012, -0.012), Vector2(0.012, 0.012)]:
			padded.append(point + offset)
	return Geometry2D.convex_hull(padded)

func pointSegmentDistance(point: Vector2, from: Vector2, to: Vector2) -> float:
	var delta: Vector2 = to - from
	var progress: float = clampf((point - from).dot(delta) / maxf(delta.length_squared(), 0.0000001), 0.0, 1.0)
	return point.distance_to(from + delta * progress)

func segmentDistance(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> float:
	var ab: Vector2 = b - a
	var cd: Vector2 = d - c
	var denominator: float = ab.cross(cd)
	if absf(denominator) > 0.000001:
		var first: float = (c - a).cross(cd) / denominator
		var second: float = (c - a).cross(ab) / denominator
		if first >= 0.0 and first <= 1.0 and second >= 0.0 and second <= 1.0:
			return 0.0
	return minf(minf(pointSegmentDistance(a, c, d), pointSegmentDistance(b, c, d)), minf(pointSegmentDistance(c, a, b), pointSegmentDistance(d, a, b)))

func polygonClearance(hull: PackedVector2Array) -> float:
	var distance: float = INF
	var minimum: Vector2 = hull[0]
	var maximum: Vector2 = hull[0]
	for point: Vector2 in hull:
		minimum = minimum.min(point)
		maximum = maximum.max(point)
	for index: int in range(route.size() - 1):
		var from: Vector2 = Vector2(route[index].x, route[index].z)
		var to: Vector2 = Vector2(route[index + 1].x, route[index + 1].z)
		var dx: float = maxf(0.0, maxf(minimum.x - maxf(from.x, to.x), minf(from.x, to.x) - maximum.x))
		var dz: float = maxf(0.0, maxf(minimum.y - maxf(from.y, to.y), minf(from.y, to.y) - maximum.y))
		if dx * dx + dz * dz >= distance * distance:
			continue
		if Geometry2D.is_point_in_polygon(from, hull) or Geometry2D.is_point_in_polygon(to, hull):
			return 0.0
		for edge: int in range(hull.size() - 1):
			distance = minf(distance, segmentDistance(from, to, hull[edge], hull[edge + 1]))
	return distance

func meshClearance(view: MeshInstance3D) -> float:
	return polygonClearance(footprint(view))

func polygonRouteMargin(hull: PackedVector2Array) -> float:
	var margin: float = INF
	var minimum: Vector2 = hull[0]
	var maximum: Vector2 = hull[0]
	for point: Vector2 in hull:
		minimum = minimum.min(point)
		maximum = maximum.max(point)
	for corridor: Rect2 in segmentCorridors:
		var dx: float = maxf(0.0, maxf(minimum.x - corridor.end.x, corridor.position.x - maximum.x))
		var dz: float = maxf(0.0, maxf(minimum.y - corridor.end.y, corridor.position.y - maximum.y))
		if sqrt(dx * dx + dz * dz) >= margin:
			continue
		if Geometry2D.is_point_in_polygon(corridor.position, hull):
			return -0.001
		var corners: PackedVector2Array = PackedVector2Array([corridor.position, Vector2(corridor.end.x, corridor.position.y), corridor.end, Vector2(corridor.position.x, corridor.end.y)])
		for edge: int in range(hull.size() - 1):
			if corridor.has_point(hull[edge]):
				return -0.001
			for side: int in range(4):
				margin = minf(margin, segmentDistance(corners[side], corners[(side + 1) % 4], hull[edge], hull[edge + 1]))
				if margin <= 0.000001:
					return -0.001
	return margin

func floorError(hull: PackedVector2Array, anchor: Vector3, normal: Vector3) -> float:
	var samples: PackedVector2Array = hull.duplicate()
	var center: Vector2 = Vector2.ZERO
	for index: int in range(hull.size() - 1):
		samples.append((hull[index] + hull[index + 1]) * 0.5)
		center += hull[index]
	samples.append(center / float(hull.size() - 1))
	var error: float = 0.0
	for point: Vector2 in samples:
		var height: float = anchor.y - (normal.x * (point.x - anchor.x) + normal.z * (point.y - anchor.z)) / normal.y
		var surface: Dictionary = queryFloor(Vector3(point.x, height, point.y))
		if surface.is_empty():
			return INF
		error = maxf(error, absf((surface["position"] as Vector3).y - height))
	return error

func overlapsPrevious(hull: PackedVector2Array) -> bool:
	for other: PackedVector2Array in floorFootprints:
		if Geometry2D.intersect_polygons(hull, other).size() > 0:
			return true
	return false

func overlapsArtwork(hull: PackedVector2Array) -> bool:
	for other: PackedVector2Array in reservedFootprints:
		if Geometry2D.intersect_polygons(hull, other).size() > 0:
			return true
		for edge: int in range(hull.size() - 1):
			for otherEdge: int in range(other.size() - 1):
				if segmentDistance(hull[edge], hull[edge + 1], other[otherEdge], other[otherEdge + 1]) < 0.08:
					return true
	return false

func placeWord(group: Node3D, body: AnimatableBody3D, cue: Dictionary, avoidOverlap: bool) -> bool:
	var view: MeshInstance3D = body.get_node("TextMesh") as MeshInstance3D
	var baseTime: float = (float(cue["start_seconds"]) + minf(float(cue["end_seconds"]), float(cue["start_seconds"]) + 0.65)) * 0.5
	var preferred: float = float(cue["side"])
	for shift: float in [0.0, -0.2, 0.2, -0.45, 0.45, -0.8, 0.8, -1.2, 1.2, -1.8, 1.8]:
		var time: float = clampf(baseTime + shift, 0.0, songDuration)
		var point: Vector3 = pointAt(time)
		var routeBasis: Basis = routeFrame(time, -1.0, Vector3.UP)
		var right: Vector3 = routeBasis.z
		for side: float in [preferred, -preferred]:
			for step: int in range(27):
				var offset: float = float(get_parent().call("corridorClearanceAt", time)) + 0.35 + float(step) * 0.28
				var sample: Vector3 = point + right * side * offset
				var surface: Dictionary = queryFloor(sample)
				if surface.is_empty():
					continue
				var normal: Vector3 = surface["normal"]
				var anchor: Vector3 = surface["position"]
				var standing: Basis = routeFrame(time, side, normal)
				group.global_transform = Transform3D(standing, anchor + normal * (HALF_DEPTH + 0.004))
				applyPlanarPose(body, cue, 1.0, 1.0)
				var hull: PackedVector2Array = footprint(view)
				var clearance: float = polygonClearance(hull)
				if polygonRouteMargin(hull) < 0.0:
					continue
				var supportError: float = floorError(hull, anchor, normal)
				if supportError > 0.025:
					continue
				var animatedHull: PackedVector2Array = []
				var animationMargin: float = -INF
				var amplitude: float = 1.0
				var accepted: bool = false
				for motion: float in [1.0, 0.55, 0.2]:
					animatedHull = animationFootprint(view, cue, motion)
					animationMargin = polygonRouteMargin(animatedHull)
					if animationMargin < 0.0 or overlapsArtwork(animatedHull) or (avoidOverlap and overlapsPrevious(animatedHull)):
						continue
					var animatedError: float = floorError(animatedHull, anchor, normal)
					if animatedError > 0.025:
						continue
					supportError = maxf(supportError, animatedError)
					amplitude = motion
					accepted = true
					break
				if not accepted:
					continue
				group.global_position += Vector3.UP * supportError
				group.set_meta("floorFootprint", animatedHull)
				group.set_meta("settledFootprint", hull)
				group.set_meta("floorSurface", surface)
				group.set_meta("floorError", supportError)
				group.set_meta("paperBasis", standing)
				group.set_meta("motionAmplitude", amplitude)
				group.set_meta("routeMargin", animationMargin)
				group.set_meta("target", group.global_position)
				group.set_meta("layoutTime", time)
				group.set_meta("layoutSide", side)
				group.set_meta("supported", true)
				body.set_meta("routeClearance", clearance)
				minimumClearance = minf(minimumClearance, clearance)
				minimumRouteMargin = minf(minimumRouteMargin, animationMargin)
				maximumFloorError = maxf(maximumFloorError, supportError)
				floorFootprints.append(animatedHull)
				return true
	return false

func buildWord(cue: Dictionary) -> void:
	var group: Node3D = Node3D.new()
	group.name = "Lyric_" + str(cue["word_id"])
	group.set_meta("cue", cue)
	group.set_meta("lyric", true)
	add_child(group)
	cueNodes.append(group)
	var start: float = float(cue["start_seconds"])
	var theme: Dictionary = get_parent().call("artDirectionAt", start)
	var ink: Color = theme["ink"]
	var body: AnimatableBody3D = addGlyph(group, str(cue["text"]), Vector3.ZERO, 1.05, 5.2, ink)
	var view: MeshInstance3D = body.get_node("TextMesh") as MeshInstance3D
	var placed: bool = LAYOUT_CACHE.restoreWord(self, group, body, cue, layoutRecords)
	if not placed:
		for size: float in [1.0, 0.84, 0.68, 0.54]:
			view.mesh = textMesh(str(cue["text"]), 1.05 * size, 5.2 * size)
			group.set_meta("fontScale", size)
			placed = placeWord(group, body, cue, true)
			if placed:
				break
	if not placed:
		placed = placeWord(group, body, cue, false)
		if placed:
			overlapExceptions.append(int(cue["word_id"]))
	if not placed:
		unsupportedWords.append(int(cue["word_id"]))
		group.set_meta("supported", false)
		group.set_meta("target", pointAt(start))
		push_error("LYRIC_NO_PLATFORM word=" + str(cue["word_id"]))
	var collider: CollisionShape3D = body.get_node("GlyphCollision") as CollisionShape3D
	collider.shape = view.mesh.create_trimesh_shape()
	group.set_meta("bodies", [body])

func updateWorld(time: float, playerPosition: Vector3, _delta: float) -> void:
	var theme: Dictionary = get_parent().call("artDirectionAt", time)
	for group: Node3D in cueNodes:
		var cue: Dictionary = group.get_meta("cue")
		var start: float = float(cue["start_seconds"])
		var progress: float = clampf((time - (start - 0.75)) / (float(cue["settle_seconds"]) - (start - 0.75)), 0.0, 1.0)
		var supported: bool = bool(group.get_meta("supported"))
		var target: Vector3 = group.get_meta("target")
		var active: bool = supported and time >= start - 0.75 and target.distance_squared_to(playerPosition) < 110.0 * 110.0
		var bodies: Array = group.get_meta("bodies")
		for body: AnimatableBody3D in bodies:
			var shown: bool = applyPlanarPose(body, cue, progress, float(group.get_meta("motionAmplitude", 1.0)))
			group.visible = active and shown
			body.collision_layer = 4 if active and shown else 0
			var view: MeshInstance3D = body.get_node("TextMesh") as MeshInstance3D
			var surface: StandardMaterial3D = view.material_override as StandardMaterial3D
			surface.albedo_color = theme["ink"]
			surface.emission = surface.albedo_color
			surface.emission_energy_multiplier = 0.06 + (1.0 - smoothstep(start, start + 1.0, time)) * 0.12
		group.set_meta("settled", progress >= 1.0)
