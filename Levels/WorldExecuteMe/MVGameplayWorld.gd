class_name WorldExecuteMVGameplay
extends Node3D

const STORY_PATH: String = "res://Levels/WorldExecuteMe/song_story.json"
const BEAT_SECONDS: float = 0.46153846
const OVERHEAD_CLEARANCE: float = 4.15
const CLEARANCE_MARGIN: float = 0.30
const MIN_NARROW_CLEARANCE: float = 1.18
const MIN_SWEPT_CLEARANCE: float = 1.76
const IMAGERY_PLAZAS: Array[Dictionary] = [
	{"id": "P1_boot", "start": 0.00, "end": 10.62, "theme": "boot"},
	{"id": "P2_geometry", "start": 29.22, "end": 37.50, "theme": "geometry"},
	{"id": "P3_garden", "start": 75.88, "end": 79.66, "theme": "garden"},
	{"id": "P3B_garden", "start": 83.26, "end": 87.12, "theme": "garden"},
	{"id": "P4_config", "start": 88.72, "end": 99.22, "theme": "config"},
	{"id": "P5_isolation", "start": 109.22, "end": 117.92, "theme": "isolation"},
	{"id": "P6_restore", "start": 169.72, "end": 175.12, "theme": "restore"},
	{"id": "P7_heart", "start": 184.92, "end": 193.22, "theme": "heart"}
]
const FRONT_CAMERA_WINDOWS: Array[Vector2] = [
	Vector2(16.6, 30.0),
	Vector2(191.2, 205.6)
]
const ORBIT_360_WINDOW: Vector2 = Vector2(147.00, 159.20)
const PLAZA_STAGE_DROP: float = 0.65
const MACRO_FONT: Font = preload("res://#Template/[Resources]/MiSans-Normal.ttf")
const MACRO_DISPLAY_FONT: Font = preload("res://#Template/[Resources]/CaviarDreams.TTF")
const MOTION_PLAYER_MARGIN: float = 0.6
const EMERGE_DEPTH: float = 1.55
const REVEAL_LEAD: float = 2.35
const REVEAL_DURATION: float = 1.35
const INK: Color = Color("e3e8df")
const BLUE: Color = Color("73a7bf")
const RED: Color = Color("e13b4d")

const ROUTE_GRID_CELL: float = 16.0

class MeshBuf:
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()
	var count: int = 0
	var cap: int = 0
	var maxRadiusSq: float = 0.0

	func ensure(extra: int) -> void:
		var needed: int = count + extra
		if needed <= cap:
			return
		var newCap: int = maxi(needed, maxi(cap * 2, 192))
		verts.resize(newCap)
		norms.resize(newCap)
		cols.resize(newCap)
		cap = newCap

	func finalize() -> ArrayMesh:
		verts.resize(count)
		norms.resize(count)
		cols.resize(count)
		cap = count
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_COLOR] = cols
		var mesh: ArrayMesh = ArrayMesh.new()
		if count > 0:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh

var groups: Array[Node3D] = []
var obstacleBodies: Array[StaticBody3D] = []
var plazaMacroNodes: Array[Node3D] = []
var plazaMacroPlacements: Array[Dictionary] = []
var p1DropImpacts: Array[Dictionary] = []
var layoutFailures: Array[String] = []
var entityRecords: Array[Dictionary] = []
var triangleCount: int = 0
var level: Node3D
var table: Node3D
var vertexMaterial: StandardMaterial3D
var plazaGlowMaterial: StandardMaterial3D
var plazaGlassMaterial: StandardMaterial3D
var routeRectangles: Array[Rect2] = []
var routeHalfWidths: PackedFloat64Array = []
var expandedRouteRects: Array[Rect2] = []
var expandedRoutePolys: Array[PackedVector2Array] = []
var routeRectGrid: Dictionary = {}
var routeSegmentVisit: PackedInt32Array = []
var routeVisitToken: int = 0
var routePoints2D: PackedVector2Array = []
var surfaceCache: Dictionary = {}
var exclusions: Array[Dictionary] = []
var placedPlazaTurns: Dictionary = {}
var plazaCentersEven: Array[Vector2] = []
var plazaCentersOdd: Array[Vector2] = []
var p5PortalPillars: Array[Vector2] = []
var staticVisualZones: Array[Dictionary] = []
var flushObstacleFootprints: Array[Rect2] = []
var milestoneVisualExclusions: Array[Dictionary] = []
var flushObstacleStats: Dictionary = {}
var shadowDiscMaterial: StandardMaterial3D
var shadowDiscMesh: CylinderMesh
var steamRingMaterial: StandardMaterial3D
var steamRingMesh: TorusMesh

func build(ownerLevel: Node3D, mvData: Dictionary) -> void:
	level = ownerLevel
	table = level.get("routeTable") as Node3D
	routeRectangles.assign(table.get("corridorRectangles"))
	routeHalfWidths = table.get("corridorHalfWidths")
	buildRouteRectIndex()
	vertexMaterial = StandardMaterial3D.new()
	vertexMaterial.vertex_color_use_as_albedo = true
	vertexMaterial.vertex_color_is_srgb = true
	vertexMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	vertexMaterial.roughness = 0.69
	vertexMaterial.metallic = 0.04
	vertexMaterial.cull_mode = BaseMaterial3D.CULL_DISABLED
	plazaGlowMaterial = StandardMaterial3D.new()
	plazaGlowMaterial.vertex_color_use_as_albedo = true
	plazaGlowMaterial.vertex_color_is_srgb = true
	plazaGlowMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plazaGlowMaterial.cull_mode = BaseMaterial3D.CULL_DISABLED
	plazaGlassMaterial = StandardMaterial3D.new()
	plazaGlassMaterial.vertex_color_use_as_albedo = true
	plazaGlassMaterial.vertex_color_is_srgb = true
	plazaGlassMaterial.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plazaGlassMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	plazaGlassMaterial.roughness = 0.16
	plazaGlassMaterial.metallic = 0.06
	plazaGlassMaterial.cull_mode = BaseMaterial3D.CULL_DISABLED
	shadowDiscMaterial = StandardMaterial3D.new()
	shadowDiscMaterial.albedo_color = Color(0.03, 0.09, 0.14, 0.48)
	shadowDiscMaterial.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadowDiscMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	shadowDiscMaterial.roughness = 0.88
	shadowDiscMaterial.cull_mode = BaseMaterial3D.CULL_DISABLED
	shadowDiscMaterial.emission_enabled = true
	shadowDiscMaterial.emission = Color("2a7d8c")
	shadowDiscMaterial.emission_energy_multiplier = 0.22
	shadowDiscMesh = CylinderMesh.new()
	shadowDiscMesh.top_radius = 1.0
	shadowDiscMesh.bottom_radius = 1.0
	shadowDiscMesh.height = 0.016
	shadowDiscMesh.radial_segments = 16
	steamRingMaterial = StandardMaterial3D.new()
	steamRingMaterial.albedo_color = Color(0.96, 0.95, 0.92, 0.72)
	steamRingMaterial.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steamRingMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	steamRingMaterial.roughness = 0.52
	steamRingMaterial.emission_enabled = true
	steamRingMaterial.emission = Color("f4f0e6")
	steamRingMaterial.emission_energy_multiplier = 0.24
	steamRingMesh = TorusMesh.new()
	steamRingMesh.inner_radius = 0.24
	steamRingMesh.outer_radius = 0.31
	steamRingMesh.rings = 20
	steamRingMesh.ring_segments = 8
	plazaMacroNodes.clear()
	plazaMacroPlacements.clear()
	p1DropImpacts.clear()
	placedPlazaTurns.clear()
	plazaCentersEven.clear()
	plazaCentersOdd.clear()
	p5PortalPillars.clear()
	staticVisualZones.clear()
	flushObstacleFootprints.clear()
	milestoneVisualExclusions.clear()
	flushObstacleStats.clear()
	buildExclusions()
	for raw: Variant in mvData.get("details", []):
		var cue: Dictionary = raw as Dictionary
		var start: float = float(cue.get("start", 0.0))
		var end: float = float(cue.get("end", start + 1.0))
		var group: Node3D = Node3D.new()
		var cueCopy: Dictionary = cue.duplicate(true)
		group.name = "MVGameplay_" + str(cue.get("id", "entity"))
		group.position = level.call("routePosition", (start + end) * 0.5)
		group.set_meta("cue", cueCopy)
		group.set_meta("kind", str(cue.get("kind", "cube")))
		group.set_meta("meaning", meaningFor(str(cue.get("kind", "cube")), str(cue.get("caption", ""))))
		group.set_meta("role", roleFor(str(cue.get("kind", "cube"))))
		group.set_meta("bodies", [])
		group.set_meta("macros", [])
		add_child(group)
		buildCue(group, cueCopy)
		groups.append(group)
	if not p1DropImpacts.is_empty():
		var artNode: Variant = level.get("worldArt")
		if artNode != null and (artNode as Object).has_method("registerPieceImpactRipples"):
			(artNode as Object).call("registerPieceImpactRipples", p1DropImpacts)
	buildP6AstronomicalObstacles()
	buildP3StorybookObstacles()
	buildAsymmetricWingAccents()
	updateWorld(0.0, level.call("routePosition", 0.0), 0.0, 0.0)

func addExclusion(centerXZ: Vector2, radius: float) -> void:
	exclusions.append({"center": centerXZ, "radius": radius})

func buildExclusions() -> void:
	var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(STORY_PATH)) as Dictionary
	var duration: float = float(level.get("duration"))
	for raw: Variant in story.get("scenes", []):
		var scene: Dictionary = raw as Dictionary
		var kind: String = str(scene["kind"])
		if kind == "protocol":
			continue
		if kind == "count":
			for sampleIndex: int in range(18):
				var sampleTime: float = lerpf(158.0, 165.4, float(sampleIndex) / 17.0)
				var routeCenter: Vector3 = level.call("routePosition", sampleTime)
				exclusions.append({"center": Vector2(routeCenter.x, routeCenter.z), "radius": 10.6})
			continue
		var side: float = float(scene["side"])
		if side == 0.0:
			continue
		var time: float = float(scene["anchor"])
		var position: Vector3 = level.call("routePosition", time)
		var direction: Vector3 = Vector3(level.call("routePosition", minf(time + 0.35, duration))) - Vector3(level.call("routePosition", maxf(0.0, time - 0.35)))
		direction.y = 0.0
		direction = direction.normalized()
		var across: Vector3 = Vector3.UP.cross(direction)
		var offset: float = maxf(13.4, float(level.call("corridorHalfWidthAt", time)) + 9.8)
		for attempt: int in range(9):
			var candidate: Vector3 = position + across * side * offset
			if routeDistanceTo(candidate) >= 10.4:
				break
			offset += 1.5
		var center: Vector3 = position + across * side * offset
		var zoneRadius: float = 7.6 if kind == "heart" else 7.2
		exclusions.append({"center": Vector2(center.x, center.z), "radius": zoneRadius})
		milestoneVisualExclusions.append({"center": Vector2(center.x, center.z), "radius": zoneRadius - 0.6})
	for percent: int in range(10, 100, 10):
		var label: Vector3 = level.call("routePosition", level.call("milestoneTime", minf(duration * float(percent) / 100.0, duration - 0.3)))
		exclusions.append({"center": Vector2(label.x, label.z), "radius": 3.4})
	# Auto-collect outer flat golden crown marker exclusion circles (r = 2.6m)
	var preCrownExcl: Variant = level.get("crownMarkerExclusions")
	if preCrownExcl is Array:
		for item: Variant in preCrownExcl as Array:
			if item is Dictionary:
				var d: Dictionary = item as Dictionary
				var cVar: Variant = d.get("center", Vector2.ZERO)
				var c2: Vector2 = cVar as Vector2 if cVar is Vector2 else (Vector2((cVar as Vector3).x, (cVar as Vector3).z) if cVar is Vector3 else Vector2.ZERO)
				exclusions.append({"center": c2, "radius": float(d.get("radius", 2.6))})
			elif item is Vector3:
				var v3: Vector3 = item as Vector3
				exclusions.append({"center": Vector2(v3.x, v3.z), "radius": 2.6})
			elif item is Vector2:
				exclusions.append({"center": item as Vector2, "radius": 2.6})
	for crownNode: Node in level.find_children("CrownSprite", "*", true, false):
		if crownNode is Node3D:
			var cp3: Vector3 = (crownNode as Node3D).global_position
			exclusions.append({"center": Vector2(cp3.x, cp3.z), "radius": 2.6})
			milestoneVisualExclusions.append({"center": Vector2(cp3.x, cp3.z), "radius": 2.8})
	var pctLabelsVar: Variant = level.get("percentageLabels")
	if pctLabelsVar is Array:
		for lblVar: Variant in pctLabelsVar as Array:
			if lblVar is Node3D:
				var lp3: Vector3 = (lblVar as Node3D).global_position
				milestoneVisualExclusions.append({"center": Vector2(lp3.x, lp3.z), "radius": 4.2})
	var mTabsVar: Variant = level.get("milestoneTabs")
	if mTabsVar is Array:
		for tabVar: Variant in mTabsVar as Array:
			if tabVar is Node3D:
				var tp3: Vector3 = (tabVar as Node3D).global_position
				milestoneVisualExclusions.append({"center": Vector2(tp3.x, tp3.z), "radius": 4.2})

func familyFor(kind: String) -> String:
	match kind:
		"power", "protection", "shield", "objects", "database", "loading": return "circuit"
		"cube", "shutdown": return "cube"
		"points": return "points"
		"circle", "gender", "recovery": return "ring"
		"sine", "current": return "wave"
		"memory": return "memory"
		"timeline", "fastforward": return "timeline"
		"eggplant", "tomato", "cupcat": return "objects"
		"angel", "crown", "unlock", "vibrations": return "mechanical"
		"isolation", "trash": return "isolation"
		"warning", "error", "access", "feeling": return "warning"
		"arguments", "code", "announce": return "binary"
		"stable", "cpu": return "cpu"
		"trap", "spider": return "trap"
		"search", "question": return "search"
		"heart", "exit": return "heart"
	return "cube"

func roleFor(kind: String) -> String:
	match kind:
		"objects", "points", "memory", "database", "loading", "arguments", "announce": return "pillar"
		"angel", "vibrations", "gender", "recovery": return "gear"
		"shield", "unlock", "question", "exit", "shutdown": return "frame"
		"cube", "cpu", "stable", "code": return "bank"
	return "wall"

func plazaThemeAt(time: float) -> String:
	for zone: Dictionary in IMAGERY_PLAZAS:
		if time >= float(zone["start"]) - 0.02 and time <= float(zone["end"]) + 0.02:
			return str(zone["theme"])
	return ""

func inImageryPlaza(time: float) -> bool:
	return not plazaThemeAt(time).is_empty()

func inFrontCameraWindow(time: float) -> bool:
	for span: Vector2 in FRONT_CAMERA_WINDOWS:
		if time >= span.x and time <= span.y:
			return true
	return false

func inOrbit360CameraWindow(time: float) -> bool:
	return time >= ORBIT_360_WINDOW.x and time <= ORBIT_360_WINDOW.y

func plazaSpanForTheme(theme: String) -> Vector2:
	for zone: Dictionary in IMAGERY_PLAZAS:
		if str(zone["theme"]) == theme:
			return Vector2(float(zone["start"]), float(zone["end"]))
	return Vector2.ZERO

func roadDeckYAt(time: float) -> float:
	if level != null and level.has_method("plateauHeightAt"):
		return float(level.call("plateauHeightAt", time)) - 0.5
	var rp: Vector3 = level.call("routePosition", time)
	var anchor: Dictionary = level.call("floorSurfaceAt", rp) as Dictionary
	if not anchor.is_empty():
		return float(anchor["position"].y)
	return rp.y - 0.5

func isFlushPlazaAt(time: float) -> bool:
	if level != null and level.has_method("inFlushObstaclePlaza"):
		return bool(level.call("inFlushObstaclePlaza", time))
	return false

func isInAirborneGap(time: float) -> bool:
	return level != null and level.has_method("inGap") and bool(level.call("inGap", time))

func isInJumpRamp(time: float) -> bool:
	return level != null and level.has_method("inJumpRamp") and bool(level.call("inJumpRamp", time))

func clearanceAtTime(time: float) -> float:
	var hw: float = float(level.call("corridorHalfWidthAt", time)) if level != null and level.has_method("corridorHalfWidthAt") else 1.35
	if isInJumpRamp(time):
		hw = maxf(hw, 1.90)
	return maxf(hw + CLEARANCE_MARGIN, MIN_NARROW_CLEARANCE)

func findSolidTimeInSpan(preferred: float, start: float, end: float) -> float:
	if not isInAirborneGap(preferred):
		return preferred
	var candidates: Array[float] = [
		lerpf(start, end, 0.20),
		lerpf(start, end, 0.80),
		start + 0.12,
		end - 0.12,
		maxf(0.0, start - 0.35),
		minf(float(level.get("duration")), end + 0.35)
	]
	for cand: float in candidates:
		if not isInAirborneGap(cand):
			return cand
	return preferred

# --- Batched 3D MeshBuf Primitives for Zero-Collider Macro-Vignettes ---

func bufQuad(buf: MeshBuf, v0: Vector3, v1: Vector3, v2: Vector3, v3: Vector3, nrm: Vector3, c0: Color, c1: Color) -> void:
	buf.ensure(6)
	var verts: PackedVector3Array = buf.verts
	var norms: PackedVector3Array = buf.norms
	var cols: PackedColorArray = buf.cols
	var w: int = buf.count
	verts[w] = v0; norms[w] = nrm; cols[w] = c0
	verts[w + 1] = v1; norms[w + 1] = nrm; cols[w + 1] = c0
	verts[w + 2] = v2; norms[w + 2] = nrm; cols[w + 2] = c1
	verts[w + 3] = v0; norms[w + 3] = nrm; cols[w + 3] = c0
	verts[w + 4] = v2; norms[w + 4] = nrm; cols[w + 4] = c1
	verts[w + 5] = v3; norms[w + 5] = nrm; cols[w + 5] = c1
	buf.verts = verts
	buf.norms = norms
	buf.cols = cols
	buf.count = w + 6
	triangleCount += 2

func bufBox(buf: MeshBuf, center: Vector3, size: Vector3, color: Color, basis: Basis = Basis.IDENTITY) -> void:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var p000: Vector3 = center + basis * Vector3(-hx, -hy, -hz)
	var p100: Vector3 = center + basis * Vector3(hx, -hy, -hz)
	var p110: Vector3 = center + basis * Vector3(hx, hy, -hz)
	var p010: Vector3 = center + basis * Vector3(-hx, hy, -hz)
	var p001: Vector3 = center + basis * Vector3(-hx, -hy, hz)
	var p101: Vector3 = center + basis * Vector3(hx, -hy, hz)
	var p111: Vector3 = center + basis * Vector3(hx, hy, hz)
	var p011: Vector3 = center + basis * Vector3(-hx, hy, hz)
	var dark: Color = color.darkened(0.15)
	var bot: Color = color.darkened(0.45)
	var nx: Vector3 = basis.x.normalized()
	var ny: Vector3 = basis.y.normalized()
	var nz: Vector3 = basis.z.normalized()
	bufQuad(buf, p010, p110, p111, p011, ny, color, color)
	bufQuad(buf, p001, p101, p100, p000, -ny, bot, bot)
	bufQuad(buf, p101, p001, p011, p111, nz, dark, color)
	bufQuad(buf, p000, p100, p110, p010, -nz, dark, color)
	bufQuad(buf, p100, p101, p111, p110, nx, dark, color)
	bufQuad(buf, p001, p000, p010, p011, -nx, dark, color)

func bufBeam(buf: MeshBuf, from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var delta: Vector3 = to - from
	var length: float = delta.length()
	if length < 0.002:
		return
	var dir: Vector3 = delta / length
	var upVec: Vector3 = Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.96 else Vector3.UP
	var b: Basis = Basis.looking_at(dir, upVec)
	bufBox(buf, (from + to) * 0.5, Vector3(width, width, length), color, b)

func bufPrism3D(buf: MeshBuf, baseCenter: Vector3, rBot: float, rTop: float, height: float, sides: int, color: Color, basis: Basis = Basis.IDENTITY) -> void:
	var n: int = maxi(3, sides)
	var dark: Color = color.darkened(0.12)
	var capBot: Color = color.darkened(0.42)
	var upN: Vector3 = basis.y.normalized()
	var botPts: Array[Vector3] = []
	var topPts: Array[Vector3] = []
	for i: int in range(n):
		var a: float = float(i) * TAU / float(n)
		var ca: float = cos(a)
		var sa: float = sin(a)
		botPts.append(baseCenter + basis * Vector3(ca * rBot, 0.0, sa * rBot))
		topPts.append(baseCenter + basis * Vector3(ca * rTop, height, sa * rTop))
	for i: int in range(n):
		var j: int = (i + 1) % n
		var b0: Vector3 = botPts[i]
		var b1: Vector3 = botPts[j]
		var t1: Vector3 = topPts[j]
		var t0: Vector3 = topPts[i]
		var nrm: Vector3 = (t0 - b0).cross(b1 - b0)
		nrm = nrm.normalized() if nrm.length_squared() > 1e-6 else upN
		bufQuad(buf, b0, b1, t1, t0, nrm, dark, color)
	buf.ensure((n - 2) * 6)
	var verts: PackedVector3Array = buf.verts
	var norms: PackedVector3Array = buf.norms
	var cols: PackedColorArray = buf.cols
	var w: int = buf.count
	if rTop > 0.002:
		for i: int in range(1, n - 1):
			verts[w] = topPts[0]; norms[w] = upN; cols[w] = color
			verts[w + 1] = topPts[i]; norms[w + 1] = upN; cols[w + 1] = color
			verts[w + 2] = topPts[i + 1]; norms[w + 2] = upN; cols[w + 2] = color
			w += 3
			triangleCount += 1
	if rBot > 0.002:
		for i: int in range(1, n - 1):
			verts[w] = botPts[0]; norms[w] = -upN; cols[w] = capBot
			verts[w + 1] = botPts[i + 1]; norms[w + 1] = -upN; cols[w + 1] = capBot
			verts[w + 2] = botPts[i]; norms[w + 2] = -upN; cols[w + 2] = capBot
			w += 3
			triangleCount += 1
	buf.verts = verts
	buf.norms = norms
	buf.cols = cols
	buf.count = w

func bufRing3D(buf: MeshBuf, center: Vector3, radius: float, tube: float, segs: int, color: Color, vertical: bool = false, startAng: float = 0.0, endAng: float = TAU, basis: Basis = Basis.IDENTITY) -> void:
	var n: int = maxi(6, segs)
	for i: int in range(n):
		var a0: float = lerpf(startAng, endAng, float(i) / float(n))
		var a1: float = lerpf(startAng, endAng, float(i + 1) / float(n))
		var p0: Vector3 = Vector3(cos(a0) * radius, sin(a0) * radius, 0.0) if vertical else Vector3(cos(a0) * radius, 0.0, sin(a0) * radius)
		var p1: Vector3 = Vector3(cos(a1) * radius, sin(a1) * radius, 0.0) if vertical else Vector3(cos(a1) * radius, 0.0, sin(a1) * radius)
		bufBeam(buf, center + basis * p0, center + basis * p1, tube, color)

func bufFlatPoly(buf: MeshBuf, poly2D: PackedVector2Array, thickness: float, color: Color, basis: Basis = Basis.IDENTITY, offset: Vector3 = Vector3.ZERO) -> void:
	var n: int = poly2D.size()
	if n < 3:
		return
	var tris: PackedInt32Array = triangulateFast(poly2D)
	var ccw: bool = polygonAreaFast(poly2D) > 0.0
	var hz: float = thickness * 0.5
	var fN: Vector3 = basis.z.normalized()
	var dark: Color = color.darkened(0.28)
	buf.ensure(tris.size() * 2 + n * 6)
	var verts: PackedVector3Array = buf.verts
	var norms: PackedVector3Array = buf.norms
	var cols: PackedColorArray = buf.cols
	var w: int = buf.count
	for ti: int in range(0, tris.size(), 3):
		var a2: Vector2 = poly2D[tris[ti]]
		var b2: Vector2 = poly2D[tris[ti + 1]]
		var c2: Vector2 = poly2D[tris[ti + 2]]
		if (b2 - a2).cross(c2 - a2) > 0.0:
			var swap: Vector2 = a2
			a2 = c2
			c2 = swap
		var fa: Vector3 = offset + basis * Vector3(a2.x, a2.y, hz)
		var fb: Vector3 = offset + basis * Vector3(b2.x, b2.y, hz)
		var fc: Vector3 = offset + basis * Vector3(c2.x, c2.y, hz)
		verts[w] = fa; norms[w] = fN; cols[w] = color
		verts[w + 1] = fb; norms[w + 1] = fN; cols[w + 1] = color
		verts[w + 2] = fc; norms[w + 2] = fN; cols[w + 2] = color
		w += 3
		var ba: Vector3 = offset + basis * Vector3(c2.x, c2.y, -hz)
		var bb: Vector3 = offset + basis * Vector3(b2.x, b2.y, -hz)
		var bc: Vector3 = offset + basis * Vector3(a2.x, a2.y, -hz)
		verts[w] = ba; norms[w] = -fN; cols[w] = dark
		verts[w + 1] = bb; norms[w + 1] = -fN; cols[w + 1] = dark
		verts[w + 2] = bc; norms[w + 2] = -fN; cols[w + 2] = dark
		w += 3
		triangleCount += 2
	buf.verts = verts
	buf.norms = norms
	buf.cols = cols
	buf.count = w
	for i: int in range(n):
		var j: int = (i + 1) % n
		var p0: Vector2 = poly2D[i if ccw else j]
		var p1: Vector2 = poly2D[j if ccw else i]
		var vf0: Vector3 = offset + basis * Vector3(p0.x, p0.y, hz)
		var vf1: Vector3 = offset + basis * Vector3(p1.x, p1.y, hz)
		var vb1: Vector3 = offset + basis * Vector3(p1.x, p1.y, -hz)
		var vb0: Vector3 = offset + basis * Vector3(p0.x, p0.y, -hz)
		var en: Vector3 = (vb0 - vf0).cross(vf1 - vf0)
		en = en.normalized() if en.length_squared() > 1e-6 else fN
		bufQuad(buf, vf0, vf1, vb1, vb0, en, color, dark)

func attachMacroBuf(parent: Node3D, nodeName: String, buf: MeshBuf, mat: Material, visEnd: float = 168.0) -> MeshInstance3D:
	if buf.count <= 0:
		return null
	var view: MeshInstance3D = MeshInstance3D.new()
	view.name = nodeName
	view.mesh = buf.finalize()
	view.material_override = mat
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.visibility_range_end = visEnd
	view.visibility_range_end_margin = 18.0
	parent.add_child(view)
	return view

func createMacroLabel(parent: Node3D, pos: Vector3, value: String, height: float, color: Color, useDisplay: bool = false, visEnd: float = 160.0, maxWidth: float = 0.0) -> Label3D:
	var lbl: Label3D = Label3D.new()
	lbl.font = MACRO_DISPLAY_FONT if useDisplay else MACRO_FONT
	lbl.text = value
	lbl.font_size = 76
	lbl.pixel_size = height / 76.0
	lbl.outline_size = 3 if useDisplay else 0
	lbl.outline_modulate = Color("25425f")
	lbl.modulate = color
	lbl.double_sided = true
	lbl.position = pos
	lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lbl.visibility_range_end = visEnd
	parent.add_child(lbl)
	if maxWidth > 0.0 and lbl.font != null:
		var textWidth: float = lbl.font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, lbl.font_size).x * lbl.pixel_size
		if textWidth > maxWidth:
			lbl.pixel_size *= maxWidth / textWidth
	return lbl

func isPlazaPointExcluded(ptXZ: Vector2, padRadius: float) -> bool:
	for zone: Dictionary in exclusions:
		var c: Vector2 = zone["center"] as Vector2
		var r: float = float(zone["radius"]) + padRadius
		if ptXZ.distance_squared_to(c) < r * r:
			return true
	return false

func overlapsPlazaMacro(ptXZ: Vector2, radius: float) -> bool:
	for rec: Dictionary in plazaMacroPlacements:
		var c: Vector2 = rec["center"] as Vector2
		var minSep: float = float(rec["radius"]) + radius + 0.65
		if ptXZ.distance_squared_to(c) < minSep * minSep:
			return true
	return false

func findPlazaMacroPlacement(time: float, preferredSide: float, footprintRadius: float, isTall: bool, minExtra: float = 0.0) -> Dictionary:
	var duration: float = float(level.get("duration"))
	var clampedT: float = clampf(time, 0.05, duration - 0.1)
	var routePt: Vector3 = level.call("routePosition", clampedT)
	var pPrev: Vector3 = level.call("routePosition", maxf(0.0, clampedT - 0.45))
	var pNext: Vector3 = level.call("routePosition", minf(duration, clampedT + 0.45))
	var fwd: Vector3 = pNext - pPrev
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3(1.0, 0.0, 1.0).normalized()
	var across: Vector3 = Vector3.UP.cross(fwd).normalized()
	var localHw: float = float(level.call("corridorHalfWidthAt", clampedT)) if level != null and level.has_method("corridorHalfWidthAt") else 1.45
	var deckY: float = roadDeckYAt(clampedT)
	var isFlush: bool = isFlushPlazaAt(clampedT)
	var stageTopY: float = (deckY - 0.0002) if isFlush else (deckY - PLAZA_STAGE_DROP)
	var edgeClear: float = (1.25 if isTall else 0.85) + minExtra
	var reqCenterDist: float = localHw + edgeClear + footprintRadius
	var extras: Array[float] = [0.0, 0.7, 1.5, 2.5, 3.8, 5.4, 7.2, 9.4, 12.0, 15.0, 18.5]
	var shifts: Array[float] = [0.0, 1.4, -1.4, 3.0, -3.0, 5.0, -5.0]
	var passCount: int = 3 if isFlush else 2
	for passIdx: int in range(passCount):
		var requireOnFlushFloor: bool = isFlush and passIdx == 0
		var relaxMacro: bool = (passIdx == 2) if isFlush else (passIdx == 1)
		for extra: float in extras:
			for shift: float in shifts:
				for side: float in [preferredSide, -preferredSide]:
					var dist: float = reqCenterDist + extra
					var cand: Vector3 = routePt + across * (side * dist) + fwd * shift
					if routeDistanceTo(cand) < reqCenterDist - 0.02:
						continue
					var candXZ: Vector2 = Vector2(cand.x, cand.z)
					if isPlazaPointExcluded(candXZ, footprintRadius * 0.72):
						continue
					if not relaxMacro and overlapsPlazaMacro(candXZ, footprintRadius):
						continue
					var floorSurf: Dictionary = level.call("floorSurfaceAt", Vector3(cand.x, deckY, cand.z)) as Dictionary
					var onFlushFloor: bool = not floorSurf.is_empty()
					if requireOnFlushFloor and not onFlushFloor:
						continue
					var candY: float = float(floorSurf["position"].y) if onFlushFloor else stageTopY
					plazaMacroPlacements.append({"center": candXZ, "radius": footprintRadius})
					# Face inward toward the road (+Z faces the corridor)
					var inwardDir: Vector3 = (-across * side).normalized()
					var facingBasis: Basis = Basis(Vector3.UP.cross(inwardDir).normalized(), Vector3.UP, inwardDir)
					return {
						"pos": Vector3(cand.x, candY, cand.z),
						"frame": Basis(across, Vector3.UP, fwd),
						"facing": facingBasis,
						"outwardDir": across * side,
						"side": side,
						"time": clampedT,
						"deckY": deckY,
						"stageTopY": candY,
						"onFlushFloor": onFlushFloor,
						"needsPier": isFlush and not onFlushFloor,
						"offset": dist,
					}
	# Guaranteed outer fallback strictly outside route + edgeClear + footprintRadius
	var fbDist: float = reqCenterDist + 8.0
	var fbCand: Vector3 = routePt + across * (preferredSide * fbDist)
	var fbInward: Vector3 = (-across * preferredSide).normalized()
	var fbSurf: Dictionary = level.call("floorSurfaceAt", Vector3(fbCand.x, deckY, fbCand.z)) as Dictionary
	var fbOnFloor: bool = not fbSurf.is_empty()
	var fbY: float = float(fbSurf["position"].y) if fbOnFloor else stageTopY
	plazaMacroPlacements.append({"center": Vector2(fbCand.x, fbCand.z), "radius": footprintRadius})
	return {
		"pos": Vector3(fbCand.x, fbY, fbCand.z),
		"frame": Basis(across, Vector3.UP, fwd),
		"facing": Basis(Vector3.UP.cross(fbInward).normalized(), Vector3.UP, fbInward),
		"outwardDir": across * preferredSide,
		"side": preferredSide,
		"time": clampedT,
		"deckY": deckY,
		"stageTopY": fbY,
		"onFlushFloor": fbOnFloor,
		"needsPier": isFlush and not fbOnFloor,
		"offset": fbDist,
	}

func registerPlazaMacro(group: Node3D, cue: Dictionary, macroName: String, placement: Dictionary, emode: String, motionType: String, animKind: String = "", animMeta: Dictionary = {}, skyHeight: float = 16.0, impactLead: float = 0.95) -> Node3D:
	var macroRoot: Node3D = Node3D.new()
	macroRoot.name = macroName
	var worldPos: Vector3 = placement["pos"] as Vector3
	macroRoot.position = worldPos - group.position
	macroRoot.basis = placement["facing"] as Basis
	group.add_child(macroRoot)
	var tSample: float = float(placement["time"])
	var sideSign: float = float(placement.get("side", 1.0))
	var outDir: Vector3 = placement.get("outwardDir", Vector3.RIGHT) as Vector3
	var fwdVec: Vector3 = (placement["frame"] as Basis).z
	fwdVec.y = 0.0
	fwdVec = fwdVec.normalized() if fwdVec.length_squared() > 0.0001 else Vector3.FORWARD
	var motion: Dictionary = {
		"type": motionType,
		"entranceMode": emode,
		"outwardDir": outDir,
		"outwardSign": sideSign,
		"forward": fwdVec,
		"skyHeight": skyHeight,
		"impactLead": impactLead,
		"overhead": false,
		"phase": fposmod(float(plazaMacroNodes.size()) * 0.731, TAU),
	}
	macroRoot.set_meta("time", tSample)
	macroRoot.set_meta("baseTransform", macroRoot.transform)
	macroRoot.set_meta("motion", motion)
	macroRoot.set_meta("entranceMode", emode)
	macroRoot.set_meta("animKind", animKind)
	macroRoot.set_meta("animMeta", animMeta)
	macroRoot.set_meta("plaza_macro", true)
	var grpMacros: Array = group.get_meta("macros") as Array
	grpMacros.append(macroRoot)
	plazaMacroNodes.append(macroRoot)
	entityRecords.append({
		"cueId": str(cue.get("id", "macro")),
		"kind": str(cue.get("kind", "macro")),
		"meaning": str(group.get("meaning") if group.has_meta("meaning") else macroName),
		"family": "plaza_macro",
		"role": "macro_vignette",
		"entranceMode": emode,
		"time": tSample,
		"sideOffset": float(placement.get("offset", 3.0)),
		"trimToRoute": false,
		"polygonCount": 1,
	})
	return macroRoot

# --- 7 Plaza Macro-Vignette Builders (Zero Gray Pads, Zero CollisionObject3D, Anchored at stageTopY = deckY - 0.65m) ---

func buildPlazaMacroForCue(group: Node3D, cue: Dictionary, plazaTheme: String) -> bool:
	var cueId: String = str(cue.get("id", ""))
	var kind: String = str(cue.get("kind", ""))
	# Keep plaza macro groups visible through their full plaza span for visual continuity
	var span: Vector2 = plazaSpanForTheme(plazaTheme)
	if span.y > span.x:
		group.set_meta("macroShowStart", maxf(0.0, span.x - 3.5))
		group.set_meta("macroShowEnd", span.y + 3.2)
	match plazaTheme:
		"boot":
			if cueId == "mv-01-protection":
				buildP1ChessAndTangramMonuments(group, cue, 0, 1, true)
			elif cueId == "mv-02-objects":
				buildP1ChessAndTangramMonuments(group, cue, 1, 8, false)
			elif cueId == "mv-03-database":
				buildP1DatabaseTowers(group, cue)
			return true
		"geometry":
			if cueId == "mv-09-points":
				buildP2VernierTowers(group, cue)
			elif cueId == "mv-10-circle":
				buildP2ProtractorAndTangents(group, cue)
			return true
		"garden":
			if cueId == "mv-22-eggplant":
				buildP3Verse1EggplantAndNutrients(group, cue)
			elif cueId == "mv-23-tomato":
				buildP3Verse2TomatoAndWaterGlass(group, cue)
			elif cueId == "mv-24-cupcat":
				buildP3Verse3TabbyCatAndLiked(group, cue)
			elif cueId == "mv-25-angel" or kind == "angel":
				group.set_meta("macroShowStart", 81.5)
				group.set_meta("macroShowEnd", 91.2)
				buildP3Verse4AngelObelisks(group, cue)
			return true
		"config":
			if cueId == "mv-26-gender":
				buildP4GenderColonnades(group, cue)
			elif cueId == "mv-27-gender":
				buildP4SundialObelisk(group, cue)
			elif cueId == "mv-28-crown":
				buildP4CrownChainArch(group, cue)
			return true
		"restore":
			if cueId == "mv-50-recovery":
				buildP6ClockDialAndRelayPylons(group, cue)
			elif cueId == "mv-51-recovery":
				buildP6RecoveryMonolithAndRewindHalo(group, cue)
			elif cueId == "mv-52-trap":
				buildP6SawtoothShutters(group, cue)
			return true
		"heart":
			if cueId == "mv-57-heart":
				buildP7CrystalShardsAndButtresses(group, cue)
			elif cueId == "mv-58-exit":
				buildP7FreedomDoorAndCageRuin(group, cue)
			elif cueId == "mv-59-heart":
				buildP7WireframeHeartWings(group, cue)
			return true
	if kind == "angel" or cueId == "mv-25-angel":
		group.set_meta("macroShowStart", 81.5)
		group.set_meta("macroShowEnd", 91.2)
		buildP3Verse4AngelObelisks(group, cue)
		return true
	return false

# P1_boot: 8 giant sky-dropping chess/tangram monuments (impact 3.97..7.19s, synced to PieceImpactRippleMM)
func buildP1ChessAndTangramMonuments(group: Node3D, cue: Dictionary, startIdx: int = 0, endIdx: int = 8, anchorOnGroup: bool = false) -> void:
	var darkSteel: Color = Color("223747")
	var slateCol: Color = Color("426278")
	var porcelain: Color = Color("eef1ec")
	var cyan: Color = Color("77d5d7")
	var gold: Color = Color("e2ad72")
	var beatTimes: Array[float] = [4.92, 5.38, 5.84, 6.30, 6.76, 7.22, 7.68, 8.14]
	for idx: int in range(startIdx, mini(endIdx, beatTimes.size())):
		var t: float = beatTimes[idx]
		var side: float = -1.0 if idx % 2 == 0 else 1.0
		var pl: Dictionary = findPlazaMacroPlacement(t, side, 1.65, true, 0.45)
		var impactTime: float = maxf(3.95, t - 0.95)
		var root: Node3D
		if anchorOnGroup:
			group.position = pl["pos"] as Vector3
			group.basis = pl["facing"] as Basis
			var gFwd: Vector3 = (pl["frame"] as Basis).z
			gFwd.y = 0.0
			gFwd = gFwd.normalized() if gFwd.length_squared() > 0.0001 else Vector3.FORWARD
			var gMotion: Dictionary = {
				"type": "drop",
				"entranceMode": "sky_drop",
				"outwardDir": pl.get("outwardDir", Vector3.RIGHT) as Vector3,
				"outwardSign": float(pl.get("side", 1.0)),
				"forward": gFwd,
				"skyHeight": 16.0,
				"impactLead": 0.95,
				"overhead": false,
				"phase": 0.0,
			}
			group.set_meta("time", t)
			group.set_meta("baseTransform", group.transform)
			group.set_meta("motion", gMotion)
			group.set_meta("entranceMode", "sky_drop")
			group.set_meta("animKind", "p1_piece")
			group.set_meta("animMeta", {"impactTime": impactTime})
			group.set_meta("plaza_macro", true)
			group.set_meta("macroIsGroup", true)
			plazaMacroNodes.append(group)
			entityRecords.append({
				"cueId": str(cue.get("id", "macro")),
				"kind": "objects",
				"meaning": "Sky-dropping P1 chess/tangram hero monument",
				"family": "plaza_macro",
				"role": "macro_vignette",
				"entranceMode": "sky_drop",
				"time": t,
				"sideOffset": float(pl.get("offset", 3.0)),
				"trimToRoute": false,
				"polygonCount": 1,
			})
			root = group
		else:
			root = registerPlazaMacro(group, cue, "P1_Monument_%02d" % idx, pl, "sky_drop", "drop", "p1_piece", {"impactTime": impactTime}, 16.0, 0.95)
		var solid: MeshBuf = MeshBuf.new()
		var glow: MeshBuf = MeshBuf.new()
		match idx % 4:
			0: # Giant Rook / Castle Tower (4.6m)
				bufPrism3D(solid, Vector3.ZERO, 1.38, 1.18, 0.58, 8, darkSteel)
				bufPrism3D(solid, Vector3(0.0, 0.58, 0.0), 1.02, 0.78, 2.85, 8, porcelain)
				bufPrism3D(solid, Vector3(0.0, 3.43, 0.0), 1.14, 1.18, 0.48, 8, slateCol)
				for m: int in range(4):
					var ang: float = float(m) * PI * 0.5 + PI * 0.25
					bufBox(solid, Vector3(cos(ang) * 0.82, 4.24, sin(ang) * 0.82), Vector3(0.42, 0.66, 0.42), porcelain)
				bufRing3D(glow, Vector3(0.0, 3.46, 0.0), 1.18, 0.09, 16, cyan)
				bufRing3D(glow, Vector3(0.0, 0.60, 0.0), 1.24, 0.08, 16, gold)
			1: # Sculptural Tangram Polyhedron Monument (4.3m)
				bufBox(solid, Vector3(0.0, 0.24, 0.0), Vector3(2.4, 0.48, 1.6), darkSteel)
				var triA: PackedVector2Array = PackedVector2Array([Vector2(-1.15, 0.0), Vector2(1.05, 0.0), Vector2(-0.85, 3.75)])
				var triB: PackedVector2Array = PackedVector2Array([Vector2(-0.15, 0.0), Vector2(1.25, 0.0), Vector2(1.25, 2.75)])
				bufFlatPoly(solid, triA, 0.48, cyan, Basis(Vector3.UP, deg_to_rad(14.0)), Vector3(-0.15, 0.48, 0.15))
				bufFlatPoly(solid, triB, 0.42, gold, Basis(Vector3.UP, deg_to_rad(-18.0)), Vector3(0.22, 0.48, -0.22))
				bufBox(solid, Vector3(0.15, 2.55, 0.35), Vector3(0.95, 0.95, 0.45), porcelain, Basis(Vector3.FORWARD, PI * 0.25))
				bufBeam(glow, Vector3(-0.98, 4.22, 0.15), Vector3(1.18, 3.20, -0.20), 0.08, porcelain)
			2: # Bishop / Miter Spire (4.7m)
				bufPrism3D(solid, Vector3.ZERO, 1.32, 1.05, 0.55, 10, darkSteel)
				bufPrism3D(solid, Vector3(0.0, 0.55, 0.0), 0.88, 0.48, 2.65, 10, slateCol)
				bufPrism3D(solid, Vector3(0.0, 3.20, 0.0), 0.72, 0.18, 1.35, 8, porcelain)
				bufRing3D(glow, Vector3(0.0, 3.18, 0.0), 0.92, 0.10, 14, gold)
				bufBox(glow, Vector3(0.0, 4.65, 0.0), Vector3(0.26, 0.26, 0.26), cyan, Basis(Vector3.UP, PI * 0.25))
			_: # Angular Origami Chess Knight Silhouette (4.1m)
				bufPrism3D(solid, Vector3.ZERO, 1.35, 1.15, 0.52, 6, darkSteel)
				var knightPoly: PackedVector2Array = PackedVector2Array([
					Vector2(-0.95, 0.0), Vector2(0.95, 0.0), Vector2(0.85, 1.65),
					Vector2(1.15, 2.55), Vector2(0.45, 3.55), Vector2(-0.25, 3.35),
					Vector2(-1.18, 2.65), Vector2(-0.95, 2.15), Vector2(-0.35, 2.10),
					Vector2(-0.65, 1.25)
				])
				bufFlatPoly(solid, knightPoly, 0.72, porcelain, Basis.IDENTITY, Vector3(0.0, 0.52, 0.0))
				bufBox(glow, Vector3(-0.42, 3.12, 0.39), Vector3(0.18, 0.14, 0.08), cyan)
				bufBox(glow, Vector3(-0.42, 3.12, -0.39), Vector3(0.18, 0.14, 0.08), cyan)
				bufRing3D(glow, Vector3(0.0, 0.54, 0.0), 1.20, 0.08, 12, cyan)
		attachMacroBuf(root, "Solid", solid, vertexMaterial, 165.0)
		attachMacroBuf(root, "Glow", glow, plazaGlowMaterial, 165.0)
		p1DropImpacts.append({
			"pos": pl["pos"] as Vector3,
			"impactTime": impactTime,
			"radius": 3.8 + float(idx % 3) * 0.45,
		})

# P1_boot: 2 giant 5.6m stacked cylinder database towers (7.8-10.4s, PV sheet-01)
func buildP1DatabaseTowers(group: Node3D, cue: Dictionary) -> void:
	var darkSteel: Color = Color("253748")
	var cyan: Color = Color("77d5d7")
	var porcelain: Color = Color("edf2f5")
	var gold: Color = Color("e2ad72")
	var specs: Array[Dictionary] = [{"t": 8.45, "side": -1.0}, {"t": 9.90, "side": 1.0}]
	for idx: int in range(specs.size()):
		var sp: Dictionary = specs[idx]
		var pl: Dictionary = findPlazaMacroPlacement(float(sp["t"]), float(sp["side"]), 2.25, true, 0.65)
		var root: Node3D = registerPlazaMacro(group, cue, "P1_DatabaseTower_%d" % idx, pl, "void_materialize", "pulse", "p1_db", {"index": idx})
		var solid: MeshBuf = MeshBuf.new()
		var glow: MeshBuf = MeshBuf.new()
		for tier: int in range(4):
			var baseY: float = float(tier) * 1.38
			bufPrism3D(solid, Vector3(0.0, baseY, 0.0), 2.05, 2.05, 0.96, 16, porcelain if tier % 2 == 0 else darkSteel)
			bufPrism3D(solid, Vector3(0.0, baseY + 0.96, 0.0), 1.62, 1.62, 0.42, 16, darkSteel)
			bufRing3D(glow, Vector3(0.0, baseY + 1.16, 0.0), 1.88, 0.09, 20, cyan)
		bufPrism3D(solid, Vector3.UP * 5.52, 1.47, 1.29, 0.14, 16, darkSteel.lightened(0.10))
		bufRing3D(glow, Vector3.UP * 5.68, 1.13, 0.085, 24, cyan)
		bufPrism3D(glow, Vector3.UP * 5.66, 0.48, 0.39, 0.10, 6, gold)
		for rodIdx: int in range(3):
			var ang: float = float(rodIdx) * TAU / 3.0 + 0.35
			var rx: float = cos(ang) * 2.18
			var rz: float = sin(ang) * 2.18
			bufBeam(solid, Vector3(rx, 0.0, rz), Vector3(rx, 5.55, rz), 0.16, gold)
			bufBox(glow, Vector3(rx, 5.65, rz), Vector3(0.28, 0.28, 0.28), cyan)
		attachMacroBuf(root, "Solid", solid, vertexMaterial, 165.0)
		attachMacroBuf(root, "Glow", glow, plazaGlowMaterial, 165.0)

# P2_geometry: 2 giant 6.4m XYZ 3D vernier caliper towers + 18m semi-sunken cyan-gold protractor
func buildP2VernierTowers(group: Node3D, cue: Dictionary) -> void:
	var navy: Color = Color("24425e")
	var steel: Color = Color("3a5878")
	var porcelain: Color = Color("eef2f8")
	var cyan: Color = Color("7dd9ec")
	var gold: Color = Color("edc180")
	var crimson: Color = Color("e18572")
	var green: Color = Color("70b5a4")
	var specs: Array[Dictionary] = [{"t": 30.8, "side": -1.0}, {"t": 33.1, "side": 1.0}]
	for idx: int in range(specs.size()):
		var sp: Dictionary = specs[idx]
		var pl: Dictionary = findPlazaMacroPlacement(float(sp["t"]), float(sp["side"]), 2.15, true, 0.6)
		var root: Node3D = registerPlazaMacro(group, cue, "P2_VernierTower_%d" % idx, pl, "compass_sweep", "pulse")
		var solid: MeshBuf = MeshBuf.new()
		var glow: MeshBuf = MeshBuf.new()
		bufBox(solid, Vector3(0.0, 0.35, 0.0), Vector3(3.4, 0.70, 2.2), navy)
		bufBox(solid, Vector3(-0.95, 3.35, 0.0), Vector3(0.55, 6.2, 0.65), steel)
		bufBox(solid, Vector3(0.95, 3.10, 0.0), Vector3(0.45, 5.7, 0.55), navy)
		# Vernier jaws & graduated ticks
		bufBox(solid, Vector3(0.10, 4.95, 0.0), Vector3(2.85, 0.42, 0.52), porcelain)
		bufBox(solid, Vector3(0.35, 2.35, 0.0), Vector3(2.35, 0.36, 0.44), gold)
		for tick: int in range(10):
			var ty: float = 0.95 + float(tick) * 0.50
			bufBox(glow, Vector3(-0.62, ty, 0.34), Vector3(0.38 if tick % 2 == 0 else 0.22, 0.06, 0.06), gold if tick % 2 == 0 else cyan)
		bufRing3D(solid, Vector3(0.0, 6.35, 0.0), 1.19, 0.15, 24, gold)
		bufRing3D(glow, Vector3(0.0, 6.39, 0.0), 0.83, 0.055, 24, cyan)
		# Bold XYZ 3D axis reticle at crown
		bufBeam(glow, Vector3(-1.45, 6.35, 0.0), Vector3(1.45, 6.35, 0.0), 0.12, crimson)
		bufBeam(glow, Vector3(0.0, 5.35, 0.0), Vector3(0.0, 7.45, 0.0), 0.12, green)
		bufBeam(glow, Vector3(0.0, 6.35, -1.35), Vector3(0.0, 6.35, 1.35), 0.12, cyan)
		attachMacroBuf(root, "Solid", solid, vertexMaterial, 168.0)
		attachMacroBuf(root, "Glow", glow, plazaGlowMaterial, 168.0)

func buildP2ProtractorAndTangents(group: Node3D, cue: Dictionary) -> void:
	var navy: Color = Color("24425e")
	var porcelain: Color = Color("eef2f8")
	var cyan: Color = Color("7dd9ec")
	var gold: Color = Color("edc180")
	# 18m diameter semi-sunken cyan-gold protractor half-ring on outer arc
	var plArc: Dictionary = findPlazaMacroPlacement(35.1, -1.0, 3.2, true, 1.2)
	var arcRoot: Node3D = registerPlazaMacro(group, cue, "P2_GiantProtractor18m", plArc, "compass_sweep", "spin", "p2_protractor")
	var solid: MeshBuf = MeshBuf.new()
	var glow: MeshBuf = MeshBuf.new()
	var tiltB: Basis = Basis(Vector3.RIGHT, deg_to_rad(-18.0))
	bufRing3D(solid, Vector3(0.0, 0.15, 0.0), 9.0, 0.55, 24, navy, true, 0.0, PI, tiltB)
	bufRing3D(glow, Vector3(0.0, 0.15, 0.0), 8.65, 0.18, 24, cyan, true, 0.0, PI, tiltB)
	bufRing3D(glow, Vector3(0.0, 0.15, 0.0), 6.20, 0.14, 18, gold, true, 0.06, PI - 0.06, tiltB)
	bufBeam(solid, Vector3(-9.2, 0.25, 0.0), Vector3(9.2, 0.25, 0.0), 0.42, porcelain)
	for tick: int in range(13):
		var a: float = float(tick) * PI / 12.0
		var rIn: float = 7.45 if tick % 3 == 0 else 8.05
		var pIn: Vector3 = tiltB * Vector3(cos(a) * rIn, sin(a) * rIn, 0.0)
		var pOut: Vector3 = tiltB * Vector3(cos(a) * 9.35, sin(a) * 9.35, 0.0)
		bufBeam(glow, Vector3(0.0, 0.15, 0.0) + pIn, Vector3(0.0, 0.15, 0.0) + pOut, 0.16 if tick % 3 == 0 else 0.09, gold if tick % 3 == 0 else cyan)
	attachMacroBuf(arcRoot, "Solid", solid, vertexMaterial, 185.0)
	attachMacroBuf(arcRoot, "Glow", glow, plazaGlowMaterial, 185.0)
	var needlePivot: Node3D = Node3D.new()
	needlePivot.name = "ProtractorNeedle"
	needlePivot.position = Vector3(0.0, 0.25, 0.25)
	arcRoot.add_child(needlePivot)
	var nb: MeshBuf = MeshBuf.new()
	bufBeam(nb, Vector3.ZERO, Vector3(0.0, 8.4, 0.0), 0.18, gold)
	attachMacroBuf(needlePivot, "Needle", nb, plazaGlowMaterial, 180.0)
	arcRoot.set_meta("animMeta", {"needle": needlePivot})

	# 2 sculptural tangent frame pylons closing P2
	for side: float in [-1.0, 1.0]:
		var plT: Dictionary = findPlazaMacroPlacement(36.6, side, 1.55, true, 0.5)
		var tRoot: Node3D = registerPlazaMacro(group, cue, "P2_TangentPylon_%s" % ("L" if side < 0.0 else "R"), plT, "rail_snap", "pulse")
		var sb: MeshBuf = MeshBuf.new()
		var gb: MeshBuf = MeshBuf.new()
		bufBox(sb, Vector3(0.0, 2.6, 0.0), Vector3(0.55, 5.2, 0.55), navy)
		bufBeam(sb, Vector3(-1.35, 1.4, 0.0), Vector3(1.35, 4.8, 0.0), 0.24, porcelain)
		bufRing3D(gb, Vector3(0.0, 3.1, 0.0), 1.45, 0.10, 16, cyan, true)
		bufBeam(gb, Vector3(-1.45, 4.55, 0.0), Vector3(1.45, 4.55, 0.0), 0.12, gold)
		attachMacroBuf(tRoot, "Solid", sb, vertexMaterial, 165.0)
		attachMacroBuf(tRoot, "Glow", gb, plazaGlowMaterial, 165.0)

# P3_garden V1: 7.5m Retro Vector Popup Window + 5.8m Tilted Deep-Purple Eggplant + Trio of Translucent Nutrient Scale Columns
func buildP3Verse1EggplantAndNutrients(group: Node3D, cue: Dictionary) -> void:
	var charcoal: Color = Color("756576")
	var paper: Color = Color("f6f2e8")
	var purpleDeep: Color = Color("715181")
	var purpleBright: Color = Color("ac80b8")
	var emerald: Color = Color("488674")
	var gold: Color = Color("dfb450")
	var crimson: Color = Color("e22c40")
	var cyan: Color = Color("42ccd8")

	# LEFT: 7.5m tall retro vector popup window frame + 5.8m tilted low-poly eggplant
	var plEgg: Dictionary = findPlazaMacroPlacement(76.1, -1.0, 2.45, true, 0.75)
	var eggRoot: Node3D = registerPlazaMacro(group, cue, "P3_EggplantPopupMonument", plEgg, "hinge_unfold", "grow", "p3_eggplant")
	var solid: MeshBuf = MeshBuf.new()
	var glow: MeshBuf = MeshBuf.new()
	# Thin steel retro popup window frame (5.8m wide x 7.5m tall)
	var fw: float = 5.8
	var fh: float = 7.5
	bufBox(solid, Vector3(0.0, 0.14, 0.0), Vector3(fw + 0.35, 0.28, 1.10), charcoal)
	bufBeam(solid, Vector3(-fw * 0.5, 0.2, 0.0), Vector3(-fw * 0.5, fh, 0.0), 0.20, charcoal)
	bufBeam(solid, Vector3(fw * 0.5, 0.2, 0.0), Vector3(fw * 0.5, fh, 0.0), 0.20, charcoal)
	bufBeam(solid, Vector3(-fw * 0.5, fh, 0.0), Vector3(fw * 0.5, fh, 0.0), 0.22, charcoal)
	bufBeam(solid, Vector3(-fw * 0.5, fh - 0.78, 0.0), Vector3(fw * 0.5, fh - 0.78, 0.0), 0.14, charcoal)
	bufBox(solid, Vector3(0.0, fh - 0.39, -0.05), Vector3(fw - 0.24, 0.64, 0.08), paper)
	# Retro window control dots [-][[]][x]
	bufBox(glow, Vector3(fw * 0.5 - 0.55, fh - 0.39, 0.06), Vector3(0.24, 0.24, 0.10), crimson)
	bufBox(glow, Vector3(fw * 0.5 - 0.98, fh - 0.39, 0.06), Vector3(0.24, 0.24, 0.10), gold)
	bufBox(glow, Vector3(fw * 0.5 - 1.41, fh - 0.39, 0.06), Vector3(0.24, 0.24, 0.10), cyan)
	# 5.8m Giant Tilted Low-Poly Deep-Purple Eggplant suspended inside window
	var eggTilt: Basis = Basis(Vector3.FORWARD, deg_to_rad(-21.0)) * Basis(Vector3.UP, deg_to_rad(18.0))
	var eggBase: Vector3 = Vector3(-0.35, 0.85, 0.12)
	bufPrism3D(solid, eggBase, 0.92, 1.48, 1.65, 8, purpleDeep, eggTilt)
	bufPrism3D(solid, eggBase + eggTilt * Vector3(0.0, 1.65, 0.0), 1.48, 1.18, 1.85, 8, purpleBright, eggTilt)
	bufPrism3D(solid, eggBase + eggTilt * Vector3(0.0, 3.50, 0.0), 1.18, 0.58, 1.35, 8, purpleDeep, eggTilt)
	# Origami green calyx petals + curved stem
	var calyxPos: Vector3 = eggBase + eggTilt * Vector3(0.0, 4.78, 0.0)
	for petal: int in range(5):
		var pa: float = float(petal) * TAU / 5.0
		var pBasis: Basis = eggTilt * Basis(Vector3.UP, pa) * Basis(Vector3.RIGHT, deg_to_rad(42.0))
		var leafPoly: PackedVector2Array = PackedVector2Array([Vector2(-0.36, 0.0), Vector2(0.36, 0.0), Vector2(0.0, 1.25)])
		bufFlatPoly(solid, leafPoly, 0.12, emerald, pBasis, calyxPos)
	bufBeam(solid, calyxPos, calyxPos + eggTilt * Vector3(0.45, 1.10, 0.0), 0.22, emerald)
	# 3 fine gold telemetry data leader lines pointing toward the elevated track (+Z)
	for lIdx: int in range(3):
		var ly: float = 1.6 + float(lIdx) * 1.65
		bufBeam(glow, Vector3(0.85, ly, 0.45), Vector3(1.85, ly - 0.35, 2.35), 0.055, gold)
		bufBox(glow, Vector3(1.85, ly - 0.35, 2.35), Vector3(0.18, 0.18, 0.18), gold)
	attachMacroBuf(eggRoot, "Solid", solid, vertexMaterial, 170.0)
	attachMacroBuf(eggRoot, "Glow", glow, plazaGlowMaterial, 170.0)
	# 0.18s crimson invert-flash overlay frame (PV homage @ 76.70s)
	var flashBuf: MeshBuf = MeshBuf.new()
	bufBeam(flashBuf, Vector3(-fw * 0.5, 0.2, 0.12), Vector3(-fw * 0.5, fh, 0.12), 0.28, crimson)
	bufBeam(flashBuf, Vector3(fw * 0.5, 0.2, 0.12), Vector3(fw * 0.5, fh, 0.12), 0.28, crimson)
	bufBeam(flashBuf, Vector3(-fw * 0.5, fh, 0.12), Vector3(fw * 0.5, fh, 0.12), 0.28, crimson)
	bufBox(flashBuf, Vector3(0.0, fh * 0.5, -0.14), Vector3(fw - 0.3, fh - 0.4, 0.06), crimson)
	var flashView: MeshInstance3D = attachMacroBuf(eggRoot, "CrimsonFlash", flashBuf, plazaGlowMaterial, 165.0)
	if flashView != null:
		flashView.visible = false
	eggRoot.set_meta("animMeta", {"flash": flashView})

	# RIGHT: 3 staggered translucent nutrient scale glass columns (3.2m / 4.6m / 6.0m)
	var plNut: Dictionary = findPlazaMacroPlacement(76.6, 1.0, 2.15, true, 0.55)
	var nutRoot: Node3D = registerPlazaMacro(group, cue, "P3_NutrientGlassColumns", plNut, "hinge_unfold", "grow", "p3_nutrients")
	var nSolid: MeshBuf = MeshBuf.new()
	var nGlass: MeshBuf = MeshBuf.new()
	var heights: Array[float] = [3.2, 4.6, 6.0]
	var xOffs: Array[float] = [-1.65, 0.0, 1.65]
	var liqCols: Array[Color] = [Color("39b872"), Color("e8b24c"), Color("56d496")]
	var liquidNodes: Array[Node3D] = []
	bufBox(nSolid, Vector3(0.0, 0.16, 0.0), Vector3(4.6, 0.32, 1.6), charcoal)
	for cIdx: int in range(3):
		var colH: float = heights[cIdx]
		var cx: float = xOffs[cIdx]
		bufPrism3D(nSolid, Vector3(cx, 0.32, 0.0), 0.64, 0.64, 0.20, 10, charcoal)
		bufPrism3D(nSolid, Vector3(cx, 0.32 + colH, 0.0), 0.66, 0.66, 0.22, 10, gold)
		bufPrism3D(nGlass, Vector3(cx, 0.52, 0.0), 0.56, 0.56, colH - 0.20, 12, Color(0.95, 0.96, 0.92, 0.34))
		for tick: int in range(5):
			var ty: float = 0.72 + float(tick) * (colH - 0.6) / 4.0
			bufBox(nSolid, Vector3(cx, ty, 0.58), Vector3(0.45, 0.05, 0.04), gold)
		var liqPivot: Node3D = Node3D.new()
		liqPivot.name = "LiquidCore_%d" % cIdx
		liqPivot.position = Vector3(cx, 0.54, 0.0)
		nutRoot.add_child(liqPivot)
		var lb: MeshBuf = MeshBuf.new()
		bufPrism3D(lb, Vector3.ZERO, 0.44, 0.44, colH - 0.32, 10, liqCols[cIdx])
		attachMacroBuf(liqPivot, "CoreMesh", lb, plazaGlowMaterial, 165.0)
		liquidNodes.append(liqPivot)
	attachMacroBuf(nutRoot, "Solid", nSolid, vertexMaterial, 165.0)
	attachMacroBuf(nutRoot, "Glass", nGlass, plazaGlassMaterial, 165.0)
	nutRoot.set_meta("animMeta", {"liquids": liquidNodes})

# P3_garden V2: 4.8m Geometric Sliced Red Tomato + 6.8m Polka-Dot Glass Water Tumbler Tower
func buildP3Verse2TomatoAndWaterGlass(group: Node3D, cue: Dictionary) -> void:
	var charcoal: Color = Color("8c6758")
	var tomRed: Color = Color("e65750")
	var tomSlice: Color = Color("f9967c")
	var seedCream: Color = Color("f7ecd2")
	var emerald: Color = Color("488674")
	var porcelain: Color = Color("f8f5ee")
	var amber: Color = Color("eab057")
	var gold: Color = Color("f2cb62")

	# RIGHT: 4.8m Giant Geometric Sliced Red Tomato + 5 blooming origami calyx leaves
	var plTom: Dictionary = findPlazaMacroPlacement(79.1, 1.0, 2.35, true, 0.65)
	var tomRoot: Node3D = registerPlazaMacro(group, cue, "P3_GeometricTomatoMonument", plTom, "hinge_unfold", "grow", "p3_tomato")
	var tSolid: MeshBuf = MeshBuf.new()
	bufPrism3D(tSolid, Vector3.ZERO, 1.75, 1.55, 0.36, 10, charcoal)
	# Faceted oblate red tomato body with crisp geometric cross-section slice
	bufPrism3D(tSolid, Vector3(0.0, 0.36, 0.0), 1.45, 2.25, 1.55, 10, tomRed)
	bufPrism3D(tSolid, Vector3(0.0, 1.91, 0.0), 2.25, 2.05, 1.45, 10, tomRed.lightened(0.06))
	bufPrism3D(tSolid, Vector3(0.0, 3.36, 0.0), 2.05, 1.15, 0.95, 10, tomRed)
	# Geometric diagonal cutaway slice plate on front face
	var sliceBasis: Basis = Basis(Vector3.RIGHT, deg_to_rad(-24.0))
	bufPrism3D(tSolid, Vector3(0.0, 2.05, 1.42), 1.55, 1.55, 0.16, 10, tomSlice, sliceBasis * Basis(Vector3.RIGHT, PI * 0.5))
	for chamber: int in range(5):
		var ca: float = float(chamber) * TAU / 5.0
		bufBox(tSolid, Vector3(cos(ca) * 0.72, 2.05 + sin(ca) * 0.68, 1.56), Vector3(0.42, 0.22, 0.14), seedCream, Basis(Vector3.FORWARD, ca))
	attachMacroBuf(tomRoot, "Solid", tSolid, vertexMaterial, 168.0)
	# 5 blooming origami green calyx petals (bloom 90 deg at 78.2s)
	var calyxLeaves: Array[Node3D] = []
	for lIdx: int in range(5):
		var a: float = float(lIdx) * TAU / 5.0
		var leafPivot: Node3D = Node3D.new()
		leafPivot.position = Vector3(0.0, 4.30, 0.0)
		leafPivot.rotation.y = a
		tomRoot.add_child(leafPivot)
		var lb: MeshBuf = MeshBuf.new()
		var leafPoly: PackedVector2Array = PackedVector2Array([Vector2(0.0, -0.15), Vector2(0.54, 0.67), Vector2(0.0, 1.95), Vector2(-0.54, 0.67)])
		bufFlatPoly(lb, leafPoly, 0.14, emerald, Basis(Vector3.RIGHT, deg_to_rad(15.0)), Vector3(0.0, 0.0, 0.25))
		attachMacroBuf(leafPivot, "Leaf_%d" % lIdx, lb, vertexMaterial, 165.0)
		calyxLeaves.append(leafPivot)
	tomRoot.set_meta("animMeta", {"leaves": calyxLeaves})

	# LEFT: 6.8m White Polka-Dot Glass Water Tumbler Tower + Amber Core + Gold Drip Beam + 3 Rising Bubble Rings (PV sheet-07)
	var plGlass: Dictionary = findPlazaMacroPlacement(79.35, -1.0, 2.25, true, 0.75)
	var glassRoot: Node3D = registerPlazaMacro(group, cue, "P3_PolkaDotWaterGlassTower", plGlass, "sky_drop", "bob", "p3_waterglass", {}, 11.5, 0.90)
	var gSolid: MeshBuf = MeshBuf.new()
	var gGlass: MeshBuf = MeshBuf.new()
	var gGlow: MeshBuf = MeshBuf.new()
	# Frosted glass outer tumbler (6.8m tall)
	bufPrism3D(gSolid, Vector3.ZERO, 1.58, 1.58, 0.32, 14, porcelain)
	bufPrism3D(gGlass, Vector3(0.0, 0.32, 0.0), 1.46, 1.88, 6.48, 16, Color(0.97, 0.96, 0.94, 0.38))
	bufRing3D(gSolid, Vector3(0.0, 6.80, 0.0), 1.88, 0.14, 20, porcelain)
	# Deep amber luminous liquid core inside
	bufPrism3D(gGlass, Vector3(0.0, 0.52, 0.0), 1.24, 1.56, 4.85, 14, Color(amber.r, amber.g, amber.b, 0.78))
	# Crisp porcelain-white polka dots wrapping the tumbler exterior
	for row: int in range(5):
		var yDot: float = 1.15 + float(row) * 1.18
		var rDot: float = lerpf(1.52, 1.86, (yDot - 0.32) / 6.48)
		for colIdx: int in range(8):
			var ang: float = float(colIdx) * TAU / 8.0 + float(row % 2) * (PI / 8.0)
			var dotPos: Vector3 = Vector3(cos(ang) * rDot, yDot, sin(ang) * rDot)
			var dotBasis: Basis = Basis(Vector3.UP, -ang + PI * 0.5)
			bufPrism3D(gSolid, dotPos, 0.18, 0.18, 0.08, 8, porcelain, dotBasis * Basis(Vector3.RIGHT, PI * 0.5))
	# Overhead golden drip beam from +11m into tumbler mouth
	bufBeam(gGlow, Vector3(0.0, 5.4, 0.0), Vector3(0.0, 11.4, 0.0), 0.14, gold)
	bufRing3D(gGlow, Vector3(0.0, 5.42, 0.0), 0.85, 0.09, 16, gold)
	attachMacroBuf(glassRoot, "Solid", gSolid, vertexMaterial, 170.0)
	attachMacroBuf(glassRoot, "Glass", gGlass, plazaGlassMaterial, 170.0)
	attachMacroBuf(glassRoot, "Glow", gGlow, plazaGlowMaterial, 170.0)
	# 3 giant porcelain-white floating bubble rings rising above rim
	var bubbles: Array[Node3D] = []
	for bIdx: int in range(3):
		var bNode: Node3D = Node3D.new()
		bNode.name = "BubbleRing_%d" % bIdx
		bNode.position = Vector3(0.0, 7.2 + float(bIdx) * 1.1, 0.0)
		glassRoot.add_child(bNode)
		var bb: MeshBuf = MeshBuf.new()
		bufRing3D(bb, Vector3.ZERO, 0.72 + float(bIdx) * 0.24, 0.13, 18, porcelain)
		attachMacroBuf(bNode, "Ring", bb, plazaGlowMaterial, 165.0)
		bubbles.append(bNode)
	glassRoot.set_meta("animMeta", {"bubbles": bubbles})

# P3_garden V3: 3 Stop-Motion Cat-Walk Silhouette Plates + 5.5m Seated Origami Tabby Cat + [You liked this.] Relief Monument
func buildP3Verse3TabbyCatAndLiked(group: Node3D, cue: Dictionary) -> void:
	var charcoal: Color = Color("594750")
	var tabbyStripe: Color = Color("997267")
	var cream: Color = Color("f4efe3")
	var amberEye: Color = Color("f7ba42")
	var gold: Color = Color("e8bf5a")
	var slate: Color = Color("3a4252")

	# LEFT: 3 Sequential 4.6m Stop-Motion Cat-Walk Charcoal Silhouette Plates (Stepping -> Stretching -> Settling)
	var plateTimes: Array[float] = [83.55, 84.45, 85.35]
	var catPoses: Array[PackedVector2Array] = [
		# Pose 0: Stepping forward
		PackedVector2Array([Vector2(-1.4, 0.0), Vector2(-0.9, 0.0), Vector2(-0.6, 1.5), Vector2(0.5, 1.5), Vector2(1.0, 0.0), Vector2(1.45, 0.0), Vector2(1.15, 2.0), Vector2(1.75, 2.75), Vector2(1.55, 3.65), Vector2(1.15, 3.25), Vector2(0.85, 3.70), Vector2(0.65, 2.85), Vector2(-0.95, 2.55), Vector2(-1.75, 3.75), Vector2(-2.05, 3.55), Vector2(-1.35, 2.05)]),
		# Pose 1: Stretching arch
		PackedVector2Array([Vector2(-1.55, 0.0), Vector2(-1.05, 0.0), Vector2(-0.75, 1.95), Vector2(0.35, 2.35), Vector2(1.15, 0.0), Vector2(1.60, 0.0), Vector2(1.35, 1.55), Vector2(1.85, 2.10), Vector2(1.65, 2.95), Vector2(1.25, 2.55), Vector2(0.95, 3.00), Vector2(0.55, 2.95), Vector2(-0.85, 3.25), Vector2(-1.45, 4.15), Vector2(-1.82, 3.95), Vector2(-1.25, 2.25)]),
		# Pose 2: Settling poised
		PackedVector2Array([Vector2(-1.15, 0.0), Vector2(1.10, 0.0), Vector2(1.25, 1.65), Vector2(1.05, 2.85), Vector2(0.85, 3.95), Vector2(0.35, 3.45), Vector2(-0.15, 3.95), Vector2(-0.45, 2.85), Vector2(-1.05, 1.75), Vector2(-1.75, 2.65), Vector2(-2.05, 2.35), Vector2(-1.35, 1.15)])
	]
	for pIdx: int in range(3):
		var plP: Dictionary = findPlazaMacroPlacement(plateTimes[pIdx], -1.0, 1.55, true, 0.45)
		var pRoot: Node3D = registerPlazaMacro(group, cue, "P3_CatWalkPlate_%d" % pIdx, plP, "hinge_unfold", "bob")
		var pb: MeshBuf = MeshBuf.new()
		var pGlow: MeshBuf = MeshBuf.new()
		bufBox(pb, Vector3(0.0, 0.12, 0.0), Vector3(3.8, 0.24, 0.45), cream)
		bufFlatPoly(pb, catPoses[pIdx], 0.14, charcoal, Basis.IDENTITY, Vector3(0.0, 0.24, 0.0))
		# Thin graphic editorial backing frame (4.6m tall)
		bufBeam(pb, Vector3(-2.15, 0.24, -0.14), Vector3(-2.15, 4.60, -0.14), 0.09, charcoal)
		bufBeam(pb, Vector3(2.15, 0.24, -0.14), Vector3(2.15, 4.60, -0.14), 0.09, charcoal)
		bufBeam(pGlow, Vector3(-2.15, 4.60, -0.14), Vector3(2.15, 4.60, -0.14), 0.09, gold)
		attachMacroBuf(pRoot, "Solid", pb, vertexMaterial, 168.0)
		attachMacroBuf(pRoot, "Glow", pGlow, plazaGlowMaterial, 168.0)

	# RIGHT: 5.5m Hero Seated Origami Tabby Cat Sculpture + Glowing Amber Eyes + Vibrating Tail + 3 Golden Purr Arcs
	var plCat: Dictionary = findPlazaMacroPlacement(83.65, 1.0, 2.35, true, 0.70)
	var catRoot: Node3D = registerPlazaMacro(group, cue, "P3_OrigamiTabbyCatHero", plCat, "hinge_unfold", "bob", "p3_tabby_cat")
	var cSolid: MeshBuf = MeshBuf.new()
	var cGlow: MeshBuf = MeshBuf.new()
	# Sculpted origami seated torso & haunches (5.5m total height)
	bufPrism3D(cSolid, Vector3.ZERO, 1.78, 1.38, 2.35, 6, charcoal)
	bufPrism3D(cSolid, Vector3(0.0, 2.35, 0.15), 1.32, 0.92, 1.35, 6, tabbyStripe)
	# Cream origami chest diamond
	var chestPoly: PackedVector2Array = PackedVector2Array([Vector2(0.0, 0.55), Vector2(0.75, 1.85), Vector2(0.0, 3.10), Vector2(-0.75, 1.85)])
	bufFlatPoly(cSolid, chestPoly, 0.18, cream, Basis.IDENTITY, Vector3(0.0, 0.0, 1.28))
	# Head tilted slightly alert
	var headBasis: Basis = Basis(Vector3.FORWARD, deg_to_rad(8.0))
	bufPrism3D(cSolid, Vector3(0.0, 3.55, 0.25), 1.15, 0.88, 1.25, 6, charcoal, headBasis)
	# Tall pointed origami cat ears
	for side: float in [-1.0, 1.0]:
		var earPoly: PackedVector2Array = PackedVector2Array([Vector2(-0.36, 0.0), Vector2(0.36, 0.0), Vector2(0.0, 1.05)])
		bufFlatPoly(cSolid, earPoly, 0.26, charcoal, headBasis * Basis(Vector3.FORWARD, -side * 0.18), Vector3(side * 0.62, 4.68, 0.28))
		bufFlatPoly(cSolid, PackedVector2Array([Vector2(-0.18, 0.08), Vector2(0.18, 0.08), Vector2(0.0, 0.68)]), 0.08, cream, headBasis * Basis(Vector3.FORWARD, -side * 0.18), Vector3(side * 0.62, 4.70, 0.42))
		# Glowing amber slit eyes
		bufBox(cGlow, Vector3(side * 0.38, 4.22, 1.25), Vector3(0.28, 0.18, 0.10), amberEye, headBasis)
		# Crisp origami whiskers
		for wIdx: int in range(2):
			bufBeam(cGlow, Vector3(side * 0.72, 3.92 - float(wIdx) * 0.16, 1.15), Vector3(side * 1.48, 3.98 - float(wIdx) * 0.28, 1.05), 0.055, cream)
	attachMacroBuf(catRoot, "Solid", cSolid, vertexMaterial, 170.0)
	attachMacroBuf(catRoot, "Glow", cGlow, plazaGlowMaterial, 170.0)
	# Animated elegant curved tail + 3 concentric golden purr-wave arcs
	var tailPivot: Node3D = Node3D.new()
	tailPivot.name = "TabbyTail"
	tailPivot.position = Vector3(1.15, 0.65, -0.55)
	catRoot.add_child(tailPivot)
	var tb: MeshBuf = MeshBuf.new()
	bufBeam(tb, Vector3.ZERO, Vector3(1.15, 1.35, -0.35), 0.30, charcoal)
	bufBeam(tb, Vector3(1.15, 1.35, -0.35), Vector3(0.85, 2.85, -0.15), 0.24, tabbyStripe)
	bufBeam(tb, Vector3(0.85, 2.85, -0.15), Vector3(1.35, 3.65, 0.05), 0.18, cream)
	attachMacroBuf(tailPivot, "TailMesh", tb, vertexMaterial, 165.0)
	var purrArcs: Array[Node3D] = []
	for aIdx: int in range(3):
		var arcNode: Node3D = Node3D.new()
		arcNode.position = Vector3(0.0, 3.85, 1.38)
		catRoot.add_child(arcNode)
		var ab: MeshBuf = MeshBuf.new()
		bufRing3D(ab, Vector3.ZERO, 1.35 + float(aIdx) * 0.68, 0.09, 14, gold, true, -PI * 0.22, PI * 0.42)
		bufRing3D(ab, Vector3.ZERO, 1.35 + float(aIdx) * 0.68, 0.09, 14, gold, true, PI * 0.58, PI * 1.22)
		attachMacroBuf(arcNode, "PurrArc_%d" % aIdx, ab, plazaGlowMaterial, 165.0)
		purrArcs.append(arcNode)
	catRoot.set_meta("animMeta", {"tail": tailPivot, "purrArcs": purrArcs})

	# RIGHT (84.5s): Minimalist Relief Monument [ 👍 You liked this. ] (PV sheet-08 @ 84.2s)
	var plLike: Dictionary = findPlazaMacroPlacement(84.45, 1.0, 1.95, true, 0.55)
	var likeRoot: Node3D = registerPlazaMacro(group, cue, "P3_YouLikedThisMonument", plLike, "hinge_unfold", "pop", "p3_liked")
	var lSolid: MeshBuf = MeshBuf.new()
	var lGlow: MeshBuf = MeshBuf.new()
	bufBox(lSolid, Vector3(0.0, 1.95, 0.0), Vector3(4.6, 2.35, 0.32), cream)
	bufBeam(lSolid, Vector3(-2.3, 0.78, 0.0), Vector3(2.3, 0.78, 0.0), 0.14, slate)
	bufBeam(lSolid, Vector3(-2.3, 3.12, 0.0), Vector3(2.3, 3.12, 0.0), 0.14, slate)
	bufBeam(lSolid, Vector3(-2.3, 0.0, 0.0), Vector3(-2.3, 3.12, 0.0), 0.16, slate)
	bufBeam(lSolid, Vector3(2.3, 0.0, 0.0), Vector3(2.3, 3.12, 0.0), 0.16, slate)
	# Sculpted Thumbs-Up vector badge on left of card
	var thumbPoly: PackedVector2Array = PackedVector2Array([
		Vector2(-0.35, -0.35), Vector2(0.42, -0.35), Vector2(0.55, 0.12),
		Vector2(0.18, 0.15), Vector2(0.24, 0.62), Vector2(0.02, 0.68),
		Vector2(-0.22, 0.22), Vector2(-0.35, 0.22)
	])
	bufFlatPoly(lGlow, thumbPoly, 0.14, Color("568999"), Basis.IDENTITY, Vector3(-1.42, 1.98, 0.20))
	bufBox(lSolid, Vector3(-1.88, 1.88, 0.20), Vector3(0.26, 0.58, 0.14), slate)
	attachMacroBuf(likeRoot, "Solid", lSolid, vertexMaterial, 165.0)
	attachMacroBuf(likeRoot, "Glow", lGlow, plazaGlowMaterial, 165.0)
	createMacroLabel(likeRoot, Vector3(0.45, 1.96, 0.22), "You liked this.", 0.56, charcoal, false, 155.0)

# P3_garden V4 (84.82-88.90s "only god / EXISTENCE"): 8 classical fluted porcelain-white temple columns
# with pale-gold capitals & vertex-AO grooves, batched into 2 MultiMeshInstance3D (net -10 DC vs 4 separate obelisks).
func buildFlutedTempleColumnMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ridgeCol: Color = Color("f8f4ec")
	var grooveCol: Color = Color("d2cabd")
	var goldCap: Color = Color("e6c266")
	var goldDark: Color = Color("bfa052")
	var plinthCol: Color = Color("e5ded2")
	var segs: int = 24
	var shaftBot: float = 0.52
	var shaftTop: float = 6.25
	var baseR: float = 0.64
	var topR: float = 0.50
	# Fluted cylindrical shaft (12 flutes = 24 radial vertices alternating ridge/groove with vertex AO)
	for i: int in range(segs):
		var a0: float = float(i) * TAU / float(segs)
		var a1: float = float(i + 1) * TAU / float(segs)
		var f0: float = 0.90 if (i % 2 == 1) else 1.0
		var f1: float = 0.90 if ((i + 1) % 2 == 1) else 1.0
		var c0: Color = grooveCol if (i % 2 == 1) else ridgeCol
		var c1: Color = grooveCol if ((i + 1) % 2 == 1) else ridgeCol
		var b0: Vector3 = Vector3(cos(a0) * baseR * f0, shaftBot, sin(a0) * baseR * f0)
		var b1: Vector3 = Vector3(cos(a1) * baseR * f1, shaftBot, sin(a1) * baseR * f1)
		var t0: Vector3 = Vector3(cos(a0) * topR * f0, shaftTop, sin(a0) * topR * f0)
		var t1: Vector3 = Vector3(cos(a1) * topR * f1, shaftTop, sin(a1) * topR * f1)
		var n0: Vector3 = Vector3(cos(a0), 0.0, sin(a0)).normalized()
		var n1: Vector3 = Vector3(cos(a1), 0.0, sin(a1)).normalized()
		st.set_normal(n0); st.set_color(c0.darkened(0.06)); st.add_vertex(b0)
		st.set_normal(n1); st.set_color(c1.darkened(0.06)); st.add_vertex(b1)
		st.set_normal(n1); st.set_color(c1); st.add_vertex(t1)
		st.set_normal(n0); st.set_color(c0.darkened(0.06)); st.add_vertex(b0)
		st.set_normal(n1); st.set_color(c1); st.add_vertex(t1)
		st.set_normal(n0); st.set_color(c0); st.add_vertex(t0)
	# Stepped classical plinth & gold echinus/abacus capital (using MeshBuf helper merged into st)
	var extra: MeshBuf = MeshBuf.new()
	bufBox(extra, Vector3(0.0, 0.26, 0.0), Vector3(1.62, 0.52, 1.62), plinthCol)
	bufPrism3D(extra, Vector3(0.0, 0.52, 0.0), 0.78, 0.66, 0.26, 8, goldDark)
	bufPrism3D(extra, Vector3(0.0, shaftTop, 0.0), 0.52, 0.86, 0.46, 8, goldCap)
	bufBox(extra, Vector3(0.0, shaftTop + 0.58, 0.0), Vector3(1.82, 0.26, 1.82), ridgeCol)
	bufBox(extra, Vector3(0.0, shaftTop + 0.76, 0.0), Vector3(1.52, 0.14, 1.52), goldCap)
	for vIdx: int in range(extra.count):
		st.set_normal(extra.norms[vIdx])
		st.set_color(extra.cols[vIdx])
		st.add_vertex(extra.verts[vIdx])
	return st.commit()

func buildP3Verse4AngelObelisks(group: Node3D, cue: Dictionary) -> void:
	var gold: Color = Color("ebd07e")
	var colTimes: Array[float] = [85.20, 86.00, 86.80, 87.60]
	var colXforms: Array[Transform3D] = []
	var ringXforms: Array[Transform3D] = []
	var anchorCenter: Vector3 = Vector3.ZERO
	for tIdx: int in range(colTimes.size()):
		for side: float in [-1.0, 1.0]:
			var pl: Dictionary = findPlazaMacroPlacement(colTimes[tIdx], side, 1.85, true, 0.72)
			var posWorld: Vector3 = pl["pos"] as Vector3
			if anchorCenter == Vector3.ZERO:
				anchorCenter = posWorld
			var heightScale: float = 1.0 + float(tIdx) * 0.08
			var localBasis: Basis = Basis(Vector3.UP, float(tIdx) * 0.22) * Basis.from_scale(Vector3(1.0, heightScale, 1.0))
			colXforms.append(Transform3D(localBasis, posWorld))
			ringXforms.append(Transform3D(Basis.IDENTITY, posWorld + Vector3(0.0, 6.95 * heightScale, 0.0)))
	if colXforms.is_empty():
		return
	var colRoot: Node3D = Node3D.new()
	colRoot.name = "P3_WhiteGoldTempleColonnade"
	colRoot.position = anchorCenter - group.position
	group.add_child(colRoot)
	var colMesh: ArrayMesh = buildFlutedTempleColumnMesh()
	var colMM: MultiMesh = MultiMesh.new()
	colMM.transform_format = MultiMesh.TRANSFORM_3D
	colMM.mesh = colMesh
	colMM.instance_count = colXforms.size()
	for i: int in range(colXforms.size()):
		var rel: Transform3D = Transform3D(colXforms[i].basis, colXforms[i].origin - anchorCenter)
		colMM.set_instance_transform(i, rel)
	var colView: MultiMeshInstance3D = MultiMeshInstance3D.new()
	colView.name = "FlutedColumnsMM"
	colView.multimesh = colMM
	colView.material_override = vertexMaterial
	colView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	colView.visibility_range_end = 175.0
	colRoot.add_child(colView)

	var ringBuf: MeshBuf = MeshBuf.new()
	bufRing3D(ringBuf, Vector3.ZERO, 0.88, 0.075, 16, gold)
	var ringMM: MultiMesh = MultiMesh.new()
	ringMM.transform_format = MultiMesh.TRANSFORM_3D
	ringMM.mesh = ringBuf.finalize()
	ringMM.instance_count = ringXforms.size()
	for i: int in range(ringXforms.size()):
		var relR: Transform3D = Transform3D(ringXforms[i].basis, ringXforms[i].origin - anchorCenter)
		ringMM.set_instance_transform(i, relR)
	var ringView: MultiMeshInstance3D = MultiMeshInstance3D.new()
	ringView.name = "ColumnCapitalHalosMM"
	ringView.multimesh = ringMM
	ringView.material_override = plazaGlowMaterial
	ringView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ringView.visibility_range_end = 175.0
	colRoot.add_child(ringView)

	var plAnchor: Dictionary = {"pos": anchorCenter, "time": 86.20, "outwardDir": Vector3.ZERO, "outwardSign": 1.0, "forward": Vector3.FORWARD}
	colRoot.set_meta("baseTransform", colRoot.transform)
	colRoot.set_meta("time", 86.20)
	colRoot.set_meta("entranceMode", "rise")
	colRoot.set_meta("motion", {
		"type": "hover",
		"entranceMode": "rise",
		"outwardDir": Vector3.ZERO,
		"outwardSign": 1.0,
		"forward": Vector3.FORWARD,
		"skyHeight": 0.0,
		"impactLead": 0.0,
		"overhead": false,
		"phase": 0.0,
	})
	colRoot.set_meta("animKind", "p3_temple_colonnade")
	colRoot.set_meta("animMeta", {"halos": ringView})
	colRoot.set_meta("plaza_macro", true)
	var grpMacros: Array = group.get_meta("macros", []) as Array
	grpMacros.append(colRoot)
	group.set_meta("macros", grpMacros)
	plazaMacroNodes.append(colRoot)
	var _unused: Dictionary = plAnchor

# P4_config: Crimson ♀ colonnade (L) + Cobalt ♂ colonnade (R) + 8.5m Slanted-Gnomon Sundial + Golden Crown-Chain Half-Arch
func buildP4GenderColonnades(group: Node3D, cue: Dictionary) -> void:
	var crimson: Color = Color("da7965")
	var cobalt: Color = Color("53828c")
	var ivory: Color = Color("f3eee2")
	var slate: Color = Color("62515f")
	# Left: 5.8m Crimson ♀ Colonnade
	var plF: Dictionary = findPlazaMacroPlacement(90.4, -1.0, 2.25, true, 0.65)
	var fRoot: Node3D = registerPlazaMacro(group, cue, "P4_CrimsonVenusColonnade", plF, "hinge_unfold", "pulse")
	var fs: MeshBuf = MeshBuf.new()
	var fg: MeshBuf = MeshBuf.new()
	for idx: int in range(2):
		var xOff: float = -1.65 + float(idx) * 3.30
		bufBox(fs, Vector3(xOff, 0.28, 0.0), Vector3(1.85, 0.56, 1.35), slate)
		bufBox(fs, Vector3(xOff, 1.75, 0.0), Vector3(0.36, 2.45, 0.36), ivory)
		bufBox(fs, Vector3(xOff, 1.65, 0.0), Vector3(1.45, 0.32, 0.34), crimson)
		bufRing3D(fg, Vector3(xOff, 4.15, 0.0), 1.32, 0.24, 18, crimson, true)
	attachMacroBuf(fRoot, "Solid", fs, vertexMaterial, 168.0)
	attachMacroBuf(fRoot, "Glow", fg, plazaGlowMaterial, 168.0)
	# Right: 5.8m Cobalt ♂ Colonnade
	var plM: Dictionary = findPlazaMacroPlacement(92.3, 1.0, 2.25, true, 0.65)
	var mRoot: Node3D = registerPlazaMacro(group, cue, "P4_CobaltMarsColonnade", plM, "hinge_unfold", "pulse")
	var ms: MeshBuf = MeshBuf.new()
	var mg: MeshBuf = MeshBuf.new()
	for idx: int in range(2):
		var xOff: float = -1.65 + float(idx) * 3.30
		bufBox(ms, Vector3(xOff, 0.28, 0.0), Vector3(1.85, 0.56, 1.35), slate)
		bufRing3D(mg, Vector3(xOff, 2.65, 0.0), 1.32, 0.24, 18, cobalt, true)
		bufBeam(ms, Vector3(xOff + 0.92, 3.55, 0.0), Vector3(xOff + 2.15, 4.95, 0.0), 0.26, cobalt)
		bufBeam(mg, Vector3(xOff + 1.35, 4.95, 0.0), Vector3(xOff + 2.15, 4.95, 0.0), 0.24, ivory)
		bufBeam(mg, Vector3(xOff + 2.15, 4.15, 0.0), Vector3(xOff + 2.15, 4.95, 0.0), 0.24, ivory)
	attachMacroBuf(mRoot, "Solid", ms, vertexMaterial, 168.0)
	attachMacroBuf(mRoot, "Glow", mg, plazaGlowMaterial, 168.0)

func buildP4SundialObelisk(group: Node3D, cue: Dictionary) -> void:
	var stone: Color = Color("cfc6b4")
	var navy: Color = Color("52526a")
	var gold: Color = Color("e0ae69")
	var cyan: Color = Color("74aaa6")
	var pl: Dictionary = findPlazaMacroPlacement(95.1, 1.0, 2.85, true, 0.85)
	var root: Node3D = registerPlazaMacro(group, cue, "P4_GiantSundialObelisk8_5m", pl, "compass_sweep", "spin")
	var sb: MeshBuf = MeshBuf.new()
	var gb: MeshBuf = MeshBuf.new()
	bufPrism3D(sb, Vector3.ZERO, 3.15, 2.85, 0.48, 16, stone)
	bufPrism3D(sb, Vector3(0.0, 0.48, 0.0), 2.55, 2.55, 0.14, 16, navy)
	bufRing3D(gb, Vector3(0.0, 0.66, 0.0), 2.65, 0.14, 24, gold)
	for tick: int in range(12):
		var a: float = float(tick) * TAU / 12.0
		bufBeam(gb, Vector3(cos(a) * 1.85, 0.66, sin(a) * 1.85), Vector3(cos(a) * 2.52, 0.66, sin(a) * 2.52), 0.10, gold if tick < 6 else cyan)
	bufRing3D(gb, Vector3.UP * 0.64, 1.46, 0.08, 28, gold)
	for mark: int in range(12):
		var orbit: float = (float(mark) + 0.5) * TAU / 12.0
		bufPrism3D(gb, Vector3(cos(orbit) * 2.28, 0.62, sin(orbit) * 2.28), 0.10, 0.07, 0.10, 6, cyan)
	# 8.5m tall monumental slanted triangular gnomon obelisk
	var gnomonPoly: PackedVector2Array = PackedVector2Array([Vector2(-1.45, 0.0), Vector2(1.45, 0.0), Vector2(2.35, 7.95)])
	bufFlatPoly(sb, gnomonPoly, 0.42, gold, Basis.IDENTITY, Vector3(0.0, 0.62, 0.0))
	bufBeam(gb, Vector3(-1.45, 0.62, 0.0), Vector3(2.35, 8.57, 0.0), 0.16, Color("fff0c2"))
	attachMacroBuf(root, "Solid", sb, vertexMaterial, 180.0)
	attachMacroBuf(root, "Glow", gb, plazaGlowMaterial, 180.0)

func buildP4CrownChainArch(group: Node3D, cue: Dictionary) -> void:
	var gold: Color = Color("e0ae69")
	var crimson: Color = Color("cb6b60")
	var slate: Color = Color("675868")
	var pl: Dictionary = findPlazaMacroPlacement(97.9, -1.0, 2.25, true, 0.65)
	var root: Node3D = registerPlazaMacro(group, cue, "P4_CrownChainHalfArch", pl, "hinge_unfold", "draw")
	var sb: MeshBuf = MeshBuf.new()
	var gb: MeshBuf = MeshBuf.new()
	bufBox(sb, Vector3(0.0, 0.25, 0.0), Vector3(3.8, 0.50, 1.4), slate)
	# Curved geometric chain-link half-arch rising to 5.6m
	for linkIdx: int in range(7):
		var u: float = float(linkIdx) / 6.0
		var ang: float = lerpf(0.15, PI * 0.58, u)
		var lPos: Vector3 = Vector3(-1.8 + cos(ang) * 3.4, 0.55 + sin(ang) * 4.4, 0.0)
		var lBasis: Basis = Basis(Vector3.UP, float(linkIdx % 2) * PI * 0.5) * Basis(Vector3.FORWARD, ang)
		bufRing3D(sb, lPos, 0.55, 0.15, 10, gold, true, 0.0, TAU, lBasis)
	# Sculpted Golden Royal Crown at apex
	var crownPoly: PackedVector2Array = PackedVector2Array([
		Vector2(-1.65, 0.0), Vector2(1.65, 0.0), Vector2(1.85, 1.55),
		Vector2(0.85, 0.65), Vector2(0.0, 2.05), Vector2(-0.85, 0.65), Vector2(-1.85, 1.55)
	])
	bufFlatPoly(gb, crownPoly, 0.26, gold, Basis.IDENTITY, Vector3(0.35, 3.65, 0.0))
	bufBox(gb, Vector3(0.35, 3.92, 0.16), Vector3(3.10, 0.18, 0.12), crimson)
	attachMacroBuf(root, "Solid", sb, vertexMaterial, 168.0)
	attachMacroBuf(root, "Glow", gb, plazaGlowMaterial, 168.0)

# P5_isolation (109.22-117.92s): Restored v25 dense shutter_slide guide blocks & cages
# rooted cleanly down to the v26 sunken plaza stage (stageTopY = deckY - PLAZA_STAGE_DROP)
func plazaSpacingClear(candidateXZ: Vector2, parity: int) -> bool:
	var sameList: Array[Vector2] = plazaCentersEven if parity == 0 else plazaCentersOdd
	for pt: Vector2 in sameList:
		if candidateXZ.distance_squared_to(pt) < 4.4 * 4.4:
			return false
	for pt: Vector2 in plazaCentersEven:
		if candidateXZ.distance_squared_to(pt) < 2.75 * 2.75:
			return false
	for pt: Vector2 in plazaCentersOdd:
		if candidateXZ.distance_squared_to(pt) < 2.75 * 2.75:
			return false
	for pillarXZ: Vector2 in p5PortalPillars:
		if candidateXZ.distance_squared_to(pillarXZ) < 1.95 * 1.95:
			return false
	return true

func recordPlazaCenter(candidateXZ: Vector2, parity: int) -> void:
	if parity == 0:
		plazaCentersEven.append(candidateXZ)
	else:
		plazaCentersOdd.append(candidateXZ)

func p5IsolationParts(variant: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var signalTint: Color = Color("f3aa60") if variant % 2 == 0 else Color("d58670")
	addPart(result, square(Vector2.ZERO, Vector2(1.46, 0.88)), 0.24, Color("aaa5b9"), 0.0)
	if variant % 2 == 0:
		for sx: float in [-1.14, 1.14]:
			for sz: float in [-0.64, 0.64]:
				addPart(result, square(Vector2(sx, sz), Vector2(0.12, 0.12)), 1.88, Color("484967"), 0.24)
		for sz: float in [-0.64, 0.64]:
			addPart(result, beam(Vector2(-1.14, sz), Vector2(1.14, sz), 0.14), 0.16, Color("484967"), 2.12)
		for sx: float in [-1.14, 1.14]:
			addPart(result, beam(Vector2(sx, -0.64), Vector2(sx, 0.64), 0.14), 0.16, Color("484967"), 2.12)
		addPart(result, square(Vector2.ZERO, Vector2(0.32, 0.32)), 0.88, signalTint, 0.24, 0.72)
	else:
		for sx: float in [-1.22, 1.22]:
			addPart(result, square(Vector2(sx, 0.0), Vector2(0.22, 0.36)), 1.72, Color("484967"), 0.24, 0.82)
		for barY: float in [0.58, 1.06, 1.54]:
			addPart(result, beam(Vector2(-1.22, 0.0), Vector2(1.22, 0.0), 0.12), 0.12, signalTint.lerp(Color("ffce82"), barY * 0.35), barY)
	return result

func buildP5IsolationGuides(group: Node3D, cue: Dictionary, family: String) -> int:
	var start: float = float(cue.get("start", 0.0))
	var end: float = float(cue.get("end", start + 1.0))
	var turnsArray: PackedFloat64Array = level.get("turns")
	var pointsArray: PackedVector3Array = level.get("points")
	var builtCount: int = 0
	for turnIdx: int in range(turnsArray.size()):
		var turnTime: float = turnsArray[turnIdx]
		if turnTime < start - 0.02 or turnTime > end + 0.04:
			continue
		if placedPlazaTurns.has(turnIdx):
			continue
		if isInAirborneGap(turnTime):
			continue
		var corner: Vector3 = pointsArray[turnIdx + 1]
		var parity: int = turnIdx % 2
		var dirIn: Vector3 = Vector3.RIGHT if parity == 0 else Vector3.BACK
		var dirOut: Vector3 = Vector3.BACK if parity == 0 else Vector3.RIGHT
		var guideFrame: Basis = Basis(dirOut, Vector3.UP, -dirIn)
		var parts: Array[Dictionary] = p5IsolationParts(turnIdx)
		var partsBounds: Rect2 = partsLocalBounds(parts)
		var halfDepth: float = maxf(0.90, maxf(absf(partsBounds.position.y), absf(partsBounds.end.y)))
		var localHw: float = float(level.call("corridorHalfWidthAt", turnTime)) if level != null and level.has_method("corridorHalfWidthAt") else 1.35
		var turnClearance: float = maxf(clearanceAtTime(turnTime), maxf(localHw + 0.52, 1.50))
		var rampTurn: bool = isInJumpRamp(turnTime)
		var extraSteps: Array[float] = []
		if rampTurn:
			extraSteps.assign([0.28, 0.65, 1.15, 1.75])
		else:
			extraSteps.assign([0.05, 0.32, 0.68, 1.15, 1.75])
		var placedOvershoot: bool = false
		for extra: float in extraSteps:
			for bias: float in [0.0, -0.65, 0.65, -1.25, 1.25]:
				var candidate: Vector3 = corner + dirIn * (turnClearance + halfDepth + extra) + dirOut * bias
				var candidateXZ: Vector2 = Vector2(candidate.x, candidate.z)
				if not plazaSpacingClear(candidateXZ, parity):
					continue
				if blockedByStoryFast(parts, partsBounds, candidate, guideFrame):
					continue
				if partsClearP5Route(parts, partsBounds, candidate, guideFrame):
					placedPlazaTurns[turnIdx] = true
					recordPlazaCenter(candidateXZ, parity)
					var placement: Dictionary = {
						"center": candidate,
						"frame": guideFrame,
						"time": turnTime,
						"offset": turnClearance + halfDepth + extra,
						"outward": 1.0 if parity == 0 else -1.0,
						"outwardDir": dirIn,
						"variantSeed": turnIdx,
						"isTeacup": false,
						"supported": true,
						"plazaStageSunk": false,
						"localBounds": partsBounds
					}
					buildEntity(group, cue, parts, placement, builtCount, false, family)
					builtCount += 1
					placedOvershoot = true
					break
			if placedOvershoot:
				break
		var prevTime: float = 0.0 if turnIdx == 0 else turnsArray[turnIdx - 1]
		if turnTime - prevTime >= 0.44:
			var innerTime: float = (prevTime + turnTime) * 0.5
			if isInAirborneGap(innerTime) or isInJumpRamp(innerTime):
				continue
			var innerHw: float = float(level.call("corridorHalfWidthAt", innerTime)) if level != null and level.has_method("corridorHalfWidthAt") else 1.35
			var innerClearance: float = maxf(clearanceAtTime(innerTime), maxf(innerHw + 0.52, 1.50))
			var midPoint: Vector3 = (pointsArray[turnIdx] + corner) * 0.5
			var innerCandidate: Vector3 = midPoint - dirOut * (innerClearance + 0.96)
			var innerXZ: Vector2 = Vector2(innerCandidate.x, innerCandidate.z)
			if not plazaSpacingClear(innerXZ, 1 - parity):
				continue
			var innerFrame: Basis = Basis(dirIn, Vector3.UP, dirOut)
			var innerParts: Array[Dictionary] = p5IsolationParts(turnIdx + 2)
			var innerBounds: Rect2 = partsLocalBounds(innerParts)
			if not blockedByStoryFast(innerParts, innerBounds, innerCandidate, innerFrame) and partsClearP5Route(innerParts, innerBounds, innerCandidate, innerFrame):
				recordPlazaCenter(innerXZ, 1 - parity)
				var innerPlacement: Dictionary = {
					"center": innerCandidate,
					"frame": innerFrame,
					"time": innerTime,
					"offset": innerClearance + 0.96,
					"outward": -1.0 if parity == 0 else 1.0,
					"outwardDir": -dirOut,
					"variantSeed": turnIdx + 2,
					"isTeacup": false,
					"supported": true,
					"plazaStageSunk": false,
					"localBounds": innerBounds
				}
				buildEntity(group, cue, innerParts, innerPlacement, builtCount, false, family)
				builtCount += 1
	return builtCount

# P6_restore Act 1: 22m Semi-Sunken 3-Tier Nested Precision Astronomical Clock Dial + 3 Pairs RelayPylonPortals
func buildP6ClockDialAndRelayPylons(group: Node3D, cue: Dictionary) -> void:
	var darkSteel: Color = Color("4a6481")
	var cobalt: Color = Color("6788a5")
	var copperGold: Color = Color("c0a886")
	var pureWhite: Color = Color("f4f6fa")

	# 22m diameter nested astronomical clock dial inlaid cleanly on flush P6 disc (zero collision, strictly below +0.012m paving ribbon)
	var dialAnchorPt: Vector3 = level.call("routePosition", 171.6)
	var dialDeckY: float = roadDeckYAt(171.6)
	var isP6Flush: bool = isFlushPlazaAt(171.6)
	var dialStageY: float = dialDeckY if isP6Flush else (dialDeckY - PLAZA_STAGE_DROP - 0.04)
	var dialPlacement: Dictionary = {
		"pos": Vector3(dialAnchorPt.x, dialStageY, dialAnchorPt.z),
		"frame": Basis.IDENTITY,
		"facing": Basis.IDENTITY,
		"outwardDir": Vector3.UP,
		"side": 0.0,
		"time": 171.6,
		"deckY": dialDeckY,
		"stageTopY": dialStageY,
		"offset": 0.0,
	}
	var dialRoot: Node3D = registerPlazaMacro(group, cue, "P6_AstronomicalClockDial22m", dialPlacement, "radial_restore", "spin", "p6_clock_dial")
	var ringRadii: Array[float] = [11.0, 8.2, 5.4]
	var ringCols: Array[Color] = [Color("7390a8"), Color("95afc0"), Color("9cabb3")]
	var ringNodes: Array[Node3D] = []
	for tier: int in range(3):
		var rNode: Node3D = Node3D.new()
		rNode.name = "ClockTier_%d" % tier
		var ringTube: float = 0.25 if tier == 0 else 0.18
		var tierY: float = (0.004 + float(tier) * 0.001 - ringTube * 0.5) if isP6Flush else (-float(tier) * 0.03)
		rNode.position = Vector3(0.0, tierY, 0.0)
		dialRoot.add_child(rNode)
		var rb: MeshBuf = MeshBuf.new()
		var rgb: MeshBuf = MeshBuf.new()
		var rad: float = ringRadii[tier]
		bufRing3D(rb, Vector3.ZERO, rad, ringTube, 64, ringCols[tier], false)
		var glowLocalY: float = (ringTube * 0.5 - 0.037) if isP6Flush else 0.05
		bufRing3D(rgb, Vector3(0.0, glowLocalY, 0.0), rad - 0.25, 0.08, 64, copperGold if tier < 2 else Color("bb926e"), false)
		var ticks: int = 24 if tier == 0 else (16 if tier == 1 else 12)
		for tk: int in range(ticks):
			var a: float = float(tk) * TAU / float(ticks)
			var toothLen: float = 0.78 if tk % 4 == 0 else 0.42
			var toothW: float = 0.22 if tk % 4 == 0 else 0.14
			var toothY: float = (ringTube * 0.5 - toothW * 0.5) if isP6Flush else 0.0
			bufBeam(rb, Vector3(cos(a) * rad, toothY, sin(a) * rad), Vector3(cos(a) * (rad + toothLen), toothY, sin(a) * (rad + toothLen)), toothW, ringCols[tier])
		if tier == 1:
			var spokeY: float = (ringTube * 0.5 - 0.068) if isP6Flush else 0.02
			for spk: int in range(4):
				var sa: float = float(spk) * PI * 0.5 + 0.4
				bufBeam(rgb, Vector3(cos(sa) * 3.8, spokeY, sin(sa) * 3.8), Vector3(cos(sa) * 11.2, spokeY, sin(sa) * 11.2), 0.14, copperGold)
		attachMacroBuf(rNode, "RingSolid", rb, vertexMaterial, 195.0)
		attachMacroBuf(rNode, "RingGlow", rgb, plazaGlowMaterial, 195.0)
		ringNodes.append(rNode)
	dialRoot.set_meta("animMeta", {"rings": ringNodes})

	# 3 Pairs of RelayPylonPortal light columns (170.0, 171.0, 172.0s) with copper-gold base busbars
	var pylonTimes: Array[float] = [170.05, 171.00, 171.95]
	for pIdx: int in range(pylonTimes.size()):
		for side: float in [-1.0, 1.0]:
			var plP: Dictionary = findPlazaMacroPlacement(pylonTimes[pIdx], side, 1.45, true, 0.65)
			var pRoot: Node3D = registerPlazaMacro(group, cue, "P6_RelayPylonPortal_%d_%s" % [pIdx, "L" if side < 0.0 else "R"], plP, "radial_restore", "pulse", "p6_relay_pylon")
			var sb: MeshBuf = MeshBuf.new()
			var gb: MeshBuf = MeshBuf.new()
			bufPrism3D(sb, Vector3.ZERO, 0.68, 0.50, 6.80, 8, pureWhite)
			bufPrism3D(sb, Vector3.UP * 0.65, 0.81, 0.66, 0.48, 8, cobalt)
			bufPrism3D(sb, Vector3.UP * 6.42, 0.51, 0.70, 0.38, 8, copperGold)
			bufBox(sb, Vector3(0.0, 0.35, 0.0), Vector3(1.45, 0.70, 1.45), darkSteel)
			bufPrism3D(sb, Vector3.UP * 6.80, 0.70, 0.68, 0.30, 8, cobalt)
			bufPrism3D(gb, Vector3.UP * 7.10, 0.45, 0.10, 0.56, 8, copperGold)
			if bool(plP.get("needsPier", false)):
				bufBox(sb, Vector3(0.0, -9.0, 0.0), Vector3(1.18, 18.0, 1.18), darkSteel)
			# Copper-gold base busbar feeding inward flush atop the deck
			bufBox(gb, Vector3(0.0, 0.035, 1.40), Vector3(0.18, 0.07, 1.90), copperGold)
			attachMacroBuf(pRoot, "Solid", sb, vertexMaterial, 170.0)
			attachMacroBuf(pRoot, "Busbar", gb, plazaGlowMaterial, 170.0)
			var stripBuf: MeshBuf = MeshBuf.new()
			bufBox(stripBuf, Vector3(0.0, 3.72, 0.56), Vector3(0.21, 5.36, 0.19), cobalt)
			var litMat: StandardMaterial3D = StandardMaterial3D.new()
			litMat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			litMat.albedo_color = darkSteel
			var stripView: MeshInstance3D = attachMacroBuf(pRoot, "RelayStrip", stripBuf, litMat, 168.0)
			pRoot.set_meta("animMeta", {"stripMat": litMat, "stripView": stripView, "igniteTime": 169.85 + float(pIdx) * 0.62})

# P6_restore Act 2: 11m Deep-Cobalt SYSTEM / RECOVERY Vertical Monolith + 7.5m Crimson Rewind Halo + 8 Converging Cubes
func buildP6RecoveryMonolithAndRewindHalo(group: Node3D, cue: Dictionary) -> void:
	var cobalt: Color = Color("365674")
	var steel: Color = Color("658099")
	var pureWhite: Color = Color("f6f8fc")
	var crimson: Color = Color("e87564")
	var cyan: Color = Color("a4d8df")

	# LEFT: 11m tall deep-cobalt SYSTEM / RECOVERY vertical bold monument with animated file restore progress bar
	var plMon: Dictionary = findPlazaMacroPlacement(172.3, -1.0, 2.75, true, 0.90)
	var mRoot: Node3D = registerPlazaMacro(group, cue, "P6_SystemRecoveryMonolith11m", plMon, "radial_restore", "pulse", "p6_recovery_monolith")
	var sb: MeshBuf = MeshBuf.new()
	var gb: MeshBuf = MeshBuf.new()
	bufBox(sb, Vector3(0.0, 5.5, 0.0), Vector3(5.2, 11.0, 0.72), cobalt)
	bufBeam(sb, Vector3(-2.65, 0.0, 0.0), Vector3(-2.65, 11.05, 0.0), 0.24, steel)
	bufBeam(sb, Vector3(2.65, 0.0, 0.0), Vector3(2.65, 11.05, 0.0), 0.24, steel)
	bufBox(sb, Vector3(0.0, 11.12, 0.0), Vector3(5.55, 0.30, 0.92), steel)
	bufBox(gb, Vector3(-2.15, 10.15, 0.40), Vector3(0.55, 0.28, 0.08), crimson)
	bufBox(sb, Vector3(2.02, 5.5, 0.38), Vector3(0.32, 8.8, 0.10), Color("25425f"))
	attachMacroBuf(mRoot, "Solid", sb, vertexMaterial, 185.0)
	attachMacroBuf(mRoot, "Accent", gb, plazaGlowMaterial, 185.0)
	createMacroLabel(mRoot, Vector3(-0.34, 7.75, 0.42), "SYSTEM", 1.02, pureWhite, true, 175.0, 3.55)
	createMacroLabel(mRoot, Vector3(-0.34, 6.05, 0.42), "RECOVERY", 0.78, pureWhite, true, 175.0, 3.65)
	createMacroLabel(mRoot, Vector3(-0.34, 4.45, 0.42), "RESTORING_FS", 0.40, cyan, false, 165.0, 3.55)
	var progPivot: Node3D = Node3D.new()
	progPivot.position = Vector3(2.02, 1.15, 0.44)
	mRoot.add_child(progPivot)
	var pb: MeshBuf = MeshBuf.new()
	bufBox(pb, Vector3(0.0, 4.35, 0.0), Vector3(0.24, 8.70, 0.08), cyan)
	attachMacroBuf(progPivot, "ProgressBar", pb, plazaGlowMaterial, 175.0)
	mRoot.set_meta("animMeta", {"progressBar": progPivot})

	# RIGHT: 7.5m Crimson Counter-Clockwise Rewind Halo + 8 Translucent Backup Data Cubes
	var plHalo: Dictionary = findPlazaMacroPlacement(172.6, 1.0, 2.45, true, 0.85)
	var hRoot: Node3D = registerPlazaMacro(group, cue, "P6_CrimsonRewindHalo7_5m", plHalo, "radial_restore", "spin", "p6_rewind_halo")
	var baseB: MeshBuf = MeshBuf.new()
	bufPrism3D(baseB, Vector3.ZERO, 1.35, 0.85, 2.2, 8, steel)
	attachMacroBuf(hRoot, "Base", baseB, vertexMaterial, 175.0)
	var haloSpin: Node3D = Node3D.new()
	haloSpin.position = Vector3(0.0, 6.2, 0.0)
	hRoot.add_child(haloSpin)
	var hb: MeshBuf = MeshBuf.new()
	bufRing3D(hb, Vector3.ZERO, 3.75, 0.28, 28, crimson, true, PI * 0.16, PI * 1.84)
	# Bold counter-clockwise rewind arrowhead
	var arrowPoly: PackedVector2Array = PackedVector2Array([Vector2(3.10, 1.85), Vector2(4.45, 1.65), Vector2(3.65, 0.55)])
	bufFlatPoly(hb, arrowPoly, 0.30, crimson)
	attachMacroBuf(haloSpin, "HaloMesh", hb, plazaGlowMaterial, 180.0)
	var cubes: Array[Node3D] = []
	for cIdx: int in range(8):
		var cNode: Node3D = Node3D.new()
		hRoot.add_child(cNode)
		var cb: MeshBuf = MeshBuf.new()
		bufBox(cb, Vector3.ZERO, Vector3.ONE * 0.72, Color(0.72, 0.86, 1.0, 0.58))
		attachMacroBuf(cNode, "DataCube_%d" % cIdx, cb, plazaGlassMaterial, 168.0)
		cubes.append(cNode)
	hRoot.set_meta("animMeta", {"haloSpin": haloSpin, "cubes": cubes})

# P6_restore Act 3: 3 Pairs of Inward-Cantilevered Dark-Steel Sawtooth Shutter Baffles w/ Crimson Tension Cables
func buildP6SawtoothShutters(group: Node3D, cue: Dictionary) -> void:
	var darkSteel: Color = Color("242b36")
	var crimson: Color = Color("e22638")
	var times: Array[float] = [173.75, 174.40, 175.00]
	for sIdx: int in range(times.size()):
		for side: float in [-1.0, 1.0]:
			var pl: Dictionary = findPlazaMacroPlacement(times[sIdx], side, 1.45, true, 0.45)
			var root: Node3D = registerPlazaMacro(group, cue, "P6_SawtoothShutter_%d_%s" % [sIdx, "L" if side < 0.0 else "R"], pl, "shutter_slide", "pulse")
			var sb: MeshBuf = MeshBuf.new()
			var gb: MeshBuf = MeshBuf.new()
			var leanB: Basis = Basis(Vector3.RIGHT, deg_to_rad(14.0))
			var sawPoly: PackedVector2Array = PackedVector2Array([
				Vector2(-1.1, 0.0), Vector2(1.1, 0.0), Vector2(0.95, 5.4),
				Vector2(0.25, 4.6), Vector2(-0.15, 5.3), Vector2(-0.85, 4.4), Vector2(-1.1, 5.1)
			])
			bufBox(sb, Vector3(0.0, 0.12, 0.0), Vector3(2.42, 0.24, 0.92), darkSteel)
			bufFlatPoly(sb, sawPoly, 0.44, darkSteel, leanB, Vector3(0.0, 0.12, 0.0))
			if bool(pl.get("needsPier", false)):
				bufBox(sb, Vector3(0.0, -9.0, 0.0), Vector3(1.90, 18.0, 0.76), darkSteel)
			# Crimson tension cables anchoring outward
			bufBeam(gb, Vector3(-0.85, 4.8, 0.25), Vector3(-1.35, 0.15, -1.85), 0.09, crimson)
			bufBeam(gb, Vector3(0.85, 4.8, 0.25), Vector3(1.35, 0.15, -1.85), 0.09, crimson)
			bufBeam(gb, Vector3(-1.05, 0.24, 0.28), Vector3(1.05, 0.24, 0.28), 0.11, crimson)
			attachMacroBuf(root, "Solid", sb, vertexMaterial, 165.0)
			attachMacroBuf(root, "Glow", gb, plazaGlowMaterial, 165.0)

# P7_heart Acts 1 & 2: Left Cyan-Silver X Crystal Shard Cluster + Right Warm-Gold Y Crystal Shard Cluster + 2 Pairs 35-deg Rose-Crimson Buttresses
func buildP7CrystalShardsAndButtresses(group: Node3D, cue: Dictionary) -> void:
	var amethyst: Color = Color("553351")
	var blushCrystal: Color = Color("eea2b7")
	var silverCrystal: Color = Color("ffe1dc")
	var goldCrystal: Color = Color("ffcf98")
	var roseCrimson: Color = Color("e76083")
	var ivory: Color = Color("f6eee8")
	# Act 1 (185.0-186.6s): Left 3-spire escalating Blush-Silver Crystal Cluster (X) + Right 3-spire Warm-Gold Crystal Cluster (Y)
	var plL: Dictionary = findPlazaMacroPlacement(185.75, -1.0, 2.35, true, 0.70)
	var lRoot: Node3D = registerPlazaMacro(group, cue, "P7_CyanCrystalClusterX", plL, "heart_interlock", "draw")
	var sbL: MeshBuf = MeshBuf.new()
	var gbL: MeshBuf = MeshBuf.new()
	for idx: int in range(3):
		var hVal: float = 4.5 + float(idx) * 0.85
		var xOff: float = -2.1 + float(idx) * 2.1
		var tiltL: Basis = Basis(Vector3.RIGHT, deg_to_rad(14.0)) * Basis(Vector3.FORWARD, deg_to_rad(-12.0 + float(idx) * 4.0))
		bufPrism3D(sbL, Vector3(xOff, 0.0, 0.0), 1.05, 0.10, hVal, 3, amethyst, tiltL)
		bufPrism3D(gbL, Vector3(xOff + 0.28, 0.0, 0.24), 0.52, 0.05, hVal * 0.88, 3, blushCrystal if idx % 2 == 0 else silverCrystal, tiltL)
	attachMacroBuf(lRoot, "Solid", sbL, vertexMaterial, 175.0)
	attachMacroBuf(lRoot, "Glow", gbL, plazaGlowMaterial, 175.0)

	var plR: Dictionary = findPlazaMacroPlacement(186.05, 1.0, 2.35, true, 0.70)
	var rRoot: Node3D = registerPlazaMacro(group, cue, "P7_GoldCrystalClusterY", plR, "heart_interlock", "draw")
	var sbR: MeshBuf = MeshBuf.new()
	var gbR: MeshBuf = MeshBuf.new()
	for idx: int in range(3):
		var hVal: float = 4.5 + float(idx) * 0.85
		var xOff: float = -2.1 + float(idx) * 2.1
		var tiltR: Basis = Basis(Vector3.RIGHT, deg_to_rad(14.0)) * Basis(Vector3.FORWARD, deg_to_rad(12.0 - float(idx) * 4.0))
		bufPrism3D(sbR, Vector3(xOff, 0.0, 0.0), 1.05, 0.10, hVal, 3, amethyst, tiltR)
		bufPrism3D(gbR, Vector3(xOff - 0.28, 0.0, 0.24), 0.52, 0.05, hVal * 0.88, 3, goldCrystal if idx % 2 == 0 else ivory, tiltR)
	attachMacroBuf(rRoot, "Solid", sbR, vertexMaterial, 175.0)
	attachMacroBuf(rRoot, "Glow", gbR, plazaGlowMaterial, 175.0)

	# Act 2 (186.6-188.3s): T01-b 4 regal deep-violet-obsidian obelisks topped with glowing pale-gold crystal tips anchoring the heart arch
	var obsidianViolet: Color = Color("3b2543")
	var paleGoldTip: Color = Color("f4bc9f")
	var butTimes: Array[float] = [187.05, 188.05]
	for bIdx: int in range(butTimes.size()):
		for side: float in [-1.0, 1.0]:
			var plB: Dictionary = findPlazaMacroPlacement(butTimes[bIdx], side, 1.85, true, 0.70)
			var bRoot: Node3D = registerPlazaMacro(group, cue, "P7_CrystalButtress_%d_%s" % [bIdx, "L" if side < 0.0 else "R"], plB, "heart_interlock", "draw")
			var sb: MeshBuf = MeshBuf.new()
			var gb: MeshBuf = MeshBuf.new()
			var shaftH: float = 6.2 + float(bIdx) * 0.85
			bufBox(sb, Vector3(0.0, 0.30, 0.0), Vector3(1.95, 0.60, 1.95), amethyst.darkened(0.22))
			bufPrism3D(sb, Vector3(0.0, 0.60, 0.0), 0.92, 0.52, shaftH, 8, obsidianViolet)
			var capital: Vector3 = Vector3.UP * (0.60 + shaftH)
			bufPrism3D(sb, capital - Vector3.UP * 0.31, 0.55, 0.73, 0.31, 8, amethyst)
			bufPrism3D(gb, capital, 0.13, 0.51, 0.52, 6, roseCrimson)
			bufPrism3D(gb, capital + Vector3.UP * 0.52, 0.51, 0.02, 0.96, 6, paleGoldTip)
			bufRing3D(gb, Vector3(0.0, 0.60 + shaftH, 0.0), 0.88, 0.075, 14, roseCrimson)
			bufBeam(gb, Vector3(0.0, 0.65, 0.72), Vector3(0.0, 0.55 + shaftH, 0.54), 0.09, roseCrimson if bIdx == 0 else paleGoldTip)
			attachMacroBuf(bRoot, "Solid", sb, vertexMaterial, 178.0)
			attachMacroBuf(bRoot, "Glow", gb, plazaGlowMaterial, 178.0)

# P7_heart Act 3 (188.4-190.1s "Though you're free"): 7.2m Radiant White FreedomDoorMonolith receding outward (T01-b fixes narrative inversion!)
func buildP7FreedomDoorAndCageRuin(group: Node3D, cue: Dictionary) -> void:
	var radiantWhite: Color = Color("fffaf5")
	var warmGlow: Color = Color("ffe6d8")
	var roseGold: Color = Color("e5a496")
	# RIGHT: 7.2m tall radiant white FreedomDoorMonolith that recedes away during 188.65-190.65s ("Though you are free")
	var plDoor: Dictionary = findPlazaMacroPlacement(189.15, 1.0, 2.35, true, 0.85)
	var dRoot: Node3D = registerPlazaMacro(group, cue, "P7_FreedomDoorMonolith7_2m", plDoor, "heart_interlock", "draw", "p7_freedom_door")
	var ds: MeshBuf = MeshBuf.new()
	var dg: MeshBuf = MeshBuf.new()
	var dGlass: MeshBuf = MeshBuf.new()
	bufBox(ds, Vector3(-2.15, 3.6, 0.0), Vector3(0.55, 7.2, 0.85), radiantWhite)
	bufBox(ds, Vector3(2.15, 3.6, 0.0), Vector3(0.55, 7.2, 0.85), radiantWhite)
	bufBox(ds, Vector3(0.0, 7.15, 0.0), Vector3(4.85, 0.55, 0.92), radiantWhite)
	# Radiant open portal aperture + ajar glowing door leaf
	bufBox(dg, Vector3(0.0, 3.5, -0.05), Vector3(3.75, 6.85, 0.10), radiantWhite)
	var ajarB: Basis = Basis(Vector3.UP, deg_to_rad(-38.0))
	bufBox(ds, Vector3(-1.85, 3.45, 0.0) + ajarB * Vector3(1.80, 0.0, 0.0), Vector3(3.6, 6.75, 0.18), Color("efe6e0"), ajarB)
	bufBeam(dg, Vector3(-2.45, 0.0, 0.45), Vector3(-2.45, 7.45, 0.45), 0.12, roseGold)
	bufBeam(dg, Vector3(2.45, 0.0, 0.45), Vector3(2.45, 7.45, 0.45), 0.12, roseGold)
	# Slanted soft white light-carpet wedge projected across -0.65m stage toward road (+Z)
	var carpetPoly: PackedVector2Array = PackedVector2Array([Vector2(-1.85, 0.2), Vector2(1.85, 0.2), Vector2(2.85, 4.4), Vector2(-2.85, 4.4)])
	bufFlatPoly(dGlass, carpetPoly, 0.03, Color(warmGlow.r, warmGlow.g, warmGlow.b, 0.42), Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.04, 0.0))
	attachMacroBuf(dRoot, "Solid", ds, vertexMaterial, 180.0)
	var glowView: MeshInstance3D = attachMacroBuf(dRoot, "Glow", dg, plazaGlowMaterial, 180.0)
	var carpetView: MeshInstance3D = attachMacroBuf(dRoot, "LightCarpet", dGlass, plazaGlassMaterial, 175.0)
	dRoot.set_meta("animMeta", {"carpet": carpetView, "doorGlow": glowView})

func createCrystalCageGlassMaterial() -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_never, blend_mix, unshaded;

uniform float u_love_pulse = 0.0;
uniform float u_close_u = 1.0;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = abs(dot(n, v));
	float fres = pow(1.0 - ndv, 3.2);

	// Delicate analytical etched implicit heart curve (x^2 + y^2 - 1)^3 - x^2 y^3 = 0 on crystal cage glass
	vec2 p = (v_uv - vec2(0.5, 0.48)) * vec2(2.8, 2.8);
	float r2 = dot(p, p) - 1.0;
	float fVal = r2 * r2 * r2 - p.x * p.x * p.y * p.y * p.y;
	float fGrad = max(length(fwidth(vec2(fVal, fVal * 0.5))), 0.06);
	float heartEtch = 1.0 - smoothstep(0.0, fGrad * 1.45, abs(fVal));
	vec2 gridF = fract(v_uv * vec2(6.0, 4.0));
	float borderEtch = 1.0 - smoothstep(0.008, 0.024, min(min(v_uv.x, 1.0 - v_uv.x), min(v_uv.y, 1.0 - v_uv.y)));
	float fineGrid = (1.0 - smoothstep(0.004, 0.014, min(min(gridF.x, 1.0 - gridF.x), min(gridF.y, 1.0 - gridF.y)))) * 0.22;
	float etch = clamp(heartEtch * 0.85 + borderEtch * 0.90 + fineGrid, 0.0, 1.0);

	vec3 glassTint = mix(vec3(0.96, 0.88, 0.78), vec3(1.0, 0.62, 0.74), 0.35 + u_love_pulse * 0.45);
	ALBEDO = glassTint * (0.85 + u_love_pulse * 0.35 + etch * 0.35);
	// Head-on alpha <= 0.05 (<3% road contrast loss); grazing Fresnel & heart etchings shimmer up to 0.36
	ALPHA = clamp((fres * 0.42 + etch * 0.16) * u_close_u, 0.02 * u_close_u, 0.36);
}
"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter(&"u_love_pulse", 0.0)
	mat.set_shader_parameter(&"u_close_u", 1.0)
	return mat

# P7_heart Act 4 (190.2-193.2s "I am trapped in LO-O-OVE"): High-clearance closing Fresnel Crystal Heart Cage
# Strictly adheres to Dim2+Dim3 envelope: span >= +-5.5m (+-5.85m), top >= 8.5m (9.0m), 0 colliders, net -11 DC vs old ruin+wings.
func buildP7WireframeHeartWings(group: Node3D, cue: Dictionary) -> void:
	var whiteGold: Color = Color("f6e6c4")
	var roseGold: Color = Color("ffadbe")
	var crimson: Color = Color("ee6b93")
	var anchorT: float = 191.65
	var centerWorld: Vector3 = level.routePosition(anchorT)
	var floorY: float = level.heightAt(anchorT)
	centerWorld.y = floorY - PLAZA_STAGE_DROP
	var fwd: Vector3 = (level.routePosition(minf(level.duration, anchorT + 0.35)) - level.routePosition(maxf(0.0, anchorT - 0.35)))
	fwd.y = 0.0
	if fwd.length_squared() < 0.0001:
		fwd = Vector3(0.70710678, 0.0, 0.70710678)
	else:
		fwd = fwd.normalized()
	var rightVec: Vector3 = fwd.cross(Vector3.UP).normalized()

	var cageRoot: Node3D = Node3D.new()
	cageRoot.name = "P7_CrystalHeartCage"
	cageRoot.position = centerWorld - group.position
	cageRoot.basis = Basis(rightVec, Vector3.UP, fwd)
	group.add_child(cageRoot)

	var hx: float = 5.85
	var hz: float = 7.10
	var topY: float = 9.05
	var fb: MeshBuf = MeshBuf.new()
	var gb: MeshBuf = MeshBuf.new()
	# White-gold crystal cage outer corner pillars & high open-corridor upper lintels (Y = 9.05m >= 8.5m!)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			bufBeam(fb, Vector3(sx * hx, 0.0, sz * hz), Vector3(sx * hx, topY, sz * hz), 0.24, whiteGold)
		bufBeam(fb, Vector3(sx * hx, 0.14, -hz), Vector3(sx * hx, 0.14, hz), 0.20, whiteGold)
		bufBeam(fb, Vector3(sx * hx, topY, -hz), Vector3(sx * hx, topY, hz), 0.24, whiteGold)
		# Mid-bay slender vertical mullions along the side walls
		bufBeam(fb, Vector3(sx * hx, 0.14, 0.0), Vector3(sx * hx, topY, 0.0), 0.14, whiteGold)
		# Large glowing rose-gold heart-curve arch rib inlaid on each adjacent cage side wall!
		var heartSegs: int = 24
		for hIdx: int in range(heartSegs):
			var a0: float = float(hIdx) * TAU / float(heartSegs)
			var a1: float = float(hIdx + 1) * TAU / float(heartSegs)
			var hx0: float = 16.0 * pow(sin(a0), 3.0) / 16.0
			var hy0: float = (13.0 * cos(a0) - 5.0 * cos(2.0 * a0) - 2.0 * cos(3.0 * a0) - cos(4.0 * a0)) / 16.0
			var hx1: float = 16.0 * pow(sin(a1), 3.0) / 16.0
			var hy1: float = (13.0 * cos(a1) - 5.0 * cos(2.0 * a1) - 2.0 * cos(3.0 * a1) - cos(4.0 * a1)) / 16.0
			var p0: Vector3 = Vector3(sx * (hx - 0.06), 4.75 + hy0 * 3.15, hx0 * 4.40)
			var p1: Vector3 = Vector3(sx * (hx - 0.06), 4.75 + hy1 * 3.15, hx1 * 4.40)
			bufBeam(gb, p0, p1, 0.15, roseGold if hIdx % 3 != 0 else crimson)
	for sz: float in [-1.0, 1.0]:
		bufBeam(fb, Vector3(-hx, topY, sz * hz), Vector3(hx, topY, sz * hz), 0.22, whiteGold)
		bufBeam(gb, Vector3(-hx, topY - 0.18, sz * hz), Vector3(hx, topY - 0.18, sz * hz), 0.09, roseGold)
	# Overhead open crystal skylight crossbars at Y = 9.05m
	bufBeam(gb, Vector3(-hx, topY, 0.0), Vector3(hx, topY, 0.0), 0.10, whiteGold)

	attachMacroBuf(cageRoot, "CageFrame", fb, vertexMaterial, 185.0)
	attachMacroBuf(cageRoot, "CageHeartRibs", gb, plazaGlowMaterial, 185.0)

	# Pure Fresnel ultra-transparent crystal glass side panels + high skylight pane (ZERO front/back blocking glass!)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx: float in [-1.0, 1.0]:
		var xWall: float = sx * hx
		var nWall: Vector3 = Vector3(-sx, 0.0, 0.0)
		var w0: Vector3 = Vector3(xWall, 0.20, -hz)
		var w1: Vector3 = Vector3(xWall, 0.20, hz)
		var w2: Vector3 = Vector3(xWall, topY, hz)
		var w3: Vector3 = Vector3(xWall, topY, -hz)
		st.set_normal(nWall); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(w0)
		st.set_normal(nWall); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(w1)
		st.set_normal(nWall); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(w2)
		st.set_normal(nWall); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(w0)
		st.set_normal(nWall); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(w2)
		st.set_normal(nWall); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(w3)
	var glassMat: ShaderMaterial = createCrystalCageGlassMaterial()
	var glassView: MeshInstance3D = MeshInstance3D.new()
	glassView.name = "CageFresnelGlass"
	glassView.mesh = st.commit()
	glassView.material_override = glassMat
	glassView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glassView.visibility_range_end = 185.0
	cageRoot.add_child(glassView)

	cageRoot.set_meta("baseTransform", cageRoot.transform)
	cageRoot.set_meta("time", anchorT)
	cageRoot.set_meta("entranceMode", "rise")
	cageRoot.set_meta("motion", {
		"type": "pulse",
		"entranceMode": "rise",
		"outwardDir": Vector3.ZERO,
		"outwardSign": 1.0,
		"forward": fwd,
		"skyHeight": 0.0,
		"impactLead": 0.0,
		"overhead": true,
		"phase": 0.0,
	})
	cageRoot.set_meta("animKind", "p7_crystal_cage")
	cageRoot.set_meta("animMeta", {"glassMat": glassMat})
	cageRoot.set_meta("plaza_macro", true)
	var grpMacros: Array = group.get_meta("macros", []) as Array
	grpMacros.append(cageRoot)
	group.set_meta("macros", grpMacros)
	plazaMacroNodes.append(cageRoot)
	var _unusedCue: Dictionary = cue

# --- Flush Plaza Sculptural Obstacles (P6 Astronomical & P3 Storybook) + Asymmetric Cantilever Wing Accents (P2/P4/P7) ---

func registerStaticVisualZone(zoneRoot: Node3D, showStart: float, showEnd: float) -> void:
	zoneRoot.visible = false
	staticVisualZones.append({
		"node": zoneRoot,
		"start": showStart,
		"end": showEnd,
	})

func addForgivingBoxCollider(body: StaticBody3D, centerWorld: Vector3, bodyOriginWorld: Vector3, visSize: Vector3, insetRatio: float = 0.84) -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var boxShape: BoxShape3D = BoxShape3D.new()
	boxShape.size = Vector3(maxf(0.28, visSize.x * insetRatio), maxf(0.65, visSize.y), maxf(0.28, visSize.z * insetRatio))
	col.shape = boxShape
	col.position = centerWorld - bodyOriginWorld
	body.add_child(col)

func boxClearsFlushRoute(centerXZ: Vector2, halfXZ: Vector2, minExtra: float, minAbsClear: float) -> bool:
	var box: Rect2 = Rect2(centerXZ - halfXZ, halfXZ * 2.0)
	var queryBox: Rect2 = box.grow(maxf(minAbsClear, 2.2) + 1.2)
	var hitSegs: PackedInt32Array = queryRouteSegments(queryBox)
	for segIdx: int in hitSegs:
		var reqClear: float = maxf(routeHalfWidths[segIdx] + minExtra, minAbsClear)
		if box.intersects(routeRectangles[segIdx].grow(reqClear)):
			return false
	return true

func footprintOnFlushFloor(centerXZ: Vector2, halfXZ: Vector2, deckY: float, minSupportedCorners: int = 4) -> bool:
	var cSurf: Dictionary = level.call("floorSurfaceAt", Vector3(centerXZ.x, deckY, centerXZ.y)) as Dictionary
	if cSurf.is_empty():
		return false
	var okCorners: int = 0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var pt: Vector3 = Vector3(centerXZ.x + sx * halfXZ.x * 0.90, deckY, centerXZ.y + sz * halfXZ.y * 0.90)
			var cornerSurf: Dictionary = level.call("floorSurfaceAt", pt) as Dictionary
			if not cornerSurf.is_empty():
				okCorners += 1
	return okCorners >= minSupportedCorners

func clearOfVisualExclusions(centerXZ: Vector2, radius: float, macroMargin: float = 0.28, macroRadiusScale: float = 1.0) -> bool:
	for zone: Dictionary in milestoneVisualExclusions:
		var c: Vector2 = zone["center"] as Vector2
		var r: float = float(zone["radius"]) + radius
		if centerXZ.distance_squared_to(c) < r * r:
			return false
	for rec: Dictionary in plazaMacroPlacements:
		var mc: Vector2 = rec["center"] as Vector2
		var minSep: float = float(rec["radius"]) * macroRadiusScale + radius + macroMargin
		if centerXZ.distance_squared_to(mc) < minSep * minSep:
			return false
	return true

func clearOfFlushObstacles(centerXZ: Vector2, halfXZ: Vector2, gap: float = 0.14) -> bool:
	var testBox: Rect2 = Rect2(centerXZ - halfXZ, halfXZ * 2.0).grow(gap)
	for existing: Rect2 in flushObstacleFootprints:
		if testBox.intersects(existing):
			return false
	return true

func canPlaceFlushObstacle(centerXZ: Vector2, halfXZ: Vector2, deckY: float, minExtra: float, minAbsClear: float, minCorners: int = 4, gap: float = 0.14) -> bool:
	if not footprintOnFlushFloor(centerXZ, halfXZ, deckY, minCorners):
		return false
	if not boxClearsFlushRoute(centerXZ, halfXZ, minExtra, minAbsClear):
		return false
	var rad: float = sqrt(halfXZ.x * halfXZ.x + halfXZ.y * halfXZ.y)
	if not clearOfVisualExclusions(centerXZ, rad, 0.16, 0.78):
		return false
	if not clearOfFlushObstacles(centerXZ, halfXZ, gap):
		return false
	return true

func emitP6GearPillar(solid: MeshBuf, glow: MeshBuf, baseLocal: Vector3, visSize: Vector3, seedVal: int) -> void:
	var darkSteel: Color = Color("688299")
	var steelMid: Color = Color("91a8b7")
	var cobalt: Color = Color("7394ad")
	var brass: Color = Color("c09c74")
	var brassLight: Color = Color("e1bb94")
	var cyan: Color = Color("b2d8e2")
	var ivory: Color = Color("e1ecf2")
	var rBase: float = minf(visSize.x, visSize.z) * 0.48
	var h: float = visSize.y
	# Octagonal dark-steel plinth grounded at y=0
	bufPrism3D(solid, baseLocal, rBase, rBase * 0.88, 0.26, 8, darkSteel)
	bufBox(solid, baseLocal + Vector3(0.0, 0.11, 0.0), Vector3(visSize.x * 0.94, 0.22, visSize.z * 0.94), steelMid)
	# Fluted cobalt-steel column core
	var shaftH: float = maxf(0.65, h - 0.72)
	bufPrism3D(solid, baseLocal + Vector3(0.0, 0.26, 0.0), rBase * 0.58, rBase * 0.44, shaftH, 8, cobalt if seedVal % 2 == 0 else steelMid)
	# Two-tier escapement with a single armillary ring
	bufPrism3D(solid, baseLocal + Vector3.UP * 0.30, rBase * 0.82, rBase * 0.63, 0.19, 8, steelMid)
	var gy: float = 0.26 + shaftH * 0.74
	var gr: float = rBase * 0.76
	bufPrism3D(solid, baseLocal + Vector3.UP * gy, gr, gr, 0.14, 12, brass)
	for tooth: int in range(8):
		var a: float = float(tooth) * PI * 0.25 + float(seedVal) * 0.35
		var pos: Vector3 = baseLocal + Vector3(cos(a) * gr, gy + 0.07, sin(a) * gr)
		bufBox(solid, pos, Vector3(0.18, 0.14, 0.13), brassLight, Basis(Vector3.UP, -a))
	var crown: Vector3 = baseLocal + Vector3.UP * (h - 0.25)
	var tiltB: Basis = Basis(Vector3.UP, PI * 0.25) * Basis(Vector3.RIGHT, deg_to_rad(20.0 if seedVal % 2 == 0 else -20.0))
	bufRing3D(glow, crown, rBase * 0.76, 0.075, 16, brassLight, true, 0.0, TAU, tiltB)
	bufPrism3D(solid, crown - Vector3.UP * 0.21, rBase * 0.42, rBase * 0.46, 0.22, 8, cyan)
	bufPrism3D(solid, crown, rBase * 0.46, 0.03, 0.25, 8, ivory)

func emitP6RomanStele(solid: MeshBuf, glow: MeshBuf, baseLocal: Vector3, visSize: Vector3, alongX: bool, seedVal: int) -> void:
	var darkSteel: Color = Color("607f99")
	var cobalt: Color = Color("7497ac")
	var slateStone: Color = Color("b9cfdb")
	var brass: Color = Color("c49b69")
	var cyan: Color = Color("b2d8e2")
	var w: float = visSize.x
	var h: float = visSize.y
	var d: float = visSize.z
	var span: float = w if alongX else d
	var depth: float = d if alongX else w
	var b: Basis = Basis(Vector3.UP, 0.0 if alongX else PI * 0.5)
	var edge: float = minf(span * 0.18, 0.22)
	var hw: float = span * 0.46
	var face: PackedVector2Array = PackedVector2Array([
		Vector2(-hw, 0.14), Vector2(hw, 0.14), Vector2(hw, h - edge),
		Vector2(hw - edge, h), Vector2(-hw + edge, h), Vector2(-hw, h - edge)
	])
	bufBox(solid, baseLocal + Vector3.UP * 0.09, Vector3(w, 0.18, d), darkSteel)
	bufFlatPoly(solid, face, depth * 0.90, slateStone, b, baseLocal)
	bufBox(solid, baseLocal + Vector3.UP * (h * 0.42), Vector3(span * 0.94, h * 0.47, depth * 0.94), cobalt, b)
	bufBox(solid, baseLocal + Vector3.UP * (h * 0.68), Vector3(span * 0.94, 0.07, depth * 0.94), brass, b)
	var ticks: int = 1 + seedVal % 3
	for i: int in range(ticks):
		var x: float = (float(i) - float(ticks - 1) * 0.5) * 0.20
		bufBox(glow, baseLocal + b * Vector3(x, h * 0.44, 0.0), Vector3(0.085, h * 0.31, depth * 0.97), cyan, b)
	bufBox(solid, baseLocal + Vector3.UP * h, Vector3(span * 0.53, 0.045, depth * 0.85), brass, b)

func emitP6PointerGatepost(solid: MeshBuf, glow: MeshBuf, baseLocal: Vector3, visSize: Vector3, dirOut: Vector3) -> void:
	var darkSteel: Color = Color("59748c")
	var cobalt: Color = Color("789aac")
	var pureWhite: Color = Color("e1ecf2")
	var brass: Color = Color("c8ad86")
	var crimson: Color = Color("e28976")
	var w: float = visSize.x
	var h: float = visSize.y
	var d: float = visSize.z
	var wideX: bool = w >= d
	# Base threshold block
	bufBox(solid, baseLocal + Vector3(0.0, 0.13, 0.0), Vector3(w, 0.26, d), darkSteel)
	# Twin outer jambs framing a hollow portal aperture
	var jambH: float = maxf(0.85, h - 0.44)
	if wideX:
		var jOff: float = w * 0.36
		for sx: float in [-1.0, 1.0]:
			bufBox(solid, baseLocal + Vector3(sx * jOff, 0.26 + jambH * 0.5, 0.0), Vector3(w * 0.22, jambH, d * 0.78), cobalt if sx < 0.0 else pureWhite)
		bufBox(solid, baseLocal + Vector3(0.0, h - 0.09, 0.0), Vector3(w * 1.02, 0.18, d * 0.88), brass)
	else:
		var jOffZ: float = d * 0.36
		for sz: float in [-1.0, 1.0]:
			bufBox(solid, baseLocal + Vector3(0.0, 0.26 + jambH * 0.5, sz * jOffZ), Vector3(w * 0.78, jambH, d * 0.22), cobalt if sz < 0.0 else pureWhite)
		bufBox(solid, baseLocal + Vector3(0.0, h - 0.09, 0.0), Vector3(w * 0.88, 0.18, d * 1.02), brass)
	# Hollow-center sculptural clock-hand pointer indicating next turn direction (dirOut)
	var ptrCenter: Vector3 = baseLocal + Vector3(0.0, 0.26 + jambH * 0.52, 0.0)
	var ptrDir: Vector3 = Vector3(dirOut.x, 0.0, dirOut.z).normalized()
	var spanLen: float = minf(maxf(w, d) * 0.34, 0.52)
	bufPrism3D(solid, ptrCenter - Vector3(0.0, 0.12, 0.0), 0.14, 0.14, 0.24, 8, brass)
	bufBeam(glow, ptrCenter - ptrDir * (spanLen * 0.65), ptrCenter + ptrDir * spanLen, 0.11, brass)
	bufBox(glow, ptrCenter + ptrDir * spanLen, Vector3(0.20, 0.20, 0.20), crimson, Basis(Vector3.UP, PI * 0.25))

func buildP6AstronomicalObstacles() -> void:
	if not isFlushPlazaAt(171.6):
		return
	var turnsArray: PackedFloat64Array = level.get("turns")
	var pointsArray: PackedVector3Array = level.get("points")
	var p6Start: float = 169.72
	var p6End: float = 175.12
	var deckY: float = roadDeckYAt(172.0)
	var fromPt: Vector3 = level.call("routePosition", p6Start)
	var toPt: Vector3 = level.call("routePosition", p6End)
	var zoneOrigin: Vector3 = Vector3((fromPt.x + toPt.x) * 0.5, deckY, (fromPt.z + toPt.z) * 0.5)

	var visualRoot: Node3D = Node3D.new()
	visualRoot.name = "P6AstronomicalObstaclesVisual"
	visualRoot.position = zoneOrigin
	add_child(visualRoot)

	var colBody: StaticBody3D = StaticBody3D.new()
	colBody.name = "P6PlazaObstaclesBody"
	colBody.position = zoneOrigin
	colBody.collision_layer = 4
	colBody.collision_mask = 0
	colBody.set_meta("time", 172.42)
	colBody.set_meta("baseTransform", colBody.transform)
	colBody.set_meta("motion", {"type": "static_plaza", "entranceMode": "static_plaza", "overhead": false})
	colBody.set_meta("role", "plaza_obstacle")
	colBody.set_meta("kind", "recovery")
	add_child(colBody)
	obstacleBodies.append(colBody)

	var solidBuf: MeshBuf = MeshBuf.new()
	var glowBuf: MeshBuf = MeshBuf.new()
	var placedCount: int = 0
	var minExtraP6: float = 0.28
	var minAbsClearP6: float = 1.24

	# Pass 1: Outer Overshoot Turn Sculptures (Hollow Pointer Gateposts & Brass Astrolabe Gear Pillars)
	for turnIdx: int in range(turnsArray.size()):
		var tTurn: float = turnsArray[turnIdx]
		if tTurn < p6Start - 0.20 or tTurn > p6End + 0.12:
			continue
		if isInAirborneGap(tTurn) or isInJumpRamp(tTurn):
			continue
		var corner: Vector3 = pointsArray[turnIdx + 1]
		var parity: int = turnIdx % 2
		var dirIn: Vector3 = Vector3.RIGHT if parity == 0 else Vector3.BACK
		var dirOut: Vector3 = Vector3.BACK if parity == 0 else Vector3.RIGHT
		var localHw: float = float(level.call("corridorHalfWidthAt", tTurn))
		var reqClear: float = maxf(localHw + minExtraP6, minAbsClearP6)
		var isGate: bool = (turnIdx % 2 == 0)
		var depthIn: float = 1.06 if isGate else 1.14
		var widthPerp: float = 1.62 if isGate else 1.22
		var visW: float = depthIn if parity == 0 else widthPerp
		var visD: float = widthPerp if parity == 0 else depthIn
		var visH: float = clampf(1.62 + float((turnIdx * 3) % 5) * 0.16, 1.35, 2.34)
		var halfXZ: Vector2 = Vector2(visW * 0.5, visD * 0.5)
		var halfIn: float = depthIn * 0.5
		var placed: bool = false
		for extra: float in [0.04, 0.16, 0.34, 0.62]:
			for bias: float in [0.0, -0.32, 0.32, -0.68, 0.68]:
				var cand3: Vector3 = corner + dirIn * (reqClear + halfIn + extra) + dirOut * bias
				var candXZ: Vector2 = Vector2(cand3.x, cand3.z)
				if canPlaceFlushObstacle(candXZ, halfXZ, deckY, minExtraP6, minAbsClearP6, 4, 0.12):
					var localBase: Vector3 = Vector3(candXZ.x - zoneOrigin.x, 0.0, candXZ.y - zoneOrigin.z)
					var visSize: Vector3 = Vector3(visW, visH, visD)
					if isGate:
						emitP6PointerGatepost(solidBuf, glowBuf, localBase, visSize, dirOut)
					else:
						emitP6GearPillar(solidBuf, glowBuf, localBase, visSize, turnIdx)
					addForgivingBoxCollider(colBody, Vector3(candXZ.x, deckY + visH * 0.5, candXZ.y), zoneOrigin, visSize, 0.84)
					flushObstacleFootprints.append(Rect2(candXZ - halfXZ, halfXZ * 2.0))
					placedCount += 1
					placed = true
					break
			if placed:
				break

	# Pass 2: Inner-Cut Quadrant & Outer-Flank Corridor Sculptures (Roman Steles + Gear Pillars)
	for segIdx: int in range(turnsArray.size()):
		var segStart: float = 0.0 if segIdx == 0 else turnsArray[segIdx - 1]
		var segEnd: float = turnsArray[segIdx]
		if segEnd < p6Start - 0.10 or segStart > p6End + 0.10:
			continue
		var pA: Vector3 = pointsArray[segIdx]
		var pB: Vector3 = pointsArray[segIdx + 1]
		var alongX: bool = (segIdx % 2 == 0)
		var dirAlong: Vector3 = Vector3.RIGHT if alongX else Vector3.BACK
		var dirNext: Vector3 = Vector3.BACK if alongX else Vector3.RIGHT
		var segLen: float = (pB.x - pA.x) if alongX else (pB.z - pA.z)
		if segLen < 1.2:
			continue
		var steps: int = maxi(1, int(floor(segLen / 1.48)))
		for sIdx: int in range(steps):
			var u: float = (float(sIdx) + 0.5) / float(steps)
			var sampleT: float = lerpf(segStart, segEnd, u)
			if sampleT < p6Start - 0.18 or sampleT > p6End + 0.12:
				continue
			var basePt: Vector3 = pA.lerp(pB, u)
			var localHw: float = float(level.call("corridorHalfWidthAt", sampleT))
			var reqClear: float = maxf(localHw + minExtraP6, minAbsClearP6)
			for flankSign: float in [1.0, -1.0]:
				var useStele: bool = (flankSign > 0.0) or ((segIdx + sIdx) % 2 == 0)
				var lenAlong: float = clampf(minf(segLen * 0.62, 1.72), 1.08, 1.72) if useStele else 1.12
				var thickCross: float = 0.94 if useStele else 1.12
				var visW: float = lenAlong if alongX else thickCross
				var visD: float = thickCross if alongX else lenAlong
				var visH: float = clampf(1.26 + float((segIdx * 5 + sIdx * 3) % 6) * 0.18, 1.15, 2.28)
				var halfXZ: Vector2 = Vector2(visW * 0.5, visD * 0.5)
				var halfCross: float = thickCross * 0.5
				var placedFlank: bool = false
				for extra: float in [0.04, 0.22, 0.48, 0.85]:
					for alongShift: float in [0.0, 0.48, -0.48, 0.88, -0.88]:
						var cand3: Vector3 = basePt + dirAlong * alongShift + dirNext * (flankSign * (reqClear + halfCross + extra))
						var candXZ: Vector2 = Vector2(cand3.x, cand3.z)
						if canPlaceFlushObstacle(candXZ, halfXZ, deckY, minExtraP6, minAbsClearP6, 4, 0.10):
							var localBase: Vector3 = Vector3(candXZ.x - zoneOrigin.x, 0.0, candXZ.y - zoneOrigin.z)
							var visSize: Vector3 = Vector3(visW, visH, visD)
							if useStele:
								emitP6RomanStele(solidBuf, glowBuf, localBase, visSize, alongX, segIdx + sIdx)
							else:
								emitP6GearPillar(solidBuf, glowBuf, localBase, visSize, segIdx * 3 + sIdx)
							addForgivingBoxCollider(colBody, Vector3(candXZ.x, deckY + visH * 0.5, candXZ.y), zoneOrigin, visSize, 0.84)
							flushObstacleFootprints.append(Rect2(candXZ - halfXZ, halfXZ * 2.0))
							placedCount += 1
							placedFlank = true
							break
					if placedFlank:
						break
				if not placedFlank and lenAlong > 1.02:
					var compactW: float = 0.98
					var compactD: float = 0.90
					var cW: float = compactW if alongX else compactD
					var cD: float = compactD if alongX else compactW
					var cHalf: Vector2 = Vector2(cW * 0.5, cD * 0.5)
					for extraC: float in [0.04, 0.26, 0.58]:
						var placedCompact: bool = false
						for shiftC: float in [0.0, 0.45, -0.45, 0.85, -0.85]:
							var candC: Vector3 = basePt + dirAlong * shiftC + dirNext * (flankSign * (reqClear + compactD * 0.5 + extraC))
							var candCXZ: Vector2 = Vector2(candC.x, candC.z)
							if canPlaceFlushObstacle(candCXZ, cHalf, deckY, minExtraP6, minAbsClearP6, 4, 0.10):
								var cSize: Vector3 = Vector3(cW, visH, cD)
								emitP6RomanStele(solidBuf, glowBuf, Vector3(candCXZ.x - zoneOrigin.x, 0.0, candCXZ.y - zoneOrigin.z), cSize, alongX, segIdx + sIdx + 1)
								addForgivingBoxCollider(colBody, Vector3(candCXZ.x, deckY + visH * 0.5, candCXZ.y), zoneOrigin, cSize, 0.84)
								flushObstacleFootprints.append(Rect2(candCXZ - cHalf, cHalf * 2.0))
								placedCount += 1
								placedCompact = true
								break
						if placedCompact:
							break

	# Pass 3: Staggered Second-Row Disc Baffles (seals outer walkable pockets against early-turn & double-tap escapes)
	for segIdx: int in range(turnsArray.size()):
		var segStart: float = 0.0 if segIdx == 0 else turnsArray[segIdx - 1]
		var segEnd: float = turnsArray[segIdx]
		if segEnd < p6Start - 0.15 or segStart > p6End + 0.08:
			continue
		var pA: Vector3 = pointsArray[segIdx]
		var pB: Vector3 = pointsArray[segIdx + 1]
		var alongX: bool = (segIdx % 2 == 0)
		var dirNext: Vector3 = Vector3.BACK if alongX else Vector3.RIGHT
		var segLen: float = (pB.x - pA.x) if alongX else (pB.z - pA.z)
		var outerSteps: int = maxi(1, int(floor(segLen / 2.2)))
		for sIdx: int in range(outerSteps):
			var u: float = clampf((float(sIdx) + 0.35) / float(outerSteps), 0.12, 0.88)
			var sampleT: float = lerpf(segStart, segEnd, u)
			var basePt: Vector3 = pA.lerp(pB, u)
			var localHw: float = float(level.call("corridorHalfWidthAt", sampleT))
			var reqClear: float = maxf(localHw + minExtraP6, minAbsClearP6)
			for flankSign: float in [1.0, -1.0]:
				for rowDist: float in [1.45, 2.65, 3.95, 5.20]:
					var isSteleRow: bool = ((segIdx + sIdx) % 2 == 0)
					var visW: float = (1.68 if isSteleRow else 1.24) if alongX else (1.02 if isSteleRow else 1.24)
					var visD: float = (1.02 if isSteleRow else 1.24) if alongX else (1.68 if isSteleRow else 1.24)
					var visH: float = clampf(1.45 + float((segIdx + sIdx) % 5) * 0.20, 1.25, 2.38)
					var halfXZ: Vector2 = Vector2(visW * 0.5, visD * 0.5)
					var dirAlongRow: Vector3 = Vector3.RIGHT if alongX else Vector3.BACK
					var placedRow: bool = false
					for shiftRow: float in [0.0, 0.72, -0.72]:
						var cand3: Vector3 = basePt + dirAlongRow * shiftRow + dirNext * (flankSign * (reqClear + (halfXZ.y if alongX else halfXZ.x) + rowDist))
						var candXZ: Vector2 = Vector2(cand3.x, cand3.z)
						if canPlaceFlushObstacle(candXZ, halfXZ, deckY, minExtraP6, minAbsClearP6, 3, 0.22):
							var localBase: Vector3 = Vector3(candXZ.x - zoneOrigin.x, 0.0, candXZ.y - zoneOrigin.z)
							var visSize: Vector3 = Vector3(visW, visH, visD)
							if isSteleRow:
								emitP6RomanStele(solidBuf, glowBuf, localBase, visSize, alongX, segIdx + sIdx + 7)
							else:
								emitP6GearPillar(solidBuf, glowBuf, localBase, visSize, segIdx + sIdx + 11)
							addForgivingBoxCollider(colBody, Vector3(candXZ.x, deckY + visH * 0.5, candXZ.y), zoneOrigin, visSize, 0.84)
							flushObstacleFootprints.append(Rect2(candXZ - halfXZ, halfXZ * 2.0))
							placedCount += 1
							placedRow = true
							break
					if placedRow:
						break

	var dcAdded: int = 0
	var solidView: MeshInstance3D = attachMacroBuf(visualRoot, "P6PlazaObstaclesSolid", solidBuf, vertexMaterial, 165.0)
	if solidView != null:
		solidView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		dcAdded += 1
	var glowView: MeshInstance3D = attachMacroBuf(visualRoot, "P6PlazaObstaclesGlow", glowBuf, plazaGlowMaterial, 165.0)
	if glowView != null:
		dcAdded += 1
	registerStaticVisualZone(visualRoot, 162.5, 178.5)
	flushObstacleStats["P6"] = {"count": placedCount, "dc": dcAdded, "colliders": colBody.get_child_count()}

func emitP3BookWall(solid: MeshBuf, baseLocal: Vector3, visSize: Vector3, alongX: bool, seedVal: int) -> void:
	var bindings: Array[Color] = [Color("619a91"), Color("e39b83"), Color("8ca690"), Color("c58475"), Color("dfb481")]
	var paper: Color = Color("fff2cc")
	var foil: Color = Color("efc082")
	var b: Basis = Basis(Vector3.UP, 0.0 if alongX else PI * 0.5)
	var span: float = visSize.x if alongX else visSize.z
	var depth: float = visSize.z if alongX else visSize.x
	var h: float = visSize.y
	var cover: Color = bindings[seedVal % bindings.size()]
	var shelf: float = span * 0.40 if span >= 2.05 else 0.0
	var spread: float = span - shelf
	var side: float = 1.0 if seedVal % 2 == 0 else -1.0
	bufBox(solid, baseLocal + Vector3.UP * 0.055, Vector3(span, 0.11, depth), Color("cdaa85"), b)
	if shelf > 0.0:
		var slotW: float = shelf / 3.0
		for i: int in range(3):
			var x: float = side * (span * 0.5 - (float(i) + 0.5) * slotW)
			var bh: float = (h - 0.11) * (1.0 - float((i + seedVal) % 3) * 0.10)
			var foot: Vector3 = baseLocal + b * Vector3(x, 0.11, 0.0)
			var dye: Color = bindings[(seedVal + i + 2) % bindings.size()]
			bufBox(solid, foot + Vector3.UP * (bh * 0.5), Vector3(slotW * 0.96, bh, depth * 0.90), dye, b)
			bufBox(solid, foot + Vector3.UP * bh, Vector3(slotW * 0.68, 0.03, depth * 0.78), paper, b)
			bufBox(solid, foot + Vector3.UP * (bh * 0.74), Vector3(slotW * 0.97, 0.055, depth * 0.93), foil, b)
	var desk: Vector3 = baseLocal + b * Vector3(-side * shelf * 0.5, 0.11, 0.0)
	var stepH: float = (h - 0.11) * 0.30
	for i: int in range(2):
		var binding: Color = cover if i == 1 else bindings[(seedVal + 2) % bindings.size()]
		var yaw: Basis = b * Basis(Vector3.UP, 0.06 * side * float(i))
		var start: Vector3 = desk + Vector3.UP * (float(i) * stepH)
		for edge: float in [0.1, 0.9]:
			bufBox(solid, start + Vector3.UP * (stepH * edge), Vector3(spread * 0.96, stepH * 0.20, depth * 0.94), binding, yaw)
		bufBox(solid, start + Vector3.UP * (stepH * 0.50), Vector3(spread * 0.91, stepH * 0.62, depth * 0.87), paper.darkened(0.06), yaw)
		bufBox(solid, start + yaw * Vector3(0.0, stepH * 0.50, side * depth * 0.42), Vector3(spread * 0.96, stepH, depth * 0.10), binding, yaw)
	var spine: Vector3 = desk + Vector3.UP * (2.0 * stepH + 0.03)
	for leaf: float in [-1.0, 1.0]:
		var tilt: Basis = b * Basis(Vector3.BACK, leaf * 0.26)
		var page: Vector3 = spine + tilt * Vector3(leaf * spread * 0.24, 0.0, 0.0)
		bufBox(solid, page, Vector3(spread * 0.49, 0.065, depth * 0.96), cover, tilt)
		bufBox(solid, page + tilt * Vector3(0.0, 0.095, 0.0), Vector3(spread * 0.455, 0.135, depth * 0.89), paper, tilt)
		for row: int in range(3):
			var pen: Vector3 = page + tilt * Vector3(0.0, 0.17, depth * 0.15 * float(row - 1))
			bufBox(solid, pen, Vector3(spread * (0.19 if row == 2 else 0.30), 0.018, 0.038), Color("b69979"), tilt)
	bufBox(solid, spine + b * Vector3(0.0, 0.18, -depth * 0.31), Vector3(0.09, 0.048, depth * 0.53), Color("d86158"), b)

func emitP3TeaIsland(solid: MeshBuf, baseLocal: Vector3, visSize: Vector3, alongX: bool, seedVal: int) -> void:
	var trayRim: Color = Color("e3cba2")
	var trayWood: Color = Color("ccab80")
	var porcelain: Color = Color("faf7f0")
	var sageBand: Color = Color("60978c")
	var goldTrim: Color = Color("d2a764")
	var coffeeDark: Color = Color("a45c3e")
	var biscuit: Color = Color("d8a868")
	var rotY: float = 0.0 if alongX else PI * 0.5
	var b: Basis = Basis(Vector3.UP, rotY)
	var longSpan: float = visSize.x if alongX else visSize.z
	var thick: float = visSize.z if alongX else visSize.x
	var h: float = visSize.y
	# Chamfered serving platter island grounded at y=0
	bufBox(solid, baseLocal + Vector3(0.0, 0.06, 0.0), Vector3(longSpan * 0.96, 0.12, thick * 0.94), trayRim, b)
	bufBox(solid, baseLocal + Vector3(0.0, 0.125, 0.0), Vector3(longSpan * 0.86, 0.03, thick * 0.82), trayWood, b)
	# Hero faceted porcelain teapot on one side of platter
	var potDir: float = -1.0 if seedVal % 2 == 0 else 1.0
	var potPos: Vector3 = baseLocal + b * Vector3(potDir * longSpan * 0.20, 0.14, 0.0)
	var potR: float = minf(thick * 0.36, longSpan * 0.24)
	var potH: float = clampf(h * 0.66, 0.66, 1.12)
	bufPrism3D(solid, potPos, potR * 0.74, potR, potH * 0.45, 10, porcelain)
	bufPrism3D(solid, potPos + Vector3(0.0, potH * 0.45, 0.0), potR, potR * 0.72, potH * 0.42, 10, porcelain)
	bufPrism3D(solid, potPos + Vector3(0.0, potH * 0.40, 0.0), potR * 1.02, potR * 1.02, 0.08, 10, sageBand if seedVal % 2 == 0 else goldTrim)
	# Teapot lid + golden finial knob
	bufPrism3D(solid, potPos + Vector3(0.0, potH * 0.87, 0.0), potR * 0.70, potR * 0.36, 0.16, 10, porcelain)
	bufPrism3D(solid, potPos + Vector3(0.0, potH * 0.87 + 0.16, 0.0), 0.11, 0.06, 0.14, 8, goldTrim)
	# Angled pouring spout + geometric D-handle
	var spoutBase: Vector3 = potPos + b * Vector3(potDir * potR * 0.72, potH * 0.42, 0.0)
	var spoutTip: Vector3 = potPos + b * Vector3(potDir * (potR + 0.34), potH * 0.84, 0.0)
	bufBeam(solid, spoutBase, spoutTip, 0.11, porcelain)
	bufBox(solid, potPos + b * Vector3(-potDir * (potR + 0.15), potH * 0.56, 0.0), Vector3(0.09, potH * 0.44, 0.10), goldTrim, b)
	bufBox(solid, potPos + b * Vector3(-potDir * (potR + 0.06), potH * 0.74, 0.0), Vector3(0.22, 0.08, 0.10), porcelain, b)
	bufBox(solid, potPos + b * Vector3(-potDir * (potR + 0.06), potH * 0.38, 0.0), Vector3(0.22, 0.08, 0.10), porcelain, b)
	# Companion porcelain teacup & biscuit stack on opposite side of platter
	var cupPos: Vector3 = baseLocal + b * Vector3(-potDir * longSpan * 0.26, 0.14, thick * 0.08)
	var cupR: float = minf(thick * 0.24, 0.28)
	var cupH: float = clampf(potH * 0.56, 0.38, 0.58)
	bufPrism3D(solid, cupPos, cupR * 1.15, cupR * 1.24, 0.06, 10, trayRim)
	bufPrism3D(solid, cupPos + Vector3(0.0, 0.06, 0.0), cupR * 0.68, cupR * 0.92, cupH, 10, porcelain)
	bufPrism3D(solid, cupPos + Vector3(0.0, 0.06 + cupH - 0.03, 0.0), cupR * 0.80, cupR * 0.80, 0.04, 10, coffeeDark)
	var biscPos: Vector3 = baseLocal + b * Vector3(-potDir * longSpan * 0.22, 0.20, -thick * 0.24)
	bufBox(solid, biscPos, Vector3(0.26, 0.10, 0.24), biscuit, b * Basis(Vector3.UP, 0.22))
	bufBox(solid, biscPos + Vector3(0.0, 0.10, 0.0), Vector3(0.24, 0.09, 0.22), biscuit.lightened(0.10), b * Basis(Vector3.UP, -0.18))

func emitP3OrigamiHedge(solid: MeshBuf, baseLocal: Vector3, visSize: Vector3, alongX: bool, sampleT: float, seedVal: int) -> void:
	var clay: Color = Color("deb78f")
	var foliage: Array[Color] = [Color("81afa0"), Color("a3bf8c"), Color("65988b")]
	var flower: Color = Color("bc90ca") if sampleT < 77.5 else (Color("f17c76") if sampleT < 80.6 else Color("f2c66e"))
	var width: float = visSize.x if alongX else visSize.z
	var depth: float = visSize.z if alongX else visSize.x
	var b: Basis = Basis(Vector3.UP, 0.0 if alongX else PI * 0.5)
	var h: float = visSize.y
	var lip: float = h * 0.32
	bufBox(solid, baseLocal + Vector3.UP * (lip * 0.5), Vector3(width * 0.95, lip, depth * 0.94), clay, b)
	bufBox(solid, baseLocal + Vector3.UP * lip, Vector3(width, 0.11, depth), Color("f6e5bf"), b)
	bufBox(solid, baseLocal + Vector3.UP * (lip + 0.06), Vector3(width * 0.92, 0.06, depth * 0.84), Color("728a74"), b)
	var count: int = clampi(int(round(width / 0.80)), 2, 4)
	for i: int in range(count):
		var u: float = (float(i) + 0.5) / float(count) - 0.5
		var foot: Vector3 = baseLocal + b * Vector3(u * width * 0.95, lip + 0.06, (0.07 if i % 2 == 0 else -0.07) * depth)
		var r: float = minf(depth * 0.40, width * 0.55 / float(count))
		var leafH: float = (h - lip - 0.06) * (1.0 if (i + seedVal) % 2 == 0 else 0.76)
		var tone: Color = foliage[(seedVal + i) % foliage.size()]
		bufPrism3D(solid, foot, r * 0.70, r, leafH * 0.46, 7, tone)
		bufPrism3D(solid, foot + Vector3.UP * (leafH * 0.46), r, r * 0.47, leafH * 0.54, 7, tone.lightened(0.09))
		if i == seedVal % count:
			var bud: Vector3 = foot + Vector3.UP * leafH
			for k: int in range(5):
				var a: float = TAU * float(k) / 5.0
				bufPrism3D(solid, bud + Vector3(cos(a), 0.0, sin(a)) * r * 0.34, r * 0.18, r * 0.29, 0.11, 5, flower)
			bufPrism3D(solid, bud, r * 0.24, r * 0.22, 0.135, 6, Color("ffe4aa"))

func emitP3WoodBlockCluster(solid: MeshBuf, baseLocal: Vector3, visSize: Vector3, alongX: bool, seedVal: int) -> void:
	var honeyOak: Color = Color("e6ba84")
	var warmBirch: Color = Color("f6d6b5")
	var walnut: Color = Color("bd8e6c")
	var terracotta: Color = Color("dc8c70")
	var inkBand: Color = Color("72948b")
	var rotY: float = 0.0 if alongX else PI * 0.5
	var b: Basis = Basis(Vector3.UP, rotY)
	var longSpan: float = visSize.x if alongX else visSize.z
	var thick: float = visSize.z if alongX else visSize.x
	var h: float = visSize.y
	# Warm walnut base plinth grounded at y=0
	bufBox(solid, baseLocal + Vector3(0.0, 0.09, 0.0), Vector3(longSpan * 0.96, 0.18, thick * 0.94), walnut, b)
	if seedVal % 2 == 0:
		# Stepped wooden tabletop arch + chamfered terracotta dowel column
		var archW: float = longSpan * 0.60
		var archX: float = -longSpan * 0.16
		var archH: float = clampf(h * 0.84, 0.72, 1.46)
		for side: float in [-1.0, 1.0]:
			bufBox(solid, baseLocal + b * Vector3(archX + side * archW * 0.34, 0.18 + archH * 0.44, 0.0), Vector3(archW * 0.26, archH * 0.88, thick * 0.76), honeyOak, b)
		bufBox(solid, baseLocal + b * Vector3(archX, 0.18 + archH - 0.10, 0.0), Vector3(archW * 1.02, 0.20, thick * 0.82), warmBirch, b)
		bufBox(solid, baseLocal + b * Vector3(archX, 0.18 + archH + 0.03, 0.0), Vector3(archW * 0.68, 0.06, thick * 0.42), inkBand, b)
		var cylPos: Vector3 = baseLocal + b * Vector3(longSpan * 0.30, 0.18, 0.0)
		var cylR: float = minf(thick * 0.32, longSpan * 0.18)
		bufPrism3D(solid, cylPos, cylR, cylR * 0.92, h * 0.66, 8, terracotta)
		bufPrism3D(solid, cylPos + Vector3(0.0, h * 0.66, 0.0), cylR * 0.94, cylR * 0.22, 0.22, 8, honeyOak)
	else:
		# Asymmetric Bauhaus wooden geometric desk pillars + tilted birch prism cap
		var tallW: float = longSpan * 0.46
		var tallH: float = maxf(0.68, h - 0.22)
		var shortW: float = longSpan * 0.40
		var shortH: float = tallH * 0.58
		bufBox(solid, baseLocal + b * Vector3(-longSpan * 0.20, 0.18 + tallH * 0.5, 0.0), Vector3(tallW, tallH, thick * 0.78), honeyOak, b)
		bufBox(solid, baseLocal + b * Vector3(-longSpan * 0.20, 0.18 + tallH * 0.74, 0.0), Vector3(tallW + 0.04, 0.09, thick * 0.82), inkBand, b)
		bufBox(solid, baseLocal + b * Vector3(longSpan * 0.24, 0.18 + shortH * 0.5, 0.0), Vector3(shortW, shortH, thick * 0.72), warmBirch, b)
		var capPoly: PackedVector2Array = PackedVector2Array([Vector2(-shortW * 0.46, 0.0), Vector2(shortW * 0.46, 0.0), Vector2(-shortW * 0.18, 0.36)])
		bufFlatPoly(solid, capPoly, thick * 0.66, terracotta, b, baseLocal + b * Vector3(longSpan * 0.24, 0.18 + shortH, 0.0))

func buildP3StorybookObstacles() -> void:
	var tierSpecs: Array[Array] = [
		["P3", 75.88, 79.66],
		["P3B", 83.26, 87.12],
	]
	var activeTiers: Array[Array] = []
	for ts: Array in tierSpecs:
		var midT: float = (float(ts[1]) + float(ts[2])) * 0.5
		if isFlushPlazaAt(midT):
			activeTiers.append(ts)
	if activeTiers.is_empty():
		return
	var turnsArray: PackedFloat64Array = level.get("turns")
	var pointsArray: PackedVector3Array = level.get("points")
	var firstStart: float = float(activeTiers[0][1])
	var lastEnd: float = float(activeTiers[activeTiers.size() - 1][2])
	var fromPt: Vector3 = level.call("routePosition", firstStart)
	var toPt: Vector3 = level.call("routePosition", lastEnd)
	var refDeckY: float = roadDeckYAt((firstStart + float(activeTiers[0][2])) * 0.5)
	var zoneOrigin: Vector3 = Vector3((fromPt.x + toPt.x) * 0.5, refDeckY, (fromPt.z + toPt.z) * 0.5)

	var visualRoot: Node3D = Node3D.new()
	visualRoot.name = "P3StorybookObstaclesVisual"
	visualRoot.position = zoneOrigin
	add_child(visualRoot)

	var colBody: StaticBody3D = StaticBody3D.new()
	colBody.name = "P3PlazaObstaclesBody"
	colBody.position = zoneOrigin
	colBody.collision_layer = 4
	colBody.collision_mask = 0
	colBody.set_meta("time", (firstStart + lastEnd) * 0.5)
	colBody.set_meta("baseTransform", colBody.transform)
	colBody.set_meta("motion", {"type": "static_plaza", "entranceMode": "static_plaza", "overhead": false})
	colBody.set_meta("role", "plaza_obstacle")
	colBody.set_meta("kind", "cupcat")
	add_child(colBody)
	obstacleBodies.append(colBody)

	var solidBuf: MeshBuf = MeshBuf.new()
	var placedCount: int = 0
	var minExtraP3: float = 0.16
	var minAbsClearP3: float = 1.66
	var p3LocalFootprints: Array[Rect2] = []
	var p3PlacedStyles: Array[int] = []
	var teaIslandPositions: Array[Vector2] = []
	# Per screen-side (0 = screen-left, 1 = screen-right) anti-repetition & cross-mix trackers
	var sideLastType: Array[int] = [-1, -1]
	var sideTypeCounts: Array[Array] = [[0, 0, 0, 0], [0, 0, 0, 0]]
	var spineAcross: Vector2 = Vector2(-0.70710678, 0.70710678)

	var screenSideFor: Callable = func(ptXZ: Vector2, refTime: float, tStart: float, tEnd: float) -> int:
		var rp: Vector3 = level.call("routePosition", clampf(refTime, tStart, tEnd))
		var rel: Vector2 = ptXZ - Vector2(rp.x, rp.z)
		return 0 if rel.dot(spineAcross) >= 0.0 else 1

	var teaSpacingOk: Callable = func(ptXZ: Vector2) -> bool:
		for tp: Vector2 in teaIslandPositions:
			if ptXZ.distance_squared_to(tp) < 7.5 * 7.5:
				return false
		return true

	var nearbyHasStyle: Callable = func(ptXZ: Vector2, styleId: int, radius: float) -> bool:
		var rSq: float = radius * radius
		for i: int in range(p3LocalFootprints.size()):
			if p3PlacedStyles[i] == styleId and ptXZ.distance_squared_to(p3LocalFootprints[i].get_center()) < rSq:
				return true
		return false

	var pickMixedStyle: Callable = func(sideIdx: int, ptXZ: Vector2, allowLongWall: bool, allowTea: bool, seedVal: int) -> int:
		var counts: Array = sideTypeCounts[sideIdx]
		var lastT: int = sideLastType[sideIdx]
		if allowLongWall:
			# Long courtyard partitions alternate organically between Book Walls (0) and Origami Hedges (2)
			var near0: bool = bool(nearbyHasStyle.call(ptXZ, 0, 3.2))
			var near2: bool = bool(nearbyHasStyle.call(ptXZ, 2, 3.2))
			if near0 and not near2:
				return 2
			if near2 and not near0:
				return 0
			var c0: int = int(counts[0])
			var c2: int = int(counts[2])
			if lastT == 0:
				return 2
			if lastT == 2:
				return 0
			if c0 < c2:
				return 0
			if c2 < c0:
				return 2
			return 0 if ((seedVal * 5 + sideIdx) % 2 == 0) else 2
		# Curated sparse Grand Teapot & Teacup Islands (up to 6 total across both tiers, <=3 per side, >=7.5m apart)
		if allowTea and teaIslandPositions.size() < 6 and int(counts[1]) < 3 and lastT != 1 and bool(teaSpacingOk.call(ptXZ)):
			if ((seedVal * 7 + sideIdx * 3) % 2 == 0) or (int(counts[1]) == 0 and colBody.get_child_count() >= 2):
				return 1
		# Cross-mix Book Wall (0), Origami Hedge (2), and Warm Wooden Block (3) — never repeating or doubling nearby
		var candidates: Array[int] = [0, 2, 3]
		var bestStyle: int = 3
		var bestScore: float = 1.0e9
		for st: int in candidates:
			var sc: float = float(int(counts[st])) + (2.5 if st == lastT else 0.0) + (4.0 if bool(nearbyHasStyle.call(ptXZ, st, 3.2)) else 0.0)
			sc += fposmod(sin(float(seedVal * 19 + st * 37 + sideIdx * 11)) * 43758.5453, 1.0) * 0.65
			if sc < bestScore:
				bestScore = sc
				bestStyle = st
		return bestStyle

	var emitAndRecordP3: Callable = func(styleIdx: int, sideIdx: int, candXZ: Vector2, visSize: Vector3, alongX: bool, sampleT: float, seedVal: int, tierDeckY: float) -> void:
		var localBase: Vector3 = Vector3(candXZ.x - zoneOrigin.x, tierDeckY - zoneOrigin.y, candXZ.y - zoneOrigin.z)
		if styleIdx == 0:
			emitP3BookWall(solidBuf, localBase, visSize, alongX, seedVal)
		elif styleIdx == 1:
			emitP3TeaIsland(solidBuf, localBase, visSize, alongX, seedVal)
			teaIslandPositions.append(candXZ)
		elif styleIdx == 2:
			emitP3OrigamiHedge(solidBuf, localBase, visSize, alongX, sampleT, seedVal)
		else:
			emitP3WoodBlockCluster(solidBuf, localBase, visSize, alongX, seedVal)
		addForgivingBoxCollider(colBody, Vector3(candXZ.x, tierDeckY + visSize.y * 0.5, candXZ.y), zoneOrigin, visSize, 0.84)
		var hXZ: Vector2 = Vector2(visSize.x * 0.5, visSize.z * 0.5)
		var rect: Rect2 = Rect2(candXZ - hXZ, hXZ * 2.0)
		flushObstacleFootprints.append(rect)
		p3LocalFootprints.append(rect)
		p3PlacedStyles.append(styleIdx)
		sideLastType[sideIdx] = styleIdx
		sideTypeCounts[sideIdx][styleIdx] = int(sideTypeCounts[sideIdx][styleIdx]) + 1
		placedCount += 1

	var overshootAlreadyCovered: Callable = func(probeXZ: Vector2) -> bool:
		var probeBox: Rect2 = Rect2(probeXZ - Vector2(0.55, 0.55), Vector2(1.10, 1.10))
		for fp: Rect2 in p3LocalFootprints:
			if probeBox.intersects(fp):
				return true
		return false

	for tierSpec: Array in activeTiers:
		var p3Start: float = float(tierSpec[1])
		var p3End: float = float(tierSpec[2])
		var deckY: float = roadDeckYAt((p3Start + p3End) * 0.5)

		# Pass 1A: Continuous 2.2-3.4m Low Courtyard Walls (Book Walls & Origami Planter Hedges) spanning adjacent corners
		for turnIdx: int in range(turnsArray.size()):
			var tTurn: float = turnsArray[turnIdx]
			if tTurn < p3Start - 0.10 or tTurn > p3End + 0.10:
				continue
			if isInAirborneGap(tTurn):
				continue
			if ((turnIdx * 5 + 1) % 3) == 2 and tTurn < p3End - 0.35:
				continue
			var corner: Vector3 = pointsArray[turnIdx + 1]
			var parity: int = turnIdx % 2
			var dirIn: Vector3 = Vector3.RIGHT if parity == 0 else Vector3.BACK
			var dirOut: Vector3 = Vector3.BACK if parity == 0 else Vector3.RIGHT
			var localHw: float = float(level.call("corridorHalfWidthAt", tTurn))
			var reqClear: float = maxf(localHw + minExtraP3, minAbsClearP3)
			var placedWall: bool = false
			for wallLen: float in [3.85, 3.15, 2.65, 2.25]:
				var wallThick: float = 0.88
				var wallAlongX: bool = (parity == 1)
				var visW: float = wallLen if wallAlongX else wallThick
				var visD: float = wallThick if wallAlongX else wallLen
				var halfXZ: Vector2 = Vector2(visW * 0.5, visD * 0.5)
				var halfIn: float = wallThick * 0.5
				for extra: float in [0.05, 0.20, 0.42]:
					for bias: float in [-0.65, -0.35, 0.0, 0.35, -0.95, 0.95, -1.25, 1.25]:
						var cand3: Vector3 = corner + dirIn * (reqClear + halfIn + extra) + dirOut * bias
						var candXZ: Vector2 = Vector2(cand3.x, cand3.z)
						if canPlaceFlushObstacle(candXZ, halfXZ, deckY, minExtraP3, minAbsClearP3, 4, 0.18):
							var sIdx: int = int(screenSideFor.call(candXZ, tTurn, p3Start, p3End))
							var stWall: int = int(pickMixedStyle.call(sIdx, candXZ, true, false, turnIdx))
							var wallH: float = clampf(1.00 + float((turnIdx * 3) % 4) * 0.15, 0.92, 1.48) if stWall == 0 else clampf(0.92 + float((turnIdx * 3) % 4) * 0.13, 0.88, 1.38)
							emitAndRecordP3.call(stWall, sIdx, candXZ, Vector3(visW, wallH, visD), wallAlongX, tTurn, turnIdx, deckY)
							placedWall = true
							break
					if placedWall:
						break
				if placedWall:
					break

		# Pass 1B: Uncovered Turn Corners -> Curated Tea Islands, Warm Wooden Desk Blocks, Compact Book/Hedge Clusters
		for turnIdx: int in range(turnsArray.size()):
			var tTurn: float = turnsArray[turnIdx]
			if tTurn < p3Start - 0.10 or tTurn > p3End + 0.10:
				continue
			if isInAirborneGap(tTurn):
				continue
			var corner: Vector3 = pointsArray[turnIdx + 1]
			var parity: int = turnIdx % 2
			var dirIn: Vector3 = Vector3.RIGHT if parity == 0 else Vector3.BACK
			var dirOut: Vector3 = Vector3.BACK if parity == 0 else Vector3.RIGHT
			var localHw: float = float(level.call("corridorHalfWidthAt", tTurn))
			var reqClear: float = maxf(localHw + minExtraP3, minAbsClearP3)
			var probe3: Vector3 = corner + dirIn * (reqClear + 0.56)
			if bool(overshootAlreadyCovered.call(Vector2(probe3.x, probe3.z))):
				continue
			var sideEst: int = int(screenSideFor.call(Vector2(probe3.x, probe3.z), tTurn, p3Start, p3End))
			var styleIdx: int = int(pickMixedStyle.call(sideEst, Vector2(probe3.x, probe3.z), false, true, turnIdx))
			var alongPerpX: bool = (parity == 1)
			var depthIn: float = 1.12 if styleIdx == 1 else (1.02 if styleIdx == 3 else 0.96)
			var widthPerp: float = 1.68 if styleIdx == 1 else (1.42 if styleIdx == 3 else 1.78)
			var visW: float = depthIn if parity == 0 else widthPerp
			var visD: float = widthPerp if parity == 0 else depthIn
			var visH: float = clampf(1.08 + float((turnIdx * 5) % 5) * 0.18, 0.95, 1.82)
			if styleIdx == 2:
				visH = clampf(visH, 0.88, 1.38)
			elif styleIdx == 1:
				visH = clampf(visH, 1.15, 1.66)
			var halfXZ: Vector2 = Vector2(visW * 0.5, visD * 0.5)
			var halfIn: float = depthIn * 0.5
			var placedCorner: bool = false
			for extra: float in [0.05, 0.18, 0.38, 0.68]:
				for bias: float in [0.0, -0.34, 0.34, -0.72, 0.72, -1.25, 1.25]:
					var cand3: Vector3 = corner + dirIn * (reqClear + halfIn + extra) + dirOut * bias
					var candXZ: Vector2 = Vector2(cand3.x, cand3.z)
					if canPlaceFlushObstacle(candXZ, halfXZ, deckY, minExtraP3, minAbsClearP3, 4, 0.16):
						emitAndRecordP3.call(styleIdx, sideEst, candXZ, Vector3(visW, visH, visD), alongPerpX, tTurn, turnIdx, deckY)
						placedCorner = true
						break
				if placedCorner:
					break
			if not placedCorner:
				var fbThick: float = 0.80
				var fbSpan: float = 2.48
				var fbW: float = fbThick if parity == 0 else fbSpan
				var fbD: float = fbSpan if parity == 0 else fbThick
				var fbSize: Vector3 = Vector3(fbW, clampf(visH, 0.96, 1.56), fbD)
				var fbHalf: Vector2 = Vector2(fbW * 0.5, fbD * 0.5)
				var fbStyle: int = 3 if styleIdx == 1 else styleIdx
				for extraF: float in [0.02, 0.16, 0.36]:
					var placedFb: bool = false
					for biasF: float in [-0.55, 0.0, 0.55, -0.95, 0.95]:
						var candF: Vector3 = corner + dirIn * (reqClear + fbThick * 0.5 + extraF) + dirOut * biasF
						var candFXZ: Vector2 = Vector2(candF.x, candF.z)
						if canPlaceFlushObstacle(candFXZ, fbHalf, deckY, minExtraP3, minAbsClearP3, 4, 0.10):
							emitAndRecordP3.call(fbStyle, sideEst, candFXZ, fbSize, alongPerpX, tTurn, turnIdx + 13, deckY)
							placedFb = true
							break
					if placedFb:
						break

		# Pass 2: Inner-Cut & Outer-Flank Courtyard Walls along Straightaways (cross-mixed hedges, book walls, wood blocks)
		for segIdx: int in range(turnsArray.size()):
			var segStart: float = 0.0 if segIdx == 0 else turnsArray[segIdx - 1]
			var segEnd: float = turnsArray[segIdx]
			if segEnd < p3Start - 0.05 or segStart > p3End + 0.05:
				continue
			var pA: Vector3 = pointsArray[segIdx]
			var pB: Vector3 = pointsArray[segIdx + 1]
			var alongX: bool = (segIdx % 2 == 0)
			var dirAlong: Vector3 = Vector3.RIGHT if alongX else Vector3.BACK
			var dirNext: Vector3 = Vector3.BACK if alongX else Vector3.RIGHT
			var segLen: float = (pB.x - pA.x) if alongX else (pB.z - pA.z)
			if segLen < 1.5:
				continue
			var steps: int = maxi(1, int(floor(segLen / 2.25)))
			for sIdx: int in range(steps):
				var u: float = (float(sIdx) + 0.5) / float(steps)
				var sampleT: float = lerpf(segStart, segEnd, u)
				if sampleT < p3Start + 0.04 or sampleT > p3End - 0.04:
					continue
				if isInAirborneGap(sampleT) or isInJumpRamp(sampleT):
					continue
				var basePt: Vector3 = pA.lerp(pB, u)
				var localHw: float = float(level.call("corridorHalfWidthAt", sampleT))
				var reqClear: float = maxf(localHw + minExtraP3, minAbsClearP3)
				for flankSign: float in [1.0, -1.0]:
					var estPt: Vector3 = basePt + dirNext * (flankSign * (reqClear + 0.55))
					var sIdxSide: int = int(screenSideFor.call(Vector2(estPt.x, estPt.z), sampleT, p3Start, p3End))
					var useLong: bool = segLen >= 3.20
					var styleIdx: int = int(pickMixedStyle.call(sIdxSide, Vector2(estPt.x, estPt.z), useLong, not useLong, segIdx * 3 + sIdx + (1 if flankSign > 0.0 else 4)))
					var lenAlong: float = clampf(minf(segLen * 0.68, 2.75), 1.95, 2.75) if useLong else (1.85 if styleIdx == 1 else (1.42 if styleIdx == 3 else 1.78))
					var thickCross: float = 1.16 if styleIdx == 1 else 0.96
					var visW: float = lenAlong if alongX else thickCross
					var visD: float = thickCross if alongX else lenAlong
					var visH: float = clampf(0.96 + float((segIdx * 3 + sIdx * 2) % 5) * 0.19, 0.90, 1.78)
					if styleIdx == 2:
						visH = clampf(visH, 0.88, 1.38)
					elif styleIdx == 1:
						visH = clampf(visH, 1.15, 1.62)
					var halfXZ: Vector2 = Vector2(visW * 0.5, visD * 0.5)
					var halfCross: float = thickCross * 0.5
					var placedFlank: bool = false
					for extra: float in [0.05, 0.24, 0.56]:
						for alongShift: float in [0.0, 0.52, -0.52]:
							var cand3: Vector3 = basePt + dirAlong * alongShift + dirNext * (flankSign * (reqClear + halfCross + extra))
							var candXZ: Vector2 = Vector2(cand3.x, cand3.z)
							if canPlaceFlushObstacle(candXZ, halfXZ, deckY, minExtraP3, minAbsClearP3, 4, 0.18):
								emitAndRecordP3.call(styleIdx, sIdxSide, candXZ, Vector3(visW, visH, visD), alongX, sampleT, segIdx * 5 + sIdx, deckY)
								placedFlank = true
								break
						if placedFlank:
							break

		# Pass 3: Curated Outer Tabletop Courtyard Clusters (seals wide open pockets with varied low walls & blocks)
		for segIdx: int in range(turnsArray.size()):
			var segStart: float = 0.0 if segIdx == 0 else turnsArray[segIdx - 1]
			var segEnd: float = turnsArray[segIdx]
			if segEnd < p3Start or segStart > p3End:
				continue
			var pA: Vector3 = pointsArray[segIdx]
			var pB: Vector3 = pointsArray[segIdx + 1]
			var alongX: bool = (segIdx % 2 == 0)
			var dirNext: Vector3 = Vector3.BACK if alongX else Vector3.RIGHT
			var segLen3: float = (pB.x - pA.x) if alongX else (pB.z - pA.z)
			var steps3: int = maxi(1, int(floor(segLen3 / 2.4)))
			for k3: int in range(steps3):
				var u3: float = (float(k3) + 0.5) / float(steps3)
				var sampleT: float = lerpf(segStart, segEnd, u3)
				if sampleT < p3Start + 0.04 or sampleT > p3End - 0.04:
					continue
				if isInAirborneGap(sampleT) or isInJumpRamp(sampleT):
					continue
				var midPt: Vector3 = pA.lerp(pB, u3)
				var localHw: float = float(level.call("corridorHalfWidthAt", sampleT))
				var reqClear: float = maxf(localHw + minExtraP3, minAbsClearP3)
				for flankSign: float in [1.0, -1.0]:
					for rIdx3: int in range(4):
						var baseRowDist: float = [1.35, 2.35, 3.25, 4.15][rIdx3]
						var rowStagger: float = (0.28 if ((k3 + rIdx3) % 2 == 0) else -0.24) if rIdx3 >= 1 else 0.0
						var rowDist: float = baseRowDist + rowStagger
						var probeXZ: Vector2 = Vector2((midPt + dirNext * (flankSign * (reqClear + rowDist))).x, (midPt + dirNext * (flankSign * (reqClear + rowDist))).z)
						var sIdxOut: int = int(screenSideFor.call(probeXZ, sampleT, p3Start, p3End))
						var wantWallOut: bool = ((segIdx + k3 + sIdxOut) % 3 != 2)
						var styleIdx: int = int(pickMixedStyle.call(sIdxOut, probeXZ, wantWallOut, true, segIdx * 7 + k3 * 3 + (2 if flankSign > 0.0 else 5)))
						var longOut: float = 1.72 if styleIdx == 1 else (2.40 if wantWallOut else 1.48)
						var thickOut: float = 1.12 if styleIdx == 1 else 0.98
						var visW: float = longOut if alongX else thickOut
						var visD: float = thickOut if alongX else longOut
						var visH: float = clampf(0.98 + float((segIdx + k3) % 4) * 0.22, 0.92, 1.76)
						if styleIdx == 2:
							visH = minf(visH, 1.38)
						elif styleIdx == 1:
							visH = clampf(visH, 1.18, 1.56)
						var halfXZ: Vector2 = Vector2(visW * 0.5, visD * 0.5)
						var cand3: Vector3 = midPt + dirNext * (flankSign * (reqClear + (halfXZ.y if alongX else halfXZ.x) + rowDist))
						var candXZ: Vector2 = Vector2(cand3.x, cand3.z)
						if canPlaceFlushObstacle(candXZ, halfXZ, deckY, minExtraP3, minAbsClearP3, 3, 0.28):
							emitAndRecordP3.call(styleIdx, sIdxOut, candXZ, Vector3(visW, visH, visD), alongX, sampleT, segIdx * 11 + k3 + 3, deckY)

	var dcAdded: int = 0
	var solidView: MeshInstance3D = attachMacroBuf(visualRoot, "P3PlazaObstaclesSolid", solidBuf, vertexMaterial, 165.0)
	if solidView != null:
		solidView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		dcAdded += 1
	registerStaticVisualZone(visualRoot, 67.5, 91.5)
	flushObstacleStats["P3"] = {
		"count": colBody.get_child_count(),
		"dc": dcAdded,
		"colliders": colBody.get_child_count(),
		"leftMix": sideTypeCounts[0],
		"rightMix": sideTypeCounts[1],
		"teaIslands": teaIslandPositions.size(),
	}

func emitP2BlueprintWingAccent(solid: MeshBuf, glass: MeshBuf, baseLocal: Vector3, alongX: bool, seedVal: int) -> void:
	var navy: Color = Color("38597e")
	var steel: Color = Color("527292")
	var cyanGlass: Color = Color(0.32, 0.86, 0.96, 0.44)
	var gold: Color = Color("f0c76e")
	var rotY: float = 0.0 if alongX else PI * 0.5
	var b: Basis = Basis(Vector3.UP, rotY)
	# Slim elevation datum stake + translucent drafting set-square triangle grounded on wingTopY
	bufBox(solid, baseLocal + Vector3(0.0, 0.045, 0.0), Vector3(0.46, 0.09, 0.46), navy, b)
	if seedVal % 2 == 0:
		var triPoly: PackedVector2Array = PackedVector2Array([Vector2(-0.52, 0.0), Vector2(0.52, 0.0), Vector2(-0.52, 1.48)])
		bufFlatPoly(glass, triPoly, 0.07, cyanGlass, b, baseLocal + Vector3(0.0, 0.09, 0.0))
		bufBeam(solid, baseLocal + b * Vector3(-0.52, 0.09, 0.0), baseLocal + b * Vector3(-0.52, 1.57, 0.0), 0.06, navy)
		bufBeam(solid, baseLocal + b * Vector3(-0.52, 0.09, 0.0), baseLocal + b * Vector3(0.52, 0.09, 0.0), 0.06, navy)
		bufBeam(solid, baseLocal + b * Vector3(-0.52, 1.57, 0.0), baseLocal + b * Vector3(0.52, 0.09, 0.0), 0.05, gold)
	else:
		bufBox(solid, baseLocal + Vector3(0.0, 0.88, 0.0), Vector3(0.11, 1.60, 0.11), steel, b)
		bufBox(solid, baseLocal + b * Vector3(0.0, 1.38, 0.0), Vector3(0.52, 0.07, 0.07), gold, b)
		bufBox(solid, baseLocal + b * Vector3(0.0, 0.92, 0.0), Vector3(0.34, 0.055, 0.055), Color("4ee0ee"), b)
		bufBox(solid, baseLocal + Vector3(0.0, 1.72, 0.0), Vector3(0.16, 0.16, 0.16), gold, b * Basis(Vector3.UP, PI * 0.25))

func emitP4SundialWingAccent(solid: MeshBuf, baseLocal: Vector3, alongX: bool, seedVal: int) -> void:
	var stone: Color = Color("cfc6b4")
	var bronzeDark: Color = Color("655067")
	var bronzeGold: Color = Color("e5aa5d")
	var rotY: float = 0.0 if alongX else PI * 0.5
	var b: Basis = Basis(Vector3.UP, rotY)
	# Carved sandstone plinth + dark bronze column + angled bronze gnomon blade
	bufPrism3D(solid, baseLocal, 0.30, 0.26, 0.24, 6, stone)
	bufBox(solid, baseLocal + Vector3(0.0, 0.72, 0.0), Vector3(0.20, 0.96, 0.20), bronzeDark, b)
	bufRing3D(solid, baseLocal + Vector3(0.0, 1.18, 0.0), 0.24, 0.05, 10, bronzeGold)
	var gnomonPoly: PackedVector2Array = PackedVector2Array([Vector2(-0.18, 0.0), Vector2(0.18, 0.0), Vector2(0.28 if seedVal % 2 == 0 else -0.28, 0.78)])
	bufFlatPoly(solid, gnomonPoly, 0.07, bronzeGold, b, baseLocal + Vector3(0.0, 1.18, 0.0))

func emitP7HeartWingAccent(solid: MeshBuf, glow: MeshBuf, baseLocal: Vector3, alongX: bool, seedVal: int) -> void:
	var amethyst: Color = Color("6f4862")
	var roseGold: Color = Color("f6bb9b")
	var crimsonPulse: Color = Color("ff5c82")
	var ivoryGlow: Color = Color("ffe6dc")
	var rotY: float = 0.0 if alongX else PI * 0.5
	var b: Basis = Basis(Vector3.UP, rotY)
	# Amethyst crystal socket + asymmetric rose-gold prongs + glowing heart-pulse crystal shard
	bufPrism3D(solid, baseLocal, 0.28, 0.22, 0.26, 6, amethyst)
	bufBeam(solid, baseLocal + b * Vector3(-0.14, 0.24, 0.0), baseLocal + b * Vector3(-0.22, 1.56, 0.0), 0.065, roseGold)
	bufBeam(solid, baseLocal + b * Vector3(0.14, 0.24, 0.0), baseLocal + b * Vector3(0.20, 1.18, 0.0), 0.065, roseGold)
	var tiltB: Basis = b * Basis(Vector3.FORWARD, deg_to_rad(8.0 if seedVal % 2 == 0 else -8.0))
	bufPrism3D(glow, baseLocal + Vector3(0.0, 0.34, 0.0), 0.14, 0.02, 1.48, 4, crimsonPulse if seedVal % 2 == 0 else ivoryGlow, tiltB)
	bufRing3D(glow, baseLocal + Vector3(0.0, 0.28, 0.0), 0.26, 0.04, 10, roseGold)

func buildAsymmetricWingAccents() -> void:
	var td: Variant = level.get("trackDesign")
	if td == null or not (td as Object).has_method("asymmetricSlabProfile"):
		return
	if not level.has_method("routeFormModeAt"):
		return
	var turnsArray: PackedFloat64Array = level.get("turns")
	var pointsArray: PackedVector3Array = level.get("points")
	var wingConfigs: Array[Dictionary] = [
		{"id": "P2", "start": 30.20, "end": 39.80, "showStart": 22.0, "showEnd": 46.5, "maxCount": 7},
		{"id": "P4", "start": 88.80, "end": 99.00, "showStart": 83.0, "showEnd": 104.0, "maxCount": 7},
		{"id": "P7", "start": 185.00, "end": 190.20, "showStart": 179.0, "showEnd": 198.0, "maxCount": 6},
	]
	for cfg: Dictionary in wingConfigs:
		var zoneId: String = str(cfg["id"])
		var zStart: float = float(cfg["start"])
		var zEnd: float = float(cfg["end"])
		var maxCount: int = int(cfg["maxCount"])
		var fromPt: Vector3 = level.call("routePosition", zStart)
		var toPt: Vector3 = level.call("routePosition", zEnd)
		var baseDeckY: float = roadDeckYAt((zStart + zEnd) * 0.5)
		var zoneOrigin: Vector3 = Vector3((fromPt.x + toPt.x) * 0.5, baseDeckY, (fromPt.z + toPt.z) * 0.5)
		var solidBuf: MeshBuf = MeshBuf.new()
		var auxBuf: MeshBuf = MeshBuf.new()
		var placedPts: Array[Vector2] = []
		var wingCount: int = 0
		for segIdx: int in range(turnsArray.size()):
			if wingCount >= maxCount:
				break
			var t0: float = 0.0 if segIdx == 0 else turnsArray[segIdx - 1]
			var t1: float = turnsArray[segIdx]
			var mid: float = (t0 + t1) * 0.5
			if mid < zStart or mid > zEnd:
				continue
			if str(level.call("routeFormModeAt", mid)) != "asymmetric":
				continue
			if isInAirborneGap(mid) or isInJumpRamp(mid) or isInAirborneGap(t0) or isInAirborneGap(t1):
				continue
			var pA: Vector3 = pointsArray[segIdx]
			var pB: Vector3 = pointsArray[segIdx + 1]
			var alongX: bool = (segIdx % 2 == 0)
			var segLen: float = (pB.x - pA.x) if alongX else (pB.z - pA.z)
			if segLen < 3.05:
				continue
			var uSample: float = 0.80
			var ext: Vector2 = (td as Object).call("asymmetricSlabProfile", mid, segIdx, uSample, segLen, false, 0.0)
			if ext.x < 1.20:
				continue
			var tSample: float = lerpf(t0, t1, uSample)
			var hw: float = float(level.call("corridorHalfWidthAt", tSample))
			var wingOuterDist: float = hw + ext.x
			var centerOffset: float = clampf(wingOuterDist - 0.34, hw + 0.85, wingOuterDist - 0.24)
			if centerOffset - 0.26 < hw + 0.55:
				continue
			var segPt: Vector3 = pA.lerp(pB, uSample)
			var negDir: Vector3 = Vector3(0.0, 0.0, -1.0) if alongX else Vector3(-1.0, 0.0, 0.0)
			var accentWorldXZ: Vector2 = Vector2(segPt.x + negDir.x * centerOffset, segPt.z + negDir.z * centerOffset)
			# Strict minimum separation between curated accents + zero encroachment on route/milestones/macros
			var tooClose: bool = false
			for prevPt: Vector2 in placedPts:
				if accentWorldXZ.distance_squared_to(prevPt) < 6.2 * 6.2:
					tooClose = true
					break
			if tooClose:
				continue
			if not boxClearsFlushRoute(accentWorldXZ, Vector2(0.28, 0.28), 0.55, hw + 0.55):
				continue
			if not clearOfVisualExclusions(accentWorldXZ, 1.10, 0.55):
				continue
			var wingTopY: float = roadDeckYAt(tSample) - 0.08
			var localBase: Vector3 = Vector3(accentWorldXZ.x - zoneOrigin.x, wingTopY - zoneOrigin.y, accentWorldXZ.y - zoneOrigin.z)
			if zoneId == "P2":
				emitP2BlueprintWingAccent(solidBuf, auxBuf, localBase, alongX, wingCount)
			elif zoneId == "P4":
				emitP4SundialWingAccent(solidBuf, localBase, alongX, wingCount)
			else:
				emitP7HeartWingAccent(solidBuf, auxBuf, localBase, alongX, wingCount)
			placedPts.append(accentWorldXZ)
			wingCount += 1
		if wingCount > 0:
			var wRoot: Node3D = Node3D.new()
			wRoot.name = "%sCantileverWingAccents" % zoneId
			wRoot.position = zoneOrigin
			add_child(wRoot)
			var dcZone: int = 0
			var sView: MeshInstance3D = attachMacroBuf(wRoot, "%sWingAccentsSolid" % zoneId, solidBuf, vertexMaterial, 155.0)
			if sView != null:
				dcZone += 1
			if auxBuf.count > 0:
				var auxMat: Material = plazaGlassMaterial if zoneId == "P2" else plazaGlowMaterial
				var aView: MeshInstance3D = attachMacroBuf(wRoot, "%sWingAccentsAux" % zoneId, auxBuf, auxMat, 155.0)
				if aView != null:
					dcZone += 1
			registerStaticVisualZone(wRoot, float(cfg["showStart"]), float(cfg["showEnd"]))
			flushObstacleStats[zoneId + "_wings"] = {"count": wingCount, "dc": dcZone}

func buildCue(group: Node3D, cue: Dictionary) -> void:
	var kind: String = str(cue.get("kind", "cube"))
	var settings: Dictionary = cue.get("gameplay", {})
	var family: String = str(settings.get("family", familyFor(kind)))
	group.set_meta("role", str(settings.get("role", roleFor(kind))))
	var start: float = float(cue.get("start", 0.0))
	var end: float = float(cue.get("end", start + 1.0))
	var midTime: float = (start + end) * 0.5
	var plazaTheme: String = plazaThemeAt(midTime)
	var frontCamera: bool = inFrontCameraWindow(midTime)
	var ink: Color = Color(str(cue.get("ink", "e3e8df")))
	var accent: Color = Color(str(cue.get("accent", "73a7bf")))
	var trim: bool = bool(settings.get("trimToRoute", false))
	# Route P1-P4, P6-P7 plazas (plus P3 V4 mv-25-angel) through zero-collider Macro-Vignettes;
	# P5_isolation (109.22-117.92s) restores v25 dense shutter_slide guide blocks + isolation portal.
	if (not plazaTheme.is_empty() and plazaTheme != "isolation") or str(cue.get("id", "")) == "mv-25-angel":
		if buildPlazaMacroForCue(group, cue, plazaTheme):
			return
	var portal: bool = kind in ["shield", "unlock"] or (kind == "isolation" and start > 113.6)
	if portal:
		group.set_meta("role", "portal")
		var portalTime: float = findSolidTimeInSpan(midTime, start, end)
		var portalClearance: float = clearanceAtTime(portalTime)
		var portalHalf: float = clampf(portalClearance + 0.95, 2.25, 4.45)
		var pParts: Array[Dictionary] = portalParts(ink, accent, kind, portalHalf)
		var pPlacement: Dictionary = placeEntity(pParts, portalTime, 1.0, true, 0.0)
		if not pPlacement.is_empty():
			pPlacement["portalHalf"] = portalHalf
			if plazaTheme == "isolation":
				pPlacement["plazaStageSunk"] = false
				var pCenter: Vector3 = pPlacement["center"] as Vector3
				var pFrame: Basis = pPlacement["frame"] as Basis
				for pSide: float in [-1.0, 1.0]:
					var pillarPos: Vector3 = pCenter + pFrame.x * (pSide * portalHalf)
					p5PortalPillars.append(Vector2(pillarPos.x, pillarPos.z))
			buildEntity(group, cue, pParts, pPlacement, 0, true, family)
		if plazaTheme == "isolation":
			buildP5IsolationGuides(group, cue, family)
		return
	if plazaTheme == "isolation":
		var builtGuides: int = buildP5IsolationGuides(group, cue, family)
		if builtGuides > 0:
			return
	var overlapsOrbit360: bool = end >= ORBIT_360_WINDOW.x and start <= ORBIT_360_WINDOW.y
	var count: int = 1 if (frontCamera or overlapsOrbit360 or (end - start) < 4.6) else 2
	var bothSides: bool = false
	for sample: int in range(count):
		var rawTime: float = lerpf(start, end, (float(sample) + 0.5) / maxf(float(count), 1.0))
		var time: float = findSolidTimeInSpan(rawTime, start, end)
		var inOrbit360: bool = inOrbit360CameraWindow(time) or overlapsOrbit360
		var scale: float = float(settings.get("scale", 1.0))
		var heightScale: float = float(settings.get("heightScale", 1.0))
		if inFrontCameraWindow(time):
			heightScale = minf(heightScale, 0.25)
			scale = minf(scale, 0.78)
		if inOrbit360:
			scale = minf(scale, 0.85)
		var preferredSide: float = float(settings.get("side", -1.0 if sample % 2 == 0 else 1.0))
		if kind in ["eggplant", "tomato", "cupcat", "timeline", "recovery"]:
			preferredSide = -1.0 if kind in ["eggplant", "tomato", "cupcat", "timeline"] else 1.0
		var sides: Array[float] = []
		if bothSides and not trim:
			sides.append(-1.0)
			sides.append(1.0)
		else:
			sides.append(preferredSide)
		for outward: float in sides:
			var parts: Array[Dictionary] = nativeParts(kind, family, sample * 2 + (1 if outward > 0.0 else 0) + int(round(start)), ink, accent, cue)
			for part: Dictionary in parts:
				var outline: PackedVector2Array = part["polygon"]
				for vertex: int in range(outline.size()):
					outline[vertex] *= scale
				part["polygon"] = outline
				part["height"] = float(part["height"]) * heightScale
				part["base"] = float(part["base"]) * heightScale
			# Strict 360-deg orbit exclusion zone (147.00-159.20s, R < 32m): hard-cap all roadside props <= 0.85m!
			if inOrbit360:
				var maxTop: float = 0.0
				for part: Dictionary in parts:
					maxTop = maxf(maxTop, float(part["base"]) + float(part["height"]))
				if maxTop > 0.72:
					var capRatio: float = 0.72 / maxTop
					for part: Dictionary in parts:
						part["height"] = float(part["height"]) * capRatio
						part["base"] = float(part["base"]) * capRatio
			var corridorHw: float = float(level.call("corridorHalfWidthAt", time)) if level != null and level.has_method("corridorHalfWidthAt") else 1.35
			var isNarrowCorridor: bool = corridorHw <= 1.05 and not isInJumpRamp(time) and not isInAirborneGap(time)
			var minExtra: float = 2.4 if inFrontCameraWindow(time) else (0.22 if isNarrowCorridor else 1.25)
			var placement: Dictionary = placeEntity(parts, time, outward, trim, minExtra)
			if placement.is_empty():
				layoutFailures.append("%s:%d:%d" % [str(cue.get("id", kind)), sample, int(outward)])
				continue
			if inOrbit360:
				placement["orbitLowCap"] = true
			buildEntity(group, cue, parts, placement, sample, trim, family)

func square(center: Vector2, half: Vector2) -> PackedVector2Array:
	return PackedVector2Array([center + Vector2(-half.x, -half.y), center + Vector2(half.x, -half.y), center + half, center + Vector2(-half.x, half.y)])

func disc(center: Vector2, radius: Vector2, count: int = 16) -> PackedVector2Array:
	var result: PackedVector2Array = []
	for index: int in range(count):
		var angle: float = float(index) * TAU / float(count)
		result.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	return result

func beam(from: Vector2, to: Vector2, width: float) -> PackedVector2Array:
	var lateral: Vector2 = (to - from).normalized().orthogonal() * width * 0.5
	return PackedVector2Array([from - lateral, to - lateral, to + lateral, from + lateral])

func addPart(result: Array[Dictionary], outline: PackedVector2Array, height: float, color: Color, base: float = 0.0, taper: float = 1.0) -> void:
	result.append({"polygon": outline, "height": height, "color": color, "base": base, "overhead": false, "taper": taper})

func portalParts(ink: Color, accent: Color, kind: String, portalHalf: float = 3.35) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for side: float in [-1.0, 1.0]:
		addPart(result, square(Vector2(side * portalHalf, 0.0), Vector2(0.46, 0.52)), 4.45, ink, 0.0, 0.68)
		addPart(result, square(Vector2(side * portalHalf, 0.0), Vector2(0.68, 0.74)), 0.28, accent)
		if kind == "isolation":
			for along: float in [-2.0, 2.0]:
				addPart(result, square(Vector2(side * portalHalf, along), Vector2(0.24, 0.28)), 3.9, ink, 0.0, 0.75)
	addPart(result, square(Vector2.ZERO, Vector2(portalHalf + 0.50, 0.42)), 0.36, accent)
	result[-1]["overhead"] = true
	if kind == "unlock":
		addPart(result, square(Vector2.ZERO, Vector2(0.95, 0.44)), 0.48, Color("d8ba75"))
		result[-1]["overhead"] = true
		for side: float in [-1.0, 1.0]:
			addPart(result, square(Vector2(side * 0.75, 0.0), Vector2(0.14, 0.36)), 0.52, ink)
			result[-1]["overhead"] = true
	elif kind == "shield":
		addPart(result, PackedVector2Array([Vector2(-0.95, -0.42), Vector2(0.95, -0.42), Vector2(0.7, 0.42), Vector2(0.0, 0.62), Vector2(-0.7, 0.42)]), 0.48, ink)
		result[-1]["overhead"] = true
	return result

func addArc(result: Array[Dictionary], center: Vector2, radius: Vector2, width: float, height: float, color: Color, from: float = 0.0, to: float = TAU, count: int = 20) -> void:
	for index: int in range(count):
		var first: float = lerpf(from, to, float(index) / float(count))
		var last: float = lerpf(from, to, float(index + 1) / float(count))
		var a: Vector2 = Vector2(cos(first), sin(first))
		var b: Vector2 = Vector2(cos(last), sin(last))
		addPart(result, PackedVector2Array([center + a * (radius - Vector2.ONE * width * 0.5), center + a * (radius + Vector2.ONE * width * 0.5), center + b * (radius + Vector2.ONE * width * 0.5), center + b * (radius - Vector2.ONE * width * 0.5)]), height, color)

func meaningFor(kind: String, caption: String = "") -> String:
	match kind:
		"power": return "Broken power-button ring and switch contact"
		"protection", "shield": return "Protection shield and safe passage through its shell"
		"objects": return "Object-creation sockets with assembled primitives"
		"database": return "Stacked database disks and connected parameter ports"
		"loading": return "Segmented initialization buffer and terminal connectors"
		"cube": return "Simulation cubes assembling the executable world"
		"shutdown": return "Empty simulation chassis after shutdown"
		"points": return "Dimension axes with ordered coordinate nodes"
		"circle": return "Circumference with radial ticks and a tangent entry"
		"gender": return "AM-to-PM clock with day/night face, sun and crescent moon" if "PM" in caption else "Male and female configuration symbols"
		"recovery": return "Backup clock with counter-clockwise restore arrow"
		"sine": return "Sine-wave conductors bordering the route"
		"current": return "Alternating-current wave and direct-current straight conductor"
		"memory": return "Six-cell memory modules with exposed contact pins"
		"timeline": return "Bound calendar pages for the AD-to-BC time reversal"
		"fastforward": return "Twin fast-forward arrowheads"
		"eggplant": return "Purple eggplant body, green calyx and stem"
		"tomato": return "Faceted red tomato with a five-leaf green calyx"
		"cupcat": return "Coffee cup with handle and a cat with ears, eyes and curled tail"
		"angel": return "Paired angel wings, central body and halo"
		"crown": return "Royal crown representing the assigned role"
		"unlock": return "Opened lock over an access portal"
		"vibrations": return "Tuning fork and resonance base"
		"isolation": return "Isolation cell with aligned bars and overhead threshold"
		"trash": return "Hollow recycle bin with rim and discarded data blocks"
		"warning": return "Curved optical shutter blades framing blind-vision passage"
		"error": return "Red warning triangle and raised exclamation mark"
		"access": return "Locked access module with a keyhole"
		"feeling": return "Feeling-index gauge with colored sectors and needle"
		"arguments": return "Mismatched argument plugs and rejected red data contacts"
		"code": return "Executable-code terminal with keyboard and prompt"
		"announce": return "Announcement loudspeaker and sound-wave rings"
		"stable": return "Stable storage tile matrix"
		"cpu": return "Processor package, center die and four banks of contact pins"
		"trap": return "Radial trap web and reinforced perimeter"
		"spider": return "Spider body, eight bent legs and signal-red eyes"
		"search": return "Magnifying glass and search handle"
		"question": return "Password lock with six input cells"
		"heart": return "Continuous faceted heart boundary with colored chamber pieces"
		"exit": return "Open exit doorway with an outward arrow"
	return "Simulation object"

func addRaisedArc(result: Array[Dictionary], center: Vector2, radius: Vector2, width: float, height: float, color: Color, base: float, from: float = 0.0, to: float = TAU, count: int = 20) -> void:
	var start: int = result.size()
	addArc(result, center, radius, width, height, color, from, to, count)
	for index: int in range(start, result.size()):
		result[index]["base"] = base

func addDome(result: Array[Dictionary], center: Vector2, radius: Vector2, height: float, color: Color) -> void:
	addPart(result, disc(center, radius, 10), height * 0.58, color, 0.0, 0.78)
	addPart(result, disc(center, radius * 0.78, 10), height * 0.42, color.lightened(0.08), height * 0.58, 0.34)

func addClock(result: Array[Dictionary], ink: Color, accent: Color, restore: bool = false) -> void:
	addPart(result, disc(Vector2.ZERO, Vector2.ONE * 3.1, 16), 0.5, Color("23313d"))
	addRaisedArc(result, Vector2.ZERO, Vector2.ONE * 2.85, 0.28, 0.3, ink, 0.5, 0.0, TAU, 16)
	for index: int in range(12):
		var angle: float = float(index) * TAU / 12.0
		var normal: Vector2 = Vector2.from_angle(angle)
		addPart(result, beam(normal * 2.2, normal * 2.58, 0.14 if index % 3 != 0 else 0.24), 0.15, ink, 0.6)
	addPart(result, beam(Vector2.ZERO, Vector2(-1.35, 1.3), 0.2), 0.2, accent, 0.7)
	addPart(result, beam(Vector2.ZERO, Vector2(0.4, -1.9), 0.14), 0.22, ink, 0.75)
	addPart(result, disc(Vector2.ZERO, Vector2.ONE * 0.27, 8), 0.3, accent, 0.65)
	if restore:
		addRaisedArc(result, Vector2.ZERO, Vector2.ONE * 3.55, 0.35, 0.4, accent, 0.1, PI * 0.15, PI * 1.8, 14)
		addPart(result, PackedVector2Array([Vector2(2.7, -2.0), Vector2(4.25, -1.8), Vector2(3.4, -3.4)]), 0.65, accent)

func addLock(result: Array[Dictionary], ink: Color, accent: Color, opened: bool = false) -> void:
	addPart(result, square(Vector2(0.0, -0.9), Vector2(2.05, 1.55)), 2.05, ink, 0.0, 0.9)
	addPart(result, square(Vector2(0.0, -0.9), Vector2(1.82, 1.35)), 0.14, accent, 2.05)
	addRaisedArc(result, Vector2(0.65 if opened else 0.0, 0.95), Vector2(1.42, 1.9), 0.32, 0.46, ink, 1.85, 0.0 if opened else -0.25, PI * 1.05, 10)
	addPart(result, disc(Vector2(0, -0.6), Vector2.ONE * 0.4, 8), 0.1, Color("1b222a"), 2.26)
	addPart(result, square(Vector2(0, -1.2), Vector2(0.18, 0.55)), 0.1, Color("1b222a"), 2.27)

func nativeParts(kind: String, family: String, seed: int, ink: Color, accent: Color, cue: Dictionary = {}) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var dark: Color = Color("142532")
	var gold: Color = Color("c9a65f")
	var green: Color = Color("347d54")
	var cyan: Color = Color("49becd")
	match family:
		"circuit":
			match kind:
				"power":
					addArc(result, Vector2.ZERO, Vector2(2.5, 2.8), 0.46, 1.55, ink, PI * 0.68, PI * 2.32, 14)
					addPart(result, beam(Vector2(0.0, 3.25), Vector2(0.0, 0.65), 0.48), 2.35, accent, 0.0, 0.82)
					addPart(result, disc(Vector2(0.0, 3.25), Vector2.ONE * 0.42, 8), 2.45, gold, 0.0, 0.72)
				"protection":
					var shell: PackedVector2Array = PackedVector2Array([Vector2(-2.4, -2.5), Vector2(2.4, -2.5), Vector2(2.2, 1.5), Vector2(0.0, 3.4), Vector2(-2.2, 1.5)])
					for index: int in range(shell.size()):
						addPart(result, beam(shell[index], shell[(index + 1) % shell.size()], 0.48), 1.65, ink)
					addPart(result, PackedVector2Array([Vector2(-0.95, 0.05), Vector2(-0.2, -0.7), Vector2(1.15, 0.85), Vector2(0.75, 1.2), Vector2(-0.2, 0.05), Vector2(-0.6, 0.42)]), 1.95, accent)
				"objects":
					var tone: Color = ink if seed % 2 == 0 else accent
					addPart(result, square(Vector2.ZERO, Vector2(1.75, 2.5)), 0.36, dark)
					addPart(result, disc(Vector2(0.0, 1.15), Vector2.ONE * 0.98, 10), 1.85, tone, 0.36, 0.78)
					addPart(result, disc(Vector2(0.0, 1.15), Vector2.ONE * 1.12, 10), 0.24, gold, 2.21)
					addPart(result, PackedVector2Array([Vector2(-1.12, -2.05), Vector2(1.08, -2.05), Vector2(-1.12, -0.25)]), 1.58, accent if seed % 2 == 0 else ink, 0.36, 0.86)
				"database":
					for layer: int in range(4):
						addPart(result, disc(Vector2(4.2, 0), Vector2(2.3, 2.3), 12), 0.55, ink if layer % 2 == 0 else accent, float(layer) * 0.68)
					for index: int in range(3):
						var socket: Vector2 = Vector2(-4.0, float(index) * 2.3 - 2.3)
						addPart(result, square(socket, Vector2(1.4, 0.8)), 0.65, dark)
						addPart(result, square(socket, Vector2(1.1, 0.5)), 0.85, accent)
						addPart(result, beam(socket + Vector2(1.2, 0), Vector2(2.2, socket.y), 0.18), 0.35, gold)
				_:
					addPart(result, square(Vector2.ZERO, Vector2(1.0, 5.2)), 0.36, dark)
					for index: int in range(6):
						addPart(result, square(Vector2(0.0, float(index) * 1.6 - 4.0), Vector2(0.68, 0.62)), 0.85 + float(index) * 0.18, accent if index <= (seed / 2) + 3 else ink, 0.36, 0.82)
		"cube":
			if kind == "shutdown":
				var sVar: int = abs(seed) % 3
				if sVar == 0:
					for x: float in [-2.4, 2.4]:
						for z: float in [-2.4, 2.4]:
							addPart(result, square(Vector2(x, z), Vector2.ONE * 0.3), 4.2, ink)
					for z: float in [-2.4, 2.4]:
						addPart(result, square(Vector2(0, z), Vector2(2.4, 0.3)), 0.6, accent, 3.6)
					for x: float in [-2.4, 2.4]:
						addPart(result, square(Vector2(x, 0), Vector2(0.3, 2.4)), 0.6, ink, 3.6)
				elif sVar == 1:
					# Stepped hollow skeleton chassis
					addPart(result, square(Vector2.ZERO, Vector2(2.6, 2.6)), 0.32, dark)
					for idx: int in range(4):
						var sx: float = -1.85 if idx % 2 == 0 else 1.85
						var sz: float = -1.85 if idx < 2 else 1.85
						addPart(result, square(Vector2(sx, sz), Vector2.ONE * 0.36), 2.4 + float(idx) * 0.65, ink if idx % 2 == 0 else accent, 0.32)
					addPart(result, square(Vector2.ZERO, Vector2(0.72, 0.72)), 0.95, accent, 0.32, 0.72)
				else:
					# Open cantilevered corner frame
					for sx: float in [-2.2, 2.2]:
						addPart(result, square(Vector2(sx, -1.8), Vector2(0.34, 0.34)), 3.65, ink)
					addPart(result, square(Vector2(0.0, -1.8), Vector2(2.2, 0.34)), 0.45, accent, 3.2)
					addPart(result, square(Vector2(0.0, 1.4), Vector2(1.45, 0.95)), 1.45, dark, 0.0, 0.85)
					addPart(result, square(Vector2(0.0, 1.4), Vector2(0.95, 0.62)), 0.16, accent, 1.45)
			else:
				var cVar: int = abs(seed) % 3
				if cVar == 0:
					for index: int in range(3):
						var center: Vector2 = Vector2(float(index % 2) * 2.5 - 1.25, float(index) * 2.8 - 2.8)
						var height: float = 1.4 + float((index + seed) % 3) * 0.85
						addPart(result, square(center, Vector2.ONE * 1.1), height, ink if index % 2 == 0 else accent)
						addPart(result, square(center, Vector2.ONE * 0.77), 0.035, dark if index % 2 == 0 else ink, height)
				elif cVar == 1:
					# Hollow notched frame + floating central core
					addPart(result, square(Vector2.ZERO, Vector2(2.2, 3.1)), 0.34, dark)
					for side: float in [-1.0, 1.0]:
						addPart(result, square(Vector2(side * 1.55, 0.0), Vector2(0.45, 2.6)), 2.85, ink if side < 0.0 else accent, 0.34, 0.84)
					addPart(result, square(Vector2.ZERO, Vector2(0.72, 0.72)), 1.95, accent, 0.34, 0.70)
				else:
					# 3-tier cantilevered stepped monolith cluster
					addPart(result, square(Vector2(-0.6, -2.1), Vector2(1.35, 1.25)), 1.25, dark)
					addPart(result, square(Vector2(0.4, 0.0), Vector2(1.15, 1.35)), 2.55, ink, 0.0, 0.88)
					addPart(result, square(Vector2(-0.4, 2.2), Vector2(0.92, 1.05)), 3.65, accent, 0.0, 0.78)
					addPart(result, square(Vector2(-0.4, 2.2), Vector2(0.55, 0.62)), 0.14, gold, 3.65)
		"points":
			addPart(result, beam(Vector2(0, -4.5), Vector2(0, 4.5), 0.24), 0.35, ink)
			for index: int in range(4):
				var center: Vector2 = Vector2(0, float(index) * 2.3 - 3.45)
				addPart(result, disc(center, Vector2.ONE * (0.65 + float(index) * 0.12), 10), 0.9 + float(index) * 0.45, accent)
		"ring":
			if kind == "circle":
				addArc(result, Vector2.ZERO, Vector2(2.85, 2.85), 0.42, 1.15, ink, 0.0, TAU, 16)
				addRaisedArc(result, Vector2.ZERO, Vector2(1.75, 1.75), 0.22, 0.55, accent, 0.35, 0.0, TAU, 12)
				addPart(result, disc(Vector2.ZERO, Vector2.ONE * 0.48, 8), 1.55, gold, 0.0, 0.72)
				for index: int in range(12):
					var angle: float = float(index) * TAU / 12.0
					var inner: Vector2 = Vector2(cos(angle) * 2.95, sin(angle) * 2.95)
					var outer: Vector2 = Vector2(cos(angle) * 3.55, sin(angle) * 3.55)
					addPart(result, beam(inner, outer, 0.16), 1.35, accent if index % 3 == 0 else ink)
			elif kind == "recovery":
				addPart(result, square(Vector2.ZERO, Vector2(1.08, 1.08)), 0.34, Color("3c4956"))
				addPart(result, square(Vector2.ZERO, Vector2(0.82, 0.82)), 2.55, Color("d8d4ca"), 0.34, 0.68)
				addRaisedArc(result, Vector2.ZERO, Vector2(1.18, 1.18), 0.18, 0.24, accent, 1.45, PI * 0.15, PI * 1.85, 16)
				addPart(result, PackedVector2Array([Vector2(0.85, -0.7), Vector2(1.48, -0.58), Vector2(1.08, -1.25)]), 0.36, RED, 1.4)
				addPart(result, disc(Vector2.ZERO, Vector2.ONE * 0.38, 8), 0.55, RED, 2.89, 0.45)
			elif "PM" in str(cue.get("caption", "")):
				var clockStart: int = result.size()
				addClock(result, ink, cyan)
				for side: float in [-1.0, 1.0]:
					var sector: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
					for index: int in range(17):
						var angle: float = float(index) * PI / 16.0 + (-PI * 0.5 if side > 0.0 else PI * 0.5)
						sector.append(Vector2.from_angle(angle) * 2.65)
					addPart(result, sector, 0.04, Color("20334b") if side > 0.0 else Color("7c633a"), 0.51)
				var sun: Vector2 = Vector2(-1.35, -0.9)
				addPart(result, disc(sun, Vector2.ONE * 0.32, 16), 0.09, gold, 0.6)
				for index: int in range(8):
					var normal: Vector2 = Vector2.from_angle(float(index) * TAU / 8.0)
					addPart(result, beam(sun + normal * 0.43, sun + normal * 0.61, 0.07), 0.09, gold, 0.6)
				addRaisedArc(result, Vector2(1.35, 0.85), Vector2.ONE * 0.48, 0.14, 0.09, Color("99becb"), 0.6, PI * 0.2, PI * 1.8, 10)
				for partIndex: int in range(clockStart, result.size()):
					var outline: PackedVector2Array = result[partIndex]["polygon"]
					for vertex: int in range(outline.size()):
						outline[vertex] = outline[vertex] * 0.76 + Vector2(0.0, 0.85)
					result[partIndex]["polygon"] = outline
			else:
				addArc(result, Vector2(0, -0.4), Vector2.ONE * 2.15, 0.55, 1.4, ink, 0, TAU, 14)
				if seed % 2 == 0:
					addPart(result, beam(Vector2(1.5, 1.1), Vector2(3.4, 3.0), 0.55), 1.4, accent)
					addPart(result, PackedVector2Array([Vector2(2.0, 3.2), Vector2(3.7, 3.6), Vector2(3.3, 1.9)]), 1.4, accent)
				else:
					addPart(result, beam(Vector2(0, -2.1), Vector2(0, -4.3), 0.55), 1.4, accent)
					addPart(result, beam(Vector2(-1.2, -3.3), Vector2(1.2, -3.3), 0.55), 1.4, accent)
		"wave":
			var strand: float = -1.0 if seed % 2 == 0 else 1.0
			var amplitude: float = 0.0 if kind == "current" and strand > 0.0 else 1.35
			for index: int in range(14):
				var z: float = float(index) * 0.95 - 6.65
				var nextZ: float = z + 0.95
				var x: float = sin(z * 0.58) * amplitude
				var nextX: float = sin(nextZ * 0.58) * amplitude
				addPart(result, beam(Vector2(x, z), Vector2(nextX, nextZ), 0.48), 1.05, accent if strand < 0.0 else ink, 0.0, 0.84)
		"memory":
			addPart(result, square(Vector2.ZERO, Vector2(2.15, 4.2)), 0.35, dark)
			for index: int in range(6):
				var center: Vector2 = Vector2(float(index % 2) * 1.9 - 0.95, float(index / 2) * 2.3 - 2.3)
				addPart(result, square(center, Vector2(0.72, 0.84)), 0.8 + float(index) * 0.16, accent if index < 5 else RED, 0.35)
			for index: int in range(7):
				for side: float in [-1.0, 1.0]:
					addPart(result, square(Vector2(side * 2.4, float(index) * 1.1 - 3.3), Vector2(0.35, 0.15)), 0.25, gold)
		"timeline":
			if kind == "fastforward":
				addPart(result, square(Vector2.ZERO, Vector2(3.3, 2.8)), 0.28, dark)
				for index: int in range(2):
					var x: float = float(index) * 2.4 - 2.2
					addPart(result, PackedVector2Array([Vector2(x, -2), Vector2(x + 2.2, 0), Vector2(x, 2)]), 1.1, accent if index == 0 else ink, 0.28)
			else:
				for layer: int in range(3):
					addPart(result, square(Vector2(float(layer) * 0.12, float(layer) * 0.12), Vector2(2.65, 3.3)), 0.2, ink.darkened(float(2 - layer) * 0.1), float(layer) * 0.22)
				addPart(result, square(Vector2(0, 2.3), Vector2(2.6, 0.8)), 0.18, accent, 0.66)
				for x: float in [-1.6, 1.6]:
					addRaisedArc(result, Vector2(x, 2.9), Vector2(0.38, 0.7), 0.15, 0.3, gold, 0.6, 0, TAU, 8)
				for row: int in range(3):
					for column: int in range(3):
						addPart(result, square(Vector2(float(column) * 1.25 - 1.25, float(row) * 1.05 - 1.8), Vector2(0.27, 0.24)), 0.08, accent, 0.66)
		"objects":
			if kind == "eggplant":
				addPart(result, square(Vector2.ZERO, Vector2(1.05, 1.05)), 0.32, Color("b8afa0"))
				addPart(result, disc(Vector2.ZERO, Vector2(0.76, 0.76), 8), 2.15, Color("dfd8c8"), 0.32, 0.76)
				addPart(result, disc(Vector2.ZERO, Vector2(0.62, 0.62), 8), 0.92, Color("6d3b8e"), 2.47, 0.42)
				addPart(result, square(Vector2.ZERO, Vector2(0.42, 0.42)), 0.16, green, 2.42)
			elif kind == "tomato":
				addPart(result, square(Vector2.ZERO, Vector2(1.05, 1.05)), 0.32, Color("b8afa0"))
				addPart(result, disc(Vector2.ZERO, Vector2(0.78, 0.78), 8), 2.05, Color("dfd8c8"), 0.32, 0.78)
				addPart(result, disc(Vector2.ZERO, Vector2(0.68, 0.68), 8), 0.86, Color("d43b49"), 2.37, 0.46)
				addPart(result, square(Vector2.ZERO, Vector2(0.44, 0.44)), 0.15, green, 2.34)
			else:
				addPart(result, square(Vector2.ZERO, Vector2(1.12, 1.48)), 0.32, Color("b8afa0"))
				addPart(result, disc(Vector2(0.0, -0.58), Vector2(0.62, 0.62), 8), 2.15, Color("f4f0e6"), 0.32, 0.86)
				addPart(result, disc(Vector2(0.0, -0.58), Vector2(0.46, 0.46), 8), 0.12, Color("7d5338"), 2.47)
				addPart(result, square(Vector2(0.0, 0.58), Vector2(0.56, 0.56)), 2.35, Color("2b303a"), 0.32, 0.72)
				for side: float in [-1.0, 1.0]:
					addPart(result, PackedVector2Array([Vector2(side * 0.16, 0.42), Vector2(side * 0.44, 0.78), Vector2(side * 0.42, 0.24)]), 0.48, Color("2b303a"), 2.67, 0.55)
		"mechanical":
			if kind == "crown":
				addPart(result, PackedVector2Array([Vector2(-3, -2), Vector2(3, -2), Vector2(3.2, 2.4), Vector2(1.4, 0.7), Vector2(0, 3.3), Vector2(-1.4, 0.7), Vector2(-3.2, 2.4)]), 1.15, gold)
				addPart(result, beam(Vector2(-2.9, -1.3), Vector2(2.9, -1.3), 0.3), 0.18, ink, 1.15)
			elif kind == "angel":
				for side: float in [-1.0, 1.0]:
					var wing: PackedVector2Array = PackedVector2Array([Vector2(side * 0.4, -2.0), Vector2(side * 1.1, 1.4), Vector2(side * 4.8, 3.2), Vector2(side * 4.0, 0.7), Vector2(side * 3.4, 1.0), Vector2(side * 3.0, -0.3), Vector2(side * 2.4, 0.0), Vector2(side * 1.9, -1.4)])
					addPart(result, wing, 0.85, ink)
				addPart(result, disc(Vector2(0, -0.6), Vector2(0.5, 1.4), 10), 1.7, accent)
				addRaisedArc(result, Vector2(0, 2.0), Vector2(0.9, 0.65), 0.2, 0.25, gold, 1.7, 0, TAU, 12)
			elif kind == "vibrations":
				for side: float in [-1.0, 1.0]:
					addPart(result, beam(Vector2(side * 1.7, -1.8), Vector2(side * 1.7, 4.2), 0.75), 1.8, ink)
				addPart(result, beam(Vector2(-1.7, -1.8), Vector2(1.7, -1.8), 0.9), 1.8, ink)
				addPart(result, beam(Vector2(0, -1.8), Vector2(0, -5.5), 0.85), 1.1, accent)
				addPart(result, disc(Vector2(0, -5.5), Vector2(1.5, 1.2), 12), 0.65, dark)
			else:
				addLock(result, ink, accent, true)
		"isolation":
			if kind == "trash":
				addPart(result, square(Vector2.ZERO, Vector2(2.25, 2.8)), 0.35, dark)
				for side: float in [-1.0, 1.0]:
					addPart(result, square(Vector2(side * 2.0, 0), Vector2(0.25, 2.65)), 2.7, ink)
					addPart(result, square(Vector2(0, side * 2.4), Vector2(2.1, 0.25)), 2.7, ink)
				addRaisedArc(result, Vector2(0, -0.1), Vector2(2.3, 2.8), 0.24, 0.25, accent, 2.7, 0, TAU, 14)
				for index: int in range(3):
					addPart(result, square(Vector2(float(index) * 0.8 - 0.8, float(index % 2) * 1.2 - 0.6), Vector2.ONE * 0.45), 0.65, RED, 0.4)
			else:
				addPart(result, square(Vector2.ZERO, Vector2(0.62, 5.6)), 0.3, dark)
				for index: int in range(6):
					addPart(result, square(Vector2(0.0, float(index) * 2.0 - 5.0), Vector2(0.26, 0.28)), 3.6, ink, 0.3, 0.72)
				addPart(result, beam(Vector2(0.0, -5.2), Vector2(0.0, 5.2), 0.22), 0.22, accent, 2.95)
		"warning":
			if kind == "access":
				addLock(result, ink, RED)
			elif kind == "warning":
				addArc(result, Vector2.ZERO, Vector2(2.65, 2.95), 0.52, 0.44, dark, -PI * 0.42, PI * 0.42, 10)
				addRaisedArc(result, Vector2.ZERO, Vector2(2.35, 2.65), 0.38, 1.28, ink, 0.38, -PI * 0.36, PI * 0.36, 10)
				addRaisedArc(result, Vector2.ZERO, Vector2(1.92, 2.18), 0.24, 0.96, cyan, 0.54, -PI * 0.28, PI * 0.28, 8)
				addPart(result, disc(Vector2(0.0, 2.55), Vector2.ONE * 0.36, 8), 1.72, accent, 0.0, 0.72)
			elif kind == "feeling":
				addClock(result, ink, accent)
				for index: int in range(5):
					var angle: float = PI * float(index) / 4.0
					addPart(result, disc(Vector2.from_angle(angle) * 3.4, Vector2.ONE * 0.33, 8), 0.6, RED.lerp(green, float(index) / 4.0))
			else:
				addPart(result, PackedVector2Array([Vector2(-3.0, -2.5), Vector2(3.0, -2.5), Vector2(0, 3.3)]), 0.65, RED)
				addPart(result, square(Vector2(0, 0.6), Vector2(0.22, 1.0)), 0.12, ink, 0.65)
				addPart(result, disc(Vector2(0, -1.3), Vector2.ONE * 0.27, 8), 0.12, ink, 0.65)
		"binary":
			if kind == "code":
				var codeVar: int = abs(seed) % 3
				if codeVar == 0:
					addPart(result, square(Vector2.ZERO, Vector2(2.35, 2.75)), 0.36, dark)
					addPart(result, square(Vector2(0.0, 0.45), Vector2(1.65, 2.05)), 3.55, Color("ece8df"), 0.36, 0.62)
					addPart(result, square(Vector2(0.0, 0.45), Vector2(0.98, 1.22)), 0.14, accent, 3.91)
					addPart(result, square(Vector2(0.0, -1.55), Vector2(1.55, 0.14)), 0.12, cyan, 0.36)
				elif codeVar == 1:
					# Split twin-bay terminal rack with hollow center channel
					addPart(result, square(Vector2.ZERO, Vector2(2.45, 2.65)), 0.32, dark)
					addPart(result, square(Vector2(-1.15, 0.35), Vector2(0.75, 1.85)), 2.95, Color("d8dce2"), 0.32, 0.76)
					addPart(result, square(Vector2(1.15, 0.35), Vector2(0.75, 1.85)), 2.15, Color("2b3544"), 0.32, 0.80)
					addPart(result, square(Vector2(0.0, -1.45), Vector2(1.85, 0.24)), 0.38, accent, 0.32)
				else:
					# Low stepped diagnostic console with angled visor bar
					addPart(result, square(Vector2.ZERO, Vector2(2.25, 2.45)), 0.30, dark)
					addPart(result, square(Vector2(0.0, 0.75), Vector2(1.75, 1.15)), 1.95, Color("26303d"), 0.30, 0.78)
					addPart(result, square(Vector2(0.0, -0.95), Vector2(1.45, 0.62)), 0.92, Color("ece8df"), 0.30, 0.85)
					addPart(result, square(Vector2(0.0, 0.75), Vector2(1.25, 0.24)), 0.14, accent, 2.25)
			elif kind == "announce":
				addPart(result, PackedVector2Array([Vector2(-0.65, -2.4), Vector2(0.65, -2.4), Vector2(2.8, 1.8), Vector2(-2.8, 1.8)]), 1.75, ink)
				addPart(result, square(Vector2(0, 1.8), Vector2(2.45, 0.3)), 0.18, RED, 1.75)
				addRaisedArc(result, Vector2(0, 2.0), Vector2(3.7, 2.6), 0.18, 0.25, accent, 0.2, 0, PI, 10)
			else:
				for side: float in [-1.0, 1.0]:
					addPart(result, square(Vector2(side * 2.0, 0), Vector2(1.15, 2.7)), 1.2, dark)
					for index: int in range(4):
						addPart(result, square(Vector2(side * 0.65, float(index) * 1.15 - 1.7), Vector2(0.8, 0.22)), 0.55, RED if index == 2 else gold, 0.3)
					addPart(result, square(Vector2(side * 2.0, 0), Vector2(0.85, 2.4)), 0.15, accent, 1.2)
		"cpu":
			if kind == "stable":
				addPart(result, square(Vector2.ZERO, Vector2(3.0, 3.0)), 0.3, dark)
				for row: int in range(3):
					for column: int in range(3):
						addPart(result, square(Vector2(float(column) * 1.65 - 1.65, float(row) * 1.65 - 1.65), Vector2.ONE * 0.7), 0.8, accent if row == column else ink, 0.3)
			else:
				addPart(result, square(Vector2.ZERO, Vector2(2.3, 2.3)), 1.2, dark)
				addPart(result, square(Vector2.ZERO, Vector2(1.65, 1.65)), 0.55, cyan.darkened(0.35), 1.2)
				addPart(result, square(Vector2.ZERO, Vector2(1.25, 1.25)), 0.1, Color("adcccd"), 1.75)
				for index: int in range(6):
					var point: float = float(index) * 0.72 - 1.8
					for side: float in [-1.0, 1.0]:
						addPart(result, square(Vector2(point, side * 2.7), Vector2(0.13, 0.55)), 0.5, cyan)
						addPart(result, square(Vector2(side * 2.7, point), Vector2(0.55, 0.13)), 0.5, cyan)
		"trap":
			if kind == "spider":
				addDome(result, Vector2(0, -0.8), Vector2(1.15, 1.7), 1.5, dark)
				addPart(result, disc(Vector2(0, 1.0), Vector2(0.9, 0.9), 10), 1.3, ink)
				for side: float in [-1.0, 1.0]:
					for index: int in range(4):
						var z: float = float(index) * 0.8 - 1.2
						var joint: Vector2 = Vector2(side * 2.4, z + 0.9)
						addPart(result, beam(Vector2(side * 0.8, z), joint, 0.24), 0.95, ink)
						addPart(result, beam(joint, Vector2(side * 3.8, z - 0.7), 0.2), 0.55, ink)
					addPart(result, disc(Vector2(side * 0.32, 1.4), Vector2.ONE * 0.19, 8), 0.05, RED, 1.3)
			else:
				for index: int in range(8):
					var angle: float = float(index) * TAU / 8.0
					addPart(result, beam(Vector2.from_angle(angle) * 0.65, Vector2.from_angle(angle) * 3.8, 0.15), 0.45, ink)
				for radius: float in [1.3, 2.5, 3.7]:
					addArc(result, Vector2.ZERO, Vector2.ONE * radius, 0.13, 0.45, accent, 0, TAU, 8)
		"search":
			if kind == "question":
				addLock(result, ink, gold)
				for index: int in range(6):
					addPart(result, square(Vector2(float(index) * 0.7 - 1.75, -3.4), Vector2(0.25, 0.25)), 0.35, accent)
			else:
				addArc(result, Vector2(0, 0.6), Vector2.ONE * 2.1, 0.5, 1.1, ink, 0, TAU, 14)
				addPart(result, beam(Vector2(1.5, -0.9), Vector2(3.9, -3.3), 0.8), 0.85, accent)
		"heart":
			if kind == "exit":
				var direction: float = 1.0 if seed % 2 == 0 else -1.0
				for side: float in [-1.0, 1.0]:
					addPart(result, square(Vector2(side * 1.65, 0.0), Vector2(0.48, 1.85)), 3.7, ink, 0.0, 0.8)
				addPart(result, square(Vector2.ZERO, Vector2(2.15, 2.05)), 0.42, accent, 3.4)
				addPart(result, PackedVector2Array([Vector2(2.45 * direction, 1.05), Vector2(4.65 * direction, 0.0), Vector2(2.45 * direction, -1.05)]), 0.62, gold)
			else:
				var outline: PackedVector2Array = []
				for index: int in range(16):
					var angle: float = float(index) * TAU / 16.0
					var x: float = pow(sin(angle), 3.0) * 3.1
					var z: float = (13.0 * cos(angle) - 5.0 * cos(2.0 * angle) - 2.0 * cos(3.0 * angle) - cos(4.0 * angle)) / 16.0 * 3.1
					outline.append(Vector2(x, z))
				for index: int in range(outline.size()):
					addPart(result, beam(outline[index], outline[(index + 1) % outline.size()], 0.46), 1.45, RED if index < 8 else ink, 0.0, 0.82)
				addPart(result, disc(Vector2(0.0, 0.15), Vector2(1.15, 1.15), 8), 2.15, gold, 0.0, 0.45)
	return result

func worldPolygon(polygon: PackedVector2Array, center: Vector3, frame: Basis) -> PackedVector2Array:
	var n: int = polygon.size()
	var result: PackedVector2Array = PackedVector2Array()
	result.resize(n)
	var cx: float = center.x
	var cz: float = center.z
	var fxx: float = frame.x.x
	var fxz: float = frame.x.z
	var fzx: float = frame.z.x
	var fzz: float = frame.z.z
	for i: int in range(n):
		var v: Vector2 = polygon[i]
		result[i] = Vector2(cx + fxx * v.x + fzx * v.y, cz + fxz * v.x + fzz * v.y)
	return result

func buildRouteRectIndex() -> void:
	expandedRouteRects.clear()
	expandedRoutePolys.clear()
	routeRectGrid.clear()
	var pts3: PackedVector3Array = table.get("routePoints")
	routePoints2D = PackedVector2Array()
	routePoints2D.resize(pts3.size())
	for idx: int in range(pts3.size()):
		routePoints2D[idx] = Vector2(pts3[idx].x, pts3[idx].z)
	routeSegmentVisit = PackedInt32Array()
	routeSegmentVisit.resize(routeRectangles.size())
	routeSegmentVisit.fill(0)
	routeVisitToken = 0
	for index: int in range(routeRectangles.size()):
		var expanded: Rect2 = routeRectangles[index].grow(segmentEnvelope(index))
		expandedRouteRects.append(expanded)
		var p: Vector2 = expanded.position
		var e: Vector2 = expanded.end
		expandedRoutePolys.append(PackedVector2Array([p, Vector2(e.x, p.y), e, Vector2(p.x, e.y)]))
		var minCx: int = int(floor(p.x / ROUTE_GRID_CELL))
		var maxCx: int = int(floor(e.x / ROUTE_GRID_CELL))
		var minCz: int = int(floor(p.y / ROUTE_GRID_CELL))
		var maxCz: int = int(floor(e.y / ROUTE_GRID_CELL))
		for cx: int in range(minCx, maxCx + 1):
			for cz: int in range(minCz, maxCz + 1):
				var key: Vector2i = Vector2i(cx, cz)
				if not routeRectGrid.has(key):
					routeRectGrid[key] = PackedInt32Array()
				var bucket: PackedInt32Array = routeRectGrid[key]
				bucket.append(index)
				routeRectGrid[key] = bucket

func nextRouteVisitToken() -> int:
	routeVisitToken += 1
	if routeVisitToken > 2000000000:
		routeVisitToken = 1
		routeSegmentVisit.fill(0)
	return routeVisitToken

func polyBoundsFast(polygon: PackedVector2Array) -> Rect2:
	var n: int = polygon.size()
	if n == 0:
		return Rect2()
	var p0: Vector2 = polygon[0]
	var minX: float = p0.x
	var maxX: float = p0.x
	var minY: float = p0.y
	var maxY: float = p0.y
	for i: int in range(1, n):
		var v: Vector2 = polygon[i]
		if v.x < minX: minX = v.x
		elif v.x > maxX: maxX = v.x
		if v.y < minY: minY = v.y
		elif v.y > maxY: maxY = v.y
	return Rect2(Vector2(minX, minY), Vector2(maxX - minX, maxY - minY))

func partsLocalBounds(parts: Array[Dictionary]) -> Rect2:
	var minX: float = INF
	var minY: float = INF
	var maxX: float = -INF
	var maxY: float = -INF
	for part: Dictionary in parts:
		var poly: PackedVector2Array = part["polygon"]
		for i: int in range(poly.size()):
			var v: Vector2 = poly[i]
			if v.x < minX: minX = v.x
			if v.x > maxX: maxX = v.x
			if v.y < minY: minY = v.y
			if v.y > maxY: maxY = v.y
	if is_inf(minX):
		return Rect2()
	return Rect2(Vector2(minX, minY), Vector2(maxX - minX, maxY - minY))

func transformBoundsXZ(localRect: Rect2, center: Vector3, frame: Basis) -> Rect2:
	var fxx: float = frame.x.x
	var fxz: float = frame.x.z
	var fzx: float = frame.z.x
	var fzz: float = frame.z.z
	var cx: float = center.x
	var cz: float = center.z
	var lx0: float = localRect.position.x
	var ly0: float = localRect.position.y
	var lx1: float = localRect.end.x
	var ly1: float = localRect.end.y
	var p0x: float = cx + fxx * lx0 + fzx * ly0
	var p0z: float = cz + fxz * lx0 + fzz * ly0
	var p1x: float = cx + fxx * lx1 + fzx * ly0
	var p1z: float = cz + fxz * lx1 + fzz * ly0
	var p2x: float = cx + fxx * lx1 + fzx * ly1
	var p2z: float = cz + fxz * lx1 + fzz * ly1
	var p3x: float = cx + fxx * lx0 + fzx * ly1
	var p3z: float = cz + fxz * lx0 + fzz * ly1
	var minX: float = minf(minf(p0x, p1x), minf(p2x, p3x))
	var maxX: float = maxf(maxf(p0x, p1x), maxf(p2x, p3x))
	var minZ: float = minf(minf(p0z, p1z), minf(p2z, p3z))
	var maxZ: float = maxf(maxf(p0z, p1z), maxf(p2z, p3z))
	return Rect2(Vector2(minX, minZ), Vector2(maxX - minX, maxZ - minZ))

func queryRouteSegments(bounds: Rect2) -> PackedInt32Array:
	var hits: PackedInt32Array = PackedInt32Array()
	var minCx: int = int(floor(bounds.position.x / ROUTE_GRID_CELL))
	var maxCx: int = int(floor(bounds.end.x / ROUTE_GRID_CELL))
	var minCz: int = int(floor(bounds.position.y / ROUTE_GRID_CELL))
	var maxCz: int = int(floor(bounds.end.y / ROUTE_GRID_CELL))
	var token: int = nextRouteVisitToken()
	for cx: int in range(minCx, maxCx + 1):
		for cz: int in range(minCz, maxCz + 1):
			var bucketVar: Variant = routeRectGrid.get(Vector2i(cx, cz), null)
			if bucketVar == null:
				continue
			var bucket: PackedInt32Array = bucketVar
			for index: int in bucket:
				if routeSegmentVisit[index] == token:
					continue
				routeSegmentVisit[index] = token
				if bounds.intersects(expandedRouteRects[index]):
					hits.append(index)
	return hits

func polygonAreaFast(polygon: PackedVector2Array) -> float:
	var n: int = polygon.size()
	if n < 3:
		return 0.0
	var o: Vector2 = polygon[0]
	var ox: float = o.x
	var oy: float = o.y
	var area: float = 0.0
	for i: int in range(1, n - 1):
		var a: Vector2 = polygon[i]
		var b: Vector2 = polygon[i + 1]
		area += (a.x - ox) * (b.y - oy) - (a.y - oy) * (b.x - ox)
	return area * 0.5

func triangulateFast(polygon: PackedVector2Array) -> PackedInt32Array:
	var n: int = polygon.size()
	if n < 3:
		return PackedInt32Array()
	if n == 3:
		return PackedInt32Array([0, 1, 2])
	var signVal: float = 0.0
	var convex: bool = true
	for i: int in range(n):
		var p0: Vector2 = polygon[i]
		var p1: Vector2 = polygon[(i + 1) % n]
		var p2: Vector2 = polygon[(i + 2) % n]
		var crossVal: float = (p1.x - p0.x) * (p2.y - p1.y) - (p1.y - p0.y) * (p2.x - p1.x)
		if absf(crossVal) > 0.000001:
			if signVal == 0.0:
				signVal = 1.0 if crossVal > 0.0 else -1.0
			elif (crossVal > 0.0 and signVal < 0.0) or (crossVal < 0.0 and signVal > 0.0):
				convex = false
				break
	if convex and signVal != 0.0:
		var tris: PackedInt32Array = PackedInt32Array()
		tris.resize((n - 2) * 3)
		var w: int = 0
		for i: int in range(1, n - 1):
			tris[w] = 0
			tris[w + 1] = i
			tris[w + 2] = i + 1
			w += 3
		return tris
	var local: PackedVector2Array = PackedVector2Array()
	local.resize(n)
	var origin: Vector2 = polygon[0]
	for i: int in range(n):
		local[i] = polygon[i] - origin
	return Geometry2D.triangulate_polygon(local)

func segmentEnvelope(index: int) -> float:
	return maxf(routeHalfWidths[index] + CLEARANCE_MARGIN, MIN_NARROW_CLEARANCE)

func intact(polygon: PackedVector2Array) -> bool:
	var bounds: Rect2 = polyBoundsFast(polygon)
	var hitSegs: PackedInt32Array = queryRouteSegments(bounds)
	for index: int in hitSegs:
		if not Geometry2D.intersect_polygons(polygon, expandedRoutePolys[index]).is_empty():
			return false
	return true

func partsIntactFast(parts: Array[Dictionary], localBounds: Rect2, candidate: Vector3, frame: Basis) -> bool:
	var entityBounds: Rect2 = transformBoundsXZ(localBounds, candidate, frame)
	var hitSegs: PackedInt32Array = queryRouteSegments(entityBounds)
	if hitSegs.is_empty():
		return true
	for part: Dictionary in parts:
		var worldPoly: PackedVector2Array = worldPolygon(part["polygon"], candidate, frame)
		var partBounds: Rect2 = polyBoundsFast(worldPoly)
		for segIdx: int in hitSegs:
			if partBounds.intersects(expandedRouteRects[segIdx]) and not Geometry2D.intersect_polygons(worldPoly, expandedRoutePolys[segIdx]).is_empty():
				return false
	return true

func partsClearP5Route(parts: Array[Dictionary], localBounds: Rect2, candidate: Vector3, frame: Basis) -> bool:
	var entityBounds: Rect2 = transformBoundsXZ(localBounds, candidate, frame)
	var hitSegs: PackedInt32Array = queryRouteSegments(entityBounds.grow(0.45))
	if hitSegs.is_empty():
		return true
	for part: Dictionary in parts:
		var worldPoly: PackedVector2Array = worldPolygon(part["polygon"], candidate, frame)
		var partBounds: Rect2 = polyBoundsFast(worldPoly)
		for segIdx: int in hitSegs:
			var p5Env: float = maxf(routeHalfWidths[segIdx] + 0.52, 1.50)
			var p5Rect: Rect2 = routeRectangles[segIdx].grow(p5Env)
			if not partBounds.intersects(p5Rect):
				continue
			var p: Vector2 = p5Rect.position
			var e: Vector2 = p5Rect.end
			var p5Poly: PackedVector2Array = PackedVector2Array([p, Vector2(e.x, p.y), e, Vector2(p.x, e.y)])
			if not Geometry2D.intersect_polygons(worldPoly, p5Poly).is_empty():
				return false
	return true

func safePiecesP5(polygon: PackedVector2Array) -> Array[PackedVector2Array]:
	var pieces: Array[PackedVector2Array] = []
	var indices: PackedInt32Array = triangulateFast(polygon)
	for index: int in range(0, indices.size(), 3):
		pieces.append(PackedVector2Array([polygon[indices[index]], polygon[indices[index + 1]], polygon[indices[index + 2]]]))
	var bounds: Rect2 = polyBoundsFast(polygon)
	var hitSegs: PackedInt32Array = queryRouteSegments(bounds.grow(0.45))
	for segment: int in hitSegs:
		var p5Env: float = maxf(routeHalfWidths[segment] + 0.52, 1.50)
		var p5Rect: Rect2 = routeRectangles[segment].grow(p5Env)
		var p: Vector2 = p5Rect.position
		var e: Vector2 = p5Rect.end
		var clipPoly: PackedVector2Array = PackedVector2Array([p, Vector2(e.x, p.y), e, Vector2(p.x, e.y)])
		var next: Array[PackedVector2Array] = []
		for piece: PackedVector2Array in pieces:
			next.append_array(table.call("subtractConvex", piece, clipPoly))
		pieces = next
		if pieces.is_empty():
			return pieces
	return pieces

func safePieces(polygon: PackedVector2Array) -> Array[PackedVector2Array]:
	var pieces: Array[PackedVector2Array] = []
	var indices: PackedInt32Array = triangulateFast(polygon)
	for index: int in range(0, indices.size(), 3):
		pieces.append(PackedVector2Array([polygon[indices[index]], polygon[indices[index + 1]], polygon[indices[index + 2]]]))
	var bounds: Rect2 = polyBoundsFast(polygon)
	var hitSegs: PackedInt32Array = queryRouteSegments(bounds)
	for segment: int in hitSegs:
		var next: Array[PackedVector2Array] = []
		var clipPoly: PackedVector2Array = expandedRoutePolys[segment]
		for piece: PackedVector2Array in pieces:
			next.append_array(table.call("subtractConvex", piece, clipPoly))
		pieces = next
		if pieces.is_empty():
			return pieces
	return pieces

func blockedByStory(parts: Array[Dictionary], candidate: Vector3, frame: Basis) -> bool:
	return blockedByStoryFast(parts, partsLocalBounds(parts), candidate, frame)

func blockedByStoryFast(parts: Array[Dictionary], localBounds: Rect2, candidate: Vector3, frame: Basis) -> bool:
	var entityBounds: Rect2 = transformBoundsXZ(localBounds, candidate, frame)
	var nearZones: Array[Dictionary] = []
	for zone: Dictionary in exclusions:
		if entityBounds.grow(float(zone["radius"])).has_point(zone["center"]):
			nearZones.append(zone)
	if nearZones.is_empty():
		return false
	for part: Dictionary in parts:
		var bounds: Rect2 = polyBoundsFast(worldPolygon(part["polygon"], candidate, frame))
		for zone: Dictionary in nearZones:
			if bounds.grow(float(zone["radius"])).has_point(zone["center"]):
				return true
	return false

func hasFloor(point: Vector3) -> bool:
	return not (level.call("floorSurfaceAt", point) as Dictionary).is_empty()

func supportedFootprint(parts: Array[Dictionary], candidate: Vector3, frame: Basis, full: bool) -> bool:
	if not hasFloor(candidate):
		return false
	if not full:
		return true
	var minimum: Vector2 = Vector2(INF, INF)
	var maximum: Vector2 = Vector2(-INF, -INF)
	for part: Dictionary in parts:
		if float(part["base"]) > 0.05 or bool(part.get("overhead", false)):
			continue
		for vertex: Vector2 in part["polygon"]:
			minimum = minimum.min(vertex)
			maximum = maximum.max(vertex)
	if is_inf(minimum.x):
		return true
	var inset: Vector2 = (maximum - minimum) * 0.15
	for corner: Vector2 in [Vector2(minimum.x + inset.x, minimum.y + inset.y), Vector2(maximum.x - inset.x, minimum.y + inset.y), Vector2(maximum.x - inset.x, maximum.y - inset.y), Vector2(minimum.x + inset.x, maximum.y - inset.y)]:
		if not hasFloor(candidate + frame * Vector3(corner.x, 0.0, corner.y)):
			return false
	return true

func placeEntity(parts: Array[Dictionary], time: float, side: float, trim: bool, minExtra: float = 0.0) -> Dictionary:
	var point: Vector3 = level.call("routePosition", time)
	var from: Vector3 = level.call("routePosition", maxf(0.0, time - 0.08))
	var to: Vector3 = level.call("routePosition", minf(float(level.get("duration")), time + 0.08))
	var forward: Vector3 = to - from
	forward.y = 0.0
	forward = forward.normalized()
	var frame: Basis = Basis(Vector3.UP.cross(forward), Vector3.UP, forward)
	var localBounds: Rect2 = partsLocalBounds(parts)
	if trim:
		return {"center": point, "frame": frame, "time": time, "offset": 0.0, "outward": 0.0, "outwardDir": Vector3.ZERO, "supported": false, "localBounds": localBounds}
	var half: float = maxf(absf(localBounds.position.x), absf(localBounds.end.x))
	var baseClearance: float = clearanceAtTime(time)
	var effectiveMinExtra: float = minExtra
	if isInAirborneGap(time):
		effectiveMinExtra = maxf(effectiveMinExtra, 1.65)
	elif isInJumpRamp(time):
		effectiveMinExtra = maxf(effectiveMinExtra, 0.45)
	for extra: float in [0.0, 0.22, 0.48, 0.85, 1.4, 2.2, 3.4, 5.0, 7.2, 10.0, 13.5, 18.0, 23.0]:
		if extra < effectiveMinExtra:
			continue
		for shift: float in [0.0, -1.5, 1.5, -3.2, 3.2, -5.2, 5.2]:
			for outward: float in [side, -side]:
				var distance: float = baseClearance + half + extra
				var candidate: Vector3 = point + frame.x * outward * distance + frame.z * shift
				if blockedByStoryFast(parts, localBounds, candidate, frame):
					continue
				if partsIntactFast(parts, localBounds, candidate, frame):
					var fullySupported: bool = supportedFootprint(parts, candidate, frame, true)
					return {"center": candidate, "frame": frame, "time": time, "offset": distance, "outward": outward, "outwardDir": (frame.x * outward).normalized(), "supported": fullySupported, "localBounds": localBounds}
	return {}

func surfaceHeight(point: Vector2, fallback: float) -> float:
	var key: Vector2i = Vector2i(roundi(point.x * 20.0), roundi(point.y * 20.0))
	var cached: Variant = surfaceCache.get(key, null)
	if cached != null:
		return float(cached)
	var sample: Dictionary = level.call("floorSurfaceAt", Vector3(point.x, fallback, point.y))
	var height: float = float(sample["position"].y) if not sample.is_empty() else fallback
	surfaceCache[key] = height
	return height

func overheadBottom(polygon: PackedVector2Array, fallback: float, sampleTime: float = -1.0) -> float:
	var highest: float = fallback
	var bounds: Rect2 = polyBoundsFast(polygon)
	var points: PackedVector3Array = table.get("routePoints")
	var hitSegs: PackedInt32Array = queryRouteSegments(bounds)
	for index: int in hitSegs:
		if not Geometry2D.intersect_polygons(polygon, expandedRoutePolys[index]).is_empty():
			for point: Vector3 in [points[index], points[index + 1]]:
				highest = maxf(highest, surfaceHeight(Vector2(point.x, point.z), point.y - 0.5))
	var minBottom: float = highest + OVERHEAD_CLEARANCE
	if sampleTime >= 0.0 and level != null and level.has_method("airborneApexAt"):
		var apexY: float = float(level.call("airborneApexAt", sampleTime))
		minBottom = maxf(minBottom, apexY + 2.85)
	return minBottom

func prismBuf(buf: MeshBuf, polygon: PackedVector2Array, origin: Vector3, bottom: float, height: float, color: Color, conform: bool = false, base: float = 0.0, taper: float = 1.0, signedArea: float = 0.0) -> Vector2:
	var n: int = polygon.size()
	var indices: PackedInt32Array = triangulateFast(polygon)
	var triCount: int = indices.size() / 3
	var minimum: float = INF
	var maximum: float = -INF
	var heights: PackedFloat64Array = PackedFloat64Array()
	heights.resize(n)
	var cx: float = 0.0
	var cy: float = 0.0
	if conform:
		for i: int in range(n):
			var pt: Vector2 = polygon[i]
			var fh: float = surfaceHeight(pt, bottom - base) + base
			heights[i] = fh
			if fh < minimum: minimum = fh
			if fh + height > maximum: maximum = fh + height
			cx += pt.x
			cy += pt.y
	else:
		minimum = bottom
		maximum = bottom + height
		heights.fill(bottom)
		for i: int in range(n):
			var pt: Vector2 = polygon[i]
			cx += pt.x
			cy += pt.y
	var invN: float = 1.0 / float(n)
	cx *= invN
	cy *= invN
	var ox: float = origin.x
	var oy: float = origin.y
	var oz: float = origin.z
	var top: PackedVector2Array = PackedVector2Array()
	top.resize(n)
	var maxRSq: float = buf.maxRadiusSq
	for i: int in range(n):
		var pt: Vector2 = polygon[i]
		var tx: float = cx + (pt.x - cx) * taper
		var ty: float = cy + (pt.y - cy) * taper
		top[i] = Vector2(tx, ty)
		var dx0: float = pt.x - ox
		var dz0: float = pt.y - oz
		var r0: float = dx0 * dx0 + dz0 * dz0
		if r0 > maxRSq: maxRSq = r0
		var dx1: float = tx - ox
		var dz1: float = ty - oz
		var r1: float = dx1 * dx1 + dz1 * dz1
		if r1 > maxRSq: maxRSq = r1
	buf.maxRadiusSq = maxRSq

	buf.ensure((2 * triCount + 2 * n) * 3)
	var verts: PackedVector3Array = buf.verts
	var norms: PackedVector3Array = buf.norms
	var cols: PackedColorArray = buf.cols
	var w: int = buf.count
	var startW: int = w
	var darkBot: Color = color.darkened(0.62)
	for ti: int in range(0, indices.size(), 3):
		var ia: int = indices[ti]
		var ib: int = indices[ti + 1]
		var ic: int = indices[ti + 2]
		var ta: Vector2 = top[ia]
		var tb: Vector2 = top[ib]
		var tc: Vector2 = top[ic]
		var va: Vector3 = Vector3(ta.x - ox, heights[ia] + height - oy, ta.y - oz)
		var vb: Vector3 = Vector3(tb.x - ox, heights[ib] + height - oy, tb.y - oz)
		var vc: Vector3 = Vector3(tc.x - ox, heights[ic] + height - oy, tc.y - oz)
		var nrm: Vector3 = (vb - va).cross(vc - va)
		var nSq: float = nrm.length_squared()
		if nSq >= 0.00000001:
			nrm /= sqrt(nSq)
			if nrm.y < 0.0:
				nrm = -nrm
			verts[w] = va; norms[w] = nrm; cols[w] = color
			verts[w + 1] = vb; norms[w + 1] = nrm; cols[w + 1] = color
			verts[w + 2] = vc; norms[w + 2] = nrm; cols[w + 2] = color
			w += 3
		var pa: Vector2 = polygon[ia]
		var pb: Vector2 = polygon[ib]
		var pc: Vector2 = polygon[ic]
		var ba: Vector3 = Vector3(pc.x - ox, heights[ic] - oy, pc.y - oz)
		var bb: Vector3 = Vector3(pb.x - ox, heights[ib] - oy, pb.y - oz)
		var bc: Vector3 = Vector3(pa.x - ox, heights[ia] - oy, pa.y - oz)
		var bnrm: Vector3 = (bb - ba).cross(bc - ba)
		var bnSq: float = bnrm.length_squared()
		if bnSq >= 0.00000001:
			bnrm /= sqrt(bnSq)
			if bnrm.y > 0.0:
				bnrm = -bnrm
			verts[w] = ba; norms[w] = bnrm; cols[w] = darkBot
			verts[w + 1] = bb; norms[w + 1] = bnrm; cols[w + 1] = darkBot
			verts[w + 2] = bc; norms[w + 2] = bnrm; cols[w + 2] = darkBot
			w += 3
	var orientation: float = 1.0 if signedArea >= 0.0 else -1.0
	var contact: Color = color.darkened(0.42) if base < 0.001 else color
	for i: int in range(n):
		var next: int = (i + 1) % n
		var fPt: Vector2 = polygon[i]
		var tPt: Vector2 = polygon[next]
		var ftPt: Vector2 = top[i]
		var ttPt: Vector2 = top[next]
		var hi: float = heights[i]
		var hn: float = heights[next]
		var va: Vector3 = Vector3(fPt.x - ox, hi - oy, fPt.y - oz)
		var vb: Vector3 = Vector3(tPt.x - ox, hn - oy, tPt.y - oz)
		var vat: Vector3 = Vector3(ftPt.x - ox, hi + height - oy, ftPt.y - oz)
		var vbt: Vector3 = Vector3(ttPt.x - ox, hn + height - oy, ttPt.y - oz)
		var outX: float = (tPt.y - fPt.y) * orientation
		var outZ: float = (fPt.x - tPt.x) * orientation
		var n1: Vector3 = (vb - va).cross(vat - va)
		var n1Sq: float = n1.length_squared()
		if n1Sq >= 0.00000001:
			n1 /= sqrt(n1Sq)
			if n1.x * outX + n1.z * outZ < 0.0:
				n1 = -n1
			verts[w] = va; norms[w] = n1; cols[w] = contact
			verts[w + 1] = vb; norms[w + 1] = n1; cols[w + 1] = contact
			verts[w + 2] = vat; norms[w + 2] = n1; cols[w + 2] = color
			w += 3
		var n2: Vector3 = (vbt - vb).cross(vat - vb)
		var n2Sq: float = n2.length_squared()
		if n2Sq >= 0.00000001:
			n2 /= sqrt(n2Sq)
			if n2.x * outX + n2.z * outZ < 0.0:
				n2 = -n2
			verts[w] = vb; norms[w] = n2; cols[w] = contact
			verts[w + 1] = vbt; norms[w + 1] = n2; cols[w + 1] = color
			verts[w + 2] = vat; norms[w + 2] = n2; cols[w + 2] = color
			w += 3
	buf.verts = verts
	buf.norms = norms
	buf.cols = cols
	buf.count = w
	triangleCount += (w - startW) / 3
	return Vector2(minimum, maximum)

func pierPaletteAt(time: float) -> Dictionary:
	if time >= 74.0 and time < 103.5:
		return {"plinth": Color("cfc6b4"), "shaft": Color("9d9483")}
	if time >= 103.5 and time < 131.0:
		return {"plinth": Color("aeb8c4"), "shaft": Color("768392")}
	if time >= 161.75 and time < 184.5:
		return {"plinth": Color("d2cec4"), "shaft": Color("8d949e")}
	if time >= 184.5:
		return {"plinth": Color("2b2342"), "shaft": Color("1c162d")}
	if time >= 24.2 and time < 74.0:
		return {"plinth": Color("1f3550"), "shaft": Color("142438")}
	return {"plinth": Color("1c2a38"), "shaft": Color("121c26")}

func buildEntity(group: Node3D, cue: Dictionary, parts: Array[Dictionary], placement: Dictionary, ordinal: int, trim: bool, family: String) -> void:
	var center: Vector3 = placement["center"]
	var frame: Basis = placement["frame"]
	var timeSample: float = float(placement["time"])
	var routePoint: Vector3 = level.call("routePosition", timeSample)
	var routeAnchor: Dictionary = level.call("floorSurfaceAt", routePoint) as Dictionary
	var anchor: Dictionary = level.call("floorSurfaceAt", center) as Dictionary
	var floorHeight: float = float(anchor["position"].y) if not anchor.is_empty() else (float(routeAnchor["position"].y) if not routeAnchor.is_empty() else routePoint.y - 0.5)
	center.y = floorHeight
	var palette: Dictionary = pierPaletteAt(timeSample)
	var isPlazaStageSunk: bool = bool(placement.get("plazaStageSunk", false))
	var buildParts: Array[Dictionary] = parts
	var pierShaftPolygons: Array[PackedVector2Array] = []
	var outwardSign: float = float(placement.get("outward", 0.0))
	if not trim and not bool(placement.get("supported", false)):
		buildParts = parts.duplicate()
		var minCorner: Vector2 = Vector2(INF, INF)
		var maxCorner: Vector2 = Vector2(-INF, -INF)
		for partItem: Dictionary in parts:
			if bool(partItem.get("overhead", false)):
				continue
			for vertex: Vector2 in partItem["polygon"]:
				minCorner = minCorner.min(vertex)
				maxCorner = maxCorner.max(vertex)
		if not is_inf(minCorner.x):
			var pedestalCenter: Vector2 = (minCorner + maxCorner) * 0.5
			var rimHalf: Vector2 = ((maxCorner - minCorner) * 0.5 + Vector2(0.16, 0.16)).max(Vector2(0.55, 0.55))
			var snugHalf: Vector2 = ((maxCorner - minCorner) * 0.46).max(Vector2(0.45, 0.45))
			var collar: PackedVector2Array = square(pedestalCenter, rimHalf)
			if not intact(worldPolygon(collar, center, frame)):
				collar = square(pedestalCenter, snugHalf)
			if intact(worldPolygon(collar, center, frame)):
				buildParts.append({"polygon": collar, "height": 2.1, "color": palette["plinth"], "base": -2.1, "overhead": false, "taper": 1.04})
			var shaftHalf: Vector2 = ((maxCorner - minCorner) * 0.36).max(Vector2(0.52, 0.52))
			pierShaftPolygons.append(worldPolygon(square(pedestalCenter, shaftHalf), center, frame))
			if absf(outwardSign) > 0.1:
				var tieFrom: Vector2 = pedestalCenter
				var tieTo: Vector2 = Vector2(pedestalCenter.x - outwardSign * minf(float(placement["offset"]) - 0.85, 3.8), pedestalCenter.y)
				if tieFrom.distance_to(tieTo) > 0.45:
					pierShaftPolygons.append(worldPolygon(beam(tieFrom, tieTo, 0.38), center, frame))
	elif trim:
		if isPlazaStageSunk:
			var groundedParts: Array[Dictionary] = []
			for partItem: Dictionary in parts:
				var partCopy: Dictionary = partItem.duplicate()
				if not bool(partCopy.get("overhead", false)):
					partCopy["base"] = float(partCopy["base"]) - PLAZA_STAGE_DROP
					partCopy["height"] = float(partCopy["height"]) + PLAZA_STAGE_DROP
				groundedParts.append(partCopy)
			buildParts = groundedParts
		else:
			var portalHalf: float = float(placement.get("portalHalf", 3.35))
			for side: float in [-1.0, 1.0]:
				var pierOutline: PackedVector2Array = worldPolygon(square(Vector2(side * portalHalf, 0.0), Vector2(0.56, 0.62)), center, frame)
				if intact(pierOutline):
					pierShaftPolygons.append(pierOutline)
				if str(cue.get("kind", "")) == "isolation":
					for along: float in [-2.0, 2.0]:
						var auxOutline: PackedVector2Array = worldPolygon(square(Vector2(side * portalHalf, along), Vector2(0.32, 0.36)), center, frame)
						if intact(auxOutline):
							pierShaftPolygons.append(auxOutline)
	var isFlatFloor: bool = isPlazaStageSunk
	var isSupported: bool = bool(placement.get("supported", true))
	if isSupported and not isFlatFloor:
		var localRect: Rect2 = placement["localBounds"] as Rect2 if placement.has("localBounds") else partsLocalBounds(buildParts)
		var worldRect: Rect2 = transformBoundsXZ(localRect, center, frame)
		var midX: float = (worldRect.position.x + worldRect.end.x) * 0.5
		var midZ: float = (worldRect.position.y + worldRect.end.y) * 0.5
		var flatOk: bool = true
		for probe: Vector2 in [
			worldRect.position,
			Vector2(worldRect.end.x, worldRect.position.y),
			worldRect.end,
			Vector2(worldRect.position.x, worldRect.end.y),
			Vector2(midX, worldRect.position.y),
			Vector2(midX, worldRect.end.y),
			Vector2(worldRect.position.x, midZ),
			Vector2(worldRect.end.x, midZ),
		]:
			if absf(surfaceHeight(probe, floorHeight) - floorHeight) > 0.005:
				flatOk = false
				break
		isFlatFloor = flatOk
	var buf: MeshBuf = MeshBuf.new()
	var leftColFaces: PackedVector3Array = PackedVector3Array()
	var rightColFaces: PackedVector3Array = PackedVector3Array()
	var overheadColFaces: PackedVector3Array = PackedVector3Array()
	var polygons: Array[PackedVector2Array] = []
	var allPolygons: Array[PackedVector2Array] = []
	var overheadParts: Array[Dictionary] = []
	var minimumHeight: float = INF
	var maximumHeight: float = -INF
	for part: Dictionary in buildParts:
		var world: PackedVector2Array = worldPolygon(part["polygon"], center, frame)
		var overhead: bool = bool(part.get("overhead", false))
		var pieces: Array[PackedVector2Array] = []
		if trim and not overhead:
			pieces = safePiecesP5(world) if (isPlazaStageSunk or str(cue.get("kind", "")) == "isolation") else safePieces(world)
		else:
			pieces.append(world)
		for polygon: PackedVector2Array in pieces:
			if polygon.size() < 3:
				continue
			var signedArea: float = polygonAreaFast(polygon)
			if absf(signedArea) < 0.001:
				continue
			var bottom: float = floorHeight + float(part["base"]) - 0.12
			var height: float = float(part["height"]) + 0.12
			if overhead:
				bottom = overheadBottom(polygon, floorHeight, timeSample)
			var conformFloor: bool = not isFlatFloor and not overhead and float(part["base"]) >= -0.05 and isSupported
			var prevVertCount: int = buf.count
			var heightRange: Vector2 = prismBuf(buf, polygon, center, bottom, height, part["color"], conformFloor, float(part["base"]) - 0.12, float(part.get("taper", 1.0)), signedArea)
			if trim:
				var pieceFaces: PackedVector3Array = buf.verts.slice(prevVertCount, buf.count)
				if overhead:
					overheadColFaces.append_array(pieceFaces)
				else:
					var polyCenter: Vector2 = Vector2.ZERO
					for pt2: Vector2 in polygon:
						polyCenter += pt2
					polyCenter /= float(polygon.size())
					var sideProj: float = (polyCenter.x - center.x) * frame.x.x + (polyCenter.y - center.z) * frame.x.z
					if sideProj < 0.0:
						leftColFaces.append_array(pieceFaces)
					else:
						rightColFaces.append_array(pieceFaces)
			allPolygons.append(polygon)
			if overhead:
				overheadParts.append({"polygon": polygon, "bottom": heightRange.x, "top": heightRange.y})
			else:
				polygons.append(polygon)
			minimumHeight = minf(minimumHeight, heightRange.x)
			maximumHeight = maxf(maximumHeight, heightRange.y)
	if allPolygons.is_empty():
		layoutFailures.append(str(cue.get("id", "entity")) + ": empty clipped entity")
		return
	var mesh: ArrayMesh = buf.finalize()
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Native_%s_%d_%d" % [str(cue.get("kind", "cube")), ordinal, obstacleBodies.size()]
	body.position = center - group.position
	body.collision_layer = 4
	body.collision_mask = 0
	var view: MeshInstance3D = MeshInstance3D.new()
	view.name = "VisibleMVEntity"
	view.mesh = mesh
	view.material_override = vertexMaterial
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if (isPlazaStageSunk and not trim) else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	body.add_child(view)
	if trim and not overheadParts.is_empty():
		var splitColIndex: int = 0
		for faceBatch: PackedVector3Array in [leftColFaces, rightColFaces, overheadColFaces]:
			if faceBatch.is_empty():
				continue
			var splitCol: CollisionShape3D = CollisionShape3D.new()
			splitCol.name = "MatchingMVEntityCollision" if splitColIndex == 0 else ("MatchingMVEntityCollision_%d" % splitColIndex)
			var splitShape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
			splitShape.backface_collision = true
			splitShape.set_faces(faceBatch)
			splitCol.shape = splitShape
			body.add_child(splitCol)
			splitColIndex += 1
	else:
		var collision: CollisionShape3D = CollisionShape3D.new()
		collision.name = "MatchingMVEntityCollision"
		var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(mesh.get_faces())
		collision.shape = shape
		body.add_child(collision)
	group.add_child(body)
	if not pierShaftPolygons.is_empty():
		var pierBuf: MeshBuf = MeshBuf.new()
		for shaftIndex: int in range(pierShaftPolygons.size()):
			var shaftPoly: PackedVector2Array = pierShaftPolygons[shaftIndex]
			var isTieBeam: bool = not trim and shaftIndex == pierShaftPolygons.size() - 1 and pierShaftPolygons.size() > 1
			var shaftBottom: float = floorHeight - (3.2 if isTieBeam else 18.5)
			var shaftHeight: float = 0.55 if isTieBeam else (18.5 if trim else 16.5)
			var shaftTaper: float = 1.0 if isTieBeam else 1.22
			prismBuf(pierBuf, shaftPoly, center, shaftBottom, shaftHeight, palette["shaft"], false, -2.0, shaftTaper, polygonAreaFast(shaftPoly))
		var pierView: MeshInstance3D = MeshInstance3D.new()
		pierView.name = "PierShaft_" + body.name
		pierView.mesh = pierBuf.finalize()
		pierView.material_override = vertexMaterial
		pierView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pierView.position = center - group.position
		group.add_child(pierView)
		body.set_meta("pierVisual", pierView)
	body.set_meta("role", str(group.get_meta("role")))
	body.set_meta("semanticKind", family)
	body.set_meta("kind", str(cue.get("kind", "cube")))
	body.set_meta("meaning", str(group.get_meta("meaning")))
	body.set_meta("cueId", str(cue.get("id", "entity")))
	body.set_meta("sourceCue", cue)
	body.set_meta("time", float(placement["time"]))
	body.set_meta("footprints", polygons)
	body.set_meta("allFootprints", allPolygons)
	body.set_meta("overheadParts", overheadParts)
	body.set_meta("heightRange", Vector2(minimumHeight, maximumHeight))
	body.set_meta("trimToRoute", trim)
	body.set_meta("sideOffset", float(placement["offset"]))
	body.set_meta("outwardSign", float(placement.get("outward", 0.0)))
	var outDir: Vector3 = placement.get("outwardDir", Vector3.ZERO) as Vector3
	if outDir.length_squared() < 0.001 and absf(outwardSign) > 0.1:
		outDir = (frame.x * outwardSign).normalized()
	body.set_meta("outwardDir", outDir)
	body.set_meta("variantSeed", int(placement.get("variantSeed", ordinal)))
	body.set_meta("orbitLowCap", bool(placement.get("orbitLowCap", false)))
	var isTeacup: bool = bool(placement.get("isTeacup", false)) or str(cue.get("kind", "")) == "cupcat"
	body.set_meta("isTeacup", isTeacup)
	body.set_meta("overhead", not overheadParts.is_empty())
	body.set_meta("baseTransform", body.transform)
	var forward: Vector3 = (placement["frame"] as Basis).z
	forward.y = 0.0
	var motionData: Dictionary = motionFor(cue, body, mesh, ordinal, forward.normalized(), sqrt(buf.maxRadiusSq))
	body.set_meta("motion", motionData)
	var emode: String = str(motionData.get("entranceMode", "void_materialize"))
	body.set_meta("entranceMode", emode)
	if emode == "sky_drop" and not bool(motionData.get("overhead", false)):
		var shadowDisc: MeshInstance3D = MeshInstance3D.new()
		shadowDisc.name = "DropShadow_" + body.name
		shadowDisc.mesh = shadowDiscMesh
		shadowDisc.material_override = shadowDiscMaterial
		shadowDisc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shadowDisc.visible = false
		shadowDisc.position = Vector3(center.x, floorHeight + 0.018, center.z) - group.position
		group.add_child(shadowDisc)
		var shadowRadius: float = clampf(float(motionData.get("radius", 1.1)) * 0.82, 0.78, 2.15)
		body.set_meta("dropShadow", shadowDisc)
		body.set_meta("shadowRadius", shadowRadius)
	if isTeacup:
		var steamHolder: Node3D = Node3D.new()
		steamHolder.name = "TeacupSteamRings"
		steamHolder.position = Vector3(-0.12, 0.0, 0.0)
		body.add_child(steamHolder)
		for ringIdx: int in range(3):
			var steamRing: MeshInstance3D = MeshInstance3D.new()
			steamRing.name = "SteamRing_%d" % ringIdx
			steamRing.mesh = steamRingMesh
			steamRing.material_override = steamRingMaterial
			steamRing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			steamHolder.add_child(steamRing)
		body.set_meta("steamHolder", steamHolder)
	var bodies: Array = group.get_meta("bodies")
	bodies.append(body)
	obstacleBodies.append(body)
	entityRecords.append({"cueId": cue.get("id", "entity"), "kind": cue.get("kind", "cube"), "meaning": body.get_meta("meaning"), "family": family, "role": body.get_meta("role"), "entranceMode": emode, "time": placement["time"], "heightRange": Vector2(minimumHeight, maximumHeight), "sideOffset": placement["offset"], "trimToRoute": trim, "polygonCount": polygons.size()})

func routeDistanceTo(point: Vector3) -> float:
	var target: Vector2 = Vector2(point.x, point.z)
	var cx: int = int(floor(target.x / ROUTE_GRID_CELL))
	var cz: int = int(floor(target.y / ROUTE_GRID_CELL))
	var bestSq: float = INF
	var token: int = nextRouteVisitToken()
	for dx: int in range(-1, 2):
		for dz: int in range(-1, 2):
			var bucketVar: Variant = routeRectGrid.get(Vector2i(cx + dx, cz + dz), null)
			if bucketVar == null:
				continue
			var bucket: PackedInt32Array = bucketVar
			for index: int in bucket:
				if routeSegmentVisit[index] == token:
					continue
				routeSegmentVisit[index] = token
				var from: Vector2 = routePoints2D[index]
				var to: Vector2 = routePoints2D[index + 1]
				var delta: Vector2 = to - from
				var lengthSquared: float = delta.length_squared()
				var weight: float = clampf((target - from).dot(delta) / lengthSquared, 0.0, 1.0) if lengthSquared > 0.0000001 else 0.0
				bestSq = minf(bestSq, target.distance_squared_to(from + delta * weight))
	if not is_inf(bestSq):
		return sqrt(bestSq)
	for index: int in range(routePoints2D.size() - 1):
		var from: Vector2 = routePoints2D[index]
		var to: Vector2 = routePoints2D[index + 1]
		var delta: Vector2 = to - from
		var lengthSquared: float = delta.length_squared()
		var weight: float = clampf((target - from).dot(delta) / lengthSquared, 0.0, 1.0) if lengthSquared > 0.0000001 else 0.0
		bestSq = minf(bestSq, target.distance_squared_to(from + delta * weight))
	return sqrt(bestSq) if not is_inf(bestSq) else 1.0e9

func maxVertexRadius(mesh: ArrayMesh) -> float:
	var faces: PackedVector3Array = mesh.get_faces()
	var radius: float = 0.0
	for vertex: Vector3 in faces:
		radius = maxf(radius, Vector2(vertex.x, vertex.z).length())
	return radius

func entranceModeFor(kind: String, plazaTheme: String, overhead: bool, isTeacup: bool, variantSeed: int) -> String:
	if plazaTheme == "boot" or isTeacup or kind in ["objects", "cupcat", "spider"]:
		return "sky_drop"
	if (overhead and kind in ["isolation", "trap"]) or kind == "trash":
		return "sky_cage"
	if plazaTheme == "isolation" or kind in ["isolation", "trap", "access", "error", "question"]:
		return "shutter_slide"
	if plazaTheme in ["garden", "config"] or kind in ["eggplant", "tomato", "protection", "shield", "angel", "crown", "unlock"]:
		return "hinge_unfold"
	if plazaTheme == "heart" or kind in ["heart", "exit"]:
		return "heart_interlock"
	if plazaTheme == "restore" or kind in ["recovery", "vibrations", "shutdown", "power"]:
		return "radial_restore"
	if (plazaTheme == "geometry" and variantSeed % 3 != 2) or kind in ["points", "circle", "search", "feeling"]:
		return "compass_sweep"
	if plazaTheme == "geometry" or kind in ["sine", "current", "memory", "database", "loading", "arguments", "timeline", "fastforward"]:
		return "rail_snap"
	return "void_materialize"

func motionFor(cue: Dictionary, body: StaticBody3D, mesh: ArrayMesh, ordinal: int, forward: Vector3, precomputedRadius: float = -1.0) -> Dictionary:
	var animation: String = str(cue.get("animation", "progress"))
	var radiusLimit: float = precomputedRadius if precomputedRadius >= 0.0 else maxVertexRadius(mesh)
	var routeDistance: float = routeDistanceTo(body.global_position)
	var playerBudget: float = routeDistance - radiusLimit - MOTION_PLAYER_MARGIN
	var overhead: bool = not (body.get_meta("overheadParts") as Array).is_empty()
	var kind: String = str(body.get_meta("kind"))
	var role: String = str(body.get_meta("role"))
	var timeSample: float = float(body.get_meta("time"))
	var plazaTheme: String = plazaThemeAt(timeSample)
	var isTeacup: bool = bool(body.get_meta("isTeacup", false))
	var variantSeed: int = int(body.get_meta("variantSeed", ordinal))
	var entranceMode: String = entranceModeFor(kind, plazaTheme, overhead, isTeacup, variantSeed)
	var outwardDir: Vector3 = body.get_meta("outwardDir") as Vector3 if body.has_meta("outwardDir") else Vector3.ZERO
	var skyHeight: float = 8.5 if isTeacup else 10.0
	var phase: float = fposmod(float(obstacleBodies.size()) * 0.731 + float(ordinal) * 0.37, TAU)
	var motion: Dictionary = {
		"type": "bob",
		"entranceMode": entranceMode,
		"outwardDir": outwardDir,
		"skyHeight": skyHeight,
		"phase": phase,
		"speed": 1.2,
		"amplitude": 0.12,
		"angle": 0.0,
		"slide": 0.0,
		"jitter": 0.0,
		"scale": 1.0,
		"forward": forward,
		"overhead": overhead,
		"budget": playerBudget,
		"outwardSign": float(body.get_meta("outwardSign", 0.0)),
		"ordinal": ordinal,
		"radius": radiusLimit
	}
	if overhead:
		motion["type"] = "portal" if role == "portal" else "bob"
		motion["amplitude"] = 0.035
		return motion
	if kind in ["eggplant", "tomato"]:
		motion["type"] = "grow"
		return motion
	if kind in ["cpu", "memory", "database", "loading", "stable", "code"]:
		motion["type"] = "pulse"
		motion["speed"] = 1.6
		return motion
	if kind == "angel":
		motion["type"] = "hover"
		motion["amplitude"] = 0.18
		return motion
	if kind == "vibrations":
		motion["type"] = "resonate"
		motion["amplitude"] = 0.16
		return motion
	if kind == "crown":
		motion["type"] = "draw"
		return motion
	var spinKinds: Array[String] = ["circle", "points", "gender", "recovery"]
	if playerBudget > 0.0 and kind in spinKinds:
		motion["type"] = "spin"
		motion["speed"] = -0.72 if kind == "recovery" else 0.55 + fposmod(phase, 1.0) * 0.6
		return motion
	match animation:
		"glitch", "error", "deny", "red-scan", "cut", "echo", "invert", "overflow", "information":
			motion["type"] = "glitch"
			motion["jitter"] = clampf(playerBudget, 0.0, 0.16)
			motion["amplitude"] = 0.05
			motion["speed"] = 11.0
		"wave":
			motion["type"] = "wave"
			motion["amplitude"] = 0.35
			motion["speed"] = 1.5
		"travel", "run", "walk-sit", "hang", "bind", "drift":
			if playerBudget > 0.18:
				motion["type"] = "slide"
				motion["slide"] = minf(0.6, playerBudget * 0.45)
				motion["speed"] = 0.85
			else:
				motion["type"] = "bob"
				motion["amplitude"] = 0.16
		"rotate", "analyze", "search", "sector", "switch", "unlock", "answer", "isolate":
			if bool(body.get_meta("trimToRoute")):
				motion["type"] = "wave"
				motion["amplitude"] = 0.22
				motion["speed"] = 1.2 + fposmod(phase, 1.0) * 0.5
			else:
				motion["type"] = "rock"
				motion["angle"] = 0.16
				motion["speed"] = 1.15
		"pulse", "count", "tile", "repeat", "type", "type-title", "select", "progress":
			motion["type"] = "pulse"
			motion["speed"] = fposmod(phase, 1.0) * 0.8 + 1.6
		"draw", "expand", "assemble", "rebuild", "restore", "connect":
			motion["type"] = "draw"
		"pop":
			motion["type"] = "pop"
		"collapse", "erase", "shutdown":
			motion["type"] = "collapse"
		_:
			motion["type"] = "bob"
			motion["amplitude"] = 0.18
			motion["speed"] = 1.1 + fposmod(phase, 1.0) * 0.5
	if playerBudget > 0.0:
		motion["scale"] = 1.0 + clampf(playerBudget / maxf(radiusLimit, 0.5), 0.0, 0.12)
	return motion

func easeOutExpo(value: float) -> float:
	return 1.0 if value >= 1.0 else 1.0 - pow(2.0, -10.0 * maxf(value, 0.0))

func beatStep(time: float) -> float:
	var beat: float = time / BEAT_SECONDS
	var index: float = floor(beat)
	return index + easeOutExpo(beat - index)

func animatedTransform(body: StaticBody3D, time: float, local: float, span: float, _progress: float, rise: float, sink: float, voice: float) -> Transform3D:
	var base: Transform3D = body.get_meta("baseTransform")
	var motion: Dictionary = body.get_meta("motion")
	var mtype: String = str(motion["type"])
	var emode: String = str(motion.get("entranceMode", "void_materialize"))
	var phase: float = float(motion["phase"])
	var amplitude: float = float(motion["amplitude"])
	var bodyLocal: float = time - float(body.get_meta("time"))
	var dy: float = 0.0
	var offset: Vector3 = Vector3.ZERO
	var angle: float = 0.0
	var hinge: float = 0.0
	var entryScale: float = 1.0
	var outwardSign: float = float(motion["outwardSign"])
	var outwardDir: Vector3 = motion.get("outwardDir", Vector3.ZERO) as Vector3
	var budget: float = float(motion["budget"])
	var isOverhead: bool = bool(motion["overhead"])
	var settled: float = rise if not isOverhead else 1.0
	var approachLock: float = smoothstep(-1.32, -0.96, bodyLocal) * (1.0 - smoothstep(0.35, 0.72, bodyLocal))
	var freeMotion: float = 1.0 - approachLock
	var notRisen: float = 1.0 - rise
	var orbitLowCap: bool = bool(body.get_meta("orbitLowCap", false))
	if orbitLowCap:
		dy -= 0.90 * notRisen + EMERGE_DEPTH * sink
	else:
		match emode:
			"sky_drop":
				dy += float(motion.get("skyHeight", 10.0)) * notRisen - EMERGE_DEPTH * sink
			"sky_cage":
				dy += 8.0 * notRisen - EMERGE_DEPTH * sink
			"hinge_unfold":
				var unfoldSign: float = outwardSign if absf(outwardSign) > 0.1 else (1.0 if int(motion.get("ordinal", 0)) % 2 == 0 else -1.0)
				hinge = -unfoldSign * (notRisen * PI * 0.48 + sink * PI * 0.40)
				dy -= EMERGE_DEPTH * sink
			"compass_sweep":
				angle += notRisen * PI * 0.85
				entryScale = lerpf(0.36, 1.0, rise)
				dy -= EMERGE_DEPTH * sink
			"rail_snap":
				offset += outwardDir * (2.8 * notRisen + 2.2 * sink)
			"shutter_slide":
				offset += outwardDir * (3.6 * notRisen + 2.6 * sink)
			"heart_interlock":
				offset += outwardDir * (3.8 * notRisen + 3.0 * sink)
			"radial_restore":
				angle -= notRisen * PI * 0.90
				entryScale = lerpf(0.42, 1.0, rise)
				dy -= EMERGE_DEPTH * sink
			_:
				dy += 3.6 * notRisen - EMERGE_DEPTH * sink
	match mtype:
		"spin":
			if budget > 0.75:
				angle += (beatStep(bodyLocal) * float(motion["speed"]) * BEAT_SECONDS + phase) * freeMotion
			else:
				angle += (beatStep(minf(bodyLocal, -0.96)) * float(motion["speed"]) * BEAT_SECONDS + phase) * freeMotion
			dy += sin(time * 1.25 + phase) * 0.022 * settled * freeMotion
		"rock":
			if budget > 0.35:
				angle += sin(time * float(motion["speed"]) + phase) * minf(float(motion["angle"]), 0.08) * freeMotion
			dy += sin(time * 1.45 + phase) * 0.024 * settled * freeMotion
		"wave":
			dy += sin(time * float(motion["speed"]) * 2.4 + phase) * minf(amplitude, 0.12) * settled * freeMotion
		"hover":
			dy += (sin(time * 1.2 + phase) * minf(amplitude, 0.07) + clampf(voice, 0.0, 1.0) * 0.03) * settled * freeMotion
		"resonate":
			dy += sin(time * 22.0 + phase) * minf(amplitude, 0.06) * (0.15 + clampf(voice, 0.0, 1.0) * 0.85) * settled * freeMotion
		"slide":
			offset += (motion["forward"] as Vector3) * sin(time * float(motion["speed"]) * 1.4 + phase) * float(motion["slide"]) * settled * freeMotion
			dy += sin(time * 1.25 + phase) * 0.022 * settled * freeMotion
		"glitch":
			var step: float = floor(time * float(motion["speed"]))
			offset += Vector3(sin(step * 12.9898 + phase), 0.0, cos(step * 7.233 + phase)) * float(motion["jitter"]) * settled * freeMotion
			dy += sin(step * 3.71 + phase) * 0.022 * settled * freeMotion
		"pulse":
			dy += (easeOutExpo(fposmod(time / BEAT_SECONDS, 1.0)) * 0.028 + clampf(voice, 0.0, 1.0) * 0.022) * settled * freeMotion
		"grow":
			dy += sin(time * 1.35 + phase) * 0.024 * settled * freeMotion
		"draw":
			dy += sin(time * 1.55 + phase) * 0.022 * settled * freeMotion
		"portal":
			dy += sin(time * 2.0 + phase) * 0.02 * freeMotion
		"pop":
			if budget > 0.35:
				angle += notRisen * PI * 0.35
			dy += sin(time * 1.85 + phase) * 0.024 * settled * freeMotion
		"collapse":
			var collapse: float = smoothstep(0.0, 1.0, clampf((local - (span - 0.8)) / 0.7, 0.0, 1.0)) * freeMotion
			dy -= 1.35 * collapse
			dy += sin(time * 1.65 + phase) * 0.022 * settled * (1.0 - collapse) * freeMotion
		_:
			dy += sin(time * float(motion["speed"]) + phase) * minf(amplitude, 0.06) * settled * freeMotion
	var transform: Transform3D = base
	transform.basis = Basis(motion["forward"] as Vector3, hinge) * base.basis * Basis(Vector3.UP, angle) * Basis.from_scale(Vector3.ONE * entryScale)
	transform.origin = base.origin + Vector3(0.0, dy, 0.0) + offset
	return transform

func motionSummary() -> Dictionary:
	var counts: Dictionary = {}
	for body: StaticBody3D in obstacleBodies:
		var motion: Dictionary = body.get_meta("motion") as Dictionary
		var kind: String = str(motion["type"])
		counts[kind] = int(counts.get(kind, 0)) + 1
		var emode: String = str(motion.get("entranceMode", ""))
		if not emode.is_empty():
			counts[emode] = int(counts.get(emode, 0)) + 1
	for macroNode: Node3D in plazaMacroNodes:
		if not is_instance_valid(macroNode):
			continue
		var motion: Dictionary = macroNode.get_meta("motion", {}) as Dictionary
		var kind: String = str(motion.get("type", "macro"))
		counts[kind] = int(counts.get(kind, 0)) + 1
		var emode: String = str(motion.get("entranceMode", ""))
		if not emode.is_empty():
			counts[emode] = int(counts.get(emode, 0)) + 1
	return counts

func updateSinglePlazaMacro(macroNode: Node3D, time: float, voice: float, rhythm: Dictionary, shown: bool, groupSink: float) -> void:
	var baseXform: Transform3D = macroNode.get_meta("baseTransform") as Transform3D
	var motion: Dictionary = macroNode.get_meta("motion", {}) as Dictionary
	var emode: String = str(motion.get("entranceMode", "void_materialize"))
	var tSample: float = float(macroNode.get_meta("time", 0.0))
	var impactLead: float = float(motion.get("impactLead", 0.95))
	var animKind: String = str(macroNode.get_meta("animKind", ""))
	var animMeta: Dictionary = macroNode.get_meta("animMeta", {}) as Dictionary
	var isGroupSelf: bool = bool(macroNode.get_meta("macroIsGroup", false))
	var revealLead: float = 2.35 if emode == "sky_drop" else 3.20
	var revealTime: float = tSample - revealLead
	if animKind == "p6_clock_dial":
		revealTime = 166.5
	if not shown or time < revealTime:
		macroNode.transform = baseXform
		if macroNode.visible:
			macroNode.visible = false
		return
	if not macroNode.visible:
		macroNode.visible = true

	var dy: float = 0.0
	var offset: Vector3 = Vector3.ZERO
	var angle: float = 0.0
	var hinge: float = 0.0
	var entryScale: float = 1.0
	var outDir: Vector3 = motion.get("outwardDir", Vector3.ZERO) as Vector3
	var outSign: float = float(motion.get("outwardSign", 1.0))
	var fwdVec: Vector3 = motion.get("forward", Vector3.FORWARD) as Vector3
	var beatPulse: float = float(rhythm.get("beatPulse", 0.0))

	if emode == "sky_drop":
		var impactTime: float = float(animMeta.get("impactTime", tSample - impactLead))
		var dropSpan: float = maxf(0.25, impactTime - revealTime)
		var uDrop: float = clampf((time - revealTime) / dropSpan, 0.0, 1.0)
		var skyH: float = float(motion.get("skyHeight", 16.0))
		if uDrop < 1.0:
			dy = (1.0 - uDrop * uDrop * uDrop) * skyH
		else:
			var postAge: float = time - impactTime
			if postAge >= 0.0 and postAge < 0.14:
				dy = sin((postAge / 0.14) * PI) * 0.06
		dy -= EMERGE_DEPTH * groupSink
	else:
		var riseSpan: float = 1.15
		var uRise: float = clampf((time - revealTime) / riseSpan, 0.0, 1.0)
		var rise: float = uRise * uRise * (3.0 - 2.0 * uRise)
		var notRisen: float = 1.0 - rise
		match emode:
			"hinge_unfold":
				hinge = -outSign * (notRisen * PI * 0.44 + groupSink * PI * 0.35)
				dy -= EMERGE_DEPTH * groupSink
			"shutter_slide":
				offset += outDir * (3.8 * notRisen + 2.8 * groupSink)
			"heart_interlock":
				offset += outDir * (4.2 * notRisen + 3.2 * groupSink)
			"compass_sweep":
				angle += notRisen * PI * 0.55
				entryScale = lerpf(0.45, 1.0, rise)
			"radial_restore":
				if animKind != "p6_clock_dial":
					entryScale = lerpf(0.48, 1.0, rise)
					angle -= notRisen * PI * 0.40
			"rail_snap":
				offset += outDir * (3.0 * notRisen + 2.2 * groupSink)
			_:
				dy -= 3.2 * notRisen + EMERGE_DEPTH * groupSink

	var xform: Transform3D = baseXform
	xform.basis = Basis(fwdVec, hinge) * baseXform.basis * Basis(Vector3.UP, angle) * Basis.from_scale(Vector3.ONE * entryScale)
	xform.origin = baseXform.origin + Vector3(0.0, dy, 0.0) + offset
	macroNode.transform = xform

	# Pure songTime-driven animated sub-parts (100% deterministic)
	match animKind:
		"p2_protractor":
			var needle: Node3D = animMeta.get("needle", null) as Node3D
			if needle != null:
				needle.rotation.z = lerpf(deg_to_rad(72.0), deg_to_rad(-72.0), 0.5 + 0.5 * sin(time * 1.15))
		"p3_eggplant":
			var flashView: MeshInstance3D = animMeta.get("flash", null) as MeshInstance3D
			if flashView != null:
				flashView.visible = time >= 76.70 and time <= 76.88
		"p3_nutrients":
			var fillU: float = smoothstep(74.8, 76.55, time)
			var liquids: Array = animMeta.get("liquids", [])
			for i: int in range(liquids.size()):
				var lNode: Node3D = liquids[i] as Node3D
				var colU: float = clampf(fillU * 1.15 - float(i) * 0.08, 0.08, 1.0)
				lNode.scale = Vector3(1.0, colU + beatPulse * 0.04, 1.0)
		"p3_tomato":
			var bloomU: float = smoothstep(77.95, 78.55, time)
			var leaves: Array = animMeta.get("leaves", [])
			for i: int in range(leaves.size()):
				var leafNode: Node3D = leaves[i] as Node3D
				leafNode.rotation.x = deg_to_rad(lerpf(-55.0, 35.0, bloomU))
		"p3_waterglass":
			var bubbles: Array = animMeta.get("bubbles", [])
			var boost: float = smoothstep(79.6, 80.1, time)
			for i: int in range(bubbles.size()):
				var bNode: Node3D = bubbles[i] as Node3D
				var cyc: float = fposmod(time * (0.52 + boost * 0.25) + float(i) * 0.3333, 1.0)
				bNode.position = Vector3(sin(cyc * TAU + float(i)) * 0.18, 6.85 + cyc * 3.4, cos(cyc * TAU) * 0.14)
				var sc: float = maxf(0.12, lerpf(0.62, 1.32, cyc) * sin(cyc * PI))
				bNode.scale = Vector3(sc, 1.0, sc)
		"p3_tabby_cat":
			var tail: Node3D = animMeta.get("tail", null) as Node3D
			var purrEnv: float = exp(-pow((time - 83.75) / 0.55, 2.0))
			if tail != null:
				tail.rotation.z = sin(time * 2.8) * 0.22 + sin(time * TAU * 16.0) * 0.065 * purrEnv
			var arcs: Array = animMeta.get("purrArcs", [])
			for i: int in range(arcs.size()):
				var aNode: Node3D = arcs[i] as Node3D
				var ripple: float = 1.0 + 0.12 * sin(time * 6.5 - float(i) * 0.9) + purrEnv * 0.24
				aNode.scale = Vector3.ONE * ripple
		"p3_angel_obelisk":
			var wing: Node3D = animMeta.get("wing", null) as Node3D
			if wing != null:
				var spread: float = 1.0 + clampf(voice, 0.0, 1.0) * 0.16 + beatPulse * 0.05
				wing.scale = Vector3(spread, 1.0, 1.0)
		"p3_temple_colonnade":
			var halosView: MultiMeshInstance3D = animMeta.get("halos", null) as MultiMeshInstance3D
			if halosView != null:
				halosView.position.y = beatPulse * 0.14 + clampf(voice, 0.0, 1.0) * 0.10
		"p7_freedom_door":
			# T01-b: "Though you are free" — FreedomDoor recedes slowly outward (188.65-190.65s) as light carpet retracts
			var recedeU: float = smoothstep(188.65, 190.65, time)
			var recedeScale: float = lerpf(1.0, 0.72, recedeU)
			var doorXform: Transform3D = macroNode.transform
			doorXform.origin += outDir * (recedeU * 11.5) + Vector3(0.0, recedeU * 0.85, 0.0)
			doorXform.basis = doorXform.basis * Basis.from_scale(Vector3.ONE * recedeScale)
			macroNode.transform = doorXform
			var carpetMesh: MeshInstance3D = animMeta.get("carpet", null) as MeshInstance3D
			if carpetMesh != null:
				carpetMesh.scale = Vector3(lerpf(1.0, 0.35, recedeU), 1.0, lerpf(1.0, 0.08, recedeU))
				carpetMesh.visible = recedeU < 0.94
		"p7_crystal_cage":
			# T01-b: "I am trapped in LO-O-OVE" — Fresnel crystal cage descends & closes smoothly over 190.10-192.15s
			var closeU: float = smoothstep(190.10, 192.15, time)
			var loveBeat: float = 0.0
			for lb: float in [191.495, 191.723, 192.014]:
				loveBeat = maxf(loveBeat, exp(-pow((time - lb) / 0.11, 2.0)))
			var cageXform: Transform3D = baseXform
			var liftY: float = (1.0 - closeU) * 6.8 - EMERGE_DEPTH * groupSink
			var spanScale: float = lerpf(1.24, 1.0, closeU) + loveBeat * 0.025 + beatPulse * 0.012
			cageXform.origin = baseXform.origin + Vector3(0.0, liftY, 0.0)
			cageXform.basis = baseXform.basis * Basis.from_scale(Vector3(spanScale, lerpf(1.12, 1.0, closeU), 1.0))
			macroNode.transform = cageXform
			var gMat: ShaderMaterial = animMeta.get("glassMat", null) as ShaderMaterial
			if gMat != null:
				gMat.set_shader_parameter(&"u_love_pulse", clampf(loveBeat + beatPulse * 0.25, 0.0, 1.0))
				gMat.set_shader_parameter(&"u_close_u", smoothstep(189.60, 191.20, time) * (1.0 - groupSink))
		"p6_clock_dial":
			var ringsList: Array = animMeta.get("rings", [])
			var speeds: Array[float] = [0.14, -0.24, 0.36]
			for i: int in range(ringsList.size()):
				var rNode: Node3D = ringsList[i] as Node3D
				rNode.rotation.y = time * speeds[i % speeds.size()]
		"p6_relay_pylon":
			var sMat: StandardMaterial3D = animMeta.get("stripMat", null) as StandardMaterial3D
			if sMat != null:
				var ignT: float = float(animMeta.get("igniteTime", 170.0))
				var uCob: float = smoothstep(ignT - 0.18, ignT + 0.15, time)
				var uWhite: float = smoothstep(ignT + 0.55, ignT + 1.05, time)
				sMat.albedo_color = Color("26303c").lerp(Color("1d448f"), uCob).lerp(Color("f4f8ff"), uWhite)
		"p6_recovery_monolith":
			var progBar: Node3D = animMeta.get("progressBar", null) as Node3D
			if progBar != null:
				var pU: float = clampf(smoothstep(170.4, 173.4, time), 0.06, 1.0)
				progBar.scale = Vector3(1.0, pU, 1.0)
		"p6_rewind_halo":
			var haloSpin: Node3D = animMeta.get("haloSpin", null) as Node3D
			if haloSpin != null:
				haloSpin.rotation.z = time * 1.45
			var cubesList: Array = animMeta.get("cubes", [])
			var convU: float = smoothstep(171.4, 173.6, time)
			for i: int in range(cubesList.size()):
				var cNode: Node3D = cubesList[i] as Node3D
				var ang: float = float(i) * TAU / 8.0 - time * 0.95
				var rad: float = lerpf(4.4, 1.35, convU)
				cNode.position = Vector3(cos(ang) * rad, 6.2 + sin(ang) * rad * 0.72, sin(ang * 2.0) * 0.65)
				cNode.rotation = Vector3(time * 0.7 + float(i), time * 0.9, 0.0)
		"p7_heart_wing":
			var loveBeat: float = 0.0
			for lb: float in [191.495, 191.723, 192.014]:
				loveBeat = maxf(loveBeat, exp(-pow((time - lb) / 0.11, 2.0)))
			var wPulse: float = 1.0 + loveBeat * 0.16 + beatPulse * 0.04
			macroNode.basis = macroNode.basis * Basis.from_scale(Vector3(wPulse, 1.0 + loveBeat * 0.08, 1.0))

func updateWorld(time: float, playerPosition: Vector3, _delta: float, voice: float, rhythm: Dictionary = {}) -> void:
	for zRec: Dictionary in staticVisualZones:
		var zNode: Node3D = zRec["node"] as Node3D
		if is_instance_valid(zNode):
			var zShown: bool = time >= float(zRec["start"]) and time <= float(zRec["end"])
			if zNode.visible != zShown:
				zNode.visible = zShown
	for group: Node3D in groups:
		var cue: Dictionary = group.get_meta("cue")
		var start: float = float(cue.get("start", 0.0))
		var end: float = maxf(start + 0.05, float(cue.get("end", start + 1.0)))
		var winStart: float = float(group.get_meta("macroShowStart", start - REVEAL_LEAD))
		var winEnd: float = float(group.get_meta("macroShowEnd", end + 1.85))
		var shown: bool = time >= winStart and time <= winEnd and group.global_position.distance_squared_to(playerPosition) < 260.0 * 260.0
		if group.visible != shown:
			group.visible = shown
		var span: float = end - start
		var local: float = time - start
		var progress: float = clampf(local / span, 0.0, 1.0)
		var sink: float = smoothstep(0.0, 1.0, clampf((time - (winEnd - 0.95)) / 0.85, 0.0, 1.0))
		if bool(group.get_meta("macroIsGroup", false)):
			updateSinglePlazaMacro(group, time, voice, rhythm, shown, sink)
		var grpMacros: Array = group.get_meta("macros", []) as Array
		for macroVar: Variant in grpMacros:
			var mNode: Node3D = macroVar as Node3D
			if is_instance_valid(mNode):
				updateSinglePlazaMacro(mNode, time, voice, rhythm, shown, sink)
		for body: StaticBody3D in group.get_meta("bodies"):
			var motion: Dictionary = body.get_meta("motion")
			var revealTime: float = (start if bool(motion["overhead"]) else float(body.get_meta("time"))) - REVEAL_LEAD
			var pierView: MeshInstance3D = (body.get_meta("pierVisual") as MeshInstance3D) if body.has_meta("pierVisual") else null
			var shadowDisc: MeshInstance3D = (body.get_meta("dropShadow") as MeshInstance3D) if body.has_meta("dropShadow") else null
			var steamHolder: Node3D = (body.get_meta("steamHolder") as Node3D) if body.has_meta("steamHolder") else null
			if not shown or time < revealTime:
				if body.visible or body.collision_layer != 0:
					body.transform = body.get_meta("baseTransform")
					body.visible = false
					body.collision_layer = 0
				if pierView != null and pierView.visible:
					pierView.transform = body.get_meta("baseTransform")
					pierView.visible = false
				if shadowDisc != null and shadowDisc.visible:
					shadowDisc.visible = false
				continue
			var riseLinear: float = clampf((time - revealTime) / REVEAL_DURATION, 0.0, 1.0)
			var rise: float = riseLinear * riseLinear * (3.0 - 2.0 * riseLinear)
			body.transform = animatedTransform(body, time, local, span, progress, rise, sink, voice)
			if not body.visible:
				body.visible = true
			var targetLayer: int = 4 if (rise >= 0.90 and sink < 0.25) else 0
			if body.collision_layer != targetLayer:
				body.collision_layer = targetLayer
			if pierView != null:
				var baseXform: Transform3D = body.get_meta("baseTransform")
				pierView.transform = Transform3D(baseXform.basis, baseXform.origin - Vector3(0.0, (1.0 - rise) * 2.2 + sink * 2.2, 0.0))
				var showPier: bool = rise >= 0.35 and sink < 0.85
				if pierView.visible != showPier:
					pierView.visible = showPier
			if shadowDisc != null:
				var showShadow: bool = sink < 0.85
				if shadowDisc.visible != showShadow:
					shadowDisc.visible = showShadow
				if showShadow:
					var baseRadius: float = float(body.get_meta("shadowRadius")) if body.has_meta("shadowRadius") else 1.0
					var sScale: float = maxf(0.05, baseRadius * lerpf(0.24, 1.02, rise) * (1.0 - sink))
					shadowDisc.scale = Vector3(sScale, 1.0, sScale)
			if steamHolder != null:
				var showSteam: bool = rise >= 0.90 and sink < 0.50
				if steamHolder.visible != showSteam:
					steamHolder.visible = showSteam
				if showSteam:
					for ringIdx: int in range(steamHolder.get_child_count()):
						var sRing: MeshInstance3D = steamHolder.get_child(ringIdx) as MeshInstance3D
						var cycle: float = fposmod(time * 0.78 + float(ringIdx) * 0.3333, 1.0)
						sRing.position = Vector3(sin(cycle * TAU + float(ringIdx)) * 0.08, 1.56 + cycle * 1.95, cos(cycle * TAU) * 0.06)
						var rScale: float = maxf(0.02, lerpf(0.52, 1.38, cycle) * sin(cycle * PI))
						sRing.scale = Vector3.ONE * rScale

