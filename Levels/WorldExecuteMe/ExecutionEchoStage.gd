extends Node3D

const ALONG: Vector3 = Vector3(0.7071067812, 0.0, 0.7071067812)
const SIDE: Vector3 = Vector3(-0.7071067812, 0.0, 0.7071067812)
const ROAD_BASIS: Basis = Basis(SIDE, Vector3.UP, -ALONG)
const BRIDGE_HALF_SPAN: float = 1.92
const STAGE_MIN_TIME: float = 161.95
const STAGE_MAX_TIME: float = 176.68
const EXEC_TIME_1: float = 164.78
const EXEC_TIME_2: float = 169.23
const EXEC_TIME_3: float = 172.88
const REWIND_START: float = 170.12
const REWIND_END: float = 172.88
const JOIN_START: float = 172.40
const JOIN_END: float = 172.76
const MILESTONE_80_TIME: float = 166.85
const E13_CLEAR_TIME: float = 175.42

const COL_PORCELAIN: Color = Color("eef3f7")
const COL_ICE: Color = Color("b6e4ee")
const COL_TURQUOISE: Color = Color("6fd5e4")
const COL_SLATE: Color = Color("3a4d66")
const COL_INK: Color = Color("162134")
const COL_NAVY: Color = Color("1b2740")
const COL_GOLD: Color = Color("f0b768")
const COL_CRIMSON: Color = Color("ee354f")
const COL_CORAL: Color = Color("f26862")
const COL_CYAN: Color = Color("64edf2")
const COL_ROSE: Color = Color("f288a4")
const HIDDEN_XFORM: Transform3D = Transform3D(Basis(Vector3(0.0001, 0.0, 0.0), Vector3(0.0, 0.0001, 0.0), Vector3(0.0, 0.0, 0.0001)), Vector3(0.0, -500.0, 0.0))

static var _cachedArchShader: Shader = null
static var _cachedGlassShader: Shader = null
static var _cachedSculptureShader: Shader = null

class ReliefBuilder:
	var st: SurfaceTool

	func _init() -> void:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func addQuad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, uvScale: Vector2 = Vector2.ONE) -> void:
		var nrm: Vector3 = (c - a).cross(b - a)
		if nrm.length_squared() < 0.0000001:
			return
		nrm = nrm.normalized()
		st.set_normal(nrm)
		st.set_color(col)
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(a)
		st.set_uv(Vector2(uvScale.x, 0.0))
		st.add_vertex(b)
		st.set_uv(Vector2(uvScale.x, uvScale.y))
		st.add_vertex(c)
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(a)
		st.set_uv(Vector2(uvScale.x, uvScale.y))
		st.add_vertex(c)
		st.set_uv(Vector2(0.0, uvScale.y))
		st.add_vertex(d)

	func addTri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		var nrm: Vector3 = (c - a).cross(b - a)
		if nrm.length_squared() < 0.0000001:
			return
		nrm = nrm.normalized()
		st.set_normal(nrm)
		st.set_color(col)
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(a)
		st.set_uv(Vector2(1.0, 0.0))
		st.add_vertex(b)
		st.set_uv(Vector2(0.5, 1.0))
		st.add_vertex(c)

	func addBox(center: Vector3, size: Vector3, col: Color, basis: Basis = Basis.IDENTITY) -> void:
		var hx: Vector3 = basis.x * (size.x * 0.5)
		var hy: Vector3 = basis.y * (size.y * 0.5)
		var hz: Vector3 = basis.z * (size.z * 0.5)
		var p0: Vector3 = center - hx + hy - hz
		var p1: Vector3 = center + hx + hy - hz
		var p2: Vector3 = center + hx + hy + hz
		var p3: Vector3 = center - hx + hy + hz
		var drop: Vector3 = hy * 2.0
		var b0: Vector3 = p0 - drop
		var b1: Vector3 = p1 - drop
		var b2: Vector3 = p2 - drop
		var b3: Vector3 = p3 - drop
		addQuad(p0, p1, p2, p3, col)
		addQuad(p3, p2, b2, b3, col.darkened(0.12))
		addQuad(p1, p0, b0, b1, col.darkened(0.18))
		addQuad(p0, p3, b3, b0, col.darkened(0.22))
		addQuad(p2, p1, b1, b2, col.darkened(0.26))
		addQuad(b3, b2, b1, b0, col.darkened(0.36))

	func addBeam(a: Vector3, b: Vector3, width: float, col: Color) -> void:
		var delta: Vector3 = b - a
		var lengthVal: float = delta.length()
		if lengthVal < 0.0001:
			return
		var dir: Vector3 = delta / lengthVal
		var upVec: Vector3 = Vector3.RIGHT if absf(dir.y) > 0.95 else Vector3.UP
		var basis: Basis = Basis.looking_at(dir, upVec)
		addBox((a + b) * 0.5, Vector3(width, width, lengthVal + 0.01), col, basis)

	func addRing(center: Vector3, radius: float, width: float, col: Color, vertical: bool = true, segments: int = 32) -> void:
		addArc(center, radius, 0.0, TAU, width, col, vertical, segments)

	func addArc(center: Vector3, radius: float, startAngle: float, endAngle: float, width: float, col: Color, vertical: bool = true, segments: int = 24) -> void:
		var axisB: Vector3 = Vector3.UP if vertical else Vector3.BACK
		var prev: Vector3 = center + (Vector3.RIGHT * cos(startAngle) + axisB * sin(startAngle)) * radius
		for i: int in range(1, segments + 1):
			var frac: float = float(i) / float(segments)
			var ang: float = lerpf(startAngle, endAngle, frac)
			var next: Vector3 = center + (Vector3.RIGHT * cos(ang) + axisB * sin(ang)) * radius
			addBeam(prev, next, width, col)
			prev = next

	func addCylinder(bottom: Vector3, radius: float, height: float, col: Color, segments: int = 16, topTaper: float = 1.0) -> void:
		var top: Vector3 = bottom + Vector3.UP * height
		var prev: Vector3 = Vector3.RIGHT * radius
		for i: int in range(1, segments + 1):
			var ang: float = TAU * float(i) / float(segments)
			var next: Vector3 = Vector3(cos(ang), 0.0, sin(ang)) * radius
			var shade: Color = col.darkened(0.16 + 0.12 * cos(ang + 0.6))
			addQuad(bottom + prev, bottom + next, top + next * topTaper, top + prev * topTaper, shade)
			addTri(top, top + prev * topTaper, top + next * topTaper, col)
			addTri(bottom, bottom + next, bottom + prev, col.darkened(0.32))
			prev = next

	func addOctahedron(center: Vector3, rx: float, ry: float, rz: float, col: Color) -> void:
		var top: Vector3 = center + Vector3(0.0, ry, 0.0)
		var bot: Vector3 = center + Vector3(0.0, -ry, 0.0)
		var eq: Array[Vector3] = [
			center + Vector3(rx, 0.0, 0.0),
			center + Vector3(0.0, 0.0, rz),
			center + Vector3(-rx, 0.0, 0.0),
			center + Vector3(0.0, 0.0, -rz),
		]
		for i: int in range(4):
			var a: Vector3 = eq[i]
			var b: Vector3 = eq[(i + 1) % 4]
			addTri(top, a, b, col.lightened(0.08 if i % 2 == 0 else 0.0))
			addTri(bot, b, a, col.darkened(0.24 if i % 2 == 0 else 0.16))

	func addWingBlade(originPos: Vector3, lengthVal: float, heightVal: float, thickVal: float, col: Color, basis: Basis) -> void:
		var tip: Vector3 = originPos + basis.x * lengthVal + basis.y * (heightVal * 0.25)
		var rootTop: Vector3 = originPos + basis.y * (heightVal * 0.5)
		var rootBot: Vector3 = originPos - basis.y * (heightVal * 0.5)
		var midTop: Vector3 = originPos + basis.x * (lengthVal * 0.56) + basis.y * (heightVal * 0.42)
		var midBot: Vector3 = originPos + basis.x * (lengthVal * 0.48) - basis.y * (heightVal * 0.18)
		var zOff: Vector3 = basis.z * (thickVal * 0.5)
		addQuad(rootTop + zOff, midTop + zOff, midBot + zOff, rootBot + zOff, col)
		addTri(midTop + zOff, tip + zOff, midBot + zOff, col.lightened(0.08))
		addQuad(rootBot - zOff, midBot - zOff, midTop - zOff, rootTop - zOff, col.darkened(0.18))
		addTri(midBot - zOff, tip - zOff, midTop - zOff, col.darkened(0.12))
		addQuad(rootTop - zOff, midTop - zOff, midTop + zOff, rootTop + zOff, col.lightened(0.12))
		addQuad(midTop - zOff, tip - zOff, tip + zOff, midTop + zOff, col.lightened(0.14))
		addQuad(rootBot + zOff, midBot + zOff, midBot - zOff, rootBot - zOff, col.darkened(0.28))
		addQuad(midBot + zOff, tip + zOff, tip - zOff, midBot - zOff, col.darkened(0.26))

	func commit() -> ArrayMesh:
		return st.commit()


var level: Node3D
var road: Node3D

var archMaterial: ShaderMaterial
var glassMaterial: ShaderMaterial
var laserMaterial: ShaderMaterial
var sculptureShader: Shader

var terraceWingsMM: MultiMeshInstance3D
var glassAccentsMM: MultiMeshInstance3D
var portalBeamsMM: MultiMeshInstance3D
var laserBladesMM: MultiMeshInstance3D
var energyRingsMM: MultiMeshInstance3D
var echoShardsMM: MultiMeshInstance3D

var chronoRoot: Node3D
var chronoHands: Node3D
var chronoBasePos: Vector3 = Vector3.ZERO
var stageCustomAabb: AABB = AABB()

var wingEntries: Array[Dictionary] = []
var portalAnchors: Array[Dictionary] = []
var memoryEntries: Array[Dictionary] = []
var shardEntries: Array[Dictionary] = []
var astrolabeCenter: Vector3 = Vector3.ZERO
var trapRingAnchors: Array[Vector3] = []
var execRingAnchors: Array[Dictionary] = []
var joinConvergeCenter: Vector3 = Vector3.ZERO
var milestone80Center: Vector3 = Vector3.ZERO

var totalPortalBeamSlots: int = 0
var totalLaserSlots: int = 0
var totalEnergyRingSlots: int = 0
var totalGlassSlots: int = 0

var portalSlotCursor: int = 0
var laserSlotCursor: int = 0
var ringSlotCursor: int = 0
var glassSlotCursor: int = 0

var prevPortalCount: int = 0
var prevLaserCount: int = 0
var prevRingCount: int = 0
var prevGlassCount: int = 0

var wingHidden: PackedByteArray = PackedByteArray()
var wingLastColor: PackedColorArray = PackedColorArray()
var wingHasColor: PackedByteArray = PackedByteArray()
var shardHidden: PackedByteArray = PackedByteArray()
var shardLastColor: PackedColorArray = PackedColorArray()
var shardHasColor: PackedByteArray = PackedByteArray()

var _anyMemoryVisible: bool = false
var _roadBasisRx90: Basis = Basis.IDENTITY
var _astroRadii: PackedFloat32Array = PackedFloat32Array([13.5, 18.8, 24.5])
var _astroCols: Array[Color] = [COL_GOLD, COL_ICE, COL_PORCELAIN]
var _cubeEdges: Array[Vector2i] = [
	Vector2i(0, 1), Vector2i(2, 3), Vector2i(4, 5), Vector2i(6, 7),
	Vector2i(0, 2), Vector2i(1, 3), Vector2i(4, 6), Vector2i(5, 7),
	Vector2i(0, 4), Vector2i(1, 5), Vector2i(2, 6), Vector2i(3, 7),
]
var _lastExecPulse: float = -1.0
var _lastRewindGlow: float = -1.0
var _lastTrapMood: float = -1.0
var _lastBeat: float = -1.0
var _lastLaserEnergy: float = -1.0


func build(ownerLevel: Node3D, ownerRoad: Node3D) -> void:
	name = "ExecutionEchoStage"
	level = ownerLevel
	road = ownerRoad
	_roadBasisRx90 = ROAD_BASIS * Basis(Vector3.RIGHT, PI * 0.5)

	archMaterial = createArchMaterial()
	glassMaterial = createGlassMaterial()
	laserMaterial = createLaserMaterial()
	sculptureShader = createSculptureShader()

	computeMilestone80Reference()
	computeStageBoundsAabb()
	buildWingTerraces()
	buildPortalAnchors()
	buildMemorySculptures()
	buildChronometerArch()
	buildGlassAccentsPool()
	buildPortalBeamsPool()
	buildLaserBladesPool()
	buildEnergyRingsPool()
	buildEchoShardsPool()

	visible = false
	updateWorld(0.0, 0.0)


func sampleRoadPoint(t: float) -> Vector3:
	return road.sampleAt(t) as Vector3


func sampleCorridorBounds(t: float, padTime: float) -> Dictionary:
	var centerPt: Vector3 = sampleRoadPoint(t)
	var env: Vector2 = road.rangeAt(t - padTime, t + padTime) as Vector2
	var centerLat: float = float(road.valueAt(road.centers, t))
	var leftOuter: float = minf(env.x - BRIDGE_HALF_SPAN, centerLat - 2.35) - centerLat
	var rightOuter: float = maxf(env.y + BRIDGE_HALF_SPAN, centerLat + 2.35) - centerLat
	return {
		"origin": centerPt,
		"left": leftOuter,
		"right": rightOuter,
		"mid": (leftOuter + rightOuter) * 0.5,
		"halfSpan": maxf(2.85, (rightOuter - leftOuter) * 0.5),
	}


func computeMilestone80Reference() -> void:
	var pt80: Vector3 = sampleRoadPoint(MILESTONE_80_TIME)
	var span80: float = float(road.valueAt(road.spans, MILESTONE_80_TIME))
	var routePt: Vector3 = level.routePosition(MILESTONE_80_TIME) as Vector3
	milestone80Center = Vector3(routePt.x, pt80.y, routePt.z) + SIDE * (span80 + 3.85)


func computeStageBoundsAabb() -> void:
	var pStart: Vector3 = sampleRoadPoint(162.0)
	var pEnd: Vector3 = sampleRoadPoint(176.6)
	var lo: Vector3 = pStart.min(pEnd) - Vector3(48.0, 24.0, 48.0)
	var hi: Vector3 = pStart.max(pEnd) + Vector3(48.0, 48.0, 48.0)
	stageCustomAabb = AABB(lo, hi - lo)


func configurePoolNode(mmNode: MultiMeshInstance3D) -> void:
	mmNode.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmNode.custom_aabb = stageCustomAabb
	mmNode.extra_cull_margin = 64.0


func hashFrac(v: float) -> float:
	var s: float = sin(v * 127.1 + 311.7) * 43758.5453123
	return s - floor(s)


func pulseBell(time: float, peakTime: float, halfWidth: float) -> float:
	var d: float = (time - peakTime) / maxf(0.001, halfWidth)
	return exp(-d * d)


func hideSlot(mm: MultiMesh, slotIdx: int) -> void:
	mm.set_instance_transform(slotIdx, HIDDEN_XFORM)


func setBeamSlot(mm: MultiMesh, slotIdx: int, a: Vector3, b: Vector3, thickX: float, thickY: float, col: Color) -> void:
	var delta: Vector3 = b - a
	var lengthVal: float = delta.length()
	if lengthVal < 0.002:
		hideSlot(mm, slotIdx)
		return
	var dir: Vector3 = delta / lengthVal
	var upVec: Vector3 = SIDE if absf(dir.y) > 0.94 else Vector3.UP
	var basis: Basis = Basis.looking_at(dir, upVec)
	var scaledBasis: Basis = Basis(basis.x * thickX, basis.y * thickY, basis.z * lengthVal)
	mm.set_instance_transform(slotIdx, Transform3D(scaledBasis, (a + b) * 0.5))
	mm.set_instance_color(slotIdx, col)


func buildWingTerraces() -> void:
	wingEntries.clear()
	var tCursor: float = 163.05
	var idx: int = 0
	while tCursor <= 175.15:
		var inJoinGap: bool = tCursor >= 172.05 and tCursor <= 172.88
		var bounds: Dictionary = sampleCorridorBounds(tCursor, 0.20)
		var originPt: Vector3 = bounds["origin"] as Vector3
		var leftLim: float = float(bounds["left"])
		var rightLim: float = float(bounds["right"])
		for side: int in [-1, 1]:
			if inJoinGap:
				continue
			var isNear80: bool = side > 0 and tCursor >= 166.05 and tCursor <= 167.55
			if isNear80:
				continue
			var tier: int = (idx + (0 if side < 0 else 1)) % 2
			var lateralClear: float = (1.65 if tier == 0 else 3.35) + hashFrac(float(idx) * 3.7 + float(side)) * 0.85
			var latPos: float = (leftLim - lateralClear) if side < 0 else (rightLim + lateralClear)
			var yDrop: float = (0.58 + hashFrac(float(idx) * 7.3) * 0.42) if tier == 0 else (1.75 + hashFrac(float(idx) * 11.1) * 1.15)
			var lenZ: float = (2.65 if tier == 0 else 3.40) + hashFrac(float(idx) * 5.9 + float(side)) * 1.15
			var widthX: float = (2.15 if tier == 0 else 2.85) + hashFrac(float(idx) * 9.1) * 0.95
			var heightY: float = 0.24 if tier == 0 else 0.34
			var worldAnchor: Vector3 = originPt + SIDE * latPos + Vector3.DOWN * yDrop
			var phase: float = hashFrac(float(idx) * 13.7 + float(side) * 2.3) * TAU
			var baseCol: Color = COL_PORCELAIN if tier == 0 else COL_SLATE
			if tCursor >= 172.0:
				baseCol = baseCol.lerp(COL_NAVY if tier == 0 else COL_INK, smoothstep(171.85, 173.45, tCursor))
			wingEntries.append({
				"t": tCursor,
				"side": side,
				"tier": tier,
				"anchor": worldAnchor,
				"size": Vector3(widthX, heightY, lenZ),
				"phase": phase,
				"baseCol": baseCol,
			})
		tCursor += 0.56 if tCursor < 170.0 else (0.54 if tCursor < 173.4 else 0.50)
		idx += 1

	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = buildChamferSlabMesh()
	mm.instance_count = wingEntries.size()
	wingHidden.resize(wingEntries.size())
	wingHidden.fill(1)
	wingLastColor.resize(wingEntries.size())
	wingHasColor.resize(wingEntries.size())
	wingHasColor.fill(0)
	for wi: int in range(wingEntries.size()):
		hideSlot(mm, wi)

	terraceWingsMM = MultiMeshInstance3D.new()
	terraceWingsMM.name = "ExecutionTerraceWingsMM"
	terraceWingsMM.multimesh = mm
	terraceWingsMM.material_override = archMaterial
	configurePoolNode(terraceWingsMM)
	add_child(terraceWingsMM)


func buildPortalAnchors() -> void:
	portalAnchors.clear()
	var specs: Array[Dictionary] = [
		{"kind": "threshold", "t": 163.36, "act": 1, "topH": 6.10, "pad": 0.24},
		{"kind": "exec_blade", "t": EXEC_TIME_1, "act": 1, "topH": 5.85, "pad": 0.26, "execTime": EXEC_TIME_1},
		{"kind": "origami", "t": 167.28, "act": 2, "topH": 5.65, "pad": 0.22, "index": 0},
		{"kind": "origami", "t": 168.18, "act": 2, "topH": 5.55, "pad": 0.22, "index": 1},
		{"kind": "exec_blade", "t": EXEC_TIME_2, "act": 2, "topH": 5.95, "pad": 0.24, "execTime": EXEC_TIME_2},
		{"kind": "backup_converge", "t": 172.58, "act": 3, "topH": 6.20, "pad": 0.28},
		{"kind": "trap_vault", "t": 173.52, "act": 4, "topH": 5.65, "pad": 0.24, "index": 0, "closeTime": 173.48},
		{"kind": "trap_vault", "t": 174.06, "act": 4, "topH": 5.45, "pad": 0.24, "index": 1, "closeTime": 173.92},
		{"kind": "trap_vault", "t": 174.60, "act": 4, "topH": 5.30, "pad": 0.24, "index": 2, "closeTime": 174.55},
		{"kind": "trap_vault", "t": 175.14, "act": 4, "topH": 5.45, "pad": 0.22, "index": 3, "closeTime": 175.06},
	]
	for spec: Dictionary in specs:
		var tVal: float = float(spec["t"])
		var bnd: Dictionary = sampleCorridorBounds(tVal, float(spec["pad"]))
		var originPt: Vector3 = bnd["origin"] as Vector3
		var midOff: float = float(bnd["mid"])
		var halfSpan: float = float(bnd["halfSpan"]) + 1.35
		if str(spec["kind"]) == "backup_converge":
			var jPt: Vector3 = road.joinAt(172.58) as Vector3
			joinConvergeCenter = jPt
			originPt = jPt
			midOff = 0.0
			halfSpan = 3.55
		spec["anchor"] = originPt + SIDE * midOff
		spec["halfSpan"] = halfSpan
		portalAnchors.append(spec)

	execRingAnchors.clear()
	for spec: Dictionary in portalAnchors:
		if str(spec["kind"]) == "exec_blade":
			execRingAnchors.append({
				"pos": (spec["anchor"] as Vector3) + Vector3.UP * (float(spec["topH"]) * 0.62),
				"time": float(spec["execTime"]),
				"baseR": float(spec["halfSpan"]) * 0.85,
			})

	var astroPt: Vector3 = sampleRoadPoint(169.85)
	astrolabeCenter = astroPt + SIDE * 2.2 + Vector3.UP * 14.2

	trapRingAnchors.clear()
	for i: int in range(5):
		var rt: float = 173.75 + float(i) * 0.42
		var rPt: Vector3 = sampleRoadPoint(rt)
		trapRingAnchors.append(rPt + Vector3.UP * (3.95 + float(i) * 0.28))


func buildMemorySculptures() -> void:
	memoryEntries.clear()
	var specs: Array[Dictionary] = [
		{"id": 0, "name": "MemoryCPU", "inAct1": true, "t1": 163.58, "s1": -1, "t3": 170.20, "s3": -1, "scale": 1.28},
		{"id": 1, "name": "MemoryCompass", "inAct1": true, "t1": 164.32, "s1": 1, "t3": 170.66, "s3": 1, "scale": 1.24},
		{"id": 2, "name": "MemorySineWave", "inAct1": true, "t1": 165.06, "s1": -1, "t3": 171.14, "s3": -1, "scale": 1.28},
		{"id": 3, "name": "MemoryGardenWing", "inAct1": false, "t1": 165.50, "s1": 1, "t3": 171.78, "s3": 1, "scale": 1.24},
		{"id": 4, "name": "MemoryEmptyChair", "inAct1": false, "t1": 165.50, "s1": -1, "t3": 172.02, "s3": -1, "scale": 1.25},
		{"id": 5, "name": "MemoryHeartCrystal", "inAct1": false, "t1": 165.50, "s1": 1, "t3": 172.96, "s3": 1, "scale": 1.32},
	]
	for spec: Dictionary in specs:
		var mId: int = int(spec["id"])
		var b1: Dictionary = sampleCorridorBounds(float(spec["t1"]), 0.18)
		var s1: int = int(spec["s1"])
		var lat1: float = (float(b1["left"]) - 1.95) if s1 < 0 else (float(b1["right"]) + 1.95)
		var pos1: Vector3 = (b1["origin"] as Vector3) + SIDE * lat1 + Vector3.UP * 1.12

		var b3: Dictionary = sampleCorridorBounds(float(spec["t3"]), 0.18)
		var s3: int = int(spec["s3"])
		var lat3: float = (float(b3["left"]) - 1.95) if s3 < 0 else (float(b3["right"]) + 1.95)
		var pos3: Vector3 = (b3["origin"] as Vector3) + SIDE * lat3 + Vector3.UP * 1.18

		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = sculptureShader
		mat.set_shader_parameter(&"uFossil", 0.0)
		mat.set_shader_parameter(&"uSliceY", 6.0)
		mat.set_shader_parameter(&"uGlow", 0.20)

		var view: MeshInstance3D = MeshInstance3D.new()
		view.name = str(spec["name"])
		view.mesh = buildMemoryMesh(mId)
		view.material_override = mat
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.visibility_range_end = 130.0
		view.visible = false
		add_child(view)

		memoryEntries.append({
			"id": mId,
			"node": view,
			"mat": mat,
			"inAct1": bool(spec["inAct1"]),
			"t1": float(spec["t1"]),
			"s1": s1,
			"pos1": pos1,
			"t3": float(spec["t3"]),
			"s3": s3,
			"pos3": pos3,
			"scale": float(spec["scale"]),
		})


func buildChronometerArch() -> void:
	var bnd: Dictionary = sampleCorridorBounds(171.26, 0.28)
	var anchorPt: Vector3 = (bnd["origin"] as Vector3) + SIDE * (float(bnd["mid"]) + 0.55)
	var legHalf: float = float(bnd["halfSpan"]) + 2.15
	var dialY: float = 7.35
	var dialR: float = 3.15
	chronoBasePos = anchorPt

	chronoRoot = Node3D.new()
	chronoRoot.name = "RewindChronometerArch"
	chronoRoot.transform = Transform3D(ROAD_BASIS, chronoBasePos)
	chronoRoot.visible = false
	add_child(chronoRoot)

	var frameBuilder: ReliefBuilder = ReliefBuilder.new()
	# Monumental outer arch piers sweeping cleanly outside bridge corridor up to the sky dial
	for sideSign: float in [-1.0, 1.0]:
		var foot: Vector3 = Vector3(sideSign * (legHalf + 0.65), -2.4, 0.0)
		var knee: Vector3 = Vector3(sideSign * legHalf, 3.6, 0.0)
		var shoulder: Vector3 = Vector3(sideSign * (dialR + 0.35), dialY - 0.55, 0.0)
		var crownJoin: Vector3 = Vector3(sideSign * (dialR * 0.96), dialY + 0.45, 0.0)
		frameBuilder.addBeam(foot, knee, 0.24, COL_SLATE)
		frameBuilder.addBeam(knee, shoulder, 0.20, COL_PORCELAIN)
		frameBuilder.addBeam(shoulder, crownJoin, 0.16, COL_GOLD)
		frameBuilder.addBeam(foot + Vector3(sideSign * 0.42, 0.8, 0.0), knee + Vector3(sideSign * 0.32, 0.0, 0.0), 0.10, COL_TURQUOISE)
		frameBuilder.addBox(Vector3(sideSign * legHalf, 3.6, 0.0), Vector3(0.46, 0.18, 0.46), COL_GOLD)

	# Hollow double-ring chronometer bezel in upper center sky (readable in both 16:9 and 9:16)
	var dialCenter: Vector3 = Vector3(0.0, dialY, 0.0)
	frameBuilder.addRing(dialCenter, dialR, 0.17, COL_INK, true, 48)
	frameBuilder.addRing(dialCenter, dialR - 0.24, 0.075, COL_GOLD, true, 48)
	frameBuilder.addRing(dialCenter, dialR + 0.48, 0.065, COL_PORCELAIN, true, 48)
	# Upper crown spire accent
	frameBuilder.addOctahedron(dialCenter + Vector3(0.0, dialR + 0.72, 0.0), 0.28, 0.52, 0.28, COL_GOLD)
	for tickIdx: int in range(12):
		var ang: float = float(tickIdx) * TAU / 12.0
		var dir: Vector3 = Vector3(cos(ang), sin(ang), 0.0)
		var cardinal: bool = tickIdx % 3 == 0
		var innerR: float = (dialR - 0.76) if cardinal else (dialR - 0.52)
		frameBuilder.addBeam(dialCenter + dir * (dialR - 0.16), dialCenter + dir * innerR, 0.11 if cardinal else 0.065, COL_GOLD if cardinal else COL_SLATE)

	var frameMesh: MeshInstance3D = MeshInstance3D.new()
	frameMesh.name = "ChronoArchFrame"
	frameMesh.mesh = frameBuilder.commit()
	frameMesh.material_override = archMaterial
	frameMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frameMesh.visibility_range_end = 135.0
	chronoRoot.add_child(frameMesh)

	# Rotating counter-clockwise rewind hands + openwork escapement rotor
	chronoHands = Node3D.new()
	chronoHands.name = "ChronoHandsRotor"
	chronoHands.position = dialCenter
	chronoRoot.add_child(chronoHands)

	var handBuilder: ReliefBuilder = ReliefBuilder.new()
	# Minute spear (crimson)
	handBuilder.addBeam(Vector3(0.0, -0.58, 0.04), Vector3(0.0, 2.52, 0.04), 0.105, COL_CRIMSON)
	handBuilder.addOctahedron(Vector3(0.0, 2.56, 0.04), 0.14, 0.26, 0.10, COL_CRIMSON)
	# Hour spear (ink + gold tip)
	handBuilder.addBeam(Vector3(-0.32, 0.0, -0.04), Vector3(1.68, 0.0, -0.04), 0.125, COL_INK)
	handBuilder.addOctahedron(Vector3(1.74, 0.0, -0.04), 0.20, 0.13, 0.10, COL_GOLD)
	# Openwork inner escapement wheel
	handBuilder.addRing(Vector3.ZERO, 1.18, 0.055, COL_TURQUOISE, true, 24)
	for spk: int in range(6):
		var aSpk: float = float(spk) * TAU / 6.0
		handBuilder.addBeam(Vector3.ZERO, Vector3(cos(aSpk), sin(aSpk), 0.0) * 1.16, 0.042, COL_PORCELAIN)
	handBuilder.addOctahedron(Vector3.ZERO, 0.24, 0.24, 0.18, COL_GOLD)

	var handsMesh: MeshInstance3D = MeshInstance3D.new()
	handsMesh.name = "ChronoHandsMesh"
	handsMesh.mesh = handBuilder.commit()
	handsMesh.material_override = archMaterial
	handsMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	handsMesh.visibility_range_end = 135.0
	chronoHands.add_child(handsMesh)


func buildGlassAccentsPool() -> void:
	# 6 memory floating halos + 2 Milestone80 crescent harmonizing fins + 16 Act IV translucent louvers (4 gates x 4 bars)
	totalGlassSlots = 6 + 2 + 16
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = buildHexPlateMesh()
	mm.instance_count = totalGlassSlots
	for i: int in range(totalGlassSlots):
		hideSlot(mm, i)

	glassAccentsMM = MultiMeshInstance3D.new()
	glassAccentsMM.name = "ExecutionGlassAccentsMM"
	glassAccentsMM.multimesh = mm
	glassAccentsMM.material_override = glassMaterial
	configurePoolNode(glassAccentsMM)
	add_child(glassAccentsMM)


func buildPortalBeamsPool() -> void:
	# Exact upper bound of animated portal beams:
	# threshold (6) + 2 exec blades (2x10=20) + 2 origami (2x8=16) + wireframe cube (12) + CPU crown (12)
	# + backup converge (10) + 4 trap rib-vaults (4x14=56) = 132 slots
	totalPortalBeamSlots = 140
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = buildOctBeamMesh()
	mm.instance_count = totalPortalBeamSlots
	for i: int in range(totalPortalBeamSlots):
		hideSlot(mm, i)

	portalBeamsMM = MultiMeshInstance3D.new()
	portalBeamsMM.name = "ExecutionPortalBeamsMM"
	portalBeamsMM.multimesh = mm
	portalBeamsMM.material_override = archMaterial
	configurePoolNode(portalBeamsMM)
	add_child(portalBeamsMM)


func buildLaserBladesPool() -> void:
	# 3 execution scanline slashes (6) + 12 rewind clock hour pips + 6 memory rewind tethers + 8 trap lock chevrons = 32 slots
	totalLaserSlots = 36
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = buildOctBeamMesh()
	mm.instance_count = totalLaserSlots
	for i: int in range(totalLaserSlots):
		hideSlot(mm, i)

	laserBladesMM = MultiMeshInstance3D.new()
	laserBladesMM.name = "ExecutionLaserBladesMM"
	laserBladesMM.multimesh = mm
	laserBladesMM.material_override = laserMaterial
	configurePoolNode(laserBladesMM)
	add_child(laserBladesMM)


func buildEnergyRingsPool() -> void:
	# 3 sky astrolabe horizon rings + 2 execution halo pulses + 5 Act IV outer recursion rings = 12 slots
	totalEnergyRingSlots = 12
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = buildSlenderRingMesh()
	mm.instance_count = totalEnergyRingSlots
	for i: int in range(totalEnergyRingSlots):
		hideSlot(mm, i)

	energyRingsMM = MultiMeshInstance3D.new()
	energyRingsMM.name = "ExecutionEnergyRingsMM"
	energyRingsMM.multimesh = mm
	energyRingsMM.material_override = laserMaterial
	configurePoolNode(energyRingsMM)
	add_child(energyRingsMM)


func buildEchoShardsPool() -> void:
	shardEntries.clear()
	var shardCount: int = 56
	for i: int in range(shardCount):
		var u: float = float(i) / float(shardCount - 1)
		var tVal: float = lerpf(163.20, 175.35, u)
		var sideSign: float = -1.0 if (i % 2 == 0) else 1.0
		var bnd: Dictionary = sampleCorridorBounds(tVal, 0.16)
		var edgeLat: float = float(bnd["left"]) if sideSign < 0.0 else float(bnd["right"])
		var spread: float = 3.8 + hashFrac(float(i) * 19.3) * 6.8
		var elev: float = 0.8 + hashFrac(float(i) * 29.7) * 6.8
		var sz: float = 0.18 + hashFrac(float(i) * 41.1) * 0.28
		shardEntries.append({
			"t": tVal,
			"side": sideSign,
			"anchor": (bnd["origin"] as Vector3) + SIDE * (edgeLat + sideSign * spread) + Vector3.UP * elev,
			"size": sz,
			"phase": hashFrac(float(i) * 53.9) * TAU,
			"spin": 0.6 + hashFrac(float(i) * 71.3) * 1.4,
			"baseCol": COL_PORCELAIN if (i % 3 == 0) else (COL_ICE if i % 3 == 1 else COL_GOLD),
			"trapCol": COL_CRIMSON if (i % 2 == 0) else COL_SLATE,
		})

	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = buildShardMesh()
	mm.instance_count = shardEntries.size()
	shardHidden.resize(shardEntries.size())
	shardHidden.fill(1)
	shardLastColor.resize(shardEntries.size())
	shardHasColor.resize(shardEntries.size())
	shardHasColor.fill(0)
	for si: int in range(shardEntries.size()):
		hideSlot(mm, si)

	echoShardsMM = MultiMeshInstance3D.new()
	echoShardsMM.name = "ExecutionEchoShardsMM"
	echoShardsMM.multimesh = mm
	echoShardsMM.material_override = archMaterial
	configurePoolNode(echoShardsMM)
	add_child(echoShardsMM)


func updateWorld(time: float, beat: float) -> void:
	var active: bool = time >= STAGE_MIN_TIME and time <= STAGE_MAX_TIME
	if visible != active:
		visible = active
	if not active:
		return

	var stageIn: float = smoothstep(162.10, 162.78, time)
	var stageOut: float = 1.0 - smoothstep(175.82, 176.58, time)
	var stageEnv: float = stageIn * stageOut

	var execPulse: float = maxf(
		pulseBell(time, EXEC_TIME_1, 0.36),
		maxf(pulseBell(time, EXEC_TIME_2, 0.36), pulseBell(time, EXEC_TIME_3, 0.42))
	)
	var rewindEnv: float = smoothstep(169.85, 170.45, time) * (1.0 - smoothstep(172.75, 173.35, time))
	var trapEnv: float = smoothstep(173.15, 173.78, time) * (1.0 - smoothstep(175.85, 176.55, time))

	if absf(execPulse - _lastExecPulse) > 0.0001:
		_lastExecPulse = execPulse
		archMaterial.set_shader_parameter(&"uExecPulse", execPulse)
		glassMaterial.set_shader_parameter(&"uExecPulse", execPulse)
	if absf(rewindEnv - _lastRewindGlow) > 0.0001:
		_lastRewindGlow = rewindEnv
		archMaterial.set_shader_parameter(&"uRewindGlow", rewindEnv)
	if absf(trapEnv - _lastTrapMood) > 0.0001:
		_lastTrapMood = trapEnv
		archMaterial.set_shader_parameter(&"uTrapMood", trapEnv)
		glassMaterial.set_shader_parameter(&"uTrapShift", trapEnv)
	if absf(beat - _lastBeat) > 0.0001:
		_lastBeat = beat
		archMaterial.set_shader_parameter(&"uBeat", beat)
	var laserEnergy: float = 0.72 + 0.28 * beat + 0.45 * execPulse
	if absf(laserEnergy - _lastLaserEnergy) > 0.0001:
		_lastLaserEnergy = laserEnergy
		laserMaterial.set_shader_parameter(&"uColorMul", laserEnergy)
		laserMaterial.set_shader_parameter(&"uAlphaMul", laserEnergy * 0.72)

	portalSlotCursor = 0
	laserSlotCursor = 0
	ringSlotCursor = 0
	glassSlotCursor = 0

	updateWingTerraces(time, beat, stageEnv, execPulse, rewindEnv, trapEnv)
	updateMilestone80Framing(time, stageEnv)
	updateMemorySculptures(time, beat, stageEnv, execPulse)
	updateChronometerArch(time, beat, stageEnv, execPulse)
	updatePortalsAndVaults(time, beat, stageEnv, execPulse, rewindEnv, trapEnv)
	updateEnergyRings(time, beat, stageEnv, execPulse, rewindEnv, trapEnv)
	updateEchoShards(time, beat, stageEnv, execPulse, rewindEnv, trapEnv)

	# Hide only previously-used dynamic pool slots deterministically (demo-scrub safe: [prevCount, total) already hidden)
	var pMM: MultiMesh = portalBeamsMM.multimesh
	for pi: int in range(portalSlotCursor, prevPortalCount):
		pMM.set_instance_transform(pi, HIDDEN_XFORM)
	prevPortalCount = portalSlotCursor
	var pVis: bool = portalSlotCursor > 0
	if portalBeamsMM.visible != pVis:
		portalBeamsMM.visible = pVis

	var lMM: MultiMesh = laserBladesMM.multimesh
	for li: int in range(laserSlotCursor, prevLaserCount):
		lMM.set_instance_transform(li, HIDDEN_XFORM)
	prevLaserCount = laserSlotCursor
	var lVis: bool = laserSlotCursor > 0
	if laserBladesMM.visible != lVis:
		laserBladesMM.visible = lVis

	var rMM: MultiMesh = energyRingsMM.multimesh
	for ri: int in range(ringSlotCursor, prevRingCount):
		rMM.set_instance_transform(ri, HIDDEN_XFORM)
	prevRingCount = ringSlotCursor
	var rVis: bool = ringSlotCursor > 0
	if energyRingsMM.visible != rVis:
		energyRingsMM.visible = rVis

	var gMM: MultiMesh = glassAccentsMM.multimesh
	for gi: int in range(glassSlotCursor, prevGlassCount):
		gMM.set_instance_transform(gi, HIDDEN_XFORM)
	prevGlassCount = glassSlotCursor
	var gVis: bool = glassSlotCursor > 0
	if glassAccentsMM.visible != gVis:
		glassAccentsMM.visible = gVis


func updateWingTerraces(time: float, beat: float, stageEnv: float, execPulse: float, rewindEnv: float, trapEnv: float) -> void:
	var mm: MultiMesh = terraceWingsMM.multimesh
	var endClip: float = 1.0 - smoothstep(175.35, 176.25, time)
	var stageEndClip: float = stageEnv * endClip
	var anyVis: bool = false
	for i: int in range(wingEntries.size()):
		var entry: Dictionary = wingEntries[i]
		var wTime: float = float(entry["t"])
		var dt: float = wTime - time
		if dt > 5.8 or dt < -3.4 or stageEndClip <= 0.005:
			if wingHidden[i] == 0:
				mm.set_instance_transform(i, HIDDEN_XFORM)
				wingHidden[i] = 1
			continue
		var arrive: float = 1.0 - smoothstep(1.35, 3.35, dt)
		var depart: float = 1.0 - smoothstep(1.40, 3.20, -dt)
		var env: float = arrive * depart * stageEndClip
		if env <= 0.005:
			if wingHidden[i] == 0:
				mm.set_instance_transform(i, HIDDEN_XFORM)
				wingHidden[i] = 1
			continue

		anyVis = true
		wingHidden[i] = 0
		var side: int = int(entry["side"])
		var tier: int = int(entry["tier"])
		var phase: float = float(entry["phase"])
		var sz: Vector3 = entry["size"] as Vector3
		var baseAnchor: Vector3 = entry["anchor"] as Vector3

		var unfold: float = 1.0 - arrive
		var rollAngle: float = float(side) * (unfold * 0.78 + trapEnv * (0.42 if tier == 0 else 0.56))
		var pitchAngle: float = sin(time * 1.45 + phase) * 0.045 - unfold * 0.24
		var bobY: float = sin(time * 2.1 + phase) * (0.10 + 0.06 * beat) - unfold * 2.25
		var rewindSlide: float = rewindEnv * sin(phase + (time - REWIND_START) * 2.6) * 0.35
		var localBasis: Basis = ROAD_BASIS * Basis(Vector3.FORWARD, rollAngle) * Basis(Vector3.RIGHT, pitchAngle)
		var scaleVec: Vector3 = Vector3(sz.x * env, sz.y * env, sz.z * env)
		var finalBasis: Basis = Basis(localBasis.x * scaleVec.x, localBasis.y * scaleVec.y, localBasis.z * scaleVec.z)
		var finalPos: Vector3 = baseAnchor + Vector3.UP * bobY + ALONG * rewindSlide + SIDE * (float(side) * unfold * 1.15)
		mm.set_instance_transform(i, Transform3D(finalBasis, finalPos))

		var col: Color = entry["baseCol"] as Color
		if rewindEnv > 0.01 and wTime >= 169.8 and wTime <= 173.3:
			col = col.lerp(COL_ICE, rewindEnv * 0.35)
		if execPulse > 0.01 and absf(wTime - time) < 2.2:
			col = col.lerp(COL_CRIMSON, execPulse * 0.42)
		if wingHasColor[i] == 0 or wingLastColor[i] != col:
			wingHasColor[i] = 1
			wingLastColor[i] = col
			mm.set_instance_color(i, col)
	if terraceWingsMM.visible != anyVis:
		terraceWingsMM.visible = anyVis


func updateMilestone80Framing(time: float, stageEnv: float) -> void:
	# Harmonize MilestoneTab_80 (166.85s, radius 2.52m, deckY - 0.04) with a single recessed concentric turquoise-glass saucer halo
	if time < 163.80 or time > 169.60:
		return
	var mVis: float = smoothstep(163.80, 165.00, time) * (1.0 - smoothstep(168.40, 169.60, time)) * stageEnv
	if mVis <= 0.005:
		return
	var gMM: MultiMesh = glassAccentsMM.multimesh
	if glassSlotCursor >= totalGlassSlots:
		return
	var haloPos: Vector3 = milestone80Center + Vector3.DOWN * 0.30
	var basis: Basis = ROAD_BASIS * Basis(Vector3.UP, time * 0.35)
	var dia: float = 6.20 * mVis
	gMM.set_instance_transform(glassSlotCursor, Transform3D(Basis(basis.x * dia, basis.y * (0.12 * mVis), basis.z * dia), haloPos))
	gMM.set_instance_color(glassSlotCursor, COL_TURQUOISE)
	glassSlotCursor += 1


func updateMemorySculptures(time: float, beat: float, stageEnv: float, execPulse: float) -> void:
	var inWin1: bool = time >= 162.45 and time < 166.45
	var inWin3: bool = time >= 169.75 and time <= 173.68
	if not inWin1 and not inWin3:
		if _anyMemoryVisible:
			for entry0: Dictionary in memoryEntries:
				var n0: MeshInstance3D = entry0["node"] as MeshInstance3D
				if n0.visible:
					n0.visible = false
			_anyMemoryVisible = false
		return

	var gMM: MultiMesh = glassAccentsMM.multimesh
	var lMM: MultiMesh = laserBladesMM.multimesh
	var chronoDialWorld: Vector3 = chronoBasePos + Vector3.UP * 7.35
	var anyNow: bool = false

	for i: int in range(memoryEntries.size()):
		var entry: Dictionary = memoryEntries[i]
		var node: MeshInstance3D = entry["node"] as MeshInstance3D
		var mat: ShaderMaterial = entry["mat"] as ShaderMaterial
		var showAct1: bool = inWin1 and bool(entry["inAct1"])

		if not showAct1 and not inWin3:
			if node.visible:
				node.visible = false
			continue

		var baseScale: float = float(entry["scale"])
		if showAct1:
			var arrive: float = smoothstep(162.70 + float(i) * 0.28, 163.35 + float(i) * 0.28, time)
			# Deleted far-to-near on Execution #1 (164.78s): index 2 -> 1 -> 0
			var delStart: float = EXEC_TIME_1 + float(2 - i) * 0.30
			var delFrac: float = smoothstep(delStart, delStart + 0.72, time)
			var visVal: float = arrive * (1.0 - delFrac) * stageEnv
			if visVal <= 0.005:
				if node.visible:
					node.visible = false
				continue
			anyNow = true
			var pos1: Vector3 = entry["pos1"] as Vector3
			var s1: int = int(entry["s1"])
			var hoverY: float = sin(time * 2.0 + float(i) * 1.9) * 0.14
			var liftOff: float = delFrac * delFrac * 3.85
			if not node.visible:
				node.visible = true
			node.position = pos1 + Vector3.UP * (hoverY + liftOff) + SIDE * (float(s1) * delFrac * 0.90)
			node.basis = ROAD_BASIS * Basis(Vector3.UP, (time - 163.0) * 0.42 * float(s1) + delFrac * 1.25)
			node.scale = Vector3.ONE * (baseScale * arrive * (1.0 - delFrac * 0.68))
			mat.set_shader_parameter(&"uFossil", delFrac * 0.85)
			mat.set_shader_parameter(&"uSliceY", lerpf(3.4, -0.35, delFrac))
			mat.set_shader_parameter(&"uGlow", 0.24 + 0.22 * beat + execPulse * 0.55)

			# Translucent turquoise halo ring floating cleanly underneath sculpture
			if glassSlotCursor < totalGlassSlots:
				var hScale: float = 1.65 * visVal
				var hBasis: Basis = ROAD_BASIS * Basis(Vector3.UP, time * 0.55 * float(s1))
				gMM.set_instance_transform(glassSlotCursor, Transform3D(Basis(hBasis.x * hScale, hBasis.y * 0.10, hBasis.z * hScale), pos1 + Vector3.DOWN * 0.36))
				gMM.set_instance_color(glassSlotCursor, COL_TURQUOISE.lerp(COL_CRIMSON, delFrac))
				glassSlotCursor += 1
		else:
			# Act III: Full 6-memory rewind reunion -> fossil drain & shatter on 172.88s Execution #3!
			var rewIn: float = smoothstep(169.88 + float(i) * 0.22, 170.58 + float(i) * 0.22, time)
			var fossilFrac: float = smoothstep(EXEC_TIME_3 + float(i) * 0.055, EXEC_TIME_3 + 0.34 + float(i) * 0.055, time)
			var dissolveFrac: float = smoothstep(EXEC_TIME_3 + 0.28 + float(i) * 0.06, 173.62, time)
			var visVal: float = rewIn * (1.0 - dissolveFrac) * stageEnv
			if visVal <= 0.005:
				if node.visible:
					node.visible = false
				continue
			anyNow = true
			var pos3: Vector3 = entry["pos3"] as Vector3
			var s3: int = int(entry["s3"])
			var rewindArc: float = 1.0 - rewIn
			var hoverY: float = sin(time * 2.1 + float(i) * 1.7) * 0.14
			var flyOffset: Vector3 = Vector3.UP * (rewindArc * 4.40 + dissolveFrac * 3.10) + SIDE * (float(s3) * (rewindArc * 1.90 + dissolveFrac * 1.60)) + ALONG * (-rewindArc * 2.8)
			if not node.visible:
				node.visible = true
			node.position = pos3 + Vector3.UP * hoverY + flyOffset
			node.basis = ROAD_BASIS * Basis(Vector3.UP, -(time - REWIND_START) * 0.55 * float(s3) + dissolveFrac * 1.45) * Basis(Vector3.RIGHT, dissolveFrac * 0.42)
			node.scale = Vector3.ONE * (baseScale * rewIn * (1.0 - dissolveFrac * 0.72))
			mat.set_shader_parameter(&"uFossil", fossilFrac)
			mat.set_shader_parameter(&"uSliceY", lerpf(4.0, -0.45, dissolveFrac))
			mat.set_shader_parameter(&"uGlow", (0.30 + 0.20 * beat) * (1.0 - fossilFrac * 0.65) + execPulse * 0.45)

			if glassSlotCursor < totalGlassSlots:
				var hScale: float = 1.72 * visVal
				var hBasis: Basis = ROAD_BASIS * Basis(Vector3.UP, -time * 0.65 * float(s3))
				var haloCol: Color = COL_TURQUOISE.lerp(COL_SLATE, fossilFrac)
				gMM.set_instance_transform(glassSlotCursor, Transform3D(Basis(hBasis.x * hScale, hBasis.y * 0.10, hBasis.z * hScale), pos3 + Vector3.DOWN * 0.36 + Vector3.UP * (rewindArc * 2.0)))
				gMM.set_instance_color(glassSlotCursor, haloCol)
				glassSlotCursor += 1

			# Delicate cyan rewind energy tether linking returning sculpture to overhead Chronometer during rewind
			var tetherEnv: float = rewIn * (1.0 - fossilFrac) * (1.0 - smoothstep(172.72, 172.92, time))
			if tetherEnv > 0.04 and laserSlotCursor < totalLaserSlots:
				setBeamSlot(lMM, laserSlotCursor, node.position + Vector3.UP * 1.15, chronoDialWorld, 0.032 * tetherEnv, 0.032 * tetherEnv, COL_CYAN * (0.45 * tetherEnv))
				laserSlotCursor += 1
	_anyMemoryVisible = anyNow


func updateChronometerArch(time: float, beat: float, stageEnv: float, execPulse: float) -> void:
	# Strictly culled after 174.05s so 174.20s peak DC receives 0 cost from the Chronometer Arch
	var clockIn: float = smoothstep(168.10, 169.35, time)
	var clockOut: float = 1.0 - smoothstep(173.28, 174.02, time)
	var visVal: float = clockIn * clockOut * stageEnv
	var showClock: bool = visVal > 0.005
	if chronoRoot.visible != showClock:
		chronoRoot.visible = showClock
	if not showClock:
		return

	var riseDrop: float = (1.0 - clockIn) * 6.5 + (1.0 - clockOut) * 5.2
	chronoRoot.position = chronoBasePos - Vector3.UP * riseDrop
	var sc: float = lerpf(0.76, 1.0, clockIn) * lerpf(0.84, 1.0, clockOut)
	chronoRoot.scale = Vector3.ONE * sc

	# Counter-clockwise reverse sweep during 170.12..172.88s ("If I can have you back"), dead stop on 172.88s
	var rewindElapsed: float = clampf(time, REWIND_START, REWIND_END) - REWIND_START
	var preIdle: float = clampf(time - 168.10, 0.0, 2.02) * 0.18
	var rotorAngle: float = -preIdle + rewindElapsed * 3.88
	chronoHands.rotation = Vector3(0.0, 0.0, rotorAngle)

	# 12 sequential counter-clockwise glowing hour pips in LaserBladesMM
	var lMM: MultiMesh = laserBladesMM.multimesh
	var dialWorldCenter: Vector3 = chronoRoot.position + Vector3.UP * (7.35 * sc)
	var rewindFrac: float = clampf((time - REWIND_START) / (REWIND_END - REWIND_START), 0.0, 1.0)
	var frozenRed: float = smoothstep(EXEC_TIME_3 - 0.04, EXEC_TIME_3 + 0.12, time)
	for tickIdx: int in range(12):
		if laserSlotCursor >= totalLaserSlots:
			break
		var stepStart: float = float(tickIdx) / 12.0
		var lit: float = smoothstep(stepStart - 0.03, stepStart + 0.05, rewindFrac) * clockOut
		if lit <= 0.02:
			continue
		# Light counter-clockwise starting from 12 o'clock (PI/2)
		var ang: float = PI * 0.5 + float(tickIdx) * TAU / 12.0
		var radial: Vector3 = ROAD_BASIS.x * cos(ang) + Vector3.UP * sin(ang)
		var pA: Vector3 = dialWorldCenter + radial * (2.25 * sc)
		var pB: Vector3 = dialWorldCenter + radial * (2.98 * sc)
		var pipCol: Color = COL_CYAN.lerp(COL_GOLD, 0.35 if tickIdx % 3 == 0 else 0.0).lerp(COL_CRIMSON, frozenRed)
		var thick: float = (0.11 if tickIdx % 3 == 0 else 0.075) * lit * (1.0 + 0.22 * beat + 0.35 * execPulse)
		setBeamSlot(lMM, laserSlotCursor, pA, pB, thick, thick, pipCol * lit)
		laserSlotCursor += 1


func updatePortalsAndVaults(time: float, beat: float, stageEnv: float, execPulse: float, rewindEnv: float, trapEnv: float) -> void:
	var pMM: MultiMesh = portalBeamsMM.multimesh
	var lMM: MultiMesh = laserBladesMM.multimesh
	var gMM: MultiMesh = glassAccentsMM.multimesh

	for spec: Dictionary in portalAnchors:
		var kind: String = str(spec["kind"])
		var pTime: float = float(spec["t"])
		var dt: float = pTime - time
		if dt > 5.2 or dt < -2.6:
			continue
		var anchor: Vector3 = spec["anchor"] as Vector3
		var halfSpan: float = float(spec["halfSpan"])
		var topH: float = float(spec["topH"])
		var arrive: float = 1.0 - smoothstep(1.05, 3.15, dt)
		var depart: float = 1.0 - smoothstep(0.95, 2.45, -dt)
		var endSafe: float = 1.0 - smoothstep(175.65, 176.50, time)
		var env: float = arrive * depart * stageEnv * endSafe
		if env <= 0.005:
			continue

		if kind == "threshold":
			# Act I Entry: Stark White-Void Split Frame unfolding symmetrically
			var spread: float = (1.0 - arrive) * 2.6
			for sSign: float in [-1.0, 1.0]:
				var xEdge: float = sSign * (halfSpan + spread)
				var basePt: Vector3 = anchor + SIDE * xEdge - Vector3.UP * 2.2
				var topPt: Vector3 = anchor + SIDE * xEdge + Vector3.UP * (topH * arrive)
				var innerTip: Vector3 = anchor + SIDE * (sSign * (halfSpan * 0.36 + spread)) + Vector3.UP * (topH * arrive + 0.55)
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, basePt, topPt, 0.22 * env, 0.22 * env, COL_PORCELAIN)
					portalSlotCursor += 1
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, topPt, innerTip, 0.16 * env, 0.16 * env, COL_ICE)
					portalSlotCursor += 1
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, basePt + Vector3.UP * 1.8, topPt - SIDE * (sSign * 0.32), 0.08 * env, 0.08 * env, COL_GOLD)
					portalSlotCursor += 1

		elif kind == "exec_blade":
			# Act I (164.78s) & Act II (169.23s): Assassin's Legend-style Execution Scissor Blade Arch
			var exTime: float = float(spec["execTime"])
			var slashPulse: float = pulseBell(time, exTime, 0.28)
			var scissorClose: float = smoothstep(exTime - 0.52, exTime, time) * (1.0 - smoothstep(exTime + 0.06, exTime + 0.48, time))
			var colFrame: Color = COL_INK.lerp(COL_CRIMSON, slashPulse * 0.72)
			var colBlade: Color = COL_PORCELAIN.lerp(COL_CRIMSON, 0.32 + slashPulse * 0.68)
			var dropY: float = (1.0 - arrive) * 3.8
			for sSign: float in [-1.0, 1.0]:
				var foot: Vector3 = anchor + SIDE * (sSign * (halfSpan + 0.55)) - Vector3.UP * (2.6 + dropY)
				var knee: Vector3 = anchor + SIDE * (sSign * halfSpan) + Vector3.UP * (topH * 0.68 - dropY)
				var crest: Vector3 = anchor + SIDE * (sSign * (halfSpan * 0.84)) + Vector3.UP * (topH + 0.95 - dropY)
				var bladeTip: Vector3 = anchor + SIDE * (sSign * lerpf(1.45, 0.24, scissorClose)) + Vector3.UP * (topH - 0.35 + scissorClose * 0.45 - dropY)
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, foot, knee, 0.26 * env, 0.26 * env, colFrame)
					portalSlotCursor += 1
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, knee, crest, 0.20 * env, 0.20 * env, colFrame)
					portalSlotCursor += 1
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, crest, bladeTip, 0.16 * env, 0.30 * env, colBlade)
					portalSlotCursor += 1
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, knee, bladeTip + Vector3.UP * 0.42, 0.09 * env, 0.09 * env, COL_CRIMSON)
					portalSlotCursor += 1
			# Overhead crimson execution scanline laser
			var scanAlpha: float = (0.38 + 0.62 * slashPulse) * env
			if laserSlotCursor < totalLaserSlots:
				var scanY: float = topH - 0.55 - slashPulse * 1.15 - dropY
				setBeamSlot(lMM, laserSlotCursor, anchor - SIDE * halfSpan + Vector3.UP * scanY, anchor + SIDE * halfSpan + Vector3.UP * scanY, 0.11 * scanAlpha, 0.11 * scanAlpha, COL_CRIMSON * (1.25 * scanAlpha))
				laserSlotCursor += 1
			# Second execution portal (169.23s) crowned by rotating Termination CPU Die frame (mv-49-cpu)
			if absf(exTime - EXEC_TIME_2) < 0.1:
				var cpuCenter: Vector3 = anchor + Vector3.UP * (topH + 1.95 - dropY)
				var cpuRot: Basis = ROAD_BASIS * Basis(Vector3.UP, time * 0.72) * Basis(Vector3.RIGHT, 0.28)
				var rCpu: float = 1.05 * env
				var corners: Array[Vector3] = [
					cpuCenter + cpuRot * Vector3(-rCpu, -rCpu, 0.0),
					cpuCenter + cpuRot * Vector3(rCpu, -rCpu, 0.0),
					cpuCenter + cpuRot * Vector3(rCpu, rCpu, 0.0),
					cpuCenter + cpuRot * Vector3(-rCpu, rCpu, 0.0),
				]
				for ci: int in range(4):
					if portalSlotCursor < totalPortalBeamSlots:
						setBeamSlot(pMM, portalSlotCursor, corners[ci], corners[(ci + 1) % 4], 0.11 * env, 0.11 * env, colBlade)
						portalSlotCursor += 1
				# 4 diagonal pin rays on CPU crown
				for ci: int in range(4):
					if portalSlotCursor < totalPortalBeamSlots:
						var midSide: Vector3 = (corners[ci] + corners[(ci + 1) % 4]) * 0.5
						var outDir: Vector3 = (midSide - cpuCenter).normalized()
						setBeamSlot(pMM, portalSlotCursor, midSide, midSide + outDir * (0.62 * env), 0.075 * env, 0.075 * env, COL_GOLD.lerp(COL_CRIMSON, slashPulse))
						portalSlotCursor += 1

		elif kind == "origami":
			# Act II: The Faded / The Alone rhythmic origami folding portal + hovering Wireframe Simulation Cube (mv-48-cube)
			var oIdx: int = int(spec["index"])
			var foldAngle: float = (1.0 - arrive) * 1.15
			var archCol: Color = COL_SLATE.lerp(COL_PORCELAIN, 0.32).lerp(COL_CRIMSON, execPulse * 0.55)
			var trimCol: Color = COL_TURQUOISE.lerp(COL_CRIMSON, execPulse * 0.75)
			for sSign: float in [-1.0, 1.0]:
				var pivotPt: Vector3 = anchor + SIDE * (sSign * halfSpan)
				var armBasis: Basis = ROAD_BASIS * Basis(Vector3.FORWARD, sSign * foldAngle)
				var basePt: Vector3 = pivotPt - Vector3.UP * 2.2
				var upperPt: Vector3 = pivotPt + armBasis.y * topH
				var peakPt: Vector3 = anchor + Vector3.UP * (topH + 0.95) - SIDE * (sSign * (0.28 + foldAngle * 1.4))
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, basePt, upperPt, 0.18 * env, 0.18 * env, COL_SLATE)
					portalSlotCursor += 1
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, upperPt, peakPt, 0.15 * env, 0.15 * env, archCol)
					portalSlotCursor += 1
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, pivotPt + armBasis.y * (topH * 0.55), peakPt - Vector3.UP * 0.55, 0.075 * env, 0.075 * env, trimCol)
					portalSlotCursor += 1
			# First origami gate (167.28s) crowns a tumbling 12-edge Wireframe Simulation Cube (mv-48-cube)
			if oIdx == 0:
				var cubeCenter: Vector3 = anchor + Vector3.UP * (topH + 2.05) + ALONG * 2.2
				var cubeRot: Basis = ROAD_BASIS * Basis(Vector3.UP, time * 0.62) * Basis(Vector3.RIGHT, time * 0.44)
				var hC: float = 0.92 * env
				var verts: Array[Vector3] = []
				for vz: float in [-1.0, 1.0]:
					for vy: float in [-1.0, 1.0]:
						for vx: float in [-1.0, 1.0]:
							verts.append(cubeCenter + cubeRot * Vector3(vx * hC, vy * hC, vz * hC))
				var cubeCol: Color = COL_TURQUOISE.lerp(COL_CRIMSON, execPulse * 0.85)
				for ed: Vector2i in _cubeEdges:
					if portalSlotCursor < totalPortalBeamSlots:
						setBeamSlot(pMM, portalSlotCursor, verts[ed.x], verts[ed.y], 0.07 * env, 0.07 * env, cubeCol)
						portalSlotCursor += 1

		elif kind == "backup_converge":
			# Act III (172.58s): Twin wing pylons synchronized with MemoryStage RejoiningDeck (171.2..172.01 -> 172.88 shatter)
			var opening: float = 1.0 - smoothstep(171.20, 172.01, time)
			var shatter: float = smoothstep(EXEC_TIME_3, 173.45, time)
			var wingCol: Color = COL_PORCELAIN.lerp(COL_ICE, rewindEnv * 0.35).lerp(COL_NAVY, shatter * 0.85)
			var accentCol: Color = COL_CYAN.lerp(COL_CRIMSON, shatter)
			for sSign: float in [-1.0, 1.0]:
				var latDist: float = 3.55 + opening * 3.10 + shatter * 2.15
				var tiltOut: float = sSign * (opening * 0.24 + shatter * 0.36)
				var wBasis: Basis = ROAD_BASIS * Basis(Vector3.FORWARD, tiltOut)
				var basePt: Vector3 = joinConvergeCenter + SIDE * (sSign * latDist)
				var topPt: Vector3 = basePt + wBasis.y * topH
				var crownPt: Vector3 = joinConvergeCenter + SIDE * (sSign * (0.42 + opening * 2.8 + shatter * 1.9)) + Vector3.UP * (topH + 0.65 - shatter * 0.9)
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, basePt - Vector3.UP * 2.2, topPt, 0.24 * env, 0.24 * env, wingCol)
					portalSlotCursor += 1
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, topPt, crownPt, 0.18 * env, 0.18 * env, wingCol)
					portalSlotCursor += 1
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, basePt + wBasis.y * 1.4, crownPt - Vector3.UP * 0.5, 0.095 * env, 0.095 * env, accentCol)
					portalSlotCursor += 1
			var joinFlash: float = pulseBell(time, 172.01, 0.24) + pulseBell(time, EXEC_TIME_3, 0.28)
			if joinFlash > 0.05 and laserSlotCursor < totalLaserSlots:
				var barCol: Color = COL_CYAN.lerp(COL_CRIMSON, smoothstep(172.75, EXEC_TIME_3 + 0.06, time))
				setBeamSlot(lMM, laserSlotCursor, joinConvergeCenter - SIDE * 3.5 + Vector3.UP * (topH + 0.3), joinConvergeCenter + SIDE * 3.5 + Vector3.UP * (topH + 0.3), 0.11 * env, 0.11 * env, barCol * minf(1.2, joinFlash))
				laserSlotCursor += 1

		elif kind == "trap_vault":
			# Act IV (173.52..175.14s): 4 Escalating Containment Rib-Vault Gates ("Though we are trapped / We are trapped")
			var gIdx: int = int(spec["index"])
			var closeT: float = float(spec["closeTime"])
			var closeFrac: float = smoothstep(closeT - 0.45, closeT + 0.16, time)
			# Gate #4 (and trailing gates) hinge dramatically open upward on ESCAPE (175.46..175.84s), preserving E13 clean lip!
			var escapeOpen: float = smoothstep(E13_CLEAR_TIME + 0.04, 175.84, time) * (1.0 if gIdx >= 2 else 0.45)
			var lockState: float = clampf(closeFrac * (1.0 - escapeOpen), 0.0, 1.0)
			var vaultRise: float = (1.0 - arrive) * 4.5
			var ribCol: Color = COL_INK.lerp(COL_SLATE, 0.28 * (1.0 - trapEnv * 0.35))
			var jawCol: Color = COL_INK.lerp(COL_CRIMSON, 0.42 + lockState * 0.38 + beat * 0.10)
			var lockGlow: Color = COL_CRIMSON * (0.45 + 0.55 * lockState + 0.25 * beat) * env

			for sSign: float in [-1.0, 1.0]:
				var spreadX: float = halfSpan + (1.0 - lockState) * 1.15 + escapeOpen * 2.2
				var foot: Vector3 = anchor + SIDE * (sSign * (spreadX + 0.45)) - Vector3.UP * (2.6 + vaultRise)
				var midRib: Vector3 = anchor + SIDE * (sSign * spreadX) + Vector3.UP * (topH * 0.58 - vaultRise)
				var upperRib: Vector3 = anchor + SIDE * (sSign * (spreadX * 0.72)) + Vector3.UP * (topH * 0.96 + escapeOpen * 1.4 - vaultRise)
				var keyTip: Vector3 = anchor + SIDE * (sSign * lerpf(2.35, 0.28, lockState)) + Vector3.UP * (topH + 0.35 + escapeOpen * 2.2 - vaultRise)
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, foot, midRib, 0.24 * env, 0.24 * env, ribCol)
					portalSlotCursor += 1
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, midRib, upperRib, 0.20 * env, 0.20 * env, ribCol)
					portalSlotCursor += 1
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, upperRib, keyTip, 0.17 * env, 0.26 * env, jawCol)
					portalSlotCursor += 1
				# Diagonal structural rib brace
				if portalSlotCursor < totalPortalBeamSlots:
					setBeamSlot(pMM, portalSlotCursor, midRib + SIDE * (sSign * 0.25), upperRib + Vector3.UP * 0.65, 0.085 * env, 0.085 * env, COL_GOLD.lerp(COL_CRIMSON, lockState))
					portalSlotCursor += 1

				# 2 translucent architectural crimson-ice louver bars per side in GlassAccentsMM
				for lIdx: int in range(2):
					if glassSlotCursor >= totalGlassSlots:
						break
					var lFrac: float = 0.35 + float(lIdx) * 0.32
					var barPos: Vector3 = midRib.lerp(foot, lFrac) + SIDE * (-sSign * 0.22)
					var barBasis: Basis = ROAD_BASIS * Basis(Vector3.UP, sSign * (0.28 + 0.42 * lockState))
					var bSc: Vector3 = Vector3(0.14 * env, (2.2 + float(lIdx) * 0.6) * env, 0.72 * env)
					gMM.set_instance_transform(glassSlotCursor, Transform3D(Basis(barBasis.x * bSc.x, barBasis.y * bSc.y, barBasis.z * bSc.z), barPos))
					gMM.set_instance_color(glassSlotCursor, COL_CRIMSON.lerp(COL_TURQUOISE, escapeOpen * 0.6))
					glassSlotCursor += 1

			# Overhead glowing crimson containment lock chevron
			if lockState > 0.12 and laserSlotCursor + 1 < totalLaserSlots:
				var apexPt: Vector3 = anchor + Vector3.UP * (topH + 0.55 - vaultRise)
				var leftWing: Vector3 = anchor - SIDE * (halfSpan * 0.55) + Vector3.UP * (topH - 0.15 - vaultRise)
				var rightWing: Vector3 = anchor + SIDE * (halfSpan * 0.55) + Vector3.UP * (topH - 0.15 - vaultRise)
				setBeamSlot(lMM, laserSlotCursor, leftWing, apexPt, 0.095 * lockState * env, 0.095 * lockState * env, lockGlow)
				laserSlotCursor += 1
				setBeamSlot(lMM, laserSlotCursor, rightWing, apexPt, 0.095 * lockState * env, 0.095 * lockState * env, lockGlow)
				laserSlotCursor += 1


func updateEnergyRings(time: float, beat: float, stageEnv: float, execPulse: float, rewindEnv: float, trapEnv: float) -> void:
	var rMM: MultiMesh = energyRingsMM.multimesh

	# 1. Recovered & de-cluttered Sky Astrolabe Horizon Rings (3 vast concentric celestial rings, ZERO blunt pillars)
	if time >= 165.40 and time <= 175.35:
		var astroVis: float = smoothstep(165.40, 166.90, time) * (1.0 - smoothstep(174.10, 175.35, time)) * stageEnv
		if astroVis > 0.005:
			var spinDir: float = -1.85 if (time >= REWIND_START and time <= REWIND_END) else 1.0
			for ri: int in range(3):
				if ringSlotCursor >= totalEnergyRingSlots:
					break
				var rVal: float = _astroRadii[ri] * (0.92 + 0.08 * astroVis)
				var tiltX: float = deg_to_rad(52.0 + float(ri) * 14.0)
				var tiltZ: float = deg_to_rad(-18.0 + float(ri) * 16.0)
				var spinY: float = time * (0.18 - float(ri) * 0.04) * spinDir * (1.0 if ri % 2 == 0 else -1.0)
				var rBasis: Basis = ROAD_BASIS * Basis(Vector3.RIGHT, tiltX) * Basis(Vector3.FORWARD, tiltZ) * Basis(Vector3.UP, spinY)
				rMM.set_instance_transform(ringSlotCursor, Transform3D(rBasis.scaled(Vector3.ONE * rVal), astrolabeCenter))
				var col: Color = _astroCols[ri].lerp(COL_CRIMSON, execPulse * 0.55)
				rMM.set_instance_color(ringSlotCursor, col * (0.58 * astroVis + 0.16 * beat))
				ringSlotCursor += 1

	# 2. Execution shockwave halo pulses on Execution #1 (164.78s) and Execution #2 (169.23s)
	for exSpec: Dictionary in execRingAnchors:
		if ringSlotCursor >= totalEnergyRingSlots:
			break
		var exT: float = float(exSpec["time"])
		var dtEx: float = time - exT
		if dtEx < -0.15 or dtEx > 1.05:
			continue
		var frac: float = clampf((dtEx + 0.15) / 1.20, 0.0, 1.0)
		var ringR: float = float(exSpec["baseR"]) * lerpf(0.75, 2.35, frac)
		var fade: float = sin(frac * PI) * stageEnv
		rMM.set_instance_transform(ringSlotCursor, Transform3D(_roadBasisRx90.scaled(Vector3.ONE * ringR), exSpec["pos"] as Vector3))
		rMM.set_instance_color(ringSlotCursor, COL_CRIMSON * (1.15 * fade))
		ringSlotCursor += 1

	# 3. Centered Rewind Chronometer luminous outer halo ring during Act III
	if chronoRoot.visible and ringSlotCursor < totalEnergyRingSlots:
		var dialSc: float = chronoRoot.scale.x
		var dialPos: Vector3 = chronoRoot.position + Vector3.UP * (7.35 * dialSc)
		var haloR: float = 3.72 * dialSc * (1.0 + 0.04 * beat)
		var haloBasis: Basis = _roadBasisRx90 * Basis(Vector3.UP, -time * 0.75)
		var haloCol: Color = COL_CYAN.lerp(COL_GOLD, 0.25).lerp(COL_CRIMSON, smoothstep(EXEC_TIME_3 - 0.05, EXEC_TIME_3 + 0.12, time))
		var haloAlpha: float = (0.35 + 0.55 * rewindEnv + 0.35 * execPulse) * stageEnv
		rMM.set_instance_transform(ringSlotCursor, Transform3D(haloBasis.scaled(Vector3.ONE * haloR), dialPos))
		rMM.set_instance_color(ringSlotCursor, haloCol * haloAlpha)
		ringSlotCursor += 1

	# 4. Act IV Outer Concentric Recursion Rings (expanding horizon tunnel hinting at infinite loop)
	if trapEnv > 0.005:
		var escFade: float = 1.0 - smoothstep(175.05, 175.72, time)
		if escFade > 0.005:
			for ti: int in range(trapRingAnchors.size()):
				if ringSlotCursor >= totalEnergyRingSlots:
					break
				var delay: float = float(ti) * 0.18
				var ringIn: float = smoothstep(173.32 + delay, 173.92 + delay, time) * escFade
				if ringIn <= 0.01:
					continue
				var rRad: float = (7.2 + float(ti) * 2.15) * (0.85 + 0.15 * ringIn + 0.04 * beat)
				var rotZ: float = time * (0.42 if ti % 2 == 0 else -0.36) + float(ti) * 0.7
				var rBasis: Basis = _roadBasisRx90 * Basis(Vector3.UP, rotZ)
				rMM.set_instance_transform(ringSlotCursor, Transform3D(rBasis.scaled(Vector3.ONE * rRad), trapRingAnchors[ti]))
				var rCol: Color = COL_CRIMSON.lerp(COL_TURQUOISE, float(ti) / 4.0 * 0.45)
				rMM.set_instance_color(ringSlotCursor, rCol * (0.42 * ringIn * trapEnv))
				ringSlotCursor += 1


func updateEchoShards(time: float, beat: float, stageEnv: float, execPulse: float, rewindEnv: float, trapEnv: float) -> void:
	var mm: MultiMesh = echoShardsMM.multimesh
	var endFade: float = 1.0 - smoothstep(175.55, 176.48, time)
	var stageEndFade: float = stageEnv * endFade
	var rotDir: float = -1.6 if rewindEnv > 0.2 else 1.0
	var sizeMul: float = 1.0 + 0.18 * beat + 0.25 * execPulse
	var anyVis: bool = false
	for i: int in range(shardEntries.size()):
		var entry: Dictionary = shardEntries[i]
		var sTime: float = float(entry["t"])
		var dt: float = sTime - time
		if dt > 6.5 or dt < -3.2 or stageEndFade <= 0.005:
			if shardHidden[i] == 0:
				mm.set_instance_transform(i, HIDDEN_XFORM)
				shardHidden[i] = 1
			continue
		var env: float = (1.0 - smoothstep(3.2, 6.2, dt)) * (1.0 - smoothstep(1.2, 3.0, -dt)) * stageEndFade
		if env <= 0.005:
			if shardHidden[i] == 0:
				mm.set_instance_transform(i, HIDDEN_XFORM)
				shardHidden[i] = 1
			continue
		anyVis = true
		shardHidden[i] = 0
		var anchor: Vector3 = entry["anchor"] as Vector3
		var side: float = float(entry["side"])
		var sz: float = float(entry["size"]) * env * sizeMul
		var phase: float = float(entry["phase"])
		var spin: float = float(entry["spin"])

		# Rewind streaming backward during "have you back", inward spiral tension during "trapped"
		var driftAlong: float = -rewindEnv * fmod((time - REWIND_START) * 5.4 + phase, 6.0) + trapEnv * sin(time * 2.4 + phase) * 0.65
		var driftY: float = sin(time * 1.9 + phase) * 0.65 + execPulse * 0.75
		var pullIn: float = -side * trapEnv * 1.35
		var pos: Vector3 = anchor + ALONG * driftAlong + Vector3.UP * driftY + SIDE * pullIn
		var rotB: Basis = Basis(Vector3.UP, time * spin * rotDir + phase) * Basis(Vector3.RIGHT, time * spin * 0.65 + phase)
		mm.set_instance_transform(i, Transform3D(Basis(rotB.x * sz, rotB.y * (sz * 1.65), rotB.z * sz), pos))

		var col: Color = entry["baseCol"] as Color
		if trapEnv > 0.05:
			col = col.lerp(entry["trapCol"] as Color, trapEnv * 0.75)
		elif execPulse > 0.05:
			col = col.lerp(COL_CRIMSON, execPulse * 0.72)
		if shardHasColor[i] == 0 or shardLastColor[i] != col:
			shardHasColor[i] = 1
			shardLastColor[i] = col
			mm.set_instance_color(i, col)
	if echoShardsMM.visible != anyVis:
		echoShardsMM.visible = anyVis


func buildMemoryMesh(id: int) -> ArrayMesh:
	var rb: ReliefBuilder = ReliefBuilder.new()
	match id:
		0:
			# Ch.01 CPU Processor Core: tiered dark-slate die, ceramic cap, glowing cyan crystal core & 16 gold pins
			rb.addBox(Vector3(0.0, 0.32, 0.0), Vector3(1.88, 0.24, 1.88), COL_INK)
			rb.addBox(Vector3(0.0, 0.54, 0.0), Vector3(1.52, 0.20, 1.52), COL_SLATE)
			rb.addBox(Vector3(0.0, 0.68, 0.0), Vector3(1.18, 0.12, 1.18), COL_PORCELAIN)
			rb.addOctahedron(Vector3(0.0, 1.05, 0.0), 0.36, 0.42, 0.36, COL_CYAN)
			rb.addRing(Vector3(0.0, 1.05, 0.0), 0.72, 0.055, COL_GOLD, false, 20)
			for pIdx: int in range(4):
				var off: float = -0.60 + float(pIdx) * 0.40
				rb.addBox(Vector3(off, 0.24, 1.10), Vector3(0.10, 0.08, 0.34), COL_GOLD)
				rb.addBox(Vector3(off, 0.24, -1.10), Vector3(0.10, 0.08, 0.34), COL_GOLD)
				rb.addBox(Vector3(1.10, 0.24, off), Vector3(0.34, 0.08, 0.10), COL_GOLD)
				rb.addBox(Vector3(-1.10, 0.24, off), Vector3(0.34, 0.08, 0.10), COL_GOLD)
		1:
			# Ch.02 Orbital Compass / Dimension: dual interlocking gimbal rings + center astrolabe sphere + rose bead
			var c: Vector3 = Vector3(0.0, 1.25, 0.0)
			rb.addRing(c, 1.22, 0.09, COL_GOLD, true, 28)
			rb.addRing(c, 1.06, 0.085, COL_TURQUOISE, false, 28)
			rb.addOctahedron(c, 0.32, 0.44, 0.32, COL_PORCELAIN)
			rb.addBeam(c - Vector3(0.0, 1.15, 0.0), c + Vector3(0.0, 1.15, 0.0), 0.065, COL_SLATE)
			rb.addOctahedron(c + Vector3(1.22, 0.0, 0.0), 0.22, 0.22, 0.22, COL_CRIMSON)
			rb.addOctahedron(c - Vector3(1.22, 0.0, 0.0), 0.16, 0.16, 0.16, COL_CYAN)
		2:
			# Ch.02/03 Sine Wave Ribbon: sweeping 3D cyan-porcelain wave over golden baseline rail
			var segs: int = 16
			for k: int in range(segs):
				var x0: float = lerpf(-1.35, 1.35, float(k) / float(segs))
				var x1: float = lerpf(-1.35, 1.35, float(k + 1) / float(segs))
				var y0: float = 1.18 + sin(x0 * 2.35) * 0.68
				var y1: float = 1.18 + sin(x1 * 2.35) * 0.68
				rb.addBeam(Vector3(x0, y0, 0.12), Vector3(x1, y1, 0.12), 0.13, COL_CYAN)
				rb.addBeam(Vector3(x0, y0, -0.12), Vector3(x1, y1, -0.12), 0.11, COL_PORCELAIN)
				if k % 3 == 0:
					rb.addBeam(Vector3(x0, 0.36, 0.0), Vector3(x0, y0, 0.0), 0.045, COL_GOLD)
			rb.addBox(Vector3(0.0, 0.34, 0.0), Vector3(2.85, 0.10, 0.14), COL_GOLD)
		3:
			# Ch.04 Garden Blossom Cup & Ascending Feather Wings
			rb.addCylinder(Vector3(0.0, 0.18, 0.0), 0.72, 0.56, COL_CORAL, 14, 1.22)
			rb.addCylinder(Vector3(0.0, 0.74, 0.0), 0.88, 0.14, COL_CRIMSON, 14, 0.92)
			for pIdx: int in range(5):
				var ang: float = float(pIdx) * TAU / 5.0
				var pBasis: Basis = Basis(Vector3.UP, ang) * Basis(Vector3.FORWARD, 0.42)
				rb.addBox(Vector3(cos(ang) * 0.58, 0.92, sin(ang) * 0.58), Vector3(0.36, 0.08, 0.22), COL_PORCELAIN, pBasis)
			for sSign: float in [-1.0, 1.0]:
				var wBasis: Basis = Basis(Vector3.UP, 0.0 if sSign > 0.0 else PI) * Basis(Vector3.FORWARD, 0.48)
				rb.addWingBlade(Vector3(sSign * 0.18, 1.08, 0.0), 1.38, 0.56, 0.11, COL_PORCELAIN, wBasis)
				var wUpper: Basis = Basis(Vector3.UP, 0.0 if sSign > 0.0 else PI) * Basis(Vector3.FORWARD, 0.78)
				rb.addWingBlade(Vector3(sSign * 0.14, 1.32, 0.0), 1.05, 0.38, 0.09, COL_GOLD, wUpper)
		4:
			# Ch.06 Departures: Minimalist Weightless Architectural Chair + Pale Cyan Trace Ribbon
			var chRot: Basis = Basis(Vector3.FORWARD, 0.12) * Basis(Vector3.UP, 0.25)
			rb.addBox(chRot * Vector3(0.0, 0.96, 0.0), Vector3(0.96, 0.12, 0.96), COL_PORCELAIN, chRot)
			rb.addBox(chRot * Vector3(0.0, 1.56, -0.44), Vector3(0.96, 1.08, 0.10), COL_SLATE, chRot)
			for lx: float in [-0.42, 0.42]:
				for lz: float in [-0.42, 0.42]:
					rb.addBeam(chRot * Vector3(lx, 0.18, lz), chRot * Vector3(lx, 0.94, lz), 0.085, COL_INK)
			rb.addArc(Vector3(0.0, 1.42, 0.12), 1.15, -0.45, 2.55, 0.068, COL_CYAN, true, 16)
		_:
			# Ch.06/07 Faceted Rose-Porcelain Heart Crystal inside Golden Geometric Cage
			var c: Vector3 = Vector3(0.0, 1.24, 0.0)
			rb.addOctahedron(c, 0.68, 0.96, 0.68, COL_ROSE)
			rb.addOctahedron(c + Vector3(0.0, 0.12, 0.0), 0.44, 0.52, 0.44, COL_PORCELAIN)
			rb.addRing(c, 1.12, 0.068, COL_GOLD, true, 24)
			var diagA: Vector3 = Vector3(0.88, 0.88, 0.0)
			var diagB: Vector3 = Vector3(-0.88, 0.88, 0.0)
			rb.addBeam(c + diagA, c - diagA, 0.052, COL_TURQUOISE)
			rb.addBeam(c + diagB, c - diagB, 0.052, COL_TURQUOISE)
	return rb.commit()


func buildChamferSlabMesh() -> ArrayMesh:
	var rb: ReliefBuilder = ReliefBuilder.new()
	# Sleek architectural stepped wing slab centered at origin (1x1x1 unit scaled by MultiMesh)
	rb.addBox(Vector3(0.0, 0.0, 0.0), Vector3(1.0, 1.0, 1.0), Color(0.94, 0.96, 0.99, 1.0))
	rb.addBox(Vector3(0.0, 0.56, 0.0), Vector3(0.86, 0.24, 0.92), Color(1.0, 1.0, 1.0, 1.0))
	rb.addBox(Vector3(0.0, -0.62, 0.0), Vector3(0.76, 0.34, 0.84), Color(0.76, 0.82, 0.90, 1.0))
	return rb.commit()


func buildOctBeamMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides: int = 8
	var r: float = 0.5
	var zA: float = -0.5
	var zB: float = 0.5
	for i: int in range(sides):
		var a0: float = float(i) * TAU / float(sides) + PI / 8.0
		var a1: float = float(i + 1) * TAU / float(sides) + PI / 8.0
		var p0: Vector3 = Vector3(cos(a0) * r, sin(a0) * r, zA)
		var p1: Vector3 = Vector3(cos(a1) * r, sin(a1) * r, zA)
		var q0: Vector3 = Vector3(cos(a0) * r, sin(a0) * r, zB)
		var q1: Vector3 = Vector3(cos(a1) * r, sin(a1) * r, zB)
		var nrm: Vector3 = Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0.0).normalized()
		st.set_normal(nrm)
		st.set_color(Color.WHITE)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p0)
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(q0)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(q1)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p0)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(q1)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p1)
		# End caps
		st.set_normal(Vector3.FORWARD)
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(Vector3(0.0, 0.0, zA))
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p0)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p1)
		st.set_normal(Vector3.BACK)
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(Vector3(0.0, 0.0, zB))
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(q1)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(q0)
	return st.commit()


func buildHexPlateMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides: int = 12
	var outerR: float = 0.5
	var innerR: float = 0.34
	var hy: float = 0.5
	for i: int in range(sides):
		var a0: float = float(i) * TAU / float(sides)
		var a1: float = float(i + 1) * TAU / float(sides)
		var c0: float = cos(a0)
		var s0: float = sin(a0)
		var c1: float = cos(a1)
		var s1: float = sin(a1)
		var oT0: Vector3 = Vector3(c0 * outerR, hy, s0 * outerR)
		var oT1: Vector3 = Vector3(c1 * outerR, hy, s1 * outerR)
		var iT0: Vector3 = Vector3(c0 * innerR, hy, s0 * innerR)
		var iT1: Vector3 = Vector3(c1 * innerR, hy, s1 * innerR)
		var oB0: Vector3 = Vector3(c0 * outerR, -hy, s0 * outerR)
		var oB1: Vector3 = Vector3(c1 * outerR, -hy, s1 * outerR)
		st.set_color(Color.WHITE)
		# Top annular ring
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(iT0)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(oT0)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(oT1)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(iT0)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(oT1)
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(iT1)
		# Outer bevel rim
		var nOut: Vector3 = Vector3(cos((a0 + a1) * 0.5), 0.0, sin((a0 + a1) * 0.5)).normalized()
		st.set_normal(nOut)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(oT0)
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(oB0)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(oB1)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(oT0)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(oB1)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(oT1)
	return st.commit()


func buildSlenderRingMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 48
	var tubeSegs: int = 6
	var majorR: float = 1.0
	var minorR: float = 0.0045
	for i: int in range(segs):
		var a0: float = float(i) * TAU / float(segs)
		var a1: float = float(i + 1) * TAU / float(segs)
		var c0: Vector3 = Vector3(cos(a0), 0.0, sin(a0))
		var c1: Vector3 = Vector3(cos(a1), 0.0, sin(a1))
		for j: int in range(tubeSegs):
			var b0: float = float(j) * TAU / float(tubeSegs)
			var b1: float = float(j + 1) * TAU / float(tubeSegs)
			var n00: Vector3 = (c0 * cos(b0) + Vector3.UP * sin(b0)).normalized()
			var n01: Vector3 = (c0 * cos(b1) + Vector3.UP * sin(b1)).normalized()
			var n10: Vector3 = (c1 * cos(b0) + Vector3.UP * sin(b0)).normalized()
			var n11: Vector3 = (c1 * cos(b1) + Vector3.UP * sin(b1)).normalized()
			var p00: Vector3 = c0 * majorR + n00 * minorR
			var p01: Vector3 = c0 * majorR + n01 * minorR
			var p10: Vector3 = c1 * majorR + n10 * minorR
			var p11: Vector3 = c1 * majorR + n11 * minorR
			st.set_color(Color.WHITE)
			st.set_normal(n00); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p00)
			st.set_normal(n10); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p10)
			st.set_normal(n11); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p11)
			st.set_normal(n00); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p00)
			st.set_normal(n11); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p11)
			st.set_normal(n01); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p01)
	return st.commit()


func buildShardMesh() -> ArrayMesh:
	var rb: ReliefBuilder = ReliefBuilder.new()
	rb.addOctahedron(Vector3.ZERO, 0.5, 0.5, 0.5, Color.WHITE)
	return rb.commit()


func createArchMaterial() -> ShaderMaterial:
	if _cachedArchShader == null:
		var sh: Shader = Shader.new()
		sh.code = """
shader_type spatial;
render_mode cull_back;

uniform float uExecPulse = 0.0;
uniform float uRewindGlow = 0.0;
uniform float uTrapMood = 0.0;
uniform float uBeat = 0.0;

varying vec3 vCol;
varying vec3 vWorldNorm;
varying vec2 vUv;

void vertex() {
	vCol = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vWorldNorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vUv = UV;
}

void fragment() {
	vec3 keyDir = normalize(vec3(0.42, 0.78, 0.46));
	float ndl = clamp(dot(vWorldNorm, keyDir), -0.35, 1.0);
	float shade = 0.68 + 0.32 * ndl;
	float bevelEdge = max(
		1.0 - smoothstep(0.0, 0.075, min(vUv.x, 1.0 - vUv.x)),
		1.0 - smoothstep(0.0, 0.075, min(vUv.y, 1.0 - vUv.y))
	);
	vec3 col = vCol * shade;
	col = mix(col, col * vec3(0.86, 0.90, 0.98), uTrapMood * 0.25);
	vec3 rimTint = mix(vec3(0.86, 0.96, 1.0), vec3(1.0, 0.30, 0.42), clamp(uExecPulse * 0.9 + uTrapMood * 0.45, 0.0, 1.0));
	float rimEmit = bevelEdge * (0.14 + 0.16 * uRewindGlow + 0.26 * uExecPulse + 0.08 * uBeat);
	ALBEDO = col;
	ROUGHNESS = 0.28;
	METALLIC = 0.24;
	EMISSION = col * (0.16 + 0.08 * uBeat) + rimTint * rimEmit;
}
"""
		_cachedArchShader = sh
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _cachedArchShader
	return mat


func createGlassMaterial() -> ShaderMaterial:
	if _cachedGlassShader == null:
		var sh: Shader = Shader.new()
		sh.code = """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;

uniform float uTrapShift = 0.0;
uniform float uExecPulse = 0.0;

varying vec3 vCol;
varying vec3 vNormView;

void vertex() {
	vCol = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vNormView = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 viewDir = normalize(-VERTEX);
	float fres = pow(1.0 - clamp(abs(dot(vNormView, viewDir)), 0.0, 1.0), 2.2);
	vec3 tint = mix(vCol, vec3(0.95, 0.26, 0.40), uExecPulse * 0.55);
	ALBEDO = tint;
	ROUGHNESS = 0.18;
	METALLIC = 0.14;
	EMISSION = tint * (0.34 + 0.46 * fres + 0.28 * uExecPulse);
	ALPHA = clamp(0.46 + 0.34 * fres + 0.12 * uTrapShift, 0.0, 0.88);
}
"""
		_cachedGlassShader = sh
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _cachedGlassShader
	return mat


func createLaserMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WEMRuntimeCache.getSharedAddFadeShader()
	mat.set_shader_parameter(&"uFadeStart", 44.0)
	mat.set_shader_parameter(&"uFadeEnd", 84.0)
	mat.set_shader_parameter(&"uColorMul", 0.85)
	mat.set_shader_parameter(&"uAlphaMul", 0.85 * 0.72)
	mat.set_shader_parameter(&"uAlphaMax", 1.0)
	return mat


func createSculptureShader() -> Shader:
	if _cachedSculptureShader == null:
		var sh: Shader = Shader.new()
		sh.code = """
shader_type spatial;
render_mode cull_back;

uniform float uFossil = 0.0;
uniform float uSliceY = 6.0;
uniform float uGlow = 0.22;

varying vec3 vCol;
varying vec3 vLocalPos;
varying vec3 vWorldNorm;

void vertex() {
	vCol = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vLocalPos = VERTEX;
	vWorldNorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (vLocalPos.y > uSliceY + 0.16) {
		discard;
	}
	float sliceBand = 1.0 - smoothstep(0.0, 0.18, abs(vLocalPos.y - uSliceY));
	float lit = 0.68 + 0.32 * clamp(dot(vWorldNorm, normalize(vec3(0.45, 0.76, 0.46))), -0.3, 1.0);
	float luma = dot(vCol, vec3(0.299, 0.587, 0.114));
	vec3 fossilCol = mix(vec3(0.54, 0.61, 0.70), vec3(0.86, 0.90, 0.94), luma);
	vec3 baseCol = mix(vCol, fossilCol, clamp(uFossil, 0.0, 1.0)) * lit;
	vec3 sliceEmit = vec3(1.0, 0.24, 0.38) * sliceBand * 1.65;
	ALBEDO = mix(baseCol, vec3(1.0, 0.32, 0.44), sliceBand * 0.65);
	ROUGHNESS = mix(0.24, 0.52, uFossil);
	METALLIC = mix(0.28, 0.12, uFossil);
	EMISSION = baseCol * uGlow + sliceEmit;
}
"""
		_cachedSculptureShader = sh
	return _cachedSculptureShader
