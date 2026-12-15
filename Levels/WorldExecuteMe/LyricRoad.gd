extends Node3D

const ALONG: Vector3 = Vector3(0.7071067812, 0.0, 0.7071067812)
const SIDE: Vector3 = Vector3(-0.7071067812, 0.0, 0.7071067812)
const ROAD_BASIS: Basis = Basis(SIDE, Vector3.UP, -ALONG)
const STEP: float = 0.04
const CARD_START: float = 147.80
const CARD_END: float = 158.95
const OBS_RUNWAY_START: float = 146.73
const OBS_RUNWAY_HALF_WIDTH: float = 1.62
const JOIN_START: float = 172.40
const JOIN_END: float = 172.76
const BRIDGES: Array[Vector2] = [Vector2(16.10,29.41),Vector2(59.02,63.35),Vector2(96.04,99.79),Vector2(163.42,175.78)]
const ALONE_ZONE_START: float = 177.18
const ALONE_ZONE_END: float = 192.68
const FLIP_DATA_SPLITS: PackedFloat64Array = [8.40, 8.86, 9.32, 9.78, 10.24, 10.70, 11.16]
const FLIP_ADBC_SPLITS: PackedFloat64Array = [54.92, 55.32, 55.72, 56.12, 56.52, 56.92]
const FLIP_FM_SPLITS: PackedFloat64Array = [91.60, 92.04, 92.48, 92.92, 93.38]
const FLIP_SLAB_DEPTH: float = 0.58
const DYNAMIC_RAIL_WINDOWS: Array[Vector2] = [Vector2(1.88, 3.93), Vector2(41.70, 44.52), Vector2(70.10, 73.40)]
const PILLAR_ZONE_START: float = 67.06
const PILLAR_ZONE_END: float = 69.97
const FADED_PILLAR_DEPTH: float = 28.0
const FADED_PILLAR_RISE_DROP: float = 14.0
const FADED_PILLAR_PAD_X: float = 1.56
const ERASE_ZONE_START: float = 119.36
const ERASE_ZONE_SPLIT: float = 122.26
const ERASE_ZONE_END: float = 125.80
const ERASE_CELL_M: float = 0.675
const ERASE_WAVE_START_SONG: float = 118.22
const ERASE_WAVE_RATE: float = 1.12
const ERASE_WAVE_SPLIT_SONG: float = ERASE_WAVE_START_SONG + (ERASE_ZONE_SPLIT - ERASE_ZONE_START) / ERASE_WAVE_RATE
const ERASE_WAVE_RATE_DIS: float = 1.05
const HEART_ISLAND_LEFT: float = 4.05
const HEART_ISLAND_RIGHT: float = 7.65
const CARD_TORN_STEP: float = 0.030
const ISOLATION_SLIDE_BAYS: Array[Vector3] = [
	Vector3(111.630, 111.894, -1.0),
	Vector3(112.307, 112.517, -1.0),
	Vector3(113.500, 113.764, -1.0),
	Vector3(114.170, 114.380, -1.0),
	Vector3(115.314, 115.578, -1.0),
	Vector3(115.977, 116.300, -1.0),
	Vector3(111.404, 111.614, 1.0),
	Vector3(112.550, 112.814, 1.0),
	Vector3(113.269, 113.479, 1.0),
	Vector3(114.394, 114.658, 1.0),
	Vector3(115.103, 115.313, 1.0),
	Vector3(116.236, 116.500, 1.0),
]
const BRIDGE_SPAN: float = 1.35*sqrt(2.0)
const JOIN_SPAN: float = 2.68
const TAKEOFF_LIP_HALF_SPAN: float = 1.92
# Stage props/seams/gates whose footprints must never be clipped by a dynamic takeoff taper: [timestamp, clearanceAfterSec].
const TAKEOFF_PROTECTED_ANCHORS: Array[Vector2] = [
	Vector2(37.22, 0.23),   # CompassArcCorridor 37.22s terminal weld
	Vector2(79.34, 0.10),   # TomatoUpperSlice SeedPocket pylon before E04B
	Vector2(81.37, 0.05),   # CreationStage clampBase(81.37) before E04C
	Vector2(87.11, 0.05),   # CreationStage clampBase(87.11) + WovenFeather before E04D
	Vector2(100.76, 0.05),  # CreationStage clampBase(100.625) before E05
	Vector2(133.972, 0.13), # Crown02/CrownSprite (133.972s, 9pt footprint) + 6 slots (<=133.36s) before E07
	Vector2(141.33, 0.05),  # TimeChamber post(141.33) before E09
	Vector2(143.20, 0.05),  # TimeChamber post(143.20) before E10
]
const DRAW: Shader = preload("res://Levels/WorldExecuteMe/LyricSurface.gdshader")
const Relief = preload("res://Levels/WorldExecuteMe/MemoryStage.gd").Relief
const WEMShared = preload("res://Levels/WorldExecuteMe/SharedShaders.gd")

# Start times of the short runs with space for an inside cut.
const CORNER_STARTS: Array[int] = [
	132670, 147930,
	148045, 148138, 148814, 148928, 149051, 149720, 149854, 149963, 150669, 150785, 150893,
	151591, 151727, 151843, 152514, 152628, 152753, 153431, 153553, 153669, 154361, 154475,
	154584, 155289, 155431, 155532, 156223, 156339, 156450, 157155, 157266, 157372, 158051,
	158188, 158308, 158504, 161750
]

# Song time, half span, length of the transition from the previous surface.
const WIDTHS: Array[Vector3] = [
	Vector3(0.0, 3.70, 0), Vector3(1.55, 3.45, 0.34), Vector3(3.84, 6.3, 0.24),
	Vector3(7.55, 5.6, 0.32), Vector3(10.0, 4.0, 0.24), Vector3(11.15, 6.1, 0.4),
	Vector3(13.25, 3.85, 0.35), Vector3(15.45, 6.8, 0.45), Vector3(19.9, 4.9, 0.6),
	Vector3(23.9, 5.6, 0.55), Vector3(29.2, 7.15, 0.6), Vector3(33.25, 4.8, 0.44),
	Vector3(37.14, 2.92, 0.40), Vector3(38.18, 3.05, 0.16), Vector3(38.65, 3.05, 0.25),
	Vector3(44.22, 3.12, 0.45), Vector3(46.44, 2.92, 0.50),
	Vector3(48.32, 2.85, 0.39), Vector3(49.6, 2.65, 0.3), Vector3(51.55, 3.65, 0.38),
	Vector3(55.10, 3.55, 0.5), Vector3(56.7, 3.15, 0.54), Vector3(58.4, 5.5, 0.5),
	Vector3(60.55, 4.35, 0.38), Vector3(63.0, 3.00, 0.45), Vector3(65.1, 6.2, 0.45),
	Vector3(66.05, 4.15, 0.45), Vector3(68.32, 2.95, 0.35), Vector3(69.93, 2.88, 0.30),
	Vector3(74.3, 3.80, 0.45), Vector3(75.8, 3.55, 0.45), Vector3(77.15, 3.05, 0.35),
	Vector3(78.30, 4.15, 0.45), Vector3(79.05, 3.85, 0.86), Vector3(80.95, 5.2, 0.2),
	Vector3(82.65, 5.20, 0.52), Vector3(85.13, 3.75, 0.6), Vector3(87.3, 6.2, 0.44),
	Vector3(88.60, 1.80, 0.35), Vector3(92.00, 1.80, 0.35), Vector3(93.80, 4.05, 0.50),
	Vector3(95.0, 4.05, 0.95), Vector3(98.6, 4.95, 0.66), Vector3(100.85, 3.6, 0.50),
	Vector3(103.3, 5.6, 0.48), Vector3(108.0, 6.0, 0.4), Vector3(110.6, 4.10, 0.4),
	Vector3(116.58, 2.5, 0.96), Vector3(118.16, 3.30, 0.42), Vector3(123.3, 8.5, 0.8),
	Vector3(125.5, 3.25, 0.45), Vector3(128.80, 4.00, 0.35), Vector3(130.25, 5.65, 0.35),
	Vector3(131.35, 4.40, 0.35), Vector3(132.55, 5.65, 0.35), Vector3(133.7, 3.8, 0.46),
	Vector3(136.0, 5.1, 0.55), Vector3(139.2, 3.85, 0.5), Vector3(141.55, 2.95, 0.25),
	Vector3(147.42, 6.2, 0.38), Vector3(158.72, 4.12, 0.24), Vector3(161.8, 3.25, 0.38),
	Vector3(162.53, 3.10, 0.36), Vector3(165.3, 3.4, 0.65), Vector3(169.4, 6.55, 0.52),
	Vector3(173.0, 3.2, 0.55), Vector3(177.1, 6.4, 0.48), Vector3(185.3, 7.0, 0.55),
	Vector3(188.56, 4.35, 0.58), Vector3(191.8, 1.87, 0.55), Vector3(204.9, 5.6, 0.93)
]

var level: Node3D
var origin: Vector3
var speed: float
var endTime: float
var surface: ShaderMaterial
var body: StaticBody3D
var obstacleBodies: Array[StaticBody3D] = []
var centers: PackedFloat64Array = []
var spans: PackedFloat64Array = []
var slots: Array[Dictionary] = []
var boundaries: PackedFloat64Array = []
var profiles: Array[Vector4] = []
var stages: Array[Node3D] = []
var postCount: int = 0
var cardCount: int = 0
var railFaces: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
var floorFaces: PackedVector3Array = []
var _mVerts: PackedVector3Array = PackedVector3Array()
var _mNorms: PackedVector3Array = PackedVector3Array()
var _mUv: PackedVector2Array = PackedVector2Array()
var _mUv2: PackedVector2Array = PackedVector2Array()
var _mCols: PackedColorArray = PackedColorArray()
var _barrierBodyMats: Dictionary = {}
var _barrierTrimMats: Dictionary = {}
var _barrierMergedMat: ShaderMaterial = null
var _barriersMerged: bool = false
var chunkStart: float = 0.0
var chunkEnd: float = 0.0
var currentCard: int = 0
var cardWingSide: int = 0
var currentFlipSpec: Dictionary = {}
var topTriangles: int = 0
var hasHeartCut: bool = false
var skipFloorSurfaceRegister: bool = false
var inputTimes: PackedFloat64Array = []
var motionTime: float = 0.0
var mechanisms: Array[Dictionary] = []
var barriers: Array[StaticBody3D] = []
var resonanceChimes: Array[Dictionary] = []
var chimeCyanMM: MultiMeshInstance3D
var chimeCeramicMM: MultiMeshInstance3D
var chimeRodMaterial: StandardMaterial3D
var corridorTicks: Array[Dictionary] = []
var corridorTicksMM: MultiMeshInstance3D
var keyTop: MeshInstance3D
var keyShape: CollisionShape3D
var keyFaceStart: int = 0
var keyFaceEnd: int = 0
var keyOffset: float = 0.0
var dropDeck: MeshInstance3D
var dropShape: CollisionShape3D
var dropFaceStart: int
var dropFaceEnd: int
var dropOffset: float = 0.0
var slitDeck: MeshInstance3D
var slitShape: CollisionShape3D
var slitFaceStart: int
var slitFaceEnd: int
var press: Node3D
var cardRanges: Array[Vector2] = []
var cardHollowZones: Array[Dictionary] = []
var lifts: Array[Dictionary] = []
var liftRails: Array[CollisionShape3D] = []
var liftBreaks: PackedFloat64Array = []
var bridgeSlabCounts: Array[int] = [0, 0, 0, 0]
var extraSplits: PackedFloat64Array = []
var c5EndTime: float = 205.164
var tomatoSlice: Dictionary = {}
var aloneStage: Node3D
var flipSlabs: Array[Dictionary] = []
var flipSlabCounts: Dictionary[String, int] = {"data": 0, "adbc": 0, "fm": 0}
var c5Chunks: Array[Dictionary] = []
var cardViews: Array[Dictionary] = []
var dynamicRailEntries: Array[Array] = [[], [], []]
var dynamicRailGroups: Array[MultiMeshInstance3D] = []
var c5SettledSide: int = 0
var cardSettledSide: int = 0
var fadedSettledSide: int = 0
var flipLastStage: int = -999
var corridorTickTimes: PackedFloat32Array = PackedFloat32Array()
var corridorMinT: float = 9999.0
var corridorMaxT: float = -9999.0
var corridorPrevActive: bool = true
var mechLands: PackedFloat32Array = PackedFloat32Array()
var mechReleases: PackedFloat32Array = PackedFloat32Array()
var mechStates: PackedFloat32Array = PackedFloat32Array()
var liftStarts: PackedFloat32Array = PackedFloat32Array()
var liftLastU: PackedFloat32Array = PackedFloat32Array()
var liftLastVis: PackedByteArray = PackedByteArray()
var fadedPillars: Array[Dictionary] = []
var fadedPillarShader: Shader
var pointsDimensionStage: Node3D
var compassCorridor: Node3D
var eraseStage: Node3D
var executionEchoStage: Node3D
var eraseCellDt: float = 0.068
var eraseRowCount: int = 0
var eraseRowStarts: PackedFloat64Array = []
var eraseRowEnds: PackedFloat64Array = []
var eraseRowLeft: PackedFloat64Array = []
var eraseRowRight: PackedFloat64Array = []
var heartIslandStart: float = 124.58
var heartIslandEnd: float = 125.02
var buildingHeartIsland: bool = false
var curEraseRow: int = -1
var curHollowMask: Vector2i = Vector2i.ZERO
var isolationSlideBays: Array[Vector3] = []
var joinAxis: float
var _surfBoundaryIdx: int = 0
var _surfT: float = 0.0
var _surfNextSlot: int = 0
var _surfActive: Array[Dictionary] = []
var _surfSplit: int = 0
var _surfExtraSplitIdx: int = 0
var _surfDone: bool = false
var _stageStepIdx: int = 0
var _stagesDone: bool = false
var _creationStageNode: Node3D = null
var _timeChamberNode: Node3D = null
var _pendingAloneScript: Script = null
var _chunkBridgeCached: int = -1
var _vUv: Vector2 = Vector2.ZERO
var _vUv2: Vector2 = Vector2.ZERO
var _vCol: Color = Color.WHITE

func bridgeAt(t: float) -> int:
	for i: int in range(BRIDGES.size()):
		if t>=BRIDGES[i].x and t<BRIDGES[i].y:
			return i
	return -1

func dynamicRailCorridorAt(t: float) -> int:
	for i: int in range(DYNAMIC_RAIL_WINDOWS.size()):
		if i == 1:
			continue
		if t >= DYNAMIC_RAIL_WINDOWS[i].x and t < DYNAMIC_RAIL_WINDOWS[i].y:
			return i
	return -1

func isIsolationSlideBay(t: float, side: int) -> bool:
	if t < 110.96 or t >= 116.50:
		return false
	for bay: Vector3 in isolationSlideBays:
		if int(bay.z) == side and t >= bay.x and t < bay.y:
			return true
	return false

func roadHashFrac(v: float) -> float:
	var s: float = sin(v * 127.1 + 311.7) * 43758.5453123
	return s - floor(s)

func eraseWaveTimeAt(songTime: float) -> float:
	if songTime < ERASE_WAVE_START_SONG:
		return ERASE_ZONE_START - 1.0
	if songTime < ERASE_WAVE_SPLIT_SONG:
		return ERASE_ZONE_START + (songTime - ERASE_WAVE_START_SONG) * ERASE_WAVE_RATE
	return ERASE_ZONE_SPLIT + (songTime - ERASE_WAVE_SPLIT_SONG) * ERASE_WAVE_RATE_DIS

func eraseWaveSongTimeFor(roadT: float) -> float:
	if roadT <= ERASE_ZONE_SPLIT:
		return ERASE_WAVE_START_SONG + (roadT - ERASE_ZONE_START) / ERASE_WAVE_RATE
	return ERASE_WAVE_SPLIT_SONG + (roadT - ERASE_ZONE_SPLIT) / ERASE_WAVE_RATE_DIS

func eraseRowIndexAt(t: float) -> int:
	if eraseRowCount <= 0 or t < ERASE_ZONE_START or t >= ERASE_ZONE_END:
		return -1
	var idx: int = floori((t - ERASE_ZONE_START) / (ERASE_ZONE_END - ERASE_ZONE_START) * float(eraseRowCount))
	return clampi(idx, 0, eraseRowCount - 1)

func eraseSheetHalfSpanAt(t: float) -> float:
	var baseSp: float = valueAt(spans, t)
	if t < ERASE_ZONE_START or t > ERASE_ZONE_END:
		return baseSp
	var wideSp: float = lerpf(6.50, 8.50, smoothstep(123.15, 124.05, t))
	var endEase: float = lerpf(wideSp, 7.20, smoothstep(125.42, ERASE_ZONE_END, t))
	return maxf(baseSp, endEase)

func planEraseZone() -> void:
	eraseRowStarts.clear()
	eraseRowEnds.clear()
	eraseRowLeft.clear()
	eraseRowRight.clear()
	eraseCellDt = ERASE_CELL_M / speed
	var totalT: float = ERASE_ZONE_END - ERASE_ZONE_START
	eraseRowCount = maxi(1, roundi(totalT / eraseCellDt))
	var qStep: float = ERASE_CELL_M * 0.5
	var baseMargin: float = 1.48
	heartIslandStart = 124.58
	heartIslandEnd = 125.02
	var heartStartSet: bool = false
	for r: int in range(eraseRowCount):
		var t0: float = ERASE_ZONE_START + totalT * float(r) / float(eraseRowCount)
		var t1: float = ERASE_ZONE_START + totalT * float(r + 1) / float(eraseRowCount)
		var tMid: float = (t0 + t1) * 0.5
		eraseRowStarts.append(t0)
		eraseRowEnds.append(t1)
		boundaries.append(t0)
		if hasHeartCut and t1 >= 124.64 and t0 <= 124.96:
			if not heartStartSet:
				heartIslandStart = t0
				heartStartSet = true
			heartIslandEnd = t1
		var ex: Vector2 = rangeAt(t0 - 0.055, t1 + 0.055)
		var cMid: float = valueAt(centers, tMid)
		var spMid: float = eraseSheetHalfSpanAt(tMid)
		var fullL: float = cMid - spMid
		var fullR: float = cMid + spMid
		var baseLSteps: int = floori((ex.x - baseMargin - cMid) / qStep)
		var baseRSteps: int = ceili((ex.y + baseMargin - cMid) / qStep)
		var hL: float = roadHashFrac(float(r) * 19.37 + 3.1)
		var hLC: float = roadHashFrac(floor(float(r) * 0.5) * 31.17 + 7.4)
		var hR: float = roadHashFrac(float(r) * 23.71 + 11.9)
		var hRC: float = roadHashFrac(floor(float(r) * 0.5) * 29.43 + 17.2)
		var toothL: int = 2 if (hL > 0.72 or hLC > 0.78) else (1 if hL > 0.34 else 0)
		var toothR: int = 2 if (hR > 0.72 or hRC > 0.78) else (1 if hR > 0.34 else 0)
		if r == 0 or r >= eraseRowCount - 2:
			toothL = maxi(toothL, 1)
			toothR = maxi(toothR, 1)
		var capHere: float = 2.05 if tMid >= ERASE_ZONE_SPLIT else 2.26
		var carvedL: float = maxf(cMid + float(baseLSteps - toothL) * qStep, ex.x - capHere)
		var carvedR: float = minf(cMid + float(baseRSteps + toothR) * qStep, ex.y + capHere)
		# Cleanly align final 2 rows into the compressed E06 takeoff tongue (125.64..125.80s, +-1.92m = 3.84m).
		if tMid >= 125.64:
			var latMid: float = lateral(tMid)
			carvedL = latMid - TAKEOFF_LIP_HALF_SPAN
			carvedR = latMid + TAKEOFF_LIP_HALF_SPAN
		# Preserve clean chasm left of detached HeartCut island (124.58..125.02s, relC >= HEART_ISLAND_LEFT)
		if hasHeartCut and t1 >= 124.56 and t0 <= 125.04:
			carvedR = minf(carvedR, cMid + 3.20)
		# Keep all 5 road slots inside 119.56..122.24 strictly open for holes_open audit.
		for slot: Dictionary in slots:
			var sA: float = float(slot["start"])
			var sB: float = float(slot["end"])
			if t1 <= sA - 0.002 or t0 >= sB + 0.002:
				continue
			var sSide: int = int(slot["side"])
			var sInner: float = cMid + float(sSide) * float(slot["inner"])
			if sSide < 0:
				carvedL = maxf(carvedL, sInner + 0.14)
			else:
				carvedR = minf(carvedR, sInner - 0.14)
		if tMid < 125.64:
			var minSafeL: float = minf(fullL, ex.x - baseMargin)
			var maxSafeR: float = maxf(fullR, ex.y + baseMargin)
			carvedL = clampf(carvedL, minSafeL, ex.x - baseMargin)
			carvedR = clampf(carvedR, ex.y + baseMargin, maxSafeR)
		eraseRowLeft.append(carvedL)
		eraseRowRight.append(carvedR)
	boundaries.append(ERASE_ZONE_END)

func flipSlabKindAt(t: float) -> String:
	if t >= FLIP_DATA_SPLITS[0] and t < FLIP_DATA_SPLITS[FLIP_DATA_SPLITS.size() - 1]:
		return "data"
	if t >= FLIP_ADBC_SPLITS[0] and t < FLIP_ADBC_SPLITS[FLIP_ADBC_SPLITS.size() - 1]:
		return "adbc"
	if t >= FLIP_FM_SPLITS[0] and t < FLIP_FM_SPLITS[FLIP_FM_SPLITS.size() - 1]:
		return "fm"
	return ""

func flipSlabSpecAt(t: float) -> Dictionary:
	for kindKey: String in ["data", "adbc", "fm"]:
		var arr: PackedFloat64Array = FLIP_DATA_SPLITS if kindKey == "data" else (FLIP_ADBC_SPLITS if kindKey == "adbc" else FLIP_FM_SPLITS)
		if t >= arr[0] and t < arr[arr.size() - 1]:
			for i: int in range(arr.size() - 1):
				if t >= arr[i] and t < arr[i + 1]:
					return {"kind": kindKey, "index": i, "start": arr[i], "end": arr[i + 1]}
	return {}

func cardIndexAt(t: float) -> int:
	for i: int in range(cardRanges.size()):
		var r: Vector2 = cardRanges[i]
		var hi: float = CARD_END if i == cardRanges.size() - 1 else r.y
		if t >= r.x - 0.001 and t < hi + 0.001:
			return i + 1
	return 0

func recenterMesh(mesh: ArrayMesh, pivot: Vector3) -> ArrayMesh:
	var out: ArrayMesh = ArrayMesh.new()
	for s: int in range(mesh.get_surface_count()):
		var arrays: Array = mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i: int in range(verts.size()):
			verts[i] -= pivot
		arrays[Mesh.ARRAY_VERTEX] = verts
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out

func roadEulerBasis(pitchX: float, yawY: float, rollZ: float) -> Basis:
	if absf(pitchX) < 0.00001 and absf(yawY) < 0.00001 and absf(rollZ) < 0.00001:
		return Basis.IDENTITY
	var localRot: Basis = Basis.from_euler(Vector3(pitchX, yawY, rollZ))
	return ROAD_BASIS * localRot * ROAD_BASIS.transposed()

func beginBuild(ownerLevel: Node3D, syncSurfaceUntilTime: float = 28.0) -> void:
	level = ownerLevel
	name = "LyricRoad"
	origin = level.START
	origin.y = 0.0
	speed = level.SPEED * ALONG.x
	endTime = level.duration
	inputTimes.resize(level.turns.size())
	inputTimes.fill(-1.0)
	surface = ShaderMaterial.new()
	surface.shader = DRAW
	body = StaticBody3D.new()
	body.name = "Conductors"
	body.collision_layer = 4
	body.collision_mask = 0
	add_child(body)
	obstacleBodies.append(body)
	planSurface()
	beginBuildSurface()
	stepBuildSurface(syncSurfaceUntilTime, -1)
	buildDynamicRails()
	buildCorridorCalibrationCues()
	_creationStageNode = load("res://Levels/WorldExecuteMe/CreationStage.gd").new()
	add_child(_creationStageNode)
	_creationStageNode.beginBuild(level, self)
	stages.append(_creationStageNode)
	_stageStepIdx = 0
	_stagesDone = false
	_barriersMerged = false
	updateWorld(0.0, 0.0)

func builtSurfaceTime() -> float:
	return endTime if _surfDone else _surfT

func isSurfaceComplete() -> bool:
	return _surfDone

func isBuildComplete() -> bool:
	return _surfDone and _stagesDone

func stepRemainingStages(budgetUsec: int = 8000) -> bool:
	if _stagesDone:
		return true
	var startedUsec: int = Time.get_ticks_usec()
	while not _stagesDone:
		match _stageStepIdx:
			0:
				buildFadedPillars()
				_stageStepIdx = 1
			1:
				_pendingAloneScript = load("res://Levels/WorldExecuteMe/AloneArchipelagoStage.gd") as Script
				_stageStepIdx = 2
			2:
				aloneStage = _pendingAloneScript.new()
				_pendingAloneScript = null
				add_child(aloneStage)
				aloneStage.build(level, self)
				_stageStepIdx = 3
			3:
				buildResonanceStops()
				_stageStepIdx = 4
			4:
				buildCornerStops()
				_stageStepIdx = 5
			5:
				pointsDimensionStage = load("res://Levels/WorldExecuteMe/PointsDimensionStage.gd").new()
				add_child(pointsDimensionStage)
				pointsDimensionStage.build(level, self)
				_stageStepIdx = 6
			6:
				compassCorridor = load("res://Levels/WorldExecuteMe/CompassArcCorridor.gd").new()
				add_child(compassCorridor)
				compassCorridor.build(level, self)
				_stageStepIdx = 7
			7:
				eraseStage = load("res://Levels/WorldExecuteMe/EraseFragmentsStage.gd").new()
				add_child(eraseStage)
				eraseStage.build(level, self)
				_stageStepIdx = 8
			8:
				executionEchoStage = load("res://Levels/WorldExecuteMe/ExecutionEchoStage.gd").new()
				add_child(executionEchoStage)
				executionEchoStage.build(level, self)
				_stageStepIdx = 9
			9:
				if is_instance_valid(_creationStageNode):
					if _creationStageNode.stepBuild():
						_stageStepIdx = 10
				else:
					_stageStepIdx = 10
			10:
				var memStage: Node3D = load("res://Levels/WorldExecuteMe/MemoryStage.gd").new()
				add_child(memStage)
				memStage.build(level, self)
				stages.append(memStage)
				_stageStepIdx = 11
			11:
				if not is_instance_valid(_timeChamberNode):
					_timeChamberNode = load("res://Levels/WorldExecuteMe/TimeChamber.gd").new()
					add_child(_timeChamberNode)
					_timeChamberNode.beginBuild(level, self)
					stages.append(_timeChamberNode)
				if _timeChamberNode.stepBuild():
					_stageStepIdx = 12
			12:
				var punchStage: Node3D = load("res://Levels/WorldExecuteMe/PunchDeck.gd").new()
				add_child(punchStage)
				punchStage.build(level, self)
				stages.append(punchStage)
				press = punchStage
				_stagesDone = true
				mergeStaticBarrierChildren()
				updateWorld(float(level.get("songTime")) if is_instance_valid(level) else 0.0, 0.0)
				return true
		if budgetUsec > 0 and (Time.get_ticks_usec() - startedUsec) >= budgetUsec:
			return false
	return true

func build(ownerLevel: Node3D) -> void:
	beginBuild(ownerLevel, INF)
	while not stepBuildSurface(INF, -1):
		pass
	while not stepRemainingStages(-1):
		pass
	mergeStaticBarrierChildren()

func restoreAt(t: float) -> void:
	var endIndex: int = level.turns.bsearch(t)
	for i: int in range(inputTimes.size()):
		inputTimes[i] = level.turns[i] if i < endIndex else -1.0
	motionTime = t
	flipLastStage = -999
	c5SettledSide = 0
	cardSettledSide = 0
	fadedSettledSide = 0
	corridorPrevActive = true
	mechLands.clear()
	mechReleases.clear()
	mechStates.clear()
	for lift: Dictionary in lifts:
		lift["lastU"] = -1.0
		lift["lastVis"] = true
	liftStarts.clear()
	liftLastU.clear()
	liftLastVis.clear()
	moveBridges(t)
	updateFlipSlabs(t)
	updateC5Chunks(t)
	updateCardViews(t)
	updateFadedPillars(t, 0.0)
	if is_instance_valid(aloneStage):
		aloneStage.updateWorld(t, 0.0)
	updateDynamicRails(t, 0.0)
	if is_instance_valid(pointsDimensionStage):
		pointsDimensionStage.updateWorld(t, 0.0)
	if is_instance_valid(compassCorridor):
		compassCorridor.updateWorld(t, 0.0)
	if is_instance_valid(eraseStage):
		eraseStage.updateWorld(t, 0.0)
	if is_instance_valid(executionEchoStage):
		executionEchoStage.updateWorld(t, 0.0)
	dropPlatforms(t)
	depressKey(t)

func recordTurn(index: int, t: float) -> void:
	if index >= 0 and index < inputTimes.size():
		inputTimes[index] = t

func turnAt(index: int) -> float:
	if index < 0 or index >= inputTimes.size():
		return -1.0
	if level.demoModeActive or (not level.running and level.isChartStudioOpen()):
		return level.turns[index] if level.turns[index] <= motionTime else -1.0
	return inputTimes[index] if inputTimes[index] <= motionTime + 0.0001 else -1.0

func hitAt(t: float) -> float:
	var idx: int = level.turns.bsearch(t)
	if idx > 0 and (idx >= inputTimes.size() or t - level.turns[idx-1] < level.turns[idx] - t):
		idx -= 1
	return turnAt(idx)

func buildCornerStops() -> void:
	var ceramic: StandardMaterial3D = StandardMaterial3D.new()
	ceramic.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ceramic.vertex_color_use_as_albedo = true
	ceramic.vertex_color_is_srgb = true
	ceramic.cull_mode = BaseMaterial3D.CULL_DISABLED
	var obsScript: Script = load("res://Levels/WorldExecuteMe/LyricObstacles.gd") as Script
	var models: Dictionary[String,ArrayMesh] = {}
	var starts: Array[int] = CORNER_STARTS.duplicate()
	for k: int in range(1, cardRanges.size()):
		var landing: int = level.turns.bsearch(cardRanges[k].x)
		for idx: int in [landing-2,landing-1]:
			starts.append(roundi(level.turns[idx]*1000.0))
	for ms: int in starts:
		var i: int = level.turns.bsearch((ms-0.5)*0.001)
		var t: float = level.turns[i]
		var a: Vector3 = level.points[i+1]
		var b: Vector3 = level.points[i+2]
		var c: Vector3 = level.points[i+3]
		var crossing: bool = a.y!=c.y
		b.y = a.y
		c.y = a.y
		var incoming: Vector3 = (c-b).normalized()
		var outgoing: Vector3 = (b-a).normalized()
		var stepIn: float = b.distance_to(c)
		var stepOut: float = b.distance_to(a)
		var gap: float = clampf(minf(stepIn,stepOut)-0.36,1.04,1.31)
		if t>=147.8 and t<158.95:
			gap = 1.36
		# A single late turn would go through a+c-b. Keep the two real legs clear.
		var sizeIn: float = clampf(stepIn-gap+0.13,0.68,1.62)
		var sizeOut: float = clampf(stepOut-gap+0.13,0.68,1.62)
		var x: float = minf(maxf(gap,stepIn-sizeIn),stepIn-0.39)
		var z: float = maxf(maxf(gap,stepOut-sizeOut),minf(stepOut-0.01,1.56))
		var clearance: float = 0.95
		if ms in [141201,143071]:
			clearance = 0.705
		elif ms == 161750:
			clearance = 0.78
		elif ms == 148814:
			clearance = 1.0
		var inner: float = minf(x,maxf(clearance,stepIn-0.94))
		sizeIn += x-inner
		x = inner
		if crossing:
			x = minf(stepIn-0.39,1.62)
			z = minf(stepOut-0.04,1.70)
			sizeIn = minf(1.85,stepIn-x+0.53)
			sizeOut = minf(1.85,stepOut-z+0.53)
		var p: Vector3 = a + incoming*(x+sizeIn*0.5) + outgoing*(stepOut-z-sizeOut*0.5)
		p.y = level.plateauHeightAt(t)-0.5
		if isPointHollowedOnCard(t, p):
			continue
		var card: bool = t >= CARD_START and t < CARD_END
		var pale: bool = (t>29.5 and t<41.4) or (t>51.7 and t<57.4) or t>162.7 and t<192.2
		var h: float = 0.40 if card or t>205.9 else (0.76 if pale else 0.82)
		var size: Vector3 = incoming*sizeIn+outgoing*sizeOut+Vector3.UP*h
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = size
		var hull: CollisionShape3D = CollisionShape3D.new()
		hull.shape = shape
		hull.position = p+Vector3.UP*h*0.5
		body.add_child(hull)
		var kind: String = obsScript.call("motif", t, crossing)
		if not models.has(kind):
			models[kind] = obsScript.call("sculpt", kind)
		var top: MeshInstance3D = MeshInstance3D.new()
		top.name = "%s_%06d" % [kind,ms]
		top.mesh = models[kind]
		if size.x >= size.z:
			top.scale = size
		else:
			top.rotation.y = PI*0.5
			top.scale = Vector3(size.z,h,size.x)
		top.material_override = ceramic
		top.position = p
		top.visibility_range_end = 65.0
		top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(top)

func buildCorridorTickMesh() -> ArrayMesh:
	var m: Relief = Relief.new()
	# Unit pillar rooted at Y=0 so vertical pulse scales strictly upward from the rail crest.
	m.block(Vector3(0.0, 0.50, 0.0), Vector3(1.0, 1.0, 1.0), Color.WHITE)
	return m.finish()

func createCorridorTickMaterial() -> Material:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	return mat

func buildCorridorCalibrationCues() -> void:
	# Restrained beat-aligned rail-crest fins & first-turn entry pylons in parallel straight corridors (0 collision, 1 draw call).
	var windows: Array[Dictionary] = [
		{"start": 0.18, "end": 1.88, "tick": Color("ffb838"), "anchor": Color("ffe27a")},
		{"start": 1.88, "end": 3.93, "tick": Color("ffb838"), "anchor": Color("ffe27a")},
		{"start": 47.04, "end": 48.32, "tick": Color("ffba36"), "anchor": Color("ff4d5a")},
		{"start": 48.32, "end": 51.68, "tick": Color("ffbe40"), "anchor": Color("ffe27a")},
		{"start": 63.35, "end": 64.42, "tick": Color("ffbe40"), "anchor": Color("ffe27a")},
		{"start": 70.10, "end": 73.38, "tick": Color("ffb838"), "anchor": Color("ffe27a")},
		{"start": 158.96, "end": 162.68, "tick": Color("ff485c"), "anchor": Color("ffcf58")},
	]
	# Right-handed basis (-SIDE x UP . ALONG == +1) so transforms stay positive-determinant.
	var tickBasis: Basis = Basis(-SIDE, Vector3.UP, ALONG)
	for win: Dictionary in windows:
		var wStart: float = float(win["start"])
		var wEnd: float = float(win["end"])
		var tickCol: Color = win["tick"] as Color
		var anchorCol: Color = win["anchor"] as Color
		var idx0: int = level.turns.bsearch(wStart)
		var idx1: int = level.turns.bsearch(wEnd)
		var firstPlaced: bool = false
		for i: int in range(idx0, idx1):
			var t: float = float(level.turns[i])
			if level.inGap(t) or bridgeAt(t) >= 0:
				continue
			var isFirst: bool = not firstPlaced
			firstPlaced = true
			var side: int = 1 if lateral(t) > lateral(t - 0.03) else -1
			var railH: float = railHeight(t)
			# Straddle the 0..0.18m raised rail solidly (sunk 4cm into crest) or plant firmly on the flush outer curb.
			var crestOffset: float = 0.16 if railH > 0.0 else 0.24
			var seatY: float = maxf(0.0, railH - 0.04)
			var basePos: Vector3 = edgeAt(t, side) + SIDE * (float(side) * crestOffset) + Vector3.UP * seatY
			var baseScale: Vector3 = Vector3(0.54, 0.64, 0.28) if isFirst else Vector3(0.46, 0.28, 0.18)
			var dim: float = 1.0 - 0.45 * smoothstep(111.5, 116.4, t) if (t >= 110.98 and t <= 116.5) else 1.0
			var colMain: Color = (anchorCol if isFirst else tickCol) * dim
			corridorTicks.append({
				"time": t,
				"pos": basePos,
				"basis": tickBasis,
				"scale": baseScale,
				"color": Color(colMain.r, colMain.g, colMain.b, 1.0),
				"isFirst": isFirst,
			})
			if isFirst:
				# Matching opposite-wall threshold marker framing the corridor's first turn.
				var oppPos: Vector3 = edgeAt(t, -side) + SIDE * (float(-side) * crestOffset) + Vector3.UP * seatY
				var colOpp: Color = tickCol * dim
				corridorTicks.append({
					"time": t,
					"pos": oppPos,
					"basis": tickBasis,
					"scale": Vector3(0.46, 0.38, 0.20),
					"color": Color(colOpp.r, colOpp.g, colOpp.b, 1.0),
					"isFirst": false,
				})
	if corridorTicks.is_empty():
		return
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = buildCorridorTickMesh()
	mm.instance_count = corridorTicks.size()
	for idx: int in range(corridorTicks.size()):
		var entry: Dictionary = corridorTicks[idx]
		var b: Basis = (entry["basis"] as Basis) * Basis.from_scale(entry["scale"] as Vector3)
		mm.set_instance_transform(idx, Transform3D(b, entry["pos"] as Vector3))
		mm.set_instance_color(idx, entry["color"] as Color)
	corridorTicksMM = MultiMeshInstance3D.new()
	corridorTicksMM.name = "CorridorCalibrationTicksMM"
	corridorTicksMM.multimesh = mm
	corridorTicksMM.material_override = createCorridorTickMaterial()
	corridorTicksMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(corridorTicksMM)

func updateCorridorCues(time: float, beat: float) -> void:
	if not is_instance_valid(corridorTicksMM) or corridorTicks.is_empty():
		return
	if corridorTickTimes.size() != corridorTicks.size():
		corridorTickTimes.resize(corridorTicks.size())
		corridorMinT = 9999.0
		corridorMaxT = -9999.0
		for ci: int in range(corridorTicks.size()):
			var ct: float = float(corridorTicks[ci]["time"])
			corridorTickTimes[ci] = ct
			corridorMinT = minf(corridorMinT, ct)
			corridorMaxT = maxf(corridorMaxT, ct)
	var inCorridorRange: bool = time >= corridorMinT - 6.6 and time <= corridorMaxT + 6.6
	if not inCorridorRange and not corridorPrevActive:
		return
	corridorPrevActive = inCorridorRange
	var mm: MultiMesh = corridorTicksMM.multimesh
	for idx: int in range(corridorTicks.size()):
		var tTick: float = corridorTickTimes[idx]
		if absf(time - tTick) > 6.5:
			continue
		var entry: Dictionary = corridorTicks[idx]
		var dt: float = time - tTick
		var hitPulse: float = exp(-pow(dt / 0.16, 2.0))
		var approach: float = smoothstep(-0.75, -0.02, dt) * (1.0 - smoothstep(0.02, 0.24, dt))
		var baseScale: Vector3 = entry["scale"] as Vector3
		var isFirst: bool = bool(entry["isFirst"])
		var boostY: float = 1.0 + approach * (0.45 if isFirst else 0.72) + hitPulse * (0.55 if isFirst else 0.95) + beat * 0.14
		var s: Vector3 = Vector3(baseScale.x * (1.0 + hitPulse * 0.18), baseScale.y * boostY, baseScale.z * (1.0 + hitPulse * 0.18))
		var b: Basis = (entry["basis"] as Basis) * Basis.from_scale(s)
		mm.set_instance_transform(idx, Transform3D(b, entry["pos"] as Vector3))
		var baseCol: Color = entry["color"] as Color
		var bright: float = 0.88 + 0.32 * approach + 0.45 * hitPulse
		mm.set_instance_color(idx, Color(minf(1.25, baseCol.r * bright), minf(1.25, baseCol.g * bright), minf(1.25, baseCol.b * bright), 1.0))

func buildChimeBarMesh(bodyColor: Color, tipColor: Color) -> ArrayMesh:
	var m: Relief = Relief.new()
	# Horizontal protruding bar: X in [0.0..0.16] is glowing inner tip cap, X in [0.16..1.0] is main body.
	m.block(Vector3(0.08, 0.50, 0.0), Vector3(0.16, 1.0, 1.0), tipColor)
	m.block(Vector3(0.58, 0.50, 0.0), Vector3(0.84, 1.0, 1.0), bodyColor)
	return m.finish()

func createChimeBarMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WEMShared.getSharedLitVColShader()
	mat.set_shader_parameter(&"uMode", WEMShared.LIT_CHIME_BAR)
	return mat

func finalizeResonanceChimes() -> void:
	var cyanIndices: Array[int] = []
	var ceramicIndices: Array[int] = []
	for idx: int in range(resonanceChimes.size()):
		if bool(resonanceChimes[idx]["isCyan"]):
			resonanceChimes[idx]["slot"] = cyanIndices.size()
			cyanIndices.append(idx)
		else:
			resonanceChimes[idx]["slot"] = ceramicIndices.size()
			ceramicIndices.append(idx)
	var barMat: ShaderMaterial = createChimeBarMaterial()
	if not cyanIndices.is_empty():
		var mmCyan: MultiMesh = MultiMesh.new()
		mmCyan.transform_format = MultiMesh.TRANSFORM_3D
		mmCyan.use_colors = true
		mmCyan.use_custom_data = true
		mmCyan.mesh = buildChimeBarMesh(Color("3db8d6"), Color("b6f9ff"))
		mmCyan.instance_count = cyanIndices.size()
		for cSlot: int in range(cyanIndices.size()):
			mmCyan.set_instance_color(cSlot, Color.WHITE)
			mmCyan.set_instance_custom_data(cSlot, Color(0.0, 0.0, 0.0, 0.0))
		chimeCyanMM = MultiMeshInstance3D.new()
		chimeCyanMM.name = "ResonanceChimeCyanMM"
		chimeCyanMM.multimesh = mmCyan
		chimeCyanMM.material_override = barMat
		chimeCyanMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chimeCyanMM.visibility_range_end = 96.0
		chimeCyanMM.visible = false
		add_child(chimeCyanMM)
	if not ceramicIndices.is_empty():
		var mmCer: MultiMesh = MultiMesh.new()
		mmCer.transform_format = MultiMesh.TRANSFORM_3D
		mmCer.use_colors = true
		mmCer.use_custom_data = true
		mmCer.mesh = buildChimeBarMesh(Color("c6d6e6"), Color("ffffff"))
		mmCer.instance_count = ceramicIndices.size()
		for rSlot: int in range(ceramicIndices.size()):
			mmCer.set_instance_color(rSlot, Color.WHITE)
			mmCer.set_instance_custom_data(rSlot, Color(0.0, 0.0, 0.0, 0.0))
		chimeCeramicMM = MultiMeshInstance3D.new()
		chimeCeramicMM.name = "ResonanceChimeCeramicMM"
		chimeCeramicMM.multimesh = mmCer
		chimeCeramicMM.material_override = barMat
		chimeCeramicMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chimeCeramicMM.visibility_range_end = 96.0
		chimeCeramicMM.visible = false
		add_child(chimeCeramicMM)

func updateResonanceChimes(time: float, beat: float) -> void:
	var active: bool = time >= 100.2 and time <= 113.5
	if is_instance_valid(chimeCyanMM):
		chimeCyanMM.visible = active
	if is_instance_valid(chimeCeramicMM):
		chimeCeramicMM.visible = active
	if not active or resonanceChimes.is_empty():
		return
	var cyanMM: MultiMesh = chimeCyanMM.multimesh if is_instance_valid(chimeCyanMM) else null
	var ceramicMM: MultiMesh = chimeCeramicMM.multimesh if is_instance_valid(chimeCeramicMM) else null
	for entry: Dictionary in resonanceChimes:
		var unit: StaticBody3D = entry["unit"] as StaticBody3D
		var unitBasis: Basis = unit.transform.basis
		var unitPos: Vector3 = unit.transform.origin
		var phase: float = float(entry["phase"])
		var barTime: float = float(entry["time"])
		var innerDir: float = float(entry["innerDir"])
		var depth: float = float(entry["depth"])
		var baseH: float = float(entry["baseH"])
		var barThick: float = float(entry["barThick"])
		var near: float = exp(-pow((time - barTime) / 0.52, 2.0))
		var energy: float = 0.35 + 0.65 * beat + 0.90 * near
		# Inner protruding tip stays locked to the true collision edge; bar vibrates harmonically outward & vertically.
		var innerEdge: Vector3 = unitPos + unitBasis.x * (innerDir * depth * 0.5)
		var dirX: Vector3 = -unitBasis.x * innerDir
		var dirZ: Vector3 = -unitBasis.z * innerDir
		var vibY: float = 0.08 + 0.032 * sin(time * 7.4 + phase) + 0.024 * sin(time * 32.0 + phase * 1.7) * energy
		var barH: float = baseH * (0.90 + 0.14 * absf(sin(time * 5.8 + phase)) + 0.10 * beat + 0.14 * near)
		var visDepth: float = depth * (1.0 + 0.045 * sin(time * 8.2 + phase) + 0.055 * beat + 0.075 * near)
		var tremorZ: float = sin(time * 38.0 + phase * 2.1) * (0.014 + 0.026 * energy)
		var tilt: float = sin(time * 26.0 + phase * 1.3) * (0.015 + 0.028 * energy)
		var xAxis: Vector3 = (dirX + Vector3.UP * tilt).normalized() * visDepth
		var yAxis: Vector3 = (Vector3.UP - dirX * tilt).normalized() * barH
		var zAxis: Vector3 = dirZ * barThick
		var worldPos: Vector3 = innerEdge + dirZ * tremorZ + Vector3.UP * vibY
		var barBasis: Basis = Basis(xAxis, yAxis, zAxis)
		var slotIdx: int = int(entry["slot"])
		if bool(entry["isCyan"]) and cyanMM != null:
			cyanMM.set_instance_transform(slotIdx, Transform3D(barBasis, worldPos))
		elif not bool(entry["isCyan"]) and ceramicMM != null:
			ceramicMM.set_instance_transform(slotIdx, Transform3D(barBasis, worldPos))

func buildResonanceStops() -> void:
	chimeRodMaterial = StandardMaterial3D.new()
	chimeRodMaterial.vertex_color_use_as_albedo = true
	chimeRodMaterial.vertex_color_is_srgb = true
	chimeRodMaterial.roughness = 0.36
	chimeRodMaterial.metallic = 0.28
	chimeRodMaterial.emission_enabled = true
	chimeRodMaterial.emission = Color("e5cc88")
	chimeRodMaterial.emission_energy_multiplier = 0.18
	var barIndex: int = 0
	for i: int in range(level.turns.bsearch(103.65),level.turns.bsearch(118.15)):
		var t: float = level.turns[i]
		if t > 110.75 and t < 116.08:
			continue
		var side: int = 1 if lateral(t) > lateral(t-0.03) else -1
		var bridge: bool = t > 116.8
		var seat: bool = t > 111.0 and not bridge
		var isChime: bool = not seat and not bridge
		var at: float = t + 0.163
		var length: float = 0.46 if bridge else 0.58
		var tip: float = side * lateral(at) + length * 0.5 + 1.58
		var depth: float = maxf(0.58, valueAt(spans,at) + side * valueAt(centers,at) - tip)
		var base: Color = Color("253354") if not bridge else Color("34435e")
		var trim: Color = Color("5becec") if side > 0 else Color("ffc45e")
		if seat:
			trim = Color("61c3c4") if side > 0 else Color("d56175")
		elif bridge:
			trim = Color("c45468")
		var unit: StaticBody3D = barrier(at,side,length,depth,0.56 if bridge else (0.68 if seat else 0.58),base,trim,0.0 if bridge else 1.68,t+0.46 if seat else -1.0,tip,isChime)
		if seat and not mechanisms.is_empty() and mechanisms[mechanisms.size() - 1]["unit"] == unit:
			mechanisms[mechanisms.size() - 1]["delta"] = Vector3.DOWN * 0.72
			mechanisms[mechanisms.size() - 1]["hideWhenRetracted"] = true
		if isChime:
			resonanceChimes.append({
				"unit": unit,
				"innerDir": float(side),
				"depth": depth,
				"baseH": 0.48,
				"barThick": clampf(length * 0.86, 0.42, 0.54),
				"phase": float(barIndex) * 0.86,
				"time": at,
				"isCyan": (barIndex % 3) != 0,
				"slot": 0,
			})
			barIndex += 1
	finalizeResonanceChimes()

func barrier(t: float, side: int, length: float, depth: float, height: float, paint: Color, trim: Color, travel: float = 0.0, release: float = -1.0, tip: float = INF, chimeStyle: bool = false) -> StaticBody3D:
	var reach: float = (length * 0.5 + 1.08) / speed
	var envelope: Vector2 = rangeAt(t - reach, t + reach)
	var inner: float = (envelope.y if side > 0 else -envelope.x) + 1.44 if tip == INF else tip
	var p: Vector3 = sampleAt(t) + SIDE * (side * (inner + depth * 0.5) - valueAt(centers,t))
	var unit: StaticBody3D = StaticBody3D.new()
	unit.name = "Stop_%06d_%d" % [roundi(t*1000.0), side]
	unit.transform = Transform3D(Basis(-SIDE,Vector3.UP,ALONG), p)
	unit.collision_layer = 4
	unit.collision_mask = 0
	add_child(unit)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(depth, height, length)
	var hull: CollisionShape3D = CollisionShape3D.new()
	hull.shape = shape
	hull.position.y = height * 0.5
	unit.add_child(hull)
	if chimeStyle:
		var innerDir: float = float(side)
		var rack: Relief = Relief.new()
		# Low dark shadow rail + twin warm-gold mounting rods echoing the reference chime bars.
		rack.block(Vector3(0.0, 0.025, 0.0), Vector3(depth, 0.05, length * 0.62), Color("162238"))
		for rodFrac: float in [0.22, 0.42]:
			var rodX: float = -innerDir * depth * rodFrac
			rack.block(Vector3(rodX, 0.095, 0.0), Vector3(0.072, 0.072, length + 0.34), Color("e5cc88"))
		var rackView: MeshInstance3D = MeshInstance3D.new()
		rackView.name = "ChimeRods"
		rackView.mesh = rack.finish()
		rackView.material_override = chimeRodMaterial
		rackView.visibility_range_end = 90.0
		rackView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		unit.add_child(rackView)
	else:
		var lid: float = minf(0.12,height*0.22)
		var bVerts: PackedVector3Array = PackedVector3Array()
		var bNorms: PackedVector3Array = PackedVector3Array()
		var bUvs: PackedVector2Array = PackedVector2Array()
		var bUv2s: PackedVector2Array = PackedVector2Array()
		var bCols: PackedColorArray = PackedColorArray()
		_appendBakedBox(bVerts, bNorms, bUvs, bUv2s, bCols, hull.position, shape.size, paint, Color(0.0, 0.0, 0.0, 1.0), 1.0, 0.0)
		var trimEmLin: Color = (trim * 0.52).srgb_to_linear()
		_appendBakedBox(bVerts, bNorms, bUvs, bUv2s, bCols, Vector3(0.0, height - lid * 0.52, 0.0), Vector3(depth + 0.024, lid, length + 0.024), trim, trimEmLin, 1.0, 0.0)
		var hullMesh: ArrayMesh = _buildBakedArrayMesh(bVerts, bNorms, bUvs, bUv2s, bCols)
		var hullView: MeshInstance3D = MeshInstance3D.new()
		hullView.name = "BarrierHull"
		hullView.mesh = hullMesh
		hullView.material_override = _getBarrierMergedMaterial()
		hullView.visibility_range_end = 76.0
		hullView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		unit.add_child(hullView)
	barriers.append(unit)
	obstacleBodies.append(unit)
	if travel > 0.0 or release >= 0.0:
		var settleLead: float = 0.68 if chimeStyle else 0.34
		mechanisms.append({"unit":unit,"base":p,"delta":SIDE*side*travel,"land":t-reach-settleLead,"release":release})
	return unit

func _getBarrierMergedMaterial() -> ShaderMaterial:
	if _barrierMergedMat == null:
		_barrierMergedMat = ShaderMaterial.new()
		_barrierMergedMat.shader = WEMShared.getSharedLitVColShader()
		_barrierMergedMat.set_shader_parameter(&"uMode", WEMShared.LIT_BAKED_BARRIER)
	return _barrierMergedMat

static func _appendBakedBox(verts: PackedVector3Array, norms: PackedVector3Array, uvs: PackedVector2Array, uv2s: PackedVector2Array, cols: PackedColorArray, center: Vector3, size: Vector3, colSrgb: Color, emLin: Color, roughVal: float, metalVal: float) -> void:
	var h: Vector3 = size * 0.5
	var p000: Vector3 = center + Vector3(-h.x, -h.y, -h.z)
	var p100: Vector3 = center + Vector3( h.x, -h.y, -h.z)
	var p110: Vector3 = center + Vector3( h.x,  h.y, -h.z)
	var p010: Vector3 = center + Vector3(-h.x,  h.y, -h.z)
	var p001: Vector3 = center + Vector3(-h.x, -h.y,  h.z)
	var p101: Vector3 = center + Vector3( h.x, -h.y,  h.z)
	var p111: Vector3 = center + Vector3( h.x,  h.y,  h.z)
	var p011: Vector3 = center + Vector3(-h.x,  h.y,  h.z)
	var packedCol: Color = Color(colSrgb.r, colSrgb.g, colSrgb.b, metalVal)
	var packedUv: Vector2 = Vector2(emLin.r, emLin.g)
	var packedUv2: Vector2 = Vector2(emLin.b, roughVal)
	var faces: Array[Array] = [
		[Vector3.UP,      p010, p110, p111, p011],
		[Vector3.DOWN,    p001, p101, p100, p000],
		[Vector3.LEFT,    p010, p011, p001, p000],
		[Vector3.RIGHT,   p111, p110, p100, p101],
		[Vector3.FORWARD, p110, p010, p000, p100],
		[Vector3.BACK,    p011, p111, p101, p001],
	]
	var base: int = verts.size()
	verts.resize(base + 36)
	norms.resize(base + 36)
	uvs.resize(base + 36)
	uv2s.resize(base + 36)
	cols.resize(base + 36)
	var idx: int = base
	for f: Array in faces:
		var n: Vector3 = f[0] as Vector3
		var v0: Vector3 = f[1] as Vector3
		var v1: Vector3 = f[2] as Vector3
		var v2: Vector3 = f[3] as Vector3
		var v3: Vector3 = f[4] as Vector3
		verts[idx] = v0; verts[idx + 1] = v1; verts[idx + 2] = v2
		verts[idx + 3] = v0; verts[idx + 4] = v2; verts[idx + 5] = v3
		for k: int in range(6):
			norms[idx + k] = n
			uvs[idx + k] = packedUv
			uv2s[idx + k] = packedUv2
			cols[idx + k] = packedCol
		idx += 6

static func _buildBakedArrayMesh(verts: PackedVector3Array, norms: PackedVector3Array, uvs: PackedVector2Array, uv2s: PackedVector2Array, cols: PackedColorArray) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_COLOR] = cols
	var outMesh: ArrayMesh = ArrayMesh.new()
	outMesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return outMesh

static func _isStaticBarrierChild(mi: MeshInstance3D, hasRingPairHost: bool) -> bool:
	var nm: String = str(mi.name)
	if nm in ["BarrierHull", "Socket", "GuidePins", "Groove", "ObjectOutline", "Register", "Caliper", "Xylem", "LoopHeel", "HypnoticRim", "OpenBrace", "BrokenGate", "QuestionDot"]:
		return true
	if nm.begins_with("EraPodium_"):
		return true
	if hasRingPairHost and nm.begins_with("@MeshInstance3D@"):
		return mi.mesh.get_aabb().size.y < 0.35
	return false

func _canBakeMaterialForBarrierMerge(mat: Material) -> bool:
	if mat == _barrierMergedMat:
		return true
	if mat is StandardMaterial3D:
		var sm: StandardMaterial3D = mat as StandardMaterial3D
		return (
			sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
			and sm.albedo_texture == null
			and sm.blend_mode == BaseMaterial3D.BLEND_MODE_MIX
			and not sm.no_depth_test
			and sm.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED
		)
	return false

func _appendMeshInstanceToBaked(mi: MeshInstance3D, outVerts: PackedVector3Array, outNorms: PackedVector3Array, outUvs: PackedVector2Array, outUv2s: PackedVector2Array, outCols: PackedColorArray) -> bool:
	var srcMesh: Mesh = mi.mesh
	if srcMesh == null:
		return false
	var surfCount: int = srcMesh.get_surface_count()
	if surfCount <= 0:
		return false
	var xf: Transform3D = mi.transform
	var nrmBasis: Basis = xf.basis.inverse().transposed()
	var flipWind: bool = xf.basis.determinant() < 0.0
	for s: int in range(surfCount):
		if srcMesh is ArrayMesh and (srcMesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return false
		var mat: Material = mi.material_override
		if mat == null:
			mat = mi.get_surface_override_material(s)
		if mat == null:
			mat = srcMesh.surface_get_material(s)
		if not _canBakeMaterialForBarrierMerge(mat):
			return false
		var arrays: Array = srcMesh.surface_get_arrays(s)
		if arrays.is_empty():
			continue
		var sVerts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		if sVerts.is_empty():
			continue
		var sNorms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var sCols: PackedColorArray = arrays[Mesh.ARRAY_COLOR] as PackedColorArray if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var sUvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var sUv2s: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2] as PackedVector2Array if arrays[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
		var sIdx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] as PackedInt32Array if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var hasNorms: bool = sNorms.size() == sVerts.size()
		var hasCols: bool = sCols.size() == sVerts.size()
		var isBaked: bool = (mat == _barrierMergedMat) and hasCols and sUvs.size() == sVerts.size() and sUv2s.size() == sVerts.size()
		var sm: StandardMaterial3D = mat as StandardMaterial3D if not isBaked else null
		var isUnshaded: bool = sm != null and sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
		var albCol: Color = sm.albedo_color if sm != null else Color.WHITE
		var albIsWhite: bool = albCol.is_equal_approx(Color.WHITE)
		var albLin: Color = albCol.srgb_to_linear()
		var emLin: Color = (sm.emission.srgb_to_linear() * sm.emission_energy_multiplier) if (sm != null and sm.emission_enabled) else Color(0.0, 0.0, 0.0, 1.0)
		var roughVal: float = -1.0 if isUnshaded else (sm.roughness if sm != null else 1.0)
		var metalVal: float = 0.0 if isUnshaded else (sm.metallic if sm != null else 0.0)
		var useVCol: bool = sm != null and sm.vertex_color_use_as_albedo and hasCols
		var vColSrgb: bool = sm != null and sm.vertex_color_is_srgb
		var constUv: Vector2 = Vector2(emLin.r, emLin.g)
		var constUv2: Vector2 = Vector2(emLin.b, roughVal)
		var triIdxCount: int = sIdx.size() if not sIdx.is_empty() else sVerts.size()
		if triIdxCount < 3 or (triIdxCount % 3) != 0:
			continue
		var dstBase: int = outVerts.size()
		outVerts.resize(dstBase + triIdxCount)
		outNorms.resize(dstBase + triIdxCount)
		outUvs.resize(dstBase + triIdxCount)
		outUv2s.resize(dstBase + triIdxCount)
		outCols.resize(dstBase + triIdxCount)
		var wIdx: int = dstBase
		var k: int = 0
		while k < triIdxCount:
			var i0: int = sIdx[k] if not sIdx.is_empty() else k
			var i1: int = sIdx[k + (2 if flipWind else 1)] if not sIdx.is_empty() else (k + (2 if flipWind else 1))
			var i2: int = sIdx[k + (1 if flipWind else 2)] if not sIdx.is_empty() else (k + (1 if flipWind else 2))
			var p0: Vector3 = xf * sVerts[i0]
			var p1: Vector3 = xf * sVerts[i1]
			var p2: Vector3 = xf * sVerts[i2]
			var faceN: Vector3 = Vector3.UP
			if not hasNorms:
				var crossN: Vector3 = (p2 - p0).cross(p1 - p0)
				faceN = crossN.normalized() if crossN.length_squared() > 1e-10 else Vector3.UP
			var triIds: Array[int] = [i0, i1, i2]
			var triPts: Array[Vector3] = [p0, p1, p2]
			for c: int in range(3):
				var vi: int = triIds[c]
				outVerts[wIdx] = triPts[c]
				if hasNorms:
					var tn: Vector3 = nrmBasis * sNorms[vi]
					outNorms[wIdx] = tn.normalized() if tn.length_squared() > 1e-10 else Vector3.UP
				else:
					outNorms[wIdx] = faceN
				if isBaked:
					outCols[wIdx] = sCols[vi]
					outUvs[wIdx] = sUvs[vi]
					outUv2s[wIdx] = sUv2s[vi]
				else:
					var finalSrgb: Color = albCol
					if useVCol:
						if albIsWhite:
							finalSrgb = sCols[vi] if vColSrgb else sCols[vi].linear_to_srgb()
						else:
							var vLin: Color = sCols[vi].srgb_to_linear() if vColSrgb else sCols[vi]
							finalSrgb = (vLin * albLin).linear_to_srgb()
					outCols[wIdx] = Color(finalSrgb.r, finalSrgb.g, finalSrgb.b, metalVal)
					outUvs[wIdx] = constUv
					outUv2s[wIdx] = constUv2
				wIdx += 1
			k += 3
	return true

func mergeStaticBarrierChildren() -> void:
	if _barriersMerged:
		return
	_barriersMerged = true
	var mechUnits: Dictionary = {}
	for m: Dictionary in mechanisms:
		var u: Variant = m.get("unit")
		if u != null:
			mechUnits[u] = true
	for unit: StaticBody3D in barriers:
		if not is_instance_valid(unit):
			continue
		# Skip CreationStage flip-deploy chips whose direct MeshInstance3D children are referenced in deployMeshes.
		if unit.has_node("Register") and not mechUnits.has(unit):
			continue
		var hasRingPairHost: bool = unit.has_node("Groove") or unit.has_node("ObjectOutline")
		var bakedGroup: Array[MeshInstance3D] = []
		var hostHull: MeshInstance3D = null
		for ch: Node in unit.get_children():
			if not (ch is MeshInstance3D):
				continue
			var mi: MeshInstance3D = ch as MeshInstance3D
			if mi.get_child_count() > 0 or mi.mesh == null or not mi.visible:
				continue
			if not _isStaticBarrierChild(mi, hasRingPairHost):
				continue
			var actMat: Material = mi.material_override
			if actMat == null and mi.mesh.get_surface_count() > 0:
				actMat = mi.get_surface_override_material(0)
				if actMat == null:
					actMat = mi.mesh.surface_get_material(0)
			if _canBakeMaterialForBarrierMerge(actMat):
				bakedGroup.append(mi)
				if mi.name == &"BarrierHull":
					hostHull = mi
		if bakedGroup.size() < 2:
			continue
		var outVerts: PackedVector3Array = PackedVector3Array()
		var outNorms: PackedVector3Array = PackedVector3Array()
		var outUvs: PackedVector2Array = PackedVector2Array()
		var outUv2s: PackedVector2Array = PackedVector2Array()
		var outCols: PackedColorArray = PackedColorArray()
		var mergedList: Array[MeshInstance3D] = []
		var maxVisRange: float = 0.0
		var anyZeroVisRange: bool = false
		for mi: MeshInstance3D in bakedGroup:
			var prevLen: int = outVerts.size()
			if _appendMeshInstanceToBaked(mi, outVerts, outNorms, outUvs, outUv2s, outCols):
				mergedList.append(mi)
				if mi.visibility_range_end <= 0.0:
					anyZeroVisRange = true
				else:
					maxVisRange = maxf(maxVisRange, mi.visibility_range_end)
			else:
				outVerts.resize(prevLen)
				outNorms.resize(prevLen)
				outUvs.resize(prevLen)
				outUv2s.resize(prevLen)
				outCols.resize(prevLen)
		if mergedList.size() < 2 or outVerts.is_empty():
			continue
		var targetHost: MeshInstance3D = hostHull if (hostHull != null and mergedList.has(hostHull)) else mergedList[0]
		targetHost.mesh = _buildBakedArrayMesh(outVerts, outNorms, outUvs, outUv2s, outCols)
		targetHost.transform = Transform3D.IDENTITY
		targetHost.material_override = _getBarrierMergedMaterial()
		targetHost.visibility_range_end = 0.0 if anyZeroVisRange else maxVisRange
		targetHost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for mi: MeshInstance3D in mergedList:
			if mi != targetHost:
				mi.queue_free()

func moveBarriers(time: float) -> void:
	var count: int = mechanisms.size()
	if count == 0:
		return
	if mechLands.size() != count:
		mechLands.resize(count)
		mechReleases.resize(count)
		mechStates.resize(count)
		for mi: int in range(count):
			var mItem: Dictionary = mechanisms[mi]
			mechLands[mi] = float(mItem["land"])
			mechReleases[mi] = float(mItem["release"])
			mechStates[mi] = float(mItem.get("lastState", -9.0))
	for i: int in range(count):
		var land: float = mechLands[i]
		var leave: float = mechReleases[i]
		var stateKey: float
		if time <= land - 0.53:
			stateKey = -1.0
		elif leave >= 0.0 and time >= leave + 0.5:
			stateKey = 2.0
		elif time >= land and (leave < 0.0 or time <= leave):
			stateKey = 1.0
		else:
			stateKey = 3.0 + time
		if stateKey <= 2.0 and mechStates[i] == stateKey:
			continue
		mechStates[i] = stateKey
		var item: Dictionary = mechanisms[i]
		item["lastState"] = stateKey
		var unit: StaticBody3D = item["unit"]
		var slideU: float = smoothstep(land-0.53,land,time)
		var departure: float = smoothstep(leave,leave+0.5,time) if leave >= 0.0 else 0.0
		var pos: Vector3 = item["base"] + item["delta"] * (1.0 - slideU + departure) - Vector3.UP * (departure*4.2)
		if unit.position != pos:
			unit.position = pos
		var shouldShow: bool = departure < 1.0 and (not bool(item.get("hideWhenRetracted", false)) or slideU > 0.001)
		if unit.visible != shouldShow:
			unit.visible = shouldShow
			unit.collision_layer = 4 if unit.visible else 0

func finalClick() -> float:
	if inputTimes.is_empty():
		return -1.0
	return turnAt(inputTimes.size() - 1)

func setPowerOff(amount: float) -> void:
	if is_instance_valid(surface):
		surface.set_shader_parameter("powerOff", clampf(amount, 0.0, 1.0))

func depressKey(time: float) -> void:
	var hit: float = finalClick()
	surface.set_shader_parameter("keyAt",hit)
	var offset: float = -0.18 * smoothstep(hit,hit+0.18,time) if hit >= 0.0 else 0.0
	if offset == keyOffset or not is_instance_valid(keyTop):
		return
	keyTop.position.y = offset
	keyShape.position.y = offset
	for i: int in range(keyFaceStart,keyFaceEnd):
		var f: PackedVector3Array = level.floorSurfaces[i]
		for j: int in range(3):
			f[j].y += offset-keyOffset
		level.floorSurfaces[i] = f
	keyOffset = offset

func lowerPlate(view: MeshInstance3D, shape: CollisionShape3D, first: int, last: int, end: float, offset: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(shape):
		return
	if offset == view.position.y:
		return
	if offset < 0.0 and level.running and not level.demoModeActive:
		if (level.player.global_position - origin).dot(ALONG) < speed * end + 0.98:
			return
	view.position.y = offset
	shape.position.y = offset
	var height: float = level.plateauHeightAt(end) - 0.5 + offset
	for i: int in range(first,last):
		var face: PackedVector3Array = level.floorSurfaces[i]
		for j: int in range(3):
			face[j].y = height
		level.floorSurfaces[i] = face

func dropPlatforms(time: float) -> void:
	var phase: float = clampf((time - 57.51) / 1.14, 0.0, 1.0)
	lowerPlate(dropDeck,dropShape,dropFaceStart,dropFaceEnd,57.37,-5.0*phase*phase)
	dropOffset = dropDeck.position.y if is_instance_valid(dropDeck) else 0.0
	lowerPlate(slitDeck,slitShape,slitFaceStart,slitFaceEnd,69.12,-7.0*smoothstep(69.48,69.81,time))

func moveBridges(time: float) -> void:
	var liftCount: int = lifts.size()
	if liftCount == 0:
		return
	if liftStarts.size() != liftCount:
		liftStarts.resize(liftCount)
		liftLastU.resize(liftCount)
		liftLastVis.resize(liftCount)
		for li: int in range(liftCount):
			var lItem: Dictionary = lifts[li]
			liftStarts[li] = float(lItem["start"])
			liftLastU[li] = float(lItem["lastU"])
			liftLastVis[li] = 1 if bool(lItem["lastVis"]) else 0
	for li: int in range(liftCount):
		var startT: float = liftStarts[li]
		var dt: float = startT - time
		var lastU: float = liftLastU[li]
		var lastVis: bool = liftLastVis[li] == 1
		if dt > 2.35 and lastU >= 0.99999 and not lastVis:
			continue
		if dt < -0.15 and lastU <= 0.00001 and lastVis:
			continue
		var lift: Dictionary = lifts[li]
		var view: MeshInstance3D = lift["view"] as MeshInstance3D
		var bridge: int = int(lift["bridge"])
		var slabIndex: int = int(lift["index"])
		var pivot: Vector3 = lift["pivot"] as Vector3
		var u: float = 0.0
		var vis: bool = true
		var posOffset: Vector3 = Vector3.ZERO
		var pitchX: float = 0.0
		var yawY: float = 0.0
		var rollZ: float = 0.0
		var timeDep: bool = false
		if bridge == 0:
			u = smoothstep(0.55, 1.23, dt)
			vis = u < 0.995
			if u > 0.0:
				var sgn0: float = 1.0 if (slabIndex % 2 == 0) else -1.0
				posOffset = Vector3.UP * (-4.5 * u)
				pitchX = deg_to_rad(-64.0) * u
				yawY = deg_to_rad(32.0 * sgn0) * u
		elif bridge == 1:
			u = smoothstep(0.46, 1.04, dt)
			vis = u < 0.995
			if u > 0.0:
				var riseU: float = smoothstep(0.60, 1.04, dt)
				var keyU: float = smoothstep(0.46, 0.86, dt)
				posOffset = Vector3.UP * (-2.4 * riseU)
				pitchX = deg_to_rad(16.0) * keyU
		elif bridge == 2:
			u = smoothstep(0.48, 1.12, dt)
			vis = u < 0.995
			if u > 0.0:
				var roleFlip: float = -1.0 if startT >= 98.60 else 1.0
				var sgn2: float = (1.0 if (slabIndex % 2 == 0) else -1.0) * roleFlip
				posOffset = SIDE * (3.0 * sgn2 * u) + Vector3.UP * (-1.2 * u)
				pitchX = deg_to_rad(-12.0) * u
				yawY = deg_to_rad(26.0 * sgn2) * u
		else:
			if startT >= 170.05 and startT < 173.45:
				u = smoothstep(0.42, 1.18, dt)
				vis = dt < 2.20
				if u > 0.0:
					var sgnRew: float = 1.0 if (slabIndex % 2 == 0) else -1.0
					var glideU: float = smoothstep(0.0, 0.85, u)
					posOffset = Vector3.UP * (-3.1 * u) + SIDE * (1.35 * sgnRew * glideU)
					pitchX = deg_to_rad(-16.0) * u
					rollZ = deg_to_rad(28.0 * sgnRew) * glideU
			elif startT >= 173.45:
				u = smoothstep(0.45, 1.03, dt)
				vis = u < 0.995
				if u > 0.0:
					timeDep = u < 0.995
					var env: float = 4.0 * u * (1.0 - u)
					var shakeX: float = sin(time * 36.0 + float(slabIndex) * 2.1) * 0.14 * env
					var shakeRoll: float = cos(time * 42.0 + float(slabIndex) * 1.7) * deg_to_rad(5.5) * env
					posOffset = Vector3.UP * (-3.4 * u) + SIDE * shakeX
					pitchX = deg_to_rad(-22.0) * u
					rollZ = shakeRoll
			else:
				u = smoothstep(0.48, 1.12, dt)
				vis = u < 0.995
				if u > 0.0:
					var sgn3: float = 1.0 if (slabIndex % 2 == 0) else -1.0
					posOffset = Vector3.UP * (-4.2 * u) + SIDE * (0.85 * sgn3 * u)
					pitchX = deg_to_rad(-18.0) * u
					rollZ = deg_to_rad(34.0 * sgn3) * u
		if not timeDep and absf(u - lastU) < 0.00001 and vis == lastVis:
			continue
		liftLastU[li] = u
		liftLastVis[li] = 1 if vis else 0
		lift["lastU"] = u
		lift["lastVis"] = vis
		lift["offset"] = posOffset.y
		view.visible = vis
		if u <= 0.00001:
			view.transform = Transform3D(Basis.IDENTITY, pivot)
		else:
			view.transform = Transform3D(roadEulerBasis(pitchX, yawY, rollZ), pivot + posOffset)
		var y: float = float(lift["top"]) + posOffset.y
		for i: int in range(int(lift["first"]), int(lift["last"])):
			var face: PackedVector3Array = level.floorSurfaces[i]
			for j: int in range(3):
				face[j].y = y
			level.floorSurfaces[i] = face
	updateTomatoSlice(time)

func updateTomatoSlice(time: float) -> void:
	if tomatoSlice.is_empty():
		return
	var u: float = 1.0 - smoothstep(77.70, 78.30, time)
	var lastU: float = float(tomatoSlice["lastU"])
	if absf(u - lastU) < 0.00001:
		return
	tomatoSlice["lastU"] = u
	var view: MeshInstance3D = tomatoSlice["view"] as MeshInstance3D
	var posOffset: Vector3 = SIDE * (3.8 * u) + Vector3.UP * (0.25 * u)
	view.position = posOffset
	var y: float = float(tomatoSlice["top"]) + posOffset.y
	for i: int in range(int(tomatoSlice["first"]), int(tomatoSlice["last"])):
		var face: PackedVector3Array = level.floorSurfaces[i]
		for j: int in range(3):
			face[j].y = y
		level.floorSurfaces[i] = face

func updateFlipSlabs(time: float) -> void:
	if flipSlabs.is_empty():
		return
	var flipStage: int = -1
	if time < 6.4:
		flipStage = 0
	elif time > 11.6 and time < 53.7:
		flipStage = 1
	elif time > 56.4 and time < 90.4:
		flipStage = 2
	elif time > 93.0:
		flipStage = 3
	if flipStage >= 0 and flipStage == flipLastStage:
		return
	flipLastStage = flipStage
	for slab: Dictionary in flipSlabs:
		var flipStart: float = float(slab["flipStart"])
		var flipEnd: float = float(slab["flipEnd"])
		var p: float = smoothstep(flipStart, flipEnd, time)
		var lastP: float = float(slab["lastP"])
		if absf(p - lastP) < 0.00001:
			continue
		slab["lastP"] = p
		var view: MeshInstance3D = slab["view"] as MeshInstance3D
		var pivot: Vector3 = slab["pivot"] as Vector3
		if p >= 0.99999:
			view.transform = Transform3D(Basis.IDENTITY, pivot)
		else:
			var ang: float = (1.0 - p) * PI
			var dirSign: float = float(slab["dirSign"])
			var axis: String = str(slab["axis"])
			var hop: float = sin(p * PI) * float(slab["hop"])
			var pitchX: float = (ang * dirSign) if axis == "pitch" else 0.0
			var rollZ: float = (ang * dirSign) if axis == "roll" else 0.0
			view.transform = Transform3D(roadEulerBasis(pitchX, 0.0, rollZ), pivot + Vector3.UP * hop)

func updateC5Chunks(time: float) -> void:
	if c5Chunks.is_empty():
		return
	var sideC5: int = -1 if time < 188.0 else 0
	if sideC5 != 0 and sideC5 == c5SettledSide:
		return
	for chunk: Dictionary in c5Chunks:
		var startT: float = float(chunk["start"])
		var endT: float = float(chunk["end"])
		var idx: int = int(chunk["index"])
		var aheadU: float = smoothstep(0.50, 1.65, startT - time)
		var behindD: float = smoothstep(0.65, 2.05, time - endT)
		var vis: bool = (aheadU < 0.995) and (behindD < 0.995)
		var state: Vector2 = Vector2(aheadU, behindD)
		var lastState: Vector2 = chunk["lastState"] as Vector2
		var lastVis: bool = bool(chunk["lastVis"])
		if state.distance_squared_to(lastState) < 0.00000001 and vis == lastVis:
			continue
		chunk["lastState"] = state
		chunk["lastVis"] = vis
		var view: MeshInstance3D = chunk["view"] as MeshInstance3D
		var pivot: Vector3 = chunk["pivot"] as Vector3
		view.visible = vis
		if aheadU <= 0.00001 and behindD <= 0.00001:
			view.transform = Transform3D(Basis.IDENTITY, pivot)
		else:
			var sgn: float = 1.0 if (idx % 2 == 0) else -1.0
			var posOffset: Vector3 = Vector3.UP * (-2.6 * aheadU - 4.5 * behindD)
			var pitchX: float = deg_to_rad(-11.0) * aheadU + deg_to_rad(10.0) * behindD
			var rollZ: float = deg_to_rad(14.0 * sgn) * aheadU + deg_to_rad(-6.0 * sgn) * behindD
			view.transform = Transform3D(roadEulerBasis(pitchX, 0.0, rollZ), pivot + posOffset)
	c5SettledSide = sideC5

func buildDynamicRailMesh() -> ArrayMesh:
	var m: Relief = Relief.new()
	m.block(Vector3(0.50, 0.39, 0.0), Vector3(1.0, 0.78, 0.96), Color.WHITE)
	m.block(Vector3(0.52, 0.89, 0.0), Vector3(1.08, 0.22, 1.0), Color.WHITE)
	return m.finish()

func createDynamicRailMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WEMShared.getSharedLitVColShader()
	mat.set_shader_parameter(&"uMode", WEMShared.LIT_DYNAMIC_RAIL)
	return mat

func buildDynamicRails() -> void:
	var railMesh: ArrayMesh = buildDynamicRailMesh()
	var railMat: ShaderMaterial = createDynamicRailMaterial()
	var segCounts: Array[int] = [10, 16, 18]
	var railHeights: Array[float] = [0.52, 0.52, 0.40]
	for cIdx: int in range(DYNAMIC_RAIL_WINDOWS.size()):
		var win: Vector2 = DYNAMIC_RAIL_WINDOWS[cIdx]
		var segCount: int = segCounts[cIdx]
		var h: float = railHeights[cIdx]
		var entries: Array = dynamicRailEntries[cIdx]
		entries.clear()
		for side: int in [-1, 1]:
			for sIdx: int in range(segCount):
				var tA: float = lerpf(win.x, win.y, float(sIdx) / float(segCount))
				var tB: float = lerpf(win.x, win.y, float(sIdx + 1) / float(segCount))
				var pA: Vector3 = edgeAt(tA, side)
				var pB: Vector3 = edgeAt(tB, side)
				var segVec: Vector3 = pB - pA
				var segLen: float = segVec.length() + 0.025
				var dirZ: Vector3 = segVec.normalized()
				var dirOut: Vector3 = dirZ.cross(Vector3.UP).normalized() * float(side)
				var axisZ: Vector3 = -dirZ if side > 0 else dirZ
				entries.append({
					"tA": tA,
					"tB": tB,
					"tMid": (tA + tB) * 0.5,
					"side": side,
					"pos": (pA + pB) * 0.5,
					"dirOut": dirOut,
					"axisZ": axisZ,
					"len": segLen,
					"h": h,
				})
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = railMesh
		mm.instance_count = entries.size()
		for rIdx: int in range(entries.size()):
			mm.set_instance_custom_data(rIdx, Color(0.0, 0.0, 0.0, 0.0))
		var inst: MultiMeshInstance3D = MultiMeshInstance3D.new()
		inst.name = "DynamicRails_%d" % cIdx
		inst.multimesh = mm
		inst.material_override = railMat
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.visibility_range_end = 160.0
		add_child(inst)
		dynamicRailGroups.append(inst)

func updateDynamicRails(time: float, beat: float) -> void:
	if dynamicRailGroups.size() < 3:
		return
	var activeFlags: Array[bool] = [
		time <= 14.0,
		false,
		time >= 63.0 and time <= 82.0,
	]
	var sw: float = turnAt(0)
	for cIdx: int in range(3):
		var inst: MultiMeshInstance3D = dynamicRailGroups[cIdx]
		var isActive: bool = activeFlags[cIdx]
		inst.visible = isActive
		if not isActive:
			continue
		var mm: MultiMesh = inst.multimesh
		var entries: Array = dynamicRailEntries[cIdx]
		for idx: int in range(entries.size()):
			var entry: Dictionary = entries[idx] as Dictionary
			var tA: float = float(entry["tA"])
			var tMid: float = float(entry["tMid"])
			var side: int = int(entry["side"])
			var basePos: Vector3 = entry["pos"] as Vector3
			var dirOut: Vector3 = entry["dirOut"] as Vector3
			var axisZ: Vector3 = entry["axisZ"] as Vector3
			var segLen: float = float(entry["len"])
			var h: float = float(entry["h"])
			if cIdx == 0:
				var flip: float = smoothstep(tA - 1.45, tA - 0.90, time)
				var lastFlip: float = float(entry.get("lastFlip", -1.0))
				if absf(flip - lastFlip) > 0.0001:
					entry["lastFlip"] = flip
					var foldAngle: float = (1.0 - flip) * (PI * 0.5)
					var cAng: float = cos(foldAngle)
					var sAng: float = sin(foldAngle)
					var plateThick: Vector3 = dirOut * cAng - Vector3.UP * sAng
					var plateUp: Vector3 = Vector3.UP * cAng + dirOut * sAng
					var b0: Basis = Basis(plateThick * 0.18, plateUp * h, axisZ * segLen)
					mm.set_instance_transform(idx, Transform3D(b0, basePos))
				var charge: float = 0.35 + 0.65 * smoothstep(0.0, 0.45, time - sw - maxf(0.0, tA - 1.0) * 0.34) if sw >= 0.0 else 0.35
				var lockFlash: float = exp(-pow((time - (tA - 0.90)) / 0.14, 2.0)) * flip
				var c0: Color = Color(0.10, 0.96, 0.82).lerp(Color(0.88, 1.0, 0.72), lockFlash * 0.72) * (charge + lockFlash * 0.45 + beat * 0.10)
				mm.set_instance_color(idx, Color(c0.r, c0.g, c0.b, 1.0))
			elif cIdx == 1:
				var frac1: float = clampf((tMid - 41.70) / 2.82, 0.0, 1.0)
				var clampStart: float = 42.47 + frac1 * 0.22
				var clampEnd: float = 43.43 + frac1 * 0.22
				var clampProg: float = smoothstep(clampStart, clampEnd, time)
				var outPush: float = 2.2 * (1.0 - clampProg)
				var pos1: Vector3 = basePos + dirOut * outPush
				var b1: Basis = Basis(dirOut * 0.18, Vector3.UP * h, axisZ * segLen)
				mm.set_instance_transform(idx, Transform3D(b1, pos1))
				var clampSurge: float = exp(-pow((time - clampEnd) / 0.18, 2.0))
				var baseLim: Color = Color(0.12, 0.72, 0.96).lerp(Color(1.0, 0.10, 0.14), clampProg)
				var c1: Color = baseLim * (0.92 + clampSurge * 0.55 + beat * 0.12)
				mm.set_instance_color(idx, Color(c1.r, c1.g, c1.b, 1.0))
			else:
				var frac2: float = clampf((tMid - 70.10) / 3.30, 0.0, 1.0)
				var riseStart: float = 69.72 + frac2 * 0.55
				var riseEnd: float = riseStart + 0.24
				var rise: float = smoothstep(riseStart, riseEnd, time)
				if rise <= 0.01:
					mm.set_instance_transform(idx, Transform3D(Basis.from_scale(Vector3(0.0001, 0.0001, 0.0001)), basePos - Vector3.UP * 1.2))
				else:
					var yOff: float = -0.55 * (1.0 - rise)
					var b2: Basis = Basis(dirOut * 0.18, Vector3.UP * h, axisZ * segLen)
					mm.set_instance_transform(idx, Transform3D(b2, basePos + Vector3.UP * yOff))
				var trapCol: Color = Color(0.30, 0.90, 1.0) if side > 0 else Color(1.0, 0.44, 0.68)
				var riseFlash: float = exp(-pow((time - riseEnd) / 0.16, 2.0)) * rise
				var c2: Color = trapCol * (0.92 + riseFlash * 0.50 + beat * 0.12)
				mm.set_instance_color(idx, Color(c2.r, c2.g, c2.b, 1.0))

func cardFeederState(cardNum: int, cardBounds: Vector2, time: float) -> Dictionary:
	var feedSide: int = -1 if cardNum % 2 == 1 else 1
	var dt: float = cardBounds.x - time
	var slideOffset: float = 0.0
	var yawJitter: float = 0.0
	var cardVis: bool = true
	if cardNum == 1:
		cardVis = time >= 145.0
		if time < 147.15:
			var u1: float = clampf((time - 146.55) / 0.60, 0.0, 1.0)
			var ease1: float = lerpf(u1, smoothstep(0.0, 1.0, u1), 0.32)
			slideOffset = float(feedSide) * 4.8 * (1.0 - ease1)
	else:
		cardVis = dt <= 2.35
		if dt <= 0.46:
			slideOffset = 0.0
		elif dt >= 1.85:
			slideOffset = float(feedSide) * 4.8
		else:
			var u: float = clampf((1.85 - dt) / (1.85 - 0.46), 0.0, 1.0)
			if cardNum <= 4:
				var p1: float = lerpf(u, smoothstep(0.0, 1.0, u), 0.30)
				slideOffset = float(feedSide) * 4.8 * (1.0 - p1)
			elif cardNum <= 8:
				var p2: float = 0.0
				if u < 0.42:
					p2 = smoothstep(0.0, 0.42, u) * 0.56
				elif u < 0.72:
					var jU: float = (u - 0.42) / 0.30
					var jEnv: float = sin(jU * PI)
					p2 = 0.56 + 0.048 * sin(jU * TAU * 3.5) * jEnv
					yawJitter = float(feedSide) * 0.028 * cos(jU * TAU * 3.0) * jEnv
				else:
					var sU: float = clampf((u - 0.72) / 0.28, 0.0, 1.0)
					p2 = lerpf(0.56, 1.0, smoothstep(0.0, 1.0, sU))
				slideOffset = float(feedSide) * 4.8 * (1.0 - p2)
			else:
				if dt >= 1.16:
					slideOffset = float(feedSide) * 4.8
				elif dt > 0.72:
					var slamU: float = clampf((1.16 - dt) / 0.44, 0.0, 1.0)
					var slamRem: float = 1.0 - slamU
					slideOffset = float(feedSide) * 4.8 * (slamRem * slamRem * slamRem)
				else:
					slideOffset = 0.0
	return {"visible": cardVis, "slideOffset": slideOffset, "yawJitter": yawJitter}

func updateCardViews(time: float) -> void:
	if cardViews.is_empty():
		return
	var sideCard: int = -1 if time < 143.5 else (1 if time > 162.5 else 0)
	if sideCard != 0 and sideCard == cardSettledSide:
		return
	for entry: Dictionary in cardViews:
		var cardNum: int = int(entry["number"])
		var cardBounds: Vector2 = entry["bounds"] as Vector2
		var state: Dictionary = cardFeederState(cardNum, cardBounds, time)
		var cardVis: bool = bool(state["visible"])
		var slideOffset: float = float(state["slideOffset"])
		var yawJitter: float = float(state["yawJitter"])
		var lastKey: Vector2 = entry["lastKey"] as Vector2
		var lastVis: bool = bool(entry["lastVis"])
		var curKey: Vector2 = Vector2(slideOffset, yawJitter)
		if curKey.distance_squared_to(lastKey) < 0.00000001 and cardVis == lastVis:
			continue
		entry["lastKey"] = curKey
		entry["lastVis"] = cardVis
		var view: MeshInstance3D = entry["view"] as MeshInstance3D
		var basePos: Vector3 = entry["basePos"] as Vector3
		view.visible = cardVis
		view.position = basePos + SIDE * slideOffset
		view.basis = Basis(Vector3.UP, yawJitter) if absf(yawJitter) > 0.0001 else Basis.IDENTITY
	cardSettledSide = sideCard

func syncDecks(time: float, includeAux: bool = true) -> void:
	motionTime = time
	moveBridges(time)
	updateFlipSlabs(time)
	updateC5Chunks(time)
	updateCardViews(time)
	if includeAux:
		updateFadedPillars(time, 0.0)
		if is_instance_valid(aloneStage):
			aloneStage.updateWorld(time, 0.0)
		updateDynamicRails(time, 0.0)
	dropPlatforms(time)
	depressKey(time)

func updateWorld(time: float, beat: float) -> void:
	syncDecks(time, false)
	updateFadedPillars(time, beat)
	if is_instance_valid(aloneStage):
		aloneStage.updateWorld(time, beat)
	updateDynamicRails(time, beat)
	if is_instance_valid(pointsDimensionStage):
		pointsDimensionStage.updateWorld(time, beat)
	if is_instance_valid(compassCorridor):
		compassCorridor.updateWorld(time, beat)
	if is_instance_valid(eraseStage):
		eraseStage.updateWorld(time, beat)
	if is_instance_valid(executionEchoStage):
		executionEchoStage.updateWorld(time, beat)
	moveBarriers(time)
	updateCorridorCues(time, beat)
	updateResonanceChimes(time, beat)
	surface.set_shader_parameter("switchAt",turnAt(0))
	surface.set_shader_parameter("songTime", time)
	surface.set_shader_parameter("beat", beat)
	for stage: Node3D in stages:
		stage.updateWorld(time)

func lateral(t: float) -> float:
	return (level.routePosition(clampf(t, 0.0, endTime)) - origin).dot(SIDE)

func rangeAt(a: float, b: float) -> Vector2:
	var lo: float = minf(lateral(a), lateral(b))
	var hi: float = maxf(lateral(a), lateral(b))
	var i: int = level.turns.bsearch(a)
	while i < level.turns.size() and level.turns[i] < b:
		var x: float = (level.points[i + 1] - origin).dot(SIDE)
		lo = minf(lo, x)
		hi = maxf(hi, x)
		i += 1
	return Vector2(lo, hi)

func straight(a: float, b: float, fade: float) -> void:
	var limits: Vector2 = rangeAt(a, b)
	profiles.append(Vector4(a, b, (limits.x + limits.y) * 0.5, fade))

func centerAt(t: float) -> float:
	var x: float = 0.0
	for j: int in range(-6, 7):
		x += lateral(t + j * 0.122)
	x /= 13.0
	for section: Vector4 in profiles:
		if t < section.x - section.w or t > section.y + section.w:
			continue
		var weight: float = smoothstep(section.x - section.w, section.x, t) * (1.0 - smoothstep(section.y, section.y + section.w, t))
		x = lerpf(x, section.z, weight)
	if t > 33.52 and t < 37.28:
		var u: float = (t - 35.4) / 1.88
		x += 2.08 * (1.0 - u * u)
	if t > 37.28 and t < 38.78:
		x += 0.55 * sin((t - 37.28) * TAU / 1.5)
	if t > 38.78 and t < 44.52:
		var env: float = smoothstep(38.78, 39.20, t) * (1.0 - smoothstep(44.10, 44.52, t))
		x += 0.50 * sin((t - 40.110) * TAU / 2.62) * env
	if t > 99.40 and t < 101.38:
		x += 1.2 * sin((t - 99.4) * TAU / 1.98)
	if t > 206.77:
		x = lerpf(x, lateral(t), smoothstep(206.77, 207.23, t))
	return x

func exportPlanSurfaceData() -> Dictionary:
	return {
		"turns_hash": WEMRuntimeCache.computeTurnsHash(level.turns, endTime),
		"profiles": profiles,
		"centers": centers,
		"spans": spans,
		"boundaries": boundaries,
		"slots": slots,
		"cardCount": cardCount,
		"cardRanges": cardRanges,
		"cardHollowZones": cardHollowZones,
		"joinAxis": joinAxis,
		"liftBreaks": liftBreaks,
		"c5EndTime": c5EndTime,
		"extraSplits": extraSplits,
		"isolationSlideBays": isolationSlideBays,
		"hasHeartCut": hasHeartCut,
		"eraseCellDt": eraseCellDt,
		"eraseRowCount": eraseRowCount,
		"eraseRowStarts": eraseRowStarts,
		"eraseRowEnds": eraseRowEnds,
		"eraseRowLeft": eraseRowLeft,
		"eraseRowRight": eraseRowRight,
		"heartIslandStart": heartIslandStart,
		"heartIslandEnd": heartIslandEnd,
	}

func planSurface() -> void:
	var cachedPlan: Dictionary = WEMRuntimeCache.getPlanSurface(WEMRuntimeCache.computeTurnsHash(level.turns, endTime))
	if not cachedPlan.is_empty():
		profiles.assign(cachedPlan["profiles"])
		centers = (cachedPlan["centers"] as PackedFloat64Array).duplicate()
		spans = (cachedPlan["spans"] as PackedFloat64Array).duplicate()
		boundaries = (cachedPlan["boundaries"] as PackedFloat64Array).duplicate()
		slots.assign((cachedPlan["slots"] as Array).duplicate(true))
		cardCount = int(cachedPlan["cardCount"])
		cardRanges.assign(cachedPlan["cardRanges"])
		cardHollowZones.assign((cachedPlan["cardHollowZones"] as Array).duplicate(true))
		joinAxis = float(cachedPlan["joinAxis"])
		liftBreaks = (cachedPlan["liftBreaks"] as PackedFloat64Array).duplicate()
		c5EndTime = float(cachedPlan["c5EndTime"])
		extraSplits = (cachedPlan["extraSplits"] as PackedFloat64Array).duplicate()
		isolationSlideBays.assign(cachedPlan["isolationSlideBays"])
		hasHeartCut = bool(cachedPlan["hasHeartCut"])
		eraseCellDt = float(cachedPlan["eraseCellDt"])
		eraseRowCount = int(cachedPlan["eraseRowCount"])
		eraseRowStarts = (cachedPlan["eraseRowStarts"] as PackedFloat64Array).duplicate()
		eraseRowEnds = (cachedPlan["eraseRowEnds"] as PackedFloat64Array).duplicate()
		eraseRowLeft = (cachedPlan["eraseRowLeft"] as PackedFloat64Array).duplicate()
		eraseRowRight = (cachedPlan["eraseRowRight"] as PackedFloat64Array).duplicate()
		heartIslandStart = float(cachedPlan["heartIslandStart"])
		heartIslandEnd = float(cachedPlan["heartIslandEnd"])
		return
	straight(0.0, 3.92, 0.3)
	straight(4.0, 7.47, 0.36)
	straight(7.62, 10.9, 0.4)
	straight(11.32, 13.95, 0.42)
	straight(29.8, 33.28, 0.6)
	straight(33.52, 37.28, 0.4)
	straight(47.04, 48.32, 0.48)
	straight(53.68, 55.18, 0.44)
	straight(60.66, 63.0, 0.6)
	straight(65.2, 66.67, 0.5)
	straight(68.52, 69.99, 0.4)
	straight(93.6, 95.75, 0.55)
	straight(110.98, 116.62, 0.54)
	straight(119.12, 121.8, 0.4)
	straight(123.5, 125.64, 0.57)
	straight(CARD_START, 158.78, 0.28)
	straight(158.96, 161.84, 0.24)
	straight(169.97, 173.04, 0.45)
	straight(177.63, 181.94, 0.55)
	straight(182.25, 185.23, 0.48)
	straight(185.65, 191.4, 0.56)
	straight(192.67, endTime, 0.64)
	var dcExtent: Vector2 = rangeAt(47.04, 48.32)
	var dc: float = (dcExtent.x + dcExtent.y) * 0.5
	var k: int = 0
	var count: int = ceili(endTime / STEP) + 1
	for i: int in range(count):
		centers.append(centerAt(i * STEP))
	var rawCenters: PackedFloat64Array = centers.duplicate()
	for i: int in range(count):
		var t: float = i * STEP
		while k + 1 < WIDTHS.size() and t >= WIDTHS[k + 1].x:
			k += 1
		var cue: Vector3 = WIDTHS[k]
		var width: float = cue.y if k == 0 else lerpf(WIDTHS[k - 1].y, cue.y, smoothstep(cue.x, cue.x + cue.z, t))
		var center: float = 0.0
		for j: int in range(-5, 6):
			center += rawCenters[clampi(i+j, 0, count-1)] * float(6-absi(j)) / 36.0
		if t >= 158.68 and t < 159.20:
			center = lerpf(rawCenters[roundi(158.64/STEP)], rawCenters[roundi(159.16/STEP)], smoothstep(158.72,158.96,t))
		elif t >= 159.2 and t <= 161.8:
			center = rawCenters[i]
		elif t >= 47.04 and t <= 48.32:
			center = dc
		if t >= 44.22 and t < 47.077:
			var amp: float = 2.65 * cos((t - 44.995) * TAU / 2.62) * (1.0 - smoothstep(46.44, 47.04, t))
			center = lerpf(center, dc + amp, smoothstep(44.22, 44.60, t))
		centers[i] = center
		var limits: Vector2 = rangeAt(t - 0.105, t + 0.105)
		var margin: float = 1.78 if (t >= 37.22 and t < 47.04) else (1.18 if ((t >= 69.93 and t <= 73.40) or (t >= 88.70 and t <= 93.10) or (t >= 141.0 and t <= 143.5)) else 1.48)
		spans.append(maxf(width, maxf(center - limits.x, limits.y - center) + margin))
	# Ease local widenings around long diagonal steps and off-axis landings.
	var dcWidth: float = (dcExtent.y-dcExtent.x)*0.5 + 1.22
	var countWidth: float = 4.12
	for i: int in range(count):
		var t: float = i * STEP
		if t >= 158.96 and t <= 161.80:
			countWidth = maxf(countWidth, spans[i])
	var raw: PackedFloat64Array = spans.duplicate()
	for i: int in range(count):
		var t: float = i * STEP
		var decay: float = 0.04 if (t >= 37.22 and t < 47.04) else 0.025
		for j: int in range(maxi(0, i - 10), mini(count, i + 11)):
			var dist: float = float(i - j)
			spans[i] = maxf(spans[i], raw[j] - dist * dist * decay)
		boundaries.append(minf(endTime, i * STEP))
	raw = spans.duplicate()
	for i: int in range(count):
		var t: float = i * STEP
		if t >= 47.04 and t <= 48.32:
			spans[i] = dcWidth
			continue
		if t >= 158.96 and t <= 161.80:
			spans[i] = countWidth
			continue
		var sum: float = 0.0
		for j: int in range(-4,5):
			sum += raw[clampi(i+j,0,count-1)] * (5-absi(j))
		spans[i] = sum / 25.0
		if t > 158.68 and t < 158.96:
			spans[i] = lerpf(6.2,countWidth,smoothstep(158.70,158.96,t))
		elif t > 46.72 and t < 47.04:
			spans[i] = lerpf(spans[i],dcWidth,smoothstep(46.72,47.04,t))
		elif t > 48.32 and t < 48.62:
			spans[i] = lerpf(dcWidth,spans[i],smoothstep(48.32,48.62,t))
	# Shape the 33.48..37.22s drafting deck to the exact twin circular arcs drawn by CompassArcCorridor.
	var compassScript: Script = load("res://Levels/WorldExecuteMe/CompassArcCorridor.gd") as Script
	var compassStart: float = float(compassScript.get("START_TIME"))
	var compassEnd: float = float(compassScript.get("END_TIME"))
	var compassLatShift: float = float(compassScript.call("lateralShiftForRoad", self))
	for i: int in range(count):
		var t: float = i * STEP
		if t >= 33.04 and t <= 37.62:
			var arcW: float = smoothstep(33.04, compassStart, t) * (1.0 - smoothstep(compassEnd, 37.62, t))
			var arcL: float = float(compassScript.call("arcLatAt", t, -1, speed, compassLatShift))
			var arcR: float = float(compassScript.call("arcLatAt", t, 1, speed, compassLatShift))
			var oldL: float = centers[i] - spans[i]
			var oldR: float = centers[i] + spans[i]
			var newL: float = lerpf(oldL, arcL, arcW)
			var newR: float = lerpf(oldR, arcR, arcW)
			if t > compassEnd:
				var limExit: Vector2 = rangeAt(t - 0.105, t + 0.105)
				var exitMargin: float = lerpf(1.03, 1.78, smoothstep(compassEnd, 37.55, t))
				newL = minf(newL, limExit.x - exitMargin)
				newR = maxf(newR, limExit.y + exitMargin)
			centers[i] = (newL + newR) * 0.5
			spans[i] = (newR - newL) * 0.5
	# Smooth the 37.22s inflection from circular arc into sine wave while keeping route clearance intact.
	var jMid: int = roundi(compassEnd / STEP)
	var smL: PackedFloat64Array = PackedFloat64Array()
	var smR: PackedFloat64Array = PackedFloat64Array()
	smL.resize(count)
	smR.resize(count)
	for i: int in range(maxi(0, jMid - 6), mini(count, jMid + 10)):
		smL[i] = centers[i] - spans[i]
		smR[i] = centers[i] + spans[i]
	for i: int in range(maxi(2, jMid - 2), mini(count - 2, jMid + 7)):
		var t: float = i * STEP
		if t <= compassEnd:
			continue
		var avgL: float = (smL[i - 2] + 2.0 * smL[i - 1] + 3.0 * smL[i] + 2.0 * smL[i + 1] + smL[i + 2]) / 9.0
		var avgR: float = (smR[i - 2] + 2.0 * smR[i - 1] + 3.0 * smR[i] + 2.0 * smR[i + 1] + smR[i + 2]) / 9.0
		var limS: Vector2 = rangeAt(t - 0.105, t + 0.105)
		var smMargin: float = lerpf(1.03, 1.78, smoothstep(compassEnd, 37.55, t))
		avgL = minf(avgL, limS.x - smMargin)
		avgR = maxf(avgR, limS.y + smMargin)
		centers[i] = (avgL + avgR) * 0.5
		spans[i] = (avgR - avgL) * 0.5
	# Trim the protruding right-hand landing bulge right after E02 gapEnd (38.65..39.32s)
	# so both landing rails align cleanly with the straight up-left flight direction into the widened sine corridor.
	var jLandJoin: int = clampi(roundi(39.16 / STEP), 0, count - 1)
	var rLandJoin: float = centers[jLandJoin] + spans[jLandJoin]
	for i: int in range(count):
		var t: float = i * STEP
		if t >= 38.60 and t <= 39.36:
			var oldL: float = centers[i] - spans[i]
			var oldR: float = centers[i] + spans[i]
			var latT: float = lateral(minf(t, 39.015))
			var blendOutR: float = smoothstep(38.78, 39.24, t)
			var blendOutL: float = smoothstep(38.88, 39.22, t)
			var newL: float = lerpf(latT - 2.30, oldL, blendOutL)
			var clampedR: float = maxf(latT + 2.30, rLandJoin - 0.12)
			var newR: float = lerpf(clampedR, oldR, blendOutR)
			if t >= 38.94:
				var limPost: Vector2 = rangeAt(maxf(38.65, t - 0.08), t + 0.08)
				newL = minf(newL, limPost.x - 1.78)
				newR = maxf(newR, limPost.y + 1.78)
			centers[i] = (newL + newR) * 0.5
			spans[i] = (newR - newL) * 0.5
	var e02SmR: PackedFloat64Array = PackedFloat64Array()
	e02SmR.resize(count)
	for i: int in range(clampi(floori(38.64 / STEP), 0, count - 1), clampi(ceili(39.38 / STEP) + 1, 0, count)):
		e02SmR[i] = centers[i] + spans[i]
	for i: int in range(clampi(floori(38.72 / STEP), 2, count - 3), clampi(ceili(39.28 / STEP) + 1, 2, count - 2)):
		var curL: float = centers[i] - spans[i]
		var smRVal: float = (e02SmR[i - 2] + 2.0 * e02SmR[i - 1] + 3.0 * e02SmR[i] + 2.0 * e02SmR[i + 1] + e02SmR[i + 2]) / 9.0
		centers[i] = (curL + smRVal) * 0.5
		spans[i] = (smRVal - curL) * 0.5
	# Shape the 91.60..93.38s "from F to M" flip slabs into a crisp path-hugging corridor so slab edges strictly motivate every turn (zero pillars on flip slabs).
	for i: int in range(count):
		var t: float = i * STEP
		if t >= 91.54 and t <= 93.26:
			var fmW: float = smoothstep(91.54, 91.60, t) * (1.0 - smoothstep(93.06, 93.26, t))
			var limFm: Vector2 = rangeAt(t - 0.04, t + 0.04)
			var oldL: float = centers[i] - spans[i]
			var oldR: float = centers[i] + spans[i]
			var newL: float = lerpf(oldL, limFm.x - 1.32, fmW)
			var newR: float = lerpf(oldR, limFm.y + 1.32, fmW)
			centers[i] = (newL + newR) * 0.5
			spans[i] = (newR - newL) * 0.5
	applyAirborneTakeoffTapers()
	boundaries.append(compassStart)
	boundaries.append(compassEnd)
	for ev: Dictionary in level.airborneEvents:
		boundaries.append(ev["gapStart"])
		boundaries.append(ev["gapEnd"])
	planCuts()
	var joinRange: Vector2 = rangeAt(JOIN_START,JOIN_END)
	joinAxis = (joinRange.x+joinRange.y)*0.5
	for span: Vector2 in BRIDGES:
		liftBreaks.append(span.x)
		for i: int in range(level.turns.bsearch(span.x),level.turns.bsearch(span.y)):
			var turn: float = level.turns[i]
			if turn<JOIN_START or turn>JOIN_END:
				liftBreaks.append(turn)
		liftBreaks.append(span.y)
	liftBreaks.append(JOIN_START)
	liftBreaks.append(JOIN_END)
	for t: float in liftBreaks:
		boundaries.append(t)
	for i: int in range(level.turns.bsearch(CARD_START), level.turns.bsearch(CARD_END)):
		boundaries.append(level.turns[i])
	c5EndTime = 205.164
	extraSplits.clear()
	boundaries.append(CARD_END)
	extraSplits.append(CARD_END)
	boundaries.append(ALONE_ZONE_START)
	boundaries.append(ALONE_ZONE_END)
	for fT: float in FLIP_DATA_SPLITS:
		boundaries.append(fT)
		extraSplits.append(fT)
	for fT: float in FLIP_ADBC_SPLITS:
		boundaries.append(fT)
		extraSplits.append(fT)
	for fT: float in FLIP_FM_SPLITS:
		boundaries.append(fT)
		extraSplits.append(fT)
	for i: int in range(level.turns.bsearch(FLIP_FM_SPLITS[0]), level.turns.bsearch(93.20)):
		boundaries.append(level.turns[i])
	boundaries.append(192.68)
	extraSplits.append(192.68)
	for i: int in range(level.turns.bsearch(192.68), level.turns.size()):
		var turnT: float = level.turns[i]
		boundaries.append(turnT)
		if turnT > 192.68 + 0.001 and turnT < 205.20:
			extraSplits.append(turnT)
			c5EndTime = turnT
	for railWin: Vector2 in DYNAMIC_RAIL_WINDOWS:
		boundaries.append(railWin.x)
		boundaries.append(railWin.y)
	boundaries.append(37.22)
	boundaries.append(38.12)
	boundaries.append(38.65)
	isolationSlideBays.clear()
	var isoFlip: float = 1.0 if lateral(111.439) > lateral(111.409) else -1.0
	for bay: Vector3 in ISOLATION_SLIDE_BAYS:
		isolationSlideBays.append(Vector3(bay.x, bay.y, bay.z * isoFlip))
		boundaries.append(bay.x)
		boundaries.append(bay.y)
	boundaries.append(PILLAR_ZONE_START)
	boundaries.append(PILLAR_ZONE_END)
	extraSplits.sort()
	boundaries.append(56.95)
	boundaries.append(OBS_RUNWAY_START)
	boundaries.append(147.66)
	boundaries.append(CARD_START)
	var heartRange: Vector2 = rangeAt(124.51,125.09)
	hasHeartCut = heartRange.y - valueAt(centers,124.80) < 3.0
	if hasHeartCut:
		for n: int in range(33):
			boundaries.append(124.66 + 0.28 * n / 32.0)
		boundaries.append(124.66 + 0.28 * 0.72)
	planEraseZone()
	for hz: Dictionary in cardHollowZones:
		var hzA: float = float(hz["start"])
		var hzB: float = float(hz["end"])
		var k0: int = ceili((hzA + 0.0005) / CARD_TORN_STEP)
		var k1: int = floori((hzB - 0.0005) / CARD_TORN_STEP)
		for tkIdx: int in range(k0, k1 + 1):
			boundaries.append(float(tkIdx) * CARD_TORN_STEP)
	boundaries.sort()

func shouldCompressTakeoffEvent(ev: Dictionary) -> bool:
	var evKind: String = str(ev.get("kind", ""))
	if evKind == "island_hop" or evKind == "pillar_hop" or evKind == "alone_hop":
		return false
	if evKind == "drop" or evKind in ["jump", "micro_hop", "ascent", "soaring_leap"]:
		return true
	return float(ev.get("launchVelocity", 0.0)) > 0.001

func applyAirborneTakeoffTapers() -> void:
	var count: int = centers.size()
	if count < 2 or level == null or level.airborneEvents.is_empty():
		return
	var leftArr: PackedFloat64Array = PackedFloat64Array()
	var rightArr: PackedFloat64Array = PackedFloat64Array()
	leftArr.resize(count)
	rightArr.resize(count)
	for i: int in range(count):
		leftArr[i] = centers[i] - spans[i]
		rightArr[i] = centers[i] + spans[i]

	var turns: PackedFloat64Array = level.turns
	var events: Array = level.airborneEvents
	for evIdx: int in range(events.size()):
		var ev: Dictionary = events[evIdx] as Dictionary
		if not shouldCompressTakeoffEvent(ev):
			continue
		var evStart: float = float(ev["start"])
		var gapStart: float = float(ev["gapStart"])
		if gapStart <= 0.5 or gapStart >= endTime - 0.5:
			continue
		var prevGapEnd: float = float((events[evIdx - 1] as Dictionary)["gapEnd"]) if evIdx > 0 else 0.0
		var prevIdx: int = turns.bsearch(gapStart, false) - 1
		var prevTurnT: float = turns[prevIdx] if prevIdx >= 0 else 0.0
		var dtGap: float = maxf(0.05, gapStart - prevTurnT)
		var segIdx: int = clampi(turns.bsearch(evStart, false), 0, level.segmentVelocities.size() - 1)
		var segVel: Vector3 = level.segmentVelocities[segIdx]
		var fwdSideSign: float = -1.0 if absf(segVel.x) > absf(segVel.z) else 1.0

		var tStart: float = maxf(prevGapEnd + 0.04, gapStart - 0.78)
		for anc: Vector2 in TAKEOFF_PROTECTED_ANCHORS:
			if anc.x >= tStart - 0.05 and anc.x < gapStart - 0.14:
				tStart = maxf(tStart, minf(anc.x + anc.y, gapStart - 0.22))
		# Compress very short isolated takeoff islands (e.g. E11: 0.51s) cleanly from landing to cliff lip.
		if gapStart - prevGapEnd < 0.62:
			tStart = prevGapEnd
		var tHold: float = maxf(tStart + 0.12, gapStart - minf(0.14, dtGap * 0.48))

		var latGap: float = lateral(gapStart)
		var i0: int = clampi(floori(tStart / STEP), 0, count - 1)
		var i1: int = clampi(ceili((gapStart + STEP * 1.5) / STEP), 0, count - 1)
		for i: int in range(i0, i1 + 1):
			var t: float = float(i) * STEP
			if t < tStart or t > gapStart + STEP * 1.5:
				continue
			var w: float = smoothstep(tStart, tHold, minf(t, gapStart))
			var latT: float = lateral(t) if t <= gapStart else (latGap + fwdSideSign * speed * (t - gapStart))
			var goalL: float = lerpf(leftArr[i], latT - TAKEOFF_LIP_HALF_SPAN, w) if (latT - TAKEOFF_LIP_HALF_SPAN > leftArr[i]) else minf(leftArr[i], latT - TAKEOFF_LIP_HALF_SPAN)
			var goalR: float = lerpf(rightArr[i], latT + TAKEOFF_LIP_HALF_SPAN, w) if (latT + TAKEOFF_LIP_HALF_SPAN < rightArr[i]) else maxf(rightArr[i], latT + TAKEOFF_LIP_HALF_SPAN)
			leftArr[i] = goalL
			rightArr[i] = goalR

	for i: int in range(count):
		centers[i] = (leftArr[i] + rightArr[i]) * 0.5
		spans[i] = (rightArr[i] - leftArr[i]) * 0.5

func valueAt(data: PackedFloat64Array, time: float) -> float:
	var index: float = clampf(time, 0.0, endTime) / STEP
	var n: int = mini(floori(index), data.size() - 2)
	return lerpf(data[n], data[n + 1], index - n)

func sampleAt(t: float) -> Vector3:
	return origin + ALONG * (speed * t) + SIDE * valueAt(centers, t) + Vector3.UP * (level.plateauHeightAt(t) - 0.5)

func joinAt(t: float) -> Vector3:
	return sampleAt(t)+SIDE*(joinAxis-valueAt(centers,t))

func edgeAt(t: float, side: int) -> Vector3:
	return sampleAt(t) + SIDE * (valueAt(spans, t) * side)

func postAt(t: float, side: int, inset: float, radius: float, height: float) -> Vector3:
	var delta: float = (radius + 1.32) / speed
	var extent: Vector2 = rangeAt(t - delta, t + delta)
	var outside: float = (extent.y if side > 0 else -extent.x) + radius + 1.42
	var center: float = valueAt(centers, t)
	var dist: float = maxf(valueAt(spans, t) - inset, outside - side * center)
	var pos: Vector3 = sampleAt(t) + SIDE * (dist * side)
	return postShape(pos, radius, height)

func contactAt(t: float, side: int, radius: float, height: float) -> Vector3:
	var reach: float = radius + 1.35
	var x: float = -INF
	for i: int in range(-16,17):
		var s: float = float(i) * reach / 16.0
		x = maxf(x, side*lateral(t+s/speed)+sqrt(maxf(reach*reach-s*s,0.0)))
	var at: Vector3 = sampleAt(t)
	return postShape(at+SIDE*(x*side-valueAt(centers,t)), radius, height)

func postShape(pos: Vector3, radius: float, height: float) -> Vector3:
	var cylinder: CylinderShape3D = CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = height
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = cylinder
	collider.position = pos + Vector3.UP * (height * 0.5)
	body.add_child(collider)
	postCount += 1
	return pos

func cut(a: float, b: float, side: int, inner: float, outer: float) -> void:
	var ex: Vector2 = rangeAt(a - 0.15, b + 0.15)
	var far: float = ex.y if side > 0 else -ex.x
	for i: int in range(floori(a / STEP), ceili(b / STEP) + 1):
		inner = maxf(inner, far - centers[i] * side + 1.42)
		var spAtI: float = eraseSheetHalfSpanAt(float(i) * STEP) if (a >= ERASE_ZONE_START and b <= ERASE_ZONE_END) else spans[i]
		outer = minf(outer, spAtI - 0.20)
	if outer - inner < 0.26:
		return
	slots.append({"start": a, "end": b, "side": side, "inner": inner, "outer": outer})
	boundaries.append(a)
	boundaries.append(b)

func planCuts() -> void:
	var starts: Array[float] = [CARD_START]
	var ends: Array[float] = []
	for ev: Dictionary in level.airborneEvents:
		if ev["kind"] == "island_hop" and float(ev["start"]) < CARD_END:
			starts.append(ev["gapEnd"])
			ends.append(ev["gapStart"])
	ends.append(158.78)
	cardCount = starts.size()
	for index: int in range(cardCount):
		var a: float = starts[index]
		var b: float = ends[index]
		cardRanges.append(Vector2(a,b))
		var startSlot: int = slots.size()
		var span: float = b-a
		var num: int = index + 1
		var midIdx: int = level.turns.bsearch(a + span * 0.50)
		var tSplit: float = clampf(float(level.turns[midIdx]) if midIdx < level.turns.size() else a + span * 0.50, a + span * 0.32, a + span * 0.68)
		# Progressive 3-act road-adjacent hollowing:
		# Part 1 (Cards 1-4): clean, intact punch cards with small regular outer punch slots.
		# Part 2 (Cards 5-8): escalating road-adjacent hollowing + falling route obstacles (half-L -> half-R -> full-L -> full-L + half-R).
		# Part 3 (Cards 9-12): full 2-sided road-adjacent shatter + all route obstacles drop -> raised zigzag path.
		match num:
			1, 2, 3, 4:
				for side: int in [-1, 1]:
					cut(a + span * 0.16, a + span * 0.42, side, 4.35, 5.45)
					cut(a + span * 0.58, a + span * 0.84, side, 4.35, 5.45)
			5:
				cardHollowZones.append({"card": 5, "start": a, "end": tSplit, "side": -1})
				cut(a + 0.04, tSplit - 0.03, -1, 3.95, 5.95)
				cut(a + span * 0.54, a + span * 0.88, 1, 4.25, 5.55)
			6:
				cardHollowZones.append({"card": 6, "start": tSplit, "end": b, "side": 1})
				cut(tSplit + 0.03, b - 0.04, 1, 3.95, 5.95)
				cut(a + span * 0.14, a + span * 0.48, -1, 4.15, 5.55)
			7:
				cardHollowZones.append({"card": 7, "start": a, "end": b, "side": -1})
				cut(a + span * 0.08, a + span * 0.88, -1, 3.95, 5.95)
				cut(a + span * 0.22, a + span * 0.78, 1, 4.15, 5.65)
			8:
				cardHollowZones.append({"card": 8, "start": a, "end": b, "side": -1})
				cardHollowZones.append({"card": 8, "start": tSplit, "end": b, "side": 1})
				cut(a + span * 0.08, a + span * 0.88, -1, 3.95, 5.95)
				cut(tSplit + 0.03, b - 0.04, 1, 3.95, 5.95)
			9, 10, 11:
				cardHollowZones.append({"card": num, "start": a, "end": b, "side": -1})
				cardHollowZones.append({"card": num, "start": a, "end": b, "side": 1})
				cut(a + span * 0.08, a + span * 0.88, -1, 3.95, 5.95)
				cut(a + span * 0.08, a + span * 0.88, 1, 3.95, 5.95)
			_:
				cardHollowZones.append({"card": 12, "start": a, "end": CARD_END, "side": -1})
				cardHollowZones.append({"card": 12, "start": a, "end": CARD_END, "side": 1})
				cut(a + span * 0.06, a + span * 0.70, -1, 3.95, 5.95)
				cut(a + span * 0.06, a + span * 0.70, 1, 3.95, 5.95)
		for k: int in range(startSlot,slots.size()):
			slots[k]["card"] = num
			var sSide: int = int(slots[k]["side"])
			var sMid: float = (float(slots[k]["start"]) + float(slots[k]["end"])) * 0.5
			var inHollow: bool = isSideHollowAt(sMid, sSide)
			if inHollow:
				var exCard: Vector2 = rangeAt(float(slots[k]["start"]) - 0.05, float(slots[k]["end"]) + 0.05)
				var farCard: float = exCard.y if sSide > 0 else -exCard.x
				var minInner: float = float(slots[k]["inner"])
				for cIdx: int in range(floori(float(slots[k]["start"]) / STEP), ceili(float(slots[k]["end"]) / STEP) + 1):
					minInner = maxf(minInner, farCard - centers[cIdx] * sSide + 1.85)
				slots[k]["inner"] = minf(minInner, 5.35)
				slots[k]["outer"] = 6.2
				slots[k]["openEdge"] = true
			if num >= 10:
				slots[k]["preTorn"] = true
	for hz: Dictionary in cardHollowZones:
		boundaries.append(float(hz["start"]))
		boundaries.append(float(hz["end"]))
	var postE05Parity: int = 1 if lateral(111.439) > lateral(111.409) else -1
	for n: int in range(6):
		var t: float = 129.35 + n * 0.72
		cut(t, t + 0.41, (1 if n % 2 == 0 else -1) * postE05Parity, 1.0, 6.50)
	for n: int in range(5):
		var t: float = 119.56 + 0.61 * n
		cut(t, t + 0.24, (-1 if n % 2 == 0 else 1) * postE05Parity, 2.0, 5.85)
	slots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["start"] < b["start"])

func startChunk(t: float) -> void:
	chunkStart = t
	if absf(t - 56.95) < 0.0001:
		dropFaceStart = level.floorSurfaces.size()
	if absf(t - 69.04) < 0.0001:
		slitFaceStart = level.floorSurfaces.size()
	_mVerts.clear()
	_mNorms.clear()
	_mUv.clear()
	_mUv2.clear()
	_mCols.clear()

func flushChunk() -> void:
	if floorFaces.is_empty():
		return
	var rawMesh: ArrayMesh = ArrayMesh.new()
	if not _mVerts.is_empty():
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _mVerts
		arrays[Mesh.ARRAY_NORMAL] = _mNorms
		arrays[Mesh.ARRAY_TEX_UV] = _mUv
		arrays[Mesh.ARRAY_TEX_UV2] = _mUv2
		arrays[Mesh.ARRAY_COLOR] = _mCols
		rawMesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var view: MeshInstance3D = MeshInstance3D.new()
	view.name = "Field_%05d" % roundi(chunkStart * 100.0)
	view.material_override = surface
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.visibility_range_end = 182.0
	var mid: float = (chunkStart + chunkEnd) * 0.5
	var bridge: int = bridgeAt(mid)
	var cardNum: int = cardIndexAt(mid)
	var isTomatoUpper: bool = absf(chunkStart - 78.80) < 0.0001
	var flipKind: String = flipSlabKindAt(mid)
	var isC5Chunk: bool = chunkStart >= 192.67 and chunkEnd <= c5EndTime + 0.001
	var pivotPos: Vector3 = Vector3.ZERO
	var usePivot: bool = false
	if bridge >= 0:
		var profStart: Vector2 = bridgeProfile(chunkStart, bridge)
		var entryCenter: Vector3 = sampleAt(chunkStart) + SIDE * profStart.x
		if bridge == 3 and chunkStart >= 170.05 and chunkStart < 173.45:
			var profEnd: Vector2 = bridgeProfile(chunkEnd, bridge)
			var exitCenter: Vector3 = sampleAt(chunkEnd) + SIDE * profEnd.x
			pivotPos = (entryCenter + exitCenter) * 0.5
		else:
			pivotPos = entryCenter
		usePivot = true
	elif cardNum >= 1 and cardNum <= 12:
		var cBounds: Vector2 = cardRanges[cardNum - 1]
		pivotPos = sampleAt((cBounds.x + cBounds.y) * 0.5)
		usePivot = true
	elif flipKind != "":
		var pStartF: Vector3 = sampleAt(chunkStart)
		var pEndF: Vector3 = sampleAt(chunkEnd)
		var slabMidF: Vector3 = (pStartF + pEndF) * 0.5
		pivotPos = Vector3(slabMidF.x, pStartF.y - FLIP_SLAB_DEPTH * 0.5, slabMidF.z)
		usePivot = true
	elif isC5Chunk:
		var profStartC5: Vector2 = walkProfile(chunkStart)
		pivotPos = sampleAt(chunkStart) + SIDE * profStartC5.x
		usePivot = true
	if usePivot:
		view.mesh = recenterMesh(rawMesh, pivotPos)
		view.position = pivotPos
	else:
		view.mesh = rawMesh
	add_child(view)
	var ground: StaticBody3D = level.floorBody
	var sides: StaticBody3D = body
	if bridge >= 0:
		# Move two small bodies with each slab instead of rebuilding the compound shapes of the whole level.
		# Keep collider faces in unshifted world coordinates with local origin at -pivotPos so
		# global_transform is exact IDENTITY when locked (watertight Jolt seam edges) while still rotating around pivotPos.
		ground = StaticBody3D.new()
		ground.collision_layer = 2
		ground.collision_mask = 0
		ground.position = -pivotPos
		view.add_child(ground)
		sides = StaticBody3D.new()
		sides.collision_layer = 4
		sides.collision_mask = 0
		sides.position = -pivotPos
		view.add_child(sides)
		obstacleBodies.append(sides)
	elif isTomatoUpper:
		ground = StaticBody3D.new()
		ground.collision_layer = 2
		ground.collision_mask = 0
		view.add_child(ground)
	var collider: CollisionShape3D = addFaces(ground, floorFaces)
	if absf(chunkStart - 56.95) < 0.0001:
		dropDeck = view
		dropShape = collider
		dropFaceEnd = level.floorSurfaces.size()
	if absf(chunkStart - 69.04) < 0.0001:
		slitDeck = view
		slitShape = collider
		slitFaceEnd = level.floorSurfaces.size()
	if absf(chunkStart - 78.00) < 0.0001:
		view.name = "TomatoLowerSlice"
	elif isTomatoUpper:
		view.name = "TomatoUpperSlice"
		var lastTomato: int = level.floorSurfaces.size()
		tomatoSlice = {
			"start": chunkStart,
			"end": chunkEnd,
			"top": floorFaces[0].y,
			"view": view,
			"collider": collider,
			"first": lastTomato - floorFaces.size() / 3,
			"last": lastTomato,
			"lastU": -1.0,
		}
	flushRails(sides)
	if bridge >= 0:
		var slabIndex: int = bridgeSlabCounts[bridge]
		bridgeSlabCounts[bridge] = slabIndex + 1
		var last: int = level.floorSurfaces.size()
		var top: float = floorFaces[0].y
		view.name = "Lift_%06d" % roundi(chunkStart * 1000.0)
		lifts.append({
			"bridge": bridge,
			"index": slabIndex,
			"start": chunkStart,
			"end": chunkEnd,
			"pivot": pivotPos,
			"top": top,
			"offset": 0.0,
			"lastU": -1.0,
			"lastVis": true,
			"view": view,
			"collider": collider,
			"rails": liftRails,
			"first": last - floorFaces.size() / 3,
			"last": last,
		})
		liftRails = []
	elif cardNum >= 1 and cardNum <= 12:
		view.name = "CardSlab_%02d" % cardNum
		cardViews.append({
			"number": cardNum,
			"bounds": cardRanges[cardNum - 1],
			"basePos": pivotPos,
			"view": view,
			"lastKey": Vector2(999.0, 999.0),
			"lastVis": true,
		})
	elif flipKind != "":
		var fIdx: int = int(flipSlabCounts[flipKind])
		flipSlabCounts[flipKind] = fIdx + 1
		view.name = "FlipSlab_%s_%d" % [flipKind, fIdx]
		var fStart: float = chunkStart - 0.84
		var fEnd: float = chunkStart - 0.42
		var fAxis: String = "roll"
		var fSign: float = 1.0
		var fHop: float = 0.52
		if flipKind == "data":
			# #5 Fill in my data parameters / INITIALIZATION: 6 split-flap rows flipping 180 deg forward early on the beat.
			fStart = 6.64 + float(fIdx) * 0.46
			fEnd = fStart + 0.42
			fAxis = "pitch"
			fSign = 1.0
			fHop = 0.46
		elif flipKind == "adbc":
			# #14 We can travel AD to BC: 5 classical stone tablets flipping 180 deg backward as clocks rewind.
			var adStarts: PackedFloat64Array = [54.02, 54.36, 54.68, 54.96, 55.22]
			var adEnds: PackedFloat64Array = [54.48, 54.84, 55.16, 55.44, 55.70]
			var adSlot: int = mini(fIdx, adStarts.size() - 1)
			fStart = adStarts[adSlot]
			fEnd = adEnds[adSlot]
			fAxis = "pitch"
			fSign = -1.0
			fHop = 0.48
		elif flipKind == "fm":
			# #24 Switch my gender F to M: 4 coin-flip slabs rolling 180 deg around ALONG on "to M".
			var fmStarts: PackedFloat64Array = [90.72, 91.12, 91.50, 91.85]
			var fmEnds: PackedFloat64Array = [91.18, 91.60, 92.00, 92.36]
			var fmSlot: int = mini(fIdx, fmStarts.size() - 1)
			fStart = fmStarts[fmSlot]
			fEnd = fmEnds[fmSlot]
			fAxis = "roll"
			fSign = 1.0
			fHop = 0.55
		flipSlabs.append({
			"kind": flipKind,
			"index": fIdx,
			"start": chunkStart,
			"end": chunkEnd,
			"flipStart": fStart,
			"flipEnd": fEnd,
			"axis": fAxis,
			"dirSign": fSign,
			"hop": fHop,
			"pivot": pivotPos,
			"view": view,
			"lastP": -1.0,
		})
	elif isC5Chunk:
		var c5Idx: int = c5Chunks.size()
		view.name = "MemoryWalk_%02d" % c5Idx
		c5Chunks.append({
			"index": c5Idx,
			"start": chunkStart,
			"end": chunkEnd,
			"pivot": pivotPos,
			"view": view,
			"lastState": Vector2(-1.0, -1.0),
			"lastVis": true,
		})
	level.floorMeshPairs.append({"view": view, "collider": collider, "start": chunkStart, "end": chunkEnd, "style": "lyric-field"})
	floorFaces = []


func flushRails(parent: StaticBody3D) -> void:
	for side: int in range(2):
		var faces: PackedVector3Array = railFaces[side]
		if not faces.is_empty():
			var pose: Transform3D = Transform3D(Basis(SIDE, Vector3.UP, -ALONG), faces[0])
			var collider: CollisionShape3D = addFaces(parent, pose.inverse() * faces)
			collider.transform = pose
			if parent != body:
				liftRails.append(collider)
			railFaces[side] = PackedVector3Array()

func addFaces(parentBody: StaticBody3D, faces: PackedVector3Array) -> CollisionShape3D:
	var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	parentBody.add_child(collider)
	return collider

# The stage props keep their own axis while the walkable top follows the turns.
func bridgeProfile(t: float, index: int) -> Vector2:
	var span: Vector2 = BRIDGES[index]
	var exitLength: float = 0.06 if index == 0 else (0.15 if index == 3 else 0.45)
	var weight: float = smoothstep(span.x,span.x+0.45,t)*(1.0-smoothstep(span.y-exitLength,span.y,t))
	var join: float = smoothstep(JOIN_START-0.2,JOIN_START,t)*(1.0-smoothstep(JOIN_END,JOIN_END+0.16,t))
	var center: float = lerpf(lateral(t),joinAxis,join)
	return Vector2((center-valueAt(centers,t))*weight,lerpf(valueAt(spans,t),lerpf(BRIDGE_SPAN,JOIN_SPAN,join),weight))

func walkProfile(t: float) -> Vector2:
	var baseRadius: float = lerpf(1.32, 1.12, smoothstep(192.68, 193.67, t))
	var approachFlare: float = smoothstep(205.18, 205.82, t)
	var radius: float = lerpf(baseRadius, 1.62, approachFlare)
	var offset: float = lateral(t) - valueAt(centers, t)
	return Vector2(offset, radius * sqrt(2.0))

func cardRaisedProfile(t: float) -> Vector2:
	var weight: float = 1.0 - smoothstep(158.64, CARD_END, t)
	var radius: float = 1.12
	var offset: float = lateral(t) - valueAt(centers, t)
	return Vector2(offset * weight, lerpf(valueAt(spans, t), radius * sqrt(2.0), weight))

func obsRunwayProfile(t: float) -> Vector2:
	# Narrow raised straight observation catwalk (146.73..147.80s) centered on the straight +X landing path,
	# flaring cleanly at 147.66..147.80s into Card 01's full-width front threshold (0 high walls blocking sightline).
	var flare: float = smoothstep(147.66, CARD_START, t)
	var keep: float = 1.0 - flare
	var offset: float = (lateral(t) - valueAt(centers, t)) * keep
	var narrowSpan: float = OBS_RUNWAY_HALF_WIDTH * sqrt(2.0)
	return Vector2(offset, lerpf(narrowSpan, valueAt(spans, t), flare))

func cardZigEdge(t: float, side: int) -> float:
	if side < 0 and t >= 158.50:
		var offset: float = lateral(t) - valueAt(centers, t)
		var baseLeft: float = offset - 1.12 * sqrt(2.0)
		return lerpf(baseLeft, -0.55, smoothstep(158.88, CARD_END, t))
	var prof: Vector2 = cardRaisedProfile(t)
	return prof.x + float(side) * prof.y

func cardTearTooth(k: int, side: int, cardNum: int) -> float:
	if cardNum < 5:
		return 0.0
	var seedA: float = float(k) * 13.37 + float(cardNum) * 41.7 + (7.3 if side > 0 else 19.1)
	var h1: float = roadHashFrac(seedA)
	var h2: float = roadHashFrac(seedA * 1.91 + 5.4)
	var hMacro: float = roadHashFrac(floor(float(k) * 0.35) * 23.13 + float(cardNum) * 11.7 + (3.1 if side > 0 else 13.7))
	var tooth: float = 0.0
	if h1 < 0.20:
		tooth = -0.10 - 0.14 * h2
	elif h1 < 0.48:
		tooth = 0.04 + 0.18 * h2
	elif h1 < 0.78:
		tooth = 0.22 + 0.22 * h2
	else:
		tooth = 0.40 + 0.22 * h2
	tooth += (hMacro - 0.42) * 0.14
	tooth = clampf(tooth, -0.24, 0.62)
	var cardScale: float = 0.85 if cardNum <= 8 else 1.00
	return tooth * cardScale

func cardTornEdge(t: float, side: int, cardNum: int) -> float:
	var baseEdge: float = cardZigEdge(t, side)
	if cardNum < 5:
		return baseEdge
	var fIdx: float = t / CARD_TORN_STEP
	var k0: int = floori(fIdx)
	var frac: float = fIdx - float(k0)
	var tooth: float = lerpf(cardTearTooth(k0, side, cardNum), cardTearTooth(k0 + 1, side, cardNum), frac)
	if side < 0 and t >= 158.91:
		tooth *= 1.0 - smoothstep(158.91, CARD_END, t)
	return baseEdge + float(side) * tooth

func cardHollowEdgeAt(t: float, side: int, cardNum: int, fullSpan: float) -> float:
	var edgeVal: float = cardTornEdge(t, side, cardNum)
	if cardNum < 5 or cardNum > cardRanges.size():
		return clampf(edgeVal, -fullSpan, fullSpan)
	var cBounds: Vector2 = cardRanges[cardNum - 1]
	# Jagged diagonal cross-tear across internal tSplit boundaries on Cards 5, 6, 8 (leaves Cards 1-4 untouched).
	var tearSpan: float = CARD_TORN_STEP * 3.0
	for hz: Dictionary in cardHollowZones:
		if int(hz["card"]) != cardNum or int(hz["side"]) != side:
			continue
		var hzA: float = float(hz["start"])
		var hzB: float = float(hz["end"])
		var uFlare: float = 0.0
		if hzA > cBounds.x + 0.05 and t >= hzA - 0.001 and t <= hzA + tearSpan:
			uFlare = clampf(1.0 - (t - hzA) / tearSpan, 0.0, 1.0)
		elif hzB < cBounds.y - 0.05 and t >= hzB - tearSpan and t <= hzB + 0.001:
			uFlare = clampf(1.0 - (hzB - t) / tearSpan, 0.0, 1.0)
		if uFlare > 0.0001:
			var targetOuter: float = float(side) * fullSpan
			var kJag: int = roundi(t / CARD_TORN_STEP)
			var jagWobble: float = (roadHashFrac(float(kJag) * 17.9 + float(cardNum) * 5.3) - 0.5) * 0.24 * sin(uFlare * PI)
			var uJagged: float = clampf(uFlare + jagWobble, 0.0, 1.0)
			edgeVal = lerpf(edgeVal, targetOuter, uJagged)
			break
	# Guarantee torn edge never intrudes into any punch slot on this card/side (preserves holes_open = 43/43).
	for slot: Dictionary in slots:
		if int(slot.get("card", 0)) != cardNum or int(slot["side"]) != side:
			continue
		if t >= float(slot["start"]) - 0.002 and t <= float(slot["end"]) + 0.002:
			var maxOut: float = float(slot["inner"]) - 0.16
			if side < 0:
				edgeVal = maxf(edgeVal, -maxOut)
			else:
				edgeVal = minf(edgeVal, maxOut)
	return clampf(edgeVal, -fullSpan, fullSpan)

func isSideHollowAt(t: float, side: int) -> bool:
	for hz: Dictionary in cardHollowZones:
		if int(hz["side"]) == side and t >= float(hz["start"]) and t < float(hz["end"]):
			return true
	return false

func hollowMaskAt(t: float) -> Vector2i:
	var hL: int = 1 if isSideHollowAt(t, -1) else 0
	var hR: int = 1 if isSideHollowAt(t, 1) else 0
	return Vector2i(hL, hR)

func isPointHollowedOnCard(t: float, pWorld: Vector3) -> bool:
	if t < 151.35 or t >= CARD_END:
		return false
	var pT: float = clampf((pWorld - origin).dot(ALONG) / speed, CARD_START, CARD_END - 0.005)
	var hMask: Vector2i = hollowMaskAt(pT)
	if hMask == Vector2i.ZERO:
		hMask = hollowMaskAt(t)
	if hMask == Vector2i.ZERO:
		return false
	if hMask.x == 1 and hMask.y == 1:
		return true
	var refT: float = pT if hollowMaskAt(pT) != Vector2i.ZERO else t
	var relSide: float = (pWorld - sampleAt(refT)).dot(SIDE)
	var routeSide: float = lateral(refT) - valueAt(centers, refT)
	if relSide < routeSide and hMask.x == 1:
		return true
	if relSide >= routeSide and hMask.y == 1:
		return true
	return false

func _computeVertexAttrs(point: Vector3, kind: float) -> void:
	var dx: float = point.x - origin.x
	var dz: float = point.z - origin.z
	var t: float = (dx * ALONG.x + dz * ALONG.z) / speed
	var u: float = (dx * SIDE.x + dz * SIDE.z) - valueAt(centers, t)
	var span: float = valueAt(spans, t)
	var bridge: int = bridgeAt(t)
	if bridge >= 0 or t > 192.68:
		var profile: Vector2 = bridgeProfile(t, bridge) if bridge >= 0 else walkProfile(t)
		u -= profile.x
		span = profile.y
	elif t >= OBS_RUNWAY_START - 0.001 and t < CARD_START - 0.0005:
		var obsProf: Vector2 = obsRunwayProfile(t)
		u -= obsProf.x
		span = obsProf.y
	var wingCode: float = 0.0
	if currentCard > 0 and cardWingSide != 0 and kind == 0.0:
		wingCode = clampf(0.10 + absf(u - cardTornEdge(t, cardWingSide, currentCard)) * 0.10, 0.10, 1.0)
	var colorB: float = wingCode
	var colorA: float = 1.0
	if buildingHeartIsland and kind == 0.0 and currentCard == 0 and currentFlipSpec.is_empty():
		var hDistSide: float = maxf(0.0, minf(u - HEART_ISLAND_LEFT, HEART_ISLAND_RIGHT - u))
		var hDistEnd: float = maxf(0.0, minf((t - heartIslandStart) * speed, (heartIslandEnd - t) * speed))
		colorB = clampf(0.10 + minf(hDistSide, hDistEnd) * 0.28, 0.10, 1.0)
	elif curEraseRow >= 0 and kind == 0.0 and currentCard == 0 and currentFlipSpec.is_empty():
		var cAtT: float = valueAt(centers, t)
		var rowLRel: float = eraseRowLeft[curEraseRow] - cAtT
		var rowRRel: float = eraseRowRight[curEraseRow] - cAtT
		var carvedDist: float = maxf(0.0, minf(u - rowLRel, rowRRel - u))
		colorB = clampf(0.10 + carvedDist * 0.10, 0.10, 1.0)
	elif currentCard >= 5 and cardWingSide == 0 and kind == 0.0 and curHollowMask != Vector2i.ZERO and currentFlipSpec.is_empty():
		var dTorn: float = 99.0
		if curHollowMask.x == 1:
			dTorn = minf(dTorn, absf(u - cardHollowEdgeAt(t, -1, currentCard, span)))
		if curHollowMask.y == 1:
			dTorn = minf(dTorn, absf(u - cardHollowEdgeAt(t, 1, currentCard, span)))
		colorA = clampf(dTorn / 4.0, 0.0, 0.98)
	if not currentFlipSpec.is_empty():
		var fk: String = str(currentFlipSpec["kind"])
		var fi: int = int(currentFlipSpec["index"])
		var tA: float = float(currentFlipSpec["start"])
		var tB: float = float(currentFlipSpec["end"])
		colorB = (float(fi) + 0.5) / 16.0
		var preDx: float = 0.0
		if fk == "fm":
			var pivotC: float = (valueAt(centers, tA) + valueAt(centers, tB)) * 0.5
			preDx = -2.0 * (valueAt(centers, t) - pivotC)
		else:
			var tMirror: float = clampf(tA + tB - t, tA, tB)
			var cCur: float = valueAt(centers, t)
			var cMir: float = valueAt(centers, tMirror)
			var sCur: float = maxf(valueAt(spans, t), 0.01)
			var sMir: float = valueAt(spans, tMirror)
			var edgeCur: float = absf(sheetEdge(t, 1, sCur))
			var edgeMir: float = absf(sheetEdge(tMirror, 1, sMir))
			var ratio: float = edgeMir / maxf(edgeCur, 0.01)
			preDx = (cMir - cCur) + u * (ratio - 1.0)
		colorA = 0.5 + clampf(preDx / 8.0, -0.5, 0.5)
	_vUv = Vector2(u, t)
	_vUv2 = Vector2(span, kind)
	_vCol = Color(currentCard / 15.0, (_chunkBridgeCached + 1) * 0.25, colorB, colorA)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, kind: float) -> void:
	var n: Vector3 = Vector3.UP if kind == 0.0 else (Vector3.DOWN if kind == 6.0 else (c - a).cross(b - a).normalized())
	_computeVertexAttrs(a, kind)
	var aUv: Vector2 = _vUv; var aUv2: Vector2 = _vUv2; var aCol: Color = _vCol
	_computeVertexAttrs(b, kind)
	var bUv: Vector2 = _vUv; var bUv2: Vector2 = _vUv2; var bCol: Color = _vCol
	_computeVertexAttrs(c, kind)
	var cUv: Vector2 = _vUv; var cUv2: Vector2 = _vUv2; var cCol: Color = _vCol
	_computeVertexAttrs(d, kind)
	var dUv: Vector2 = _vUv; var dUv2: Vector2 = _vUv2; var dCol: Color = _vCol
	var baseIdx: int = _mVerts.size()
	_mVerts.resize(baseIdx + 6)
	_mNorms.resize(baseIdx + 6)
	_mUv.resize(baseIdx + 6)
	_mUv2.resize(baseIdx + 6)
	_mCols.resize(baseIdx + 6)
	_mVerts[baseIdx] = a; _mVerts[baseIdx + 1] = b; _mVerts[baseIdx + 2] = c
	_mVerts[baseIdx + 3] = a; _mVerts[baseIdx + 4] = c; _mVerts[baseIdx + 5] = d
	_mNorms[baseIdx] = n; _mNorms[baseIdx + 1] = n; _mNorms[baseIdx + 2] = n
	_mNorms[baseIdx + 3] = n; _mNorms[baseIdx + 4] = n; _mNorms[baseIdx + 5] = n
	_mUv[baseIdx] = aUv; _mUv[baseIdx + 1] = bUv; _mUv[baseIdx + 2] = cUv
	_mUv[baseIdx + 3] = aUv; _mUv[baseIdx + 4] = cUv; _mUv[baseIdx + 5] = dUv
	_mUv2[baseIdx] = aUv2; _mUv2[baseIdx + 1] = bUv2; _mUv2[baseIdx + 2] = cUv2
	_mUv2[baseIdx + 3] = aUv2; _mUv2[baseIdx + 4] = cUv2; _mUv2[baseIdx + 5] = dUv2
	_mCols[baseIdx] = aCol; _mCols[baseIdx + 1] = bCol; _mCols[baseIdx + 2] = cCol
	_mCols[baseIdx + 3] = aCol; _mCols[baseIdx + 4] = cCol; _mCols[baseIdx + 5] = dCol
	if kind == 0.0:
		if b.distance_squared_to(c) > 0.000001:
			floorFaces.append(a)
			floorFaces.append(b)
			floorFaces.append(c)
			if not skipFloorSurfaceRegister:
				level.registerFloorTriangle(a, b, c)
			topTriangles += 1
		if a.distance_squared_to(d) > 0.000001:
			floorFaces.append(a)
			floorFaces.append(c)
			floorFaces.append(d)
			if not skipFloorSurfaceRegister:
				level.registerFloorTriangle(a, c, d)
			topTriangles += 1
	elif kind == 2.0:
		var side: int = 0 if (a - sampleAt((a - origin).dot(ALONG)/speed)).dot(SIDE) < 0.0 else 1
		var rf: PackedVector3Array = railFaces[side]
		rf.append(a); rf.append(b); rf.append(c); rf.append(a); rf.append(c); rf.append(d)
		railFaces[side] = rf
		if rf.size() >= 96 and _chunkBridgeCached < 0:
			flushRails(body)

func railHeight(t: float) -> float:
	if (t >= 1.88 and t <= 3.93) or (t >= 37.22 and t < 38.12) or (t >= 38.65 and t < 51.72) or (t >= 60.68 and t < 64.42) or (t >= 158.95 and t < 162.72):
		return 0.52
	if t >= 103.30 and t < 110.96:
		return 0.34
	if t >= 116.50 and t < 118.42:
		return 0.19
	if (t >= 70.1 and t < 73.40) or (t >= 110.96 and t < 116.5):
		return 0.40
	return 0.0

func wall(a: Vector3, b: Vector3, down: Vector3, kind: float) -> void:
	quad(a, b, b + down, a + down, kind)

func strip(a: Vector3, b: Vector3, leftA: float, leftB: float, rightA: float, rightB: float, down: Vector3, front: bool, back: bool, doubleSided: bool = false) -> void:
	var x: Vector3 = a + SIDE * leftA
	var y: Vector3 = b + SIDE * leftB
	var z: Vector3 = b + SIDE * rightB
	var w: Vector3 = a + SIDE * rightA
	quad(x, y, z, w, 0.0)
	if doubleSided:
		quad(x + down, w + down, z + down, y + down, 6.0)
	if front:
		wall(w, x, down, 3.0)
	if back:
		wall(y, z, down, 3.0)

func heartAt(time: float) -> Vector2:
	var y: float = clampf((time - 124.66) / 0.28, 0.0, 1.0)
	if y < 0.72:
		return Vector2(0.0, 1.45 * sin(y / 0.72 * PI * 0.5))
	var cap: float = sqrt(maxf(0.0, 1.0 - pow((y - 0.72) / 0.28, 2.0))) * 0.725
	return Vector2(0.725 - cap, 0.725 + cap)

func heartCut(a: Vector3, b: Vector3, t: float, end: float, wa: float, wb: float, down: Vector3) -> void:
	var startSpan: Vector2 = heartAt(t)
	var endSpan: Vector2 = heartAt(end)
	var x: float = 5.85
	strip(a,b,-wa,-wb,x-startSpan.y,x-endSpan.y,down,false,false)
	strip(a,b,x+startSpan.y,x+endSpan.y,wa,wb,down,false,false)
	if endSpan.x > 0.00001:
		strip(a,b,x-startSpan.x,x-endSpan.x,x+startSpan.x,x+endSpan.x,down,false,false)
	for signX: float in [-1.0,1.0]:
		wall(a+SIDE*(x+startSpan.y*signX),b+SIDE*(x+endSpan.y*signX),down,3.0)
		if endSpan.x > 0.00001:
			wall(a+SIDE*(x+startSpan.x*signX),b+SIDE*(x+endSpan.x*signX),down,3.0)

func heartCutIsland(a: Vector3, b: Vector3, t: float, end: float, down: Vector3) -> void:
	var islandL: float = HEART_ISLAND_LEFT
	var islandR: float = HEART_ISLAND_RIGHT
	var midT: float = (t + end) * 0.5
	var fCap: bool = absf(t - heartIslandStart) < 0.0002
	var bCap: bool = absf(end - heartIslandEnd) < 0.0002
	buildingHeartIsland = true
	wall(a + SIDE * islandL, b + SIDE * islandL, down, 3.0)
	wall(a + SIDE * islandR, b + SIDE * islandR, down, 3.0)
	if midT >= 124.66 and midT < 124.94:
		var startSpan: Vector2 = heartAt(t)
		var endSpan: Vector2 = heartAt(end)
		var x: float = 5.85
		strip(a, b, islandL, islandL, x - startSpan.y, x - endSpan.y, down, fCap, bCap)
		strip(a, b, x + startSpan.y, x + endSpan.y, islandR, islandR, down, fCap, bCap)
		if endSpan.x > 0.00001:
			strip(a, b, x - startSpan.x, x - endSpan.x, x + startSpan.x, x + endSpan.x, down, false, false)
		for signX: float in [-1.0, 1.0]:
			wall(a + SIDE * (x + startSpan.y * signX), b + SIDE * (x + endSpan.y * signX), down, 3.0)
			if endSpan.x > 0.00001:
				wall(a + SIDE * (x + startSpan.x * signX), b + SIDE * (x + endSpan.x * signX), down, 3.0)
	else:
		var xMid: float = 5.85
		strip(a, b, islandL, islandL, xMid, xMid, down, fCap, bCap)
		strip(a, b, xMid, xMid, islandR, islandR, down, fCap, bCap)
	buildingHeartIsland = false

# A sheet can continue, at playing height, behind a rail or outside a field of posts.
func sheetEdge(t: float, side: int, span: float) -> float:
	if t >= ERASE_ZONE_START and t <= ERASE_ZONE_END + 0.002 and eraseRowCount > 0:
		var eRow: int = eraseRowIndexAt(minf(t, ERASE_ZONE_END - 0.0005))
		if eRow >= 0:
			var cAt: float = valueAt(centers, t)
			return (eraseRowLeft[eRow] - cAt) if side < 0 else (eraseRowRight[eRow] - cAt)
	var extra: float = 0.0
	if t > 3.9 and t < 11.18:
		extra = 4.6 * smoothstep(3.9,4.26,t) * (1.0 - smoothstep(10.78,11.18,t))
	elif t > 29.42 and t < 33.48:
		extra = 5.1 * smoothstep(29.42,29.92,t) * (1.0 - smoothstep(33.02,33.48,t))
	elif t > 38.65 and t < 51.64:
		var originX: float = valueAt(centers,47.45)
		var full: float = 13.5 + (originX - valueAt(centers,t))*side
		extra = maxf(0.0, full - span) * smoothstep(38.65,39.25,t) * (1.0-smoothstep(50.82,51.64,t))
	elif t >= 93.05 and t <= 96.045:
		var cAt: float = valueAt(centers, t)
		var cRef: float = valueAt(centers, 94.72)
		var dz: float = (t - 94.7301015) * speed
		var hasCircle: bool = absf(dz) < 10.60
		var rCircle: float = sqrt(maxf(0.0, 112.36 - dz * dz)) if hasCircle else 0.0
		var cLeft: float = cRef - 3.95 - rCircle
		var cRight: float = cRef - 3.95 + rCircle
		var leftAbs: float = cLeft
		var rightAbs: float = cRight
		if t <= 93.86:
			var wIn: float = smoothstep(93.05, 93.38, t)
			var neckL: float = lerpf(cAt - span, cRef - 4.35, wIn)
			var neckR: float = lerpf(cAt + span, cRef + 0.05, wIn)
			if hasCircle and t >= 93.66:
				var wOut: float = smoothstep(93.72, 93.86, t)
				leftAbs = minf(neckL, cLeft) if wOut < 1.0 else cLeft
				rightAbs = maxf(lerpf(neckR, cRight, wOut), cRight)
			else:
				leftAbs = neckL
				rightAbs = neckR
		elif t >= 95.62:
			var wEx: float = smoothstep(95.62, 95.76, t)
			var neckL: float = cRef - 3.80
			var neckR: float = cRef + 2.40
			if hasCircle:
				leftAbs = minf(cLeft, neckL) if wEx > 0.0 else cLeft
				rightAbs = maxf(cRight, lerpf(cRight, neckR, wEx))
			else:
				leftAbs = neckL
				rightAbs = neckR
		return (leftAbs - cAt) if side < 0 else (rightAbs - cAt)
	elif t > 104.0 and t < 108.0:
		extra = (4.0 if side == 1 else 1.0) * smoothstep(104.0,104.48,t) * (1.0-smoothstep(107.26,108.0,t))
	return (span + extra) * side

func beginBuildSurface() -> void:
	_surfBoundaryIdx = 0
	_surfT = 0.0
	_surfNextSlot = 0
	_surfActive.clear()
	_surfSplit = 0
	_surfExtraSplitIdx = 0
	_surfDone = false
	liftBreaks.sort()
	startChunk(0.0)

func stepBuildSurface(minTargetTime: float, budgetUsec: int = 8000) -> bool:
	if _surfDone:
		return true
	var startedUsec: int = Time.get_ticks_usec()
	var totalBounds: int = boundaries.size()
	while _surfBoundaryIdx < totalBounds:
		var end: float = boundaries[_surfBoundaryIdx]
		_surfBoundaryIdx += 1
		var t: float = _surfT
		if end - t < 0.0001:
			continue
		var mid: float = (t + end) * 0.5
		if level.inGap(mid) or (mid >= JOIN_START and mid < JOIN_END) or (mid >= PILLAR_ZONE_START and mid < PILLAR_ZONE_END) or (mid >= ALONE_ZONE_START and mid < ALONE_ZONE_END):
			_surfT = end
			continue
		var front: bool = level.inGap(t - 0.0001) or absf(t - PILLAR_ZONE_END) < 0.0001 or absf(t - ALONE_ZONE_END) < 0.0001
		var back: bool = end >= endTime or level.inGap(end + 0.0001) or absf(end - PILLAR_ZONE_START) < 0.0001 or absf(end - ALONE_ZONE_START) < 0.0001
		var lip: bool = absf(t-56.95)<0.0001 or absf(t-69.04)<0.0001 or absf(t-69.12)<0.0001
		var splitPlate: bool = lip or absf(t-78.00)<0.0001 or absf(t-78.80)<0.0001
		while _surfSplit < liftBreaks.size() and liftBreaks[_surfSplit] <= t + 0.0001:
			splitPlate = true
			_surfSplit += 1
		while _surfExtraSplitIdx < extraSplits.size() and extraSplits[_surfExtraSplitIdx] <= t + 0.0001:
			splitPlate = true
			_surfExtraSplitIdx += 1
		if front or splitPlate or t - chunkStart > 6.0 or (t >= CARD_START and chunkStart < CARD_START):
			var hadFaces: bool = not floorFaces.is_empty()
			flushChunk()
			startChunk(t)
			if hadFaces and t >= minTargetTime:
				if budgetUsec < 0 or (Time.get_ticks_usec() - startedUsec) >= budgetUsec:
					_surfBoundaryIdx -= 1
					return false
		if mid >= CARD_START and mid < CARD_END:
			if currentCard == 0 or front:
				currentCard += 1
		else:
			currentCard = 0
		currentFlipSpec = flipSlabSpecAt(mid)
		chunkEnd = end
		_chunkBridgeCached = bridgeAt((chunkStart + chunkEnd) * 0.5)
		var a: Vector3 = sampleAt(t)
		var b: Vector3 = sampleAt(end)
		var wa: float = valueAt(spans, t)
		var wb: float = valueAt(spans, end)
		var bridge: int = bridgeAt(mid)
		var walk: bool = mid >= 192.68
		var obsRunway: bool = mid >= OBS_RUNWAY_START and mid < CARD_START
		var hMask: Vector2i = hollowMaskAt(mid) if currentCard >= 5 else Vector2i.ZERO
		var hasHollow: bool = hMask != Vector2i.ZERO
		curHollowMask = hMask
		var eRow: int = eraseRowIndexAt(mid)
		var inEraseZone: bool = eRow >= 0
		curEraseRow = eRow
		if bridge>=0 or walk or obsRunway:
			var startProfile: Vector2 = bridgeProfile(t,bridge) if bridge>=0 else (obsRunwayProfile(t) if obsRunway else walkProfile(t))
			var endProfile: Vector2 = bridgeProfile(end,bridge) if bridge>=0 else (obsRunwayProfile(end) if obsRunway else walkProfile(end))
			a += SIDE*startProfile.x
			b += SIDE*endProfile.x
			wa = startProfile.y
			wb = endProfile.y
		var depth: float = 0.56 if currentCard >= 9 else (0.42 if hasHollow else (0.22 if currentCard > 0 else (lerpf(1.85, 0.22, smoothstep(147.62, CARD_START, mid)) if obsRunway else (1.62 if mid > 117.2 and mid < 118.4 else 0.58))))
		if bridge>=0:
			depth = [8.0,3.9,5.8,6.8][bridge]
		var down: Vector3 = Vector3.DOWN * depth
		var h: float = 0.16 if bridge>=0 else railHeight(mid)
		var obsCurbH: float = 0.16 * (1.0 - smoothstep(147.64, CARD_START, mid)) if obsRunway else 0.0
		var leftA: float = cardHollowEdgeAt(t, -1, currentCard, wa) if hMask.x == 1 else sheetEdge(t, -1, wa)
		var leftB: float = cardHollowEdgeAt(end, -1, currentCard, wb) if hMask.x == 1 else sheetEdge(end, -1, wb)
		var rightA: float = cardHollowEdgeAt(t, 1, currentCard, wa) if hMask.y == 1 else sheetEdge(t, 1, wa)
		var rightB: float = cardHollowEdgeAt(end, 1, currentCard, wb) if hMask.y == 1 else sheetEdge(end, 1, wb)
		if inEraseZone:
			var caE: float = valueAt(centers, t)
			var cbE: float = valueAt(centers, end)
			leftA = eraseRowLeft[eRow] - caE
			leftB = eraseRowLeft[eRow] - cbE
			rightA = eraseRowRight[eRow] - caE
			rightB = eraseRowRight[eRow] - cbE
			if absf(t - ERASE_ZONE_START) < 0.0002:
				if leftA > -wa + 0.005:
					wall(a + SIDE * (-wa), a + SIDE * leftA, down, 3.0)
				if rightA < wa - 0.005:
					wall(a + SIDE * rightA, a + SIDE * wa, down, 3.0)
			elif eRow > 0 and absf(t - eraseRowStarts[eRow]) < 0.0002:
				var prevLA: float = eraseRowLeft[eRow - 1] - caE
				var prevRA: float = eraseRowRight[eRow - 1] - caE
				if absf(leftA - prevLA) > 0.005:
					wall(a + SIDE * minf(prevLA, leftA), a + SIDE * maxf(prevLA, leftA), down, 3.0)
				if absf(rightA - prevRA) > 0.005:
					wall(a + SIDE * minf(prevRA, rightA), a + SIDE * maxf(prevRA, rightA), down, 3.0)
			if absf(end - ERASE_ZONE_END) < 0.0002 and not back:
				if leftB > -wb + 0.005:
					wall(b + SIDE * (-wb), b + SIDE * leftB, down, 3.0)
				if rightB < wb - 0.005:
					wall(b + SIDE * rightB, b + SIDE * wb, down, 3.0)
		if hasHollow:
			var prevMask: Vector2i = hollowMaskAt(t - 0.0005) if not front else hMask
			var nextMask: Vector2i = hollowMaskAt(end + 0.0005) if (not back and absf(end - CARD_END) >= 0.0002) else hMask
			if hMask.x == 1 and prevMask.x == 0 and absf(leftA - (-wa)) > 0.005:
				wall(a + SIDE * (-wa), a + SIDE * leftA, down, 1.0)
			if hMask.x == 1 and nextMask.x == 0 and absf(leftB - (-wb)) > 0.005:
				wall(b + SIDE * (-wb), b + SIDE * leftB, down, 1.0)
			if hMask.y == 1 and prevMask.y == 0 and absf(rightA - wa) > 0.005:
				wall(a + SIDE * rightA, a + SIDE * wa, down, 1.0)
			if hMask.y == 1 and nextMask.y == 0 and absf(rightB - wb) > 0.005:
				wall(b + SIDE * rightB, b + SIDE * wb, down, 1.0)
		while _surfNextSlot < slots.size() and slots[_surfNextSlot]["start"] <= mid:
			_surfActive.append(slots[_surfNextSlot])
			_surfNextSlot += 1
		var openLeft: bool = false
		var openRight: bool = false
		for cutout: Dictionary in _surfActive:
			if cutout.has("openEdge") and cutout["end"] >= mid:
				if int(cutout["side"]) < 0 and hMask.x == 0:
					openLeft = true
				elif int(cutout["side"]) > 0 and hMask.y == 0:
					openRight = true
		var sideWallKind: float = 3.0 if inEraseZone else 1.0
		for side: int in [-1, 1]:
			var p: Vector3 = a + SIDE * (side * wa)
			var q: Vector3 = b + SIDE * (side * wb)
			var isOpenSide: bool = openLeft if side < 0 else openRight
			if not isOpenSide:
				wall(a + SIDE * (leftA if side < 0 else rightA), b + SIDE * (leftB if side < 0 else rightB), down, sideWallKind)
			if walk:
				var dropA: float = walkDepth(t)
				var dropB: float = walkDepth(end)
				quad(p+down,q+down,q-Vector3.UP*dropB,p-Vector3.UP*dropA,5.0)
			if h > 0.0:
				var up: Vector3 = Vector3.UP * h
				var out: Vector3 = SIDE * (side * 0.18)
				var isOpenBay: bool = bridge < 0 and isIsolationSlideBay(mid, side)
				if (bridge < 0 and dynamicRailCorridorAt(mid) >= 0) or isOpenBay:
					var railSide: int = 0 if side < 0 else 1
					railFaces[railSide].append_array(PackedVector3Array([p, q, q + up, p, q + up, p + up]))
					if railFaces[railSide].size() >= 96:
						flushRails(body)
				else:
					var outerKind: float = 1.55 if (mid >= 40.75 and mid < 42.70) else 1.0
					wall(p, q, up, 2.0)
					wall(p + up, q + up, out, 4.0)
					wall(p + out, q + out, up, outerKind)
					if bridge < 0 and mid >= 37.22 and mid < 39.00:
						if railHeight(t - 0.0005) <= 0.0:
							wall(p + out, p, up, outerKind)
						if railHeight(end + 0.0005) <= 0.0:
							wall(q, q + out, up, outerKind)
					if bridge < 0 and mid >= 110.96 and mid < 116.50:
						if isIsolationSlideBay(t - 0.0005, side):
							wall(p + out, p, up, 1.0)
						if isIsolationSlideBay(end + 0.0005, side):
							wall(q, q + out, up, 1.0)
					if bridge < 0 and side < 0 and absf(t - CARD_END) < 0.0002:
						var wrapEps: Vector3 = ALONG * 0.002
						var wrapFrontOuter: Vector3 = p + out + wrapEps
						var wrapFrontCorner: Vector3 = p + wrapEps
						var wrapFrontInner: Vector3 = a + SIDE * (-0.55) + wrapEps
						var wrapFwd: Vector3 = ALONG * 0.18
						wall(wrapFrontOuter, wrapFrontInner, up, 1.0)
						railFaces[0].append_array(PackedVector3Array([wrapFrontOuter, wrapFrontInner, wrapFrontInner + up, wrapFrontOuter, wrapFrontInner + up, wrapFrontOuter + up]))
						if railFaces[0].size() >= 96:
							flushRails(body)
						wall(wrapFrontInner + up, wrapFrontCorner + up, wrapFwd, 4.0)
						wall(wrapFrontInner + wrapFwd, wrapFrontCorner + wrapFwd, up, 2.0)
						wall(wrapFrontInner + wrapFwd, wrapFrontInner, up, 2.0)
				level.groundRimSegmentCount += 1
			elif obsCurbH > 0.005:
				var upObs: Vector3 = Vector3.UP * obsCurbH
				var outObs: Vector3 = SIDE * (side * 0.14)
				wall(p, q, upObs, 1.0)
				wall(p + upObs, q + upObs, outObs, 4.0)
				wall(p + outObs, q + outObs, upObs, 1.0)
		if hasHeartCut and not inEraseZone and mid >= 124.66 and mid < 124.94:
			heartCut(a,b,t,end,wa,wb,down)
			_surfT = end
			continue
		if hasHeartCut and inEraseZone and mid >= heartIslandStart and mid < heartIslandEnd:
			heartCutIsland(a, b, t, end, down)
		for j: int in range(_surfActive.size() - 1, -1, -1):
			var slot: Dictionary = _surfActive[j]
			if slot["end"] < mid:
				_surfActive.remove_at(j)
				continue
			if inEraseZone:
				continue
			var sCheck: int = int(slot["side"])
			if (sCheck < 0 and hMask.x == 1) or (sCheck > 0 and hMask.y == 1):
				continue
			var side: int = slot["side"]
			var inner: float = side * float(slot["inner"])
			var outer: float = side * float(slot["outer"])
			var x: Vector3 = a + SIDE * inner
			var y: Vector3 = b + SIDE * inner
			var z: Vector3 = b + SIDE * outer
			var w: Vector3 = a + SIDE * outer
			wall(x, y, down, 3.0)
			if not slot.has("openEdge"):
				wall(w, z, down, 3.0)
			if absf(t - slot["start"]) < 0.0002:
				wall(x, w, down, 3.0)
			if absf(end - slot["end"]) < 0.0002:
				wall(y, z, down, 3.0)
			if side == -1:
				if not slot.has("openEdge"):
					cardWingSide = -1 if (currentCard >= 1 and currentCard <= 8) else 0
					strip(a,b,-wa,-wb,outer,outer,down,front,back)
					cardWingSide = 0
				leftA = inner
				leftB = inner
			else:
				if not slot.has("openEdge"):
					cardWingSide = 1 if (currentCard >= 1 and currentCard <= 8) else 0
					strip(a,b,outer,outer,wa,wb,down,front,back)
					cardWingSide = 0
				rightA = inner
				rightB = inner
		var endLip: bool = absf(end-56.95)<0.0001 or absf(end-69.04)<0.0001 or absf(end-69.12)<0.0001 or absf(end-78.80)<0.0001 or absf(end-CARD_START)<0.0001 or absf(end-CARD_END)<0.0001 or absf(end-FLIP_DATA_SPLITS[0])<0.0001 or absf(end-FLIP_ADBC_SPLITS[0])<0.0001 or absf(end-FLIP_FM_SPLITS[0])<0.0001
		var bridgeFront: bool = bridge>=0 and absf(t-chunkStart)<0.0001
		var bridgeBack: bool = bridge>=0 and _surfSplit<liftBreaks.size() and absf(end-liftBreaks[_surfSplit])<0.0001
		var isFlipSeg: bool = flipSlabKindAt(mid) != ""
		var isArtSeg: bool = (mid >= 192.68 and mid < c5EndTime) or isFlipSeg
		var flipExitCap: bool = absf(t - FLIP_DATA_SPLITS[FLIP_DATA_SPLITS.size() - 1]) < 0.0001 or absf(t - FLIP_ADBC_SPLITS[FLIP_ADBC_SPLITS.size() - 1]) < 0.0001 or absf(t - FLIP_FM_SPLITS[FLIP_FM_SPLITS.size() - 1]) < 0.0001
		var artFront: bool = absf(t - 78.80) < 0.0001 or absf(t - CARD_START) < 0.0001 or absf(t - CARD_END) < 0.0001 or flipExitCap or (isArtSeg and absf(t - chunkStart) < 0.0001)
		var artBack: bool = isArtSeg and _surfExtraSplitIdx < extraSplits.size() and absf(end - extraSplits[_surfExtraSplitIdx]) < 0.0001
		if currentCard >= 1 and currentCard <= 8:
			var zLA: float = leftA if hMask.x == 1 else clampf(cardTornEdge(t, -1, currentCard), leftA, rightA)
			var zLB: float = leftB if hMask.x == 1 else clampf(cardTornEdge(end, -1, currentCard), leftB, rightB)
			var zRA: float = rightA if hMask.y == 1 else clampf(cardTornEdge(t, 1, currentCard), zLA, rightA)
			var zRB: float = rightB if hMask.y == 1 else clampf(cardTornEdge(end, 1, currentCard), zLB, rightB)
			var fCap: bool = front or lip or bridgeFront or artFront
			var bCap: bool = back or endLip or bridgeBack or artBack
			if hMask.x == 0 and (zLA - leftA > 0.002 or zLB - leftB > 0.002):
				cardWingSide = -1
				strip(a, b, leftA, leftB, zLA, zLB, down, fCap, bCap)
			cardWingSide = 0
			if hMask.x == 1 and hMask.y == 1:
				var zMidA: float = (zLA + zRA) * 0.5
				var zMidB: float = (zLB + zRB) * 0.5
				strip(a, b, zLA, zLB, zMidA, zMidB, down, fCap, bCap)
				strip(a, b, zMidA, zMidB, zRA, zRB, down, fCap, bCap)
			else:
				strip(a, b, zLA, zLB, zRA, zRB, down, fCap, bCap)
			if hMask.y == 0 and (rightA - zRA > 0.002 or rightB - zRB > 0.002):
				cardWingSide = 1
				strip(a, b, zRA, zRB, rightA, rightB, down, fCap, bCap)
			cardWingSide = 0
		elif inEraseZone or (currentCard >= 9 and hasHollow):
			var midA: float = (leftA + rightA) * 0.5
			var midB: float = (leftB + rightB) * 0.5
			var fCap2: bool = front or lip or bridgeFront or artFront
			var bCap2: bool = back or endLip or bridgeBack or artBack
			strip(a, b, leftA, leftB, midA, midB, down, fCap2, bCap2, isFlipSeg)
			strip(a, b, midA, midB, rightA, rightB, down, fCap2, bCap2, isFlipSeg)
		else:
			var fCapStd: bool = front or lip or bridgeFront or artFront
			var bCapStd: bool = back or endLip or bridgeBack or artBack
			if mid > 38.65 and mid < 41.95 and (leftA < -wa - 0.005 or leftB < -wb - 0.005 or rightA > wa + 0.005 or rightB > wb + 0.005):
				strip(a, b, -wa, -wb, wa, wb, down, fCapStd, bCapStd, isFlipSeg)
				skipFloorSurfaceRegister = true
				if leftA < -wa - 0.005 or leftB < -wb - 0.005:
					strip(a, b, leftA, leftB, -wa, -wb, down, fCapStd, bCapStd, isFlipSeg)
				if rightA > wa + 0.005 or rightB > wb + 0.005:
					strip(a, b, wa, wb, rightA, rightB, down, fCapStd, bCapStd, isFlipSeg)
				skipFloorSurfaceRegister = false
			elif absf(t - CARD_END) < 0.0002 and fCapStd:
				strip(a, b, leftA, leftB, rightA, rightB, down, false, bCapStd, isFlipSeg)
				var skirtEps: Vector3 = ALONG * 0.002
				wall(a + SIDE * rightA + skirtEps, a + SIDE * leftA + skirtEps, down, 1.0)
			else:
				strip(a,b,leftA,leftB,rightA,rightB,down,fCapStd,bCapStd, isFlipSeg)
		curEraseRow = -1
		curHollowMask = Vector2i.ZERO
		currentFlipSpec = {}
		_surfT = end
	flushChunk()
	level.barrierSegmentCount = level.groundRimSegmentCount / 2
	_surfDone = true
	return true

func buildSurface() -> void:
	beginBuildSurface()
	while not stepBuildSurface(INF, -1):
		pass

func walkDepth(t: float) -> float:
	var drop: float = 22.0 - 7.0*smoothstep(193.22,193.72,t) + 5.5*smoothstep(198.35,198.72,t)
	return lerpf(0.58, drop, smoothstep(192.68, 193.22, t))

func createFadedPillarShader() -> Shader:
	if fadedPillarShader != null:
		return fadedPillarShader
	fadedPillarShader = WEMShared.getSharedLitCullBackShader()
	return fadedPillarShader

func clipPillarPolygon2D(poly: PackedVector2Array, planeNormal: Vector2, planeOffset: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var n: int = poly.size()
	if n < 3:
		return out
	for i: int in range(n):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var da: float = a.dot(planeNormal) - planeOffset
		var db: float = b.dot(planeNormal) - planeOffset
		if da >= -0.0001:
			out.append(a)
		if (da >= 0.0 and db < 0.0) or (da < 0.0 and db >= 0.0):
			var denom: float = da - db
			if absf(denom) > 0.000001:
				var frac: float = clampf(da / denom, 0.0, 1.0)
				out.append(a.lerp(b, frac))
	return out

func appendFadedBox(st: SurfaceTool, center: Vector3, axisX: Vector3, axisY: Vector3, axisZ: Vector3, halfSize: Vector3, kind: float, col: Color) -> void:
	var hx: Vector3 = axisX * halfSize.x
	var hy: Vector3 = axisY * halfSize.y
	var hz: Vector3 = axisZ * halfSize.z
	var faces: Array[Array] = [
		[axisY, center + hy - hx - hz, center + hy + hx - hz, center + hy + hx + hz, center + hy - hx + hz],
		[-axisZ, center + hy - hx - hz, center - hy - hx - hz, center - hy + hx - hz, center + hy + hx - hz],
		[axisZ, center + hy + hx + hz, center - hy + hx + hz, center - hy - hx + hz, center + hy - hx + hz],
		[-axisX, center + hy - hx + hz, center - hy - hx + hz, center - hy - hx - hz, center + hy - hx - hz],
		[axisX, center + hy + hx - hz, center - hy + hx - hz, center - hy + hx + hz, center + hy + hx + hz],
	]
	for face: Array in faces:
		var nrm: Vector3 = face[0] as Vector3
		var v0: Vector3 = face[1] as Vector3
		var v1: Vector3 = face[2] as Vector3
		var v2: Vector3 = face[3] as Vector3
		var v3: Vector3 = face[4] as Vector3
		st.set_normal(nrm)
		st.set_color(col)
		st.set_uv(Vector2.ZERO)
		st.set_uv2(Vector2(1.0, kind))
		st.add_vertex(v0)
		st.add_vertex(v1)
		st.add_vertex(v2)
		st.add_vertex(v0)
		st.add_vertex(v2)
		st.add_vertex(v3)

func appendFadedTriPrism(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, thickness: float, kind: float, col: Color) -> void:
	var up: Vector3 = Vector3.UP * thickness
	var t0: Vector3 = p0 + up
	var t1: Vector3 = p1 + up
	var t2: Vector3 = p2 + up
	# Top face (CW viewed from +Y)
	var crossY: float = (t2 - t0).cross(t1 - t0).y
	if crossY < 0.0:
		var tmp: Vector3 = t1
		t1 = t2
		t2 = tmp
		var tmpB: Vector3 = p1
		p1 = p2
		p2 = tmpB
	st.set_normal(Vector3.UP)
	st.set_color(col)
	st.set_uv(Vector2.ZERO)
	st.set_uv2(Vector2(1.0, kind))
	st.add_vertex(t0)
	st.add_vertex(t1)
	st.add_vertex(t2)
	var topRing: Array[Vector3] = [t0, t1, t2]
	var botRing: Array[Vector3] = [p0, p1, p2]
	for i: int in range(3):
		var j: int = (i + 1) % 3
		var a: Vector3 = topRing[j]
		var b: Vector3 = topRing[i]
		var c: Vector3 = botRing[i]
		var d: Vector3 = botRing[j]
		var nrm: Vector3 = (c - a).cross(b - a).normalized()
		st.set_normal(nrm)
		st.set_color(col)
		st.set_uv(Vector2.ZERO)
		st.set_uv2(Vector2(1.0, kind))
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(d)

func buildFadedPillarMesh(poly: PackedVector2Array, centerXZ: Vector2, centroidXZ: Vector2, hasDiagClip: bool, diagNormal: Vector2, diagWorldOffset: float, isLaunchStatic: bool, isEnterHero: bool) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = poly.size()
	var cLocal: Vector2 = centroidXZ - centerXZ
	var cVert: Vector3 = Vector3(cLocal.x, 0.0, cLocal.y)
	# Top face fan (CW viewed from +Y)
	for i: int in range(n):
		var aLocal: Vector2 = poly[i] - centerXZ
		var bLocal: Vector2 = poly[(i + 1) % n] - centerXZ
		var aVert: Vector3 = Vector3(aLocal.x, 0.0, aLocal.y)
		var bVert: Vector3 = Vector3(bLocal.x, 0.0, bLocal.y)
		st.set_normal(Vector3.UP)
		st.set_color(Color.WHITE)
		st.set_uv2(Vector2(1.0, 0.0))
		st.set_uv(cLocal)
		st.add_vertex(cVert)
		st.set_uv(aLocal)
		st.add_vertex(aVert)
		st.set_uv(bLocal)
		st.add_vertex(bVert)
	# Side vertical monolith walls dropping into the abyss
	for i: int in range(n):
		var aWorld: Vector2 = poly[i]
		var bWorld: Vector2 = poly[(i + 1) % n]
		var edgeLen: float = aWorld.distance_to(bWorld)
		if edgeLen < 0.002:
			continue
		var aLocal: Vector2 = aWorld - centerXZ
		var bLocal: Vector2 = bWorld - centerXZ
		var isDiagSeam: bool = hasDiagClip and absf(aWorld.dot(diagNormal) - diagWorldOffset) < 0.015 and absf(bWorld.dot(diagNormal) - diagWorldOffset) < 0.015
		var topY: float = 0.0
		var wallInset: Vector2 = Vector2.ZERO
		if isDiagSeam:
			if isLaunchStatic:
				topY = -0.58
			else:
				wallInset = diagNormal * 0.008
		var pA: Vector3 = Vector3(aLocal.x + wallInset.x, topY, aLocal.y + wallInset.y)
		var pB: Vector3 = Vector3(bLocal.x + wallInset.x, topY, bLocal.y + wallInset.y)
		var qA: Vector3 = Vector3(aLocal.x + wallInset.x, -FADED_PILLAR_DEPTH, aLocal.y + wallInset.y)
		var qB: Vector3 = Vector3(bLocal.x + wallInset.x, -FADED_PILLAR_DEPTH, bLocal.y + wallInset.y)
		var outNormal: Vector3 = (qA - pB).cross(pA - pB).normalized()
		var depthTop: float = -topY
		st.set_normal(outNormal)
		st.set_color(Color.WHITE)
		st.set_uv2(Vector2(edgeLen, 1.0))
		st.set_uv(Vector2(edgeLen, depthTop))
		st.add_vertex(pB)
		st.set_uv(Vector2(0.0, depthTop))
		st.add_vertex(pA)
		st.set_uv(Vector2(0.0, FADED_PILLAR_DEPTH))
		st.add_vertex(qA)
		st.set_uv(Vector2(edgeLen, depthTop))
		st.add_vertex(pB)
		st.set_uv(Vector2(0.0, FADED_PILLAR_DEPTH))
		st.add_vertex(qA)
		st.set_uv(Vector2(edgeLen, FADED_PILLAR_DEPTH))
		st.add_vertex(qB)
	# Hero Enter monolith inlay on P5 (rises cleanly as one unit with P5, zero obstacle collision)
	if isEnterHero:
		appendFadedBox(st, Vector3(0.0, 0.006, 0.0), Vector3.RIGHT, Vector3.UP, Vector3.BACK, Vector3(2.38, 0.006, 1.06), 2.0, Color.WHITE)
		var crimsonCol: Color = Color("ff3248")
		var goldCol: Color = Color("f0c456")
		for sx: float in [-1.0, 1.0]:
			appendFadedBox(st, Vector3(sx * 2.30, 0.010, 0.0), Vector3.RIGHT, Vector3.UP, Vector3.BACK, Vector3(0.075, 0.010, 1.00), 3.0, crimsonCol)
			for sz: float in [-1.0, 1.0]:
				appendFadedBox(st, Vector3(sx * 2.06, 0.012, sz * 0.86), Vector3.RIGHT, Vector3.UP, Vector3.BACK, Vector3(0.090, 0.012, 0.090), 3.0, goldCol)
		# Bold upright camera-facing Return symbol (screenRight = SIDE, screenUp = ALONG; right-handed box basis uses -screenUp as axisZ)
		var screenRight: Vector3 = SIDE
		var screenUp: Vector3 = ALONG
		var glyphY: float = 0.022
		var glyphHalfY: float = 0.009
		# Vertical right stem
		var stemPos: Vector3 = screenRight * 0.56 + screenUp * 0.10 + Vector3.UP * glyphY
		appendFadedBox(st, stemPos, screenRight, Vector3.UP, -screenUp, Vector3(0.115, glyphHalfY, 0.46), 4.0, Color.WHITE)
		# Horizontal lower shaft
		var shaftPos: Vector3 = screenRight * 0.12 + screenUp * -0.26 + Vector3.UP * glyphY
		appendFadedBox(st, shaftPos, screenRight, Vector3.UP, -screenUp, Vector3(0.55, glyphHalfY, 0.115), 4.0, Color.WHITE)
		# Solid left-pointing arrowhead
		var arrowBaseY: Vector3 = Vector3.UP * (glyphY - glyphHalfY)
		var tipPt: Vector3 = screenRight * -0.82 + screenUp * -0.26 + arrowBaseY
		var topWingPt: Vector3 = screenRight * -0.34 + screenUp * 0.12 + arrowBaseY
		var botWingPt: Vector3 = screenRight * -0.34 + screenUp * -0.64 + arrowBaseY
		appendFadedTriPrism(st, tipPt, topWingPt, botWingPt, glyphHalfY * 2.0, 4.0, Color.WHITE)
	return st.commit()

func buildFadedPillars() -> void:
	fadedPillars.clear()
	var hops: Array[Dictionary] = []
	for ev: Dictionary in level.airborneEvents:
		if str(ev.get("kind", "")) == "pillar_hop":
			hops.append(ev)
	if hops.size() < 6:
		return
	hops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["start"]) < float(b["start"]))
	var deckY: float = level.plateauHeightAt(68.5) - 0.5
	var shader: Shader = createFadedPillarShader()
	var alongOrigin: float = origin.x * ALONG.x + origin.z * ALONG.z
	for k: int in range(hops.size() + 1):
		var isStatic: bool = (k == 0)
		var t0: float = PILLAR_ZONE_START if k == 0 else float(hops[k - 1]["gapEnd"])
		var t1: float = PILLAR_ZONE_END if k == hops.size() else float(hops[k]["gapStart"])
		var landT: float = PILLAR_ZONE_START if k == 0 else float(hops[k - 1]["end"])
		var exitT: float = PILLAR_ZONE_END if k == hops.size() else float(hops[k]["start"])
		var pStart: Vector3 = level.routePosition(t0)
		var pEnd: Vector3 = level.routePosition(t1)
		var xMin: float = minf(pStart.x, pEnd.x)
		var xMax: float = maxf(pStart.x, pEnd.x)
		var zMinRoute: float = minf(pStart.z, pEnd.z)
		var zMaxRoute: float = maxf(pStart.z, pEnd.z)
		var idx0: int = level.turns.bsearch(t0 + 0.0005)
		var idx1: int = level.turns.bsearch(t1 - 0.0005)
		for ti: int in range(idx0, idx1):
			var corner: Vector3 = level.points[ti + 1]
			xMin = minf(xMin, corner.x)
			xMax = maxf(xMax, corner.x)
			zMinRoute = minf(zMinRoute, corner.z)
			zMaxRoute = maxf(zMaxRoute, corner.z)
		xMin -= FADED_PILLAR_PAD_X
		xMax += FADED_PILLAR_PAD_X
		var zMin: float = pStart.z if k > 0 else (zMinRoute - FADED_PILLAR_PAD_X)
		var zMax: float = pEnd.z if k < hops.size() else (zMaxRoute + FADED_PILLAR_PAD_X)
		var poly: PackedVector2Array = PackedVector2Array([
			Vector2(xMin, zMin),
			Vector2(xMax, zMin),
			Vector2(xMax, zMax),
			Vector2(xMin, zMax),
		])
		var hasDiagClip: bool = false
		var diagNormal: Vector2 = Vector2.ZERO
		var diagWorldOffset: float = 0.0
		if k == 0:
			hasDiagClip = true
			diagNormal = Vector2(ALONG.x, ALONG.z)
			diagWorldOffset = alongOrigin + speed * PILLAR_ZONE_START
			poly = clipPillarPolygon2D(poly, diagNormal, diagWorldOffset)
		elif k == hops.size():
			hasDiagClip = true
			diagNormal = Vector2(-ALONG.x, -ALONG.z)
			diagWorldOffset = -(alongOrigin + speed * PILLAR_ZONE_END)
			poly = clipPillarPolygon2D(poly, diagNormal, diagWorldOffset)
		if poly.size() < 3:
			continue
		var centerXZ: Vector2 = Vector2((xMin + xMax) * 0.5, (zMin + zMax) * 0.5)
		var halfExtents: Vector2 = Vector2((xMax - xMin) * 0.5, (zMax - zMin) * 0.5)
		var centroidXZ: Vector2 = Vector2.ZERO
		for pt: Vector2 in poly:
			centroidXZ += pt
		centroidXZ /= float(poly.size())
		var anchorPos: Vector3 = Vector3(centerXZ.x, deckY, centerXZ.y)
		var mesh: ArrayMesh = buildFadedPillarMesh(poly, centerXZ, centroidXZ, hasDiagClip, diagNormal, diagWorldOffset, isStatic, k == 5)
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter(&"uMode", WEMShared.CULLBACK_FADED_PILLAR)
		mat.set_shader_parameter(&"uHalfExtents", halfExtents)
		if hasDiagClip:
			mat.set_shader_parameter(&"uDiagClip", Vector4(diagNormal.x, diagNormal.y, diagWorldOffset - centerXZ.dot(diagNormal), 1.0))
		else:
			mat.set_shader_parameter(&"uDiagClip", Vector4(0.0, 0.0, 0.0, 0.0))
		var view: MeshInstance3D = MeshInstance3D.new()
		view.name = "FadedPillar_%02d" % k
		view.mesh = mesh
		view.material_override = mat
		view.position = anchorPos
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.visibility_range_end = 182.0
		add_child(view)
		var topWorldFaces: PackedVector3Array = PackedVector3Array()
		var cWorld: Vector3 = Vector3(centroidXZ.x, deckY, centroidXZ.y)
		for i: int in range(poly.size()):
			var pA: Vector2 = poly[i]
			var pB: Vector2 = poly[(i + 1) % poly.size()]
			var tri: PackedVector3Array = PackedVector3Array([cWorld, Vector3(pA.x, deckY, pA.y), Vector3(pB.x, deckY, pB.y)])
			topWorldFaces.append_array(tri)
			level.registerFloorSurface(tri)
			topTriangles += 1
		var collider: CollisionShape3D = addFaces(level.floorBody, topWorldFaces)
		level.floorMeshPairs.append({"view": view, "collider": collider, "start": t0, "end": t1, "style": "faded-pillar"})
		var lockT: float = landT - 0.52
		fadedPillars.append({
			"index": k,
			"view": view,
			"material": mat,
			"anchor": anchorPos,
			"isStatic": isStatic,
			"riseStart": lockT - 0.78,
			"lockTime": lockT,
			"landTime": landT,
			"exitTime": exitT,
			"isExecHero": (k == 5),
			"isExecPre": (k == 4),
			"lastY": 9999.0,
			"lastVis": true,
		})

func updateFadedPillars(time: float, beat: float) -> void:
	if fadedPillars.is_empty():
		return
	var sideFaded: int = -1 if time < 61.0 else (1 if time > 77.5 else 0)
	if sideFaded != 0 and sideFaded == fadedSettledSide:
		return
	var inWindow: bool = time >= 62.5 and time <= 76.5
	for entry: Dictionary in fadedPillars:
		var view: MeshInstance3D = entry["view"] as MeshInstance3D
		if not is_instance_valid(view):
			continue
		var isStatic: bool = bool(entry["isStatic"])
		var anchor: Vector3 = entry["anchor"] as Vector3
		var riseStart: float = float(entry["riseStart"])
		var lockT: float = float(entry["lockTime"])
		var landT: float = float(entry["landTime"])
		var exitT: float = float(entry["exitTime"])
		var yOff: float = 0.0
		var vis: bool = true
		var riseProg: float = 1.0
		if not isStatic:
			if time < riseStart - 0.04:
				vis = false
				yOff = -FADED_PILLAR_RISE_DROP
				riseProg = 0.0
			elif time < lockT:
				var u: float = clampf((time - riseStart) / maxf(0.01, lockT - riseStart), 0.0, 1.0)
				var rem: float = 1.0 - u
				riseProg = 1.0 - rem * rem * rem
				yOff = -FADED_PILLAR_RISE_DROP * (1.0 - riseProg)
				vis = true
			else:
				yOff = 0.0
				riseProg = 1.0
				vis = true
		var targetY: float = anchor.y + yOff
		var lastY: float = float(entry["lastY"])
		var lastVis: bool = bool(entry["lastVis"])
		if absf(targetY - lastY) > 0.0001 or vis != lastVis:
			view.position = Vector3(anchor.x, targetY, anchor.z)
			view.visible = vis
			entry["lastY"] = targetY
			entry["lastVis"] = vis
		if not inWindow or not vis:
			continue
		var mat: ShaderMaterial = entry["material"] as ShaderMaterial
		var lockFlash: float = 0.0 if isStatic else exp(-pow((time - lockT) / 0.14, 2.0)) * riseProg
		var passGlow: float = smoothstep(landT - 0.16, landT + 0.02, time) * (1.0 - smoothstep(exitT + 0.06, exitT + 0.34, time))
		var execSurge: float = 0.0
		if bool(entry["isExecHero"]):
			execSurge = smoothstep(69.18, 69.42, time) * (1.0 - smoothstep(69.72, 70.18, time))
		elif bool(entry["isExecPre"]):
			execSurge = smoothstep(69.05, 69.30, time) * (1.0 - smoothstep(69.52, 69.85, time)) * 0.55
		mat.set_shader_parameter(&"uLockFlash", lockFlash)
		mat.set_shader_parameter(&"uPassGlow", passGlow)
		mat.set_shader_parameter(&"uExecSurge", execSurge)
		mat.set_shader_parameter(&"uBeatPulse", beat)
		mat.set_shader_parameter(&"uRiseProg", riseProg)
	fadedSettledSide = sideFaded
