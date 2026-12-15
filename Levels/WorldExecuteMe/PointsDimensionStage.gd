extends Node3D

const CompassArc = preload("res://Levels/WorldExecuteMe/CompassArcCorridor.gd")
const WEMShared = preload("res://Levels/WorldExecuteMe/SharedShaders.gd")

const ALONG: Vector3 = Vector3(0.7071067812, 0.0, 0.7071067812)
const SIDE: Vector3 = Vector3(-0.7071067812, 0.0, 0.7071067812)
const ROUTE_SPEED: float = 14.0

const ACTIVE_MIN_TIME: float = 25.0
const ACTIVE_MAX_TIME: float = 42.0
const POINTS_TURN_START: float = 29.45
const POINTS_TURN_END: float = 33.40
const COMPASS_HANDOFF_TIME: float = 33.48
const PORTAL_END_TIME: float = 33.46
const PORTAL_MID_TIME: float = 32.86

const DB_TIME: float = 31.12
const DB_CENTER_SIDE_OFFSET: float = 5.71
const DB_MIN_ROUTE_CLEAR: float = 5.30
const DB_MIN_POINT_CLEAR: float = 2.72
const DB_PLATTER_RADIUS: float = 1.62
const DB_PLATTER_HEIGHT: float = 0.56
const DB_PLATTER_COUNT: int = 4
const DB_WELL_RADIUS: float = 1.98

const POINT_FOOTPRINT: float = 1.12
const POINT_COLLIDER_HEIGHT: float = 1.30
const POINT_LOCK_LEAD: float = 0.58
const POINT_FLIGHT_DUR: float = 0.62
const TRAIL_SEGMENTS: int = 16

const COL_INK: Color = Color("132238")
const COL_OBSIDIAN: Color = Color("0e1a2e")
const COL_SLATE: Color = Color("2d5e87")
const COL_CLAY: Color = Color("c83e38")
const COL_CORAL: Color = Color("d8413a")
const COL_GOLD: Color = Color("c99232")
const COL_PEARL: Color = Color("f6efe1")
const COL_CYAN: Color = Color("0c7fb8")

var level: Node3D
var road: Node3D
var deckY: float = -0.30
var dbAnchor: Vector3 = Vector3.ZERO
var dbLat: float = -16.15
var portalLeftLat: float = -28.77
var portalRightLat: float = -19.51

var pointSpecs: Array[Dictionary] = []
var pointColliders: Array[StaticBody3D] = []
var secondaryBeads: Array[Dictionary] = []
var boundaryWalls: Array[Dictionary] = []
var dimensionStruts: Array[Dictionary] = []
var dimensionPlanes: Array[Dictionary] = []
var dimensionSparks: Array[Dictionary] = []

var dbBaseMesh: MeshInstance3D
var dbPlattersMM: MultiMeshInstance3D
var dbGlowMesh: MeshInstance3D
var dbGlowMat: ShaderMaterial
var dbBaseMat: ShaderMaterial

var pointBasesMM: MultiMeshInstance3D
var pointCrystalsMM: MultiMeshInstance3D
var pointReticlesMM: MultiMeshInstance3D
var secondaryBeadsMM: MultiMeshInstance3D
var pointTrailsMesh: MeshInstance3D
var pointTrailsMat: ShaderMaterial
var pointReticlesMat: ShaderMaterial

var dimStrutsMM: MultiMeshInstance3D
var dimPlanesMM: MultiMeshInstance3D
var dimSparksMM: MultiMeshInstance3D

var lastEvalTime: float = -999.0
var lastEvalBeat: float = -999.0

const HIDDEN_TRANSFORM: Transform3D = Transform3D(
	Basis(Vector3(0.0001, 0.0, 0.0), Vector3(0.0, 0.0001, 0.0), Vector3(0.0, 0.0, 0.0001)),
	Vector3(0.0, -50.0, 0.0)
)

var _ptWasHidden: PackedByteArray = PackedByteArray()
var _ptBaseSettled: PackedByteArray = PackedByteArray()
var _ptBaseCustomZero: PackedByteArray = PackedByteArray()
var _ptReticlePlaced: PackedByteArray = PackedByteArray()
var _ptReticleSettled: PackedByteArray = PackedByteArray()

var _wallBodies: Array[StaticBody3D] = []
var _wallTLock: PackedFloat32Array = PackedFloat32Array()
var _wallMinLock: float = INF
var _wallMaxLock: float = -INF
var _wallAllState: int = -1

var _beadTurn: PackedFloat32Array = PackedFloat32Array()
var _beadSideCode: PackedFloat32Array = PackedFloat32Array()
var _beadGlowActive: PackedByteArray = PackedByteArray()

var _strutState: PackedByteArray = PackedByteArray()
var _strutGrowMode: PackedByteArray = PackedByteArray()
var _strutTStart: PackedFloat32Array = PackedFloat32Array()
var _strutTEnd: PackedFloat32Array = PackedFloat32Array()
var _strutGlow: PackedFloat32Array = PackedFloat32Array()
var _strutRole: PackedFloat32Array = PackedFloat32Array()
var _strutSegLen: PackedFloat32Array = PackedFloat32Array()
var _strutLastGlow: PackedFloat32Array = PackedFloat32Array()
var _strutLastFlash: PackedFloat32Array = PackedFloat32Array()
var _strutPA: PackedVector3Array = PackedVector3Array()
var _strutDelta: PackedVector3Array = PackedVector3Array()
var _strutMid: PackedVector3Array = PackedVector3Array()
var _strutXScaled: PackedVector3Array = PackedVector3Array()
var _strutYScaled: PackedVector3Array = PackedVector3Array()
var _strutZAxis: PackedVector3Array = PackedVector3Array()
var _strutFullTransform: Array[Transform3D] = []
var _dimStrutsMinStart: float = INF
var _dimStrutsMaxEnd: float = -INF
var _dimStrutsAllHidden: bool = true
var _dimStrutsAllSettled: bool = false
var _dimStrutsLastBeat: float = -1.0

var _planeState: PackedByteArray = PackedByteArray()
var _planeTStart: PackedFloat32Array = PackedFloat32Array()
var _planeTEnd: PackedFloat32Array = PackedFloat32Array()
var _planeSizeU: PackedFloat32Array = PackedFloat32Array()
var _planeSizeV: PackedFloat32Array = PackedFloat32Array()
var _planeLastU: PackedFloat32Array = PackedFloat32Array()
var _planeLastBeat: PackedFloat32Array = PackedFloat32Array()
var _planeCenter: PackedVector3Array = PackedVector3Array()
var _planeAxisV: PackedVector3Array = PackedVector3Array()
var _planeColU: PackedVector3Array = PackedVector3Array()
var _planeAxisN: PackedVector3Array = PackedVector3Array()
var _planeFullTransform: Array[Transform3D] = []
var _dimPlanesMinStart: float = INF
var _dimPlanesAllHidden: bool = true

var _sparkWasHidden: PackedByteArray = PackedByteArray()
var _sparkIsJewel: PackedByteArray = PackedByteArray()
var _sparkTStart: PackedFloat32Array = PackedFloat32Array()
var _sparkTEnd: PackedFloat32Array = PackedFloat32Array()
var _sparkScale: PackedFloat32Array = PackedFloat32Array()
var _sparkPA: PackedVector3Array = PackedVector3Array()
var _sparkPB: PackedVector3Array = PackedVector3Array()
var _sparkJewelTilt: Basis = Basis.IDENTITY
var _dimSparksMinStart: float = INF
var _dimSparksAllHidden: bool = true

static func hiddenTransform() -> Transform3D:
	return HIDDEN_TRANSFORM

static func smoothStepRange(edge0: float, edge1: float, x: float) -> float:
	if absf(edge1 - edge0) < 0.00001:
		return 1.0 if x >= edge1 else 0.0
	var t: float = clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func build(ownerLevel: Node3D, ownerRoad: Node3D) -> void:
	name = "PointsDimensionStage"
	level = ownerLevel
	road = ownerRoad
	deckY = float(level.plateauHeightAt(DB_TIME)) - 0.5
	resolvePortalAlignment()
	planPointSpecs()
	resolveDatabaseAnchor()
	finalizePointLaunchOrigins()
	buildDatabaseSculpture()
	buildPointColliders()
	planAndBuildPointSetBoundary()
	buildPointVisuals()
	planDimensionArchitecture()
	buildDimensionVisuals()
	updateWorld(0.0, 0.0)

func pointAt(t: float, sideCoord: float, yOffset: float = 0.0) -> Vector3:
	var baseY: float = float(level.plateauHeightAt(t)) - 0.5
	return road.origin + ALONG * (float(road.speed) * t) + SIDE * sideCoord + Vector3.UP * (baseY + yOffset)

func worldToRoadTLat(worldPos: Vector3) -> Vector2:
	var rel: Vector3 = worldPos - road.origin
	var t: float = rel.dot(ALONG) / maxf(float(road.speed), 0.001)
	var lat: float = rel.dot(SIDE)
	return Vector2(t, lat)

func resolvePortalAlignment() -> void:
	var compassShift: float = CompassArc.lateralShiftForRoad(road)
	var roadSpeed: float = float(road.speed)
	portalLeftLat = CompassArc.arcLatAt(COMPASS_HANDOFF_TIME, -1, roadSpeed, compassShift)
	portalRightLat = CompassArc.arcLatAt(COMPASS_HANDOFF_TIME, 1, roadSpeed, compassShift)

func planPointSpecs() -> void:
	pointSpecs.clear()
	var turns: PackedFloat64Array = level.turns
	var pts: Array = level.points
	var startIdx: int = turns.bsearch(POINTS_TURN_START)
	var endIdx: int = turns.bsearch(POINTS_TURN_END)
	var localIdx: int = 0
	for i: int in range(startIdx, endIdx):
		if i + 3 >= pts.size() or i + 2 >= turns.size():
			break
		var tTurn: float = float(turns[i])
		var dt1: float = float(turns[i + 1]) - tTurn
		var dt2: float = float(turns[i + 2]) - float(turns[i + 1])
		var a: Vector3 = pts[i + 1] as Vector3
		var b: Vector3 = pts[i + 2] as Vector3
		var c: Vector3 = pts[i + 3] as Vector3
		var flatA: Vector3 = Vector3(a.x, 0.0, a.z)
		var flatB: Vector3 = Vector3(b.x, 0.0, b.z)
		var flatC: Vector3 = Vector3(c.x, 0.0, c.z)
		var incVec: Vector3 = (flatC - flatB).normalized()
		var outVec: Vector3 = (flatB - flatA).normalized()
		var stepIn: float = ROUTE_SPEED * dt2
		var inMin: float = 1.25
		if tTurn <= 33.10:
			var tapMinIn: float = ROUTE_SPEED * maxf(0.0, dt2 - 0.075)
			inMin = maxf(1.12, minf(tapMinIn + 0.05, maxf(1.14, stepIn - 0.95)))
		var inCenter: float = inMin + POINT_FOOTPRINT * 0.5
		var outCenter: float = -0.10
		var landXZ: Vector3 = flatA + incVec * inCenter + outVec * outCenter
		var tLat: Vector2 = worldToRoadTLat(landXZ)
		var landY: float = float(level.plateauHeightAt(tLat.x)) - 0.5
		var landPos: Vector3 = Vector3(landXZ.x, landY, landXZ.z)
		var sideSign: int = -1 if (i % 2 == 0) else 1
		var tLock: float = tTurn - POINT_LOCK_LEAD
		var tLaunch: float = tLock - POINT_FLIGHT_DUR
		pointSpecs.append({
			"idx": localIdx,
			"turnIndex": i,
			"tTurn": tTurn,
			"dt1": dt1,
			"dt2": dt2,
			"side": sideSign,
			"tRoad": tLat.x,
			"lat": tLat.y,
			"landPos": landPos,
			"tLaunch": tLaunch,
			"tLock": tLock,
			"tier": localIdx % DB_PLATTER_COUNT,
			"launchPos": Vector3.ZERO,
			"peakY": 4.2,
			"flightDist": 10.0,
		})
		localIdx += 1

func resolveDatabaseAnchor() -> void:
	var centerAtDb: float = float(road.valueAt(road.centers, DB_TIME))
	var candidateLat: float = centerAtDb + DB_CENTER_SIDE_OFFSET
	var bestPos: Vector3 = pointAt(DB_TIME, candidateLat, 0.0)
	for _iter: int in range(6):
		var minPtDist: float = 999.0
		for spec: Dictionary in pointSpecs:
			var lp: Vector3 = spec["landPos"] as Vector3
			var d: float = Vector2(bestPos.x - lp.x, bestPos.z - lp.z).length()
			if d < minPtDist:
				minPtDist = d
		var minRouteDist: float = 999.0
		var tProbe: float = 29.4
		while tProbe <= 33.4:
			var rp: Vector3 = level.routePosition(tProbe)
			var dr: float = Vector2(bestPos.x - rp.x, bestPos.z - rp.z).length()
			if dr < minRouteDist:
				minRouteDist = dr
			tProbe += 0.08
		if minPtDist >= DB_MIN_POINT_CLEAR and minRouteDist >= DB_MIN_ROUTE_CLEAR:
			break
		candidateLat += 0.16
		bestPos = pointAt(DB_TIME, candidateLat, 0.0)
	dbLat = candidateLat
	dbAnchor = bestPos

func finalizePointLaunchOrigins() -> void:
	for spec: Dictionary in pointSpecs:
		var tier: int = int(spec["tier"])
		var landPos: Vector3 = spec["landPos"] as Vector3
		var gapY: float = 0.72 + float(tier) * 0.78 + 0.34
		var flatDir: Vector3 = Vector3(landPos.x - dbAnchor.x, 0.0, landPos.z - dbAnchor.z)
		var dist: float = flatDir.length()
		var dirNorm: Vector3 = flatDir.normalized() if dist > 0.01 else (-SIDE)
		var launchPos: Vector3 = dbAnchor + Vector3.UP * gapY + dirNorm * (DB_PLATTER_RADIUS + 0.08)
		spec["launchPos"] = launchPos
		spec["flightDist"] = dist
		spec["peakY"] = clampf(3.0 + dist * 0.135, 3.4, 5.7)

# ==============================================================================
# Procedural Geometry Helpers (SurfaceTool — 0 Textures)
# ==============================================================================

func appendQuad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, uvA: Vector2 = Vector2(0.0, 0.0), uvB: Vector2 = Vector2(1.0, 0.0), uvC: Vector2 = Vector2(1.0, 1.0), uvD: Vector2 = Vector2(0.0, 1.0), uv2Val: Vector2 = Vector2.ZERO) -> void:
	var n: Vector3 = (c - a).cross(b - a)
	var nrm: Vector3 = n.normalized() if n.length_squared() > 0.0000001 else Vector3.UP
	st.set_normal(nrm)
	st.set_color(col); st.set_uv(uvA); st.set_uv2(uv2Val); st.add_vertex(a)
	st.set_color(col); st.set_uv(uvB); st.set_uv2(uv2Val); st.add_vertex(b)
	st.set_color(col); st.set_uv(uvC); st.set_uv2(uv2Val); st.add_vertex(c)
	st.set_color(col); st.set_uv(uvA); st.set_uv2(uv2Val); st.add_vertex(a)
	st.set_color(col); st.set_uv(uvC); st.set_uv2(uv2Val); st.add_vertex(c)
	st.set_color(col); st.set_uv(uvD); st.set_uv2(uv2Val); st.add_vertex(d)

func appendTri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, uvA: Vector2 = Vector2.ZERO, uvB: Vector2 = Vector2(1.0, 0.0), uvC: Vector2 = Vector2(0.5, 1.0), uv2Val: Vector2 = Vector2.ZERO) -> void:
	var n: Vector3 = (c - a).cross(b - a)
	var nrm: Vector3 = n.normalized() if n.length_squared() > 0.0000001 else Vector3.UP
	st.set_normal(nrm)
	st.set_color(col); st.set_uv(uvA); st.set_uv2(uv2Val); st.add_vertex(a)
	st.set_color(col); st.set_uv(uvB); st.set_uv2(uv2Val); st.add_vertex(b)
	st.set_color(col); st.set_uv(uvC); st.set_uv2(uv2Val); st.add_vertex(c)

func appendBox(st: SurfaceTool, center: Vector3, size: Vector3, col: Color, uvTag: Vector2 = Vector2.ZERO, uv2Val: Vector2 = Vector2.ZERO) -> void:
	var h: Vector3 = size * 0.5
	var p000: Vector3 = center + Vector3(-h.x, -h.y, -h.z)
	var p100: Vector3 = center + Vector3(h.x, -h.y, -h.z)
	var p110: Vector3 = center + Vector3(h.x, h.y, -h.z)
	var p010: Vector3 = center + Vector3(-h.x, h.y, -h.z)
	var p001: Vector3 = center + Vector3(-h.x, -h.y, h.z)
	var p101: Vector3 = center + Vector3(h.x, -h.y, h.z)
	var p111: Vector3 = center + Vector3(h.x, h.y, h.z)
	var p011: Vector3 = center + Vector3(-h.x, h.y, h.z)
	appendQuad(st, p010, p110, p111, p011, col, uvTag, uvTag, uvTag, uvTag, uv2Val)
	appendQuad(st, p001, p101, p100, p000, col, uvTag, uvTag, uvTag, uvTag, uv2Val)
	appendQuad(st, p001, p011, p111, p101, col, uvTag, uvTag, uvTag, uvTag, uv2Val)
	appendQuad(st, p100, p110, p010, p000, col, uvTag, uvTag, uvTag, uvTag, uv2Val)
	appendQuad(st, p101, p111, p110, p100, col, uvTag, uvTag, uvTag, uvTag, uv2Val)
	appendQuad(st, p000, p010, p011, p001, col, uvTag, uvTag, uvTag, uvTag, uv2Val)

func appendCylinderFrustum(st: SurfaceTool, center: Vector3, rBottom: float, rTop: float, yBottom: float, yTop: float, segs: int, col: Color, capBottom: bool = true, capTop: bool = true, uvYTag: float = 0.0, uv2Val: Vector2 = Vector2.ZERO) -> void:
	for s: int in range(segs):
		var a0: float = TAU * float(s) / float(segs)
		var a1: float = TAU * float(s + 1) / float(segs)
		var c0: float = cos(a0)
		var s0: float = sin(a0)
		var c1: float = cos(a1)
		var s1: float = sin(a1)
		var b0: Vector3 = center + Vector3(c0 * rBottom, yBottom, s0 * rBottom)
		var b1: Vector3 = center + Vector3(c1 * rBottom, yBottom, s1 * rBottom)
		var t0: Vector3 = center + Vector3(c0 * rTop, yTop, s0 * rTop)
		var t1: Vector3 = center + Vector3(c1 * rTop, yTop, s1 * rTop)
		var u0: float = float(s) / float(segs)
		var u1: float = float(s + 1) / float(segs)
		appendQuad(st, b0, t0, t1, b1, col, Vector2(u0, uvYTag), Vector2(u0, uvYTag), Vector2(u1, uvYTag), Vector2(u1, uvYTag), uv2Val)
		if capTop and rTop > 0.001:
			var topC: Vector3 = center + Vector3(0.0, yTop, 0.0)
			appendTri(st, topC, t1, t0, col, Vector2(0.5, uvYTag), Vector2(u1, uvYTag), Vector2(u0, uvYTag), uv2Val)
		if capBottom and rBottom > 0.001:
			var botC: Vector3 = center + Vector3(0.0, yBottom, 0.0)
			appendTri(st, botC, b0, b1, col, Vector2(0.5, uvYTag), Vector2(u0, uvYTag), Vector2(u1, uvYTag), uv2Val)

func appendAnnulusRing(st: SurfaceTool, center: Vector3, rInner: float, rOuter: float, yBottom: float, yTop: float, segs: int, col: Color, uvYTag: float = 0.0, uv2Val: Vector2 = Vector2.ZERO) -> void:
	for s: int in range(segs):
		var a0: float = TAU * float(s) / float(segs)
		var a1: float = TAU * float(s + 1) / float(segs)
		var c0: float = cos(a0)
		var s0: float = sin(a0)
		var c1: float = cos(a1)
		var s1: float = sin(a1)
		var u0: float = float(s) / float(segs)
		var u1: float = float(s + 1) / float(segs)
		var ib0: Vector3 = center + Vector3(c0 * rInner, yBottom, s0 * rInner)
		var ib1: Vector3 = center + Vector3(c1 * rInner, yBottom, s1 * rInner)
		var it0: Vector3 = center + Vector3(c0 * rInner, yTop, s0 * rInner)
		var it1: Vector3 = center + Vector3(c1 * rInner, yTop, s1 * rInner)
		var ob0: Vector3 = center + Vector3(c0 * rOuter, yBottom, s0 * rOuter)
		var ob1: Vector3 = center + Vector3(c1 * rOuter, yBottom, s1 * rOuter)
		var ot0: Vector3 = center + Vector3(c0 * rOuter, yTop, s0 * rOuter)
		var ot1: Vector3 = center + Vector3(c1 * rOuter, yTop, s1 * rOuter)
		appendQuad(st, it0, it1, ot1, ot0, col, Vector2(u0, uvYTag), Vector2(u1, uvYTag), Vector2(u1, uvYTag), Vector2(u0, uvYTag), uv2Val)
		appendQuad(st, ob0, ot0, ot1, ob1, col, Vector2(u0, uvYTag), Vector2(u0, uvYTag), Vector2(u1, uvYTag), Vector2(u1, uvYTag), uv2Val)
		appendQuad(st, ib1, it1, it0, ib0, col, Vector2(u1, uvYTag), Vector2(u1, uvYTag), Vector2(u0, uvYTag), Vector2(u0, uvYTag), uv2Val)

func buildBeamTransform(pA: Vector3, pB: Vector3, thickX: float, thickY: float) -> Transform3D:
	var delta: Vector3 = pB - pA
	var segLen: float = delta.length()
	if segLen < 0.0005:
		return hiddenTransform()
	var zAxis: Vector3 = delta / segLen
	var refUp: Vector3 = Vector3.UP if absf(zAxis.y) < 0.96 else SIDE
	var xAxis: Vector3 = refUp.cross(zAxis).normalized()
	var yAxis: Vector3 = zAxis.cross(xAxis).normalized()
	var basis: Basis = Basis(xAxis * thickX, yAxis * thickY, zAxis * segLen)
	return Transform3D(basis, (pA + pB) * 0.5)

# ==============================================================================
# 1. Hero Roadside 3D Database Cylinder Sculpture (3 Draw Calls, 0 Textures)
# ==============================================================================

func buildDatabaseSculpture() -> void:
	# DC #1: Static architectural recessed well, 4 corner buttresses, spindle core & top emblem crown
	var stBase: SurfaceTool = SurfaceTool.new()
	stBase.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Recessed dark blueprint well floor & outer brushed brass bezel
	appendCylinderFrustum(stBase, Vector3.ZERO, DB_WELL_RADIUS - 0.14, DB_WELL_RADIUS - 0.14, 0.005, 0.032, 32, COL_OBSIDIAN, false, true, 0.10)
	appendAnnulusRing(stBase, Vector3.ZERO, DB_WELL_RADIUS - 0.14, DB_WELL_RADIUS, 0.005, 0.075, 32, COL_GOLD, 0.45)
	appendAnnulusRing(stBase, Vector3.ZERO, DB_PLATTER_RADIUS + 0.04, DB_PLATTER_RADIUS + 0.12, 0.025, 0.055, 32, COL_SLATE, 0.25)

	# 12 radial brass calibration ticks around the recessed drafting well
	for k: int in range(12):
		var ang: float = TAU * float(k) / 12.0
		var dir: Vector3 = Vector3(cos(ang), 0.0, sin(ang))
		var tanDir: Vector3 = Vector3(-dir.z, 0.0, dir.x)
		var tickLen: float = 0.24 if (k % 3 == 0) else 0.14
		var tickW: float = 0.048 if (k % 3 == 0) else 0.028
		var r0: float = DB_WELL_RADIUS + 0.06
		var r1: float = r0 + tickLen
		var p0: Vector3 = dir * r0 - tanDir * tickW + Vector3.UP * 0.035
		var p1: Vector3 = dir * r1 - tanDir * tickW + Vector3.UP * 0.035
		var p2: Vector3 = dir * r1 + tanDir * tickW + Vector3.UP * 0.035
		var p3: Vector3 = dir * r0 + tanDir * tickW + Vector3.UP * 0.035
		appendQuad(stBase, p0, p1, p2, p3, COL_GOLD, Vector2(0.0, 0.55), Vector2(1.0, 0.55), Vector2(1.0, 0.55), Vector2(0.0, 0.55))

	# Lower manifold ring + central vertical spindle column
	appendCylinderFrustum(stBase, Vector3.ZERO, DB_PLATTER_RADIUS - 0.08, DB_PLATTER_RADIUS - 0.16, 0.03, 0.34, 24, COL_INK, false, true, 0.15)
	appendAnnulusRing(stBase, Vector3.ZERO, DB_PLATTER_RADIUS - 0.18, DB_PLATTER_RADIUS - 0.06, 0.32, 0.39, 24, COL_GOLD, 0.50)
	appendCylinderFrustum(stBase, Vector3.ZERO, 0.58, 0.52, 0.30, 3.56, 16, COL_INK, false, true, 0.20)

	# 4 vertical machined titanium exterior data-spine rails hugging the platter stack
	for q: int in range(4):
		var qAng: float = PI * 0.25 + float(q) * (PI * 0.5)
		var qDir: Vector3 = Vector3(cos(qAng), 0.0, sin(qAng))
		var postPos: Vector3 = qDir * (DB_PLATTER_RADIUS + 0.09)
		appendBox(stBase, postPos + Vector3.UP * 1.88, Vector3(0.11, 3.44, 0.11), COL_INK, Vector2(0.5, 0.20))
		appendBox(stBase, postPos + Vector3.UP * 0.22, Vector3(0.20, 0.36, 0.20), COL_GOLD, Vector2(0.5, 0.52))
		appendBox(stBase, postPos + Vector3.UP * 3.58, Vector3(0.18, 0.14, 0.18), COL_GOLD, Vector2(0.5, 0.52))

	# Crown architectural cap (highly readable from 68-deg overhead C2 blueprint camera!)
	appendCylinderFrustum(stBase, Vector3.ZERO, DB_PLATTER_RADIUS - 0.04, DB_PLATTER_RADIUS - 0.20, 3.44, 3.66, 32, COL_OBSIDIAN, true, true, 0.15)
	appendAnnulusRing(stBase, Vector3.ZERO, DB_PLATTER_RADIUS - 0.26, DB_PLATTER_RADIUS - 0.16, 3.66, 3.74, 32, COL_GOLD, 0.55)
	appendAnnulusRing(stBase, Vector3.ZERO, 0.86, 0.96, 3.66, 3.73, 24, COL_CYAN, 0.88)
	appendCylinderFrustum(stBase, Vector3.ZERO, 0.42, 0.24, 3.66, 3.92, 16, COL_GOLD, false, true, 0.55)
	appendCylinderFrustum(stBase, Vector3.ZERO, 0.22, 0.05, 3.92, 4.18, 12, COL_CYAN, false, true, 0.92)

	dbBaseMat = createDatabaseBodyMaterial()
	dbBaseMesh = MeshInstance3D.new()
	dbBaseMesh.name = "DatabaseBaseMesh"
	dbBaseMesh.mesh = stBase.commit()
	dbBaseMesh.material_override = dbBaseMat
	dbBaseMesh.position = dbAnchor
	dbBaseMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dbBaseMesh.visibility_range_end = 165.0
	add_child(dbBaseMesh)

	# DC #2: 4-Tier Floating Database Platters MultiMesh (individually rotating & pulsing on launch!)
	var platterMesh: ArrayMesh = buildDatabasePlatterMesh()
	var platterMM: MultiMesh = MultiMesh.new()
	platterMM.transform_format = MultiMesh.TRANSFORM_3D
	platterMM.use_colors = true
	platterMM.use_custom_data = true
	platterMM.mesh = platterMesh
	platterMM.instance_count = DB_PLATTER_COUNT
	for pTier: int in range(DB_PLATTER_COUNT):
		platterMM.set_instance_color(pTier, Color.WHITE)
	dbPlattersMM = MultiMeshInstance3D.new()
	dbPlattersMM.name = "DatabasePlattersMM"
	dbPlattersMM.multimesh = platterMM
	dbPlattersMM.material_override = createDatabasePlatterMaterial()
	dbPlattersMM.position = dbAnchor
	dbPlattersMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dbPlattersMM.visibility_range_end = 165.0
	add_child(dbPlattersMM)

	# DC #3: Additive Luminous Platter-Gap Read-Head Rings & Optical Conduit (Wave 7 fog_disabled + length(VERTEX) fade)
	var stGlow: SurfaceTool = SurfaceTool.new()
	stGlow.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tier: int in range(DB_PLATTER_COUNT):
		var gapY: float = 0.72 + float(tier) * 0.78 + 0.34
		var rGlow: float = DB_PLATTER_RADIUS + 0.05
		var halfH: float = 0.095
		var segs: int = 36
		var tierCol: Color = COL_CYAN if (tier % 2 == 0) else COL_GOLD
		for s: int in range(segs):
			var a0: float = TAU * float(s) / float(segs)
			var a1: float = TAU * float(s + 1) / float(segs)
			var p0: Vector3 = Vector3(cos(a0) * rGlow, gapY - halfH, sin(a0) * rGlow)
			var p1: Vector3 = Vector3(cos(a1) * rGlow, gapY - halfH, sin(a1) * rGlow)
			var p2: Vector3 = Vector3(cos(a1) * rGlow, gapY + halfH, sin(a1) * rGlow)
			var p3: Vector3 = Vector3(cos(a0) * rGlow, gapY + halfH, sin(a0) * rGlow)
			var u0: float = float(s) / float(segs)
			var u1: float = float(s + 1) / float(segs)
			appendQuad(stGlow, p0, p3, p2, p1, tierCol, Vector2(u0, 0.0), Vector2(u0, 1.0), Vector2(u1, 1.0), Vector2(u1, 0.0), Vector2(float(tier), 0.0))
	# Top telemetry halo ring above the crown
	var topR: float = 1.24
	var topY: float = 3.75
	for s: int in range(36):
		var a0: float = TAU * float(s) / 36.0
		var a1: float = TAU * float(s + 1) / 36.0
		var u0: float = float(s) / 36.0
		var u1: float = float(s + 1) / 36.0
		var i0: Vector3 = Vector3(cos(a0) * (topR - 0.12), topY, sin(a0) * (topR - 0.12))
		var i1: Vector3 = Vector3(cos(a1) * (topR - 0.12), topY, sin(a1) * (topR - 0.12))
		var o0: Vector3 = Vector3(cos(a0) * (topR + 0.12), topY, sin(a0) * (topR + 0.12))
		var o1: Vector3 = Vector3(cos(a1) * (topR + 0.12), topY, sin(a1) * (topR + 0.12))
		appendQuad(stGlow, i0, o0, o1, i1, COL_CYAN, Vector2(u0, 0.0), Vector2(u0, 1.0), Vector2(u1, 1.0), Vector2(u1, 0.0), Vector2(4.0, 1.0))

	dbGlowMat = createDatabaseGlowMaterial()
	dbGlowMesh = MeshInstance3D.new()
	dbGlowMesh.name = "DatabaseGlowMesh"
	dbGlowMesh.mesh = stGlow.commit()
	dbGlowMesh.material_override = dbGlowMat
	dbGlowMesh.position = dbAnchor
	dbGlowMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dbGlowMesh.visibility_range_end = 165.0
	add_child(dbGlowMesh)

func buildDatabasePlatterMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var halfH: float = DB_PLATTER_HEIGHT * 0.5
	var r: float = DB_PLATTER_RADIUS
	# Lower brass chamfer lip
	appendCylinderFrustum(st, Vector3.ZERO, r - 0.09, r, -halfH, -halfH + 0.07, 32, COL_GOLD, true, false, 0.52)
	# Main machined obsidian-navy platter drum
	appendCylinderFrustum(st, Vector3.ZERO, r, r, -halfH + 0.07, halfH - 0.07, 32, COL_OBSIDIAN, false, false, 0.12)
	# Equatorial recessed glowing data groove ring (marked uv.y >= 0.85)
	appendCylinderFrustum(st, Vector3.ZERO, r + 0.014, r + 0.014, -0.045, 0.045, 32, COL_PEARL, false, false, 0.90)
	# Upper brass chamfer lip & flat brushed top cap
	appendCylinderFrustum(st, Vector3.ZERO, r, r - 0.09, halfH - 0.07, halfH, 32, COL_GOLD, false, true, 0.52)
	# Top radial read-arm bar baked onto the rotating platter
	appendBox(st, Vector3(r * 0.45, halfH + 0.02, 0.0), Vector3(r * 0.72, 0.036, 0.085), COL_GOLD, Vector2(0.5, 0.55))
	appendBox(st, Vector3(r * 0.82, halfH + 0.025, 0.0), Vector3(0.14, 0.045, 0.14), COL_CYAN, Vector2(0.5, 0.92))
	return st.commit()

func createDatabaseBodyMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WEMShared.getSharedLitVColShader()
	mat.set_shader_parameter(&"uMode", WEMShared.LIT_DB_BASE)
	return mat

func createDatabasePlatterMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WEMShared.getSharedLitVColShader()
	mat.set_shader_parameter(&"uMode", WEMShared.LIT_DB_PLATTER)
	return mat

func createDatabaseGlowMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WEMShared.getSharedUnshadedAddShader()
	mat.set_shader_parameter(&"uMode", WEMShared.ADD_DB_GLOW)
	return mat

# ==============================================================================
# 2. 16 Flying 3D Geometric Points — Direct Layer-3 Physical Obstacles (4 DCs)
# ==============================================================================

func buildPointColliders() -> void:
	pointColliders.clear()
	for spec: Dictionary in pointSpecs:
		var idx: int = int(spec["idx"])
		var landPos: Vector3 = spec["landPos"] as Vector3
		var bodyNode: StaticBody3D = StaticBody3D.new()
		bodyNode.name = "PointObstacle_%02d" % idx
		bodyNode.position = landPos
		bodyNode.collision_layer = 0
		bodyNode.collision_mask = 0
		var boxShape: BoxShape3D = BoxShape3D.new()
		boxShape.size = Vector3(POINT_FOOTPRINT, POINT_COLLIDER_HEIGHT, POINT_FOOTPRINT)
		var colShape: CollisionShape3D = CollisionShape3D.new()
		colShape.name = "Hull"
		colShape.shape = boxShape
		colShape.position.y = POINT_COLLIDER_HEIGHT * 0.5
		bodyNode.add_child(colShape)
		add_child(bodyNode)
		pointColliders.append(bodyNode)
		road.obstacleBodies.append(bodyNode)

func buildPointVisuals() -> void:
	var count: int = pointSpecs.size()
	if count <= 0:
		return

	# DC #4: Chamfered Octagonal Obsidian+Brass Anchor Plinths MultiMesh
	var baseMM: MultiMesh = MultiMesh.new()
	baseMM.transform_format = MultiMesh.TRANSFORM_3D
	baseMM.use_colors = true
	baseMM.use_custom_data = true
	baseMM.mesh = buildPointAnchorMesh()
	baseMM.instance_count = count
	pointBasesMM = MultiMeshInstance3D.new()
	pointBasesMM.name = "PointAnchorBasesMM"
	pointBasesMM.multimesh = baseMM
	pointBasesMM.material_override = createPointAnchorMaterial()
	pointBasesMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pointBasesMM.visibility_range_end = 155.0
	pointBasesMM.visible = false
	add_child(pointBasesMM)

	# DC #5: Faceted Luminous Crystal Octahedron Cores MultiMesh
	var crystalMM: MultiMesh = MultiMesh.new()
	crystalMM.transform_format = MultiMesh.TRANSFORM_3D
	crystalMM.use_colors = true
	crystalMM.use_custom_data = true
	crystalMM.mesh = buildPointCrystalMesh()
	crystalMM.instance_count = count
	pointCrystalsMM = MultiMeshInstance3D.new()
	pointCrystalsMM.name = "PointCrystalCoresMM"
	pointCrystalsMM.multimesh = crystalMM
	pointCrystalsMM.material_override = createPointCrystalMaterial()
	pointCrystalsMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pointCrystalsMM.visibility_range_end = 155.0
	pointCrystalsMM.visible = false
	add_child(pointCrystalsMM)

	# DC #6: Ground Target Reticles & Impact Shockwave Rings MultiMesh (1 DC for all 16!)
	var reticleMM: MultiMesh = MultiMesh.new()
	reticleMM.transform_format = MultiMesh.TRANSFORM_3D
	reticleMM.use_colors = true
	reticleMM.use_custom_data = true
	reticleMM.mesh = buildUnitGroundQuad(1.92)
	reticleMM.instance_count = count
	pointReticlesMat = createPointReticleMaterial()
	pointReticlesMM = MultiMeshInstance3D.new()
	pointReticlesMM.name = "PointTargetReticlesMM"
	pointReticlesMM.multimesh = reticleMM
	pointReticlesMM.material_override = pointReticlesMat
	pointReticlesMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pointReticlesMM.visibility_range_end = 150.0
	pointReticlesMM.visible = false
	add_child(pointReticlesMM)

	_ptWasHidden.resize(count)
	_ptWasHidden.fill(1)
	_ptBaseSettled.resize(count)
	_ptBaseSettled.fill(0)
	_ptBaseCustomZero.resize(count)
	_ptBaseCustomZero.fill(0)
	_ptReticlePlaced.resize(count)
	_ptReticlePlaced.fill(0)
	_ptReticleSettled.resize(count)
	_ptReticleSettled.fill(0)
	for i: int in range(count):
		var pSideCode: float = 0.0 if int(pointSpecs[i]["side"]) < 0 else 1.0
		baseMM.set_instance_transform(i, HIDDEN_TRANSFORM)
		baseMM.set_instance_color(i, Color.WHITE)
		crystalMM.set_instance_transform(i, HIDDEN_TRANSFORM)
		crystalMM.set_instance_color(i, Color.WHITE)
		reticleMM.set_instance_transform(i, HIDDEN_TRANSFORM)
		reticleMM.set_instance_color(i, Color.WHITE)
		reticleMM.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, pSideCode))

	# DC #7: Batched Parabolic Flight Comet-Trail Ribbons (1 DC, pure GPU songTime evaluation!)
	pointTrailsMat = createPointTrailMaterial()
	pointTrailsMesh = MeshInstance3D.new()
	pointTrailsMesh.name = "PointFlightTrailsMesh"
	pointTrailsMesh.mesh = buildPointTrailsMesh()
	pointTrailsMesh.material_override = pointTrailsMat
	pointTrailsMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pointTrailsMesh.visibility_range_end = 155.0
	add_child(pointTrailsMesh)

	# DC #7B: Batched Secondary Point-Set Boundary Beads (1 DC, calmly stationary on blueprint floor!)
	var beadCount: int = secondaryBeads.size()
	_beadTurn.resize(beadCount)
	_beadSideCode.resize(beadCount)
	_beadGlowActive.resize(beadCount)
	_beadGlowActive.fill(0)
	if beadCount > 0:
		var beadMM: MultiMesh = MultiMesh.new()
		beadMM.transform_format = MultiMesh.TRANSFORM_3D
		beadMM.use_colors = true
		beadMM.use_custom_data = true
		beadMM.mesh = buildSecondaryBeadMesh()
		beadMM.instance_count = beadCount
		for bIdx: int in range(beadCount):
			var bSpec: Dictionary = secondaryBeads[bIdx]
			var bLand: Vector3 = bSpec["landPos"] as Vector3
			var bSideCode: float = 0.0 if int(bSpec["side"]) < 0 else 1.0
			_beadTurn[bIdx] = float(bSpec["tTurn"])
			_beadSideCode[bIdx] = bSideCode
			beadMM.set_instance_transform(bIdx, Transform3D(Basis.IDENTITY, bLand))
			beadMM.set_instance_color(bIdx, Color.WHITE)
			beadMM.set_instance_custom_data(bIdx, Color(bSideCode, 0.0, 0.0, 0.0))
		secondaryBeadsMM = MultiMeshInstance3D.new()
		secondaryBeadsMM.name = "SecondaryPointBeadsMM"
		secondaryBeadsMM.multimesh = beadMM
		secondaryBeadsMM.material_override = createSecondaryBeadMaterial()
		secondaryBeadsMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		secondaryBeadsMM.visibility_range_end = 155.0
		add_child(secondaryBeadsMM)

	# Cache flat boundary wall arrays for O(1) settled-state skips
	var wallCount: int = boundaryWalls.size()
	_wallBodies.clear()
	_wallTLock.resize(wallCount)
	_wallMinLock = INF
	_wallMaxLock = -INF
	_wallAllState = 0
	for wIdx: int in range(wallCount):
		var wEntry: Dictionary = boundaryWalls[wIdx]
		var wBody: StaticBody3D = wEntry["body"] as StaticBody3D
		var wLock: float = float(wEntry["tLock"])
		_wallBodies.append(wBody)
		_wallTLock[wIdx] = wLock
		if wLock < _wallMinLock:
			_wallMinLock = wLock
		if wLock > _wallMaxLock:
			_wallMaxLock = wLock

func planAndBuildPointSetBoundary() -> void:
	secondaryBeads.clear()
	boundaryWalls.clear()
	var entryRouteLat: float = float(road.call("lateral", 29.41))
	var leftNodes: Array[Dictionary] = []
	var rightNodes: Array[Dictionary] = []
	# Bridge0 exit lip flares -> entry shoulders -> all 16 Hero Points -> 33.48s CompassArc threshold
	leftNodes.append({"pos": pointAt(29.41, entryRouteLat - 1.98, 0.0), "tLock": 28.82, "tTurn": 29.41})
	leftNodes.append({"pos": pointAt(29.48, entryRouteLat - 2.60, 0.0), "tLock": 28.86, "tTurn": 29.48})
	rightNodes.append({"pos": pointAt(29.41, entryRouteLat + 1.98, 0.0), "tLock": 28.82, "tTurn": 29.41})
	rightNodes.append({"pos": pointAt(29.50, entryRouteLat + 3.12, 0.0), "tLock": 28.88, "tTurn": 29.50})
	for spec: Dictionary in pointSpecs:
		var sideSign: int = int(spec["side"])
		var outShift: Vector3 = SIDE * (float(sideSign) * 0.14)
		var entry: Dictionary = {
			"pos": (spec["landPos"] as Vector3) + outShift,
			"tLock": float(spec["tLock"]),
			"tTurn": float(spec["tTurn"]),
		}
		if sideSign < 0:
			leftNodes.append(entry)
		else:
			rightNodes.append(entry)
	leftNodes.append({"pos": pointAt(COMPASS_HANDOFF_TIME, portalLeftLat, 0.0), "tLock": 32.56, "tTurn": COMPASS_HANDOFF_TIME})
	rightNodes.append({"pos": pointAt(COMPASS_HANDOFF_TIME, portalRightLat, 0.0), "tLock": 32.56, "tTurn": COMPASS_HANDOFF_TIME})

	var wallIdx: int = 0
	var beadIdx: int = 0
	for pairData: Array in [[-1, leftNodes], [1, rightNodes]]:
		var sideSign: int = int(pairData[0])
		var nodes: Array = pairData[1] as Array
		for k: int in range(nodes.size() - 1):
			var nA: Dictionary = nodes[k] as Dictionary
			var nB: Dictionary = nodes[k + 1] as Dictionary
			var pA: Vector3 = nA["pos"] as Vector3
			var pB: Vector3 = nB["pos"] as Vector3
			var delta: Vector3 = Vector3(pB.x - pA.x, 0.0, pB.z - pA.z)
			var segLen: float = delta.length()
			if segLen < 0.08:
				continue
			var lockA: float = float(nA["tLock"])
			var lockB: float = float(nB["tLock"])
			var turnA: float = float(nA["tTurn"])
			var turnB: float = float(nB["tTurn"])
			var segLock: float = minf(lockA, lockB)

			# Watertight Layer-3 corridor wall collider seated directly under the dotted point-set beads
			var zDir: Vector3 = delta / segLen
			var xDir: Vector3 = Vector3.UP.cross(zDir).normalized()
			var midPos: Vector3 = (pA + pB) * 0.5
			var wallBody: StaticBody3D = StaticBody3D.new()
			wallBody.name = "PointBoundaryWall_%02d" % wallIdx
			wallBody.transform = Transform3D(Basis(xDir, Vector3.UP, zDir), midPos)
			wallBody.collision_layer = 0
			wallBody.collision_mask = 0
			var box: BoxShape3D = BoxShape3D.new()
			box.size = Vector3(0.48, 1.24, segLen + 0.20)
			var shapeNode: CollisionShape3D = CollisionShape3D.new()
			shapeNode.name = "WallHull"
			shapeNode.shape = box
			shapeNode.position.y = 0.62
			wallBody.add_child(shapeNode)
			add_child(wallBody)
			road.obstacleBodies.append(wallBody)
			boundaryWalls.append({"body": wallBody, "tLock": segLock})
			wallIdx += 1

			# Populate crisp miniature Secondary Point-Set Beads evenly spaced (~0.92m) calmly seated on the deck
			var countBeads: int = maxi(1, roundi(segLen / 0.92) - 1)
			for bIdx: int in range(1, countBeads + 1):
				var frac: float = float(bIdx) / float(countBeads + 1)
				var bPos: Vector3 = pA.lerp(pB, frac)
				var bTurn: float = lerpf(turnA, turnB, frac)
				secondaryBeads.append({
					"side": sideSign,
					"landPos": bPos,
					"tTurn": bTurn,
				})
				beadIdx += 1

func buildSecondaryBeadMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Compact miniature chamfered octagonal obsidian plinth + brass rim + faceted crystal gem (~0.55x Hero Point)
	appendCylinderFrustum(st, Vector3.ZERO, 0.30, 0.27, 0.0, 0.19, 8, COL_OBSIDIAN, true, true, 0.12)
	appendCylinderFrustum(st, Vector3.ZERO, 0.285, 0.23, 0.19, 0.26, 8, COL_GOLD, false, true, 0.52)
	var eqR: float = 0.22
	var midY: float = 0.44
	var topP: Vector3 = Vector3(0.0, 0.70, 0.0)
	var botP: Vector3 = Vector3(0.0, 0.22, 0.0)
	var ring: Array[Vector3] = [
		Vector3(eqR, midY, 0.0),
		Vector3(0.0, midY, eqR),
		Vector3(-eqR, midY, 0.0),
		Vector3(0.0, midY, -eqR),
	]
	for k: int in range(4):
		var pA: Vector3 = ring[k]
		var pB: Vector3 = ring[(k + 1) % 4]
		appendTri(st, topP, pB, pA, COL_PEARL, Vector2(0.5, 0.90), Vector2(1.0, 0.90), Vector2(0.0, 0.90))
		appendTri(st, botP, pA, pB, COL_PEARL, Vector2(0.5, 0.90), Vector2(0.0, 0.90), Vector2(1.0, 0.90))
	return st.commit()

func createSecondaryBeadMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WEMShared.getSharedLitVColShader()
	mat.set_shader_parameter(&"uMode", WEMShared.LIT_SECONDARY_BEAD)
	return mat

func buildPointAnchorMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Compact chamfered octagonal obsidian anchor plinth (1.08m across, 0.40m tall)
	appendCylinderFrustum(st, Vector3.ZERO, 0.56, 0.52, 0.0, 0.28, 8, COL_OBSIDIAN, true, true, 0.12)
	# Glowing side-coded collar band (uv.y = 0.90 -> replaced by coral/cyan in shader)
	appendCylinderFrustum(st, Vector3.ZERO, 0.545, 0.545, 0.12, 0.21, 8, COL_PEARL, false, false, 0.90)
	# Brushed brass bevel collar & crystal socket bezel
	appendCylinderFrustum(st, Vector3.ZERO, 0.52, 0.42, 0.28, 0.38, 8, COL_GOLD, false, true, 0.52)
	appendAnnulusRing(st, Vector3.ZERO, 0.22, 0.34, 0.38, 0.43, 8, COL_INK, 0.15)
	# 4 small precision corner clamp lugs (axis-aligned for architectural clarity)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			appendBox(st, Vector3(sx * 0.43, 0.14, sz * 0.43), Vector3(0.14, 0.24, 0.14), COL_INK, Vector2(0.5, 0.18))
			appendBox(st, Vector3(sx * 0.43, 0.28, sz * 0.43), Vector3(0.11, 0.05, 0.11), COL_GOLD, Vector2(0.5, 0.52))
	return st.commit()

func buildPointCrystalMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Faceted octahedral 3D geometric "point" crystal centered at y = 0 (total height 0.96m, width 0.76m)
	var eqR: float = 0.38
	var halfH: float = 0.48
	var topP: Vector3 = Vector3(0.0, halfH, 0.0)
	var botP: Vector3 = Vector3(0.0, -halfH, 0.0)
	var ring: Array[Vector3] = [
		Vector3(eqR, 0.0, 0.0),
		Vector3(0.0, 0.0, eqR),
		Vector3(-eqR, 0.0, 0.0),
		Vector3(0.0, 0.0, -eqR),
	]
	for k: int in range(4):
		var pA: Vector3 = ring[k]
		var pB: Vector3 = ring[(k + 1) % 4]
		appendTri(st, topP, pB, pA, COL_PEARL, Vector2(0.5, 0.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0))
		appendTri(st, botP, pA, pB, COL_PEARL, Vector2(0.5, 0.0), Vector2(0.0, 0.0), Vector2(1.0, 0.0))
	# Crisp horizontal brass equatorial belt frame around crystal
	appendAnnulusRing(st, Vector3.ZERO, eqR + 0.02, eqR + 0.075, -0.028, 0.028, 4, COL_GOLD, 0.55)
	return st.commit()

func buildUnitGroundQuad(quadSize: float) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h: float = quadSize * 0.5
	appendQuad(
		st,
		Vector3(-h, 0.0, -h),
		Vector3(h, 0.0, -h),
		Vector3(h, 0.0, h),
		Vector3(-h, 0.0, h),
		Color.WHITE,
		Vector2(0.0, 0.0),
		Vector2(1.0, 0.0),
		Vector2(1.0, 1.0),
		Vector2(0.0, 1.0)
	)
	return st.commit()

func evalFlightPos(spec: Dictionary, u: float) -> Vector3:
	var launchPos: Vector3 = spec["launchPos"] as Vector3
	var landPos: Vector3 = spec["landPos"] as Vector3
	var peakY: float = float(spec["peakY"])
	var pH: float = u * u * (3.0 - 2.0 * u)
	var flatPos: Vector3 = launchPos.lerp(landPos, pH)
	var arcY: float = 4.0 * peakY * pH * (1.0 - pH)
	return Vector3(flatPos.x, flatPos.y + arcY, flatPos.z)

func buildPointTrailsMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for spec: Dictionary in pointSpecs:
		var sideSign: int = int(spec["side"])
		var tLaunch: float = float(spec["tLaunch"])
		var tLock: float = float(spec["tLock"])
		var col: Color = COL_CORAL if sideSign < 0 else COL_CYAN
		var ribbonHalfW: float = 0.125
		for s: int in range(TRAIL_SEGMENTS):
			var u0: float = float(s) / float(TRAIL_SEGMENTS)
			var u1: float = float(s + 1) / float(TRAIL_SEGMENTS)
			var p0: Vector3 = evalFlightPos(spec, u0) + Vector3.UP * 0.45
			var p1: Vector3 = evalFlightPos(spec, u1) + Vector3.UP * 0.45
			var tang: Vector3 = (p1 - p0).normalized()
			var sideVec: Vector3 = tang.cross(Vector3.UP)
			if sideVec.length_squared() < 0.001:
				sideVec = SIDE
			else:
				sideVec = sideVec.normalized()
			var w0: float = ribbonHalfW * (0.45 + 0.55 * sin(u0 * PI))
			var w1: float = ribbonHalfW * (0.45 + 0.55 * sin(u1 * PI))
			# Horizontal ribbon + perpendicular vertical fin so visible from both 68-deg overhead and side angles
			appendQuad(
				st,
				p0 - sideVec * w0,
				p1 - sideVec * w1,
				p1 + sideVec * w1,
				p0 + sideVec * w0,
				col,
				Vector2(u0, 0.0),
				Vector2(u1, 0.0),
				Vector2(u1, 1.0),
				Vector2(u0, 1.0),
				Vector2(tLaunch, tLock)
			)
			var upVec: Vector3 = sideVec.cross(tang).normalized()
			appendQuad(
				st,
				p0 - upVec * w0,
				p1 - upVec * w1,
				p1 + upVec * w1,
				p0 + upVec * w0,
				col,
				Vector2(u0, 0.0),
				Vector2(u1, 0.0),
				Vector2(u1, 1.0),
				Vector2(u0, 1.0),
				Vector2(tLaunch, tLock)
			)
	return st.commit()

func createPointAnchorMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WEMShared.getSharedLitVColShader()
	mat.set_shader_parameter(&"uMode", WEMShared.LIT_POINT_ANCHOR)
	return mat

func createPointCrystalMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WEMShared.getSharedLitVColShader()
	mat.set_shader_parameter(&"uMode", WEMShared.LIT_POINT_CRYSTAL)
	return mat

func createPointReticleMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WEMShared.getSharedUnshadedMixShader()
	mat.set_shader_parameter(&"uMode", WEMShared.MIX_POINT_RETICLE)
	return mat

func createPointTrailMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WEMShared.getSharedUnshadedMixShader()
	mat.set_shader_parameter(&"uMode", WEMShared.MIX_POINT_TRAIL)
	return mat

# ==============================================================================
# 3. "Then I will give you my DIMENSION" — 0D -> 1D -> 2D -> 3D Expansion (3 DCs)
# ==============================================================================

func addStrut(pA: Vector3, pB: Vector3, thick: float, col: Color, tStart: float, tEnd: float, growMode: int, glowLevel: float = 0.65, roleCode: float = 0.0) -> void:
	dimensionStruts.append({
		"pA": pA,
		"pB": pB,
		"thick": thick,
		"col": col,
		"tStart": tStart,
		"tEnd": tEnd,
		"growMode": growMode,
		"glow": glowLevel,
		"role": roleCode,
	})

func addPlane(center: Vector3, axisU: Vector3, axisV: Vector3, sizeU: float, sizeV: float, col: Color, tStart: float, tEnd: float, isFloor: bool = false) -> void:
	dimensionPlanes.append({
		"center": center,
		"axisU": axisU.normalized(),
		"axisV": axisV.normalized(),
		"sizeU": sizeU,
		"sizeV": sizeV,
		"col": col,
		"tStart": tStart,
		"tEnd": tEnd,
		"isFloor": isFloor,
	})

func addSpark(pA: Vector3, pB: Vector3, col: Color, tStart: float, tEnd: float, baseScale: float = 0.24, isPortalJewel: bool = false) -> void:
	dimensionSparks.append({
		"pA": pA,
		"pB": pB,
		"col": col,
		"tStart": tStart,
		"tEnd": tEnd,
		"scale": baseScale,
		"isPortalJewel": isPortalJewel,
	})

func planDimensionArchitecture() -> void:
	dimensionStruts.clear()
	dimensionPlanes.clear()
	dimensionSparks.clear()

	# Gather landed 0D points by side starting from tTurn >= 30.80s (i=79..89)
	var leftPts: Array[Dictionary] = []
	var rightPts: Array[Dictionary] = []
	for spec: Dictionary in pointSpecs:
		if float(spec["tTurn"]) < 30.80:
			continue
		if int(spec["side"]) < 0:
			leftPts.append(spec)
		else:
			rightPts.append(spec)

	var portalLBase: Vector3 = pointAt(PORTAL_END_TIME, portalLeftLat, 0.0)
	var portalRBase: Vector3 = pointAt(PORTAL_END_TIME, portalRightLat, 0.0)

	# --------------------------------------------------------------------------
	# Stage 1 (0D -> 1D, "Then I will", 31.35..32.65s): Luminous 1D Coordinate Axes
	# --------------------------------------------------------------------------
	for sideGroup: Array[Dictionary] in [leftPts, rightPts]:
		if sideGroup.is_empty():
			continue
		var sideSign: int = int(sideGroup[0]["side"])
		var outDir: Vector3 = SIDE * float(sideSign)
		var sideCol: Color = COL_CORAL if sideSign < 0 else COL_CYAN
		var railY: float = 0.34

		for k: int in range(sideGroup.size()):
			var curSpec: Dictionary = sideGroup[k]
			var pCur: Vector3 = (curSpec["landPos"] as Vector3) + Vector3.UP * railY
			var tCurTurn: float = float(curSpec["tTurn"])
			var hasNext: bool = (k + 1 < sideGroup.size())
			var pNext: Vector3 = ((sideGroup[k + 1]["landPos"] as Vector3) if hasNext else (portalLBase if sideSign < 0 else portalRBase)) + Vector3.UP * railY
			var tNextLock: float = float(sideGroup[k + 1]["tLock"]) if hasNext else 32.56
			var t1DStart: float = maxf(31.26, minf(tNextLock, tCurTurn - 0.16))
			var t1DEnd: float = t1DStart + 0.30

			# 1D primary vector rail connecting adjacent landed 0D points
			addStrut(pCur, pNext, 0.115, sideCol, t1DStart, t1DEnd, 0, 0.24, 1.0)
			addSpark(pCur, pNext, sideCol, t1DStart, t1DEnd, 0.28, false)

			# Outward 1D orthogonal coordinate projection stub & brass tick bar
			if tCurTurn >= 31.30:
				var stubLen: float = 2.05 if tCurTurn < 32.85 else 1.45
				var stubStart: float = maxf(31.34, float(curSpec["tLock"]) + 0.04)
				var pOut: Vector3 = pCur + outDir * stubLen
				addStrut(pCur + outDir * 0.48, pOut, 0.082, COL_INK, stubStart, stubStart + 0.24, 0, 0.06, 0.0)
				addStrut(pOut - ALONG * 0.36, pOut + ALONG * 0.36, 0.078, sideCol, stubStart + 0.14, stubStart + 0.32, 1, 0.22, 1.0)

			# ------------------------------------------------------------------
			# Stage 2 (1D -> 2D, "give you my", 31.85..32.68s): 2D Drafting Planes
			# ------------------------------------------------------------------
			if tCurTurn >= 31.32:
				var is3DBay: bool = tCurTurn >= 32.25
				var bayH: float = 3.25 if is3DBay else 2.25
				var bayDepth: float = 1.55 if (not hasNext) else 2.15
				var t2DStart: float = clampf(t1DEnd + 0.06, 31.78, 32.55)
				var t2DEnd: float = t2DStart + 0.34
				var bA: Vector3 = pCur + outDir * 0.52
				var bB: Vector3 = pNext + outDir * 0.52
				var tA: Vector3 = bA + Vector3.UP * bayH
				var tB: Vector3 = bB + Vector3.UP * bayH
				var segVec: Vector3 = bB - bA
				var segLen: float = segVec.length()

				# Vertical 2D coordinate elevation frame (2 stanchions + upper rail + translucent grid plane)
				addStrut(bA, tA, 0.105, COL_INK, t2DStart, t2DEnd, 0, 0.04, 0.0)
				addStrut(bB, tB, 0.105, COL_INK, t2DStart + 0.04, t2DEnd + 0.04, 0, 0.04, 0.0)
				addStrut(tA, tB, 0.115, sideCol, t2DStart + 0.10, t2DEnd + 0.12, 0, 0.24, 1.0)
				if segLen > 0.3:
					addPlane(
						(bA + bB + tA + tB) * 0.25,
						segVec,
						Vector3.UP,
						segLen - 0.12,
						bayH - 0.12,
						sideCol,
						t2DStart + 0.06,
						t2DEnd + 0.10,
						false
					)
					# Horizontal 2D drafting blueprint projection plane on the deck (ultra readable from C2 overhead!)
					var flA: Vector3 = Vector3(bA.x, deckY + 0.045, bA.z)
					var flB: Vector3 = Vector3(bB.x, deckY + 0.045, bB.z)
					addPlane(
						(flA + flB) * 0.5 + outDir * (bayDepth * 0.5),
						segVec,
						outDir,
						segLen - 0.08,
						bayDepth - 0.08,
						sideCol,
						t2DStart,
						t2DEnd,
						true
					)

				# --------------------------------------------------------------
				# Stage 3 (2D -> 3D, "DI-MEN-SION", 32.55..33.46s): Hollow 3D Cubes!
				# --------------------------------------------------------------
				if is3DBay:
					var t3DStart: float = maxf(32.36, t2DEnd - 0.06)
					var t3DEnd: float = t3DStart + 0.36
					var obA: Vector3 = bA + outDir * bayDepth
					var obB: Vector3 = bB + outDir * bayDepth
					var otA: Vector3 = tA + outDir * bayDepth
					var otB: Vector3 = tB + outDir * bayDepth

					# Extrude 3rd dimension depth bars + outer back frame -> complete hollow 3D wireframe box
					addStrut(bA, obA, 0.095, COL_GOLD, t3DStart, t3DEnd, 0, 0.14, 0.5)
					addStrut(bB, obB, 0.095, COL_GOLD, t3DStart, t3DEnd, 0, 0.14, 0.5)
					addStrut(tA, otA, 0.105, sideCol, t3DStart + 0.04, t3DEnd + 0.04, 0, 0.24, 1.0)
					addStrut(tB, otB, 0.105, sideCol, t3DStart + 0.04, t3DEnd + 0.04, 0, 0.24, 1.0)
					addStrut(obA, obB, 0.105, COL_INK, t3DStart + 0.08, t3DEnd + 0.08, 0, 0.04, 0.0)
					addStrut(obA, otA, 0.108, COL_INK, t3DStart + 0.06, t3DEnd + 0.08, 0, 0.04, 0.0)
					addStrut(obB, otB, 0.108, COL_INK, t3DStart + 0.08, t3DEnd + 0.10, 0, 0.04, 0.0)
					addStrut(otA, otB, 0.115, COL_GOLD, t3DStart + 0.10, t3DEnd + 0.12, 0, 0.16, 0.5)

					# Nested floating inner luminous tesseract wireframe sub-cube suspended inside each 3D bay!
					var boxCenter: Vector3 = (bA + bB + otA + otB) * 0.25
					var segAxis: Vector3 = segVec.normalized()
					var innerHalfS: float = minf(segLen * 0.28, 0.85)
					var innerHalfD: float = bayDepth * 0.26
					var innerHalfH: float = bayH * 0.26
					var cVerts: Array[Vector3] = []
					for isg: float in [-1.0, 1.0]:
						for idp: float in [-1.0, 1.0]:
							for iht: float in [-1.0, 1.0]:
								cVerts.append(boxCenter + segAxis * (isg * innerHalfS) + outDir * (idp * innerHalfD) + Vector3.UP * (iht * innerHalfH))
					var cubeEdges: Array[Vector2i] = [
						Vector2i(0, 1), Vector2i(2, 3), Vector2i(4, 5), Vector2i(6, 7),
						Vector2i(0, 2), Vector2i(1, 3), Vector2i(4, 6), Vector2i(5, 7),
						Vector2i(0, 4), Vector2i(1, 5), Vector2i(2, 6), Vector2i(3, 7),
					]
					for edgePair: Vector2i in cubeEdges:
						addStrut(cVerts[edgePair.x], cVerts[edgePair.y], 0.070, sideCol, t3DStart + 0.14, t3DEnd + 0.18, 1, 0.30, 1.0)
					# Top translucent 3D cap grid slice
					if segLen > 0.3:
						addPlane(
							(tA + tB + otA + otB) * 0.25,
							segVec,
							outDir,
							segLen - 0.14,
							bayDepth - 0.14,
							COL_GOLD,
							t3DStart + 0.12,
							t3DEnd + 0.16,
							true
						)

	# --------------------------------------------------------------------------
	# Stage 3 Finale: Twin Monumental Overhead 3D Wireframe Dimension Portals!
	# High overhead clearance (y >= 4.0m) -> 100% unobstructed view of player route
	# --------------------------------------------------------------------------
	buildOverheadDimensionPortal(PORTAL_MID_TIME, portalLeftLat + 0.75, portalRightLat + 0.85, 4.10, 5.25, 0.62, 32.32, 32.78, false)
	buildOverheadDimensionPortal(PORTAL_END_TIME, portalLeftLat, portalRightLat, 4.45, 5.55, 0.56, 32.62, 33.14, true)

func buildOverheadDimensionPortal(tPortal: float, latL: float, latR: float, clearH: float, crownH: float, depthAlong: float, tStart: float, tEnd: float, isThreshold: bool) -> void:
	var halfD: float = depthAlong * 0.5
	var pL0: Vector3 = pointAt(tPortal, latL, 0.0) - ALONG * halfD
	var pL1: Vector3 = pointAt(tPortal, latL, 0.0) + ALONG * halfD
	var pR0: Vector3 = pointAt(tPortal, latR, 0.0) - ALONG * halfD
	var pR1: Vector3 = pointAt(tPortal, latR, 0.0) + ALONG * halfD

	var colThick: float = 0.19 if isThreshold else 0.165
	var beamThick: float = 0.155 if isThreshold else 0.135
	var accentCol: Color = COL_GOLD if isThreshold else COL_CYAN

	# Twin front/back structural hollow legs on LEFT (coral-accented) and RIGHT (cyan-accented)
	for basePair: Array in [[pL0, pL1, COL_CORAL, -1.0], [pR0, pR1, COL_CYAN, 1.0]]:
		var b0: Vector3 = basePair[0] as Vector3
		var b1: Vector3 = basePair[1] as Vector3
		var sideCol: Color = basePair[2] as Color
		var sgn: float = float(basePair[3])
		var outShift: Vector3 = SIDE * (sgn * 0.62)

		addStrut(b0, b0 + Vector3.UP * crownH, colThick, COL_INK, tStart, tEnd - 0.12, 0, 0.04, 0.0)
		addStrut(b1, b1 + Vector3.UP * crownH, colThick, COL_INK, tStart + 0.03, tEnd - 0.09, 0, 0.04, 0.0)
		# Outer flying wireframe buttress rails creating true 3D column depth
		addStrut(b0 + outShift, b0 + outShift + Vector3.UP * clearH, 0.105, sideCol, tStart + 0.06, tEnd - 0.04, 0, 0.24, 1.0)
		addStrut(b1 + outShift, b1 + outShift + Vector3.UP * clearH, 0.105, sideCol, tStart + 0.08, tEnd - 0.02, 0, 0.24, 1.0)
		# Horizontal tie-rungs at base, mid, and lintel heights
		for hTie: float in [0.16, clearH * 0.52, clearH, crownH]:
			addStrut(b0 + Vector3.UP * hTie, b1 + Vector3.UP * hTie, 0.095, COL_GOLD, tStart + 0.08, tEnd, 1, 0.16, 0.5)
			if hTie <= clearH + 0.01:
				addStrut(b0 + Vector3.UP * hTie, b0 + outShift + Vector3.UP * hTie, 0.085, sideCol, tStart + 0.10, tEnd, 0, 0.22, 1.0)
				addStrut(b1 + Vector3.UP * hTie, b1 + outShift + Vector3.UP * hTie, 0.085, sideCol, tStart + 0.10, tEnd, 0, 0.22, 1.0)

	# Overhead hollow 3D wireframe box-lintel spanning clear across the corridor (y = clearH .. crownH)
	var spanTStart: float = tStart + 0.12
	var spanTEnd: float = tEnd + 0.06
	addStrut(pL0 + Vector3.UP * clearH, pR0 + Vector3.UP * clearH, beamThick, COL_INK, spanTStart, spanTEnd, 1, 0.05, 0.0)
	addStrut(pL1 + Vector3.UP * clearH, pR1 + Vector3.UP * clearH, beamThick, COL_INK, spanTStart, spanTEnd, 1, 0.05, 0.0)
	addStrut(pL0 + Vector3.UP * crownH, pR0 + Vector3.UP * crownH, beamThick, COL_CORAL if not isThreshold else accentCol, spanTStart + 0.04, spanTEnd + 0.04, 1, 0.22, 0.5)
	addStrut(pL1 + Vector3.UP * crownH, pR1 + Vector3.UP * crownH, beamThick, COL_CYAN if not isThreshold else accentCol, spanTStart + 0.04, spanTEnd + 0.04, 1, 0.22, 0.5)

	# 3 interior cross-ribs subdividing the overhead 3D lintel into crisp architectural bays
	for frac: float in [0.25, 0.50, 0.75]:
		var m0: Vector3 = pL0.lerp(pR0, frac)
		var m1: Vector3 = pL1.lerp(pR1, frac)
		var ribCol: Color = COL_GOLD if absf(frac - 0.5) < 0.05 else COL_INK
		addStrut(m0 + Vector3.UP * clearH, m0 + Vector3.UP * crownH, 0.095, ribCol, spanTStart + 0.06, spanTEnd + 0.06, 1, 0.10, 0.5)
		addStrut(m1 + Vector3.UP * clearH, m1 + Vector3.UP * crownH, 0.095, ribCol, spanTStart + 0.06, spanTEnd + 0.06, 1, 0.10, 0.5)
		addStrut(m0 + Vector3.UP * clearH, m1 + Vector3.UP * clearH, 0.088, ribCol, spanTStart + 0.08, spanTEnd + 0.08, 1, 0.10, 0.5)
		addStrut(m0 + Vector3.UP * crownH, m1 + Vector3.UP * crownH, 0.088, ribCol, spanTStart + 0.08, spanTEnd + 0.08, 1, 0.10, 0.5)

	# Central crown portal spark jewel pulsing on "DIMENSION"
	var crownCenter: Vector3 = (pL0 + pR1) * 0.5 + Vector3.UP * ((clearH + crownH) * 0.5)
	addSpark(crownCenter, crownCenter, COL_GOLD if isThreshold else COL_CYAN, spanTStart + 0.08, spanTEnd + 0.14, 0.42 if isThreshold else 0.34, true)

func buildDimensionVisuals() -> void:
	# DC #8: All 1D/2D/3D Architectural Wireframe Struts & Portals (1 MultiMeshInstance3D!)
	var strutCount: int = dimensionStruts.size()
	var strutMM: MultiMesh = MultiMesh.new()
	strutMM.transform_format = MultiMesh.TRANSFORM_3D
	strutMM.use_colors = true
	strutMM.use_custom_data = true
	strutMM.mesh = buildUnitStrutMesh()
	strutMM.instance_count = maxi(1, strutCount)
	_strutState.resize(strutCount)
	_strutState.fill(1)
	_strutGrowMode.resize(strutCount)
	_strutTStart.resize(strutCount)
	_strutTEnd.resize(strutCount)
	_strutGlow.resize(strutCount)
	_strutRole.resize(strutCount)
	_strutSegLen.resize(strutCount)
	_strutLastGlow.resize(strutCount)
	_strutLastGlow.fill(-1.0)
	_strutLastFlash.resize(strutCount)
	_strutLastFlash.fill(-1.0)
	_strutPA.resize(strutCount)
	_strutDelta.resize(strutCount)
	_strutMid.resize(strutCount)
	_strutXScaled.resize(strutCount)
	_strutYScaled.resize(strutCount)
	_strutZAxis.resize(strutCount)
	_strutFullTransform.resize(strutCount)
	_dimStrutsMinStart = INF
	_dimStrutsMaxEnd = -INF
	_dimStrutsAllHidden = true
	_dimStrutsAllSettled = false
	_dimStrutsLastBeat = -1.0
	if strutCount == 0:
		strutMM.set_instance_transform(0, HIDDEN_TRANSFORM)
	for i: int in range(strutCount):
		var entry: Dictionary = dimensionStruts[i]
		var pA: Vector3 = entry["pA"] as Vector3
		var pB: Vector3 = entry["pB"] as Vector3
		var thick: float = float(entry["thick"])
		var tStart: float = float(entry["tStart"])
		var tEnd: float = float(entry["tEnd"])
		if tStart < _dimStrutsMinStart:
			_dimStrutsMinStart = tStart
		if tEnd > _dimStrutsMaxEnd:
			_dimStrutsMaxEnd = tEnd
		_strutTStart[i] = tStart
		_strutTEnd[i] = tEnd
		_strutGlow[i] = float(entry["glow"])
		_strutRole[i] = float(entry["role"])
		_strutGrowMode[i] = int(entry["growMode"])
		_strutPA[i] = pA
		var delta: Vector3 = pB - pA
		_strutDelta[i] = delta
		var mid: Vector3 = (pA + pB) * 0.5
		_strutMid[i] = mid
		var segLen: float = delta.length()
		_strutSegLen[i] = segLen
		if segLen < 0.0005:
			_strutXScaled[i] = Vector3.ZERO
			_strutYScaled[i] = Vector3.ZERO
			_strutZAxis[i] = Vector3.FORWARD
			_strutFullTransform[i] = HIDDEN_TRANSFORM
		else:
			var zAxis: Vector3 = delta / segLen
			var refUp: Vector3 = Vector3.UP if absf(zAxis.y) < 0.96 else SIDE
			var xAxis: Vector3 = refUp.cross(zAxis).normalized()
			var yAxis: Vector3 = zAxis.cross(xAxis).normalized()
			var xSc: Vector3 = xAxis * thick
			var ySc: Vector3 = yAxis * thick
			_strutXScaled[i] = xSc
			_strutYScaled[i] = ySc
			_strutZAxis[i] = zAxis
			_strutFullTransform[i] = Transform3D(Basis(xSc, ySc, zAxis * segLen), mid)
		strutMM.set_instance_transform(i, HIDDEN_TRANSFORM)
		strutMM.set_instance_color(i, entry["col"] as Color)
	dimStrutsMM = MultiMeshInstance3D.new()
	dimStrutsMM.name = "DimensionStrutsMM"
	dimStrutsMM.multimesh = strutMM
	dimStrutsMM.material_override = createDimensionStrutMaterial()
	dimStrutsMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dimStrutsMM.visibility_range_end = 165.0
	dimStrutsMM.visible = false
	add_child(dimStrutsMM)

	# DC #9: All 2D/3D Translucent Frosted Blueprint Coordinate Planes (1 MultiMeshInstance3D, eats Wave 7 fog!)
	var planeCount: int = dimensionPlanes.size()
	var planeMM: MultiMesh = MultiMesh.new()
	planeMM.transform_format = MultiMesh.TRANSFORM_3D
	planeMM.use_colors = true
	planeMM.use_custom_data = true
	planeMM.mesh = buildUnitPlaneMesh()
	planeMM.instance_count = maxi(1, planeCount)
	_planeState.resize(planeCount)
	_planeState.fill(1)
	_planeTStart.resize(planeCount)
	_planeTEnd.resize(planeCount)
	_planeSizeU.resize(planeCount)
	_planeSizeV.resize(planeCount)
	_planeLastU.resize(planeCount)
	_planeLastU.fill(0.0)
	_planeLastBeat.resize(planeCount)
	_planeLastBeat.fill(-1.0)
	_planeCenter.resize(planeCount)
	_planeAxisV.resize(planeCount)
	_planeColU.resize(planeCount)
	_planeAxisN.resize(planeCount)
	_planeFullTransform.resize(planeCount)
	_dimPlanesMinStart = INF
	_dimPlanesAllHidden = true
	if planeCount == 0:
		planeMM.set_instance_transform(0, HIDDEN_TRANSFORM)
	for i: int in range(planeCount):
		var entry: Dictionary = dimensionPlanes[i]
		var tStart: float = float(entry["tStart"])
		var tEnd: float = float(entry["tEnd"])
		if tStart < _dimPlanesMinStart:
			_dimPlanesMinStart = tStart
		var center: Vector3 = entry["center"] as Vector3
		var axisU: Vector3 = entry["axisU"] as Vector3
		var axisV: Vector3 = entry["axisV"] as Vector3
		var sizeU: float = float(entry["sizeU"])
		var sizeV: float = float(entry["sizeV"])
		var colU: Vector3 = axisU * sizeU
		var axisN: Vector3 = axisU.cross(axisV).normalized()
		_planeTStart[i] = tStart
		_planeTEnd[i] = tEnd
		_planeSizeU[i] = sizeU
		_planeSizeV[i] = sizeV
		_planeCenter[i] = center
		_planeAxisV[i] = axisV
		_planeColU[i] = colU
		_planeAxisN[i] = axisN
		_planeFullTransform[i] = Transform3D(Basis(colU, axisV * maxf(0.02, sizeV), axisN), center)
		planeMM.set_instance_transform(i, HIDDEN_TRANSFORM)
		planeMM.set_instance_color(i, entry["col"] as Color)
		planeMM.set_instance_custom_data(i, Color(0.0, 1.0, 1.0, 0.0))
	dimPlanesMM = MultiMeshInstance3D.new()
	dimPlanesMM.name = "DimensionPlanesMM"
	dimPlanesMM.multimesh = planeMM
	dimPlanesMM.material_override = createDimensionPlaneMaterial()
	dimPlanesMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dimPlanesMM.visibility_range_end = 160.0
	dimPlanesMM.visible = false
	add_child(dimPlanesMM)

	# DC #10: Additive 1D Laser Draw-Head Sparks & Portal Crown Jewels (Wave 7 fog_disabled + length(VERTEX) fade)
	var sparkCount: int = dimensionSparks.size()
	var sparkMM: MultiMesh = MultiMesh.new()
	sparkMM.transform_format = MultiMesh.TRANSFORM_3D
	sparkMM.use_colors = true
	sparkMM.use_custom_data = true
	sparkMM.mesh = buildSparkOctaMesh()
	sparkMM.instance_count = maxi(1, sparkCount)
	_sparkWasHidden.resize(sparkCount)
	_sparkWasHidden.fill(1)
	_sparkIsJewel.resize(sparkCount)
	_sparkTStart.resize(sparkCount)
	_sparkTEnd.resize(sparkCount)
	_sparkScale.resize(sparkCount)
	_sparkPA.resize(sparkCount)
	_sparkPB.resize(sparkCount)
	_sparkJewelTilt = Basis(Vector3.RIGHT, 0.55)
	_dimSparksMinStart = INF
	_dimSparksAllHidden = true
	if sparkCount == 0:
		sparkMM.set_instance_transform(0, HIDDEN_TRANSFORM)
	for i: int in range(sparkCount):
		var entry: Dictionary = dimensionSparks[i]
		var tStart: float = float(entry["tStart"])
		if tStart < _dimSparksMinStart:
			_dimSparksMinStart = tStart
		_sparkIsJewel[i] = 1 if bool(entry["isPortalJewel"]) else 0
		_sparkTStart[i] = tStart
		_sparkTEnd[i] = float(entry["tEnd"])
		_sparkScale[i] = float(entry["scale"])
		_sparkPA[i] = entry["pA"] as Vector3
		_sparkPB[i] = entry["pB"] as Vector3
		sparkMM.set_instance_transform(i, HIDDEN_TRANSFORM)
		sparkMM.set_instance_color(i, entry["col"] as Color)
		sparkMM.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
	dimSparksMM = MultiMeshInstance3D.new()
	dimSparksMM.name = "DimensionSparksMM"
	dimSparksMM.multimesh = sparkMM
	dimSparksMM.material_override = createDimensionSparkMaterial()
	dimSparksMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dimSparksMM.visibility_range_end = 160.0
	dimSparksMM.visible = false
	add_child(dimSparksMM)

func buildUnitStrutMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	appendBox(st, Vector3.ZERO, Vector3(1.0, 1.0, 1.0), Color.WHITE, Vector2(0.5, 0.5))
	return st.commit()

func buildUnitPlaneMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	appendQuad(
		st,
		Vector3(-0.5, -0.5, 0.0),
		Vector3(0.5, -0.5, 0.0),
		Vector3(0.5, 0.5, 0.0),
		Vector3(-0.5, 0.5, 0.0),
		Color.WHITE,
		Vector2(0.0, 0.0),
		Vector2(1.0, 0.0),
		Vector2(1.0, 1.0),
		Vector2(0.0, 1.0)
	)
	return st.commit()

func buildSparkOctaMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r: float = 0.5
	var topP: Vector3 = Vector3(0.0, r, 0.0)
	var botP: Vector3 = Vector3(0.0, -r, 0.0)
	var ring: Array[Vector3] = [
		Vector3(r, 0.0, 0.0),
		Vector3(0.0, 0.0, r),
		Vector3(-r, 0.0, 0.0),
		Vector3(0.0, 0.0, -r),
	]
	for k: int in range(4):
		var a: Vector3 = ring[k]
		var b: Vector3 = ring[(k + 1) % 4]
		appendTri(st, topP, b, a, Color.WHITE)
		appendTri(st, botP, a, b, Color.WHITE)
	return st.commit()

func createDimensionStrutMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WEMShared.getSharedLitVColShader()
	mat.set_shader_parameter(&"uMode", WEMShared.LIT_DIM_STRUT)
	return mat

func createDimensionPlaneMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WEMShared.getDimensionPlaneShader()
	return mat

func createDimensionSparkMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WEMRuntimeCache.getSharedAddFadeShader()
	mat.set_shader_parameter(&"uUseCustomAlpha", 1.0)
	mat.set_shader_parameter(&"uColorMul", 1.45)
	mat.set_shader_parameter(&"uAlphaMul", 1.0)
	mat.set_shader_parameter(&"uAlphaMax", 0.95)
	mat.set_shader_parameter(&"uFadeStart", 46.0)
	mat.set_shader_parameter(&"uFadeEnd", 86.0)
	mat.set_shader_parameter(&"uMixTint", Vector3(1.0, 0.97, 0.86))
	mat.set_shader_parameter(&"uMixAmt", 0.42)
	return mat

# ==============================================================================
# Deterministic songTime Evaluation (Demo Scrubbing Safe!)
# ==============================================================================

func updateWorld(time: float, beat: float = 0.0) -> void:
	var clampedTime: float = clampf(time, ACTIVE_MIN_TIME, ACTIVE_MAX_TIME)
	var isOutside: bool = time < ACTIVE_MIN_TIME + 0.05 or time > ACTIVE_MAX_TIME - 0.05
	if absf(clampedTime - lastEvalTime) < 0.00001 and (isOutside or absf(beat - lastEvalBeat) < 0.0005):
		return
	lastEvalTime = clampedTime
	lastEvalBeat = beat

	var evalT: float = clampedTime
	var peakLaunchFlare: float = 0.0
	var tierPulses: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])

	# 1. Update 16 Flying 3D Points, Reticles & Physical Layer-3 Colliders
	var baseMM: MultiMesh = pointBasesMM.multimesh if is_instance_valid(pointBasesMM) else null
	var crystalMM: MultiMesh = pointCrystalsMM.multimesh if is_instance_valid(pointCrystalsMM) else null
	var reticleMM: MultiMesh = pointReticlesMM.multimesh if is_instance_valid(pointReticlesMM) else null
	var hasPointMMs: bool = baseMM != null and crystalMM != null and reticleMM != null
	var anyPointVis: bool = false

	for idx: int in range(pointSpecs.size()):
		var spec: Dictionary = pointSpecs[idx]
		var tLaunch: float = float(spec["tLaunch"])
		var tLock: float = float(spec["tLock"])
		var sideSign: int = int(spec["side"])
		var sideCode: float = 0.0 if sideSign < 0 else 1.0

		# Track Database tier pulse when this point launches
		var sinceLaunch: float = evalT - tLaunch
		if sinceLaunch >= -0.05 and sinceLaunch <= 0.34:
			var pTerm: float = (sinceLaunch - 0.06) / 0.11
			var pEnv: float = exp(-(pTerm * pTerm))
			var tier: int = int(spec["tier"])
			if pEnv > tierPulses[tier]:
				tierPulses[tier] = pEnv
			if pEnv > peakLaunchFlare:
				peakLaunchFlare = pEnv

		# Toggle physical Layer-3 collision cleanly on lock (0 at t=0, 4 once locked >= 0.58s before arrival)
		var colBody: StaticBody3D = pointColliders[idx]
		var targetLayer: int = 4 if evalT >= tLock - 0.02 else 0
		if colBody.collision_layer != targetLayer:
			colBody.collision_layer = targetLayer

		if hasPointMMs:
			if evalT < tLaunch - 0.02:
				if _ptWasHidden[idx] == 0:
					baseMM.set_instance_transform(idx, HIDDEN_TRANSFORM)
					crystalMM.set_instance_transform(idx, HIDDEN_TRANSFORM)
					reticleMM.set_instance_transform(idx, HIDDEN_TRANSFORM)
					reticleMM.set_instance_custom_data(idx, Color(0.0, 0.0, 0.0, sideCode))
					_ptWasHidden[idx] = 1
					_ptBaseSettled[idx] = 0
					_ptBaseCustomZero[idx] = 0
					_ptReticlePlaced[idx] = 0
					_ptReticleSettled[idx] = 0
			else:
				_ptWasHidden[idx] = 0
				anyPointVis = true
				var landPos: Vector3 = spec["landPos"] as Vector3
				var tTurn: float = float(spec["tTurn"])
				var dur: float = maxf(0.01, tLock - tLaunch)
				var uFlight: float = clampf((evalT - tLaunch) / dur, 0.0, 1.0)
				var lockAge: float = maxf(0.0, evalT - tLock)
				var dtTurn: float = evalT - tTurn
				var passGlow: float = exp(-((dtTurn / 0.24) * (dtTurn / 0.24))) if (dtTurn > -1.05 and dtTurn < 1.05) else 0.0

				var curPos: Vector3 = landPos if uFlight >= 0.9999 else evalFlightPos(spec, uFlight)
				var flightFlash: float = 0.0 if uFlight >= 0.9999 else sin(uFlight * PI)
				var lockFlash: float = exp(-((lockAge / 0.16) * (lockAge / 0.16))) if (uFlight >= 0.999 and lockAge < 0.72) else 0.0

				# Crisp magnetic landing squash/stretch impulse right on tLock
				var impactBounce: float = sin((lockAge / 0.18) * PI) * exp(-lockAge * 7.5) if (uFlight >= 0.999 and lockAge < 0.18) else 0.0
				var spawnGrow: float = 1.0 if uFlight >= 0.16 else smoothStepRange(0.0, 0.16, uFlight)
				var airSpin: float = 0.0 if uFlight >= 0.9999 else (1.0 - smoothStepRange(0.0, 1.0, uFlight))

				# Anchor plinth transform (skip once settled at landPos after landing impulse)
				if uFlight >= 0.9999 and lockAge >= 0.185:
					if _ptBaseSettled[idx] == 0:
						baseMM.set_instance_transform(idx, Transform3D(Basis.IDENTITY, landPos))
						_ptBaseSettled[idx] = 1
				else:
					_ptBaseSettled[idx] = 0
					var scaleXZ: float = spawnGrow * (1.0 + impactBounce * 0.10)
					var scaleY: float = spawnGrow * (1.0 - impactBounce * 0.08 + impactBounce * 0.14)
					var baseBasis: Basis
					if airSpin > 0.001:
						var ab: Basis = Basis(Vector3.UP, airSpin * PI * 1.25 * float(sideSign)) * Basis(Vector3.RIGHT, airSpin * 0.65)
						baseBasis = Basis(ab.x * scaleXZ, ab.y * scaleY, ab.z * scaleXZ)
					else:
						baseBasis = Basis(Vector3(scaleXZ, 0.0, 0.0), Vector3(0.0, scaleY, 0.0), Vector3(0.0, 0.0, scaleXZ))
					baseMM.set_instance_transform(idx, Transform3D(baseBasis, curPos))

				if lockFlash <= 0.0001 and passGlow <= 0.0001:
					if _ptBaseCustomZero[idx] == 0:
						baseMM.set_instance_custom_data(idx, Color(sideCode, 0.0, 0.0, 0.0))
						_ptBaseCustomZero[idx] = 1
				else:
					_ptBaseCustomZero[idx] = 0
					baseMM.set_instance_custom_data(idx, Color(sideCode, lockFlash, passGlow, 0.0))

				# Floating/rotating faceted 3D Point crystal hovering atop the anchor plinth
				var hoverY: float = 0.88 + 0.06 * sin(evalT * 3.8 + float(idx) * 0.9) + impactBounce * 0.18 + passGlow * 0.08
				var crySpinY: float = evalT * (1.35 * float(sideSign)) + float(idx) * 0.72 + airSpin * TAU
				var cryScale: float = spawnGrow * (1.0 + lockFlash * 0.16 + beat * 0.06 + passGlow * 0.10)
				var cb: Basis = Basis(Vector3.UP, crySpinY)
				crystalMM.set_instance_transform(idx, Transform3D(Basis(cb.x * cryScale, cb.y * cryScale, cb.z * cryScale), Vector3(curPos.x, curPos.y + hoverY, curPos.z)))
				crystalMM.set_instance_custom_data(idx, Color(sideCode, flightFlash, lockFlash, passGlow))

				# Ground anticipation target reticle & impact pulse ring (transform placed once on launch)
				if _ptReticlePlaced[idx] == 0:
					reticleMM.set_instance_transform(idx, Transform3D(Basis.IDENTITY, Vector3(landPos.x, landPos.y + 0.028, landPos.z)))
					_ptReticlePlaced[idx] = 1
				if uFlight >= 0.9999 and lockAge >= 0.46 and passGlow <= 0.0001:
					if _ptReticleSettled[idx] == 0:
						reticleMM.set_instance_custom_data(idx, Color(1.0, 1.0, 0.0, sideCode))
						_ptReticleSettled[idx] = 1
				else:
					_ptReticleSettled[idx] = 0
					reticleMM.set_instance_custom_data(idx, Color(uFlight, lockAge, passGlow, sideCode))

	if hasPointMMs:
		if pointBasesMM.visible != anyPointVis:
			pointBasesMM.visible = anyPointVis
		if pointCrystalsMM.visible != anyPointVis:
			pointCrystalsMM.visible = anyPointVis
		if pointReticlesMM.visible != anyPointVis:
			pointReticlesMM.visible = anyPointVis

	# 1B. Update Secondary Point-Set Boundary Beads & Watertight Layer-3 Boundary Wall Colliders
	var wallCount: int = _wallBodies.size()
	if wallCount > 0:
		if evalT < _wallMinLock - 0.02:
			if _wallAllState != 0:
				for wIdx: int in range(wallCount):
					var wBody: StaticBody3D = _wallBodies[wIdx]
					if wBody.collision_layer != 0:
						wBody.collision_layer = 0
				_wallAllState = 0
		elif evalT >= _wallMaxLock - 0.02:
			if _wallAllState != 1:
				for wIdx: int in range(wallCount):
					var wBody: StaticBody3D = _wallBodies[wIdx]
					if wBody.collision_layer != 4:
						wBody.collision_layer = 4
				_wallAllState = 1
		else:
			_wallAllState = -1
			for wIdx: int in range(wallCount):
				var wBody: StaticBody3D = _wallBodies[wIdx]
				var wTargetLayer: int = 4 if evalT >= _wallTLock[wIdx] - 0.02 else 0
				if wBody.collision_layer != wTargetLayer:
					wBody.collision_layer = wTargetLayer

	if is_instance_valid(secondaryBeadsMM):
		var bMM: MultiMesh = secondaryBeadsMM.multimesh
		for bIdx: int in range(_beadTurn.size()):
			var dtBead: float = evalT - _beadTurn[bIdx]
			if dtBead > -1.05 and dtBead < 1.05:
				var uBead: float = dtBead / 0.24
				bMM.set_instance_custom_data(bIdx, Color(_beadSideCode[bIdx], 0.0, exp(-(uBead * uBead)), 0.0))
				_beadGlowActive[bIdx] = 1
			elif _beadGlowActive[bIdx] != 0:
				bMM.set_instance_custom_data(bIdx, Color(_beadSideCode[bIdx], 0.0, 0.0, 0.0))
				_beadGlowActive[bIdx] = 0

	# 2. Update Database Sculpture Platters & Additive Read-Head Glow
	if is_instance_valid(dbPlattersMM):
		var pMM: MultiMesh = dbPlattersMM.multimesh
		for tier: int in range(DB_PLATTER_COUNT):
			var tierF: float = float(tier)
			var tierY: float = 0.72 + tierF * 0.78
			var dirSign: float = 1.0 if (tier % 2 == 0) else -1.0
			var pulse: float = tierPulses[tier]
			var rotY: float = dirSign * evalT * (0.48 + 0.14 * tierF) + tierF * 0.85
			var radialScale: float = 1.0 + pulse * 0.065 + beat * 0.015
			var liftY: float = tierY + pulse * 0.055 + sin(evalT * 2.4 + tierF * 1.4) * 0.022
			var b: Basis = Basis(Vector3.UP, rotY)
			pMM.set_instance_transform(tier, Transform3D(Basis(b.x * radialScale, b.y, b.z * radialScale), Vector3(0.0, liftY, 0.0)))
			pMM.set_instance_custom_data(tier, Color(tierF / float(DB_PLATTER_COUNT), pulse, rotY, beat))

	if is_instance_valid(dbGlowMat):
		dbGlowMat.set_shader_parameter(&"uSongTime", evalT)
		dbGlowMat.set_shader_parameter(&"uParamA", beat)
		dbGlowMat.set_shader_parameter(&"uParamB", peakLaunchFlare)

	if is_instance_valid(pointTrailsMat):
		pointTrailsMat.set_shader_parameter(&"uSongTime", evalT)

	# 3. Update Dimension 0D -> 1D -> 2D -> 3D Architectural Struts, Planes & Sparks
	var dimSurge: float = smoothStepRange(32.68, 32.86, evalT) * (1.0 - smoothStepRange(33.42, 33.90, evalT))
	var beatStrutAdd: float = beat * 0.12
	var surgeStrutAdd: float = dimSurge * 0.35

	if is_instance_valid(dimStrutsMM):
		var strutCount: int = _strutState.size()
		var skipStrutsHidden: bool = evalT < _dimStrutsMinStart and _dimStrutsAllHidden
		var skipStrutsSettled: bool = (
			_dimStrutsAllSettled
			and evalT >= _dimStrutsMaxEnd + 0.65
			and surgeStrutAdd <= 0.0001
			and absf(beat - _dimStrutsLastBeat) <= 0.0005
		)
		if strutCount > 0 and not skipStrutsHidden and not skipStrutsSettled:
			var sMM: MultiMesh = dimStrutsMM.multimesh
			var anyStrutVis: bool = false
			var allSettled: bool = surgeStrutAdd <= 0.0001 and evalT >= _dimStrutsMaxEnd + 0.65
			for idx: int in range(strutCount):
				var tStart: float = _strutTStart[idx]
				if evalT <= tStart:
					allSettled = false
					if _strutState[idx] != 1:
						sMM.set_instance_transform(idx, HIDDEN_TRANSFORM)
						_strutState[idx] = 1
					continue
				var tEnd: float = _strutTEnd[idx]
				var u: float = 1.0 if evalT >= tEnd else smoothStepRange(tStart, tEnd, evalT)
				if u <= 0.002:
					allSettled = false
					if _strutState[idx] != 1:
						sMM.set_instance_transform(idx, HIDDEN_TRANSFORM)
						_strutState[idx] = 1
					continue
				anyStrutVis = true
				if u >= 0.9999:
					if _strutState[idx] != 2:
						sMM.set_instance_transform(idx, _strutFullTransform[idx])
						_strutState[idx] = 2
				else:
					allSettled = false
					_strutState[idx] = 0
					var curLen: float = _strutSegLen[idx] * u
					if curLen < 0.0005:
						sMM.set_instance_transform(idx, HIDDEN_TRANSFORM)
					else:
						var curOrigin: Vector3 = (_strutPA[idx] + _strutDelta[idx] * (0.5 * u)) if _strutGrowMode[idx] == 0 else _strutMid[idx]
						sMM.set_instance_transform(idx, Transform3D(Basis(_strutXScaled[idx], _strutYScaled[idx], _strutZAxis[idx] * curLen), curOrigin))
				var dtLock: float = evalT - tEnd
				var lockFlash: float = (exp(-((dtLock / 0.14) * (dtLock / 0.14))) * u if (dtLock > -0.65 and dtLock < 0.65) else 0.0) + surgeStrutAdd
				var newGlow: float = _strutGlow[idx] + beatStrutAdd
				if absf(newGlow - _strutLastGlow[idx]) > 0.0002 or absf(lockFlash - _strutLastFlash[idx]) > 0.0002:
					sMM.set_instance_custom_data(idx, Color(newGlow, _strutRole[idx], lockFlash, 0.0))
					_strutLastGlow[idx] = newGlow
					_strutLastFlash[idx] = lockFlash
			_dimStrutsAllHidden = not anyStrutVis
			_dimStrutsAllSettled = allSettled
			_dimStrutsLastBeat = beat
			if dimStrutsMM.visible != anyStrutVis:
				dimStrutsMM.visible = anyStrutVis

	if is_instance_valid(dimPlanesMM):
		var planeCount: int = _planeState.size()
		if planeCount > 0 and not (evalT < _dimPlanesMinStart and _dimPlanesAllHidden):
			var plMM: MultiMesh = dimPlanesMM.multimesh
			var planeBeat: float = beat + dimSurge * 0.45
			var anyPlaneVis: bool = false
			for idx: int in range(planeCount):
				var tStart: float = _planeTStart[idx]
				if evalT <= tStart:
					if _planeState[idx] != 1:
						plMM.set_instance_transform(idx, HIDDEN_TRANSFORM)
						plMM.set_instance_custom_data(idx, Color(0.0, 1.0, 1.0, 0.0))
						_planeState[idx] = 1
						_planeLastU[idx] = 0.0
						_planeLastBeat[idx] = -1.0
					continue
				var tEnd: float = _planeTEnd[idx]
				var u: float = 1.0 if evalT >= tEnd else smoothStepRange(tStart, tEnd, evalT)
				if u <= 0.002:
					if _planeState[idx] != 1:
						plMM.set_instance_transform(idx, HIDDEN_TRANSFORM)
						plMM.set_instance_custom_data(idx, Color(0.0, 1.0, 1.0, 0.0))
						_planeState[idx] = 1
						_planeLastU[idx] = 0.0
						_planeLastBeat[idx] = -1.0
					continue
				anyPlaneVis = true
				if u >= 0.9999:
					if _planeState[idx] != 2:
						plMM.set_instance_transform(idx, _planeFullTransform[idx])
						_planeState[idx] = 2
				else:
					_planeState[idx] = 0
					var sizeV: float = _planeSizeV[idx]
					var axisV: Vector3 = _planeAxisV[idx]
					var curSizeV: float = maxf(0.02, sizeV * u)
					var shiftV: Vector3 = axisV * (-0.5 * sizeV * (1.0 - u))
					plMM.set_instance_transform(idx, Transform3D(Basis(_planeColU[idx], axisV * curSizeV, _planeAxisN[idx]), _planeCenter[idx] + shiftV))
				if absf(u - _planeLastU[idx]) > 0.0002 or absf(planeBeat - _planeLastBeat[idx]) > 0.0002:
					plMM.set_instance_custom_data(idx, Color(u, _planeSizeU[idx], _planeSizeV[idx], planeBeat))
					_planeLastU[idx] = u
					_planeLastBeat[idx] = planeBeat
			_dimPlanesAllHidden = not anyPlaneVis
			if dimPlanesMM.visible != anyPlaneVis:
				dimPlanesMM.visible = anyPlaneVis

	if is_instance_valid(dimSparksMM):
		var sparkCount: int = _sparkWasHidden.size()
		if sparkCount > 0 and not (evalT < _dimSparksMinStart and _dimSparksAllHidden):
			var spMM: MultiMesh = dimSparksMM.multimesh
			var anySparkVis: bool = false
			var jewelFadeOut: float = 1.0 - smoothStepRange(36.2, 38.8, evalT)
			for idx: int in range(sparkCount):
				var tStart: float = _sparkTStart[idx]
				var tEnd: float = _sparkTEnd[idx]
				var baseScale: float = _sparkScale[idx]
				if _sparkIsJewel[idx] != 0:
					if evalT <= tStart or jewelFadeOut <= 0.005:
						if _sparkWasHidden[idx] == 0:
							spMM.set_instance_transform(idx, HIDDEN_TRANSFORM)
							spMM.set_instance_custom_data(idx, Color(0.0, 0.0, 0.0, 0.0))
							_sparkWasHidden[idx] = 1
						continue
					var appear: float = 1.0 if evalT >= tEnd else smoothStepRange(tStart, tEnd, evalT)
					var env: float = appear * jewelFadeOut
					if env <= 0.005:
						if _sparkWasHidden[idx] == 0:
							spMM.set_instance_transform(idx, HIDDEN_TRANSFORM)
							spMM.set_instance_custom_data(idx, Color(0.0, 0.0, 0.0, 0.0))
							_sparkWasHidden[idx] = 1
						continue
					_sparkWasHidden[idx] = 0
					anySparkVis = true
					var s: float = baseScale * appear * (1.0 + dimSurge * 0.35 + beat * 0.16)
					var jb: Basis = Basis(Vector3.UP, evalT * 1.9 + float(idx)) * _sparkJewelTilt
					spMM.set_instance_transform(idx, Transform3D(Basis(jb.x * s, jb.y * s, jb.z * s), _sparkPA[idx]))
					spMM.set_instance_custom_data(idx, Color(env * (0.78 + dimSurge * 0.52), 0.0, 0.0, 0.0))
				else:
					if evalT < tStart or evalT > tEnd:
						if _sparkWasHidden[idx] == 0:
							spMM.set_instance_transform(idx, HIDDEN_TRANSFORM)
							spMM.set_instance_custom_data(idx, Color(0.0, 0.0, 0.0, 0.0))
							_sparkWasHidden[idx] = 1
						continue
					var u: float = clampf((evalT - tStart) / maxf(0.01, tEnd - tStart), 0.0, 1.0)
					var envSpark: float = sin(u * PI)
					if envSpark <= 0.01:
						if _sparkWasHidden[idx] == 0:
							spMM.set_instance_transform(idx, HIDDEN_TRANSFORM)
							spMM.set_instance_custom_data(idx, Color(0.0, 0.0, 0.0, 0.0))
							_sparkWasHidden[idx] = 1
						continue
					_sparkWasHidden[idx] = 0
					anySparkVis = true
					var headPos: Vector3 = _sparkPA[idx].lerp(_sparkPB[idx], u)
					var s: float = baseScale * (0.7 + 0.55 * envSpark)
					var sb: Basis = Basis(Vector3.UP, evalT * 6.5)
					spMM.set_instance_transform(idx, Transform3D(Basis(sb.x * s, sb.y * s, sb.z * s), headPos))
					spMM.set_instance_custom_data(idx, Color(envSpark, 0.0, 0.0, 0.0))
			_dimSparksAllHidden = not anySparkVis
			if dimSparksMM.visible != anySparkVis:
				dimSparksMM.visible = anySparkVis
