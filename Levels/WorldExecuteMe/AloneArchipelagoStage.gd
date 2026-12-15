extends Node3D

const ALONG: Vector3 = Vector3(0.7071067812, 0.0, 0.7071067812)
const SIDE: Vector3 = Vector3(-0.7071067812, 0.0, 0.7071067812)
const ROAD_BASIS: Basis = Basis(SIDE, Vector3.UP, -ALONG)
const ZONE_START: float = 177.18
const ZONE_END: float = 192.68
const CORRIDOR_HALF_WIDTH: float = 1.32
const ENTRY_HALF_WIDTH: float = 2.45
const RIM_WIDTH: float = 0.145
const RIM_HEIGHT: float = 0.008
const BEVEL_DROP: float = 0.20
const BEVEL_INSET: float = 0.06
const CLIFF_DROP: float = 1.18
const KEEL_MIN_DROP: float = 2.65
const KEEL_MAX_DROP: float = 4.10
const WIDE_SHEET_HALF_WIDTH: float = 12.80
const SCROLL_CENTER_OFFSET_S: float = 1.65
const WIDE_LIP_HALF_WIDTH: float = 1.48
const MATH_OBS_CLEARANCE: float = 0.82
const MATH_CURVE_HEIGHT: float = 0.15
const MATH_TEXT_DEPTH: float = 0.045
const MATH_COLLIDER_HEIGHT: float = 0.56
const LOVE_BEATS: PackedFloat64Array = [191.495, 191.723, 192.014]
const MATH_FONT: Font = preload("res://#Template/[Resources]/CaviarDreams.TTF")
const HIDDEN_SHARD_TRANSFORM: Transform3D = Transform3D(
	Basis(Vector3(0.0001, 0.0, 0.0), Vector3(0.0, 0.0001, 0.0), Vector3(0.0, 0.0, 0.0001)),
	Vector3(0.0, -500.0, 0.0)
)

static var _cachedFlatMathShader: Shader = null
static var _cachedIslandShader: Shader = null
static var _cachedShardShader: Shader = null
static var _cachedScrollRollShader: Shader = null

var level: Node3D
var road: Node3D
var islandShader: Shader
var shardMaterial: ShaderMaterial
var ringMaterial: ShaderMaterial
var flatMathShader: Shader
var mathCurveMaterial: ShaderMaterial
var mathTextIvoryMaterial: ShaderMaterial
var mathTextRoseMaterial: ShaderMaterial
var mathTextGoldMaterial: ShaderMaterial
var islands: Array[Dictionary] = []
var mathObstacleBodies: Array[StaticBody3D] = []
var floatingShards: Array[Dictionary] = []
var convergingShards: Array[Dictionary] = []
var astralRings: Array[Dictionary] = []
var shardMultiMesh: MultiMeshInstance3D
var scrollRollMesh: ArrayMesh
var scrollRollShader: Shader
var doorOriginWorld: Vector3 = Vector3.ZERO
var lastTime: float = -1.0
var lastInactiveSide: int = 0
var clippedCurveReports: Array[String] = []
var flatHeartOutlines: Array[Dictionary] = []
var boundPropsCached: bool = false
var cachedTab90: Node3D
var cachedLbl90: Node3D
var origTab90Transform: Transform3D = Transform3D.IDENTITY
var origLbl90Transform: Transform3D = Transform3D.IDENTITY
var cachedArch0: Node3D
var cachedArch1: Node3D
var cachedDiamond10Meshes: Array = []
var bakedTextCapture: Dictionary = {}
var _flatColFaces: PackedVector3Array = PackedVector3Array()
var _shardWasHidden: PackedByteArray = PackedByteArray()
var _islandVisFlags: PackedByteArray = PackedByteArray()
var _islandYOffsets: PackedFloat32Array = PackedFloat32Array()
var _lastTab90Stamp: float = -1.0

func build(ownerLevel: Node3D, ownerRoad: Node3D) -> void:
	name = "AloneArchipelagoStage"
	level = ownerLevel
	road = ownerRoad
	clippedCurveReports.clear()
	flatHeartOutlines.clear()
	islands.clear()
	mathObstacleBodies.clear()
	floatingShards.clear()
	convergingShards.clear()
	astralRings.clear()
	_shardWasHidden.clear()
	_islandVisFlags.clear()
	_islandYOffsets.clear()
	_lastTab90Stamp = -1.0
	boundPropsCached = false
	cachedTab90 = null
	cachedLbl90 = null
	cachedArch0 = null
	cachedArch1 = null
	cachedDiamond10Meshes.clear()
	doorOriginWorld = road.sampleAt(189.70)
	islandShader = createIslandShader()
	shardMaterial = createShardMaterial()
	ringMaterial = createAstralRingMaterial()
	scrollRollMesh = buildScrollRollMesh()
	scrollRollShader = createScrollRollShader()
	initFlatMathMaterials()

	var hops: Array[Dictionary] = collectAloneHops()
	if hops.size() < 3:
		push_warning("AloneArchipelagoStage: expected 3 alone_hop events (F6..F8), got %d" % hops.size())
		return

	var alongOrigin: float = road.origin.x * ALONG.x + road.origin.z * ALONG.z
	var exitPlaneOffset: float = alongOrigin + float(road.speed) * ZONE_END + 0.002

	var islandConfigs: Array[Dictionary] = [
		{"mode": "scroll", "riseStart": 176.50, "lockTime": 187.45, "drop": 0.0, "angleDeg": 0.0, "rMax": 0.86, "theme": 1.0, "keel": 0.92},
		{"mode": "sanctuary", "riseStart": 186.60, "lockTime": 187.85, "drop": 6.8, "angleDeg": 0.0, "rMax": 0.0, "theme": 2.0, "keel": 3.95},
		{"mode": "gem_pop", "riseStart": 189.10, "lockTime": 190.02, "drop": 6.4, "angleDeg": 45.0, "rMax": 0.0, "theme": 3.0, "keel": 2.80},
		{"mode": "pitch", "riseStart": 189.30, "lockTime": 190.46, "drop": 5.8, "angleDeg": 16.0, "rMax": 0.0, "theme": 4.0, "keel": 3.30},
	]

	for k: int in range(hops.size() + 1):
		var cfg: Dictionary = islandConfigs[mini(k, islandConfigs.size() - 1)]
		var t0: float = ZONE_START if k == 0 else float(hops[k - 1]["gapEnd"])
		var t1: float = ZONE_END if k == hops.size() else float(hops[k]["gapStart"])
		var landT: float = ZONE_START if k == 0 else float(hops[k - 1]["end"])
		var exitT: float = ZONE_END if k == hops.size() else float(hops[k]["start"])
		var midT: float = (t0 + t1) * 0.5
		var deckY: float = float(level.plateauHeightAt(midT)) - 0.5
		var isEntryIsland: bool = (k == 0)
		var isExitIsland: bool = (k == hops.size())
		var isGateIsland: bool = (k == 1)
		var isPivotIsland: bool = (k == 2)

		var outline: PackedVector2Array = buildIslandOutline(k, t0, t1, isEntryIsland, isExitIsland, isGateIsland, exitPlaneOffset)
		if outline.size() < 3:
			continue

		var centroidXZ: Vector2 = computePolygonCentroid(outline)
		var anchorPos: Vector3 = Vector3(centroidXZ.x, deckY, centroidXZ.y)
		if isGateIsland:
			anchorPos = Vector3(doorOriginWorld.x, deckY, doorOriginWorld.z)

		var hasTakeoff: bool = k < hops.size()
		var hasLanding: bool = k > 0
		var takeoffPt: Vector3 = level.routePosition(t1)
		var landingPt: Vector3 = level.routePosition(t0)
		var sheetOriginPt: Vector3 = (landingPt + SIDE * SCROLL_CENTER_OFFSET_S) if k == 0 else landingPt
		var takeoffDir: Vector2 = segmentDirXZ(t1 - 0.01)
		var landingDir: Vector2 = segmentDirXZ(t0 + 0.01)

		var meshData: Dictionary = buildIslandMeshAndFaces(
			k,
			outline,
			anchorPos,
			deckY,
			float(cfg["keel"]),
			isExitIsland,
			exitPlaneOffset,
			isGateIsland,
			hasTakeoff,
			Vector2(takeoffPt.x, takeoffPt.z),
			takeoffDir,
			hasLanding,
			Vector2(landingPt.x, landingPt.z),
			landingDir
		)
		var mesh: ArrayMesh = meshData["mesh"] as ArrayMesh
		var worldFloorFaces: PackedVector3Array = meshData["faces"] as PackedVector3Array
		if worldFloorFaces.is_empty():
			continue

		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = islandShader
		var sheetLenA: float = (takeoffPt - landingPt).dot(ALONG)
		mat.set_shader_parameter(&"uTheme", float(cfg["theme"]))
		mat.set_shader_parameter(&"uIslandIndex", float(k))
		mat.set_shader_parameter(&"uSheetFrame", Vector4(sheetOriginPt.x, sheetOriginPt.z, sheetHalfWidthFor(k), sheetLenA))
		mat.set_shader_parameter(&"uRoadOrigin", road.origin)
		mat.set_shader_parameter(&"uRoadSpeed", float(road.speed))
		mat.set_shader_parameter(&"uDoorOrigin", Vector3(doorOriginWorld.x, deckY, doorOriginWorld.z))
		mat.set_shader_parameter(&"uHeartCenter", road.sampleAt(186.80))
		mat.set_shader_parameter(&"uTakeoffLine", Vector4(takeoffPt.x, takeoffPt.z, takeoffDir.x, takeoffDir.y))
		mat.set_shader_parameter(&"uHasTakeoff", 1.0 if hasTakeoff else 0.0)
		mat.set_shader_parameter(&"uLandingLine", Vector4(landingPt.x, landingPt.z, landingDir.x, landingDir.y))
		mat.set_shader_parameter(&"uHasLanding", 1.0 if hasLanding else 0.0)
		mat.set_shader_parameter(&"uLandTime", landT)
		mat.set_shader_parameter(&"uExitTime", exitT)
		mat.set_shader_parameter(&"uSongTime", 0.0)
		mat.set_shader_parameter(&"uLockFlash", 0.0)
		mat.set_shader_parameter(&"uPassGlow", 0.0)
		mat.set_shader_parameter(&"uBeatPulse", 0.0)
		mat.set_shader_parameter(&"uLoveFlash", 0.0)
		mat.set_shader_parameter(&"uPivotPoint", Vector4(level.routePosition(190.838).x, level.routePosition(190.838).z, 1.0 if isPivotIsland else 0.0, 0.0))
		mat.set_shader_parameter(&"uScrollClipA", 9999.0)
		mat.set_shader_parameter(&"uScrollRollR", 0.0)
		mat.set_shader_parameter(&"uScrollActive", 0.0)

		var view: MeshInstance3D = MeshInstance3D.new()
		view.name = "AloneIsland_%02d" % (k + 1)
		view.mesh = mesh
		view.material_override = mat
		view.position = anchorPos
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.visibility_range_end = 210.0
		add_child(view)

		var scrollRollView: MeshInstance3D = null
		var scrollRollMat: ShaderMaterial = null
		var scrollAStart: float = -0.40
		var scrollAEnd: float = sheetLenA + 0.14
		if k == 0:
			scrollRollMat = ShaderMaterial.new()
			scrollRollMat.shader = scrollRollShader
			scrollRollMat.set_shader_parameter(&"uHalfW", sheetHalfWidthFor(k))
			scrollRollMat.set_shader_parameter(&"uRollRadius", float(cfg["rMax"]))
			scrollRollMat.set_shader_parameter(&"uRemFrac", 1.0)
			scrollRollView = MeshInstance3D.new()
			scrollRollView.name = "AloneScrollRoll_%02d" % (k + 1)
			scrollRollView.mesh = scrollRollMesh
			scrollRollView.material_override = scrollRollMat
			scrollRollView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			scrollRollView.visibility_range_end = 210.0
			scrollRollView.visible = false
			add_child(scrollRollView)

		var collider: CollisionShape3D = road.addFaces(level.floorBody, worldFloorFaces)
		var triCount: int = worldFloorFaces.size() / 3
		for ti: int in range(triCount):
			var tri: PackedVector3Array = PackedVector3Array([
				worldFloorFaces[ti * 3],
				worldFloorFaces[ti * 3 + 1],
				worldFloorFaces[ti * 3 + 2],
			])
			level.registerFloorSurface(tri)
		road.topTriangles += triCount
		level.floorMeshPairs.append({
			"view": view,
			"collider": collider,
			"start": t0,
			"end": t1,
			"style": "alone-island",
		})

		var sheetMathMats: Array[ShaderMaterial] = []
		if k == 0:
			sheetMathMats = buildFlatMathSheetObstacles(k, t0, t1, view, anchorPos, deckY, sheetOriginPt)

		islands.append({
			"index": k,
			"view": view,
			"material": mat,
			"anchor": anchorPos,
			"landingPt": landingPt,
			"sheetOriginPt": sheetOriginPt,
			"deckY": deckY,
			"halfW": sheetHalfWidthFor(k),
			"sheetLenA": sheetLenA,
			"scrollAStart": scrollAStart,
			"scrollAEnd": scrollAEnd,
			"scrollRMax": float(cfg["rMax"]),
			"scrollRollView": scrollRollView,
			"scrollRollMat": scrollRollMat,
			"mathMats": sheetMathMats,
			"lastRevealA": 9999.0,
			"lastScrollFrontA": 9999.0,
			"lastScrollRCur": 0.0,
			"lastScrollActive": false,
			"start": t0,
			"end": t1,
			"landTime": landT,
			"exitTime": exitT,
			"mode": str(cfg["mode"]),
			"riseStart": float(cfg["riseStart"]),
			"lockTime": float(cfg["lockTime"]),
			"drop": float(cfg["drop"]),
			"angleRad": deg_to_rad(float(cfg["angleDeg"])),
			"isExit": isExitIsland,
			"lastKey": Vector4(999.0, 999.0, 999.0, 999.0),
			"lastVis": true,
		})

		spawnSatelliteShardsForIsland(k, t0, t1, deckY, isGateIsland, sheetOriginPt)

	buildConvergingWingShards(float(level.plateauHeightAt(183.6)) - 0.5)
	buildAstralHorizonRings()
	finalizeSatelliteShards()
	updateWorld(0.0, 0.0)

func collectAloneHops() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ev: Dictionary in level.airborneEvents:
		if str(ev.get("kind", "")) == "alone_hop":
			out.append(ev)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["start"]) < float(b["start"]))
	return out

func segmentDirXZ(tSample: float) -> Vector2:
	var segIdx: int = clampi(level.turns.bsearch(tSample, false), 0, level.segmentVelocities.size() - 1)
	var vel: Vector3 = level.segmentVelocities[segIdx]
	var v2: Vector2 = Vector2(vel.x, vel.z)
	if v2.length_squared() < 0.0001:
		return Vector2(1.0, 0.0) if segIdx % 2 == 0 else Vector2(0.0, 1.0)
	return v2.normalized()

func makeRectPoly(x0: float, x1: float, z0: float, z1: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(x0, z0),
		Vector2(x1, z0),
		Vector2(x1, z1),
		Vector2(x0, z1),
	])

func makeGateTerracePoly() -> PackedVector2Array:
	# Chamfered octagonal marble sanctuary platform centered on road.sampleAt(189.70) in FreedomGate FRAME.
	# Grounds main piers (|x|=4.02, z=0), outer buttresses (|x|=5.52, z=0), and sentinel pedestals (|x|=4.58, z=+2.38).
	var localPts: Array[Vector2] = [
		Vector2(-6.05, -0.95),
		Vector2(6.05, -0.95),
		Vector2(6.05, 0.90),
		Vector2(5.10, 2.90),
		Vector2(-5.10, 2.90),
		Vector2(-6.05, 0.90),
	]
	var out: PackedVector2Array = PackedVector2Array()
	for lp: Vector2 in localPts:
		var wp: Vector3 = doorOriginWorld + SIDE * lp.x - ALONG * lp.y
		out.append(Vector2(wp.x, wp.z))
	return ensurePositiveArea2D(out)

func ensurePositiveArea2D(poly: PackedVector2Array) -> PackedVector2Array:
	var area: float = signedArea2D(poly)
	if area < 0.0:
		var rev: PackedVector2Array = PackedVector2Array()
		for i: int in range(poly.size() - 1, -1, -1):
			rev.append(poly[i])
		return rev
	return poly

func signedArea2D(poly: PackedVector2Array) -> float:
	var n: int = poly.size()
	if n < 3:
		return 0.0
	var s: float = 0.0
	for i: int in range(n):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		s += a.x * b.y - b.x * a.y
	return s * 0.5

func cleanPolygon2D(poly: PackedVector2Array) -> PackedVector2Array:
	var dedup: PackedVector2Array = PackedVector2Array()
	for pt: Vector2 in poly:
		if dedup.is_empty() or dedup[dedup.size() - 1].distance_squared_to(pt) > 0.000016:
			dedup.append(pt)
	while dedup.size() > 2 and dedup[0].distance_squared_to(dedup[dedup.size() - 1]) <= 0.000016:
		dedup.remove_at(dedup.size() - 1)
	var out: PackedVector2Array = PackedVector2Array()
	var n: int = dedup.size()
	if n < 3:
		return dedup
	for i: int in range(n):
		var prevPt: Vector2 = dedup[(i + n - 1) % n]
		var curPt: Vector2 = dedup[i]
		var nextPt: Vector2 = dedup[(i + 1) % n]
		var d0: Vector2 = (curPt - prevPt)
		var d1: Vector2 = (nextPt - curPt)
		if d0.length_squared() < 0.000004 or d1.length_squared() < 0.000004:
			continue
		var crossVal: float = absf(d0.normalized().cross(d1.normalized()))
		if crossVal < 0.0015 and d0.dot(d1) > 0.0:
			continue
		out.append(curPt)
	return ensurePositiveArea2D(out)

func clipPolygonHalfPlane(poly: PackedVector2Array, normal: Vector2, offset: float) -> PackedVector2Array:
	# Keeps points with dot(p, normal) <= offset
	var out: PackedVector2Array = PackedVector2Array()
	var n: int = poly.size()
	if n < 3:
		return out
	for i: int in range(n):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var da: float = a.dot(normal) - offset
		var db: float = b.dot(normal) - offset
		if da <= 0.00005:
			out.append(a)
		if (da <= 0.0 and db > 0.0) or (da > 0.0 and db <= 0.0):
			var denom: float = da - db
			if absf(denom) > 0.0000001:
				var frac: float = clampf(da / denom, 0.0, 1.0)
				out.append(a.lerp(b, frac))
	return cleanPolygon2D(out)

func mergePolygonsUnion(polys: Array[PackedVector2Array]) -> PackedVector2Array:
	if polys.is_empty():
		return PackedVector2Array()
	var acc: PackedVector2Array = ensurePositiveArea2D(polys[0])
	for i: int in range(1, polys.size()):
		var nextP: PackedVector2Array = ensurePositiveArea2D(polys[i])
		var merged: Array[PackedVector2Array] = Geometry2D.merge_polygons(acc, nextP)
		if merged.is_empty():
			continue
		var bestPoly: PackedVector2Array = merged[0]
		var bestArea: float = absf(signedArea2D(bestPoly))
		for cand: PackedVector2Array in merged:
			var aVal: float = absf(signedArea2D(cand))
			if aVal > bestArea:
				bestArea = aVal
				bestPoly = cand
		acc = cleanPolygon2D(bestPoly)
	return cleanPolygon2D(acc)

func sheetHalfWidthFor(_islandIdx: int) -> float:
	return WIDE_SHEET_HALF_WIDTH

func makeWideMathSheetOutline(islandIdx: int, t0: float, t1: float) -> PackedVector2Array:
	# ONE grand unbroken continuous floating draft-paper scroll (177.18..188.66s) unrolling all the way to the F6 Freedom Door lip!
	var pStart: Vector3 = level.routePosition(t0)
	var pEnd: Vector3 = level.routePosition(t1)
	var side2: Vector2 = Vector2(SIDE.x, SIDE.z)
	var along2: Vector2 = Vector2(ALONG.x, ALONG.z)
	var refXZ: Vector2 = Vector2(pStart.x, pStart.z) + side2 * SCROLL_CENTER_OFFSET_S
	var lenA: float = (pEnd - pStart).dot(ALONG)
	var aMin: float = -0.35
	var aMax: float = maxf(aMin + 2.5, lenA - 0.62)
	var sHalf: float = sheetHalfWidthFor(islandIdx)
	var sheetPoly: PackedVector2Array = ensurePositiveArea2D(PackedVector2Array([
		refXZ - side2 * sHalf + along2 * aMin,
		refXZ + side2 * sHalf + along2 * aMin,
		refXZ + side2 * sHalf + along2 * aMax,
		refXZ - side2 * sHalf + along2 * aMax,
	]))

	var polys: Array[PackedVector2Array] = [sheetPoly]
	var exitDir: Vector2 = segmentDirXZ(t1 - 0.01)
	var exitTab: PackedVector2Array
	if absf(exitDir.x) > absf(exitDir.y):
		exitTab = makeRectPoly(pEnd.x - 2.55, pEnd.x + 0.002, pEnd.z - WIDE_LIP_HALF_WIDTH, pEnd.z + WIDE_LIP_HALF_WIDTH)
	else:
		exitTab = makeRectPoly(pEnd.x - WIDE_LIP_HALF_WIDTH, pEnd.x + WIDE_LIP_HALF_WIDTH, pEnd.z - 2.55, pEnd.z + 0.002)
	polys.append(exitTab)

	return mergePolygonsUnion(polys)

func buildIslandOutline(
	islandIdx: int,
	t0: float,
	t1: float,
	isEntryIsland: bool,
	isExitIsland: bool,
	isGateIsland: bool,
	exitPlaneOffset: float
) -> PackedVector2Array:
	if islandIdx == 0:
		return makeWideMathSheetOutline(islandIdx, t0, t1)

	var segTimes: PackedFloat64Array = PackedFloat64Array([t0])
	var idx0: int = level.turns.bsearch(t0 + 0.0001)
	var idx1: int = level.turns.bsearch(t1 - 0.0001)
	for ti: int in range(idx0, idx1):
		var tt: float = float(level.turns[ti])
		if tt > t0 + 0.0001 and tt < t1 - 0.0001:
			segTimes.append(tt)
	segTimes.append(t1)

	var rects: Array[PackedVector2Array] = []
	var segCount: int = segTimes.size() - 1
	for si: int in range(segCount):
		var sa: float = segTimes[si]
		var sb: float = segTimes[si + 1]
		var pA: Vector3 = level.routePosition(sa)
		var pB: Vector3 = level.routePosition(sb)
		var segIdx: int = clampi(level.turns.bsearch((sa + sb) * 0.5, false), 0, level.segmentVelocities.size() - 1)
		var alongX: bool = (segIdx % 2 == 0)
		var hw: float = ENTRY_HALF_WIDTH if (isEntryIsland and si == 0) else CORRIDOR_HALF_WIDTH
		var firstSeg: bool = (si == 0)
		var lastSeg: bool = (si == segCount - 1)
		var x0: float
		var x1: float
		var z0: float
		var z1: float
		if alongX:
			x0 = pA.x - (0.002 if firstSeg else hw)
			x1 = pB.x + (0.002 if lastSeg else hw)
			z0 = pA.z - hw
			z1 = pA.z + hw
			if isExitIsland and lastSeg:
				x1 += 3.2
		else:
			x0 = pA.x - hw
			x1 = pA.x + hw
			z0 = pA.z - (0.002 if firstSeg else hw)
			z1 = pB.z + (0.002 if lastSeg else hw)
			if isExitIsland and lastSeg:
				z1 += 3.2
		rects.append(makeRectPoly(x0, x1, z0, z1))

	if isGateIsland:
		rects.append(makeGateTerracePoly())

	var outline: PackedVector2Array = mergePolygonsUnion(rects)
	if isExitIsland and outline.size() >= 3:
		outline = clipPolygonHalfPlane(outline, Vector2(ALONG.x, ALONG.z), exitPlaneOffset)
	return outline

func computePolygonCentroid(poly: PackedVector2Array) -> Vector2:
	var n: int = poly.size()
	if n == 0:
		return Vector2.ZERO
	var sum: Vector2 = Vector2.ZERO
	for pt: Vector2 in poly:
		sum += pt
	return sum / float(n)

func emitTriOriented(
	st: SurfaceTool,
	v0: Vector3,
	v1: Vector3,
	v2: Vector3,
	normalHint: Vector3,
	uv0: Vector2,
	uv1: Vector2,
	uv2: Vector2,
	uv2Data: Vector2,
	col0: Color,
	col1: Color,
	col2: Color
) -> void:
	var nrm: Vector3 = normalHint.normalized() if normalHint.length_squared() > 0.000001 else Vector3.UP
	var crossN: Vector3 = (v2 - v0).cross(v1 - v0)
	if crossN.dot(nrm) < 0.0:
		var tv: Vector3 = v1
		v1 = v2
		v2 = tv
		var tuv: Vector2 = uv1
		uv1 = uv2
		uv2 = tuv
		var tc: Color = col1
		col1 = col2
		col2 = tc
	st.set_normal(nrm)
	st.set_uv2(uv2Data)
	st.set_color(col0); st.set_uv(uv0); st.add_vertex(v0)
	st.set_color(col1); st.set_uv(uv1); st.add_vertex(v1)
	st.set_color(col2); st.set_uv(uv2); st.add_vertex(v2)

func emitQuadOriented(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3,
	normalHint: Vector3,
	uvA: Vector2,
	uvB: Vector2,
	uvC: Vector2,
	uvD: Vector2,
	uv2Data: Vector2,
	colA: Color,
	colB: Color,
	colC: Color,
	colD: Color
) -> void:
	emitTriOriented(st, a, b, c, normalHint, uvA, uvB, uvC, uv2Data, colA, colB, colC)
	emitTriOriented(st, a, c, d, normalHint, uvA, uvC, uvD, uv2Data, colA, colC, colD)

func edgeOutwardNormal2D(a: Vector2, b: Vector2) -> Vector2:
	# For positive-area 2D polygon (CCW in X-right/Z-down, i.e., CW viewed from +Y):
	# Edge dir d = (dx, dz); outward normal pointing right of d in (X,Z) is (dz, -dx) normalized!
	var d: Vector2 = b - a
	if d.length_squared() < 0.000001:
		return Vector2(1.0, 0.0)
	return Vector2(d.y, -d.x).normalized()

func isExitSeamEdge(a: Vector2, b: Vector2, isExitIsland: bool, exitPlaneOffset: float) -> bool:
	if not isExitIsland:
		return false
	var along2: Vector2 = Vector2(ALONG.x, ALONG.z)
	return absf(a.dot(along2) - exitPlaneOffset) < 0.025 and absf(b.dot(along2) - exitPlaneOffset) < 0.025

func computeMiterOffset(outline: PackedVector2Array, idx: int, insetDist: float) -> Vector2:
	var n: int = outline.size()
	var prevPt: Vector2 = outline[(idx + n - 1) % n]
	var curPt: Vector2 = outline[idx]
	var nextPt: Vector2 = outline[(idx + 1) % n]
	var nPrev: Vector2 = edgeOutwardNormal2D(prevPt, curPt)
	var nNext: Vector2 = edgeOutwardNormal2D(curPt, nextPt)
	var bis: Vector2 = nPrev + nNext
	if bis.length_squared() < 0.0004:
		return -nNext * insetDist
	bis = bis.normalized()
	var denom: float = maxf(0.45, bis.dot(nNext))
	var miterLen: float = minf(insetDist / denom, insetDist * 2.15)
	return -bis * miterLen

func buildIslandMeshAndFaces(
	islandIdx: int,
	outline: PackedVector2Array,
	anchorPos: Vector3,
	deckY: float,
	keelDrop: float,
	isExitIsland: bool,
	exitPlaneOffset: float,
	isGateIsland: bool,
	hasTakeoff: bool,
	takeoffXZ: Vector2,
	takeoffDir: Vector2,
	hasLanding: bool,
	landingXZ: Vector2,
	landingDir: Vector2
) -> Dictionary:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var worldFaces: PackedVector3Array = PackedVector3Array()

	# 1. Triangulated flat walkable top deck (y = 0 in local space, exact deckY in world space)
	var triIndices: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
	if triIndices.is_empty():
		return {"mesh": ArrayMesh.new(), "faces": worldFaces}

	var anchorXZ: Vector2 = Vector2(anchorPos.x, anchorPos.z)
	var whiteCol: Color = Color.WHITE
	for ti: int in range(0, triIndices.size(), 3):
		var p0: Vector2 = outline[triIndices[ti]]
		var p1: Vector2 = outline[triIndices[ti + 1]]
		var p2: Vector2 = outline[triIndices[ti + 2]]
		var w0: Vector3 = Vector3(p0.x, deckY, p0.y)
		var w1: Vector3 = Vector3(p1.x, deckY, p1.y)
		var w2: Vector3 = Vector3(p2.x, deckY, p2.y)
		if (w2 - w0).cross(w1 - w0).y < 0.0:
			var tw: Vector3 = w1
			w1 = w2
			w2 = tw
			var tp: Vector2 = p1
			p1 = p2
			p2 = tp
		worldFaces.append(w0)
		worldFaces.append(w1)
		worldFaces.append(w2)
		var l0: Vector3 = Vector3(p0.x - anchorXZ.x, 0.0, p0.y - anchorXZ.y)
		var l1: Vector3 = Vector3(p1.x - anchorXZ.x, 0.0, p1.y - anchorXZ.y)
		var l2: Vector3 = Vector3(p2.x - anchorXZ.x, 0.0, p2.y - anchorXZ.y)
		emitTriOriented(st, l0, l1, l2, Vector3.UP, p0, p1, p2, Vector2(0.0, 0.0), whiteCol, whiteCol, whiteCol)

	# 2. Precompute mitered inner rim vertices & lower bevel/cliff/keel rings around true perimeter
	var n: int = outline.size()
	var innerRimXZ: PackedVector2Array = PackedVector2Array()
	var bevelBotXZ: PackedVector2Array = PackedVector2Array()
	var cliffBotXZ: PackedVector2Array = PackedVector2Array()
	var keelSpineXZ: PackedVector2Array = PackedVector2Array()
	var keelDepths: PackedFloat32Array = PackedFloat32Array()
	innerRimXZ.resize(n)
	bevelBotXZ.resize(n)
	cliffBotXZ.resize(n)
	keelSpineXZ.resize(n)
	keelDepths.resize(n)

	var isWideMathSheet: bool = (islandIdx == 0)
	var bevDropLocal: float = 0.12 if isWideMathSheet else BEVEL_DROP
	var cliffDropLocal: float = 0.44 if isWideMathSheet else CLIFF_DROP
	for i: int in range(n):
		var pt: Vector2 = outline[i]
		innerRimXZ[i] = pt + computeMiterOffset(outline, i, RIM_WIDTH)
		bevelBotXZ[i] = pt + computeMiterOffset(outline, i, BEVEL_INSET * (0.65 if isWideMathSheet else 1.0))
		# Pull lower crystal cliff smoothly inward toward local centerline (or sleek stacked paper edge for Sheets 1..6)
		if isWideMathSheet:
			cliffBotXZ[i] = pt.lerp(anchorXZ, 0.03)
			keelSpineXZ[i] = pt.lerp(anchorXZ, 0.16)
		else:
			var spinePull: Vector2 = nearestIslandSpineXZ(pt, islandIdx, anchorXZ, isGateIsland)
			cliffBotXZ[i] = pt.lerp(spinePull, 0.34)
			keelSpineXZ[i] = pt.lerp(spinePull, 0.86)
		var facetHash: float = sin(float(i) * 12.9898 + float(islandIdx) * 7.13) * 0.5 + 0.5
		var localKeel: float = keelDrop if isWideMathSheet else keelDrop * lerpf(0.76, 1.08, facetHash)
		if isGateIsland:
			var dxDoor: float = pt.x - doorOriginWorld.x
			var dzDoor: float = pt.y - doorOriginWorld.z
			var distDoor: float = sqrt(dxDoor * dxDoor + dzDoor * dzDoor)
			if distDoor < 6.8:
				localKeel = maxf(localKeel, 3.85 - distDoor * 0.16)
		keelDepths[i] = localKeel if isWideMathSheet else clampf(localKeel, KEEL_MIN_DROP * 0.72, KEEL_MAX_DROP)

	# 3. Crisp luminous beveled border inlay (kind = 4.0) + 3-tier faceted crystalline underside hull (kinds 1.0, 2.0, 3.0)
	for i: int in range(n):
		var j: int = (i + 1) % n
		var aW: Vector2 = outline[i]
		var bW: Vector2 = outline[j]
		var edgeLen: float = aW.distance_to(bW)
		if edgeLen < 0.002:
			continue
		var isSeam: bool = isExitSeamEdge(aW, bW, isExitIsland, exitPlaneOffset)

		var outN2: Vector2 = edgeOutwardNormal2D(aW, bW)
		var sideNorm: Vector3 = Vector3(outN2.x, 0.0, outN2.y)
		var aTop: Vector3 = Vector3(aW.x - anchorXZ.x, 0.0, aW.y - anchorXZ.y)
		var bTop: Vector3 = Vector3(bW.x - anchorXZ.x, 0.0, bW.y - anchorXZ.y)

		# 3a. Luminous architectural top border trim (skipped on Island 9's flush C5 diagonal seam!)
		if not isSeam:
			var isTakeoffEdge: bool = hasTakeoff and isEdgeOnLip(aW, bW, takeoffXZ, takeoffDir)
			var isLandingEdge: bool = hasLanding and isEdgeOnLip(aW, bW, landingXZ, -landingDir)
			var lipFlag: float = 1.0 if isTakeoffEdge else (2.0 if isLandingEdge else 0.0)
			var aInW: Vector2 = innerRimXZ[i]
			var bInW: Vector2 = innerRimXZ[j]
			var aRimOut: Vector3 = Vector3(aW.x - anchorXZ.x, RIM_HEIGHT, aW.y - anchorXZ.y)
			var bRimOut: Vector3 = Vector3(bW.x - anchorXZ.x, RIM_HEIGHT, bW.y - anchorXZ.y)
			var aRimIn: Vector3 = Vector3(aInW.x - anchorXZ.x, RIM_HEIGHT * 0.35, aInW.y - anchorXZ.y)
			var bRimIn: Vector3 = Vector3(bInW.x - anchorXZ.x, RIM_HEIGHT * 0.35, bInW.y - anchorXZ.y)
			emitQuadOriented(
				st,
				aRimOut, bRimOut, bRimIn, aRimIn,
				Vector3.UP,
				Vector2(0.0, 0.0), Vector2(0.0, edgeLen), Vector2(1.0, edgeLen), Vector2(1.0, 0.0),
				Vector2(lipFlag, 4.0),
				whiteCol, whiteCol, whiteCol, whiteCol
			)
			# Tiny outer lip riser closing the 8mm trim edge cleanly
			emitQuadOriented(
				st,
				aRimOut, bRimOut, bTop, aTop,
				sideNorm,
				Vector2(0.0, 0.0), Vector2(0.0, edgeLen), Vector2(0.25, edgeLen), Vector2(0.25, 0.0),
				Vector2(lipFlag, 4.0),
				whiteCol, whiteCol, whiteCol, whiteCol
			)

		# 3b. Tier 0: Luminous beveled collar (Y = 0 -> -bevDropLocal)
		var aBev: Vector3 = Vector3(bevelBotXZ[i].x - anchorXZ.x, -bevDropLocal, bevelBotXZ[i].y - anchorXZ.y)
		var bBev: Vector3 = Vector3(bevelBotXZ[j].x - anchorXZ.x, -bevDropLocal, bevelBotXZ[j].y - anchorXZ.y)
		var bevN: Vector3 = (bBev - aTop).cross(bTop - aTop)
		if bevN.dot(sideNorm) < 0.0:
			bevN = -bevN
		if bevN.length_squared() < 0.00001:
			bevN = sideNorm
		if isSeam:
			# On Island 9's C5 handoff seam, drop cleanly vertical -0.58m matching C5Chunks[0]'s exact depth (zero visual crack)
			var aSeamB: Vector3 = Vector3(aTop.x, -0.58, aTop.z)
			var bSeamB: Vector3 = Vector3(bTop.x, -0.58, bTop.z)
			emitQuadOriented(st, aTop, bTop, bSeamB, aSeamB, sideNorm, Vector2(0.0, 0.0), Vector2(edgeLen, 0.0), Vector2(edgeLen, 0.58), Vector2(0.0, 0.58), Vector2(edgeLen, 1.0), whiteCol, whiteCol, whiteCol, whiteCol)
			continue

		emitQuadOriented(
			st,
			aTop, bTop, bBev, aBev,
			bevN.normalized(),
			Vector2(0.0, 0.0), Vector2(edgeLen, 0.0), Vector2(edgeLen, bevDropLocal), Vector2(0.0, bevDropLocal),
			Vector2(edgeLen, 1.0),
			whiteCol, whiteCol, whiteCol, whiteCol
		)

		# 3c. Tier 1: Chiseled crystalline cliff / stacked paper edge (Y = -bevDropLocal -> -cliffDropLocal)
		var aCliff: Vector3 = Vector3(cliffBotXZ[i].x - anchorXZ.x, -cliffDropLocal, cliffBotXZ[i].y - anchorXZ.y)
		var bCliff: Vector3 = Vector3(cliffBotXZ[j].x - anchorXZ.x, -cliffDropLocal, cliffBotXZ[j].y - anchorXZ.y)
		var cliffN: Vector3 = (bCliff - aBev).cross(bBev - aBev)
		if cliffN.dot(sideNorm + Vector3.DOWN * 0.4) < 0.0:
			cliffN = -cliffN
		if cliffN.length_squared() < 0.00001:
			cliffN = (sideNorm + Vector3.DOWN * 0.35).normalized()
		var facetShade: float = 0.84 + 0.30 * (sin(float(i) * 4.37 + float(islandIdx) * 2.1) * 0.5 + 0.5)
		var cFacet: Color = Color(facetShade, facetShade, facetShade, 1.0)
		emitQuadOriented(
			st,
			aBev, bBev, bCliff, aCliff,
			cliffN.normalized(),
			Vector2(0.0, bevDropLocal), Vector2(edgeLen, bevDropLocal), Vector2(edgeLen, cliffDropLocal), Vector2(0.0, cliffDropLocal),
			Vector2(edgeLen, 2.0),
			cFacet, cFacet, cFacet, cFacet
		)

		# 3d. Tier 2: Tapered under-keel spire / parchment backing tray (Y = -cliffDropLocal -> -keelDepths[i/j])
		var aKeel: Vector3 = Vector3(keelSpineXZ[i].x - anchorXZ.x, -keelDepths[i], keelSpineXZ[i].y - anchorXZ.y)
		var bKeel: Vector3 = Vector3(keelSpineXZ[j].x - anchorXZ.x, -keelDepths[j], keelSpineXZ[j].y - anchorXZ.y)
		var keelN: Vector3 = (bKeel - aCliff).cross(bCliff - aCliff)
		if keelN.dot(sideNorm + Vector3.DOWN * 0.85) < 0.0:
			keelN = -keelN
		if keelN.length_squared() < 0.00001:
			keelN = (sideNorm + Vector3.DOWN).normalized()
		var keelShade: float = 0.72 + 0.34 * (cos(float(i) * 5.71 + float(islandIdx) * 3.3) * 0.5 + 0.5)
		var cKeel: Color = Color(keelShade, keelShade, keelShade, 1.0)
		emitQuadOriented(
			st,
			aCliff, bCliff, bKeel, aKeel,
			keelN.normalized(),
			Vector2(0.0, cliffDropLocal), Vector2(edgeLen, cliffDropLocal), Vector2(edgeLen, keelDepths[j]), Vector2(0.0, keelDepths[i]),
			Vector2(edgeLen, 3.0),
			cKeel, cKeel, cKeel, cKeel
		)

	# 4. Close the bottom crystal keel smoothly so no upward-looking low angle ever sees hollow interiors
	var keelCenter: Vector3 = Vector3(0.0, -keelDrop * 0.96, 0.0)
	var botCol: Color = Color(0.55, 0.55, 0.55, 1.0)
	for i: int in range(n):
		var j: int = (i + 1) % n
		var aKeelB: Vector3 = Vector3(keelSpineXZ[i].x - anchorXZ.x, -keelDepths[i], keelSpineXZ[i].y - anchorXZ.y)
		var bKeelB: Vector3 = Vector3(keelSpineXZ[j].x - anchorXZ.x, -keelDepths[j], keelSpineXZ[j].y - anchorXZ.y)
		emitTriOriented(st, keelCenter, bKeelB, aKeelB, Vector3.DOWN, Vector2(0.0, keelDrop), Vector2(1.0, keelDepths[j]), Vector2(0.0, keelDepths[i]), Vector2(1.0, 3.0), botCol, botCol, botCol)

	return {"mesh": st.commit(), "faces": worldFaces}

func isEdgeOnLip(aW: Vector2, bW: Vector2, lipCenter: Vector2, outwardDir: Vector2) -> bool:
	var nOut: Vector2 = edgeOutwardNormal2D(aW, bW)
	if nOut.dot(outwardDir) < 0.92:
		return false
	var mid: Vector2 = (aW + bW) * 0.5
	var alongDist: float = absf((mid - lipCenter).dot(outwardDir))
	var perpDist: float = absf((mid - lipCenter).cross(outwardDir))
	return alongDist <= 0.16 and perpDist <= 1.85

func nearestIslandSpineXZ(pt: Vector2, _islandIdx: int, anchorXZ: Vector2, isGateIsland: bool) -> Vector2:
	if isGateIsland:
		var doorXZ: Vector2 = Vector2(doorOriginWorld.x, doorOriginWorld.z)
		if pt.distance_to(doorXZ) < 7.2:
			return doorXZ
	var tApprox: float = clampf(((pt.x - road.origin.x) * ALONG.x + (pt.y - road.origin.z) * ALONG.z) / float(road.speed), ZONE_START, ZONE_END)
	var rp: Vector3 = level.routePosition(tApprox)
	var r2: Vector2 = Vector2(rp.x, rp.z)
	if pt.distance_to(r2) > 4.5:
		return anchorXZ
	return r2

func spawnSatelliteShardsForIsland(islandIdx: int, t0: float, t1: float, deckY: float, isGateIsland: bool, sheetOriginPt: Vector3) -> void:
	var count: int = 10 if islandIdx == 0 else (2 if islandIdx == 2 else (4 if isGateIsland else 3))
	for si: int in range(count):
		var frac: float = (float(si) + 0.5) / float(count)
		var ts: float = lerpf(t0 + 0.22, t1 - 0.22, frac)
		var sideSign: float = -1.0 if ((islandIdx + si) % 2 == 0) else 1.0
		var basePt: Vector3 = level.routePosition(ts)
		var aPos: float = (basePt - sheetOriginPt).dot(ALONG)
		var worldPos: Vector3
		if islandIdx == 0:
			var latOffset: float = WIDE_SHEET_HALF_WIDTH + 2.8 + 2.0 * fposmod(sin(float(si * 11 + 7) * 2.3) * 43.1, 1.0)
			if sideSign > 0.0 and ts > 184.8 and ts < 186.6:
				sideSign = -1.0
			worldPos = Vector3(sheetOriginPt.x, deckY, sheetOriginPt.z) + ALONG * aPos + SIDE * (sideSign * latOffset) + Vector3.UP * (-1.35 - 1.15 * float(si % 3))
		else:
			var latOffset: float = (6.8 + 1.8 * float(si % 2)) if isGateIsland else (3.6 + 2.2 * fposmod(sin(float(islandIdx * 11 + si * 7) * 2.3) * 43.1, 1.0))
			worldPos = Vector3(basePt.x, deckY, basePt.z) + SIDE * (sideSign * latOffset) + Vector3.UP * (-1.35 - 1.15 * float(si % 3))
		var scaleVal: float = lerpf(0.32, 0.72, fposmod(sin(float(islandIdx * 17 + si * 13) * 3.7) * 19.3, 1.0))
		var col: Color = (Color("5fdcf2") if ts < 185.0 else Color("f4c490")) if islandIdx == 0 else (Color("e8d8ff") if isGateIsland else Color("ff6e98"))
		floatingShards.append({
			"islandIdx": islandIdx,
			"aPos": aPos,
			"basePos": worldPos,
			"scale": Vector3(scaleVal, scaleVal * 1.65, scaleVal),
			"phase": float(islandIdx) * 1.43 + float(si) * 2.17,
			"spinRate": (0.45 + 0.35 * float(si % 3)) * sideSign,
			"color": col,
		})

func buildConvergingWingShards(deckY: float) -> void:
	# 8 zero-collision faceted crystal wings gliding inward well outside the continuous draft-paper scroll.
	var goldWingMesh: ArrayMesh = buildCrystalPrismMesh(0.42, 0.24, 1.15, Color("f6c88e"))
	var cyanWingMesh: ArrayMesh = buildCrystalPrismMesh(0.42, 0.24, 1.15, Color("72e8fa"))
	var scrollRef: Vector3 = level.routePosition(ZONE_START) + SIDE * SCROLL_CENTER_OFFSET_S
	var wingTimes: PackedFloat64Array = [182.68, 183.18, 183.72, 184.30]
	for wi: int in range(wingTimes.size()):
		var tw: float = wingTimes[wi]
		var rp: Vector3 = level.routePosition(tw)
		var aW: float = (rp - scrollRef).dot(ALONG)
		for sideSign: int in [-1, 1]:
			var sF: float = float(sideSign)
			var homePos: Vector3 = Vector3(scrollRef.x, deckY - 0.12 + 0.14 * float(wi % 2), scrollRef.z) + ALONG * aW + SIDE * (sF * (WIDE_SHEET_HALF_WIDTH + 2.8 + 0.55 * float(wi % 2)))
			var view: MeshInstance3D = MeshInstance3D.new()
			view.name = "AloneWingShard_%d_%d" % [wi, sideSign + 1]
			view.mesh = goldWingMesh if ((wi + sideSign) % 2 == 0) else cyanWingMesh
			view.material_override = shardMaterial
			view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			view.visibility_range_end = 190.0
			view.position = homePos
			add_child(view)
			convergingShards.append({
				"view": view,
				"home": homePos,
				"side": sF,
				"index": wi,
				"start": 180.65 + float(wi) * 0.14,
				"lock": 181.70 + float(wi) * 0.10,
				"tiltBasis": Basis(Vector3.RIGHT, deg_to_rad(14.0 * sF)),
			})

func buildAstralHorizonRings() -> void:
	# Pure geometric celestial starlight rings hovering far outside Islands 2-4 (replacing off-road PASSWORD text placard).
	var ringSpecs: Array[Dictionary] = [
		{"t": 180.20, "side": -1.0, "lat": 17.2, "y": 3.4, "rad": 2.9, "thick": 0.085, "col": Color("6ee8f8"), "tiltX": 22.0, "tiltZ": -18.0},
		{"t": 182.65, "side": 1.0, "lat": 18.0, "y": 4.0, "rad": 3.5, "thick": 0.095, "col": Color("f4c892"), "tiltX": -18.0, "tiltZ": 24.0},
		{"t": 184.35, "side": -1.0, "lat": 16.8, "y": 4.2, "rad": 2.6, "thick": 0.080, "col": Color("f288b0"), "tiltX": 26.0, "tiltZ": 14.0},
	]
	for ri: int in range(ringSpecs.size()):
		var sp: Dictionary = ringSpecs[ri]
		var tr: float = float(sp["t"])
		var deckY: float = float(level.plateauHeightAt(tr)) - 0.5
		var rp: Vector3 = level.routePosition(tr)
		var pos: Vector3 = Vector3(rp.x, deckY + float(sp["y"]), rp.z) + SIDE * (float(sp["side"]) * float(sp["lat"]))
		var ringMesh: ArrayMesh = buildThinRingMesh(float(sp["rad"]), float(sp["thick"]), 36, sp["col"] as Color)
		var view: MeshInstance3D = MeshInstance3D.new()
		view.name = "AloneAstralRing_%d" % ri
		view.mesh = ringMesh
		view.material_override = ringMaterial
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.visibility_range_end = 210.0
		view.position = pos
		add_child(view)
		astralRings.append({
			"view": view,
			"base": pos,
			"t": tr,
			"tiltX": deg_to_rad(float(sp["tiltX"])),
			"tiltZ": deg_to_rad(float(sp["tiltZ"])),
			"spin": 0.34 * float(sp["side"]),
		})

func createFlatMathObstacleShader() -> Shader:
	if _cachedFlatMathShader != null:
		return _cachedFlatMathShader
	# 0-texture spatial ink-relief shader for flat-laid curves & equations on cream Draft Paper Sheets 1-6 (NO fog_disabled -> Wave 7 fog compliant!).
	# Supports scroll-synchronized ink reveal (uRevealFrontA strictly trails behind the rolling scroll cylinder -> ZERO scroll-vs-ink clipping!).
	var sh: Shader = Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_back;

uniform vec3 uTintColor = vec3(1.0, 1.0, 1.0);
uniform vec3 uTopAxis = vec3(0.0, 1.0, 0.0);
uniform float uUseVertexColor = 1.0;
uniform float uIsText = 0.0;
uniform vec4 uScrollOriginDir = vec4(0.0, 0.0, 0.70710678, 0.70710678);
uniform float uRevealFrontA = 9999.0;

varying vec3 vCol;
varying vec3 vLocalNorm;
varying vec3 vWorldPos;

void vertex() {
	vCol = COLOR.rgb;
	vLocalNorm = NORMAL;
	vec3 worldBase = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 localV = VERTEX;
	if (uIsText < 0.5 && uRevealFrontA < 9000.0) {
		float aVert = dot(worldBase.xz - uScrollOriginDir.xy, uScrollOriginDir.zw);
		float riseK = smoothstep(0.0, 0.85, uRevealFrontA - aVert);
		localV.y *= mix(0.06, 1.0, riseK);
	}
	VERTEX = localV;
	vWorldPos = (MODEL_MATRIX * vec4(localV, 1.0)).xyz;
}

void fragment() {
	if (uRevealFrontA < 9000.0) {
		float aFrag = dot(vWorldPos.xz - uScrollOriginDir.xy, uScrollOriginDir.zw);
		if (aFrag > uRevealFrontA) {
			discard;
		}
	}
	vec3 inkCol = mix(uTintColor, vCol * uTintColor, uUseVertexColor);
	float topMask = smoothstep(0.42, 0.68, dot(normalize(vLocalNorm), normalize(uTopAxis)));
	vec3 sideBase = inkCol * mix(0.68, 0.94, uIsText);
	vec3 col = mix(sideBase, inkCol, topMask);
	ALBEDO = col;
	ROUGHNESS = mix(mix(0.62, 0.44, topMask), 0.64, uIsText);
	METALLIC = mix(0.04, 0.0, uIsText);
	EMISSION = col * mix(0.08, 0.06, uIsText);
}
"""
	_cachedFlatMathShader = sh
	return _cachedFlatMathShader

func initFlatMathMaterials() -> void:
	flatMathShader = createFlatMathObstacleShader()
	var mats: Array[ShaderMaterial] = makeSheetMathMaterials(Vector3.ZERO)
	mathCurveMaterial = mats[0]
	mathTextIvoryMaterial = mats[1]
	mathTextRoseMaterial = mats[2]
	mathTextGoldMaterial = mats[3]

func makeSheetMathMaterials(landingPt: Vector3) -> Array[ShaderMaterial]:
	var originDir: Vector4 = Vector4(landingPt.x, landingPt.z, ALONG.x, ALONG.z)

	var cMat: ShaderMaterial = ShaderMaterial.new()
	cMat.shader = flatMathShader
	cMat.set_shader_parameter(&"uTintColor", Vector3(1.0, 1.0, 1.0))
	cMat.set_shader_parameter(&"uTopAxis", Vector3(0.0, 1.0, 0.0))
	cMat.set_shader_parameter(&"uUseVertexColor", 1.0)
	cMat.set_shader_parameter(&"uIsText", 0.0)
	cMat.set_shader_parameter(&"uScrollOriginDir", originDir)
	cMat.set_shader_parameter(&"uRevealFrontA", 9999.0)

	# Deep fountain-pen navy charcoal ink on warm cream draft paper
	var nMat: ShaderMaterial = ShaderMaterial.new()
	nMat.shader = flatMathShader
	nMat.set_shader_parameter(&"uTintColor", Vector3(0.09, 0.12, 0.24))
	nMat.set_shader_parameter(&"uTopAxis", Vector3(0.0, 0.0, 1.0))
	nMat.set_shader_parameter(&"uUseVertexColor", 0.0)
	nMat.set_shader_parameter(&"uIsText", 1.0)
	nMat.set_shader_parameter(&"uScrollOriginDir", originDir)
	nMat.set_shader_parameter(&"uRevealFrontA", 9999.0)

	# Classic crimson red-pen annotation ink on warm cream draft paper
	var rMat: ShaderMaterial = ShaderMaterial.new()
	rMat.shader = flatMathShader
	rMat.set_shader_parameter(&"uTintColor", Vector3(0.72, 0.13, 0.26))
	rMat.set_shader_parameter(&"uTopAxis", Vector3(0.0, 0.0, 1.0))
	rMat.set_shader_parameter(&"uUseVertexColor", 0.0)
	rMat.set_shader_parameter(&"uIsText", 1.0)
	rMat.set_shader_parameter(&"uScrollOriginDir", originDir)
	rMat.set_shader_parameter(&"uRevealFrontA", 9999.0)

	# Deep cobalt ballpoint-pen indigo ink on warm cream draft paper
	var gMat: ShaderMaterial = ShaderMaterial.new()
	gMat.shader = flatMathShader
	gMat.set_shader_parameter(&"uTintColor", Vector3(0.14, 0.26, 0.54))
	gMat.set_shader_parameter(&"uTopAxis", Vector3(0.0, 0.0, 1.0))
	gMat.set_shader_parameter(&"uUseVertexColor", 0.0)
	gMat.set_shader_parameter(&"uIsText", 1.0)
	gMat.set_shader_parameter(&"uScrollOriginDir", originDir)
	gMat.set_shader_parameter(&"uRevealFrontA", 9999.0)

	return [cMat, nMat, rMat, gMat]

func collectIslandRoutePolyline(t0: float, t1: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	var pStart: Vector3 = level.routePosition(t0 - 0.04)
	pts.append(Vector2(pStart.x, pStart.z))
	var idx0: int = level.turns.bsearch(t0 + 0.0001)
	var idx1: int = level.turns.bsearch(t1 - 0.0001)
	for ti: int in range(idx0, idx1):
		var tt: float = float(level.turns[ti])
		if tt > t0 + 0.0001 and tt < t1 - 0.0001:
			var pt: Vector3 = level.routePosition(tt)
			pts.append(Vector2(pt.x, pt.z))
	var pEnd: Vector3 = level.routePosition(t1 + 0.04)
	pts.append(Vector2(pEnd.x, pEnd.z))
	return pts

func distPointToSegment2D(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var lenSq: float = ab.length_squared()
	if lenSq < 0.000001:
		return p.distance_to(a)
	var t: float = clampf((p - a).dot(ab) / lenSq, 0.0, 1.0)
	return p.distance_to(a + ab * t)

func minDistToPolyline2D(p: Vector2, poly: PackedVector2Array) -> float:
	var bestSq: float = 1e18
	var px: float = p.x
	var py: float = p.y
	var count: int = poly.size() - 1
	for i: int in range(count):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[i + 1]
		var abx: float = b.x - a.x
		var aby: float = b.y - a.y
		var lenSq: float = abx * abx + aby * aby
		var dx: float
		var dy: float
		if lenSq < 0.000001:
			dx = px - a.x
			dy = py - a.y
		else:
			var t: float = clampf(((px - a.x) * abx + (py - a.y) * aby) / lenSq, 0.0, 1.0)
			dx = px - (a.x + abx * t)
			dy = py - (a.y + aby * t)
		var dSq: float = dx * dx + dy * dy
		if dSq < bestSq:
			bestSq = dSq
	return sqrt(bestSq)

func isPolylineClearanceSafe(p: Vector2, poly: PackedVector2Array, reqDist: float) -> bool:
	var reqSq: float = reqDist * reqDist
	var px: float = p.x
	var py: float = p.y
	var count: int = poly.size() - 1
	for i: int in range(count):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[i + 1]
		var abx: float = b.x - a.x
		var aby: float = b.y - a.y
		var lenSq: float = abx * abx + aby * aby
		var dx: float
		var dy: float
		if lenSq < 0.000001:
			dx = px - a.x
			dy = py - a.y
		else:
			var t: float = clampf(((px - a.x) * abx + (py - a.y) * aby) / lenSq, 0.0, 1.0)
			dx = px - (a.x + abx * t)
			dy = py - (a.y + aby * t)
		if dx * dx + dy * dy < reqSq:
			return false
	return true

func saToWorldXZ(refXZ: Vector2, sVal: float, aVal: float) -> Vector2:
	return refXZ + Vector2(SIDE.x, SIDE.z) * sVal + Vector2(ALONG.x, ALONG.z) * aVal

func worldXZToSA(refXZ: Vector2, pXZ: Vector2) -> Vector2:
	var d: Vector2 = pXZ - refXZ
	return Vector2(d.x * SIDE.x + d.y * SIDE.z, d.x * ALONG.x + d.y * ALONG.z)

func isPointSafeForFlatObstacle(pXZ: Vector2, halfW: float, boundRefXZ: Vector2, aMin: float, aMax: float, routePts: PackedVector2Array, islandIdx: int) -> bool:
	var sa: Vector2 = worldXZToSA(boundRefXZ, pXZ)
	var sLim: float = sheetHalfWidthFor(islandIdx)
	# Strictly inside continuous draft-paper scroll bounds -> geometrically impossible for any ink curve/text to overhang or float!
	# Leave a clean left margin outside the loose-leaf binder punch holes (sa.x >= -sLim + 1.55)
	if sa.x < -sLim + 1.55 + halfW or sa.x > sLim - 0.42 - halfW:
		return false
	if sa.y < aMin + 0.24 + halfW or sa.y > aMax - 0.22 - halfW:
		return false
	# Keep clean open gallery bay around MilestoneTab_90 (s_rel_scroll=+4.33, a=84.84, outer 4.06x2.81)
	if islandIdx == 0 and sa.x > 2.10 - halfW and sa.x < 6.55 + halfW and sa.y > 83.25 - halfW and sa.y < 86.42 + halfW:
		return false
	return isPolylineClearanceSafe(pXZ, routePts, MATH_OBS_CLEARANCE + halfW)

func addFlatBoxCollider(_obsBody: StaticBody3D, midXZ: Vector2, dirXZ: Vector2, segLen: float, halfW: float, deckY: float) -> void:
	if segLen < 0.04:
		return
	var fLen: float = dirXZ.length()
	if fLen < 0.0001:
		return
	var fx: float = dirXZ.x / fLen
	var fz: float = dirXZ.y / fLen
	var rx: float = -fz * halfW
	var rz: float = fx * halfW
	var hfx: float = fx * (segLen * 0.5)
	var hfz: float = fz * (segLen * 0.5)
	var y0: float = deckY
	var y1: float = deckY + MATH_COLLIDER_HEIGHT
	var p00: Vector3 = Vector3(midXZ.x - rx - hfx, y0, midXZ.y - rz - hfz)
	var p10: Vector3 = Vector3(midXZ.x + rx - hfx, y0, midXZ.y + rz - hfz)
	var p11: Vector3 = Vector3(midXZ.x + rx + hfx, y0, midXZ.y + rz + hfz)
	var p01: Vector3 = Vector3(midXZ.x - rx + hfx, y0, midXZ.y - rz + hfz)
	var q00: Vector3 = Vector3(p00.x, y1, p00.z)
	var q10: Vector3 = Vector3(p10.x, y1, p10.z)
	var q11: Vector3 = Vector3(p11.x, y1, p11.z)
	var q01: Vector3 = Vector3(p01.x, y1, p01.z)
	var base: int = _flatColFaces.size()
	_flatColFaces.resize(base + 24)
	# 4 vertical side faces (8 triangles) matching exact oriented box footprint & height
	_flatColFaces[base] = p00; _flatColFaces[base + 1] = p10; _flatColFaces[base + 2] = q10
	_flatColFaces[base + 3] = p00; _flatColFaces[base + 4] = q10; _flatColFaces[base + 5] = q00
	_flatColFaces[base + 6] = p10; _flatColFaces[base + 7] = p11; _flatColFaces[base + 8] = q11
	_flatColFaces[base + 9] = p10; _flatColFaces[base + 10] = q11; _flatColFaces[base + 11] = q10
	_flatColFaces[base + 12] = p11; _flatColFaces[base + 13] = p01; _flatColFaces[base + 14] = q01
	_flatColFaces[base + 15] = p11; _flatColFaces[base + 16] = q01; _flatColFaces[base + 17] = q11
	_flatColFaces[base + 18] = p01; _flatColFaces[base + 19] = p00; _flatColFaces[base + 20] = q00
	_flatColFaces[base + 21] = p01; _flatColFaces[base + 22] = q00; _flatColFaces[base + 23] = q01

func addFlatRibbonSegment(
	st: SurfaceTool,
	obsBody: StaticBody3D,
	aW: Vector2,
	bW: Vector2,
	anchorXZ: Vector2,
	deckY: float,
	halfW: float,
	height: float,
	col: Color,
	refXZ: Vector2,
	aMin: float,
	aMax: float,
	routePts: PackedVector2Array,
	islandIdx: int,
	addCollider: bool = true,
	extendCaps: float = 0.0,
	skipSafetyCheck: bool = false
) -> void:
	var midW: Vector2 = (aW + bW) * 0.5
	if not skipSafetyCheck:
		if not isPointSafeForFlatObstacle(aW, halfW, refXZ, aMin, aMax, routePts, islandIdx):
			return
		if not isPointSafeForFlatObstacle(bW, halfW, refXZ, aMin, aMax, routePts, islandIdx):
			return
		if not isPointSafeForFlatObstacle(midW, halfW, refXZ, aMin, aMax, routePts, islandIdx):
			return
	var delta: Vector2 = bW - aW
	var segLen: float = delta.length()
	if segLen < 0.015:
		return
	var dir2: Vector2 = delta / segLen
	var right2: Vector2 = Vector2(-dir2.y, dir2.x)
	var aExt: Vector2 = aW - dir2 * extendCaps
	var bExt: Vector2 = bW + dir2 * extendCaps
	var aL2: Vector2 = aExt - right2 * halfW - anchorXZ
	var aR2: Vector2 = aExt + right2 * halfW - anchorXZ
	var bL2: Vector2 = bExt - right2 * halfW - anchorXZ
	var bR2: Vector2 = bExt + right2 * halfW - anchorXZ

	var pAL0: Vector3 = Vector3(aL2.x, 0.0, aL2.y)
	var pAR0: Vector3 = Vector3(aR2.x, 0.0, aR2.y)
	var pBL0: Vector3 = Vector3(bL2.x, 0.0, bL2.y)
	var pBR0: Vector3 = Vector3(bR2.x, 0.0, bR2.y)
	var pAL1: Vector3 = Vector3(aL2.x, height, aL2.y)
	var pAR1: Vector3 = Vector3(aR2.x, height, aR2.y)
	var pBL1: Vector3 = Vector3(bL2.x, height, bL2.y)
	var pBR1: Vector3 = Vector3(bR2.x, height, bR2.y)

	var nLeft: Vector3 = Vector3(-right2.x, 0.0, -right2.y)
	var nRight: Vector3 = Vector3(right2.x, 0.0, right2.y)
	var nBack: Vector3 = Vector3(-dir2.x, 0.0, -dir2.y)
	var nFwd: Vector3 = Vector3(dir2.x, 0.0, dir2.y)

	# Flat luminous top face resting solidly on deckY via vertical side walls (0.00 -> height)
	emitQuadOriented(st, pAL1, pAR1, pBR1, pBL1, Vector3.UP, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, Vector2.ZERO, col, col, col, col)
	emitQuadOriented(st, pAL0, pAL1, pBL1, pBL0, nLeft, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, Vector2.ZERO, col, col, col, col)
	emitQuadOriented(st, pAR1, pAR0, pBR0, pBR1, nRight, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, Vector2.ZERO, col, col, col, col)
	emitQuadOriented(st, pAL0, pAR0, pAR1, pAL1, nBack, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, Vector2.ZERO, col, col, col, col)
	emitQuadOriented(st, pBR0, pBL0, pBL1, pBR1, nFwd, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, Vector2.ZERO, col, col, col, col)

	if addCollider:
		addFlatBoxCollider(obsBody, midW, dir2, segLen + extendCaps * 1.4, halfW, deckY)

func addFlatSegmentedLine(
	st: SurfaceTool,
	obsBody: StaticBody3D,
	startW: Vector2,
	endW: Vector2,
	anchorXZ: Vector2,
	deckY: float,
	halfW: float,
	height: float,
	col: Color,
	refXZ: Vector2,
	aMin: float,
	aMax: float,
	routePts: PackedVector2Array,
	islandIdx: int,
	addCollider: bool = true
) -> void:
	var totalLen: float = startW.distance_to(endW)
	if totalLen < 0.02:
		return
	var steps: int = maxi(1, int(ceil(totalLen / 0.65)))
	var runStart: Vector2 = Vector2.ZERO
	var inRun: bool = false
	for si: int in range(steps):
		var a: Vector2 = startW.lerp(endW, float(si) / float(steps))
		var b: Vector2 = startW.lerp(endW, float(si + 1) / float(steps))
		var mid: Vector2 = (a + b) * 0.5
		var safe: bool = (
			isPointSafeForFlatObstacle(a, halfW, refXZ, aMin, aMax, routePts, islandIdx)
			and isPointSafeForFlatObstacle(b, halfW, refXZ, aMin, aMax, routePts, islandIdx)
			and isPointSafeForFlatObstacle(mid, halfW, refXZ, aMin, aMax, routePts, islandIdx)
		)
		if safe:
			if not inRun:
				runStart = a
				inRun = true
			if si == steps - 1:
				addFlatRibbonSegment(st, obsBody, runStart, b, anchorXZ, deckY, halfW, height, col, refXZ, aMin, aMax, routePts, islandIdx, addCollider, halfW * 0.25)
		elif inRun:
			addFlatRibbonSegment(st, obsBody, runStart, a, anchorXZ, deckY, halfW, height, col, refXZ, aMin, aMax, routePts, islandIdx, addCollider, halfW * 0.25)
			inRun = false

func addFlatPolylineCurve(
	st: SurfaceTool,
	obsBody: StaticBody3D,
	pts: PackedVector2Array,
	anchorXZ: Vector2,
	deckY: float,
	halfW: float,
	height: float,
	colA: Color,
	colB: Color,
	refXZ: Vector2,
	aMin: float,
	aMax: float,
	routePts: PackedVector2Array,
	islandIdx: int,
	colliderStride: int = 2,
	recordOutline: bool = true
) -> void:
	if pts.size() < 2:
		return
	if recordOutline:
		var cMeanRec: Vector2 = Vector2.ZERO
		for pRec: Vector2 in pts:
			cMeanRec += pRec
		var cSARec: Vector2 = worldXZToSA(refXZ, cMeanRec / float(pts.size()))
		flatHeartOutlines.append({"pts": pts, "halfW": halfW, "sa": cSARec, "idx": flatHeartOutlines.size()})
	var nPts: int = pts.size()
	var ptSafe: PackedByteArray = PackedByteArray()
	ptSafe.resize(nPts)
	for pi: int in range(nPts):
		ptSafe[pi] = 1 if isPointSafeForFlatObstacle(pts[pi], halfW, refXZ, aMin, aMax, routePts, islandIdx) else 0
	var clippedCnt: int = 0
	for i: int in range(nPts - 1):
		var press: float = 0.94 + 0.06 * sin(float(i) * 0.42)
		var segCol: Color = Color(colA.r * press, colA.g * press, colA.b * press, 1.0)
		var midSeg: Vector2 = (pts[i] + pts[i + 1]) * 0.5
		var segSafe: bool = ptSafe[i] == 1 and ptSafe[i + 1] == 1 and isPointSafeForFlatObstacle(midSeg, halfW, refXZ, aMin, aMax, routePts, islandIdx)
		if not segSafe:
			clippedCnt += 1
		else:
			addFlatRibbonSegment(st, obsBody, pts[i], pts[i + 1], anchorXZ, deckY, halfW, height, segCol, refXZ, aMin, aMax, routePts, islandIdx, false, halfW * 0.45, true)
	if clippedCnt > 0:
		var cMean: Vector2 = Vector2.ZERO
		for p: Vector2 in pts:
			cMean += p
		var cSA: Vector2 = worldXZToSA(refXZ, cMean / float(pts.size()))
		clippedCurveReports.append("S%d curve@(%.2f,%.2f) clipped=%d/%d" % [islandIdx + 1, cSA.x, cSA.y, clippedCnt, pts.size() - 1])
	# Exact stroke-hugging Layer-3 colliders strictly along the curve geometry itself (zero hidden axis boxes!)
	var stride: int = maxi(1, colliderStride)
	var ci: int = 0
	while ci < nPts - 1:
		var cj: int = mini(nPts - 1, ci + stride)
		var aW: Vector2 = pts[ci]
		var bW: Vector2 = pts[cj]
		var midW: Vector2 = (aW + bW) * 0.5
		if (
			ptSafe[ci] == 1
			and ptSafe[cj] == 1
			and isPointSafeForFlatObstacle(midW, halfW, refXZ, aMin, aMax, routePts, islandIdx)
		):
			var d: Vector2 = bW - aW
			var ln: float = d.length()
			if ln > 0.03:
				addFlatBoxCollider(obsBody, midW, d / ln, ln + halfW * 0.85, halfW * 1.08, deckY)
		ci = cj

func addFlatEquationObstacle(
	parent: Node3D,
	obsBody: StaticBody3D,
	placeRefXZ: Vector2,
	boundRefXZ: Vector2,
	sCenter: float,
	aCenter: float,
	yawDeg: float,
	content: String,
	fontSize: int,
	mat: ShaderMaterial,
	anchorPos: Vector3,
	deckY: float,
	aMin: float,
	aMax: float,
	routePts: PackedVector2Array,
	islandIdx: int,
	addCollider: bool = false
) -> void:
	# TextMesh lies 100% FLAT on the draft-paper surface (pure handwritten annotation ink; path limiting comes strictly from the curves!)
	var textMeshRes: Mesh
	var aabb: AABB
	var baked: Dictionary = WEMRuntimeCache.getBakedAloneText(content, fontSize)
	if not baked.is_empty():
		textMeshRes = baked["mesh"] as Mesh
		aabb = baked["aabb"] as AABB
	else:
		var tm: TextMesh = TextMesh.new()
		tm.text = content
		tm.font = MATH_FONT
		tm.font_size = fontSize
		tm.pixel_size = 0.0216
		tm.depth = MATH_TEXT_DEPTH
		tm.curve_step = 2.8
		aabb = tm.get_aabb()
		textMeshRes = tm
		var captureKey: String = "%s|%d" % [content, fontSize]
		if not bakedTextCapture.has(captureKey):
			bakedTextCapture[captureKey] = {"mesh": tm, "aabb": aabb}
	var halfX: float = aabb.size.x * 0.5
	var halfY: float = aabb.size.y * 0.5

	var flatBasis: Basis = Basis(Vector3.UP, deg_to_rad(yawDeg)) * Basis(SIDE, ALONG, Vector3.UP)
	var centerXZ: Vector2 = saToWorldXZ(placeRefXZ, sCenter, aCenter)
	var xDir2: Vector2 = Vector2(flatBasis.x.x, flatBasis.x.z)
	var yDir2: Vector2 = Vector2(flatBasis.y.x, flatBasis.y.z)

	var safeForCol: bool = true
	if addCollider:
		for sx: float in [-halfX, 0.0, halfX]:
			for sy: float in [-halfY, 0.0, halfY]:
				var probe: Vector2 = centerXZ + xDir2 * sx + yDir2 * sy
				if not isPointSafeForFlatObstacle(probe, 0.06, boundRefXZ, aMin, aMax, routePts, islandIdx):
					safeForCol = false
					break
			if not safeForCol:
				break

	var center3: Vector3 = Vector3(centerXZ.x, deckY + MATH_TEXT_DEPTH * 0.5, centerXZ.y)
	var localPos: Vector3 = center3 - anchorPos
	var meshCenterOffset: Vector3 = flatBasis * Vector3(-aabb.get_center().x, -aabb.get_center().y, -aabb.get_center().z)

	var view: MeshInstance3D = MeshInstance3D.new()
	view.name = "FlatMathEq_" + content.substr(0, 8).strip_edges()
	view.mesh = textMeshRes
	view.material_override = mat
	view.transform = Transform3D(flatBasis, localPos + meshCenterOffset)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.visibility_range_end = 195.0
	parent.add_child(view)

	if addCollider and safeForCol and aabb.size.x > 0.15 and aabb.size.y > 0.15:
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(aabb.size.x, MATH_COLLIDER_HEIGHT, aabb.size.y)
		var col: CollisionShape3D = CollisionShape3D.new()
		col.shape = box
		var colBasis: Basis = Basis(Vector3(xDir2.x, 0.0, xDir2.y).normalized(), Vector3.UP, Vector3(yDir2.x, 0.0, yDir2.y).normalized())
		col.transform = Transform3D(colBasis, Vector3(centerXZ.x, deckY + MATH_COLLIDER_HEIGHT * 0.5, centerXZ.y))
		obsBody.add_child(col)

func buildLocal2DFrame(yawDeg: float) -> Array[Vector2]:
	var rotB: Basis = Basis(Vector3.UP, deg_to_rad(yawDeg))
	var x3: Vector3 = rotB * SIDE
	var y3: Vector3 = rotB * ALONG
	return [Vector2(x3.x, x3.z).normalized(), Vector2(y3.x, y3.z).normalized()]

func makeImplicitAlgebraicHeartPts(center: Vector2, uDir: Vector2, vDir: Vector2, scaleVal: float) -> PackedVector2Array:
	# Exact bisection solve of iconic (x^2 + y^2 - 1)^3 - x^2 y^3 = 0 along 64 polar rays (zero singularities!)
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(65):
		var th: float = TAU * float(i) / 64.0
		var c: float = cos(th)
		var s: float = sin(th)
		var k: float = c * c * s * s * s
		var lo: float = 0.02
		var hi: float = 2.15
		for _it: int in range(18):
			var mid: float = 0.5 * (lo + hi)
			var m2: float = mid * mid
			var t1: float = m2 - 1.0
			var fVal: float = t1 * t1 * t1 - (m2 * m2 * mid) * k
			if fVal < 0.0:
				lo = mid
			else:
				hi = mid
		var r: float = 0.5 * (lo + hi)
		pts.append(center + uDir * (r * c * scaleVal) + vDir * ((r * s - 0.10) * scaleVal))
	return pts

func makeParametricHeartPts(center: Vector2, uDir: Vector2, vDir: Vector2, scaleVal: float) -> PackedVector2Array:
	# Classic tall trigonometric heart: x = 16 sin^3(t), y = 13 cos(t) - 5 cos(2t) - 2 cos(3t) - cos(4t)
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(57):
		var ang: float = TAU * float(i) / 56.0
		var hx: float = pow(sin(ang), 3.0)
		var hy: float = (13.0 * cos(ang) - 5.0 * cos(2.0 * ang) - 2.0 * cos(3.0 * ang) - cos(4.0 * ang)) / 16.0
		pts.append(center + uDir * (hx * scaleVal) + vDir * ((hy + 0.12) * scaleVal))
	return pts

func makeCardioidPts(center: Vector2, uDir: Vector2, vDir: Vector2, scaleVal: float, useCos: bool = false) -> PackedVector2Array:
	# Descartes' polar cardioid: r = a(1 - sin theta) or rotated r = a(1 - cos theta)
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(57):
		var th: float = TAU * float(i) / 56.0
		var r: float = (1.0 - cos(th)) if useCos else (1.0 - sin(th))
		var lx: float = r * cos(th) + (0.62 if useCos else 0.0)
		var ly: float = r * sin(th) + (0.0 if useCos else 0.62)
		pts.append(center + uDir * (lx * scaleVal) + vDir * (ly * scaleVal))
	return pts

func makeCubeRootHeartPts(center: Vector2, uDir: Vector2, vDir: Vector2, scaleVal: float) -> PackedVector2Array:
	# Explicit algebraic heart: x^2 + (y - |x|^(2/3))^2 = 1 -> y = |x|^(2/3) +/- sqrt(1 - x^2)
	var pts: PackedVector2Array = PackedVector2Array()
	var halfN: int = 28
	for i: int in range(halfN + 1):
		var u: float = float(i) / float(halfN)
		var x: float = -cos(u * PI)
		var baseY: float = pow(absf(x), 2.0 / 3.0)
		var dy: float = sqrt(maxf(0.0, 1.0 - x * x))
		pts.append(center + uDir * (x * scaleVal) + vDir * ((baseY + dy - 0.36) * scaleVal))
	for i: int in range(1, halfN + 1):
		var u: float = float(i) / float(halfN)
		var x: float = cos(u * PI)
		var baseY: float = pow(absf(x), 2.0 / 3.0)
		var dy: float = sqrt(maxf(0.0, 1.0 - x * x))
		pts.append(center + uDir * (x * scaleVal) + vDir * ((baseY - dy - 0.36) * scaleVal))
	return pts

func makeHeartbeatSineHeartPts(center: Vector2, uDir: Vector2, vDir: Vector2, scaleVal: float, freqK: float = 5.5) -> Dictionary:
	# Iconic oscillating heartbeat love function: y = |x|^(2/3) + sqrt(3 - x^2) * sin(k * pi * x)
	var maxX: float = sqrt(3.0)
	var normScale: float = scaleVal / 1.78
	var outerPts: PackedVector2Array = PackedVector2Array()
	var envN: int = 24
	for i: int in range(envN + 1):
		var x: float = -maxX * cos(PI * float(i) / float(envN))
		var bY: float = pow(absf(x), 2.0 / 3.0)
		var env: float = 0.90 * sqrt(maxf(0.0, 3.0 - x * x))
		outerPts.append(center + uDir * (x * normScale) + vDir * ((bY + env - 0.52) * normScale))
	for i: int in range(1, envN + 1):
		var x: float = maxX * cos(PI * float(i) / float(envN))
		var bY: float = pow(absf(x), 2.0 / 3.0)
		var env: float = 0.90 * sqrt(maxf(0.0, 3.0 - x * x))
		outerPts.append(center + uDir * (x * normScale) + vDir * ((bY - env - 0.52) * normScale))

	var wavePts: PackedVector2Array = PackedVector2Array()
	var waveN: int = 72
	for wi: int in range(waveN + 1):
		var frac: float = float(wi) / float(waveN)
		var x: float = lerpf(-maxX * 0.985, maxX * 0.985, frac)
		var bY: float = pow(absf(x), 2.0 / 3.0)
		var env: float = 0.84 * sqrt(maxf(0.0, 3.0 - x * x))
		var y: float = bY + env * sin(freqK * PI * x / maxX)
		wavePts.append(center + uDir * (x * normScale) + vDir * ((y - 0.52) * normScale))
	return {"outer": outerPts, "wave": wavePts}

func makeDiamondHeartPts(center: Vector2, uDir: Vector2, vDir: Vector2, scaleVal: float) -> PackedVector2Array:
	# Sharp crystal origami heart: |x| + |y - sqrt(|x|)| = 1
	var pts: PackedVector2Array = PackedVector2Array()
	var halfN: int = 24
	for i: int in range(halfN + 1):
		var x: float = lerpf(-1.0, 1.0, float(i) / float(halfN))
		var sy: float = sqrt(absf(x))
		var dy: float = 1.0 - absf(x)
		pts.append(center + uDir * (x * scaleVal) + vDir * ((sy + dy - 0.28) * scaleVal))
	for i: int in range(1, halfN + 1):
		var x: float = lerpf(1.0, -1.0, float(i) / float(halfN))
		var sy: float = sqrt(absf(x))
		var dy: float = 1.0 - absf(x)
		pts.append(center + uDir * (x * scaleVal) + vDir * ((sy - dy - 0.28) * scaleVal))
	return pts

func makePolarSwollenHeartPts(center: Vector2, uDir: Vector2, vDir: Vector2, scaleVal: float) -> PackedVector2Array:
	# Wolfram polar heart curve: r = 2 - 2 sin(theta) + sin(theta) * sqrt(|cos(theta)|) / (sin(theta) + 1.4)
	var pts: PackedVector2Array = PackedVector2Array()
	var normS: float = scaleVal * 0.42
	for i: int in range(65):
		var th: float = TAU * float(i) / 64.0
		var s: float = sin(th)
		var c: float = cos(th)
		var r: float = 2.0 - 2.0 * s + s * sqrt(absf(c)) / (s + 1.4)
		pts.append(center + uDir * (r * c * normS) + vDir * ((r * s + 1.45) * normS))
	return pts

func addInequalityHeartWithHatch(
	st: SurfaceTool,
	obsBody: StaticBody3D,
	center: Vector2,
	uDir: Vector2,
	vDir: Vector2,
	scaleVal: float,
	outlineColA: Color,
	outlineColB: Color,
	hatchCol: Color,
	anchorXZ: Vector2,
	deckY: float,
	refXZ: Vector2,
	aMin: float,
	aMax: float,
	routePts: PackedVector2Array,
	islandIdx: int
) -> void:
	# Shaded heart inequality: x^2 + (5y/4 - sqrt(|x|))^2 <= 1 (outline + scratchpad diagonal shading strokes!)
	var pts: PackedVector2Array = PackedVector2Array()
	var halfN: int = 24
	for i: int in range(halfN + 1):
		var x: float = -cos(PI * float(i) / float(halfN))
		var rootX: float = sqrt(absf(x))
		var dy: float = sqrt(maxf(0.0, 1.0 - x * x))
		var yTop: float = 0.8 * (rootX + dy)
		pts.append(center + uDir * (x * scaleVal) + vDir * ((yTop - 0.34) * scaleVal))
	for i: int in range(1, halfN + 1):
		var x: float = cos(PI * float(i) / float(halfN))
		var rootX: float = sqrt(absf(x))
		var dy: float = sqrt(maxf(0.0, 1.0 - x * x))
		var yBot: float = 0.8 * (rootX - dy)
		pts.append(center + uDir * (x * scaleVal) + vDir * ((yBot - 0.34) * scaleVal))
	addFlatPolylineCurve(st, obsBody, pts, anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, outlineColA, outlineColB, refXZ, aMin, aMax, routePts, islandIdx, 2)
	# Delicate hand-drawn fine-liner inequality shading hatches inside the heart (vertical chords at x = -0.68..+0.68)
	for hx: float in [-0.66, -0.34, 0.0, 0.34, 0.66]:
		var rootX: float = sqrt(absf(hx))
		var dy: float = sqrt(maxf(0.0, 1.0 - hx * hx)) * 0.86
		var pBot: Vector2 = center + uDir * (hx * scaleVal) + vDir * ((0.8 * (rootX - dy) - 0.34) * scaleVal)
		var pTop: Vector2 = center + uDir * (hx * scaleVal) + vDir * ((0.8 * (rootX + dy) - 0.34) * scaleVal)
		addFlatSegmentedLine(st, obsBody, pBot, pTop, anchorXZ, deckY, 0.032, MATH_CURVE_HEIGHT * 0.72, hatchCol, refXZ, aMin, aMax, routePts, islandIdx, false)

func buildFlatMathSheetObstacles(islandIdx: int, t0: float, t1: float, parentView: Node3D, anchorPos: Vector3, deckY: float, sheetOriginPt: Vector3) -> Array[ShaderMaterial]:
	# ONE Grand Continuous Floating LOVE Draft-Paper Scroll (177.18..188.66s) unrolling smoothly all the way to the Marble Freedom Door!
	# Evenly distributes 8 famous LOVE / HEART curve families + skewed fountain-pen & crimson-pen ink equations (100% flat-laid Layer-3 solid obstacles, ZERO axes!).
	var mathRoot: Node3D = Node3D.new()
	mathRoot.name = "FlatMathObstacles_I%d" % (islandIdx + 1)
	parentView.add_child(mathRoot)

	var obsBody: StaticBody3D = StaticBody3D.new()
	obsBody.name = "AloneMathObstacleBody_I%d" % (islandIdx + 1)
	obsBody.collision_layer = 4
	obsBody.collision_mask = 0
	add_child(obsBody)
	mathObstacleBodies.append(obsBody)
	_flatColFaces = PackedVector3Array()
	if road != null and road.get("obstacleBodies") is Array:
		(road.obstacleBodies as Array).append(obsBody)

	var pStart: Vector3 = level.routePosition(t0)
	var pEnd: Vector3 = level.routePosition(t1)
	var sheetMats: Array[ShaderMaterial] = makeSheetMathMaterials(sheetOriginPt)
	mathCurveMaterial = sheetMats[0]
	mathTextIvoryMaterial = sheetMats[1]
	mathTextRoseMaterial = sheetMats[2]
	mathTextGoldMaterial = sheetMats[3]
	var boundXZ: Vector2 = Vector2(sheetOriginPt.x, sheetOriginPt.z)
	var p0XZ: Vector2 = Vector2(pStart.x, pStart.z)
	var anchorXZ: Vector2 = Vector2(anchorPos.x, anchorPos.z)
	var lenA: float = (pEnd - pStart).dot(ALONG)
	var aMin: float = -0.35
	var aMax: float = maxf(aMin + 2.5, lenA - 0.62)
	var routePts: PackedVector2Array = collectIslandRoutePolyline(t0, t1)

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Rich single-pen fountain-pen & red-pen ink palette against warm archival cream draft paper
	# ZERO coordinate axes anywhere on the scroll — pure slim delicate love curves themselves form all corridor constraints!
	var navyInk: Color = Color("18203c")
	var crimsonInk: Color = Color("bc1e44")
	var indigoInk: Color = Color("224692")
	var plumInk: Color = Color("6b1d52")

	# Sub-section reference anchors along the continuous scroll (preserving exact tuned world positions + seamless bridges!)
	var r0: Vector2 = p0XZ
	var pS1: Vector3 = level.routePosition(178.678)
	var r1: Vector2 = Vector2(pS1.x, pS1.z)
	var pS2: Vector3 = level.routePosition(181.450)
	var r2: Vector2 = Vector2(pS2.x, pS2.z)
	var pS3: Vector3 = level.routePosition(182.386)
	var r3: Vector2 = Vector2(pS3.x, pS3.z)
	var pS4: Vector3 = level.routePosition(185.142)
	var r4: Vector2 = Vector2(pS4.x, pS4.z)
	var pS5: Vector3 = level.routePosition(187.016)
	var r5: Vector2 = Vector2(pS5.x, pS5.z)

	# =========================================================================
	# SPREAD 1 ("I've studied", 177.180..178.514s) — tight intimate love-sketch corridor
	# =========================================================================
	var f10: Array[Vector2] = buildLocal2DFrame(-32.0)
	addFlatPolylineCurve(st, obsBody, makeCardioidPts(saToWorldXZ(r0, -0.52, 2.80), f10[0], f10[1], 1.00, false), anchorXZ, deckY, 0.068, MATH_CURVE_HEIGHT, plumInk, plumInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f10r: Array[Vector2] = buildLocal2DFrame(24.0)
	addFlatPolylineCurve(st, obsBody, makeCubeRootHeartPts(saToWorldXZ(r0, 4.95, 1.85), f10r[0], f10r[1], 0.96), anchorXZ, deckY, 0.068, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f11: Array[Vector2] = buildLocal2DFrame(-29.0)
	addFlatPolylineCurve(st, obsBody, makeImplicitAlgebraicHeartPts(saToWorldXZ(r0, 4.55, 5.40), f11[0], f11[1], 1.78), anchorXZ, deckY, 0.076, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatEquationObstacle(mathRoot, obsBody, r0, boundXZ, 9.65, 1.95, 22.0, "(x² + y² − 1)³ − x²y³ = 0", 29, mathTextRoseMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)

	var f14: Array[Vector2] = buildLocal2DFrame(33.0)
	addFlatPolylineCurve(st, obsBody, makeDiamondHeartPts(saToWorldXZ(r0, 3.22, 10.10), f14[0], f14[1], 1.24), anchorXZ, deckY, 0.072, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f12: Array[Vector2] = buildLocal2DFrame(26.0)
	addFlatPolylineCurve(st, obsBody, makeParametricHeartPts(saToWorldXZ(r0, -3.45, 6.04), f12[0], f12[1], 1.70), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatEquationObstacle(mathRoot, obsBody, r0, boundXZ, -6.15, 2.25, -19.0, "(x²+y²−1)³ = x²y³", 34, mathTextIvoryMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)

	var f13: Array[Vector2] = buildLocal2DFrame(-36.0)
	addFlatPolylineCurve(st, obsBody, makeCardioidPts(saToWorldXZ(r0, -2.92, 9.58), f13[0], f13[1], 1.08, false), anchorXZ, deckY, 0.070, MATH_CURVE_HEIGHT, plumInk, plumInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	# Clean non-overlapping heart plugging Spot 1 (T498 left corridor gap between f13 & fb1L, zero stroke overlap!)
	var fSpot1: Array[Vector2] = buildLocal2DFrame(-18.0)
	addFlatPolylineCurve(st, obsBody, makeDiamondHeartPts(saToWorldXZ(r0, -3.72, 12.06), fSpot1[0], fSpot1[1], 1.06), anchorXZ, deckY, 0.070, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	# Seamless bridge 1->2 (tightly frames Turn 498 -> Turn 499 corridor!)
	var fb1L: Array[Vector2] = buildLocal2DFrame(28.0)
	addFlatPolylineCurve(st, obsBody, makeParametricHeartPts(saToWorldXZ(r0, -2.58, 14.38), fb1L[0], fb1L[1], 1.32), anchorXZ, deckY, 0.072, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	var fb1R: Array[Vector2] = buildLocal2DFrame(-27.0)
	addFlatPolylineCurve(st, obsBody, makeCardioidPts(saToWorldXZ(r0, 3.85, 13.70), fb1R[0], fb1R[1], 1.18, true), anchorXZ, deckY, 0.070, MATH_CURVE_HEIGHT, plumInk, plumInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	# =========================================================================
	# SPREAD 2 ("how to properly lo-o-ove", 178.678..181.280s)
	# =========================================================================
	var f20: Array[Vector2] = buildLocal2DFrame(-34.0)
	addFlatPolylineCurve(st, obsBody, makeCardioidPts(saToWorldXZ(r1, 3.18, 3.85), f20[0], f20[1], 1.15, false), anchorXZ, deckY, 0.070, MATH_CURVE_HEIGHT, plumInk, plumInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f21: Array[Vector2] = buildLocal2DFrame(26.0)
	addFlatPolylineCurve(st, obsBody, makeCardioidPts(saToWorldXZ(r1, 3.52, 8.55), f21[0], f21[1], 1.38, false), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f22: Array[Vector2] = buildLocal2DFrame(-32.0)
	addFlatPolylineCurve(st, obsBody, makeCardioidPts(saToWorldXZ(r1, 3.74, 13.15), f22[0], f22[1], 1.35, true), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f23: Array[Vector2] = buildLocal2DFrame(29.0)
	addFlatPolylineCurve(st, obsBody, makeImplicitAlgebraicHeartPts(saToWorldXZ(r1, 4.18, 17.70), f23[0], f23[1], 1.66), anchorXZ, deckY, 0.076, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f24: Array[Vector2] = buildLocal2DFrame(-24.0)
	var hb24: Dictionary = makeHeartbeatSineHeartPts(saToWorldXZ(r1, 3.88, 22.15), f24[0], f24[1], 1.86, 4.4)
	addFlatPolylineCurve(st, obsBody, hb24["outer"] as PackedVector2Array, anchorXZ, deckY, 0.060, MATH_CURVE_HEIGHT * 0.90, navyInk, navyInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatPolylineCurve(st, obsBody, hb24["wave"] as PackedVector2Array, anchorXZ, deckY, 0.044, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 3, false)

	addFlatEquationObstacle(mathRoot, obsBody, r1, boundXZ, 8.55, 5.65, 24.0, "r = a(1 − sin θ)", 34, mathTextRoseMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)
	addFlatEquationObstacle(mathRoot, obsBody, r1, boundXZ, 8.85, 11.15, -28.0, "r = 1 − cos θ", 32, mathTextGoldMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)
	addFlatEquationObstacle(mathRoot, obsBody, r1, boundXZ, 8.85, 19.85, 19.0, "r = 1 − sin θ", 32, mathTextRoseMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)
	var f24b: Array[Vector2] = buildLocal2DFrame(44.0)
	addFlatPolylineCurve(st, obsBody, makeParametricHeartPts(saToWorldXZ(r1, 8.85, 15.65), f24b[0], f24b[1], 0.84), anchorXZ, deckY, 0.056, MATH_CURVE_HEIGHT * 0.85, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 3)

	var f25a: Array[Vector2] = buildLocal2DFrame(34.0)
	addFlatPolylineCurve(st, obsBody, makeDiamondHeartPts(saToWorldXZ(r1, -2.92, 2.35), f25a[0], f25a[1], 0.94), anchorXZ, deckY, 0.068, MATH_CURVE_HEIGHT, plumInk, plumInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f25: Array[Vector2] = buildLocal2DFrame(-38.0)
	addFlatPolylineCurve(st, obsBody, makeParametricHeartPts(saToWorldXZ(r1, -2.84, 6.10), f25[0], f25[1], 1.46), anchorXZ, deckY, 0.072, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f26: Array[Vector2] = buildLocal2DFrame(26.0)
	addFlatPolylineCurve(st, obsBody, makePolarSwollenHeartPts(saToWorldXZ(r1, -2.44, 10.72), f26[0], f26[1], 1.86), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f27: Array[Vector2] = buildLocal2DFrame(-25.0)
	addFlatPolylineCurve(st, obsBody, makeCubeRootHeartPts(saToWorldXZ(r1, -2.48, 15.25), f27[0], f27[1], 1.62), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f28: Array[Vector2] = buildLocal2DFrame(31.0)
	addFlatPolylineCurve(st, obsBody, makeParametricHeartPts(saToWorldXZ(r1, -2.22, 19.90), f28[0], f28[1], 1.76), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, plumInk, plumInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f29: Array[Vector2] = buildLocal2DFrame(-34.0)
	addFlatPolylineCurve(st, obsBody, makeCardioidPts(saToWorldXZ(r1, -1.94, 24.30), f29[0], f29[1], 1.15, false), anchorXZ, deckY, 0.068, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	addFlatEquationObstacle(mathRoot, obsBody, r1, boundXZ, -7.25, 4.35, -38.0, "r = 2 − 2sinθ + sinθ√|cosθ|/(sinθ+1.4)", 19, mathTextIvoryMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)
	addFlatEquationObstacle(mathRoot, obsBody, r1, boundXZ, -7.25, 23.15, 17.0, "(x² + y² − 1)³ = x²y³", 30, mathTextIvoryMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)
	var f29b: Array[Vector2] = buildLocal2DFrame(-39.0)
	addFlatPolylineCurve(st, obsBody, makeImplicitAlgebraicHeartPts(saToWorldXZ(r1, -7.35, 13.15), f29b[0], f29b[1], 0.90), anchorXZ, deckY, 0.056, MATH_CURVE_HEIGHT * 0.85, plumInk, plumInk, boundXZ, aMin, aMax, routePts, islandIdx, 3)

	# Seamless bridge 2->3 (tightly frames Turn 509 -> Turn 510 corridor!)
	var fb2R: Array[Vector2] = buildLocal2DFrame(31.0)
	addFlatPolylineCurve(st, obsBody, makeImplicitAlgebraicHeartPts(saToWorldXZ(r0, 4.66, 41.45), fb2R[0], fb2R[1], 1.36), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	# =========================================================================
	# SPREAD 3 ("Question me, question me", 181.450..182.224s)
	# =========================================================================
	var f31: Array[Vector2] = buildLocal2DFrame(-34.0)
	addFlatPolylineCurve(st, obsBody, makeDiamondHeartPts(saToWorldXZ(r2, -2.92, 3.95), f31[0], f31[1], 1.56), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatEquationObstacle(mathRoot, obsBody, r2, boundXZ, -6.85, 1.15, 15.0, "|x| + |y − √|x|| = 1", 26, mathTextGoldMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)

	var f32: Array[Vector2] = buildLocal2DFrame(29.0)
	addFlatPolylineCurve(st, obsBody, makeCubeRootHeartPts(saToWorldXZ(r2, 3.55, 4.24), f32[0], f32[1], 1.40), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatEquationObstacle(mathRoot, obsBody, r2, boundXZ, 8.65, 3.65, -18.0, "x² + (y − |x|^(2/3))² = 1", 25, mathTextRoseMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)

	# Seamless bridge 3->4 (tightly frames Turn 512 -> Turn 513 corridor!)
	var fb3L: Array[Vector2] = buildLocal2DFrame(26.0)
	addFlatPolylineCurve(st, obsBody, makeCubeRootHeartPts(saToWorldXZ(r0, -3.15, 50.70), fb3L[0], fb3L[1], 1.32), anchorXZ, deckY, 0.072, MATH_CURVE_HEIGHT, plumInk, plumInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	var fb3R: Array[Vector2] = buildLocal2DFrame(-30.0)
	addFlatPolylineCurve(st, obsBody, makeCardioidPts(saToWorldXZ(r0, 4.02, 50.45), fb3R[0], fb3R[1], 1.16, false), anchorXZ, deckY, 0.070, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	# =========================================================================
	# SPREAD 4 ("I can answer all lo-o-ove", 182.386..184.954s)
	# =========================================================================
	var f41: Array[Vector2] = buildLocal2DFrame(36.0)
	addFlatPolylineCurve(st, obsBody, makeDiamondHeartPts(saToWorldXZ(r3, 3.26, 3.75), f41[0], f41[1], 1.24), anchorXZ, deckY, 0.070, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f42: Array[Vector2] = buildLocal2DFrame(-26.0)
	var hb42: Dictionary = makeHeartbeatSineHeartPts(saToWorldXZ(r3, 3.92, 8.45), f42[0], f42[1], 1.88, 4.4)
	addFlatPolylineCurve(st, obsBody, hb42["outer"] as PackedVector2Array, anchorXZ, deckY, 0.060, MATH_CURVE_HEIGHT * 0.90, navyInk, navyInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatPolylineCurve(st, obsBody, hb42["wave"] as PackedVector2Array, anchorXZ, deckY, 0.044, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 3, false)

	var f43: Array[Vector2] = buildLocal2DFrame(27.0)
	addFlatPolylineCurve(st, obsBody, makeCubeRootHeartPts(saToWorldXZ(r3, 4.20, 13.10), f43[0], f43[1], 1.60), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f44: Array[Vector2] = buildLocal2DFrame(26.0)
	addFlatPolylineCurve(st, obsBody, makeParametricHeartPts(saToWorldXZ(r3, 3.98, 17.50), f44[0], f44[1], 1.62), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f45: Array[Vector2] = buildLocal2DFrame(25.0)
	addInequalityHeartWithHatch(st, obsBody, saToWorldXZ(r3, 4.55, 22.05), f45[0], f45[1], 1.64, crimsonInk, crimsonInk, plumInk, anchorXZ, deckY, boundXZ, aMin, aMax, routePts, islandIdx)

	addFlatEquationObstacle(mathRoot, obsBody, r3, boundXZ, 8.65, 2.35, 18.0, "y = |x|^(2/3) + √(3−x²)sin(kπx)", 24, mathTextRoseMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)
	addFlatEquationObstacle(mathRoot, obsBody, r3, boundXZ, 8.75, 15.25, -24.0, "x² + (y − |x|^(2/3))² = 1", 26, mathTextGoldMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)
	addFlatEquationObstacle(mathRoot, obsBody, r3, boundXZ, 9.25, 19.95, 21.0, "x = 16sin³t", 32, mathTextIvoryMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)
	var f45b: Array[Vector2] = buildLocal2DFrame(-45.0)
	addFlatPolylineCurve(st, obsBody, makeCardioidPts(saToWorldXZ(r3, 8.85, 10.65), f45b[0], f45b[1], 0.82, false), anchorXZ, deckY, 0.056, MATH_CURVE_HEIGHT * 0.85, plumInk, plumInk, boundXZ, aMin, aMax, routePts, islandIdx, 3)

	var f46a: Array[Vector2] = buildLocal2DFrame(32.0)
	addFlatPolylineCurve(st, obsBody, makeCardioidPts(saToWorldXZ(r3, -2.68, 2.05), f46a[0], f46a[1], 0.94, false), anchorXZ, deckY, 0.068, MATH_CURVE_HEIGHT, plumInk, plumInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f46: Array[Vector2] = buildLocal2DFrame(-31.0)
	addFlatPolylineCurve(st, obsBody, makeImplicitAlgebraicHeartPts(saToWorldXZ(r3, -2.86, 6.10), f46[0], f46[1], 1.58), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f47: Array[Vector2] = buildLocal2DFrame(-28.0)
	addFlatPolylineCurve(st, obsBody, makeDiamondHeartPts(saToWorldXZ(r3, -2.12, 10.65), f47[0], f47[1], 1.54), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f48: Array[Vector2] = buildLocal2DFrame(-24.0)
	var hb48: Dictionary = makeHeartbeatSineHeartPts(saToWorldXZ(r3, -2.18, 14.95), f48[0], f48[1], 1.84, 4.4)
	addFlatPolylineCurve(st, obsBody, hb48["outer"] as PackedVector2Array, anchorXZ, deckY, 0.060, MATH_CURVE_HEIGHT * 0.90, navyInk, navyInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatPolylineCurve(st, obsBody, hb48["wave"] as PackedVector2Array, anchorXZ, deckY, 0.044, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 3, false)

	var f49: Array[Vector2] = buildLocal2DFrame(-26.0)
	addFlatPolylineCurve(st, obsBody, makePolarSwollenHeartPts(saToWorldXZ(r3, -1.62, 19.65), f49[0], f49[1], 1.78), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, plumInk, plumInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f49c: Array[Vector2] = buildLocal2DFrame(-32.0)
	addFlatPolylineCurve(st, obsBody, makeCardioidPts(saToWorldXZ(r3, -1.32, 24.25), f49c[0], f49c[1], 1.15, false), anchorXZ, deckY, 0.068, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	addFlatEquationObstacle(mathRoot, obsBody, r3, boundXZ, -7.30, 3.65, -38.0, "y = 13cost − 5cos2t − 2cos3t − cos4t", 19, mathTextIvoryMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)
	addFlatEquationObstacle(mathRoot, obsBody, r3, boundXZ, -7.45, 8.65, 24.0, "|x| + |y − √|x|| = 1", 28, mathTextGoldMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)
	addFlatEquationObstacle(mathRoot, obsBody, r3, boundXZ, -7.25, 23.15, -14.0, "x² + (5y/4 − √|x|)² ≤ 1", 28, mathTextIvoryMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)
	var f49b: Array[Vector2] = buildLocal2DFrame(41.0)
	addFlatPolylineCurve(st, obsBody, makeParametricHeartPts(saToWorldXZ(r3, -7.55, 13.85), f49b[0], f49b[1], 0.86), anchorXZ, deckY, 0.056, MATH_CURVE_HEIGHT * 0.85, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 3)

	# Seamless bridge 4->5 (tightly frames Turn 523 -> Turn 524 corridor, plus clean non-overlapping Spot 2 heart!)
	var fb4R: Array[Vector2] = buildLocal2DFrame(-28.0)
	addFlatPolylineCurve(st, obsBody, makeDiamondHeartPts(saToWorldXZ(r0, 5.55, 78.08), fb4R[0], fb4R[1], 1.34), anchorXZ, deckY, 0.072, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	# Clean non-overlapping heart pair plugging Spot 2 (T524 left corridor gap between f49c & f51, zero stroke overlap!)
	var fSpot2a: Array[Vector2] = buildLocal2DFrame(26.0)
	addFlatPolylineCurve(st, obsBody, makeDiamondHeartPts(saToWorldXZ(r0, -2.36, 77.66), fSpot2a[0], fSpot2a[1], 1.12), anchorXZ, deckY, 0.070, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	var fSpot2b: Array[Vector2] = buildLocal2DFrame(-28.0)
	addFlatPolylineCurve(st, obsBody, makeCardioidPts(saToWorldXZ(r0, -3.88, 80.02), fSpot2b[0], fSpot2b[1], 1.06, false), anchorXZ, deckY, 0.070, MATH_CURVE_HEIGHT, plumInk, plumInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	# =========================================================================
	# SPREAD 5 ("I know the algebraic" + 90%, 185.142..186.820s)
	# =========================================================================
	var f51: Array[Vector2] = buildLocal2DFrame(-29.0)
	addFlatPolylineCurve(st, obsBody, makeImplicitAlgebraicHeartPts(saToWorldXZ(r4, -3.05, 3.85), f51[0], f51[1], 1.66), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatEquationObstacle(mathRoot, obsBody, r4, boundXZ, -7.95, 4.15, -34.0, "(x² + y² − 1)³ − x²y³ = 0", 24, mathTextIvoryMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)

	var f52: Array[Vector2] = buildLocal2DFrame(29.0)
	addFlatPolylineCurve(st, obsBody, makePolarSwollenHeartPts(saToWorldXZ(r4, -2.68, 8.38), f52[0], f52[1], 1.84), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatEquationObstacle(mathRoot, obsBody, r4, boundXZ, -6.95, 11.25, -10.0, "r = 2 − 2sinθ + sinθ√|cosθ|/(sinθ+1.4)", 20, mathTextRoseMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)

	var f53: Array[Vector2] = buildLocal2DFrame(-34.0)
	addFlatPolylineCurve(st, obsBody, makeCubeRootHeartPts(saToWorldXZ(r4, -3.02, 13.15), f53[0], f53[1], 1.38), anchorXZ, deckY, 0.072, MATH_CURVE_HEIGHT, plumInk, plumInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	var f54: Array[Vector2] = buildLocal2DFrame(29.0)
	addFlatPolylineCurve(st, obsBody, makeCardioidPts(saToWorldXZ(r4, 3.08, 2.35), f54[0], f54[1], 1.06, false), anchorXZ, deckY, 0.070, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatEquationObstacle(mathRoot, obsBody, r4, boundXZ, 8.85, 2.35, -21.0, "r = 1 − sin θ", 32, mathTextGoldMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)

	# 90% INK STAMP BLOCK SOLID COLLIDER (MilestoneTab_90 plinth ITSELF cleanly blocks T525!)
	addFlatBoxCollider(obsBody, saToWorldXZ(r4, 4.95, 6.02), Vector2(ALONG.x, ALONG.z), 2.82, 2.04, deckY)
	var f55b: Array[Vector2] = buildLocal2DFrame(-38.0)
	addFlatPolylineCurve(st, obsBody, makeParametricHeartPts(saToWorldXZ(r4, 9.25, 6.05), f55b[0], f55b[1], 0.90), anchorXZ, deckY, 0.058, MATH_CURVE_HEIGHT * 0.88, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 3)

	var f56: Array[Vector2] = buildLocal2DFrame(-24.0)
	var hb56: Dictionary = makeHeartbeatSineHeartPts(saToWorldXZ(r4, 3.26, 10.48), f56[0], f56[1], 1.78, 4.4)
	addFlatPolylineCurve(st, obsBody, hb56["outer"] as PackedVector2Array, anchorXZ, deckY, 0.060, MATH_CURVE_HEIGHT * 0.90, navyInk, navyInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatPolylineCurve(st, obsBody, hb56["wave"] as PackedVector2Array, anchorXZ, deckY, 0.044, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 3, false)

	var f57: Array[Vector2] = buildLocal2DFrame(35.0)
	addFlatPolylineCurve(st, obsBody, makeDiamondHeartPts(saToWorldXZ(r4, 2.98, 14.55), f57[0], f57[1], 1.15), anchorXZ, deckY, 0.068, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatEquationObstacle(mathRoot, obsBody, r4, boundXZ, 8.85, 15.65, 12.0, "y = |x|^(2/3) + √(3−x²)sin(kπx)", 22, mathTextIvoryMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)

	# Seamless bridge 5->6 (tightly frames Turn 530 -> Turn 531 corridor!)
	var fb5L: Array[Vector2] = buildLocal2DFrame(24.0)
	addFlatPolylineCurve(st, obsBody, makeCardioidPts(saToWorldXZ(r0, -1.96, 96.45), fb5L[0], fb5L[1], 1.18, false), anchorXZ, deckY, 0.072, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	var fb5R: Array[Vector2] = buildLocal2DFrame(-31.0)
	addFlatPolylineCurve(st, obsBody, makeImplicitAlgebraicHeartPts(saToWorldXZ(r0, 5.16, 96.25), fb5R[0], fb5R[1], 1.10), anchorXZ, deckY, 0.070, MATH_CURVE_HEIGHT, plumInk, plumInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)

	# =========================================================================
	# SPREAD 6 ("expression of lo-o-ove" + Diamond #10, 187.016..188.657s)
	# =========================================================================
	var f61: Array[Vector2] = buildLocal2DFrame(-27.0)
	addInequalityHeartWithHatch(st, obsBody, saToWorldXZ(r5, 3.28, 3.72), f61[0], f61[1], 1.66, crimsonInk, crimsonInk, plumInk, anchorXZ, deckY, boundXZ, aMin, aMax, routePts, islandIdx)
	addFlatEquationObstacle(mathRoot, obsBody, r5, boundXZ, 8.25, 4.35, 26.0, "x² + (5y/4 − √|x|)² ≤ 1", 25, mathTextIvoryMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)

	var f62: Array[Vector2] = buildLocal2DFrame(25.0)
	addFlatPolylineCurve(st, obsBody, makeImplicitAlgebraicHeartPts(saToWorldXZ(r5, 3.38, 8.18), f62[0], f62[1], 1.44), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatEquationObstacle(mathRoot, obsBody, r5, boundXZ, 7.65, 11.15, 14.0, "(x² + y² − 1)³ = x²y³", 25, mathTextRoseMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)

	var f63: Array[Vector2] = buildLocal2DFrame(-26.0)
	addFlatPolylineCurve(st, obsBody, makeParametricHeartPts(saToWorldXZ(r5, 3.58, 12.75), f63[0], f63[1], 1.62), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatEquationObstacle(mathRoot, obsBody, r5, boundXZ, 8.95, 14.35, 17.0, "x = 16sin³t", 30, mathTextGoldMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)

	var f64: Array[Vector2] = buildLocal2DFrame(-37.0)
	addFlatPolylineCurve(st, obsBody, makeDiamondHeartPts(saToWorldXZ(r5, -2.98, 2.25), f64[0], f64[1], 1.15), anchorXZ, deckY, 0.070, MATH_CURVE_HEIGHT, indigoInk, indigoInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatEquationObstacle(mathRoot, obsBody, r5, boundXZ, -8.35, 2.35, 20.0, "|x| + |y − √|x|| = 1", 26, mathTextGoldMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)

	var f65: Array[Vector2] = buildLocal2DFrame(31.0)
	addFlatPolylineCurve(st, obsBody, makeCardioidPts(saToWorldXZ(r5, -2.68, 5.85), f65[0], f65[1], 1.38, false), anchorXZ, deckY, 0.074, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatEquationObstacle(mathRoot, obsBody, r5, boundXZ, -8.15, 5.95, -21.0, "r = a(1 − sin θ)", 32, mathTextRoseMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)

	var f66: Array[Vector2] = buildLocal2DFrame(-22.0)
	var hb66: Dictionary = makeHeartbeatSineHeartPts(saToWorldXZ(r5, -2.42, 10.35), f66[0], f66[1], 1.70, 4.4)
	addFlatPolylineCurve(st, obsBody, hb66["outer"] as PackedVector2Array, anchorXZ, deckY, 0.060, MATH_CURVE_HEIGHT * 0.90, navyInk, navyInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatPolylineCurve(st, obsBody, hb66["wave"] as PackedVector2Array, anchorXZ, deckY, 0.044, MATH_CURVE_HEIGHT, crimsonInk, crimsonInk, boundXZ, aMin, aMax, routePts, islandIdx, 3, false)

	var f67: Array[Vector2] = buildLocal2DFrame(28.0)
	addFlatPolylineCurve(st, obsBody, makeCubeRootHeartPts(saToWorldXZ(r5, -3.02, 13.65), f67[0], f67[1], 1.04), anchorXZ, deckY, 0.070, MATH_CURVE_HEIGHT, plumInk, plumInk, boundXZ, aMin, aMax, routePts, islandIdx, 2)
	addFlatEquationObstacle(mathRoot, obsBody, r5, boundXZ, -7.45, 13.75, 14.0, "x² + (y − |x|^(2/3))² = 1", 24, mathTextIvoryMaterial, anchorPos, deckY, aMin, aMax, routePts, islandIdx, false)

	if not _flatColFaces.is_empty():
		var batchShape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
		batchShape.backface_collision = true
		batchShape.set_faces(_flatColFaces)
		var batchCol: CollisionShape3D = CollisionShape3D.new()
		batchCol.name = "FlatMathBatchCollider_I%d" % (islandIdx + 1)
		batchCol.shape = batchShape
		obsBody.add_child(batchCol)
		_flatColFaces = PackedVector3Array()
	var meshView: MeshInstance3D = MeshInstance3D.new()
	meshView.name = "FlatMathCurvesMesh_I%d" % (islandIdx + 1)
	meshView.mesh = st.commit()
	meshView.material_override = mathCurveMaterial
	meshView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	meshView.visibility_range_end = 195.0
	mathRoot.add_child(meshView)
	return sheetMats

func finalizeSatelliteShards() -> void:
	if floatingShards.is_empty():
		return
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = buildCrystalPrismMesh(0.55, 0.55, 1.0)
	mm.instance_count = floatingShards.size()
	_shardWasHidden.resize(floatingShards.size())
	_shardWasHidden.fill(1)
	for i: int in range(floatingShards.size()):
		mm.set_instance_transform(i, HIDDEN_SHARD_TRANSFORM)
		mm.set_instance_color(i, floatingShards[i]["color"] as Color)
	shardMultiMesh = MultiMeshInstance3D.new()
	shardMultiMesh.name = "AloneSatelliteShardsMM"
	shardMultiMesh.multimesh = mm
	shardMultiMesh.material_override = shardMaterial
	shardMultiMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shardMultiMesh.visibility_range_end = 210.0
	shardMultiMesh.custom_aabb = AABB(Vector3(-4000.0, -200.0, -4000.0), Vector3(8000.0, 400.0, 8000.0))
	shardMultiMesh.visible = false
	add_child(shardMultiMesh)

func buildCrystalPrismMesh(rx: float, rz: float, halfH: float, tint: Color = Color.WHITE) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var apex: Vector3 = Vector3(0.0, halfH, 0.0)
	var nadir: Vector3 = Vector3(0.0, -halfH * 1.45, 0.0)
	var ringPts: Array[Vector3] = [
		Vector3(rx, 0.0, 0.0),
		Vector3(0.0, 0.0, rz),
		Vector3(-rx, 0.0, 0.0),
		Vector3(0.0, 0.0, -rz),
	]
	for idx: int in range(4):
		var a: Vector3 = ringPts[idx]
		var b: Vector3 = ringPts[(idx + 1) % 4]
		var topShade: float = 0.96 if idx % 2 == 0 else 0.78
		var botShade: float = 0.62 if idx % 2 == 0 else 0.48
		var nTop: Vector3 = (b - apex).cross(a - apex).normalized()
		if nTop.dot(a + b + apex) < 0.0:
			nTop = -nTop
		var nBot: Vector3 = (a - nadir).cross(b - nadir).normalized()
		if nBot.dot(a + b + nadir) < 0.0:
			nBot = -nBot
		var cTop: Color = Color(tint.r * topShade, tint.g * topShade, tint.b * topShade, 1.0)
		var cBot: Color = Color(tint.r * botShade, tint.g * botShade, tint.b * botShade, 1.0)
		emitTriOriented(st, apex, b, a, nTop, Vector2(0.5, 0.0), Vector2(1.0, 0.5), Vector2(0.0, 0.5), Vector2.ZERO, cTop, cTop, cTop)
		emitTriOriented(st, nadir, a, b, nBot, Vector2(0.5, 1.0), Vector2(0.0, 0.5), Vector2(1.0, 0.5), Vector2.ZERO, cBot, cBot, cBot)
	return st.commit()

func buildThinRingMesh(radius: float, tube: float, segments: int, col: Color) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var halfT: float = tube * 0.5
	var rIn: float = maxf(0.1, radius - halfT)
	var rOut: float = radius + halfT
	for i: int in range(segments):
		var a0: float = TAU * float(i) / float(segments)
		var a1: float = TAU * float(i + 1) / float(segments)
		var d0: Vector3 = Vector3(cos(a0), sin(a0), 0.0)
		var d1: Vector3 = Vector3(cos(a1), sin(a1), 0.0)
		var fIn0: Vector3 = d0 * rIn + Vector3(0.0, 0.0, halfT)
		var fOut0: Vector3 = d0 * rOut + Vector3(0.0, 0.0, halfT)
		var fIn1: Vector3 = d1 * rIn + Vector3(0.0, 0.0, halfT)
		var fOut1: Vector3 = d1 * rOut + Vector3(0.0, 0.0, halfT)
		var bIn0: Vector3 = d0 * rIn - Vector3(0.0, 0.0, halfT)
		var bOut0: Vector3 = d0 * rOut - Vector3(0.0, 0.0, halfT)
		var bIn1: Vector3 = d1 * rIn - Vector3(0.0, 0.0, halfT)
		var bOut1: Vector3 = d1 * rOut - Vector3(0.0, 0.0, halfT)
		var outN: Vector3 = (d0 + d1).normalized()
		emitQuadOriented(st, fIn0, fOut0, fOut1, fIn1, Vector3.BACK, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, Vector2.ZERO, col, col, col, col)
		emitQuadOriented(st, bOut0, bIn0, bIn1, bOut1, Vector3.FORWARD, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, Vector2.ZERO, col, col, col, col)
		emitQuadOriented(st, fOut0, bOut0, bOut1, fOut1, outN, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, Vector2.ZERO, col, col, col, col)
		emitQuadOriented(st, bIn0, fIn0, fIn1, bIn1, -outN, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, Vector2.ZERO, col, col, col, col)
	return st.commit()

func roadEulerBasis(pitchX: float, yawY: float, rollZ: float) -> Basis:
	if absf(pitchX) < 0.00001 and absf(yawY) < 0.00001 and absf(rollZ) < 0.00001:
		return Basis.IDENTITY
	var localRot: Basis = Basis.from_euler(Vector3(pitchX, yawY, rollZ))
	return ROAD_BASIS * localRot * ROAD_BASIS.transposed()

func computeScrollState(entry: Dictionary, time: float) -> Dictionary:
	# Pure songTime-deterministic continuous scroll-unroll state (ZERO vertical rise from below!).
	var unrollStart: float = float(entry["riseStart"])
	var unrollEnd: float = float(entry["lockTime"])
	var aStart: float = float(entry["scrollAStart"])
	var aEnd: float = float(entry["scrollAEnd"])
	var rMax: float = float(entry["scrollRMax"])
	var popInStart: float = unrollStart - 0.24
	if time < popInStart:
		return {"sheetVis": false, "rollVis": false, "active": false, "u": 0.0, "frontA": aStart, "rCur": 0.0, "remFrac": 1.0, "revealA": -9999.0}
	if time < unrollStart:
		var pop: float = smoothstep(popInStart, unrollStart, time)
		return {"sheetVis": false, "rollVis": pop > 0.02, "active": true, "u": 0.0, "frontA": aStart, "rCur": rMax * pop, "remFrac": 1.0, "revealA": -9999.0}
	if time < unrollEnd:
		var p: float = clampf((time - unrollStart) / maxf(0.01, unrollEnd - unrollStart), 0.0, 1.0)
		var u: float = lerpf(p, p * p * (3.0 - 2.0 * p), 0.10)
		var frontA: float = lerpf(aStart, aEnd, u)
		var remFrac: float = maxf(0.0, 1.0 - u)
		var endTaper: float = 1.0 - smoothstep(0.92, 1.0, u)
		var rCur: float = rMax * sqrt(remFrac) * (0.20 + 0.80 * endTaper)
		return {"sheetVis": true, "rollVis": rCur > 0.015, "active": true, "u": u, "frontA": frontA, "rCur": rCur, "remFrac": remFrac, "revealA": frontA - rCur - 0.18}
	return {"sheetVis": true, "rollVis": false, "active": false, "u": 1.0, "frontA": 9999.0, "rCur": 0.0, "remFrac": 0.0, "revealA": 9999.0}

func ensureBoundPropsCached() -> void:
	if boundPropsCached or not is_instance_valid(level):
		return
	var levelRoad: Node = level.get("road") as Node
	if not is_instance_valid(levelRoad):
		levelRoad = level.get_node_or_null("Road")
	if is_instance_valid(levelRoad):
		if not is_instance_valid(cachedTab90):
			cachedTab90 = levelRoad.get_node_or_null("MilestoneTab_90") as Node3D
			if is_instance_valid(cachedTab90):
				origTab90Transform = cachedTab90.transform
		if not is_instance_valid(cachedLbl90):
			cachedLbl90 = levelRoad.get_node_or_null("PercentageLabel_90") as Node3D
			if is_instance_valid(cachedLbl90):
				origLbl90Transform = cachedLbl90.transform
		if cachedDiamond10Meshes.is_empty():
			var d10: Node3D = levelRoad.get_node_or_null("Diamond10") as Node3D
			if is_instance_valid(d10):
				for ch: Node in d10.find_children("*", "MeshInstance3D", true, false):
					cachedDiamond10Meshes.append(ch as Node3D)
	var storyNode: Node = level.get("mvStory") as Node
	var sanctuary: Node = storyNode.get_node_or_null("CrystalLoveSanctuary") if is_instance_valid(storyNode) else null
	if is_instance_valid(sanctuary):
		if not is_instance_valid(cachedArch0):
			cachedArch0 = sanctuary.get_node_or_null("CrystalCathedralArch0") as Node3D
		if not is_instance_valid(cachedArch1):
			cachedArch1 = sanctuary.get_node_or_null("CrystalCathedralArch1") as Node3D
	if (
		is_instance_valid(cachedTab90)
		and is_instance_valid(cachedLbl90)
		and is_instance_valid(cachedArch0)
		and is_instance_valid(cachedArch1)
		and not cachedDiamond10Meshes.is_empty()
	):
		boundPropsCached = true

func syncScrollBoundProps(time: float, revealA0: float) -> void:
	ensureBoundPropsCached()
	var retireProps: bool = time >= 196.2
	# MilestoneTab_90 & PercentageLabel_90 (center a=84.84, max extent a<=86.25 -> hidden until scroll clears 86.40m!)
	if is_instance_valid(cachedTab90) and is_instance_valid(cachedLbl90):
		var show90: bool = (revealA0 >= 86.40) and not retireProps and time >= 171.5
		if cachedTab90.visible != show90:
			cachedTab90.visible = show90
		if cachedLbl90.visible != show90:
			cachedLbl90.visible = show90
		if show90:
			var stamp: float = 1.0 if revealA0 > 9000.0 else smoothstep(86.40, 88.80, revealA0)
			if absf(stamp - _lastTab90Stamp) > 0.0001:
				_lastTab90Stamp = stamp
				if stamp >= 0.999:
					cachedTab90.transform = origTab90Transform
					cachedLbl90.transform = origLbl90Transform
				else:
					var scXY: float = lerpf(0.86, 1.0, stamp)
					var scZ: float = lerpf(0.05, 1.0, stamp)
					var tb: Basis = origTab90Transform.basis
					var lb: Basis = origLbl90Transform.basis
					cachedTab90.transform = Transform3D(Basis(tb.x * scXY, tb.y * scXY, tb.z * scZ), origTab90Transform.origin)
					cachedLbl90.transform = Transform3D(Basis(lb.x * scXY, lb.y * scXY, lb.z * scZ), origLbl90Transform.origin)
	# CrystalCathedralArch0 (pillars at a = 91.08m -> hidden until scroll clears 91.60m!)
	if is_instance_valid(cachedArch0):
		if revealA0 < 91.60:
			if cachedArch0.visible:
				cachedArch0.visible = false
		elif cachedArch0.visible and revealA0 < 9000.0:
			var a0Pop: float = smoothstep(91.60, 94.80, revealA0)
			cachedArch0.scale.y *= maxf(0.02, a0Pop)
	# CrystalCathedralArch1 (pillars at a = 105.63m -> hidden until scroll clears 106.15m!)
	if is_instance_valid(cachedArch1):
		if revealA0 < 106.15:
			if cachedArch1.visible:
				cachedArch1.visible = false
		elif cachedArch1.visible and revealA0 < 9000.0:
			var a1Pop: float = smoothstep(106.15, 109.40, revealA0)
			cachedArch1.scale.y *= maxf(0.02, a1Pop)
	# Diamond #10 visual mesh (center a = 102.49m -> hidden until scroll clears 103.20m; NEVER touches Area3D collision!)
	if not cachedDiamond10Meshes.is_empty():
		var showDia: bool = (revealA0 >= 103.20) or time < 171.5
		for dmVar: Variant in cachedDiamond10Meshes:
			if is_instance_valid(dmVar):
				var dmNode: Node3D = dmVar as Node3D
				if dmNode.visible != showDia:
					dmNode.visible = showDia

func updateWorld(time: float, beat: float) -> void:
	lastTime = time
	var activeWindow: bool = time >= 171.5 and time <= 198.5
	if visible != activeWindow:
		visible = activeWindow
	if not activeWindow:
		var side: int = -1 if time < 171.5 else 1
		if side != lastInactiveSide:
			syncScrollBoundProps(time, -9999.0 if side < 0 else 9999.0)
			lastInactiveSide = side
		return
	lastInactiveSide = 0

	var loveFlash: float = clampf(
		maxf(
			exp(-pow((time - LOVE_BEATS[0]) / 0.16, 2.0)) * 0.68,
			maxf(
				exp(-pow((time - LOVE_BEATS[1]) / 0.16, 2.0)) * 0.80,
				exp(-pow((time - LOVE_BEATS[2]) / 0.22, 2.0)) * 1.00
			)
		),
		0.0,
		1.0
	)

	var islandCount: int = islands.size()
	if _islandVisFlags.size() != islandCount:
		_islandVisFlags.resize(islandCount)
		_islandYOffsets.resize(islandCount)
	var revealA0: float = 9999.0

	for idx: int in range(islandCount):
		var entry: Dictionary = islands[idx]
		var view: MeshInstance3D = entry["view"] as MeshInstance3D
		if not is_instance_valid(view):
			_islandVisFlags[idx] = 0
			_islandYOffsets[idx] = 0.0
			continue
		var anchor: Vector3 = entry["anchor"] as Vector3
		var mode: String = str(entry["mode"])
		var riseStart: float = float(entry["riseStart"])
		var lockT: float = float(entry["lockTime"])
		var landT: float = float(entry["landTime"])
		var exitT: float = float(entry["exitTime"])
		var dropDist: float = float(entry["drop"])
		var angleRad: float = float(entry["angleRad"])
		var isExit: bool = bool(entry["isExit"])
		var mat: ShaderMaterial = entry["material"] as ShaderMaterial

		# Graceful distant retreat only after C5 has moved well past (zero abrupt pop in C5 front-reverse view!)
		var retireU: float = 0.0
		if isExit:
			retireU = smoothstep(193.70, 195.40, time)
		else:
			retireU = smoothstep(194.80, 196.80, time)

		if mode == "scroll":
			var sc: Dictionary = computeScrollState(entry, time)
			var sheetVis: bool = bool(sc["sheetVis"]) and retireU < 0.995
			var rollVis: bool = bool(sc["rollVis"]) and retireU < 0.995
			var scrollActive: bool = bool(sc["active"])
			var frontA: float = float(sc["frontA"])
			var rCur: float = float(sc["rCur"])
			var remFrac: float = float(sc["remFrac"])
			var revealA: float = float(sc["revealA"])
			if idx == 0:
				revealA0 = revealA

			# Flat draft paper stays PERMANENTLY at its exact deckY (zero vertical rise from below!)
			var yOffScroll: float = -5.2 * retireU * retireU
			var pitchRetire: float = deg_to_rad(10.0) * retireU
			var stateKeyS: Vector4 = Vector4(yOffScroll, pitchRetire, 0.0, 10.0)
			var lastKeyS: Vector4 = entry["lastKey"] as Vector4
			var lastVisS: bool = bool(entry["lastVis"])
			if stateKeyS.distance_squared_to(lastKeyS) > 0.00000004 or sheetVis != lastVisS:
				view.visible = sheetVis
				if retireU <= 0.00001:
					view.transform = Transform3D(Basis.IDENTITY, anchor)
				else:
					view.transform = Transform3D(roadEulerBasis(pitchRetire, 0.0, 0.0), anchor + Vector3(0.0, yOffScroll, 0.0))
				entry["lastKey"] = stateKeyS
				entry["lastVis"] = sheetVis

			if sheetVis:
				var passGlowS: float = smoothstep(landT - 0.18, landT + 0.04, time) * (1.0 - smoothstep(exitT + 0.08, exitT + 0.42, time))
				mat.set_shader_parameter(&"uSongTime", time)
				mat.set_shader_parameter(&"uPassGlow", passGlowS)
				mat.set_shader_parameter(&"uBeatPulse", beat)
				mat.set_shader_parameter(&"uLoveFlash", loveFlash)
				if absf(frontA - float(entry["lastScrollFrontA"])) > 0.0001:
					mat.set_shader_parameter(&"uScrollClipA", frontA)
					entry["lastScrollFrontA"] = frontA
				if absf(rCur - float(entry["lastScrollRCur"])) > 0.0001:
					mat.set_shader_parameter(&"uScrollRollR", rCur)
					entry["lastScrollRCur"] = rCur
				if scrollActive != bool(entry["lastScrollActive"]):
					mat.set_shader_parameter(&"uScrollActive", 1.0 if scrollActive else 0.0)
					entry["lastScrollActive"] = scrollActive

			var lastRevealA: float = float(entry["lastRevealA"])
			if absf(revealA - lastRevealA) > 0.001:
				for mMat: ShaderMaterial in (entry["mathMats"] as Array[ShaderMaterial]):
					mMat.set_shader_parameter(&"uRevealFrontA", revealA)
				entry["lastRevealA"] = revealA

			var rollView: MeshInstance3D = entry["scrollRollView"] as MeshInstance3D
			var rollMat: ShaderMaterial = entry["scrollRollMat"] as ShaderMaterial
			if is_instance_valid(rollView):
				if rollView.visible != rollVis:
					rollView.visible = rollVis
				if rollVis:
					var sheetOrigin: Vector3 = entry["sheetOriginPt"] as Vector3
					var deckYVal: float = float(entry["deckY"])
					var halfWVal: float = float(entry["halfW"])
					var aStartVal: float = float(entry["scrollAStart"])
					var rMaxVal: float = float(entry["scrollRMax"])
					var rollAngle: float = maxf(0.0, frontA - aStartVal) / maxf(0.22, rMaxVal * 0.72)
					var rollPos: Vector3 = Vector3(sheetOrigin.x, deckYVal + rCur + 0.012, sheetOrigin.z) + ALONG * frontA
					var rb: Basis = ROAD_BASIS * Basis(Vector3.RIGHT, -rollAngle)
					rollView.transform = Transform3D(Basis(rb.x * halfWVal, rb.y * rCur, rb.z * rCur), rollPos)
					rollMat.set_shader_parameter(&"uRollRadius", rCur)
					rollMat.set_shader_parameter(&"uRemFrac", remFrac)

			_islandVisFlags[idx] = 1 if sheetVis else 0
			_islandYOffsets[idx] = yOffScroll
			continue

		var riseU: float = 0.0
		var vis: bool = true
		if mode != "static":
			if time < riseStart - 0.04:
				riseU = 1.0
				vis = false
			elif time < lockT:
				var prog: float = clampf((time - riseStart) / maxf(0.01, lockT - riseStart), 0.0, 1.0)
				var rem: float = 1.0 - prog
				riseU = rem * rem * rem
				vis = true
			else:
				riseU = 0.0
				vis = true

		if retireU >= 0.995:
			vis = false

		var yOff: float = -dropDist * riseU - 5.2 * retireU * retireU
		var pitchX: float = 0.0
		var yawY: float = 0.0
		var rollZ: float = 0.0
		var scaleVal: float = 1.0
		if riseU > 0.00001:
			if mode == "roll":
				rollZ = angleRad * riseU
			elif mode == "bloom":
				yawY = angleRad * riseU
				scaleVal = lerpf(1.0, 0.76, riseU)
			elif mode == "pitch":
				pitchX = angleRad * riseU
			elif mode == "gem_pop":
				yawY = angleRad * riseU
				scaleVal = lerpf(1.0, 0.72, riseU)
		if retireU > 0.00001:
			pitchX += deg_to_rad(10.0) * retireU

		var stateKey: Vector4 = Vector4(yOff, pitchX, yawY, rollZ + scaleVal * 10.0)
		var lastKey: Vector4 = entry["lastKey"] as Vector4
		var lastVis: bool = bool(entry["lastVis"])
		if stateKey.distance_squared_to(lastKey) > 0.00000004 or vis != lastVis:
			view.visible = vis
			if riseU <= 0.00001 and retireU <= 0.00001:
				view.transform = Transform3D(Basis.IDENTITY, anchor)
			else:
				var b: Basis = roadEulerBasis(pitchX, yawY, rollZ)
				if absf(scaleVal - 1.0) > 0.0001:
					b = Basis(b.x * scaleVal, b.y * scaleVal, b.z * scaleVal)
				view.transform = Transform3D(b, anchor + Vector3(0.0, yOff, 0.0))
			entry["lastKey"] = stateKey
			entry["lastVis"] = vis

		_islandVisFlags[idx] = 1 if vis else 0
		_islandYOffsets[idx] = yOff

		if vis:
			var lockFlash: float = 0.0 if mode == "static" else exp(-pow((time - lockT) / 0.16, 2.0)) * (1.0 - riseU)
			var passGlow: float = smoothstep(landT - 0.18, landT + 0.04, time) * (1.0 - smoothstep(exitT + 0.08, exitT + 0.42, time))
			mat.set_shader_parameter(&"uSongTime", time)
			mat.set_shader_parameter(&"uLockFlash", lockFlash)
			mat.set_shader_parameter(&"uPassGlow", passGlow)
			mat.set_shader_parameter(&"uBeatPulse", beat)
			mat.set_shader_parameter(&"uLoveFlash", loveFlash)

	syncScrollBoundProps(time, revealA0)

	# Update Island 4's 8 converging wing shards
	var wRetire: float = smoothstep(194.50, 196.20, time)
	var wRetireVis: bool = wRetire < 0.995
	for ws: Dictionary in convergingShards:
		var wView: MeshInstance3D = ws["view"] as MeshInstance3D
		if not is_instance_valid(wView):
			continue
		var sStart: float = float(ws["start"])
		var wVis: bool = time >= sStart - 0.05 and wRetireVis
		if wView.visible != wVis:
			wView.visible = wVis
		if wVis:
			var sLock: float = float(ws["lock"])
			var p: float = clampf((time - sStart) / maxf(0.01, sLock - sStart), 0.0, 1.0)
			var rem: float = 1.0 - p
			var easeOut: float = 1.0 - rem * rem * rem
			var sideF: float = float(ws["side"])
			var wIdx: int = int(ws["index"])
			var home: Vector3 = ws["home"] as Vector3
			var hoverY: float = 0.16 * sin(time * 2.1 + float(wIdx) * 1.1 + sideF) * easeOut
			var pos: Vector3 = home + SIDE * (sideF * 5.2 * (1.0 - easeOut)) + Vector3.UP * (-2.6 * (1.0 - easeOut) + hoverY - 4.2 * wRetire)
			var rot: Basis = Basis(Vector3.UP, time * 0.55 * sideF + float(wIdx) * 0.7) * (ws["tiltBasis"] as Basis)
			var sc: float = maxf(0.01, lerpf(0.25, 1.0, easeOut) * (1.0 - wRetire))
			wView.transform = Transform3D(Basis(rot.x * sc, rot.y * sc, rot.z * sc), pos)

	# Update serene celestial astral rings (replacing PASSWORD text placard)
	for ar: Dictionary in astralRings:
		var rView: MeshInstance3D = ar["view"] as MeshInstance3D
		if not is_instance_valid(rView):
			continue
		var rT: float = float(ar["t"])
		var rVis: bool = false
		var rIn: float = 0.0
		var rOut: float = 0.0
		if time > rT - 3.6 and time < rT + 5.2:
			rIn = smoothstep(rT - 3.6, rT - 1.6, time)
			rOut = smoothstep(rT + 2.8, rT + 5.2, time)
			rVis = (rIn * (1.0 - rOut)) > 0.005
		if rView.visible != rVis:
			rView.visible = rVis
		if rVis:
			var rBase: Vector3 = ar["base"] as Vector3
			var bob: float = 0.24 * sin(time * 1.35 + rT)
			var rBasis: Basis = ROAD_BASIS * Basis.from_euler(Vector3(float(ar["tiltX"]), float(ar["spin"]) * time, float(ar["tiltZ"])))
			var rSc: float = maxf(0.01, lerpf(0.35, 1.0, rIn) * (1.0 - rOut * 0.45))
			rView.transform = Transform3D(Basis(rBasis.x * rSc, rBasis.y * rSc, rBasis.z * rSc), Vector3(rBase.x, rBase.y + bob - 1.8 * (1.0 - rIn), rBase.z))

	# Update floating satellite micro-shards MultiMesh
	if is_instance_valid(shardMultiMesh) and not floatingShards.is_empty():
		var mm: MultiMesh = shardMultiMesh.multimesh
		var shardCount: int = floatingShards.size()
		if _shardWasHidden.size() != shardCount:
			_shardWasHidden.resize(shardCount)
			_shardWasHidden.fill(0)
		var anyShardVis: bool = false
		for si: int in range(shardCount):
			var sh: Dictionary = floatingShards[si]
			var iIdx: int = int(sh["islandIdx"])
			var iVis: bool = iIdx < _islandVisFlags.size() and _islandVisFlags[iIdx] != 0
			if iIdx == 0 and float(sh["aPos"]) > revealA0:
				iVis = false
			if not iVis:
				if _shardWasHidden[si] == 0:
					mm.set_instance_transform(si, HIDDEN_SHARD_TRANSFORM)
					_shardWasHidden[si] = 1
				continue
			_shardWasHidden[si] = 0
			anyShardVis = true
			var yFollow: float = _islandYOffsets[iIdx] * 0.85
			var phase: float = float(sh["phase"])
			var bobS: float = 0.22 * sin(time * 1.8 + phase)
			var baseP: Vector3 = sh["basePos"] as Vector3
			var scVec: Vector3 = sh["scale"] as Vector3
			var rotB: Basis = Basis(Vector3.UP, time * float(sh["spinRate"]) + phase) * Basis(Vector3.RIGHT, 0.22 * sin(time * 0.9 + phase))
			mm.set_instance_transform(si, Transform3D(Basis(rotB.x * scVec.x, rotB.y * scVec.y, rotB.z * scVec.z), Vector3(baseP.x, baseP.y + yFollow + bobS, baseP.z)))
		if shardMultiMesh.visible != anyShardVis:
			shardMultiMesh.visible = anyShardVis

func createIslandShader() -> Shader:
	if _cachedIslandShader != null:
		return _cachedIslandShader
	var shader: Shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_back;

uniform float uTheme = 0.0;
uniform float uIslandIndex = 0.0;
uniform vec4 uSheetFrame = vec4(0.0, 0.0, 11.5, 16.0);
uniform vec3 uRoadOrigin = vec3(2.0, 0.0, 0.0);
uniform float uRoadSpeed = 9.899495;
uniform vec3 uDoorOrigin = vec3(0.0);
uniform vec3 uHeartCenter = vec3(0.0);
uniform vec4 uTakeoffLine = vec4(0.0);
uniform float uHasTakeoff = 0.0;
uniform vec4 uLandingLine = vec4(0.0);
uniform float uHasLanding = 0.0;
uniform float uLandTime = 177.18;
uniform float uExitTime = 178.50;
uniform float uSongTime = 0.0;
uniform float uLockFlash = 0.0;
uniform float uPassGlow = 0.0;
uniform float uBeatPulse = 0.0;
uniform float uLoveFlash = 0.0;
uniform vec4 uPivotPoint = vec4(0.0);
uniform float uScrollClipA = 9999.0;
uniform float uScrollRollR = 0.0;
uniform float uScrollActive = 0.0;

const vec3 ALONG = vec3(0.7071067812, 0.0, 0.7071067812);
const vec3 SIDE = vec3(-0.7071067812, 0.0, 0.7071067812);

varying vec2 vUv;
varying vec2 vUv2;
varying vec3 vCol;
varying vec3 vWorldPos;
varying vec3 vWorldNorm;

float strokeVal(float v, float w, float aa) {
	return 1.0 - smoothstep(w, w + aa, abs(v));
}

float gridVal(vec2 p, float pitch, float thick, float aa) {
	vec2 d = abs(fract(p / pitch + 0.5) - 0.5) * pitch;
	return strokeVal(min(d.x, d.y), thick, aa) * (1.0 - smoothstep(0.14, 0.45, aa / pitch));
}

float gaussVal(float x, float w) {
	float d = x / w;
	return exp(-d * d);
}

void vertex() {
	vUv = UV;
	vUv2 = UV2;
	vCol = COLOR.rgb;
	vWorldPos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vWorldNorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float kind = vUv2.y;
	bool isDraftPaperTheme = (uTheme >= 0.75 && uTheme < 1.5);
	if (isDraftPaperTheme && uScrollActive > 0.5) {
		float aScrollCheck = dot(vWorldPos.xz - uSheetFrame.xy, ALONG.xz);
		if (aScrollCheck > uScrollClipA) {
			discard;
		}
	}
	vec3 relOrigin = vWorldPos - uRoadOrigin;
	float tRoad = dot(relOrigin, ALONG) / max(uRoadSpeed, 0.001);
	vec2 spineCoord = vec2(dot(relOrigin, SIDE), dot(relOrigin, ALONG));
	float aa = clamp(length(fwidth(vWorldPos.xz)) * 0.65, 0.008, 0.35);

	// Palette per island theme:
	// 0.0 = twilight indigo-amethyst + starlight cyan/gold (I1-2)
	// 0.5 = celestial violet-amethyst + warm champagne gold (I3-4)
	// 1.0 = deep plum-amethyst + rose-gold algebraic heart (I5-6)
	// 2.0 = alabaster marble Freedom Sanctuary + deep amethyst center carpet (I7)
	// 3.0 = ruby-gold gem-cut pivot islet (I8)
	// 4.0 = royal obsidian-ruby LO-O-OVE sanctuary fading cleanly into C5 (I9)
	vec3 deckBase = vec3(0.056, 0.044, 0.125);
	vec3 deckGridCol = vec3(0.28, 0.72, 0.88);
	vec3 rimPrimary = vec3(0.45, 0.90, 0.98);
	vec3 rimAccent = vec3(0.98, 0.82, 0.58);
	vec3 cliffUpper = vec3(0.092, 0.072, 0.195);
	vec3 cliffLower = vec3(0.022, 0.016, 0.058);

	if (uTheme > 0.25 && uTheme < 0.75) {
		deckBase = vec3(0.072, 0.045, 0.145);
		deckGridCol = vec3(0.86, 0.66, 0.48);
		rimPrimary = vec3(0.96, 0.78, 0.54);
		rimAccent = vec3(0.54, 0.92, 0.98);
		cliffUpper = vec3(0.115, 0.072, 0.215);
		cliffLower = vec3(0.028, 0.018, 0.068);
	} else if (uTheme >= 0.75 && uTheme < 1.5) {
		// Warm archival cream loose-leaf draft paper palette (Sheets 1..6, 177.18-188.66s)
		deckBase = vec3(0.922, 0.892, 0.834);
		deckGridCol = vec3(0.56, 0.68, 0.84);
		rimPrimary = vec3(0.76, 0.71, 0.62);
		rimAccent = vec3(0.76, 0.18, 0.32);
		cliffUpper = vec3(0.84, 0.79, 0.70);
		cliffLower = vec3(0.60, 0.54, 0.46);
	} else if (uTheme >= 1.5 && uTheme < 2.5) {
		deckBase = vec3(0.095, 0.050, 0.165);
		deckGridCol = vec3(0.96, 0.78, 0.54);
		rimPrimary = vec3(0.98, 0.84, 0.60);
		rimAccent = vec3(0.56, 0.96, 0.98);
		cliffUpper = vec3(0.32, 0.28, 0.40);
		cliffLower = vec3(0.062, 0.044, 0.112);
	} else if (uTheme >= 2.5 && uTheme < 3.5) {
		deckBase = vec3(0.112, 0.038, 0.132);
		deckGridCol = vec3(1.00, 0.76, 0.52);
		rimPrimary = vec3(1.00, 0.44, 0.64);
		rimAccent = vec3(1.00, 0.86, 0.58);
		cliffUpper = vec3(0.185, 0.062, 0.175);
		cliffLower = vec3(0.042, 0.014, 0.055);
	} else if (uTheme >= 3.5) {
		float coldSnap = smoothstep(192.34, 192.44, uSongTime);
		float c5Blend = smoothstep(192.10, 192.68, tRoad);
		float coldAmt = max(c5Blend, coldSnap);
		deckBase = mix(vec3(0.098, 0.036, 0.125), vec3(0.028, 0.042, 0.088), coldAmt);
		deckGridCol = mix(vec3(1.00, 0.46, 0.62), vec3(0.38, 0.78, 0.96), coldSnap);
		rimPrimary = mix(vec3(1.00, 0.36, 0.56), vec3(0.42, 0.82, 0.98), coldAmt);
		rimAccent = mix(vec3(1.00, 0.82, 0.52), vec3(0.64, 0.92, 1.00), coldSnap);
		cliffUpper = mix(vec3(0.155, 0.055, 0.162), vec3(0.045, 0.072, 0.142), coldSnap);
		cliffLower = mix(vec3(0.030, 0.014, 0.052), vec3(0.012, 0.020, 0.048), coldSnap);
	}

	if (kind < 0.5) {
		// TOP WALKABLE ISLAND DECK
		vec3 base = deckBase;
		vec3 emit = vec3(0.0);
		float rough = 0.44;
		float metal = 0.22;

		// Subtle orthogonal stone micro-tile + starlight sheen
		float stoneGrid = gridVal(vWorldPos.xz, 1.32, 0.016, aa) * 0.22 + gridVal(vWorldPos.xz, 2.64, 0.024, aa) * 0.14;
		float shimmer = 0.94 + 0.06 * sin(vWorldPos.x * 0.9 + vWorldPos.z * 0.7);
		base *= shimmer;
		base = mix(base, deckGridCol * 0.42, stoneGrid);

		// Sheets 1..6: Authentic floating warm archival cream loose-leaf draft paper (bold cornflower-blue ruled lines, pale crimson left margin, loose-leaf binder holes!)
		bool isDraftPaper = (uTheme >= 0.75 && uTheme < 1.5);
		if (isDraftPaper) {
			vec2 dSheet = vWorldPos.xz - uSheetFrame.xy;
			float sPage = dot(dSheet, SIDE.xz);
			float aPage = dot(dSheet, ALONG.xz);
			float halfW = max(uSheetFrame.z, 6.0);
			// Warm archival cream parchment tone (resists white glare at low angle on Sheet 6!)
			float paperGrain = 0.982 + 0.018 * sin(sPage * 2.7 + sin(aPage * 1.9) * 0.9) * cos(aPage * 2.1 - sPage * 1.1);
			base = vec3(0.865, 0.822, 0.748) * paperGrain;
			// Crisp cornflower-blue horizontal notebook ruled lines + subtle drafting graph sub-grid
			float ruledH = strokeVal(mod(aPage, 1.18) - 0.59, 0.025, aa) * 0.48;
			float subSq = gridVal(vec2(sPage, aPage), 1.18, 0.013, aa) * 0.12;
			vec3 blueRule = vec3(0.34, 0.50, 0.74);
			base = mix(base, blueRule, clamp(ruledH + subSq, 0.0, 0.52));
			// Unmistakable classic double pale-crimson vertical left margin rule
			float marginX = -halfW + 1.88;
			float marginRule = (strokeVal(sPage - marginX, 0.028, aa) + strokeVal(sPage - (marginX - 0.16), 0.018, aa) * 0.72) * 0.72;
			base = mix(base, vec3(0.82, 0.24, 0.34), clamp(marginRule, 0.0, 0.74));
			// Loose-leaf binder punch holes along far left margin
			float punchPitch = 4.60;
			float punchA = mod(aPage - 1.60, punchPitch) - punchPitch * 0.5;
			float punchR = length(vec2(sPage - (-halfW + 0.92), punchA));
			float inPaperBody = step(0.8, aPage) * step(aPage, max(uSheetFrame.w - 1.2, 2.0));
			float punchHole = (1.0 - smoothstep(0.23, 0.28, punchR)) * inPaperBody;
			float punchRing = strokeVal(punchR - 0.27, 0.032, aa) * inPaperBody;
			base = mix(base, vec3(0.58, 0.52, 0.46), punchRing * 0.65);
			base = mix(base, vec3(0.14, 0.09, 0.22), punchHole * 0.94);
			// Grounded contact shadow directly beneath the advancing parchment scroll cylinder
			if (uScrollActive > 0.5 && uScrollRollR > 0.02) {
				float behindRoll = uScrollClipA - aPage;
				if (behindRoll >= 0.0 && behindRoll < uScrollRollR * 2.10) {
					float aoBand = 1.0 - smoothstep(0.0, uScrollRollR * 2.10, behindRoll);
					base *= mix(1.0, 0.66, aoBand * 0.80);
				}
			}
			rough = 0.86;
			metal = 0.01;
		}

		// Island 7: White alabaster marble sanctuary terrace around 189.70s Freedom Gate + deep amethyst contrast carpet runner!
		if (uTheme >= 1.5 && uTheme < 2.5) {
			vec3 dDoor = vWorldPos - uDoorOrigin;
			float lx = dot(dDoor, SIDE);
			float lz = -dot(dDoor, ALONG);
			float inTerrace = (1.0 - smoothstep(0.82, 1.12, -lz)) * (1.0 - smoothstep(2.68, 3.05, lz)) * (1.0 - smoothstep(5.80, 6.18, abs(lx)));
			if (inTerrace > 0.001) {
				// Marble slab veining + subtle gold geometric rosette
				float vein = 0.94 + 0.06 * sin(lx * 1.7 + sin(lz * 2.1) * 0.8) * cos(lz * 1.4 - lx * 0.5);
				vec3 marbleCol = vec3(0.91, 0.87, 0.93) * vein;
				float marbleTile = gridVal(vec2(lx, lz), 1.45, 0.018, aa) * 0.18;
				marbleCol = mix(marbleCol, vec3(0.76, 0.70, 0.82), marbleTile);
				float rosette = strokeVal(length(vec2(lx, lz - 0.85)) - 2.35, 0.036, aa) + strokeVal(length(vec2(lx, lz - 0.85)) - 3.35, 0.028, aa);
				marbleCol = mix(marbleCol, vec3(0.96, 0.78, 0.46), clamp(rosette * 0.72, 0.0, 1.0));

				// Deep twilight amethyst contrast carpet runner along player's L-route through the gate (Seg 547 -> turn[547] -> Seg 548)
				vec2 lp = vec2(lx, lz);
				vec2 pA = vec2(2.45, 2.19);
				vec2 pB = vec2(-1.96, -2.22);
				vec2 pIn = vec2(-0.17, 4.81);
				vec2 ab = pB - pA;
				float hAB = clamp(dot(lp - pA, ab) / dot(ab, ab), 0.0, 1.0);
				float d548 = length(lp - (pA + ab * hAB));
				vec2 ai = pIn - pA;
				float hAI = clamp(dot(lp - pA, ai) / dot(ai, ai), 0.0, 1.0);
				float d547 = length(lp - (pA + ai * hAI));
				float carpetDist = min(d548, d547);
				float carpetMask = 1.0 - smoothstep(1.06, 1.18, carpetDist);
				float carpetPiping = strokeVal(carpetDist - 1.12, 0.048, aa);
				vec3 carpetCol = vec3(0.088, 0.044, 0.162);
				vec3 terraceCol = mix(marbleCol, carpetCol, carpetMask);
				terraceCol = mix(terraceCol, vec3(1.0, 0.82, 0.48), carpetPiping);

				base = mix(base, terraceCol, inTerrace);
				rough = mix(rough, mix(0.26, 0.42, carpetMask), inTerrace);
				emit += vec3(0.96, 0.78, 0.46) * (rosette * 0.24 + carpetPiping * 0.42) * inTerrace;
				emit += vec3(0.76, 0.95, 1.00) * strokeVal(lz, 0.06, aa) * step(abs(lx), 3.45) * 0.42 * inTerrace;
			}
		}

		// Island 8: Single-turn starlight diamond crosshair at turn[551]
		if (uPivotPoint.z > 0.5) {
			vec2 dp = vWorldPos.xz - uPivotPoint.xy;
			float rP = length(dp);
			float ringP = strokeVal(rP - 0.68, 0.042, aa) + strokeVal(rP - 1.12, 0.026, aa) * 0.65;
			float crossP = (strokeVal(dp.x, 0.032, aa) + strokeVal(dp.y, 0.032, aa)) * (1.0 - smoothstep(0.65, 1.15, rP));
			float beacon = clamp(ringP + crossP * 0.75, 0.0, 1.0);
			base = mix(base, vec3(1.0, 0.84, 0.62), beacon * 0.75);
			emit += vec3(1.0, 0.62, 0.74) * beacon * (0.68 + uBeatPulse * 0.28 + uPassGlow * 0.45);
		}

		// Orthogonal takeoff lip guide shimmer (sleek crimson ink bookmark on draft paper, luminous accent on crystal islands!)
		if (uHasTakeoff > 0.5) {
			vec2 dTo = vWorldPos.xz - uTakeoffLine.xy;
			float distBack = -dot(dTo, uTakeoffLine.zw);
			float distPerp = abs(dTo.x * uTakeoffLine.w - dTo.y * uTakeoffLine.z);
			if (distBack >= -0.02 && distBack <= 1.25 && distPerp <= 1.38) {
				float lipBar = 1.0 - smoothstep(0.02, 0.16, distBack);
				float chevWave = strokeVal(fract(distBack * 1.45 - uSongTime * 2.2) - 0.5, 0.08, aa * 1.4) * (1.0 - smoothstep(0.18, 1.10, distBack)) * (1.0 - smoothstep(0.55, 1.15, distPerp));
				float lipGlow = clamp(lipBar * 0.92 + chevWave * 0.42, 0.0, 1.0);
				vec3 lipCol = isDraftPaper ? vec3(0.76, 0.16, 0.30) : mix(rimAccent, vec3(1.0, 0.96, 0.88), lipBar * 0.65);
				base = mix(base, lipCol, lipGlow * (isDraftPaper ? 0.82 : 0.70));
				emit += lipCol * lipGlow * (isDraftPaper ? 0.14 : (0.78 + uBeatPulse * 0.24 + uPassGlow * 0.45));
			}
		}

		// Soft landing resonance ripple upon touchdown
		if (uHasLanding > 0.5) {
			float dtLand = uSongTime - uLandTime;
			if (dtLand >= -0.06 && dtLand <= 0.72) {
				float rL = length(vWorldPos.xz - uLandingLine.xy);
				float waveR = max(0.0, dtLand + 0.06) * 5.2;
				float ringL = strokeVal(rL - waveR, 0.11, aa * 1.5) * exp(-max(0.0, dtLand) * 4.2);
				if (isDraftPaper) {
					base = mix(base, vec3(0.76, 0.18, 0.32), ringL * 0.45);
				} else {
					emit += rimPrimary * ringL * 0.92;
				}
			}
		}

		// Island 9: 3-Beat LO-O-OVE ruby resonance pulse (cuts off cleanly on cold-blue solitude snap at 192.36s!)
		if (uTheme >= 3.5) {
			float coldCut = 1.0 - smoothstep(192.34, 192.44, uSongTime);
			float c5Fade = (1.0 - smoothstep(192.15, 192.68, tRoad)) * coldCut;
			float pulseBar = strokeVal(fract(spineCoord.y * 0.34 - uSongTime * 1.1) - 0.5, 0.055, aa) * c5Fade;
			emit += vec3(1.0, 0.26, 0.50) * (uLoveFlash * 0.32 + pulseBar * (0.18 + 0.48 * uLoveFlash)) * c5Fade;
		}

		float lockPulse = uLockFlash * 0.55;
		base = mix(base, rimAccent, lockPulse * (isDraftPaper ? 0.10 : 0.32));
		ALBEDO = base;
		ROUGHNESS = rough;
		METALLIC = metal;
		EMISSION = isDraftPaper ? (base * 0.042 + emit) : (base * (0.12 + uPassGlow * 0.08) + emit + rimPrimary * lockPulse * 0.42);
	} else if (kind > 3.5) {
		// ARCHITECTURAL BORDER INLAY / DRAFT PAPER EDGE TRIM (kind = 4.0)
		bool isDraftRim = (uTheme >= 0.75 && uTheme < 1.5);
		float lipMode = vUv2.x;
		float innerFeather = 1.0 - smoothstep(0.62, 0.98, vUv.x);
		vec3 rimCol = isDraftRim
			? (lipMode > 0.5 && lipMode < 1.5 ? vec3(0.76, 0.16, 0.30) : vec3(0.76, 0.71, 0.62))
			: mix(rimPrimary, rimAccent, lipMode > 0.5 ? 0.75 : (0.28 + 0.22 * sin(vUv.y * 0.7 + uIslandIndex)));
		if (!isDraftRim && lipMode > 0.5 && lipMode < 1.5) {
			rimCol = mix(rimAccent, vec3(1.0, 0.98, 0.92), 0.55);
		}
		float energy = isDraftRim
			? (lipMode > 0.5 && lipMode < 1.5 ? 0.18 : 0.05)
			: (0.76 + uLockFlash * 0.95 + uPassGlow * 0.38 + uBeatPulse * 0.16 + (uTheme >= 3.5 ? uLoveFlash * 0.55 : 0.0)) * (0.55 + 0.45 * innerFeather);
		ALBEDO = rimCol;
		ROUGHNESS = isDraftRim ? 0.68 : 0.16;
		METALLIC = isDraftRim ? 0.02 : 0.30;
		EMISSION = rimCol * energy;
	} else if (kind < 1.5) {
		// TIER 0: BEVELED RIM COLLAR / TOP PAGE STACK EDGE (kind = 1.0)
		bool isDraftEdge = (uTheme >= 0.75 && uTheme < 1.5);
		float dY = clamp(vUv.y / (isDraftEdge ? 0.12 : 0.20), 0.0, 1.0);
		vec3 collarCol = mix(rimPrimary, cliffUpper, smoothstep(0.18, 0.92, dY));
		float topLine = 1.0 - smoothstep(0.0, 0.35, dY);
		ALBEDO = collarCol;
		ROUGHNESS = isDraftEdge ? 0.72 : mix(0.20, 0.46, dY);
		METALLIC = isDraftEdge ? 0.02 : mix(0.28, 0.14, dY);
		EMISSION = isDraftEdge ? collarCol * 0.05 : collarCol * (0.14 + topLine * (0.68 + uLockFlash * 0.85 + uPassGlow * 0.32 + uBeatPulse * 0.14));
	} else if (kind < 2.5) {
		// TIER 1: CHISELED CRYSTALLINE CLIFF / LAYERED PAPER STACK SIDE (kind = 2.0)
		bool isDraftStack = (uTheme >= 0.75 && uTheme < 1.5);
		float depthFrac = clamp((vUv.y - (isDraftStack ? 0.12 : 0.20)) / (isDraftStack ? 0.32 : 0.98), 0.0, 1.0);
		float dirLit = 0.62 + clamp(dot(vWorldNorm, normalize(vec3(0.45, 0.35, 0.78))), -0.35, 0.45);
		float pageLines = isDraftStack ? (0.91 + 0.09 * sin(vUv.y * 85.0)) : 1.0;
		vec3 facetCol = mix(cliffUpper, cliffLower, depthFrac) * (isDraftStack ? pageLines : vCol.r) * dirLit;
		float seamAccent = isDraftStack ? 0.0 : (1.0 - smoothstep(0.0, 0.12, depthFrac)) * 0.35;
		ALBEDO = facetCol;
		ROUGHNESS = isDraftStack ? 0.76 : 0.54;
		METALLIC = isDraftStack ? 0.02 : 0.18;
		EMISSION = facetCol * (isDraftStack ? 0.04 : 0.10) + rimPrimary * seamAccent * (0.36 + uLockFlash * 0.55);
	} else {
		// TIER 2: TAPERED CRYSTAL KEEL / PARCHMENT UNDER-BACKING (kind = 3.0)
		bool isDraftBack = (uTheme >= 0.75 && uTheme < 1.5);
		float depthFade = exp(-max(0.0, vUv.y - 1.0) * 0.42);
		float dirLit = 0.56 + clamp(dot(vWorldNorm, normalize(vec3(0.45, -0.30, 0.75))), -0.30, 0.45);
		vec3 keelCol = isDraftBack ? (cliffLower * 0.72 * dirLit) : (mix(cliffLower * 0.55, cliffUpper * 0.65, depthFade) * vCol.r * dirLit);
		float tipGlow = isDraftBack ? 0.0 : smoothstep(2.1, 3.6, vUv.y) * 0.24;
		ALBEDO = keelCol;
		ROUGHNESS = isDraftBack ? 0.78 : 0.48;
		METALLIC = isDraftBack ? 0.02 : 0.24;
		EMISSION = keelCol * (isDraftBack ? 0.03 : 0.08) + rimAccent * tipGlow * (0.45 + uBeatPulse * 0.25 + (uTheme >= 3.5 ? uLoveFlash * 0.45 : 0.0));
	}
}
"""
	_cachedIslandShader = shader
	return _cachedIslandShader

func createShardMaterial() -> ShaderMaterial:
	if _cachedShardShader == null:
		var sh: Shader = Shader.new()
		sh.code = """
shader_type spatial;
render_mode cull_back;

varying vec3 vCol;
varying vec3 vNorm;

void vertex() {
	vCol = COLOR.rgb;
	vNorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float lit = 0.64 + 0.36 * clamp(dot(vNorm, normalize(vec3(0.4, 0.7, 0.5))), -0.3, 1.0);
	vec3 col = vCol * lit;
	ALBEDO = col;
	ROUGHNESS = 0.24;
	METALLIC = 0.32;
	EMISSION = col * 0.48;
}
"""
		_cachedShardShader = sh
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _cachedShardShader
	return mat

func createAstralRingMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WEMRuntimeCache.getSharedAddFadeShader()
	mat.set_shader_parameter(&"uColorMul", 0.62)
	mat.set_shader_parameter(&"uAlphaMul", 0.38)
	mat.set_shader_parameter(&"uAlphaMax", 1.0)
	mat.set_shader_parameter(&"uFadeStart", 46.0)
	mat.set_shader_parameter(&"uFadeEnd", 86.0)
	return mat

func buildScrollRollMesh() -> ArrayMesh:
	# Unit parchment scroll cylinder: X in [-1, +1] (width along SIDE), Y/Z unit circle (radius = 1.0).
	# Barrel has UV2.y = 0.0; left/right circular spiral end caps have UV2.y = 1.0 (UV2.x = -1/+1).
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 40
	var whiteCol: Color = Color.WHITE
	for i: int in range(segs):
		var f0: float = float(i) / float(segs)
		var f1: float = float(i + 1) / float(segs)
		var a0: float = TAU * f0
		var a1: float = TAU * f1
		var c0: float = cos(a0)
		var s0: float = sin(a0)
		var c1: float = cos(a1)
		var s1: float = sin(a1)
		var nMid: Vector3 = Vector3(0.0, c0 + c1, s0 + s1).normalized()
		var l0: Vector3 = Vector3(-1.0, c0, s0)
		var r0: Vector3 = Vector3(1.0, c0, s0)
		var r1: Vector3 = Vector3(1.0, c1, s1)
		var l1: Vector3 = Vector3(-1.0, c1, s1)
		emitQuadOriented(
			st,
			l0, r0, r1, l1,
			nMid,
			Vector2(0.0, f0), Vector2(1.0, f0), Vector2(1.0, f1), Vector2(0.0, f1),
			Vector2(0.0, 0.0),
			whiteCol, whiteCol, whiteCol, whiteCol
		)
		# Left end cap (x = -1, normal = -X)
		emitTriOriented(
			st,
			Vector3(-1.0, 0.0, 0.0), l1, l0,
			Vector3(-1.0, 0.0, 0.0),
			Vector2.ZERO, Vector2(c1, s1), Vector2(c0, s0),
			Vector2(-1.0, 1.0),
			whiteCol, whiteCol, whiteCol
		)
		# Right end cap (x = +1, normal = +X)
		emitTriOriented(
			st,
			Vector3(1.0, 0.0, 0.0), r0, r1,
			Vector3(1.0, 0.0, 0.0),
			Vector2.ZERO, Vector2(c0, s0), Vector2(c1, s1),
			Vector2(1.0, 1.0),
			whiteCol, whiteCol, whiteCol
		)
	return st.commit()

func createScrollRollShader() -> Shader:
	if _cachedScrollRollShader != null:
		return _cachedScrollRollShader
	# 0-texture spatial shader for rolling ruled parchment scroll cylinder + Archimedean spiral end caps (Wave 7 fog compliant, NO fog_disabled!).
	var sh: Shader = Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_back;

uniform float uHalfW = 11.5;
uniform float uRollRadius = 0.64;
uniform float uRemFrac = 1.0;

varying vec2 vUv;
varying vec2 vUv2;
varying vec3 vWorldNorm;

float strokeVal(float v, float w, float aa) {
	return 1.0 - smoothstep(w, w + aa, abs(v));
}

void vertex() {
	vUv = UV;
	vUv2 = UV2;
	vWorldNorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 paperCream = vec3(0.878, 0.836, 0.764);
	if (vUv2.y < 0.5) {
		// Rolled draft-paper barrel with matching blue horizontal notebook lines, double red margin & punch holes
		float sPage = (vUv.x * 2.0 - 1.0) * uHalfW;
		float turnsWrap = max(2.0, floor(6.2831853 * max(uRollRadius, 0.14) / 1.18 + 0.5));
		float linePhase = fract(vUv.y * turnsWrap) - 0.5;
		float ruledH = strokeVal(linePhase, 0.028, 0.022) * 0.60;
		vec3 base = mix(paperCream, vec3(0.32, 0.48, 0.74), ruledH);
		float marginX = -uHalfW + 1.88;
		float marginRule = (strokeVal(sPage - marginX, 0.032, 0.025) + strokeVal(sPage - (marginX - 0.16), 0.022, 0.020) * 0.74) * 0.76;
		base = mix(base, vec3(0.82, 0.24, 0.34), clamp(marginRule, 0.0, 0.78));
		// Subtle paper-edge lip highlight along roll seam
		float seamLip = strokeVal(fract(vUv.y) - 0.5, 0.016, 0.016) * 0.34;
		base = mix(base, vec3(0.56, 0.49, 0.41), seamLip);
		// Gentle ambient grounding on cylinder underside so scroll sits solidly on flat draft paper
		float underAO = smoothstep(-0.15, -0.95, vWorldNorm.y);
		base *= mix(1.0, 0.70, underAO);
		ALBEDO = base;
		ROUGHNESS = 0.80;
		METALLIC = 0.01;
		EMISSION = base * 0.048;
	} else {
		// Circular end caps showing tightly coiled Archimedean parchment spiral layers + hollow center core
		float r = length(vUv);
		float ang = atan(vUv.y, vUv.x) * (vUv2.x >= 0.0 ? 1.0 : -1.0);
		float coils = mix(2.6, 9.5, clamp(uRemFrac, 0.0, 1.0));
		float sp = fract(r * coils - ang / 6.2831853);
		float layerSeam = 1.0 - smoothstep(0.08, 0.20, abs(sp - 0.5));
		float outerRim = smoothstep(0.88, 0.99, r);
		float hollowCore = 1.0 - smoothstep(0.15, 0.25, r);
		vec3 capCol = mix(vec3(0.91, 0.87, 0.80), vec3(0.42, 0.34, 0.28), layerSeam * 0.88);
		capCol = mix(capCol, vec3(0.58, 0.50, 0.42), outerRim * 0.65);
		capCol = mix(capCol, vec3(0.18, 0.13, 0.22), hollowCore * 0.96);
		ALBEDO = capCol;
		ROUGHNESS = 0.82;
		METALLIC = 0.01;
		EMISSION = capCol * 0.045;
	}
}
"""
	_cachedScrollRollShader = sh
	return _cachedScrollRollShader
