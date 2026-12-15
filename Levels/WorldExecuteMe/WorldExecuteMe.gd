extends Node3D

const CHART_PATH: String = "res://Levels/WorldExecuteMe/chart.json"
const CROWN_CHECKPOINT_SCENE: PackedScene = preload("res://#Template/CrownCheckPoint.tscn")
const SKY_SHADER: Shader = preload("res://Levels/WorldExecuteMe/MVSky.gdshader")
const JumpPadVisual = preload("res://Levels/WorldExecuteMe/JumpPadVisual.gd")
const CliffEdgeFunnel = preload("res://Levels/WorldExecuteMe/CliffEdgeFunnel.gd")
const START: Vector3 = Vector3(2.0, 10.0, 0.0)
const SPEED: float = 14.0
const INTRO_SECONDS: float = 2.6
const CONTINUE_REWIND_SECONDS: float = 1.0
const BEAT_SECONDS: float = 0.46153846
const HALF_BAR_SECONDS: float = 0.92307692
const BAR_SECONDS: float = 1.84615384
const BEAT_OFFSET: float = 0.213
const RIM_SURFACE_OFFSET: float = 0.015
const RIM_WIDTH: float = 0.16
const ISLAND_HOP_TURN_BUFFER_SEC: float = 0.060
const PILLAR_HOP_TURN_BUFFER_SEC: float = 0.085
const ALONE_HOP_TURN_BUFFER_SEC: float = 0.085
const AIRBORNE_EVENT_SPECS: Array[Dictionary] = [
	{"id": "E01", "kind": "drop", "start": 14.05, "end": 15.55, "startY": 10.00, "endY": 0.20, "apexLift": 0.00, "padHalfWidth": 2.35, "showJumpArrow": true, "padStyle": "cliff_edge", "scenicTag": "circuit_shaft"},
	{"id": "E02", "kind": "micro_hop", "start": 38.25, "end": 38.72, "startY": 0.20, "endY": 1.80, "apexLift": 0.55, "padHalfWidth": 1.95, "showJumpArrow": false, "padStyle": "square_pad", "scenicTag": "sine_overpass"},
	{"id": "E03", "kind": "drop", "start": 57.35, "end": 58.65, "startY": 1.80, "endY": -3.20, "apexLift": 0.00, "padHalfWidth": 2.40, "showJumpArrow": true, "padStyle": "cliff_edge", "scenicTag": "deeply_waterfall_shaft"},
	{"id": "E03_P1", "kind": "pillar_hop", "start": 67.4725, "end": 67.5545, "startY": -3.20, "endY": -3.20, "apexLift": 0.24, "padHalfWidth": 1.56, "showJumpArrow": false, "padStyle": "pillar_edge", "scenicTag": "faded_pillar_01"},
	{"id": "E03_P2", "kind": "pillar_hop", "start": 67.9220, "end": 67.9980, "startY": -3.20, "endY": -3.20, "apexLift": 0.24, "padHalfWidth": 1.56, "showJumpArrow": false, "padStyle": "pillar_edge", "scenicTag": "faded_pillar_02"},
	{"id": "E03_P3", "kind": "pillar_hop", "start": 68.3765, "end": 68.4585, "startY": -3.20, "endY": -3.20, "apexLift": 0.24, "padHalfWidth": 1.56, "showJumpArrow": false, "padStyle": "pillar_edge", "scenicTag": "faded_pillar_03"},
	{"id": "E03_P4", "kind": "pillar_hop", "start": 68.8515, "end": 68.9335, "startY": -3.20, "endY": -3.20, "apexLift": 0.24, "padHalfWidth": 1.56, "showJumpArrow": false, "padStyle": "pillar_edge", "scenicTag": "faded_pillar_04"},
	{"id": "E03_P5", "kind": "pillar_hop", "start": 69.3015, "end": 69.3835, "startY": -3.20, "endY": -3.20, "apexLift": 0.24, "padHalfWidth": 1.56, "showJumpArrow": false, "padStyle": "pillar_edge", "scenicTag": "faded_pillar_05"},
	{"id": "E03_P6", "kind": "pillar_hop", "start": 69.7510, "end": 69.8330, "startY": -3.20, "endY": -3.20, "apexLift": 0.24, "padHalfWidth": 1.56, "showJumpArrow": false, "padStyle": "pillar_edge", "scenicTag": "faded_pillar_06"},
	{"id": "E04A", "kind": "drop", "start": 73.40, "end": 75.58, "startY": -3.20, "endY": -11.60, "apexLift": 0.00, "padHalfWidth": 2.35, "showJumpArrow": true, "padStyle": "cliff_edge", "scenicTag": "garden_drop_1"},
	{"id": "E04B", "kind": "drop", "start": 79.90, "end": 81.12, "startY": -11.60, "endY": -15.00, "apexLift": 0.00, "padHalfWidth": 1.80, "showJumpArrow": true, "padStyle": "cliff_edge", "scenicTag": "garden_drop_2"},
	{"id": "E04C", "kind": "drop", "start": 81.74, "end": 82.96, "startY": -15.00, "endY": -18.40, "apexLift": 0.00, "padHalfWidth": 1.80, "showJumpArrow": true, "padStyle": "cliff_edge", "scenicTag": "garden_drop_3"},
	{"id": "E04D", "kind": "ascent", "start": 87.40, "end": 88.66, "startY": -18.40, "endY": 3.00, "apexLift": 1.00, "padHalfWidth": 2.40, "showJumpArrow": false, "padStyle": "square_pad", "scenicTag": "garden_skylight"},
	{"id": "E05", "kind": "drop", "start": 101.40, "end": 103.42, "startY": 3.00, "endY": -8.00, "apexLift": 0.00, "padHalfWidth": 1.88, "showJumpArrow": true, "padStyle": "cliff_edge", "scenicTag": "trance_vortex_shaft"},
	{"id": "E06", "kind": "ascent", "start": 125.70, "end": 126.70, "startY": -8.00, "endY": -1.50, "apexLift": 1.10, "padHalfWidth": 2.40, "showJumpArrow": false, "padStyle": "square_pad", "scenicTag": "god_rift"},
	{"id": "E07", "kind": "soaring_leap", "start": 134.55, "end": 136.45, "startY": -1.50, "endY": -7.00, "apexLift": 1.05, "padHalfWidth": 2.40, "showJumpArrow": false, "padStyle": "square_pad", "scenicTag": "c4_canyon_plunge"},
	{"id": "E08", "kind": "soaring_leap", "start": 137.85, "end": 139.65, "startY": -7.00, "endY": -1.80, "apexLift": 1.85, "padHalfWidth": 2.40, "showJumpArrow": false, "padStyle": "square_pad", "scenicTag": "c4_canyon_ascent"},
	{"id": "E09", "kind": "micro_hop", "start": 141.602, "end": 142.005, "startY": -1.80, "endY": -0.10, "apexLift": 0.50, "padHalfWidth": 1.90, "showJumpArrow": false, "padStyle": "square_pad", "scenicTag": "processor_step_1"},
	{"id": "E10", "kind": "micro_hop", "start": 143.465, "end": 143.875, "startY": -0.10, "endY": 1.60, "apexLift": 0.50, "padHalfWidth": 1.90, "showJumpArrow": false, "padStyle": "square_pad", "scenicTag": "processor_step_2"},
	{"id": "E11", "kind": "soaring_leap", "start": 144.22, "end": 146.82, "startY": 1.60, "endY": 3.25, "apexLift": 7.20, "padHalfWidth": 2.35, "showJumpArrow": true, "padStyle": "square_pad", "scenicTag": "cloud_cruise_to_execution"},
	{"id": "E12_01", "kind": "island_hop", "start": 148.644, "end": 148.772, "startY": 3.25, "endY": 3.10, "apexLift": 0.00, "padHalfWidth": 1.36, "showJumpArrow": false, "padStyle": "direct_drop", "scenicTag": "exec_island_01"},
	{"id": "E12_02", "kind": "island_hop", "start": 149.543, "end": 149.678, "startY": 3.10, "endY": 2.95, "apexLift": 0.00, "padHalfWidth": 1.36, "showJumpArrow": false, "padStyle": "direct_drop", "scenicTag": "exec_island_02"},
	{"id": "E12_03", "kind": "island_hop", "start": 150.474, "end": 150.627, "startY": 2.95, "endY": 2.80, "apexLift": 0.00, "padHalfWidth": 1.36, "showJumpArrow": false, "padStyle": "direct_drop", "scenicTag": "exec_island_03"},
	{"id": "E12_04", "kind": "island_hop", "start": 151.394, "end": 151.549, "startY": 2.80, "endY": 2.65, "apexLift": 0.00, "padHalfWidth": 1.36, "showJumpArrow": false, "padStyle": "direct_drop", "scenicTag": "exec_island_04"},
	{"id": "E12_05", "kind": "island_hop", "start": 152.329, "end": 152.472, "startY": 2.65, "endY": 2.50, "apexLift": 0.00, "padHalfWidth": 1.36, "showJumpArrow": false, "padStyle": "direct_drop", "scenicTag": "exec_island_05"},
	{"id": "E12_06", "kind": "island_hop", "start": 153.246, "end": 153.389, "startY": 2.50, "endY": 2.35, "apexLift": 0.00, "padHalfWidth": 1.36, "showJumpArrow": false, "padStyle": "direct_drop", "scenicTag": "exec_island_06"},
	{"id": "E12_07", "kind": "island_hop", "start": 154.164, "end": 154.319, "startY": 2.35, "endY": 2.20, "apexLift": 0.00, "padHalfWidth": 1.36, "showJumpArrow": false, "padStyle": "direct_drop", "scenicTag": "exec_island_07"},
	{"id": "E12_08", "kind": "island_hop", "start": 155.070, "end": 155.247, "startY": 2.20, "endY": 2.05, "apexLift": 0.00, "padHalfWidth": 1.36, "showJumpArrow": false, "padStyle": "direct_drop", "scenicTag": "exec_island_08"},
	{"id": "E12_09", "kind": "island_hop", "start": 156.039, "end": 156.181, "startY": 2.05, "endY": 1.90, "apexLift": 0.00, "padHalfWidth": 1.36, "showJumpArrow": false, "padStyle": "direct_drop", "scenicTag": "exec_island_09"},
	{"id": "E12_10", "kind": "island_hop", "start": 156.964, "end": 157.113, "startY": 1.90, "endY": 1.75, "apexLift": 0.00, "padHalfWidth": 1.36, "showJumpArrow": false, "padStyle": "direct_drop", "scenicTag": "exec_island_10"},
	{"id": "E12_11", "kind": "island_hop", "start": 157.877, "end": 158.009, "startY": 1.75, "endY": 1.60, "apexLift": 0.00, "padHalfWidth": 1.36, "showJumpArrow": false, "padStyle": "direct_drop", "scenicTag": "exec_island_11"},
	{"id": "E13", "kind": "drop", "start": 175.82, "end": 177.30, "startY": 1.60, "endY": -1.50, "apexLift": 0.00, "padHalfWidth": 2.45, "showJumpArrow": true, "padStyle": "cliff_edge", "scenicTag": "void_night_plunge"},
	{"id": "F6", "kind": "alone_hop", "start": 188.645, "end": 188.875, "startY": -1.50, "endY": -1.95, "apexLift": 0.00, "padHalfWidth": 1.36, "showJumpArrow": false, "padStyle": "alone_edge", "scenicTag": "alone_island_06"},
	{"id": "F7", "kind": "alone_hop", "start": 190.490, "end": 190.720, "startY": -1.95, "endY": -2.40, "apexLift": 0.00, "padHalfWidth": 1.36, "showJumpArrow": false, "padStyle": "alone_edge", "scenicTag": "alone_island_07"},
	{"id": "F8", "kind": "alone_hop", "start": 190.955, "end": 191.188, "startY": -2.40, "endY": -2.85, "apexLift": 0.00, "padHalfWidth": 1.36, "showJumpArrow": false, "padStyle": "alone_edge", "scenicTag": "alone_island_08"},
]
const DISPLAY_SETTINGS_PATH: String = "user://settings.cfg"
const DISPLAY_SECTION: String = "display"
const LANDSCAPE_SCALE_SIZE: Vector2i = Vector2i(1600, 900)
const COMPACT_SCALE_SIZE: Vector2i = Vector2i(1200, 900)
const PORTRAIT_SCALE_SIZE: Vector2i = Vector2i(900, 1600)
const LAYOUT_PORTRAIT: int = 0
const LAYOUT_COMPACT: int = 1
const LAYOUT_WIDESCREEN: int = 2
const CHAPTERS: Array[String] = ["01 / 通电与初始化", "02 / 几何的世界", "03 / 连接与共振", "04 / 赋予生命", "05 / 留在隔离中", "06 / 执行计数", "07 / 循环与束缚", "08 / 爱的表达式"]
const STAGE_STARTS: Array[float] = [0.0, 24.213, 48.213, 75.9053077, 103.5976154, 131.2899231, 162.72, 184.8283846]
const HEIGHTS: Array[float] = [0.0, 3.0, 8.0, 4.0, 12.0, 6.0, 15.0, 3.0, 8.0]
const PALETTE: Array[Color] = [Color("86b87d"), Color("71bdc4"), Color("c3a677"), Color("d69073"), Color("a59ccc"), Color("a3c4d9"), Color("e61e32"), Color("d9b761")]
const SPINE_DIR: Vector3 = Vector3(0.70710678, 0.0, 0.70710678)
const CAMERA_PERSPECTIVE_WINDOWS: Array[Dictionary] = [
	{"id": "C1", "start": 18.20, "end": 28.40, "mode": "front_reverse", "yaw": 225.0, "pitch": 48.0, "dist": 19.5, "leadStart": 10.8, "leadEnd": 5.2, "blend": 2.0},
	{"id": "C2", "start": 30.50, "end": 37.10, "mode": "top_blueprint", "yaw": 45.0, "pitch": 68.0, "dist": 11.2, "leadStart": 6.5, "leadEnd": 6.5, "blend": 1.6},
	{"id": "C3", "start": 50.45, "end": 56.40, "mode": "side_profile_left", "yaw": 16.0, "pitch": 29.0, "dist": 23.5, "leadStart": 6.8, "leadEnd": 6.8, "blend": 1.6},
	{"id": "C4", "start": 133.10, "end": 140.80, "mode": "side_profile_right", "yaw": 74.0, "pitch": 27.0, "dist": 24.5, "leadStart": 7.2, "leadEnd": 7.2, "blend": 1.8},
	{"id": "C4_ORBIT", "start": 147.85, "end": 158.55, "mode": "orbit_360", "yaw": 50.0, "pitch": 34.0, "dist": 22.5, "leadStart": 6.2, "leadEnd": 6.2, "blendIn": 1.75, "blendOut": 0.45, "blend": 1.75},
	{"id": "C5", "start": 193.55, "end": 203.20, "mode": "front_reverse", "yaw": 225.0, "pitch": 47.0, "dist": 20.0, "leadStart": 11.0, "leadEnd": 5.4, "blend": 1.90},
]

@onready var player: Player = $BasicOBJ_Group/Player
@onready var camera: Camera3D = $BasicOBJ_Group/Camera3D
@onready var hud: Control = $HUD/TerminalHUD
@onready var road: Node3D = $Road
@onready var levelUI: LevelUI = $LevelUILayer/LevelUI

var chart: Dictionary = {}
var chartPath: String = CHART_PATH
var turns: PackedFloat64Array = []
var points: PackedVector3Array = []
var segmentVelocities: PackedVector3Array = []
var segmentHalfWidths: PackedFloat64Array = []
var vocalEnvelope: PackedFloat32Array = PackedFloat32Array()
var worldArt: Node3D
var mvData: Dictionary = {}
var mvDetails: Node3D
var mvDirection: Node
var trackDesign: RefCounted
var mvGameplay: Node3D
var mvStory: Node3D
var mvArchitecture: Node3D
var duration: float = 206.08
var nextTurn: int = 0
var automatic: bool = false
var running: bool = false
var finished: bool = false
var counting: bool = false
var countdown: float = 0.0
var paused: bool = false
var awaitingReviveStart: bool = false
var reviveSongTime: float = 0.0
var runGeneration: int = 0
var songTime: float = 0.0
var audioEnded: bool = false
var audioEndTick: int = 0
var pauseTick: int = 0
var offsetMs: int = 0
var errorTotal: float = 0.0
var manualTapCount: int = 0
var gemCount: int = 0
var crownCount: int = 0
var routeSections: Array[Dictionary] = []
var airborneEvents: Array[Dictionary] = []
var airborneStarts: PackedFloat64Array = []
var airborneEnds: PackedFloat64Array = []
var airborneGapStarts: PackedFloat64Array = []
var airborneGapEnds: PackedFloat64Array = []
var airbornePadStarts: PackedFloat64Array = []
var airbornePadEnds: PackedFloat64Array = []
var airbornePadWidths: PackedFloat64Array = []
var airborneTapers: PackedFloat64Array = []
var airborneTaperIns: PackedFloat64Array = []
var airborneTaperOuts: PackedFloat64Array = []
var airborneApexes: PackedFloat64Array = []
var crownExclusions: Array[Dictionary] = []
var jumpWindows: Array[Dictionary] = []
var jumpPads: Array[BaseTrigger] = []
var jumpPadVisuals: Dictionary[int, JumpPadVisual] = {}
var dropDeckCliffVisual: Node3D
var dropDeckCliffBaseY: float = 0.0
var cliffEdgeFunnel: Node3D
var jumpComponents: Array[Node] = []
var jumpRecords: Array[Dictionary] = []
var activeJump: int = -1
var activeJumpVy: float = 0.0
var bufferedIslandTurnTime: float = -1.0
var mvDirectionAcceptsRhythm: bool = false
var mvStoryAcceptsRhythm: bool = false
var mvArchAcceptsRhythm: bool = false
var lastRhythmState: Dictionary = {}
var lastGroundedSongTime: float = 0.0
var collectibles: Array[Node] = []
var crownCheckpoints: Array[CrownCheckpoint] = []
var previousPlayerPosition: Vector3 = START
var manualClock: float = 0.0
var audioClock: float = 0.0
var outputLatencySeconds: float = 0.0
var floorBody: StaticBody3D
var floorSurfaces: Array[PackedVector3Array] = []
var floorSurfaceBounds: PackedFloat32Array = []
var floorSurfaceGrid: Dictionary = {}
var floorSurfaceChunks: Array[Dictionary] = []
var floorMeshPairs: Array[Dictionary] = []
var laneBandTriangleCount: int = 0
var laneEdgeTriangleCount: int = 0
var groundRimSegmentCount: int = 0
var introActive: bool = false
var introElapsed: float = 0.0
var introPauseDuration: float = 0.0
var introAudioStarted: bool = false
var introGlidedSeconds: float = 0.0
var awaitingDelayedAudio: bool = false
var preAudioSongTime: float = 0.0
var introStart: Vector3 = START
var introDirection: Vector3 = Vector3.RIGHT
var introLaneTriangles: int = 0
var introRailCount: int = 0
var barrierBodies: Array[StaticBody3D] = []
var barrierSegmentCount: int = 0
var routeLeaveDeaths: int = 0
var barrierStats: Dictionary = {}
var introCompleted: bool = false
var routeTable: Node3D
var artDirections: Array[Dictionary] = []
var finishObject: Node3D
var percentageLabels: Array[MeshInstance3D] = []
var milestoneTabs: Array[Node3D] = []
var milestoneFades: Array[Dictionary] = []
var milestoneTextSpecCache: Dictionary = {}
var smokeTest: bool = false
var verifyRealtime: bool = false
var realtimeReportPath: String = ""
var realtimeFrames: Dictionary = {}
var previousRenderTick: int = 0
var replayCaptureIndex: int = 0
var replayCaptureThreads: Array[Thread] = []
var replayCaptureTimes: Array[float] = [7.6, 21.0, 33.6, 42.0, 53.9, 55.0, 61.8, 76.0, 79.6, 86.7, 94.5, 96.0, 106.4, 114.4, 120.8, 129.0, 143.0, 159.21, 159.68, 160.10, 160.53, 161.00, 161.45, 162.0, 171.6, 181.2, 187.0, 199.0, 206.0]
var capturePath: String = ""
var captureTime: float = 0.0
var captureDone: bool = false
var captureFrameTimes: PackedFloat64Array = []
var currentChapter: int = -1
var manualExpectedTurn: int = 0
var manualOnBeatAssist: bool = false
var tailAlignSeq: int = 0
var voidMaterializePairs: Array[Dictionary] = []
var roadPerformPairs: Array[Dictionary] = []
var tailRibbonAligner: Node
var tailBatchMM: MultiMeshInstance3D = null
var tailBatchCount: int = 0
var tailBatchKnownChildren: int = 0
var tailBatchPrevLineBody: RigidBody3D = null
var tailBatchEntries: Array[Dictionary] = []
var _lastArtDirIdx: int = 0
var sunkenTerraceCount: int = 0
var imageryPlazaCount: int = 0
var autoCompleteCheckbox: CheckBox
var portraitMode: bool = false
var currentLayoutMode: int = LAYOUT_WIDESCREEN
var portraitCheckbox: CheckBox
var pausePortraitCheckbox: CheckBox
var portraitBottomRow2: HBoxContainer
var isApplyingWindowMode: bool = false
var savedLandscapeWindowValid: bool = false
var savedLandscapeWindowMode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_WINDOWED
var savedLandscapeWindowSize: Vector2i = Vector2i(1280, 720)
var savedLandscapeWindowPos: Vector2i = Vector2i.ZERO
var touchPauseButton: Button
var pauseOverlay: Control
var pauseCenterMargin: MarginContainer
var pauseAutoPanel: PanelContainer
var pauseTitleLabel: Label
var pauseSubtitleLabel: Label
var pauseResumeButton: Button
var pauseRetryButton: Button
var pauseContinueSafeButton: Button
var pauseOffsetMinusButton: Button
var pauseOffsetLabel: Label
var pauseOffsetPlusButton: Button
var pauseVolumeMinusButton: Button
var pauseVolumeLabel: Label
var pauseVolumePlusButton: Button
var pauseQualityButton: Button
var pauseToggleRow: HBoxContainer
var pauseHintLabel: Label
var pauseAutoCheckbox: CheckBox
var forceWebProfile: bool = false
var cachedIsMobileWeb: int = -1
var webPerfTelemetryEnabled: bool = false
var webPerfTelemetryTimer: float = 0.0
var webLastGdProcMs: float = 0.0
var idleStartPageSnapped: bool = false
var subjectNodes: Array[Node3D] = []
var subjectStarts: PackedFloat32Array = PackedFloat32Array()
var subjectEnds: PackedFloat32Array = PackedFloat32Array()
var subjectCacheBuilt: bool = false
var webAudioUnlocked: bool = false
var webAudioBridge: Variant = null
var webMusicStreamId: String = ""
var webPrewarmRig: Node3D
var webPrewarmOmniLight: OmniLight3D
var webPrewarmFramesLeft: int = 0
var webShaderPrewarmCompleted: bool = false
var webPrewarmSeenShaders: Dictionary = {}
var webPrewarmSeenStd: Dictionary = {}
var webPrewarmQueue: Array[Dictionary] = []
var webPrewarmBatches: Array[Dictionary] = []
var webPrewarmBatchIndex: int = 0
var webPrewarmTotalBatches: int = 0
var webPrewarmBatchContainer: Node3D = null
var webPrewarmMesh: ArrayMesh = null
var webPrewarmActiveNode: Node3D = null
var webPrewarmActiveNeedsOmniOff: bool = false
var webPrewarmPostPending: bool = false
var webPrewarmPostFrames: int = 0
var webPrewarmCooldown: int = 0
var bgBuildStep: int = 0
var bgBuildComplete: bool = true
var bgBuiltJumpCount: int = 0
var bgBuiltDiamondCount: int = 0
var bgStartFramesWaited: int = 0
var bgJumpGlowTex: GradientTexture2D = null
var bgPendingStoryScript: Script = null
var lastScreenTouchTurnUsec: int = -1000000
var lastPauseButtonUsec: int = -1000000
var lastStartPageUiClickUsec: int = -1000000
var lastShadowFilterQuality: int = -1
var environment: Environment
var skyMaterial: ShaderMaterial
var roadMaterial: ShaderMaterial
var introRoadMaterial: StandardMaterial3D
var plazaMaterial: ShaderMaterial
var currentFloorColor: Color = Color("222c36")
var rimCopingMaterial: StandardMaterial3D
var execIslandBorderMaterial: StandardMaterial3D
var routeInkMaterial: ShaderMaterial
var milestoneMaterial: StandardMaterial3D
var edgeMaterial: StandardMaterial3D
var headMaterial: StandardMaterial3D
var contactShadowMaterial: StandardMaterial3D
var playerLight: OmniLight3D
var completeGlideTween: Tween
var completePowerOff: float = 0.0
var endingSequenceActive: bool = false
var finishBlackoutLayer: CanvasLayer
var finishBlackoutRect: ColorRect
var finishBlackoutLabel: Label
var suppressReviveCallback: bool = false
var cameraTarget: Vector3 = START
var cameraOffset: Vector3 = Vector3(-20.0, 17.5, -20.0)
var chartStudio: CanvasLayer
var startPageStudioButton: Button
var studioGhostRibbon: MeshInstance3D
var studioGhostMaterial: StandardMaterial3D
var studioGhostDirty: bool = false
var studioPreviewTurns: PackedFloat64Array = []
var studioPreviewPoints: PackedVector3Array = []
var studioPreviewVelocities: PackedVector3Array = []
var studioSegmentPlaytestActive: bool = false
var isExitingStudio: bool = false
var lastStudioToggleUsec: int = -1000000
var startPageDismissing: bool = false
var uiTransitionGeneration: int = 0
var lastFailSongTime: float = 0.0
var canContinueFromFailure: bool = false
var normalContinueButton: Button
var reviveContinueButton: Button
var resultModeLabel: Label
var resultCrownLabel: Label
var usedAutoComplete: bool = false
var usedContinue: bool = false
var usedCheckpoint: bool = false
var demoPlayer: CanvasLayer
var startPageDemoButton: Button
var demoModeActive: bool = false
var demoPaused: bool = false
var demoScrubbing: bool = false
var demoAtEnd: bool = false
var demoPreEnterAuto: bool = false
var demoTrailMesh: MeshInstance3D
var demoTrailAnchorTime: float = -1.0

class DropTriggerBehavior extends Node:
	func trigger(_other: Node3D) -> bool:
		return true

class TailRibbonAligner extends Node:
	var level: Node3D

	func _init() -> void:
		name = "TailRibbonAligner"
		process_priority = 2
		process_mode = Node.PROCESS_MODE_PAUSABLE

	func _process(_delta: float) -> void:
		if is_instance_valid(level):
			level.call("alignTailRibbon")

func _ready() -> void:
	process_priority = -1
	process_mode = Node.PROCESS_MODE_ALWAYS
	$HUD.process_mode = Node.PROCESS_MODE_ALWAYS
	$LevelUILayer.process_mode = Node.PROCESS_MODE_ALWAYS
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	road.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.set_process_input(false)
	player.Speed = SPEED
	player.levelData.speed = SPEED
	player.sceneCamera = camera
	player.sceneLight = $BasicOBJ_Group/DirectionalLight3D
	player.axis_lock_linear_x = true
	player.axis_lock_linear_z = true
	player.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	player.linear_damp = 0.0
	player.OnTurn.connect(onTurn)
	player.getEvents().onGameOver.connect(onPlayerDied)
	LevelManager.add_revive_listener(onRevive)

	# Unify latency offset with #Template SetLatency (migrating legacy world_execute.cfg if present)
	offsetMs = roundi(player.musicDelay * 1000.0)
	if offsetMs == 0 and FileAccess.file_exists("user://world_execute.cfg"):
		var legacyCfg: ConfigFile = ConfigFile.new()
		if legacyCfg.load("user://world_execute.cfg") == OK:
			var legacyOffset: int = int(legacyCfg.get_value("audio", "offset_ms", 0))
			if legacyOffset != 0:
				offsetMs = legacyOffset
				player.musicDelay = float(offsetMs) / 1000.0
				SetLatency.save_settings(player.musicDelay, player.musicVolume)

	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var engineArguments: PackedStringArray = OS.get_cmdline_args()
	var cliPortrait: bool = ("--portrait" in arguments) or ("--portrait" in engineArguments)
	var cliLandscape: bool = ("--landscape" in arguments) or ("--landscape" in engineArguments)
	verifyRealtime = "--verify-realtime" in arguments
	automatic = "--autoplay" in arguments or verifyRealtime
	if get_tree().has_meta("worldExecuteAuto"):
		automatic = bool(get_tree().get_meta("worldExecuteAuto"))
		get_tree().remove_meta("worldExecuteAuto")
	smokeTest = "--smoke-test" in arguments
	for argument: String in arguments:
		if argument.begins_with("--chart="):
			chartPath = argument.trim_prefix("--chart=")
		if argument.begins_with("--verify-report="):
			realtimeReportPath = argument.trim_prefix("--verify-report=")
		if argument.begins_with("--capture="):
			capturePath = argument.trim_prefix("--capture=")
		if argument == "--web-profile":
			forceWebProfile = true
		if argument.begins_with("--capture-time="):
			captureTime = argument.trim_prefix("--capture-time=").to_float()

	if OS.has_feature("web"):
		webPerfTelemetryEnabled = bool(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('fps') === '1'", true))
	var nonDesktop: bool = isNonDesktopPlatform()
	if nonDesktop:
		portraitMode = currentViewportAspect() < 0.85
	elif cliPortrait:
		portraitMode = true
	elif cliLandscape:
		portraitMode = false
	elif DisplayServer.get_name() == "headless":
		portraitMode = currentViewportAspect() < 0.85
	else:
		portraitMode = currentViewportAspect() < 0.85 or loadPortraitSetting()

	if is_instance_valid(get_tree().root) and not get_tree().root.size_changed.is_connected(onRootViewportSizeChanged):
		get_tree().root.size_changed.connect(onRootViewportSizeChanged)

	syncDebugOverlayVisibility()
	var settings: ConfigFile = ConfigFile.new()
	settings.load(GraphicsQuality.SETTINGS_PATH)
	if isWebProfileActive():
		var migratedV: int = int(settings.get_value(GraphicsQuality.SECTION, "web_perf_profile_v", 0))
		if forceWebProfile or migratedV < 6:
			GraphicsQuality.qualityLevel = 1
			GraphicsQuality.antiAliasLevel = 0
			GraphicsQuality.shadowsEnabled = true
			GraphicsQuality.postProcessEnabled = true
			if not forceWebProfile:
				settings.set_value(GraphicsQuality.SECTION, "web_perf_profile_v", 6)
				settings.set_value(GraphicsQuality.SECTION, "quality_level", GraphicsQuality.qualityLevel)
				settings.set_value(GraphicsQuality.SECTION, "antialiasing_level", GraphicsQuality.antiAliasLevel)
				settings.set_value(GraphicsQuality.SECTION, "shadows_enabled", GraphicsQuality.shadowsEnabled)
				settings.set_value(GraphicsQuality.SECTION, "post_process_enabled", GraphicsQuality.postProcessEnabled)
				settings.save(GraphicsQuality.SETTINGS_PATH)
	else:
		if not settings.has_section_key(GraphicsQuality.SECTION, "antialiasing_level"):
			GraphicsQuality.antiAliasLevel = 2
	wireTemplateStartPage()
	wireTemplateLevelUI()
	buildPauseAutoToggle()
	if portraitMode:
		var shouldResizeAtStartup: bool = (not nonDesktop) and DisplayServer.get_name() != "headless" and (cliPortrait or currentViewportAspect() >= 0.92)
		setPortraitModeEnabled(true, shouldResizeAtStartup, cliPortrait)
	else:
		applyViewportOrientationLayout(false)
		syncPortraitControls()
	hud.playRequested.connect(onPlayRequested)
	hud.autoRequested.connect(onAutoRequested)

	if not loadChart():
		hud.showMessage("CHART REQUIRED", "Run tools/prepare_world_execute.py first.\nThe official timing template contains no turns.", "RELOAD")
		if smokeTest:
			get_tree().quit(1)
		set_process(false)
		return

	setupWorld()
	var cliStudio: bool = ("--studio" in arguments) or ("--studio" in engineArguments)
	var cliDemo: bool = ("--demo" in arguments) or ("--demo" in engineArguments)
	var needImmediateFullWorld: bool = (not isWebProfileActive()) or automatic or smokeTest or verifyRealtime or cliStudio or cliDemo or (not capturePath.is_empty())
	if needImmediateFullWorld:
		buildRoute()
	else:
		# Interactive Web: build Chapter 1 opening synchronously so StartPage appears fast,
		# then finish Chapters 2-8 + shader prewarm smoothly on StartPage BEFORE gameplay begins.
		beginIncrementalBuildRoute()
	player.global_position = START
	PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, player.global_transform)
	previousPlayerPosition = START
	tailRibbonAligner = TailRibbonAligner.new()
	tailRibbonAligner.set("level", self)
	add_child(tailRibbonAligner)
	ensureTailBatchMM()
	if isWebProfileActive():
		prewarmWebAudioSamples()
		if bgBuildComplete:
			startWebShaderPrewarm()
	if hud and is_instance_valid(hud.chapterBanner):
		hud.chapterBanner.visible = false
		hud.chapterBanner.modulate.a = 0.0
	snapCameraAndLookTo(0.0)

	if cliStudio:
		call_deferred("onStartPageStudioPressed")
	elif cliDemo:
		call_deferred("onStartPageDemoPressed")
	elif automatic or smokeTest:
		dismissStartPageImmediate()
		call_deferred("requestStart", true)
	if smokeTest or verifyRealtime:
		print("CHART_OK turns=%d duration=%.3f audio=%s" % [turns.size(), duration, player.levelData.levelAudioClip != null])

func syncDebugOverlayVisibility() -> void:
	if not player:
		return
	var overlay: DebugOverlay = player.get_node_or_null("DebugOverlay") as DebugOverlay
	if not overlay or overlay.imgui == null:
		return
	var layoutCallable: Callable = Callable(overlay, "_onImguiLayout")
	if player.debug:
		if not overlay.imgui.is_connected("imgui_layout", layoutCallable):
			overlay.imgui.connect("imgui_layout", layoutCallable)
	else:
		if overlay.imgui.is_connected("imgui_layout", layoutCallable):
			overlay.imgui.disconnect("imgui_layout", layoutCallable)

func loadPortraitSetting() -> bool:
	var config: ConfigFile = ConfigFile.new()
	if config.load(DISPLAY_SETTINGS_PATH) != OK:
		return false
	return bool(config.get_value(DISPLAY_SECTION, "portrait_mode", false))

func savePortraitSetting(enabled: bool) -> void:
	var config: ConfigFile = ConfigFile.new()
	config.load(DISPLAY_SETTINGS_PATH)
	config.set_value(DISPLAY_SECTION, "portrait_mode", enabled)
	config.save(DISPLAY_SETTINGS_PATH)

func isNonDesktopPlatform() -> bool:
	return OS.has_feature("web") or OS.has_feature("android") or OS.has_feature("ios")

func currentViewportAspect() -> float:
	if is_inside_tree() and is_instance_valid(get_tree().root):
		var winSize: Vector2i = get_tree().root.size
		if winSize.x > 1 and winSize.y > 1:
			return float(winSize.x) / float(winSize.y)
	var vpSize: Vector2 = Vector2(get_viewport().get_visible_rect().size)
	if vpSize.y <= 1.0:
		return 16.0 / 9.0
	return vpSize.x / vpSize.y

func resolveLayoutBreakpoint(forcePortrait: bool = false) -> int:
	var aspect: float = currentViewportAspect()
	if forcePortrait or aspect < 0.85:
		return LAYOUT_PORTRAIT
	if aspect <= 1.45:
		return LAYOUT_COMPACT
	return LAYOUT_WIDESCREEN

func portraitBlendWeight() -> float:
	return clampf((1.15 - currentViewportAspect()) / 0.55, 0.0, 1.0)

func extraNarrowPortraitScale() -> float:
	var aspect: float = currentViewportAspect()
	if aspect >= 0.5625:
		return 1.0
	return clampf(sqrt(0.5625 / maxf(aspect, 0.38)), 1.0, 1.24)

func computeSafeAreaInsets() -> Vector4:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return Vector4.ZERO
	var safeArea: Rect2i = DisplayServer.get_display_safe_area()
	if safeArea.size.x <= 0 or safeArea.size.y <= 0:
		return Vector4.ZERO
	var winSize: Vector2i = DisplayServer.window_get_size()
	if winSize.x <= 1 or winSize.y <= 1:
		return Vector4.ZERO
	var nonDesktop: bool = isNonDesktopPlatform()
	if not nonDesktop:
		var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
		if not isWindowMaximizedOrFullscreen(mode):
			return Vector4.ZERO
	var winPos: Vector2i = Vector2i.ZERO if nonDesktop else DisplayServer.window_get_position()
	var winRect: Rect2i = Rect2i(winPos, winSize)
	var leftPx: float = maxf(0.0, float(safeArea.position.x - winRect.position.x))
	var topPx: float = maxf(0.0, float(safeArea.position.y - winRect.position.y))
	var rightPx: float = maxf(0.0, float(winRect.end.x - safeArea.end.x))
	var bottomPx: float = maxf(0.0, float(winRect.end.y - safeArea.end.y))
	var canvasSize: Vector2 = get_viewport().get_visible_rect().size
	if canvasSize.x <= 1.0 or canvasSize.y <= 1.0:
		return Vector4.ZERO
	var scaleX: float = canvasSize.x / float(winSize.x)
	var scaleY: float = canvasSize.y / float(winSize.y)
	return Vector4(
		clampf(leftPx * scaleX, 0.0, canvasSize.x * 0.14),
		clampf(topPx * scaleY, 0.0, canvasSize.y * 0.14),
		clampf(rightPx * scaleX, 0.0, canvasSize.x * 0.14),
		clampf(bottomPx * scaleY, 0.0, canvasSize.y * 0.14)
	)

func getStartPageHintText() -> String:
	if isNonDesktopPlatform():
		return "点击屏幕转向  ·  右上角暂停与校准"
	return "点击或按空格转向  ·  Esc 暂停  ·  R 重试  ·  P 切换横竖屏"

func getStartPromptText() -> String:
	if isNonDesktopPlatform():
		return "点击屏幕开始"
	return "点击或按空格开始"

func wireTemplateStartPage() -> void:
	var startPage: StartPage = player.get_node_or_null("StartPage") as StartPage
	if not startPage:
		return
	startPage.process_mode = Node.PROCESS_MODE_ALWAYS
	var latency: Dictionary = startPage.settingStates["latency"]
	latency.minVal = -INF
	latency.maxVal = INF
	player.musicDelay = float(offsetMs) / 1000.0
	startPage.set_setting("latency", player.musicDelay)
	startPage.set_setting("quality", GraphicsQuality.get_quality_label())
	startPage.set_setting("antialiasing", GraphicsQuality.get_antialiasing_label())
	if is_instance_valid(startPage.shadowCheckbox):
		startPage.shadowCheckbox.set_pressed_no_signal(GraphicsQuality.shadowsEnabled)
	if is_instance_valid(startPage.postCheckbox):
		startPage.postCheckbox.set_pressed_no_signal(GraphicsQuality.postProcessEnabled)
	startPage.autoplayArea.hide()
	startPage.get_node("UIContainer/AutoplayHitTarget").hide()
	var hintLabel: Label = startPage.topBar.get_node("HintLabel") as Label
	hintLabel.text = getStartPageHintText()
	hintLabel.add_theme_font_size_override("font_size", 17)
	hintLabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hintLabel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	startPage.mainPanel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var shade: TextureRect = TextureRect.new()
	shade.name = "OpeningShade"
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var fade: GradientTexture2D = GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.27, 0.60, 1.0])
	fade.gradient.colors = PackedColorArray([Color("050e1af7"), Color("071221d9"), Color("07122110"), Color("03112619")])
	fade.width = 256
	fade.height = 256
	shade.texture = fade
	startPage.mainPanel.add_child(shade)
	var heading: Control = Control.new()
	heading.name = "TrackHeading"
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.draw.connect(drawTrackHeading.bind(heading))
	startPage.mainPanel.add_child(heading)
	var footer: StyleBoxFlat = StyleBoxFlat.new()
	footer.bg_color = Color("061324ec")
	footer.border_color = Color("5996a35c")
	footer.border_width_top = 1
	startPage.bottomBar.add_theme_stylebox_override("panel", footer)
	var prompt: Label = Label.new()
	prompt.name = "StartPrompt"
	prompt.text = getStartPromptText()
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt.add_theme_font_size_override("font_size", 24)
	prompt.add_theme_color_override("font_color", Color("09252e"))
	var promptStyle: StyleBoxFlat = StyleBoxFlat.new()
	promptStyle.bg_color = Color("93efe3")
	promptStyle.set_corner_radius_all(5)
	prompt.add_theme_stylebox_override("normal", promptStyle)
	startPage.mainPanel.add_child(prompt)
	var bottomBar: Panel = startPage.get_node_or_null("UIContainer/BottomBar") as Panel
	var bottomHBox: HBoxContainer = startPage.get_node_or_null("UIContainer/BottomBar/HBox") as HBoxContainer
	if bottomBar and bottomHBox:
		portraitBottomRow2 = bottomBar.get_node_or_null("PortraitBottomRow2") as HBoxContainer
		if portraitBottomRow2 == null:
			portraitBottomRow2 = HBoxContainer.new()
			portraitBottomRow2.name = "PortraitBottomRow2"
			portraitBottomRow2.alignment = BoxContainer.ALIGNMENT_CENTER
			portraitBottomRow2.add_theme_constant_override("separation", 16)
			portraitBottomRow2.visible = false
			bottomBar.add_child(portraitBottomRow2)

		var existingToggle: HBoxContainer = startPage.find_child("AutoCompleteToggle", true, false) as HBoxContainer
		if existingToggle == null:
			var toggleHolder: HBoxContainer = HBoxContainer.new()
			toggleHolder.name = "AutoCompleteToggle"
			toggleHolder.alignment = BoxContainer.ALIGNMENT_CENTER
			toggleHolder.add_theme_constant_override("separation", 6)
			autoCompleteCheckbox = CheckBox.new()
			autoCompleteCheckbox.name = "CheckBox"
			autoCompleteCheckbox.flat = true
			autoCompleteCheckbox.focus_mode = Control.FOCUS_NONE
			autoCompleteCheckbox.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			autoCompleteCheckbox.set_pressed_no_signal(automatic)
			autoCompleteCheckbox.toggled.connect(onAutoCompleteCheckboxToggled)
			toggleHolder.add_child(autoCompleteCheckbox)

			var itemLabel: Label = Label.new()
			itemLabel.name = "ItemLabel"
			itemLabel.text = "自动完成"
			itemLabel.add_theme_font_size_override("font_size", 21)
			itemLabel.add_theme_color_override("font_color", Color.WHITE)
			itemLabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			itemLabel.mouse_filter = Control.MOUSE_FILTER_PASS
			itemLabel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			itemLabel.gui_input.connect(onAutoCompleteLabelInput)
			toggleHolder.add_child(itemLabel)

			bottomHBox.add_child(toggleHolder)
			var guidanceNode: Node = bottomHBox.get_node_or_null("GuidanceToggle")
			if guidanceNode != null:
				bottomHBox.move_child(toggleHolder, guidanceNode.get_index())
		else:
			autoCompleteCheckbox = existingToggle.get_node_or_null("CheckBox") as CheckBox

		var existingPortrait: HBoxContainer = startPage.find_child("PortraitModeToggle", true, false) as HBoxContainer
		if existingPortrait == null:
			var portraitHolder: HBoxContainer = HBoxContainer.new()
			portraitHolder.name = "PortraitModeToggle"
			portraitHolder.alignment = BoxContainer.ALIGNMENT_CENTER
			portraitHolder.add_theme_constant_override("separation", 6)
			portraitCheckbox = CheckBox.new()
			portraitCheckbox.name = "CheckBox"
			portraitCheckbox.flat = true
			portraitCheckbox.focus_mode = Control.FOCUS_NONE
			portraitCheckbox.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			portraitCheckbox.set_pressed_no_signal(portraitMode)
			portraitCheckbox.toggled.connect(onPortraitCheckboxToggled)
			portraitHolder.add_child(portraitCheckbox)

			var portraitLabel: Label = Label.new()
			portraitLabel.name = "ItemLabel"
			portraitLabel.text = "竖屏模式"
			portraitLabel.add_theme_font_size_override("font_size", 21)
			portraitLabel.add_theme_color_override("font_color", Color.WHITE)
			portraitLabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			portraitLabel.mouse_filter = Control.MOUSE_FILTER_PASS
			portraitLabel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			portraitLabel.gui_input.connect(onPortraitLabelInput)
			portraitHolder.add_child(portraitLabel)

			bottomHBox.add_child(portraitHolder)
			var guidanceNode2: Node = bottomHBox.get_node_or_null("GuidanceToggle")
			if guidanceNode2 != null:
				bottomHBox.move_child(portraitHolder, guidanceNode2.get_index())
		else:
			portraitCheckbox = existingPortrait.get_node_or_null("CheckBox") as CheckBox

	var uiRoot: Control = startPage.get_node_or_null("UIContainer") as Control
	if uiRoot != null:
		var existingStudioBtn: Button = uiRoot.get_node_or_null("ChartStudioButton") as Button
		if existingStudioBtn == null:
			startPageStudioButton = Button.new()
			startPageStudioButton.name = "ChartStudioButton"
			startPageStudioButton.text = "◆ 采音工坊"
			startPageStudioButton.focus_mode = Control.FOCUS_NONE
			startPageStudioButton.mouse_filter = Control.MOUSE_FILTER_STOP
			startPageStudioButton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var studioFont: Font = preload("res://Levels/WorldExecuteMe/fonts/MiSans-Subset.ttf")
			startPageStudioButton.add_theme_font_override("font", studioFont)
			startPageStudioButton.add_theme_font_size_override("font_size", 17)
			startPageStudioButton.add_theme_color_override("font_color", Color("f5f2eb"))
			startPageStudioButton.add_theme_color_override("font_hover_color", Color("ffffff"))
			startPageStudioButton.add_theme_color_override("font_pressed_color", Color("f2cf7e"))
			var normalStyle: StyleBoxFlat = StyleBoxFlat.new()
			normalStyle.bg_color = Color(0.06, 0.09, 0.14, 0.84)
			normalStyle.border_color = Color(0.88, 0.74, 0.42, 0.80)
			normalStyle.set_border_width_all(1)
			normalStyle.set_corner_radius_all(8)
			normalStyle.content_margin_left = 14.0
			normalStyle.content_margin_right = 14.0
			normalStyle.content_margin_top = 6.0
			normalStyle.content_margin_bottom = 6.0
			var hoverStyle: StyleBoxFlat = normalStyle.duplicate() as StyleBoxFlat
			hoverStyle.bg_color = Color(0.11, 0.18, 0.27, 0.94)
			hoverStyle.border_color = Color("4ce0eb")
			var pressedStyle: StyleBoxFlat = normalStyle.duplicate() as StyleBoxFlat
			pressedStyle.bg_color = Color(0.16, 0.24, 0.34, 0.96)
			pressedStyle.border_color = Color("f2cf7e")
			startPageStudioButton.add_theme_stylebox_override("normal", normalStyle)
			startPageStudioButton.add_theme_stylebox_override("hover", hoverStyle)
			startPageStudioButton.add_theme_stylebox_override("pressed", pressedStyle)
			startPageStudioButton.pressed.connect(onStartPageStudioPressed)
			startPageStudioButton.visible = false
			uiRoot.add_child(startPageStudioButton)
		else:
			startPageStudioButton = existingStudioBtn
			startPageStudioButton.visible = false
			if not startPageStudioButton.pressed.is_connected(onStartPageStudioPressed):
				startPageStudioButton.pressed.connect(onStartPageStudioPressed)

		var existingDemoBtn: Button = uiRoot.get_node_or_null("DemoModeButton") as Button
		if existingDemoBtn == null:
			startPageDemoButton = Button.new()
			startPageDemoButton.name = "DemoModeButton"
			startPageDemoButton.text = "演示模式"
			startPageDemoButton.focus_mode = Control.FOCUS_NONE
			startPageDemoButton.mouse_filter = Control.MOUSE_FILTER_STOP
			startPageDemoButton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var demoFont: Font = preload("res://Levels/WorldExecuteMe/fonts/MiSans-Subset.ttf")
			startPageDemoButton.add_theme_font_override("font", demoFont)
			startPageDemoButton.add_theme_font_size_override("font_size", 17)
			startPageDemoButton.add_theme_color_override("font_color", Color("f5f2eb"))
			startPageDemoButton.add_theme_color_override("font_hover_color", Color("ffffff"))
			startPageDemoButton.add_theme_color_override("font_pressed_color", Color("f2cf7e"))
			var demoNormalStyle: StyleBoxFlat = StyleBoxFlat.new()
			demoNormalStyle.bg_color = Color(0.06, 0.12, 0.18, 0.86)
			demoNormalStyle.border_color = Color(0.30, 0.88, 0.92, 0.84)
			demoNormalStyle.set_border_width_all(1)
			demoNormalStyle.set_corner_radius_all(8)
			demoNormalStyle.content_margin_left = 14.0
			demoNormalStyle.content_margin_right = 14.0
			demoNormalStyle.content_margin_top = 6.0
			demoNormalStyle.content_margin_bottom = 6.0
			var demoHoverStyle: StyleBoxFlat = demoNormalStyle.duplicate() as StyleBoxFlat
			demoHoverStyle.bg_color = Color(0.11, 0.22, 0.30, 0.95)
			demoHoverStyle.border_color = Color("f2cf7e")
			var demoPressedStyle: StyleBoxFlat = demoNormalStyle.duplicate() as StyleBoxFlat
			demoPressedStyle.bg_color = Color(0.16, 0.28, 0.38, 0.98)
			demoPressedStyle.border_color = Color("4ce0eb")
			startPageDemoButton.add_theme_stylebox_override("normal", demoNormalStyle)
			startPageDemoButton.add_theme_stylebox_override("hover", demoHoverStyle)
			startPageDemoButton.add_theme_stylebox_override("pressed", demoPressedStyle)
			startPageDemoButton.pressed.connect(onStartPageDemoPressed)
			uiRoot.add_child(startPageDemoButton)
		else:
			startPageDemoButton = existingDemoBtn
			if not startPageDemoButton.pressed.is_connected(onStartPageDemoPressed):
				startPageDemoButton.pressed.connect(onStartPageDemoPressed)

	if is_instance_valid(startPage.setAutoPlay):
		startPage.setAutoPlay.set("_user_set", true)
		startPage.setAutoPlay.set("_active", automatic)
	if is_instance_valid(startPage.autoplayCheckbox):
		startPage.autoplayCheckbox.set_pressed_no_signal(automatic)

	if startPage.start_requested.is_connected(player._on_start_from_startpage):
		startPage.start_requested.disconnect(player._on_start_from_startpage)
	if not startPage.start_requested.is_connected(onStartPageRequested):
		startPage.start_requested.connect(onStartPageRequested)
	if not startPage.autoplay_toggled.is_connected(onStartPageAutoToggled):
		startPage.autoplay_toggled.connect(onStartPageAutoToggled)
	if not startPage.setting_changed.is_connected(onStartPageSettingChanged):
		startPage.setting_changed.connect(onStartPageSettingChanged)
	if not startPage.shadow_toggled.is_connected(onStartPageShadowToggled):
		startPage.shadow_toggled.connect(onStartPageShadowToggled)
	if not startPage.post_toggled.is_connected(onStartPagePostToggled):
		startPage.post_toggled.connect(onStartPagePostToggled)
	if hud and is_instance_valid(hud.modal):
		hud.modal.hide()

func drawTrackHeading(heading: Control) -> void:
	var face: Font = preload("res://#Template/[Resources]/CaviarDreams.TTF")
	var textFont: Font = preload("res://Levels/WorldExecuteMe/fonts/MiSans-Subset.ttf")
	var gold: Color = Color("f3cf8d")
	var aqua: Color = Color("87ede5")
	var title: String = "world.execute(me);"
	var centered: bool = currentLayoutMode == LAYOUT_PORTRAIT
	var targetFontSize: int = 66 if centered else (54 if currentLayoutMode == LAYOUT_COMPACT else 57)
	var availW: float = maxf(240.0, heading.size.x - 8.0)
	var titleWidth: float = face.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, targetFontSize).x
	if titleWidth > availW and titleWidth > 1.0:
		targetFontSize = maxi(28, int(floor(float(targetFontSize) * (availW / titleWidth))))
		titleWidth = face.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, targetFontSize).x
	var left: float = maxf(0.0, (heading.size.x - titleWidth) * 0.5) if centered else 0.0
	var padTop: float = 24.0
	heading.draw_string(face, Vector2(left, padTop + 82.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, targetFontSize, Color("f6f4ee"))
	var metaSize: int = 24 if centered else 20
	heading.draw_string(textFont, Vector2(left + 2.0, padTop), "M I L I", HORIZONTAL_ALIGNMENT_LEFT, -1, metaSize, gold)
	heading.draw_string(textFont, Vector2(left + titleWidth - (68.0 if centered else 56.0), padTop), "03:32", HORIZONTAL_ALIGNMENT_LEFT, -1, metaSize, gold)
	heading.draw_line(Vector2(left + (98.0 if centered else 85.0), padTop - 7.0), Vector2(left + titleWidth - (88.0 if centered else 77.0), padTop - 7.0), Color("e9cd925d"), 1.0)
	var bars: int = maxi(1, int(titleWidth / 5.0))
	if not vocalEnvelope.is_empty():
		for i: int in range(bars):
			var strength: float = 0.0
			var j0: int = i * vocalEnvelope.size() / bars
			var j1: int = (i + 1) * vocalEnvelope.size() / bars
			for j: int in range(j0, j1):
				strength += vocalEnvelope[j] * float(bars) / float(vocalEnvelope.size())
			var x: float = left + 2.0 + float(i) * 5.0
			var h: float = 1.0 + strength * 26.0
			heading.draw_line(Vector2(x, padTop + 126.0 - h), Vector2(x, padTop + 126.0 + h), Color(aqua, 0.44 + 0.56 * strength), 2.0)

func configureStartPageSettingBox(itemBox: Control, minWidth: float, arrowSize: Vector2, valueMinWidth: float, titleFontSize: int, valueFontSize: int) -> void:
	if itemBox == null:
		return
	itemBox.custom_minimum_size.x = minWidth
	var titleLbl: Label = itemBox.get_node_or_null("TitleLabel") as Label
	if titleLbl:
		titleLbl.add_theme_font_size_override("font_size", titleFontSize)
	var controlsRow: HBoxContainer = itemBox.get_node_or_null("Controls") as HBoxContainer
	if controlsRow:
		controlsRow.add_theme_constant_override("separation", 2)
		for child: Node in controlsRow.get_children():
			if child is Button:
				var arrowBtn: Button = child as Button
				arrowBtn.custom_minimum_size = arrowSize
				arrowBtn.add_theme_font_size_override("font_size", valueFontSize)
			elif child is Label:
				var valLbl: Label = child as Label
				valLbl.custom_minimum_size.x = valueMinWidth
				valLbl.add_theme_font_size_override("font_size", valueFontSize)

func applyViewportOrientationLayout(usePortraitUI: bool) -> void:
	var layoutMode: int = resolveLayoutBreakpoint(usePortraitUI)
	currentLayoutMode = layoutMode
	var isPortrait: bool = layoutMode == LAYOUT_PORTRAIT
	var isCompact: bool = layoutMode == LAYOUT_COMPACT
	var nonDesktop: bool = isNonDesktopPlatform()
	if is_inside_tree() and is_instance_valid(get_tree().root):
		var targetScale: Vector2i = PORTRAIT_SCALE_SIZE if isPortrait else (COMPACT_SCALE_SIZE if isCompact else LANDSCAPE_SCALE_SIZE)
		if get_tree().root.content_scale_size != targetScale:
			get_tree().root.content_scale_size = targetScale
	var safeInsets: Vector4 = computeSafeAreaInsets()
	var safeLeft: float = safeInsets.x
	var safeTop: float = safeInsets.y
	var safeRight: float = safeInsets.z
	var safeBottom: float = safeInsets.w
	if is_instance_valid(chartStudio) and chartStudio.has_method("onViewportLayoutChanged"):
		chartStudio.call("onViewportLayoutChanged", isPortrait)
	if is_instance_valid(demoPlayer):
		syncDemoPlayerResponsiveLayout(isPortrait, isCompact, safeInsets)
	layoutPauseAndTouchControls(layoutMode, safeInsets)
	if is_instance_valid(hud) and hud.has_method("setPortraitModeHint"):
		hud.call("setPortraitModeHint", isPortrait)
	var pauseBtnSizePx: float = 72.0 if isPortrait else (56.0 if isCompact else 52.0)
	var pauseReserveRight: float = pauseBtnSizePx + (22.0 if isPortrait else 24.0)
	if is_instance_valid(hud) and hud.has_method("setResponsiveContext"):
		hud.call("setResponsiveContext", safeInsets, pauseReserveRight)
	if is_instance_valid(levelUI):
		for pageNode: Control in [levelUI.normalPage, levelUI.revivePage]:
			if is_instance_valid(pageNode):
				pageNode.offset_left = safeLeft
				pageNode.offset_top = safeTop
				pageNode.offset_right = -safeRight
				pageNode.offset_bottom = -safeBottom
	if not is_instance_valid(player):
		return
	var startPage: StartPage = player.get_node_or_null("StartPage") as StartPage
	if not is_instance_valid(startPage):
		return
	var uiContainer: Control = startPage.get_node_or_null("UIContainer") as Control
	var mainPanel: Control = startPage.get_node_or_null("UIContainer/MainPanel") as Control
	var rightArea: HBoxContainer = startPage.get_node_or_null("UIContainer/RightArea") as HBoxContainer
	var topBar: HBoxContainer = startPage.get_node_or_null("UIContainer/TopBar") as HBoxContainer
	var hintLabel: Label = startPage.get_node_or_null("UIContainer/TopBar/HintLabel") as Label
	var hitTarget: Button = startPage.get_node_or_null("UIContainer/AutoplayHitTarget") as Button
	var bottomBar: Panel = startPage.get_node_or_null("UIContainer/BottomBar") as Panel
	var bottomHBox: HBoxContainer = startPage.get_node_or_null("UIContainer/BottomBar/HBox") as HBoxContainer
	var infoBtn: Button = startPage.get_node_or_null("UIContainer/InfoButton") as Button
	if uiContainer == null or bottomBar == null or bottomHBox == null:
		return

	if is_instance_valid(startPageStudioButton):
		startPageStudioButton.visible = false
	var portraitToggleNode: Control = bottomBar.find_child("PortraitModeToggle", true, false) as Control
	if portraitToggleNode != null:
		portraitToggleNode.visible = not nonDesktop
	if hintLabel != null:
		hintLabel.text = getStartPageHintText()
		hintLabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hintLabel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var toggleNames: Array[String] = ["ShadowToggle", "PostToggle", "AutoCompleteToggle", "PortraitModeToggle", "GuidanceToggle"]
	var sepNode: Control = bottomHBox.get_node_or_null("Sep") as Control
	var bottomBarHeight: float = 140.0 + safeBottom
	var mainTopOffset: float = safeTop + 72.0

	if isPortrait:
		bottomBarHeight = 256.0 + safeBottom
		mainTopOffset = safeTop + 132.0
		if is_instance_valid(portraitBottomRow2):
			for tName: String in toggleNames:
				var tNode: Control = bottomBar.find_child(tName, true, false) as Control
				if tNode != null and tNode.get_parent() != portraitBottomRow2:
					if tNode.get_parent() != null:
						tNode.get_parent().remove_child(tNode)
					portraitBottomRow2.add_child(tNode)
				if tNode != null:
					var lbl: Label = tNode.get_node_or_null("ItemLabel") as Label
					if lbl != null:
						lbl.add_theme_font_size_override("font_size", 25)
			portraitBottomRow2.anchor_left = 0.0
			portraitBottomRow2.anchor_top = 0.0
			portraitBottomRow2.anchor_right = 1.0
			portraitBottomRow2.anchor_bottom = 0.0
			portraitBottomRow2.offset_left = safeLeft + 76.0
			portraitBottomRow2.offset_top = 140.0
			portraitBottomRow2.offset_right = -(safeRight + 14.0)
			portraitBottomRow2.offset_bottom = 236.0
			portraitBottomRow2.add_theme_constant_override("separation", 18)
			portraitBottomRow2.visible = true
		if sepNode != null:
			sepNode.visible = false

		bottomBar.offset_top = -bottomBarHeight
		bottomBar.offset_bottom = 0.0
		bottomHBox.anchor_left = 0.0
		bottomHBox.anchor_top = 0.0
		bottomHBox.anchor_right = 1.0
		bottomHBox.anchor_bottom = 0.0
		bottomHBox.offset_left = safeLeft + 10.0
		bottomHBox.offset_top = 14.0
		bottomHBox.offset_right = -(safeRight + 10.0)
		bottomHBox.offset_bottom = 130.0
		bottomHBox.add_theme_constant_override("separation", 8)
		for itemName: String in ["AntiAliasingItem", "QualityItem", "VolumeItem"]:
			configureStartPageSettingBox(bottomHBox.get_node_or_null(itemName) as Control, 188.0, Vector2(36.0, 42.0), 82.0, 26, 24)
		configureStartPageSettingBox(bottomHBox.get_node_or_null("LatencyItem") as Control, 268.0, Vector2(36.0, 42.0), 88.0, 26, 23)

		if infoBtn != null:
			infoBtn.anchor_left = 0.0
			infoBtn.anchor_top = 1.0
			infoBtn.anchor_right = 0.0
			infoBtn.anchor_bottom = 1.0
			infoBtn.offset_left = safeLeft + 18.0
			infoBtn.offset_right = safeLeft + 66.0
			infoBtn.offset_top = -(safeBottom + 94.0)
			infoBtn.offset_bottom = -(safeBottom + 46.0)
		if is_instance_valid(startPageDemoButton):
			startPageDemoButton.anchor_left = 0.0
			startPageDemoButton.anchor_top = 0.0
			startPageDemoButton.anchor_right = 0.0
			startPageDemoButton.anchor_bottom = 0.0
			startPageDemoButton.offset_left = safeLeft + 22.0
			startPageDemoButton.offset_top = safeTop + 16.0
			startPageDemoButton.offset_right = safeLeft + 216.0
			startPageDemoButton.offset_bottom = safeTop + 68.0
			startPageDemoButton.add_theme_font_size_override("font_size", 23)
		if topBar != null:
			topBar.anchor_left = 0.0
			topBar.anchor_top = 0.0
			topBar.anchor_right = 1.0
			topBar.anchor_bottom = 0.0
			topBar.offset_left = safeLeft + 22.0
			topBar.offset_top = safeTop + 78.0
			topBar.offset_right = -(safeRight + 22.0)
			topBar.offset_bottom = safeTop + 124.0
		if hintLabel != null:
			hintLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hintLabel.add_theme_font_size_override("font_size", 24)
	elif isCompact:
		bottomBarHeight = 196.0 + safeBottom
		mainTopOffset = safeTop + 72.0
		if is_instance_valid(portraitBottomRow2):
			for tNameC: String in toggleNames:
				var tNodeC: Control = bottomBar.find_child(tNameC, true, false) as Control
				if tNodeC != null and tNodeC.get_parent() != portraitBottomRow2:
					if tNodeC.get_parent() != null:
						tNodeC.get_parent().remove_child(tNodeC)
					portraitBottomRow2.add_child(tNodeC)
				if tNodeC != null:
					var lblC: Label = tNodeC.get_node_or_null("ItemLabel") as Label
					if lblC != null:
						lblC.add_theme_font_size_override("font_size", 19)
			portraitBottomRow2.anchor_left = 0.0
			portraitBottomRow2.anchor_top = 0.0
			portraitBottomRow2.anchor_right = 1.0
			portraitBottomRow2.anchor_bottom = 0.0
			portraitBottomRow2.offset_left = safeLeft + 76.0
			portraitBottomRow2.offset_top = 114.0
			portraitBottomRow2.offset_right = -(safeRight + 16.0)
			portraitBottomRow2.offset_bottom = 180.0
			portraitBottomRow2.add_theme_constant_override("separation", 18)
			portraitBottomRow2.visible = true
		if sepNode != null:
			sepNode.visible = false

		bottomBar.offset_top = -bottomBarHeight
		bottomBar.offset_bottom = 0.0
		bottomHBox.anchor_left = 0.0
		bottomHBox.anchor_top = 0.0
		bottomHBox.anchor_right = 1.0
		bottomHBox.anchor_bottom = 0.0
		bottomHBox.offset_left = safeLeft + 16.0
		bottomHBox.offset_top = 12.0
		bottomHBox.offset_right = -(safeRight + 16.0)
		bottomHBox.offset_bottom = 104.0
		bottomHBox.add_theme_constant_override("separation", 14)
		for itemNameC: String in ["AntiAliasingItem", "QualityItem", "VolumeItem"]:
			configureStartPageSettingBox(bottomHBox.get_node_or_null(itemNameC) as Control, 190.0, Vector2(40.0, 40.0), 74.0, 20, 19)
		configureStartPageSettingBox(bottomHBox.get_node_or_null("LatencyItem") as Control, 272.0, Vector2(38.0, 40.0), 78.0, 20, 18)

		if infoBtn != null:
			infoBtn.anchor_left = 0.0
			infoBtn.anchor_top = 1.0
			infoBtn.anchor_right = 0.0
			infoBtn.anchor_bottom = 1.0
			infoBtn.offset_left = safeLeft + 22.0
			infoBtn.offset_right = safeLeft + 64.0
			infoBtn.offset_top = -(safeBottom + 74.0)
			infoBtn.offset_bottom = -(safeBottom + 32.0)
		if is_instance_valid(startPageDemoButton):
			startPageDemoButton.anchor_left = 0.0
			startPageDemoButton.anchor_top = 0.0
			startPageDemoButton.anchor_right = 0.0
			startPageDemoButton.anchor_bottom = 0.0
			startPageDemoButton.offset_left = safeLeft + 20.0
			startPageDemoButton.offset_top = safeTop + 14.0
			startPageDemoButton.offset_right = safeLeft + 178.0
			startPageDemoButton.offset_bottom = safeTop + 58.0
			startPageDemoButton.add_theme_font_size_override("font_size", 16)
		if topBar != null:
			topBar.anchor_left = 0.0
			topBar.anchor_top = 0.0
			topBar.anchor_right = 1.0
			topBar.anchor_bottom = 0.0
			topBar.offset_left = safeLeft + 194.0
			topBar.offset_top = safeTop + 14.0
			topBar.offset_right = -(safeRight + 20.0)
			topBar.offset_bottom = safeTop + 58.0
		if hintLabel != null:
			hintLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			hintLabel.add_theme_font_size_override("font_size", 15)
	else:
		bottomBarHeight = 140.0 + safeBottom
		mainTopOffset = safeTop + 72.0
		if is_instance_valid(portraitBottomRow2):
			portraitBottomRow2.visible = false
		if sepNode != null:
			sepNode.visible = true
			sepNode.custom_minimum_size = Vector2(8.0, 0.0)
		for tName2: String in toggleNames:
			var tNode2: Control = bottomBar.find_child(tName2, true, false) as Control
			if tNode2 != null and tNode2.get_parent() != bottomHBox:
				if tNode2.get_parent() != null:
					tNode2.get_parent().remove_child(tNode2)
				bottomHBox.add_child(tNode2)
			if tNode2 != null:
				var lbl2: Label = tNode2.get_node_or_null("ItemLabel") as Label
				if lbl2 != null:
					lbl2.add_theme_font_size_override("font_size", 20)

		var orderedNames: Array[String] = ["AntiAliasingItem", "QualityItem", "LatencyItem", "VolumeItem", "Sep", "ShadowToggle", "PostToggle", "AutoCompleteToggle", "PortraitModeToggle", "GuidanceToggle"]
		var nextIndex: int = 0
		for ordName: String in orderedNames:
			var ordChild: Node = bottomHBox.get_node_or_null(ordName)
			if ordChild != null:
				bottomHBox.move_child(ordChild, mini(nextIndex, bottomHBox.get_child_count() - 1))
				nextIndex += 1

		bottomBar.offset_top = -bottomBarHeight
		bottomBar.offset_bottom = 0.0
		bottomHBox.anchor_left = 0.0
		bottomHBox.anchor_top = 0.0
		bottomHBox.anchor_right = 1.0
		bottomHBox.anchor_bottom = 1.0
		bottomHBox.offset_left = safeLeft + 78.0
		bottomHBox.offset_top = 20.0
		bottomHBox.offset_right = -(safeRight + 18.0)
		bottomHBox.offset_bottom = -(safeBottom + 14.0)
		bottomHBox.add_theme_constant_override("separation", 8)
		for itemName2: String in ["AntiAliasingItem", "QualityItem", "VolumeItem"]:
			configureStartPageSettingBox(bottomHBox.get_node_or_null(itemName2) as Control, 184.0, Vector2(44.0, 44.0), 76.0, 22, 20)
		configureStartPageSettingBox(bottomHBox.get_node_or_null("LatencyItem") as Control, 280.0, Vector2(42.0, 44.0), 78.0, 22, 20)

		if infoBtn != null:
			infoBtn.anchor_left = 0.0
			infoBtn.anchor_top = 1.0
			infoBtn.anchor_right = 0.0
			infoBtn.anchor_bottom = 1.0
			infoBtn.offset_left = safeLeft + 24.0
			infoBtn.offset_right = safeLeft + 66.0
			infoBtn.offset_top = -(safeBottom + 74.0)
			infoBtn.offset_bottom = -(safeBottom + 34.0)
		if is_instance_valid(startPageDemoButton):
			startPageDemoButton.anchor_left = 0.0
			startPageDemoButton.anchor_top = 0.0
			startPageDemoButton.anchor_right = 0.0
			startPageDemoButton.anchor_bottom = 0.0
			startPageDemoButton.offset_left = safeLeft + 24.0
			startPageDemoButton.offset_top = safeTop + 16.0
			startPageDemoButton.offset_right = safeLeft + 188.0
			startPageDemoButton.offset_bottom = safeTop + 60.0
			startPageDemoButton.add_theme_font_size_override("font_size", 17)
		if topBar != null:
			topBar.anchor_left = 0.0
			topBar.anchor_top = 0.0
			topBar.anchor_right = 1.0
			topBar.anchor_bottom = 0.0
			topBar.offset_left = safeLeft + 208.0
			topBar.offset_top = safeTop + 16.0
			topBar.offset_right = -(safeRight + 24.0)
			topBar.offset_bottom = safeTop + 60.0
		if hintLabel != null:
			hintLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			hintLabel.add_theme_font_size_override("font_size", 17)

	if rightArea != null:
		rightArea.visible = false
	if hitTarget != null:
		hitTarget.visible = false
	if mainPanel != null:
		mainPanel.anchor_left = 0.0
		mainPanel.anchor_top = 0.0
		mainPanel.anchor_right = 1.0
		mainPanel.anchor_bottom = 1.0
		mainPanel.offset_left = 0.0
		mainPanel.offset_top = mainTopOffset
		mainPanel.offset_right = 0.0
		mainPanel.offset_bottom = -bottomBarHeight

	if mainPanel != null and mainPanel.has_node("TrackHeading"):
		var shade: TextureRect = mainPanel.get_node("OpeningShade") as TextureRect
		var fade: GradientTexture2D = shade.texture as GradientTexture2D
		fade.fill_to = Vector2.DOWN if isPortrait else Vector2.RIGHT
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shade.offset_top = -mainTopOffset
		shade.offset_bottom = bottomBarHeight
		var heading: Control = mainPanel.get_node("TrackHeading") as Control
		var prompt: Label = mainPanel.get_node("StartPrompt") as Label
		prompt.text = getStartPromptText()
		prompt.add_theme_font_size_override("font_size", 28 if isPortrait else 22)
		if isPortrait:
			heading.anchor_left = 0.0
			heading.anchor_right = 1.0
			heading.anchor_top = 0.06
			heading.anchor_bottom = 0.06
			heading.offset_left = safeLeft + 24.0
			heading.offset_right = -(safeRight + 24.0)
			heading.offset_top = 0.0
			heading.offset_bottom = 184.0
			prompt.anchor_left = 0.5
			prompt.anchor_right = 0.5
			prompt.anchor_top = 0.84
			prompt.anchor_bottom = 0.84
			prompt.offset_left = -180.0
			prompt.offset_right = 180.0
			prompt.offset_top = -37.0
			prompt.offset_bottom = 37.0
		else:
			var leftMargin: float = safeLeft + (64.0 if isCompact else 100.0)
			heading.anchor_left = 0.0
			heading.anchor_right = 1.0
			heading.anchor_top = 0.24
			heading.anchor_bottom = 0.24
			heading.offset_left = leftMargin
			heading.offset_right = -(safeRight + 40.0)
			heading.offset_top = 0.0
			heading.offset_bottom = 184.0
			prompt.anchor_left = 0.0
			prompt.anchor_right = 0.0
			prompt.anchor_top = 0.24
			prompt.anchor_bottom = 0.24
			prompt.offset_left = leftMargin
			prompt.offset_right = leftMargin + 280.0
			prompt.offset_top = 208.0
			prompt.offset_bottom = 272.0
		heading.queue_redraw()

func isWindowMaximizedOrFullscreen(mode: DisplayServer.WindowMode) -> bool:
	return (
		mode == DisplayServer.WINDOW_MODE_MAXIMIZED
		or mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)

func syncRootViewportToDisplayWindow() -> void:
	if not is_inside_tree() or DisplayServer.get_name() == "headless" or isNonDesktopPlatform():
		return
	var rootWin: Window = get_tree().root
	if not is_instance_valid(rootWin):
		return
	var actualSize: Vector2i = DisplayServer.window_get_size()
	if actualSize.x > 1 and actualSize.y > 1 and rootWin.size != actualSize:
		rootWin.size = actualSize

func syncViewportAfterWindowTransition() -> void:
	if isApplyingWindowMode or not is_inside_tree() or DisplayServer.get_name() == "headless" or isNonDesktopPlatform():
		return
	if get_tree().current_scene != self:
		return
	isApplyingWindowMode = true
	syncRootViewportToDisplayWindow()
	applyViewportOrientationLayout(portraitMode)
	syncPortraitControls()
	if environment != null and mvGameplay != null and not running:
		snapCameraAndLookTo(songTime)
	isApplyingWindowMode = false

func setPortraitModeEnabled(isOn: bool, resizeWindow: bool = true, persist: bool = true) -> void:
	if isApplyingWindowMode:
		return
	isApplyingWindowMode = true
	var nonDesktop: bool = isNonDesktopPlatform()
	portraitMode = (currentViewportAspect() < 0.85) if nonDesktop else isOn
	if persist and not nonDesktop:
		savePortraitSetting(portraitMode)
	var needsDeferredSync: bool = false
	if resizeWindow and is_inside_tree() and not nonDesktop:
		var rootWin: Window = get_tree().root
		if DisplayServer.get_name() == "headless":
			if is_instance_valid(rootWin):
				rootWin.size = PORTRAIT_SCALE_SIZE if isOn else LANDSCAPE_SCALE_SIZE
		else:
			var isStandaloneScene: bool = get_tree().current_scene == self
			if isStandaloneScene:
				needsDeferredSync = true
				var curMode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
				var curWinSize: Vector2i = DisplayServer.window_get_size()
				var curWinPos: Vector2i = DisplayServer.window_get_position()
				if isOn:
					if curMode != DisplayServer.WINDOW_MODE_MINIMIZED and curWinSize.x > curWinSize.y:
						savedLandscapeWindowValid = true
						savedLandscapeWindowMode = curMode
						savedLandscapeWindowSize = curWinSize
						savedLandscapeWindowPos = curWinPos
					if isWindowMaximizedOrFullscreen(curMode) or curMode == DisplayServer.WINDOW_MODE_MINIMIZED:
						DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
					var screenIdx: int = DisplayServer.window_get_current_screen()
					var usable: Rect2i = DisplayServer.screen_get_usable_rect(screenIdx)
					var targetH: int = maxi(800, int(floor(float(usable.size.y) * 0.88 / 2.0)) * 2) if usable.size.y > 0 else 960
					var targetW: int = maxi(450, int(round(float(targetH) * 9.0 / 16.0 / 2.0)) * 2)
					if usable.size.x > 0 and targetW > usable.size.x - 40:
						targetW = maxi(450, int(floor(float(usable.size.x - 40) / 2.0)) * 2)
						targetH = maxi(800, int(round(float(targetW) * 16.0 / 9.0 / 2.0)) * 2)
					if usable.size.x > 0 and usable.size.y > 0:
						DisplayServer.window_set_size(Vector2i(targetW, targetH))
						var posPortrait: Vector2i = usable.position + Vector2i((usable.size.x - targetW) / 2, maxi(0, (usable.size.y - targetH) / 2))
						DisplayServer.window_set_position(posPortrait)
				else:
					if savedLandscapeWindowValid and isWindowMaximizedOrFullscreen(savedLandscapeWindowMode):
						DisplayServer.window_set_mode(savedLandscapeWindowMode)
					elif isWindowMaximizedOrFullscreen(curMode) and curWinSize.x >= curWinSize.y:
						pass
					else:
						if isWindowMaximizedOrFullscreen(curMode) or curMode == DisplayServer.WINDOW_MODE_MINIMIZED:
							DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
						var screenIdx2: int = DisplayServer.window_get_current_screen()
						var usable2: Rect2i = DisplayServer.screen_get_usable_rect(screenIdx2)
						var landW: int = 1280
						var landH: int = 720
						var posLandscape: Vector2i = Vector2i.ZERO
						var useSavedGeometry: bool = (
							savedLandscapeWindowValid
							and savedLandscapeWindowMode == DisplayServer.WINDOW_MODE_WINDOWED
							and savedLandscapeWindowSize.x > savedLandscapeWindowSize.y
							and savedLandscapeWindowSize.x >= 640
							and savedLandscapeWindowSize.y >= 360
						)
						if useSavedGeometry and usable2.size.x > 0 and usable2.size.y > 0:
							landW = mini(savedLandscapeWindowSize.x, maxi(640, usable2.size.x - 16))
							landH = mini(savedLandscapeWindowSize.y, maxi(360, usable2.size.y - 16))
							var maxX: int = usable2.position.x + maxi(0, usable2.size.x - landW)
							var maxY: int = usable2.position.y + maxi(0, usable2.size.y - landH)
							posLandscape = Vector2i(
								clampi(savedLandscapeWindowPos.x, usable2.position.x, maxX),
								clampi(savedLandscapeWindowPos.y, usable2.position.y, maxY)
							)
						else:
							var maxLandW: int = maxi(960, usable2.size.x - 80) if usable2.size.x > 0 else 1280
							var maxLandH: int = maxi(540, usable2.size.y - 80) if usable2.size.y > 0 else 720
							var desiredW: int = clampi(int(round(float(usable2.size.x) * 0.68 / 2.0)) * 2, 1280, 1920) if usable2.size.x > 0 else 1280
							landW = mini(desiredW, maxLandW)
							landW = int(floor(float(landW) / 2.0)) * 2
							landH = int(round(float(landW) * 9.0 / 16.0 / 2.0)) * 2
							if landH > maxLandH:
								landH = int(floor(float(maxLandH) / 2.0)) * 2
								landW = int(round(float(landH) * 16.0 / 9.0 / 2.0)) * 2
							posLandscape = usable2.position + Vector2i((usable2.size.x - landW) / 2, maxi(0, (usable2.size.y - landH) / 2))
						if usable2.size.x > 0 and usable2.size.y > 0:
							DisplayServer.window_set_size(Vector2i(landW, landH))
							DisplayServer.window_set_position(posLandscape)
				syncRootViewportToDisplayWindow()
			elif is_instance_valid(rootWin):
				var embeddedMode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
				if isWindowMaximizedOrFullscreen(embeddedMode):
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				rootWin.size = PORTRAIT_SCALE_SIZE if isOn else LANDSCAPE_SCALE_SIZE
	applyViewportOrientationLayout(isOn)
	syncPortraitControls()
	if environment != null and mvGameplay != null and not running:
		snapCameraAndLookTo(songTime)
	isApplyingWindowMode = false
	if needsDeferredSync:
		call_deferred("syncViewportAfterWindowTransition")

func onRootViewportSizeChanged() -> void:
	if isApplyingWindowMode or not is_inside_tree():
		return
	var aspect: float = currentViewportAspect()
	var usePortraitUI: bool = aspect < 0.85
	portraitMode = usePortraitUI
	isApplyingWindowMode = true
	applyViewportOrientationLayout(usePortraitUI)
	syncPortraitControls()
	if isWebProfileActive() and environment != null:
		applyPerformanceProfile()
	if environment != null and mvGameplay != null and not running:
		snapCameraAndLookTo(songTime)
	isApplyingWindowMode = false

func onPortraitLabelInput(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		setPortraitModeEnabled(not portraitMode, true, true)
		get_viewport().set_input_as_handled()

func onPortraitCheckboxToggled(isOn: bool) -> void:
	setPortraitModeEnabled(isOn, true, true)

func onPausePortraitCheckboxToggled(isOn: bool) -> void:
	setPortraitModeEnabled(isOn, true, true)

func syncPortraitControls() -> void:
	if is_instance_valid(portraitCheckbox):
		portraitCheckbox.set_pressed_no_signal(portraitMode)
	if is_instance_valid(pausePortraitCheckbox):
		pausePortraitCheckbox.set_pressed_no_signal(portraitMode)

func makePauseActionButton(buttonName: String, labelText: String, primary: bool, minHeight: float = 46.0) -> Button:
	var btn: Button = Button.new()
	btn.name = buttonName
	btn.text = labelText
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(0.0, minHeight)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var miSansFont: Font = preload("res://Levels/WorldExecuteMe/fonts/MiSans-Subset.ttf")
	btn.add_theme_font_override("font", miSansFont)
	btn.add_theme_font_size_override("font_size", 18 if primary else 16)
	var normalSb: StyleBoxFlat = StyleBoxFlat.new()
	normalSb.set_border_width_all(1)
	normalSb.set_corner_radius_all(8)
	normalSb.content_margin_left = 14.0
	normalSb.content_margin_right = 14.0
	normalSb.content_margin_top = 8.0
	normalSb.content_margin_bottom = 8.0
	if primary:
		normalSb.bg_color = Color("93efe3")
		normalSb.border_color = Color("93efe3")
		btn.add_theme_color_override("font_color", Color("09252e"))
		btn.add_theme_color_override("font_hover_color", Color("061920"))
		btn.add_theme_color_override("font_pressed_color", Color("061920"))
	else:
		normalSb.bg_color = Color(0.10, 0.15, 0.23, 0.94)
		normalSb.border_color = Color(0.45, 0.72, 0.80, 0.52)
		btn.add_theme_color_override("font_color", Color("f5f2eb"))
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_color_override("font_pressed_color", Color("f2cf7e"))
		btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.60, 0.68, 0.55))
	var hoverSb: StyleBoxFlat = normalSb.duplicate() as StyleBoxFlat
	hoverSb.bg_color = Color("b6f6ee") if primary else Color(0.15, 0.24, 0.34, 0.98)
	hoverSb.border_color = Color("ffffff") if primary else Color("93efe3")
	var pressedSb: StyleBoxFlat = normalSb.duplicate() as StyleBoxFlat
	pressedSb.bg_color = Color("74d8cc") if primary else Color(0.20, 0.30, 0.42, 0.98)
	pressedSb.border_color = Color("f2cf7e")
	var disabledSb: StyleBoxFlat = normalSb.duplicate() as StyleBoxFlat
	disabledSb.bg_color = Color(0.08, 0.11, 0.16, 0.50)
	disabledSb.border_color = Color(0.35, 0.42, 0.50, 0.28)
	btn.add_theme_stylebox_override("normal", normalSb)
	btn.add_theme_stylebox_override("hover", hoverSb)
	btn.add_theme_stylebox_override("pressed", pressedSb)
	btn.add_theme_stylebox_override("disabled", disabledSb)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return btn

func buildPauseAutoToggle() -> void:
	var miSansFont: Font = preload("res://Levels/WorldExecuteMe/fonts/MiSans-Subset.ttf")
	if touchPauseButton == null or not is_instance_valid(touchPauseButton):
		touchPauseButton = Button.new()
		touchPauseButton.name = "TouchPauseButton"
		touchPauseButton.process_mode = Node.PROCESS_MODE_ALWAYS
		touchPauseButton.text = "||"
		touchPauseButton.tooltip_text = "暂停与校准 (Esc)"
		touchPauseButton.focus_mode = Control.FOCUS_NONE
		touchPauseButton.mouse_filter = Control.MOUSE_FILTER_STOP
		touchPauseButton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		touchPauseButton.add_theme_font_override("font", miSansFont)
		touchPauseButton.add_theme_font_size_override("font_size", 22)
		touchPauseButton.add_theme_color_override("font_color", Color(0.96, 0.95, 0.92, 0.90))
		touchPauseButton.add_theme_color_override("font_hover_color", Color.WHITE)
		touchPauseButton.add_theme_color_override("font_pressed_color", Color("93efe3"))
		var tpNormal: StyleBoxFlat = StyleBoxFlat.new()
		tpNormal.bg_color = Color(0.05, 0.08, 0.13, 0.48)
		tpNormal.border_color = Color(0.95, 0.94, 0.90, 0.34)
		tpNormal.set_border_width_all(1)
		tpNormal.set_corner_radius_all(12)
		var tpHover: StyleBoxFlat = tpNormal.duplicate() as StyleBoxFlat
		tpHover.bg_color = Color(0.08, 0.14, 0.22, 0.76)
		tpHover.border_color = Color("93efe3")
		var tpPressed: StyleBoxFlat = tpNormal.duplicate() as StyleBoxFlat
		tpPressed.bg_color = Color(0.12, 0.22, 0.32, 0.88)
		tpPressed.border_color = Color("f2cf7e")
		touchPauseButton.add_theme_stylebox_override("normal", tpNormal)
		touchPauseButton.add_theme_stylebox_override("hover", tpHover)
		touchPauseButton.add_theme_stylebox_override("pressed", tpPressed)
		touchPauseButton.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		touchPauseButton.pressed.connect(onTouchPauseButtonPressed)
		touchPauseButton.visible = false
		$HUD.add_child(touchPauseButton)

	if pauseOverlay != null and is_instance_valid(pauseOverlay):
		return
	pauseOverlay = Control.new()
	pauseOverlay.name = "PauseMenuOverlay"
	pauseOverlay.process_mode = Node.PROCESS_MODE_ALWAYS
	pauseOverlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pauseOverlay.mouse_filter = Control.MOUSE_FILTER_STOP
	pauseOverlay.visible = false
	$HUD.add_child(pauseOverlay)

	var scrim: ColorRect = ColorRect.new()
	scrim.name = "PauseScrim"
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.03, 0.05, 0.09, 0.64)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	pauseOverlay.add_child(scrim)

	pauseCenterMargin = MarginContainer.new()
	pauseCenterMargin.name = "PauseCenterMargin"
	pauseCenterMargin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pauseCenterMargin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pauseOverlay.add_child(pauseCenterMargin)

	var centerBox: CenterContainer = CenterContainer.new()
	centerBox.name = "PauseCenterContainer"
	centerBox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centerBox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	centerBox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pauseCenterMargin.add_child(centerBox)

	pauseAutoPanel = PanelContainer.new()
	pauseAutoPanel.name = "PauseAutoTogglePanel"
	pauseAutoPanel.process_mode = Node.PROCESS_MODE_ALWAYS
	pauseAutoPanel.mouse_filter = Control.MOUSE_FILTER_STOP
	pauseAutoPanel.custom_minimum_size = Vector2(460.0, 0.0)
	var cardStyle: StyleBoxFlat = StyleBoxFlat.new()
	cardStyle.bg_color = Color(0.05, 0.08, 0.13, 0.95)
	cardStyle.border_color = Color(0.36, 0.80, 0.86, 0.62)
	cardStyle.set_border_width_all(1)
	cardStyle.border_width_top = 3
	cardStyle.set_corner_radius_all(12)
	cardStyle.content_margin_left = 26.0
	cardStyle.content_margin_right = 26.0
	cardStyle.content_margin_top = 22.0
	cardStyle.content_margin_bottom = 22.0
	cardStyle.shadow_color = Color(0.0, 0.0, 0.0, 0.48)
	cardStyle.shadow_size = 20
	pauseAutoPanel.add_theme_stylebox_override("panel", cardStyle)
	centerBox.add_child(pauseAutoPanel)

	var menuVBox: VBoxContainer = VBoxContainer.new()
	menuVBox.name = "PauseMenuVBox"
	menuVBox.add_theme_constant_override("separation", 12)
	pauseAutoPanel.add_child(menuVBox)

	pauseTitleLabel = Label.new()
	pauseTitleLabel.name = "PauseTitleLabel"
	pauseTitleLabel.text = "已暂停  /  PAUSED"
	pauseTitleLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pauseTitleLabel.add_theme_font_override("font", miSansFont)
	pauseTitleLabel.add_theme_font_size_override("font_size", 24)
	pauseTitleLabel.add_theme_color_override("font_color", Color("f5f2eb"))
	menuVBox.add_child(pauseTitleLabel)

	pauseSubtitleLabel = Label.new()
	pauseSubtitleLabel.name = "PauseSubtitleLabel"
	pauseSubtitleLabel.text = "01 / 通电与初始化  ·  0%"
	pauseSubtitleLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pauseSubtitleLabel.add_theme_font_override("font", miSansFont)
	pauseSubtitleLabel.add_theme_font_size_override("font_size", 14)
	pauseSubtitleLabel.add_theme_color_override("font_color", Color("9fb0c4"))
	menuVBox.add_child(pauseSubtitleLabel)

	var rule1: ColorRect = ColorRect.new()
	rule1.color = Color(0.58, 0.86, 0.90, 0.22)
	rule1.custom_minimum_size = Vector2(0.0, 1.0)
	menuVBox.add_child(rule1)

	pauseResumeButton = makePauseActionButton("PauseResumeButton", "继续游戏", true, 48.0)
	pauseResumeButton.pressed.connect(onPauseResumePressed)
	menuVBox.add_child(pauseResumeButton)

	pauseContinueSafeButton = makePauseActionButton("PauseContinueSafeButton", "从安全点续练", false, 46.0)
	pauseContinueSafeButton.pressed.connect(onPauseContinueSafeSpotPressed)
	menuVBox.add_child(pauseContinueSafeButton)

	pauseRetryButton = makePauseActionButton("PauseRetryButton", "重新开始", false, 46.0)
	pauseRetryButton.pressed.connect(onPauseRetryPressed)
	menuVBox.add_child(pauseRetryButton)

	var rule2: ColorRect = ColorRect.new()
	rule2.color = Color(0.58, 0.86, 0.90, 0.18)
	rule2.custom_minimum_size = Vector2(0.0, 1.0)
	menuVBox.add_child(rule2)

	var offsetRow: HBoxContainer = HBoxContainer.new()
	offsetRow.name = "PauseOffsetRow"
	offsetRow.add_theme_constant_override("separation", 10)
	offsetRow.alignment = BoxContainer.ALIGNMENT_CENTER
	menuVBox.add_child(offsetRow)

	pauseOffsetMinusButton = makePauseActionButton("PauseOffsetMinusButton", "-5ms", false, 44.0)
	pauseOffsetMinusButton.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pauseOffsetMinusButton.custom_minimum_size = Vector2(88.0, 44.0)
	pauseOffsetMinusButton.pressed.connect(func() -> void: adjustAudioOffsetMs(-5))
	offsetRow.add_child(pauseOffsetMinusButton)

	pauseOffsetLabel = Label.new()
	pauseOffsetLabel.name = "PauseOffsetLabel"
	pauseOffsetLabel.text = "延迟: 0 ms"
	pauseOffsetLabel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pauseOffsetLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pauseOffsetLabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pauseOffsetLabel.add_theme_font_override("font", miSansFont)
	pauseOffsetLabel.add_theme_font_size_override("font_size", 16)
	pauseOffsetLabel.add_theme_color_override("font_color", Color("f5f2eb"))
	offsetRow.add_child(pauseOffsetLabel)

	pauseOffsetPlusButton = makePauseActionButton("PauseOffsetPlusButton", "+5ms", false, 44.0)
	pauseOffsetPlusButton.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pauseOffsetPlusButton.custom_minimum_size = Vector2(88.0, 44.0)
	pauseOffsetPlusButton.pressed.connect(func() -> void: adjustAudioOffsetMs(5))
	offsetRow.add_child(pauseOffsetPlusButton)

	var volumeRow: HBoxContainer = HBoxContainer.new()
	volumeRow.name = "PauseVolumeRow"
	volumeRow.add_theme_constant_override("separation", 10)
	volumeRow.alignment = BoxContainer.ALIGNMENT_CENTER
	menuVBox.add_child(volumeRow)

	pauseVolumeMinusButton = makePauseActionButton("PauseVolumeMinusButton", "-10%", false, 44.0)
	pauseVolumeMinusButton.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pauseVolumeMinusButton.custom_minimum_size = Vector2(88.0, 44.0)
	pauseVolumeMinusButton.pressed.connect(func() -> void: adjustMusicVolume(-0.1))
	volumeRow.add_child(pauseVolumeMinusButton)

	pauseVolumeLabel = Label.new()
	pauseVolumeLabel.name = "PauseVolumeLabel"
	pauseVolumeLabel.text = "音量: 100%"
	pauseVolumeLabel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pauseVolumeLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pauseVolumeLabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pauseVolumeLabel.add_theme_font_override("font", miSansFont)
	pauseVolumeLabel.add_theme_font_size_override("font_size", 16)
	pauseVolumeLabel.add_theme_color_override("font_color", Color("f5f2eb"))
	volumeRow.add_child(pauseVolumeLabel)

	pauseVolumePlusButton = makePauseActionButton("PauseVolumePlusButton", "+10%", false, 44.0)
	pauseVolumePlusButton.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pauseVolumePlusButton.custom_minimum_size = Vector2(88.0, 44.0)
	pauseVolumePlusButton.pressed.connect(func() -> void: adjustMusicVolume(0.1))
	volumeRow.add_child(pauseVolumePlusButton)

	pauseQualityButton = makePauseActionButton("PauseQualityButton", "画质: 标准 (60fps)", false, 44.0)
	pauseQualityButton.pressed.connect(onPauseQualityCyclePressed)
	menuVBox.add_child(pauseQualityButton)

	pauseToggleRow = HBoxContainer.new()
	pauseToggleRow.name = "PauseTogglesRow"
	pauseToggleRow.alignment = BoxContainer.ALIGNMENT_CENTER
	pauseToggleRow.add_theme_constant_override("separation", 18)
	menuVBox.add_child(pauseToggleRow)

	pauseAutoCheckbox = CheckBox.new()
	pauseAutoCheckbox.name = "PauseAutoCheckBox"
	pauseAutoCheckbox.text = "自动演示" if isNonDesktopPlatform() else "自动演示 (A)"
	pauseAutoCheckbox.flat = true
	pauseAutoCheckbox.focus_mode = Control.FOCUS_NONE
	pauseAutoCheckbox.custom_minimum_size = Vector2(0.0, 44.0)
	pauseAutoCheckbox.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pauseAutoCheckbox.add_theme_font_override("font", miSansFont)
	pauseAutoCheckbox.add_theme_font_size_override("font_size", 16)
	pauseAutoCheckbox.add_theme_color_override("font_color", Color("f5f2eb"))
	pauseAutoCheckbox.set_pressed_no_signal(automatic)
	pauseAutoCheckbox.toggled.connect(onPauseAutoCheckboxToggled)
	pauseToggleRow.add_child(pauseAutoCheckbox)

	pausePortraitCheckbox = CheckBox.new()
	pausePortraitCheckbox.name = "PausePortraitCheckBox"
	pausePortraitCheckbox.text = "竖屏模式 (P)"
	pausePortraitCheckbox.flat = true
	pausePortraitCheckbox.focus_mode = Control.FOCUS_NONE
	pausePortraitCheckbox.custom_minimum_size = Vector2(0.0, 44.0)
	pausePortraitCheckbox.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pausePortraitCheckbox.add_theme_font_override("font", miSansFont)
	pausePortraitCheckbox.add_theme_font_size_override("font_size", 16)
	pausePortraitCheckbox.add_theme_color_override("font_color", Color("f5f2eb"))
	pausePortraitCheckbox.set_pressed_no_signal(portraitMode)
	pausePortraitCheckbox.visible = not isNonDesktopPlatform()
	pausePortraitCheckbox.toggled.connect(onPausePortraitCheckboxToggled)
	pauseToggleRow.add_child(pausePortraitCheckbox)

	pauseHintLabel = Label.new()
	pauseHintLabel.name = "PauseHintLabel"
	pauseHintLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pauseHintLabel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pauseHintLabel.add_theme_font_override("font", miSansFont)
	pauseHintLabel.add_theme_font_size_override("font_size", 13)
	pauseHintLabel.add_theme_color_override("font_color", Color("9fb0c4"))
	pauseHintLabel.text = "点击屏幕转向 · 右上角暂停与校准" if isNonDesktopPlatform() else "Esc / 空格 继续 · R 重开 · ←/→ 校准 · A 自动演示"
	menuVBox.add_child(pauseHintLabel)

	syncPauseMenuReadouts()

func layoutPauseAndTouchControls(layoutMode: int, safeInsets: Vector4) -> void:
	var isPortrait: bool = layoutMode == LAYOUT_PORTRAIT
	var isCompact: bool = layoutMode == LAYOUT_COMPACT
	var safeLeft: float = safeInsets.x
	var safeTop: float = safeInsets.y
	var safeRight: float = safeInsets.z
	var safeBottom: float = safeInsets.w
	if is_instance_valid(touchPauseButton):
		var btnSize: float = 72.0 if isPortrait else (56.0 if isCompact else 52.0)
		var padRight: float = safeRight + (20.0 if isPortrait else 22.0)
		var padTop: float = safeTop + (18.0 if isPortrait else 16.0)
		touchPauseButton.anchor_left = 1.0
		touchPauseButton.anchor_right = 1.0
		touchPauseButton.anchor_top = 0.0
		touchPauseButton.anchor_bottom = 0.0
		touchPauseButton.offset_left = -(padRight + btnSize)
		touchPauseButton.offset_right = -padRight
		touchPauseButton.offset_top = padTop
		touchPauseButton.offset_bottom = padTop + btnSize
		touchPauseButton.add_theme_font_size_override("font_size", 26 if isPortrait else 22)
	if is_instance_valid(pauseCenterMargin):
		pauseCenterMargin.add_theme_constant_override("margin_left", roundi(safeLeft + 20.0))
		pauseCenterMargin.add_theme_constant_override("margin_right", roundi(safeRight + 20.0))
		pauseCenterMargin.add_theme_constant_override("margin_top", roundi(safeTop + 20.0))
		pauseCenterMargin.add_theme_constant_override("margin_bottom", roundi(safeBottom + 20.0))
	if is_instance_valid(pauseAutoPanel):
		var canvasW: float = get_viewport().get_visible_rect().size.x if is_inside_tree() else 1600.0
		if canvasW <= 1.0:
			canvasW = 900.0 if isPortrait else (1200.0 if isCompact else 1600.0)
		var maxW: float = 680.0 if isPortrait else 540.0
		var targetW: float = clampf(minf(maxW, canvasW - safeLeft - safeRight - 40.0), 320.0, maxW)
		pauseAutoPanel.custom_minimum_size = Vector2(targetW, 0.0)
		var btnH: float = 54.0 if isPortrait else 46.0
		var smallBtnW: float = 112.0 if isPortrait else 92.0
		if is_instance_valid(pauseResumeButton):
			pauseResumeButton.custom_minimum_size = Vector2(0.0, btnH + 4.0)
			pauseResumeButton.add_theme_font_size_override("font_size", 22 if isPortrait else 18)
		if is_instance_valid(pauseContinueSafeButton):
			pauseContinueSafeButton.custom_minimum_size = Vector2(0.0, btnH)
			pauseContinueSafeButton.add_theme_font_size_override("font_size", 20 if isPortrait else 16)
		if is_instance_valid(pauseRetryButton):
			pauseRetryButton.custom_minimum_size = Vector2(0.0, btnH)
			pauseRetryButton.add_theme_font_size_override("font_size", 20 if isPortrait else 16)
		for stepBtn: Button in [pauseOffsetMinusButton, pauseOffsetPlusButton, pauseVolumeMinusButton, pauseVolumePlusButton]:
			if is_instance_valid(stepBtn):
				stepBtn.custom_minimum_size = Vector2(smallBtnW, btnH)
				stepBtn.add_theme_font_size_override("font_size", 19 if isPortrait else 16)
		if is_instance_valid(pauseTitleLabel):
			pauseTitleLabel.add_theme_font_size_override("font_size", 28 if isPortrait else 24)
		if is_instance_valid(pauseSubtitleLabel):
			pauseSubtitleLabel.add_theme_font_size_override("font_size", 17 if isPortrait else 14)
		if is_instance_valid(pauseOffsetLabel):
			pauseOffsetLabel.add_theme_font_size_override("font_size", 20 if isPortrait else 16)
		if is_instance_valid(pauseVolumeLabel):
			pauseVolumeLabel.add_theme_font_size_override("font_size", 20 if isPortrait else 16)
		if is_instance_valid(pauseQualityButton):
			pauseQualityButton.custom_minimum_size = Vector2(0.0, btnH)
			pauseQualityButton.add_theme_font_size_override("font_size", 19 if isPortrait else 16)
		if is_instance_valid(pauseAutoCheckbox):
			pauseAutoCheckbox.custom_minimum_size = Vector2(0.0, btnH)
			pauseAutoCheckbox.add_theme_font_size_override("font_size", 19 if isPortrait else 16)
			pauseAutoCheckbox.text = "自动演示" if isNonDesktopPlatform() else "自动演示 (A)"
		if is_instance_valid(pausePortraitCheckbox):
			pausePortraitCheckbox.custom_minimum_size = Vector2(0.0, btnH)
			pausePortraitCheckbox.add_theme_font_size_override("font_size", 19 if isPortrait else 16)
			pausePortraitCheckbox.visible = not isNonDesktopPlatform()
		if is_instance_valid(pauseHintLabel):
			pauseHintLabel.add_theme_font_size_override("font_size", 15 if isPortrait else 13)
			pauseHintLabel.text = "点击屏幕转向 · 右上角暂停与校准" if isNonDesktopPlatform() else "Esc / 空格 继续 · R 重开 · ←/→ 校准 · A 自动演示"

func shouldShowTouchPauseButton() -> bool:
	if not running or paused or finished or demoModeActive or endingSequenceActive:
		return false
	if isChartStudioOpen() or isStartPageVisible():
		return false
	if is_instance_valid(levelUI) and (levelUI.visible or levelUI.shown):
		return false
	return true

func syncTouchPauseButtonVisibility() -> void:
	if not is_instance_valid(touchPauseButton):
		return
	var wantVisible: bool = shouldShowTouchPauseButton()
	if touchPauseButton.visible != wantVisible:
		touchPauseButton.visible = wantVisible

func computeAvailableSafeSpotTime() -> float:
	if turns.is_empty():
		return 0.0
	if canContinueFromFailure:
		return computeContinueStartTime(lastFailSongTime)
	if running and not introActive and songTime > 1.2:
		return computeContinueStartTime(songTime)
	return 0.0

func syncPauseMenuReadouts() -> void:
	if is_instance_valid(pauseSubtitleLabel):
		var pct: int = clampi(roundi(songTime / maxf(duration, 0.01) * 100.0), 0, 100)
		var chIdx: int = stageAt(songTime)
		var chTitle: String = CHAPTERS[chIdx] if (chIdx >= 0 and chIdx < CHAPTERS.size()) else "01 / 通电与初始化"
		pauseSubtitleLabel.text = "%s  ·  %d%%" % [chTitle, pct]
	if is_instance_valid(pauseOffsetLabel):
		pauseOffsetLabel.text = ("延迟: +%d ms" % offsetMs) if offsetMs > 0 else ("延迟: %d ms" % offsetMs)
	if is_instance_valid(pauseVolumeLabel) and is_instance_valid(player):
		var volPct: int = clampi(roundi(player.musicVolume * 100.0), 0, 100)
		pauseVolumeLabel.text = "音量: %d%%" % volPct
	if is_instance_valid(pauseQualityButton):
		pauseQualityButton.text = "画质档位: %s" % getQualityDisplayLabel()
	if is_instance_valid(pauseContinueSafeButton):
		var safeTime: float = computeAvailableSafeSpotTime()
		var hasSafe: bool = safeTime > 0.05
		pauseContinueSafeButton.visible = hasSafe
		pauseContinueSafeButton.disabled = not hasSafe
		if hasSafe:
			pauseContinueSafeButton.text = "从安全点续练 (%s)" % formatSongTimestamp(safeTime)
	if is_instance_valid(pausePortraitCheckbox):
		pausePortraitCheckbox.visible = not isNonDesktopPlatform()

func setPauseMenuVisible(visibleNow: bool) -> void:
	if is_instance_valid(pauseOverlay):
		pauseOverlay.visible = visibleNow
	if is_instance_valid(pauseAutoPanel):
		pauseAutoPanel.visible = visibleNow
	if visibleNow:
		syncAutoCompleteControls()
		syncPortraitControls()
		syncPauseMenuReadouts()
		layoutPauseAndTouchControls(currentLayoutMode, computeSafeAreaInsets())
	syncTouchPauseButtonVisibility()

func onTouchPauseButtonPressed() -> void:
	var nowUsec: int = Time.get_ticks_usec()
	if nowUsec - lastPauseButtonUsec < 180000:
		return
	lastPauseButtonUsec = nowUsec
	if running and not paused:
		togglePause()

func onPauseResumePressed() -> void:
	if paused:
		togglePause()

func onPauseRetryPressed() -> void:
	retry(automatic)

func onPauseContinueSafeSpotPressed() -> void:
	var safeTime: float = computeAvailableSafeSpotTime()
	if safeTime <= 0.05:
		return
	setPauseMenuVisible(false)
	prepareContinueAtTime(safeTime)
	if is_instance_valid(player):
		player.allowTurn = true
	if automatic:
		call_deferred("resumeFromRevive")

func adjustMusicVolume(deltaVolume: float) -> void:
	if not is_instance_valid(player):
		return
	var nextVol: float = clampf(roundf((player.musicVolume + deltaVolume) * 10.0) / 10.0, 0.0, 1.0)
	player.musicVolume = nextVol
	if is_instance_valid(player.SoundTrack):
		player.SoundTrack.volume_db = linear_to_db(maxf(nextVol, 0.001)) if nextVol > 0.0001 else -80.0
	SetLatency.save_settings(player.musicDelay, player.musicVolume)
	var startPage: StartPage = player.get_node_or_null("StartPage") as StartPage
	if startPage and startPage.visible:
		startPage.set_setting("volume", player.musicVolume)
	syncPauseMenuReadouts()

func onAutoCompleteLabelInput(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		setAutoCompleteEnabled(not automatic, false)
		get_viewport().set_input_as_handled()

func onAutoCompleteCheckboxToggled(isOn: bool) -> void:
	setAutoCompleteEnabled(isOn, false)

func onPauseAutoCheckboxToggled(isOn: bool) -> void:
	setAutoCompleteEnabled(isOn, true)

func syncAutoCompleteControls() -> void:
	if is_instance_valid(autoCompleteCheckbox):
		autoCompleteCheckbox.set_pressed_no_signal(automatic)
	if is_instance_valid(pauseAutoCheckbox):
		pauseAutoCheckbox.set_pressed_no_signal(automatic)
	var startPage: StartPage = player.get_node_or_null("StartPage") as StartPage
	if startPage:
		if is_instance_valid(startPage.setAutoPlay):
			startPage.setAutoPlay.set("_user_set", true)
			startPage.setAutoPlay.set("_active", automatic)
		if is_instance_valid(startPage.autoplayCheckbox):
			startPage.autoplayCheckbox.set_pressed_no_signal(automatic)

func setAutoCompleteEnabled(isOn: bool, applyMidRunTransition: bool = false) -> void:
	automatic = isOn
	if running and isOn:
		usedAutoComplete = true
	syncAutoCompleteControls()
	if applyMidRunTransition and running and not introActive:
		if automatic:
			seekTo(songTime, false)
		else:
			manualClock = songTime
			manualExpectedTurn = nextTurn
	if hud and not turns.is_empty():
		var progress: float = clampf(songTime / maxf(duration, 0.01), 0.0, 1.0)
		var ch: int = stageAt(songTime)
		var cueIdx: int = turns.bsearch(songTime)
		var nextCue: float = turns[cueIdx] - songTime if cueIdx < turns.size() else 2.0
		hud.updateReadout(progress, CHAPTERS[ch], automatic, offsetMs, nextCue)

func wireTemplateLevelUI() -> void:
	if not levelUI:
		return
	levelUI.levelname = player.levelData.levelTitle if player.levelData else "world.execute(me);"
	var replayBtn: Button = levelUI.get_node_or_null("NormalPage/replay") as Button
	if replayBtn:
		if replayBtn.pressed.is_connected(levelUI._on_gamereplay_pressed):
			replayBtn.pressed.disconnect(levelUI._on_gamereplay_pressed)
		if not replayBtn.pressed.is_connected(onLevelUIReplayPressed):
			replayBtn.pressed.connect(onLevelUIReplayPressed)
	var backBtn: Button = levelUI.get_node_or_null("back") as Button
	if backBtn:
		if backBtn.pressed.is_connected(levelUI._on_back_pressed):
			backBtn.pressed.disconnect(levelUI._on_back_pressed)
		if not backBtn.pressed.is_connected(onLevelUIBackPressed):
			backBtn.pressed.connect(onLevelUIBackPressed)
		backBtn.tooltip_text = "返回主界面"
	for btnNode: Node in levelUI.find_children("*", "Button", true, false):
		var btn: Button = btnNode as Button
		if btn != null and btn.pressed.is_connected(levelUI._on_back_pressed):
			btn.pressed.disconnect(levelUI._on_back_pressed)
			if not btn.pressed.is_connected(onLevelUIBackPressed):
				btn.pressed.connect(onLevelUIBackPressed)
			btn.tooltip_text = "返回主界面"
	if is_instance_valid(levelUI.normalPage):
		var collection: HBoxContainer = levelUI.normalPage.get_node("Collectible") as HBoxContainer
		collection.offset_left = -174.0
		collection.offset_right = 174.0
		var crownIcon: TextureRect = collection.get_node("gem_icon").duplicate() as TextureRect
		crownIcon.name = "CrownIcon"
		crownIcon.texture = preload("res://#Template/[Textures]/CrownOutline.png")
		crownIcon.modulate = Color("f2cf7e")
		collection.add_child(crownIcon)
		resultCrownLabel = levelUI.block.duplicate() as Label
		resultCrownLabel.name = "Crowns"
		resultCrownLabel.custom_minimum_size.x = 58.0
		resultCrownLabel.add_theme_color_override("font_color", Color("f2cf7e"))
		collection.add_child(resultCrownLabel)
		resultModeLabel = Label.new()
		resultModeLabel.name = "CompletionMode"
		resultModeLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		resultModeLabel.add_theme_color_override("font_color", Color("93efe3"))
		resultModeLabel.add_theme_font_size_override("font_size", 25)
		resultModeLabel.add_theme_color_override("font_shadow_color", Color("031223"))
		resultModeLabel.add_theme_constant_override("shadow_offset_y", 2)
		levelUI.normalPage.add_child(resultModeLabel)
		levelUI.normalPage.get_node("replay").tooltip_text = "重新开始 (R)"
		resultModeLabel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		resultModeLabel.offset_top = 342.0
		resultModeLabel.offset_bottom = 382.0
		var existingNormalContinue: Button = levelUI.normalPage.get_node_or_null("ContinueHereButton") as Button
		if existingNormalContinue != null:
			normalContinueButton = existingNormalContinue
		else:
			normalContinueButton = createLevelUIContinueButton("ContinueHereButton")
			levelUI.normalPage.add_child(normalContinueButton)
	if is_instance_valid(levelUI.revivePage):
		var question: Label = levelUI.revivePage.get_node("AskingText") as Label
		question.text = "按 E 回到检查点，首次复活消耗 1 顶皇冠\n检查点后的钻石需要重新收集"
		(levelUI.revivePage.get_node("ReviveBackground") as ColorRect).color = Color("071324e6")
		question.add_theme_font_size_override("font_size", 24)
		question.offset_top = -47.0
		question.offset_bottom = 47.0
		question.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		(levelUI.revivePage.get_node("revive") as Button).tooltip_text = "回到检查点 (E)"
		(levelUI.revivePage.get_node("cancel") as Button).tooltip_text = "返回结算页 (Q)"
		var existingReviveContinue: Button = levelUI.revivePage.get_node_or_null("ReviveContinueHereButton") as Button
		if existingReviveContinue != null:
			reviveContinueButton = existingReviveContinue
		else:
			reviveContinueButton = createLevelUIContinueButton("ReviveContinueHereButton")
			reviveContinueButton.text = "C  继续练习 · 保留收集物"
			levelUI.revivePage.add_child(reviveContinueButton)
	for page: Control in [levelUI.normalPage, levelUI.revivePage]:
		var resultShade: TextureRect = TextureRect.new()
		resultShade.name = "ResultShade"
		resultShade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		resultShade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var fade: GradientTexture2D = GradientTexture2D.new()
		fade.gradient = Gradient.new()
		fade.gradient.offsets = PackedFloat32Array([0.0, 0.60, 1.0])
		fade.gradient.colors = PackedColorArray([Color("061423ec"), Color("081427c9"), Color("05122600")])
		fade.fill_to = Vector2.DOWN
		resultShade.texture = fade
		page.add_child(resultShade)
		page.move_child(resultShade, 0)
		resultShade.anchor_right = 1.0
		resultShade.offset_bottom = 510 if page == levelUI.normalPage else 330
		var bar: Panel = page.get_node("ProgressFrame") as Panel
		var frame: StyleBoxFlat = StyleBoxFlat.new()
		frame.bg_color = Color("051421")
		frame.border_color = Color("6998a8")
		frame.set_border_width_all(1)
		frame.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("panel", frame)
		(bar.get_node("Fill") as TextureRect).modulate = Color("86e9dc")
	for path: String in ["NormalPage/replay", "RevivePage/revive", "RevivePage/cancel"]:
		var action: Button = levelUI.get_node(path) as Button
		for state: String in ["normal", "hover", "pressed", "focus"]:
			action.add_theme_stylebox_override(state, normalContinueButton.get_theme_stylebox(state))
		if path.ends_with("cancel"):
			continue
		action.get_node("Icon").hide()
		action.add_theme_font_size_override("font_size", 22)
		action.add_theme_color_override("font_color", Color("97eee3"))
		action.text = "E  回到检查点" if path.ends_with("revive") else "重新开始"
	levelUI.title.add_theme_color_override("font_color", Color("f4d69c"))
	levelUI.block.add_theme_color_override("font_color", Color("ade9ed"))
	syncLevelUIContinueButtons()

func createLevelUIContinueButton(buttonName: String) -> Button:
	var btn: Button = Button.new()
	btn.name = buttonName
	btn.text = "C  继续练习"
	btn.tooltip_text = "从失误前继续练习，保留收集物 (C)"
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 22)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color("f2cf7e"))
	var normalStyle: StyleBoxFlat = StyleBoxFlat.new()
	normalStyle.bg_color = Color(0.04, 0.09, 0.16, 0.96)
	normalStyle.border_color = Color("6babbc")
	normalStyle.set_border_width_all(2)
	normalStyle.set_corner_radius_all(7)
	var hoverStyle: StyleBoxFlat = normalStyle.duplicate() as StyleBoxFlat
	hoverStyle.bg_color = Color(0.11, 0.22, 0.30, 0.95)
	var pressedStyle: StyleBoxFlat = normalStyle.duplicate() as StyleBoxFlat
	pressedStyle.bg_color = Color(0.16, 0.28, 0.38, 0.98)
	btn.add_theme_stylebox_override("normal", normalStyle)
	btn.add_theme_stylebox_override("hover", hoverStyle)
	btn.add_theme_stylebox_override("pressed", pressedStyle)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.anchor_left = 0.5
	btn.anchor_right = 0.5
	btn.anchor_top = 1.0
	btn.anchor_bottom = 1.0
	btn.grow_horizontal = Control.GROW_DIRECTION_BOTH
	btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	btn.pressed.connect(onLevelUIContinueHerePressed)
	return btn

func syncLevelUIContinueButtons() -> void:
	if not is_instance_valid(levelUI):
		return
	resultCrownLabel.text = "%d/3" % LevelManager.crown
	resultModeLabel.visible = LevelManager.GameState == LevelManager.GameStatus.Completed
	if resultModeLabel.visible:
		var mode: String = "一命通关"
		if usedContinue:
			mode = "续练通关"
		elif usedCheckpoint:
			mode = "检查点通关"
		if usedAutoComplete:
			mode = mode + "  ·  使用自动完成" if usedContinue or usedCheckpoint else "自动完成"
		resultModeLabel.text = mode
	var showContinue: bool = canContinueFromFailure and is_instance_valid(player) and not player.isEnd
	var replayBtn: Button = levelUI.get_node_or_null("NormalPage/replay") as Button
	if is_instance_valid(normalContinueButton):
		normalContinueButton.visible = showContinue
		if showContinue:
			normalContinueButton.offset_left = 8.0
			normalContinueButton.offset_right = 232.0
			normalContinueButton.offset_top = -104.0
			normalContinueButton.offset_bottom = -32.0
	if is_instance_valid(replayBtn):
		if showContinue:
			replayBtn.offset_left = -232.0
			replayBtn.offset_right = -8.0
			replayBtn.tooltip_text = "从头重新开始 (R)"
		else:
			replayBtn.offset_left = -141.0
			replayBtn.offset_right = 141.0
			replayBtn.tooltip_text = "重新开始 (R)"
	if is_instance_valid(reviveContinueButton):
		reviveContinueButton.visible = showContinue
		if showContinue:
			reviveContinueButton.offset_left = -177.0
			reviveContinueButton.offset_right = 132.0
			reviveContinueButton.offset_top = -178.0
			reviveContinueButton.offset_bottom = -118.0

func dismissStartPageImmediate() -> void:
	var startPage: StartPage = player.get_node_or_null("StartPage") as StartPage
	if startPage and is_instance_valid(startPage):
		startPage.visible = false

func dismissStartPageAnimated() -> void:
	var startPage: StartPage = player.get_node_or_null("StartPage") as StartPage
	if startPage and is_instance_valid(startPage) and startPage.visible:
		startPageDismissing = true
		startPage.hide_animated()

func isStartPageVisible() -> bool:
	var startPage: StartPage = player.get_node_or_null("StartPage") as StartPage
	return startPage != null and is_instance_valid(startPage) and startPage.visible

func onStartPageRequested() -> void:
	var startPage: StartPage = player.get_node_or_null("StartPage") as StartPage
	if startPageDismissing or (startPage and startPage.aboutVisible):
		return
	var useAuto: bool = automatic
	if is_instance_valid(autoCompleteCheckbox):
		useAuto = useAuto or autoCompleteCheckbox.button_pressed
	if startPage and is_instance_valid(startPage.autoplayCheckbox):
		useAuto = useAuto or startPage.autoplayCheckbox.button_pressed
	requestStart(useAuto)

func onStartPageAutoToggled(isOn: bool) -> void:
	lastStartPageUiClickUsec = Time.get_ticks_usec()
	setAutoCompleteEnabled(isOn, false)

func onStartPageSettingChanged(key: String, value: Variant) -> void:
	lastStartPageUiClickUsec = Time.get_ticks_usec()
	match key:
		"latency":
			offsetMs = roundi(float(value) * 1000.0)
		"antialiasing":
			GraphicsQuality.applyAntialiasing(get_viewport())
		"quality":
			applyPerformanceProfile()

func onStartPageShadowToggled(_isOn: bool) -> void:
	lastStartPageUiClickUsec = Time.get_ticks_usec()
	applyPerformanceProfile()

func onStartPagePostToggled(_isOn: bool) -> void:
	lastStartPageUiClickUsec = Time.get_ticks_usec()
	applyPerformanceProfile()

func isWebProfileActive() -> bool:
	return forceWebProfile or OS.has_feature("web") or OS.get_name() == "Web"

func isMobileWeb() -> bool:
	if not isWebProfileActive():
		return false
	if cachedIsMobileWeb < 0:
		if OS.has_feature("web"):
			var jsRes: Variant = JavaScriptBridge.eval("window.__wemDeviceInfo ? !!window.__wemDeviceInfo.isMobile : (window.matchMedia && window.matchMedia('(pointer: coarse)').matches)", true)
			cachedIsMobileWeb = 1 if bool(jsRes) else 0
		else:
			cachedIsMobileWeb = 1 if portraitMode else 0
	return cachedIsMobileWeb == 1

func getQualityDisplayLabel() -> String:
	match GraphicsQuality.qualityLevel:
		0:
			return "流畅 (低)"
		1:
			return "标准 (中)"
		2:
			return "高清 (高)"
		_:
			return "极高"

func onPauseQualityCyclePressed() -> void:
	var nextLevel: int = (GraphicsQuality.qualityLevel + 1) % 4
	GraphicsQuality.set_level(nextLevel)
	if isWebProfileActive():
		GraphicsQuality.antiAliasLevel = 1 if (not isMobileWeb() and nextLevel >= 2) else 0
		GraphicsQuality.shadowsEnabled = (nextLevel >= 1)
		GraphicsQuality.postProcessEnabled = true
	GraphicsQuality.save_settings()
	applyPerformanceProfile()
	var startPage: StartPage = player.get_node_or_null("StartPage") as StartPage if is_instance_valid(player) else null
	if is_instance_valid(startPage):
		startPage.set_setting("quality", GraphicsQuality.get_quality_label())
		startPage.set_setting("antialiasing", GraphicsQuality.get_antialiasing_label())
		if is_instance_valid(startPage.shadowCheckbox):
			startPage.shadowCheckbox.set_pressed_no_signal(GraphicsQuality.shadowsEnabled)
		if is_instance_valid(startPage.postCheckbox):
			startPage.postCheckbox.set_pressed_no_signal(GraphicsQuality.postProcessEnabled)
	syncPauseMenuReadouts()

func onLevelUIReplayPressed() -> void:
	if not levelUI:
		retry(automatic)
		return
	uiTransitionGeneration += 1
	var myTransition: int = uiTransitionGeneration
	var fadeColor: Color = environment.fog_light_color if environment else Color("0c0d11")
	levelUI.shown = false
	levelUI.HideScreen(
		fadeColor,
		0.22,
		func() -> void:
			if myTransition != uiTransitionGeneration:
				return
			resetLevelInPlace(automatic)
			levelUI.visible = false,
		func() -> void:
			if myTransition != uiTransitionGeneration:
				return
			requestStart(automatic)
	)

func returnToStartPage() -> void:
	uiTransitionGeneration += 1
	resetLevelInPlace(automatic)
	ensureStartPageVisible()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func onLevelUIBackPressed() -> void:
	if not levelUI:
		returnToStartPage()
		return
	uiTransitionGeneration += 1
	var myTransition: int = uiTransitionGeneration
	var fadeColor: Color = environment.fog_light_color if environment else Color("0c0d11")
	levelUI.shown = false
	levelUI.HideScreen(
		fadeColor,
		0.18,
		func() -> void:
			if myTransition != uiTransitionGeneration:
				return
			resetLevelInPlace(automatic)
			ensureStartPageVisible()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE,
		func() -> void:
			if myTransition != uiTransitionGeneration:
				return
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	)

func formatSongTimestamp(timeSec: float) -> String:
	var clamped: float = maxf(0.0, timeSec)
	var mins: int = int(floor(clamped / 60.0))
	var secs: float = clamped - float(mins) * 60.0
	return "%02d:%04.1f" % [mins, secs]

func computeContinueStartTime(failSec: float) -> float:
	var target: float = clampf(failSec - CONTINUE_REWIND_SECONDS, 0.0, maxf(0.0, duration - 0.5))
	while target > 0.0:
		var nextIdx: int = turns.bsearch(target)
		if nextIdx < turns.size():
			target = minf(target, turns[nextIdx] - 0.35)
		if nextIdx > 0 and target < turns[nextIdx - 1] + 0.05:
			target = turns[nextIdx - 1] - 0.35
			continue
		if target <= 0.0:
			break
		var beforeJump: float = target
		for jump: Dictionary in jumpWindows:
			var js: float = float(jump["start"])
			var je: float = float(jump["end"])
			if target >= js - 0.25 and target <= je + 0.25:
				target = js - 0.85
				break
		if target < beforeJump:
			continue
		if not floorSurfaceAt(routePosition(target)).is_empty():
			return target
		target -= 0.1
	return 0.0

func prepareContinueAtTime(targetTime: float) -> void:
	ensureWorldFullyBuilt()
	usedContinue = true
	runGeneration += 1
	if completeGlideTween and completeGlideTween.is_valid():
		completeGlideTween.kill()
	discardSoundTrack()

	get_tree().paused = false
	paused = false
	counting = false
	introActive = false
	introCompleted = true
	running = false
	finished = false
	awaitingReviveStart = true
	canContinueFromFailure = false
	syncLevelUIContinueButtons()

	reviveSongTime = targetTime
	songTime = targetTime
	manualClock = targetTime
	audioClock = targetTime
	audioEnded = false
	lastGroundedSongTime = targetTime
	activeJump = -1

	LevelManager.isEnd = false
	LevelManager.GameState = LevelManager.GameStatus.Waiting
	setPauseMenuVisible(false)
	clearDemoTrail()
	if not demoModeActive and is_instance_valid(player):
		player.noDeath = false
	if is_instance_valid(hud) and is_instance_valid(hud.modal):
		hud.modal.hide()

	get_tree().call_group("death_particles", "queue_free")

	for i: int in range(jumpPads.size()):
		var afterStart: bool = float(jumpWindows[i]["start"]) >= targetTime - 0.15
		jumpPads[i].used = not afterStart
		if afterStart:
			jumpRecords[i]["launched"] = false
			jumpRecords[i]["landed"] = false
			jumpRecords[i]["maximum_height"] = 0.0
			jumpRecords[i]["maximum_drop"] = 0.0

	if finishObject != null and targetTime < duration - 3.0:
		if finishObject.has_method("resetFinish"):
			finishObject.call("resetFinish")
		else:
			finishObject.set("completed", false)
			finishObject.set("completionElapsed", -1.0)

	if mvStory != null:
		mvStory.set("lastCountStep", -1)

	player.freeze = true
	player.isLive = true
	player.isEnd = false
	player.gameStarts = false
	player.delayApplied = false
	player.fly = false
	player.gravity_scale = 1.0
	player.allowCreateTail = true
	player.allowTurn = false
	player.Speed = 0.0
	player.linear_velocity = Vector3.ZERO
	player.ClearPool()
	resetTailBatchMM()
	var pMesh: MeshInstance3D = player.get_node_or_null("MeshInstance3D") as MeshInstance3D
	if is_instance_valid(pMesh):
		pMesh.visible = true

	mvGameplay.restoreAt(targetTime)
	nextTurn = turns.bsearch(targetTime)
	manualExpectedTurn = nextTurn
	manualOnBeatAssist = false
	var continuePos: Vector3 = routePosition(targetTime)
	var surf: Dictionary = floorSurfaceAt(continuePos)
	if not surf.is_empty():
		continuePos.y = float(surf["position"].y) + 0.5
	player.global_position = continuePos
	syncHeading()
	PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, player.global_transform)
	previousPlayerPosition = player.global_position

	updateVoidTileMaterialization(targetTime)
	gemCount = LevelManager.gem
	crownCount = LevelManager.crown
	currentChapter = stageAt(targetTime)

	$WorldEnvironment.environment = environment
	camera.environment = environment
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_aerial_perspective = 0.0
	environment.fog_depth_begin = 44.0
	environment.fog_depth_end = 84.0
	environment.fog_depth_curve = 0.90
	environment.fog_sky_affect = 0.15
	applyShadowSettings()
	snapCameraAndLookTo(targetTime)

	if is_instance_valid(hud) and is_instance_valid(hud.timingLabel):
		var promptPrefix: String = "点击屏幕  从当前位置继续" if isNonDesktopPlatform() else "点击 / 空格  从当前位置继续"
		hud.timingLabel.text = "%s  ·  %s" % [promptPrefix, formatSongTimestamp(targetTime)]

func onLevelUIContinueHerePressed() -> void:
	if not canContinueFromFailure or (is_instance_valid(player) and player.isEnd):
		return
	var targetTime: float = computeContinueStartTime(lastFailSongTime)
	uiTransitionGeneration += 1
	var myTransition: int = uiTransitionGeneration
	if not is_instance_valid(levelUI):
		prepareContinueAtTime(targetTime)
		if is_instance_valid(player):
			player.allowTurn = true
		if automatic:
			call_deferred("resumeFromRevive")
		return
	var fadeColor: Color = environment.fog_light_color if environment else Color("0c0d11")
	levelUI.shown = false
	levelUI.HideScreen(
		fadeColor,
		0.18,
		func() -> void:
			if myTransition != uiTransitionGeneration:
				return
			prepareContinueAtTime(targetTime),
		func() -> void:
			if myTransition != uiTransitionGeneration:
				return
			levelUI.visible = false
			if is_instance_valid(player):
				player.allowTurn = true
			if automatic:
				resumeFromRevive()
	)

func loadChart() -> bool:
	var loadedFromCache: bool = false
	if chartPath == CHART_PATH:
		var cachedChart: Dictionary = WEMRuntimeCache.getChart()
		if not cachedChart.is_empty():
			chart = cachedChart
			loadedFromCache = true
	if not loadedFromCache:
		if not FileAccess.file_exists(chartPath):
			return false
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(chartPath))
		if not parsed is Dictionary:
			return false
		chart = parsed as Dictionary
	var audioPath: String = str(chart.get("audio_path", "Levels/WorldExecuteMe/audio.mp3"))
	if not audioPath.begins_with("res://"):
		audioPath = "res://" + audioPath
	var audio: AudioStream = null
	if OS.has_feature("web"):
		var bridge: Variant = getWebAudioBridge()
		if bridge != null and bool(JavaScriptBridge.eval("typeof window.__wemAudio === 'object' && typeof window.__wemAudio.bindMusicStream === 'function'", true)):
			var placeholder: AudioStreamWAV = AudioStreamWAV.new()
			placeholder.format = AudioStreamWAV.FORMAT_16_BITS
			placeholder.mix_rate = 44100
			placeholder.stereo = true
			placeholder.data = PackedByteArray([0, 0, 0, 0])
			audio = placeholder
			webMusicStreamId = str(placeholder.get_instance_id())
	if audio == null:
		if ResourceLoader.exists(audioPath):
			audio = load(audioPath) as AudioStream
	if not audio:
		push_error("The chart audio could not be loaded: " + audioPath)
		return false
	player.levelData.levelAudioClip = audio
	var rawTurns: Variant = chart.get("turns_ms", [])
	var turnCount: int = 0
	if rawTurns is PackedInt32Array:
		turnCount = (rawTurns as PackedInt32Array).size()
	elif rawTurns is Array:
		turnCount = (rawTurns as Array).size()
	if turnCount <= 0:
		return false
	turns.clear()
	var previous: float = 0.0
	duration = float(chart.get("duration_ms", 212362.449)) / 1000.0
	if rawTurns is PackedInt32Array:
		var packedTurns: PackedInt32Array = rawTurns as PackedInt32Array
		turns.resize(packedTurns.size())
		for i: int in range(packedTurns.size()):
			var time: float = float(packedTurns[i]) / 1000.0
			if not is_finite(time) or time <= previous or time >= duration:
				push_error("Chart times must be finite, strictly increasing and inside the audio.")
				return false
			turns[i] = time
			previous = time
	else:
		for value: Variant in rawTurns:
			var time: float = float(value) / 1000.0
			if not is_finite(time) or time <= previous or time >= duration:
				push_error("Chart times must be finite, strictly increasing and inside the audio.")
				return false
			turns.append(time)
			previous = time
	player.levelData.levelTotalTime = duration
	return true

func makeMaterial(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.62
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material

func applyShadowSettings() -> void:
	applyPerformanceProfile()

func setDirectionalShadowFilterQuality(quality: RenderingServer.ShadowQuality) -> void:
	if lastShadowFilterQuality == int(quality):
		return
	lastShadowFilterQuality = int(quality)
	RenderingServer.directional_soft_shadow_filter_set_quality(quality)

func applyPerformanceProfile() -> void:
	idleStartPageSnapped = false
	var webProfile: bool = isWebProfileActive()
	var q: int = GraphicsQuality.qualityLevel
	var vp: Viewport = get_viewport()
	GraphicsQuality.applyAntialiasing(vp)
	var light: DirectionalLight3D = $BasicOBJ_Group/DirectionalLight3D
	if light:
		light.light_color = Color("fff4e0")
		light.light_energy = 1.05
		light.rotation_degrees = Vector3(-50.0, -34.0, 0.0)
	if webProfile:
		var mobileWeb: bool = isMobileWeb()
		if q <= 0:
			GraphicsQuality.applyShadowAtlasSize(512 if mobileWeb else 1024, true)
			setDirectionalShadowFilterQuality(RenderingServer.SHADOW_QUALITY_HARD)
			if light:
				light.shadow_enabled = false
				light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
				light.directional_shadow_blend_splits = false
				light.directional_shadow_max_distance = 32.0 if mobileWeb else 44.0
			if environment:
				environment.glow_enabled = false
				environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			if skyMaterial:
				skyMaterial.set_shader_parameter("webFastSky", 2.0 if mobileWeb else 1.0)
			if vp:
				vp.scaling_3d_scale = 1.0
			if camera:
				camera.far = 120.0 if mobileWeb else 165.0
			if is_instance_valid(playerLight):
				playerLight.visible = false
			if mvDirection != null:
				mvDirection.set("postAllowed", GraphicsQuality.postProcessEnabled)
				mvDirection.set("webSmartPostEnabled", true)
				mvDirection.set("webMinimalPostEnabled", true)
		elif q == 1:
			GraphicsQuality.applyShadowAtlasSize(512 if mobileWeb else 1024, true)
			setDirectionalShadowFilterQuality(RenderingServer.SHADOW_QUALITY_HARD if mobileWeb else RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
			if light:
				light.shadow_enabled = (not mobileWeb) and GraphicsQuality.shadowsEnabled
				light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
				light.directional_shadow_blend_splits = false
				light.directional_shadow_max_distance = 36.0 if mobileWeb else 52.0
			if environment:
				environment.glow_enabled = false
				environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			if skyMaterial:
				skyMaterial.set_shader_parameter("webFastSky", 2.0 if mobileWeb else 1.0)
			if vp:
				vp.scaling_3d_scale = 1.0
			if camera:
				camera.far = 115.0 if mobileWeb else 210.0
			if is_instance_valid(playerLight):
				playerLight.visible = not mobileWeb
			if mvDirection != null:
				mvDirection.set("postAllowed", GraphicsQuality.postProcessEnabled)
				mvDirection.set("webSmartPostEnabled", true)
				mvDirection.set("webMinimalPostEnabled", false)
		elif q == 2:
			GraphicsQuality.applyShadowAtlasSize(1024 if mobileWeb else 2048, true)
			setDirectionalShadowFilterQuality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW if mobileWeb else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
			if light:
				light.shadow_enabled = GraphicsQuality.shadowsEnabled
				light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if mobileWeb else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				light.directional_shadow_blend_splits = false
				light.directional_shadow_max_distance = 48.0 if mobileWeb else 70.0
			if environment:
				environment.glow_enabled = GraphicsQuality.postProcessEnabled and (not mobileWeb)
				environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			if skyMaterial:
				skyMaterial.set_shader_parameter("webFastSky", 1.0 if mobileWeb else 0.0)
			if vp:
				vp.scaling_3d_scale = 1.0
			if camera:
				camera.far = 180.0 if mobileWeb else 260.0
			if is_instance_valid(playerLight):
				playerLight.visible = true
			if mvDirection != null:
				mvDirection.set("postAllowed", GraphicsQuality.postProcessEnabled)
				mvDirection.set("webSmartPostEnabled", mobileWeb)
				mvDirection.set("webMinimalPostEnabled", false)
		else:
			GraphicsQuality.applyShadowAtlasSize(1024 if mobileWeb else 2048, true)
			setDirectionalShadowFilterQuality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if mobileWeb else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
			if light:
				light.shadow_enabled = GraphicsQuality.shadowsEnabled
				light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if mobileWeb else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				light.directional_shadow_blend_splits = not mobileWeb
				light.directional_shadow_max_distance = 56.0 if mobileWeb else 75.0
			if environment:
				environment.glow_enabled = GraphicsQuality.postProcessEnabled
				environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			if skyMaterial:
				skyMaterial.set_shader_parameter("webFastSky", 1.0 if mobileWeb else 0.0)
			if vp:
				vp.scaling_3d_scale = 1.0
			if camera:
				camera.far = 200.0 if mobileWeb else 260.0
			if is_instance_valid(playerLight):
				playerLight.visible = true
			if mvDirection != null:
				mvDirection.set("postAllowed", GraphicsQuality.postProcessEnabled)
				mvDirection.set("webSmartPostEnabled", false)
				mvDirection.set("webMinimalPostEnabled", false)
	else:
		GraphicsQuality.applyRenderingQuality()
		if light:
			light.shadow_enabled = GraphicsQuality.shadowsEnabled
			light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			light.directional_shadow_blend_splits = true
			light.directional_shadow_max_distance = 75.0
		if environment:
			environment.glow_enabled = GraphicsQuality.postProcessEnabled
			environment.reflected_light_source = Environment.REFLECTION_SOURCE_BG
		if vp:
			vp.scaling_3d_scale = 1.0
		if camera:
			camera.far = 260.0
		if is_instance_valid(playerLight):
			playerLight.visible = true
		if mvDirection != null:
			mvDirection.set("postAllowed", GraphicsQuality.postProcessEnabled)
			mvDirection.set("webSmartPostEnabled", false)
			mvDirection.set("webMinimalPostEnabled", false)
	if mvDirection != null and mvDirection.get("postLayer") != null:
		(mvDirection.get("postLayer") as CanvasLayer).visible = GraphicsQuality.postProcessEnabled
	if is_instance_valid(mvDirection) and mvDirection.has_method("updateWorld"):
		if mvDirectionAcceptsRhythm:
			mvDirection.call("updateWorld", songTime, 0.0, lastRhythmState)
		else:
			mvDirection.call("updateWorld", songTime, 0.0)

func setupWorld() -> void:
	loadArtDirection()
	skyMaterial = ShaderMaterial.new()
	skyMaterial.shader = SKY_SHADER
	var skyResource: Sky = Sky.new()
	skyResource.sky_material = skyMaterial
	skyResource.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	skyResource.radiance_size = Sky.RADIANCE_SIZE_32

	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = skyResource
	environment.background_color = Color("080c10")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("8aa2c8")
	environment.ambient_light_sky_contribution = 0.0
	environment.ambient_light_energy = 0.38
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 0.98
	environment.glow_enabled = GraphicsQuality.postProcessEnabled
	environment.glow_intensity = 0.22
	environment.glow_bloom = 0.0
	environment.glow_hdr_threshold = 0.80
	environment.glow_hdr_scale = 2.2
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color("1b3a42")
	environment.fog_density = 1.0
	environment.fog_aerial_perspective = 0.0
	environment.fog_sky_affect = 0.15
	environment.fog_depth_begin = 44.0
	environment.fog_depth_end = 84.0
	environment.fog_depth_curve = 0.90
	$WorldEnvironment.environment = environment
	camera.environment = environment
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 52.0
	camera.far = 260.0
	GraphicsQuality.applyAntialiasing(get_viewport())
	applyShadowSettings()

	roadMaterial = null

	introRoadMaterial = StandardMaterial3D.new()
	introRoadMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	introRoadMaterial.cull_mode = BaseMaterial3D.CULL_DISABLED
	introRoadMaterial.roughness = 0.78
	introRoadMaterial.metallic = 0.06
	introRoadMaterial.albedo_color = currentFloorColor

	plazaMaterial = null

	rimCopingMaterial = StandardMaterial3D.new()
	rimCopingMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	rimCopingMaterial.vertex_color_use_as_albedo = true
	rimCopingMaterial.vertex_color_is_srgb = true
	rimCopingMaterial.cull_mode = BaseMaterial3D.CULL_DISABLED
	rimCopingMaterial.roughness = 0.52
	rimCopingMaterial.emission_enabled = true
	rimCopingMaterial.emission = Color("67b6ae")
	rimCopingMaterial.emission_energy_multiplier = 0.45

	execIslandBorderMaterial = StandardMaterial3D.new()
	execIslandBorderMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	execIslandBorderMaterial.vertex_color_use_as_albedo = true
	execIslandBorderMaterial.vertex_color_is_srgb = true
	execIslandBorderMaterial.cull_mode = BaseMaterial3D.CULL_DISABLED

	routeInkMaterial = null

	milestoneMaterial = makeMaterial(Color("e8ece6"), 0.18)

	contactShadowMaterial = StandardMaterial3D.new()
	contactShadowMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	contactShadowMaterial.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	contactShadowMaterial.cull_mode = BaseMaterial3D.CULL_DISABLED
	contactShadowMaterial.albedo_color = Color(0.03, 0.04, 0.06, 0.34)

	edgeMaterial = makeMaterial(Color("716a58"))
	headMaterial = makeMaterial(Color("f6e8b9"), 1.35)
	headMaterial.roughness = 0.32
	player.characterMaterial = headMaterial
	player.material = headMaterial
	var playerMesh: MeshInstance3D = player.get_node("MeshInstance3D") as MeshInstance3D
	playerMesh.set_surface_override_material(0, headMaterial)
	playerMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	playerLight = OmniLight3D.new()
	playerLight.name = "PlayerHeadGlowLight"
	playerLight.position = Vector3(0.0, 0.35, 0.0)
	playerLight.omni_range = 3.4
	playerLight.omni_attenuation = 1.35
	playerLight.light_energy = 0.65
	playerLight.light_color = Color("f6e8b9")
	playerLight.shadow_enabled = false
	player.add_child(playerLight)

	worldArt = load("res://Levels/WorldExecuteMe/WorldArt.gd").new()
	worldArt.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(worldArt)
	mvData = WEMRuntimeCache.getMvDirection()
	if mvData.is_empty():
		mvData = JSON.parse_string(FileAccess.get_file_as_string("res://Levels/WorldExecuteMe/mv_direction.json")) as Dictionary
	trackDesign = load("res://Levels/WorldExecuteMe/MVTrackDesign.gd").new()
	trackDesign.build(mvData, duration)
	mvDirection = load("res://Levels/WorldExecuteMe/MVDirection.gd").new()
	mvDirection.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(mvDirection)
	mvDirection.build(self, mvData)
	mvDirectionAcceptsRhythm = methodMaxArgs(mvDirection, "updateWorld") >= 3
	applyPerformanceProfile()
	loadVocalAnalysis()

func methodMaxArgs(targetObj: Object, methodName: String) -> int:
	if targetObj == null:
		return 0
	for mDict: Dictionary in targetObj.get_method_list():
		if str(mDict.get("name", "")) == methodName:
			return (mDict.get("args", []) as Array).size()
	return 0

func loadArtDirection() -> void:
	artDirections.clear()
	var data: Dictionary = WEMRuntimeCache.getArtDirection()
	if data.is_empty():
		data = JSON.parse_string(FileAccess.get_file_as_string("res://Levels/WorldExecuteMe/art_direction.json")) as Dictionary
	for item: Dictionary in data["stages"]:
		var stage: Dictionary = item.duplicate()
		for key: String in ["background", "floor", "obstacle", "ink", "accent", "line"]:
			stage[key] = Color(str(item[key]))
		var shot: Array = item["camera"]
		stage["camera"] = Vector4(float(shot[0]), float(shot[1]), float(shot[2]), float(shot[3]))
		artDirections.append(stage)

func artDirectionIndexAt(time: float) -> int:
	var n: int = artDirections.size()
	if n <= 1:
		return 0
	var idx: int = clampi(_lastArtDirIdx, 0, n - 1)
	if time < float(artDirections[idx]["start"]):
		idx = 0
	while idx + 1 < n and time >= float(artDirections[idx + 1]["start"]):
		idx += 1
	_lastArtDirIdx = idx
	return idx

func artDirectionAt(time: float) -> Dictionary:
	return artDirections[artDirectionIndexAt(time)]

func computeRhythmState(time: float, voice: float) -> Dictionary:
	var clampedVoice: float = clampf(voice, 0.0, 1.0)
	var barWave: float = 0.5 + 0.5 * sin((time - BEAT_OFFSET) * TAU / BAR_SECONDS)
	if time < BEAT_OFFSET:
		return {
			"beatPhase": 0.0,
			"beatPulse": 0.0,
			"halfBarPulse": 0.0,
			"barWave": barWave,
			"avEnergy": clampedVoice,
			"vocalEnv": clampedVoice,
		}
	var tRel: float = maxf(0.0, time - BEAT_OFFSET)
	var beatPhase: float = fposmod(tRel, BEAT_SECONDS) / BEAT_SECONDS
	var beatPulse: float = pow(1.0 - beatPhase, 3.0)
	var halfBarPhase: float = fposmod(tRel, HALF_BAR_SECONDS) / HALF_BAR_SECONDS
	var halfBarPulse: float = pow(1.0 - halfBarPhase, 2.6)
	var avEnergy: float = clampf(maxf(clampedVoice, beatPulse * 0.68 + halfBarPulse * 0.32), 0.0, 1.0)
	return {
		"beatPhase": beatPhase,
		"beatPulse": beatPulse,
		"halfBarPulse": halfBarPulse,
		"barWave": barWave,
		"avEnergy": avEnergy,
		"vocalEnv": clampedVoice,
	}

func initAirborneEvents() -> void:
	airborneEvents.clear()
	airborneStarts.clear()
	airborneEnds.clear()
	airborneGapStarts.clear()
	airborneGapEnds.clear()
	airbornePadStarts.clear()
	airbornePadEnds.clear()
	airbornePadWidths.clear()
	airborneTapers.clear()
	airborneTaperIns.clear()
	airborneTaperOuts.clear()
	airborneApexes.clear()
	jumpWindows.clear()
	var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.81))
	for spec: Dictionary in AIRBORNE_EVENT_SPECS:
		var evStart: float = float(spec["start"])
		var evEnd: float = float(spec["end"])
		if evEnd >= duration:
			continue
		var evKind: String = str(spec["kind"])
		var startY: float = float(spec["startY"])
		var endY: float = float(spec["endY"])
		var apexLift: float = float(spec["apexLift"])
		var showJumpArrow: bool = bool(spec["showJumpArrow"])
		var padStyle: String = str(spec["padStyle"])
		var dy: float = endY - startY
		var gapStart: float = evStart
		var gapEnd: float = evEnd
		var landTime: float = evEnd
		var baseLead: float = 0.55
		var baseTrail: float = 0.65
		var baseTaper: float = 0.45
		var gEff: float = gravity
		var v0: float = 0.0
		var apexY: float = startY
		if evKind == "drop":
			gapStart = evStart + 0.02
			gapEnd = evEnd - 0.12
			baseLead = 0.55
			baseTrail = 0.65
			baseTaper = 0.45
			landTime += 0.03
			var flightDrop: float = maxf(0.25, landTime - gapStart)
			gEff = 2.0 * absf(dy) / (flightDrop * flightDrop)
			v0 = 0.0
			apexY = startY
		elif (evKind == "island_hop" or evKind == "alone_hop") and apexLift <= 0.001 and dy < 0.0:
			# Pure horizontal projectile drop (vy0 == 0, zero upward impulse) between floating islands
			gapStart = evStart + 0.012
			gapEnd = evEnd - 0.012
			baseLead = 0.020 if evKind == "alone_hop" else 0.024
			baseTrail = 0.020 if evKind == "alone_hop" else 0.024
			baseTaper = 0.010 if evKind == "alone_hop" else 0.012
			var flightDropIsl: float = maxf(0.08, evEnd - gapStart)
			gEff = 2.0 * absf(dy) / (flightDropIsl * flightDropIsl)
			v0 = 0.0
			apexY = startY
		else:
			if evKind == "island_hop" or evKind == "pillar_hop" or evKind == "alone_hop":
				gapStart = evStart + 0.012
				gapEnd = evEnd - 0.012
				baseLead = 0.018 if evKind == "pillar_hop" else (0.020 if evKind == "alone_hop" else 0.024)
				baseTrail = 0.018 if evKind == "pillar_hop" else (0.020 if evKind == "alone_hop" else 0.024)
				baseTaper = 0.008 if evKind == "pillar_hop" else (0.010 if evKind == "alone_hop" else 0.012)
			elif evKind == "micro_hop":
				gapStart = evStart + 0.04
				gapEnd = evEnd - 0.07
				baseLead = 0.24
				baseTrail = 0.26
				baseTaper = 0.35
			else:
				gapStart = evStart + 0.10
				gapEnd = evEnd - 0.09
				baseLead = 0.55
				baseTrail = 0.65
				baseTaper = 0.45
			if evKind != "island_hop" and evKind != "pillar_hop" and evKind != "alone_hop":
				landTime += 0.04
			var minFlightJump: float = 0.06 if evKind == "pillar_hop" else (0.08 if (evKind == "island_hop" or evKind == "alone_hop") else 0.25)
			var flightJump: float = maxf(minFlightJump, landTime - evStart)
			var hUp: float = maxf(0.0, dy) + apexLift
			var hDn: float = maxf(0.0, -dy) + apexLift
			var sq: float = (sqrt(2.0 * hUp) + sqrt(2.0 * hDn)) / flightJump
			gEff = sq * sq
			v0 = sqrt(2.0 * gEff * hUp)
			apexY = startY + hUp

		# Dynamically trim padLead / padTrail / tapers so jump pads NEVER swallow adjacent turns
		var prevTurnGap: float = evStart
		var nextTurnGap: float = maxf(0.05, duration - evEnd)
		if not turns.is_empty():
			var prevIdx: int = turns.bsearch(evStart, false) - 1
			if prevIdx >= 0:
				prevTurnGap = maxf(0.03, evStart - turns[prevIdx])
			var nextIdx: int = turns.bsearch(evEnd, true)
			if nextIdx < turns.size():
				nextTurnGap = maxf(0.03, turns[nextIdx] - evEnd)
		var isCompactHop: bool = evKind == "island_hop" or evKind == "pillar_hop" or evKind == "alone_hop"
		var minPadTrim: float = 0.012 if isCompactHop else 0.02
		var padRatio: float = 0.62 if isCompactHop else 0.72
		var taperMin: float = 0.008 if isCompactHop else 0.02
		var taperRatio: float = 0.72 if isCompactHop else 0.85
		var padLead: float = minf(baseLead, maxf(minPadTrim, prevTurnGap * padRatio))
		var padTrail: float = minf(baseTrail, maxf(minPadTrim, nextTurnGap * padRatio))
		var taperIn: float = minf(baseTaper, maxf(taperMin, (prevTurnGap - padLead) * taperRatio))
		var taperOut: float = minf(baseTaper, maxf(taperMin, (nextTurnGap - padTrail) * taperRatio))

		var ev: Dictionary = {
			"id": str(spec["id"]),
			"kind": evKind,
			"start": evStart,
			"end": evEnd,
			"startY": startY,
			"endY": endY,
			"apexLift": apexLift,
			"apexY": apexY,
			"gravityScale": gEff / maxf(gravity, 0.01),
			"launchVelocity": v0,
			"padHalfWidth": float(spec["padHalfWidth"]),
			"gapStart": gapStart,
			"gapEnd": gapEnd,
			"landTime": landTime,
			"padLead": padLead,
			"padTrail": padTrail,
			"taperIn": taperIn,
			"taperOut": taperOut,
			"showJumpArrow": showJumpArrow,
			"padStyle": padStyle,
			"scenicTag": str(spec["scenicTag"]),
		}
		airborneEvents.append(ev)
		airborneStarts.append(evStart)
		airborneEnds.append(evEnd)
		airborneGapStarts.append(gapStart)
		airborneGapEnds.append(gapEnd)
		airbornePadStarts.append(evStart - padLead)
		airbornePadEnds.append(evEnd + padTrail)
		airbornePadWidths.append(float(ev["padHalfWidth"]))
		airborneTapers.append(minf(taperIn, taperOut))
		airborneTaperIns.append(taperIn)
		airborneTaperOuts.append(taperOut)
		airborneApexes.append(apexY)
		jumpWindows.append({
			"id": ev["id"],
			"kind": evKind,
			"start": evStart,
			"end": evEnd,
			"startY": startY,
			"endY": endY,
			"apexY": apexY,
			"padHalfWidth": float(ev["padHalfWidth"]),
			"showJumpArrow": showJumpArrow,
			"padStyle": padStyle,
		})

func getAirborneEvents() -> Array[Dictionary]:
	return airborneEvents

func airborneEventAt(time: float, margin: float = 0.0) -> Dictionary:
	for ev: Dictionary in airborneEvents:
		if time >= float(ev["start"]) - margin and time <= float(ev["end"]) + margin:
			return ev
	return {}

func airborneApexAt(time: float) -> float:
	var bestY: float = plateauHeightAt(time)
	for i: int in range(airborneStarts.size()):
		if time < airborneStarts[i] - 0.35:
			break
		if time <= airborneEnds[i] + 0.35:
			bestY = maxf(bestY, airborneApexes[i])
	return bestY

func isAirborneLocked(time: float) -> bool:
	if activeJump >= 0:
		return true
	for i: int in range(airborneStarts.size()):
		if time < airborneStarts[i]:
			break
		if time <= airborneEnds[i]:
			if i < jumpRecords.size() and bool(jumpRecords[i].get("landed", false)):
				continue
			if i < airborneEvents.size():
				var evKindLock: String = str(airborneEvents[i].get("kind", ""))
				if evKindLock == "island_hop" or evKindLock == "pillar_hop" or evKindLock == "alone_hop":
					continue
			return true
	return false

func inImageryPlaza(time: float) -> bool:
	return trackDesign != null and bool(trackDesign.inImageryPlaza(time))

func inFlushV25IsolationPlaza(time: float) -> bool:
	return time >= 109.22 and time <= 117.92

func routeFormModeAt(time: float) -> String:
	return str(trackDesign.routeFormModeAt(time)) if trackDesign != null else "regular"

func inFlushObstaclePlaza(time: float) -> bool:
	if trackDesign != null:
		return bool(trackDesign.inFlushObstaclePlaza(time))
	return inFlushV25IsolationPlaza(time)

func execIslandGroupInfo(time: float) -> Dictionary:
	# Partition EXECUTION x12 (147.80..158.95s) into 12 cohesive floating island units (0..11) separated by E12_01..11
	if time < 147.80 or time > 158.95:
		return {}
	var boundaries: Array[Vector2] = []
	var curStart: float = 147.80
	for ev: Dictionary in airborneEvents:
		if str(ev.get("kind", "")) != "island_hop" or float(ev["start"]) >= 158.95:
			continue
		var gStart: float = float(ev["gapStart"])
		var gEnd: float = float(ev["gapEnd"])
		boundaries.append(Vector2(curStart, gStart))
		curStart = gEnd
	boundaries.append(Vector2(curStart, 158.95))
	var chosenIdx: int = 0
	var chosenSpan: Vector2 = boundaries[0]
	for idx: int in range(boundaries.size()):
		var span: Vector2 = boundaries[idx]
		if time >= span.x - 0.02 and time <= span.y + 0.02:
			chosenIdx = idx
			chosenSpan = span
			break
		if time > span.y:
			chosenIdx = mini(idx + 1, boundaries.size() - 1)
			chosenSpan = boundaries[chosenIdx]
	var midT: float = clampf((chosenSpan.x + chosenSpan.y) * 0.5, 0.0, duration)
	var midPt: Vector3 = routePosition(midT)
	var pivotY: float = plateauHeightAt(midT) - 0.5
	return {
		"groupIdx": chosenIdx,
		"start": chosenSpan.x,
		"end": chosenSpan.y,
		"pivot": Vector3(midPt.x, pivotY, midPt.z),
	}

func execIslandStageAt(time: float) -> int:
	return int(trackDesign.execIslandStageAt(time)) if trackDesign != null else 0

func isNonRegularPlaza(time: float) -> bool:
	return bool(trackDesign.isNonRegularPlaza(time)) if trackDesign != null else false

func isNarrowDangerZone(time: float) -> bool:
	return trackDesign != null and bool(trackDesign.isNarrowDangerZone(time))

func narrowZoneWeight(time: float) -> float:
	return float(trackDesign.narrowZoneWeight(time)) if trackDesign != null else 0.0

func inJumpRamp(time: float) -> bool:
	for i: int in range(airbornePadStarts.size()):
		if time < airbornePadStarts[i]:
			break
		if time <= airbornePadEnds[i]:
			return true
	return false

func segmentHalfWidth(segIdx: int) -> float:
	if segIdx >= 0 and segIdx < segmentHalfWidths.size():
		return segmentHalfWidths[segIdx]
	return 1.40

func localMinTurnIntervalAt(time: float) -> float:
	if turns.is_empty():
		return duration
	var segIdx: int = clampi(turns.bsearch(time), 0, turns.size())
	var segStart: float = 0.0 if segIdx == 0 else turns[segIdx - 1]
	var segEnd: float = turns[segIdx] if segIdx < turns.size() else duration
	var minInt: float = maxf(0.01, segEnd - segStart)
	if segIdx > 0 and (time - segStart) < 0.14:
		var prevStart: float = 0.0 if segIdx == 1 else turns[segIdx - 2]
		minInt = minf(minInt, maxf(0.01, segStart - prevStart))
	if segIdx < turns.size() and (segEnd - time) < 0.14:
		var nextEnd: float = turns[segIdx + 1] if segIdx + 1 < turns.size() else duration
		minInt = minf(minInt, maxf(0.01, nextEnd - segEnd))
	return minInt

func corridorHalfWidthAt(time: float) -> float:
	var hw: float = float(trackDesign.halfWidthAt(time)) if trackDesign != null else 1.40
	var minInt: float = localMinTurnIntervalAt(time)
	# Adaptive dense-zigzag narrowing prevents wide-corridor self-overlap corner cutting
	if minInt < 0.30:
		var denseCap: float = 1.36 if (time >= 147.80 and time <= 158.95) else 1.30
		hw = minf(hw, denseCap)
	if minInt < 0.175:
		hw = maxf(hw, 1.24)
	elif minInt < 0.24:
		hw = maxf(hw, 1.05)
	for i: int in range(airbornePadStarts.size()):
		var padStart: float = airbornePadStarts[i]
		var taperIn: float = airborneTaperIns[i] if i < airborneTaperIns.size() else airborneTapers[i]
		var taperOut: float = airborneTaperOuts[i] if i < airborneTaperOuts.size() else airborneTapers[i]
		if time < padStart - taperIn:
			break
		var padEnd: float = airbornePadEnds[i]
		if time > padEnd + taperOut:
			continue
		var padW: float = airbornePadWidths[i]
		if time >= padStart and time <= padEnd:
			hw = maxf(hw, padW)
		elif time < padStart:
			var uIn: float = clampf((time - (padStart - taperIn)) / maxf(taperIn, 0.001), 0.0, 1.0)
			hw = maxf(hw, lerpf(hw, padW, uIn))
		else:
			var uOut: float = clampf(((padEnd + taperOut) - time) / maxf(taperOut, 0.001), 0.0, 1.0)
			hw = maxf(hw, lerpf(hw, padW, uOut))
	return clampf(hw, 0.88, 2.55)

func subSpanHalfWidth(_segIdx: int, subStart: float, subEnd: float) -> float:
	return maxf(corridorHalfWidthAt(subStart), maxf(corridorHalfWidthAt((subStart + subEnd) * 0.5), corridorHalfWidthAt(subEnd)))

func corridorClearanceAt(time: float) -> float:
	return corridorHalfWidthAt(time) + 0.30

func stageAt(time: float) -> int:
	var stage: int = 0
	while stage + 1 < STAGE_STARTS.size() and time >= STAGE_STARTS[stage + 1]:
		stage += 1
	return stage

func plateauHeightAt(time: float) -> float:
	# 100% strict piecewise-constant horizontal plateaus (dy/dt == 0 everywhere on walkable road).
	# Every elevation step occurs strictly at the airborne cliff gap midpoint switchTime = (gapStart + gapEnd) * 0.5.
	var t: float = clampf(time, 0.0, duration)
	if t < 14.750:
		return 10.00  # P0: Intro + Ch.01A/1B + P1 + new world (E01 mid = 14.750)
	if t < 38.470:
		return 0.20   # P1: Ch.01C C1 + Ch.02A P2 Blueprint (E02 mid = 38.470)
	if t < 57.950:
		return 1.80   # P2: Ch.02B + Locked Zone A [44.52..55.60] FLAT +1.80m (E03 mid = 57.950)
	if t < 74.440:
		return -3.20  # P3_deep: Ch.03B Deep Pool + SIMULATION si-only plunge + Crown #1 (E04A mid = 74.440)
	if t < 80.460:
		return -11.60 # P3A: Ch.04A Upper Garden Terrace (E04B mid = 80.460)
	if t < 82.300:
		return -15.00 # P3_mid: Ch.04A Suspended Mid Corner Single-Turn Overlook (E04C mid = 82.300)
	if t < 88.035:
		return -18.40 # P3B: Ch.04A Lower Main Courtyard (E04D mid = 88.035)
	if t < 102.360:
		return 3.00   # P4: Ch.04B P4 Sundial (E05 mid = 102.360)
	if t < 126.205:
		return -8.00  # P5: Ch.05A P5 Isolation + Ch.05B Rear Erase (E06 mid = 126.205)
	if t < 135.505:
		return -1.50  # P6: Ch.05B Landing + Ch.06A C4 Launch (E07 mid = 135.505)
	if t < 138.755:
		return -7.00  # P7: C4 Canyon Floor (E08 mid = 138.755)
	if t < 141.7885:
		return -1.80  # P8: Processor Step 0 (E09 mid = 141.7885)
	if t < 143.655:
		return -0.10  # P9: Processor Step 1 (E10 mid = 143.655)
	if t < 145.525:
		return 1.60   # P10: Processor Step 2 launch deck (E11 cloud-cruise mid = 145.525)
	if t < 148.708:
		return 3.25   # P11_01: Execution Island 01 (E12_01 mid = 148.708)
	if t < 149.6105:
		return 3.10   # P11_02: Execution Island 02 (E12_02 mid = 149.6105)
	if t < 150.5505:
		return 2.95   # P11_03: Execution Island 03 (E12_03 mid = 150.5505)
	if t < 151.4715:
		return 2.80   # P11_04: Execution Island 04 (E12_04 mid = 151.4715)
	if t < 152.4005:
		return 2.65   # P11_05: Execution Island 05 (E12_05 mid = 152.4005)
	if t < 153.3175:
		return 2.50   # P11_06: Execution Island 06 (E12_06 mid = 153.3175)
	if t < 154.2415:
		return 2.35   # P11_07: Execution Island 07 (E12_07 mid = 154.2415)
	if t < 155.1585:
		return 2.20   # P11_08: Execution Island 08 (E12_08 mid = 155.1585)
	if t < 156.110:
		return 2.05   # P11_09: Execution Island 09 (E12_09 mid = 156.110)
	if t < 157.0385:
		return 1.90   # P11_10: Execution Island 10 (E12_10 mid = 157.0385)
	if t < 157.943:
		return 1.75   # P11_11: Execution Island 11 (E12_11 mid = 157.943)
	if t < 176.565:
		return 1.60   # P12: Execution Island 12 + Locked Zone B [159.01..162.72] + Crown #2 + Ch.07A Void + P6 (E13 mid = 176.565)
	if t < 188.7600:
		return -1.50  # P13_01: Continuous Floating Draft-Paper Love Scroll (177.18-188.66s, F6 mid = 188.7600)
	if t < 190.6050:
		return -1.95  # P13_02: Alone Island — Though you're free / Marble Freedom Gate (F7 mid = 190.6050)
	if t < 191.0715:
		return -2.40  # P13_03: Alone Island — trapped in / Single-turn pivot islet (F8 mid = 191.0715)
	return -2.85      # P13_04: Alone Island — LO-O-OVE Ruby Sanctuary + Ch.08B C5 + Crown #3 -> FinalPyramid (206.08s)

func heightAt(time: float) -> float:
	return plateauHeightAt(time)

func pathDirection(_time: float, index: int) -> Vector3:
	return Vector3.RIGHT if index % 2 == 0 else Vector3.BACK

func cameraShot(time: float) -> Vector4:
	var theme: Dictionary = artDirectionAt(time)
	var index: int = artDirections.find(theme)
	var previous: Dictionary = artDirections[maxi(0, index - 1)]
	return (previous["camera"] as Vector4).lerp(theme["camera"], smoothstep(float(theme["start"]), float(theme["start"]) + 2.4, time))

func box(parent: Node3D, center: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	var boxMesh: BoxMesh = BoxMesh.new()
	boxMesh.size = size
	instance.mesh = boxMesh
	instance.material_override = material
	instance.position = center
	instance.visibility_range_end = 165.0
	instance.visibility_range_end_margin = 18.0
	parent.add_child(instance)
	return instance

func routeWidthAt(time: float) -> float:
	return corridorHalfWidthAt(time) * 2.0

func inGap(time: float) -> bool:
	for i: int in range(airborneGapStarts.size()):
		if time <= airborneGapStarts[i]:
			return false
		if time < airborneGapEnds[i]:
			return true
	return false

func beginIncrementalBuildRoute() -> void:
	points.clear()
	segmentVelocities.clear()
	segmentHalfWidths.clear()
	routeSections.clear()
	initAirborneEvents()

	for ev: Dictionary in airborneEvents:
		routeSections.append({
			"id": str(ev["id"]),
			"start": float(ev["start"]),
			"end": float(ev["end"]),
			"kind": "jump",
			"airborneKind": str(ev["kind"]),
			"halfWidth": float(ev["padHalfWidth"]),
			"showJumpArrow": bool(ev["showJumpArrow"]),
			"padStyle": str(ev["padStyle"]),
		})

	points.append(START)
	var cursor: Vector3 = START
	var previous: float = 0.0
	var times: PackedFloat64Array = turns.duplicate()
	times.append(duration)
	for index: int in range(times.size()):
		var interval: float = times[index] - previous
		var midTime: float = (times[index] + previous) * 0.5
		var planar: Vector3 = pathDirection(midTime, index)
		var end: Vector3 = cursor + planar * SPEED * interval
		end.y = heightAt(times[index])
		segmentVelocities.append(planar * SPEED)
		points.append(end)
		var segHw: float = maxf(corridorHalfWidthAt(previous + 0.005), maxf(corridorHalfWidthAt(midTime), corridorHalfWidthAt(times[index] - 0.005)))
		segmentHalfWidths.append(segHw)
		cursor = end
		previous = times[index]

	routeTable = load("res://Levels/WorldExecuteMe/RouteTable.gd").new()
	var halfWidths: PackedFloat64Array = []
	for index: int in range(times.size()):
		var fromTime: float = 0.0 if index == 0 else times[index - 1]
		var toTime: float = times[index]
		var segHw: float = segmentHalfWidths[index]
		for ev: Dictionary in airborneEvents:
			var padLead: float = float(ev["padLead"])
			var padTrail: float = float(ev["padTrail"])
			if float(ev["end"]) + padTrail >= fromTime and float(ev["start"]) - padLead <= toTime:
				segHw = maxf(segHw, float(ev["padHalfWidth"]))
		halfWidths.append(segHw)
	routeTable.setRoute(points, halfWidths)
	road.add_child(routeTable)

	for stage: int in range(STAGE_STARTS.size()):
		routeSections.append({"start": STAGE_STARTS[stage], "end": STAGE_STARTS[stage + 1] if stage < 7 else duration, "kind": "platform" if stage != 4 else "narrow", "halfWidth": routeWidthAt(STAGE_STARTS[stage]) * 0.5})

	floorBody = StaticBody3D.new()
	floorBody.name = "VisibleFloorCollision"
	floorBody.collision_layer = 2
	floorBody.collision_mask = 0
	road.add_child(floorBody)

	voidMaterializePairs.clear()
	roadPerformPairs.clear()
	crownExclusions.clear()
	mvDetails = null
	mvStory = null
	finishObject = null
	subjectCacheBuilt = false
	mvGameplay = load("res://Levels/WorldExecuteMe/LyricRoad.gd").new()
	mvGameplay.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(mvGameplay)
	# Phase 0: build Chapter 1 opening (0..28s) synchronously so StartPage & Ch.01 are 100% ready on Frame 1
	mvGameplay.beginBuild(self, 28.0)

	introDirection = pathDirection(0.0, 0)
	introStart = START - introDirection * (SPEED * INTRO_SECONDS)
	buildIntroRunway()
	buildRouteLane()

	worldArt.setRouteSections(routeSections)
	worldArt.buildWorld(points, turns, duration)

	mvArchitecture = load("res://Levels/WorldExecuteMe/MVArchitecture.gd").new()
	mvArchitecture.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(mvArchitecture)
	mvArchitecture.beginBuild(self, 3)
	mvArchAcceptsRhythm = methodMaxArgs(mvArchitecture, "updateWorld") >= 4

	bgJumpGlowTex = JumpPadVisual.glowTexture()
	bgBuiltJumpCount = 0
	while bgBuiltJumpCount < airborneEvents.size() and float(airborneEvents[bgBuiltJumpCount]["start"]) <= 26.0:
		buildJumpAtIndex(bgBuiltJumpCount, bgJumpGlowTex)
		bgBuiltJumpCount += 1

	collectibles.clear()
	crownCheckpoints.clear()
	bgBuiltDiamondCount = 0
	buildDiamondCollectible(0, safeCollectibleTime(duration * 0.08))
	bgBuiltDiamondCount = 1

	bgBuildStep = 0
	bgBuildComplete = false
	bgStartFramesWaited = 0
	syncHeading()

func stepBackgroundWorldBuild(budgetUsec: int = 8000) -> void:
	if bgBuildComplete:
		return
	var startedUsec: int = Time.get_ticks_usec()
	while not bgBuildComplete:
		match bgBuildStep:
			0:
				var rem: int = -1 if budgetUsec < 0 else maxi(1000, budgetUsec - (Time.get_ticks_usec() - startedUsec))
				if mvGameplay.stepBuildSurface(0.0, rem):
					bgBuildStep = 1
				elif budgetUsec > 0:
					return
			1:
				var remStages: int = -1 if budgetUsec < 0 else maxi(1000, budgetUsec - (Time.get_ticks_usec() - startedUsec))
				if mvGameplay.stepRemainingStages(remStages):
					bgBuildStep = 2
				elif budgetUsec > 0:
					return
			2:
				mvDetails = load("res://Levels/WorldExecuteMe/MVDetailWorld.gd").new()
				mvDetails.process_mode = Node.PROCESS_MODE_PAUSABLE
				add_child(mvDetails)
				mvDetails.build(self, {"details": [mvData["details"][-1]]})
				bgBuildStep = 3
			3:
				bgPendingStoryScript = load("res://Levels/WorldExecuteMe/MVStoryWorld.gd") as Script
				bgBuildStep = 4
			4:
				var storyNode: Node3D = bgPendingStoryScript.new()
				bgPendingStoryScript = null
				storyNode.process_mode = Node.PROCESS_MODE_PAUSABLE
				add_child(storyNode)
				storyNode.build(self, mvData)
				mvStory = storyNode
				mvStoryAcceptsRhythm = methodMaxArgs(mvStory, "updateWorld") >= 5
				if is_instance_valid(mvGameplay) and mvGameplay.get("eraseStage") != null:
					var erStage: Node = mvGameplay.get("eraseStage") as Node
					if is_instance_valid(erStage) and erStage.has_method("ensureMouthCaches"):
						erStage.call("ensureMouthCaches")
				subjectCacheBuilt = false
				bgBuildStep = 5
			5:
				var remArch: int = -1 if budgetUsec < 0 else maxi(1000, budgetUsec - (Time.get_ticks_usec() - startedUsec))
				if mvArchitecture.stepBuild(remArch):
					bgBuildStep = 6
				elif budgetUsec > 0:
					return
			6:
				if bgJumpGlowTex == null:
					bgJumpGlowTex = JumpPadVisual.glowTexture()
				while bgBuiltJumpCount < airborneEvents.size():
					buildJumpAtIndex(bgBuiltJumpCount, bgJumpGlowTex)
					bgBuiltJumpCount += 1
					if budgetUsec > 0 and (Time.get_ticks_usec() - startedUsec) >= budgetUsec:
						return
				if not is_instance_valid(cliffEdgeFunnel):
					cliffEdgeFunnel = CliffEdgeFunnel.new()
					road.add_child(cliffEdgeFunnel)
					cliffEdgeFunnel.build(self)
				bgBuildStep = 7
			7:
				finishObject = load("res://Levels/WorldExecuteMe/MVFinish.gd").new()
				finishObject.process_mode = Node.PROCESS_MODE_PAUSABLE
				road.add_child(finishObject)
				finishObject.build(self)
				bgBuildStep = 8
			8:
				var diamondFracs: Array[float] = [0.08, 0.17, 0.26, 0.35, 0.44, 0.53, 0.62, 0.71, 0.82, 0.91]
				while bgBuiltDiamondCount < 10:
					buildDiamondCollectible(bgBuiltDiamondCount, safeCollectibleTime(duration * diamondFracs[bgBuiltDiamondCount]))
					bgBuiltDiamondCount += 1
					if budgetUsec > 0 and (Time.get_ticks_usec() - startedUsec) >= budgetUsec:
						return
				var crownTimes: Array[float] = [
					clampf(73.26, 1.2, duration - 1.2),
					clampf(159.16, 1.2, duration - 1.2),
					safeCheckpointTime(minf(204.65, duration - 1.2)),
				]
				for cIdx: int in range(3):
					buildCrownCheckpoint(cIdx, crownTimes[cIdx])
				bgBuildStep = 9
			9:
				buildMilestones()
				bgBuildComplete = true
				if is_instance_valid(mvGameplay):
					mvGameplay.updateWorld(songTime, 0.0)
				if is_instance_valid(mvStory):
					var vNow: float = vocalEnergy(songTime)
					var rNow: Dictionary = computeRhythmState(songTime, vNow)
					if mvStoryAcceptsRhythm:
						mvStory.call("updateWorld", songTime, player.global_position, 0.0, vNow, rNow)
					else:
						mvStory.updateWorld(songTime, player.global_position, 0.0, vNow)
				if is_instance_valid(mvDetails):
					mvDetails.updateWorld(songTime, player.global_position, 0.0, vocalEnergy(songTime))
				return
		if budgetUsec > 0 and (Time.get_ticks_usec() - startedUsec) >= budgetUsec:
			return

func ensureWorldFullyBuilt() -> void:
	if bgBuildComplete:
		return
	stepBackgroundWorldBuild(-1)

func ensureWorldBuiltUpTo(targetTime: float) -> void:
	if bgBuildComplete:
		return
	if targetTime >= 16.0:
		ensureWorldFullyBuilt()

func buildRoute() -> void:
	beginIncrementalBuildRoute()
	ensureWorldFullyBuilt()

func clipObstaclePolygon(polygon: PackedVector2Array, clearance: float = -1.0) -> Array[PackedVector2Array]:
	return routeTable.clipObstaclePolygon(polygon, clearance)

func clipFloorOutline(outline: PackedVector2Array, origin: Vector2, normal: Vector2) -> PackedVector2Array:
	var clipped: PackedVector2Array = []
	var previous: Vector2 = outline[-1]
	var previousDistance: float = (previous - origin).dot(normal)
	for point: Vector2 in outline:
		var distance: float = (point - origin).dot(normal)
		if (distance >= 0.0) != (previousDistance >= 0.0):
			clipped.append(previous.lerp(point, previousDistance / (previousDistance - distance)))
		if distance >= 0.0:
			clipped.append(point)
		previous = point
		previousDistance = distance
	return clipped

func ensureCounterClockwise(poly: PackedVector2Array) -> PackedVector2Array:
	var cleaned: PackedVector2Array = []
	for pt: Vector2 in poly:
		if cleaned.is_empty() or cleaned[-1].distance_to(pt) > 0.0005:
			cleaned.append(pt)
	if cleaned.size() > 1 and cleaned[0].distance_to(cleaned[-1]) <= 0.0005:
		cleaned.remove_at(cleaned.size() - 1)
	if cleaned.size() >= 3 and Geometry2D.is_polygon_clockwise(cleaned):
		cleaned.reverse()
	return cleaned

func deckTopAtXZ(x: float, z: float, minClampTime: float = -1.0, maxClampTime: float = -1.0) -> float:
	if segmentVelocities.is_empty() or points.is_empty():
		return START.y - 0.5
	var progressSec: float = ((x - START.x) + (z - START.z)) / SPEED
	if minClampTime >= 0.0:
		progressSec = maxf(progressSec, minClampTime)
	if maxClampTime >= 0.0:
		progressSec = minf(progressSec, maxClampTime)
	if progressSec <= 0.0:
		return START.y - 0.5
	if progressSec >= duration:
		return plateauHeightAt(duration) - 0.5
	return plateauHeightAt(progressSec) - 0.5

func emitFlatSideQuad(builder: SurfaceTool, topLeft: Vector3, botLeft: Vector3, botRight: Vector3, topRight: Vector3, normal: Vector3, topColor: Color, botColor: Color, uvLeft: Vector2, uvRight: Vector2, uv2Val: Vector2) -> void:
	builder.set_normal(normal)
	builder.set_color(topColor)
	builder.set_uv(uvLeft)
	builder.set_uv2(uv2Val)
	builder.add_vertex(topLeft)
	builder.set_normal(normal)
	builder.set_color(topColor)
	builder.set_uv(uvRight)
	builder.set_uv2(uv2Val)
	builder.add_vertex(topRight)
	builder.set_normal(normal)
	builder.set_color(botColor)
	builder.set_uv(uvRight)
	builder.set_uv2(uv2Val)
	builder.add_vertex(botRight)

	builder.set_normal(normal)
	builder.set_color(topColor)
	builder.set_uv(uvLeft)
	builder.set_uv2(uv2Val)
	builder.add_vertex(topLeft)
	builder.set_normal(normal)
	builder.set_color(botColor)
	builder.set_uv(uvRight)
	builder.set_uv2(uv2Val)
	builder.add_vertex(botRight)
	builder.set_normal(normal)
	builder.set_color(botColor)
	builder.set_uv(uvLeft)
	builder.set_uv2(uv2Val)
	builder.add_vertex(botLeft)

func nextIslandHopGapDistForSegment(segIdx: int, segEndTime: float) -> float:
	if segIdx < 0 or segIdx + 1 >= segmentVelocities.size():
		return -1.0
	for ev: Dictionary in airborneEvents:
		if str(ev["kind"]) != "island_hop":
			continue
		var gapStart: float = float(ev["gapStart"])
		if gapStart > segEndTime + 0.001 and gapStart - segEndTime < 0.14:
			return (gapStart - segEndTime) * SPEED
	return -1.0

func emitFlatOverhangWingSlice(
	builder: SurfaceTool,
	center: Vector3,
	wingY: float,
	bottomY: float,
	c0: float,
	c1: float,
	crossCoord: float,
	minOff0: float,
	maxOff0: float,
	minOff1: float,
	maxOff1: float,
	uMin0: float,
	uMax0: float,
	uMin1: float,
	uMax1: float,
	isNegWing: bool,
	alongX: bool,
	capStart: bool,
	capEnd: bool,
	corniceDepth: float,
	topTint: Color,
	corniceTopTint: Color,
	corniceBottomTint: Color,
	skirtUpperTint: Color,
	skirtLowerTint: Color,
	underTint: Color,
	t0: float,
	t1: float,
	uv2Data: Vector2
) -> void:
	var span0: float = maxOff0 - minOff0
	var span1: float = maxOff1 - minOff1
	if c1 - c0 < 0.004 or (span0 < 0.004 and span1 < 0.004):
		return
	var p0x: float = c0 if alongX else (crossCoord + minOff0)
	var p0z: float = (crossCoord + minOff0) if alongX else c0
	var p1x: float = c0 if alongX else (crossCoord + minOff1)
	var p1z: float = (crossCoord + maxOff0) if alongX else c1
	var p2x: float = c1 if alongX else (crossCoord + maxOff1)
	var p2z: float = (crossCoord + maxOff1) if alongX else c1
	var p3x: float = c1 if alongX else (crossCoord + maxOff0)
	var p3z: float = (crossCoord + minOff1) if alongX else c0

	var v0: Vector3 = Vector3(p0x, wingY, p0z) - center
	var v1: Vector3 = Vector3(p1x, wingY, p1z) - center
	var v2: Vector3 = Vector3(p2x, wingY, p2z) - center
	var v3: Vector3 = Vector3(p3x, wingY, p3z) - center
	var uv0: Vector2 = Vector2(uMin0, t0)
	var uv1: Vector2 = Vector2(uMax0, t0) if alongX else Vector2(uMin1, t1)
	var uv2Vert: Vector2 = Vector2(uMax1, t1)
	var uv3: Vector2 = Vector2(uMin1, t1) if alongX else Vector2(uMax0, t0)

	var quadVerts: Array[Vector3] = [v0, v1, v2, v3]
	var quadUvs: Array[Vector2] = [uv0, uv1, uv2Vert, uv3]
	var wingThick: float = maxf(0.04, wingY - bottomY)
	var wingCornice: float = minf(corniceDepth, wingThick)
	var topTriIdx: Array[Vector3i] = [Vector3i(0, 2, 1), Vector3i(0, 3, 2)]
	for tri: Vector3i in topTriIdx:
		var fa: Vector3 = quadVerts[tri.x]
		var fb: Vector3 = quadVerts[tri.y]
		var fc: Vector3 = quadVerts[tri.z]
		if absf((fb - fa).cross(fc - fa).y) < 0.000001:
			continue
		for k: int in [tri.x, tri.y, tri.z]:
			builder.set_normal(Vector3.UP)
			builder.set_color(topTint)
			builder.set_uv(quadUvs[k])
			builder.set_uv2(uv2Data)
			builder.add_vertex(quadVerts[k])
		for k: int in [tri.z, tri.y, tri.x]:
			builder.set_normal(Vector3.DOWN)
			builder.set_color(underTint)
			builder.set_uv(quadUvs[k])
			builder.set_uv2(uv2Data)
			builder.add_vertex(quadVerts[k] - Vector3.UP * wingThick)

	var startEdge: int = 0 if alongX else 3
	var endEdge: int = 2 if alongX else 1
	var innerEdge: int = (1 if isNegWing else 3) if alongX else (2 if isNegWing else 0)
	for edge: int in range(4):
		if edge == innerEdge:
			continue
		if edge == startEdge and (not capStart or span0 < 0.004):
			continue
		if edge == endEdge and (not capEnd or span1 < 0.004):
			continue
		var nextEdge: int = (edge + 1) % 4
		var a: Vector3 = quadVerts[edge]
		var b: Vector3 = quadVerts[nextEdge]
		var edgeVec: Vector3 = Vector3(b.x - a.x, 0.0, b.z - a.z)
		if edgeVec.length_squared() < 0.000001:
			continue
		var edgeNormal: Vector3 = edgeVec.cross(Vector3.UP).normalized()
		var aCornice: Vector3 = a - Vector3.UP * wingCornice
		var bCornice: Vector3 = b - Vector3.UP * wingCornice
		var aDeep: Vector3 = a - Vector3.UP * wingThick
		var bDeep: Vector3 = b - Vector3.UP * wingThick
		var uvA: Vector2 = quadUvs[edge]
		var uvB: Vector2 = quadUvs[nextEdge]
		emitFlatSideQuad(builder, a, aCornice, bCornice, b, edgeNormal, corniceTopTint, corniceBottomTint, uvA, uvB, uv2Data)
		if wingThick - wingCornice > 0.004:
			emitFlatSideQuad(builder, aCornice, aDeep, bDeep, bCornice, edgeNormal, skirtUpperTint, skirtLowerTint, uvA, uvB, uv2Data)

func emitCollisionQuad(colBuilder: SurfaceTool, topLeft: Vector3, botLeft: Vector3, botRight: Vector3, topRight: Vector3, normal: Vector3) -> void:
	colBuilder.set_normal(normal)
	colBuilder.add_vertex(topLeft)
	colBuilder.set_normal(normal)
	colBuilder.add_vertex(topRight)
	colBuilder.set_normal(normal)
	colBuilder.add_vertex(botRight)
	colBuilder.set_normal(normal)
	colBuilder.add_vertex(topLeft)
	colBuilder.set_normal(normal)
	colBuilder.add_vertex(botRight)
	colBuilder.set_normal(normal)
	colBuilder.add_vertex(botLeft)

func emitFlatHorizontalQuadSlice(
	builder: SurfaceTool,
	colBuilder: SurfaceTool,
	chunkFaces: Array[PackedVector3Array],
	center: Vector3,
	deckY: float,
	c0: float,
	c1: float,
	crossCoord: float,
	coreNeg0: float,
	corePos0: float,
	coreNeg1: float,
	corePos1: float,
	negHw0: float,
	posHw0: float,
	negHw1: float,
	posHw1: float,
	coreRefHw0: float,
	coreRefHw1: float,
	wingDrop: float,
	alongX: bool,
	capStart: bool,
	capEnd: bool,
	skirtDepth: float,
	corniceDepth: float,
	topTint: Color,
	corniceTopTint: Color,
	corniceBottomTint: Color,
	skirtUpperTint: Color,
	skirtLowerTint: Color,
	underTint: Color,
	t0: float,
	t1: float,
	segMode: float,
	blockHash: float
) -> void:
	if c1 - c0 < 0.004 or (coreNeg0 + corePos0) < 0.004 or (coreNeg1 + corePos1) < 0.004:
		return
	var p0x: float = c0 if alongX else (crossCoord - coreNeg0)
	var p0z: float = (crossCoord - coreNeg0) if alongX else c0
	var p1x: float = c0 if alongX else (crossCoord - coreNeg1)
	var p1z: float = (crossCoord + corePos0) if alongX else c1
	var p2x: float = c1 if alongX else (crossCoord + corePos1)
	var p2z: float = (crossCoord + corePos1) if alongX else c1
	var p3x: float = c1 if alongX else (crossCoord + corePos0)
	var p3z: float = (crossCoord - coreNeg1) if alongX else c0
	# Strictly flat horizontal vertices: single scalar deckY, zero deckTopAtXZ slope sampling
	var v0: Vector3 = Vector3(p0x, deckY, p0z) - center
	var v1: Vector3 = Vector3(p1x, deckY, p1z) - center
	var v2: Vector3 = Vector3(p2x, deckY, p2z) - center
	var v3: Vector3 = Vector3(p3x, deckY, p3z) - center
	var uv0: Vector2 = Vector2(-1.0, t0)
	var uv1: Vector2 = Vector2(1.0, t0) if alongX else Vector2(-1.0, t1)
	var uv2Vert: Vector2 = Vector2(1.0, t1)
	var uv3: Vector2 = Vector2(-1.0, t1) if alongX else Vector2(1.0, t0)
	var uv2Data: Vector2 = Vector2(segMode, blockHash)

	var quadVerts: Array[Vector3] = [v0, v1, v2, v3]
	var quadUvs: Array[Vector2] = [uv0, uv1, uv2Vert, uv3]
	var topTriIdx: Array[Vector3i] = [Vector3i(0, 2, 1), Vector3i(0, 3, 2)]
	var colThick: float = minf(0.28, skirtDepth)
	for tri: Vector3i in topTriIdx:
		var fa: Vector3 = quadVerts[tri.x]
		var fb: Vector3 = quadVerts[tri.y]
		var fc: Vector3 = quadVerts[tri.z]
		var worldFace: PackedVector3Array = PackedVector3Array([fa + center, fb + center, fc + center])
		registerFloorSurface(worldFace)
		chunkFaces.append(worldFace)
		for k: int in [tri.x, tri.y, tri.z]:
			builder.set_normal(Vector3.UP)
			builder.set_color(topTint)
			builder.set_uv(quadUvs[k])
			builder.set_uv2(uv2Data)
			builder.add_vertex(quadVerts[k])
			if colBuilder != null:
				colBuilder.set_normal(Vector3.UP)
				colBuilder.add_vertex(quadVerts[k])
		for k: int in [tri.z, tri.y, tri.x]:
			builder.set_normal(Vector3.DOWN)
			builder.set_color(underTint)
			builder.set_uv(quadUvs[k])
			builder.set_uv2(uv2Data)
			builder.add_vertex(quadVerts[k] - Vector3.UP * skirtDepth)
			if colBuilder != null:
				colBuilder.set_normal(Vector3.DOWN)
				colBuilder.add_vertex(quadVerts[k] - Vector3.UP * colThick)

	var hasNegWing: bool = (negHw0 > coreNeg0 + 0.004) or (negHw1 > coreNeg1 + 0.004)
	var hasPosWing: bool = (posHw0 > corePos0 + 0.004) or (posHw1 > corePos1 + 0.004)
	var negEdge: int = 3 if alongX else 0
	var posEdge: int = 1 if alongX else 2
	var startEdge: int = 0 if alongX else 3
	var endEdge: int = 2 if alongX else 1
	var effCornice: float = minf(corniceDepth, skirtDepth)

	# Edge indices: 0:(v0->v1), 1:(v1->v2), 2:(v2->v3), 3:(v3->v0)
	for edge: int in range(4):
		var isStartCap: bool = edge == startEdge
		var isEndCap: bool = edge == endEdge
		if isStartCap and not capStart:
			continue
		if isEndCap and not capEnd:
			continue
		var nextEdge: int = (edge + 1) % 4
		var a: Vector3 = quadVerts[edge]
		var b: Vector3 = quadVerts[nextEdge]
		var edgeVec: Vector3 = Vector3(b.x - a.x, 0.0, b.z - a.z)
		if edgeVec.length_squared() < 0.000001:
			continue
		var edgeNormal: Vector3 = edgeVec.cross(Vector3.UP).normalized()
		if colBuilder != null:
			emitCollisionQuad(colBuilder, a, a - Vector3.UP * colThick, b - Vector3.UP * colThick, b, edgeNormal)
		var uvA: Vector2 = quadUvs[edge]
		var uvB: Vector2 = quadUvs[nextEdge]
		if (edge == negEdge and hasNegWing) or (edge == posEdge and hasPosWing):
			if wingDrop > 0.002:
				emitFlatSideQuad(builder, a, a - Vector3.UP * wingDrop, b - Vector3.UP * wingDrop, b, edgeNormal, corniceTopTint, corniceBottomTint, uvA, uvB, uv2Data)
			continue
		var aCornice: Vector3 = a - Vector3.UP * effCornice
		var bCornice: Vector3 = b - Vector3.UP * effCornice
		var aDeep: Vector3 = a - Vector3.UP * skirtDepth
		var bDeep: Vector3 = b - Vector3.UP * skirtDepth
		emitFlatSideQuad(builder, a, aCornice, bCornice, b, edgeNormal, corniceTopTint, corniceBottomTint, uvA, uvB, uv2Data)
		if skirtDepth - effCornice > 0.004:
			emitFlatSideQuad(builder, aCornice, aDeep, bDeep, bCornice, edgeNormal, skirtUpperTint, skirtLowerTint, uvA, uvB, uv2Data)

	var wingY: float = deckY - wingDrop
	var bottomY: float = deckY - skirtDepth
	var ref0: float = maxf(coreRefHw0, 0.01)
	var ref1: float = maxf(coreRefHw1, 0.01)
	if hasNegWing:
		emitFlatOverhangWingSlice(
			builder, center, wingY, bottomY, c0, c1, crossCoord,
			-negHw0, -coreNeg0, -negHw1, -coreNeg1,
			-negHw0 / ref0, -1.0, -negHw1 / ref1, -1.0,
			true, alongX, capStart, capEnd, corniceDepth,
			topTint, corniceTopTint, corniceBottomTint, skirtUpperTint, skirtLowerTint, underTint,
			t0, t1, uv2Data
		)
	if hasPosWing:
		emitFlatOverhangWingSlice(
			builder, center, wingY, bottomY, c0, c1, crossCoord,
			corePos0, posHw0, corePos1, posHw1,
			1.0, posHw0 / ref0, 1.0, posHw1 / ref1,
			false, alongX, capStart, capEnd, corniceDepth,
			topTint, corniceTopTint, corniceBottomTint, skirtUpperTint, skirtLowerTint, underTint,
			t0, t1, uv2Data
		)

func buildOrthogonalSegmentPlatform(segIdx: int, subStart: float, subEnd: float, isFirstSub: bool, isLastSub: bool) -> void:
	# Hard invariant: zero elevation change inside any non-gap road sub-segment
	assert(absf(plateauHeightAt(subStart) - plateauHeightAt(subEnd)) < 1e-4, "Sub-segment crossed plateau boundary: %.3f..%.3f" % [subStart, subEnd])
	var a: Vector3 = routePosition(subStart)
	var b: Vector3 = routePosition(subEnd)
	var middle: float = (subStart + subEnd) * 0.5
	var alongX: bool = segIdx % 2 == 0
	var hwStart: float = corridorHalfWidthAt(subStart)
	var hwEnd: float = corridorHalfWidthAt(subEnd)
	var segStartTime: float = 0.0 if segIdx == 0 else turns[segIdx - 1]
	var segEndTime: float = turns[segIdx] if segIdx < turns.size() else duration
	var prevCornerCovered: bool = segIdx > 0 and not inGap(segStartTime - 0.02) and not inFlushObstaclePlaza(subStart - 0.02) and absf(plateauHeightAt(subStart) - plateauHeightAt(segStartTime)) < 0.01
	var hasPrevOrthogonal: bool = isFirstSub and prevCornerCovered
	var prevHw: float = corridorHalfWidthAt(maxf(0.0, segStartTime - 0.01)) if prevCornerCovered else 0.0
	var prevSegPosCap: float = nextIslandHopGapDistForSegment(segIdx - 1, segStartTime)
	if prevSegPosCap > 0.0:
		prevHw = minf(prevHw, prevSegPosCap)

	var nextGapImmediate: bool = inGap(subEnd + 0.02)
	var hasNextTurnPad: bool = isLastSub and segIdx + 1 < segmentVelocities.size() and not nextGapImmediate and not inFlushObstaclePlaza(subEnd + 0.02)
	var nextHw: float = corridorHalfWidthAt(minf(duration, subEnd + 0.01)) if hasNextTurnPad else (hwEnd if (isLastSub and not nextGapImmediate and not inFlushObstaclePlaza(subEnd + 0.02)) else 0.0)
	var nextGapPosCap: float = nextIslandHopGapDistForSegment(segIdx, segEndTime)

	var aCoord: float = a.x if alongX else a.z
	var bCoord: float = b.x if alongX else b.z
	var crossCoord: float = a.z if alongX else a.x
	var segOriginCoord: float = (points[segIdx].x if alongX else points[segIdx].z) if segIdx < points.size() else aCoord
	var segTipCoord: float = (points[segIdx + 1].x if alongX else points[segIdx + 1].z) if segIdx + 1 < points.size() else bCoord
	var startCoord: float = maxf(aCoord, segOriginCoord + prevHw) if prevCornerCovered else aCoord
	var endCoord: float = bCoord + nextHw
	if endCoord - startCoord < 0.02:
		return

	var deckY: float = plateauHeightAt(middle) - 0.5
	var center: Vector3 = Vector3((startCoord + endCoord) * 0.5 if alongX else crossCoord, deckY, crossCoord if alongX else (startCoord + endCoord) * 0.5)

	var formMode: String = routeFormModeAt(middle)
	var execStage: int = execIslandStageAt(middle)
	var isIslandZone: bool = execStage > 0
	var isVoidFragment: bool = (formMode == "fragments") and not isIslandZone
	var isAsymmetricSlab: bool = formMode == "asymmetric"
	var isPlazaZone: bool = inImageryPlaza(middle)
	var isJumpZone: bool = inJumpRamp(middle) and not isIslandZone

	var segMode: float = 0.0
	if isIslandZone:
		segMode = 2.0
	elif isJumpZone:
		segMode = 3.0
	elif isVoidFragment:
		segMode = 5.0
	elif isAsymmetricSlab:
		segMode = 1.0

	var blockHash: float = fposmod(sin(float(floorMeshPairs.size()) * 12.9898 + subStart * 78.233) * 43758.5453, 1.0)
	var section: Dictionary = trackDesign.sectionAt(middle)
	var skirtDepth: float = 0.85 if (middle >= 118.20 and middle <= 125.60) else float(trackDesign.depthAt(middle))
	if isIslandZone or isVoidFragment:
		skirtDepth = float(trackDesign.fragmentSkirtDepthAt(middle, segIdx, blockHash))
	var corniceDepth: float = 0.65 if isPlazaZone else 0.58
	if isIslandZone:
		corniceDepth = 0.22
	elif isVoidFragment:
		corniceDepth = minf(0.24, skirtDepth * 0.42)

	var wingDrop: float = 0.0
	if isAsymmetricSlab:
		wingDrop = 0.08
	elif isVoidFragment:
		wingDrop = 0.06

	var styleShade: Color = trackDesign.colorAt(middle, Color.WHITE)
	var topTint: Color = Color(styleShade.r, styleShade.g, styleShade.b, 1.0)
	var corniceTopTint: Color = topTint * Color(0.95, 0.96, 0.98, 1.0)
	var corniceBottomTint: Color = topTint * Color(0.83, 0.85, 0.89, 1.0)
	var skirtUpperTint: Color = topTint * Color(0.76, 0.78, 0.83, 1.0)
	var skirtLowerTint: Color = (Color(0.58, 0.14, 0.20, 1.0) if isIslandZone else topTint * Color(0.45, 0.47, 0.54, 1.0))
	var underTint: Color = (Color(0.48, 0.12, 0.18, 1.0) if isIslandZone else topTint * Color(0.40, 0.42, 0.48, 1.0))

	# Full-segment longitudinal frame for mathematically safe outer overhangs (zero Z-fighting across sub-cuts)
	var segFullStartCoord: float = (segOriginCoord + prevHw) if prevCornerCovered else segOriginCoord
	var segNextHwRef: float = corridorHalfWidthAt(minf(duration, segEndTime + 0.01)) if segIdx + 1 < segmentVelocities.size() else hwEnd
	var segFullEndCoord: float = segTipCoord + (segNextHwRef if (segIdx + 1 < segmentVelocities.size() and not inGap(segEndTime + 0.02) and not inFlushObstaclePlaza(segEndTime + 0.02)) else 0.0)
	var segFullSpan: float = maxf(segFullEndCoord - segFullStartCoord, 0.001)
	var segGeometricLen: float = maxf(segTipCoord - segOriginCoord, 0.001)
	var allowSculpt: bool = (isAsymmetricSlab or isVoidFragment) and not isIslandZone and not isJumpZone and not inGap(subStart - 0.04) and not inGap(subEnd + 0.04)
	var allowPosSide: bool = false
	var maxPosExt: float = 0.0
	if allowSculpt and not isIslandZone and nextGapPosCap < 0.0 and segIdx + 2 < points.size():
		var posPeakEnd: float = segFullStartCoord + 0.42 * segFullSpan
		var nextNextCross: float = points[segIdx + 2].z if alongX else points[segIdx + 2].x
		var nextNextTime: float = turns[segIdx + 1] if segIdx + 1 < turns.size() else duration
		var nextNextHw: float = corridorHalfWidthAt(minf(duration, nextNextTime + 0.01))
		var nextSegLen: float = maxf(0.001, (points[segIdx + 2].z - points[segIdx + 1].z) if alongX else (points[segIdx + 2].x - points[segIdx + 1].x))
		var nextSegMid: float = (segEndTime + nextNextTime) * 0.5
		var nextHasNegBalcony: bool = bool(trackDesign.hasAsymmetricNegBalcony(nextSegMid, segIdx + 1, nextSegLen))
		maxPosExt = (nextNextCross - crossCoord) - maxf(hwStart, hwEnd) - nextNextHw - 0.35
		allowPosSide = (not nextHasNegBalcony) and (posPeakEnd < segTipCoord - segNextHwRef - 0.18) and (maxPosExt >= 0.55)

	var rawLongCuts: Array[float] = [startCoord, endCoord]
	if hasNextTurnPad:
		var seamCoord: float = bCoord - nextHw
		if seamCoord > startCoord + 0.015 and seamCoord < endCoord - 0.015:
			rawLongCuts.append(seamCoord)
	if bCoord > startCoord + 0.015 and bCoord < endCoord - 0.015:
		rawLongCuts.append(bCoord)
	if allowSculpt:
		for uCut: float in trackDesign.asymmetricSlabCutParams(middle, segIdx, segGeometricLen, allowPosSide, maxPosExt):
			var cSculpt: float = segFullStartCoord + uCut * segFullSpan
			if cSculpt > startCoord + 0.03 and cSculpt < endCoord - 0.03:
				rawLongCuts.append(cSculpt)
	if nextGapPosCap > 0.0:
		for gCut: float in [bCoord - 0.85, bCoord - 0.45]:
			if gCut > startCoord + 0.04 and gCut < endCoord - 0.04:
				rawLongCuts.append(gCut)
	rawLongCuts.sort()
	var sliceCoords: Array[float] = []
	var isUniformWidth: bool = absf(hwStart - hwEnd) < 0.015 and not inJumpRamp(middle) and not allowSculpt and nextGapPosCap < 0.0
	for idxCut: int in range(rawLongCuts.size()):
		var cVal: float = rawLongCuts[idxCut]
		if sliceCoords.is_empty():
			sliceCoords.append(cVal)
			continue
		var prevC: float = sliceCoords[-1]
		var spanLen: float = cVal - prevC
		if spanLen < 0.012:
			continue
		var subdiv: int = 1 if (isUniformWidth and spanLen <= 12.0) else maxi(1, ceili(spanLen / 2.2))
		for stepIdx: int in range(1, subdiv + 1):
			sliceCoords.append(lerpf(prevC, cVal, float(stepIdx) / float(subdiv)))

	var sliceRefHws: PackedFloat64Array = []
	var sliceCoreNegs: PackedFloat64Array = []
	var sliceCorePoss: PackedFloat64Array = []
	var sliceNegHws: PackedFloat64Array = []
	var slicePosHws: PackedFloat64Array = []
	var hasWings: bool = false
	for cVal: float in sliceCoords:
		var sliceHw: float = hwStart
		if hasNextTurnPad and cVal >= bCoord - nextHw - 0.005:
			sliceHw = hwEnd
		elif hasPrevOrthogonal and cVal <= aCoord + prevHw + 0.005:
			sliceHw = hwStart
		else:
			var tAtC: float = clampf(subStart + (cVal - aCoord) / SPEED, subStart, subEnd)
			sliceHw = corridorHalfWidthAt(tAtC)
		var coreNeg: float = sliceHw
		var corePos: float = sliceHw
		if nextGapPosCap > 0.0 and cVal > bCoord - 0.85:
			var notchU: float = clampf((cVal - (bCoord - 0.85)) / 0.40, 0.0, 1.0)
			corePos = minf(sliceHw, lerpf(sliceHw, nextGapPosCap, notchU))
		var negHw: float = coreNeg
		var posHw: float = corePos
		if allowSculpt:
			var uFull: float = clampf((cVal - segFullStartCoord) / segFullSpan, 0.0, 1.0)
			var ext: Vector2 = trackDesign.asymmetricSlabProfile(middle, segIdx, uFull, segGeometricLen, allowPosSide, maxPosExt)
			if ext.x > 0.005:
				negHw = coreNeg + ext.x
				hasWings = true
			if ext.y > 0.005 and nextGapPosCap < 0.0:
				posHw = corePos + ext.y
				hasWings = true
		sliceRefHws.append(sliceHw)
		sliceCoreNegs.append(coreNeg)
		sliceCorePoss.append(corePos)
		sliceNegHws.append(negHw)
		slicePosHws.append(posHw)

	var builder: SurfaceTool = SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colBuilder: SurfaceTool = null
	if hasWings:
		colBuilder = SurfaceTool.new()
		colBuilder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var chunkFaces: Array[PackedVector3Array] = []
	var coordSpan: float = maxf(endCoord - startCoord, 0.001)
	for sIdx: int in range(sliceCoords.size() - 1):
		var c0: float = sliceCoords[sIdx]
		var c1: float = sliceCoords[sIdx + 1]
		var isFirstSlice: bool = sIdx == 0
		var isLastSlice: bool = sIdx == sliceCoords.size() - 2
		var t0: float = lerpf(subStart, subEnd, clampf((c0 - startCoord) / coordSpan, 0.0, 1.0))
		var t1: float = lerpf(subStart, subEnd, clampf((c1 - startCoord) / coordSpan, 0.0, 1.0))
		emitFlatHorizontalQuadSlice(
			builder, colBuilder, chunkFaces, center, deckY, c0, c1, crossCoord,
			sliceCoreNegs[sIdx], sliceCorePoss[sIdx], sliceCoreNegs[sIdx + 1], sliceCorePoss[sIdx + 1],
			sliceNegHws[sIdx], slicePosHws[sIdx], sliceNegHws[sIdx + 1], slicePosHws[sIdx + 1],
			sliceRefHws[sIdx], sliceRefHws[sIdx + 1], wingDrop,
			alongX, isFirstSlice, isLastSlice, skirtDepth, corniceDepth,
			topTint, corniceTopTint, corniceBottomTint, skirtUpperTint, skirtLowerTint, underTint,
			t0, t1, segMode, blockHash
		)

	var rawOutline: PackedVector2Array = []
	var rawCoreOutline: PackedVector2Array = []
	if alongX:
		for k: int in range(sliceCoords.size()):
			rawOutline.append(Vector2(sliceCoords[k], crossCoord - sliceNegHws[k]))
			rawCoreOutline.append(Vector2(sliceCoords[k], crossCoord - sliceCoreNegs[k]))
		for k: int in range(sliceCoords.size() - 1, -1, -1):
			rawOutline.append(Vector2(sliceCoords[k], crossCoord + slicePosHws[k]))
			rawCoreOutline.append(Vector2(sliceCoords[k], crossCoord + sliceCorePoss[k]))
	else:
		for k: int in range(sliceCoords.size()):
			rawOutline.append(Vector2(crossCoord - sliceNegHws[k], sliceCoords[k]))
			rawCoreOutline.append(Vector2(crossCoord - sliceCoreNegs[k], sliceCoords[k]))
		for k: int in range(sliceCoords.size() - 1, -1, -1):
			rawOutline.append(Vector2(crossCoord + slicePosHws[k], sliceCoords[k]))
			rawCoreOutline.append(Vector2(crossCoord + sliceCorePoss[k], sliceCoords[k]))
	var outline: PackedVector2Array = ensureCounterClockwise(rawOutline)
	var coreOutline: PackedVector2Array = ensureCounterClockwise(rawCoreOutline)

	var performMode: StringName = &""
	var islandGroup: Dictionary = {}
	if isIslandZone:
		performMode = &"exec_island_reveal"
		islandGroup = execIslandGroupInfo(middle)
	elif subStart >= 11.18 and subEnd <= 14.08:
		performMode = &"wave_rise"
	elif subStart >= 118.18 and subEnd <= 125.62:
		performMode = &"rear_erase"
	elif subStart >= 162.70 and subEnd <= 175.84:
		performMode = &"void_reveal"

	var mesh: ArrayMesh = builder.commit()
	var view: MeshInstance3D = MeshInstance3D.new()
	view.name = "MVGround_%s_%03d" % [section["style"], floorMeshPairs.size()]
	view.mesh = mesh
	view.material_override = roadMaterial
	view.position = center
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	view.visibility_range_end = 150.0 if performMode != &"" else 195.0
	view.visibility_range_end_margin = 20.0
	view.set_instance_shader_parameter(&"u_block_erase", 0.0)
	if isIslandZone or performMode != &"":
		view.set_instance_shader_parameter(&"u_block_time_range", Vector2(subStart, subEnd))
	if performMode == &"exec_island_reveal" and not islandGroup.is_empty():
		view.set_instance_shader_parameter(&"u_island_lock_t", float(islandGroup["start"]) - 1.04)
	if performMode == &"rear_erase":
		view.set_instance_shader_parameter(&"u_erase_time", subEnd)
	road.add_child(view)
	var collider: CollisionShape3D = CollisionShape3D.new()
	var colMesh: ArrayMesh = colBuilder.commit() if colBuilder != null else mesh
	collider.shape = colMesh.create_trimesh_shape()
	(collider.shape as ConcavePolygonShape3D).backface_collision = true
	collider.position = center
	floorBody.add_child(collider)
	var pairEntry: Dictionary = {
		"view": view,
		"collider": collider,
		"basePosition": center,
		"baseBasis": Basis.IDENTITY,
		"style": section["style"],
		"start": subStart,
		"end": subEnd,
		"outline": outline,
		"coreOutline": coreOutline,
		"alongX": alongX,
		"mode": performMode,
		"performMode": performMode,
		"blockHash": blockHash,
		"segMode": segMode,
		"routeFormMode": formMode,
	}
	if performMode == &"exec_island_reveal" and not islandGroup.is_empty():
		pairEntry["islandGroupIdx"] = int(islandGroup["groupIdx"])
		pairEntry["islandStart"] = float(islandGroup["start"])
		pairEntry["islandEnd"] = float(islandGroup["end"])
		pairEntry["islandPivot"] = islandGroup["pivot"] as Vector3
	floorMeshPairs.append(pairEntry)
	if performMode != &"":
		roadPerformPairs.append(pairEntry)
		if performMode == &"void_reveal":
			voidMaterializePairs.append(pairEntry)
	floorSurfaceChunks.append({"faces": chunkFaces, "center": center, "time": middle})

func buildFlushPlazaPavingRibbon(plazaId: String, zStart: float, zEnd: float, deckY: float) -> void:
	# Pure visual, zero-collision, zero-skirt flat flush paving inlay (+0.012m above flush plaza, segMode = 6.0)
	var ribbonY: float = deckY + 0.012
	var fromPt: Vector3 = routePosition(zStart)
	var toPt: Vector3 = routePosition(zEnd)
	var center: Vector3 = Vector3((fromPt.x + toPt.x) * 0.5, ribbonY, (fromPt.z + toPt.z) * 0.5)
	var builder: SurfaceTool = SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var triCount: int = 0
	var topTriIdx: Array[Vector3i] = [Vector3i(0, 2, 1), Vector3i(0, 3, 2)]

	for segIdx: int in range(segmentVelocities.size()):
		var segStart: float = 0.0 if segIdx == 0 else turns[segIdx - 1]
		var segEnd: float = turns[segIdx] if segIdx < turns.size() else duration
		if segEnd <= zStart + 0.002 or segStart >= zEnd - 0.002:
			continue
		var subStart: float = maxf(segStart, zStart)
		var subEnd: float = minf(segEnd, zEnd)
		if subEnd - subStart < 0.002:
			continue
		var alongX: bool = segIdx % 2 == 0
		var a: Vector3 = routePosition(subStart)
		var b: Vector3 = routePosition(subEnd)
		var aCoord: float = a.x if alongX else a.z
		var bCoord: float = b.x if alongX else b.z
		var crossCoord: float = a.z if alongX else a.x
		var segOriginCoord: float = (points[segIdx].x if alongX else points[segIdx].z) if segIdx < points.size() else aCoord
		var prevHw: float = corridorHalfWidthAt(maxf(0.0, segStart - 0.01)) if segIdx > 0 else 0.0
		var hasNextInPlaza: bool = segIdx + 1 < segmentVelocities.size() and segEnd <= zEnd + 0.002
		var nextHw: float = corridorHalfWidthAt(minf(duration, segEnd + 0.01)) if hasNextInPlaza else 0.0
		var startCoord: float = maxf(aCoord, segOriginCoord + prevHw) if segIdx > 0 else aCoord
		var endCoord: float = bCoord + nextHw
		if endCoord - startCoord < 0.02:
			continue

		var hwStart: float = corridorHalfWidthAt(subStart)
		var hwEnd: float = corridorHalfWidthAt(subEnd)
		var spanLen: float = endCoord - startCoord
		var subdiv: int = 1 if (absf(hwStart - hwEnd) < 0.015 and spanLen <= 12.0) else maxi(1, ceili(spanLen / 2.2))
		var segHash: float = fposmod(sin(float(segIdx) * 12.9898 + subStart * 78.233) * 43758.5453, 1.0)
		var uv2Data: Vector2 = Vector2(6.0, segHash)

		for sIdx: int in range(subdiv):
			var u0: float = float(sIdx) / float(subdiv)
			var u1: float = float(sIdx + 1) / float(subdiv)
			var c0: float = lerpf(startCoord, endCoord, u0)
			var c1: float = lerpf(startCoord, endCoord, u1)
			var t0: float = lerpf(subStart, subEnd, u0)
			var t1: float = lerpf(subStart, subEnd, u1)
			var hw0: float = corridorHalfWidthAt(t0)
			var hw1: float = corridorHalfWidthAt(t1)
			var p0x: float = c0 if alongX else (crossCoord - hw0)
			var p0z: float = (crossCoord - hw0) if alongX else c0
			var p1x: float = c0 if alongX else (crossCoord - hw1)
			var p1z: float = (crossCoord + hw0) if alongX else c1
			var p2x: float = c1 if alongX else (crossCoord + hw1)
			var p2z: float = (crossCoord + hw1) if alongX else c1
			var p3x: float = c1 if alongX else (crossCoord + hw0)
			var p3z: float = (crossCoord - hw1) if alongX else c0
			var v0: Vector3 = Vector3(p0x, ribbonY, p0z) - center
			var v1: Vector3 = Vector3(p1x, ribbonY, p1z) - center
			var v2: Vector3 = Vector3(p2x, ribbonY, p2z) - center
			var v3: Vector3 = Vector3(p3x, ribbonY, p3z) - center
			var quadVerts: Array[Vector3] = [v0, v1, v2, v3]
			var quadUvs: Array[Vector2] = [
				Vector2(-1.0, t0),
				Vector2(1.0, t0) if alongX else Vector2(-1.0, t1),
				Vector2(1.0, t1),
				Vector2(-1.0, t1) if alongX else Vector2(1.0, t0),
			]
			for tri: Vector3i in topTriIdx:
				for k: int in [tri.x, tri.y, tri.z]:
					builder.set_normal(Vector3.UP)
					builder.set_color(Color.WHITE)
					builder.set_uv(quadUvs[k])
					builder.set_uv2(uv2Data)
					builder.add_vertex(quadVerts[k])
				triCount += 1

	if triCount == 0:
		return
	var ribbonView: MeshInstance3D = MeshInstance3D.new()
	ribbonView.name = "FlushPlazaRibbon_%s" % plazaId
	ribbonView.mesh = builder.commit()
	ribbonView.material_override = roadMaterial
	ribbonView.position = center
	ribbonView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ribbonView.visibility_range_end = 185.0
	ribbonView.visibility_range_end_margin = 18.0
	ribbonView.set_instance_shader_parameter(&"u_block_erase", 0.0)
	ribbonView.set_instance_shader_parameter(&"u_block_time_range", Vector2(zStart, zEnd))
	road.add_child(ribbonView)

func buildScenicPlazaStages() -> void:
	# Flush walkable obstacle plazas (P3/P5/P6) at deckY - 0.0002 with zero-collision paving ribbons (segMode = 6.0);
	# P1/P2/P4/P7 remain pure visual sunken artistic stages (-0.65m below elevated Layer-2 road, zero collider).
	imageryPlazaCount = 0
	var specs: Array[Dictionary] = trackDesign.imageryPlazaSpecs(self)
	for spec: Dictionary in specs:
		var zStart: float = float(spec["start"])
		var zEnd: float = float(spec["end"])
		var outline: PackedVector2Array = ensureCounterClockwise(spec["outline"])
		if outline.size() < 3:
			continue
		var midTime: float = (zStart + zEnd) * 0.5
		var deckY: float = plateauHeightAt(midTime) - 0.5
		var plazaId: String = str(spec.get("id", ""))
		var isFlushPlaza: bool = plazaId == "P3" or plazaId == "P3B" or plazaId == "P5" or plazaId == "P6"
		if isFlushPlaza:
			var flushY: float = deckY - 0.0002
			var fromPt5: Vector3 = routePosition(zStart)
			var toPt5: Vector3 = routePosition(zEnd)
			var center5: Vector3 = Vector3((fromPt5.x + toPt5.x) * 0.5, flushY, (fromPt5.z + toPt5.z) * 0.5)
			var localOutline5: PackedVector2Array = []
			for pt5: Vector2 in outline:
				localOutline5.append(pt5 - Vector2(center5.x, center5.z))
			var indices5: PackedInt32Array = Geometry2D.triangulate_polygon(localOutline5)
			if indices5.is_empty():
				continue
			var skirtDepth5: float = float(trackDesign.depthAt(midTime))
			var corniceDepth5: float = 0.62
			var isP5: bool = plazaId == "P5"
			var topTint5: Color = Color(0.98, 0.99, 1.0, 1.0) if isP5 else Color(1.0, 1.0, 1.0, 1.0)
			var corniceTopTint5: Color = Color(0.94, 0.95, 0.98, 1.0) if isP5 else Color(0.95, 0.95, 0.96, 1.0)
			var corniceBottomTint5: Color = Color(0.82, 0.84, 0.89, 1.0) if isP5 else Color(0.84, 0.85, 0.88, 1.0)
			var skirtUpperTint5: Color = Color(0.74, 0.76, 0.82, 1.0) if isP5 else Color(0.76, 0.78, 0.82, 1.0)
			var skirtLowerTint5: Color = Color(0.44, 0.46, 0.54, 1.0) if isP5 else Color(0.46, 0.48, 0.54, 1.0)
			var underTint5: Color = Color(0.38, 0.40, 0.46, 1.0) if isP5 else Color(0.40, 0.42, 0.48, 1.0)
			var vertices5: PackedVector3Array = []
			for pt5: Vector2 in outline:
				vertices5.append(Vector3(pt5.x - center5.x, 0.0, pt5.y - center5.z))
			var builder5: SurfaceTool = SurfaceTool.new()
			builder5.begin(Mesh.PRIMITIVE_TRIANGLES)
			var chunkFaces5: Array[PackedVector3Array] = []
			for tri5: int in range(0, indices5.size(), 3):
				var face5: PackedVector3Array = PackedVector3Array([vertices5[indices5[tri5]], vertices5[indices5[tri5 + 1]], vertices5[indices5[tri5 + 2]]])
				if absf((face5[1] - face5[0]).cross(face5[2] - face5[0]).y) < 0.000001:
					continue
				if (face5[1] - face5[0]).cross(face5[2] - face5[0]).y > 0.0:
					var swap5: Vector3 = face5[1]
					face5[1] = face5[2]
					face5[2] = swap5
				var worldFace5: PackedVector3Array = PackedVector3Array([face5[0] + center5, face5[1] + center5, face5[2] + center5])
				registerFloorSurface(worldFace5)
				chunkFaces5.append(worldFace5)
				for v5: Vector3 in face5:
					builder5.set_normal(Vector3.UP)
					builder5.set_color(topTint5)
					builder5.add_vertex(v5)
				for offset5: int in [2, 1, 0]:
					builder5.set_normal(Vector3.DOWN)
					builder5.set_color(underTint5)
					builder5.add_vertex(face5[offset5] - Vector3.UP * skirtDepth5)
			for edge5: int in range(vertices5.size()):
				var a5: Vector3 = vertices5[edge5]
				var b5: Vector3 = vertices5[(edge5 + 1) % vertices5.size()]
				var edgeVec5: Vector3 = Vector3(b5.x - a5.x, 0.0, b5.z - a5.z)
				if edgeVec5.length_squared() < 0.000001:
					continue
				var edgeNormal5: Vector3 = edgeVec5.cross(Vector3.UP).normalized()
				var inwardTaper5: Vector3 = -edgeNormal5 * 0.025
				var aCornice5: Vector3 = a5 - Vector3.UP * corniceDepth5
				var bCornice5: Vector3 = b5 - Vector3.UP * corniceDepth5
				var aDeep5: Vector3 = a5 - Vector3.UP * skirtDepth5 + inwardTaper5
				var bDeep5: Vector3 = b5 - Vector3.UP * skirtDepth5 + inwardTaper5
				emitShadedQuad(builder5, a5, aCornice5, bCornice5, b5, edgeNormal5, corniceTopTint5, corniceBottomTint5)
				emitShadedQuad(builder5, aCornice5, aDeep5, bDeep5, bCornice5, edgeNormal5, skirtUpperTint5, skirtLowerTint5)
			var mesh5: ArrayMesh = builder5.commit()
			var view5: MeshInstance3D = MeshInstance3D.new()
			view5.name = "MVGround_plaza_%s_%02d" % [str(spec["style"]), imageryPlazaCount]
			view5.mesh = mesh5
			view5.material_override = plazaMaterial
			view5.set_instance_shader_parameter(&"plaza", int(plazaId.substr(1, 1)))
			view5.position = center5
			view5.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			view5.visibility_range_end = 195.0
			view5.visibility_range_end_margin = 20.0
			road.add_child(view5)
			var collider5: CollisionShape3D = CollisionShape3D.new()
			collider5.shape = mesh5.create_trimesh_shape()
			(collider5.shape as ConcavePolygonShape3D).backface_collision = true
			collider5.position = center5
			floorBody.add_child(collider5)
			floorMeshPairs.append({
				"view": view5,
				"collider": collider5,
				"basePosition": center5,
				"style": str(spec["style"]),
				"start": zStart,
				"end": zEnd,
				"outline": outline,
				"plazaId": plazaId,
				"isFlushPlaza": true,
			})
			floorSurfaceChunks.append({"faces": chunkFaces5, "center": center5, "time": midTime})
			imageryPlazaCount += 1
			continue
		var stageTopY: float = deckY - 0.65
		var fromPt: Vector3 = routePosition(zStart)
		var toPt: Vector3 = routePosition(zEnd)
		var center: Vector3 = Vector3((fromPt.x + toPt.x) * 0.5, stageTopY, (fromPt.z + toPt.z) * 0.5)

		var localOutline: PackedVector2Array = []
		for pt: Vector2 in outline:
			localOutline.append(pt - Vector2(center.x, center.z))
		var indices: PackedInt32Array = Geometry2D.triangulate_polygon(localOutline)
		if indices.is_empty():
			continue

		var skirtDepth: float = 19.5
		var corniceDepth: float = 0.65
		var topTint: Color = Color(0.94, 0.96, 1.0, 1.0)
		var corniceTopTint: Color = Color(0.88, 0.90, 0.95, 1.0)
		var corniceBottomTint: Color = Color(0.76, 0.78, 0.84, 1.0)
		var skirtUpperTint: Color = Color(0.68, 0.70, 0.78, 1.0)
		var skirtLowerTint: Color = Color(0.38, 0.40, 0.48, 1.0)

		var vertices: PackedVector3Array = []
		for pt: Vector2 in outline:
			vertices.append(Vector3(pt.x - center.x, 0.0, pt.y - center.z))

		var builder: SurfaceTool = SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		for tri: int in range(0, indices.size(), 3):
			var face: PackedVector3Array = PackedVector3Array([vertices[indices[tri]], vertices[indices[tri + 1]], vertices[indices[tri + 2]]])
			if absf((face[1] - face[0]).cross(face[2] - face[0]).y) < 0.000001:
				continue
			if (face[1] - face[0]).cross(face[2] - face[0]).y > 0.0:
				var swap: Vector3 = face[1]
				face[1] = face[2]
				face[2] = swap
			for v: Vector3 in face:
				builder.set_normal(Vector3.UP)
				builder.set_color(topTint)
				builder.add_vertex(v)

		for edge: int in range(vertices.size()):
			var a: Vector3 = vertices[edge]
			var b: Vector3 = vertices[(edge + 1) % vertices.size()]
			var edgeVec: Vector3 = Vector3(b.x - a.x, 0.0, b.z - a.z)
			if edgeVec.length_squared() < 0.000001:
				continue
			var edgeNormal: Vector3 = edgeVec.cross(Vector3.UP).normalized()
			var aCornice: Vector3 = a - Vector3.UP * corniceDepth
			var bCornice: Vector3 = b - Vector3.UP * corniceDepth
			var aDeep: Vector3 = a - Vector3.UP * skirtDepth
			var bDeep: Vector3 = b - Vector3.UP * skirtDepth
			emitShadedQuad(builder, a, aCornice, bCornice, b, edgeNormal, corniceTopTint, corniceBottomTint)
			emitShadedQuad(builder, aCornice, aDeep, bDeep, bCornice, edgeNormal, skirtUpperTint, skirtLowerTint)

		var stageView: MeshInstance3D = MeshInstance3D.new()
		stageView.name = "MVScenicPlazaStage_%s_%02d" % [str(spec["style"]), imageryPlazaCount]
		stageView.mesh = builder.commit()
		stageView.material_override = plazaMaterial
		stageView.set_instance_shader_parameter(&"plaza", int(plazaId.substr(1, 1)))
		stageView.position = center
		stageView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stageView.visibility_range_end = 195.0
		stageView.visibility_range_end_margin = 20.0
		road.add_child(stageView)
		imageryPlazaCount += 1

func buildSunkenScenicTerraces() -> void:
	sunkenTerraceCount = 0
	var specs: Array[Dictionary] = trackDesign.scenicTerraceSpecs(self)
	for spec: Dictionary in specs:
		var fromTime: float = float(spec["start"])
		var toTime: float = float(spec["end"])
		var midTime: float = (fromTime + toTime) * 0.5
		var fromPt: Vector3 = routePosition(fromTime)
		var toPt: Vector3 = routePosition(toTime)
		var terraceTopY: float = plateauHeightAt(midTime) - 1.45
		var center: Vector3 = Vector3((fromPt.x + toPt.x) * 0.5, terraceTopY, (fromPt.z + toPt.z) * 0.5)
		var outline: PackedVector2Array = ensureCounterClockwise(spec["outline"])
		if outline.size() < 3:
			continue
		var localOutline: PackedVector2Array = []
		for pt: Vector2 in outline:
			localOutline.append(pt - Vector2(center.x, center.z))
		var indices: PackedInt32Array = Geometry2D.triangulate_polygon(localOutline)
		if indices.is_empty():
			continue
		var skirtDepth: float = 17.5
		var vertices: PackedVector3Array = []
		for pt: Vector2 in outline:
			vertices.append(Vector3(pt.x - center.x, 0.0, pt.y - center.z))

		var builder: SurfaceTool = SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		var topTint: Color = Color(0.96, 0.97, 1.0, 1.0)
		var upperSkirt: Color = Color(0.76, 0.78, 0.84, 1.0)
		var lowerSkirt: Color = Color(0.42, 0.44, 0.52, 1.0)
		for tri: int in range(0, indices.size(), 3):
			var face: PackedVector3Array = PackedVector3Array([vertices[indices[tri]], vertices[indices[tri + 1]], vertices[indices[tri + 2]]])
			if absf((face[1] - face[0]).cross(face[2] - face[0]).y) < 0.000001:
				continue
			if (face[1] - face[0]).cross(face[2] - face[0]).y > 0.0:
				var swap: Vector3 = face[1]
				face[1] = face[2]
				face[2] = swap
			for v: Vector3 in face:
				builder.set_normal(Vector3.UP)
				builder.set_color(topTint)
				builder.add_vertex(v)
		for edge: int in range(vertices.size()):
			var a: Vector3 = vertices[edge]
			var b: Vector3 = vertices[(edge + 1) % vertices.size()]
			var edgeVec: Vector3 = Vector3(b.x - a.x, 0.0, b.z - a.z)
			if edgeVec.length_squared() < 0.000001:
				continue
			var edgeNormal: Vector3 = edgeVec.cross(Vector3.UP).normalized()
			emitShadedQuad(builder, a, a - Vector3.UP * skirtDepth, b - Vector3.UP * skirtDepth, b, edgeNormal, upperSkirt, lowerSkirt)

		var terraceView: MeshInstance3D = MeshInstance3D.new()
		terraceView.name = "MVSunkenTerrace_%s_%02d" % [str(spec["style"]), sunkenTerraceCount]
		terraceView.mesh = builder.commit()
		terraceView.material_override = plazaMaterial
		terraceView.position = center
		terraceView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		terraceView.visibility_range_end = 195.0
		terraceView.visibility_range_end_margin = 20.0
		road.add_child(terraceView)
		sunkenTerraceCount += 1

func emitShadedQuad(builder: SurfaceTool, topLeft: Vector3, botLeft: Vector3, botRight: Vector3, topRight: Vector3, normal: Vector3, topColor: Color, botColor: Color) -> void:
	builder.set_normal(normal)
	builder.set_color(topColor)
	builder.add_vertex(topLeft)
	builder.set_normal(normal)
	builder.set_color(topColor)
	builder.add_vertex(topRight)
	builder.set_normal(normal)
	builder.set_color(botRightColor(botColor))
	builder.add_vertex(botRight)

	builder.set_normal(normal)
	builder.set_color(topColor)
	builder.add_vertex(topLeft)
	builder.set_normal(normal)
	builder.set_color(botRightColor(botColor))
	builder.add_vertex(botRight)
	builder.set_normal(normal)
	builder.set_color(botColor)
	builder.add_vertex(botLeft)

func botRightColor(c: Color) -> Color:
	return c

func laneHalfWidthAt(time: float) -> float:
	var corridor: float = corridorHalfWidthAt(time)
	var platformHalf: float = float(trackDesign.halfWidthAt(time))
	return maxf(1.3, minf(corridor, platformHalf - 0.15) - 0.10)

func highlightedFloorY(position: Vector3, fallback: float) -> float:
	var surface: Dictionary = floorSurfaceAt(position)
	if surface.is_empty():
		return fallback
	return float(surface["position"].y)

func emitTriangle(builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, color: Color) -> void:
	for vertex: Vector3 in [a, b, c]:
		builder.set_normal(normal)
		builder.set_color(color)
		builder.add_vertex(vertex)

func buildRouteLane() -> void:
	# User Decision #1: Clean official Dancing Line viaduct deck — no pre-drawn zig-zag RouteLaneBand / RouteLaneEdges carpet
	laneBandTriangleCount = 0
	laneEdgeTriangleCount = 0

func makeRouteInkMaterial() -> ShaderMaterial:
	return routeInkMaterial

func buildIntroRunway() -> void:
	var from: Vector3 = introStart - introDirection * 4.0
	var to: Vector3 = START
	buildFloorPart(from, to, 0.0, false, false)
	var theme: Dictionary = worldArt.visualThemeAt(0.0)
	var half: float = laneHalfWidthAt(0.0)
	var lateral: Vector3 = introDirection.cross(Vector3.UP).normalized()
	introLaneTriangles = 0
	var startSurface: Dictionary = floorSurfaceAt(START)
	var startY: float = float(startSurface["position"].y) if not startSurface.is_empty() else (START.y - 0.5)
	var introHw: float = corridorHalfWidthAt(0.0)
	var stripeHalf: float = introHw
	var stripe: MeshInstance3D = box(road, Vector3(START.x, startY + 0.004, START.z), Vector3(0.16, 0.006, stripeHalf * 2.0), rimCopingMaterial)
	stripe.rotation.y = atan2(lateral.x, lateral.z)
	stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gateHeight: float = 3.8
	var gateOffset: float = introHw + 0.36
	var gatePostMesh: BoxMesh = BoxMesh.new()
	gatePostMesh.size = Vector3(0.24, gateHeight, 0.24)
	for side: float in [-1.0, 1.0]:
		var postPosition: Vector3 = START + lateral * (side * gateOffset)
		var post: MeshInstance3D = MeshInstance3D.new()
		post.name = "StartGatePost%s" % ("Left" if side < 0.0 else "Right")
		post.mesh = gatePostMesh
		post.material_override = makeMaterial(theme["ink"], 0.18)
		post.position = Vector3(postPosition.x, startY + gateHeight * 0.5, postPosition.z)
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		road.add_child(post)
		var lightStrip: MeshInstance3D = box(road, Vector3(postPosition.x, startY + gateHeight * 0.5, postPosition.z) - lateral * (side * 0.13), Vector3(0.08, gateHeight * 0.86, 0.06), rimCopingMaterial)
		lightStrip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var beam: MeshInstance3D = box(road, Vector3(START.x, startY + gateHeight + 0.12, START.z), Vector3(0.24, 0.22, gateOffset * 2.0 + 0.28), rimCopingMaterial)
	beam.rotation.y = atan2(lateral.x, lateral.z)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var distance: float = from.distance_to(to)
	var railOffset: float = introHw + 0.08
	var railHeight: float = 0.68
	var railBodyMesh: BoxMesh = BoxMesh.new()
	railBodyMesh.size = Vector3(distance, railHeight, 0.16)
	for side: float in [-1.0, 1.0]:
		var railCenter: Vector3 = (from + to) * 0.5 + lateral * (side * railOffset)
		var railSurface: Dictionary = floorSurfaceAt(railCenter)
		var railFloorY: float = float(railSurface["position"].y) if not railSurface.is_empty() else startY
		var railBody: StaticBody3D = StaticBody3D.new()
		railBody.name = "IntroRail%s" % ("Left" if side < 0.0 else "Right")
		railBody.collision_layer = 4
		railBody.collision_mask = 0
		railBody.set_meta("route_barrier", true)
		railBody.set_meta("barrier_style", "intro-rail")
		var railBasis: Basis = Basis(introDirection, Vector3.UP, lateral)
		railBody.transform = Transform3D(railBasis, Vector3(railCenter.x, railFloorY + railHeight * 0.5 - 0.02, railCenter.z))
		var railVisual: MeshInstance3D = MeshInstance3D.new()
		railVisual.mesh = railBodyMesh
		railVisual.material_override = introRoadMaterial
		railBody.add_child(railVisual)
		var railShape: CollisionShape3D = CollisionShape3D.new()
		var railBox: BoxShape3D = BoxShape3D.new()
		railBox.size = railBodyMesh.size
		railShape.shape = railBox
		railBody.add_child(railShape)
		var railTrim: MeshInstance3D = box(railBody, Vector3(0.0, railHeight * 0.5 + 0.015, 0.0), Vector3(distance, 0.045, 0.18), rimCopingMaterial)
		railTrim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		road.add_child(railBody)
		introRailCount += 1

func nearestRoutePoint(position: Vector3) -> Dictionary:
	var best: Dictionary = {"distance": 1.0e9, "time": 0.0}
	for index: int in range(points.size() - 1):
		var a: Vector3 = points[index]
		var b: Vector3 = points[index + 1]
		var ab: Vector3 = b - a
		ab.y = 0.0
		var ap: Vector3 = position - a
		ap.y = 0.0
		var lengthSquared: float = ab.length_squared()
		if lengthSquared < 0.0001:
			continue
		var weight: float = clampf(ap.dot(ab) / lengthSquared, 0.0, 1.0)
		var closest: Vector3 = a + ab * weight
		var distance: float = Vector2(closest.x - position.x, closest.z - position.z).length()
		if distance < float(best["distance"]):
			var fromTime: float = 0.0 if index == 0 else turns[index - 1]
			var toTime: float = turns[index] if index < turns.size() else duration
			best = {"distance": distance, "time": lerpf(fromTime, toTime, weight)}
	return best

func isInternalChunkSeamEdge(a: Vector2, b: Vector2, pair: Dictionary) -> bool:
	var diagNormal: Vector2 = Vector2.ONE.normalized()
	for seamKey: String in ["clipFrom", "clipTo"]:
		if not pair.has(seamKey):
			continue
		var seamOrigin: Vector2 = pair[seamKey]
		if absf((a - seamOrigin).dot(diagNormal)) < 0.035 and absf((b - seamOrigin).dot(diagNormal)) < 0.035:
			var mid: Vector2 = (a + b) * 0.5
			var stepDir: Vector2 = -diagNormal if seamKey == "clipFrom" else diagNormal
			var insideHit: Dictionary = floorSurfaceAt(Vector3(mid.x - stepDir.x * 0.08, 0.0, mid.y - stepDir.y * 0.08))
			var outsideHit: Dictionary = floorSurfaceAt(Vector3(mid.x + stepDir.x * 0.10, 0.0, mid.y + stepDir.y * 0.10))
			if not insideHit.is_empty() and not outsideHit.is_empty():
				if absf(float(insideHit["position"].y) - float(outsideHit["position"].y)) < 0.30:
					return true
	return false

func buildGroundRim() -> void:
	var chunkSpanSeconds: float = 18.0
	var chunkCount: int = maxi(1, ceili(duration / chunkSpanSeconds))
	var builders: Array[SurfaceTool] = []
	var chunkTriCounts: PackedInt32Array = []
	var chunkAnchors: Array[Vector3] = []
	for idx: int in range(chunkCount):
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		builders.append(st)
		chunkTriCounts.append(0)
		chunkAnchors.append(routePosition(minf(duration, (float(idx) + 0.5) * chunkSpanSeconds)))

	var segments: int = 0
	for pair: Dictionary in floorMeshPairs:
		# Dynamic performing road blocks (wave_rise / rear_erase / void_reveal) animate in transform/discard; skip static rims so no floating lines remain
		if pair.get("performMode", &"") != &"":
			continue
		# FlushObstaclePlaza: preserve v25 P5 outer rim; skip raised rim on P3 and P6
		if bool(pair.get("isFlushPlaza", false)) and str(pair.get("plazaId", "")) != "P5":
			continue
		var pairSegMode: float = float(pair.get("segMode", 0.0))
		# Skip bulky coping rim on EXEC x12 Stage 3 thin glowing crystal shards (2.9)
		if pairSegMode > 2.75 and pairSegMode < 3.0:
			continue
		# On AsymmetricSlabs (1.0) and EXEC x12 Stage 2 (2.5), trace core walkable boundary cleanly so coping never floats on wings or cuts across lanes
		var rimSourceOutline: PackedVector2Array = pair["coreOutline"] if (pair.has("coreOutline") and (absf(pairSegMode - 1.0) < 0.25 or absf(pairSegMode - 2.5) < 0.25)) else pair["outline"]
		var outline: PackedVector2Array = ensureCounterClockwise(rimSourceOutline)
		if outline.size() < 3:
			continue
		var middleTime: float = clampf((float(pair["start"]) + float(pair["end"])) * 0.5, 0.0, duration)
		var chunkIdx: int = clampi(int(middleTime / chunkSpanSeconds), 0, chunkCount - 1)
		var anchor: Vector3 = chunkAnchors[chunkIdx]
		var builder: SurfaceTool = builders[chunkIdx]
		for edge: int in range(outline.size()):
			var a: Vector2 = outline[edge]
			var b: Vector2 = outline[(edge + 1) % outline.size()]
			var edgeDelta: Vector2 = b - a
			var edgeLen: float = edgeDelta.length()
			if edgeLen < 0.006:
				continue
			if isInternalChunkSeamEdge(a, b, pair):
				continue
			# For ensureCounterClockwise(outline) in Godot 2D (X, Z), inward 2D normal is (edgeDelta.y, -edgeDelta.x) / edgeLen
			var inward: Vector2 = Vector2(edgeDelta.y, -edgeDelta.x) / edgeLen
			var mid: Vector2 = (a + b) * 0.5
			# Verify exterior edge: outside probe has no same-level floor
			var inProbe: Dictionary = floorSurfaceAt(Vector3(mid.x + inward.x * 0.06, 0.0, mid.y + inward.y * 0.06))
			if inProbe.is_empty():
				continue
			var midHeight: float = float(inProbe["position"].y)
			var outProbe: Dictionary = floorSurfaceAt(Vector3(mid.x - inward.x * 0.14, 0.0, mid.y - inward.y * 0.14))
			if not outProbe.is_empty() and absf(float(outProbe["position"].y) - midHeight) < 0.35:
				continue
			var surfA: Dictionary = floorSurfaceAt(Vector3(a.x + inward.x * 0.05, 0.0, a.y + inward.y * 0.05))
			var surfB: Dictionary = floorSurfaceAt(Vector3(b.x + inward.x * 0.05, 0.0, b.y + inward.y * 0.05))
			var topA: float = (float(surfA["position"].y) if not surfA.is_empty() else midHeight) + RIM_SURFACE_OFFSET
			var topB: float = (float(surfB["position"].y) if not surfB.is_empty() else midHeight) + RIM_SURFACE_OFFSET
			var aOuter: Vector3 = Vector3(a.x, topA, a.y) - anchor
			var bOuter: Vector3 = Vector3(b.x, topB, b.y) - anchor
			var aInner: Vector3 = aOuter + Vector3(inward.x, 0.0, inward.y) * RIM_WIDTH
			var bInner: Vector3 = bOuter + Vector3(inward.x, 0.0, inward.y) * RIM_WIDTH
			var lipLift: Vector3 = Vector3.UP * 0.026
			emitTriangle(builder, aOuter + lipLift, aInner + lipLift, bInner + lipLift, Vector3.UP, Color.WHITE)
			emitTriangle(builder, aOuter + lipLift, bInner + lipLift, bOuter + lipLift, Vector3.UP, Color.WHITE)
			var outNormal: Vector3 = Vector3(-inward.x, 0.0, -inward.y)
			emitShadedQuad(builder, aOuter + lipLift, aOuter - Vector3.UP * 0.05, bOuter - Vector3.UP * 0.05, bOuter + lipLift, outNormal, Color(0.96, 0.97, 1.0), Color(0.75, 0.78, 0.84))
			chunkTriCounts[chunkIdx] += 4
			segments += 1

	for idx: int in range(chunkCount):
		if chunkTriCounts[idx] == 0:
			continue
		var rimView: MeshInstance3D = MeshInstance3D.new()
		rimView.name = "GroundEdgeRim_%02d" % idx
		rimView.mesh = builders[idx].commit()
		rimView.position = chunkAnchors[idx]
		rimView.material_override = rimCopingMaterial
		rimView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rimView.visibility_range_end = 168.0
		rimView.visibility_range_end_margin = 18.0
		road.add_child(rimView)
	groundRimSegmentCount = segments
	buildExecIslandOuterBorders()

func simplifyOuterBorderPolygon(poly: PackedVector2Array) -> PackedVector2Array:
	var pts: PackedVector2Array = ensureCounterClockwise(poly)
	if pts.size() < 3:
		return pts
	var compact: PackedVector2Array = []
	for pt: Vector2 in pts:
		if compact.is_empty() or compact[-1].distance_to(pt) > 0.018:
			compact.append(pt)
	while compact.size() > 2 and compact[0].distance_to(compact[-1]) <= 0.018:
		compact.remove_at(compact.size() - 1)
	var changed: bool = true
	while changed and compact.size() >= 4:
		changed = false
		var nextPts: PackedVector2Array = []
		var count: int = compact.size()
		for i: int in range(count):
			var pPrev: Vector2 = compact[(i - 1 + count) % count]
			var pCur: Vector2 = compact[i]
			var pNext: Vector2 = compact[(i + 1) % count]
			var e0: Vector2 = (pCur - pPrev).normalized()
			var e1: Vector2 = (pNext - pCur).normalized()
			if absf(e0.cross(e1)) < 0.025 and e0.dot(e1) > 0.99:
				changed = true
				continue
			nextPts.append(pCur)
		if nextPts.size() >= 3:
			compact = nextPts
		else:
			break
	return ensureCounterClockwise(compact)

func buildExecIslandOuterBorders() -> void:
	# Build ONE continuous outer perimeter border mesh per cohesive EXECUTION x12 island (0..11)
	# with ZERO internal segment dividers; rides with its island in exec_island_reveal.
	var groups: Dictionary = {}
	for pair: Dictionary in floorMeshPairs:
		if pair.get("performMode", &"") != &"exec_island_reveal":
			continue
		var gIdx: int = int(pair.get("islandGroupIdx", -1))
		if gIdx < 0:
			continue
		if not groups.has(gIdx):
			groups[gIdx] = []
		(groups[gIdx] as Array).append(pair)

	var groupIds: Array = groups.keys()
	groupIds.sort()
	for gKey: Variant in groupIds:
		var gIdx: int = int(gKey)
		var groupPairs: Array = groups[gIdx] as Array
		if groupPairs.is_empty():
			continue
		var firstPair: Dictionary = groupPairs[0] as Dictionary
		var islandStart: float = float(firstPair.get("islandStart", float(firstPair["start"])))
		var islandEnd: float = float(firstPair.get("islandEnd", float(firstPair["end"])))
		var islandPivot: Vector3 = firstPair.get("islandPivot", firstPair["basePosition"]) as Vector3
		var deckY: float = plateauHeightAt((islandStart + islandEnd) * 0.5) - 0.5

		# Union all sub-segment footprints of this island into one unified outer silhouette
		var unionPolys: Array[PackedVector2Array] = []
		for pVar: Variant in groupPairs:
			var pair: Dictionary = pVar as Dictionary
			var rawPoly: PackedVector2Array = ensureCounterClockwise(pair["outline"] as PackedVector2Array)
			if rawPoly.size() < 3:
				continue
			var expandedList: Array[PackedVector2Array] = Geometry2D.offset_polygon(rawPoly, 0.005, Geometry2D.JOIN_MITER)
			var current: PackedVector2Array = ensureCounterClockwise(expandedList[0]) if not expandedList.is_empty() else rawPoly
			var nextUnion: Array[PackedVector2Array] = []
			for existing: PackedVector2Array in unionPolys:
				var merged: Array[PackedVector2Array] = Geometry2D.merge_polygons(current, existing)
				var outerMerged: Array[PackedVector2Array] = []
				for mp: PackedVector2Array in merged:
					if not Geometry2D.is_polygon_clockwise(mp):
						outerMerged.append(mp)
				if outerMerged.size() == 1:
					current = ensureCounterClockwise(outerMerged[0])
				else:
					nextUnion.append(existing)
			nextUnion.append(current)
			unionPolys = nextUnion

		var finalPolys: Array[PackedVector2Array] = []
		for up: PackedVector2Array in unionPolys:
			var shrunkList: Array[PackedVector2Array] = Geometry2D.offset_polygon(up, -0.005, Geometry2D.JOIN_MITER)
			if not shrunkList.is_empty():
				for sp: PackedVector2Array in shrunkList:
					if not Geometry2D.is_polygon_clockwise(sp):
						finalPolys.append(simplifyOuterBorderPolygon(sp))
			else:
				finalPolys.append(simplifyOuterBorderPolygon(up))

		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var emittedEdges: int = 0
		var colOuterTop: Color = Color("ffe6ec")
		var colMidRim: Color = Color("ff2442")
		var colInnerEdge: Color = Color("e61e38")
		var colInnerFade: Color = Color("160b14")
		var colSideTop: Color = Color("ffe0e8")
		var colSideBot: Color = Color("b8142e")
		var wCore: float = 0.065
		var wTotal: float = 0.145

		for outerPoly: PackedVector2Array in finalPolys:
			var nCount: int = outerPoly.size()
			if nCount < 3:
				continue
			var inwards: Array[Vector2] = []
			var edgeActive: Array[bool] = []
			inwards.resize(nCount)
			edgeActive.resize(nCount)
			for e: int in range(nCount):
				var a: Vector2 = outerPoly[e]
				var b: Vector2 = outerPoly[(e + 1) % nCount]
				var d: Vector2 = b - a
				var eLen: float = d.length()
				if eLen < 0.008:
					inwards[e] = Vector2.ZERO
					edgeActive[e] = false
					continue
				var inNorm: Vector2 = Vector2(-d.y, d.x) / eLen
				inwards[e] = inNorm
				var mid: Vector2 = (a + b) * 0.5
				var outProbe: Dictionary = floorSurfaceAt(Vector3(mid.x - inNorm.x * 0.14, 0.0, mid.y - inNorm.y * 0.14))
				edgeActive[e] = outProbe.is_empty() or absf(float(outProbe["position"].y) - deckY) >= 0.06

			var miters: Array[Vector2] = []
			miters.resize(nCount)
			for v: int in range(nCount):
				var ePrev: int = (v - 1 + nCount) % nCount
				var eNext: int = v
				if edgeActive[ePrev] and edgeActive[eNext]:
					var bis: Vector2 = inwards[ePrev] + inwards[eNext]
					var denom: float = maxf(0.35, 1.0 + inwards[ePrev].dot(inwards[eNext]))
					miters[v] = bis / denom
				elif edgeActive[eNext]:
					miters[v] = inwards[eNext]
				elif edgeActive[ePrev]:
					miters[v] = inwards[ePrev]
				else:
					miters[v] = Vector2.ZERO

			for e: int in range(nCount):
				if not edgeActive[e]:
					continue
				var eNext: int = (e + 1) % nCount
				var a: Vector2 = outerPoly[e]
				var b: Vector2 = outerPoly[eNext]
				var mA: Vector2 = miters[e]
				var mB: Vector2 = miters[eNext]
				var pA0: Vector3 = Vector3(a.x, deckY + 0.018, a.y) - islandPivot
				var pB0: Vector3 = Vector3(b.x, deckY + 0.018, b.y) - islandPivot
				var pA1: Vector3 = Vector3(a.x + mA.x * wCore, deckY + 0.016, a.y + mA.y * wCore) - islandPivot
				var pB1: Vector3 = Vector3(b.x + mB.x * wCore, deckY + 0.016, b.y + mB.y * wCore) - islandPivot
				var pA2: Vector3 = Vector3(a.x + mA.x * wTotal, deckY + 0.013, a.y + mA.y * wTotal) - islandPivot
				var pB2: Vector3 = Vector3(b.x + mB.x * wTotal, deckY + 0.013, b.y + mB.y * wTotal) - islandPivot
				emitShadedQuad(st, pA0, pA1, pB1, pB0, Vector3.UP, colOuterTop, colMidRim)
				emitShadedQuad(st, pA1, pA2, pB2, pB1, Vector3.UP, colInnerEdge, colInnerFade)
				var pADown: Vector3 = Vector3(a.x, deckY - 0.072, a.y) - islandPivot
				var pBDown: Vector3 = Vector3(b.x, deckY - 0.072, b.y) - islandPivot
				var outN: Vector3 = Vector3(-inwards[e].x, 0.0, -inwards[e].y)
				emitShadedQuad(st, pA0, pADown, pBDown, pB0, outN, colSideTop, colSideBot)
				emittedEdges += 1

		if emittedEdges == 0:
			continue
		var borderView: MeshInstance3D = MeshInstance3D.new()
		borderView.name = "ExecIslandBorder_%02d" % gIdx
		borderView.mesh = st.commit()
		borderView.position = islandPivot
		borderView.material_override = execIslandBorderMaterial
		borderView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		borderView.visibility_range_end = 150.0
		borderView.visibility_range_end_margin = 20.0
		road.add_child(borderView)
		roadPerformPairs.append({
			"view": borderView,
			"basePosition": islandPivot,
			"baseBasis": Basis.IDENTITY,
			"start": islandStart,
			"end": islandEnd,
			"performMode": &"exec_island_reveal",
			"islandGroupIdx": gIdx,
			"islandStart": islandStart,
			"islandEnd": islandEnd,
			"islandPivot": islandPivot,
			"isSeamTrim": true,
			"isIslandBorder": true,
			"borderEdgeCount": emittedEdges,
		})

func registerFloorTriangle(a: Vector3, b: Vector3, c: Vector3) -> void:
	var index: int = floorSurfaces.size()
	floorSurfaces.append(PackedVector3Array([a, b, c]))
	var minX: float = minf(a.x, minf(b.x, c.x)) - 0.0001
	var maxX: float = maxf(a.x, maxf(b.x, c.x)) + 0.0001
	var minZ: float = minf(a.z, minf(b.z, c.z)) - 0.0001
	var maxZ: float = maxf(a.z, maxf(b.z, c.z)) + 0.0001
	floorSurfaceBounds.append(minX)
	floorSurfaceBounds.append(maxX)
	floorSurfaceBounds.append(minZ)
	floorSurfaceBounds.append(maxZ)
	var x0: int = int(floor(minX * 0.25))
	var x1: int = int(floor(maxX * 0.25)) + 1
	var z0: int = int(floor(minZ * 0.25))
	var z1: int = int(floor(maxZ * 0.25)) + 1
	for x: int in range(x0, x1):
		for z: int in range(z0, z1):
			var key: Vector2i = Vector2i(x, z)
			var bucket: Variant = floorSurfaceGrid.get(key, null)
			if bucket == null:
				floorSurfaceGrid[key] = [index]
			else:
				(bucket as Array).append(index)

func registerFloorSurface(face: PackedVector3Array) -> void:
	registerFloorTriangle(face[0], face[1], face[2])

func floorSurfaceAt(position: Vector3) -> Dictionary:
	var hit: Dictionary = {}
	var px: float = position.x
	var pz: float = position.z
	var key: Vector2i = Vector2i(int(floor(px / 4.0)), int(floor(pz / 4.0)))
	var bucket: Variant = floorSurfaceGrid.get(key, null)
	if bucket == null:
		return hit
	var point: Vector2 = Vector2(px, pz)
	for index: int in bucket:
		var bi: int = index * 4
		if px < floorSurfaceBounds[bi] or px > floorSurfaceBounds[bi + 1] or pz < floorSurfaceBounds[bi + 2] or pz > floorSurfaceBounds[bi + 3]:
			continue
		var face: PackedVector3Array = floorSurfaces[index]
		var a: Vector2 = Vector2(face[0].x, face[0].z)
		var b: Vector2 = Vector2(face[1].x, face[1].z)
		var c: Vector2 = Vector2(face[2].x, face[2].z)
		var denominator: float = (b - a).cross(c - a)
		if absf(denominator) < 0.000001:
			continue
		var weightB: float = (point - a).cross(c - a) / denominator
		var weightC: float = (b - a).cross(point - a) / denominator
		var weightA: float = 1.0 - weightB - weightC
		if minf(weightA, minf(weightB, weightC)) < -0.00001:
			continue
		var height: float = face[0].y * weightA + face[1].y * weightB + face[2].y * weightC
		if not hit.is_empty() and height <= float(hit["position"].y):
			continue
		var normal: Vector3 = (face[1] - face[0]).cross(face[2] - face[0]).normalized()
		if normal.y < 0.0:
			normal = -normal
		hit = {"found": true, "position": Vector3(px, height, pz), "normal": normal}
	if hit.is_empty() and is_instance_valid(mvGameplay) and is_instance_valid(mvGameplay.press) and mvGameplay.press.visible:
		return mvGameplay.press.surfaceAt(position)
	return hit

func buildFloorPart(from: Vector3, to: Vector3, time: float, extendStart: bool, extendEnd: bool) -> void:
	var deckY: float = plateauHeightAt(time) - 0.5
	var flatFrom: Vector3 = Vector3(from.x, deckY + 0.5, from.z)
	var flatTo: Vector3 = Vector3(to.x, deckY + 0.5, to.z)
	var forward: Vector3 = (flatTo - flatFrom).normalized()
	var lateral: Vector3 = forward.cross(Vector3.UP).normalized()
	var orientation: Basis = Basis(forward, Vector3.UP, lateral)
	var width: float = routeWidthAt(time)
	var start: Vector3 = flatFrom - forward * (width * 0.5 if extendStart else 0.0)
	var end: Vector3 = flatTo + forward * (width * 0.5 if extendEnd else 0.0)
	var skirtDepth: float = 18.0
	var center: Vector3 = Vector3((start.x + end.x) * 0.5, deckY - skirtDepth * 0.5, (start.z + end.z) * 0.5)
	var size: Vector3 = Vector3(start.distance_to(end), skirtDepth, width)
	var surface: MeshInstance3D = box(road, center, size, introRoadMaterial)
	surface.name = "IntroViaductDeck"
	surface.basis = orientation
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = surface.mesh.create_trimesh_shape()
	collider.transform = Transform3D(orientation, center)
	floorBody.add_child(collider)
	var top: PackedVector3Array = []
	var outline: PackedVector2Array = []
	for corner: Vector3 in [Vector3(-size.x, size.y, -size.z), Vector3(size.x, size.y, -size.z), Vector3(size.x, size.y, size.z), Vector3(-size.x, size.y, size.z)]:
		var worldCorner: Vector3 = orientation * (corner * 0.5) + center
		worldCorner.y = deckY
		top.append(worldCorner)
		outline.append(Vector2(worldCorner.x, worldCorner.z))
	floorMeshPairs.append({"view": surface, "collider": collider, "style": "start-pad", "start": -0.4, "end": 0.0, "outline": ensureCounterClockwise(outline)})
	for indices: Vector3i in [Vector3i(0, 1, 2), Vector3i(0, 2, 3)]:
		registerFloorSurface(PackedVector3Array([top[indices.x], top[indices.y], top[indices.z]]))

func buildJumps() -> void:
	var glow: GradientTexture2D = JumpPadVisual.glowTexture()
	for index: int in range(airborneEvents.size()):
		buildJumpAtIndex(index, glow)
	cliffEdgeFunnel = CliffEdgeFunnel.new()
	road.add_child(cliffEdgeFunnel)
	cliffEdgeFunnel.build(self)

func buildJumpAtIndex(index: int, glow: GradientTexture2D) -> void:
	var ev: Dictionary = airborneEvents[index]
	var evId: String = str(ev["id"])
	var evKind: String = str(ev["kind"])
	var startTime: float = float(ev["start"])
	var gapStart: float = float(ev["gapStart"])
	var isDirectDrop: bool = evKind == "drop" or ((evKind == "island_hop" or evKind == "alone_hop") and float(ev["launchVelocity"]) <= 0.001)
	var triggerTime: float = gapStart if isDirectDrop else startTime
	var start: Vector3 = routePosition(triggerTime)
	var padHalfW: float = float(ev["padHalfWidth"])
	var padWidth: float = maxf(3.6, padHalfW * 2.0)
	var segIdx: int = mini(turns.bsearch(startTime), segmentVelocities.size() - 1)
	var segVel: Vector3 = segmentVelocities[segIdx]
	var padYaw: float = atan2(segVel.x, segVel.z)

	var area: BaseTrigger = BaseTrigger.new()
	area.name = "DropEdge%02d_%s" % [index, evId] if evKind == "drop" else ("PillarHopEdge%02d_%s" % [index, evId] if evKind == "pillar_hop" else ("AloneHopEdge%02d_%s" % [index, evId] if evKind == "alone_hop" else ("IslandDropEdge%02d_%s" % [index, evId] if isDirectDrop else "JumpPad%02d_%s" % [index, evId])))
	area.position = start
	area.rotation.y = padYaw
	area.collision_layer = 0
	area.collision_mask = 1
	area.oneShot = true
	area.set_meta("half_width", padHalfW)
	area.set_meta("event_id", evId)
	area.set_meta("event_kind", evKind)
	area.set_meta("seg_dir", segIdx % 2)
	area.set_meta("ev_start", startTime)
	area.set_meta("ev_end", float(ev["end"]))
	area.set_meta("gap_start", gapStart)
	if evKind == "island_hop" or evKind == "pillar_hop" or evKind == "alone_hop" or evKind == "drop":
		# Swept heading-aligned launch prevents sideways/off-cliff false triggers
		area.monitoring = false
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(padWidth, 2.2, 0.36)
	collision.shape = shape
	area.add_child(collision)

	var behaviorNode: Node
	if isDirectDrop:
		behaviorNode = DropTriggerBehavior.new()
	else:
		var jumpComp: Node = load("res://#Template/[Scripts]/Trigger/Jump.gd").new()
		jumpComp.power = player.mass * float(ev["launchVelocity"])
		behaviorNode = jumpComp
	area.add_child(behaviorNode)
	area.triggered.connect(onJumpLaunched.bind(index))
	road.add_child(area)
	jumpPads.append(area)
	jumpComponents.append(behaviorNode)
	jumpRecords.append({
		"id": evId,
		"kind": evKind,
		"launched": false,
		"landed": false,
		"maximum_height": 0.0,
		"maximum_drop": 0.0,
		"start_y": float(ev["startY"]),
		"end_y": float(ev["endY"]),
	})

	var padSurf: Dictionary = floorSurfaceAt(routePosition(maxf(0.0, gapStart - 0.04)))
	var padFloorY: float = float(padSurf["position"].y) if not padSurf.is_empty() else (float(ev["startY"]) - 0.5)
	if evKind == "drop":
		# Restrained paragraph-matched open-mouth cliff lip guide (flanks frame a clear forward exit chute)
		var cliffHolder: Node3D = Node3D.new()
		cliffHolder.name = "CliffDropEdgeVisual%02d_%s" % [index, evId]
		var lipPos: Vector3 = routePosition(gapStart)
		cliffHolder.position = Vector3(lipPos.x, padFloorY, lipPos.z)
		cliffHolder.rotation.y = PI * 0.25
		road.add_child(cliffHolder)
		if evId == "E03":
			dropDeckCliffVisual = cliffHolder
			dropDeckCliffBaseY = padFloorY
		var dropTheme: Dictionary = artDirectionAt(startTime)
		var dropBg: Color = dropTheme.get("background", Color("0c121a")) as Color
		var isBrightPaper: bool = dropBg.get_luminance() > 0.55
		var dropAccent: Color = Color("3f9688") if (evId == "E04B" or evId == "E04C") else (Color("c48f48") if evId == "E04A" else (Color("45e0d2") if evId == "E01" else (Color("f0b857") if evId == "E03" else (Color("e67346") if evId == "E13" else Color("5cc9d9")))))
		var dropMat: StandardMaterial3D = makeMaterial(dropAccent, 0.35 if isBrightPaper else 1.05)
		var dropTrimMat: StandardMaterial3D = makeMaterial((dropTheme.get("obstacle", Color("324256")) as Color).darkened(0.18), 0.08 if isBrightPaper else 0.16)
		var wingSpan: float = 0.72 if evId == "E13" else maxf(0.45, padHalfW - 1.15)
		for sideSign: float in [-1.0, 1.0]:
			var wingCenterX: float = sideSign * (1.15 + wingSpan * 0.5)
			var lipWing: MeshInstance3D = box(cliffHolder, Vector3(wingCenterX, -0.018, -0.06), Vector3(wingSpan, 0.044, 0.12), dropMat)
			lipWing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bevelWing: MeshInstance3D = box(cliffHolder, Vector3(wingCenterX, -0.17, 0.05), Vector3(wingSpan, 0.28, 0.07), dropTrimMat)
			bevelWing.rotation.x = deg_to_rad(24.0)
			bevelWing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var downArrow: MeshInstance3D = box(cliffHolder, Vector3(sideSign * 0.42, -0.36, 0.24), Vector3(0.075, 0.56, 0.075), dropMat)
			downArrow.rotation.z = sideSign * 0.34
			downArrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif not isDirectDrop and evKind != "pillar_hop" and evKind != "alone_hop":
		var padHolder: JumpPadVisual = JumpPadVisual.new()
		padHolder.name = "JumpPadVisual%02d_%s" % [index, evId]
		padHolder.position = Vector3(start.x, padFloorY, start.z)
		padHolder.rotation.y = padYaw
		road.add_child(padHolder)
		var isWhiteGroundPad: bool = evId == "E02" or evId == "E04D"
		padHolder.build(self, glow, isWhiteGroundPad)
		jumpPadVisuals[index] = padHolder

func boxClearsAllRouteSegments(centerXZ: Vector2, halfSizeXZ: Vector2, minClearance: float) -> bool:
	var minX: float = centerXZ.x - halfSizeXZ.x
	var maxX: float = centerXZ.x + halfSizeXZ.x
	var minZ: float = centerXZ.y - halfSizeXZ.y
	var maxZ: float = centerXZ.y + halfSizeXZ.y
	var minClearSq: float = minClearance * minClearance
	for i: int in range(points.size() - 1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var segMinX: float = minf(a.x, b.x)
		var segMaxX: float = maxf(a.x, b.x)
		var segMinZ: float = minf(a.z, b.z)
		var segMaxZ: float = maxf(a.z, b.z)
		var dx: float = 0.0
		if segMaxX < minX:
			dx = minX - segMaxX
		elif segMinX > maxX:
			dx = segMinX - maxX
		var dz: float = 0.0
		if segMaxZ < minZ:
			dz = minZ - segMaxZ
		elif segMinZ > maxZ:
			dz = segMinZ - maxZ
		if dx * dx + dz * dz < minClearSq:
			return false
	return true

func buildLandingGuideRails() -> void:
	# Bilateral 0.45m Layer-3 physical guide rails along drop/ascent/soaring_leap landings up to 0.15s before first post-landing turn
	var railHeight: float = 0.45
	var railThickness: float = 0.22
	var railMat: StandardMaterial3D = makeMaterial(Color("324256"), 0.0)
	railMat.metallic = 0.42
	railMat.roughness = 0.44
	for evIdx: int in range(airborneEvents.size()):
		var ev: Dictionary = airborneEvents[evIdx]
		var evKind: String = str(ev["kind"])
		if not (evKind in ["drop", "ascent", "soaring_leap"]):
			continue
		var evEnd: float = float(ev["end"])
		var landStart: float = float(ev["gapEnd"]) + 0.04
		var nextTurnIdx: int = turns.bsearch(evEnd, true)
		var nextTurnT: float = turns[nextTurnIdx] if nextTurnIdx < turns.size() else duration
		var landEnd: float = minf(nextTurnT - 0.15, evEnd + 2.0)
		if landEnd - landStart < 0.06:
			continue
		var midT: float = (landStart + landEnd) * 0.5
		var segIdx: int = mini(turns.bsearch(midT), segmentVelocities.size() - 1)
		var alongX: bool = segIdx % 2 == 0
		var pStart: Vector3 = routePosition(landStart)
		var pEnd: Vector3 = routePosition(landEnd)
		var railLen: float = maxf(0.5, Vector2(pEnd.x - pStart.x, pEnd.z - pStart.z).length())
		var localHw: float = maxf(corridorHalfWidthAt(landStart), maxf(corridorHalfWidthAt(midT), corridorHalfWidthAt(landEnd)))
		var deckY: float = float(ev["endY"]) - 0.5
		var latOffset: float = localHw + 0.14 + railThickness * 0.5
		var sizeVec: Vector3 = Vector3(railLen, railHeight, railThickness) if alongX else Vector3(railThickness, railHeight, railLen)
		var halfXZ: Vector2 = Vector2(sizeVec.x * 0.5, sizeVec.z * 0.5)
		for sideSign: float in [-1.0, 1.0]:
			var railPos: Vector3 = Vector3(
				(pStart.x + pEnd.x) * 0.5 if alongX else (pStart.x + sideSign * latOffset),
				deckY + railHeight * 0.5,
				(pStart.z + sideSign * latOffset) if alongX else (pStart.z + pEnd.z) * 0.5
			)
			if not boxClearsAllRouteSegments(Vector2(railPos.x, railPos.z), halfXZ, 1.05):
				continue
			var railBody: StaticBody3D = StaticBody3D.new()
			railBody.name = "LandingGuideRail_%s_%s" % [str(ev["id"]), "L" if sideSign < 0.0 else "R"]
			railBody.collision_layer = 4
			railBody.collision_mask = 0
			railBody.position = railPos
			railBody.set_meta("route_barrier", true)
			railBody.set_meta("barrier_style", "landing-guide-rail")
			var railMesh: BoxMesh = BoxMesh.new()
			railMesh.size = sizeVec
			var railView: MeshInstance3D = MeshInstance3D.new()
			railView.mesh = railMesh
			railView.material_override = railMat
			railView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			railView.visibility_range_end = 155.0
			railView.visibility_range_end_margin = 16.0
			railBody.add_child(railView)
			var railCol: CollisionShape3D = CollisionShape3D.new()
			var railBox: BoxShape3D = BoxShape3D.new()
			railBox.size = sizeVec
			railCol.shape = railBox
			railBody.add_child(railCol)
			road.add_child(railBody)
			barrierBodies.append(railBody)
			barrierSegmentCount += 1

func buildDenseCornerNotchBlocks() -> void:
	# Layer-3 0.38m low architectural corner notch blocks for dense zigzags (SPEED * dt < 2.0 * hw)
	# Blocks straight-skip corner cutting while preserving >= max(localHw + 0.25, 1.48)m clearance for +-35ms human players
	var blockSize: Vector3 = Vector3(0.55, 0.38, 0.55)
	var halfXZ: Vector2 = Vector2(blockSize.x * 0.5, blockSize.z * 0.5)
	var notchMesh: BoxMesh = BoxMesh.new()
	notchMesh.size = blockSize
	var notchShape: BoxShape3D = BoxShape3D.new()
	notchShape.size = blockSize
	var notchMat: StandardMaterial3D = makeMaterial(Color("3b4a5e"), 0.0)
	notchMat.metallic = 0.30
	notchMat.roughness = 0.56
	for turnIdx: int in range(1, turns.size() - 1):
		var tB: float = turns[turnIdx - 1]
		var tC: float = turns[turnIdx]
		if (tB >= 147.70 and tB <= 159.00) or (tC >= 147.70 and tC <= 159.00):
			continue
		if inFlushObstaclePlaza(tB) or inFlushObstaclePlaza(tC):
			continue
		if inGap(tB) or inGap(tC) or inJumpRamp(tB) or inJumpRamp(tC):
			continue
		var dt: float = tC - tB
		var localHw: float = maxf(corridorHalfWidthAt(tB), corridorHalfWidthAt(tC))
		if SPEED * dt >= 2.0 * localHw:
			continue
		# Segment turnIdx - 1 goes into corner B = points[turnIdx], segment turnIdx goes from B to C = points[turnIdx + 1]
		var incomingAlongX: bool = ((turnIdx - 1) % 2 == 0)
		var cornerB: Vector3 = points[turnIdx]
		var deckY: float = plateauHeightAt(tB) - 0.5
		var minRouteClear: float = maxf(localHw + 0.25, 1.48)
		var pushOut: float = maxf(localHw + 0.26, 1.50) + halfXZ.x
		var bx: float = cornerB.x + pushOut if incomingAlongX else (cornerB.x - 0.12)
		var bz: float = (cornerB.z - 0.12) if incomingAlongX else (cornerB.z + pushOut)
		if not boxClearsAllRouteSegments(Vector2(bx, bz), halfXZ, minRouteClear):
			continue
		var notchBody: StaticBody3D = StaticBody3D.new()
		notchBody.name = "DenseCornerNotch_%03d" % turnIdx
		notchBody.collision_layer = 4
		notchBody.collision_mask = 0
		notchBody.position = Vector3(bx, deckY + blockSize.y * 0.5, bz)
		notchBody.set_meta("route_barrier", true)
		notchBody.set_meta("barrier_style", "dense-corner-notch")
		var notchView: MeshInstance3D = MeshInstance3D.new()
		notchView.mesh = notchMesh
		notchView.material_override = notchMat
		notchView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		notchView.visibility_range_end = 145.0
		notchView.visibility_range_end_margin = 16.0
		notchBody.add_child(notchView)
		var notchCol: CollisionShape3D = CollisionShape3D.new()
		notchCol.shape = notchShape
		notchBody.add_child(notchCol)
		road.add_child(notchBody)
		barrierBodies.append(notchBody)
		barrierSegmentCount += 1

func onJumpLaunched(_body: Node3D, index: int) -> void:
	var ev: Dictionary = airborneEvents[index]
	var evKind: String = str(ev["kind"])
	var isDirectDrop: bool = evKind == "drop" or float(ev["launchVelocity"]) <= 0.001
	activeJump = index
	bufferedIslandTurnTime = -1.0
	activeJumpVy = 0.0 if isDirectDrop else float(ev["launchVelocity"])
	if evKind == "island_hop" or evKind == "pillar_hop" or evKind == "alone_hop":
		# Analytical parabola driven by syncActiveAirborneTrajectory: zero Jolt high-G double-integration overshoot
		player.gravity_scale = 0.0
		player.linear_velocity = Vector3.ZERO
		PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
	else:
		player.gravity_scale = float(ev["gravityScale"])
		player.linear_velocity.y = activeJumpVy
	jumpRecords[index]["launched"] = true
	jumpRecords[index]["launch_song_time"] = songTime
	jumpRecords[index]["start_y"] = player.position.y
	if smokeTest or verifyRealtime:
		print("JUMP_LAUNCH id=%s kind=%s index=%d time=%.3f y=%.3f vy=%.3f gScale=%.2f" % [
			str(ev["id"]), evKind, index, songTime, player.position.y, activeJumpVy, float(ev["gravityScale"])
		])
	player.allowCreateTail = false
	player.line = null

func safeCollectibleTime(baseTime: float) -> float:
	var candidate: float = clampf(baseTime, 0.5, duration - 0.6)
	for jump: Dictionary in jumpWindows:
		if candidate > float(jump["start"]) - 0.35 and candidate < float(jump["end"]) + 0.35:
			candidate = float(jump["end"]) + 0.42
	return clampf(candidate, 0.5, duration - 0.6)

func safeCheckpointTime(baseTime: float) -> float:
	var target: float = safeCollectibleTime(baseTime)
	var bestTime: float = target
	var bestForwardMargin: float = -1.0
	for step: int in range(33):
		var deltaShift: float = (0.0 if step == 0 else (float((step + 1) / 2) * 0.12 * (-1.0 if step % 2 == 0 else 1.0)))
		var candidate: float = clampf(target + deltaShift, 1.2, duration - 1.2)
		if inGap(candidate) or inGap(candidate + 0.45) or inGap(candidate - 0.2):
			continue
		var turnIdx: int = turns.bsearch(candidate)
		var prevTurn: float = 0.0 if turnIdx == 0 else turns[turnIdx - 1]
		var nextTurnTime: float = duration if turnIdx >= turns.size() else turns[turnIdx]
		if candidate - prevTurn < 0.22:
			continue
		var forwardMargin: float = nextTurnTime - candidate
		if forwardMargin > bestForwardMargin:
			bestForwardMargin = forwardMargin
			bestTime = candidate
		if bestForwardMargin >= 0.60:
			break
	return bestTime

func buildContactShadowDisc(parent: Node3D, worldPos: Vector3, normal: Vector3, radius: float) -> MeshInstance3D:
	var discView: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.006
	cyl.radial_segments = 20
	cyl.rings = 0
	discView.mesh = cyl
	discView.material_override = contactShadowMaterial
	discView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tangent: Vector3 = Vector3.RIGHT if absf(normal.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var bitangent: Vector3 = normal.cross(tangent).normalized()
	tangent = bitangent.cross(normal).normalized()
	discView.global_transform = Transform3D(Basis(tangent, normal, bitangent), worldPos + normal * 0.006)
	parent.add_child(discView)
	return discView

func buildCollectibles() -> void:
	collectibles.clear()
	crownCheckpoints.clear()
	for index: int in range(10):
		buildDiamondCollectible(index, safeCollectibleTime(duration * [0.08, 0.17, 0.26, 0.35, 0.44, 0.53, 0.62, 0.71, 0.82, 0.91][index]))
	var crownTimes: Array[float] = [
		clampf(73.26, 1.2, duration - 1.2),
		clampf(159.16, 1.2, duration - 1.2),
		safeCheckpointTime(minf(204.65, duration - 1.2)),
	]
	for index: int in range(3):
		buildCrownCheckpoint(index, crownTimes[index])

func buildDiamondCollectible(index: int, time: float) -> void:
	var holder: Node3D = Node3D.new()
	holder.name = "Diamond%02d" % (index + 1)
	var routePt: Vector3 = routePosition(time)
	holder.position = routePt + Vector3.UP * 0.3
	road.add_child(holder)
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = load("res://#Template/[Resources]/Models/Diamond.obj")
	visual.material_override = makeMaterial(Color("53e9ee"), 1.35)
	visual.scale = Vector3.ONE * 0.55
	holder.add_child(visual)
	var area: BaseTrigger = BaseTrigger.new()
	area.collision_layer = 0
	area.collision_mask = 1
	area.oneShot = false
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = 1.25
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	area.add_child(collision)
	var behavior: Node = load("res://Levels/WorldExecuteMe/MVCollectible.gd").new()
	behavior.kind = "diamond"
	behavior.itemIndex = index
	behavior.level = self
	behavior.visual = visual
	behavior.set_meta("song_time", time)
	area.add_child(behavior)
	holder.add_child(area)
	collectibles.append(behavior)

const CROWN_EMBLEM_HALF_W: float = 1.21125
const CROWN_EMBLEM_HALF_H: float = 1.12100
const CROWN_EMBLEM_SAFETY_MARGIN: float = 0.35

func isCrownPointInDynamicOrHollowRoad(pt: Vector3) -> bool:
	if not is_instance_valid(mvGameplay):
		return false
	var roadOrigin: Vector3 = mvGameplay.get("origin") as Vector3
	var roadSpeed: float = maxf(float(mvGameplay.get("speed")), 0.001)
	var alongDir: Vector3 = Vector3(0.7071067812, 0.0, 0.7071067812)
	var sideDir: Vector3 = Vector3(-0.7071067812, 0.0, 0.7071067812)
	var rel: Vector3 = pt - roadOrigin
	var tProj: float = rel.dot(alongDir) / roadSpeed
	if tProj < 0.0:
		return false
	if tProj > duration - 0.55:
		# Terminal static forecourt / FinalPyramid base slab beyond C5 dynamic chunks
		return false
	if inGap(tProj):
		return true
	for jw: Dictionary in jumpWindows:
		if tProj >= float(jw["start"]) - 0.35 and tProj <= float(jw["end"]) + 0.35:
			return true
	if int(mvGameplay.call("bridgeAt", tProj)) >= 0:
		return true
	if String(mvGameplay.call("flipSlabKindAt", tProj)) != "":
		return true
	if (tProj >= 56.90 and tProj <= 58.15) or (tProj >= 67.05 and tProj <= 70.05):
		return true
	if tProj >= 177.50 and tProj <= 185.45:
		return true
	var c5End: float = float(mvGameplay.get("c5EndTime"))
	if tProj >= 192.62 and tProj < c5End + 0.08:
		return true
	if bool(mvGameplay.call("isPointHollowedOnCard", tProj, pt)):
		return true
	var rawSlots: Variant = mvGameplay.get("slots")
	if rawSlots is Array:
		var uWorld: float = rel.dot(sideDir)
		var centerVal: float = float(mvGameplay.call("valueAt", mvGameplay.get("centers"), tProj))
		var uLocal: float = uWorld - centerVal
		for slotVar: Variant in rawSlots:
			var sd: Dictionary = slotVar as Dictionary
			if tProj >= float(sd["start"]) - 0.08 and tProj <= float(sd["end"]) + 0.08:
				var sSide: int = int(sd["side"])
				var sideVal: float = uLocal * float(sSide)
				if sideVal >= float(sd["inner"]) - 0.12 and sideVal <= float(sd["outer"]) + 0.12:
					return true
	return false

func pointHitsCollisionShapeAtDeck(worldPt: Vector3, shapeXform: Transform3D, shape: Shape3D, deckY: float, pad: float) -> bool:
	var localPt: Vector3 = shapeXform.affine_inverse() * Vector3(worldPt.x, deckY + 0.45, worldPt.z)
	if shape is BoxShape3D:
		var halfExt: Vector3 = (shape as BoxShape3D).size * 0.5
		if absf(localPt.x) <= halfExt.x + pad and absf(localPt.z) <= halfExt.z + pad:
			var minShapeY: float = shapeXform.origin.y - halfExt.y
			var maxShapeY: float = shapeXform.origin.y + halfExt.y
			if maxShapeY >= deckY - 0.15 and minShapeY <= deckY + 2.60:
				return true
	elif shape is CylinderShape3D:
		var cyl: CylinderShape3D = shape as CylinderShape3D
		var rPad: float = cyl.radius + pad
		if localPt.x * localPt.x + localPt.z * localPt.z <= rPad * rPad:
			var minCylY: float = shapeXform.origin.y - cyl.height * 0.5
			var maxCylY: float = shapeXform.origin.y + cyl.height * 0.5
			if maxCylY >= deckY - 0.15 and minCylY <= deckY + 2.60:
				return true
	elif shape is SphereShape3D:
		var sph: SphereShape3D = shape as SphereShape3D
		var rSph: float = sph.radius + pad
		if localPt.x * localPt.x + localPt.z * localPt.z <= rSph * rSph:
			if shapeXform.origin.y + sph.radius >= deckY - 0.15 and shapeXform.origin.y - sph.radius <= deckY + 2.60:
				return true
	return false

func isCrownFootprintClearOfObstacles(centerPos: Vector3, samplePts: Array[Vector3], deckY: float) -> bool:
	var pad: float = 0.42
	if is_instance_valid(mvGameplay):
		var rawBarriers: Variant = mvGameplay.get("barriers")
		if rawBarriers is Array:
			for barVar: Variant in rawBarriers:
				var barBody: StaticBody3D = barVar as StaticBody3D
				if not is_instance_valid(barBody):
					continue
				if Vector2(barBody.global_position.x - centerPos.x, barBody.global_position.z - centerPos.z).length() > 18.0:
					continue
				for child: Node in barBody.get_children():
					var colShape: CollisionShape3D = child as CollisionShape3D
					if colShape == null or colShape.shape == null:
						continue
					var xform: Transform3D = colShape.global_transform
					for pt: Vector3 in samplePts:
						if pointHitsCollisionShapeAtDeck(pt, xform, colShape.shape, deckY, pad):
							return false
		var rawMechs: Variant = mvGameplay.get("mechanisms")
		if rawMechs is Array:
			for mechVar: Variant in rawMechs:
				var md: Dictionary = mechVar as Dictionary
				var unit: StaticBody3D = md.get("unit") as StaticBody3D
				if not is_instance_valid(unit):
					continue
				var settledBase: Vector3 = md.get("base", unit.global_position) as Vector3
				if Vector2(settledBase.x - centerPos.x, settledBase.z - centerPos.z).length() > 18.0:
					continue
				var settledUnitXform: Transform3D = Transform3D(unit.global_basis, settledBase)
				for child: Node in unit.get_children():
					var colShape: CollisionShape3D = child as CollisionShape3D
					if colShape == null or colShape.shape == null:
						continue
					var xform: Transform3D = settledUnitXform * colShape.transform
					for pt: Vector3 in samplePts:
						if pointHitsCollisionShapeAtDeck(pt, xform, colShape.shape, deckY, pad):
							return false
		var condBody: StaticBody3D = mvGameplay.get("body") as StaticBody3D
		if is_instance_valid(condBody):
			for child: Node in condBody.get_children():
				var colShape: CollisionShape3D = child as CollisionShape3D
				if colShape == null or colShape.shape == null or colShape.shape is ConcavePolygonShape3D:
					continue
				var xform: Transform3D = colShape.global_transform
				if Vector2(xform.origin.x - centerPos.x, xform.origin.z - centerPos.z).length() > 16.0:
					continue
				for pt: Vector3 in samplePts:
					if pointHitsCollisionShapeAtDeck(pt, xform, colShape.shape, deckY, pad):
						return false
	if is_instance_valid(finishObject):
		var invFinish: Transform3D = finishObject.global_transform.affine_inverse()
		var finishCenterLocal: Vector3 = invFinish * centerPos
		if absf(finishCenterLocal.x) < 16.0 and finishCenterLocal.z > -8.0 and finishCenterLocal.z < 24.0:
			for pt: Vector3 in samplePts:
				var lp: Vector3 = invFinish * pt
				# Stay well clear of both HalfPyramid shells (local Z >= ~3.2) and opening wings
				if lp.z >= 1.65:
					return false
				# Avoid overlapping the central LastConductingLine strip along local X = 0
				if absf(lp.x) < 0.70 and lp.z > -4.5:
					return false
	if mvStory != null and mvStory.get("groups") != null:
		for group: Node3D in mvStory.get("groups"):
			if not is_instance_valid(group):
				continue
			if Vector2(centerPos.x - group.global_position.x, centerPos.z - group.global_position.z).length() < 6.5:
				return false
	for excl: Dictionary in crownExclusions:
		var ec: Vector2 = excl["center"] as Vector2
		var er: float = float(excl["radius"])
		if Vector2(centerPos.x - ec.x, centerPos.z - ec.y).length() < er + 1.5:
			return false
	return true

func evaluateCrownGroundPlacement(candPos: Vector3, deckY: float, rightAxis: Vector3, upAxis: Vector3, margin: float) -> bool:
	var hw: float = CROWN_EMBLEM_HALF_W + margin
	var hh: float = CROWN_EMBLEM_HALF_H + margin
	var offsets: Array[Vector2] = [
		Vector2(0.0, 0.0),
		Vector2(-hw, hh),
		Vector2(hw, hh),
		Vector2(-hw, -hh),
		Vector2(hw, -hh),
		Vector2(0.0, hh),
		Vector2(0.0, -hh),
		Vector2(-hw, 0.0),
		Vector2(hw, 0.0),
	]
	var samplePts: Array[Vector3] = []
	for off: Vector2 in offsets:
		var p: Vector3 = candPos + rightAxis * off.x + upAxis * off.y
		var surf: Dictionary = floorSurfaceAt(p)
		if surf.is_empty():
			return false
		var hitPos: Vector3 = surf["position"] as Vector3
		var hitNormal: Vector3 = surf["normal"] as Vector3
		if absf(hitPos.y - deckY) > 0.12 or hitNormal.y < 0.98:
			return false
		if isCrownPointInDynamicOrHollowRoad(p):
			return false
		samplePts.append(p)
	var obsPts: Array[Vector3] = []
	for ix: int in range(-2, 3):
		for iy: int in range(-2, 3):
			obsPts.append(candPos + rightAxis * (hw * 0.5 * float(ix)) + upAxis * (hh * 0.5 * float(iy)))
	return isCrownFootprintClearOfObstacles(candPos, obsPts, deckY)

func chooseCrownMarkerPosition(crownTime: float) -> Dictionary:
	var crownPt: Vector3 = routePosition(crownTime)
	var deckY: float = plateauHeightAt(crownTime) - 0.5
	var emblemUp: Vector3 = SPINE_DIR.normalized()
	var emblemRight: Vector3 = emblemUp.cross(Vector3.UP).normalized()
	emblemUp = Vector3.UP.cross(emblemRight).normalized()
	var sideDir: Vector3 = Vector3(-0.7071067812, 0.0, 0.7071067812)

	var bestPos: Vector3 = Vector3(crownPt.x, deckY + 0.045, crownPt.z)
	var bestScore: float = -1.0e9
	var foundValid: bool = false

	# Pass 1: Search static solid LyricRoad surface around & ahead of the crown (9-point full footprint + 0.35m margin)
	if is_instance_valid(mvGameplay):
		var dtCandidates: Array[float] = [0.35, 0.50, 0.65, 0.80, 0.20, 0.10, 0.00, -0.05, -0.10, -0.15, -0.20, -0.25, -0.40, 1.00, 1.25]
		for dt: float in dtCandidates:
			var candT: float = clampf(crownTime + dt, 1.0, duration - 0.15)
			if inGap(candT):
				continue
			if absf((plateauHeightAt(candT) - 0.5) - deckY) > 0.12:
				continue
			var c5End: float = float(mvGameplay.get("c5EndTime"))
			if candT >= 192.62 and candT < c5End + 0.08:
				continue
			var roadCenter: Vector3 = mvGameplay.call("sampleAt", candT) as Vector3
			var roadSpan: float = float(mvGameplay.call("valueAt", mvGameplay.get("spans"), candT))
			var maxU: float = roadSpan - (CROWN_EMBLEM_HALF_W + CROWN_EMBLEM_SAFETY_MARGIN)
			if maxU < -0.1:
				continue
			var uVal: float = -maxU
			while uVal <= maxU + 0.001:
				var candPos: Vector3 = Vector3(roadCenter.x, deckY + 0.045, roadCenter.z) + sideDir * uVal
				var distToCrown: float = Vector2(candPos.x - crownPt.x, candPos.z - crownPt.z).length()
				if distToCrown >= 2.2 and distToCrown <= 9.2:
					if evaluateCrownGroundPlacement(candPos, deckY, emblemRight, emblemUp, CROWN_EMBLEM_SAFETY_MARGIN):
						var nearest: Dictionary = nearestRoutePoint(candPos)
						var dRoute: float = float(nearest["distance"])
						var edgeMargin: float = roadSpan - absf(uVal) - maxf(CROWN_EMBLEM_HALF_W, CROWN_EMBLEM_HALF_H)
						if dRoute >= 1.25 and edgeMargin >= 0.35:
							var forwardBonus: float = 28.0 if (dt >= 0.30 and dt <= 0.85) else (16.0 if dt >= 0.0 else (10.0 + dt * 80.0))
							var routeBonus: float = minf(dRoute, 3.2) * 8.0 - maxf(0.0, dRoute - 3.6) * 6.0
							var score: float = 100.0 + forwardBonus + routeBonus + minf(edgeMargin, 2.0) * 16.0 - absf(distToCrown - 5.2) * 4.0
							if score > bestScore:
								bestScore = score
								bestPos = candPos
								foundValid = true
				uVal += 0.45

	# Pass 2: For crowns on narrow/dynamic terminal segments (e.g. Crown #3 on C5 walkProfile), place on wide static FinalPyramid forecourt slab
	if not foundValid and is_instance_valid(finishObject):
		var finishDeckY: float = finishObject.global_position.y
		if absf(finishDeckY - deckY) <= 0.25:
			var localZList: Array[float] = [-3.0, -2.5, -2.0, -3.5, -1.5, -1.0, -4.0]
			var localXList: Array[float] = [-3.5, -3.0, -4.0, -2.5, 3.0, 3.5, -4.5, 4.0]
			for lz: float in localZList:
				for lx: float in localXList:
					var worldPt: Vector3 = finishObject.to_global(Vector3(lx, 0.045, lz))
					worldPt.y = deckY + 0.045
					var distToCrown: float = Vector2(worldPt.x - crownPt.x, worldPt.z - crownPt.z).length()
					if distToCrown > 15.8:
						continue
					if evaluateCrownGroundPlacement(worldPt, deckY, emblemRight, emblemUp, CROWN_EMBLEM_SAFETY_MARGIN):
						var nearest: Dictionary = nearestRoutePoint(worldPt)
						var dRoute: float = float(nearest["distance"])
						var forecourtMargin: float = minf(11.0 - absf(lx) - CROWN_EMBLEM_HALF_W, (lz + 6.0) - CROWN_EMBLEM_HALF_H)
						# Prefer viewer-left forecourt close to Crown #3, well clear of central approach line and pyramid front edge
						var sidePref: float = 16.0 if lx < 0.0 else 4.0
						var score: float = 100.0 + sidePref + minf(forecourtMargin, 2.5) * 14.0 + minf(dRoute, 3.5) * 6.0 - absf(distToCrown - 14.0) * 4.0
						if score > bestScore:
							bestScore = score
							bestPos = worldPt
							foundValid = true

	# Pass 3: Relaxed safety fallback (0.25m margin, allowing on-route placement on any static ground nearby)
	if not foundValid and is_instance_valid(mvGameplay):
		for dt: float in [0.40, 0.65, 0.15, 0.00, -0.35, 1.00, 1.35]:
			var candT: float = clampf(crownTime + dt, 1.0, duration - 0.1)
			if inGap(candT) or absf((plateauHeightAt(candT) - 0.5) - deckY) > 0.12:
				continue
			var rp: Vector3 = routePosition(candT)
			var candPos: Vector3 = Vector3(rp.x, deckY + 0.045, rp.z)
			if evaluateCrownGroundPlacement(candPos, deckY, emblemRight, emblemUp, 0.25):
				bestPos = candPos
				foundValid = true
				break

	return {"position": bestPos, "deckY": deckY}

func chooseOffRoadCrownMarker(index: int, crownTime: float) -> Dictionary:
	var deckY: float = plateauHeightAt(crownTime) - 0.5
	if index == 0 and is_instance_valid(mvGameplay):
		var stagesVar: Variant = mvGameplay.get("stages")
		if stagesVar is Array:
			for stg: Variant in stagesVar as Array:
				if stg is Node3D and (stg as Node3D).name == "TimeChamber":
					var terracePos: Vector3 = (stg as Node3D).get("crown1TerraceWorldPos") as Vector3
					if terracePos.length_squared() > 1.0:
						return {"position": terracePos + Vector3.UP * 0.045, "deckY": terracePos.y, "offRoad": true}
		var sideDir0: Vector3 = Vector3(-0.7071067812, 0.0, 0.7071067812)
		var alongDir0: Vector3 = Vector3(0.7071067812, 0.0, 0.7071067812)
		var exitEdgePt: Vector3 = mvGameplay.call("edgeAt", 73.38, 1) as Vector3
		var fallbackTerrace: Vector3 = Vector3(exitEdgePt.x, deckY + 1.60, exitEdgePt.z) + sideDir0 * 0.53 + alongDir0 * 11.50
		return {"position": fallbackTerrace + Vector3.UP * 0.045, "deckY": deckY + 1.60, "offRoad": true}
	if index == 1 and is_instance_valid(mvGameplay):
		# 7th ("七") off-road counting plaque right behind Fem (160.803s) at 161.700s in MemoryStage.SixLanguages
		var sideDir: Vector3 = Vector3(-0.7071067812, 0.0, 0.7071067812)
		var roadEdgePt: Vector3 = mvGameplay.call("edgeAt", 161.700, 1) as Vector3
		var terraceCenter: Vector3 = Vector3(roadEdgePt.x, deckY, roadEdgePt.z) + sideDir * 2.54 + Vector3.UP * 0.045
		return {"position": terraceCenter, "deckY": deckY, "offRoad": true}
	var fallback: Dictionary = chooseCrownMarkerPosition(crownTime)
	fallback["offRoad"] = false
	return fallback

func buildCrownCheckpoint(index: int, time: float) -> void:
	var crownRoot: Node3D = CROWN_CHECKPOINT_SCENE.instantiate() as Node3D
	crownRoot.name = "Crown%02d" % (index + 1)
	var routePt: Vector3 = routePosition(time)
	var surf: Dictionary = floorSurfaceAt(routePt)
	var floorPt: Vector3 = surf["position"] if not surf.is_empty() else (routePt - Vector3.UP * 0.5)
	var floorNormal: Vector3 = Vector3.UP
	crownRoot.position = Vector3(routePt.x, floorPt.y + 0.82, routePt.z)
	crownRoot.set_meta("ground_emblem_placed", true)
	road.add_child(crownRoot)

	buildContactShadowDisc(road, floorPt, floorNormal, 0.68)

	var segIdx: int = mini(turns.bsearch(time), segmentVelocities.size() - 1)
	var segHeading: Vector3 = segmentVelocities[segIdx]
	segHeading.y = 0.0
	segHeading = segHeading.normalized() if segHeading.length_squared() > 0.0001 else Vector3.RIGHT
	var segYaw: float = atan2(segHeading.x, segHeading.z)

	var crownMesh: MeshInstance3D = crownRoot.get_node_or_null("Crown") as MeshInstance3D
	if crownMesh:
		crownMesh.scale = Vector3.ONE * 0.82
		var crownMat: StandardMaterial3D = makeMaterial(Color("ffd85c"), 0.72)
		crownMat.metallic = 0.35
		crownMat.roughness = 0.26
		crownMesh.material_override = crownMat
		crownMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	var reviveNode: Node3D = crownRoot.get_node_or_null("RevivePosition") as Node3D
	if reviveNode:
		reviveNode.global_position = Vector3(routePt.x, floorPt.y + 0.5, routePt.z)
		reviveNode.visible = false

	# Place classic flat golden Dancing Line crown silhouette flush on a solid off-road architectural surface (Crown #1/#2) or forecourt (Crown #3)
	var markerInfo: Dictionary = chooseOffRoadCrownMarker(index, time)
	var markerPos: Vector3 = markerInfo["position"]
	crownExclusions.append({"center": Vector2(markerPos.x, markerPos.z), "radius": 2.6})

	var emblemUp: Vector3 = SPINE_DIR.normalized()
	var emblemRight: Vector3 = emblemUp.cross(Vector3.UP).normalized()
	emblemUp = Vector3.UP.cross(emblemRight).normalized()

	var auraParticles: CPUParticles3D = crownRoot.get_node_or_null("FX_CrownAura") as CPUParticles3D
	if auraParticles:
		auraParticles.scale_amount_min = 1.35
		auraParticles.scale_amount_max = 2.65
		auraParticles.amount = 12

	var crownSpriteHolder: Node3D = crownRoot.get_node_or_null("CrownSprite") as Node3D
	if crownSpriteHolder:
		crownSpriteHolder.set_meta("ground_emblem_placed", true)
		if bool(markerInfo.get("offRoad", false)):
			crownRoot.set_meta("outer_emblem_placed", true)
			crownSpriteHolder.set_meta("outer_emblem_placed", true)
		crownSpriteHolder.global_position = markerPos
		crownSpriteHolder.global_basis = Basis(emblemRight, emblemUp, Vector3.UP)
		var outlineSpr: Sprite3D = crownSpriteHolder.get_node_or_null("CrownOutline") as Sprite3D
		var insideSpr: Sprite3D = crownSpriteHolder.get_node_or_null("CrownInside") as Sprite3D
		var outlineCol: Color = Color(1.0, 0.86, 0.20, 0.96)
		var insideCol: Color = Color(1.0, 0.85, 0.14, 1.0)
		crownSpriteHolder.set_meta("crown_outline_color", outlineCol)
		crownSpriteHolder.set_meta("crown_inside_color", insideCol)
		if outlineSpr:
			outlineSpr.pixel_size = 0.0095
			outlineSpr.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			outlineSpr.shaded = false
			outlineSpr.double_sided = true
			outlineSpr.modulate = outlineCol
			outlineSpr.render_priority = 2
			outlineSpr.position = Vector3(0.0, 0.0, 0.008)
		if insideSpr:
			insideSpr.pixel_size = 0.0095
			insideSpr.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			insideSpr.shaded = false
			insideSpr.double_sided = true
			insideSpr.render_priority = 1
			insideSpr.position = Vector3(0.0, 0.0, 0.004)
			insideSpr.modulate = Color(insideCol.r, insideCol.g, insideCol.b, 0.0)

	var crownArea: BaseTrigger = crownRoot.get_node("Area3D") as BaseTrigger
	crownArea.collision_layer = 0
	crownArea.collision_mask = 1
	crownArea.oneShot = false
	crownArea.requirePlaying = true
	crownArea.global_position = Vector3(routePt.x, floorPt.y + 0.5, routePt.z)
	crownArea.global_rotation = Vector3(0.0, segYaw, 0.0)
	var areaShapeNode: CollisionShape3D = crownArea.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if areaShapeNode and areaShapeNode.shape is BoxShape3D:
		var boxCopy: BoxShape3D = (areaShapeNode.shape as BoxShape3D).duplicate() as BoxShape3D
		boxCopy.size = Vector3(maxf(4.8, routeWidthAt(time)), 3.2, 1.5)
		areaShapeNode.shape = boxCopy

	var crownCp: CrownCheckpoint = crownArea.get_node("CrownCheckpoint") as CrownCheckpoint
	crownCp.AutoRecord = false
	crownCp.GameTime = time
	crownCp.playerSpeed = 0.0
	crownCp.direction = Checkpoint.Direction.First if segIdx % 2 == 0 else Checkpoint.Direction.Second
	crownCp.manualCamera = true
	crownCp.manualFog = true
	crownCp.manualLight = true
	crownCp.manualAmbient = true
	var cpFogProfile: Dictionary = computeChapterFogProfile(time, 0.0, 0.0, 0.0)
	crownCp.fog.useFog = true
	crownCp.fog.fogColor = chapterFogColorAt(time)
	crownCp.fog.start = 26.0 + float(cpFogProfile["beginAhead"])
	crownCp.fog.end = 26.0 + float(cpFogProfile["endAhead"])
	crownCp.light.rotation = $BasicOBJ_Group/DirectionalLight3D.rotation
	crownCp.light.color = Color("fff4e0")
	crownCp.light.intensity = 1.05
	crownCp.light.shadowStrength = 1.0
	crownCp.set_meta("song_time", time)
	crownCp.set_meta("kind", "crown")
	crownCp.set_meta("ground_emblem_placed", true)
	crownCheckpoints.append(crownCp)
	collectibles.append(crownCp)

func onCollectiblePicked(_behavior: Node) -> void:
	gemCount = LevelManager.gem
	crownCount = LevelManager.crown

func milestoneTime(baseTime: float) -> float:
	var best: float = clampf(baseTime, 0.0, duration - 0.3)
	var bestClearance: float = -1.0
	var offsets: Array[float] = [0.0]
	for step: int in range(1, 10):
		offsets.append(float(step) * 0.12)
		offsets.append(-float(step) * 0.12)
	for offset: float in offsets:
		var candidate: float = clampf(baseTime + offset, 0.0, duration - 0.3)
		if inGap(candidate) or not airborneEventAt(candidate, 0.28).is_empty():
			continue
		var clearance: float = 999.0
		for turn: float in turns:
			clearance = minf(clearance, absf(turn - candidate))
		if clearance > bestClearance:
			bestClearance = clearance
			best = candidate
		if bestClearance >= 0.45:
			break
	return best

func milestoneFloorExtent(point: Vector3, direction: Vector3, floorY: float) -> float:
	var extent: float = 0.0
	for step: int in range(1, 61):
		var offset: float = float(step) * 0.1
		var surface: Dictionary = floorSurfaceAt(point + direction * offset)
		if surface.is_empty() or absf(float(surface["position"].y) - floorY) > 0.6:
			break
		extent = offset
	return extent

func chooseMilestoneSide(floorPoint: Vector3, lateral: Vector3, floorY: float) -> float:
	var leftExt: float = milestoneFloorExtent(floorPoint, -lateral, floorY)
	var rightExt: float = milestoneFloorExtent(floorPoint, lateral, floorY)
	var leftScore: float = leftExt
	var rightScore: float = rightExt
	if mvStory != null and mvStory.get("groups") != null:
		for group: Node3D in mvStory.get("groups"):
			var distLeft: float = (floorPoint - lateral * 3.0).distance_to(group.global_position)
			var distRight: float = (floorPoint + lateral * 3.0).distance_to(group.global_position)
			if distLeft < 16.0:
				leftScore -= (16.0 - distLeft) * 0.6
			if distRight < 16.0:
				rightScore -= (16.0 - distRight) * 0.6
	return 1.0 if rightScore >= leftScore else -1.0

func milestoneBox(parent: Node3D, center: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	var bMesh: BoxMesh = BoxMesh.new()
	bMesh.size = size
	inst.mesh = bMesh
	inst.material_override = material
	inst.position = center
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.visibility_range_end = 155.0
	inst.visibility_range_end_margin = 16.0
	parent.add_child(inst)
	return inst

func orientMilestoneFacing(facingHorizontal: Vector3, tiltFromHorizontalDeg: float) -> Basis:
	var fHoriz: Vector3 = Vector3(facingHorizontal.x, 0.0, facingHorizontal.z)
	fHoriz = fHoriz.normalized() if fHoriz.length_squared() > 0.0001 else -SPINE_DIR.normalized()
	var leanBackRad: float = deg_to_rad(clampf(90.0 - tiltFromHorizontalDeg, 0.0, 88.0))
	var zAxis: Vector3 = (fHoriz * cos(leanBackRad) + Vector3.UP * sin(leanBackRad)).normalized()
	var xAxis: Vector3 = Vector3.UP.cross(zAxis)
	if xAxis.length_squared() < 0.0001:
		xAxis = fHoriz.cross(Vector3.UP)
	xAxis = xAxis.normalized()
	var yAxis: Vector3 = zAxis.cross(xAxis).normalized()
	return Basis(xAxis, yAxis, zAxis)

func orientMilestoneFlatGround(readRightHorizontal: Vector3) -> Basis:
	var xAxis: Vector3 = Vector3(readRightHorizontal.x, 0.0, readRightHorizontal.z)
	xAxis = xAxis.normalized() if xAxis.length_squared() > 0.0001 else SPINE_DIR.normalized().cross(Vector3.UP).normalized()
	var zAxis: Vector3 = Vector3.UP
	var yAxis: Vector3 = zAxis.cross(xAxis).normalized()
	return Basis(xAxis, yAxis, zAxis)

func milestoneCylinder(parent: Node3D, center: Vector3, radius: float, height: float, material: Material, radialSegments: int = 32) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	var cMesh: CylinderMesh = CylinderMesh.new()
	cMesh.top_radius = radius
	cMesh.bottom_radius = radius
	cMesh.height = height
	cMesh.radial_segments = radialSegments
	cMesh.rings = 1
	inst.mesh = cMesh
	inst.material_override = material
	inst.position = center
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.visibility_range_end = 155.0
	inst.visibility_range_end_margin = 16.0
	parent.add_child(inst)
	return inst

func makeMilestoneTextSpec(fontRes: Font, txt: String, targetHeight: float, targetDepth: float) -> Dictionary:
	var cacheKey: String = "%s_%.3f_%.3f" % [txt, targetHeight, targetDepth]
	if milestoneTextSpecCache.has(cacheKey):
		return milestoneTextSpecCache[cacheKey] as Dictionary
	var baked: Dictionary = WEMRuntimeCache.getBakedMilestoneSpec(cacheKey)
	if not baked.is_empty():
		milestoneTextSpecCache[cacheKey] = baked
		return baked
	var text: TextMesh = TextMesh.new()
	text.font = fontRes
	text.text = txt
	text.font_size = 128
	text.depth = targetDepth
	text.pixel_size = 0.02
	text.curve_step = 2.0
	var rawAabb: AABB = text.get_aabb()
	var rawH: float = maxf(rawAabb.size.y, 0.01)
	text.pixel_size = 0.02 * (targetHeight / rawH)
	var finalAabb: AABB = text.get_aabb()
	var spec: Dictionary = {
		"mesh": text,
		"min": finalAabb.position,
		"max": finalAabb.end,
		"center": finalAabb.get_center(),
		"width": finalAabb.size.x,
		"height": finalAabb.size.y,
	}
	milestoneTextSpecCache[cacheKey] = spec
	return spec

func chooseSafeSideMilestoneBoxXZ(floorPt: Vector3, preferredDir: Vector3, baseOffset: float, panelBasis: Basis, halfWidth: float, halfHeight: float, minEdgeClearance: float, milestoneT: float, avoidStoryRadius: float = 0.0) -> Vector3:
	var pref: Vector3 = Vector3(preferredDir.x, 0.0, preferredDir.z).normalized()
	var spineN: Vector3 = SPINE_DIR.normalized()
	var dirs: Array[Vector3] = [pref, -pref]
	var localX: Vector3 = Vector3(panelBasis.x.x, 0.0, panelBasis.x.z)
	var localYPlanar: Vector3 = Vector3(panelBasis.y.x, 0.0, panelBasis.y.z)
	var localZPlanar: Vector3 = Vector3(panelBasis.z.x, 0.0, panelBasis.z.z)

	# Collect dense route points inside milestoneT +/- 6.5s for fast local multi-segment clearance
	var nearX: PackedFloat32Array = PackedFloat32Array()
	var nearZ: PackedFloat32Array = PackedFloat32Array()
	var nearHw: PackedFloat32Array = PackedFloat32Array()
	var nearReqSq: PackedFloat32Array = PackedFloat32Array()
	var tScan: float = maxf(0.0, milestoneT - 6.5)
	var tEnd: float = minf(duration, milestoneT + 6.5)
	while tScan <= tEnd + 0.001:
		var rp: Vector3 = routePosition(tScan)
		var hwVal: float = corridorHalfWidthAt(tScan)
		var reqVal: float = hwVal + minEdgeClearance
		nearX.append(rp.x)
		nearZ.append(rp.z)
		nearHw.append(hwVal)
		nearReqSq.append(reqVal * reqVal)
		tScan += 0.22
	var tIdx0: int = turns.bsearch(maxf(0.0, milestoneT - 6.5))
	while tIdx0 < turns.size() and turns[tIdx0] <= tEnd:
		var turnT: float = turns[tIdx0]
		var rpt: Vector3 = routePosition(turnT)
		var hwT: float = corridorHalfWidthAt(turnT)
		var reqT: float = hwT + minEdgeClearance
		nearX.append(rpt.x)
		nearZ.append(rpt.z)
		nearHw.append(hwT)
		nearReqSq.append(reqT * reqT)
		tIdx0 += 1
	var nearCount: int = nearX.size()

	# Precompute the 9 local planar offsets (center first for earliest rejection)
	var sampleOffsets: Array[Vector3] = [
		localZPlanar * 0.15,
		localX * (-halfWidth) + localYPlanar * (-halfHeight) + localZPlanar * 0.15,
		localX * halfWidth + localYPlanar * (-halfHeight) + localZPlanar * 0.15,
		localX * (-halfWidth) + localYPlanar * halfHeight + localZPlanar * 0.15,
		localX * halfWidth + localYPlanar * halfHeight + localZPlanar * 0.15,
		localX * (-halfWidth) + localZPlanar * 0.15,
		localX * halfWidth + localZPlanar * 0.15,
		localYPlanar * (-halfHeight) + localZPlanar * 0.15,
		localYPlanar * halfHeight + localZPlanar * 0.15,
	]

	# Collect nearby story group positions to avoid overlapping adjacent story setpieces
	var storyBlockers: Array[Vector2] = []
	var avoidStorySq: float = avoidStoryRadius * avoidStoryRadius
	if avoidStoryRadius > 0.0 and mvStory != null and mvStory.get("groups") != null:
		for grp: Node3D in mvStory.get("groups"):
			if not is_instance_valid(grp):
				continue
			var cueVar: Variant = grp.get_meta("cue", {})
			if cueVar is Dictionary:
				var cueD: Dictionary = cueVar as Dictionary
				var cStart: float = float(cueD.get("start", -999.0))
				var cEnd: float = float(cueD.get("end", -999.0))
				if cEnd < milestoneT - 8.0 or cStart > milestoneT + 8.0:
					continue
			storyBlockers.append(Vector2(grp.global_position.x, grp.global_position.z))

	var bestPos: Vector3 = floorPt + pref * (baseOffset + 1.5)
	var bestScore: float = -1.0e9
	var spineShifts: Array[float] = [0.0, -1.2, 1.2, -2.4, 2.4]
	var extras: Array[float] = [0.0, 0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.6, 4.2, 5.0, 5.8, 6.8, 8.0, 9.2, 10.6, 12.0, 14.0, 16.5, 19.0, 22.0]

	for dIdx: int in range(dirs.size()):
		var dir: Vector3 = dirs[dIdx]
		var dirBaseScore: float = 120.0 - float(dIdx) * 45.0
		for extra: float in extras:
			var extraScore: float = dirBaseScore - extra * 7.5
			if extraScore + 10.5 <= bestScore:
				break
			for spineShift: float in spineShifts:
				var baseScore: float = extraScore - absf(spineShift) * 4.0
				if baseScore + 10.5 <= bestScore:
					continue
				var cand: Vector3 = floorPt + dir * (baseOffset + extra) + spineN * spineShift
				var blockedByStory: bool = false
				for sb: Vector2 in storyBlockers:
					var sdx: float = cand.x - sb.x
					var sdz: float = cand.z - sb.y
					if sdx * sdx + sdz * sdz < avoidStorySq:
						blockedByStory = true
						break
				if blockedByStory:
					continue
				# Stage 1: fast O(1) floorSurfaceAt + local +-6.5s squared-distance filter (zero global scan)
				var ok: bool = true
				var localWorstMargin: float = 999.0
				for off: Vector3 in sampleOffsets:
					var samplePt: Vector3 = cand + off
					if not floorSurfaceAt(samplePt).is_empty():
						ok = false
						break
					var px: float = samplePt.x
					var pz: float = samplePt.z
					for ri: int in range(nearCount):
						var dx: float = px - nearX[ri]
						var dz: float = pz - nearZ[ri]
						var d2: float = dx * dx + dz * dz
						if d2 < nearReqSq[ri]:
							ok = false
							break
						if d2 < 25.0:
							var dLocal: float = sqrt(d2) - nearHw[ri]
							if dLocal < localWorstMargin:
								localWorstMargin = dLocal
					if not ok:
						break
				if not ok:
					continue
				if baseScore + minf(localWorstMargin, 3.5) * 3.0 <= bestScore:
					continue
				# Stage 2: exact global nearestRoutePoint verification ONLY for top-scoring surviving candidates
				var worstMargin: float = localWorstMargin
				for off2: Vector3 in sampleOffsets:
					var samplePt2: Vector3 = cand + off2
					var near: Dictionary = nearestRoutePoint(samplePt2)
					var margin: float = float(near["distance"]) - corridorHalfWidthAt(float(near["time"]))
					if margin < minEdgeClearance:
						ok = false
						break
					if margin < worstMargin:
						worstMargin = margin
				if not ok:
					continue
				var score: float = baseScore + minf(worstMargin, 3.5) * 3.0
				if score > bestScore:
					bestScore = score
					bestPos = cand
		if bestScore > 65.0:
			break
	return bestPos

func chooseSafeSideMilestoneXZ(floorPt: Vector3, preferredDir: Vector3, baseOffset: float, minClearance: float) -> Vector3:
	var dirs: Array[Vector3] = [preferredDir.normalized(), -preferredDir.normalized()]
	var bestPos: Vector3 = floorPt + preferredDir.normalized() * baseOffset
	var bestScore: float = -1.0e9
	for dIdx: int in range(dirs.size()):
		var dir: Vector3 = dirs[dIdx]
		for extra: float in [0.0, 0.8, 1.6, 2.4, 3.2]:
			var cand: Vector3 = floorPt + dir * (baseOffset + extra)
			if not floorSurfaceAt(cand).is_empty():
				continue
			var near: Dictionary = nearestRoutePoint(cand)
			var nearDist: float = float(near["distance"])
			var nearHw: float = corridorHalfWidthAt(float(near["time"]))
			if nearDist < nearHw + minClearance:
				continue
			var score: float = 100.0 - float(dIdx) * 30.0 - extra * 6.0 + minf(nearDist, 7.0) * 2.0
			if score > bestScore:
				bestScore = score
				bestPos = cand
		if bestScore > 70.0:
			break
	return bestPos

func mergeStaticMilestoneTab(tabNode: Node3D) -> void:
	var groups: Dictionary = {}
	var orderedMats: Array[Material] = []
	for child: Node in tabNode.get_children():
		if not (child is MeshInstance3D):
			continue
		var mi: MeshInstance3D = child as MeshInstance3D
		if mi.mesh == null or mi.material_override == null or mi.get_child_count() > 0:
			continue
		var mat: Material = mi.material_override
		if not groups.has(mat):
			groups[mat] = []
			orderedMats.append(mat)
		(groups[mat] as Array).append(mi)
	var batchIdx: int = 0
	for mat: Material in orderedMats:
		var list: Array = groups[mat] as Array
		if list.size() <= 1:
			continue
		var verts: PackedVector3Array = PackedVector3Array()
		var norms: PackedVector3Array = PackedVector3Array()
		var visRange: float = 0.0
		var visMargin: float = 0.0
		for rawMi: Variant in list:
			var mi: MeshInstance3D = rawMi as MeshInstance3D
			visRange = maxf(visRange, mi.visibility_range_end)
			visMargin = maxf(visMargin, mi.visibility_range_end_margin)
			var xf: Transform3D = mi.transform
			var nBasis: Basis = xf.basis.inverse().transposed()
			var mArrays: Array = mi.mesh.surface_get_arrays(0)
			if mArrays.is_empty():
				continue
			var srcV: PackedVector3Array = mArrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
			var srcN: PackedVector3Array = mArrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
			var srcI: Variant = mArrays[Mesh.ARRAY_INDEX]
			if srcI is PackedInt32Array and not (srcI as PackedInt32Array).is_empty():
				var idxArr: PackedInt32Array = srcI as PackedInt32Array
				var baseI: int = verts.size()
				verts.resize(baseI + idxArr.size())
				norms.resize(baseI + idxArr.size())
				for k: int in range(idxArr.size()):
					var vi: int = idxArr[k]
					verts[baseI + k] = xf * srcV[vi]
					norms[baseI + k] = (nBasis * srcN[vi]).normalized() if vi < srcN.size() else Vector3.UP
			else:
				var baseI: int = verts.size()
				verts.resize(baseI + srcV.size())
				norms.resize(baseI + srcV.size())
				for k: int in range(srcV.size()):
					verts[baseI + k] = xf * srcV[k]
					norms[baseI + k] = (nBasis * srcN[k]).normalized() if k < srcN.size() else Vector3.UP
		if verts.is_empty():
			continue
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		var mergedMesh: ArrayMesh = ArrayMesh.new()
		mergedMesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mergedView: MeshInstance3D = MeshInstance3D.new()
		mergedView.name = "MergedTab_%d" % batchIdx
		batchIdx += 1
		mergedView.mesh = mergedMesh
		mergedView.material_override = mat
		mergedView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mergedView.visibility_range_end = visRange
		mergedView.visibility_range_end_margin = visMargin
		tabNode.add_child(mergedView)
		for rawMi2: Variant in list:
			var oldMi: MeshInstance3D = rawMi2 as MeshInstance3D
			tabNode.remove_child(oldMi)
			oldMi.queue_free()

func buildMilestones() -> void:
	# Item 8: 9 bespoke 3D / obstacle hybrid milestone carriers (10%..90%), 2.4-3.4m tall, 0.16-0.28m thick, ZERO collision
	percentageLabels.clear()
	milestoneTabs.clear()
	milestoneFades.clear()
	var fontRes: Font = preload("res://#Template/[Resources]/CaviarDreams.TTF")
	var spineNorm: Vector3 = SPINE_DIR.normalized()
	var screenRight: Vector3 = spineNorm.cross(Vector3.UP).normalized()
	var screenLeft: Vector3 = -screenRight

	for percent: int in range(10, 100, 10):
		var time: float = milestoneTime(minf(duration * float(percent) / 100.0, duration - 0.3))
		if percent == 30:
			time = milestoneTime(63.20)
		elif percent == 40:
			time = 84.80
		elif percent == 50:
			time = milestoneTime(106.10)
		elif percent == 70 and time < 148.20:
			time = 149.13
		elif percent == 80:
			time = 166.85
		elif percent == 90:
			time = 185.75
		var point: Vector3 = routePosition(time)
		var surface: Dictionary = floorSurfaceAt(point)
		if surface.is_empty():
			push_error("Percentage %d has no authored floor at %.3f seconds." % [percent, time])
			continue
		var floorPt: Vector3 = surface["position"]
		var deckY: float = plateauHeightAt(time) - 0.5
		floorPt.y = deckY
		var localHw: float = corridorHalfWidthAt(time)
		var segIdx: int = mini(turns.bsearch(time), segmentVelocities.size() - 1)
		var segHeading: Vector3 = segmentVelocities[segIdx]
		segHeading.y = 0.0
		segHeading = segHeading.normalized() if segHeading.length_squared() > 0.0001 else Vector3.RIGHT

		var tabNode: Node3D = Node3D.new()
		tabNode.name = "MilestoneTab_%d" % percent
		road.add_child(tabNode)
		milestoneTabs.append(tabNode)

		var targetHeight: float = 2.6
		var targetDepth: float = 0.20
		var textMat: StandardMaterial3D = makeMaterial(Color("f2f6fa"), 0.85)
		var labelBasis: Basis = orientMilestoneFacing(-spineNorm, 80.0)
		var labelWorldCenter: Vector3 = floorPt + Vector3.UP * 3.0
		var doubleSidedGantry: bool = false

		match percent:
			10:
				# Floating retro code popup window facing C1 front-reverse camera (yaw ~225 deg)
				targetHeight = 2.6
				targetDepth = 0.18
				textMat = makeMaterial(Color("e8fbff"), 0.95)
				textMat.emission = Color("52e5f5")
				var winBasis: Basis = orientMilestoneFacing(spineNorm, 72.0)
				var anchorXZ: Vector3 = chooseSafeSideMilestoneBoxXZ(floorPt, screenLeft, localHw + 3.8, winBasis, 2.75, 1.85, 0.55, time)
				var raisedDeckY10: float = plateauHeightAt(time) - 0.5
				var winCenter: Vector3 = Vector3(anchorXZ.x, raisedDeckY10 + 2.2 + 1.85, anchorXZ.z)
				tabNode.transform = Transform3D(winBasis, winCenter)
				var frameMat: StandardMaterial3D = makeMaterial(Color("162634"), 0.0)
				frameMat.metallic = 0.55
				frameMat.roughness = 0.34
				var backPlateMat: StandardMaterial3D = makeMaterial(Color("0a121b"), 0.0)
				backPlateMat.metallic = 0.25
				backPlateMat.roughness = 0.55
				var cyanTrimMat: StandardMaterial3D = makeMaterial(Color("3de0ea"), 1.05)
				var goldDotMat: StandardMaterial3D = makeMaterial(Color("f5cb5c"), 1.10)
				var wFrame: float = 5.4
				var hFrame: float = 3.7
				milestoneBox(tabNode, Vector3(0.0, -0.06, -0.10), Vector3(wFrame - 0.16, hFrame - 0.18, 0.10), backPlateMat)
				milestoneBox(tabNode, Vector3(0.0, hFrame * 0.5, 0.0), Vector3(wFrame, 0.42, 0.22), frameMat)
				milestoneBox(tabNode, Vector3(0.0, -hFrame * 0.5, 0.0), Vector3(wFrame, 0.20, 0.20), cyanTrimMat)
				milestoneBox(tabNode, Vector3(-wFrame * 0.5, 0.0, 0.0), Vector3(0.20, hFrame, 0.20), cyanTrimMat)
				milestoneBox(tabNode, Vector3(wFrame * 0.5, 0.0, 0.0), Vector3(0.20, hFrame, 0.20), cyanTrimMat)
				milestoneBox(tabNode, Vector3(0.0, hFrame * 0.5 + 0.24, 0.0), Vector3(wFrame + 0.14, 0.10, 0.24), cyanTrimMat)
				for dotI: int in range(3):
					milestoneBox(tabNode, Vector3(-wFrame * 0.5 + 0.48 + float(dotI) * 0.34, hFrame * 0.5, 0.14), Vector3(0.16, 0.16, 0.08), goldDotMat if dotI == 1 else cyanTrimMat)
				labelBasis = winBasis
				labelWorldCenter = winCenter + winBasis.z * 0.06 - winBasis.y * 0.12
				crownExclusions.append({"center": Vector2(anchorXZ.x, anchorXZ.z), "radius": 2.4})
			20:
				# Flat ground-inlaid blueprint drafting terrace beside right road edge (0 deg horizontal, ZERO billboard)
				targetHeight = 1.98
				targetDepth = 0.16
				textMat = makeMaterial(Color("0f243d"), 0.0)
				textMat.roughness = 0.38
				textMat.metallic = 0.18
				textMat.emission_enabled = true
				textMat.emission = Color("1f5d8f")
				textMat.emission_energy_multiplier = 0.24
				var flatBasis20: Basis = orientMilestoneFlatGround(screenRight)
				var wSlab20: float = 4.70
				var hSlab20: float = 2.85
				var anchorXZ: Vector3 = chooseSafeSideMilestoneBoxXZ(floorPt, screenRight, localHw + 3.8, flatBasis20, wSlab20 * 0.5, hSlab20 * 0.5, 0.85, time)
				if is_instance_valid(mvGameplay):
					var maxRail20: float = -INF
					for dt20: float in [-0.22, -0.11, 0.0, 0.11, 0.22]:
						var s20: float = time + dt20
						var r20: float = float(mvGameplay.call("valueAt", mvGameplay.get("centers"), s20)) + float(mvGameplay.call("valueAt", mvGameplay.get("spans"), s20))
						maxRail20 = maxf(maxRail20, r20)
					var roadOrigin20: Vector3 = mvGameplay.get("origin")
					var roadSpd20: float = float(mvGameplay.get("speed"))
					anchorXZ = roadOrigin20 + spineNorm * (roadSpd20 * time) + screenRight * (maxRail20 + 0.18 + 0.72 + wSlab20 * 0.5)
				var slabTopY20: float = deckY + 0.04
				var slabCenter20: Vector3 = Vector3(anchorXZ.x, slabTopY20, anchorXZ.z)
				tabNode.transform = Transform3D(flatBasis20, slabCenter20)
				var paperBlueMat20: StandardMaterial3D = makeMaterial(Color("e8f4fc"), 0.10)
				paperBlueMat20.roughness = 0.52
				var skirtMat20: StandardMaterial3D = makeMaterial(Color("11233a"), 0.0)
				skirtMat20.metallic = 0.42
				skirtMat20.roughness = 0.44
				var gridCyanMat20: StandardMaterial3D = makeMaterial(Color("3ac6e8"), 0.72)
				# Sleek flush drafting terrace slab + dark navy structural bevel underneath (local -Z is world DOWN)
				milestoneBox(tabNode, Vector3(0.0, 0.0, -0.16), Vector3(wSlab20, hSlab20, 0.32), paperBlueMat20)
				milestoneBox(tabNode, Vector3(0.0, 0.0, -0.62), Vector3(wSlab20 - 0.24, hSlab20 - 0.24, 0.60), skirtMat20)
				# Crisp cyan blueprint drafting border rails + subtle corner crosshairs flush on top
				milestoneBox(tabNode, Vector3(0.0, hSlab20 * 0.5 - 0.12, 0.008), Vector3(wSlab20 - 0.22, 0.07, 0.016), gridCyanMat20)
				milestoneBox(tabNode, Vector3(0.0, -hSlab20 * 0.5 + 0.12, 0.008), Vector3(wSlab20 - 0.22, 0.07, 0.016), gridCyanMat20)
				milestoneBox(tabNode, Vector3(-wSlab20 * 0.5 + 0.12, 0.0, 0.008), Vector3(0.07, hSlab20 - 0.22, 0.016), gridCyanMat20)
				milestoneBox(tabNode, Vector3(wSlab20 * 0.5 - 0.12, 0.0, 0.008), Vector3(0.07, hSlab20 - 0.22, 0.016), gridCyanMat20)
				for cxSign20: float in [-1.0, 1.0]:
					for cySign20: float in [-1.0, 1.0]:
						var cx20: float = cxSign20 * (wSlab20 * 0.5 - 0.34)
						var cy20: float = cySign20 * (hSlab20 * 0.5 - 0.34)
						milestoneBox(tabNode, Vector3(cx20, cy20, 0.012), Vector3(0.28, 0.04, 0.016), gridCyanMat20)
						milestoneBox(tabNode, Vector3(cx20, cy20, 0.012), Vector3(0.04, 0.28, 0.016), gridCyanMat20)
				labelBasis = flatBasis20
				labelWorldCenter = Vector3(anchorXZ.x, slabTopY20 + 0.04 - targetDepth * 0.5, anchorXZ.z)
				crownExclusions.append({"center": Vector2(anchorXZ.x, anchorXZ.z), "radius": 2.6})
			30:
				# Frameless sculptural 3D golden numerals standing directly on a stepped ivory grand-piano key pedestal (no gantry, no frame)
				targetHeight = 2.55
				targetDepth = 0.28
				textMat = makeMaterial(Color("ffda73"), 0.96)
				textMat.emission = Color("f7b838")
				textMat.metallic = 0.42
				textMat.roughness = 0.24
				var faceDir30: Vector3 = (-spineNorm).rotated(Vector3.UP, deg_to_rad(14.0))
				var pedBasis30: Basis = orientMilestoneFacing(faceDir30, 90.0)
				var numBasis30: Basis = orientMilestoneFacing(faceDir30, 82.0)
				var anchorBase30: Vector3 = floorPt + spineNorm * 0.45
				var anchorXZ: Vector3 = chooseSafeSideMilestoneBoxXZ(anchorBase30, screenLeft, localHw + 3.65, numBasis30, 3.05, 1.45, 0.85, time)
				var pedTopY30: float = deckY + 0.06
				tabNode.transform = Transform3D(pedBasis30, Vector3(anchorXZ.x, pedTopY30, anchorXZ.z))
				var ivoryKeyMat30: StandardMaterial3D = makeMaterial(Color("f5f0e2"), 0.14)
				ivoryKeyMat30.roughness = 0.46
				var plumBaseMat30: StandardMaterial3D = makeMaterial(Color("261d34"), 0.0)
				plumBaseMat30.metallic = 0.48
				plumBaseMat30.roughness = 0.38
				var goldFretMat30: StandardMaterial3D = makeMaterial(Color("f5be48"), 0.92)
				# Low stepped piano-key terrace pedestal (no backdrop, no poles — pure 3D numerals stand in open air)
				milestoneBox(tabNode, Vector3(0.0, -0.14, 0.0), Vector3(5.45, 0.28, 2.15), ivoryKeyMat30)
				milestoneBox(tabNode, Vector3(0.0, -0.58, -0.06), Vector3(5.15, 0.62, 1.95), plumBaseMat30)
				milestoneBox(tabNode, Vector3(0.0, -3.20, -0.12), Vector3(4.55, 4.70, 1.55), plumBaseMat30)
				milestoneBox(tabNode, Vector3(0.0, 0.02, 1.04), Vector3(5.52, 0.08, 0.10), goldFretMat30)
				milestoneBox(tabNode, Vector3(0.0, -0.29, 1.02), Vector3(5.30, 0.06, 0.08), goldFretMat30)
				# Two subtle ebony black-key accent blocks behind the standing numerals
				for bkSign30: float in [-1.0, 1.0]:
					milestoneBox(tabNode, Vector3(bkSign30 * 1.45, 0.14, -0.78), Vector3(0.62, 0.28, 0.54), plumBaseMat30)
				labelBasis = numBasis30
				labelWorldCenter = Vector3(anchorXZ.x, pedTopY30 + targetHeight * 0.5 + 0.04, anchorXZ.z) + pedBasis30.z * 0.08
				crownExclusions.append({"center": Vector2(anchorXZ.x, anchorXZ.z), "radius": 2.4})
			40:
				# Flat warm-cream origami paper patch terrace flush beside garden floor past PurrLoop/clouds with crimson stitch ticks (0 deg horizontal, 9:16 safe)
				targetHeight = 2.50
				targetDepth = 0.16
				textMat = makeMaterial(Color("231b2e"), 0.0)
				textMat.roughness = 0.48
				textMat.metallic = 0.08
				var flatBasis40: Basis = orientMilestoneFlatGround(screenRight)
				var anchorXZ: Vector3 = chooseSafeSideMilestoneBoxXZ(floorPt, screenLeft, localHw + 3.0, flatBasis40, 2.95, 1.75, 0.45, time, 4.5)
				var slabTopY40: float = deckY - 0.02
				tabNode.transform = Transform3D(flatBasis40, Vector3(anchorXZ.x, slabTopY40, anchorXZ.z))
				var paperPatchMat40: StandardMaterial3D = makeMaterial(Color("f5eedc"), 0.04)
				paperPatchMat40.roughness = 0.78
				var kraftEdgeMat40: StandardMaterial3D = makeMaterial(Color("d6c59e"), 0.0)
				kraftEdgeMat40.roughness = 0.72
				var stitchRedMat40: StandardMaterial3D = makeMaterial(Color("c93345"), 0.22)
				var goldPinMat40: StandardMaterial3D = makeMaterial(Color("d9a642"), 0.35)
				goldPinMat40.metallic = 0.45
				var wPatch40: float = 5.85
				var hPatch40: float = 3.45
				milestoneBox(tabNode, Vector3(0.0, 0.0, -0.14), Vector3(wPatch40, hPatch40, 0.28), paperPatchMat40)
				milestoneBox(tabNode, Vector3(0.0, 0.0, -0.44), Vector3(wPatch40 - 0.18, hPatch40 - 0.18, 0.34), kraftEdgeMat40)
				# Handcrafted crimson sewing-stitch dashes along top & bottom edges + corner gold buttons
				for stI: int in range(7):
					var stX: float = -2.25 + float(stI) * 0.75
					milestoneBox(tabNode, Vector3(stX, hPatch40 * 0.5 - 0.18, 0.012), Vector3(0.42, 0.07, 0.018), stitchRedMat40)
					milestoneBox(tabNode, Vector3(stX, -hPatch40 * 0.5 + 0.18, 0.012), Vector3(0.42, 0.07, 0.018), stitchRedMat40)
				for cx40: float in [-1.0, 1.0]:
					for cy40: float in [-1.0, 1.0]:
						milestoneBox(tabNode, Vector3(cx40 * (wPatch40 * 0.5 - 0.22), cy40 * (hPatch40 * 0.5 - 0.22), 0.016), Vector3(0.16, 0.16, 0.024), goldPinMat40)
				labelBasis = flatBasis40
				labelWorldCenter = Vector3(anchorXZ.x, slabTopY40 + 0.04 - targetDepth * 0.5, anchorXZ.z)
				crownExclusions.append({"center": Vector2(anchorXZ.x, anchorXZ.z), "radius": 2.6})
			50:
				# Grounded deep-indigo acoustic resonator tower monolith with facade-inlaid 50% relief (no stilts, no blackboard; 16:9 & 9:16 fully framed at 105.40s & mTime)
				targetHeight = 2.35
				targetDepth = 0.22
				textMat = makeMaterial(Color("f4fbff"), 0.94)
				textMat.emission = Color("8ce8fc")
				var faceDir50: Vector3 = (-spineNorm).rotated(Vector3.UP, deg_to_rad(26.0))
				var towerBasis50: Basis = orientMilestoneFacing(faceDir50, 90.0)
				var faceBasis50: Basis = orientMilestoneFacing(faceDir50, 86.0)
				var anchorBase50: Vector3 = floorPt + spineNorm * 6.0
				var anchorXZ: Vector3 = chooseSafeSideMilestoneBoxXZ(anchorBase50, screenLeft, localHw + 3.65, faceBasis50, 2.35, 1.35, 0.55, time, 0.0)
				var towerOrigin50: Vector3 = Vector3(anchorXZ.x, deckY, anchorXZ.z)
				tabNode.transform = Transform3D(towerBasis50, towerOrigin50)
				var towerBodyMat50: StandardMaterial3D = makeMaterial(Color("162238"), 0.0)
				towerBodyMat50.roughness = 0.44
				towerBodyMat50.metallic = 0.42
				var towerCapMat50: StandardMaterial3D = makeMaterial(Color("223454"), 0.0)
				towerCapMat50.roughness = 0.36
				towerCapMat50.metallic = 0.56
				var glowCyan50: StandardMaterial3D = makeMaterial(Color("4ee0f0"), 0.88)
				var glowGold50: StandardMaterial3D = makeMaterial(Color("f2c65e"), 0.88)
				# Solid grounded city-scale acoustic tower plunging deep into the void (seamlessly joins Ch.05 dark indigo towers)
				milestoneBox(tabNode, Vector3(0.0, -1.85, -1.25), Vector3(5.05, 12.20, 2.30), towerBodyMat50)
				milestoneBox(tabNode, Vector3(0.0, 4.44, -1.20), Vector3(5.26, 0.34, 2.46), towerCapMat50)
				milestoneBox(tabNode, Vector3(0.0, 4.66, -0.02), Vector3(5.12, 0.10, 0.14), glowCyan50)
				# Vertical recessed resonance flute ribs flanking the monolith face
				for sSign50: float in [-1.0, 1.0]:
					milestoneBox(tabNode, Vector3(sSign50 * 2.42, -0.90, -0.10), Vector3(0.22, 10.30, 0.26), towerCapMat50)
					milestoneBox(tabNode, Vector3(sSign50 * 2.24, 2.25, -0.04), Vector3(0.07, 3.80, 0.10), glowCyan50 if sSign50 < 0.0 else glowGold50)
				# Flush acoustic equalizer ticks inlaid directly into the tower facade below the numerals
				for barI: int in range(7):
					var bx50: float = -1.80 + float(barI) * 0.60
					var bh50: float = 0.26 + float((barI * 2 + 1) % 3) * 0.13
					milestoneBox(tabNode, Vector3(bx50, 0.72 + bh50 * 0.5, -0.04), Vector3(0.30, bh50, 0.10), glowCyan50 if barI % 2 == 0 else glowGold50)
				labelBasis = faceBasis50
				labelWorldCenter = towerOrigin50 + towerBasis50 * Vector3(0.0, 2.75, 0.04)
				crownExclusions.append({"center": Vector2(anchorXZ.x, anchorXZ.z), "radius": 3.0})
			60:
				# Cold-silver chiseled crystal obelisk monolith on right flank with crimson sculpted 60% relief (harmonizes with silver monolith forest, clean padding)
				targetHeight = 2.55
				targetDepth = 0.24
				textMat = makeMaterial(Color("d91e36"), 0.58)
				textMat.emission = Color("ff2b45")
				textMat.roughness = 0.32
				var faceDir60: Vector3 = (-spineNorm).rotated(Vector3.UP, deg_to_rad(-24.0))
				var obeliskBasis60: Basis = orientMilestoneFacing(faceDir60, 90.0)
				var faceBasis60: Basis = orientMilestoneFacing(faceDir60, 84.0)
				var anchorXZ: Vector3 = chooseSafeSideMilestoneBoxXZ(floorPt, screenRight, localHw + 4.35, faceBasis60, 3.10, 1.50, 0.75, time)
				var obeliskOrigin60: Vector3 = Vector3(anchorXZ.x, deckY, anchorXZ.z)
				tabNode.transform = Transform3D(obeliskBasis60, obeliskOrigin60)
				var silverMonolithMat60: StandardMaterial3D = makeMaterial(Color("c9d3df"), 0.06)
				silverMonolithMat60.metallic = 0.32
				silverMonolithMat60.roughness = 0.36
				var slateBevelMat60: StandardMaterial3D = makeMaterial(Color("7c8da3"), 0.0)
				slateBevelMat60.metallic = 0.45
				slateBevelMat60.roughness = 0.40
				var faultCrimsonMat60: StandardMaterial3D = makeMaterial(Color("d9223a"), 0.72)
				# Towering chiseled silver architectural obelisk rising out of the pale mist
				milestoneBox(tabNode, Vector3(0.0, -1.70, -1.05), Vector3(6.10, 14.20, 1.90), silverMonolithMat60)
				# Stepped angled crystalline spire crown mimicking the neighboring silver monolith blades
				milestoneBox(tabNode, Vector3(-0.55, 5.95, -1.05), Vector3(4.60, 1.25, 1.72), silverMonolithMat60)
				milestoneBox(tabNode, Vector3(-1.20, 7.05, -1.05), Vector3(2.90, 1.10, 1.52), slateBevelMat60)
				# Vertical crimson fault-line fracture strip along outer right edge + clean sill line below numerals
				milestoneBox(tabNode, Vector3(2.86, 1.10, -0.06), Vector3(0.14, 9.80, 0.14), faultCrimsonMat60)
				milestoneBox(tabNode, Vector3(0.0, 1.35, -0.06), Vector3(5.30, 0.14, 0.14), faultCrimsonMat60)
				labelBasis = faceBasis60
				labelWorldCenter = obeliskOrigin60 + obeliskBasis60 * Vector3(0.0, 3.15, 0.04)
				crownExclusions.append({"center": Vector2(anchorXZ.x, anchorXZ.z), "radius": 2.6})
			70:
				# Double-sided industrial card-feed gantry at 149.13s centered on punch-card centerline (columns +/-9.35m clear PunchPress +/-8.51m; C-yoke +/-11.75m clears Card 02 slide-in +11.08m)
				targetHeight = 2.5
				targetDepth = 0.24
				doubleSidedGantry = true
				textMat = makeMaterial(Color("e2d8cc"), 0.72)
				textMat.emission = Color("ff2e44")
				textMat.emission_energy_multiplier = 0.78
				var cardCenter70: Vector3 = mvGameplay.sampleAt(time) if is_instance_valid(mvGameplay) and mvGameplay.has_method("sampleAt") else floorPt
				var anchor70: Vector3 = Vector3(cardCenter70.x, deckY, cardCenter70.z)
				var signHalfW70: float = 6.95
				var gantrySpan70: float = 9.35
				var outerCheek70: float = 11.75
				var textBottomY70: float = deckY + 7.35
				var beamCenterY70: float = textBottomY70 + targetHeight * 0.5 + 0.15
				var gantryBasis70: Basis = orientMilestoneFacing(-spineNorm, 90.0)
				tabNode.transform = Transform3D(gantryBasis70, anchor70)
				var armorMat: StandardMaterial3D = makeMaterial(Color("181d26"), 0.0)
				armorMat.metallic = 0.78
				armorMat.roughness = 0.34
				var crimsonSlotMat: StandardMaterial3D = makeMaterial(Color("ff2e44"), 1.20)
				var girderMidX70: float = (signHalfW70 + gantrySpan70) * 0.5
				var girderLen70: float = gantrySpan70 - signHalfW70 + 0.08
				var yokeMidX70: float = (gantrySpan70 + outerCheek70) * 0.5
				var yokeLen70: float = outerCheek70 - gantrySpan70 + 0.75
				for sSign: float in [-1.0, 1.0]:
					# Main vertical column strictly outside PunchPress (+/-8.51m) and above Card 02 feed slot (y >= +0.55m)
					milestoneBox(tabNode, Vector3(sSign * gantrySpan70, 5.675, 0.0), Vector3(0.75, 10.25, 0.75), armorMat)
					milestoneBox(tabNode, Vector3(sSign * (gantrySpan70 - 0.42), 5.575, 0.0), Vector3(0.12, 9.25, 0.22), crimsonSlotMat)
					# Overhead truss girder bay linking centered 70% signboard to outer column
					milestoneBox(tabNode, Vector3(sSign * girderMidX70, 9.95, 0.0), Vector3(girderLen70, 0.58, 0.52), armorMat)
					milestoneBox(tabNode, Vector3(sSign * girderMidX70, 7.55, 0.0), Vector3(girderLen70, 0.46, 0.52), armorMat)
					milestoneBox(tabNode, Vector3(sSign * girderMidX70, 8.75, 0.0), Vector3(0.32, 2.00, 0.34), armorMat)
					# Symmetric C-frame card-feed pass-through yoke clearing Card 02 slide-in (x <= +11.08m, y in [-0.22, 0.00])
					milestoneBox(tabNode, Vector3(sSign * yokeMidX70, 0.80, 0.0), Vector3(yokeLen70, 0.50, 0.72), armorMat)
					milestoneBox(tabNode, Vector3(sSign * (yokeMidX70 - 0.20), 0.51, 0.0), Vector3(yokeLen70 - 0.75, 0.08, 0.76), crimsonSlotMat)
					milestoneBox(tabNode, Vector3(sSign * outerCheek70, -0.465, 0.0), Vector3(0.75, 3.03, 0.75), armorMat)
					milestoneBox(tabNode, Vector3(sSign * (yokeMidX70 - 0.20), -1.42, 0.0), Vector3(yokeLen70 - 0.75, 0.08, 0.76), crimsonSlotMat)
				# Continuous under-deck bridge tie-beam cleanly beneath PunchPress/Feed (y <= -1.46m < -1.27m)
				milestoneBox(tabNode, Vector3(0.0, -1.72, 0.0), Vector3(outerCheek70 * 2.0 + 0.75, 0.52, 0.72), armorMat)
				# Centered 70% signboard with continuous column-to-column crimson rails
				milestoneBox(tabNode, Vector3(0.0, beamCenterY70 - deckY, 0.0), Vector3(signHalfW70 * 2.0, 3.05, 0.56), armorMat)
				milestoneBox(tabNode, Vector3(0.0, textBottomY70 - deckY - 0.08, 0.0), Vector3(gantrySpan70 * 2.0 + 0.50, 0.16, 0.68), crimsonSlotMat)
				milestoneBox(tabNode, Vector3(0.0, beamCenterY70 - deckY + 1.56, 0.0), Vector3(gantrySpan70 * 2.0 + 0.50, 0.16, 0.68), crimsonSlotMat)
				labelBasis = gantryBasis70
				labelWorldCenter = Vector3(anchor70.x, beamCenterY70, anchor70.z) + gantryBasis70.z * 0.36
			80:
				# Flat turquoise glass circular memory disc matching GlassShelf exhibition podiums (0 deg horizontal inlay in open gallery bay between GlassShelf2 & GlassShelf4)
				targetHeight = 2.12
				targetDepth = 0.16
				textMat = makeMaterial(Color("10243d"), 0.0)
				textMat.roughness = 0.32
				textMat.metallic = 0.22
				textMat.emission_enabled = true
				textMat.emission = Color("18486e")
				textMat.emission_energy_multiplier = 0.18
				var flatBasis80: Basis = orientMilestoneFlatGround(screenRight)
				var anchorXZ: Vector3 = chooseSafeSideMilestoneBoxXZ(floorPt, screenRight, localHw + 3.85, flatBasis80, 2.55, 2.55, 0.55, time)
				var discTopY80: float = deckY - 0.04
				tabNode.transform = Transform3D(Basis.IDENTITY, Vector3(anchorXZ.x, discTopY80, anchorXZ.z))
				var inkRimMat80: StandardMaterial3D = makeMaterial(Color("142436"), 0.0)
				inkRimMat80.metallic = 0.45
				inkRimMat80.roughness = 0.38
				var glassTopMat80: StandardMaterial3D = makeMaterial(Color("7fdbe6"), 0.22)
				glassTopMat80.roughness = 0.24
				var innerIceMat80: StandardMaterial3D = makeMaterial(Color("b8f0f6"), 0.16)
				innerIceMat80.roughness = 0.28
				# Concentric turquoise-glass & dark-ink circular disc matching neighboring GlassShelf podiums
				milestoneCylinder(tabNode, Vector3(0.0, -0.28, 0.0), 2.52, 0.44, inkRimMat80, 36)
				milestoneCylinder(tabNode, Vector3(0.0, -0.04, 0.0), 2.38, 0.12, glassTopMat80, 36)
				milestoneCylinder(tabNode, Vector3(0.0, -0.01, 0.0), 2.14, 0.04, innerIceMat80, 36)
				labelBasis = flatBasis80
				labelWorldCenter = Vector3(anchorXZ.x, discTopY80 + 0.055 - targetDepth * 0.5, anchorXZ.z)
				crownExclusions.append({"center": Vector2(anchorXZ.x, anchorXZ.z), "radius": 2.6})
			90:
				# Crisp dark-ink stamp plaque resting proud ON TOP of warm cream Draft Paper Sheet 5 (ZERO burial or arch occlusion, >12:1 contrast!)
				targetHeight = 1.98
				targetDepth = 0.16
				textMat = makeMaterial(Color("fff6ee"), 0.72)
				textMat.emission = Color("ffd8e2")
				textMat.metallic = 0.18
				textMat.roughness = 0.24
				var terraceBasis90: Basis = orientMilestoneFacing(-spineNorm, 4.0)
				# Seated directly in Sheet 5's dedicated open right gallery bay (s=+4.95, a=6.02, 100% framed in 16:9 & 9:16!)
				var refPt90: Vector3 = routePosition(185.142)
				var alongOff90: float = (floorPt - refPt90).dot(spineNorm)
				var anchorXZ: Vector3 = Vector3(refPt90.x, floorPt.y, refPt90.z) + spineNorm * alongOff90 + screenRight * 4.95
				var slabTopY90: float = deckY + 0.16
				tabNode.transform = Transform3D(terraceBasis90, Vector3(anchorXZ.x, slabTopY90, anchorXZ.z))
				var inkSlateMat90: StandardMaterial3D = makeMaterial(Color("1a2038"), 0.08)
				inkSlateMat90.metallic = 0.22
				inkSlateMat90.roughness = 0.42
				var borderInkMat90: StandardMaterial3D = makeMaterial(Color("2b3252"), 0.10)
				borderInkMat90.roughness = 0.48
				var crimsonTrimMat90: StandardMaterial3D = makeMaterial(Color("c42c50"), 0.34)
				crimsonTrimMat90.metallic = 0.24
				crimsonTrimMat90.roughness = 0.32
				var wSlab90: float = 3.80
				var hSlab90: float = 2.55
				# Ground-hugging fountain-pen ink stamp plinth seated flush onto cream Sheet 5 (no protruding underside keel)
				milestoneBox(tabNode, Vector3(0.0, 0.0, -0.13), Vector3(wSlab90 + 0.26, hSlab90 + 0.26, 0.22), borderInkMat90)
				milestoneBox(tabNode, Vector3(0.0, 0.0, -0.05), Vector3(wSlab90 - 0.06, hSlab90 - 0.06, 0.12), inkSlateMat90)
				milestoneBox(tabNode, Vector3(0.0, hSlab90 * 0.5 - 0.05, 0.012), Vector3(wSlab90, 0.075, 0.024), crimsonTrimMat90)
				milestoneBox(tabNode, Vector3(0.0, -hSlab90 * 0.5 + 0.05, 0.012), Vector3(wSlab90, 0.075, 0.024), crimsonTrimMat90)
				milestoneBox(tabNode, Vector3(-wSlab90 * 0.5 + 0.05, 0.0, 0.012), Vector3(0.075, hSlab90, 0.024), crimsonTrimMat90)
				milestoneBox(tabNode, Vector3(wSlab90 * 0.5 - 0.05, 0.0, 0.012), Vector3(0.075, hSlab90, 0.024), crimsonTrimMat90)
				labelBasis = terraceBasis90
				labelWorldCenter = Vector3(anchorXZ.x, slabTopY90, anchorXZ.z) + terraceBasis90.z * (0.055 - targetDepth * 0.5)
				crownExclusions.append({"center": Vector2(anchorXZ.x, anchorXZ.z), "radius": 2.4})

		mergeStaticMilestoneTab(tabNode)
		var textSpec: Dictionary = makeMilestoneTextSpec(fontRes, "%d%%" % percent, targetHeight, targetDepth)
		var textMesh: Mesh = textSpec["mesh"] as Mesh
		var textCenter: Vector3 = textSpec["center"]

		var label: MeshInstance3D = MeshInstance3D.new()
		label.name = "PercentageLabel_%d" % percent
		label.mesh = textMesh
		label.material_override = textMat
		label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		label.basis = labelBasis
		label.position = labelWorldCenter + labelBasis * Vector3(-textCenter.x, -textCenter.y, -textCenter.z)
		label.visibility_range_end = 155.0
		label.visibility_range_end_margin = 16.0
		road.add_child(label)
		label.set_meta("is_milestone_text", true)
		label.set_meta("percentage", percent)
		label.set_meta("song_time", time)
		label.set_meta("target_height", targetHeight)
		percentageLabels.append(label)

		var fadeParts: Array[MeshInstance3D] = []
		if percent == 70:
			fadeParts.append(label)
			for part: MeshInstance3D in tabNode.get_children():
				fadeParts.append(part)
			milestoneFades.append({"parts": fadeParts, "start": time, "alpha": 1.0})
		if doubleSidedGantry:
			var backBasis: Basis = orientMilestoneFacing(spineNorm, 90.0)
			var backLabel: MeshInstance3D = MeshInstance3D.new()
			backLabel.name = "PercentageLabel_%d_Back" % percent
			backLabel.mesh = textMesh
			backLabel.material_override = textMat
			backLabel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			backLabel.basis = backBasis
			var backCenter: Vector3 = labelWorldCenter - labelBasis.z * 0.72
			backLabel.position = backCenter + backBasis * Vector3(-textCenter.x, -textCenter.y, -textCenter.z)
			backLabel.visibility_range_end = 155.0
			backLabel.visibility_range_end_margin = 16.0
			road.add_child(backLabel)
			backLabel.set_meta("is_milestone_text", true)
			fadeParts.append(backLabel)

func updateMilestoneFades(time: float) -> void:
	for sign: Dictionary in milestoneFades:
		var alpha: float = 1.0 - smoothstep(0.08, 0.54, time - float(sign["start"]))
		if alpha == sign["alpha"]:
			continue
		sign["alpha"] = alpha
		for part: MeshInstance3D in sign["parts"]:
			part.visible = alpha > 0.0
			if alpha > 0.0 and alpha < 1.0 and (part.mesh is TextMesh or bool(part.get_meta("is_milestone_text", false))):
				part.visible = part.global_basis.z.dot(camera.global_position - part.global_position) > 0.0
			var mat: StandardMaterial3D = part.material_override
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alpha < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
			mat.albedo_color.a = alpha

func sweptDistance(point: Vector3, from: Vector3, to: Vector3) -> float:
	var delta: Vector3 = to - from
	var weight: float = clampf((point - from).dot(delta) / maxf(delta.length_squared(), 0.00001), 0.0, 1.0)
	return point.distance_to(from + delta * weight)

func sweptPadTriggered(pad: BaseTrigger, from: Vector3, to: Vector3) -> bool:
	var evKind: String = str(pad.get_meta("event_kind", ""))
	var isPillarHop: bool = evKind == "pillar_hop"
	var isAloneHop: bool = evKind == "alone_hop"
	if evKind == "island_hop" or isPillarHop or isAloneHop or evKind == "drop":
		var reqDir: int = int(pad.get_meta("seg_dir", -1))
		if reqDir >= 0 and player._currentDirection != reqDir:
			return false
		var evStartT: float = float(pad.get_meta("ev_start", 0.0))
		var evEndT: float = float(pad.get_meta("ev_end", 999.0))
		var leadMargin: float = 0.12 if isAloneHop else (0.10 if (evKind == "island_hop" or isPillarHop) else 0.35)
		var tailMargin: float = 0.08 if (isPillarHop or isAloneHop) else (0.06 if evKind == "island_hop" else 0.15)
		if songTime < evStartT - leadMargin or songTime > evEndT + tailMargin:
			return false
		if evKind == "drop":
			var onDropDeck: bool = not floorSurfaceAt(from).is_empty() or not floorSurfaceAt(to).is_empty() or (songTime - lastGroundedSongTime) <= 0.10
			if not onDropDeck:
				return false
	var inv: Transform3D = pad.global_transform.affine_inverse()
	var localFrom: Vector3 = inv * from
	var localTo: Vector3 = inv * to
	var halfW: float = float(pad.get_meta("half_width", 2.4))
	var latLimit: float = (halfW + 0.35) if (evKind == "island_hop" or isPillarHop or isAloneHop) else halfW
	var zMin: float = -0.04 if isAloneHop else (-0.05 if isPillarHop else (-0.26 if evKind == "island_hop" else -0.28))
	var zMax: float = 0.72 if (isPillarHop or isAloneHop) else (0.85 if evKind == "island_hop" else 0.28)
	var bounds: AABB = AABB(Vector3(-latLimit, -1.35, zMin), Vector3(2.0 * latLimit, 2.7, zMax - zMin))
	if bounds.intersects_segment(localFrom, localTo) != null:
		return true
	if evKind != "island_hop" and evKind != "pillar_hop" and evKind != "alone_hop":
		var reqDirLip: int = int(pad.get_meta("seg_dir", -1))
		if reqDirLip < 0 or player._currentDirection == reqDirLip:
			var evStartLip: float = float(pad.get_meta("ev_start", 0.0))
			var evEndLip: float = float(pad.get_meta("ev_end", 999.0))
			if songTime >= evStartLip - 0.35 and songTime <= evEndLip + 0.15:
				var minLat: float = minf(absf(localFrom.x), absf(localTo.x))
				if minLat <= latLimit and absf(localTo.y) <= 1.35:
					var gapStartLip: float = float(pad.get_meta("gap_start", evStartLip))
					var lipAlong: float = SPEED * SPINE_DIR.x * gapStartLip
					var aFrom: float = (from - START).dot(SPINE_DIR)
					var aTo: float = (to - START).dot(SPINE_DIR)
					if aTo >= lipAlong - 0.20 and aFrom <= lipAlong + 0.45:
						return true
	return false

func finishActiveAirborneLanding() -> void:
	if activeJump < 0 or activeJump >= jumpRecords.size():
		return
	var finishedKind: String = str(airborneEvents[activeJump].get("kind", "")) if activeJump < airborneEvents.size() else ""
	jumpRecords[activeJump]["landed"] = true
	jumpRecords[activeJump]["landing_song_time"] = songTime
	if smokeTest or verifyRealtime:
		print("JUMP_LAND id=%s kind=%s index=%d time=%.3f height=%.3f drop=%.3f" % [
			str(jumpRecords[activeJump].get("id", "")),
			str(jumpRecords[activeJump].get("kind", "")),
			activeJump,
			songTime,
			float(jumpRecords[activeJump].get("maximum_height", 0.0)),
			float(jumpRecords[activeJump].get("maximum_drop", 0.0)),
		])
	activeJump = -1
	activeJumpVy = 0.0
	player.gravity_scale = 1.0
	player.linear_velocity = Vector3.ZERO
	PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
	player.allowCreateTail = true
	seatPlayerOnSlope(songTime)
	if running and not introActive and player.line == null and (player.checkGrounded() or isOverWalkableDeck()):
		player.CreateTail()
	if (finishedKind == "island_hop" or finishedKind == "pillar_hop" or finishedKind == "alone_hop") and bufferedIslandTurnTime >= 0.0:
		var bufferAge: float = songTime - bufferedIslandTurnTime
		bufferedIslandTurnTime = -1.0
		var maxBufSec: float = ALONE_HOP_TURN_BUFFER_SEC if finishedKind == "alone_hop" else (PILLAR_HOP_TURN_BUFFER_SEC if finishedKind == "pillar_hop" else ISLAND_HOP_TURN_BUFFER_SEC)
		if running and not introActive and not automatic and player.allowTurn and bufferAge >= 0.0 and bufferAge <= maxBufSec:
			performTurn(false)

func flightPose(ev: Dictionary, positionXZ: Vector3, startY: float, dt: float) -> Vector2:
	var v0: float = ev["launchVelocity"]
	var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.81)) * float(ev["gravityScale"])
	var height: float = v0 * dt - 0.5 * gravity * dt * dt
	var vy: float = v0 - gravity * dt
	if v0 <= 0.001 and str(ev.get("kind", "")) != "alone_hop":
		# The rear corner of the unit cube clears a diagonal lip one metre after its centre.
		var distance: float = positionXZ.x + positionXZ.z - START.x - START.z - SPEED * float(ev["gapStart"])
		var clear: float = smoothstep(1.0, 1.55, distance)
		height *= clear
		vy *= clear
	var y: float = startY + height
	if vy < 0.0 and y < float(ev["endY"]):
		var landing: Dictionary = floorSurfaceAt(positionXZ)
		if landing.is_empty():
			landing = floorSurfaceAt(positionXZ + Vector3(0.5, 0.0, 0.5))
		if not landing.is_empty():
			y = maxf(y, float(landing["position"].y) + 0.5)
	return Vector2(y, vy)

func syncActiveAirborneTrajectory(time: float) -> void:
	if activeJump < 0 or activeJump >= airborneEvents.size() or activeJump >= jumpRecords.size():
		return
	var ev: Dictionary = airborneEvents[activeJump]
	var evKind: String = str(ev["kind"])
	var isDirectDrop: bool = evKind == "drop" or float(ev["launchVelocity"]) <= 0.001
	var defaultLaunchT: float = float(ev["gapStart"]) if isDirectDrop else float(ev["start"])
	var launchT: float = float(jumpRecords[activeJump].get("launch_song_time", defaultLaunchT))
	var startY: float = float(jumpRecords[activeJump].get("start_y", float(ev["startY"])))
	var dt: float = maxf(0.0, time - launchT)
	var pose: Vector2 = flightPose(ev, player.global_position, startY, dt)
	activeJumpVy = pose.y
	player.global_position.y = pose.x
	PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, player.global_transform)
	if evKind == "island_hop" or evKind == "pillar_hop" or evKind == "alone_hop":
		player.linear_velocity = Vector3.ZERO
		PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
	else:
		player.linear_velocity.y = activeJumpVy
		PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, player.linear_velocity)

func updatePhysicalActions(from: Vector3, to: Vector3, _delta: float) -> void:
	if player.checkGrounded():
		lastGroundedSongTime = songTime
	if running and not introActive and not player.noDeath and player.isLive and worldArt != null and worldArt.has_method("sweptStopperHit"):
		if bool(worldArt.call("sweptStopperHit", from, to, songTime)):
			fail("The line struck a visible obstacle.", LevelManager.DieReason.Hit)
			return
	for index: int in range(jumpPads.size()):
		if not jumpPads[index].used and sweptPadTriggered(jumpPads[index], from, to):
			jumpPads[index]._on_body_entered(player)
			if activeJump == index and jumpPadVisuals.has(index):
				var overshoot: float = jumpPads[index].to_local(to).z
				if overshoot > 0.28 and jumpPads[index].to_local(from).z < -0.28:
					# A single frame crossed the entire pad. Restore the missed portion of the arc.
					var launch: float = float(airborneEvents[index]["start"]) if automatic else songTime - overshoot / SPEED
					jumpRecords[index]["launch_song_time"] = launch
					jumpRecords[index]["start_y"] = float(airborneEvents[index]["startY"])
					syncActiveAirborneTrajectory(songTime)
			elif activeJump == index and str(airborneEvents[index].get("kind", "")) == "alone_hop":
				var aloneOver: float = clampf(jumpPads[index].to_local(to).z, 0.0, 0.25)
				var evLaunchBase: float = float(airborneEvents[index]["gapStart"]) if float(airborneEvents[index]["launchVelocity"]) <= 0.001 else float(airborneEvents[index]["start"])
				var aloneLaunch: float = evLaunchBase if automatic else (songTime - aloneOver / SPEED)
				jumpRecords[index]["launch_song_time"] = aloneLaunch
				jumpRecords[index]["start_y"] = float(airborneEvents[index]["startY"])
				syncActiveAirborneTrajectory(songTime)
	for behavior: Node in collectibles:
		if behavior is CrownCheckpoint:
			var cp: CrownCheckpoint = behavior as CrownCheckpoint
			var area: BaseTrigger = cp.get_parent() as BaseTrigger
			if not cp.used and area and sweptDistance(area.global_position, from, to) < 1.38:
				area._on_body_entered(player)
		else:
			if not bool(behavior.get("got")) and sweptDistance(behavior.get_parent().global_position, from, to) < 1.32:
				var parentTrigger: BaseTrigger = behavior.get_parent() as BaseTrigger
				if parentTrigger:
					parentTrigger._on_body_entered(player)
				else:
					behavior.call("trigger", player)
	gemCount = LevelManager.gem
	crownCount = LevelManager.crown
	if activeJump >= 0 and activeJump < airborneEvents.size():
		var ev: Dictionary = airborneEvents[activeJump]
		var evKindActive: String = str(ev.get("kind", ""))
		var isIslandHop: bool = evKindActive == "island_hop"
		var isPillarHop: bool = evKindActive == "pillar_hop"
		var isAloneHop: bool = evKindActive == "alone_hop"
		var isCompactAir: bool = isIslandHop or isPillarHop or isAloneHop
		var startY: float = float(jumpRecords[activeJump]["start_y"])
		jumpRecords[activeJump]["maximum_height"] = maxf(float(jumpRecords[activeJump]["maximum_height"]), player.position.y - startY)
		jumpRecords[activeJump]["maximum_drop"] = maxf(float(jumpRecords[activeJump]["maximum_drop"]), startY - player.position.y)
		var launchT: float = float(jumpRecords[activeJump].get("launch_song_time", float(ev["start"])))
		var evSpanStart: float = float(ev["gapStart"]) if ((isIslandHop or isAloneHop) and float(ev["launchVelocity"]) <= 0.001) else float(ev["start"])
		var evSpan: float = maxf(0.06 if isPillarHop else (0.08 if (isIslandHop or isAloneHop) else 0.25), float(ev["end"]) - evSpanStart)
		var minFlight: float = (evSpan * 0.62) if isPillarHop else ((evSpan * 0.58) if isAloneHop else ((evSpan * 0.55) if isIslandHop else minf(0.24, evSpan * 0.55)))
		var curVy: float = activeJumpVy if isCompactAir else player.linear_velocity.y
		var landSurf: Dictionary = floorSurfaceAt(player.global_position)
		var onLandingIsland: bool = not landSurf.is_empty() and absf((float(landSurf["position"].y) + 0.5) - float(ev["endY"])) <= 0.06
		var pastGap: bool = (songTime >= launchT + (float(ev["gapEnd"]) - evSpanStart) - 0.012 and onLandingIsland) if (isPillarHop or isAloneHop) else (onLandingIsland if isIslandHop else (songTime >= float(ev["gapEnd"]) - 0.02))
		var vyLimit: float = 0.0 if (isPillarHop or isAloneHop) else 0.5
		var groundedOnDeck: bool = player.checkGrounded() and (not isCompactAir or onLandingIsland)
		if songTime > launchT + minFlight and pastGap and groundedOnDeck and curVy <= vyLimit:
			if isCompactAir and onLandingIsland:
				player.global_position.y = float(landSurf["position"].y) + 0.5
				jumpRecords[activeJump]["maximum_drop"] = maxf(float(jumpRecords[activeJump]["maximum_drop"]), startY - player.position.y)
				player.linear_velocity = Vector3.ZERO
				PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, player.global_transform)
				PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
			finishActiveAirborneLanding()
		elif songTime > launchT + minFlight and pastGap and curVy <= vyLimit and not landSurf.is_empty():
			var targetLandY: float = float(landSurf["position"].y) + 0.5
			var expectedEndT: float = (launchT + evSpan) if isCompactAir else float(ev["end"])
			var crossedDeck: bool = from.y >= targetLandY - 0.25 and player.global_position.y <= targetLandY + (0.09 if (isPillarHop or isAloneHop) else 0.08)
			var postEndNearDeck: bool = songTime >= expectedEndT + (0.004 if isCompactAir else 0.03) and player.global_position.y <= targetLandY + 0.45 and player.global_position.y >= targetLandY - 1.2
			if crossedDeck or postEndNearDeck:
				player.global_position.y = targetLandY
				jumpRecords[activeJump]["maximum_drop"] = maxf(float(jumpRecords[activeJump]["maximum_drop"]), startY - player.position.y)
				player.linear_velocity = Vector3.ZERO
				PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, player.global_transform)
				PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
				finishActiveAirborneLanding()

func syncHeading() -> void:
	var index: int = mini(nextTurn, segmentVelocities.size() - 1)
	if index < 0 or segmentVelocities.is_empty():
		return
	player._currentDirection = index % 2
	var firstDirVec: Vector3 = pathDirection(0.0, 0)
	var secondDirVec: Vector3 = pathDirection(0.0, 1)
	player.firstDirection = Vector3(0.0, rad_to_deg(atan2(firstDirVec.x, firstDirVec.z)), 0.0)
	player.secondDirection = Vector3(0.0, rad_to_deg(atan2(secondDirVec.x, secondDirVec.z)), 0.0)
	var heading: Vector3 = segmentVelocities[index]
	var yaw: float = rad_to_deg(atan2(heading.x, heading.z))
	player.rotation_degrees = Vector3(0.0, yaw, 0.0)

func isOverWalkableDeck() -> bool:
	if activeJump >= 0 or inGap(songTime):
		return false
	var surf: Dictionary = floorSurfaceAt(player.global_position)
	if surf.is_empty():
		return false
	return absf((player.global_position.y - 0.5) - float(surf["position"].y)) <= 0.38

func headHeight(pos: Vector3, surface: Dictionary) -> float:
	var y: float = float(surface["position"].y) + 0.5
	if mvGameplay.keyOffset < 0.0:
		var progress: float = pos.x + pos.z - START.x - START.z
		if progress >= 206.84 * SPEED - 1.0 and progress < 206.84 * SPEED:
			return plateauHeightAt(206.84)
	return y

func seatPlayerOnSlope(time: float) -> void:
	if activeJump >= 0 or inGap(time) or player.linear_velocity.y > 0.08:
		return
	var surf: Dictionary = floorSurfaceAt(player.global_position)
	if surf.is_empty():
		return
	var targetY: float = headHeight(player.global_position, surf)
	var snapTol: float = 2.5 if automatic else 0.42
	if absf(player.global_position.y - targetY) <= snapTol:
		player.global_position.y = targetY
		player.linear_velocity.y = 0.0
		PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, player.global_transform)
		PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, player.linear_velocity)
		lastGroundedSongTime = time

func isFinalPyramidEntryLocked() -> bool:
	if endingSequenceActive:
		return true
	if not running or introActive or demoModeActive or turns.is_empty():
		return false
	if songTime < turns[-1] + 0.08:
		return false
	var finalDirIdx: int = turns.size() % 2
	var tookFinalTurn: bool = (nextTurn >= turns.size()) or (manualExpectedTurn >= turns.size())
	return tookFinalTurn and is_instance_valid(player) and player._currentDirection == finalDirIdx

const TAIL_BATCH_MAX: int = 128
const TAIL_HIDDEN_XFORM: Transform3D = Transform3D(Basis(Vector3(0.0001, 0.0, 0.0), Vector3(0.0, 0.0001, 0.0), Vector3(0.0, 0.0, 0.0001)), Vector3(0.0, -500.0, 0.0))

func ensureTailBatchMM() -> void:
	if is_instance_valid(tailBatchMM) or not is_instance_valid(player) or player.mesh == null or headMaterial == null:
		return
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = player.mesh
	mm.instance_count = TAIL_BATCH_MAX
	mm.visible_instance_count = 0
	tailBatchMM = MultiMeshInstance3D.new()
	tailBatchMM.name = "PlayerTailBatchMM"
	tailBatchMM.multimesh = mm
	tailBatchMM.material_override = headMaterial
	tailBatchMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if isMobileWeb() else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	tailBatchMM.custom_aabb = AABB(Vector3(-4000.0, -500.0, -4000.0), Vector3(8000.0, 1000.0, 8000.0))
	add_child(tailBatchMM)
	tailBatchEntries.resize(TAIL_BATCH_MAX)
	resetTailBatchMM()

func resetTailBatchMM() -> void:
	tailBatchCount = 0
	tailBatchKnownChildren = 0
	tailBatchPrevLineBody = null
	if is_instance_valid(tailBatchMM) and tailBatchMM.multimesh != null:
		tailBatchMM.multimesh.visible_instance_count = 0
	for i: int in range(tailBatchEntries.size()):
		tailBatchEntries[i] = {}

func _alignSingleTailBody(body: RigidBody3D, tailMesh: MeshInstance3D, isActiveLine: bool) -> void:
	if not body.freeze:
		body.visible = true
		if body.has_meta("batchSlot"):
			var oldSlot: int = int(body.get_meta("batchSlot"))
			if oldSlot >= 0 and oldSlot < TAIL_BATCH_MAX and is_instance_valid(tailBatchMM):
				tailBatchMM.multimesh.set_instance_transform(oldSlot, TAIL_HIDDEN_XFORM)
				tailBatchEntries[oldSlot] = {}
			body.remove_meta("batchSlot")
		var rawFwd: Vector3 = body.basis * Vector3.BACK
		var fwdXZ: Vector2 = Vector2(rawFwd.x, rawFwd.z)
		fwdXZ = fwdXZ.normalized() if fwdXZ.length_squared() > 0.0001 else Vector2(1.0, 0.0)
		body.set_meta("startXZ", Vector2(body.position.x, body.position.z))
		body.set_meta("forwardXZ", fwdXZ)
		body.set_meta("tailSeq", tailAlignSeq)
		body.set_meta("alignedHorizLen", -1.0)
		tailAlignSeq += 1
		body.linear_velocity = Vector3.ZERO
		body.angular_velocity = Vector3.ZERO
		body.freeze = true
		tailMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if isMobileWeb() else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if not body.has_meta("startXZ") or not body.has_meta("forwardXZ"):
		return
	var startXZ: Vector2 = body.get_meta("startXZ")
	var forwardXZ: Vector2 = body.get_meta("forwardXZ")
	var horizLen: float = 0.0
	if isActiveLine:
		horizLen = maxf(0.0, (Vector2(player.global_position.x, player.global_position.z) - startXZ).dot(forwardXZ))
	else:
		horizLen = tailMesh.scale.z
		if is_equal_approx(float(body.get_meta("alignedHorizLen", -1.0)), horizLen) and body.has_meta("batchSlot") and (songTime < 206.65 or songTime > 207.2):
			return
	if horizLen < 0.0005:
		return
	var endXZ: Vector2 = startXZ + forwardXZ * horizLen
	var bias: float = float(int(body.get_meta("tailSeq", 0)) % 2) * 0.0004
	var surf0: Dictionary = floorSurfaceAt(Vector3(startXZ.x, 0.0, startXZ.y))
	var deckY: float = float(surf0["position"].y) if not surf0.is_empty() else (plateauHeightAt(songTime) - 0.5)
	if surf0.is_empty() or mvGameplay.keyOffset < 0.0:
		var surf1: Dictionary = floorSurfaceAt(Vector3(endXZ.x, 0.0, endXZ.y))
		if not surf1.is_empty():
			var endY: float = headHeight(Vector3(endXZ.x, 0.0, endXZ.y), surf1) - 0.5
			deckY = endY if surf0.is_empty() else maxf(deckY, endY)
	var p0: Vector3 = Vector3(startXZ.x, deckY + 0.5 + bias, startXZ.y)
	var zAxis: Vector3 = Vector3(forwardXZ.x, 0.0, forwardXZ.y).normalized()
	var xAxis: Vector3 = Vector3.UP.cross(zAxis)
	xAxis = xAxis.normalized() if xAxis.length_squared() > 0.0001 else Vector3.RIGHT
	var bodyXform: Transform3D = Transform3D(Basis(xAxis, Vector3.UP, zAxis), p0)
	body.global_transform = bodyXform
	tailMesh.scale = Vector3(1.0, 1.0, horizLen)
	tailMesh.position = Vector3(0.0, 0.0, horizLen * 0.5)
	if not isActiveLine:
		body.set_meta("alignedHorizLen", horizLen)
		if is_instance_valid(tailBatchMM) and tailBatchMM.multimesh != null:
			var slot: int = int(body.get_meta("batchSlot", -1))
			if slot < 0 or slot >= TAIL_BATCH_MAX:
				slot = tailBatchCount % TAIL_BATCH_MAX
				tailBatchCount += 1
				tailBatchMM.multimesh.visible_instance_count = mini(tailBatchCount, TAIL_BATCH_MAX)
				body.set_meta("batchSlot", slot)
			var instXform: Transform3D = bodyXform * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, horizLen)), Vector3(0.0, 0.0, horizLen * 0.5))
			var stTime: float = (Vector3(startXZ.x, 0.0, startXZ.y) - START).dot(SPINE_DIR) / (SPEED * SPINE_DIR.x)
			tailBatchEntries[slot] = {"body": body, "startTime": stTime, "xform": instXform, "hidden": false}
			tailBatchMM.multimesh.set_instance_transform(slot, instXform)
			tailMesh.visible = false

func alignTailRibbon() -> void:
	if (not running and not endingSequenceActive) or not is_instance_valid(player):
		return
	var holder: Node3D = player.tailHolder
	if not is_instance_valid(holder):
		holder = get_node_or_null("PlayerTailHolder") as Node3D
	if not is_instance_valid(holder):
		return
	var childCount: int = holder.get_child_count()
	if childCount == 0:
		if tailBatchCount > 0 or tailBatchKnownChildren > 0:
			resetTailBatchMM()
		return
	if childCount < tailBatchKnownChildren:
		resetTailBatchMM()
	var activeLine: MeshInstance3D = player.line if is_instance_valid(player.line) else null
	var activeBody: RigidBody3D = activeLine.get_parent() as RigidBody3D if activeLine != null else null
	if is_instance_valid(tailBatchPrevLineBody) and tailBatchPrevLineBody != activeBody:
		var prevMesh: MeshInstance3D = tailBatchPrevLineBody.get_node_or_null("TailMesh") as MeshInstance3D
		if prevMesh != null and prevMesh.visible:
			_alignSingleTailBody(tailBatchPrevLineBody, prevMesh, false)
	tailBatchPrevLineBody = activeBody
	if childCount != tailBatchKnownChildren or (songTime >= 206.65 and songTime <= 207.2):
		for child: Node in holder.get_children():
			var body: RigidBody3D = child as RigidBody3D
			if body == null or not is_instance_valid(body):
				continue
			var tm: MeshInstance3D = body.get_node_or_null("TailMesh") as MeshInstance3D
			if tm == null:
				continue
			var isAct: bool = tm == activeLine
			if isAct or tm.visible or not body.freeze or (songTime >= 206.65 and songTime <= 207.2):
				_alignSingleTailBody(body, tm, isAct)
		tailBatchKnownChildren = childCount
	elif activeBody != null and activeLine != null and activeLine.visible:
		_alignSingleTailBody(activeBody, activeLine, true)
	if songTime >= 169.225 and songTime < 176.0 and is_instance_valid(tailBatchMM) and tailBatchMM.multimesh != null:
		var eraseCut: float = lerpf(163.72, 169.45, smoothstep(169.225, 170.10, songTime))
		var visLim: int = mini(tailBatchCount, TAIL_BATCH_MAX)
		for sIdx: int in range(visLim):
			var rec: Dictionary = tailBatchEntries[sIdx]
			if rec.is_empty():
				continue
			var shouldHide: bool = float(rec["startTime"]) < eraseCut
			if shouldHide != bool(rec["hidden"]):
				rec["hidden"] = shouldHide
				tailBatchMM.multimesh.set_instance_transform(sIdx, TAIL_HIDDEN_XFORM if shouldHide else (rec["xform"] as Transform3D))

func performTurn(snapToChart: bool = true) -> void:
	var cueIndex: int = nextTurn if snapToChart else -1
	if not snapToChart:
		if isFinalPyramidEntryLocked():
			return
		if isAirborneLocked(songTime):
			if activeJump >= 0 and activeJump < airborneEvents.size():
				var lockKind: String = str(airborneEvents[activeJump].get("kind", ""))
				if lockKind == "island_hop" or lockKind == "pillar_hop" or lockKind == "alone_hop":
					bufferedIslandTurnTime = songTime
			return
		advanceManualPosition(songTime)
		var canCoyoteTurn: bool = (songTime - lastGroundedSongTime) <= 0.09 and activeJump < 0
		if not player.checkGrounded() and not canCoyoteTurn and not isOverWalkableDeck():
			return
	var verticalVelocity: float = player.linear_velocity.y
	var nextDirIdx: int = 1 - player._currentDirection
	if snapToChart and nextTurn + 1 < points.size():
		var corner: Vector3 = points[nextTurn + 1]
		if activeJump < 0 and not inGap(songTime):
			var cornerSurf: Dictionary = floorSurfaceAt(corner)
			corner.y = (float(cornerSurf["position"].y) if not cornerSurf.is_empty() else deckTopAtXZ(corner.x, corner.z)) + 0.5
		else:
			corner.y = player.global_position.y
		player.global_position = corner
	elif not snapToChart:
		# Zero instant lateral teleport in performTurn(): consecutive Tail blocks always form a seamless 90-degree L-ribbon.
		while manualExpectedTurn < turns.size() and songTime > turns[manualExpectedTurn] + 0.120:
			manualExpectedTurn += 1
			manualOnBeatAssist = false
		if manualExpectedTurn < turns.size() and absf(songTime - turns[manualExpectedTurn]) <= 0.095 and nextDirIdx == ((manualExpectedTurn + 1) % 2) and manualExpectedTurn + 1 < points.size():
			var expectedCorner: Vector3 = points[manualExpectedTurn + 1]
			var planarDist: float = Vector2(player.global_position.x - expectedCorner.x, player.global_position.z - expectedCorner.z).length()
			manualOnBeatAssist = planarDist <= 2.15
			cueIndex = manualExpectedTurn
			manualExpectedTurn += 1
		else:
			manualOnBeatAssist = false
	if is_instance_valid(player.line):
		var tailBody: RigidBody3D = player.line.get_parent() as RigidBody3D
		var segIdx: int = clampi(nextTurn, 0, segmentVelocities.size() - 1)
		var previousHeading: Vector3 = segmentVelocities[segIdx]
		tailBody.position = Vector3(player.tailPosition.x, tailBody.position.y, player.tailPosition.z)
		tailBody.rotation = Vector3(0.0, atan2(previousHeading.x, previousHeading.z), 0.0)
		PhysicsServer3D.body_set_state(tailBody.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, tailBody.transform)

	var targetPlanar: Vector3 = pathDirection(songTime, nextDirIdx)
	if snapToChart and nextTurn + 1 < segmentVelocities.size():
		targetPlanar = segmentVelocities[nextTurn + 1]
	var direction: Vector3 = Vector3(0.0, rad_to_deg(atan2(targetPlanar.x, targetPlanar.z)), 0.0)
	if player._currentDirection == 0:
		player.secondDirection = direction
	else:
		player.firstDirection = direction

	var previousFly: bool = player.fly
	if snapToChart or player.checkGrounded() or (songTime - lastGroundedSongTime) <= 0.09 or isOverWalkableDeck():
		player.fly = true
	var deferredAudioClip: AudioStream = null
	if awaitingDelayedAudio and is_instance_valid(player) and player.levelData != null:
		deferredAudioClip = player.levelData.levelAudioClip
		player.levelData.levelAudioClip = null
	player.Turn()
	if deferredAudioClip != null and is_instance_valid(player) and player.levelData != null:
		player.levelData.levelAudioClip = deferredAudioClip
	if cueIndex >= 0 and player._currentDirection == nextDirIdx:
		mvGameplay.recordTurn(cueIndex, songTime)
	player.fly = previousFly
	player.linear_velocity.y = verticalVelocity

func advanceManualPosition(time: float) -> void:
	if time <= manualClock:
		return
	var elapsed: float = time - manualClock
	manualClock = time
	var effectiveSpeed: float = SPEED
	var isIslandHopAir: bool = activeJump >= 0 and activeJump < airborneEvents.size() and str(airborneEvents[activeJump].get("kind", "")) in ["island_hop", "pillar_hop"]
	if manualOnBeatAssist and (isIslandHopAir or (activeJump < 0 and (not inGap(time) or not floorSurfaceAt(player.global_position).is_empty()))):
		var segIdx: int = clampi(turns.bsearch(time), 0, segmentVelocities.size() - 1)
		var alongX: bool = player._currentDirection == 0
		if (segIdx % 2 == 0) == alongX:
			var expectedPos: Vector3 = positionOnSegment(time, segIdx)
			var alongError: float = (player.global_position.x - expectedPos.x) if alongX else (player.global_position.z - expectedPos.z)
			alongError += SPEED * elapsed
			if absf(alongError) <= 2.05:
				effectiveSpeed = clampf(SPEED - alongError * 5.2, SPEED * 0.66, SPEED * 1.34)
			else:
				manualOnBeatAssist = false
	player.Speed = effectiveSpeed
	player._move_head(elapsed)
	player.Speed = 0.0
	seatPlayerOnSlope(time)

func loadVocalAnalysis() -> void:
	var cachedEnv: PackedFloat32Array = WEMRuntimeCache.getVocalEnvelope()
	if not cachedEnv.is_empty():
		vocalEnvelope = cachedEnv
		return
	var path: String = "res://Levels/WorldExecuteMe/vocal_events.json"
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		var envelope: Variant = (parsed as Dictionary).get("envelope", [])
		if envelope is Array:
			var arr: Array = envelope as Array
			vocalEnvelope.resize(arr.size())
			for i: int in range(arr.size()):
				vocalEnvelope[i] = float((arr[i] as Dictionary).get("strength", 0.0))

func vocalEnergy(time: float) -> float:
	if vocalEnvelope.is_empty():
		return 0.0
	var index: int = clampi(int(time * 20.0), 0, vocalEnvelope.size() - 1)
	return vocalEnvelope[index]

func computeAspectAdjustedFov(baseFov: float) -> float:
	var aspect: float = currentViewportAspect()
	var pw: float = portraitBlendWeight()
	if pw > 0.0001:
		return lerpf(baseFov, clampf(baseFov + 12.5, 64.0, 67.0), pw)
	if aspect > 1.85:
		var uwBlend: float = smoothstep(1.85, 2.15, aspect)
		var targetAspect: float = lerpf(aspect, minf(aspect, 1.92), uwBlend)
		var ratio: float = clampf(targetAspect / maxf(aspect, 1.85), 0.72, 1.0)
		var halfRad: float = deg_to_rad(baseFov * 0.5)
		var adjustedDeg: float = rad_to_deg(2.0 * atan(tan(halfRad) * ratio))
		return clampf(adjustedDeg, 36.0, baseFov)
	return baseFov

func loveTripleBeatAt(time: float) -> float:
	if time < 190.8 or time > 192.7:
		return 0.0
	var peak: float = 0.0
	for beatT: float in [191.495, 191.723, 192.014]:
		peak = maxf(peak, exp(-pow((time - beatT) / 0.11, 2.0)))
	return peak

func skyWindowWeight(time: float, t0: float, t1: float, t2: float, t3: float) -> float:
	return smoothstep(t0, t1, time) * (1.0 - smoothstep(t2, t3, time))

func quinticStep(a: float, b: float, x: float) -> float:
	var u: float = clampf((x - a) / maxf(b - a, 0.0001), 0.0, 1.0)
	return u * u * u * (u * (u * 6.0 - 15.0) + 10.0)

func computeMatchedSkyFogColor(time: float, horizonCol: Color, nadirCol: Color, baseSkyExposure: float) -> Color:
	var hLin: Color = horizonCol.srgb_to_linear()
	var nLin: Color = nadirCol.srgb_to_linear()
	var garden: float = skyWindowWeight(time, 73.8, 75.1, 102.6, 103.9)
	var depWinSky: float = skyWindowWeight(time, 110.70, 111.05, 118.20, 118.55)
	var frost: float = skyWindowWeight(time, 113.4, 114.5, 130.5, 131.7) * (1.0 - depWinSky)
	var white: float = skyWindowWeight(time, 162.45, 163.4, 175.8, 176.7)
	var phase: float = skyWindowWeight(time, 23.2, 25.4, 71.2, 74.0)
	var protocol: float = skyWindowWeight(time, 128.9, 134.5, 160.7, 162.6)
	var night: float = skyWindowWeight(time, 175.9, 177.6, 204.7, 208.1)
	var love: float = skyWindowWeight(time, 182.5, 186.2, 192.34, 192.44)
	var coldSolitude: float = smoothstep(192.34, 192.44, time)
	var soft: float = clampf(garden + frost + white, 0.0, 1.0)
	var lightSky: float = smoothstep(0.10, 0.42, hLin.r * 0.22 + hLin.g * 0.70 + hLin.b * 0.08)
	var dark: float = 1.0 - lightSky

	var sampleY: float = 0.19
	var baseVec: Vector3 = Vector3(hLin.r, hLin.g, hLin.b).lerp(Vector3(nLin.r, nLin.g, nLin.b), smoothstep(0.0, 1.06, sampleY))
	var lit: Vector3 = Vector3(0.035, 0.26, 0.33).lerp(Vector3(0.09, 0.32, 0.66), phase)
	lit = lit.lerp(Vector3(0.35, 0.13, 0.48), skyWindowWeight(time, 53.2, 61.0, 69.5, 74.4))
	lit = lit.lerp(Vector3(0.18, 0.16, 0.38), skyWindowWeight(time, 100.0, 104.3, 128.0, 131.4))
	lit = lit.lerp(Vector3(0.52, 0.032, 0.077), protocol)
	var nightLit: Vector3 = Vector3(0.22, 0.083, 0.55).lerp(Vector3(0.61, 0.086, 0.24), love)
	nightLit = nightLit.lerp(Vector3(0.032, 0.145, 0.34), coldSolitude)
	lit = lit.lerp(nightLit, night)
	baseVec += lit * (dark * 0.162)

	if soft > 0.001:
		var skyTint: Vector3 = Vector3(0.19, 0.52, 0.53).lerp(Vector3(0.23, 0.27, 0.46), frost)
		skyTint = skyTint.lerp(Vector3(0.16, 0.34, 0.61), white)
		var sunCol: Vector3 = Vector3(0.95, 0.71, 0.45).lerp(Vector3(0.86, 0.90, 1.0), clampf(frost + white, 0.0, 1.0))
		var daylight: Vector3 = sunCol.lerp(skyTint, smoothstep(0.0, 1.0, sampleY))
		if garden > 0.001:
			var pmCool: float = skyWindowWeight(time, 94.4, 95.8, 96.8, 98.2)
			var gardenHorizon: Vector3 = Vector3(0.79, 0.71, 0.58).lerp(Vector3(0.74, 0.70, 0.60), pmCool)
			daylight = daylight.lerp(gardenHorizon, garden)
		if frost > 0.001:
			var ice: Vector3 = Vector3(0.12, 0.14, 0.28).lerp(Vector3(0.40, 0.49, 0.70), smoothstep(0.05, 0.94, sampleY))
			ice += Vector3(0.55, 0.47, 0.52) * (1.0 - smoothstep(0.15, 0.46, sampleY)) * 0.52
			daylight = daylight.lerp(ice, frost)
		if white > 0.001:
			var satin: Vector3 = Vector3(0.47, 0.67, 0.92).lerp(Vector3(0.087, 0.20, 0.41), smoothstep(0.06, 0.92, sampleY))
			satin += Vector3(0.77, 0.69, 0.54) * 0.50 * (0.96 - sampleY * 0.71)
			daylight = daylight.lerp(satin, white)
		baseVec = baseVec.lerp(daylight, soft * lightSky)

	if depWinSky > 0.001:
		var leftSteps: float = 0.0
		leftSteps += smoothstep(111.88, 112.00, time)
		leftSteps += smoothstep(112.83, 112.95, time)
		leftSteps += smoothstep(113.78, 113.90, time)
		leftSteps += smoothstep(114.69, 114.81, time)
		leftSteps += smoothstep(115.64, 115.76, time)
		leftSteps += smoothstep(116.62, 116.74, time)
		var depDropSky: float = clampf(leftSteps / 6.0, 0.0, 1.0)
		var depHoriz: Vector3 = Vector3(0.42, 0.49, 0.58).lerp(Vector3(0.105, 0.145, 0.220), depDropSky * 2.0) if depDropSky < 0.5 else Vector3(0.105, 0.145, 0.220).lerp(Vector3(0.011, 0.019, 0.042), (depDropSky - 0.5) * 2.0)
		var depNadir: Vector3 = Vector3(0.16, 0.21, 0.29).lerp(Vector3(0.026, 0.042, 0.078), depDropSky * 2.0) if depDropSky < 0.5 else Vector3(0.026, 0.042, 0.078).lerp(Vector3(0.002, 0.004, 0.011), (depDropSky - 0.5) * 2.0)
		var depSky: Vector3 = depHoriz.lerp(depNadir, smoothstep(0.0, 1.06, sampleY))
		depSky += Vector3(0.10, 0.13, 0.18).lerp(Vector3(0.008, 0.016, 0.038), depDropSky) * 0.50 * (1.0 - sampleY * 0.65)
		baseVec = baseVec.lerp(depSky, depWinSky)

	var outLin: Vector3 = baseVec * maxf(baseSkyExposure, 0.0)
	return Color(clampf(outLin.x, 0.0, 1.0), clampf(outLin.y, 0.0, 1.0), clampf(outLin.z, 0.0, 1.0), 1.0).linear_to_srgb()

func chapterFogColorAt(time: float) -> Color:
	var visualTheme: Dictionary = artDirectionAt(time)
	var look: Dictionary = mvDirection.lookState(time) if mvDirection != null else {}
	var curBg: Color = visualTheme["background"]
	if look.has("background"):
		curBg = curBg.lerp(look["background"], float(look["backgroundWeight"]))
	var isPaperStage: bool = curBg.get_luminance() > 0.52
	var horizonCol: Color = Color(minf(curBg.r, 0.92), minf(curBg.g, 0.92), minf(curBg.b, 0.92)) if isPaperStage else curBg.lightened(0.05)
	var nadirCol: Color = curBg.darkened(0.16) if isPaperStage else curBg.darkened(0.62)
	var gardenLight: float = smoothstep(74.0, 75.4, time) * (1.0 - smoothstep(96.5, 99.0, time))
	horizonCol = horizonCol.lerp(Color("c0d7c9"), gardenLight * 0.92)
	nadirCol = nadirCol.lerp(Color("487b83"), gardenLight * 0.95)
	var coldSolitudeFog: float = smoothstep(192.34, 192.44, time) * (1.0 - smoothstep(205.80, 206.30, time))
	if coldSolitudeFog > 0.0001:
		horizonCol = horizonCol.lerp(Color("0d1c38"), coldSolitudeFog)
		nadirCol = nadirCol.lerp(Color("040814"), coldSolitudeFog)
	var countShade: float = smoothstep(158.38, 158.98, time) * (1.0 - smoothstep(161.74, 162.03, time))
	var blindShade: float = smoothstep(47.82, 48.38, time) * (1.0 - smoothstep(49.61, 50.41, time))
	var nightShade: float = maxf(countShade, blindShade * 0.83)
	var baseSkyExposure: float = lerpf(0.90 if isPaperStage else 0.98, 0.025, nightShade)
	return computeMatchedSkyFogColor(time, horizonCol, nadirCol, baseSkyExposure)

func computeChapterFogProfile(time: float, depWin: float, depDrop: float, execPowerOff: float) -> Dictionary:
	var beginAhead: float = 18.0
	var endAhead: float = 58.0
	var curve: float = 0.90
	var skyAffect: float = 0.14
	var horizonBlend: float = 0.56

	# Ch.01B E01 SIMULATION dive reveal (13.80-16.50s)
	var simOpenEnv: float = skyWindowWeight(time, 13.80, 14.35, 15.60, 16.50)
	if simOpenEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 22.0, simOpenEnv)
		endAhead = lerpf(endAhead, 68.0, simOpenEnv)
		curve = lerpf(curve, 0.95, simOpenEnv)
		skyAffect = lerpf(skyAffect, 0.14, simOpenEnv)
		horizonBlend = lerpf(horizonBlend, 0.22, simOpenEnv)

	# Ch.01C C1 front-reverse corridor (17.80-28.80s)
	var c1FogEnv: float = skyWindowWeight(time, 17.80, 18.80, 27.80, 28.80)
	if c1FogEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 16.0, c1FogEnv)
		endAhead = lerpf(endAhead, 56.0, c1FogEnv)

	# Ch.02 Geometry & Sine wave (24.00-48.05s): veils far AC/DC, Blind valley & AD/BC cleanly into blue sky mist
	var geomFogEnv: float = skyWindowWeight(time, 24.00, 25.50, 47.20, 48.05)
	if geomFogEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 17.0, geomFogEnv)
		endAhead = lerpf(endAhead, 50.0, geomFogEnv)
		curve = lerpf(curve, 0.88, geomFogEnv)
		skyAffect = lerpf(skyAffect, 0.16, geomFogEnv)
		horizonBlend = lerpf(horizonBlend, 0.84, geomFogEnv)

	# Ch.03A C3 side view (51.10-57.60s)
	var c3FogEnv: float = skyWindowWeight(time, 51.10, 52.00, 56.80, 57.60)
	if c3FogEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 20.0, c3FogEnv)
		endAhead = lerpf(endAhead, 62.0, c3FogEnv)
		skyAffect = lerpf(skyAffect, 0.16, c3FogEnv)

	# Ch.03B The Faded / Unite pillars (57.20-74.20s): veils Ch.04 tomato garden in violet mist
	var fadedFogEnv: float = skyWindowWeight(time, 57.20, 58.50, 73.20, 74.20)
	if fadedFogEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 15.0, fadedFogEnv)
		endAhead = lerpf(endAhead, 42.0, fadedFogEnv)
		curve = lerpf(curve, 0.80, fadedFogEnv)
		skyAffect = lerpf(skyAffect, 0.18, fadedFogEnv)
		horizonBlend = lerpf(horizonBlend, 0.88, fadedFogEnv)

	# Ch.03B "trapped in simulation" claustrophobic squeeze (70.00-72.30s)
	var trap3Env: float = skyWindowWeight(time, 70.00, 70.55, 71.50, 72.30)
	if trap3Env > 0.0001:
		beginAhead = lerpf(beginAhead, 10.0, trap3Env)
		endAhead = lerpf(endAhead, 38.0, trap3Env)
		curve = lerpf(curve, 0.88, trap3Env)

	# Ch.04A/B Daylight Garden & AM-PM sundial (74.00-102.00s): veils Ch.05 equalizer in sunlit haze
	var gardenFogEnv: float = skyWindowWeight(time, 74.00, 75.20, 100.80, 102.00)
	if gardenFogEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 18.0, gardenFogEnv)
		endAhead = lerpf(endAhead, 48.0, gardenFogEnv)
		curve = lerpf(curve, 0.86, gardenFogEnv)
		skyAffect = lerpf(skyAffect, 0.22, gardenFogEnv)
		horizonBlend = lerpf(horizonBlend, 0.86, gardenFogEnv)

	# Ch.04B "enter the trance" dramatic -11m plunge sightline mist (100.40-103.65s)
	var tranceFogEnv: float = skyWindowWeight(time, 100.40, 101.20, 102.80, 103.65)
	if tranceFogEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 14.0, tranceFogEnv)
		endAhead = lerpf(endAhead, 52.0, tranceFogEnv)
		curve = lerpf(curve, 0.86, tranceFogEnv)
		skyAffect = lerpf(skyAffect, 0.18, tranceFogEnv)
		horizonBlend = lerpf(horizonBlend, 0.86, tranceFogEnv)

	# Ch.05A/B "You have left" x6 stepped isolation fog (110.88-118.42s)
	var isoFog: float = depWin * (0.28 + 0.72 * depDrop)
	if isoFog > 0.0001:
		beginAhead = lerpf(beginAhead, 6.0, isoFog)
		endAhead = lerpf(endAhead, 34.0, isoFog)
		curve = lerpf(curve, 0.85, isoFog)
		skyAffect = lerpf(skyAffect, lerpf(0.16, 0.06, depDrop), depWin)
		horizonBlend = lerpf(horizonBlend, lerpf(0.45, 0.16, depDrop), depWin)

	# Ch.05B Erase / Disheartened / RefErr ice-lavender mist (118.20-131.40s): veils Ch.06A crimson stage
	var eraseFogEnv: float = skyWindowWeight(time, 118.20, 119.00, 130.60, 131.40)
	if eraseFogEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 15.0, eraseFogEnv)
		endAhead = lerpf(endAhead, 42.0, eraseFogEnv)
		curve = lerpf(curve, 0.80, eraseFogEnv)
		skyAffect = lerpf(skyAffect, 0.22, eraseFogEnv)
		horizonBlend = lerpf(horizonBlend, 0.86, eraseFogEnv)

	# Ch.06A C4 Canyon E07/E08 sightline breathing room (133.20-141.00s)
	var c4FogEnv: float = skyWindowWeight(time, 133.20, 134.20, 140.00, 141.00)
	if c4FogEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 24.0, c4FogEnv)
		endAhead = lerpf(endAhead, 68.0, c4FogEnv)
		curve = lerpf(curve, 0.95, c4FogEnv)

	# Ch.06A E11 Cloud Cruise wide vista (143.50-147.60s)
	var cloudFogEnv: float = skyWindowWeight(time, 143.50, 144.30, 146.80, 147.60)
	if cloudFogEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 26.0, cloudFogEnv)
		endAhead = lerpf(endAhead, 74.0, cloudFogEnv)
		curve = lerpf(curve, 0.95, cloudFogEnv)
		skyAffect = lerpf(skyAffect, 0.14, cloudFogEnv)
		horizonBlend = lerpf(horizonBlend, 0.22, cloudFogEnv)

	# Ch.06B C4_ORBIT 12x EXECUTION (147.60-159.05s): base +18/+58 pairs with MVDirection +10/+34 -> +28/+92m for crisp 40m monoliths
	var orbitFogEnv: float = skyWindowWeight(time, 147.60, 148.20, 158.60, 159.05)
	if orbitFogEnv > 0.0001:
		curve = lerpf(curve, 1.00, orbitFogEnv)
		skyAffect = lerpf(skyAffect, 0.14, orbitFogEnv)
		horizonBlend = lerpf(horizonBlend, 0.20, orbitFogEnv)

	# Locked Benchmark Zone B: 1..6 Countdown void (158.70-162.80s)
	var countFogEnv: float = skyWindowWeight(time, 158.70, 159.10, 162.30, 162.80)
	if countFogEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 20.0, countFogEnv)
		endAhead = lerpf(endAhead, 62.0, countFogEnv)
		curve = lerpf(curve, 0.95, countFogEnv)
		skyAffect = lerpf(skyAffect, 0.03, countFogEnv)
		horizonBlend = lerpf(horizonBlend, 0.04, countFogEnv)

	# Ch.07A Pure White Void architectural horizon mist (162.72-176.60s)
	var whiteFogEnv: float = skyWindowWeight(time, 162.72, 163.50, 175.60, 176.60)
	if whiteFogEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 20.0, whiteFogEnv)
		endAhead = lerpf(endAhead, 60.0, whiteFogEnv)
		skyAffect = lerpf(skyAffect, 0.22, whiteFogEnv)
		horizonBlend = lerpf(horizonBlend, 0.28, whiteFogEnv)

	# E13 Void -> Night plunge vista (175.40-177.70s)
	var e13FogEnv: float = skyWindowWeight(time, 175.40, 176.00, 177.10, 177.70)
	if e13FogEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 24.0, e13FogEnv)
		endAhead = lerpf(endAhead, 68.0, e13FogEnv)
		curve = lerpf(curve, 0.95, e13FogEnv)
		skyAffect = lerpf(skyAffect, 0.16, e13FogEnv)
		horizonBlend = lerpf(horizonBlend, 0.24, e13FogEnv)

	# Ch.07B Purple Night / The Alone Archipelago entry (176.40-185.20s)
	var nightFogEnv: float = skyWindowWeight(time, 176.40, 177.40, 184.40, 185.20)
	if nightFogEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 18.0, nightFogEnv)
		endAhead = lerpf(endAhead, 56.0, nightFogEnv)
		curve = lerpf(curve, 0.88, nightFogEnv)
		skyAffect = lerpf(skyAffect, 0.12, nightFogEnv)
		horizonBlend = lerpf(horizonBlend, 0.20, nightFogEnv)

	# Ch.08A Love / The Alone low-angle corridor (184.60-192.46s): keeps Island 5-9, 90%, gate & ruby crystal luminous while veiling C5
	var loveFogEnv: float = skyWindowWeight(time, 184.60, 185.60, 192.34, 192.46)
	if loveFogEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 22.0, loveFogEnv)
		endAhead = lerpf(endAhead, 52.0, loveFogEnv)
		curve = lerpf(curve, 0.90, loveFogEnv)
		skyAffect = lerpf(skyAffect, 0.12, loveFogEnv)
		horizonBlend = lerpf(horizonBlend, 0.22, loveFogEnv)

	# Ch.08B C5 desolate cold-blue solitude corridor (192.36-204.60s)
	var c5FogEnv: float = skyWindowWeight(time, 192.36, 192.55, 203.40, 204.60)
	if c5FogEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 16.0, c5FogEnv)
		endAhead = lerpf(endAhead, 56.0, c5FogEnv)
		skyAffect = lerpf(skyAffect, 0.14, c5FogEnv)
		horizonBlend = lerpf(horizonBlend, 0.22, c5FogEnv)

	# Finale: FinalPyramid emergence from dark star mist & power-off blackout (203.80-212.36s)
	var finalFogEnv: float = smoothstep(203.80, 205.00, time)
	if finalFogEnv > 0.0001:
		beginAhead = lerpf(beginAhead, 22.0, finalFogEnv)
		endAhead = lerpf(endAhead, 74.0, finalFogEnv)
		curve = lerpf(curve, 1.00, finalFogEnv)
		skyAffect = lerpf(skyAffect, lerpf(0.14, 0.03, execPowerOff), finalFogEnv)
		horizonBlend = lerpf(horizonBlend, lerpf(0.18, 0.02, execPowerOff), finalFogEnv)

	return {
		"beginAhead": beginAhead,
		"endAhead": endAhead,
		"curve": curve,
		"skyAffect": skyAffect,
		"horizonBlend": horizonBlend,
	}

func applyStageAtmosphere(time: float, lerpFactor: float, voice: float, rhythm: Dictionary = {}) -> void:
	var r: Dictionary = rhythm if not rhythm.is_empty() else computeRhythmState(time, voice)
	var beatPulse: float = float(r.get("beatPulse", 0.0))
	var halfBarPulse: float = float(r.get("halfBarPulse", 0.0))
	var barWave: float = float(r.get("barWave", 0.5))
	var avEnergy: float = float(r.get("avEnergy", voice))
	var vocalEnv: float = float(r.get("vocalEnv", voice))
	var loveBeat: float = loveTripleBeatAt(time)

	var visualTheme: Dictionary = artDirectionAt(time)
	var look: Dictionary = mvDirection.lookState(time)
	var depWin: float = smoothstep(110.88, 111.04, time) * (1.0 - smoothstep(118.26, 118.42, time))
	var depDrop: float = 0.0
	if depWin > 0.0001:
		var depSteps: float = 0.0
		for leftT: float in [111.922, 112.873, 113.821, 114.729, 115.677, 116.665]:
			depSteps += smoothstep(leftT - 0.04, leftT + 0.08, time)
		depDrop = clampf(depSteps / 6.0, 0.0, 1.0)
	var coldSolitude: float = smoothstep(192.34, 192.44, time) * (1.0 - smoothstep(205.80, 206.30, time))
	var coldSnapWindow: bool = time >= 192.30 and time <= 192.75
	var background: Color = visualTheme["background"]
	if look.has("background"):
		background = background.lerp(look["background"], float(look["backgroundWeight"]))
	if coldSolitude > 0.0001:
		background = background.lerp(Color("070d1e"), coldSolitude)
	var floorColor: Color = visualTheme["floor"]
	if look.has("floor"):
		floorColor = floorColor.lerp(look["floor"], float(look["floorWeight"]))

	var bgLerp: float = 1.0 if lerpFactor >= 0.99 else (maxf(lerpFactor, 0.72) if coldSnapWindow else (maxf(lerpFactor, 0.42) if depWin > 0.0001 else lerpFactor))
	environment.background_color = environment.background_color.lerp(background, bgLerp)
	var curBg: Color = environment.background_color
	var isPaperStage: bool = curBg.get_luminance() > 0.52

	# Clamp bright paper surfaces slightly below HDR glow threshold so white paper stays crisp and never blows out
	var horizonCol: Color = Color(minf(curBg.r, 0.92), minf(curBg.g, 0.92), minf(curBg.b, 0.92)) if isPaperStage else curBg.lightened(0.05)
	var zenithCol: Color = curBg.darkened(0.06) if isPaperStage else curBg.darkened(0.32).lerp(Color("091426"), 0.28)
	var nadirCol: Color = curBg.darkened(0.16) if isPaperStage else curBg.darkened(0.62)
	var gardenLight: float = smoothstep(74.0, 75.4, time) * (1.0 - smoothstep(96.5, 99.0, time))
	horizonCol = horizonCol.lerp(Color("c0d7c9"), gardenLight * 0.92)
	nadirCol = nadirCol.lerp(Color("487b83"), gardenLight * 0.95)
	if coldSolitude > 0.0001:
		horizonCol = horizonCol.lerp(Color("0d1c38"), coldSolitude)
		zenithCol = zenithCol.lerp(Color("050a18"), coldSolitude)
		nadirCol = nadirCol.lerp(Color("040814"), coldSolitude)
	var accentCol: Color = visualTheme["accent"]
	var inkCol: Color = visualTheme["ink"]

	var execPowerOff: float = clampf(maxf(completePowerOff, smoothstep(205.96, 206.60, time)), 0.0, 1.0)
	var countShade: float = smoothstep(158.38, 158.98, time) * (1.0 - smoothstep(161.74, 162.03, time))
	var blindShade: float = smoothstep(47.82, 48.38, time) * (1.0 - smoothstep(49.61, 50.41, time))
	var nightShade: float = maxf(countShade, blindShade * 0.83)
	var baseSkyExposure: float = lerpf(0.90 if isPaperStage else 0.98, 0.025, nightShade)
	if depWin > 0.0001:
		baseSkyExposure = lerpf(baseSkyExposure, lerpf(0.96, 0.36, depDrop), depWin)
	if execPowerOff > 0.0001:
		baseSkyExposure = lerpf(baseSkyExposure, 0.012, execPowerOff)

	# Official Dancing Line camera-relative depth fog (exact MVSky horizon match, fog_depth_begin >= camDist + 2.0m across all 212s)
	var pwFog: float = portraitBlendWeight()
	var narrowScaleFog: float = extraNarrowPortraitScale()
	var camDist: float = clampf(camera.global_position.distance_to(player.global_position), 8.0, 56.0 * narrowScaleFog)
	var narrowFogDelta: float = maxf(0.0, cameraOffset.length() * (1.0 - 1.0 / narrowScaleFog)) if narrowScaleFog > 1.0001 else 0.0
	var fogProfile: Dictionary = computeChapterFogProfile(time, depWin, depDrop, execPowerOff)
	var targetFogBegin: float = camDist + float(fogProfile["beginAhead"]) + 2.0 * pwFog
	var targetFogEnd: float = camDist + float(fogProfile["endAhead"]) + 4.0 * pwFog
	var targetFogCurve: float = float(fogProfile["curve"])
	var targetSkyAffect: float = float(fogProfile["skyAffect"])
	var targetHorizonBlend: float = float(fogProfile["horizonBlend"])

	# MVDirection atmosphereState contract (includes C4_ORBIT fog expansion +10m/+34m so 40m outer monoliths stay razor sharp; strictly neutral in Zone A/B)
	var atmo: Dictionary = mvDirection.call("atmosphereState", time, r) if mvDirection != null and mvDirection.has_method("atmosphereState") else {}
	if not atmo.is_empty():
		targetFogBegin += float(atmo.get("fogBeginDelta", 0.0))
		targetFogEnd += float(atmo.get("fogEndDelta", 0.0))

	# Locked Benchmark Zone A: "blind my vision" (48.05-51.35s) applied last to preserve exact benchmark sightline
	var blindFog: float = smoothstep(48.05, 48.55, time) * (1.0 - smoothstep(50.35, 51.35, time))
	if blindFog > 0.0001:
		var blindBegin: float = camDist + 3.2
		var blindEnd: float = maxf(blindBegin + 8.8, minf(camDist + 13.2, 44.4 + narrowFogDelta))
		targetFogBegin = lerpf(targetFogBegin, blindBegin, blindFog)
		targetFogEnd = lerpf(targetFogEnd, blindEnd, blindFog)
		targetFogCurve = lerpf(targetFogCurve, 1.0, blindFog)
		targetSkyAffect = lerpf(targetSkyAffect, 0.04, blindFog)
		targetHorizonBlend = lerpf(targetHorizonBlend, 0.04, blindFog)

	targetFogBegin = maxf(targetFogBegin, camDist + 2.0)
	targetFogEnd = maxf(targetFogEnd, targetFogBegin + 8.8)
	var targetFogColor: Color = computeMatchedSkyFogColor(time, horizonCol, nadirCol, baseSkyExposure)
	var fogLerp: float = 1.0 if lerpFactor >= 0.99 else (maxf(lerpFactor, 0.72) if coldSnapWindow else maxf(lerpFactor, 0.36))
	environment.fog_aerial_perspective = 0.0
	environment.fog_light_color = environment.fog_light_color.lerp(targetFogColor, fogLerp)
	environment.fog_depth_begin = maxf(lerpf(environment.fog_depth_begin, targetFogBegin, fogLerp), camDist + 2.0)
	environment.fog_depth_end = maxf(lerpf(environment.fog_depth_end, targetFogEnd, fogLerp), environment.fog_depth_begin + 8.8)
	environment.fog_depth_curve = lerpf(environment.fog_depth_curve, targetFogCurve, fogLerp)
	environment.fog_sky_affect = lerpf(environment.fog_sky_affect, targetSkyAffect, fogLerp)

	# Per-chapter DirectionalLight3D choreography (100% songTime deterministic + preserves 93.40-97.80s AM->PM 146 deg sweep)
	var keyLight: DirectionalLight3D = $BasicOBJ_Group/DirectionalLight3D
	if keyLight:
		var lightRot: Vector3 = Vector3(-50.0, -34.0, 0.0)
		var lightCol: Color = Color("fff4e0")
		var lightEnergy: float = 1.05
		if introActive or time < 0.229:
			lightRot = Vector3(-48.0, -38.0, 0.0)
			lightCol = Color("88b8d4")
			lightEnergy = 0.68
		elif time < 2.20:
			var bootU: float = smoothstep(0.229, 1.81, time)
			lightRot = Vector3(-48.0, -38.0, 0.0).lerp(Vector3(-50.0, -34.0, 0.0), bootU)
			lightCol = Color("88b8d4").lerp(Color("eef9ff"), bootU)
			lightEnergy = lerpf(0.68, 1.08, bootU)
		elif time < 14.05:
			lightRot = Vector3(-50.0, -34.0, 0.0)
			lightCol = Color("e8f8ff")
			lightEnergy = 1.06 + beatPulse * 0.07
		elif time < 29.80:
			var c1U: float = smoothstep(14.05, 17.50, time) * (1.0 - smoothstep(27.80, 29.80, time))
			lightRot = Vector3(-50.0, -34.0, 0.0).lerp(Vector3(-48.0, -18.0, 0.0), c1U)
			lightCol = Color("e8f8ff").lerp(Color("d6eeff"), c1U)
			lightEnergy = 1.04 + halfBarPulse * 0.10
		elif time < 37.30:
			var c2U: float = smoothstep(29.80, 31.20, time) * (1.0 - smoothstep(36.80, 37.30, time))
			lightRot = Vector3(-50.0, -34.0, 0.0).lerp(Vector3(-64.0, -34.0, 0.0), c2U)
			lightCol = Color("eef6ff")
			lightEnergy = 1.12
		elif time < 44.52:
			var limAlarm: float = smoothstep(43.56, 43.65, time) * (1.0 - smoothstep(44.20, 44.52, time))
			lightRot = Vector3(-50.0, -34.0, 0.0)
			lightCol = Color("fff4e0").lerp(Color("ff7484"), limAlarm)
			lightEnergy = lerpf(1.05, 1.18, limAlarm)
		elif time < 55.60:
			# Locked Benchmark Zone A
			lightRot = Vector3(-50.0, -34.0, 0.0)
			lightCol = Color("fff4e0")
			lightEnergy = 1.05
		elif time < 74.12:
			var uniteU: float = smoothstep(55.60, 57.20, time) * (1.0 - smoothstep(73.10, 74.12, time))
			# T03 (69.41-69.59s): razor-sharp 0.15s crimson foreshadowing pulse (zero prolonged red wash)
			var exec1Flash: float = smoothstep(69.40, 69.44, time) * (1.0 - smoothstep(69.54, 69.60, time))
			lightRot = Vector3(-50.0, -34.0, 0.0).lerp(Vector3(-44.0, -48.0, 0.0), uniteU)
			lightCol = Color("fff4e0").lerp(Color("ffdfb0"), uniteU).lerp(Color("ff6474"), exec1Flash * 0.36)
			lightEnergy = lerpf(1.05, 1.16 + avEnergy * 0.08, uniteU) + exec1Flash * 0.06
		elif time < 103.60:
			var gardenRot: Vector3 = Vector3(-44.0, -42.0, 0.0)
			var gardenCol: Color = Color("fff5dc")
			var existBoost: float = smoothstep(87.60, 88.20, time) * (1.0 - smoothstep(88.65, 89.25, time))
			var gardenEnergy: float = 1.14 + existBoost * 0.14
			var amPmEnv: float = smoothstep(93.40, 94.05, time) * (1.0 - smoothstep(96.40, 97.80, time))
			if amPmEnv > 0.0001:
				var pmSweep: float = smoothstep(94.136, 95.650, time)
				var amRot: Vector3 = Vector3(-56.0, -78.0, 0.0)
				var pmRot: Vector3 = Vector3(-28.0, 68.0, 0.0)
				var sunRot: Vector3 = amRot.lerp(pmRot, pmSweep)
				var sunCol: Color = Color("fff0c4").lerp(Color("b8ccf8"), pmSweep)
				var sunEnergy: float = lerpf(1.16, 0.88, pmSweep)
				lightRot = gardenRot.lerp(sunRot, amPmEnv)
				lightCol = gardenCol.lerp(sunCol, amPmEnv)
				lightEnergy = lerpf(gardenEnergy, sunEnergy, amPmEnv)
			else:
				lightRot = gardenRot
				lightCol = gardenCol
				lightEnergy = gardenEnergy
		elif time < 110.96:
			lightRot = Vector3(-50.0, -34.0, 0.0)
			lightCol = Color("d8f0ff").lerp(Color("ffe6b8"), vocalEnv * 0.65)
			lightEnergy = 1.02 + vocalEnv * 0.14
		elif time < 131.29:
			# T04 (110.96-118.32s): crisp 6-step power-down synced to "You have left x6" (energy 1.04 -> 0.48 >= 0.45 floor)
			var isoLightU: float = smoothstep(118.20, 119.20, time) * (1.0 - smoothstep(123.80, 125.50, time))
			var disFlash: float = smoothstep(124.25, 124.80, time) * (1.0 - smoothstep(125.60, 126.10, time))
			var baseIsoRot: Vector3 = Vector3(-50.0, -34.0, 0.0).lerp(Vector3(-72.0, -20.0, 0.0), isoLightU)
			var baseIsoCol: Color = Color("e8edf4").lerp(Color("c6d7ea"), isoLightU * 0.65).lerp(Color("ff4558"), disFlash)
			var baseIsoEnergy: float = lerpf(1.04, 0.90, isoLightU) + disFlash * 0.18
			if depWin > 0.0001:
				var depLightRot: Vector3 = Vector3(-50.0, -34.0, 0.0).lerp(Vector3(-72.0, -20.0, 0.0), 0.35 + 0.65 * depDrop)
				var depLightCol: Color = Color("eef4fa").lerp(Color("8db0d8"), depDrop * 2.0) if depDrop < 0.5 else Color("8db0d8").lerp(Color("5a7fb8"), (depDrop - 0.5) * 2.0)
				var depLightEnergy: float = lerpf(1.04, 0.48, depDrop)
				lightRot = baseIsoRot.lerp(depLightRot, depWin)
				lightCol = baseIsoCol.lerp(depLightCol, depWin)
				lightEnergy = lerpf(baseIsoEnergy, depLightEnergy, depWin)
			else:
				lightRot = baseIsoRot
				lightCol = baseIsoCol
				lightEnergy = baseIsoEnergy
		elif time < 147.80:
			var warmToRed: float = smoothstep(145.60, 147.80, time)
			lightRot = Vector3(-46.0, -26.0, 0.0)
			lightCol = Color("c4dcff").lerp(Color("ff8492"), warmToRed)
			lightEnergy = 1.02 + halfBarPulse * 0.12
		elif time < 159.01:
			var esc: float = smoothstep(147.80, 158.80, time)
			lightRot = Vector3(-46.0, -26.0, 0.0).lerp(Vector3(-38.0, -30.0, 0.0), esc)
			lightCol = Color("c4dcff").lerp(Color("ff6878"), esc)
			lightEnergy = lerpf(1.02, 1.14, esc) + halfBarPulse * 0.22
		elif time < 162.72:
			# Locked Benchmark Zone B
			lightRot = Vector3(-50.0, -34.0, 0.0)
			lightCol = Color("fff4e0")
			lightEnergy = 1.08
		elif time < 176.20:
			lightRot = Vector3(-52.0, -34.0, 0.0)
			lightCol = Color("f8fbff")
			lightEnergy = 1.12
		elif time < 184.83:
			var nightU: float = smoothstep(176.20, 177.20, time)
			lightRot = Vector3(-52.0, -34.0, 0.0).lerp(Vector3(-46.0, -40.0, 0.0), nightU)
			lightCol = Color("f8fbff").lerp(Color("c8b8ff"), nightU)
			lightEnergy = lerpf(1.12, 0.96, nightU)
		elif time < 192.34:
			lightRot = Vector3(-44.0, -36.0, 0.0)
			lightCol = Color("ffd4c4")
			lightEnergy = 1.16 + loveBeat * 0.16
		elif time < 207.20:
			var coldCutLight: float = smoothstep(192.34, 192.44, time)
			var downU: float = smoothstep(192.44, 205.50, time)
			var execCutLight: float = clampf(maxf(completePowerOff, smoothstep(205.96, 206.60, time)), 0.0, 1.0)
			var cutFlash: float = exp(-pow((execCutLight - 0.10) / 0.09, 2.0)) * smoothstep(0.0, 0.015, execCutLight)
			lightRot = Vector3(-44.0, -36.0, 0.0).lerp(Vector3(-52.0, -28.0, 0.0), clampf(coldCutLight * 0.45 + downU * 0.55, 0.0, 1.0))
			lightCol = Color("ffd4c4").lerp(Color("7eb4e8"), coldCutLight).lerp(Color("6898d4"), downU * 0.35).lerp(Color("ff6a7e"), cutFlash * 0.72)
			lightEnergy = lerpf(lerpf(1.12, lerpf(0.84, 0.72, downU), coldCutLight), 0.04, execCutLight) + cutFlash * 0.34
		else:
			lightRot = Vector3(-52.0, -28.0, 0.0)
			lightCol = Color("6a84a8")
			lightEnergy = 0.04
		if not keyLight.rotation_degrees.is_equal_approx(lightRot):
			keyLight.rotation_degrees = lightRot
		keyLight.light_color = lightCol
		keyLight.light_energy = lightEnergy

	var targetAmbient: Color = Color("c0cfe1") if isPaperStage else Color("93adda").lerp(accentCol, 0.16)
	var targetAmbientEnergy: float = 0.50 if isPaperStage else 0.57
	var targetGlowIntensity: float = 0.105 if isPaperStage else 0.39
	var targetGlowThreshold: float = 0.95 if isPaperStage else 0.80
	var targetExposure: float = 0.87 if isPaperStage else 0.99
	if depWin > 0.0001:
		var depAmbCol: Color = Color("c6d4e4").lerp(Color("5a7394"), depDrop * 2.0) if depDrop < 0.5 else Color("5a7394").lerp(Color("1c2944"), (depDrop - 0.5) * 2.0)
		targetAmbient = targetAmbient.lerp(depAmbCol, depWin)
		targetAmbientEnergy = lerpf(targetAmbientEnergy, lerpf(0.58, 0.15, depDrop), depWin)
		targetGlowIntensity = lerpf(targetGlowIntensity, lerpf(0.14, 0.34, depDrop), depWin)
		targetGlowThreshold = lerpf(targetGlowThreshold, lerpf(0.92, 0.76, depDrop), depWin)
		targetExposure = lerpf(targetExposure, lerpf(0.95, 0.78, depDrop), depWin)
	if coldSolitude > 0.0001:
		targetAmbient = targetAmbient.lerp(Color("3b5d8c"), coldSolitude)
		targetAmbientEnergy = lerpf(targetAmbientEnergy, 0.44, coldSolitude)
	if execPowerOff > 0.0001:
		targetAmbient = targetAmbient.lerp(Color("0a0d16"), execPowerOff)
		targetAmbientEnergy = lerpf(targetAmbientEnergy, 0.04, execPowerOff)
		targetGlowIntensity = lerpf(targetGlowIntensity, 0.46, execPowerOff)
		targetGlowThreshold = lerpf(targetGlowThreshold, 0.74, execPowerOff)
		targetExposure = lerpf(targetExposure, 0.48, execPowerOff)
	var powerLerp: float = maxf(bgLerp, 0.72) if coldSnapWindow else (maxf(bgLerp, 0.42) if execPowerOff > 0.0001 else bgLerp)
	environment.ambient_light_color = environment.ambient_light_color.lerp(targetAmbient, powerLerp)
	environment.ambient_light_energy = lerpf(environment.ambient_light_energy, targetAmbientEnergy, powerLerp)
	environment.glow_intensity = lerpf(environment.glow_intensity, targetGlowIntensity, powerLerp)
	environment.glow_hdr_threshold = lerpf(environment.glow_hdr_threshold, targetGlowThreshold, powerLerp)
	environment.tonemap_exposure = lerpf(environment.tonemap_exposure, targetExposure, powerLerp)

	if skyMaterial:
		var gridStr: float = 0.014 if isPaperStage else (0.036 + beatPulse * 0.016)
		if introActive or time < 0.229:
			gridStr = 0.008
		elif time >= 5.8 and time <= 14.05:
			var termPulse: float = maxf(exp(-pow((time - 6.48) / 0.45, 2.0)), maxf(exp(-pow((time - 10.20) / 0.45, 2.0)), exp(-pow((time - 14.04) / 0.55, 2.0))))
			gridStr = 0.036 + termPulse * 0.059
		elif time >= 29.8 and time <= 44.5:
			gridStr = 0.085
		elif time >= 207.0:
			gridStr = lerpf(0.036, 0.072, smoothstep(207.0, 209.4, time))
		var skySunAzimuth: float = -1.1
		var skySunElevation: float = 0.40
		var skySunStrength: float = 0.0
		if time >= 74.0 and time <= 98.2:
			var gardenSunEnv: float = smoothstep(74.0, 75.5, time) * (1.0 - smoothstep(96.6, 98.2, time))
			var amPmSkyEnv: float = smoothstep(93.40, 94.05, time) * (1.0 - smoothstep(96.40, 97.80, time))
			var pmSkySweep: float = smoothstep(94.136, 95.650, time)
			skySunAzimuth = lerpf(-1.10, lerpf(-1.35, 1.35, pmSkySweep), amPmSkyEnv)
			skySunElevation = lerpf(0.42, lerpf(0.56, 0.14, pmSkySweep), amPmSkyEnv)
			skySunStrength = lerpf(0.40 * gardenSunEnv, 0.88, amPmSkyEnv)

		var skyAurora: float = 0.0
		if time >= 176.2 and time <= 207.0:
			var nightEnter: float = smoothstep(176.2, 177.5, time)
			var lovePeak: float = smoothstep(184.5, 186.5, time) * (1.0 - smoothstep(192.34, 192.44, time))
			var nightBase: float = lerpf(0.45, 0.22, coldSolitude)
			var shutFade: float = (1.0 - smoothstep(204.2, 206.08, time)) * (1.0 - execPowerOff)
			skyAurora = clampf((nightBase * nightEnter + 0.47 * lovePeak + loveBeat * 0.08) * shutFade, 0.0, 1.0)

		var skyPulseRing: float = 0.0
		if time >= 0.22 and time <= 2.60:
			skyPulseRing = 0.85 * smoothstep(0.22, 0.55, time) * (1.0 - smoothstep(1.65, 2.60, time))
		elif time >= 14.05 and time <= 28.8:
			skyPulseRing = 0.45 * (0.45 + 0.55 * halfBarPulse)
		elif time >= 133.2 and time < 147.8:
			skyPulseRing = 0.36 * (0.40 + 0.60 * halfBarPulse)
		elif time >= 147.8 and time <= 159.0:
			var escRing: float = smoothstep(147.8, 158.8, time)
			skyPulseRing = lerpf(0.24, 1.0, escRing) * (0.55 + 0.45 * halfBarPulse)

		var skyVoidCrack: float = 0.0
		if time >= 69.39 and time <= 69.62:
			# T03 (69.41-69.59s): 6-frame sky glitch crack on Chorus 1 "run the EXECUTION"
			skyVoidCrack = 0.72 * smoothstep(69.39, 69.44, time) * (1.0 - smoothstep(69.54, 69.61, time))
		elif time >= 124.2 and time <= 126.0:
			skyVoidCrack = 0.65 * smoothstep(124.2, 124.7, time) * (1.0 - smoothstep(125.4, 126.0, time))
		elif time >= 162.72 and time <= 176.8:
			var execCrack: float = maxf(exp(-pow((time - 164.785) / 0.35, 2.0)), maxf(exp(-pow((time - 169.225) / 0.35, 2.0)), exp(-pow((time - 172.882) / 0.35, 2.0))))
			var riftCrack: float = smoothstep(175.4, 176.1, time) * (1.0 - smoothstep(176.4, 176.8, time))
			skyVoidCrack = clampf(0.14 + execCrack * 0.74 + riftCrack * 0.82, 0.0, 1.0)

		var skyGridColor: Color = accentCol
		if time >= 41.5 and time <= 44.5:
			skyGridColor = accentCol.lerp(Color("e62e42"), smoothstep(41.5, 43.6, time))
		skyMaterial.set_shader_parameter("zenithColor", zenithCol)
		skyMaterial.set_shader_parameter("horizonColor", horizonCol)
		skyMaterial.set_shader_parameter("nadirColor", nadirCol)
		skyMaterial.set_shader_parameter("gridColor", skyGridColor)
		skyMaterial.set_shader_parameter("gridStrength", gridStr * (1.0 - execPowerOff))
		skyMaterial.set_shader_parameter("skyExposure", baseSkyExposure)
		skyMaterial.set_shader_parameter("fogHorizonColor", environment.fog_light_color)
		skyMaterial.set_shader_parameter("fogHorizonBlend", targetHorizonBlend)
		skyMaterial.set_shader_parameter("songTime", time)
		skyMaterial.set_shader_parameter("beatPulse", beatPulse)
		skyMaterial.set_shader_parameter("vocalEnv", vocalEnv)
		skyMaterial.set_shader_parameter("sunAzimuth", skySunAzimuth)
		skyMaterial.set_shader_parameter("sunElevation", skySunElevation)
		skyMaterial.set_shader_parameter("sunStrength", skySunStrength)
		skyMaterial.set_shader_parameter("auroraStrength", skyAurora)
		skyMaterial.set_shader_parameter("pulseRingStrength", skyPulseRing)
		skyMaterial.set_shader_parameter("voidCrackStrength", skyVoidCrack)

	var safeFloor: Color = floorColor.darkened(0.05) if floorColor.get_luminance() > 0.86 else floorColor
	if not isPaperStage and safeFloor.v < 0.24:
		safeFloor = Color.from_hsv(safeFloor.h, safeFloor.s, 0.24, safeFloor.a)
	currentFloorColor = currentFloorColor.lerp(safeFloor, lerpFactor)
	var narrowW: float = narrowZoneWeight(time)
	if roadMaterial:
		roadMaterial.set_shader_parameter("u_song_time", time)
		roadMaterial.set_shader_parameter("u_beat_pulse", beatPulse)
		roadMaterial.set_shader_parameter("u_half_bar_pulse", halfBarPulse)
		roadMaterial.set_shader_parameter("u_vocal_env", vocalEnv)
		roadMaterial.set_shader_parameter("u_floor_color", currentFloorColor)
		roadMaterial.set_shader_parameter("u_accent_color", accentCol)
		roadMaterial.set_shader_parameter("u_ink_color", inkCol)
		roadMaterial.set_shader_parameter("u_narrow_weight", narrowW)
	if introRoadMaterial:
		introRoadMaterial.albedo_color = currentFloorColor
	if plazaMaterial:
		plazaMaterial.set_shader_parameter("floorTint", currentFloorColor)
		plazaMaterial.set_shader_parameter("trimTint", accentCol)
		plazaMaterial.set_shader_parameter("beat", beatPulse)
		plazaMaterial.set_shader_parameter("songTime", time)
	if rimCopingMaterial:
		var copingTarget: Color = accentCol.lerp(inkCol, 0.18)
		if narrowW > 0.001:
			copingTarget = copingTarget.lerp(Color("ff223a"), narrowW * 0.92)
		var voidCrystalPulse: float = 0.0
		if time >= 162.72 and time <= 175.85:
			voidCrystalPulse = beatPulse * 0.45
			copingTarget = copingTarget.lerp(Color("e61e32"), 0.55 + voidCrystalPulse * 0.35)
		rimCopingMaterial.albedo_color = rimCopingMaterial.albedo_color.lerp(copingTarget, lerpFactor)
		rimCopingMaterial.emission = rimCopingMaterial.albedo_color
		var shutDim: float = (1.0 - smoothstep(193.5, 205.5, time) * 0.42) * (1.0 - execPowerOff * 0.94)
		var baseCopingEmission: float = (0.24 + voidCrystalPulse * 0.55) if isPaperStage else ((0.58 + avEnergy * 0.28) * shutDim)
		if narrowW > 0.001:
			baseCopingEmission = lerpf(baseCopingEmission, 1.15 + beatPulse * 0.45, narrowW)
		if introActive or time < 0.229:
			rimCopingMaterial.emission_energy_multiplier = 0.08
		elif time < 2.45:
			var powerRise: float = smoothstep(0.229, 1.18, time)
			var powerSettle: float = smoothstep(1.55, 2.45, time)
			var surgeEmission: float = lerpf(0.08, 1.38, powerRise)
			rimCopingMaterial.emission_energy_multiplier = lerpf(surgeEmission, baseCopingEmission, powerSettle)
		else:
			rimCopingMaterial.emission_energy_multiplier = baseCopingEmission
	if execIslandBorderMaterial:
		var borderPulse: float = 0.96 + 0.18 * halfBarPulse + 0.08 * beatPulse
		execIslandBorderMaterial.albedo_color = Color(borderPulse, borderPulse, borderPulse, 1.0)
	if milestoneMaterial:
		milestoneMaterial.albedo_color = milestoneMaterial.albedo_color.lerp(inkCol, lerpFactor)
		milestoneMaterial.emission = milestoneMaterial.albedo_color
		milestoneMaterial.emission_energy_multiplier = 0.06 if isPaperStage else 0.28

	# Ch.01A "Fill in my data parameters / INITIALIZATION" (7.56-11.20s):
	# Smoothly invert player line & tail to deep obsidian black #141922 + subtle cyan rim so contrast >= 4.5:1 on porcelain-white road
	var lineColor: Color = visualTheme["line"]
	var fillWhiteInvert: float = smoothstep(7.42, 7.64, time) * (1.0 - smoothstep(11.12, 11.34, time))
	if fillWhiteInvert > 0.001:
		lineColor = lineColor.lerp(Color("141922"), fillWhiteInvert)
	if (time >= 29.42 and time < 37.22) or (time >= 51.7 and time < 57.36) or (time >= 88.66 and time < 94.78):
		lineColor = Color("102944")
		if time >= 37.14 and time < 37.22:
			lineColor = Color("102944").lerp(Color("ffedae"), smoothstep(37.14, 37.30, time))
	elif time >= 37.22 and time < 44.52:
		lineColor = Color("102944").lerp(Color("ffedae"), smoothstep(37.14, 37.30, time)) if time < 37.30 else Color("ffedae")
	elif (time >= 94.78 and time < 103.5) or (time >= 118.32 and time < 147.62):
		lineColor = Color("ffedae")
	elif time >= 109.98 and time < 118.32:
		if depDrop < 0.5:
			lineColor = Color("a31540").lerp(Color("f53b68"), depDrop * 2.0)
		else:
			lineColor = Color("f53b68").lerp(Color("ff809c"), (depDrop - 0.5) * 2.0)
	elif time >= 162.72 and time < 172.0:
		lineColor = Color("a31540")
	elif time >= 177.10 and time < 192.36:
		if time < 188.66:
			# Deep fountain-pen navy ink across all 6 cream draft-paper study sheets (177.18-188.66s, >=10:1 contrast!)
			var draftInkIn: float = smoothstep(177.10, 177.26, time)
			lineColor = Color("f6d8a8").lerp(Color("18203c"), draftInkIn)
		else:
			# Snap cleanly back to luminous cream-white pearl midair on F6 entering the Marble Freedom Door (Island 7..9)
			var doorWhiteIn: float = smoothstep(188.66, 188.86, time)
			var lovePearl: float = smoothstep(189.00, 191.50, time)
			var doorCol: Color = Color("fff8ee").lerp(Color("ffb8cc"), lovePearl)
			lineColor = Color("18203c").lerp(doorCol, doorWhiteIn)
	elif time >= 192.36 and time < 205.16:
		var coldLineSnap: float = smoothstep(192.36, 192.46, time)
		lineColor = Color("ffb8cc").lerp(Color("cceeff"), coldLineSnap)
	elif time >= 205.16:
		lineColor = Color("d6f2ff")
	elif time >= 147.62 and time < 158.55:
		var cardLineIn: float = smoothstep(147.62, 147.84, time)
		var cardLineBack: float = smoothstep(157.95, 158.48, time)
		lineColor = Color("ffedae").lerp(Color("16233d"), cardLineIn).lerp(lineColor, cardLineBack)
	var darkInkLine: bool = lineColor.get_luminance() < 0.28
	var cardLineTransition: bool = (time >= 37.12 and time < 37.38) or (time >= 147.58 and time < 147.96) or (time >= 177.08 and time < 177.32) or (time >= 188.64 and time < 188.94) or coldSnapWindow
	var lineLerp: float = 1.0 if lerpFactor >= 0.99 else (maxf(lerpFactor, 0.68) if coldSnapWindow else (maxf(lerpFactor, 0.48) if (fillWhiteInvert > 0.001 or depWin > 0.0001 or cardLineTransition) else lerpFactor))
	headMaterial.albedo_color = headMaterial.albedo_color.lerp(lineColor, lineLerp)
	if fillWhiteInvert > 0.001:
		headMaterial.emission = headMaterial.albedo_color.lerp(Color("39d6e4"), 0.28 * fillWhiteInvert)
		headMaterial.emission_energy_multiplier = lerpf(0.18, 0.14, fillWhiteInvert)
	elif time >= 109.98 and time < 118.32:
		headMaterial.emission = headMaterial.albedo_color
		headMaterial.emission_energy_multiplier = lerpf(0.14, 1.48, depDrop) + avEnergy * 0.12 * depDrop
	elif time >= 147.62 and time < 147.88:
		var cardEmitFade: float = smoothstep(147.62, 147.84, time)
		headMaterial.emission = headMaterial.albedo_color
		headMaterial.emission_energy_multiplier = lerpf(0.87 + avEnergy * 0.15, 0.08, cardEmitFade)
	else:
		headMaterial.emission = headMaterial.albedo_color
		var linePowerFade: float = 1.0 - smoothstep(0.42, 0.95, execPowerOff) * 0.85
		headMaterial.emission_energy_multiplier = (0.08 if darkInkLine else ((0.31 if isPaperStage else 0.87) + avEnergy * 0.15)) * linePowerFade
	if playerLight:
		var pLightColor: Color = Color("39d6e4") if fillWhiteInvert > 0.25 else (accentCol if darkInkLine else lineColor)
		var pLightRange: float = 3.6 + avEnergy * 1.6
		var pLightEnergy: float = (0.28 + avEnergy * 0.10) if isPaperStage else (0.66 + avEnergy * 0.28)
		if introActive or time < 0.229:
			pLightRange = 3.2
			pLightEnergy = 0.35
		elif time < 2.10:
			var pBootU: float = smoothstep(0.229, 1.55, time) * (1.0 - smoothstep(1.70, 2.10, time) * 0.35)
			pLightRange = lerpf(3.4, 5.4, pBootU)
			pLightEnergy = lerpf(0.35, 1.15, pBootU)
		elif fillWhiteInvert > 0.25:
			pLightRange = 4.2
			pLightEnergy = 0.48
		elif time >= 43.56 and time <= 44.52:
			pLightColor = Color("ff3a4d")
			pLightRange = 5.2
			pLightEnergy = 1.05
		elif time >= 110.96 and time < 118.32:
			pLightColor = Color("ff4d72").lerp(Color("ff8ca6"), depDrop)
			pLightRange = lerpf(3.4, 5.2, depDrop)
			pLightEnergy = lerpf(0.32, 0.96, depDrop)
		elif time >= 176.8 and time <= 188.66:
			pLightColor = Color("f5dec0")
			pLightRange = 4.2 + barWave * 0.3
			pLightEnergy = 0.26 + avEnergy * 0.08
		elif time >= 192.36 and time < 205.16:
			pLightColor = Color("7ed4ff")
			pLightRange = 4.6
			pLightEnergy = 0.62
		elif loveBeat > 0.001:
			pLightColor = Color("ff7894").lerp(Color("ffe2b0"), 0.45)
			pLightRange = 5.4 + loveBeat * 1.4
			pLightEnergy = 0.88 + loveBeat * 0.42
		playerLight.light_color = pLightColor
		playerLight.omni_range = clampf(pLightRange, 3.2, 6.8)
		playerLight.light_energy = pLightEnergy * (1.0 - smoothstep(0.22, 0.85, execPowerOff))
	if is_instance_valid(mvGameplay) and mvGameplay.has_method("setPowerOff"):
		mvGameplay.call("setPowerOff", execPowerOff)

	if worldArt and worldArt.has_method("syncViaductColors"):
		worldArt.call("syncViaductColors", currentFloorColor, accentCol, inkCol, avEnergy)

func jumpArcCameraMod(time: float, curatedWeight: float) -> Dictionary:
	var fovDelta: float = 0.0
	var heightDelta: float = 0.0
	var lookYDelta: float = 0.0
	for ev: Dictionary in airborneEvents:
		var evStart: float = float(ev["start"])
		var evEnd: float = float(ev["end"])
		var evKind: String = str(ev["kind"])
		var dy: float = float(ev["endY"]) - float(ev["startY"])
		if evKind == "drop":
			if time < evStart - 0.78 or time > evEnd + 0.55:
				continue
			# Pre-drop 0.45s preview tilt reveals the lower landing platform before leaving the cliff
			var dropEnv: float = smoothstep(evStart - 0.74, evStart - 0.36, time) * (1.0 - smoothstep(evEnd - 0.08, evEnd + 0.45, time))
			if str(ev["id"]) == "E05":
				fovDelta += 3.8 * dropEnv
				heightDelta += 2.35 * dropEnv
				lookYDelta += -4.60 * dropEnv
			else:
				fovDelta += 2.6 * dropEnv
				heightDelta += 1.85 * dropEnv
				lookYDelta += clampf(dy * 0.48, -3.8, -1.5) * dropEnv
		elif evKind == "island_hop" or evKind == "pillar_hop" or evKind == "alone_hop":
			# Locked steady framing during EXECUTION x12 floating islands, Faded pillars & Alone finale archipelago: zero vertical camera bounce
			continue
		elif evKind == "micro_hop":
			if time < evStart - 0.14 or time > evEnd + 0.22:
				continue
			var hopEnv: float = smoothstep(evStart - 0.10, evStart + 0.07, time) * (1.0 - smoothstep(evEnd - 0.05, evEnd + 0.18, time))
			fovDelta += 1.2 * hopEnv
			heightDelta += 0.35 * hopEnv
		elif evKind == "ascent":
			if time < evStart - 0.22 or time > evEnd + 0.35:
				continue
			var ascEnv: float = smoothstep(evStart - 0.18, evStart + 0.16, time) * (1.0 - smoothstep(evEnd - 0.10, evEnd + 0.30, time))
			fovDelta += 3.0 * ascEnv
			heightDelta += 0.85 * ascEnv
			lookYDelta += 0.55 * ascEnv
		elif str(ev["id"]) == "E11":
			# Cloud-cruise flight (144.22..146.82s) landing smoothly onto the 146.73..147.80s straight observation runway
			if time < evStart - 0.50 or time > evEnd + 0.70:
				continue
			var cruiseEnv: float = smoothstep(evStart - 0.42, evStart + 0.48, time) * (1.0 - smoothstep(evEnd - 0.28, evEnd + 0.58, time))
			var divePhase: float = smoothstep(evStart + 1.20, evEnd - 0.12, time) * (1.0 - smoothstep(evEnd - 0.06, evEnd + 0.55, time))
			fovDelta += 4.2 * cruiseEnv
			heightDelta += lerpf(0.55, 1.65, divePhase) * cruiseEnv
			lookYDelta += lerpf(1.25, -1.35, divePhase) * cruiseEnv
		else:
			if time < evStart - 0.35 or time > evEnd + 0.45:
				continue
			var soarEnv: float = smoothstep(evStart - 0.28, evStart + 0.24, time) * (1.0 - smoothstep(evEnd - 0.16, evEnd + 0.40, time))
			if curatedWeight > 0.35:
				# Inside C4 side-profile audit window: gentle wide-angle expansion preserves portrait bounds
				fovDelta += 2.4 * soarEnv
				lookYDelta += clampf(dy * 0.18, -1.2, 1.0) * soarEnv
			else:
				fovDelta += 3.5 * soarEnv
				heightDelta += (1.2 if dy < 0.0 else 0.9) * soarEnv
				lookYDelta += clampf(dy * 0.30, -2.5, 1.4) * soarEnv
	return {"fovDelta": fovDelta, "heightDelta": heightDelta, "lookYDelta": lookYDelta}

func cadenceZoomMod(time: float, rhythm: Dictionary, curatedWeight: float) -> Dictionary:
	var fovDelta: float = 0.0
	var zoomScale: float = 1.0
	var heightDelta: float = 0.0
	var halfBarPulse: float = float(rhythm.get("halfBarPulse", 0.0))
	var vocalEnv: float = float(rhythm.get("vocalEnv", 0.0))
	# Locked Benchmark Zones A (44.52-55.60s) & B (159.01-162.72s) and C4_ORBIT 360 deg + blend envelope (146.00-159.00s): zero intrusion
	if (time >= 44.50 and time <= 55.62) or (time >= 146.00 and time <= 162.72):
		return {"fovDelta": 0.0, "zoomScale": 1.0, "heightDelta": 0.0}
	if introActive or time < 1.95:
		var wakeU: float = smoothstep(0.22, 1.85, time)
		fovDelta += lerpf(2.6, -0.5, wakeU)
	elif curatedWeight > 0.25:
		# Subtle beat breath in C1/C5 after 1.5s post-flip calibration span settles
		if (time >= 18.0 and time <= 28.6) or (time >= 192.8 and time <= 204.0):
			var c1Calm: float = smoothstep(19.70, 20.50, time) if (time >= 17.0 and time <= 29.0) else 1.0
			var c5Calm: float = smoothstep(194.50, 195.30, time) if (time >= 191.5 and time <= 204.5) else 1.0
			fovDelta += (halfBarPulse - 0.4) * 0.9 * curatedWeight * minf(c1Calm, c5Calm)
	else:
		# Ch.03B STIMULATIONS -> SATISFACTION -> EXECUTION -> trapped (60.5-72.2s)
		if time >= 60.5 and time <= 72.5:
			var stimEnv: float = smoothstep(60.5, 61.8, time) * (1.0 - smoothstep(66.5, 67.5, time))
			var execKick: float = exp(-pow((time - 69.48) / 0.20, 2.0))
			var trapPull: float = smoothstep(70.05, 70.65, time) * (1.0 - smoothstep(71.55, 72.30, time))
			fovDelta += stimEnv * 2.6 - execKick * 2.2
			zoomScale *= lerpf(1.0, 0.95, stimEnv) * lerpf(1.0, 1.08, trapPull)
			heightDelta += trapPull * 2.6
		# Ch.04A "only god / EXISTENCE" Class B gentle pull-back & lift (84.82-88.90s, blend >= 1.8s)
		elif time >= 84.40 and time <= 89.60:
			var godEnv: float = smoothstep(84.40, 86.20, time) * (1.0 - smoothstep(87.90, 89.60, time))
			zoomScale *= lerpf(1.0, 1.16, godEnv)
			fovDelta += 3.0 * godEnv
			heightDelta += 1.65 * godEnv
		# Ch.05A VIBRATIONS vocal breath (103.6-110.2s)
		elif time >= 103.6 and time <= 110.4:
			var vibEnv: float = smoothstep(103.6, 104.4, time) * (1.0 - smoothstep(109.8, 110.4, time))
			fovDelta += vocalEnv * 1.6 * vibEnv
		# Ch.05A/B ISOLATION 6-step pressure descent + subtle FOV breath (111.5-118.6s, zero shake)
		elif time >= 111.5 and time <= 118.8:
			var stepSum: float = 0.0
			var strikeBreath: float = 0.0
			for leftT: float in [111.922, 112.873, 113.821, 114.729, 115.677, 116.665]:
				stepSum += smoothstep(leftT - 0.12, leftT + 0.16, time)
				strikeBreath = maxf(strikeBreath, exp(-pow((time - leftT) / 0.14, 2.0)))
			var isoExit: float = 1.0 - smoothstep(117.80, 118.80, time)
			var stepsNorm: float = clampf(stepSum / 6.0, 0.0, 1.0) * isoExit
			heightDelta -= stepsNorm * 2.4
			zoomScale *= lerpf(1.0, 0.93, stepsNorm)
			fovDelta -= strikeBreath * 1.25 * isoExit
		# Ch.06B 12x EXECUTION heartbeat push (147.8-158.95s)
		elif time >= 147.8 and time < 159.0:
			var esc: float = smoothstep(147.8, 158.8, time)
			zoomScale *= lerpf(1.03, 0.93, esc)
			fovDelta -= 1.4 * halfBarPulse
			heightDelta -= 0.25 * halfBarPulse
		# Ch.08A LOVE x3 triple heartbeat zoom (190.8-192.6s)
		elif time >= 190.8 and time <= 192.7:
			fovDelta -= 1.8 * loveTripleBeatAt(time)
		# Ch.08B Whisper EXECUTION punch (205.7-206.8s)
		elif time >= 205.7 and time <= 206.9:
			fovDelta -= 1.5 * exp(-pow((time - 206.062) / 0.22, 2.0))
	return {"fovDelta": fovDelta, "zoomScale": zoomScale, "heightDelta": heightDelta}

func gentleSwayMod(time: float) -> float:
	if time < 99.40 or time > 103.42:
		return 0.0
	var tranceEnv: float = smoothstep(99.50, 100.25, time) * (1.0 - smoothstep(102.60, 103.35, time))
	return sin((time - 99.50) * TAU / BAR_SECONDS) * deg_to_rad(2.6) * tranceEnv

func updateRoadPerformance(time: float) -> void:
	# 100% pure deterministic function of songTime (zero += delta state drift across seek / KEY_C continue / R restart)
	# Static floorBody colliders NEVER move or vanish; only visual MeshInstance3D transform/visible/shader parameter animate.
	if roadPerformPairs.is_empty():
		return
	var animateBlocks: bool = (running and not introActive) or time > 0.05
	for pair: Dictionary in roadPerformPairs:
		var view: MeshInstance3D = pair["view"]
		if not is_instance_valid(view):
			continue
		var baseCenter: Vector3 = pair["basePosition"]
		var baseBasis: Basis = pair.get("baseBasis", Basis.IDENTITY) as Basis
		var mode: StringName = pair.get("performMode", &"")
		var isSeamTrim: bool = bool(pair.get("isSeamTrim", false))
		var lastKey: int = int(pair.get("lastStaticKey", -999))
		if not animateBlocks:
			if lastKey == 0:
				continue
			pair["lastStaticKey"] = 0
			view.visible = true
			view.position = baseCenter
			view.basis = baseBasis
			view.scale = Vector3.ONE
			if not isSeamTrim:
				view.set_instance_shader_parameter(&"u_block_erase", 0.0)
				view.set_instance_shader_parameter(&"u_wire_preview", 0.0)
			continue
		var pStart: float = float(pair["start"])
		var pEnd: float = float(pair["end"])
		if mode == &"exec_island_reveal":
			var islandStart: float = float(pair.get("islandStart", pStart))
			var revealStart: float = islandStart - 1.56
			var revealEnd: float = islandStart - 1.04
			if time >= revealEnd:
				if lastKey == 1:
					continue
				pair["lastStaticKey"] = 1
				if not isSeamTrim:
					view.set_instance_shader_parameter(&"u_block_erase", 0.0)
					view.set_instance_shader_parameter(&"u_wire_preview", 0.0)
				view.visible = true
				view.position = baseCenter
				view.basis = baseBasis
				view.scale = Vector3.ONE
			elif time <= revealStart - 0.02:
				if lastKey == -1:
					continue
				pair["lastStaticKey"] = -1
				if not isSeamTrim:
					view.set_instance_shader_parameter(&"u_block_erase", 0.0)
					view.set_instance_shader_parameter(&"u_wire_preview", 0.0)
				view.visible = false
				view.position = baseCenter + Vector3(0.0, -7.5, 0.0)
				view.basis = baseBasis
				view.scale = Vector3(0.38, 0.18, 0.38)
			else:
				pair["lastStaticKey"] = 2
				var groupIdx: int = int(pair.get("islandGroupIdx", 0))
				var islandPivot: Vector3 = pair.get("islandPivot", baseCenter) as Vector3
				if not isSeamTrim:
					view.set_instance_shader_parameter(&"u_block_erase", 0.0)
					view.set_instance_shader_parameter(&"u_wire_preview", 0.0)
				var uIsl: float = clampf((time - revealStart) / maxf(revealEnd - revealStart, 0.01), 0.0, 1.0)
				var invIsl: float = 1.0 - uIsl
				var easeOut: float = 1.0 - invIsl * invIsl * invIsl
				var overshootY: float = sin(uIsl * PI) * 0.22 * invIsl
				var sideSign: float = 1.0 if (groupIdx % 2 == 0) else -1.0
				var lateralAxis: Vector3 = Vector3(-0.70710678, 0.0, 0.70710678)
				var groupOffset: Vector3 = Vector3(0.0, lerpf(-7.5, 0.0, easeOut) + overshootY, 0.0) + lateralAxis * (sideSign * 3.8 * invIsl * invIsl)
				var tiltRad: float = deg_to_rad(14.0) * invIsl * invIsl * sideSign
				var tiltBasis: Basis = Basis(SPINE_DIR, tiltRad)
				var scaleXZ: float = lerpf(0.38, 1.0, easeOut) + sin(uIsl * PI) * 0.04 * invIsl
				var scaleY: float = lerpf(0.18, 1.0, easeOut)
				var scaleVec: Vector3 = Vector3(scaleXZ, scaleY, scaleXZ)
				var relPos: Vector3 = baseCenter - islandPivot
				view.visible = true
				view.position = islandPivot + groupOffset + tiltBasis * (relPos * scaleVec)
				view.basis = tiltBasis * baseBasis
				view.scale = scaleVec
		elif mode == &"wave_rise":
			var previewStart: float = pStart - 3.50
			var solidStart: float = pStart - 1.40
			var solidEnd: float = pStart - 0.92
			if time >= solidEnd:
				if lastKey == 1:
					continue
				pair["lastStaticKey"] = 1
				view.visible = true
				view.position = baseCenter
				view.rotation = Vector3.ZERO
				view.scale = Vector3.ONE
				view.set_instance_shader_parameter(&"u_block_erase", 0.0)
				view.set_instance_shader_parameter(&"u_wire_preview", 0.0)
			elif time >= solidStart:
				pair["lastStaticKey"] = 2
				var u: float = clampf((time - solidStart) / maxf(solidEnd - solidStart, 0.01), 0.0, 1.0)
				var easeU: float = smoothstep(0.0, 1.0, u)
				view.visible = true
				view.position = baseCenter + Vector3(0.0, lerpf(-0.42, 0.0, easeU), 0.0)
				view.rotation = Vector3.ZERO
				view.scale = Vector3.ONE
				view.set_instance_shader_parameter(&"u_block_erase", 0.0)
				view.set_instance_shader_parameter(&"u_wire_preview", (1.0 - easeU) * 0.5)
			elif time >= previewStart:
				if lastKey == 3:
					continue
				pair["lastStaticKey"] = 3
				view.visible = true
				view.position = baseCenter
				view.rotation = Vector3.ZERO
				view.scale = Vector3.ONE
				view.set_instance_shader_parameter(&"u_block_erase", 0.0)
				view.set_instance_shader_parameter(&"u_wire_preview", 1.0)
			else:
				if lastKey == -1:
					continue
				pair["lastStaticKey"] = -1
				view.visible = false
				view.position = baseCenter
				view.rotation = Vector3.ZERO
				view.scale = Vector3.ONE
				view.set_instance_shader_parameter(&"u_block_erase", 0.0)
				view.set_instance_shader_parameter(&"u_wire_preview", 1.0)
		elif mode == &"rear_erase":
			var eraseU: float = smoothstep(pEnd + 0.12, pEnd + 1.05, time)
			if eraseU <= 0.0001:
				if lastKey == -1:
					continue
				pair["lastStaticKey"] = -1
				view.visible = true
				view.position = baseCenter
				view.rotation = Vector3.ZERO
				view.scale = Vector3.ONE
				view.set_instance_shader_parameter(&"u_wire_preview", 0.0)
				view.set_instance_shader_parameter(&"u_block_erase", 0.0)
			elif eraseU >= 0.99:
				if lastKey == 1:
					continue
				pair["lastStaticKey"] = 1
				view.visible = false
				view.position = baseCenter + Vector3(0.0, -5.8, 0.0)
				view.rotation = Vector3.ZERO
				view.scale = Vector3.ONE * 0.15
				view.set_instance_shader_parameter(&"u_wire_preview", 0.0)
				view.set_instance_shader_parameter(&"u_block_erase", 1.0)
			else:
				pair["lastStaticKey"] = 2
				var alongX: bool = bool(pair.get("alongX", true))
				var tiltSign: float = 1.0 if float(pair.get("blockHash", 0.5)) >= 0.5 else -1.0
				var tiltRad: float = deg_to_rad(28.0) * eraseU * tiltSign
				view.visible = true
				view.position = baseCenter + Vector3(0.0, -5.8 * eraseU * eraseU, 0.0)
				view.rotation = Vector3(tiltRad, 0.0, 0.0) if alongX else Vector3(0.0, 0.0, tiltRad)
				view.scale = Vector3.ONE * lerpf(1.0, 0.15, eraseU)
				view.set_instance_shader_parameter(&"u_wire_preview", 0.0)
				view.set_instance_shader_parameter(&"u_block_erase", eraseU)
		elif mode == &"void_reveal":
			var vPreviewStart: float = pStart - 3.50
			var vSolidStart: float = pStart - 1.40
			var vSolidEnd: float = pStart - 0.92
			if time >= vSolidEnd:
				if lastKey == 1:
					continue
				pair["lastStaticKey"] = 1
				view.visible = true
				view.position = baseCenter
				view.rotation = Vector3.ZERO
				view.scale = Vector3.ONE
				view.set_instance_shader_parameter(&"u_block_erase", 0.0)
				view.set_instance_shader_parameter(&"u_wire_preview", 0.0)
			elif time >= vSolidStart:
				pair["lastStaticKey"] = 2
				var uVoid: float = smoothstep(vSolidStart, vSolidEnd, time)
				view.visible = true
				view.position = baseCenter + Vector3(0.0, (1.0 - uVoid) * 0.36, 0.0)
				view.rotation = Vector3.ZERO
				view.scale = Vector3.ONE
				view.set_instance_shader_parameter(&"u_block_erase", 0.0)
				view.set_instance_shader_parameter(&"u_wire_preview", (1.0 - uVoid) * 0.5)
			elif time >= vPreviewStart:
				if lastKey == 3:
					continue
				pair["lastStaticKey"] = 3
				view.visible = true
				view.position = baseCenter
				view.rotation = Vector3.ZERO
				view.scale = Vector3.ONE
				view.set_instance_shader_parameter(&"u_block_erase", 0.0)
				view.set_instance_shader_parameter(&"u_wire_preview", 1.0)
			else:
				if lastKey == -1:
					continue
				pair["lastStaticKey"] = -1
				view.visible = false
				view.position = baseCenter
				view.rotation = Vector3.ZERO
				view.scale = Vector3.ONE
				view.set_instance_shader_parameter(&"u_block_erase", 0.0)
				view.set_instance_shader_parameter(&"u_wire_preview", 1.0)

func updateVoidTileMaterialization(time: float) -> void:
	updateRoadPerformance(time)

func curatedCameraState(time: float) -> Dictionary:
	var pw: float = portraitBlendWeight()
	for win: Dictionary in CAMERA_PERSPECTIVE_WINDOWS:
		var wStart: float = float(win["start"])
		var wEnd: float = float(win["end"])
		var mode: String = str(win["mode"])
		var winId: String = str(win["id"])
		if mode == "orbit_360":
			var blendIn: float = float(win.get("blendIn", 1.75))
			var blendOut: float = float(win.get("blendOut", 0.45))
			var enterStart: float = wStart - blendIn
			var exitEnd: float = wEnd + blendOut
			if time <= enterStart or time >= exitEnd:
				continue
			var wInOrbit: float = smoothstep(enterStart, wStart, time)
			var wOutOrbit: float = 1.0 - smoothstep(wEnd, exitEnd, time)
			var orbitWeight: float = wInOrbit * wOutOrbit
			if orbitWeight <= 0.0001:
				continue
			var progOrbit: float = clampf((time - wStart) / maxf(wEnd - wStart, 0.01), 0.0, 1.0)
			var eased: float = 0.5 - 0.5 * cos(PI * progOrbit)
			var theta: float = TAU * eased
			var startYawDeg: float = float(win["yaw"])
			var orbitYawRad: float = deg_to_rad(startYawDeg) + theta
			var backBell: float = 0.5 * (1.0 - cos(theta))
			var sideBell: float = sin(theta) * sin(theta)
			var pitchDegOrbit: float = lerpf(34.0, 50.0, backBell)
			var horizDistOrbit: float = lerpf(22.5, 21.5, backBell)
			var leadOrbit: float = lerpf(6.2, 8.8, backBell)
			var fovOrbit: float = lerpf(53.0, 56.0, backBell)
			if pw > 0.0001:
				pitchDegOrbit += lerpf(3.0, 5.5, sideBell) * pw
				horizDistOrbit *= lerpf(1.0, lerpf(1.22, 1.38, sideBell), pw)
				leadOrbit = lerpf(leadOrbit, lerpf(10.5, 6.2, sideBell), pw)
			var heightOrbit: float = horizDistOrbit * tan(deg_to_rad(pitchDegOrbit))
			return {
				"active": true,
				"id": winId,
				"mode": mode,
				"weight": orbitWeight,
				"yaw": startYawDeg,
				"yawRad": orbitYawRad,
				"theta": theta,
				"horizDist": horizDistOrbit,
				"height": heightOrbit,
				"lead": leadOrbit,
				"fov": fovOrbit,
			}
		var blend: float = float(win["blend"])
		if mode == "front_reverse":
			var halfBlend: float = blend * 0.5
			var polarEnter: float = wStart - halfBlend - 0.35
			var polarExit: float = wEnd + halfBlend + 0.60
			if time <= polarEnter or time >= polarExit:
				continue
			var uIn: float = clampf((time - (wStart - halfBlend)) / maxf(blend, 0.01), 0.0, 1.0)
			var uOut: float = clampf((time - (wEnd - halfBlend)) / maxf(blend, 0.01), 0.0, 1.0)
			var wInRev: float = 0.5 - 0.5 * cos(PI * uIn)
			var wOutRev: float = 1.0 - (0.5 - 0.5 * cos(PI * uOut))
			var revWeight: float = wInRev * wOutRev
			var polarIn: float = smoothstep(polarEnter, wStart - halfBlend + 0.05, time)
			var polarOut: float = 1.0 - smoothstep(wEnd + halfBlend + 0.08, polarExit, time)
			var polarWeight: float = polarIn * polarOut
			if revWeight <= 0.0001 and polarWeight <= 0.0001:
				continue
			var progRev: float = clampf((time - wStart) / maxf(wEnd - wStart, 0.01), 0.0, 1.0)
			var yawDegRev: float = float(win["yaw"])
			var pitchDegRev: float = float(win["pitch"])
			var leadRev: float = lerpf(float(win["leadStart"]), float(win["leadEnd"]), progRev)
			var horizDistRev: float = float(win["dist"])
			var sideBellRev: float = sin(PI * revWeight) * sin(PI * revWeight)
			if pw > 0.0001:
				horizDistRev *= lerpf(1.0, lerpf(1.14, 1.28, sideBellRev), pw)
				pitchDegRev = lerpf(pitchDegRev, pitchDegRev + lerpf(2.5, 4.2, sideBellRev), pw)
				leadRev *= lerpf(1.0, lerpf(0.42, 1.82, smoothstep(0.08, 0.24, progRev)), pw)
				leadRev = lerpf(leadRev, 5.8, sideBellRev * pw * 0.55)
			var heightRev: float = horizDistRev * tan(deg_to_rad(pitchDegRev))
			return {
				"active": true,
				"id": winId,
				"mode": mode,
				"weight": revWeight,
				"polarWeight": polarWeight,
				"yaw": yawDegRev,
				"horizDist": horizDistRev,
				"height": heightRev,
				"lead": leadRev,
			}
		if time < wStart - blend * 0.5 or time > wEnd + blend * 0.5:
			continue
		var wIn: float = smoothstep(wStart - blend * 0.5, wStart + blend * 0.5, time)
		var wOut: float = 1.0 - smoothstep(wEnd - blend * 0.5, wEnd + blend * 0.5, time)
		var weight: float = wIn * wOut
		if weight <= 0.0001:
			continue
		var prog: float = clampf((time - wStart) / maxf(wEnd - wStart, 0.01), 0.0, 1.0)
		var yawDeg: float = float(win["yaw"])
		var pitchDeg: float = float(win["pitch"])
		var lead: float = lerpf(float(win["leadStart"]), float(win["leadEnd"]), prog)
		var horizDist: float = float(win["dist"])
		if pw > 0.0001:
			if mode == "top_blueprint":
				horizDist *= lerpf(1.0, 1.26, pw)
				lead += 3.2 * pw
			else:
				yawDeg = lerpf(yawDeg, 60.5 if mode == "side_profile_right" else 29.5, pw)
				horizDist *= lerpf(1.0, 1.30, pw)
				pitchDeg = lerpf(pitchDeg, pitchDeg + 2.0, pw)
				lead = lerpf(lead, 4.6 if winId == "C4" else (lead + 2.2), pw)
		# Pull C2 top_blueprint framing back slightly & ease pitch during "Then I will give you my DIMENSION" (30.55-34.28s)
		# so flanking 1D axes, 2D frosted grids, 3D wireframe cubes & dual overhead portals stay richly framed in both 16:9 and 9:16
		# while maintaining >= 2.6s forward sightline and gliding smoothly back to standard C2 for "circle" (33.48s+).
		if winId == "C2":
			var dimCamEnv: float = quinticStep(30.55, 31.48, time) * (1.0 - quinticStep(33.40, 34.28, time))
			if dimCamEnv > 0.0001:
				var dimDist: float = lerpf(15.2, 16.8, pw)
				var dimPitch: float = lerpf(60.5, 62.0, pw)
				var dimLead: float = lerpf(1.8, 3.2, pw)
				horizDist = lerpf(horizDist, dimDist, dimCamEnv)
				pitchDeg = lerpf(pitchDeg, dimPitch, dimCamEnv)
				lead = lerpf(lead, dimLead, dimCamEnv)
		var height: float = horizDist * tan(deg_to_rad(pitchDeg))
		return {
			"active": true,
			"id": winId,
			"mode": mode,
			"weight": weight,
			"yaw": yawDeg,
			"horizDist": horizDist,
			"height": height,
			"lead": lead,
		}
	return {"active": false, "weight": 0.0}

func updateCinematic(delta: float, _chapter: int, voice: float) -> void:
	updateMilestoneFades(songTime)
	var rhythm: Dictionary = computeRhythmState(songTime, voice)
	lastRhythmState = rhythm
	var storyShot: Dictionary = {"countStep": -1, "zoomMultiplier": 1.0, "fovDelta": 0.0, "heightDelta": 0.0, "focusWeight": 0.0, "executionRed": 0.0}
	if is_instance_valid(mvStory):
		if mvStoryAcceptsRhythm:
			mvStory.call("updateWorld", songTime, player.global_position, delta, voice, rhythm)
		else:
			mvStory.updateWorld(songTime, player.global_position, delta, voice)
		storyShot = mvStory.cameraState(songTime)
	var themeIndex: int = artDirectionIndexAt(songTime)
	var visualTheme: Dictionary = artDirections[themeIndex]
	var mvShot: Dictionary = mvDirection.cameraState(songTime)
	var previousTheme: Dictionary = artDirections[maxi(0, themeIndex - 1)]
	var transitionSpan: float = 2.8 if absf(float(visualTheme["start"]) - 131.29) < 0.2 else 2.2
	var transition: float = smoothstep(float(visualTheme["start"]), float(visualTheme["start"]) + transitionSpan, songTime)

	# Base heroic camera yaw [30, 60] degrees
	var prevYaw: float = clampf(float(previousTheme["cameraYaw"]), 30.0, 60.0)
	var curYaw: float = clampf(float(visualTheme["cameraYaw"]), 30.0, 60.0)
	var rawYawDeg: float = lerpf(prevYaw, curYaw, transition) + sin(songTime * 0.17) * 2.5 + float(mvShot["yaw"]) * 0.45
	var clampedYawDeg: float = clampf(rawYawDeg, 30.0, 60.0)
	var baseAngle: float = deg_to_rad(clampedYawDeg)
	var baseForward: Vector3 = Vector3(cos(baseAngle), 0.0, sin(baseAngle))

	var curated: Dictionary = curatedCameraState(songTime)
	var isOrbitWindow: bool = not introActive and bool(curated.get("active", false)) and str(curated.get("mode", "")) == "orbit_360"
	var isFrontReverseWindow: bool = not introActive and bool(curated.get("active", false)) and str(curated.get("mode", "")) == "front_reverse"
	var orbitWeight: float = float(curated.get("weight", 0.0)) if isOrbitWindow else 0.0
	var frontReversePolarWeight: float = float(curated.get("polarWeight", 0.0)) if isFrontReverseWindow else 0.0
	var curatedWeight: float = float(curated.get("weight", 0.0)) if (not introActive and bool(curated.get("active", false))) else 0.0
	var nonOrbitScale: float = 1.0 - orbitWeight
	var rawJumpMod: Dictionary = jumpArcCameraMod(songTime, curatedWeight)
	var jumpMod: Dictionary = {
		"fovDelta": float(rawJumpMod["fovDelta"]) * nonOrbitScale,
		"heightDelta": float(rawJumpMod["heightDelta"]) * nonOrbitScale,
		"lookYDelta": float(rawJumpMod["lookYDelta"]) * nonOrbitScale,
	}
	var rawCadenceMod: Dictionary = cadenceZoomMod(songTime, rhythm, curatedWeight)
	var cadenceMod: Dictionary = {
		"fovDelta": float(rawCadenceMod["fovDelta"]) * nonOrbitScale,
		"zoomScale": lerpf(1.0, float(rawCadenceMod["zoomScale"]), nonOrbitScale),
		"heightDelta": float(rawCadenceMod["heightDelta"]) * nonOrbitScale,
	}

	var shot: Vector4 = cameraShot(songTime)
	shot.x *= float(mvShot["zoom"]) * float(cadenceMod["zoomScale"])
	shot.y += float(mvShot["height"]) * 0.65 + float(cadenceMod["heightDelta"])
	shot.z += float(mvShot["lateral"]) * 0.65
	shot.x *= float(storyShot["zoomMultiplier"])
	shot.y += float(storyShot["heightDelta"])
	shot.w += float(storyShot["fovDelta"])

	var godCamEnv: float = smoothstep(84.40, 86.20, songTime) * (1.0 - smoothstep(87.90, 89.60, songTime))
	shot.x = clampf(shot.x * 0.88, 22.0, lerpf(31.0, 35.5, godCamEnv))
	var minPitchH: float = shot.x * tan(deg_to_rad(28.0))
	var maxPitchH: float = shot.x * tan(deg_to_rad(lerpf(34.5, 37.5, godCamEnv)))
	shot.y = clampf(shot.y * 0.72, minPitchH, maxPitchH) + float(jumpMod["heightDelta"])

	var pw: float = portraitBlendWeight()
	var isoPortraitScale: float = lerpf(1.0, 1.26, pw)
	shot.x *= isoPortraitScale
	shot.y *= isoPortraitScale
	shot.z *= lerpf(1.0, 0.52, pw)

	# Blend smoothly into curated multi-angle perspective windows (C1..C5 + C4_ORBIT)
	# Fade protoPortrait cleanly before 146.0s so C4_ORBIT entry blend (146.10..147.85s) has zero lateral pull
	var protoPortrait: float = pw * (1.0 - curatedWeight) * smoothstep(140.4, 141.6, songTime) * (1.0 - smoothstep(144.6, 146.0, songTime))
	if protoPortrait > 0.0001:
		shot.x *= lerpf(1.0, 1.34, protoPortrait)
		shot.y *= lerpf(1.0, 1.24, protoPortrait)
	var angle: float = baseAngle
	var plazaView: float = smoothstep(74.0, 76.0, songTime) * (1.0 - smoothstep(98.5, 101.2, songTime))
	plazaView += smoothstep(109.0, 112.0, songTime) * (1.0 - smoothstep(118.0, 120.6, songTime))
	plazaView += smoothstep(167.0, 169.0, songTime) * (1.0 - smoothstep(174.6, 176.8, songTime))
	shot.x *= 1.0 - 0.082 * plazaView
	shot.y *= 1.0 + 0.065 * plazaView
	var baseLeadMeters: float = lerpf(5.8, 12.2, pw) - plazaView * 1.10
	var leadMeters: float = lerpf(baseLeadMeters, 7.2, protoPortrait)
	# Ch.02B "approach infinity" gradual push-in (41.15..43.45s) -> "LIMITATIONS" crisp 360ms pull-back (43.54..43.90s).
	# 100% songTime-deterministic, preserves >= 3.5s forward sightline in both 16:9 & 9:16, neutral by 44.20s (0.32s before Zone A).
	var infCloseEnv: float = 0.0
	var limSnapRateBoost: float = 0.0
	if not introActive and songTime >= 41.10 and songTime <= 44.25:
		var infPush: float = smoothstep(41.15, 43.45, songTime)
		var limPullU: float = clampf((songTime - 43.54) / 0.36, 0.0, 1.0)
		var limPull: float = 1.0 - pow(1.0 - limPullU, 3.0)
		infCloseEnv = infPush * (1.0 - limPull)
		limSnapRateBoost = smoothstep(43.46, 43.54, songTime) * (1.0 - smoothstep(43.95, 44.20, songTime))
	if infCloseEnv > 0.0001:
		var infDistScale: float = lerpf(1.0, lerpf(0.64, 0.69, pw), infCloseEnv)
		shot.x *= infDistScale
		shot.y *= infDistScale * lerpf(1.0, 0.86, infCloseEnv)
		shot.z *= lerpf(1.0, 0.55, infCloseEnv)
		shot.w += lerpf(2.5, 1.2, pw) * infCloseEnv
		leadMeters *= lerpf(1.0, lerpf(0.86, 0.88, pw), infCloseEnv)
		baseLeadMeters = leadMeters
	# AM -> PM Gender Clockwork pullback (92.60-96.80s): frames the full 23.2m circular watch face,
	# AM golden -> PM starry midnight sweep, and female/male hands cleanly in both 16:9 and 9:16.
	var amPmCamEnv: float = 0.0 if introActive else smoothstep(92.60, 93.65, songTime) * (1.0 - smoothstep(95.65, 96.80, songTime))
	if amPmCamEnv > 0.0001:
		var dialDist: float = lerpf(25.8, 32.5, pw)
		var dialHeight: float = lerpf(24.4, 31.0, pw)
		var dialLead: float = lerpf(1.4, 2.8, pw)
		var dialFov: float = lerpf(52.0, 53.0, pw)
		angle = lerp_angle(angle, PI * 0.25, 0.55 * amPmCamEnv)
		shot.x = lerpf(shot.x, dialDist, amPmCamEnv)
		shot.y = lerpf(shot.y, dialHeight, amPmCamEnv)
		shot.z *= (1.0 - 0.55 * amPmCamEnv)
		shot.w = lerpf(shot.w, dialFov, amPmCamEnv)
		leadMeters = lerpf(leadMeters, dialLead, amPmCamEnv)
		baseLeadMeters = leadMeters
		baseAngle = angle
	# Dream-of-Sky inspired low-height, low-angle cathedral corridor glide (185.15-193.65s):
	# Early 3.10s C2 quintic entry (185.15->188.25s) preserves 90% @ 185.75s (5.3% tilt) & portrait_heart @ 187.20s,
	# holds 100% low angle straight through the 192.360s ruby heart/glass shatter & cold-blue snap, then rises smoothly (192.55->193.65s) into C5.
	var lowCorridor: float = 0.0 if introActive else quinticStep(185.15, 188.25, songTime) * (1.0 - quinticStep(192.55, 193.65, songTime))
	if lowCorridor > 0.0001:
		var lowDist: float = lerpf(14.2, 16.0, pw)
		var lowPitchDeg: float = lerpf(16.5, 18.5, pw)
		var lowHeight: float = lowDist * tan(deg_to_rad(lowPitchDeg))
		var lowLead: float = lerpf(5.6, 5.8, pw)
		var lowFov: float = lerpf(56.0, 55.0, pw)
		angle = lerp_angle(angle, PI * 0.25, lowCorridor)
		shot.x = lerpf(shot.x, lowDist, lowCorridor)
		shot.y = lerpf(shot.y, lowHeight, lowCorridor)
		shot.z *= (1.0 - lowCorridor)
		shot.w = lerpf(shot.w, lowFov, lowCorridor)
		leadMeters = lerpf(leadMeters, lowLead, lowCorridor)
		baseLeadMeters = leadMeters
		baseAngle = angle
	if orbitWeight > 0.0001:
		# C1 smooth orbit entry/exit blend with zero 180-deg whip-pan:
		# startYaw stays smoothly within [30..60 deg]; theta runs strictly monotonically 0 -> TAU over [147.85..158.55s]
		var startYaw: float = lerp_angle(baseAngle, deg_to_rad(float(curated["yaw"])), orbitWeight)
		angle = startYaw + float(curated["theta"])
		shot.x = lerpf(shot.x, float(curated["horizDist"]), orbitWeight)
		shot.y = lerpf(shot.y, float(curated["height"]), orbitWeight)
		shot.z *= nonOrbitScale
		shot.w = lerpf(shot.w, float(curated["fov"]), orbitWeight)
		leadMeters = lerpf(leadMeters, float(curated["lead"]), orbitWeight)
	elif isFrontReverseWindow and curatedWeight > 0.0001:
		# Monotonic polar azimuth arc (baseAngle in [30..60 deg] -> 225 deg) prevents +/-180 deg lerp_angle branch-cut snaps
		angle = lerpf(baseAngle, deg_to_rad(float(curated["yaw"])), curatedWeight)
		shot.x = lerpf(shot.x, float(curated["horizDist"]), curatedWeight)
		shot.y = lerpf(shot.y, float(curated["height"]), curatedWeight)
		shot.z *= (1.0 - curatedWeight)
		shot.w = lerpf(shot.w, 52.0, curatedWeight)
		leadMeters = lerpf(baseLeadMeters, float(curated["lead"]), curatedWeight)
	elif curatedWeight > 0.0001:
		angle = lerp_angle(baseAngle, deg_to_rad(float(curated["yaw"])), curatedWeight)
		shot.x = lerpf(shot.x, float(curated["horizDist"]), curatedWeight)
		shot.y = lerpf(shot.y, float(curated["height"]), curatedWeight)
		shot.z *= (1.0 - curatedWeight)
		shot.w = lerpf(shot.w, 52.0, curatedWeight)
		leadMeters = lerpf(baseLeadMeters, float(curated["lead"]), curatedWeight)
	var countPortrait: float = pw * smoothstep(158.28, 159.01, songTime) * (1.0 - smoothstep(161.75, 162.72, songTime))
	var loopEnv: float = smoothstep(174.85, 175.50, songTime) * (1.0 - smoothstep(177.45, 178.00, songTime))
	var loopYawEnv: float = smoothstep(174.20, 175.45, songTime) * (1.0 - smoothstep(177.45, 178.20, songTime))
	var loopView: float = 0.14 * loopEnv
	shot.x *= 1.0 + loopView
	shot.y *= 1.0 + loopView
	shot.z *= 1.0 - loopYawEnv
	angle = lerp_angle(angle, deg_to_rad(lerpf(56.0, 66.0, pw)), loopYawEnv)
	leadMeters = lerpf(leadMeters, lerpf(5.8, 6.0, pw), loopYawEnv)
	shot.x *= 1.0 + 0.32 * countPortrait
	shot.y *= 1.0 + 0.32 * countPortrait
	shot.z *= 1.0 - countPortrait
	angle = lerp_angle(angle, PI * 0.25, countPortrait)
	shot.w += float(jumpMod["fovDelta"]) + float(cadenceMod["fovDelta"])
	var forward: Vector3 = Vector3(cos(angle), 0.0, sin(angle))

	var openingWeight: float = 1.0 - smoothstep(4.4, 7.6, songTime)
	if openingWeight > 0.0:
		shot.y = lerpf(shot.y, shot.x * tan(deg_to_rad(43.0)), openingWeight)
		shot.z *= 1.0 - 0.65 * openingWeight
		leadMeters = lerpf(leadMeters, lerpf(5.8, 9.6, pw), openingWeight)

	var endingWeight: float = smoothstep(duration - 1.65, duration - 0.10, songTime)
	if endingWeight > 0.0001 and not segmentVelocities.is_empty():
		var finalForward: Vector3 = segmentVelocities[-1]
		finalForward.y = 0.0
		finalForward = finalForward.normalized()
		forward = forward.lerp(finalForward, endingWeight).normalized()
	var lateral: Vector3 = forward.cross(Vector3.UP).normalized()

	# Keep lookAhead pointing forward along the route (+X/+Z spine) even during Front-Reverse or 360 deg orbit
	var lookAheadDir: Vector3 = baseForward.lerp(SPINE_DIR, maxf(maxf(curatedWeight, lowCorridor), pw * 0.45)).normalized()
	var corridorLookY: float = lerpf(0.88, 0.78, pw)
	var baseLookY: float = lerpf(lerpf(0.45, corridorLookY, lowCorridor), 0.35, curatedWeight)
	var lookAhead: Vector3 = player.global_position + lookAheadDir * leadMeters + Vector3.UP * (baseLookY + float(jumpMod["lookYDelta"]))
	var focus: Vector3 = lookAhead
	var spread: float = 0.0
	var genderPullDamp: float = smoothstep(88.00, 88.60, songTime) * (1.0 - smoothstep(93.60, 95.20, songTime))
	var subjectPullScale: float = (1.0 - maxf(curatedWeight, lowCorridor)) * (1.0 - openingWeight) * (1.0 - 0.92 * genderPullDamp) * lerpf(1.0, 0.52, pw)
	if subjectPullScale > 0.01:
		if not subjectCacheBuilt and is_instance_valid(mvDetails) and is_instance_valid(mvStory):
			subjectNodes.clear()
			subjectStarts.clear()
			subjectEnds.clear()
			for subjectGroups: Array[Node3D] in [mvDetails.groups, mvStory.groups]:
				for group: Node3D in subjectGroups:
					var cue: Dictionary = group.get_meta("cue")
					subjectNodes.append(group)
					subjectStarts.append(float(cue["start"]))
					subjectEnds.append(float(cue["end"]))
			subjectCacheBuilt = true
		var subjectOffsetSum: Vector3 = Vector3.ZERO
		var subjectWeight: float = 0.0
		for sIdx: int in range(subjectNodes.size()):
			var start: float = subjectStarts[sIdx]
			var end: float = subjectEnds[sIdx]
			if songTime <= start - 0.4 or songTime >= end + 0.4:
				continue
			var group: Node3D = subjectNodes[sIdx]
			var weight: float = smoothstep(start - 0.4, start + 0.2, songTime) * (1.0 - smoothstep(end - 0.2, end + 0.4, songTime))
			if weight > 0.0:
				var subject: Vector3 = group.global_position + Vector3.UP * 2.6
				var subjectOffset: Vector3 = (subject - lookAhead).limit_length(28.0)
				subjectOffsetSum += subjectOffset * weight
				subjectWeight += weight
				spread = maxf(spread, subjectOffset.length() * weight)
		if subjectWeight > 0.0:
			focus += subjectOffsetSum / maxf(subjectWeight, 1.0) * clampf(float(mvShot["focusWeight"]) * 0.85 + float(storyShot["focusWeight"]) * 0.2, 0.26, 0.42) * subjectPullScale

	var endingFocus: Vector3 = finishObject.to_global(Vector3(0.0, 5.1, 4.2)) if is_instance_valid(finishObject) else (player.global_position + (segmentVelocities[-1].normalized() if not segmentVelocities.is_empty() else forward) * 4.5 + Vector3.UP * 5.2)
	if protoPortrait > 0.0001:
		focus += lateral * (7.2 * protoPortrait)
	var gardenDrop: float = smoothstep(77.65, 79.40, songTime) * (1.0 - smoothstep(79.98, 81.36, songTime))
	focus -= lateral * (3.15 * pw * gardenDrop)
	if countPortrait > 0.0:
		var railCenter: Vector3 = mvGameplay.sampleAt(clampf(songTime, 159.01, 161.75))
		var railSide: Vector3 = SPINE_DIR.cross(Vector3.UP)
		focus += railSide * (railCenter - focus).dot(railSide) * countPortrait
	if lowCorridor > 0.0001 and mvGameplay != null and mvGameplay.has_method("sampleAt"):
		var naveCenter: Vector3 = mvGameplay.call("sampleAt", clampf(songTime + 0.55, 185.5, 192.4)) as Vector3
		var naveSide: Vector3 = SPINE_DIR.cross(Vector3.UP)
		focus += naveSide * (naveCenter - focus).dot(naveSide) * (0.58 * lowCorridor * (1.0 - curatedWeight))
	if amPmCamEnv > 0.0001 and mvGameplay != null and mvGameplay.has_method("sampleAt"):
		var dialSide: Vector3 = Vector3(-0.70710678, 0.0, 0.70710678)
		var dialHub: Vector3 = (mvGameplay.call("sampleAt", 94.7301) as Vector3) + dialSide * (-3.95) + Vector3.UP * 0.50
		var hubPull: float = lerpf(0.58, 0.54, pw) * amPmCamEnv
		focus = focus.lerp(dialHub, hubPull)
	focus = focus.lerp(endingFocus, endingWeight)
	if isChartStudioOpen() and not running:
		focus -= Vector3.UP * lerpf(2.1, 3.8, pw)
	shot.x = lerpf(shot.x, lerpf(25.5, 32.0, pw), endingWeight)
	shot.y = lerpf(shot.y, lerpf(12.2, 16.0, pw), endingWeight)

	var baseFastRate: float = lerpf(4.5 + plazaView * 0.55, 5.8, maxf(curatedWeight, lowCorridor))
	var baseCamRate: float = lerpf(lerpf(1.55, 2.65, lowCorridor), 3.15, amPmCamEnv * 0.65)
	baseCamRate = lerpf(baseCamRate, 2.35, curatedWeight)
	if limSnapRateBoost > 0.0001:
		baseCamRate = lerpf(baseCamRate, 6.8, limSnapRateBoost)
	var fastRate: float = lerpf(lerpf(baseFastRate, 6.5, frontReversePolarWeight), 8.0, orbitWeight)
	var camRate: float = lerpf(lerpf(baseCamRate, 6.2, frontReversePolarWeight), 7.2, orbitWeight)
	var smoothFast: float = 1.0 if delta >= 0.5 else (1.0 - exp(-delta * fastRate))
	var smoothCam: float = 1.0 if delta >= 0.5 else (1.0 - exp(-delta * camRate))
	cameraTarget = cameraTarget.lerp(focus, smoothFast)
	var framing: float = minf(1.15, 1.0 + clampf(spread / 32.0, 0.0, 1.0) * 0.15 * (1.0 - endingWeight) * subjectPullScale)
	var sideOffset: float = shot.z * (1.0 - endingWeight)
	var narrowScale: float = extraNarrowPortraitScale()
	var targetOffset: Vector3 = (-forward * shot.x + Vector3.UP * shot.y + lateral * sideOffset) * (framing * narrowScale)
	if orbitWeight > 0.0001:
		# Blend smoothly from Cartesian to cylindrical/spherical polar tracking so entry/exit have zero chord-length snap
		var cartOffset: Vector3 = cameraOffset.lerp(targetOffset, smoothCam)
		var prevR: float = Vector2(cameraOffset.x, cameraOffset.z).length()
		var targetR: float = Vector2(targetOffset.x, targetOffset.z).length()
		var blendedR: float = lerpf(prevR, targetR, smoothCam) if prevR > 1.0 else targetR
		var prevPhi: float = atan2(cameraOffset.z, cameraOffset.x)
		var targetPhi: float = atan2(targetOffset.z, targetOffset.x)
		var blendedPhi: float = lerp_angle(prevPhi, targetPhi, smoothCam) if prevR > 1.0 else targetPhi
		var blendedY: float = lerpf(cameraOffset.y, targetOffset.y, smoothCam)
		var polarOffset: Vector3 = Vector3(cos(blendedPhi) * blendedR, blendedY, sin(blendedPhi) * blendedR)
		cameraOffset = cartOffset.lerp(polarOffset, orbitWeight)
	elif frontReversePolarWeight > 0.0001:
		# Spherical polar tracking for C1 & C5 180-deg reverse flips: preserves 3D radius & elevation with zero chord-cut zoom distortion
		var cartOffsetRev: Vector3 = cameraOffset.lerp(targetOffset, smoothCam)
		var prevRho: float = cameraOffset.length()
		var targetRho: float = targetOffset.length()
		var prevHorizRev: float = Vector2(cameraOffset.x, cameraOffset.z).length()
		var targetHorizRev: float = Vector2(targetOffset.x, targetOffset.z).length()
		if prevRho > 1.0 and prevHorizRev > 0.5 and targetRho > 1.0 and targetHorizRev > 0.5:
			var blendedRho: float = lerpf(prevRho, targetRho, smoothCam)
			var prevElev: float = asin(clampf(cameraOffset.y / prevRho, -0.99, 0.99))
			var targetElev: float = asin(clampf(targetOffset.y / targetRho, -0.99, 0.99))
			var blendedElev: float = lerpf(prevElev, targetElev, smoothCam)
			var prevPhiRev: float = atan2(cameraOffset.z, cameraOffset.x)
			var targetPhiRev: float = atan2(targetOffset.z, targetOffset.x)
			var blendedPhiRev: float = lerp_angle(prevPhiRev, targetPhiRev, smoothCam)
			var cosElev: float = cos(blendedElev)
			var sphericalOffset: Vector3 = Vector3(
				cos(blendedPhiRev) * cosElev * blendedRho,
				sin(blendedElev) * blendedRho,
				sin(blendedPhiRev) * cosElev * blendedRho
			)
			cameraOffset = cartOffsetRev.lerp(sphericalOffset, frontReversePolarWeight)
		else:
			cameraOffset = cartOffsetRev
	else:
		cameraOffset = cameraOffset.lerp(targetOffset, smoothCam)
	camera.position = cameraTarget + cameraOffset
	camera.look_at(cameraTarget)
	var baseRollRad: float = deg_to_rad(float(mvShot["roll"]) * 0.75) * (1.0 - endingWeight) * subjectPullScale
	var dizzyWeight: float = smoothstep(49.65, 49.95, songTime) * (1.0 - smoothstep(51.35, 51.80, songTime))
	var dizzyRollRad: float = sin((songTime - 49.787) * PI / 0.46153846) * deg_to_rad(2.5) * dizzyWeight
	var tranceRollRad: float = gentleSwayMod(songTime) * (1.0 - maxf(curatedWeight, lowCorridor))
	camera.rotate_object_local(Vector3.BACK, baseRollRad + dizzyRollRad + tranceRollRad)
	var desiredFov: float = computeAspectAdjustedFov(shot.w)
	camera.fov = lerpf(camera.fov, desiredFov, smoothCam)

	updateVoidTileMaterialization(songTime)
	var oldSlitY: float = mvGameplay.slitDeck.position.y if is_instance_valid(mvGameplay.slitDeck) else 0.0
	var oldDecks: Vector3 = Vector3(mvGameplay.dropOffset, oldSlitY, mvGameplay.keyOffset)
	mvGameplay.updateWorld(songTime, float(rhythm.get("beatPulse", 0.0)))
	if is_instance_valid(dropDeckCliffVisual):
		dropDeckCliffVisual.position.y = dropDeckCliffBaseY + mvGameplay.dropOffset
	if is_instance_valid(cliffEdgeFunnel):
		cliffEdgeFunnel.updateWorld(songTime)
	if worldArt != null and worldArt.has_method("setDropDeckOffset"):
		worldArt.call("setDropDeckOffset", mvGameplay.dropOffset)
	worldArt.updateWorld(songTime, player.global_position, delta, voice, rhythm)
	if demoModeActive and running and demoTrailAnchorTime >= 0.0 and demoTrailMesh.visible:
		var erasing: bool = songTime >= 169.225 and songTime < 170.15 and demoTrailAnchorTime < 170.10
		var newSlitY: float = mvGameplay.slitDeck.position.y if is_instance_valid(mvGameplay.slitDeck) else 0.0
		if erasing or oldDecks != Vector3(mvGameplay.dropOffset, newSlitY, mvGameplay.keyOffset):
			rebuildDemoTrailBeforeTime(demoTrailAnchorTime)
	for index: int in jumpPadVisuals:
		var record: Dictionary = jumpRecords[index]
		if not bool(record["launched"]):
			if bool(record.get("_lightRest", false)):
				continue
			record["_lightRest"] = true
			jumpPadVisuals[index].updateLight(-1.0)
			continue
		var elapsed: float = songTime - float(record["launch_song_time"])
		if elapsed > 1.8 and bool(record.get("_lightDone", false)):
			continue
		record["_lightRest"] = false
		record["_lightDone"] = elapsed > 1.8
		jumpPadVisuals[index].updateLight(elapsed)
	if is_instance_valid(mvArchitecture):
		if mvArchAcceptsRhythm:
			mvArchitecture.call("updateWorld", songTime, player.global_position, voice, rhythm)
		else:
			mvArchitecture.updateWorld(songTime, player.global_position, voice)
	if is_instance_valid(mvDetails):
		mvDetails.updateWorld(songTime, player.global_position, delta, voice)
	if is_instance_valid(finishObject) and finishObject.has_method("updateDeterministic"):
		finishObject.call("updateDeterministic", songTime)
	mvDirection.storyRed = float(storyShot["executionRed"])
	mvDirection.completionPowerOff = completePowerOff
	if mvDirectionAcceptsRhythm:
		mvDirection.call("updateWorld", songTime, delta, rhythm)
	else:
		mvDirection.updateWorld(songTime, delta)
	applyStageAtmosphere(songTime, smoothFast, voice, rhythm)

func snapCameraAndLookTo(time: float) -> void:
	idleStartPageSnapped = false
	setFinishBlackout(false)
	songTime = time
	var prevPos: Vector3 = player.global_position
	var voice: float = vocalEnergy(time)
	var rhythm: Dictionary = computeRhythmState(time, voice)
	applyStageAtmosphere(time, 1.0, voice, rhythm)
	updateCinematic(1.0, stageAt(time), voice)
	player.global_position = prevPos

func onPlayRequested() -> void:
	dismissStartPageAnimated()
	if turns.is_empty():
		retry()
	elif paused:
		togglePause()
	elif awaitingReviveStart:
		resumeFromRevive()
	elif finished:
		retry(false)
	else:
		requestStart(false)

func onAutoRequested() -> void:
	dismissStartPageAnimated()
	if turns.is_empty():
		retry(true)
	elif paused:
		retry(automatic)
	elif awaitingReviveStart:
		automatic = true
		resumeFromRevive()
	elif finished:
		retry(true)
	else:
		requestStart(true)

func prewarmWebAudioSamples() -> void:
	if not AudioServer.has_method("register_stream_as_sample"):
		return
	var streams: Array[AudioStream] = []
	if is_instance_valid(player) and player.levelData != null and player.levelData.levelAudioClip != null:
		streams.append(player.levelData.levelAudioClip)
	if Player.HIT_CLIP != null:
		streams.append(Player.HIT_CLIP)
	if Player.DROWNED_CLIP != null:
		streams.append(Player.DROWNED_CLIP)
	for st: AudioStream in streams:
		if st != null and not AudioServer.is_stream_registered_as_sample(st):
			AudioServer.register_stream_as_sample(st)
	if OS.has_feature("web") and not webMusicStreamId.is_empty():
		var bridge: Variant = getWebAudioBridge()
		if bridge != null:
			JavaScriptBridge.eval("if(window.__wemAudio&&window.__wemAudio.bindMusicStream){window.__wemAudio.bindMusicStream(%s)}" % JSON.stringify(webMusicStreamId), true)

func isWebMusicReady() -> bool:
	if not OS.has_feature("web") or webMusicStreamId.is_empty():
		return true
	return bool(JavaScriptBridge.eval("!(window.__wemAudio&&typeof window.__wemAudio.isMusicReady==='function')||window.__wemAudio.isMusicReady()", true))

func unlockWebAudioOnGesture() -> void:
	if webAudioUnlocked or not isWebProfileActive():
		return
	webAudioUnlocked = true
	prewarmWebAudioSamples()
	var wakeStream: AudioStream = Player.HIT_CLIP if Player.HIT_CLIP != null else (player.levelData.levelAudioClip if (is_instance_valid(player) and player.levelData != null) else null)
	if wakeStream == null:
		return
	# Silent 50ms user-gesture playback wakes browser AudioContext 2.2s before the cyan gate.
	var probe: AudioStreamPlayer = AudioStreamPlayer.new()
	probe.stream = wakeStream
	probe.volume_db = -80.0
	probe.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE
	add_child(probe)
	probe.play(0.0)
	get_tree().create_timer(0.05).timeout.connect(func() -> void:
		if is_instance_valid(probe):
			probe.stop()
			probe.queue_free()
	)

func isMaterialLitForPrewarm(mat: Material) -> bool:
	if mat is StandardMaterial3D:
		return (mat as StandardMaterial3D).shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED
	if mat is ShaderMaterial:
		var sh: Shader = (mat as ShaderMaterial).shader
		if sh != null:
			var codeStr: String = sh.code
			if codeStr.find("unshaded") >= 0:
				return false
	return true

func ensureWebPrewarmRig() -> void:
	if not is_instance_valid(camera):
		return
	if webPrewarmMesh == null:
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.0, 0.0))
		st.set_uv2(Vector2(1.0, 0.0))
		st.set_color(Color.WHITE)
		st.add_vertex(Vector3(0.0, 0.0, 0.0))
		st.add_vertex(Vector3(0.0005, 0.0, 0.0))
		st.add_vertex(Vector3(0.0, 0.0005, 0.0))
		webPrewarmMesh = st.commit()
	if not is_instance_valid(webPrewarmRig):
		webPrewarmRig = Node3D.new()
		webPrewarmRig.name = "WebShaderPrewarmRig"
		webPrewarmRig.position = Vector3(0.0, 0.0, -3.5)
		camera.add_child(webPrewarmRig)
		if is_instance_valid(playerLight) and playerLight.visible:
			webPrewarmOmniLight = OmniLight3D.new()
			webPrewarmOmniLight.name = "WebPrewarmOmniLight"
			webPrewarmOmniLight.omni_range = 8.0
			webPrewarmOmniLight.light_energy = 0.001
			webPrewarmOmniLight.shadow_enabled = false
			webPrewarmRig.add_child(webPrewarmOmniLight)
		else:
			webPrewarmOmniLight = null

func normalizeWebStandardMaterial(sm3: StandardMaterial3D, shadowsActive: bool) -> void:
	if not isWebProfileActive() or sm3 == null:
		return
	if not shadowsActive and sm3.disable_receive_shadows:
		sm3.disable_receive_shadows = false
	if not sm3.vertex_color_use_as_albedo and sm3.vertex_color_is_srgb:
		sm3.vertex_color_is_srgb = false
	if sm3.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL and sm3.albedo_texture == null and sm3.blend_mode == BaseMaterial3D.BLEND_MODE_MIX and sm3.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED:
		if not sm3.emission_enabled:
			sm3.emission_enabled = true
			sm3.emission = Color.BLACK
			sm3.emission_energy_multiplier = 0.0
		if sm3.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and sm3.cull_mode == BaseMaterial3D.CULL_BACK:
			sm3.cull_mode = BaseMaterial3D.CULL_DISABLED

func queueWebShaderPrewarmFrom(rootNode: Node) -> void:
	if not is_instance_valid(rootNode) or not is_instance_valid(camera) or DisplayServer.get_name() == "headless":
		return
	var lightNode: DirectionalLight3D = get_node_or_null("BasicOBJ_Group/DirectionalLight3D") as DirectionalLight3D
	var shadowsActive: bool = is_instance_valid(lightNode) and lightNode.shadow_enabled
	var prewarmedMeshShadow: bool = webPrewarmSeenStd.has("__mesh_shadow")
	var prewarmedMMShadow: bool = webPrewarmSeenStd.has("__mm_shadow")
	var stack: Array[Node] = [rootNode]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n == webPrewarmRig:
			continue
		if n is GeometryInstance3D:
			var g: GeometryInstance3D = n as GeometryInstance3D
			var castsShadow: bool = shadowsActive and g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var isMM: bool = (n is MultiMeshInstance3D) or (n is CPUParticles3D)
			var mmUseCol: bool = false
			var mmUseCust: bool = false
			if n is MultiMeshInstance3D:
				var mmiChk: MultiMeshInstance3D = n as MultiMeshInstance3D
				if mmiChk.multimesh != null:
					mmUseCol = mmiChk.multimesh.use_colors
					mmUseCust = mmiChk.multimesh.use_custom_data
			elif n is CPUParticles3D:
				mmUseCol = true
				mmUseCust = true
			var mats: Array[Material] = []
			if g.material_override != null:
				mats.append(g.material_override)
			elif n is MeshInstance3D:
				var mi: MeshInstance3D = n as MeshInstance3D
				if mi.mesh != null:
					for sIdx: int in range(mi.mesh.get_surface_count()):
						var sMat: Material = mi.get_active_material(sIdx)
						if sMat != null:
							mats.append(sMat)
			elif n is MultiMeshInstance3D:
				var mmiNode: MultiMeshInstance3D = n as MultiMeshInstance3D
				if mmiNode.multimesh != null and mmiNode.multimesh.mesh != null:
					for sIdx: int in range(mmiNode.multimesh.mesh.get_surface_count()):
						var sMat: Material = mmiNode.multimesh.mesh.surface_get_material(sIdx)
						if sMat != null:
							mats.append(sMat)
			elif n is CPUParticles3D:
				var cpuP: CPUParticles3D = n as CPUParticles3D
				if cpuP.mesh != null:
					for sIdx: int in range(cpuP.mesh.get_surface_count()):
						var sMat: Material = cpuP.mesh.surface_get_material(sIdx)
						if sMat != null:
							mats.append(sMat)
			for mat: Material in mats:
				if mat is ShaderMaterial:
					var sm: ShaderMaterial = mat as ShaderMaterial
					if sm.shader != null:
						var key: String = "%d_%d_%d_%d_%d" % [sm.shader.get_rid().get_id(), 1 if isMM else 0, 1 if castsShadow else 0, 1 if mmUseCol else 0, 1 if mmUseCust else 0]
						if not webPrewarmSeenShaders.has(key):
							webPrewarmSeenShaders[key] = true
							webPrewarmQueue.append({"mat": sm, "shadow": castsShadow, "isMM": isMM, "mmCol": mmUseCol, "mmCust": mmUseCust, "lit": isMaterialLitForPrewarm(sm)})
				elif mat is StandardMaterial3D:
					var sm3: StandardMaterial3D = mat as StandardMaterial3D
					normalizeWebStandardMaterial(sm3, shadowsActive)
					var stdKey: String = "%d_%d_%d_%d_%d_%d_%d_%d_%d_%d_%d_%d_%d_%d_%d_%d" % [
						int(sm3.shading_mode),
						int(sm3.transparency),
						1 if sm3.emission_enabled else 0,
						1 if sm3.vertex_color_use_as_albedo else 0,
						1 if sm3.vertex_color_is_srgb else 0,
						1 if sm3.no_depth_test else 0,
						1 if sm3.albedo_texture != null else 0,
						1 if isMM else 0,
						int(sm3.blend_mode),
						int(sm3.billboard_mode),
						1 if sm3.disable_fog else 0,
						int(sm3.cull_mode),
						int(sm3.depth_draw_mode),
						1 if sm3.disable_receive_shadows else 0,
						1 if mmUseCol else 0,
						1 if mmUseCust else 0,
					]
					if not webPrewarmSeenStd.has(stdKey):
						webPrewarmSeenStd[stdKey] = true
						var wantShadow: bool = false
						if castsShadow and sm3.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
							if isMM and not prewarmedMMShadow:
								prewarmedMMShadow = true
								webPrewarmSeenStd["__mm_shadow"] = true
								wantShadow = true
							elif not isMM and not prewarmedMeshShadow:
								prewarmedMeshShadow = true
								webPrewarmSeenStd["__mesh_shadow"] = true
								wantShadow = true
						webPrewarmQueue.append({"mat": sm3, "shadow": wantShadow, "isMM": isMM, "mmCol": mmUseCol, "mmCust": mmUseCust, "lit": isMaterialLitForPrewarm(sm3)})
		for ch: Node in n.get_children():
			stack.append(ch)

func startWebShaderPrewarm() -> void:
	if not is_instance_valid(camera) or DisplayServer.get_name() == "headless":
		return
	finishWebShaderPrewarm(false)
	webPrewarmSeenShaders.clear()
	webPrewarmSeenStd.clear()
	webPrewarmQueue.clear()
	webPrewarmBatches.clear()
	webPrewarmBatchIndex = 0
	webPrewarmTotalBatches = 0
	queueWebShaderPrewarmFrom(self)
	for dynPath: String in [
		"res://#Template/[Resources]/GemFragment.tscn",
		"res://#Template/[Resources]/Dust.tscn",
		"res://#Template/[Resources]/DeathParticle.tscn",
	]:
		if ResourceLoader.exists(dynPath):
			var dynPacked: PackedScene = load(dynPath) as PackedScene
			if dynPacked != null:
				var dynInst: Node = dynPacked.instantiate()
				if dynInst != null:
					queueWebShaderPrewarmFrom(dynInst)
					dynInst.free()
	for fadeVcol: int in [0, 1]:
		var fKey: String = "%d_%d_1_%d_%d_0_0_0_0_0_0_%d_0_0_0_0" % [int(BaseMaterial3D.SHADING_MODE_PER_PIXEL), int(BaseMaterial3D.TRANSPARENCY_ALPHA), fadeVcol, fadeVcol, int(BaseMaterial3D.CULL_DISABLED)]
		if not webPrewarmSeenStd.has(fKey):
			webPrewarmSeenStd[fKey] = true
			var synth: StandardMaterial3D = StandardMaterial3D.new()
			synth.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			synth.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			synth.cull_mode = BaseMaterial3D.CULL_DISABLED
			synth.emission_enabled = true
			synth.emission = Color.BLACK
			synth.emission_energy_multiplier = 0.0
			synth.vertex_color_use_as_albedo = fadeVcol == 1
			synth.vertex_color_is_srgb = fadeVcol == 1
			synth.albedo_color = Color(1.0, 1.0, 1.0, 0.5)
			webPrewarmQueue.append({"mat": synth, "shadow": false, "isMM": false, "lit": true})

	# Single-pass parallel-chunked shader prewarm (Godot 4.7.2 gl_compatibility uses uniform light loops
	# so omni=0 and omni=1 share identical WebGL programs; LyricSurface is already compiled on Frame 0).
	# Runs silently on StartPage / countdown gate BEFORE begin() -> fast cold start + zero gameplay stutter!
	var roadShader: Shader = null
	if is_instance_valid(mvGameplay):
		var surfMat: Variant = mvGameplay.get("surface")
		if surfMat is ShaderMaterial:
			roadShader = (surfMat as ShaderMaterial).shader
	var heavyItems: Array[Dictionary] = []
	var lightItems: Array[Dictionary] = []
	for entry: Dictionary in webPrewarmQueue:
		var mat: Material = entry["mat"] as Material
		var isHeavy: bool = false
		if mat is ShaderMaterial:
			var sh: Shader = (mat as ShaderMaterial).shader
			if sh != null and sh == roadShader and not bool(entry["isMM"]) and not bool(entry["shadow"]):
				continue
			var codeLen: int = sh.code.length() if sh != null else 0
			isHeavy = codeLen >= 8000
		if isHeavy:
			heavyItems.append(entry)
		else:
			lightItems.append(entry)
	webPrewarmQueue.clear()

	for hItem: Dictionary in heavyItems:
		webPrewarmBatches.append({"items": [hItem], "post": false})
	var chunkSize: int = 3 if isMobileWeb() else 18
	var idx: int = 0
	while idx < lightItems.size():
		var batch: Array[Dictionary] = []
		var endIdx: int = mini(idx + chunkSize, lightItems.size())
		for k: int in range(idx, endIdx):
			batch.append(lightItems[k])
		webPrewarmBatches.append({"items": batch, "post": false})
		idx = endIdx

	if is_instance_valid(mvDirection):
		webPrewarmBatches.append({"items": [], "post": true})

	webPrewarmTotalBatches = webPrewarmBatches.size()
	webPrewarmBatchIndex = 0
	webPrewarmFramesLeft = webPrewarmTotalBatches + 1
	if webPrewarmTotalBatches > 0:
		ensureWebPrewarmRig()
		if is_instance_valid(webPrewarmOmniLight):
			webPrewarmOmniLight.visible = false
	else:
		finishWebShaderPrewarm(true)

func isWebShaderPrewarmActive() -> bool:
	return webPrewarmFramesLeft > 0 or webPrewarmBatchIndex < webPrewarmTotalBatches

func stepWebShaderPrewarm() -> void:
	if webPrewarmFramesLeft <= 0:
		return
	if is_instance_valid(webPrewarmBatchContainer):
		webPrewarmBatchContainer.queue_free()
		webPrewarmBatchContainer = null
	if webPrewarmBatchIndex >= webPrewarmTotalBatches:
		finishWebShaderPrewarm(true)
		return
	var batchDict: Dictionary = webPrewarmBatches[webPrewarmBatchIndex]
	webPrewarmBatchIndex += 1
	webPrewarmFramesLeft = (webPrewarmTotalBatches - webPrewarmBatchIndex) + 1
	if bool(batchDict["post"]):
		ensureWebPrewarmRig()
		webPrewarmBatchContainer = Node3D.new()
		webPrewarmBatchContainer.name = "PrewarmBatch_LabelSprite"
		webPrewarmRig.add_child(webPrewarmBatchContainer)
		var l3d: Label3D = Label3D.new()
		l3d.text = "A"
		l3d.pixel_size = 0.0002
		l3d.shaded = false
		l3d.double_sided = true
		l3d.position = Vector3(0.0, 0.0, 0.0)
		webPrewarmBatchContainer.add_child(l3d)
		var l3dLit: Label3D = Label3D.new()
		l3dLit.text = "A"
		l3dLit.pixel_size = 0.0002
		l3dLit.shaded = true
		l3dLit.double_sided = true
		l3dLit.position = Vector3(0.002, 0.0, 0.0)
		webPrewarmBatchContainer.add_child(l3dLit)
		var sp3d: Sprite3D = Sprite3D.new()
		sp3d.texture = preload("res://#Template/[Textures]/CrownInside.png")
		sp3d.pixel_size = 0.0001
		sp3d.position = Vector3(-0.002, 0.0, 0.0)
		webPrewarmBatchContainer.add_child(sp3d)
		if is_instance_valid(mvDirection):
			mvDirection.set("forcePrewarmPost", true)
			if mvDirectionAcceptsRhythm:
				mvDirection.call("updateWorld", songTime, 0.0, lastRhythmState)
			else:
				mvDirection.call("updateWorld", songTime, 0.0)
		return
	ensureWebPrewarmRig()
	if is_instance_valid(webPrewarmOmniLight):
		webPrewarmOmniLight.visible = false
	webPrewarmBatchContainer = Node3D.new()
	webPrewarmBatchContainer.name = "PrewarmBatch_%d" % webPrewarmBatchIndex
	webPrewarmRig.add_child(webPrewarmBatchContainer)
	var items: Array = batchDict["items"] as Array
	var meshIdx: int = 0
	var mmIdx: int = 0
	for rawEntry: Variant in items:
		var entry: Dictionary = rawEntry as Dictionary
		var mat: Material = entry["mat"] as Material
		var castsShadow: bool = bool(entry["shadow"])
		var isMM: bool = bool(entry["isMM"])
		if isMM:
			var mm: MultiMesh = MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			var uCol: bool = bool(entry.get("mmCol", false))
			var uCust: bool = bool(entry.get("mmCust", false))
			mm.use_colors = uCol
			mm.use_custom_data = uCust
			mm.mesh = webPrewarmMesh
			mm.instance_count = 1
			mm.set_instance_transform(0, Transform3D.IDENTITY)
			if uCol:
				mm.set_instance_color(0, Color.WHITE)
			if uCust:
				mm.set_instance_custom_data(0, Color(0.0, 0.0, 0.0, 0.0))
			var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = mat
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if castsShadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.extra_cull_margin = 100.0
			mmi.position = Vector3(float(mmIdx % 12) * 0.001, -0.01 - float(mmIdx / 12) * 0.001, 0.0)
			webPrewarmBatchContainer.add_child(mmi)
			mmIdx += 1
		else:
			var q: MeshInstance3D = MeshInstance3D.new()
			q.mesh = webPrewarmMesh
			q.material_override = mat
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if castsShadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			q.extra_cull_margin = 100.0
			q.position = Vector3(float(meshIdx % 12) * 0.001, float(meshIdx / 12) * 0.001, 0.0)
			webPrewarmBatchContainer.add_child(q)
			meshIdx += 1

func finishWebShaderPrewarm(markCompleted: bool = true) -> void:
	webPrewarmFramesLeft = 0
	if markCompleted:
		webShaderPrewarmCompleted = true
	webPrewarmQueue.clear()
	webPrewarmBatches.clear()
	webPrewarmBatchIndex = 0
	webPrewarmTotalBatches = 0
	webPrewarmPostPending = false
	webPrewarmPostFrames = 0
	webPrewarmActiveNeedsOmniOff = false
	webPrewarmCooldown = 0
	if is_instance_valid(webPrewarmBatchContainer):
		webPrewarmBatchContainer.queue_free()
		webPrewarmBatchContainer = null
	if is_instance_valid(webPrewarmActiveNode):
		webPrewarmActiveNode.queue_free()
		webPrewarmActiveNode = null
	webPrewarmOmniLight = null
	if is_instance_valid(webPrewarmRig):
		webPrewarmRig.queue_free()
		webPrewarmRig = null
	if is_instance_valid(mvDirection) and bool(mvDirection.get("forcePrewarmPost")):
		mvDirection.set("forcePrewarmPost", false)
		applyPerformanceProfile()

func getWebPrepareStatusText() -> String:
	if not bgBuildComplete:
		var pct: int = clampi(int(round(float(bgBuildStep) * 10.0)), 5, 95)
		return "正在准备关卡 %d%%..." % pct
	if isWebShaderPrewarmActive():
		return "正在预热着色器 %d/%d..." % [mini(webPrewarmBatchIndex, webPrewarmTotalBatches), maxi(1, webPrewarmTotalBatches)]
	if not isWebMusicReady():
		return "正在加载音频..."
	return ""

func requestStart(auto: bool = false) -> void:
	if counting or running or turns.is_empty():
		return
	idleStartPageSnapped = false
	unlockWebAudioOnGesture()
	uiTransitionGeneration += 1
	dismissStartPageAnimated()
	awaitingReviveStart = false
	setAutoCompleteEnabled(auto, false)
	counting = true
	countdown = 0.05 if smokeTest else 0.32
	setPauseMenuVisible(false)
	clearDemoTrail()
	if not demoModeActive and is_instance_valid(player):
		player.noDeath = false
	if is_instance_valid(hud.modal):
		hud.modal.hide()

func begin() -> void:
	ensureWorldFullyBuilt()
	if isWebShaderPrewarmActive():
		finishWebShaderPrewarm(true)
	idleStartPageSnapped = false
	usedAutoComplete = usedAutoComplete or automatic
	runGeneration += 1
	counting = false
	awaitingReviveStart = false
	finished = false
	endingSequenceActive = false
	completePowerOff = 0.0
	if is_instance_valid(mvDirection):
		mvDirection.completionPowerOff = 0.0
	if is_instance_valid(mvGameplay) and mvGameplay.has_method("setPowerOff"):
		mvGameplay.call("setPowerOff", 0.0)
	canContinueFromFailure = false
	syncLevelUIContinueButtons()
	if smokeTest:
		player.levelData.timeScale = 1.0
	discardSoundTrack()
	LevelManager.GameState = LevelManager.GameStatus.Playing
	player.freeze = false
	player.isLive = true
	player.isEnd = false
	player.gameStarts = true
	player.allowTurn = false
	player.fly = false
	player.gravity_scale = 1.0
	player.allowCreateTail = true
	player.Speed = 0.0
	player.linear_velocity = Vector3.ZERO
	activeJump = -1
	bufferedIslandTurnTime = -1.0
	player.global_position = introStart
	PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, player.global_transform)
	player.ClearPool()
	resetTailBatchMM()
	var introYaw: float = rad_to_deg(atan2(introDirection.x, introDirection.z))
	player._currentDirection = 0
	player.rotation_degrees = Vector3(0.0, introYaw, 0.0)
	player.firstDirection = Vector3(0.0, introYaw, 0.0)
	player.secondDirection = Vector3(0.0, introYaw, 0.0)
	player.CreateTail()
	var offsetSec: float = float(offsetMs) / 1000.0
	outputLatencySeconds = getAudioOutputLatency()
	introPauseDuration = maxf(0.0, -offsetSec)
	introAudioStarted = false
	introGlidedSeconds = 0.0
	awaitingDelayedAudio = false
	preAudioSongTime = 0.0
	running = true
	introActive = true
	introElapsed = 0.0
	songTime = 0.0
	manualClock = 0.0
	audioClock = 0.0
	audioEnded = false
	mvGameplay.restoreAt(0.0)
	nextTurn = 0
	manualExpectedTurn = 0
	manualOnBeatAssist = false
	lastGroundedSongTime = 0.0
	previousPlayerPosition = player.global_position
	snapCameraAndLookTo(0.0)
	hud.timingLabel.text = formatIntroCountdown(introPauseDuration + INTRO_SECONDS, introPauseDuration > 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	syncTouchPauseButtonVisibility()
	if captureTime > 0.0:
		seekTo(captureTime)

func discardSoundTrack() -> void:
	introAudioStarted = false
	awaitingDelayedAudio = false
	preAudioSongTime = 0.0
	if not is_instance_valid(player):
		return
	var oldTrack: AudioStreamPlayer = player.SoundTrack
	player.SoundTrack = null
	if oldTrack != null and is_instance_valid(oldTrack):
		if oldTrack.finished.is_connected(onAudioFinished):
			oldTrack.finished.disconnect(onAudioFinished)
		oldTrack.stop()
		oldTrack.stream_paused = false
		oldTrack.stream = null
		var parentNode: Node = oldTrack.get_parent()
		if parentNode != null:
			parentNode.remove_child(oldTrack)
		oldTrack.queue_free()

func getWebAudioBridge() -> Variant:
	if not OS.has_feature("web"):
		return null
	if webAudioBridge == null:
		webAudioBridge = JavaScriptBridge.get_interface("__wemAudio")
	return webAudioBridge

func getAudioOutputLatency() -> float:
	if OS.has_feature("web"):
		var bridge: Variant = getWebAudioBridge()
		if bridge != null:
			var lat: float = float(bridge.getLatency())
			if is_finite(lat):
				return clampf(lat, 0.0, 1.2)
		return clampf(AudioServer.get_output_latency(), 0.0, 1.2)
	return maxf(0.0, AudioServer.get_output_latency())

func startMusicSyncedToSongTime(targetSongTime: float) -> void:
	var offsetSec: float = float(offsetMs) / 1000.0
	var pitchScale: float = player.levelData.timeScale if (is_instance_valid(player) and player.levelData != null) else 1.0
	var safePitch: float = maxf(pitchScale, 0.001)
	var desiredAudioPos: float = targetSongTime - offsetSec
	if desiredAudioPos < 0.0:
		discardSoundTrack()
		preAudioSongTime = targetSongTime
		awaitingDelayedAudio = true
		maybeStartDelayedAudio(safePitch)
	else:
		awaitingDelayedAudio = false
		preAudioSongTime = 0.0
		startMusicAt(clampf(desiredAudioPos, 0.0, maxf(0.0, duration - 0.05)), false)

func sampleLiveAudioTime() -> float:
	if not is_instance_valid(player) or not is_instance_valid(player.SoundTrack):
		return 0.0
	var pitch: float = player.SoundTrack.pitch_scale
	if OS.has_feature("web"):
		var bridge: Variant = getWebAudioBridge()
		if bridge != null:
			var audible: float = float(bridge.getMusicAudibleTime())
			if is_finite(audible) and audible > -900.0:
				return audible
		return player.SoundTrack.get_playback_position() - getAudioOutputLatency() * pitch
	var mixBefore: float = AudioServer.get_time_since_last_mix()
	var pos: float = player.SoundTrack.get_playback_position()
	var mixAfter: float = AudioServer.get_time_since_last_mix()
	if mixAfter < mixBefore:
		pos = player.SoundTrack.get_playback_position()
	return pos + (mixAfter - outputLatencySeconds) * pitch

func formatIntroCountdown(remainingToGate: float, isHoldingForOffset: bool) -> String:
	var clampedRemaining: float = maxf(remainingToGate, 0.0)
	if isHoldingForOffset:
		return "EXECUTING IN %.1f s  ·  %+d ms" % [clampedRemaining, offsetMs]
	if offsetMs == 0:
		return "MUSIC IN %.1f s" % clampedRemaining
	return "EXECUTING IN %.1f s" % clampedRemaining

func maybeStartDelayedAudio(safePitch: float) -> void:
	if not awaitingDelayedAudio:
		return
	var offsetSec: float = float(offsetMs) / 1000.0
	var mixNow: float = 0.0 if OS.has_feature("web") else AudioServer.get_time_since_last_mix()
	outputLatencySeconds = getAudioOutputLatency()
	var audioTriggerSongTime: float = offsetSec + (mixNow - outputLatencySeconds) * safePitch
	if preAudioSongTime >= audioTriggerSongTime:
		var startOvershoot: float = maxf(0.0, preAudioSongTime - audioTriggerSongTime)
		var syncedClock: float = preAudioSongTime
		startMusicAt(startOvershoot, false)
		introAudioStarted = is_instance_valid(player.SoundTrack)
		awaitingDelayedAudio = false
		preAudioSongTime = 0.0
		audioClock = maxf(audioClock, syncedClock)

func startMusicAt(startSec: float, compensateOutputLatency: bool = true) -> void:
	if not is_instance_valid(player) or player.levelData == null or player.levelData.levelAudioClip == null:
		return
	discardSoundTrack()
	var freshTrack: AudioStreamPlayer = AudioStreamPlayer.new()
	freshTrack.name = "SoundTrack"
	freshTrack.stream = player.levelData.levelAudioClip
	freshTrack.bus = "Master"
	freshTrack.pitch_scale = player.levelData.timeScale
	freshTrack.volume_db = linear_to_db(maxf(player.musicVolume, 0.001))
	if OS.has_feature("web"):
		freshTrack.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE
	add_child(freshTrack)
	player.SoundTrack = freshTrack
	outputLatencySeconds = getAudioOutputLatency()
	var adjusted: float = maxf(0.0, startSec - outputLatencySeconds) if compensateOutputLatency else maxf(0.0, startSec)
	freshTrack.play(adjusted)
	freshTrack.finished.connect(onAudioFinished)

func finishIntro(overshootSec: float = 0.0) -> void:
	introActive = false
	introCompleted = true
	introElapsed = introPauseDuration + INTRO_SECONDS
	introGlidedSeconds = INTRO_SECONDS
	var clampedOvershoot: float = clampf(overshootSec, 0.0, 0.022)
	var offsetSec: float = float(offsetMs) / 1000.0
	var pitchScale: float = player.levelData.timeScale if (is_instance_valid(player) and player.levelData != null) else 1.0
	var safePitch: float = maxf(pitchScale, 0.001)
	player.linear_velocity = Vector3.ZERO
	player.Speed = 0.0
	player.allowTurn = true
	if not isWebProfileActive():
		mvGameplay.restoreAt(0.0)
	nextTurn = 0
	manualExpectedTurn = 0
	syncHeading()
	songTime = clampedOvershoot
	audioClock = clampedOvershoot
	manualClock = clampedOvershoot
	audioEnded = false
	lastGroundedSongTime = clampedOvershoot
	var startPos: Vector3 = positionOnSegment(clampedOvershoot, 0)
	startPos.y = START.y
	player.global_position = startPos
	PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, player.global_transform)
	seatPlayerOnSlope(clampedOvershoot)
	previousPlayerPosition = player.global_position
	hud.timingLabel.text = ""
	if not automatic and not isNonDesktopPlatform():
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	syncTouchPauseButtonVisibility()
	if offsetSec > 0.0 and not introAudioStarted:
		preAudioSongTime = clampedOvershoot
		awaitingDelayedAudio = true
		maybeStartDelayedAudio(safePitch)
	else:
		awaitingDelayedAudio = false
		preAudioSongTime = 0.0
		if not introAudioStarted or not is_instance_valid(player.SoundTrack):
			startMusicAt(maxf(0.0, -offsetSec + clampedOvershoot), false)
			introAudioStarted = is_instance_valid(player.SoundTrack)

func seekTo(time: float, clearExistingTail: bool = true) -> void:
	endingSequenceActive = false
	completePowerOff = 0.0
	if is_instance_valid(mvDirection):
		mvDirection.completionPowerOff = 0.0
	if is_instance_valid(mvGameplay) and mvGameplay.has_method("setPowerOff"):
		mvGameplay.call("setPowerOff", 0.0)
	mvGameplay.restoreAt(time)
	introActive = false
	awaitingDelayedAudio = false
	preAudioSongTime = 0.0
	player.allowTurn = true
	nextTurn = turns.bsearch(time)
	manualExpectedTurn = nextTurn
	manualOnBeatAssist = false
	songTime = time
	manualClock = time
	audioClock = time
	audioEnded = false
	if clearExistingTail:
		activeJump = -1
		bufferedIslandTurnTime = -1.0
		player.gravity_scale = 1.0
	if activeJump < 0:
		player.gravity_scale = 1.0
		var targetPos: Vector3 = routePosition(time)
		var surf: Dictionary = floorSurfaceAt(targetPos)
		if not surf.is_empty():
			targetPos.y = float(surf["position"].y) + 0.5
		player.global_position = targetPos
		PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, player.global_transform)
	previousPlayerPosition = player.global_position
	syncHeading()
	if clearExistingTail:
		cameraTarget = player.global_position + Vector3(6.0, 0.0, 6.0)
		player.ClearPool()
		resetTailBatchMM()
		if player.allowCreateTail:
			player.CreateTail()
	if running:
		startMusicSyncedToSongTime(time)
	elif player.SoundTrack:
		player.SoundTrack.seek(maxf(0.0, time - float(offsetMs) / 1000.0))
		outputLatencySeconds = getAudioOutputLatency()

func onRevive() -> void:
	if suppressReviveCallback:
		return
	idleStartPageSnapped = false
	usedCheckpoint = true
	runGeneration += 1
	uiTransitionGeneration += 1
	discardSoundTrack()
	var cp: Checkpoint = LevelManager.currentCheckpoint as Checkpoint
	var targetTime: float = cp.GameTime if cp != null else LevelManager.musicCheckpointTime
	targetTime = clampf(targetTime, 0.0, duration - 0.5)

	get_tree().paused = false
	paused = false
	counting = false
	introActive = false
	running = false
	finished = false
	awaitingReviveStart = true
	reviveSongTime = targetTime
	songTime = targetTime
	manualClock = targetTime
	audioClock = targetTime
	audioEnded = false
	lastGroundedSongTime = targetTime
	activeJump = -1
	bufferedIslandTurnTime = -1.0
	player.allowCreateTail = true
	player.fly = false
	player.gravity_scale = 1.0
	player.Speed = 0.0
	player.linear_velocity = Vector3.ZERO

	mvGameplay.restoreAt(targetTime)
	nextTurn = turns.bsearch(targetTime)
	manualExpectedTurn = nextTurn
	manualOnBeatAssist = false
	var revivePos: Vector3 = routePosition(targetTime)
	var surf: Dictionary = floorSurfaceAt(revivePos)
	if not surf.is_empty():
		revivePos.y = float(surf["position"].y) + 0.5
	player.global_position = revivePos
	syncHeading()
	PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, player.global_transform)
	previousPlayerPosition = player.global_position

	for i: int in range(jumpPads.size()):
		if float(jumpWindows[i]["start"]) >= targetTime - 0.15:
			jumpPads[i].used = false
			jumpRecords[i]["launched"] = false
			jumpRecords[i]["landed"] = false
			jumpRecords[i]["maximum_height"] = 0.0
			jumpRecords[i]["maximum_drop"] = 0.0

	gemCount = LevelManager.gem
	crownCount = LevelManager.crown
	currentChapter = stageAt(targetTime)
	if is_instance_valid(hud.modal):
		hud.modal.hide()
	hud.timingLabel.text = "点击 / 空格  从检查点继续  ·  %s" % formatSongTimestamp(targetTime)

	# Restore custom WorldExecuteMe Environment & 3-value DirectionalLight3D after Checkpoint._restore_fog/_restore_light
	$WorldEnvironment.environment = environment
	camera.environment = environment
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_aerial_perspective = 0.0
	environment.fog_depth_begin = 44.0
	environment.fog_depth_end = 84.0
	environment.fog_depth_curve = 0.90
	environment.fog_sky_affect = 0.15
	applyShadowSettings()
	snapCameraAndLookTo(targetTime)

	if automatic:
		call_deferred("resumeFromRevive")

func resumeFromRevive() -> void:
	if not awaitingReviveStart:
		return
	usedAutoComplete = usedAutoComplete or automatic
	if reviveSongTime <= 0.0:
		begin()
		return
	awaitingReviveStart = false
	finished = false
	running = true
	LevelManager.GameState = LevelManager.GameStatus.Playing
	player.freeze = false
	player.isLive = true
	player.isEnd = false
	player.gameStarts = true
	player.allowTurn = true
	player.allowCreateTail = true
	player.gravity_scale = 1.0
	player.Speed = 0.0
	player.linear_velocity = Vector3.ZERO
	syncHeading()
	PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, player.global_transform)
	player.ClearPool()
	resetTailBatchMM()
	player.CreateTail()
	player.emitGameEvent(1)
	songTime = reviveSongTime
	manualClock = reviveSongTime
	audioClock = reviveSongTime
	audioEnded = false
	previousPlayerPosition = player.global_position
	if is_instance_valid(hud) and is_instance_valid(hud.timingLabel):
		hud.timingLabel.text = ""
	if not automatic and not isNonDesktopPlatform():
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	syncTouchPauseButtonVisibility()
	unlockWebAudioOnGesture()
	startMusicSyncedToSongTime(reviveSongTime)

func getSongTime() -> float:
	if paused or awaitingReviveStart or (demoModeActive and (demoPaused or demoScrubbing or demoAtEnd)):
		return songTime
	if introActive:
		return 0.0
	if awaitingDelayedAudio:
		audioClock = maxf(audioClock, maxf(songTime, maxf(0.0, preAudioSongTime)))
		return audioClock
	if not player.SoundTrack:
		return songTime
	if audioEnded:
		var elapsed: float = float(Time.get_ticks_usec() - audioEndTick) / 1000000.0
		audioClock = maxf(audioClock, maxf(songTime, duration + float(offsetMs) / 1000.0 + elapsed * player.SoundTrack.pitch_scale))
		return audioClock
	var candidate: float = sampleLiveAudioTime() + float(offsetMs) / 1000.0
	audioClock = maxf(audioClock, maxf(songTime, maxf(0.0, candidate)))
	return audioClock

func onAudioFinished() -> void:
	if running and not introActive:
		audioEnded = true
		audioEndTick = Time.get_ticks_usec()

func routePosition(time: float) -> Vector3:
	return positionOnSegment(time, turns.bsearch(time, false))

func positionOnSegment(time: float, index: int) -> Vector3:
	var clampedIdx: int = clampi(index, 0, segmentVelocities.size() - 1)
	var fromTime: float = 0.0 if clampedIdx == 0 else turns[clampedIdx - 1]
	var pos: Vector3 = points[clampedIdx] + segmentVelocities[clampedIdx] * maxf(0.0, time - fromTime)
	pos.y = plateauHeightAt(clampf(time, 0.0, duration))
	return pos

func onTurn() -> void:
	if not running or introActive or automatic:
		return
	var now: float = songTime
	var nearestIdx: int = clampi(turns.bsearch(now), 0, maxi(0, turns.size() - 1))
	if nearestIdx > 0 and absf(now - turns[nearestIdx - 1]) < absf(now - turns[nearestIdx]):
		nearestIdx -= 1
	var error: float = (now - turns[nearestIdx]) if not turns.is_empty() else 0.0
	errorTotal += absf(error)
	manualTapCount += 1
	nextTurn += 1
	hud.timingLabel.text = ""

func updateWebPerfTelemetry(delta: float) -> void:
	if not webPerfTelemetryEnabled or not OS.has_feature("web"):
		return
	webPerfTelemetryTimer += delta
	if webPerfTelemetryTimer < 0.5:
		return
	webPerfTelemetryTimer = 0.0
	var procMs: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var physMs: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var dc: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var audible: float = -1.0
	var driftStr: String = ""
	var bridge: Variant = getWebAudioBridge()
	if bridge != null:
		audible = float(bridge.getMusicAudibleTime())
	if audible > -900.0:
		var driftMs: int = roundi((songTime - (audible + float(offsetMs) / 1000.0)) * 1000.0)
		driftStr = " a:%.2f d:%+dms" % [audible, driftMs]
	var warmTag: String = ""
	if not bgBuildComplete:
		warmTag = " bg:%d" % bgBuildStep
	elif isWebShaderPrewarmActive():
		warmTag = " pw:%d/%d" % [webPrewarmBatchIndex, webPrewarmTotalBatches]
	var lineStr: String = "c:%.1f gd:%.1f p:%.1f dc:%d t:%.2f q:%d%s%s" % [procMs, webLastGdProcMs, physMs, dc, songTime, GraphicsQuality.qualityLevel, warmTag, driftStr]
	JavaScriptBridge.eval("window.__wemPerf = %s;" % JSON.stringify(lineStr), true)

func _process(delta: float) -> void:
	var _gdT0: int = Time.get_ticks_usec() if webPerfTelemetryEnabled else 0
	if isWebProfileActive() and not running and not paused and not demoModeActive and not isChartStudioOpen():
		var yieldForUiClick: bool = (not counting) and (Time.get_ticks_usec() - lastStartPageUiClickUsec < 350000)
		if not yieldForUiClick:
			if not bgBuildComplete:
				if bgStartFramesWaited < 2 and not counting:
					bgStartFramesWaited += 1
				else:
					stepBackgroundWorldBuild(250000)
					if bgBuildComplete and not webShaderPrewarmCompleted:
						startWebShaderPrewarm()
			elif isWebShaderPrewarmActive():
				stepWebShaderPrewarm()
	syncTouchPauseButtonVisibility()
	if paused:
		updateWebPerfTelemetry(delta)
		return
	if counting:
		countdown -= delta
		if countdown <= 0.0:
			if bgBuildComplete and not isWebShaderPrewarmActive() and isWebMusicReady():
				hud.timingLabel.text = ""
				begin()
			else:
				hud.timingLabel.text = getWebPrepareStatusText()
		else:
			hud.timingLabel.text = "EXECUTING IN %d" % maxi(1, ceili(countdown))
	if running:
		player.Speed = 0.0
		if introActive:
			introElapsed += delta
			var offsetSec: float = float(offsetMs) / 1000.0
			var pitchScale: float = player.levelData.timeScale if (is_instance_valid(player) and player.levelData != null) else 1.0
			var safePitch: float = maxf(pitchScale, 0.001)
			var audioTargetElapsed: float = INTRO_SECONDS + maxf(0.0, offsetSec)
			var mixNow: float = 0.0 if OS.has_feature("web") else AudioServer.get_time_since_last_mix()
			if not introAudioStarted:
				outputLatencySeconds = getAudioOutputLatency()
			var audioTriggerElapsed: float = audioTargetElapsed + mixNow - outputLatencySeconds / safePitch
			if not introAudioStarted and introElapsed >= audioTriggerElapsed:
				var startOvershoot: float = maxf(0.0, (introElapsed - audioTriggerElapsed) * safePitch)
				startMusicAt(startOvershoot, false)
				introAudioStarted = is_instance_valid(player.SoundTrack)

			var totalIntroDuration: float = introPauseDuration + INTRO_SECONDS
			var traveled: float = 0.0
			var gateOvershoot: float = 0.0
			var reachedGate: bool = false
			if introAudioStarted and is_instance_valid(player.SoundTrack) and offsetSec <= 0.0:
				var audioPosSec: float = sampleLiveAudioTime()
				var audioSongTime: float = audioPosSec + offsetSec
				var audioTraveled: float = INTRO_SECONDS + audioSongTime
				if audioTraveled <= 0.0:
					traveled = 0.0
				else:
					introGlidedSeconds = maxf(introGlidedSeconds, minf(audioTraveled, INTRO_SECONDS))
					traveled = introGlidedSeconds
				if audioSongTime >= 0.0:
					reachedGate = true
					gateOvershoot = audioSongTime
				elif OS.has_feature("web") and introElapsed >= totalIntroDuration + maxf(0.35, outputLatencySeconds + 0.25):
					reachedGate = true
					gateOvershoot = 0.0
			else:
				var elapsedTraveled: float = maxf(0.0, introElapsed - introPauseDuration)
				introGlidedSeconds = maxf(introGlidedSeconds, minf(elapsedTraveled, INTRO_SECONDS))
				traveled = introGlidedSeconds
				if introElapsed >= totalIntroDuration:
					reachedGate = true
					gateOvershoot = maxf(0.0, introElapsed - totalIntroDuration)

			var introPos: Vector3 = introStart + introDirection * (SPEED * traveled)
			introPos.y = player.global_position.y
			player.global_position = introPos
			player._syncPhysicsXZ()
			seatPlayerOnSlope(0.0)
			previousPlayerPosition = player.global_position
			var holdingAtStart: bool = traveled <= 0.0001 and introPauseDuration > 0.0
			var remainingToGate: float = maxf(INTRO_SECONDS - traveled, 0.0)
			if holdingAtStart:
				if introAudioStarted and is_instance_valid(player.SoundTrack) and offsetSec <= 0.0:
					remainingToGate = maxf(-(sampleLiveAudioTime() + offsetSec), 0.0)
				else:
					remainingToGate = maxf(totalIntroDuration - introElapsed, 0.0)
			hud.timingLabel.text = formatIntroCountdown(remainingToGate, holdingAtStart)
			if reachedGate:
				finishIntro(gateOvershoot)
		else:
			if awaitingDelayedAudio:
				var pitchScaleNow: float = player.levelData.timeScale if (is_instance_valid(player) and player.levelData != null) else 1.0
				var safePitchNow: float = maxf(pitchScaleNow, 0.001)
				preAudioSongTime += delta * safePitchNow
				maybeStartDelayedAudio(safePitchNow)
			songTime = getSongTime()
			if is_instance_valid(mvGameplay):
				mvGameplay.moveBridges(songTime)
			if automatic:
				while nextTurn < turns.size() and songTime >= turns[nextTurn]:
					performTurn(true)
					nextTurn += 1
					syncHeading()
				if running:
					var audioPosition: Vector3 = positionOnSegment(songTime, nextTurn)
					audioPosition.y = player.global_position.y
					player.global_position = audioPosition
					player._syncPhysicsXZ()
					seatPlayerOnSlope(songTime)
			else:
				advanceManualPosition(songTime)
			if running and activeJump >= 0 and activeJump < airborneEvents.size():
				syncActiveAirborneTrajectory(songTime)
			if running:
				updatePhysicalActions(previousPlayerPosition, player.global_position, delta)
				previousPlayerPosition = player.global_position
			var offDeckFreefall: bool = activeJump < 0 and not inGap(songTime) and not player.checkGrounded() and floorSurfaceAt(player.global_position).is_empty()
			var fallLimit: float = 9.8 if activeJump >= 0 else (0.62 if offDeckFreefall else 1.35)
			var refFloorY: float = heightAt(songTime)
			if activeJump >= 0 and activeJump < airborneEvents.size():
				refFloorY = minf(float(airborneEvents[activeJump]["startY"]), float(airborneEvents[activeJump]["endY"]))
			if running and not demoModeActive and player.position.y < refFloorY - fallLimit:
				fail("The line fell from the platform.", LevelManager.DieReason.Border)
			if running:
				if demoModeActive and demoTrailAnchorTime >= 0.0 and is_instance_valid(demoTrailMesh) and demoTrailMesh.visible and songTime - demoTrailAnchorTime > 12.0:
					demoTrailMesh.visible = false
			if running and isFinalPyramidEntryLocked() and is_instance_valid(player) and player.allowTurn:
				player.allowTurn = false
			if running and songTime >= duration:
				if demoModeActive:
					onDemoReachedEnd()
				else:
					complete()

	updateWebPerfTelemetry(delta)
	if not running and not counting and not demoModeActive and not endingSequenceActive and not awaitingReviveStart and not isChartStudioOpen() and isStartPageVisible() and bgBuildComplete and not isWebShaderPrewarmActive() and songTime <= 0.0001:
		if idleStartPageSnapped:
			return
		idleStartPageSnapped = true

	var progress: float = clampf(songTime / duration, 0.0, 1.0)
	var chapter: int = stageAt(songTime)
	if verifyRealtime and running:
		var tick: int = Time.get_ticks_usec()
		if previousRenderTick > 0 and songTime > 1.0:
			if not realtimeFrames.has(chapter):
				realtimeFrames[chapter] = []
			realtimeFrames[chapter].append(float(tick - previousRenderTick) / 1000.0)
		previousRenderTick = tick
		if DisplayServer.get_name() != "headless" and not realtimeReportPath.is_empty() and replayCaptureIndex < replayCaptureTimes.size() and songTime >= replayCaptureTimes[replayCaptureIndex]:
			call_deferred("saveReplayCapture", replayCaptureTimes[replayCaptureIndex])
			replayCaptureIndex += 1
	if chapter != currentChapter:
		currentChapter = chapter
		changeChapter(chapter)
	var cueIdx: int = turns.bsearch(songTime)
	var nextCue: float = turns[cueIdx] - songTime if cueIdx < turns.size() else 2.0
	hud.updateReadout(progress, CHAPTERS[chapter], automatic, offsetMs, nextCue)
	var voice: float = vocalEnergy(songTime)
	updateCinematic(delta, chapter, voice)
	hud.updateVocalMeter(voice)
	gemCount = LevelManager.gem
	crownCount = LevelManager.crown
	hud.updateCollectibles(gemCount, crownCount)
	if demoModeActive:
		if is_instance_valid(hud) and is_instance_valid(hud.frameMargin):
			hud.frameMargin.visible = false
		if is_instance_valid(demoPlayer) and demoPlayer.has_method("updatePlaybackState"):
			demoPlayer.call("updatePlaybackState", songTime, demoPaused, chapter, gemCount, crownCount, demoAtEnd)
	if not capturePath.is_empty() and running and songTime > captureTime + 0.75:
		captureFrameTimes.append(delta * 1000.0)
	if not capturePath.is_empty() and not captureDone and ((captureTime <= 0.0 and not running) or (running and songTime > captureTime + 2.0)):
		captureDone = true
		call_deferred("saveCapture")
	if webPerfTelemetryEnabled:
		webLastGdProcMs = float(Time.get_ticks_usec() - _gdT0) / 1000.0

func changeChapter(index: int) -> void:
	if not edgeMaterial:
		return
	hud.accent = PALETTE[index]
	if is_instance_valid(hud.chapterBanner):
		hud.chapterBanner.visible = false
		hud.chapterBanner.modulate.a = 0.0

func tintDeathParticles() -> void:
	if not is_inside_tree():
		return
	var cubeMat: StandardMaterial3D = headMaterial.duplicate() as StandardMaterial3D
	for node: Node in get_tree().get_nodes_in_group("death_particles"):
		for meshChild: Node in node.find_children("*", "MeshInstance3D", true, false):
			(meshChild as MeshInstance3D).material_override = cubeMat

func hasReviveCheckpoint() -> bool:
	return is_instance_valid(LevelManager.currentCheckpoint) and LevelManager.checkpointCount > 0

func onPlayerDied() -> void:
	if demoModeActive:
		return
	if running:
		var colliders: Array[String] = []
		for body: Node3D in player.get_node("Area3D").get_overlapping_bodies():
			colliders.append(str(body.get_path()))
		print("PHYSICAL_HIT time=%.3f position=%s bodies=%s" % [songTime, player.position, colliders])
		fail("The line struck a visible obstacle.", LevelManager.DieReason.Hit)

func fail(reason: String, dieReason: LevelManager.DieReason = LevelManager.DieReason.Hit) -> void:
	if not running or demoModeActive:
		return
	if studioSegmentPlaytestActive:
		endStudioSegmentPlaytest(songTime)
		return
	print("PHYSICAL_FAILURE time=%.3f position=%s active_jump=%d records=%s" % [songTime, player.position, activeJump, jumpRecords])
	running = false
	finished = true
	awaitingDelayedAudio = false
	preAudioSongTime = 0.0
	activeJump = -1
	bufferedIslandTurnTime = -1.0
	if is_instance_valid(player):
		player.gravity_scale = 1.0
	lastFailSongTime = 0.0 if introActive else clampf(songTime, 0.0, maxf(0.0, duration - 0.5))
	canContinueFromFailure = true
	var pct: int = clampi(roundi(songTime / maxf(duration, 0.01) * 100.0), 0, 100)
	LevelManager.percent = pct
	var canRevive: bool = hasReviveCheckpoint()
	if player.isLive:
		player.PlayerDeath(dieReason, canRevive, dieReason == LevelManager.DieReason.Hit, dieReason == LevelManager.DieReason.Hit)
	else:
		# Player._on_Area_body_entered already invoked PlayerDeath; ensure LevelUI shows accurate songTime percentage
		if levelUI and levelUI.shown:
			levelUI.percentage.text = "%d%%" % pct
			levelUI.percentageRevive.text = "%d%%" % pct
			levelUI._set_progress(levelUI.barFill, float(pct) / 100.0)
			levelUI._set_progress(levelUI.barFillRevive, float(pct) / 100.0)
	syncLevelUIContinueButtons()
	syncTouchPauseButtonVisibility()
	call_deferred("tintDeathParticles")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not levelUI:
		hud.showMessage("PROCESS INTERRUPTED", "%s\nProgress %d%%  /  Turns %d  /  Gems %d" % [reason, pct, nextTurn, gemCount])
	if smokeTest or verifyRealtime:
		push_error("SMOKE_FAILED " + reason)
		finishSmoke(3)

func complete() -> void:
	if finished:
		return
	if studioSegmentPlaytestActive:
		endStudioSegmentPlaytest(duration)
		return
	if demoModeActive:
		onDemoReachedEnd()
		return
	var myRun: int = runGeneration
	running = false
	finished = true
	endingSequenceActive = true
	activeJump = -1
	bufferedIslandTurnTime = -1.0
	if is_instance_valid(player):
		player.gravity_scale = 1.0
		player.allowTurn = false
		player.noDeath = true
		player.isEnd = false
	canContinueFromFailure = false
	lastFailSongTime = 0.0
	LevelManager.GameState = LevelManager.GameStatus.Moving
	songTime = duration
	gemCount = LevelManager.gem
	crownCount = LevelManager.crown
	LevelManager.percent = 100
	finishObject.complete(crownCount)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Official Dancing Line Pyramid entry: lock player input, keep continuous tail growing at full speed straight
	# into the open Pyramid doorway, sweep MV power-off across "EX-E-CU-TION" without cutting or fading the song,
	# and present LevelUI only after the line has entered and the natural audio tail has settled cleanly.
	var finalDir: Vector3 = segmentVelocities[-1] if not segmentVelocities.is_empty() else Vector3.RIGHT
	finalDir.y = 0.0
	finalDir = finalDir.normalized()
	var glideStart: Vector3 = player.global_position
	var glideEnd: Vector3 = glideStart + finalDir * 16.5
	completePowerOff = 0.0
	if completeGlideTween and completeGlideTween.is_valid():
		completeGlideTween.kill()
	completeGlideTween = create_tween()
	completeGlideTween.set_parallel(true)
	completeGlideTween.tween_method(
		func(w: float) -> void:
			if is_inside_tree() and myRun == runGeneration:
				player.global_position = glideStart.lerp(glideEnd, w)
				alignTailRibbon(),
		0.0,
		1.0,
		1.18
	).set_trans(Tween.TRANS_LINEAR)
	completeGlideTween.tween_method(
		func(p: float) -> void:
			if is_inside_tree() and myRun == runGeneration:
				completePowerOff = p,
		0.0,
		1.0,
		1.10
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	# Never call AudioManager.FadeOut() or AudioManager.Stop() on completion — let "EX-E-CU-TION" and its full
	# natural studio tail finish uninterrupted (matching official Pyramid.gd).
	var waitBeforeUI: float = 1.45 if (smokeTest or verifyRealtime or DisplayServer.get_name() == "headless") else 2.95
	await get_tree().create_timer(waitBeforeUI).timeout
	if not is_inside_tree() or myRun != runGeneration:
		return
	if verifyRealtime and DisplayServer.get_name() != "headless" and not realtimeReportPath.is_empty():
		await saveReplayCapture(duration)
		if not is_inside_tree() or myRun != runGeneration:
			return

	endingSequenceActive = false
	if is_instance_valid(player):
		player.isEnd = true
	LevelManager.GameState = LevelManager.GameStatus.Completed
	LevelManager.GameOverNormal(true)
	syncLevelUIContinueButtons()
	if not levelUI:
		var meanErrMs: int = int(round(errorTotal * 1000.0 / float(maxi(manualTapCount, 1))))
		hud.showMessage("EXECUTION COMPLETE", "%s  /  %d turns  /  %d diamonds  /  %d crowns\n%s" % ["AUTOPLAY" if automatic else "LEVEL CLEARED", nextTurn, gemCount, crownCount, "Watch again or try playing." if automatic else "Mean timing error: %d ms" % meanErrMs])

	if smokeTest or verifyRealtime:
		writeRealtimeReport()
		var problems: Array[String] = verificationFailures()
		if problems.is_empty():
			print("REALTIME_OK turns=%d gems=%d crowns=%d jumps=%d completed=true" % [nextTurn, gemCount, crownCount, jumpRecords.size()])
			finishSmoke(0)
		else:
			push_error("VERIFICATION_FAILED " + "; ".join(problems))
			finishSmoke(4)

func verificationFailures() -> Array[String]:
	var problems: Array[String] = []
	if not introCompleted:
		problems.append("the pre-music intro walk did not complete")
	if gemCount != 10 or crownCount != 3:
		problems.append("expected ten diamonds and three crowns, collected %d/%d" % [gemCount, crownCount])
	if verifyRealtime:
		if mvStory.countEvents.size() != 6:
			problems.append("expected all six original-language count screen transitions")
		for event: Dictionary in mvStory.countEvents:
			if absf(float(event["time"]) - float(event["scheduled"])) > 0.12:
				problems.append("count screen %s was more than 120ms late on the song clock" % str(event["text"]))
	for index: int in range(jumpRecords.size()):
		var record: Dictionary = jumpRecords[index]
		var isDrop: bool = str(record.get("kind", "")) == "drop"
		var isIslandDrop: bool = (str(record.get("kind", "")) == "island_hop" or str(record.get("kind", "")) == "alone_hop") and float(record.get("start_y", 0.0)) > float(record.get("end_y", 0.0))
		var arcOk: bool = float(record.get("maximum_drop", 0.0)) >= 1.5 if isDrop else (
			(float(record.get("maximum_drop", 0.0)) >= 0.08 and float(record.get("maximum_height", 0.0)) <= 0.01) if isIslandDrop else float(record.get("maximum_height", 0.0)) >= 0.15
		)
		if not bool(record["launched"]) or not bool(record["landed"]) or not arcOk:
			problems.append("jump %d (%s) did not complete a physical flight and landing" % [index, str(record.get("id", ""))])
	return problems

func safeFileSha256(path: String) -> String:
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""

func writeRealtimeReport() -> void:
	var stages: Array[Dictionary] = []
	for stage: int in range(CHAPTERS.size()):
		var samples: Array = realtimeFrames.get(stage, [])
		if samples.is_empty():
			continue
		samples.sort()
		var medIdx: int = int(samples.size() / 2)
		var p95Idx: int = int(float(samples.size() - 1) * 0.95)
		stages.append({"stage": CHAPTERS[stage], "frames": samples.size(), "frame_median_ms": samples[medIdx], "frame_p95_ms": samples[p95Idx]})
	var report: Dictionary = {
		"completed": true,
		"verification_passed": verificationFailures().is_empty(),
		"verification_failures": verificationFailures(),
		"audio_pitch": player.SoundTrack.pitch_scale if player.SoundTrack else 1.0,
		"offset_ms": offsetMs,
		"automatic": automatic,
		"semantic_cache_hit": routeTable.get_meta("semantic_cache_hit", false),
		"semantic_build_seconds": routeTable.get_meta("build_seconds", 0.0),
		"engine_version": Engine.get_version_info().get("string", ""),
		"turns": nextTurn,
		"expected_turns": turns.size(),
		"gems": gemCount,
		"crowns": crownCount,
		"jumps": jumpRecords,
		"duration_seconds": duration,
		"stages": stages,
	}
	report["intro_seconds"] = INTRO_SECONDS
	report["intro_walk_meters"] = SPEED * INTRO_SECONDS
	report["route_barriers"] = barrierSegmentCount
	report["route_barrier_sections"] = barrierStats.get("sections", [])
	report["route_leave_deaths"] = routeLeaveDeaths
	report["mv_gameplay_groups"] = mvGameplay.stages.size()
	report["story_groups"] = mvStory.groups.size()
	report["count_events"] = mvStory.countEvents
	report["cached_output_latency_seconds"] = outputLatencySeconds
	report["sha256"] = {
		"level": safeFileSha256("res://Levels/WorldExecuteMe/WorldExecuteMe.gd"),
		"story": safeFileSha256("res://Levels/WorldExecuteMe/MVStoryWorld.gd"),
		"song_story": safeFileSha256("res://Levels/WorldExecuteMe/song_story.json"),
		"chart": safeFileSha256("res://Levels/WorldExecuteMe/chart.json"),
	}
	report["mv_obstacle_bodies"] = mvGameplay.body.get_child_count()
	report["ground_meshes"] = floorMeshPairs.size()
	report["ground_sections"] = trackDesign.sections.size()
	report["road_posts"] = mvGameplay.postCount
	report["road_slots"] = mvGameplay.slots.size()
	report["road_cards"] = mvGameplay.cardCount
	if not realtimeReportPath.is_empty():
		if realtimeReportPath.begins_with("res://") and (OS.has_feature("web") or OS.has_feature("standalone")):
			push_warning("Skipping realtime report write to read-only res://: " + realtimeReportPath)
		else:
			var file: FileAccess = FileAccess.open(realtimeReportPath, FileAccess.WRITE)
			if file:
				file.store_string(JSON.stringify(report, "\t"))
	print("REALTIME_METRICS " + JSON.stringify(report))

func finishSmoke(code: int) -> void:
	if player.SoundTrack:
		player.SoundTrack.stop()
		player.SoundTrack.stream = null
	await get_tree().create_timer(0.1).timeout
	if is_inside_tree():
		get_tree().quit(code)

func togglePause() -> void:
	if not running:
		return
	if not paused:
		songTime = getSongTime()
	paused = not paused
	if paused:
		pauseTick = Time.get_ticks_usec()
	elif audioEnded:
		audioEndTick += Time.get_ticks_usec() - pauseTick
	get_tree().paused = paused
	if player.SoundTrack:
		if OS.has_feature("web"):
			var audioBridge: Variant = getWebAudioBridge()
			if audioBridge != null:
				var exactPauseOff: float = -1.0 if introActive else maxf(0.0, songTime - float(offsetMs) / 1000.0)
				audioBridge.syncMusicPause(paused, exactPauseOff)
		player.SoundTrack.stream_paused = paused
	if paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		setPauseMenuVisible(true)
		hud.showMessage("PROCESS SUSPENDED", "ESC / SPACE to resume.\nR to restart from the beginning.", "RESUME", "RETRY")
	else:
		setPauseMenuVisible(false)
		if not automatic and not introActive and not isNonDesktopPlatform():
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		if is_instance_valid(hud.modal):
			hud.modal.hide()

func setFinishBlackout(active: bool) -> void:
	if not active:
		endingSequenceActive = false
		completePowerOff = 0.0
		if is_instance_valid(mvDirection):
			mvDirection.completionPowerOff = 0.0
		if is_instance_valid(mvGameplay) and mvGameplay.has_method("setPowerOff"):
			mvGameplay.call("setPowerOff", 0.0)
		if is_instance_valid(finishBlackoutLayer):
			finishBlackoutLayer.visible = false
		return
	if not is_instance_valid(finishBlackoutLayer):
		finishBlackoutLayer = CanvasLayer.new()
		finishBlackoutLayer.name = "FinishBlackoutLayer"
		finishBlackoutLayer.layer = 12
		add_child(finishBlackoutLayer)
		finishBlackoutRect = ColorRect.new()
		finishBlackoutRect.name = "HardBlackout"
		finishBlackoutRect.color = Color(0.012, 0.018, 0.028, 0.985)
		finishBlackoutRect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		finishBlackoutRect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		finishBlackoutLayer.add_child(finishBlackoutRect)
		finishBlackoutLabel = Label.new()
		finishBlackoutLabel.name = "TerminalPrompt"
		finishBlackoutLabel.text = "> world.execute(me);_"
		finishBlackoutLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		finishBlackoutLabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		finishBlackoutLabel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		finishBlackoutLabel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		finishBlackoutLabel.add_theme_color_override("font_color", Color("4ee6f2"))
		finishBlackoutLabel.add_theme_font_size_override("font_size", 28)
		finishBlackoutLayer.add_child(finishBlackoutLabel)
	finishBlackoutLayer.visible = true

func resetLevelInPlace(auto: bool = false) -> void:
	idleStartPageSnapped = false
	usedAutoComplete = false
	usedContinue = false
	usedCheckpoint = false
	setFinishBlackout(false)
	runGeneration += 1
	get_tree().paused = false
	paused = false
	setPauseMenuVisible(false)
	clearDemoTrail()
	if not demoModeActive and is_instance_valid(player):
		player.noDeath = false
	counting = false
	running = false
	finished = false
	awaitingReviveStart = false
	canContinueFromFailure = false
	lastFailSongTime = 0.0
	syncLevelUIContinueButtons()
	introActive = false
	introElapsed = 0.0
	introPauseDuration = 0.0
	introAudioStarted = false
	introGlidedSeconds = 0.0
	awaitingDelayedAudio = false
	preAudioSongTime = 0.0
	introCompleted = false
	setAutoCompleteEnabled(auto, false)

	if completeGlideTween and completeGlideTween.is_valid():
		completeGlideTween.kill()

	discardSoundTrack()

	# Reset LevelManager & trigger revive listeners at checkpointCount = 0 so all collected Gems restore cleanly
	LevelManager.reset_to_defaults()
	suppressReviveCallback = true
	LevelManager.emit_revive()
	suppressReviveCallback = false
	get_tree().call_group("death_particles", "queue_free")

	for behavior: Node in collectibles:
		if behavior is CrownCheckpoint:
			var cp: CrownCheckpoint = behavior as CrownCheckpoint
			cp._stop_crown_animations()
			cp._stop_particles()
			cp.used = false
			cp.usedRevive = false
			cp.usedParticalDisappear = false
			if is_instance_valid(cp.crownMeshRenderer):
				cp.crownMeshRenderer.visible = true
			if is_instance_valid(cp.crownRenderer):
				cp.crownRenderer.modulate.a = 0.0
			var cpArea: BaseTrigger = cp.get_parent() as BaseTrigger
			if cpArea:
				cpArea.used = false
				cpArea.monitoring = true
		elif behavior.has_method("resetCollectible"):
			behavior.call("resetCollectible")
		else:
			behavior.set("got", false)
			var vis: MeshInstance3D = behavior.get("visual") as MeshInstance3D
			if is_instance_valid(vis):
				vis.visible = true
			var bArea: BaseTrigger = behavior.get_parent() as BaseTrigger
			if bArea:
				bArea.used = false
				bArea.monitoring = true

	for i: int in range(jumpPads.size()):
		jumpPads[i].used = false
		jumpRecords[i]["launched"] = false
		jumpRecords[i]["landed"] = false
		jumpRecords[i]["maximum_height"] = 0.0
		jumpRecords[i]["maximum_drop"] = 0.0
	activeJump = -1
	bufferedIslandTurnTime = -1.0

	if finishObject:
		if finishObject.has_method("resetFinish"):
			finishObject.call("resetFinish")
		else:
			finishObject.set("completed", false)
			finishObject.set("completionElapsed", -1.0)

	if mvStory:
		mvStory.set("lastCountStep", -1)
		var events: Variant = mvStory.get("countEvents")
		if events is Array:
			(events as Array).clear()

	if levelUI:
		var preservedTimeScale: float = Engine.time_scale
		levelUI.shown = false
		levelUI.replayRequested = false
		levelUI.visible = false
		levelUI._reset_ui()
		if preservedTimeScale > 1.01:
			Engine.time_scale = preservedTimeScale
		levelUI.hideScreen.color.a = 0.0
		levelUI.hideScreen.mouse_filter = Control.MOUSE_FILTER_IGNORE

	songTime = 0.0
	manualClock = 0.0
	audioClock = 0.0
	audioEnded = false
	mvGameplay.restoreAt(0.0)
	nextTurn = 0
	manualExpectedTurn = 0
	manualOnBeatAssist = false
	updateVoidTileMaterialization(0.0)
	errorTotal = 0.0
	manualTapCount = 0
	gemCount = 0
	crownCount = 0
	currentChapter = -1
	lastGroundedSongTime = 0.0

	player.freeze = false
	player.isLive = true
	player.isEnd = false
	player.gameStarts = false
	player.delayApplied = false
	player.fly = false
	player.gravity_scale = 1.0
	player.allowCreateTail = true
	player.allowTurn = false
	player.Speed = 0.0
	player.linear_velocity = Vector3.ZERO
	player.ClearPool()
	resetTailBatchMM()
	var pMesh: MeshInstance3D = player.get_node_or_null("MeshInstance3D") as MeshInstance3D
	if is_instance_valid(pMesh):
		pMesh.visible = true
	player.global_position = START
	syncHeading()
	PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, player.global_transform)
	previousPlayerPosition = START
	snapCameraAndLookTo(0.0)
	if is_instance_valid(hud.modal):
		hud.modal.hide()
	hud.timingLabel.text = ""

func retry(auto: bool = false) -> void:
	uiTransitionGeneration += 1
	if turns.is_empty():
		get_tree().paused = false
		LevelManager.reset_to_defaults()
		AudioManager.Stop()
		get_tree().set_meta("worldExecuteAuto", auto)
		get_tree().reload_current_scene()
		return
	resetLevelInPlace(auto)
	requestStart(auto)

func adjustAudioOffsetMs(deltaMs: int) -> void:
	var oldOffset: int = offsetMs
	offsetMs = offsetMs + deltaMs
	var appliedDeltaSec: float = float(offsetMs - oldOffset) / 1000.0
	if appliedDeltaSec != 0.0 and not introActive:
		audioClock = maxf(0.0, audioClock + appliedDeltaSec)
		songTime = maxf(0.0, songTime + appliedDeltaSec)
		manualClock = maxf(0.0, manualClock + appliedDeltaSec)
		if awaitingDelayedAudio:
			preAudioSongTime = maxf(0.0, preAudioSongTime + appliedDeltaSec)
	elif introActive and introGlidedSeconds <= 0.0 and not introAudioStarted:
		introPauseDuration = maxf(0.0, -float(offsetMs) / 1000.0)
	player.musicDelay = float(offsetMs) / 1000.0
	SetLatency.save_settings(player.musicDelay, player.musicVolume)
	var startPage: StartPage = player.get_node_or_null("StartPage") as StartPage
	if startPage and startPage.visible:
		startPage.set_setting("latency", player.musicDelay)
	syncPauseMenuReadouts()

func toggleFullscreen() -> void:
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func isPointOverControlTree(ctrl: Control, pt: Vector2) -> bool:
	if not is_instance_valid(ctrl) or not ctrl.visible:
		return false
	if ctrl.mouse_filter == Control.MOUSE_FILTER_STOP and ctrl.get_global_rect().has_point(pt):
		return true
	for child: Node in ctrl.get_children():
		if child is Control and isPointOverControlTree(child as Control, pt):
			return true
	return false

func isPointOverInteractiveUI(pt: Vector2) -> bool:
	if is_instance_valid(touchPauseButton) and touchPauseButton.visible and touchPauseButton.get_global_rect().has_point(pt):
		return true
	if is_instance_valid(pauseOverlay) and pauseOverlay.visible:
		return true
	if is_instance_valid(levelUI) and (levelUI.visible or levelUI.shown):
		return true
	if demoModeActive or isChartStudioOpen():
		return true
	if isStartPageVisible():
		var startPage: StartPage = player.get_node_or_null("StartPage") as StartPage
		if is_instance_valid(startPage):
			if startPage.aboutVisible:
				return true
			var uiRoot: Control = startPage.get_node_or_null("UIContainer") as Control
			if is_instance_valid(uiRoot):
				for blockName: String in ["BottomBar", "InfoButton", "DemoModeButton", "ChartStudioButton", "AboutPanel"]:
					var blockCtrl: Control = uiRoot.get_node_or_null(blockName) as Control
					if isPointOverControlTree(blockCtrl, pt):
						return true
	return false

func handleGameplayTurnTap(isTouchTap: bool) -> void:
	if levelUI and levelUI.shown:
		return
	if isStartPageVisible():
		onStartPageRequested()
		get_viewport().set_input_as_handled()
		return
	if paused:
		if not isTouchTap:
			togglePause()
		return
	if awaitingReviveStart:
		if player.allowTurn:
			resumeFromRevive()
			get_viewport().set_input_as_handled()
		return
	if endingSequenceActive or isFinalPyramidEntryLocked():
		return
	if finished:
		if not levelUI or levelUI.shown:
			retry(automatic)
			get_viewport().set_input_as_handled()
		return
	if not running:
		requestStart(false)
		get_viewport().set_input_as_handled()
		return
	if not introActive and player.allowTurn and not automatic:
		songTime = getSongTime()
		performTurn(false)
		get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touchEv: InputEventScreenTouch = event as InputEventScreenTouch
		if touchEv.pressed:
			if is_instance_valid(touchPauseButton) and touchPauseButton.visible and touchPauseButton.get_global_rect().has_point(touchEv.position):
				lastScreenTouchTurnUsec = Time.get_ticks_usec()
				onTouchPauseButtonPressed()
				get_viewport().set_input_as_handled()
				return
			if isStartPageVisible() and not isPointOverInteractiveUI(touchEv.position):
				lastScreenTouchTurnUsec = Time.get_ticks_usec()
				onStartPageRequested()
				get_viewport().set_input_as_handled()
				return
		return
	if event is InputEventKey:
		var keyEv: InputEventKey = event as InputEventKey
		if not keyEv.pressed or keyEv.echo:
			return
		if keyEv.keycode == KEY_TAB:
			handleStudioTabKey()
			get_viewport().set_input_as_handled()
			return
		if keyEv.keycode == KEY_ESCAPE and studioSegmentPlaytestActive:
			endStudioSegmentPlaytest(getSongTime())
			get_viewport().set_input_as_handled()
			return
		if demoModeActive:
			match keyEv.keycode:
				KEY_SPACE:
					toggleDemoPlayPause()
					get_viewport().set_input_as_handled()
					return
				KEY_LEFT:
					stepDemoBy(-1.0 if keyEv.shift_pressed else -5.0)
					get_viewport().set_input_as_handled()
					return
				KEY_RIGHT:
					stepDemoBy(1.0 if keyEv.shift_pressed else 5.0)
					get_viewport().set_input_as_handled()
					return
				KEY_H:
					if is_instance_valid(demoPlayer) and demoPlayer.has_method("toggleCompactMode"):
						demoPlayer.call("toggleCompactMode")
					get_viewport().set_input_as_handled()
					return
				KEY_R:
					scrubDemoTo(0.0, not demoPaused)
					get_viewport().set_input_as_handled()
					return
				KEY_P:
					if not isNonDesktopPlatform():
						setPortraitModeEnabled(not portraitMode, true, true)
					get_viewport().set_input_as_handled()
					return
				KEY_ESCAPE:
					exitDemoMode()
					get_viewport().set_input_as_handled()
					return

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.echo:
		return
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			toggleFullscreen()
			return
		if event.keycode == KEY_TAB:
			handleStudioTabKey()
			get_viewport().set_input_as_handled()
			return
		if studioSegmentPlaytestActive and event.keycode == KEY_ESCAPE:
			endStudioSegmentPlaytest(getSongTime())
			get_viewport().set_input_as_handled()
			return
		if isChartStudioOpen() and not studioSegmentPlaytestActive:
			if event.keycode == KEY_P and not isNonDesktopPlatform():
				setPortraitModeEnabled(not portraitMode, true, true)
			return
		if demoModeActive:
			return
		match event.keycode:
			KEY_R:
				retry(automatic)
				return
			KEY_C:
				if canContinueFromFailure and is_instance_valid(levelUI) and levelUI.shown and is_instance_valid(player) and not player.isEnd:
					onLevelUIContinueHerePressed()
				return
			KEY_K:
				if running and not introActive and not paused and not endingSequenceActive and not isFinalPyramidEntryLocked():
					fail("Forced death.", LevelManager.DieReason.Hit)
				return
			KEY_D:
				if OS.is_debug_build():
					player.debug = not player.debug
					syncDebugOverlayVisibility()
				return
			KEY_A:
				if not running and not counting and not finished and not awaitingReviveStart:
					if isStartPageVisible():
						setAutoCompleteEnabled(not automatic, false)
					else:
						requestStart(true)
				elif awaitingReviveStart:
					setAutoCompleteEnabled(not automatic, false)
					if automatic:
						resumeFromRevive()
				elif running:
					setAutoCompleteEnabled(not automatic, true)
				return
			KEY_P:
				if not isNonDesktopPlatform():
					setPortraitModeEnabled(not portraitMode, true, true)
				return
			KEY_ESCAPE:
				togglePause()
				return
			KEY_LEFT:
				adjustAudioOffsetMs(-5)
				return
			KEY_RIGHT:
				adjustAudioOffsetMs(5)
				return

	if isChartStudioOpen() and not studioSegmentPlaytestActive:
		return
	if demoModeActive:
		return
	if event is InputEventScreenTouch:
		var touchEv2: InputEventScreenTouch = event as InputEventScreenTouch
		if not touchEv2.pressed:
			return
		if isPointOverInteractiveUI(touchEv2.position):
			return
		var nowTouchUsec: int = Time.get_ticks_usec()
		if nowTouchUsec - lastScreenTouchTurnUsec < 15000:
			return
		lastScreenTouchTurnUsec = nowTouchUsec
		handleGameplayTurnTap(true)
		return
	if event.is_action_pressed("turn"):
		if event is InputEventMouseButton:
			var mouseEv: InputEventMouseButton = event as InputEventMouseButton
			if mouseEv.device == InputEvent.DEVICE_ID_EMULATION or (Time.get_ticks_usec() - lastScreenTouchTurnUsec < 120000):
				return
			if isPointOverInteractiveUI(mouseEv.position):
				return
		if isStartPageVisible():
			if event is InputEventKey or event is InputEventAction:
				onStartPageRequested()
				get_viewport().set_input_as_handled()
			return
		handleGameplayTurnTap(false)

func ensureChartStudio() -> CanvasLayer:
	if is_instance_valid(chartStudio):
		return chartStudio
	var scriptPath: String = "res://Levels/WorldExecuteMe/MVChartStudio.gd"
	if not ResourceLoader.exists(scriptPath):
		return null
	var studioScript: Script = load(scriptPath) as Script
	if studioScript == null:
		return null
	chartStudio = studioScript.new() as CanvasLayer
	if chartStudio == null:
		return null
	chartStudio.name = "MVChartStudio"
	chartStudio.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(chartStudio)
	if chartStudio.has_method("setup"):
		chartStudio.call("setup", self)
	if chartStudio.has_method("onViewportLayoutChanged"):
		chartStudio.call("onViewportLayoutChanged", portraitMode)
	return chartStudio

func isChartStudioOpen() -> bool:
	return is_instance_valid(chartStudio) and chartStudio.has_method("isStudioOpen") and bool(chartStudio.call("isStudioOpen"))

func onStartPageStudioPressed() -> void:
	ensureWorldFullyBuilt()
	if isWebShaderPrewarmActive():
		finishWebShaderPrewarm(true)
	idleStartPageSnapped = false
	var studio: CanvasLayer = ensureChartStudio()
	if not is_instance_valid(studio):
		return
	var openAtSec: float = songTime if songTime > 0.05 else 0.0
	studio.call("openStudio", openAtSec)

func handleStudioTabKey() -> void:
	var nowUsec: int = Time.get_ticks_usec()
	if nowUsec - lastStudioToggleUsec < 12000:
		return
	lastStudioToggleUsec = nowUsec
	if studioSegmentPlaytestActive:
		endStudioSegmentPlaytest(getSongTime())
		return
	var studio: CanvasLayer = ensureChartStudio()
	if not is_instance_valid(studio):
		return
	var targetSec: float = getSongTime() if running else (songTime if songTime > 0.05 else -1.0)
	studio.call("toggleStudio", targetSec)

func ensureStartPageVisible() -> void:
	if not is_instance_valid(player):
		return
	var startPage: StartPage = player.get_node_or_null("StartPage") as StartPage
	if startPage != null and is_instance_valid(startPage) and startPageDismissing:
		player.remove_child(startPage)
		startPage.queue_free()
		startPage = null
	var freshlyCreated: bool = false
	if startPage == null or not is_instance_valid(startPage) or startPage.is_queued_for_deletion():
		var startPageScene: PackedScene = load("res://#Template/[Resources]/Prefabs/StartPage.tscn") as PackedScene
		if startPageScene == null:
			return
		startPage = startPageScene.instantiate() as StartPage
		player.add_child(startPage)
		startPage.setting_changed.connect(player._on_setting_changed)
		startPage.shadow_toggled.connect(player._on_shadow_toggled)
		startPage.post_toggled.connect(player._on_post_toggled)
		portraitBottomRow2 = null
		autoCompleteCheckbox = null
		portraitCheckbox = null
		startPageStudioButton = null
		startPageDemoButton = null
		wireTemplateStartPage()
		freshlyCreated = true
	startPageDismissing = false
	startPage.set_setting("latency", player.musicDelay)
	startPage.set_setting("volume", player.musicVolume)
	startPage.set_setting("quality", GraphicsQuality.get_quality_label())
	startPage.set_setting("antialiasing", GraphicsQuality.get_antialiasing_label())
	if is_instance_valid(startPage.shadowCheckbox):
		startPage.shadowCheckbox.set_pressed_no_signal(GraphicsQuality.shadowsEnabled)
	if is_instance_valid(startPage.postCheckbox):
		startPage.postCheckbox.set_pressed_no_signal(GraphicsQuality.postProcessEnabled)
	startPage.visible = true
	if not freshlyCreated:
		var uiContainer: Control = startPage.get_node_or_null("UIContainer") as Control
		if is_instance_valid(uiContainer):
			for child: Node in uiContainer.get_children():
				if child is Control:
					var ctrl: Control = child as Control
					ctrl.modulate.a = 1.0
					if child.name == "TopBar":
						ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
					elif child.name != "AboutPanel":
						ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	applyViewportOrientationLayout(portraitMode)
	syncAutoCompleteControls()
	syncPortraitControls()

func getTurnsMs() -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	result.resize(turns.size())
	for i: int in range(turns.size()):
		result[i] = int(round(turns[i] * 1000.0))
	return result

func getDurationMs() -> int:
	return int(round(duration * 1000.0))

func getEffectiveLatencyMs() -> float:
	var hwMs: float = maxf(0.0, AudioServer.get_output_latency() * 1000.0)
	var delayMs: float = player.musicDelay * 1000.0 if is_instance_valid(player) else 0.0
	var userMs: float = float(offsetMs)
	if offsetMs == 0 and absf(delayMs) > 0.01:
		userMs = delayMs
	return hwMs + userMs

func getJumpWindowsMs() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for jump: Dictionary in jumpWindows:
		var sMs: int = int(round(float(jump["start"]) * 1000.0))
		var eMs: int = int(round(float(jump["end"]) * 1000.0))
		result.append(Vector2i(sMs, eMs))
	return result

func enterStudioPreviewMode() -> void:
	ensureWorldFullyBuilt()
	runGeneration += 1
	uiTransitionGeneration += 1
	if demoModeActive:
		demoModeActive = false
		demoPaused = false
		demoScrubbing = false
		demoAtEnd = false
		if is_instance_valid(demoPlayer) and demoPlayer.has_method("closePlayer"):
			demoPlayer.call("closePlayer")
	studioSegmentPlaytestActive = false
	get_tree().paused = false
	paused = false
	counting = false
	running = false
	finished = false
	awaitingReviveStart = false
	canContinueFromFailure = false
	lastFailSongTime = 0.0
	syncLevelUIContinueButtons()
	introActive = false
	activeJump = -1
	if completeGlideTween and completeGlideTween.is_valid():
		completeGlideTween.kill()
	discardSoundTrack()
	dismissStartPageImmediate()
	setPauseMenuVisible(false)
	clearDemoTrail()
	if not demoModeActive and is_instance_valid(player):
		player.noDeath = false
	if is_instance_valid(hud):
		if is_instance_valid(hud.modal):
			hud.modal.hide()
		if is_instance_valid(hud.frameMargin):
			hud.frameMargin.visible = false
		if is_instance_valid(hud.timingLabel):
			hud.timingLabel.text = ""
	if is_instance_valid(levelUI):
		levelUI.shown = false
		levelUI.replayRequested = false
		levelUI.visible = false
		levelUI._reset_ui()
		levelUI.hideScreen.color.a = 0.0
		levelUI.hideScreen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().call_group("death_particles", "queue_free")
	LevelManager.GameState = LevelManager.GameStatus.Waiting
	if is_instance_valid(player):
		player.freeze = true
		player.isLive = true
		player.isEnd = false
		player.gravity_scale = 1.0
		player.Speed = 0.0
		player.linear_velocity = Vector3.ZERO
		player.ClearPool()
		resetTailBatchMM()
		var pMesh: MeshInstance3D = player.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if is_instance_valid(pMesh):
			pMesh.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var clampedSec: float = clampf(songTime, 0.0, duration)
	poseStudioPlayerAt(clampedSec)
	snapCameraAndLookTo(clampedSec)

func exitStudioToStartPage() -> void:
	if isExitingStudio:
		return
	isExitingStudio = true
	if is_instance_valid(chartStudio) and chartStudio.has_method("isStudioOpen") and bool(chartStudio.call("isStudioOpen")):
		chartStudio.call("closeStudio")
	studioSegmentPlaytestActive = false
	clearStudioGhostRibbon()
	resetLevelInPlace(automatic)
	ensureStartPageVisible()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	isExitingStudio = false

func syncDemoPlayerResponsiveLayout(isPortrait: bool, isCompact: bool, safeInsets: Vector4) -> void:
	if not is_instance_valid(demoPlayer):
		return
	if demoPlayer.has_method("onViewportLayoutChanged"):
		demoPlayer.call("onViewportLayoutChanged", isPortrait)
	var demoPortraitBtn: Control = demoPlayer.get("portraitButton") as Control
	if is_instance_valid(demoPortraitBtn):
		demoPortraitBtn.visible = not isNonDesktopPlatform()
	var demoDock: Control = demoPlayer.get("dockPanel") as Control
	if is_instance_valid(demoDock):
		if isCompact:
			demoDock.anchor_left = 0.0
			demoDock.anchor_right = 1.0
			demoDock.offset_left = safeInsets.x + 16.0
			demoDock.offset_right = -(safeInsets.z + 16.0)
			demoDock.offset_bottom = -(safeInsets.w + 16.0)
		elif isPortrait:
			demoDock.offset_left = safeInsets.x + 14.0
			demoDock.offset_right = -(safeInsets.z + 14.0)
			demoDock.offset_bottom = -(safeInsets.w + 14.0)
		else:
			demoDock.offset_bottom = -(safeInsets.w + 16.0)

func ensureDemoPlayer() -> CanvasLayer:
	if is_instance_valid(demoPlayer):
		return demoPlayer
	var scriptPath: String = "res://Levels/WorldExecuteMe/MVDemoPlayer.gd"
	if not ResourceLoader.exists(scriptPath):
		return null
	var demoScript: Script = load(scriptPath) as Script
	if demoScript == null:
		return null
	demoPlayer = demoScript.new() as CanvasLayer
	if demoPlayer == null:
		return null
	demoPlayer.name = "MVDemoPlayer"
	demoPlayer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(demoPlayer)
	if demoPlayer.has_method("setup"):
		demoPlayer.call("setup", self)
	syncDemoPlayerResponsiveLayout(currentLayoutMode == LAYOUT_PORTRAIT, currentLayoutMode == LAYOUT_COMPACT, computeSafeAreaInsets())
	return demoPlayer

func isDemoModeActive() -> bool:
	return demoModeActive

func onStartPageDemoPressed() -> void:
	idleStartPageSnapped = false
	enterDemoMode(0.0)

func enterDemoMode(startSec: float = 0.0) -> void:
	ensureWorldFullyBuilt()
	if isWebShaderPrewarmActive():
		finishWebShaderPrewarm(true)
	if isChartStudioOpen():
		if is_instance_valid(chartStudio) and chartStudio.has_method("closeStudio"):
			chartStudio.call("closeStudio")
		studioSegmentPlaytestActive = false
		clearStudioGhostRibbon()
	var dp: CanvasLayer = ensureDemoPlayer()
	if not is_instance_valid(dp):
		return
	if not demoModeActive:
		demoPreEnterAuto = automatic
	runGeneration += 1
	uiTransitionGeneration += 1
	demoModeActive = true
	demoPaused = false
	demoScrubbing = false
	demoAtEnd = false
	get_tree().paused = false
	paused = false
	counting = false
	finished = false
	awaitingReviveStart = false
	canContinueFromFailure = false
	lastFailSongTime = 0.0
	introActive = false
	introElapsed = INTRO_SECONDS
	introCompleted = true
	syncLevelUIContinueButtons()
	if completeGlideTween and completeGlideTween.is_valid():
		completeGlideTween.kill()
	dismissStartPageImmediate()
	setPauseMenuVisible(false)
	if is_instance_valid(hud):
		if is_instance_valid(hud.modal):
			hud.modal.hide()
		if is_instance_valid(hud.frameMargin):
			hud.frameMargin.visible = false
		if is_instance_valid(hud.timingLabel):
			hud.timingLabel.text = ""
	if is_instance_valid(levelUI):
		levelUI.shown = false
		levelUI.replayRequested = false
		levelUI.visible = false
		levelUI._reset_ui()
		levelUI.hideScreen.color.a = 0.0
		levelUI.hideScreen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	setAutoCompleteEnabled(true, false)
	if is_instance_valid(player):
		player.noDeath = true
		var pMesh: MeshInstance3D = player.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if is_instance_valid(pMesh):
			pMesh.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var clampedStart: float = clampf(startSec, 0.0, duration)
	if dp.has_method("openPlayer"):
		dp.call("openPlayer", clampedStart, false, stageAt(clampedStart), gemCount, crownCount)
	syncDemoPlayerResponsiveLayout(currentLayoutMode == LAYOUT_PORTRAIT, currentLayoutMode == LAYOUT_COMPACT, computeSafeAreaInsets())
	scrubDemoTo(clampedStart, true)

func exitDemoMode() -> void:
	if not demoModeActive:
		return
	demoModeActive = false
	demoPaused = false
	demoScrubbing = false
	demoAtEnd = false
	clearDemoTrail()
	if is_instance_valid(demoPlayer) and demoPlayer.has_method("closePlayer"):
		demoPlayer.call("closePlayer")
	if is_instance_valid(player):
		player.noDeath = false
	resetLevelInPlace(demoPreEnterAuto)
	ensureStartPageVisible()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func beginDemoScrub() -> void:
	if not demoModeActive:
		return
	demoScrubbing = true
	running = false
	discardSoundTrack()
	LevelManager.GameState = LevelManager.GameStatus.Waiting
	if is_instance_valid(player):
		player.freeze = true
		player.linear_velocity = Vector3.ZERO
		player.Speed = 0.0

func endDemoScrub(targetSec: float, shouldResume: bool) -> void:
	if not demoModeActive:
		return
	demoScrubbing = false
	var clamped: float = clampf(targetSec, 0.0, duration)
	if clamped >= duration - 0.03:
		demoPaused = true
		demoAtEnd = true
		scrubDemoTo(duration, false)
		return
	demoAtEnd = false
	demoPaused = not shouldResume
	scrubDemoTo(clamped, shouldResume)

func toggleDemoPlayPause() -> void:
	if not demoModeActive:
		return
	if demoAtEnd or songTime >= duration - 0.05:
		demoAtEnd = false
		demoPaused = false
		scrubDemoTo(0.0, true)
		return
	if demoPaused:
		demoPaused = false
		scrubDemoTo(songTime, true)
	else:
		songTime = getSongTime()
		demoPaused = true
		running = false
		discardSoundTrack()
		LevelManager.GameState = LevelManager.GameStatus.Waiting
		if is_instance_valid(player):
			player.freeze = true
			player.linear_velocity = Vector3.ZERO
			player.Speed = 0.0
		if is_instance_valid(demoPlayer) and demoPlayer.has_method("updatePlaybackState"):
			demoPlayer.call("updatePlaybackState", songTime, true, stageAt(songTime), gemCount, crownCount, demoAtEnd)

func stepDemoBy(deltaSec: float) -> void:
	if not demoModeActive:
		return
	var baseT: float = getSongTime() if (running and not demoPaused and not demoScrubbing) else songTime
	var targetSec: float = clampf(baseT + deltaSec, 0.0, duration)
	var resumeAfter: bool = not demoPaused and not demoScrubbing and targetSec < duration - 0.03
	if targetSec < duration - 0.03:
		demoAtEnd = false
	scrubDemoTo(targetSec, resumeAfter)

func jumpDemoTo(targetSec: float) -> void:
	if not demoModeActive:
		return
	var clamped: float = clampf(targetSec, 0.0, duration)
	var resumeAfter: bool = not demoPaused and not demoScrubbing and clamped < duration - 0.03
	if clamped < duration - 0.03:
		demoAtEnd = false
	scrubDemoTo(clamped, resumeAfter)

func onDemoReachedEnd() -> void:
	if not demoModeActive:
		return
	var wasPlayingLive: bool = running
	runGeneration += 1
	var myRun: int = runGeneration
	running = false
	demoPaused = true
	demoAtEnd = true
	finished = false
	activeJump = -1
	bufferedIslandTurnTime = -1.0
	songTime = duration
	audioClock = duration
	manualClock = duration
	LevelManager.percent = 100
	LevelManager.GameState = LevelManager.GameStatus.Waiting
	if not wasPlayingLive:
		discardSoundTrack()
	if is_instance_valid(player):
		player.freeze = true
		player.linear_velocity = Vector3.ZERO
		player.Speed = 0.0
		player.gravity_scale = 1.0
	if is_instance_valid(finishObject):
		finishObject.complete(crownCount)
	if wasPlayingLive and is_instance_valid(player):
		endingSequenceActive = true
		completePowerOff = 0.0
		var finalDir: Vector3 = segmentVelocities[-1] if not segmentVelocities.is_empty() else Vector3.RIGHT
		finalDir.y = 0.0
		finalDir = finalDir.normalized()
		var glideStart: Vector3 = player.global_position
		var glideEnd: Vector3 = glideStart + finalDir * 16.5
		if completeGlideTween and completeGlideTween.is_valid():
			completeGlideTween.kill()
		completeGlideTween = create_tween()
		completeGlideTween.set_parallel(true)
		completeGlideTween.tween_method(
			func(w: float) -> void:
				if is_inside_tree() and myRun == runGeneration and demoModeActive:
					player.global_position = glideStart.lerp(glideEnd, w)
					alignTailRibbon(),
			0.0,
			1.0,
			1.18
		).set_trans(Tween.TRANS_LINEAR)
		completeGlideTween.tween_method(
			func(p: float) -> void:
				if is_inside_tree() and myRun == runGeneration and demoModeActive:
					completePowerOff = p,
			0.0,
			1.0,
			1.10
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if is_instance_valid(demoPlayer) and demoPlayer.has_method("updatePlaybackState"):
		demoPlayer.call("updatePlaybackState", duration, true, stageAt(duration), gemCount, crownCount, true)

func demoPlayerStateAt(timeSec: float) -> Dictionary:
	var clamped: float = clampf(timeSec, 0.0, duration)
	var pos: Vector3 = routePosition(clamped)
	for i: int in range(airborneEvents.size()):
		var ev: Dictionary = airborneEvents[i]
		var evKind: String = str(ev["kind"])
		var isDirectDrop: bool = evKind == "drop" or float(ev["launchVelocity"]) <= 0.001
		var launchT: float = float(ev["gapStart"]) if isDirectDrop else float(ev["start"])
		var evEnd: float = float(ev["landTime"])
		if clamped >= launchT and clamped <= evEnd:
			var startY: float = float(ev["startY"])
			var pose: Vector2 = flightPose(ev, pos, startY, clamped - launchT)
			return {
				"pos": Vector3(pos.x, pose.x, pos.z),
				"airIndex": i,
				"vy": pose.y,
				"launchT": launchT,
				"startY": startY,
			}
	var surf: Dictionary = floorSurfaceAt(pos)
	if not surf.is_empty():
		pos.y = headHeight(pos, surf)
	return {"pos": pos, "airIndex": -1, "vy": 0.0, "launchT": 0.0, "startY": pos.y}

func syncJumpPadsForDemoTime(targetTime: float, activeAirIdx: int, airLaunchT: float, airStartY: float) -> void:
	for i: int in range(jumpPads.size()):
		var ev: Dictionary = airborneEvents[i]
		var evKind: String = str(ev["kind"])
		var isDirectDrop: bool = evKind == "drop" or float(ev["launchVelocity"]) <= 0.001
		var triggerT: float = float(ev["gapStart"]) if isDirectDrop else float(ev["start"])
		if i == activeAirIdx:
			jumpPads[i].used = true
			jumpRecords[i]["launched"] = true
			jumpRecords[i]["landed"] = false
			jumpRecords[i]["launch_song_time"] = airLaunchT
			jumpRecords[i]["start_y"] = airStartY
			jumpRecords[i]["maximum_height"] = 0.0
			jumpRecords[i]["maximum_drop"] = 0.0
		elif triggerT < targetTime - 0.03:
			jumpPads[i].used = true
			jumpRecords[i]["launched"] = true
			jumpRecords[i]["landed"] = true
			jumpRecords[i]["launch_song_time"] = triggerT
		else:
			jumpPads[i].used = false
			jumpRecords[i]["launched"] = false
			jumpRecords[i]["landed"] = false
			jumpRecords[i]["maximum_height"] = 0.0
			jumpRecords[i]["maximum_drop"] = 0.0

func syncCollectiblesForDemoTime(targetTime: float) -> void:
	var gemsGot: int = 0
	var crownsGot: int = 0
	for behavior: Node in collectibles:
		var cTime: float = float(behavior.get_meta("song_time", -1.0))
		var alreadyPassed: bool = cTime >= 0.0 and cTime < targetTime - 0.05
		if behavior is CrownCheckpoint:
			var cp: CrownCheckpoint = behavior as CrownCheckpoint
			cp._stop_crown_animations()
			cp._stop_particles()
			cp.used = alreadyPassed
			cp.usedRevive = false
			cp.usedParticalDisappear = alreadyPassed
			if is_instance_valid(cp.crownMeshRenderer):
				cp.crownMeshRenderer.visible = not alreadyPassed
			if is_instance_valid(cp.crownRenderer):
				cp.crownRenderer.modulate.a = 1.0 if alreadyPassed else 0.0
			var cpArea: BaseTrigger = cp.get_parent() as BaseTrigger
			if cpArea:
				cpArea.used = alreadyPassed
				cpArea.monitoring = not alreadyPassed
			if alreadyPassed:
				crownsGot += 1
		else:
			if behavior.has_method("resetCollectible"):
				behavior.call("resetCollectible")
			var bArea: BaseTrigger = behavior.get_parent() as BaseTrigger
			if alreadyPassed:
				behavior.set("got", true)
				var vis: MeshInstance3D = behavior.get("visual") as MeshInstance3D
				if is_instance_valid(vis):
					vis.visible = false
				var tGem: Node3D = behavior.get("templateGem") as Node3D
				if is_instance_valid(tGem):
					tGem.visible = false
				var cShadow: MeshInstance3D = behavior.get("contactShadow") as MeshInstance3D
				if is_instance_valid(cShadow):
					cShadow.visible = false
				if bArea:
					bArea.used = true
					bArea.monitoring = false
				gemsGot += 1
			else:
				if bArea:
					bArea.used = false
					bArea.monitoring = true
	LevelManager.gem = gemsGot
	LevelManager.crown = crownsGot
	gemCount = gemsGot
	crownCount = crownsGot

func emitDemoTrailBox(builder: SurfaceTool, a: Vector3, b: Vector3, deckTopY: float, cutStart: bool, cutEnd: bool) -> void:
	var dir: Vector3 = Vector3(b.x - a.x, 0.0, b.z - a.z)
	var segLen: float = dir.length()
	if segLen < 0.01:
		return
	var fwd: Vector3 = dir / segLen
	var right: Vector3 = Vector3(-fwd.z, 0.0, fwd.x)
	var hw: float = 0.498
	var y0: float = deckTopY + 0.002
	var y1: float = deckTopY + 0.998
	var p0: Vector3 = Vector3(a.x, 0.0, a.z) - right * hw
	var p1: Vector3 = Vector3(a.x, 0.0, a.z) + right * hw
	var p2: Vector3 = Vector3(b.x, 0.0, b.z) + right * hw
	var p3: Vector3 = Vector3(b.x, 0.0, b.z) - right * hw
	# Moving slabs meet along x + z = constant. Cut both sides on that plane.
	var skew: Vector3 = fwd * (right.x + right.z) * hw
	if cutStart:
		p0 += skew
		p1 -= skew
	if cutEnd:
		p2 -= skew
		p3 += skew
	var b0: Vector3 = Vector3(p0.x, y0, p0.z)
	var b1: Vector3 = Vector3(p1.x, y0, p1.z)
	var b2: Vector3 = Vector3(p2.x, y0, p2.z)
	var b3: Vector3 = Vector3(p3.x, y0, p3.z)
	var t0: Vector3 = Vector3(p0.x, y1, p0.z)
	var t1: Vector3 = Vector3(p1.x, y1, p1.z)
	var t2: Vector3 = Vector3(p2.x, y1, p2.z)
	var t3: Vector3 = Vector3(p3.x, y1, p3.z)
	var addQuad: Callable = func(q0: Vector3, q1: Vector3, q2: Vector3, q3: Vector3, n: Vector3) -> void:
		builder.set_normal(n)
		builder.add_vertex(q0)
		builder.set_normal(n)
		builder.add_vertex(q1)
		builder.set_normal(n)
		builder.add_vertex(q2)
		builder.set_normal(n)
		builder.add_vertex(q0)
		builder.set_normal(n)
		builder.add_vertex(q2)
		builder.set_normal(n)
		builder.add_vertex(q3)
	addQuad.call(t0, t3, t2, t1, Vector3.UP)
	addQuad.call(b1, b0, t0, t1, -SPINE_DIR if cutStart else -fwd)
	addQuad.call(b3, b2, t2, t3, SPINE_DIR if cutEnd else fwd)
	addQuad.call(b2, b1, t1, t2, right)
	addQuad.call(b0, b3, t3, t0, -right)

func rebuildDemoTrailBeforeTime(timeSec: float) -> void:
	if not is_instance_valid(demoTrailMesh):
		demoTrailMesh = MeshInstance3D.new()
		demoTrailMesh.name = "DemoTrailMesh"
		demoTrailMesh.material_override = headMaterial
		demoTrailMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(demoTrailMesh)
	demoTrailMesh.material_override = headMaterial
	var clampedEnd: float = clampf(timeSec, 0.0, duration)
	demoTrailAnchorTime = clampedEnd
	if clampedEnd <= 0.02:
		demoTrailMesh.visible = false
		demoTrailMesh.mesh = null
		return
	var movingEdges: Array[float] = [56.95]
	var trailSpanSec: float = 5.5
	var windowStart: float = maxf(0.0, clampedEnd - trailSpanSec)
	if songTime >= 169.225:
		windowStart = maxf(windowStart,lerpf(163.72,169.45,smoothstep(169.225,170.10,songTime)))
	var builder: SurfaceTool = SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var triCount: int = 0
	var startSeg: int = clampi(turns.bsearch(windowStart, false), 0, maxi(0, segmentVelocities.size() - 1))
	var endSeg: int = clampi(turns.bsearch(clampedEnd, false), 0, maxi(0, segmentVelocities.size() - 1))
	for segIdx: int in range(startSeg, endSeg + 1):
		var segT0: float = 0.0 if segIdx == 0 else turns[segIdx - 1]
		var segT1: float = duration if segIdx >= turns.size() else turns[segIdx]
		var aT: float = maxf(segT0, windowStart)
		var bT: float = minf(segT1, clampedEnd)
		if bT - aT < 0.004:
			continue
		# Match the interval in demoPlayerStateAt, including takeoff before the edge.
		var cuts: Array[float] = [aT, bT]
		for edge: float in movingEdges:
			if edge > aT and edge < bT:
				cuts.append(edge)
		for ev: Dictionary in airborneEvents:
			var g0: float = float(ev["start"]) if float(ev["launchVelocity"]) > 0.001 else float(ev["gapStart"])
			var g1: float = float(ev["landTime"])
			if g0 > aT + 0.002 and g0 < bT - 0.002:
				cuts.append(g0)
			if g1 > aT + 0.002 and g1 < bT - 0.002:
				cuts.append(g1)
		cuts.sort()
		for k: int in range(cuts.size() - 1):
			var c0: float = cuts[k]
			var c1: float = cuts[k + 1]
			if c1 - c0 < 0.004:
				continue
			var midT: float = (c0 + c1) * 0.5
			var state: Dictionary = demoPlayerStateAt(midT)
			if state.airIndex >= 0:
				continue
			var pA: Vector3 = positionOnSegment(c0, segIdx)
			var pB: Vector3 = positionOnSegment(c1, segIdx)
			var dirXZ: Vector3 = Vector3(pB.x - pA.x, 0.0, pB.z - pA.z)
			if dirXZ.length() < 0.01:
				continue
			dirXZ = dirXZ.normalized()
			# Extend 0.5m at turns for solid square corners (matching Player.CreateTail miter geometry)
			var extA: Vector3 = pA - dirXZ * (0.498 if c0 <= segT0 + 0.005 and segIdx > 0 and not inGap(segT0 - 0.02) else 0.0)
			var extB: Vector3 = pB + dirXZ * (0.498 if c1 >= segT1 - 0.005 and c1 < clampedEnd - 0.005 and not inGap(segT1 + 0.02) else 0.0)
			var deckTopY: float = state.pos.y - 0.5
			emitDemoTrailBox(builder, extA, extB, deckTopY, c0 in movingEdges, c1 in movingEdges)
			triCount += 10
	if triCount > 0:
		demoTrailMesh.mesh = builder.commit()
		demoTrailMesh.visible = true
	else:
		demoTrailMesh.mesh = null
		demoTrailMesh.visible = false

func clearDemoTrail() -> void:
	demoTrailAnchorTime = -1.0
	if is_instance_valid(demoTrailMesh):
		demoTrailMesh.visible = false
		demoTrailMesh.mesh = null

func scrubDemoTo(targetSec: float, resumePlayback: bool = false) -> void:
	if not demoModeActive or not is_instance_valid(player):
		return
	runGeneration += 1
	var clamped: float = clampf(targetSec, 0.0, duration)
	var atEndNow: bool = clamped >= duration - 0.02
	demoAtEnd = atEndNow
	if atEndNow:
		clamped = duration
		resumePlayback = false
		demoPaused = true
	introActive = false
	finished = false
	awaitingReviveStart = false
	songTime = clamped
	manualClock = clamped
	audioClock = clamped
	audioEnded = false
	lastGroundedSongTime = clamped
	bufferedIslandTurnTime = -1.0
	nextTurn = turns.bsearch(clamped, false)
	manualExpectedTurn = nextTurn
	manualOnBeatAssist = false

	mvGameplay.syncDecks(clamped)
	var state: Dictionary = demoPlayerStateAt(clamped)
	var targetPos: Vector3 = state["pos"] as Vector3
	var airIdx: int = int(state["airIndex"])
	var airVy: float = float(state["vy"])
	var airLaunchT: float = float(state["launchT"])
	var airStartY: float = float(state["startY"])

	activeJump = airIdx
	activeJumpVy = airVy
	syncJumpPadsForDemoTime(clamped, airIdx, airLaunchT, airStartY)
	syncCollectiblesForDemoTime(clamped)
	if is_instance_valid(finishObject):
		if atEndNow:
			finishObject.complete(crownCount)
		elif finishObject.has_method("resetFinish"):
			finishObject.call("resetFinish")
		else:
			finishObject.set("completed", false)
			finishObject.set("completionElapsed", -1.0)
	get_tree().call_group("death_particles", "queue_free")

	player.noDeath = true
	player.isLive = true
	player.isEnd = false
	player.gameStarts = true
	player.fly = false
	player.Speed = 0.0
	player.global_position = targetPos
	syncHeading()
	if airIdx >= 0:
		var ev: Dictionary = airborneEvents[airIdx]
		var isIsland: bool = str(ev.get("kind", "")) in ["island_hop", "pillar_hop", "alone_hop"]
		player.allowTurn = false
		player.allowCreateTail = false
		player.gravity_scale = 0.0 if isIsland else float(ev.get("gravityScale", 1.0))
		player.linear_velocity = Vector3.ZERO if isIsland else Vector3(0.0, airVy, 0.0)
	else:
		player.allowTurn = true
		player.allowCreateTail = true
		player.gravity_scale = 1.0
		player.linear_velocity = Vector3.ZERO
	PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, player.global_transform)
	PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, player.linear_velocity)
	previousPlayerPosition = player.global_position

	rebuildDemoTrailBeforeTime(clamped)
	player.ClearPool()
	resetTailBatchMM()
	if airIdx < 0 and player.allowCreateTail and resumePlayback and not demoPaused and not demoScrubbing:
		player.CreateTail()

	currentChapter = stageAt(clamped)
	changeChapter(currentChapter)
	snapCameraAndLookTo(clamped)
	updateRoadPerformance(clamped)
	if is_instance_valid(worldArt) and worldArt.has_method("updateRoadPerformMultiMeshes"):
		var voiceNow: float = vocalEnergy(clamped)
		var rNow: Dictionary = computeRhythmState(clamped, voiceNow)
		worldArt.call("updateRoadPerformMultiMeshes", clamped, float(rNow.get("beatPulse", 0.0)))

	if resumePlayback and not demoPaused and not demoScrubbing and not atEndNow:
		running = true
		player.freeze = false
		LevelManager.GameState = LevelManager.GameStatus.Playing
		unlockWebAudioOnGesture()
		startMusicSyncedToSongTime(clamped)
	else:
		running = false
		player.freeze = true
		discardSoundTrack()
		LevelManager.GameState = LevelManager.GameStatus.Waiting

	if is_instance_valid(demoPlayer) and demoPlayer.has_method("updatePlaybackState"):
		demoPlayer.call("updatePlaybackState", clamped, demoPaused or not running, currentChapter, gemCount, crownCount, demoAtEnd)

func turnsMatchMs(candidateMs: PackedInt32Array) -> bool:
	if candidateMs.size() != turns.size():
		return false
	for i: int in range(turns.size()):
		if candidateMs[i] != int(round(turns[i] * 1000.0)):
			return false
	return true

func sanitizeStudioTurnsMs(rawTurnsMs: PackedInt32Array) -> PackedInt32Array:
	var sortedList: Array[int] = []
	var maxMs: int = maxi(100, getDurationMs() - 20)
	for val: int in rawTurnsMs:
		if val > 0 and val < maxMs:
			sortedList.append(val)
	sortedList.sort()
	var cleaned: PackedInt32Array = PackedInt32Array()
	var prevVal: int = -1
	for val2: int in sortedList:
		if val2 > prevVal:
			cleaned.append(val2)
			prevVal = val2
	return cleaned

func computeStudioPreviewGeometry(cleanTurnsMs: PackedInt32Array) -> void:
	studioPreviewTurns.clear()
	studioPreviewPoints.clear()
	studioPreviewVelocities.clear()
	for msVal: int in cleanTurnsMs:
		studioPreviewTurns.append(float(msVal) / 1000.0)
	studioPreviewPoints.append(START)
	var cursor: Vector3 = START
	var previous: float = 0.0
	var times: PackedFloat64Array = studioPreviewTurns.duplicate()
	times.append(duration)
	for index: int in range(times.size()):
		var interval: float = maxf(0.001, times[index] - previous)
		var midTime: float = (times[index] + previous) * 0.5
		var planar: Vector3 = pathDirection(midTime, index)
		var endPt: Vector3 = cursor + planar * SPEED * interval
		endPt.y = heightAt(times[index])
		studioPreviewVelocities.append((endPt - cursor) / interval)
		studioPreviewPoints.append(endPt)
		cursor = endPt
		previous = times[index]

func sampleStudioRouteAt(timeSec: float, usePreview: bool) -> Vector3:
	var clamped: float = clampf(timeSec, 0.0, duration)
	var routePt: Vector3 = START
	if usePreview and not studioPreviewVelocities.is_empty() and not studioPreviewPoints.is_empty():
		var pIdx: int = clampi(studioPreviewTurns.bsearch(clamped), 0, studioPreviewVelocities.size() - 1)
		var pFrom: float = 0.0 if pIdx == 0 else studioPreviewTurns[pIdx - 1]
		routePt = studioPreviewPoints[pIdx] + studioPreviewVelocities[pIdx] * maxf(0.0, clamped - pFrom)
	else:
		routePt = routePosition(clamped)
	for ev: Dictionary in airborneEvents:
		var v0: float = float(ev["launchVelocity"])
		var js: float = float(ev["gapStart"]) if v0 <= 0.001 else float(ev["start"])
		var je: float = float(ev["end"])
		if clamped >= js and clamped <= je:
			var dt: float = clamped - js
			var startY: float = float(ev["startY"])
			var gEff: float = 9.81 * float(ev["gravityScale"])
			routePt.y = startY + v0 * dt - 0.5 * gEff * dt * dt
			return routePt
	routePt.y = plateauHeightAt(clamped)
	return routePt

func emitGhostQuad(builder: SurfaceTool, aL: Vector3, aR: Vector3, bR: Vector3, bL: Vector3, col: Color) -> void:
	builder.set_normal(Vector3.UP)
	builder.set_color(col)
	builder.add_vertex(aL)
	builder.set_normal(Vector3.UP)
	builder.set_color(col)
	builder.add_vertex(aR)
	builder.set_normal(Vector3.UP)
	builder.set_color(col)
	builder.add_vertex(bR)
	builder.set_normal(Vector3.UP)
	builder.set_color(col)
	builder.add_vertex(aL)
	builder.set_normal(Vector3.UP)
	builder.set_color(col)
	builder.add_vertex(bR)
	builder.set_normal(Vector3.UP)
	builder.set_color(col)
	builder.add_vertex(bL)

func emitGhostDiamond(builder: SurfaceTool, center: Vector3, radius: float, lift: float, col: Color) -> void:
	var nPt: Vector3 = center + Vector3(0.0, lift, -radius)
	var ePt: Vector3 = center + Vector3(radius, lift, 0.0)
	var sPt: Vector3 = center + Vector3(0.0, lift, radius)
	var wPt: Vector3 = center + Vector3(-radius, lift, 0.0)
	emitGhostQuad(builder, wPt, nPt, ePt, sPt, col)

func rebuildStudioGhostRibbon(previewTurnsMs: PackedInt32Array) -> void:
	var cleanMs: PackedInt32Array = sanitizeStudioTurnsMs(previewTurnsMs)
	if cleanMs.is_empty():
		clearStudioGhostRibbon()
		return
	computeStudioPreviewGeometry(cleanMs)
	if studioGhostMaterial == null:
		studioGhostMaterial = StandardMaterial3D.new()
		studioGhostMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		studioGhostMaterial.vertex_color_use_as_albedo = true
		studioGhostMaterial.vertex_color_is_srgb = true
		studioGhostMaterial.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		studioGhostMaterial.cull_mode = BaseMaterial3D.CULL_DISABLED
		studioGhostMaterial.disable_fog = true
		studioGhostMaterial.render_priority = 3
	if studioGhostRibbon == null or not is_instance_valid(studioGhostRibbon):
		studioGhostRibbon = MeshInstance3D.new()
		studioGhostRibbon.name = "StudioGhostRibbon"
		studioGhostRibbon.material_override = studioGhostMaterial
		studioGhostRibbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		road.add_child(studioGhostRibbon)
	elif studioGhostRibbon.get_parent() != road:
		if studioGhostRibbon.get_parent() != null:
			studioGhostRibbon.get_parent().remove_child(studioGhostRibbon)
		road.add_child(studioGhostRibbon)
	studioGhostRibbon.visibility_range_end = 0.0
	studioGhostRibbon.visibility_range_end_margin = 0.0

	var builder: SurfaceTool = SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var times: PackedFloat64Array = studioPreviewTurns.duplicate()
	times.append(duration)
	var borderCol: Color = Color(0.03, 0.28, 0.40, 0.92)
	var cyanCol: Color = Color(0.06, 0.86, 0.98, 0.95)
	var goldCol: Color = Color(1.0, 0.80, 0.18, 0.98)
	var subtleCol: Color = Color(0.10, 0.76, 0.88, 0.50)

	for segIdx: int in range(times.size()):
		var t0: float = 0.0 if segIdx == 0 else times[segIdx - 1]
		var t1: float = times[segIdx]
		if t1 - t0 < 0.004:
			continue
		var steps: int = clampi(ceili((t1 - t0) / 0.18), 1, 20)
		for stepIdx: int in range(steps):
			var s0: float = lerpf(t0, t1, float(stepIdx) / float(steps))
			var s1: float = lerpf(t0, t1, float(stepIdx + 1) / float(steps))
			var sMid: float = (s0 + s1) * 0.5
			var p0: Vector3 = sampleStudioRouteAt(s0, true) - Vector3.UP * 0.41
			var p1: Vector3 = sampleStudioRouteAt(s1, true) - Vector3.UP * 0.41
			var pMid: Vector3 = (p0 + p1) * 0.5
			var curMid: Vector3 = routePosition(sMid)
			var diverged: bool = Vector2(pMid.x - curMid.x, pMid.z - curMid.z).length() > 0.04
			var dirXZ: Vector3 = Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
			if dirXZ.length_squared() < 0.00001:
				continue
			var sideVec: Vector3 = dirXZ.normalized().cross(Vector3.UP).normalized()
			if diverged:
				var outerHw: float = 0.34
				var bodyHw: float = 0.24
				var coreHw: float = 0.085
				emitGhostQuad(builder, p0 - sideVec * outerHw, p0 + sideVec * outerHw, p1 + sideVec * outerHw, p1 - sideVec * outerHw, borderCol)
				var liftBody: Vector3 = Vector3.UP * 0.003
				emitGhostQuad(builder, p0 - sideVec * bodyHw + liftBody, p0 + sideVec * bodyHw + liftBody, p1 + sideVec * bodyHw + liftBody, p1 - sideVec * bodyHw + liftBody, cyanCol)
				var liftCore: Vector3 = Vector3.UP * 0.006
				emitGhostQuad(builder, p0 - sideVec * coreHw + liftCore, p0 + sideVec * coreHw + liftCore, p1 + sideVec * coreHw + liftCore, p1 - sideVec * coreHw + liftCore, goldCol)
			else:
				var guideHw: float = 0.16
				emitGhostQuad(builder, p0 - sideVec * guideHw, p0 + sideVec * guideHw, p1 + sideVec * guideHw, p1 - sideVec * guideHw, subtleCol)

	for turnIdx: int in range(studioPreviewTurns.size()):
		var tTurn: float = studioPreviewTurns[turnIdx]
		var cornerCenter: Vector3 = sampleStudioRouteAt(tTurn, true) - Vector3.UP * 0.41
		var builtCorner: Vector3 = routePosition(tTurn)
		var isEditedCorner: bool = Vector2(cornerCenter.x - builtCorner.x, cornerCenter.z - builtCorner.z).length() > 0.04 or turns.bsearch(tTurn - 0.0005) >= turns.size() or absf(turns[turns.bsearch(tTurn - 0.0005)] - tTurn) > 0.0015
		if isEditedCorner:
			emitGhostDiamond(builder, cornerCenter, 0.66, 0.008, borderCol)
			emitGhostDiamond(builder, cornerCenter, 0.52, 0.011, goldCol)
		else:
			emitGhostDiamond(builder, cornerCenter, 0.28, 0.005, Color(1.0, 0.84, 0.32, 0.62))

	studioGhostRibbon.mesh = builder.commit()
	studioGhostRibbon.visible = true
	studioGhostDirty = true

func clearStudioGhostRibbon() -> void:
	studioGhostDirty = false
	if is_instance_valid(studioGhostRibbon):
		studioGhostRibbon.visible = false
		studioGhostRibbon.mesh = null

func poseStudioPlayerAt(timeSec: float) -> void:
	if not is_instance_valid(player):
		return
	var clamped: float = clampf(timeSec, 0.0, duration)
	nextTurn = turns.bsearch(clamped)
	manualExpectedTurn = nextTurn
	manualOnBeatAssist = false
	var targetPos: Vector3 = sampleStudioRouteAt(clamped, false)
	var surf: Dictionary = floorSurfaceAt(targetPos)
	if not inGap(clamped) and not surf.is_empty():
		targetPos.y = float(surf["position"].y) + 0.5
	player.global_position = targetPos
	syncHeading()
	PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, player.global_transform)
	previousPlayerPosition = player.global_position

func syncStudio3DPreview(timeSec: float, previewTurnsMs: PackedInt32Array, rebuildGhost: bool) -> void:
	var clampedSec: float = clampf(timeSec, 0.0, duration)
	songTime = clampedSec
	manualClock = clampedSec
	audioClock = clampedSec
	var hasPreviewDiff: bool = not previewTurnsMs.is_empty() and not turnsMatchMs(previewTurnsMs)
	if not hasPreviewDiff:
		clearStudioGhostRibbon()
	elif rebuildGhost or not studioGhostDirty or not is_instance_valid(studioGhostRibbon) or studioGhostRibbon.mesh == null:
		rebuildStudioGhostRibbon(previewTurnsMs)
	elif is_instance_valid(studioGhostRibbon):
		studioGhostRibbon.visible = true
	poseStudioPlayerAt(clampedSec)
	currentChapter = stageAt(clampedSec)
	changeChapter(currentChapter)
	snapCameraAndLookTo(clampedSec)

func syncChartDictWithTurnsMs(cleanTurnsMs: PackedInt32Array) -> void:
	var existingByMs: Dictionary = {}
	for metaField: String in ["turn_events", "turns"]:
		var oldTurnsMeta: Variant = chart.get(metaField, [])
		if oldTurnsMeta is Array:
			for item: Variant in oldTurnsMeta:
				if item is Dictionary:
					var d: Dictionary = item as Dictionary
					var keyMs: int = int(d.get("time_ms", -1))
					if keyMs > 0 and not existingByMs.has(keyMs):
						existingByMs[keyMs] = d
	var newMsArray: Array[int] = []
	var newMetaArray: Array[Dictionary] = []
	for tMs: int in cleanTurnsMs:
		newMsArray.append(tMs)
		if existingByMs.has(tMs):
			newMetaArray.append((existingByMs[tMs] as Dictionary).duplicate(true))
		else:
			var vStrength: float = vocalEnergy(float(tMs) / 1000.0)
			var isVocal: bool = vStrength >= 0.12
			newMetaArray.append({
				"time_ms": tMs,
				"source": "studio_vocal" if isVocal else "studio_manual",
				"vocal_time_ms": tMs if isVocal else null,
				"vocal_strength": snappedf(vStrength, 0.0001) if isVocal else null,
				"confidence": 1.0,
				"confidence_kind": "chart_studio_authored",
				"syllable_ids": [],
				"mapper_times_ms": [],
			})
	chart["turns_ms"] = newMsArray
	if chart.has("turn_events"):
		chart["turn_events"] = newMetaArray
	chart["turns"] = newMetaArray
	if chart.has("metadata") and chart["metadata"] is Dictionary:
		var metaDict: Dictionary = chart["metadata"] as Dictionary
		if metaDict.has("vocal_fusion_stats") and metaDict["vocal_fusion_stats"] is Dictionary:
			(metaDict["vocal_fusion_stats"] as Dictionary)["turn_count"] = cleanTurnsMs.size()

func saveStudioChartWithBackup(cleanTurnsMs: PackedInt32Array) -> bool:
	var targetPath: String = chartPath if not chartPath.is_empty() else CHART_PATH
	var backupPath: String = "res://Levels/WorldExecuteMe/chart_before_studio_backup.json" if targetPath == CHART_PATH else (targetPath.get_basename() + "_before_studio_backup.json")
	if (targetPath.begins_with("res://") or backupPath.begins_with("res://")) and (OS.has_feature("web") or OS.has_feature("standalone")):
		push_warning("Cannot write chart into read-only res:// on standalone/web builds: " + targetPath)
		return false
	if not FileAccess.file_exists(backupPath) and FileAccess.file_exists(targetPath):
		var origBytes: PackedByteArray = FileAccess.get_file_as_bytes(targetPath)
		if not origBytes.is_empty():
			var backupFile: FileAccess = FileAccess.open(backupPath, FileAccess.WRITE)
			if backupFile == null:
				push_error("Failed to create chart backup at " + backupPath)
				return false
			backupFile.store_buffer(origBytes)
			backupFile.close()
	syncChartDictWithTurnsMs(cleanTurnsMs)
	var outFile: FileAccess = FileAccess.open(targetPath, FileAccess.WRITE)
	if outFile == null:
		push_error("Failed to write updated chart to " + targetPath)
		return false
	outFile.store_string(JSON.stringify(chart, "  ") + "\n")
	outFile.close()
	return true

func rebuildDynamic3DWorldInPlace() -> void:
	if completeGlideTween and completeGlideTween.is_valid():
		completeGlideTween.kill()
	get_tree().call_group("death_particles", "queue_free")

	CrownCheckpoint.lastCollectedCrown = null
	var events: GameEvents = player.getEvents() if is_instance_valid(player) else null
	for cp: CrownCheckpoint in crownCheckpoints:
		if is_instance_valid(cp):
			cp._stop_crown_animations()
			cp._stop_particles()
			if events != null and events.onPlayerStart.is_connected(cp._on_player_start):
				events.onPlayerStart.disconnect(cp._on_player_start)
	for behavior: Node in collectibles:
		if is_instance_valid(behavior) and not (behavior is CrownCheckpoint):
			if behavior.has_method("killActiveTweens"):
				behavior.call("killActiveTweens")
	LevelManager.reset_to_defaults()

	if is_instance_valid(studioGhostRibbon) and studioGhostRibbon.get_parent() == road:
		road.remove_child(studioGhostRibbon)
	for roadChild: Node in road.get_children():
		road.remove_child(roadChild)
		roadChild.free()

	for dynNode: Node3D in [worldArt, mvDetails, mvStory, mvArchitecture, mvGameplay]:
		if is_instance_valid(dynNode):
			if dynNode.get_parent() != null:
				dynNode.get_parent().remove_child(dynNode)
			dynNode.free()
	worldArt = null
	mvDetails = null
	mvStory = null
	mvArchitecture = null
	mvGameplay = null

	floorBody = null
	routeTable = null
	finishObject = null
	floorSurfaces.clear()
	floorSurfaceBounds.clear()
	floorSurfaceGrid.clear()
	floorSurfaceChunks.clear()
	floorMeshPairs.clear()
	voidMaterializePairs.clear()
	roadPerformPairs.clear()
	crownExclusions.clear()
	jumpPads.clear()
	jumpPadVisuals.clear()
	dropDeckCliffVisual = null
	dropDeckCliffBaseY = 0.0
	cliffEdgeFunnel = null
	jumpComponents.clear()
	jumpRecords.clear()
	airborneEvents.clear()
	airborneTaperIns.clear()
	airborneTaperOuts.clear()
	collectibles.clear()
	crownCheckpoints.clear()
	percentageLabels.clear()
	milestoneTabs.clear()
	barrierBodies.clear()
	barrierSegmentCount = 0
	groundRimSegmentCount = 0
	introRailCount = 0
	sunkenTerraceCount = 0
	imageryPlazaCount = 0
	activeJump = -1
	if is_instance_valid(player):
		player.gravity_scale = 1.0
		player.ClearPool()
		resetTailBatchMM()

	worldArt = load("res://Levels/WorldExecuteMe/WorldArt.gd").new()
	worldArt.name = "WorldArt"
	worldArt.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(worldArt)

	buildRoute()
	if is_instance_valid(studioGhostRibbon):
		road.add_child(studioGhostRibbon)
	clearStudioGhostRibbon()

func applyStudioTurnsAndRebuild(newTurnsMs: PackedInt32Array, saveToDisk: bool) -> bool:
	var cleanMs: PackedInt32Array = sanitizeStudioTurnsMs(newTurnsMs)
	if cleanMs.is_empty():
		return false
	if saveToDisk:
		if not saveStudioChartWithBackup(cleanMs):
			return false
	else:
		syncChartDictWithTurnsMs(cleanMs)

	var preservedSongTime: float = clampf(songTime, 0.0, duration)
	var wasStudioOpen: bool = isChartStudioOpen()

	turns.clear()
	for msVal: int in cleanMs:
		turns.append(float(msVal) / 1000.0)

	rebuildDynamic3DWorldInPlace()

	songTime = preservedSongTime
	manualClock = preservedSongTime
	audioClock = preservedSongTime
	if wasStudioOpen:
		if is_instance_valid(player):
			player.freeze = true
		poseStudioPlayerAt(preservedSongTime)
	snapCameraAndLookTo(preservedSongTime)
	return true

func beginStudioSegmentPlaytest(fromTimeSec: float, newTurnsMs: PackedInt32Array) -> void:
	if not newTurnsMs.is_empty() and not turnsMatchMs(newTurnsMs):
		applyStudioTurnsAndRebuild(newTurnsMs, false)
	clearStudioGhostRibbon()

	if is_instance_valid(chartStudio):
		if chartStudio.has_method("stopStudioAudio"):
			chartStudio.call("stopStudioAudio")
		chartStudio.set("segmentPlaytestActive", true)
		chartStudio.set("studioOpen", false)
		chartStudio.visible = false
		var dock: Control = chartStudio.get("dockPanel") as Control
		if is_instance_valid(dock):
			dock.visible = false

	var startSec: float = clampf(fromTimeSec, 0.0, maxf(0.0, duration - 0.5))
	for jump: Dictionary in jumpWindows:
		var js: float = float(jump["start"])
		var je: float = float(jump["end"])
		if startSec > js - 0.15 and startSec < je + 0.15:
			startSec = maxf(0.0, js - 0.85)
			break

	runGeneration += 1
	studioSegmentPlaytestActive = true
	get_tree().paused = false
	paused = false
	counting = false
	awaitingReviveStart = false
	finished = false
	introActive = false
	introCompleted = true
	setAutoCompleteEnabled(false, false)

	dismissStartPageImmediate()
	setPauseMenuVisible(false)
	clearDemoTrail()
	if not demoModeActive and is_instance_valid(player):
		player.noDeath = false
	if is_instance_valid(hud) and is_instance_valid(hud.modal):
		hud.modal.hide()
	if is_instance_valid(levelUI):
		levelUI.shown = false
		levelUI.replayRequested = false
		levelUI.visible = false
		levelUI._reset_ui()
		levelUI.hideScreen.color.a = 0.0
		levelUI.hideScreen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().call_group("death_particles", "queue_free")

	for i: int in range(jumpPads.size()):
		var afterStart: bool = float(jumpWindows[i]["start"]) >= startSec - 0.15
		jumpPads[i].used = not afterStart
		jumpRecords[i]["launched"] = false
		jumpRecords[i]["landed"] = false
		jumpRecords[i]["maximum_height"] = 0.0
		jumpRecords[i]["maximum_drop"] = 0.0
	activeJump = -1

	LevelManager.GameState = LevelManager.GameStatus.Playing
	player.freeze = false
	player.isLive = true
	player.isEnd = false
	player.gameStarts = true
	player.allowTurn = true
	player.fly = false
	player.gravity_scale = 1.0
	player.allowCreateTail = true
	player.Speed = 0.0
	player.linear_velocity = Vector3.ZERO
	activeJump = -1
	var pMesh: MeshInstance3D = player.get_node_or_null("MeshInstance3D") as MeshInstance3D
	if is_instance_valid(pMesh):
		pMesh.visible = true
	running = true
	lastGroundedSongTime = startSec
	seekTo(startSec, true)
	snapCameraAndLookTo(startSec)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func endStudioSegmentPlaytest(endTimeSec: float) -> void:
	var clampedEnd: float = clampf(endTimeSec, 0.0, duration)
	runGeneration += 1
	studioSegmentPlaytestActive = false
	running = false
	finished = false
	counting = false
	paused = false
	awaitingReviveStart = false
	activeJump = -1
	get_tree().paused = false
	discardSoundTrack()
	for rootChild: Node in get_children():
		if rootChild is AudioStreamPlayer and rootChild != player.SoundTrack:
			var sfxPlayer: AudioStreamPlayer = rootChild as AudioStreamPlayer
			sfxPlayer.stop()
			sfxPlayer.stream = null
			sfxPlayer.queue_free()
	get_tree().call_group("death_particles", "queue_free")
	if is_instance_valid(levelUI):
		levelUI.shown = false
		levelUI.replayRequested = false
		levelUI.visible = false
		levelUI._reset_ui()
		levelUI.hideScreen.color.a = 0.0
		levelUI.hideScreen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(hud):
		if is_instance_valid(hud.modal):
			hud.modal.hide()
		if is_instance_valid(hud.timingLabel):
			hud.timingLabel.text = ""
	LevelManager.GameState = LevelManager.GameStatus.Waiting
	if is_instance_valid(player):
		player.freeze = true
		player.isLive = true
		player.isEnd = false
		player.gravity_scale = 1.0
		player.Speed = 0.0
		player.linear_velocity = Vector3.ZERO
		player.ClearPool()
		resetTailBatchMM()
		var pMesh: MeshInstance3D = player.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if is_instance_valid(pMesh):
			pMesh.visible = true
	songTime = clampedEnd
	manualClock = clampedEnd
	audioClock = clampedEnd
	poseStudioPlayerAt(clampedEnd)
	snapCameraAndLookTo(clampedEnd)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var studio: CanvasLayer = ensureChartStudio()
	if is_instance_valid(studio) and studio.has_method("onSegmentPlaytestEnded"):
		studio.call("onSegmentPlaytestEnded", clampedEnd)

func saveCapture() -> void:
	await RenderingServer.frame_post_draw
	if capturePath.begins_with("res://") and (OS.has_feature("web") or OS.has_feature("standalone")):
		push_warning("Skipping capture write to read-only res://: " + capturePath)
		finishSmoke(0)
		return
	var result: Error = get_viewport().get_texture().get_image().save_png(capturePath)
	print("CAPTURE %s error=%d" % [capturePath, result])
	var drawCalls: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	captureFrameTimes.sort()
	var medIdx: int = int(captureFrameTimes.size() / 2)
	var p95Idx: int = int(float(captureFrameTimes.size() - 1) * 0.95)
	var medianMs: float = captureFrameTimes[medIdx] if not captureFrameTimes.is_empty() else 0.0
	var p95Ms: float = captureFrameTimes[p95Idx] if not captureFrameTimes.is_empty() else 0.0
	var report: Dictionary = {"song_time": songTime, "stage": stageAt(songTime), "turn": nextTurn, "vocal_strength": vocalEnergy(songTime), "render_draw_calls": drawCalls, "frame_median_ms": medianMs, "frame_p95_ms": p95Ms, "frame_samples": captureFrameTimes.size()}
	report["line_valid"] = is_instance_valid(player.line)
	report["grounded"] = player.checkGrounded()
	report["player_position"] = str(player.global_position)
	report["vertical_velocity"] = player.linear_velocity.y
	report["active_jump"] = activeJump
	if is_instance_valid(player.line):
		var end: Vector3 = player.line.to_global(Vector3(0.0, 0.0, 0.5))
		report["player_position"] = str(player.global_position)
		report["tail_end"] = str(end)
		report["tail_to_head_distance"] = end.distance_to(player.global_position)
		report["tail_body_transform"] = str(player.line.get_parent().global_transform)
		report["grounded"] = player.checkGrounded()
	var reportFile: FileAccess = FileAccess.open(capturePath + ".json", FileAccess.WRITE)
	if reportFile:
		reportFile.store_string(JSON.stringify(report, "\t"))
	print("RENDER_METRICS " + JSON.stringify(report))
	finishSmoke(int(result))

func saveReplayCapture(time: float) -> void:
	await RenderingServer.frame_post_draw
	var directory: String = realtimeReportPath.get_base_dir()
	if directory.begins_with("res://") and (OS.has_feature("web") or OS.has_feature("standalone")):
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	var path: String = directory.path_join("replay-%06.2f.png" % time)
	var capturedSongTime: float = songTime
	var captureTick: int = Time.get_ticks_usec()
	var frameImage: Image = get_viewport().get_texture().get_image()
	var readbackMs: float = float(Time.get_ticks_usec() - captureTick) / 1000.0
	var captureThread: Thread = Thread.new()
	var startResult: Error = captureThread.start(frameImage.save_png.bind(path))
	if startResult != OK:
		push_error("Replay capture thread failed to start: %d" % startResult)
		return
	replayCaptureThreads.append(captureThread)
	while captureThread.is_alive():
		await get_tree().process_frame
	var result: int = int(captureThread.wait_to_finish())
	replayCaptureThreads.erase(captureThread)
	print("REPLAY_CAPTURE time=%.3f saved_song_time=%.3f readback_ms=%.3f elapsed_ms=%.3f path=%s error=%d" % [capturedSongTime, songTime, readbackMs, float(Time.get_ticks_usec() - captureTick) / 1000.0, path, result])

func _exit_tree() -> void:
	if is_inside_tree() and is_instance_valid(get_tree().root) and get_tree().root.size_changed.is_connected(onRootViewportSizeChanged):
		get_tree().root.size_changed.disconnect(onRootViewportSizeChanged)
	LevelManager.remove_revive_listener(onRevive)
	for childNode: Node in find_children("*", "AudioStreamPlayer", true, false):
		var asp: AudioStreamPlayer = childNode as AudioStreamPlayer
		if is_instance_valid(asp):
			asp.stop()
			asp.stream = null
	for captureThread: Thread in replayCaptureThreads:
		captureThread.wait_to_finish()
	milestoneTextSpecCache.clear()
