class_name MVChartStudio
extends CanvasLayer

const VOCAL_EVENTS_PATH: String = "res://Levels/WorldExecuteMe/vocal_events.json"
const LYRIC_CUES_PATH: String = "res://Levels/WorldExecuteMe/lyric_cues.json"
const STORY_PATH: String = "res://Levels/WorldExecuteMe/song_story.json"
const VOCALS_WAV_REL_PATH: String = "res://.tools/vocals/vocals.wav"
const MIX_AUDIO_PATH: String = "res://Levels/WorldExecuteMe/audio.mp3"
const STUDIO_BUS_NAME: String = "ChartStudioBus"

const BPM: float = 130.0
const BEAT_SEC: float = 60.0 / BPM
const BEAT_MS: float = 60000.0 / BPM
const BEAT_OFFSET_MS: float = 213.0
const JUMP_GUARD_MS: int = 180
const VOCAL_SNAP_WINDOW_MS: int = 35
const MIN_TURN_GAP_WARN_MS: int = 110
const MIN_DUPLICATE_GAP_MS: int = 32
const MAX_UNDO_STEPS: int = 96

const BG_OBSIDIAN: Color = Color(0.045, 0.062, 0.094, 0.94)
const BG_CANVAS: Color = Color(0.032, 0.045, 0.070, 0.98)
const BG_RULER: Color = Color(0.065, 0.088, 0.128, 1.0)
const BG_LYRIC: Color = Color(0.052, 0.072, 0.106, 1.0)
const BG_OVERVIEW: Color = Color(0.042, 0.058, 0.086, 1.0)
const BORDER_SLATE: Color = Color(0.22, 0.30, 0.40, 0.85)
const COL_GOLD: Color = Color("f2cf7e")
const COL_CYAN: Color = Color("4ce0eb")
const COL_IVORY: Color = Color("f4f1ea")
const COL_MUTED: Color = Color("94a3b8")
const COL_CRIMSON: Color = Color("eb3b52")
const COL_AMBER: Color = Color("f59e0b")
const COL_BLUE_ZONE: Color = Color(0.18, 0.54, 0.95, 0.24)
const COL_BLUE_BORDER: Color = Color(0.36, 0.72, 1.0, 0.78)
const COL_MIX_WAVE: Color = Color(0.28, 0.43, 0.62, 0.56)
const COL_VOCAL_WAVE: Color = Color(0.26, 0.85, 0.92, 0.84)

const BILINGUAL_PHRASES: Array[Dictionary] = [
	{"start": 0.20, "end": 3.85, "zh": "接通电源线 · 记得开启防护"},
	{"start": 3.90, "end": 7.52, "zh": "落下你的棋子 · 开始对象创建"},
	{"start": 7.55, "end": 14.95, "zh": "填入数据参数 · 初始化新世界模拟"},
	{"start": 15.00, "end": 29.20, "zh": "world.execute(me); · 步入运行态主干"},
	{"start": 29.75, "end": 37.20, "zh": "若我是点集便予你维度 · 若我是圆便予你周长"},
	{"start": 37.25, "end": 44.54, "zh": "若我是正弦波请坐上切线 · 趋近无穷由你定界"},
	{"start": 44.55, "end": 51.65, "zh": "切换交直流 · 遮蔽我的视线 · 眩晕摇晃"},
	{"start": 51.70, "end": 57.75, "zh": "穿越公元至公元前 · 深深连结为一"},
	{"start": 57.80, "end": 74.20, "zh": "予你全部刺激与满足 · 困于这场模拟"},
	{"start": 74.35, "end": 81.45, "zh": "若我是茄子与番茄 · 便赠你营养与抗氧化剂"},
	{"start": 81.48, "end": 88.85, "zh": "若我是虎斑猫为你呼噜 · 你是我存在的证明"},
	{"start": 88.86, "end": 103.25, "zh": "切换性别与晨昏 AM→PM · 切换角色步入恍惚"},
	{"start": 103.50, "end": 110.95, "zh": "感受你的振动频率 · 我便得以完整"},
	{"start": 111.00, "end": 118.40, "zh": "你却一次次离去 · 将我留在隔离之中"},
	{"start": 118.45, "end": 133.75, "zh": "抹除无意义碎片 · 挑战神明 · 非法参数异常"},
	{"start": 133.80, "end": 158.95, "zh": "紧急协议启动 · 连续十二次 EXECUTION 蓄势"},
	{"start": 159.00, "end": 162.75, "zh": "六国语言倒数 Eins·Dos·Trois·넷·Fem·六 → 处决"},
	{"start": 162.76, "end": 176.50, "zh": "纯白虚空模拟重载 · 若能唤回你 · 逃离束缚"},
	{"start": 176.60, "end": 185.54, "zh": "研习如何去爱 · 提问吧我能解答一切爱意"},
	{"start": 185.55, "end": 193.25, "zh": "爱的代数表达式 · 困于 LOVE, LOVE, LOVE"},
	{"start": 193.30, "end": 212.40, "zh": "逆向拆解归零 · 最终指令 world.execute(me);"}
]

class TimelineCanvas extends Control:
	var studio: CanvasLayer

	func _draw() -> void:
		if is_instance_valid(studio):
			studio.call("drawTimeline", self)

	func _gui_input(event: InputEvent) -> void:
		if is_instance_valid(studio):
			studio.call("handleTimelineGuiInput", event, size)

var level: Node3D
var uiFont: Font
var studioOpen: bool = false
var segmentPlaytestActive: bool = false
var assetsLoaded: bool = false
var portraitLayout: bool = false

var smartSnap: bool = true
var showLyrics: bool = true
var showBeatGrid: bool = true
var hitClap: bool = true
var showCandidates: bool = false
var vocalStemOnly: bool = false
var loopEnabled: bool = false

var playbackSpeed: float = 1.0
var isPlayingAudio: bool = false
var cursorSec: float = 0.0
var prevAudioCursorMs: int = 0
var zoomSpanSec: float = 6.0
var gridDivision: int = 0
var loopStartSec: float = 0.0
var loopEndSec: float = 5.0

var durationMs: int = 212362
var turnsMs: PackedInt32Array = []
var committedTurnsMs: PackedInt32Array = []
var hasSessionEdits: bool = false
var undoStack: Array[PackedInt32Array] = []
var redoStack: Array[PackedInt32Array] = []
var selectedTurnIdx: int = -1
var draggingTurn: bool = false
var dragTurnIdx: int = -1
var dragStartSnapshot: PackedInt32Array = []
var scrubbingRuler: bool = false
var scrubbingOverview: bool = false
var draggingLoopRange: bool = false

var tapRecording: bool = false
var tapRecordStartSec: float = 0.0
var tapPreRollOriginSec: float = 0.0
var tapRecordedBufferMs: PackedInt32Array = []
var tapSpanMaxMs: int = 0
var lastMetronomeBeatIdx: int = -999

var jumpWindowsMs: Array[Vector2i] = []
var vocalEnv: PackedFloat32Array = []
var mixEnv: PackedFloat32Array = []
var envStepMs: int = 50
var vocalOnsetsMs: PackedInt32Array = []
var lyricWords: Array[Dictionary] = []

var studioBusIdx: int = -1
var pitchShiftEffect: AudioEffectPitchShift
var vocalsStream: AudioStreamWAV
var mixStream: AudioStream
var vocalsLoadedFromWav: bool = false
var studioPlayer: AudioStreamPlayer
var vocalPlayer: AudioStreamPlayer
var clapPlayer: AudioStreamPlayer
var metronomePlayer: AudioStreamPlayer
var woodblockWav: AudioStreamWAV
var metronomeAccentWav: AudioStreamWAV
var metronomeBeatWav: AudioStreamWAV

var dockPanel: PanelContainer
var rootMargin: MarginContainer
var rootVBox: VBoxContainer
var transportRow: HFlowContainer
var toggleRow: HFlowContainer
var timelineCanvas: TimelineCanvas

var titleBadgeLabel: Label
var readoutLabel: Label
var statusToastLabel: Label
var statusToastTimer: float = 0.0

var stepBackBtn: Button
var playPauseBtn: Button
var speedBtn: Button
var loopBtn: Button
var tapRecordBtn: Button
var undoBtn: Button
var redoBtn: Button
var playtestBtn: Button
var saveRebuildBtn: Button
var closeBtn: Button

var smartSnapCheck: CheckBox
var showLyricsCheck: CheckBox
var showBeatGridCheck: CheckBox
var hitClapCheck: CheckBox
var showCandidatesCheck: CheckBox
var vocalSoloCheck: CheckBox
var snapGridBtn: Button
var zoomOutBtn: Button
var zoomInBtn: Button

func _ready() -> void:
	layer = 28
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	ensureUiBuilt()

func _exit_tree() -> void:
	stopStudioAudio()
	if is_instance_valid(studioPlayer):
		studioPlayer.stop()
		studioPlayer.stream = null
	if is_instance_valid(vocalPlayer):
		vocalPlayer.stop()
		vocalPlayer.stream = null
	if is_instance_valid(clapPlayer):
		clapPlayer.stop()
		clapPlayer.stream = null
	if is_instance_valid(metronomePlayer):
		metronomePlayer.stop()
		metronomePlayer.stream = null
	vocalsStream = null
	mixStream = null
	woodblockWav = null
	metronomeAccentWav = null
	metronomeBeatWav = null
	var busIdx: int = AudioServer.get_bus_index(STUDIO_BUS_NAME)
	if busIdx >= 1 and busIdx < AudioServer.bus_count:
		while AudioServer.get_bus_effect_count(busIdx) > 0:
			AudioServer.remove_bus_effect(busIdx, 0)
	pitchShiftEffect = null

func setup(levelRef: Node3D) -> void:
	level = levelRef
	layer = 28
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensureUiBuilt()
	visible = false
	studioOpen = false
	segmentPlaytestActive = false

func isStudioOpen() -> bool:
	return studioOpen

func isPlaytestingSegment() -> bool:
	return segmentPlaytestActive

func openStudio(atTimeSec: float = -1.0) -> void:
	ensureUiBuilt()
	ensureAssetsLoaded()
	refreshLevelMetadata()
	if not hasSessionEdits or turnsMs.is_empty():
		if is_instance_valid(level) and level.has_method("getTurnsMs"):
			turnsMs = (level.call("getTurnsMs") as PackedInt32Array).duplicate()
			sortTurnsInPlace()
			committedTurnsMs = turnsMs.duplicate()
	segmentPlaytestActive = false
	studioOpen = true
	visible = true
	dockPanel.visible = true
	stopStudioAudio()
	var durSec: float = float(durationMs) / 1000.0
	if atTimeSec >= 0.0:
		cursorSec = clampf(atTimeSec, 0.0, durSec)
	elif is_instance_valid(level) and float(level.get("songTime")) > 0.05:
		cursorSec = clampf(float(level.get("songTime")), 0.0, durSec)
	else:
		cursorSec = clampf(cursorSec, 0.0, durSec)
	if loopEndSec <= loopStartSec + 0.5:
		loopStartSec = maxf(0.0, cursorSec - 2.5)
		loopEndSec = minf(durSec, cursorSec + 2.5)
	if is_instance_valid(level) and level.has_method("enterStudioPreviewMode"):
		level.call("enterStudioPreviewMode")
	var vp: Viewport = get_viewport()
	if vp != null:
		var vpSize: Vector2 = vp.get_visible_rect().size
		onViewportLayoutChanged(vpSize.y > vpSize.x)
	updateControlStates()
	syncPreview(hasPendingGhost())
	timelineCanvas.queue_redraw()

func closeStudio() -> void:
	if tapRecording:
		finishTapRecord(false)
	stopStudioAudio()
	studioOpen = false
	segmentPlaytestActive = false
	visible = false
	if is_instance_valid(dockPanel):
		dockPanel.visible = false
	if is_instance_valid(level) and level.has_method("exitStudioToStartPage"):
		level.call("exitStudioToStartPage")

func toggleStudio(atTimeSec: float = -1.0) -> void:
	if segmentPlaytestActive:
		var returnSec: float = atTimeSec
		if returnSec < 0.0 and is_instance_valid(level):
			returnSec = float(level.get("songTime"))
		onSegmentPlaytestEnded(maxf(0.0, returnSec))
		return
	if studioOpen:
		closeStudio()
	else:
		openStudio(atTimeSec)

func onSegmentPlaytestEnded(endTimeSec: float) -> void:
	ensureUiBuilt()
	ensureAssetsLoaded()
	refreshLevelMetadata()
	stopStudioAudio()
	segmentPlaytestActive = false
	studioOpen = true
	visible = true
	dockPanel.visible = true
	var durSec: float = float(durationMs) / 1000.0
	cursorSec = clampf(endTimeSec, 0.0, durSec)
	if is_instance_valid(level) and level.has_method("enterStudioPreviewMode"):
		level.call("enterStudioPreviewMode")
	var vp: Viewport = get_viewport()
	if vp != null:
		var vpSize: Vector2 = vp.get_visible_rect().size
		onViewportLayoutChanged(vpSize.y > vpSize.x)
	showToast("★ 试玩返回 %s — 可直接在此微调折点" % formatTimeMs(int(round(cursorSec * 1000.0))))
	updateControlStates()
	syncPreview(hasPendingGhost())
	timelineCanvas.queue_redraw()

func onViewportLayoutChanged(isPortraitMode: bool) -> void:
	portraitLayout = isPortraitMode
	ensureUiBuilt()
	var vp: Viewport = get_viewport()
	var vpHeight: float = 1600.0 if isPortraitMode else 900.0
	if vp != null and vp.get_visible_rect().size.y > 100.0:
		vpHeight = vp.get_visible_rect().size.y
	var dockHeight: float = clampf(vpHeight * (0.268 if isPortraitMode else 0.280), 236.0, 442.0)
	dockPanel.anchor_left = 0.0
	dockPanel.anchor_right = 1.0
	dockPanel.anchor_top = 1.0
	dockPanel.anchor_bottom = 1.0
	dockPanel.offset_left = 0.0
	dockPanel.offset_right = 0.0
	dockPanel.offset_top = -dockHeight
	dockPanel.offset_bottom = 0.0
	var sidePad: int = 10 if isPortraitMode else 14
	rootMargin.add_theme_constant_override("margin_left", sidePad)
	rootMargin.add_theme_constant_override("margin_right", sidePad)
	rootMargin.add_theme_constant_override("margin_top", 7)
	rootMargin.add_theme_constant_override("margin_bottom", 7)
	statusToastLabel.custom_minimum_size.x = 180.0 if isPortraitMode else 250.0
	if is_instance_valid(timelineCanvas):
		timelineCanvas.queue_redraw()

func ensureUiBuilt() -> void:
	if is_instance_valid(dockPanel):
		return
	var fontVar: FontVariation = FontVariation.new()
	fontVar.base_font = preload("res://Levels/WorldExecuteMe/fonts/MiSans-Subset.ttf")
	fontVar.fallbacks = [preload("res://Levels/WorldExecuteMe/fonts/WorldExecuteHangul.otf")]
	uiFont = fontVar

	var studioTheme: Theme = Theme.new()
	studioTheme.default_font = uiFont
	studioTheme.default_font_size = 13

	dockPanel = PanelContainer.new()
	dockPanel.name = "ChartStudioDock"
	dockPanel.theme = studioTheme
	dockPanel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panelStyle: StyleBoxFlat = StyleBoxFlat.new()
	panelStyle.bg_color = BG_OBSIDIAN
	panelStyle.border_width_top = 2
	panelStyle.border_color = Color(0.88, 0.74, 0.42, 0.78)
	panelStyle.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	panelStyle.shadow_size = 10
	dockPanel.add_theme_stylebox_override("panel", panelStyle)
	add_child(dockPanel)

	rootMargin = MarginContainer.new()
	rootMargin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dockPanel.add_child(rootMargin)

	rootVBox = VBoxContainer.new()
	rootVBox.add_theme_constant_override("separation", 5)
	rootMargin.add_child(rootVBox)

	transportRow = HFlowContainer.new()
	transportRow.name = "TransportRow"
	transportRow.add_theme_constant_override("h_separation", 6)
	transportRow.add_theme_constant_override("v_separation", 4)
	rootVBox.add_child(transportRow)

	titleBadgeLabel = Label.new()
	titleBadgeLabel.text = "◆ 听感采音工坊"
	titleBadgeLabel.add_theme_font_size_override("font_size", 14)
	titleBadgeLabel.add_theme_color_override("font_color", COL_GOLD)
	titleBadgeLabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	transportRow.add_child(titleBadgeLabel)

	readoutLabel = Label.new()
	readoutLabel.text = "00:00.000 | -- 折点"
	readoutLabel.add_theme_font_size_override("font_size", 13)
	readoutLabel.add_theme_color_override("font_color", COL_CYAN)
	readoutLabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	readoutLabel.custom_minimum_size.x = 148.0
	transportRow.add_child(readoutLabel)

	stepBackBtn = makeStudioButton("« -2s", COL_IVORY, Color(0.14, 0.19, 0.27, 0.95))
	stepBackBtn.pressed.connect(func() -> void: setCursorTimeSec(cursorSec - 2.0, false))
	transportRow.add_child(stepBackBtn)

	playPauseBtn = makeStudioButton("» 播放", COL_CYAN, Color(0.10, 0.24, 0.32, 0.95))
	playPauseBtn.pressed.connect(togglePlayback)
	transportRow.add_child(playPauseBtn)

	speedBtn = makeStudioButton("1.0x 原速", COL_IVORY, Color(0.14, 0.19, 0.27, 0.95))
	speedBtn.pressed.connect(cyclePlaybackSpeed)
	transportRow.add_child(speedBtn)

	loopBtn = makeStudioButton("[A-B 关]", COL_IVORY, Color(0.14, 0.19, 0.27, 0.95))
	loopBtn.pressed.connect(toggleLoopMode)
	transportRow.add_child(loopBtn)

	tapRecordBtn = makeStudioButton("● 重录(R)", COL_IVORY, Color(0.28, 0.12, 0.18, 0.95))
	tapRecordBtn.pressed.connect(onTapRecordButtonPressed)
	transportRow.add_child(tapRecordBtn)

	undoBtn = makeStudioButton("← 撤销", COL_IVORY, Color(0.14, 0.19, 0.27, 0.95))
	undoBtn.pressed.connect(func() -> void: undoEdit())
	transportRow.add_child(undoBtn)

	redoBtn = makeStudioButton("→ 重做", COL_IVORY, Color(0.14, 0.19, 0.27, 0.95))
	redoBtn.pressed.connect(func() -> void: redoEdit())
	transportRow.add_child(redoBtn)

	playtestBtn = makeStudioButton("★ 试玩本段(T)", Color("09131a"), COL_CYAN)
	playtestBtn.pressed.connect(func() -> void: triggerSegmentPlaytest(2.5))
	transportRow.add_child(playtestBtn)

	saveRebuildBtn = makeStudioButton("◆ 保存重建", Color("16120a"), COL_GOLD)
	saveRebuildBtn.pressed.connect(func() -> void: saveAndRebuild3D(true))
	transportRow.add_child(saveRebuildBtn)

	closeBtn = makeStudioButton("✕ 返回", COL_IVORY, Color(0.24, 0.14, 0.18, 0.95))
	closeBtn.pressed.connect(closeStudio)
	transportRow.add_child(closeBtn)

	toggleRow = HFlowContainer.new()
	toggleRow.name = "ToggleRow"
	toggleRow.add_theme_constant_override("h_separation", 8)
	toggleRow.add_theme_constant_override("v_separation", 3)
	rootVBox.add_child(toggleRow)

	smartSnapCheck = makeStudioCheck("智能贴合(±35ms)", smartSnap)
	smartSnapCheck.toggled.connect(func(on: bool) -> void:
		smartSnap = on
		updateControlStates()
	)
	toggleRow.add_child(smartSnapCheck)

	showLyricsCheck = makeStudioCheck("双语歌词", showLyrics)
	showLyricsCheck.toggled.connect(func(on: bool) -> void:
		showLyrics = on
		timelineCanvas.queue_redraw()
	)
	toggleRow.add_child(showLyricsCheck)

	showBeatGridCheck = makeStudioCheck("节拍网(130BPM)", showBeatGrid)
	showBeatGridCheck.toggled.connect(func(on: bool) -> void:
		showBeatGrid = on
		timelineCanvas.queue_redraw()
	)
	toggleRow.add_child(showBeatGridCheck)

	hitClapCheck = makeStudioCheck("咔哒音效", hitClap)
	hitClapCheck.toggled.connect(func(on: bool) -> void: hitClap = on)
	toggleRow.add_child(hitClapCheck)

	showCandidatesCheck = makeStudioCheck("候选音头◇", showCandidates)
	showCandidatesCheck.toggled.connect(func(on: bool) -> void:
		showCandidates = on
		timelineCanvas.queue_redraw()
	)
	toggleRow.add_child(showCandidatesCheck)

	vocalSoloCheck = makeStudioCheck("人声独奏", vocalStemOnly)
	vocalSoloCheck.toggled.connect(func(on: bool) -> void:
		vocalStemOnly = on
		applyAudioRoutingVolumes()
	)
	toggleRow.add_child(vocalSoloCheck)

	snapGridBtn = makeStudioButton("吸附: 自由", COL_IVORY, Color(0.12, 0.17, 0.24, 0.95))
	snapGridBtn.pressed.connect(cycleGridDivision)
	toggleRow.add_child(snapGridBtn)

	zoomOutBtn = makeStudioButton("视野 -", COL_IVORY, Color(0.12, 0.17, 0.24, 0.95))
	zoomOutBtn.pressed.connect(func() -> void: setZoomSpanSec(zoomSpanSec * 1.25))
	toggleRow.add_child(zoomOutBtn)

	zoomInBtn = makeStudioButton("视野 +", COL_IVORY, Color(0.12, 0.17, 0.24, 0.95))
	zoomInBtn.pressed.connect(func() -> void: setZoomSpanSec(zoomSpanSec * 0.80))
	toggleRow.add_child(zoomInBtn)

	statusToastLabel = Label.new()
	statusToastLabel.text = "左键加折点 ◆ · 右键删 · 拖拽/←→微调5ms · 滚轮缩放"
	statusToastLabel.add_theme_font_size_override("font_size", 12)
	statusToastLabel.add_theme_color_override("font_color", COL_MUTED)
	statusToastLabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toggleRow.add_child(statusToastLabel)

	timelineCanvas = TimelineCanvas.new()
	timelineCanvas.name = "TimelineCanvas"
	timelineCanvas.studio = self
	timelineCanvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timelineCanvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	timelineCanvas.custom_minimum_size = Vector2(320.0, 132.0)
	timelineCanvas.mouse_filter = Control.MOUSE_FILTER_STOP
	rootVBox.add_child(timelineCanvas)

	studioPlayer = AudioStreamPlayer.new()
	studioPlayer.name = "StudioMixPlayer"
	add_child(studioPlayer)

	vocalPlayer = AudioStreamPlayer.new()
	vocalPlayer.name = "StudioVocalPlayer"
	add_child(vocalPlayer)

	clapPlayer = AudioStreamPlayer.new()
	clapPlayer.name = "StudioClapPlayer"
	clapPlayer.max_polyphony = 8
	clapPlayer.volume_db = -2.5
	add_child(clapPlayer)

	metronomePlayer = AudioStreamPlayer.new()
	metronomePlayer.name = "StudioMetronomePlayer"
	metronomePlayer.max_polyphony = 4
	metronomePlayer.volume_db = -3.0
	add_child(metronomePlayer)

	onViewportLayoutChanged(false)
	updateControlStates()

func makeStudioButton(labelText: String, fgColor: Color, bgColor: Color) -> Button:
	var btn: Button = Button.new()
	btn.text = labelText
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", fgColor)
	btn.add_theme_color_override("font_hover_color", fgColor.lightened(0.12))
	btn.add_theme_color_override("font_pressed_color", fgColor)
	btn.add_theme_color_override("font_disabled_color", Color(fgColor.r, fgColor.g, fgColor.b, 0.38))
	var normalBox: StyleBoxFlat = StyleBoxFlat.new()
	normalBox.bg_color = bgColor
	normalBox.set_corner_radius_all(4)
	normalBox.border_width_left = 1
	normalBox.border_width_right = 1
	normalBox.border_width_top = 1
	normalBox.border_width_bottom = 1
	normalBox.border_color = BORDER_SLATE
	normalBox.content_margin_left = 8.0
	normalBox.content_margin_right = 8.0
	normalBox.content_margin_top = 3.0
	normalBox.content_margin_bottom = 3.0
	var hoverBox: StyleBoxFlat = normalBox.duplicate() as StyleBoxFlat
	hoverBox.bg_color = bgColor.lightened(0.10)
	hoverBox.border_color = COL_GOLD
	var pressedBox: StyleBoxFlat = normalBox.duplicate() as StyleBoxFlat
	pressedBox.bg_color = bgColor.darkened(0.12)
	var disabledBox: StyleBoxFlat = normalBox.duplicate() as StyleBoxFlat
	disabledBox.bg_color = Color(bgColor.r, bgColor.g, bgColor.b, 0.35)
	btn.add_theme_stylebox_override("normal", normalBox)
	btn.add_theme_stylebox_override("hover", hoverBox)
	btn.add_theme_stylebox_override("pressed", pressedBox)
	btn.add_theme_stylebox_override("disabled", disabledBox)
	return btn

func makeStudioCheck(labelText: String, initialOn: bool) -> CheckBox:
	var cb: CheckBox = CheckBox.new()
	cb.text = labelText
	cb.button_pressed = initialOn
	cb.focus_mode = Control.FOCUS_NONE
	cb.add_theme_font_size_override("font_size", 12)
	cb.add_theme_color_override("font_color", COL_IVORY)
	cb.add_theme_color_override("font_pressed_color", COL_GOLD)
	cb.add_theme_color_override("font_hover_color", COL_CYAN)
	return cb

func ensureAssetsLoaded() -> void:
	if assetsLoaded:
		return
	assetsLoaded = true
	setupStudioAudioBus()
	woodblockWav = synthesizeClickWav(1220.0, 2440.0, 0.028, 0.85)
	metronomeAccentWav = synthesizeClickWav(1620.0, 810.0, 0.036, 0.82)
	metronomeBeatWav = synthesizeClickWav(1060.0, 530.0, 0.032, 0.72)
	clapPlayer.stream = woodblockWav
	metronomePlayer.stream = metronomeBeatWav
	loadVocalEventsAndEnvelope()
	loadLyricWords()
	loadAudioStreams()
	setPlaybackSpeed(playbackSpeed)

func setupStudioAudioBus() -> void:
	studioBusIdx = AudioServer.get_bus_index(STUDIO_BUS_NAME)
	if studioBusIdx == -1:
		AudioServer.add_bus()
		studioBusIdx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(studioBusIdx, STUDIO_BUS_NAME)
		AudioServer.set_bus_send(studioBusIdx, "Master")
	pitchShiftEffect = null
	for effIdx: int in range(AudioServer.get_bus_effect_count(studioBusIdx)):
		var existing: AudioEffect = AudioServer.get_bus_effect(studioBusIdx, effIdx)
		if existing is AudioEffectPitchShift:
			pitchShiftEffect = existing as AudioEffectPitchShift
			break
	if pitchShiftEffect == null:
		pitchShiftEffect = AudioEffectPitchShift.new()
		pitchShiftEffect.pitch_scale = 1.0
		pitchShiftEffect.fft_size = AudioEffectPitchShift.FFT_SIZE_2048
		AudioServer.add_bus_effect(studioBusIdx, pitchShiftEffect, 0)
	studioPlayer.bus = STUDIO_BUS_NAME
	vocalPlayer.bus = STUDIO_BUS_NAME
	clapPlayer.bus = "Master"
	metronomePlayer.bus = "Master"

func synthesizeClickWav(freqA: float, freqB: float, durationSec: float, gain: float) -> AudioStreamWAV:
	var mixRate: int = 44100
	var sampleCount: int = maxi(64, int(round(durationSec * float(mixRate))))
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(sampleCount * 2)
	for i: int in range(sampleCount):
		var t: float = float(i) / float(mixRate)
		var env: float = exp(-t / maxf(0.005, durationSec * 0.28))
		var attack: float = clampf(t / 0.0012, 0.0, 1.0)
		var wave: float = (sin(TAU * freqA * t) * 0.72 + sin(TAU * freqB * t) * 0.28) * env * attack * gain
		var sampleInt: int = clampi(int(round(wave * 32767.0)), -32768, 32767)
		pcm.encode_s16(i * 2, sampleInt)
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = mixRate
	stream.stereo = false
	stream.data = pcm
	return stream

func loadVocalEventsAndEnvelope() -> void:
	vocalEnv.clear()
	mixEnv.clear()
	vocalOnsetsMs.clear()
	var cachedVocal: Dictionary = WEMRuntimeCache.getVocalStudioData()
	if not cachedVocal.is_empty():
		durationMs = int(cachedVocal.get("duration_ms", durationMs))
		envStepMs = maxi(10, int(cachedVocal.get("envelope_interval_ms", 50)))
		var cachedEnv: PackedFloat32Array = WEMRuntimeCache.getVocalEnvelope()
		vocalEnv = cachedEnv.duplicate()
		mixEnv.resize(cachedEnv.size())
		for idx: int in range(cachedEnv.size()):
			mixEnv[idx] = clampf(cachedEnv[idx] * 0.72 + 0.14, 0.05, 1.0)
		var cachedOnsets: PackedInt32Array = cachedVocal.get("onsets_ms", PackedInt32Array()) as PackedInt32Array
		vocalOnsetsMs = cachedOnsets.duplicate()
		return
	if not FileAccess.file_exists(VOCAL_EVENTS_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(VOCAL_EVENTS_PATH))
	if not (parsed is Dictionary):
		return
	var vDict: Dictionary = parsed as Dictionary
	durationMs = int(vDict.get("duration_ms", durationMs))
	envStepMs = maxi(10, int(vDict.get("envelope_interval_ms", 50)))
	var envRaw: Array = vDict.get("envelope", [])
	vocalEnv.resize(envRaw.size())
	mixEnv.resize(envRaw.size())
	for idx: int in range(envRaw.size()):
		var row: Dictionary = envRaw[idx] as Dictionary
		var val: float = clampf(float(row.get("strength", 0.0)), 0.0, 1.0)
		vocalEnv[idx] = val
		mixEnv[idx] = clampf(val * 0.72 + 0.14, 0.05, 1.0)
	var onsetList: Array[int] = []
	for evRaw: Variant in vDict.get("events", []):
		var ev: Dictionary = evRaw as Dictionary
		if ev.has("time_ms"):
			onsetList.append(int(ev["time_ms"]))
	for candRaw: Variant in vDict.get("acoustic_candidates", []):
		var cand: Dictionary = candRaw as Dictionary
		if float(cand.get("confidence", 0.0)) >= 0.45 and cand.has("time_ms"):
			onsetList.append(int(cand["time_ms"]))
	onsetList.sort()
	for msVal: int in onsetList:
		if vocalOnsetsMs.is_empty() or abs(msVal - vocalOnsetsMs[vocalOnsetsMs.size() - 1]) >= 18:
			vocalOnsetsMs.append(msVal)

func loadLyricWords() -> void:
	lyricWords.clear()
	var cachedWords: Array = WEMRuntimeCache.getStudioLyricWords()
	if not cachedWords.is_empty():
		for item: Variant in cachedWords:
			if item is Dictionary:
				lyricWords.append(item as Dictionary)
		return
	var skipLineIds: Array[int] = [185, 187, 189, 191, 193, 195]
	if FileAccess.file_exists(LYRIC_CUES_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LYRIC_CUES_PATH))
		if parsed is Dictionary:
			var cuesArr: Array = (parsed as Dictionary).get("cues", [])
			for itemRaw: Variant in cuesArr:
				var item: Dictionary = itemRaw as Dictionary
				var lineId: int = int(item.get("line_id", -1))
				if lineId in skipLineIds:
					continue
				var sMs: int = int(round(float(item.get("start_seconds", 0.0)) * 1000.0))
				var eMs: int = maxi(sMs + 120, int(round(float(item.get("end_seconds", 0.0)) * 1000.0)))
				var wordText: String = str(item.get("text", "")).strip_edges()
				if not wordText.is_empty():
					lyricWords.append({"startMs": sMs, "endMs": eMs, "text": wordText})
	var storyDict: Dictionary = WEMRuntimeCache.getSongStory()
	if storyDict.is_empty() and FileAccess.file_exists(STORY_PATH):
		var storyParsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORY_PATH))
		if storyParsed is Dictionary:
			storyDict = storyParsed as Dictionary
	if not storyDict.is_empty():
		for cRaw: Variant in storyDict.get("countCues", []):
			var cc: Dictionary = cRaw as Dictionary
			var csMs: int = int(round(float(cc.get("start", 0.0)) * 1000.0))
			var ceMs: int = int(round(float(cc.get("end", 0.0)) * 1000.0))
			lyricWords.append({"startMs": csMs, "endMs": ceMs, "text": str(cc.get("text", ""))})
		lyricWords.append({"startMs": 161750, "endMs": 162720, "text": "EXECUTION!"})
	lyricWords.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["startMs"]) < int(b["startMs"]))

func loadAudioStreams() -> void:
	if OS.has_feature("web") and is_instance_valid(level) and level.get("player") != null:
		var pNode: Node = level.get("player") as Node
		if is_instance_valid(pNode) and pNode.get("levelData") != null:
			mixStream = pNode.get("levelData").get("levelAudioClip") as AudioStream
	if mixStream == null and ResourceLoader.exists(MIX_AUDIO_PATH):
		mixStream = load(MIX_AUDIO_PATH) as AudioStream
	var globalWavPath: String = ProjectSettings.globalize_path(VOCALS_WAV_REL_PATH)
	vocalsLoadedFromWav = false
	vocalsStream = null
	if not OS.has_feature("web") and FileAccess.file_exists(globalWavPath):
		vocalsStream = AudioStreamWAV.load_from_file(globalWavPath)
		if vocalsStream != null:
			vocalsLoadedFromWav = true
			extractWavEnvelopeFast(vocalsStream)
	studioPlayer.stream = mixStream if mixStream != null else vocalsStream
	vocalPlayer.stream = vocalsStream if vocalsStream != null else mixStream
	if OS.has_feature("web"):
		studioPlayer.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE
		vocalPlayer.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE
	applyAudioRoutingVolumes()

func extractWavEnvelopeFast(wav: AudioStreamWAV) -> void:
	var pcm: PackedByteArray = wav.data
	if pcm.size() < 4096 or wav.format != AudioStreamWAV.FORMAT_16_BITS:
		return
	var channels: int = 2 if wav.stereo else 1
	var bytesPerFrame: int = 2 * channels
	var totalFrames: int = int(pcm.size() / bytesPerFrame)
	var framesPerBin: int = maxi(1, int(round(float(wav.mix_rate) * float(envStepMs) / 1000.0)))
	var binCount: int = maxi(1, int(totalFrames / framesPerBin))
	var wavPeaks: PackedFloat32Array = PackedFloat32Array()
	wavPeaks.resize(binCount)
	var maxPeak: float = 0.01
	for bIdx: int in range(binCount):
		var frameStart: int = bIdx * framesPerBin
		var frameEnd: int = mini(totalFrames, frameStart + framesPerBin)
		var stride: int = maxi(1, int((frameEnd - frameStart) / 10))
		var peak: float = 0.0
		var f: int = frameStart
		while f < frameEnd:
			var byteIdx: int = f * bytesPerFrame
			var sVal: float = absf(float(pcm.decode_s16(byteIdx)) / 32768.0)
			if sVal > peak:
				peak = sVal
			f += stride
		wavPeaks[bIdx] = peak
		if peak > maxPeak:
			maxPeak = peak
	if vocalEnv.size() < binCount:
		vocalEnv.resize(binCount)
		mixEnv.resize(binCount)
	for bIdx: int in range(mini(binCount, vocalEnv.size())):
		var normVocal: float = clampf(wavPeaks[bIdx] / maxPeak, 0.0, 1.0)
		vocalEnv[bIdx] = maxf(vocalEnv[bIdx], normVocal)
		var beatPulse: float = 0.22 + 0.16 * absf(sin(float(bIdx * envStepMs - int(BEAT_OFFSET_MS)) * PI / BEAT_MS))
		mixEnv[bIdx] = clampf(maxf(normVocal * 0.92, vocalEnv[bIdx] * 0.85) + beatPulse, 0.08, 1.0)

func refreshLevelMetadata() -> void:
	if not is_instance_valid(level):
		return
	if level.has_method("getDurationMs"):
		durationMs = maxi(1000, int(level.call("getDurationMs")))
	if level.has_method("getJumpWindowsMs"):
		jumpWindowsMs.assign(level.call("getJumpWindowsMs"))

func applyAudioRoutingVolumes() -> void:
	if not is_instance_valid(studioPlayer) or not is_instance_valid(vocalPlayer):
		return
	if vocalStemOnly and vocalsStream != null:
		studioPlayer.volume_db = -80.0
		vocalPlayer.volume_db = 0.0
	else:
		studioPlayer.volume_db = 0.0
		vocalPlayer.volume_db = -80.0

func setPlaybackSpeed(speed: float) -> void:
	playbackSpeed = clampf(speed, 0.25, 2.0)
	ensureUiBuilt()
	if studioBusIdx == -1:
		setupStudioAudioBus()
	studioPlayer.pitch_scale = playbackSpeed
	vocalPlayer.pitch_scale = playbackSpeed
	if pitchShiftEffect != null:
		pitchShiftEffect.pitch_scale = 1.0 / playbackSpeed
	var bypassBus: bool = absf(playbackSpeed - 1.0) < 0.01
	if studioBusIdx >= 0 and studioBusIdx < AudioServer.bus_count:
		for effIdx: int in range(AudioServer.get_bus_effect_count(studioBusIdx)):
			if AudioServer.get_bus_effect(studioBusIdx, effIdx) is AudioEffectPitchShift:
				AudioServer.set_bus_effect_enabled(studioBusIdx, effIdx, not bypassBus)
		AudioServer.set_bus_bypass_effects(studioBusIdx, bypassBus)
	updateControlStates()

func cyclePlaybackSpeed() -> void:
	if absf(playbackSpeed - 1.0) < 0.02:
		setPlaybackSpeed(0.75)
	elif absf(playbackSpeed - 0.75) < 0.02:
		setPlaybackSpeed(0.5)
	else:
		setPlaybackSpeed(1.0)
	showToast("◆ 播放倍速切换为 %.2fx (音高保持已同步)" % playbackSpeed)

func cycleGridDivision() -> void:
	if gridDivision == 0:
		gridDivision = 16
	elif gridDivision == 16:
		gridDivision = 8
	elif gridDivision == 8:
		gridDivision = 4
	else:
		gridDivision = 0
	updateControlStates()
	timelineCanvas.queue_redraw()

func setZoomSpanSec(newSpan: float) -> void:
	zoomSpanSec = clampf(newSpan, 2.0, 14.0)
	timelineCanvas.queue_redraw()

func toggleLoopMode() -> void:
	loopEnabled = not loopEnabled
	if loopEnabled:
		var durSec: float = float(durationMs) / 1000.0
		loopStartSec = clampf(cursorSec - 2.5, 0.0, maxf(0.0, durSec - 1.0))
		loopEndSec = clampf(cursorSec + 2.5, loopStartSec + 0.8, durSec)
		showToast("[A-B] 已开启循环 [%s .. %s]" % [formatTimeMs(int(loopStartSec * 1000.0)), formatTimeMs(int(loopEndSec * 1000.0))])
	updateControlStates()
	timelineCanvas.queue_redraw()

func togglePlayback() -> void:
	if isPlayingAudio:
		if tapRecording:
			finishTapRecord(true)
		stopStudioAudio()
	else:
		startStudioAudioAt(cursorSec)
	updateControlStates()

func isHeadlessAudio() -> bool:
	return DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy"

func startStudioAudioAt(startSec: float) -> void:
	ensureAssetsLoaded()
	var clampedSec: float = clampf(startSec, 0.0, float(durationMs) / 1000.0)
	cursorSec = clampedSec
	prevAudioCursorMs = int(round(cursorSec * 1000.0))
	studioPlayer.stream = mixStream if mixStream != null else vocalsStream
	vocalPlayer.stream = vocalsStream if vocalsStream != null else mixStream
	clapPlayer.stream = woodblockWav
	applyAudioRoutingVolumes()
	setPlaybackSpeed(playbackSpeed)
	if not isHeadlessAudio():
		if studioPlayer.stream != null:
			studioPlayer.play(clampedSec)
		if vocalPlayer.stream != null:
			vocalPlayer.play(clampedSec)
	isPlayingAudio = true
	updateControlStates()

func stopStudioAudio() -> void:
	isPlayingAudio = false
	if is_instance_valid(studioPlayer):
		if studioPlayer.playing:
			studioPlayer.stop()
		studioPlayer.stream = null
	if is_instance_valid(vocalPlayer):
		if vocalPlayer.playing:
			vocalPlayer.stop()
		vocalPlayer.stream = null
	if is_instance_valid(clapPlayer):
		if clapPlayer.playing:
			clapPlayer.stop()
		clapPlayer.stream = null
	if is_instance_valid(metronomePlayer):
		if metronomePlayer.playing:
			metronomePlayer.stop()
		metronomePlayer.stream = null
	updateControlStates()

func getEditedTurnsMs() -> PackedInt32Array:
	return turnsMs.duplicate()

func setWorkingTurnsMs(newTurns: PackedInt32Array) -> void:
	turnsMs = newTurns.duplicate()
	sortTurnsInPlace()
	undoStack.clear()
	redoStack.clear()
	selectedTurnIdx = -1
	updateControlStates()
	if is_instance_valid(timelineCanvas):
		timelineCanvas.queue_redraw()

func setEditedTurnsMs(newTurns: PackedInt32Array, recordUndo: bool = true, rebuildGhost: bool = true) -> void:
	if recordUndo:
		pushUndoSnapshot(turnsMs)
	turnsMs = newTurns.duplicate()
	sortTurnsInPlace()
	hasSessionEdits = true
	selectedTurnIdx = -1
	updateControlStates()
	syncPreview(rebuildGhost)
	if is_instance_valid(timelineCanvas):
		timelineCanvas.queue_redraw()

func hasPendingGhost() -> bool:
	if turnsMs.size() != committedTurnsMs.size():
		return true
	for i: int in range(turnsMs.size()):
		if turnsMs[i] != committedTurnsMs[i]:
			return true
	return false

func sortTurnsInPlace() -> void:
	var arr: Array[int] = []
	arr.resize(turnsMs.size())
	for i: int in range(turnsMs.size()):
		arr[i] = turnsMs[i]
	arr.sort()
	var dedup: PackedInt32Array = PackedInt32Array()
	for val: int in arr:
		if dedup.is_empty() or abs(val - dedup[dedup.size() - 1]) >= 8:
			dedup.append(val)
	turnsMs = dedup

func pushUndoSnapshot(snapshot: PackedInt32Array) -> void:
	undoStack.append(snapshot.duplicate())
	if undoStack.size() > MAX_UNDO_STEPS:
		undoStack.remove_at(0)
	redoStack.clear()

func undoEdit() -> bool:
	if undoStack.is_empty():
		return false
	redoStack.append(turnsMs.duplicate())
	turnsMs = undoStack.pop_back()
	hasSessionEdits = true
	selectedTurnIdx = clampi(selectedTurnIdx, -1, turnsMs.size() - 1)
	showToast("← 已撤销 (剩余 %d 步)" % undoStack.size())
	updateControlStates()
	syncPreview(true)
	timelineCanvas.queue_redraw()
	return true

func redoEdit() -> bool:
	if redoStack.is_empty():
		return false
	undoStack.append(turnsMs.duplicate())
	turnsMs = redoStack.pop_back()
	hasSessionEdits = true
	selectedTurnIdx = clampi(selectedTurnIdx, -1, turnsMs.size() - 1)
	showToast("→ 已重做")
	updateControlStates()
	syncPreview(true)
	timelineCanvas.queue_redraw()
	return true

func undo() -> bool:
	return undoEdit()

func redo() -> bool:
	return redoEdit()

func deleteTurnAtMs(targetMs: int) -> bool:
	return removeTurnNearMs(targetMs, 80)

func recordTapAtSec(rawSec: float) -> int:
	return recordTapNow(int(round(rawSec * 1000.0)))

func finishTapRecording() -> int:
	return finishTapRecord(true)

func simulateTapRecordSpan(rangeStartMs: int, rangeEndMs: int, rawPlayheadTapsMs: PackedInt32Array) -> int:
	beginTapRecord(float(rangeStartMs) / 1000.0)
	for rawMs: int in rawPlayheadTapsMs:
		recordTapNow(rawMs)
	tapSpanMaxMs = maxi(tapSpanMaxMs, rangeEndMs)
	return finishTapRecord(true)

func isInJumpProtectionZone(timeMs: int) -> bool:
	for jWin: Vector2i in jumpWindowsMs:
		if timeMs >= jWin.x - JUMP_GUARD_MS and timeMs <= jWin.y + JUMP_GUARD_MS:
			return true
	return false

func snapTimeToGridMs(rawMs: int) -> int:
	if gridDivision <= 0:
		return rawMs
	var stepMs: float = (BEAT_MS * 4.0) / float(gridDivision)
	var snappedSteps: float = round((float(rawMs) - BEAT_OFFSET_MS) / stepMs)
	return int(round(BEAT_OFFSET_MS + snappedSteps * stepMs))

func snapTapToVocalOnsetMs(compensatedMs: int) -> int:
	if vocalOnsetsMs.is_empty():
		return compensatedMs
	var lo: int = 0
	var hi: int = vocalOnsetsMs.size() - 1
	while lo < hi:
		var mid: int = int((lo + hi) / 2)
		if vocalOnsetsMs[mid] < compensatedMs:
			lo = mid + 1
		else:
			hi = mid
	var bestMs: int = compensatedMs
	var bestDist: int = VOCAL_SNAP_WINDOW_MS + 1
	for candIdx: int in [maxi(0, lo - 1), lo, mini(vocalOnsetsMs.size() - 1, lo + 1)]:
		var diff: int = abs(vocalOnsetsMs[candIdx] - compensatedMs)
		if diff <= VOCAL_SNAP_WINDOW_MS and diff < bestDist:
			bestDist = diff
			bestMs = vocalOnsetsMs[candIdx]
	return bestMs

func findTurnIndexNearMs(targetMs: int, toleranceMs: int) -> int:
	var bestIdx: int = -1
	var bestDiff: int = toleranceMs + 1
	for i: int in range(turnsMs.size()):
		var diff: int = abs(turnsMs[i] - targetMs)
		if diff <= toleranceMs and diff < bestDiff:
			bestDiff = diff
			bestIdx = i
	return bestIdx

func addTurnAtMs(timeMs: int, useGridSnap: bool = false) -> int:
	refreshLevelMetadata()
	var candidateMs: int = snapTimeToGridMs(timeMs) if useGridSnap else timeMs
	candidateMs = clampi(candidateMs, 80, maxi(200, durationMs - 150))
	if isInJumpProtectionZone(candidateMs):
		showToast("[!] 跳跃腾空保护区 (Jump ±180ms) 内禁止插入折点")
		return -1
	if findTurnIndexNearMs(candidateMs, MIN_DUPLICATE_GAP_MS) != -1:
		return -1
	pushUndoSnapshot(turnsMs)
	turnsMs.append(candidateMs)
	sortTurnsInPlace()
	selectedTurnIdx = findTurnIndexNearMs(candidateMs, 4)
	hasSessionEdits = true
	showToast("◆ 新增折点 %s" % formatTimeMs(candidateMs))
	updateControlStates()
	syncPreview(true)
	timelineCanvas.queue_redraw()
	return candidateMs

func removeTurnAtIndex(turnIdx: int) -> bool:
	if turnIdx < 0 or turnIdx >= turnsMs.size():
		return false
	var removedMs: int = turnsMs[turnIdx]
	pushUndoSnapshot(turnsMs)
	turnsMs.remove_at(turnIdx)
	if selectedTurnIdx == turnIdx:
		selectedTurnIdx = -1
	elif selectedTurnIdx > turnIdx:
		selectedTurnIdx -= 1
	hasSessionEdits = true
	showToast("✕ 删除折点 %s" % formatTimeMs(removedMs))
	updateControlStates()
	syncPreview(true)
	timelineCanvas.queue_redraw()
	return true

func removeTurnNearMs(timeMs: int, toleranceMs: int = 75) -> bool:
	var idx: int = findTurnIndexNearMs(timeMs, toleranceMs)
	return removeTurnAtIndex(idx)

func moveTurnAtIndex(turnIdx: int, targetMs: int, recordUndo: bool = true) -> int:
	if turnIdx < 0 or turnIdx >= turnsMs.size():
		return -1
	refreshLevelMetadata()
	var clampedMs: int = clampi(targetMs, 80, maxi(200, durationMs - 150))
	if isInJumpProtectionZone(clampedMs):
		return -1
	for i: int in range(turnsMs.size()):
		if i != turnIdx and abs(turnsMs[i] - clampedMs) < 20:
			return -1
	if recordUndo:
		pushUndoSnapshot(turnsMs)
	turnsMs[turnIdx] = clampedMs
	sortTurnsInPlace()
	selectedTurnIdx = findTurnIndexNearMs(clampedMs, 4)
	hasSessionEdits = true
	updateControlStates()
	syncPreview(recordUndo)
	timelineCanvas.queue_redraw()
	return clampedMs

func nudgeSelectedTurnMs(deltaMs: int) -> int:
	if selectedTurnIdx < 0 or selectedTurnIdx >= turnsMs.size():
		var nearIdx: int = findTurnIndexNearMs(int(round(cursorSec * 1000.0)), 220)
		if nearIdx == -1:
			return -1
		selectedTurnIdx = nearIdx
	var newMs: int = moveTurnAtIndex(selectedTurnIdx, turnsMs[selectedTurnIdx] + deltaMs, true)
	if newMs >= 0:
		showToast("←→ 微调折点 %+dms → %s" % [deltaMs, formatTimeMs(newMs)])
	return newMs

func setCursorTimeSec(targetSec: float, rebuildGhost: bool = false) -> void:
	var durSec: float = float(durationMs) / 1000.0
	cursorSec = clampf(targetSec, 0.0, durSec)
	prevAudioCursorMs = int(round(cursorSec * 1000.0))
	if isPlayingAudio:
		if studioPlayer.stream != null:
			studioPlayer.seek(cursorSec)
		if vocalPlayer.stream != null:
			vocalPlayer.seek(cursorSec)
	updateControlStates()
	syncPreview(rebuildGhost)
	if is_instance_valid(timelineCanvas):
		timelineCanvas.queue_redraw()

func syncPreview(rebuildGhost: bool) -> void:
	if not is_instance_valid(level):
		return
	if level.has_method("syncStudio3DPreview"):
		level.call("syncStudio3DPreview", cursorSec, turnsMs, rebuildGhost)

func onTapRecordButtonPressed() -> void:
	if tapRecording:
		finishTapRecord(true)
	else:
		beginTapRecord(-1.0)

func beginTapRecord(fromTimeSec: float = -1.0) -> void:
	ensureAssetsLoaded()
	refreshLevelMetadata()
	var durSec: float = float(durationMs) / 1000.0
	tapRecordStartSec = clampf(fromTimeSec if fromTimeSec >= 0.0 else cursorSec, 0.0, durSec)
	tapPreRollOriginSec = tapRecordStartSec - 4.0 * BEAT_SEC
	tapRecordedBufferMs.clear()
	tapSpanMaxMs = int(round(tapRecordStartSec * 1000.0))
	lastMetronomeBeatIdx = -999
	tapRecording = true
	startStudioAudioAt(maxf(0.0, tapPreRollOriginSec))
	showToast("● 4拍预备倒数后按 [空格] 敲击重录 (再次按 R 结束)")
	updateControlStates()
	timelineCanvas.queue_redraw()

func recordTapNow(rawSongMs: int = -1) -> int:
	ensureAssetsLoaded()
	refreshLevelMetadata()
	var uncompensatedMs: float = float(rawSongMs) if rawSongMs >= 0 else (cursorSec * 1000.0)
	var latencyMs: float = 0.0
	if is_instance_valid(level) and level.has_method("getEffectiveLatencyMs"):
		latencyMs = float(level.call("getEffectiveLatencyMs"))
	var compensatedMs: int = int(round(uncompensatedMs - latencyMs))
	compensatedMs = clampi(compensatedMs, 80, maxi(200, durationMs - 150))
	if isInJumpProtectionZone(compensatedMs):
		return -1
	var finalMs: int = snapTapToVocalOnsetMs(compensatedMs) if smartSnap else compensatedMs
	if isInJumpProtectionZone(finalMs):
		finalMs = compensatedMs
	if not tapRecordedBufferMs.is_empty() and abs(finalMs - tapRecordedBufferMs[tapRecordedBufferMs.size() - 1]) < MIN_DUPLICATE_GAP_MS:
		return -1
	tapRecordedBufferMs.append(finalMs)
	tapSpanMaxMs = maxi(tapSpanMaxMs, finalMs)
	if hitClap and clapPlayer != null and not isHeadlessAudio():
		if clapPlayer.stream == null:
			clapPlayer.stream = woodblockWav
		clapPlayer.play()
	timelineCanvas.queue_redraw()
	return finalMs

func finishTapRecord(commitToTurns: bool = true) -> int:
	var wasRecording: bool = tapRecording
	tapRecording = false
	stopStudioAudio()
	var recordedCount: int = tapRecordedBufferMs.size()
	if wasRecording and commitToTurns and recordedCount > 0:
		pushUndoSnapshot(turnsMs)
		var spanStartMs: int = mini(int(round(tapRecordStartSec * 1000.0)), tapRecordedBufferMs[0]) - 50
		var spanEndMs: int = tapSpanMaxMs + 90
		var merged: PackedInt32Array = PackedInt32Array()
		for existingMs: int in turnsMs:
			if existingMs < spanStartMs or existingMs > spanEndMs:
				merged.append(existingMs)
		for recMs: int in tapRecordedBufferMs:
			merged.append(recMs)
		turnsMs = merged
		sortTurnsInPlace()
		hasSessionEdits = true
		showToast("● 已写入 %d 个采音折点 (可 Ctrl+Z 撤销)" % recordedCount)
		syncPreview(true)
	tapRecordedBufferMs.clear()
	updateControlStates()
	timelineCanvas.queue_redraw()
	return recordedCount

func saveAndRebuild3D(saveToDisk: bool = true) -> bool:
	stopStudioAudio()
	if not is_instance_valid(level) or not level.has_method("applyStudioTurnsAndRebuild"):
		return false
	var ok: bool = bool(level.call("applyStudioTurnsAndRebuild", turnsMs, saveToDisk))
	if ok:
		committedTurnsMs = turnsMs.duplicate()
		refreshLevelMetadata()
		showToast("◆ 已保存 chart.json 并完成 3D 舞台原地重建 (%d 折点)" % turnsMs.size())
		syncPreview(false)
	else:
		showToast("[!] 重建失败，请检查折点数据")
	updateControlStates()
	timelineCanvas.queue_redraw()
	return ok

func triggerSegmentPlaytest(leadInSec: float = 2.5) -> void:
	if tapRecording:
		finishTapRecord(true)
	stopStudioAudio()
	if not is_instance_valid(level) or not level.has_method("beginStudioSegmentPlaytest"):
		return
	var fromSec: float = maxf(0.0, cursorSec - maxf(0.0, leadInSec))
	segmentPlaytestActive = true
	studioOpen = false
	visible = false
	dockPanel.visible = false
	level.call("beginStudioSegmentPlaytest", fromSec, turnsMs)

func showToast(msg: String) -> void:
	if is_instance_valid(statusToastLabel):
		statusToastLabel.text = msg
		statusToastLabel.add_theme_color_override("font_color", COL_GOLD)
		statusToastTimer = 3.2

func updateControlStates() -> void:
	if not is_instance_valid(dockPanel):
		return
	var curMs: int = int(round(cursorSec * 1000.0))
	var dirtyStar: String = " *" if hasPendingGhost() else ""
	readoutLabel.text = "%s | %d 折点%s" % [formatTimeMs(curMs), turnsMs.size(), dirtyStar]
	playPauseBtn.text = "■ 暂停" if isPlayingAudio else "» 播放"
	if absf(playbackSpeed - 1.0) < 0.02:
		speedBtn.text = "1.0x 原速"
	elif absf(playbackSpeed - 0.75) < 0.02:
		speedBtn.text = "0.75x 慢放"
	else:
		speedBtn.text = "0.50x 精听"
	loopBtn.text = "[A-B 开]" if loopEnabled else "[A-B 关]"
	tapRecordBtn.text = "■ 结束重录" if tapRecording else "● 重录(R)"
	undoBtn.disabled = undoStack.is_empty()
	redoBtn.disabled = redoStack.is_empty()
	snapGridBtn.text = "吸附: 自由" if gridDivision == 0 else ("吸附: 1/%d" % gridDivision)
	if smartSnapCheck.button_pressed != smartSnap:
		smartSnapCheck.set_pressed_no_signal(smartSnap)
	if showLyricsCheck.button_pressed != showLyrics:
		showLyricsCheck.set_pressed_no_signal(showLyrics)
	if showBeatGridCheck.button_pressed != showBeatGrid:
		showBeatGridCheck.set_pressed_no_signal(showBeatGrid)
	if hitClapCheck.button_pressed != hitClap:
		hitClapCheck.set_pressed_no_signal(hitClap)
	if showCandidatesCheck.button_pressed != showCandidates:
		showCandidatesCheck.set_pressed_no_signal(showCandidates)
	if vocalSoloCheck.button_pressed != vocalStemOnly:
		vocalSoloCheck.set_pressed_no_signal(vocalStemOnly)

func _process(delta: float) -> void:
	if not studioOpen or segmentPlaytestActive:
		return
	if statusToastTimer > 0.0:
		statusToastTimer -= delta
		if statusToastTimer <= 0.0 and is_instance_valid(statusToastLabel):
			statusToastLabel.text = "左键加折点 ◆ · 右键删 · 拖拽/←→微调5ms · 滚轮缩放"
			statusToastLabel.add_theme_color_override("font_color", COL_MUTED)
	if not isPlayingAudio:
		return
	var activePlayer: AudioStreamPlayer = vocalPlayer if (vocalStemOnly and vocalPlayer.playing) else studioPlayer
	var durSec: float = float(durationMs) / 1000.0
	if activePlayer != null and activePlayer.playing:
		var playbackPos: float = activePlayer.get_playback_position() + AudioServer.get_time_since_last_mix() * playbackSpeed
		cursorSec = clampf(playbackPos, 0.0, durSec)
	else:
		cursorSec = minf(durSec, cursorSec + delta * playbackSpeed)
		if cursorSec >= durSec - 0.02:
			if tapRecording:
				finishTapRecord(true)
			else:
				stopStudioAudio()
			return
	if loopEnabled and not tapRecording and cursorSec >= loopEndSec:
		startStudioAudioAt(loopStartSec)
		return
	var curMs: int = int(round(cursorSec * 1000.0))
	if tapRecording:
		var relBeat: int = int(floor((cursorSec - tapPreRollOriginSec) / BEAT_SEC))
		if relBeat >= 0 and relBeat < 4 and relBeat != lastMetronomeBeatIdx:
			lastMetronomeBeatIdx = relBeat
			metronomePlayer.stream = metronomeAccentWav if relBeat == 0 else metronomeBeatWav
			if not isHeadlessAudio():
				metronomePlayer.play()
	if hitClap and curMs > prevAudioCursorMs and curMs - prevAudioCursorMs < 250:
		var muteStartMs: int = int(round(tapRecordStartSec * 1000.0)) - 30
		for tMs: int in turnsMs:
			if tMs > prevAudioCursorMs and tMs <= curMs:
				if not (tapRecording and tMs >= muteStartMs) and not isHeadlessAudio():
					if clapPlayer.stream == null:
						clapPlayer.stream = woodblockWav
					clapPlayer.play()
				break
	prevAudioCursorMs = curMs
	updateControlStates()
	syncPreview(false)
	timelineCanvas.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not studioOpen or segmentPlaytestActive:
		return
	if event is InputEventKey:
		var keyEv: InputEventKey = event as InputEventKey
		if not keyEv.pressed or keyEv.echo:
			return
		if keyEv.keycode == KEY_TAB:
			return
		if keyEv.ctrl_pressed:
			if keyEv.keycode == KEY_Z and not keyEv.shift_pressed:
				undoEdit()
				get_viewport().set_input_as_handled()
				return
			if keyEv.keycode == KEY_Y or (keyEv.keycode == KEY_Z and keyEv.shift_pressed):
				redoEdit()
				get_viewport().set_input_as_handled()
				return
			if keyEv.keycode == KEY_S:
				saveAndRebuild3D(true)
				get_viewport().set_input_as_handled()
				return
		match keyEv.keycode:
			KEY_SPACE:
				if tapRecording and cursorSec >= tapRecordStartSec - 0.12:
					recordTapNow()
				else:
					togglePlayback()
				get_viewport().set_input_as_handled()
			KEY_R:
				onTapRecordButtonPressed()
				get_viewport().set_input_as_handled()
			KEY_T:
				triggerSegmentPlaytest(2.5)
				get_viewport().set_input_as_handled()
			KEY_DELETE, KEY_BACKSPACE, KEY_X:
				if selectedTurnIdx >= 0 and selectedTurnIdx < turnsMs.size():
					removeTurnAtIndex(selectedTurnIdx)
				else:
					removeTurnNearMs(int(round(cursorSec * 1000.0)), 180)
				get_viewport().set_input_as_handled()
			KEY_LEFT:
				if selectedTurnIdx >= 0 or keyEv.shift_pressed:
					nudgeSelectedTurnMs(-5)
				else:
					setCursorTimeSec(cursorSec - 0.10, false)
				get_viewport().set_input_as_handled()
			KEY_RIGHT:
				if selectedTurnIdx >= 0 or keyEv.shift_pressed:
					nudgeSelectedTurnMs(5)
				else:
					setCursorTimeSec(cursorSec + 0.10, false)
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				if tapRecording:
					finishTapRecord(false)
				else:
					closeStudio()
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and tapRecording:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.position.y < dockPanel.global_position.y and cursorSec >= tapRecordStartSec - 0.12:
				recordTapNow()
				get_viewport().set_input_as_handled()

func playheadRatio() -> float:
	return 0.36

func timeToX(timeSec: float, width: float) -> float:
	var anchorX: float = width * playheadRatio()
	return anchorX + ((timeSec - cursorSec) / maxf(0.5, zoomSpanSec)) * width

func xToTimeSec(xPos: float, width: float) -> float:
	var anchorX: float = width * playheadRatio()
	return cursorSec + ((xPos - anchorX) / maxf(1.0, width)) * zoomSpanSec

func handleTimelineGuiInput(event: InputEvent, canvasSize: Vector2) -> void:
	if canvasSize.x < 10.0 or canvasSize.y < 10.0:
		return
	var rulerBottom: float = 22.0
	var overviewTop: float = canvasSize.y - 22.0
	var durSec: float = float(durationMs) / 1000.0
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				setZoomSpanSec(zoomSpanSec * 0.84)
				timelineCanvas.accept_event()
				return
			if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				setZoomSpanSec(zoomSpanSec * 1.19)
				timelineCanvas.accept_event()
				return
			var clickSec: float = clampf(xToTimeSec(mb.position.x, canvasSize.x), 0.0, durSec)
			var clickMs: int = int(round(clickSec * 1000.0))
			if mb.position.y >= overviewTop:
				scrubbingOverview = true
				setCursorTimeSec(clampf(mb.position.x / maxf(1.0, canvasSize.x), 0.0, 1.0) * durSec, false)
				timelineCanvas.accept_event()
				return
			if mb.position.y <= rulerBottom:
				if mb.shift_pressed:
					loopEnabled = true
					loopStartSec = clickSec
					loopEndSec = minf(durSec, clickSec + 1.0)
					draggingLoopRange = true
				else:
					scrubbingRuler = true
					setCursorTimeSec(clickSec, false)
				timelineCanvas.accept_event()
				return
			var pxTolMs: int = maxi(28, int(round((14.0 / maxf(1.0, canvasSize.x)) * zoomSpanSec * 1000.0)))
			if mb.button_index == MOUSE_BUTTON_RIGHT:
				removeTurnNearMs(clickMs, pxTolMs)
				timelineCanvas.accept_event()
				return
			if mb.button_index == MOUSE_BUTTON_LEFT:
				var hitIdx: int = findTurnIndexNearMs(clickMs, pxTolMs)
				if hitIdx != -1:
					selectedTurnIdx = hitIdx
					draggingTurn = true
					dragTurnIdx = hitIdx
					dragStartSnapshot = turnsMs.duplicate()
					timelineCanvas.queue_redraw()
					timelineCanvas.accept_event()
					return
				if showCandidates:
					var candMs: int = snapTapToVocalOnsetMs(clickMs)
					if abs(candMs - clickMs) <= pxTolMs:
						addTurnAtMs(candMs, false)
						timelineCanvas.accept_event()
						return
				addTurnAtMs(clickMs, gridDivision > 0)
				timelineCanvas.accept_event()
				return
		else:
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if draggingTurn:
					draggingTurn = false
					if dragStartSnapshot.size() == turnsMs.size():
						var changed: bool = false
						for i: int in range(turnsMs.size()):
							if dragStartSnapshot[i] != turnsMs[i]:
								changed = true
								break
						if changed:
							pushUndoSnapshot(dragStartSnapshot)
							syncPreview(true)
					dragTurnIdx = -1
				scrubbingRuler = false
				scrubbingOverview = false
				draggingLoopRange = false
				timelineCanvas.accept_event()
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if scrubbingOverview:
			setCursorTimeSec(clampf(mm.position.x / maxf(1.0, canvasSize.x), 0.0, 1.0) * durSec, false)
			timelineCanvas.accept_event()
		elif scrubbingRuler:
			setCursorTimeSec(clampf(xToTimeSec(mm.position.x, canvasSize.x), 0.0, durSec), false)
			timelineCanvas.accept_event()
		elif draggingLoopRange:
			var dragSec: float = clampf(xToTimeSec(mm.position.x, canvasSize.x), 0.0, durSec)
			loopEndSec = maxf(loopStartSec + 0.5, dragSec)
			updateControlStates()
			timelineCanvas.queue_redraw()
			timelineCanvas.accept_event()
		elif draggingTurn and dragTurnIdx >= 0 and dragTurnIdx < turnsMs.size():
			var rawTargetMs: int = int(round(clampf(xToTimeSec(mm.position.x, canvasSize.x), 0.08, durSec - 0.15) * 1000.0))
			var snappedMs: int = snapTimeToGridMs(rawTargetMs) if gridDivision > 0 else rawTargetMs
			var updatedMs: int = moveTurnAtIndex(dragTurnIdx, snappedMs, false)
			if updatedMs >= 0:
				dragTurnIdx = selectedTurnIdx
			timelineCanvas.accept_event()

func drawTimeline(canvas: Control) -> void:
	var w: float = canvas.size.x
	var h: float = canvas.size.y
	if w < 20.0 or h < 40.0 or uiFont == null:
		return
	var durSec: float = maxf(1.0, float(durationMs) / 1000.0)
	var rulerH: float = 21.0
	var lyricH: float = 34.0 if showLyrics else 0.0
	var overviewH: float = 21.0
	var waveTop: float = rulerH + lyricH
	var waveBottom: float = maxf(waveTop + 36.0, h - overviewH)
	var waveH: float = waveBottom - waveTop
	var waveMidY: float = waveTop + waveH * 0.52

	canvas.draw_rect(Rect2(0.0, 0.0, w, h), BG_CANVAS)
	canvas.draw_rect(Rect2(0.0, 0.0, w, rulerH), BG_RULER)
	if showLyrics:
		canvas.draw_rect(Rect2(0.0, rulerH, w, lyricH), BG_LYRIC)
	canvas.draw_rect(Rect2(0.0, waveBottom, w, overviewH), BG_OVERVIEW)

	var winStartSec: float = xToTimeSec(0.0, w)
	var winEndSec: float = xToTimeSec(w, w)
	var winStartMs: int = int(floor(winStartSec * 1000.0))
	var winEndMs: int = int(ceil(winEndSec * 1000.0))

	# 1. A-B Loop Highlight
	if loopEnabled:
		var lx0: float = clampf(timeToX(loopStartSec, w), 0.0, w)
		var lx1: float = clampf(timeToX(loopEndSec, w), 0.0, w)
		if lx1 > lx0:
			canvas.draw_rect(Rect2(lx0, 0.0, lx1 - lx0, waveBottom), Color(0.28, 0.85, 0.65, 0.10))
			canvas.draw_line(Vector2(lx0, 0.0), Vector2(lx0, waveBottom), Color(0.28, 0.90, 0.68, 0.75), 1.5)
			canvas.draw_line(Vector2(lx1, 0.0), Vector2(lx1, waveBottom), Color(0.28, 0.90, 0.68, 0.75), 1.5)

	# 2. 130 BPM Beat Grid (offset = 213ms)
	var barLabelXs: PackedFloat32Array = PackedFloat32Array()
	if showBeatGrid:
		var subDiv: int = 4 if zoomSpanSec <= 4.5 else (2 if zoomSpanSec <= 8.5 else 1)
		var stepSec: float = BEAT_SEC / float(subDiv)
		var firstStep: int = maxi(0, int(floor((winStartSec - BEAT_OFFSET_MS / 1000.0) / stepSec)))
		var lastStep: int = int(ceil((winEndSec - BEAT_OFFSET_MS / 1000.0) / stepSec))
		for stepIdx: int in range(firstStep, lastStep + 1):
			var beatSecPos: float = BEAT_OFFSET_MS / 1000.0 + float(stepIdx) * stepSec
			if beatSecPos < 0.0 or beatSecPos > durSec:
				continue
			var gx: float = timeToX(beatSecPos, w)
			var isBar: bool = (stepIdx % (4 * subDiv)) == 0
			var isQuarter: bool = (stepIdx % subDiv) == 0
			if isBar:
				canvas.draw_line(Vector2(gx, rulerH), Vector2(gx, waveBottom), Color(0.95, 0.82, 0.48, 0.34), 1.4)
				var barNum: int = int(stepIdx / (4 * subDiv)) + 1
				canvas.draw_string(uiFont, Vector2(gx + 3.0, 14.0), "B%d" % barNum, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, Color(0.95, 0.82, 0.48, 0.85))
				barLabelXs.append(gx)
			elif isQuarter:
				canvas.draw_line(Vector2(gx, waveTop), Vector2(gx, waveBottom), Color(0.45, 0.62, 0.78, 0.19), 1.0)
			else:
				canvas.draw_line(Vector2(gx, waveMidY - waveH * 0.25), Vector2(gx, waveMidY + waveH * 0.25), Color(0.45, 0.62, 0.78, 0.10), 1.0)

	# 3. Time Ruler Second Ticks
	var secStep: float = 0.5 if zoomSpanSec <= 4.2 else (1.0 if zoomSpanSec <= 9.5 else 2.0)
	var firstTick: int = maxi(0, int(floor(winStartSec / secStep)))
	var lastTick: int = int(ceil(winEndSec / secStep))
	for tIdx: int in range(firstTick, lastTick + 1):
		var tVal: float = float(tIdx) * secStep
		if tVal > durSec:
			break
		var tx: float = timeToX(tVal, w)
		canvas.draw_line(Vector2(tx, rulerH - 5.0), Vector2(tx, rulerH), COL_MUTED, 1.0)
		var nearBar: bool = false
		for bx: float in barLabelXs:
			if absf(tx - bx) < 48.0:
				nearBar = true
				break
		if not nearBar:
			canvas.draw_string(uiFont, Vector2(tx + 3.0, 14.0), "%02d:%04.1f" % [int(tVal / 60.0), fmod(tVal, 60.0)], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, COL_MUTED)

	# 4. Shaded Blue Jump Protection Zones (Jump 0..4 ± 180ms)
	for jIdx: int in range(jumpWindowsMs.size()):
		var jWin: Vector2i = jumpWindowsMs[jIdx]
		var jStartSec: float = float(jWin.x - JUMP_GUARD_MS) / 1000.0
		var jEndSec: float = float(jWin.y + JUMP_GUARD_MS) / 1000.0
		if jEndSec < winStartSec or jStartSec > winEndSec:
			continue
		var jx0: float = clampf(timeToX(jStartSec, w), 0.0, w)
		var jx1: float = clampf(timeToX(jEndSec, w), 0.0, w)
		canvas.draw_rect(Rect2(jx0, waveTop, maxf(2.0, jx1 - jx0), waveH), COL_BLUE_ZONE)
		canvas.draw_line(Vector2(jx0, waveTop), Vector2(jx0, waveBottom), COL_BLUE_BORDER, 1.4)
		canvas.draw_line(Vector2(jx1, waveTop), Vector2(jx1, waveBottom), COL_BLUE_BORDER, 1.4)
		if jx1 - jx0 >= 42.0:
			canvas.draw_string(uiFont, Vector2(jx0 + 4.0, waveTop + 13.0), "JUMP #%d 保护区" % (jIdx + 1), HORIZONTAL_ALIGNMENT_LEFT, jx1 - jx0 - 4.0, 10, COL_BLUE_BORDER)

	# 5. Dual Envelope Waveform (Mix Outer + Isolated Vocal Inner)
	canvas.draw_line(Vector2(0.0, waveMidY), Vector2(w, waveMidY), Color(0.30, 0.42, 0.56, 0.35), 1.0)
	if not vocalEnv.is_empty():
		var colStepPx: float = 3.0
		var maxHalfAmp: float = waveH * 0.43
		var px: float = 0.0
		while px < w:
			var sampleSec: float = xToTimeSec(px, w)
			if sampleSec >= 0.0 and sampleSec <= durSec:
				var binIdx: int = clampi(int(sampleSec * 1000.0 / float(envStepMs)), 0, vocalEnv.size() - 1)
				var mAmp: float = mixEnv[binIdx] * maxHalfAmp
				var vAmp: float = vocalEnv[binIdx] * maxHalfAmp * 0.92
				canvas.draw_line(Vector2(px, waveMidY - mAmp), Vector2(px, waveMidY + mAmp), COL_MIX_WAVE, 2.2)
				if vAmp > 1.0:
					canvas.draw_line(Vector2(px, waveMidY - vAmp), Vector2(px, waveMidY + vAmp), COL_VOCAL_WAVE, 2.0)
			px += colStepPx

	# 6. Synchronized Bilingual Lyric Strip (Chinese Phrase + Exact Word Blocks)
	if showLyrics:
		for phrase: Dictionary in BILINGUAL_PHRASES:
			var ps: float = float(phrase["start"])
			var pe: float = float(phrase["end"])
			if pe < winStartSec or ps > winEndSec:
				continue
			var px0: float = clampf(timeToX(ps, w), 4.0, w - 4.0)
			var activePhrase: bool = cursorSec >= ps and cursorSec <= pe
			var zhColor: Color = COL_GOLD if activePhrase else Color(0.84, 0.82, 0.76, 0.72)
			canvas.draw_string(uiFont, Vector2(px0 + 2.0, rulerH + 13.0), str(phrase["zh"]), HORIZONTAL_ALIGNMENT_LEFT, maxf(40.0, timeToX(pe, w) - px0), 11, zhColor)
		for wIdx: int in range(lyricWords.size()):
			var wEntry: Dictionary = lyricWords[wIdx]
			var wsMs: int = int(wEntry["startMs"])
			var weMs: int = int(wEntry["endMs"])
			if weMs < winStartMs or wsMs > winEndMs:
				continue
			var wx0: float = timeToX(float(wsMs) / 1000.0, w)
			var wx1: float = maxf(wx0 + 20.0, timeToX(float(weMs) / 1000.0, w))
			if wIdx + 1 < lyricWords.size():
				var nextWsMs: int = int(lyricWords[wIdx + 1]["startMs"])
				if nextWsMs > wsMs:
					var nextWx0: float = timeToX(float(nextWsMs) / 1000.0, w)
					wx1 = minf(wx1, maxf(wx0 + 7.5, nextWx0 - 1.5))
			var curMsNow: int = int(round(cursorSec * 1000.0))
			var wordActive: bool = curMsNow >= wsMs - 30 and curMsNow <= weMs + 60
			var boxRect: Rect2 = Rect2(wx0, rulerH + 16.0, maxf(6.0, wx1 - wx0 - 1.5), 16.0)
			canvas.draw_rect(boxRect, Color(0.18, 0.56, 0.66, 0.48) if wordActive else Color(0.14, 0.20, 0.29, 0.72))
			canvas.draw_rect(boxRect, COL_CYAN if wordActive else Color(0.32, 0.44, 0.58, 0.55), false, 1.0)
			canvas.draw_string(uiFont, Vector2(wx0 + 3.0, rulerH + 28.0), str(wEntry["text"]), HORIZONTAL_ALIGNMENT_LEFT, maxf(10.0, boxRect.size.x - 4.0), 11, COL_IVORY if wordActive else Color(0.86, 0.90, 0.94, 0.88))

	# 7. Optional Ghost Vocal Candidates ◇
	if showCandidates:
		var candY: float = waveBottom - 11.0
		for onsMs: int in vocalOnsetsMs:
			if onsMs < winStartMs or onsMs > winEndMs:
				continue
			var cx: float = timeToX(float(onsMs) / 1000.0, w)
			drawDiamond(canvas, Vector2(cx, candY), 4.5, Color(0.30, 0.88, 0.95, 0.72), true)

	# 8. Active Golden Turn Diamonds ◆ & <110ms Amber Gap Warning Links
	for tIdx: int in range(turnsMs.size()):
		var tMs: int = turnsMs[tIdx]
		if tMs < winStartMs - 150 or tMs > winEndMs + 150:
			continue
		var tx: float = timeToX(float(tMs) / 1000.0, w)
		if tIdx + 1 < turnsMs.size() and turnsMs[tIdx + 1] - tMs < MIN_TURN_GAP_WARN_MS:
			var nx: float = timeToX(float(turnsMs[tIdx + 1]) / 1000.0, w)
			canvas.draw_line(Vector2(tx, waveMidY), Vector2(nx, waveMidY), COL_AMBER, 2.6)
		var isSel: bool = (tIdx == selectedTurnIdx)
		var dCol: Color = COL_CYAN if isSel else COL_GOLD
		canvas.draw_line(Vector2(tx, waveTop + 4.0), Vector2(tx, waveBottom - 4.0), Color(dCol.r, dCol.g, dCol.b, 0.45), 1.2)
		drawDiamond(canvas, Vector2(tx, waveMidY), 7.4 if isSel else 6.0, dCol, false)
		if isSel:
			drawDiamond(canvas, Vector2(tx, waveMidY), 9.6, COL_IVORY, true)
			canvas.draw_string(uiFont, Vector2(tx - 24.0, waveMidY - 11.0), "%dms" % tMs, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, COL_CYAN)

	# 9. Live Uncommitted Tap-Record Buffer Preview
	if tapRecording:
		var recStartPx: float = clampf(timeToX(tapRecordStartSec, w), 0.0, w)
		var playPxNow: float = timeToX(cursorSec, w)
		if playPxNow > recStartPx:
			canvas.draw_rect(Rect2(recStartPx, waveTop, playPxNow - recStartPx, waveH), Color(0.92, 0.22, 0.32, 0.16))
		for rMs: int in tapRecordedBufferMs:
			if rMs >= winStartMs and rMs <= winEndMs:
				var rx: float = timeToX(float(rMs) / 1000.0, w)
				drawDiamond(canvas, Vector2(rx, waveMidY), 6.5, COL_CRIMSON, false)

	# 10. Playhead Line & Crown Marker
	var headX: float = timeToX(cursorSec, w)
	canvas.draw_line(Vector2(headX, 0.0), Vector2(headX, waveBottom), COL_CRIMSON, 2.2)
	var headTri: PackedVector2Array = PackedVector2Array([
		Vector2(headX - 6.0, 0.0),
		Vector2(headX + 6.0, 0.0),
		Vector2(headX, 9.0)
	])
	canvas.draw_colored_polygon(headTri, COL_CRIMSON)

	# 11. Bottom Full-Song Overview Bar (0..durationMs)
	canvas.draw_line(Vector2(0.0, waveBottom), Vector2(w, waveBottom), BORDER_SLATE, 1.0)
	var totalMsF: float = maxf(1000.0, float(durationMs))
	for jWin: Vector2i in jumpWindowsMs:
		var jx: float = (float(jWin.x) / totalMsF) * w
		var jw: float = maxf(2.0, (float(jWin.y - jWin.x) / totalMsF) * w)
		canvas.draw_rect(Rect2(jx, waveBottom + 2.0, jw, overviewH - 4.0), COL_BLUE_ZONE)
	var strideTurns: int = maxi(1, int(turnsMs.size() / 220))
	var ti: int = 0
	while ti < turnsMs.size():
		var ox: float = (float(turnsMs[ti]) / totalMsF) * w
		canvas.draw_line(Vector2(ox, waveBottom + 5.0), Vector2(ox, h - 4.0), Color(0.95, 0.81, 0.49, 0.45), 1.0)
		ti += strideTurns
	var viewX0: float = clampf((winStartSec / durSec) * w, 0.0, w)
	var viewX1: float = clampf((winEndSec / durSec) * w, 0.0, w)
	canvas.draw_rect(Rect2(viewX0, waveBottom + 2.0, maxf(6.0, viewX1 - viewX0), overviewH - 4.0), Color(0.30, 0.88, 0.92, 0.22))
	canvas.draw_rect(Rect2(viewX0, waveBottom + 2.0, maxf(6.0, viewX1 - viewX0), overviewH - 4.0), COL_CYAN, false, 1.2)
	var curOvX: float = clampf((cursorSec / durSec) * w, 0.0, w)
	canvas.draw_line(Vector2(curOvX, waveBottom + 1.0), Vector2(curOvX, h - 1.0), COL_CRIMSON, 2.0)

func drawDiamond(canvas: Control, center: Vector2, radius: float, color: Color, hollow: bool) -> void:
	var pts: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(radius * 0.78, 0.0),
		center + Vector2(0.0, radius),
		center + Vector2(-radius * 0.78, 0.0)
	])
	if hollow:
		pts.append(pts[0])
		canvas.draw_polyline(pts, color, 1.4)
	else:
		canvas.draw_colored_polygon(pts, color)

func formatTimeMs(msVal: int) -> String:
	var clamped: int = maxi(0, msVal)
	var minutes: int = int(clamped / 60000)
	var remMs: int = clamped % 60000
	var secs: int = int(remMs / 1000)
	var millis: int = remMs % 1000
	return "%02d:%02d.%03d" % [minutes, secs, millis]
