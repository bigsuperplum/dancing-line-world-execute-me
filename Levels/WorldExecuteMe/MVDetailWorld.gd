class_name WorldExecuteMVDetails
extends Node3D

const FALLBACK_FONT: Font = preload("res://Levels/WorldExecuteMe/fonts/MiSans-Subset.ttf")
const GLYPH_PATH: String = "res://Levels/WorldExecuteMe/mv_detail_glyphs.json"
const INK: Color = Color("f5f4f0")
const BLUE: Color = Color("48bddd")
const RED: Color = Color("e61e32")
const DARK: Color = Color("151b2a")
const SUPPORTED_KINDS: Array[String] = ["power", "protection", "objects", "database", "cube", "points", "circle", "sine", "memory", "current", "warning", "timeline", "loading", "fastforward", "shield", "eggplant", "tomato", "cupcat", "angel", "gender", "crown", "unlock", "vibrations", "isolation", "trash", "feeling", "error", "access", "arguments", "code", "announce", "stable", "cpu", "recovery", "trap", "spider", "search", "question", "heart", "exit", "shutdown"]

var groups: Array[Node3D] = []
var layoutFailures: Array[String] = []
var minimumClearance: float = INF
var primitiveCount: int = 0
var host: Node3D
var art: Node3D
var unitBox: BoxMesh
var materials: Dictionary = {}
var glyphs: Dictionary = {}
var kerning: Dictionary = {}
var textMeshes: Dictionary = {}

func build(level: Node3D, data: Dictionary) -> void:
	host = level
	art = level.get("worldArt") as Node3D
	unitBox = BoxMesh.new()
	unitBox.size = Vector3.ONE
	var fontData: Dictionary = WEMRuntimeCache.getDetailGlyphs()
	if fontData.is_empty():
		fontData = JSON.parse_string(FileAccess.get_file_as_string(GLYPH_PATH)) as Dictionary
	glyphs = fontData["glyphs"]
	kerning = fontData["kerning"]
	for raw: Variant in data.get("details", []):
		var cue: Dictionary = raw as Dictionary
		var kind: String = str(cue.get("kind", ""))
		if kind not in SUPPORTED_KINDS:
			layoutFailures.append(str(cue.get("id", kind)) + ": unknown kind")
			continue
		var finalCard: bool = str(cue.get("id", "")) == "mv-63-code"
		var group: Node3D = Node3D.new()
		group.name = "MVDetail_" + str(cue.get("id", kind))
		group.set_meta("cue", cue.duplicate(true))
		group.set_meta("kind", kind)
		group.set_meta("views", [])
		add_child(group)
		var time: float = (float(cue.get("start", 0.0)) + float(cue.get("end", 1.0))) * 0.5
		var theme: Dictionary = art.call("visualThemeAt", time) as Dictionary
		var ink: Color = Color(str(cue["ink"])) if cue.has("ink") else Color(theme.get("ink", INK))
		var accent: Color = Color(str(cue["accent"])) if cue.has("accent") else Color(theme.get("accent", BLUE))
		var cardColor: Color = Color(str(cue["paper"])) if cue.has("paper") else (DARK if ink.get_luminance() > 0.5 else Color("dce3df"))
		if finalCard:
			ink = INK
			accent = Color("e8c266")
		group.set_meta("ink", ink)
		group.set_meta("accent", accent)
		group.set_meta("cardColor", cardColor)
		if finalCard:
			buildFinalHeaderFrame(group, ink, accent)
		else:
			var paper: MeshInstance3D = box(group, Vector2(0.0, -0.2), Vector2(10.8, 10.5), cardColor, -0.025)
			paper.set_meta("baseMaterial", paper.material_override)
			paper.set_meta("inverseMaterial", material(ink))
			for side: float in [-1.0, 1.0]:
				line(group, Vector2(side * 5.05, -4.7), Vector2(side * 5.05, 4.2), 0.035, accent.darkened(0.35))
			line(group, Vector2(-5.05, 4.2), Vector2(5.05, 4.2), 0.035, accent.darkened(0.35))
		var graphicStart: int = int(group.get_meta("views").size())
		buildDetail(group, kind, ink, accent, cardColor)
		var detailViews: Array = group.get_meta("views")
		for index: int in range(graphicStart, detailViews.size()):
			var view: MeshInstance3D = detailViews[index]
			view.set_meta("graphicIndex", index - graphicStart)
			var color: Color = (view.material_override as StandardMaterial3D).albedo_color
			view.set_meta("baseMaterial", view.material_override)
			view.set_meta("inverseMaterial", material(cardColor if color.is_equal_approx(ink) else color))
		var caption: String = str(cue.get("caption", ""))
		if not caption.is_empty() and str(cue.get("animation", "")) != "type-title":
			var label: MeshInstance3D = text(group, caption, Vector2(0.0, -4.1), 8.8, 0.52, ink)
			label.set_meta("baseMaterial", label.material_override)
			label.set_meta("inverseMaterial", material(cardColor))
		var cardScale: float = 1.08 if finalCard else 1.2
		var anchorTime: float = lerpf(float(cue["start"]), float(cue["end"]), float(cue.get("anchorFraction", 0.5)))
		var placement: Dictionary = placeCard(anchorTime, float(cue.get("side", 1.0)), cardScale, finalCard)
		if placement.is_empty():
			layoutFailures.append(str(cue.get("id", kind)))
			group.queue_free()
			continue
		cardScale = float(placement["scale"])
		var boundsRadius: float = (5.0 if finalCard else 7.8) * cardScale
		group.position = placement["position"]
		var frame: Basis = placement["frame"]
		if finalCard:
			var finalForward: Vector3 = frame.z.normalized()
			var screenRight: Vector3 = finalForward.cross(Vector3.UP).normalized()
			group.basis = Basis(screenRight, Vector3.UP, -finalForward) * Basis.from_scale(Vector3.ONE * cardScale)
		else:
			group.basis = Basis(-frame.x, frame.z, Vector3.UP) * Basis.from_scale(Vector3(cardScale, cardScale, cardScale))
		group.set_meta("baseTransform", group.transform)
		group.set_meta("surfaceOrigin", group.position)
		group.set_meta("boundsRadius", boundsRadius)
		group.set_meta("routeClearance", placement["clearance"])
		group.set_meta("caption", caption)
		group.set_meta("finishSideCard", finalCard)
		minimumClearance = minf(minimumClearance, float(placement["clearance"]))
		groups.append(group)
	updateWorld(0.0, art.call("pointAt", 0.0), 0.0, 0.0)

func buildFinalHeaderFrame(group: Node3D, ink: Color, accent: Color) -> void:
	line(group, Vector2(-5.45, 1.18), Vector2(5.45, 1.18), 0.042, ink)
	line(group, Vector2(-5.45, -1.18), Vector2(5.45, -1.18), 0.036, accent)
	for side: float in [-1.0, 1.0]:
		line(group, Vector2(side * 5.45, -1.18), Vector2(side * 5.45, 1.18), 0.042, ink)
		line(group, Vector2(side * 5.75, 0.55), Vector2(side * 5.75, 1.38), 0.032, RED)
		line(group, Vector2(side * 5.15, 1.38), Vector2(side * 5.75, 1.38), 0.032, RED)
		line(group, Vector2(side * 5.75, -1.38), Vector2(side * 5.75, -0.55), 0.032, accent)
		line(group, Vector2(side * 5.15, -1.38), Vector2(side * 5.75, -1.38), 0.032, accent)

func placeCard(time: float, side: float, requestedScale: float, finalCard: bool = false) -> Dictionary:
	var route: PackedVector3Array = art.get("route")
	var margins: PackedFloat64Array = art.get("routeMargins")
	if finalCard:
		var duration: float = float(host.get("duration"))
		var velocities: PackedVector3Array = host.get("segmentVelocities")
		var finalForward: Vector3 = velocities[-1]
		finalForward.y = 0.0
		finalForward = finalForward.normalized()
		var endPoint: Vector3 = Vector3(art.call("pointAt", duration))
		var finishSurface: Dictionary = host.call("floorSurfaceAt", endPoint) as Dictionary
		var floorHeight: float = float(finishSurface["position"].y) if not finishSurface.is_empty() else endPoint.y - 0.5
		var finalFrame: Basis = Basis(Vector3.UP.cross(finalForward), Vector3.UP, finalForward)
		for forwardDistance: float in [11.2, 11.8, 12.4]:
			var candidate: Vector3 = endPoint + finalForward * forwardDistance
			var radius: float = 5.0 * requestedScale
			var clearance: float = INF
			var safe: bool = true
			for index: int in range(route.size() - 1):
				var from: Vector2 = Vector2(route[index].x, route[index].z)
				var to: Vector2 = Vector2(route[index + 1].x, route[index + 1].z)
				var gap: float = float(art.call("pointSegmentDistance", Vector2(candidate.x, candidate.z), from, to)) - radius
				var margin: float = margins[index] if index < margins.size() else 1.5
				clearance = minf(clearance, gap)
				if gap < margin + 0.2:
					safe = false
					break
			if safe:
				candidate.y = floorHeight + 15.25
				return {"position": candidate, "clearance": clearance, "scale": requestedScale, "frame": finalFrame}
	var point: Vector3 = art.call("pointAt", time)
	var frame: Basis = art.call("frameAt", time)
	var distances: Array[float] = [12.0, 14.0, 17.0, 21.0, 26.0, 32.0, 40.0, 50.0, 64.0, 80.0]
	var centerSurface: Dictionary = host.call("floorSurfaceAt", point) as Dictionary
	var centerHeight: float = float(centerSurface["position"].y) if not centerSurface.is_empty() else point.y - 0.5
	for factor: float in [1.0, 0.92, 0.85]:
		for distance: float in distances:
			for outward: float in [side, -side]:
				var scale: float = requestedScale * factor
				var radius: float = 7.8 * scale
				var candidate: Vector3 = point + frame.x * outward * distance
				var safe: bool = true
				var clearance: float = INF
				for index: int in range(route.size() - 1):
					var from: Vector2 = Vector2(route[index].x, route[index].z)
					var to: Vector2 = Vector2(route[index + 1].x, route[index + 1].z)
					var gap: float = float(art.call("pointSegmentDistance", Vector2(candidate.x, candidate.z), from, to)) - radius
					var margin: float = margins[index] if index < margins.size() else 1.5
					clearance = minf(clearance, gap)
					if gap < margin + 0.2:
						safe = false
						break
				if safe:
					var surface: Dictionary = host.call("floorSurfaceAt", candidate) as Dictionary
					var surfaceHeight: float = float(surface["position"].y) if not surface.is_empty() else centerHeight
					candidate.y = maxf(surfaceHeight, centerHeight) + 0.6
					return {"position": candidate, "clearance": clearance, "scale": scale, "frame": frame}
	return {}

func material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html(true)
	if not materials.has(key):
		var surface: StandardMaterial3D = StandardMaterial3D.new()
		surface.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		surface.albedo_color = color
		surface.roughness = 0.42
		surface.cull_mode = BaseMaterial3D.CULL_DISABLED
		if color.get_luminance() > 0.34 or color.s > 0.42:
			surface.emission_enabled = true
			surface.emission = color
			surface.emission_energy_multiplier = 0.45 if color.get_luminance() > 0.72 else 0.28
		materials[key] = surface
	return materials[key] as StandardMaterial3D

func registerView(group: Node3D, view: MeshInstance3D) -> MeshInstance3D:
	group.add_child(view)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.set_meta("baseTransform", view.transform)
	var views: Array = group.get_meta("views")
	views.append(view)
	primitiveCount += 1
	return view

func box(group: Node3D, center: Vector2, size: Vector2, color: Color, depth: float = 0.025) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = unitBox
	view.position = Vector3(center.x, center.y, depth)
	view.scale = Vector3(maxf(size.x, 0.012), maxf(size.y, 0.012), 0.024)
	view.material_override = material(color)
	return registerView(group, view)

func line(group: Node3D, from: Vector2, to: Vector2, width: float, color: Color) -> MeshInstance3D:
	var delta: Vector2 = to - from
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = unitBox
	view.position = Vector3((from.x + to.x) * 0.5, (from.y + to.y) * 0.5, 0.045)
	view.basis = Basis(Vector3.FORWARD, -delta.angle()) * Basis.from_scale(Vector3(delta.length(), width, 0.028))
	view.material_override = material(color)
	return registerView(group, view)

func path(group: Node3D, points: PackedVector2Array, width: float, color: Color, close: bool = false, reveal: bool = false) -> void:
	for index: int in range(points.size() if close else points.size() - 1):
		var view: MeshInstance3D = line(group, points[index], points[(index + 1) % points.size()], width, color)
		if reveal:
			view.set_meta("reveal", float(index) / maxf(float(points.size() - 1), 1.0))

func flatNormals(count: int) -> PackedVector3Array:
	var normals: PackedVector3Array = []
	normals.resize(count)
	normals.fill(Vector3.BACK)
	return normals

func polygon(group: Node3D, points: PackedVector2Array, color: Color) -> MeshInstance3D:
	var indices: PackedInt32Array = Geometry2D.triangulate_polygon(points)
	var vertices: PackedVector3Array = []
	for index: int in indices:
		vertices.append(Vector3(points[index].x, points[index].y, 0.04))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = flatNormals(vertices.size())
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material(color)
	return registerView(group, view)

func ring(group: Node3D, center: Vector2, radius: float, width: float, color: Color, start: float = 0.0, finish: float = TAU, reveal: bool = false) -> void:
	var points: PackedVector2Array = []
	for index: int in range(41):
		var angle: float = lerpf(start, finish, float(index) / 40.0)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	path(group, points, width, color, false, reveal)

func disc(group: Node3D, center: Vector2, radius: float, color: Color, from: float = 0.0, to: float = TAU) -> MeshInstance3D:
	var full: bool = to - from >= TAU - 0.0001
	var points: PackedVector2Array = [] if full else PackedVector2Array([Vector2.ZERO])
	for index: int in range(32 if full else 33):
		var angle: float = lerpf(from, to, float(index) / 32.0)
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	var view: MeshInstance3D = polygon(group, points, color)
	view.position = Vector3(center.x, center.y, 0.0)
	view.set_meta("baseTransform", view.transform)
	return view

func text(group: Node3D, value: String, center: Vector2, maximumWidth: float, height: float, color: Color) -> MeshInstance3D:
	var key: String = value + ":%.3f:%.3f" % [maximumWidth, height]
	if not textMeshes.has(key):
		var positions: PackedFloat64Array = []
		var cursor: float = 0.0
		var minimum: Vector2 = Vector2(INF, INF)
		var maximum: Vector2 = Vector2(-INF, -INF)
		var supported: bool = true
		for index: int in range(value.length()):
			var character: String = value.substr(index, 1)
			if not glyphs.has(character):
				supported = false
				break
			var glyph: Dictionary = glyphs[character]
			var bounds: Array = glyph["bounds"]
			positions.append(cursor)
			minimum = minimum.min(Vector2(cursor + float(bounds[0]), float(bounds[1])))
			maximum = maximum.max(Vector2(cursor + float(bounds[2]), float(bounds[3])))
			cursor += float(glyph["advance"]) + float(kerning.get(value.substr(index, 2), 0.0))
		if supported:
			var factor: float = minf(height / maxf(maximum.y - minimum.y, 0.001), maximumWidth / maxf(maximum.x - minimum.x, 0.001))
			var offset: Vector2 = -(minimum + maximum) * 0.5
			var vertices: PackedVector3Array = []
			for index: int in range(value.length()):
				var triangles: Array = glyphs[value.substr(index, 1)]["triangles"]
				for point: int in range(0, triangles.size(), 2):
					vertices.append(Vector3((float(triangles[point]) + positions[index] + offset.x) * factor, (float(triangles[point + 1]) + offset.y) * factor, 0.0))
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = vertices
			arrays[Mesh.ARRAY_NORMAL] = flatNormals(vertices.size())
			var rendered: ArrayMesh = ArrayMesh.new()
			rendered.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			textMeshes[key] = rendered
		else:
			var rendered: TextMesh = TextMesh.new()
			rendered.font = FALLBACK_FONT
			rendered.font_size = 48
			rendered.pixel_size = 0.03
			rendered.depth = 0.012
			rendered.text = value
			rendered.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			rendered.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var bounds: AABB = rendered.get_aabb()
			rendered.pixel_size *= minf(maximumWidth / maxf(bounds.size.x, 0.001), height / maxf(bounds.size.y, 0.001))
			textMeshes[key] = rendered
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = textMeshes[key] as Mesh
	view.position = Vector3(center.x, center.y, 0.085)
	view.material_override = material(color)
	view.set_meta("mvText", value)
	return registerView(group, view)

func rectangle(group: Node3D, center: Vector2, half: Vector2, color: Color, width: float = 0.09) -> void:
	path(group, PackedVector2Array([center + Vector2(-half.x, -half.y), center + Vector2(half.x, -half.y), center + half, center + Vector2(-half.x, half.y)]), width, color, true)

func arrow(group: Node3D, from: Vector2, to: Vector2, color: Color, width: float = 0.1) -> void:
	line(group, from, to, width, color)
	var direction: Vector2 = (to - from).normalized()
	var side: Vector2 = direction.orthogonal()
	path(group, PackedVector2Array([to - direction * 0.5 + side * 0.4, to, to - direction * 0.5 - side * 0.4]), width, color)

func check(group: Node3D, center: Vector2, size: float, color: Color) -> void:
	path(group, PackedVector2Array([center + Vector2(-0.65, 0.0) * size, center + Vector2(-0.2, -0.5) * size, center + Vector2(0.7, 0.55) * size]), 0.18, color)

func shield(group: Node3D, center: Vector2, scale: float, color: Color) -> void:
	path(group, PackedVector2Array([center + Vector2(-1.5, 1.5) * scale, center + Vector2(0.0, 1.9) * scale, center + Vector2(1.5, 1.5) * scale, center + Vector2(1.25, -0.8) * scale, center + Vector2(0.0, -1.8) * scale, center + Vector2(-1.25, -0.8) * scale]), 0.14, color, true)

func lock(group: Node3D, center: Vector2, size: float, color: Color, opened: bool = false) -> void:
	rectangle(group, center + Vector2(0.0, -0.45) * size, Vector2(0.85, 0.8) * size, color, 0.13)
	ring(group, center + Vector2(0.35 if opened else 0.0, 0.4) * size, 0.65 * size, 0.13, color, 0.0, PI)
	disc(group, center + Vector2(0.0, -0.35) * size, size * 0.12, color)
	line(group, center + Vector2(0.0, -0.4) * size, center + Vector2(0.0, -0.9) * size, 0.11, color)

func person(group: Node3D, center: Vector2, color: Color, running: bool = false) -> void:
	var first: int = int(group.get_meta("views").size())
	disc(group, center + Vector2(0.0, 1.6), 0.42, color)
	line(group, center + Vector2(0.0, 1.0), center + Vector2(0.1, -0.6), 0.35, color)
	path(group, PackedVector2Array([center + Vector2(-1.0, 0.2), center + Vector2(0.0, 0.75), center + Vector2(1.0, 0.0 if running else 0.2)]), 0.25, color)
	path(group, PackedVector2Array([center + Vector2(-0.9, -1.9 if running else -1.7), center + Vector2(0.1, -0.55), center + Vector2(1.0, -1.35 if running else -1.7)]), 0.28, color)
	if running:
		for index: int in range(first, int(group.get_meta("views").size())):
			(group.get_meta("views")[index] as MeshInstance3D).set_meta("runningPerson", index - first)

func gear(group: Node3D, center: Vector2, radius: float, color: Color) -> void:
	var first: int = int(group.get_meta("views").size())
	ring(group, center, radius * 0.7, 0.23, color)
	ring(group, center, radius * 0.24, 0.13, color)
	for index: int in range(12):
		var angle: float = float(index) * TAU / 12.0
		var point: Vector2 = Vector2(cos(angle), sin(angle))
		line(group, center + point * radius * 0.7, center + point * radius, 0.37, color)
	for index: int in range(first, int(group.get_meta("views").size())):
		var view: MeshInstance3D = group.get_meta("views")[index]
		view.set_meta("spinCenter", center)
		view.set_meta("spinSpeed", 0.55 if center.y > 0.0 else -0.55)

func magnifier(group: Node3D, center: Vector2, radius: float, color: Color) -> void:
	ring(group, center, radius, 0.18, color)
	line(group, center + Vector2(0.7, -0.7) * radius, center + Vector2(1.5, -1.5) * radius, 0.32, color)

func cube(group: Node3D, center: Vector2, size: float, color: Color, reveal: bool = false) -> void:
	var points: PackedVector2Array = []
	for index: int in range(6):
		var angle: float = PI / 6.0 + float(index) * TAU / 6.0
		points.append(center + Vector2(cos(angle), sin(angle)) * size)
	path(group, points, 0.11, color, true, reveal)
	for index: int in [1, 3, 5]:
		var view: MeshInstance3D = line(group, center, points[index], 0.11, color)
		if reveal:
			view.set_meta("reveal", 0.6 + float(index) * 0.06)

func triangleWarning(group: Node3D, center: Vector2, size: float, color: Color) -> void:
	path(group, PackedVector2Array([center + Vector2(0.0, 1.6) * size, center + Vector2(-1.75, -1.4) * size, center + Vector2(1.75, -1.4) * size]), 0.16, color, true)
	line(group, center + Vector2(0.0, 0.75) * size, center + Vector2(0.0, -0.3) * size, 0.2, color)
	disc(group, center + Vector2(0.0, -0.85) * size, size * 0.13, color)

func digitStrip(group: Node3D, center: Vector2, ink: Color) -> void:
	for slot: int in range(3):
		for digit: int in range(10):
			var view: MeshInstance3D = text(group, str(digit), center + Vector2(float(slot) * 1.25 - 1.25, 0.0), 1.15, 1.8, ink)
			view.set_meta("digitSlot", slot)
			view.set_meta("digit", digit)
			view.set_meta("redMaterial", material(RED))
	text(group, "%", center + Vector2(2.4, 0.0), 1.2, 1.5, ink)

func buildTypeTitle(group: Node3D, value: String, ink: Color) -> void:
	var positions: PackedFloat64Array = []
	var advances: PackedFloat64Array = [0.0]
	var cursor: float = 0.0
	var minimum: Vector2 = Vector2(INF, INF)
	var maximum: Vector2 = Vector2(-INF, -INF)
	for index: int in range(value.length()):
		var glyph: Dictionary = glyphs[value.substr(index, 1)]
		var bounds: Array = glyph["bounds"]
		positions.append(cursor)
		minimum = minimum.min(Vector2(cursor + float(bounds[0]), float(bounds[1])))
		maximum = maximum.max(Vector2(cursor + float(bounds[2]), float(bounds[3])))
		cursor += float(glyph["advance"]) + float(kerning.get(value.substr(index, 2), 0.0))
		advances.append(cursor)
	var factor: float = minf(1.38 / maxf(maximum.y - minimum.y, 0.001), 9.6 / maxf(maximum.x - minimum.x, 0.001))
	var offset: Vector2 = -(minimum + maximum) * 0.5
	var vertices: PackedVector3Array = []
	for index: int in range(value.length()):
		var triangles: Array = glyphs[value.substr(index, 1)]["triangles"]
		for point: int in range(0, triangles.size(), 2):
			vertices.append(Vector3((float(triangles[point]) + positions[index] + offset.x) * factor, (float(triangles[point + 1]) + offset.y) * factor, 0.0))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		var snapshot: PackedVector3Array = vertices.duplicate()
		arrays[Mesh.ARRAY_VERTEX] = snapshot
		arrays[Mesh.ARRAY_NORMAL] = flatNormals(snapshot.size())
		var mesh: ArrayMesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var prefix: MeshInstance3D = MeshInstance3D.new()
		prefix.mesh = mesh
		prefix.material_override = material(ink)
		prefix.position.z = 0.085
		prefix.set_meta("titlePrefix", index + 1)
		prefix.set_meta("mvText", value.substr(0, index + 1))
		registerView(group, prefix)
	var cursorPositions: PackedFloat64Array = []
	for advance: float in advances:
		cursorPositions.append((advance + offset.x) * factor + 0.14)
	var caret: MeshInstance3D = box(group, Vector2.ZERO, Vector2(0.075, (maximum.y - minimum.y) * factor), RED, 0.095)
	caret.set_meta("titleCursor", cursorPositions)
	group.set_meta("titleLength", value.length())

func buildDetail(group: Node3D, kind: String, ink: Color, accent: Color, cardColor: Color) -> void:
	match kind:
		"power":
			ring(group, Vector2.ZERO, 2.35, 0.27, ink, PI * 0.5 + 0.5, PI * 0.5 + TAU - 0.5, true)
			line(group, Vector2(0.0, 0.9), Vector2(0.0, 2.9), 0.29, ink)
		"shutdown":
			var first: int = int(group.get_meta("views").size())
			cube(group, Vector2.ZERO, 3.0, ink, true)
			for index: int in range(first, int(group.get_meta("views").size())):
				var part: MeshInstance3D = group.get_meta("views")[index]
				var angle: float = float(index - first) * 2.39996
				part.set_meta("rebuildOffset", Vector2(cos(angle), sin(angle)) * 1.3)
		"protection":
			shield(group, Vector2.ZERO, 1.65, ink)
			check(group, Vector2(0.0, 0.2), 1.8, accent)
		"objects":
			person(group, Vector2(-1.9, 0.0), ink)
			person(group, Vector2(1.9, 0.0), accent)
			line(group, Vector2(-0.8, 0.5), Vector2(0.8, 0.5), 0.08, accent)
		"database":
			rectangle(group, Vector2(-2.4, 0.5), Vector2(1.1, 1.65), ink)
			for index: int in range(4):
				line(group, Vector2(-3.1, 1.45 - float(index) * 0.55), Vector2(-1.75, 1.45 - float(index) * 0.55), 0.07, ink)
			for index: int in range(6):
				var dash: MeshInstance3D = box(group, Vector2(-0.9 + float(index) * 0.4, 0.5), Vector2(0.18, 0.08), accent)
				dash.set_meta("reveal", float(index) / 7.0)
			for layer: int in range(3):
				var y: float = 1.65 - float(layer) * 1.1
				ring(group, Vector2(2.8, y), 1.0, 0.09, accent)
			line(group, Vector2(1.8, 1.65), Vector2(1.8, -0.55), 0.1, accent)
			line(group, Vector2(3.8, 1.65), Vector2(3.8, -0.55), 0.1, accent)
		"cube":
			cube(group, Vector2.ZERO, 3.0, ink, true)
		"points":
			for index: int in range(7):
				var dot: MeshInstance3D = disc(group, Vector2(float(index) - 3.0, 1.5), 0.11, ink)
				dot.set_meta("phase", Vector2(0.0, 0.52))
				dot.set_meta("pointsDot", true)
			var strip: MeshInstance3D = box(group, Vector2(0.0, 0.3), Vector2(7.0, 0.13), ink)
			strip.set_meta("phase", Vector2(0.25, 0.75))
			strip.set_meta("expandStrip", true)
			var plane: MeshInstance3D = polygon(group, PackedVector2Array([Vector2(-3.0, -2.1), Vector2(2.0, -2.8), Vector2(3.5, -0.6), Vector2(-1.8, 0.2)]), accent)
			plane.set_meta("phase", Vector2(0.5, 1.01))
			plane.set_meta("expandPlane", true)
		"circle":
			for index: int in range(48):
				var first: float = float(index) * TAU / 48.0
				var last: float = float(index + 1) * TAU / 48.0
				var sector: MeshInstance3D = polygon(group, PackedVector2Array([Vector2.ZERO, Vector2.from_angle(first) * 2.8, Vector2.from_angle(last) * 2.8]), accent)
				sector.set_meta("sector", index)
			ring(group, Vector2.ZERO, 2.8, 0.1, ink, 0.0, TAU, true)
			for index: int in range(24):
				var direction: Vector2 = Vector2.from_angle(float(index) * TAU / 24.0)
				line(group, direction * 2.93, direction * (3.15 if index % 3 == 0 else 3.04), 0.045, ink)
		"sine":
			arrow(group, Vector2(-4.0, 0.0), Vector2(4.0, 0.0), ink, 0.07)
			arrow(group, Vector2(0.0, -2.6), Vector2(0.0, 2.8), ink, 0.07)
			var points: PackedVector2Array = []
			for index: int in range(65):
				var x: float = float(index) / 8.0 - 4.0
				points.append(Vector2(x, sin(x * 1.7) * 1.9))
			path(group, points, 0.14, accent, false, true)
			line(group, Vector2(0.6, -0.3), Vector2(3.3, 2.5), 0.045, ink)
			var point: MeshInstance3D = disc(group, Vector2(1.6, 0.75), 0.18, RED)
			point.set_meta("pulse", true)
		"memory":
			digitStrip(group, Vector2(0.0, 0.5), ink)
			for index: int in range(25):
				var cell: MeshInstance3D = box(group, Vector2(-3.6 + float(index) * 0.3, -1.8), Vector2(0.2, 0.65), accent)
				cell.set_meta("reveal", float(index) / 25.0)
		"current":
			text(group, "AC", Vector2(-2.6, 2.2), 2.0, 0.8, ink)
			text(group, "DC", Vector2(2.6, 2.2), 2.0, 0.8, ink)
			rectangle(group, Vector2.ZERO, Vector2(3.5, 1.15), accent, 0.15)
			var slider: MeshInstance3D = box(group, Vector2.ZERO, Vector2(2.3, 1.7), ink)
			slider.set_meta("moveFrom", Vector2(-2.05, 0.0))
			slider.set_meta("moveTo", Vector2(2.05, 0.0))
		"warning", "error":
			for index: int in range(3):
				rectangle(group, Vector2(float(index) * 0.28 - 0.28, 0.0), Vector2(3.8, 2.8), RED.darkened(float(2 - index) * 0.22), 0.055)
			triangleWarning(group, Vector2(0.0, 0.35), 1.25, RED)
			if kind == "error":
				text(group, "Reference Error", Vector2(0.0, -2.7), 7.0, 0.52, RED)
		"timeline":
			box(group, Vector2(0.0, 0.4), Vector2(8.0, 0.55), accent)
			for index: int in range(13):
				line(group, Vector2(float(index) * 0.6 - 3.6, -0.25), Vector2(float(index) * 0.6 - 3.6, -0.6 if index % 3 == 0 else -0.45), 0.06, ink)
			text(group, "BC", Vector2(-3.0, -1.5), 2.0, 0.7, ink)
			text(group, "AD", Vector2(3.0, -1.5), 2.0, 0.7, ink)
			var cursor: MeshInstance3D = polygon(group, PackedVector2Array([Vector2(-0.35, 1.6), Vector2(0.35, 1.6), Vector2(0.0, 0.8)]), ink)
			cursor.set_meta("moveFrom", Vector2(-3.6, 0.0))
			cursor.set_meta("moveTo", Vector2(3.6, 0.0))
		"loading":
			for row: int in range(3):
				for column: int in range(12):
					var cell: MeshInstance3D = box(group, Vector2(float(column) * 0.62 - 3.4, 1.8 - float(row) * 1.45), Vector2(0.42, 0.85), accent if row % 2 == 0 else ink)
					cell.set_meta("reveal", float(row * 12 + column) / 36.0)
		"fastforward":
			for index: int in range(4):
				var x: float = float(index) * 1.8 - 3.1
				var shape: MeshInstance3D = polygon(group, PackedVector2Array([Vector2(x - 0.7, -1.7), Vector2(x + 1.0, 0.0), Vector2(x - 0.7, 1.7)]), accent if index % 2 == 0 else ink)
				shape.set_meta("sequence", index)
		"shield":
			shield(group, Vector2.ZERO, 1.7, ink)
			lock(group, Vector2(0.0, 0.15), 1.0, accent)
			for index: int in range(4):
				box(group, Vector2(0.0, -2.9 + float(index) * 0.2), Vector2(5.8, 0.055), accent)
		"eggplant":
			polygon(group, PackedVector2Array([Vector2(-1.8, 1.25), Vector2(-0.5, 1.6), Vector2(0.5, 1.1), Vector2(1.4, -0.5), Vector2(1.2, -1.7), Vector2(0.4, -2.3), Vector2(-0.8, -2.1), Vector2(-1.6, -0.8)]), ink)
			path(group, PackedVector2Array([Vector2(-1.2, 1.15), Vector2(-0.8, 2.4), Vector2(0.2, 2.7)]), 0.3, accent)
			rectangle(group, Vector2(3.15, 1.95), Vector2(1.25, 1.1), ink, 0.06)
			box(group, Vector2(3.15, 1.95), Vector2(2.3, 2.0), ink)
			line(group, Vector2(2.65, 1.3), Vector2(3.55, 2.6), 0.45, cardColor)
		"tomato":
			disc(group, Vector2(0.0, -0.2), 2.35, ink)
			for index: int in range(5):
				var angle: float = float(index) * TAU / 5.0
				polygon(group, PackedVector2Array([Vector2(0.0, 1.1), Vector2.from_angle(angle) * 1.5 + Vector2(0.0, 1.6), Vector2.from_angle(angle + 0.35) * 0.5 + Vector2(0.0, 1.4)]), accent)
		"cupcat":
			path(group, PackedVector2Array([Vector2(-3.6, 1.3), Vector2(-3.2, -1.6), Vector2(-1.2, -1.6), Vector2(-0.8, 1.3)]), 0.18, ink)
			ring(group, Vector2(-0.7, 0.2), 0.8, 0.17, ink, -PI * 0.5, PI * 0.5)
			for index: int in range(6):
				disc(group, Vector2(-3.0 + float(index % 3) * 0.65, 0.75 - float(index / 3) * 1.05), 0.15, accent)
			for index: int in range(3):
				var bubble: MeshInstance3D = disc(group, Vector2(-2.7 + float(index) * 0.65, 2.2 + float(index % 2) * 0.35), 0.17 + float(index) * 0.07, accent)
				bubble.set_meta("pulse", true)
			var first: int = int(group.get_meta("views").size())
			walkingCat(group, Vector2(2.0, -0.8), ink)
			for index: int in range(first, int(group.get_meta("views").size())):
				var part: MeshInstance3D = group.get_meta("views")[index]
				part.set_meta("phase", Vector2(0.0, 0.55))
				part.set_meta("catWalk", true)
			first = int(group.get_meta("views").size())
			cat(group, Vector2(2.3, -0.7), ink)
			for index: int in range(first, int(group.get_meta("views").size())):
				(group.get_meta("views")[index] as MeshInstance3D).set_meta("phase", Vector2(0.55, 1.01))
		"angel":
			gear(group, Vector2(-2.3, 0.0), 1.7, accent)
			person(group, Vector2(1.7, 0.0), ink)
			for side: float in [-1.0, 1.0]:
				path(group, PackedVector2Array([Vector2(1.7 + side * 0.5, 0.5), Vector2(1.7 + side * 2.2, 1.5), Vector2(1.7 + side * 1.4, -0.1)]), 0.12, ink)
			ring(group, Vector2(1.7, 2.5), 0.75, 0.07, accent)
		"gender":
			var first: int = int(group.get_meta("views").size())
			ring(group, Vector2(-2.2, 0.5), 1.1, 0.17, ink)
			line(group, Vector2(-2.2, -0.6), Vector2(-2.2, -2.5), 0.17, ink)
			line(group, Vector2(-3.0, -1.7), Vector2(-1.4, -1.7), 0.17, ink)
			for index: int in range(first, int(group.get_meta("views").size())):
				(group.get_meta("views")[index] as MeshInstance3D).set_meta("genderSymbol", 0)
			first = int(group.get_meta("views").size())
			ring(group, Vector2(1.6, 0.5), 1.1, 0.17, ink)
			arrow(group, Vector2(2.35, 1.3), Vector2(3.6, 2.6), ink, 0.17)
			for index: int in range(first, int(group.get_meta("views").size())):
				(group.get_meta("views")[index] as MeshInstance3D).set_meta("genderSymbol", 1)
			text(group, "AM  /  PM", Vector2(0.0, -3.1), 5.0, 0.48, accent)
			ring(group, Vector2.ZERO, 3.5, 0.035, accent)
			for index: int in range(40):
				var angle: float = float(index) * TAU / 40.0
				var tick: MeshInstance3D = line(group, Vector2.from_angle(angle) * (3.25 if index % 5 == 0 else 3.4), Vector2.from_angle(angle) * 3.6, 0.055, accent)
				tick.set_meta("spinCenter", Vector2.ZERO)
				tick.set_meta("spinSpeed", 0.38)
		"crown":
			path(group, PackedVector2Array([Vector2(-3.0, 0.2), Vector2(-3.4, 2.2), Vector2(-1.6, 1.0), Vector2(0.0, 3.0), Vector2(1.6, 1.0), Vector2(3.4, 2.2), Vector2(3.0, 0.2)]), 0.18, ink, true)
			box(group, Vector2(0.0, -0.3), Vector2(6.0, 0.25), accent)
			path(group, PackedVector2Array([Vector2(-3.6, -2.5), Vector2(-2.1, -1.1), Vector2(0.0, -2.0), Vector2(2.6, -1.2), Vector2(3.8, -2.8)]), 0.11, ink)
			for side: float in [-1.0, 1.0]:
				var band: MeshInstance3D = line(group, Vector2(side * -2.8, -2.8), Vector2(side * 2.8, 2.8), 0.19, RED)
				band.set_meta("phase", Vector2(0.55, 1.01))
		"unlock":
			lock(group, Vector2.ZERO, 2.0, ink, true)
			arrow(group, Vector2(1.8, 0.2), Vector2(3.6, 0.2), accent)
		"vibrations":
			magnifier(group, Vector2(-2.0, 0.8), 1.2, ink)
			gear(group, Vector2(1.4, 1.15), 1.35, accent)
			gear(group, Vector2(2.8, -1.2), 1.45, ink)
		"isolation":
			for index: int in range(3):
				var x: float = float(index) * 3.0 - 3.0
				rectangle(group, Vector2(x, 0.25), Vector2(1.25, 1.75), ink)
				ring(group, Vector2(x, 0.6), 0.4, 0.08, accent)
				line(group, Vector2(x - 0.75, -0.65), Vector2(x + 0.75, -0.65), 0.1, ink)
				if index != 1:
					var marker: MeshInstance3D = box(group, Vector2(x, 0.25), Vector2(2.7, 3.8), cardColor, 0.065)
					marker.set_meta("phase", Vector2(0.55, 1.01))
					marker.set_meta("isolationMask", true)
			ring(group, Vector2(0.0, 0.25), 2.5, 0.16, RED)
			line(group, Vector2(-1.8, -1.5), Vector2(1.8, 2.0), 0.18, RED)
		"trash":
			path(group, PackedVector2Array([Vector2(-2.0, 1.8), Vector2(-1.6, -2.1), Vector2(1.6, -2.1), Vector2(2.0, 1.8)]), 0.16, ink)
			line(group, Vector2(-2.5, 2.1), Vector2(2.5, 2.1), 0.2, ink)
			rectangle(group, Vector2(0.0, 2.5), Vector2(0.8, 0.35), ink)
			var filled: MeshInstance3D = box(group, Vector2(0.0, -0.2), Vector2(3.0, 3.5), ink, 0.015)
			filled.set_meta("phase", Vector2(0.0, 0.52))
			var done: MeshInstance3D = text(group, "Done", Vector2(0.0, -2.9), 3.0, 0.6, accent)
			done.set_meta("phase", Vector2(0.52, 1.01))
		"feeling":
			for index: int in range(5):
				var row: MeshInstance3D = text(group, "Undefined", Vector2(0.0, 2.6 - float(index) * 1.1), 7.0, 0.65, RED)
				row.set_meta("reveal", float(index) / 5.0)
		"access":
			var first: int = int(group.get_meta("views").size())
			cube(group, Vector2.ZERO, 2.7, ink, true)
			for index: int in range(first, int(group.get_meta("views").size())):
				(group.get_meta("views")[index] as MeshInstance3D).set_meta("accessRole", "cube")
			var band: MeshInstance3D = box(group, Vector2.ZERO, Vector2(8.2, 1.1), RED, 0.08)
			band.set_meta("phase", Vector2(0.3, 0.75))
			band.set_meta("accessRole", "deny")
			var deny: MeshInstance3D = text(group, "ACCESS DENIED", Vector2.ZERO, 7.4, 0.65, INK)
			deny.set_meta("phase", Vector2(0.3, 0.75))
			deny.set_meta("accessRole", "deny")
			first = int(group.get_meta("views").size())
			ring(group, Vector2.ZERO, 3.15, 0.08, accent)
			var info: MeshInstance3D = text(group, "i", Vector2.ZERO, 1.0, 2.0, accent)
			info.set_meta("phase", Vector2(0.75, 1.01))
			for index: int in range(first, int(group.get_meta("views").size())):
				(group.get_meta("views")[index] as MeshInstance3D).set_meta("accessRole", "info")
		"arguments":
			for index: int in range(7):
				var code: MeshInstance3D = text(group, "01001101" if index % 2 == 0 else "10110010", Vector2(0.0, 2.6 - float(index) * 0.78), 6.8, 0.42, ink)
				code.rotation.z = -0.15
				code.set_meta("baseTransform", code.transform)
				code.set_meta("glitch", index)
			for index: int in range(3):
				box(group, Vector2(float(index) * 1.3 - 1.3, -3.05), Vector2(0.75, 0.38), [RED, Color("65bd77"), BLUE][index])
		"code":
			var cue: Dictionary = group.get_meta("cue")
			if str(cue.get("animation", "")) == "type-title":
				buildTypeTitle(group, str(cue.get("caption", "world.execute(me);")), ink)
				return
			cube(group, Vector2(2.2, 0.4), 1.8, accent, true)
			var commands: Array[String] = ["object.init();", "memory.alloc();", "signal.connect();", "world.execute();", "error.catch();", "return love;"]
			for index: int in range(commands.size()):
				var row: MeshInstance3D = text(group, commands[index], Vector2(-2.0, 2.7 - float(index) * 0.95), 4.6, 0.4, ink)
				row.set_meta("reveal", float(index) / 6.0)
				row.set_meta("codeRow", index)
				row.set_meta("redMaterial", material(RED))
			var scan: MeshInstance3D = box(group, Vector2(0.0, 2.9), Vector2(8.5, 0.12), RED, 0.1)
			scan.set_meta("codeScan", true)
		"announce":
			for index: int in range(6):
				var center: Vector2 = Vector2(float(index % 3) * 3.0 - 3.0, 1.5 - float(index / 3) * 3.0)
				rectangle(group, center, Vector2(1.15, 1.15), accent)
				var digit: MeshInstance3D = text(group, str(index + 1), center, 1.5, 1.7, ink)
				digit.set_meta("sequence", index)
		"stable":
			polygon(group, PackedVector2Array([Vector2(-3.7, -2.7), Vector2(2.4, -2.1), Vector2(3.7, 2.7), Vector2(-2.3, 2.2)]), cardColor.lightened(0.12))
			for index: int in range(7):
				var offset: float = float(index) - 3.0
				line(group, Vector2(offset, -2.5), Vector2(offset + 1.2, 2.2), 0.035, ink)
				line(group, Vector2(-3.4, offset * 0.7), Vector2(3.0, offset * 0.7 + 0.4), 0.035, ink)
			disc(group, Vector2(0.6, 0.5), 0.23, BLUE)
			text(group, "stable", Vector2(0.0, -3.2), 4.0, 0.55, ink)
		"cpu":
			rectangle(group, Vector2.ZERO, Vector2(2.25, 2.25), ink, 0.16)
			rectangle(group, Vector2.ZERO, Vector2(1.6, 1.6), accent, 0.08)
			text(group, "CPU", Vector2.ZERO, 2.4, 0.8, ink)
			for index: int in range(7):
				var offset: float = float(index) * 0.58 - 1.74
				for side: float in [-1.0, 1.0]:
					line(group, Vector2(offset, side * 2.25), Vector2(offset, side * 3.25), 0.12, accent)
					line(group, Vector2(side * 2.25, offset), Vector2(side * 3.25, offset), 0.12, accent)
		"recovery":
			var first: int = int(group.get_meta("views").size())
			ring(group, Vector2(-2.0, 0.5), 1.7, 0.13, ink, 0.1, TAU - 0.5)
			arrow(group, Vector2(-3.55, 0.25), Vector2(-3.5, 1.2), accent)
			for index: int in range(first, int(group.get_meta("views").size())):
				var part: MeshInstance3D = group.get_meta("views")[index]
				part.set_meta("spinCenter", Vector2(-2.0, 0.5))
				part.set_meta("spinSpeed", -0.55)
			var hand: MeshInstance3D = line(group, Vector2(-2.0, 0.5), Vector2(-2.0, 1.6), 0.1, ink)
			hand.set_meta("spinCenter", Vector2(-2.0, 0.5))
			hand.set_meta("spinSpeed", -3.0)
			line(group, Vector2(-2.0, 0.5), Vector2(-1.1, -0.1), 0.1, ink)
			for index: int in range(5):
				rectangle(group, Vector2(2.1, 2.5 - float(index) * 1.1), Vector2(1.5, 0.4), accent, 0.08)
				var bar: MeshInstance3D = box(group, Vector2(2.1, 2.5 - float(index) * 1.1), Vector2(2.7, 0.12), ink)
				bar.set_meta("reveal", float(index) / 5.0)
		"trap":
			rectangle(group, Vector2.ZERO, Vector2(3.4, 2.6), ink, 0.18)
			var hole: MeshInstance3D = polygon(group, PackedVector2Array([Vector2(-2.8, -1.9), Vector2(-2.1, 0.4), Vector2(-0.2, 0.7), Vector2(0.6, 2.2), Vector2(1.5, 0.2), Vector2(2.8, -1.6), Vector2(0.6, -2.4)]), Color("080c15"))
			hole.set_meta("trapHole", true)
			for side: float in [-1.0, 1.0]:
				path(group, PackedVector2Array([Vector2(side * 3.4, 2.6), Vector2(side * 2.3, 1.4), Vector2(side * 2.8, 0.65)]), 0.06, RED)
		"spider":
			line(group, Vector2(0.0, 3.7), Vector2(0.0, 0.7), 0.055, ink)
			disc(group, Vector2.ZERO, 0.75, ink)
			disc(group, Vector2(0.0, 0.8), 0.4, ink)
			for side: float in [-1.0, 1.0]:
				for index: int in range(4):
					var y: float = 0.75 - float(index) * 0.5
					path(group, PackedVector2Array([Vector2(side * 0.5, y * 0.5), Vector2(side * 1.45, y), Vector2(side * 2.25, y - 0.9)]), 0.13, ink)
		"search":
			path(group, PackedVector2Array([Vector2(-3.8, -1.9), Vector2(-3.8, 1.9), Vector2(-1.5, 2.4), Vector2(-1.5, -1.4), Vector2(-3.8, -1.9), Vector2(-1.5, -1.4), Vector2(0.5, -1.9), Vector2(0.5, 1.9), Vector2(-1.5, 2.4)]), 0.11, ink)
			magnifier(group, Vector2(2.15, 0.9), 1.25, accent)
			rectangle(group, Vector2(0.0, -3.05), Vector2(4.1, 0.35), ink, 0.07)
			var cursor: MeshInstance3D = box(group, Vector2(-3.6, -3.05), Vector2(0.1, 0.45), accent)
			cursor.set_meta("moveFrom", Vector2(-3.6, -3.05))
			cursor.set_meta("moveTo", Vector2(3.6, -3.05))
		"question":
			rectangle(group, Vector2.ZERO, Vector2(2.9, 2.8), ink, 0.12)
			var mark: MeshInstance3D = text(group, "?", Vector2.ZERO, 2.4, 3.4, ink)
			mark.set_meta("phase", Vector2(0.0, 0.55))
			var first: int = int(group.get_meta("views").size())
			shield(group, Vector2(1.45, 0.0), 0.8, accent)
			check(group, Vector2(-1.2, 0.0), 1.5, accent)
			for index: int in range(first, int(group.get_meta("views").size())):
				(group.get_meta("views")[index] as MeshInstance3D).set_meta("phase", Vector2(0.55, 1.01))
		"heart":
			buildFacetedHeart(group, ink, accent, cardColor)
		"exit":
			rectangle(group, Vector2(2.2, 0.0), Vector2(1.5, 2.8), ink, 0.17)
			polygon(group, PackedVector2Array([Vector2(0.7, -2.8), Vector2(2.8, -2.1), Vector2(2.8, 2.4), Vector2(0.7, 2.8)]), accent)
			person(group, Vector2(-2.2, 0.0), ink, true)
			arrow(group, Vector2(-0.4, -2.8), Vector2(3.8, -2.8), ink)

func buildFacetedHeart(group: Node3D, ink: Color, accent: Color, paper: Color) -> void:
	var outline: PackedVector2Array = PackedVector2Array([Vector2(0.0, 1.5), Vector2(-1.8, 3.15), Vector2(-3.6, 1.5), Vector2(-3.6, -0.15), Vector2(0.0, -3.45), Vector2(3.6, -0.15), Vector2(3.6, 1.5), Vector2(1.8, 3.15)])
	var points: PackedVector2Array = []
	for row: int in range(5):
		var y: float = 3.15 - float(row) * 1.65
		for column: int in range(5):
			var point: Vector2 = Vector2(float(column) * 1.8 - 3.6, y)
			if Geometry2D.is_point_in_polygon(point + Vector2(0.00001, 0.00001), outline) or outline.has(point):
				points.append(point)
	var indices: PackedInt32Array = Geometry2D.triangulate_delaunay(points)
	var edges: Dictionary = {}
	for index: int in range(0, indices.size(), 3):
		var a: int = indices[index]
		var b: int = indices[index + 1]
		var c: int = indices[index + 2]
		var center: Vector2 = (points[a] + points[b] + points[c]) / 3.0
		if not Geometry2D.is_point_in_polygon(center, outline):
			continue
		var triangle: MeshInstance3D = polygon(group, PackedVector2Array([points[a], points[b], points[c]]), ink.lerp(paper, float((index / 3) % 4) * 0.035))
		triangle.set_meta("heartFace", true)
		triangle.set_meta("heartPhase", float(index) / float(indices.size()))
		triangle.set_meta("heartScatter", center.normalized() * (0.9 + fposmod(float(index) * 1.618, 0.7)))
		for pair: Vector2i in [Vector2i(a, b), Vector2i(b, c), Vector2i(c, a)]:
			edges[Vector2i(mini(pair.x, pair.y), maxi(pair.x, pair.y))] = true
	var count: int = 0
	for pair: Vector2i in edges:
		var seam: MeshInstance3D = line(group, points[pair.x], points[pair.y], 0.06, accent if count % 11 == 0 else ink)
		seam.position.z = 0.075
		seam.set_meta("baseTransform", seam.transform)
		seam.set_meta("heartLine", true)
		seam.set_meta("heartPhase", float(count) / maxf(float(edges.size()), 1.0))
		seam.set_meta("heartScatter", ((points[pair.x] + points[pair.y]) * 0.5).normalized() * 1.1)
		count += 1

func walkingCat(group: Node3D, center: Vector2, color: Color) -> void:
	polygon(group, PackedVector2Array([center + Vector2(-1.15, 0.45), center + Vector2(0.75, 0.5), center + Vector2(1.05, -0.15), center + Vector2(0.5, -0.5), center + Vector2(-1.0, -0.4)]), color)
	polygon(group, PackedVector2Array([center + Vector2(0.55, 0.4), center + Vector2(0.6, 1.4), center + Vector2(1.0, 1.1), center + Vector2(1.45, 1.35), center + Vector2(1.55, 0.35), center + Vector2(1.1, 0.05)]), color)
	disc(group, center + Vector2(1.2, 0.85), 0.075, BLUE)
	for index: int in range(4):
		var x: float = -0.85 + float(index) * 0.48
		var leg: MeshInstance3D = line(group, center + Vector2(x, -0.3), center + Vector2(x + (0.2 if index % 2 else -0.2), -1.25), 0.17, color)
		leg.set_meta("catLeg", index)
	path(group, PackedVector2Array([center + Vector2(-1.05, 0.2), center + Vector2(-1.6, 0.9), center + Vector2(-1.55, 1.65), center + Vector2(-1.2, 1.8)]), 0.18, color)

func cat(group: Node3D, center: Vector2, color: Color) -> void:
	var body: MeshInstance3D = polygon(group, PackedVector2Array([center + Vector2(-0.7, -1.1), center + Vector2(-0.6, 0.5), center + Vector2(-1.0, 1.5), center + Vector2(-0.2, 1.1), center + Vector2(0.5, 1.5), center + Vector2(0.8, 0.5), center + Vector2(0.9, -1.1)]), color)
	body.set_meta("catBody", true)
	path(group, PackedVector2Array([center + Vector2(0.7, -0.7), center + Vector2(1.5, -0.9), center + Vector2(1.9, -0.3), center + Vector2(1.6, 0.3)]), 0.18, color)
	for side: float in [-1.0, 1.0]:
		disc(group, center + Vector2(side * 0.36, 0.5), 0.09, BLUE)

func updateWorld(time: float, playerPosition: Vector3, _delta: float, voice: float) -> void:
	# T02: keep mv-63-code ("world.execute(me);") visible throughout the 1.45s pyramid glide; hide only once LevelUI Completed state opens
	var completedState: bool = LevelManager.GameState == LevelManager.GameStatus.Completed
	var glideHold: bool = bool(host.get("finished")) and not completedState
	for group: Node3D in groups:
		var cue: Dictionary = group.get_meta("cue")
		var start: float = float(cue.get("start", 0.0))
		var end: float = maxf(start + 0.04, float(cue.get("end", start + 1.0)))
		var isFinishCard: bool = bool(group.get_meta("finishSideCard", false))
		var visibleNow: bool = (time >= start - 1.2 and time <= end + 1.2 or (isFinishCard and glideHold)) and group.position.distance_squared_to(playerPosition) < 215.0 * 215.0
		if isFinishCard and completedState:
			visibleNow = false
		if group.visible != visibleNow:
			group.visible = visibleNow
		if not visibleNow:
			continue
		var progress: float = clampf((time - start) / (end - start), 0.0, 1.0)
		var typeProgress: float = clampf(progress / 0.36, 0.0, 1.0)
		var kind: String = str(group.get_meta("kind"))
		var animation: String = str(cue.get("animation", "progress"))
		var drawProgress: float = minf(progress / 0.3, 1.0) if kind == "cube" else progress
		for view: MeshInstance3D in group.get_meta("views"):
			var base: Transform3D = view.get_meta("baseTransform")
			view.transform = base
			view.visible = true
			if view.has_meta("reveal"):
				view.visible = float(view.get_meta("reveal")) <= drawProgress
			if view.has_meta("phase"):
				var phase: Vector2 = view.get_meta("phase")
				view.visible = view.visible and progress >= phase.x and progress < phase.y
			if view.has_meta("baseMaterial"):
				view.material_override = view.get_meta("baseMaterial") as Material
			if animation == "invert" and progress > 0.45 and view.has_meta("inverseMaterial"):
				view.material_override = view.get_meta("inverseMaterial") as Material
			if view.has_meta("codeScan"):
				view.visible = animation == "red-scan"
				view.position.y = lerpf(3.0, -2.7, progress)
			if view.has_meta("codeRow") and animation == "red-scan":
				view.material_override = view.get_meta("redMaterial") as Material
			if view.has_meta("accessRole"):
				var role: String = str(view.get_meta("accessRole"))
				if animation == "information":
					view.visible = role == "info"
				elif role == "info":
					view.visible = progress >= 0.75
			if view.has_meta("genderSymbol") and animation == "switch":
				view.visible = int(view.get_meta("genderSymbol")) == (0 if progress < 0.5 else 1)
			if view.has_meta("moveFrom"):
				var from: Vector2 = view.get_meta("moveFrom")
				var to: Vector2 = view.get_meta("moveTo")
				var point: Vector2 = from.lerp(to, smoothstep(0.15, 0.85, progress))
				view.position.x = point.x
				view.position.y = point.y
			if view.has_meta("sequence"):
				var index: int = int(view.get_meta("sequence"))
				var count: float = 6.0 if kind == "announce" else 4.0
				view.visible = index <= mini(int(progress * count), int(count) - 1)
			if view.has_meta("digit"):
				var value: int = 50 + roundi(progress * 50.0) if kind == "memory" else roundi(progress * 100.0)
				var slot: int = int(view.get_meta("digitSlot"))
				var divisor: int = 100 if slot == 0 else (10 if slot == 1 else 1)
				view.visible = int(view.get_meta("digit")) == (value / divisor) % 10 and (slot == 2 or value >= divisor)
				view.material_override = view.get_meta("redMaterial") as Material if progress > 0.92 else material(group.get_meta("ink"))
			if view.has_meta("titlePrefix"):
				var count: int = mini(floori(typeProgress * (float(group.get_meta("titleLength")) + 1.0)), int(group.get_meta("titleLength")))
				view.visible = int(view.get_meta("titlePrefix")) == count
			if view.has_meta("titleCursor"):
				var count: int = mini(floori(typeProgress * (float(group.get_meta("titleLength")) + 1.0)), int(group.get_meta("titleLength")))
				var cursorPositions: PackedFloat64Array = view.get_meta("titleCursor")
				view.position.x = float(cursorPositions[count])
				view.visible = true if (isFinishCard and (glideHold or time >= end - 0.20)) else (fposmod(maxf(0.0, time - start), 0.7) < 0.45)
			if view.has_meta("pulse"):
				view.basis = base.basis.scaled(Vector3.ONE * (0.9 + sin((time - start) * 5.0) * 0.1 + voice * 0.1))
			if view.has_meta("spinCenter"):
				var pivot: Vector2 = view.get_meta("spinCenter")
				var angle: float = (time - start) * float(view.get_meta("spinSpeed"))
				var rotation: Transform3D = Transform3D(Basis(Vector3.BACK, angle), Vector3(pivot.x, pivot.y, 0.0))
				view.transform = rotation * Transform3D(Basis.IDENTITY, Vector3(-pivot.x, -pivot.y, 0.0)) * base
			if view.has_meta("sector"):
				var amount: float = smoothstep(0.0, 0.4, progress) if progress < 0.4 else (1.0 - smoothstep(0.4, 0.96, progress))
				view.visible = float(view.get_meta("sector")) < amount * 48.0
			if view.has_meta("pointsDot"):
				view.position.y = lerpf(base.origin.y, 0.3, smoothstep(0.0, 0.45, progress))
				view.scale.x *= lerpf(1.0, 4.0, smoothstep(0.15, 0.5, progress))
			if view.has_meta("expandStrip"):
				view.scale.x *= maxf(0.001, smoothstep(0.2, 0.55, progress))
			if view.has_meta("expandPlane"):
				var amount: float = maxf(0.001, smoothstep(0.5, 0.9, progress))
				view.scale = Vector3(amount, amount, 1.0)
				view.rotate_z((1.0 - amount) * 0.2)
			if view.has_meta("isolationMask") and animation == "repeat":
				view.visible = false
			if view.has_meta("trapHole"):
				var amount: float = maxf(0.001, smoothstep(0.0, 0.7, progress))
				view.basis = base.basis.scaled(Vector3(amount, amount, 1.0))
			if view.has_meta("glitch"):
				var index: int = int(view.get_meta("glitch"))
				view.position.x += sin(floor((time - start) * 11.0) + float(index) * 4.2) * 0.2
			if view.has_meta("heartFace") or view.has_meta("heartLine"):
				var phase: float = float(view.get_meta("heartPhase"))
				var scatter: Vector2 = view.get_meta("heartScatter")
				var apart: float = smoothstep(0.72, 1.0, progress)
				if animation != "wire-dissolve":
					apart += 1.0 - smoothstep(phase * 0.2, 0.35 + phase * 0.15, progress)
				view.position.x += scatter.x * apart
				view.position.y += scatter.y * apart
				if view.has_meta("heartFace"):
					view.visible = animation != "wire-dissolve" and progress < 0.6 + phase * 0.15
				else:
					view.visible = progress < 0.78 + phase * 0.22 and (animation == "wire-dissolve" or progress > phase * 0.2)
			if view.has_meta("catWalk"):
				view.position.x += lerpf(-0.65, 0.0, smoothstep(0.0, 0.55, progress))
				if view.has_meta("catLeg"):
					view.rotate_z(sin((time - start) * 11.0 + float(view.get_meta("catLeg")) * PI) * 0.18)
			if view.has_meta("runningPerson"):
				view.position.x += lerpf(-0.25, 3.8, smoothstep(0.0, 0.95, progress))
				view.position.y += sin((time - start) * 10.0) * 0.075
			if view.has_meta("rebuildOffset"):
				var scatter: Vector2 = view.get_meta("rebuildOffset")
				var phase: float = float(view.get_meta("reveal", 0.0)) * 0.5
				var amount: float = smoothstep(phase, minf(phase + 0.4, 1.0), progress)
				view.position.x += scatter.x * (1.0 - amount)
				view.position.y += scatter.y * (1.0 - amount)
				view.scale.x *= maxf(amount, 0.001)
			if animation == "shutdown" and view.has_meta("graphicIndex"):
				var graphicIndex: int = int(view.get_meta("graphicIndex"))
				view.visible = view.visible and progress < 1.0 - float(graphicIndex % 12) / 12.0 * 0.3
			if animation == "glitch" and view.has_meta("graphicIndex"):
				var graphicIndex: int = int(view.get_meta("graphicIndex"))
				view.position.x += sin(floor((time - start) * 13.0) + float(graphicIndex) * 3.7) * 0.14
			if animation == "drift" and view.has_meta("glitch"):
				view.position.x += sin((time - start) * 0.8 + float(view.get_meta("glitch"))) * 0.35
			if animation in ["pop", "pulse"] and view.has_meta("graphicIndex"):
				var amount: float = maxf(0.001, smoothstep(0.0, 0.28, progress)) if animation == "pop" else (0.97 + sin((time - start) * 5.0) * 0.025)
				view.basis = base.basis.scaled(Vector3(amount, amount, 1.0))
