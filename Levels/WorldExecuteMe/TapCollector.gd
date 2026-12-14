class_name TapCollector
extends Control

const MIX_AUDIO_PATH: String = "res://Levels/WorldExecuteMe/audio.mp3"
const VOCALS_WAV_REL_PATH: String = "res://.tools/vocals/vocals.wav"
const CHART_PATH: String = "res://Levels/WorldExecuteMe/chart.json"
const VOCAL_EVENTS_PATH: String = "res://Levels/WorldExecuteMe/vocal_events.json"
const LYRIC_CUES_PATH: String = "res://Levels/WorldExecuteMe/lyric_cues.json"
const STORY_PATH: String = "res://Levels/WorldExecuteMe/song_story.json"
const DEFAULT_DATASET_DIR: String = "res://Levels/WorldExecuteMe/tap_dataset"
const COLLECTOR_BUS_NAME: String = "TapCollectorBus"

const BPM: float = 130.0
const BEAT_SEC: float = 60.0 / BPM
const BEAT_MS: float = 60000.0 / BPM
const SUB16_MS: float = BEAT_MS / 4.0
const BEAT_OFFSET_MS: float = 213.0
const JUMP_GUARD_MS: int = 220
const DEBOUNCE_TAP_MS: int = 25
const EARLY_PREROLL_GRACE_MS: int = 80
const CLUSTER_RADIUS_MS: float = 75.0

const STATE_IDLE: int = 0
const STATE_PREROLL: int = 1
const STATE_RECORDING: int = 2

const JUMP_WINDOWS_MS: Array[Vector2i] = [
	Vector2i(125860, 126570),
	Vector2i(134700, 136250),
	Vector2i(137900, 139450),
	Vector2i(176100, 176940),
	Vector2i(207600, 209150)
]

const RANGE_PRESETS: Array[Dictionary] = [
	{"label": "全曲 (00:00 – 03:32)", "startMs": 0, "endMs": 212362, "custom": false},
	{"label": "01 Boot & Init (00:00 – 00:29)", "startMs": 0, "endMs": 29500, "custom": false},
	{"label": "02 Geometry & Signals (00:29 – 00:52)", "startMs": 29200, "endMs": 52000, "custom": false},
	{"label": "03 AD/BC & Unite (00:51 – 01:14)", "startMs": 51000, "endMs": 74300, "custom": false},
	{"label": "04 Nutrients & Angel (01:14 – 01:29)", "startMs": 74100, "endMs": 89000, "custom": false},
	{"label": "05 Gender & AM/PM (01:28 – 01:44)", "startMs": 88600, "endMs": 103800, "custom": false},
	{"label": "06 Vibration & Isolation (01:43 – 02:05)", "startMs": 103400, "endMs": 124800, "custom": false},
	{"label": "07 Error & Execution (02:04 – 02:44)", "startMs": 124300, "endMs": 163500, "custom": false},
	{"label": "08 Void, Love & Shutdown (02:42 – 03:32)", "startMs": 162500, "endMs": 212362, "custom": false},
	{"label": "自定义起止区间", "startMs": 0, "endMs": 212362, "custom": true}
]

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

const COL_BG: Color = Color("0b1018")
const COL_PANEL: Color = Color("121a26")
const COL_PANEL_ALT: Color = Color("16202e")
const COL_BORDER: Color = Color(0.24, 0.33, 0.44, 0.85)
const COL_GOLD: Color = Color("f2cf7e")
const COL_CYAN: Color = Color("4ce0eb")
const COL_CRIMSON: Color = Color("eb3b52")
const COL_IVORY: Color = Color("f4f1ea")
const COL_MUTED: Color = Color("94a3b8")
const COL_BLUE_ZONE: Color = Color(0.18, 0.54, 0.95, 0.22)
const COL_BLUE_BORDER: Color = Color(0.36, 0.72, 1.0, 0.78)
const COL_MIX_WAVE: Color = Color(0.28, 0.43, 0.62, 0.52)
const COL_VOCAL_WAVE: Color = Color(0.26, 0.85, 0.92, 0.82)

class StageCanvas extends Control:
	var collector: TapCollector

	func _draw() -> void:
		if is_instance_valid(collector):
			collector.drawStage(self)

	func _gui_input(event: InputEvent) -> void:
		if is_instance_valid(collector):
			collector.handleStageGuiInput(event, size)

var uiFont: FontVariation
var datasetDirOverride: String = ""

var durationMs: int = 212362
var gameOffsetMs: int = 0
var gameVolume: float = 1.0
var cachedOutputLatencySec: float = 0.0

var runState: int = STATE_IDLE
var audioSource: String = "mix"
var playbackSpeed: float = 1.0
var preRollEnabled: bool = true
var clickSoundEnabled: bool = true
var metronomeEnabled: bool = false
var blindMode: bool = true

var selectedPresetIdx: int = 0
var rangeStartMs: int = 0
var rangeEndMs: int = 212362
var recordedStartMs: int = 0
var recordedEndMs: int = 0

var silentPreRollRemainingSec: float = 0.0
var silentPreRollBeatIdx: int = -1
var preRollTargetStartSec: float = 0.0
var lastMetronomeBeatIdx: int = -999

var hwClockAlive: bool = false
var lastHwPosSec: float = -1.0
var fallbackClockSec: float = 0.0
var currentSongPosSec: float = 0.0

var currentTaps: Array[Dictionary] = []
var activeTapIdx: int = -1
var spaceHeld: bool = false
var lastTapGapMs: int = -1
var lastTapGridErrMs: int = 0
var padPulseAmp: float = 0.0
var ripples: Array[Dictionary] = []

var toastText: String = "选择区间后按 Enter 或点击 [● 开始采集]，播放中按 [空格] 打点"
var toastColor: Color = COL_MUTED

var chartTurnsMs: PackedInt32Array = []
var vocalEnv: PackedFloat32Array = []
var mixEnv: PackedFloat32Array = []
var envStepMs: int = 50
var lyricWords: Array[Dictionary] = []

var datasetTakes: Array[Dictionary] = []
var ghostTakesPoints: Array[Dictionary] = []
var previewConsensusMs: PackedInt32Array = []
var pendingDeleteTakeId: String = ""

var collectorBusIdx: int = -1
var pitchShiftEffect: AudioEffectPitchShift
var mixStream: AudioStream
var vocalsStream: AudioStreamWAV
var vocalsLoadedFromWav: bool = false
var mixPlayer: AudioStreamPlayer
var vocalPlayer: AudioStreamPlayer
var clickPlayer: AudioStreamPlayer
var metronomePlayer: AudioStreamPlayer
var woodblockWav: AudioStreamWAV
var metronomeAccentWav: AudioStreamWAV
var metronomeBeatWav: AudioStreamWAV

var rootBgPanel: PanelContainer
var rangePresetOpt: OptionButton
var customStartSpin: SpinBox
var customEndSpin: SpinBox
var customRangeBox: HBoxContainer
var startStopBtn: Button
var discardBtn: Button
var openDirBtn: Button
var uiScaleBtn: Button
var uiScaleFactor: float = 1.0

var audioSourceBtn: Button
var speedBtn: Button
var preRollCheck: CheckBox
var clickSoundCheck: CheckBox
var metronomeCheck: CheckBox
var blindModeCheck: CheckBox
var takeNoteEdit: LineEdit

var stageCanvas: StageCanvas
var datasetSummaryLabel: Label
var datasetListVBox: VBoxContainer
var datasetFooterLabel: Label

func _ready() -> void:
	configureDesktopWindow()
	loadUserLatencyAndVolume()
	loadMetadataAssets()
	ensureUiBuilt()
	setupAudioSystem()
	reloadDataset()
	updateControlStates()
	stageCanvas.queue_redraw()

func _exit_tree() -> void:
	stopAllAudio()
	if is_instance_valid(mixPlayer):
		mixPlayer.stream = null
	if is_instance_valid(vocalPlayer):
		vocalPlayer.stream = null
	if is_instance_valid(clickPlayer):
		clickPlayer.stream = null
	if is_instance_valid(metronomePlayer):
		metronomePlayer.stream = null
	mixStream = null
	vocalsStream = null
	woodblockWav = null
	metronomeAccentWav = null
	metronomeBeatWav = null
	var busIdx: int = AudioServer.get_bus_index(COLLECTOR_BUS_NAME)
	if busIdx >= 1 and busIdx < AudioServer.bus_count:
		while AudioServer.get_bus_effect_count(busIdx) > 0:
			AudioServer.remove_bus_effect(busIdx, 0)
	pitchShiftEffect = null

func configureDesktopWindow() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var win: Window = get_window()
	if win == null:
		return
	win.title = "world.execute(me); — 空格采音数据集采集器"
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_size = Vector2i(1280, 720)
	win.content_scale_factor = uiScaleFactor
	var screenIdx: int = DisplayServer.window_get_current_screen()
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(screenIdx)
	var targetW: int = mini(1440, maxi(1024, int(float(usable.size.x) * 0.80)))
	var targetH: int = mini(860, maxi(680, int(float(usable.size.y) * 0.80)))
	win.size = Vector2i(targetW, targetH)
	win.position = usable.position + (usable.size - win.size) / 2

func loadUserLatencyAndVolume() -> void:
	var cfg: Dictionary = SetLatency.load_settings()
	gameOffsetMs = roundi(float(cfg.get("delay", 0.0)) * 1000.0)
	gameVolume = clampf(float(cfg.get("volume", 1.0)), 0.0, 1.5)
	cachedOutputLatencySec = maxf(0.0, AudioServer.get_output_latency())

func loadMetadataAssets() -> void:
	loadChartTurns()
	loadVocalEnvelope()
	loadLyricWords()

func loadChartTurns() -> void:
	chartTurnsMs.clear()
	if not FileAccess.file_exists(CHART_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHART_PATH))
	if not (parsed is Dictionary):
		return
	var cDict: Dictionary = parsed as Dictionary
	durationMs = maxi(1000, int(cDict.get("duration_ms", durationMs)))
	var rawTurns: Variant = cDict.get("turns_ms", [])
	if rawTurns is Array:
		for item: Variant in rawTurns:
			chartTurnsMs.append(int(item))
		chartTurnsMs.sort()

func loadVocalEnvelope() -> void:
	vocalEnv.clear()
	mixEnv.clear()
	if not FileAccess.file_exists(VOCAL_EVENTS_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(VOCAL_EVENTS_PATH))
	if not (parsed is Dictionary):
		return
	var vDict: Dictionary = parsed as Dictionary
	durationMs = maxi(durationMs, int(vDict.get("duration_ms", durationMs)))
	envStepMs = maxi(10, int(vDict.get("envelope_interval_ms", 50)))
	var envRaw: Variant = vDict.get("envelope", [])
	if envRaw is Array:
		var envArr: Array = envRaw as Array
		vocalEnv.resize(envArr.size())
		mixEnv.resize(envArr.size())
		for i: int in range(envArr.size()):
			var row: Dictionary = envArr[i] as Dictionary
			var val: float = clampf(float(row.get("strength", 0.0)), 0.0, 1.0)
			vocalEnv[i] = val
			mixEnv[i] = clampf(val * 0.72 + 0.14, 0.05, 1.0)

func loadLyricWords() -> void:
	lyricWords.clear()
	var skipLineIds: Array[int] = [185, 187, 189, 191, 193, 195]
	if FileAccess.file_exists(LYRIC_CUES_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LYRIC_CUES_PATH))
		if parsed is Dictionary:
			var cuesArr: Variant = (parsed as Dictionary).get("cues", [])
			if cuesArr is Array:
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
	if FileAccess.file_exists(STORY_PATH):
		var storyParsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORY_PATH))
		if storyParsed is Dictionary:
			var sDict: Dictionary = storyParsed as Dictionary
			var countCues: Variant = sDict.get("countCues", [])
			if countCues is Array:
				for cRaw: Variant in countCues:
					var cc: Dictionary = cRaw as Dictionary
					var csMs: int = int(round(float(cc.get("start", 0.0)) * 1000.0))
					var ceMs: int = int(round(float(cc.get("end", 0.0)) * 1000.0))
					lyricWords.append({"startMs": csMs, "endMs": ceMs, "text": str(cc.get("text", ""))})
				lyricWords.append({"startMs": 161750, "endMs": 162720, "text": "EXECUTION!"})
	lyricWords.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["startMs"]) < int(b["startMs"]))

func ensureUiBuilt() -> void:
	if is_instance_valid(rootBgPanel):
		return
	var fontVar: FontVariation = FontVariation.new()
	fontVar.base_font = preload("res://#Template/[Resources]/MiSans-Normal.ttf")
	fontVar.fallbacks = [preload("res://Levels/WorldExecuteMe/fonts/WorldExecuteHangul.otf")]
	uiFont = fontVar

	var uiTheme: Theme = Theme.new()
	uiTheme.default_font = uiFont
	uiTheme.default_font_size = 16

	rootBgPanel = PanelContainer.new()
	rootBgPanel.name = "CollectorRoot"
	rootBgPanel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rootBgPanel.theme = uiTheme
	var bgStyle: StyleBoxFlat = StyleBoxFlat.new()
	bgStyle.bg_color = COL_BG
	rootBgPanel.add_theme_stylebox_override("panel", bgStyle)
	add_child(rootBgPanel)

	var rootMargin: MarginContainer = MarginContainer.new()
	rootMargin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rootMargin.add_theme_constant_override("margin_left", 16)
	rootMargin.add_theme_constant_override("margin_right", 16)
	rootMargin.add_theme_constant_override("margin_top", 12)
	rootMargin.add_theme_constant_override("margin_bottom", 12)
	rootBgPanel.add_child(rootMargin)

	var mainVBox: VBoxContainer = VBoxContainer.new()
	mainVBox.add_theme_constant_override("separation", 10)
	rootMargin.add_child(mainVBox)

	# Header Row 1: Title, Range Selector, Primary Controls
	var row1: HFlowContainer = HFlowContainer.new()
	row1.name = "HeaderRow1"
	row1.add_theme_constant_override("h_separation", 8)
	row1.add_theme_constant_override("v_separation", 6)
	mainVBox.add_child(row1)

	var titleLbl: Label = Label.new()
	titleLbl.text = "◆ world.execute(me); 空格采音采集器"
	titleLbl.add_theme_font_size_override("font_size", 20)
	titleLbl.add_theme_color_override("font_color", COL_GOLD)
	titleLbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row1.add_child(titleLbl)

	rangePresetOpt = OptionButton.new()
	rangePresetOpt.name = "RangePresetOption"
	rangePresetOpt.focus_mode = Control.FOCUS_NONE
	rangePresetOpt.add_theme_font_size_override("font_size", 15)
	for preset: Dictionary in RANGE_PRESETS:
		rangePresetOpt.add_item(str(preset["label"]))
	rangePresetOpt.selected = 0
	rangePresetOpt.item_selected.connect(onRangePresetSelected)
	styleOptionButton(rangePresetOpt)
	row1.add_child(rangePresetOpt)

	customRangeBox = HBoxContainer.new()
	customRangeBox.add_theme_constant_override("separation", 4)
	customRangeBox.visible = false
	row1.add_child(customRangeBox)

	var startSpinLbl: Label = Label.new()
	startSpinLbl.text = "起(s):"
	startSpinLbl.add_theme_font_size_override("font_size", 15)
	startSpinLbl.add_theme_color_override("font_color", COL_MUTED)
	customRangeBox.add_child(startSpinLbl)

	customStartSpin = SpinBox.new()
	customStartSpin.min_value = 0.0
	customStartSpin.max_value = float(durationMs) / 1000.0 - 2.0
	customStartSpin.step = 0.5
	customStartSpin.value = 0.0
	customStartSpin.custom_minimum_size.x = 86.0
	customStartSpin.value_changed.connect(onCustomSpinChanged)
	customRangeBox.add_child(customStartSpin)

	var endSpinLbl: Label = Label.new()
	endSpinLbl.text = "止(s):"
	endSpinLbl.add_theme_font_size_override("font_size", 15)
	endSpinLbl.add_theme_color_override("font_color", COL_MUTED)
	customRangeBox.add_child(endSpinLbl)

	customEndSpin = SpinBox.new()
	customEndSpin.min_value = 2.0
	customEndSpin.max_value = float(durationMs) / 1000.0
	customEndSpin.step = 0.5
	customEndSpin.value = float(durationMs) / 1000.0
	customEndSpin.custom_minimum_size.x = 86.0
	customEndSpin.value_changed.connect(onCustomSpinChanged)
	customRangeBox.add_child(customEndSpin)

	startStopBtn = makeStyledButton("● 开始采集 (Enter)", Color("09131a"), COL_CYAN)
	startStopBtn.name = "StartStopBtn"
	startStopBtn.pressed.connect(onStartStopPressed)
	row1.add_child(startStopBtn)

	discardBtn = makeStyledButton("✕ 放弃本轮 (Backspace)", COL_IVORY, Color(0.28, 0.14, 0.18, 0.95))
	discardBtn.name = "DiscardBtn"
	discardBtn.pressed.connect(func() -> void: stopRecording(false))
	row1.add_child(discardBtn)

	openDirBtn = makeStyledButton("打开数据集目录", COL_IVORY, Color(0.14, 0.20, 0.28, 0.95))
	openDirBtn.name = "OpenDirBtn"
	openDirBtn.pressed.connect(onOpenDatasetDirPressed)
	row1.add_child(openDirBtn)

	uiScaleBtn = makeStyledButton("缩放: 100%", COL_IVORY, Color(0.14, 0.20, 0.28, 0.95))
	uiScaleBtn.name = "UiScaleBtn"
	uiScaleBtn.pressed.connect(cycleUiScaleFactor)
	row1.add_child(uiScaleBtn)

	# Header Row 2: Audio Source, Speed, Aids, Note
	var row2: HFlowContainer = HFlowContainer.new()
	row2.name = "HeaderRow2"
	row2.add_theme_constant_override("h_separation", 8)
	row2.add_theme_constant_override("v_separation", 6)
	mainVBox.add_child(row2)

	audioSourceBtn = makeStyledButton("音源: 原曲混音", COL_IVORY, Color(0.14, 0.20, 0.28, 0.95))
	audioSourceBtn.name = "AudioSourceBtn"
	audioSourceBtn.pressed.connect(toggleAudioSource)
	row2.add_child(audioSourceBtn)

	speedBtn = makeStyledButton("倍速: 1.0x", COL_IVORY, Color(0.14, 0.20, 0.28, 0.95))
	speedBtn.name = "SpeedBtn"
	speedBtn.pressed.connect(cyclePlaybackSpeed)
	row2.add_child(speedBtn)

	preRollCheck = makeStyledCheck("4拍预备倒数", preRollEnabled)
	preRollCheck.name = "PreRollCheck"
	preRollCheck.toggled.connect(func(on: bool) -> void: preRollEnabled = on)
	row2.add_child(preRollCheck)

	clickSoundCheck = makeStyledCheck("按键咔哒声", clickSoundEnabled)
	clickSoundCheck.name = "ClickSoundCheck"
	clickSoundCheck.toggled.connect(func(on: bool) -> void: clickSoundEnabled = on)
	row2.add_child(clickSoundCheck)

	metronomeCheck = makeStyledCheck("节拍器", metronomeEnabled)
	metronomeCheck.name = "MetronomeCheck"
	metronomeCheck.toggled.connect(func(on: bool) -> void: metronomeEnabled = on)
	row2.add_child(metronomeCheck)

	blindModeCheck = makeStyledCheck("盲测模式(隐藏历史)", blindMode)
	blindModeCheck.name = "BlindModeCheck"
	blindModeCheck.toggled.connect(func(on: bool) -> void:
		blindMode = on
		stageCanvas.queue_redraw()
	)
	row2.add_child(blindModeCheck)

	takeNoteEdit = LineEdit.new()
	takeNoteEdit.name = "TakeNoteEdit"
	takeNoteEdit.placeholder_text = "本轮备注(可选: 偏人声/偏鼓点/慢速精打)"
	takeNoteEdit.custom_minimum_size = Vector2(280.0, 34.0)
	takeNoteEdit.add_theme_font_size_override("font_size", 15)
	row2.add_child(takeNoteEdit)

	# Main Split: Left StageCanvas (68%) + Right Dataset Panel (32%)
	var mainSplit: HBoxContainer = HBoxContainer.new()
	mainSplit.name = "MainSplit"
	mainSplit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mainSplit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mainSplit.add_theme_constant_override("separation", 10)
	mainVBox.add_child(mainSplit)

	var stageFrame: PanelContainer = PanelContainer.new()
	stageFrame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stageFrame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stageFrame.size_flags_stretch_ratio = 2.05
	stageFrame.add_theme_stylebox_override("panel", makeCardStyle(COL_PANEL, COL_BORDER))
	mainSplit.add_child(stageFrame)

	stageCanvas = StageCanvas.new()
	stageCanvas.name = "StageCanvas"
	stageCanvas.collector = self
	stageCanvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stageCanvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stageCanvas.mouse_filter = Control.MOUSE_FILTER_STOP
	stageFrame.add_child(stageCanvas)

	var datasetPanel: PanelContainer = PanelContainer.new()
	datasetPanel.name = "DatasetPanel"
	datasetPanel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	datasetPanel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	datasetPanel.size_flags_stretch_ratio = 1.0
	datasetPanel.custom_minimum_size.x = 360.0
	datasetPanel.add_theme_stylebox_override("panel", makeCardStyle(COL_PANEL, COL_BORDER))
	mainSplit.add_child(datasetPanel)

	var dsMargin: MarginContainer = MarginContainer.new()
	dsMargin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dsMargin.add_theme_constant_override("margin_left", 12)
	dsMargin.add_theme_constant_override("margin_right", 12)
	dsMargin.add_theme_constant_override("margin_top", 12)
	dsMargin.add_theme_constant_override("margin_bottom", 12)
	datasetPanel.add_child(dsMargin)

	var dsVBox: VBoxContainer = VBoxContainer.new()
	dsVBox.add_theme_constant_override("separation", 8)
	dsMargin.add_child(dsVBox)

	var dsTitle: Label = Label.new()
	dsTitle.text = "◆ 多轮采音数据集"
	dsTitle.add_theme_font_size_override("font_size", 19)
	dsTitle.add_theme_color_override("font_color", COL_GOLD)
	dsVBox.add_child(dsTitle)

	var summaryCard: PanelContainer = PanelContainer.new()
	summaryCard.add_theme_stylebox_override("panel", makeCardStyle(COL_PANEL_ALT, Color(0.28, 0.38, 0.50, 0.75)))
	dsVBox.add_child(summaryCard)

	var sumMargin: MarginContainer = MarginContainer.new()
	sumMargin.add_theme_constant_override("margin_left", 10)
	sumMargin.add_theme_constant_override("margin_right", 10)
	sumMargin.add_theme_constant_override("margin_top", 8)
	sumMargin.add_theme_constant_override("margin_bottom", 8)
	summaryCard.add_child(sumMargin)

	datasetSummaryLabel = Label.new()
	datasetSummaryLabel.name = "DatasetSummaryLabel"
	datasetSummaryLabel.text = "暂无采集轮次"
	datasetSummaryLabel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	datasetSummaryLabel.add_theme_font_size_override("font_size", 15)
	datasetSummaryLabel.add_theme_color_override("font_color", COL_IVORY)
	sumMargin.add_child(datasetSummaryLabel)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dsVBox.add_child(scroll)

	datasetListVBox = VBoxContainer.new()
	datasetListVBox.name = "DatasetListVBox"
	datasetListVBox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	datasetListVBox.add_theme_constant_override("separation", 8)
	scroll.add_child(datasetListVBox)

	datasetFooterLabel = Label.new()
	datasetFooterLabel.text = "保存目录: Levels/WorldExecuteMe/tap_dataset/\n建议录制 2~5 轮（全曲或重点段落），完成后回到对话告诉我即可自动综合分析并更新采音。"
	datasetFooterLabel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	datasetFooterLabel.add_theme_font_size_override("font_size", 13)
	datasetFooterLabel.add_theme_color_override("font_color", COL_MUTED)
	dsVBox.add_child(datasetFooterLabel)

func makeCardStyle(bgColor: Color, borderColor: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = bgColor
	box.set_corner_radius_all(6)
	box.border_width_left = 1
	box.border_width_right = 1
	box.border_width_top = 1
	box.border_width_bottom = 1
	box.border_color = borderColor
	return box

func makeStyledButton(labelText: String, fgColor: Color, bgColor: Color) -> Button:
	var btn: Button = Button.new()
	btn.text = labelText
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 15)
	applyButtonColors(btn, fgColor, bgColor)
	return btn

func applyButtonColors(btn: Button, fgColor: Color, bgColor: Color) -> void:
	btn.add_theme_color_override("font_color", fgColor)
	btn.add_theme_color_override("font_hover_color", fgColor.lightened(0.10))
	btn.add_theme_color_override("font_pressed_color", fgColor)
	btn.add_theme_color_override("font_disabled_color", Color(fgColor.r, fgColor.g, fgColor.b, 0.38))
	var normalBox: StyleBoxFlat = StyleBoxFlat.new()
	normalBox.bg_color = bgColor
	normalBox.set_corner_radius_all(5)
	normalBox.border_width_left = 1
	normalBox.border_width_right = 1
	normalBox.border_width_top = 1
	normalBox.border_width_bottom = 1
	normalBox.border_color = COL_BORDER
	normalBox.content_margin_left = 12.0
	normalBox.content_margin_right = 12.0
	normalBox.content_margin_top = 6.0
	normalBox.content_margin_bottom = 6.0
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

func styleOptionButton(opt: OptionButton) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.14, 0.20, 0.28, 0.95)
	box.set_corner_radius_all(5)
	box.border_width_left = 1
	box.border_width_right = 1
	box.border_width_top = 1
	box.border_width_bottom = 1
	box.border_color = COL_BORDER
	box.content_margin_left = 10.0
	box.content_margin_right = 10.0
	box.content_margin_top = 6.0
	box.content_margin_bottom = 6.0
	opt.add_theme_stylebox_override("normal", box)
	opt.add_theme_color_override("font_color", COL_IVORY)

func makeStyledCheck(labelText: String, initialOn: bool) -> CheckBox:
	var cb: CheckBox = CheckBox.new()
	cb.text = labelText
	cb.button_pressed = initialOn
	cb.focus_mode = Control.FOCUS_NONE
	cb.add_theme_font_size_override("font_size", 15)
	cb.add_theme_color_override("font_color", COL_IVORY)
	cb.add_theme_color_override("font_pressed_color", COL_GOLD)
	cb.add_theme_color_override("font_hover_color", COL_CYAN)
	return cb

func setupAudioSystem() -> void:
	mixPlayer = AudioStreamPlayer.new()
	mixPlayer.name = "CollectorMixPlayer"
	add_child(mixPlayer)

	vocalPlayer = AudioStreamPlayer.new()
	vocalPlayer.name = "CollectorVocalPlayer"
	add_child(vocalPlayer)

	clickPlayer = AudioStreamPlayer.new()
	clickPlayer.name = "CollectorClickPlayer"
	clickPlayer.max_polyphony = 8
	clickPlayer.volume_db = -2.0
	add_child(clickPlayer)

	metronomePlayer = AudioStreamPlayer.new()
	metronomePlayer.name = "CollectorMetronomePlayer"
	metronomePlayer.max_polyphony = 4
	metronomePlayer.volume_db = -3.0
	add_child(metronomePlayer)

	collectorBusIdx = AudioServer.get_bus_index(COLLECTOR_BUS_NAME)
	if collectorBusIdx == -1:
		AudioServer.add_bus()
		collectorBusIdx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(collectorBusIdx, COLLECTOR_BUS_NAME)
		AudioServer.set_bus_send(collectorBusIdx, "Master")
	pitchShiftEffect = null
	for effIdx: int in range(AudioServer.get_bus_effect_count(collectorBusIdx)):
		var existing: AudioEffect = AudioServer.get_bus_effect(collectorBusIdx, effIdx)
		if existing is AudioEffectPitchShift:
			pitchShiftEffect = existing as AudioEffectPitchShift
			break
	if pitchShiftEffect == null:
		pitchShiftEffect = AudioEffectPitchShift.new()
		pitchShiftEffect.pitch_scale = 1.0
		pitchShiftEffect.fft_size = AudioEffectPitchShift.FFT_SIZE_2048
		AudioServer.add_bus_effect(collectorBusIdx, pitchShiftEffect, 0)
	mixPlayer.bus = COLLECTOR_BUS_NAME
	vocalPlayer.bus = COLLECTOR_BUS_NAME
	clickPlayer.bus = "Master"
	metronomePlayer.bus = "Master"

	woodblockWav = synthesizeClickWav(1220.0, 2440.0, 0.028, 0.85)
	metronomeAccentWav = synthesizeClickWav(1620.0, 810.0, 0.036, 0.82)
	metronomeBeatWav = synthesizeClickWav(1060.0, 530.0, 0.032, 0.72)
	clickPlayer.stream = woodblockWav
	metronomePlayer.stream = metronomeBeatWav

	if FileAccess.file_exists(MIX_AUDIO_PATH):
		mixStream = load(MIX_AUDIO_PATH) as AudioStream
	var globalWavPath: String = ProjectSettings.globalize_path(VOCALS_WAV_REL_PATH)
	vocalsLoadedFromWav = false
	vocalsStream = null
	if FileAccess.file_exists(globalWavPath):
		vocalsStream = AudioStreamWAV.load_from_file(globalWavPath)
		if vocalsStream != null:
			vocalsLoadedFromWav = true
	mixPlayer.stream = mixStream if mixStream != null else vocalsStream
	vocalPlayer.stream = vocalsStream if vocalsStream != null else mixStream

	mixPlayer.finished.connect(onAudioStreamFinished)
	vocalPlayer.finished.connect(onAudioStreamFinished)
	applyAudioRoutingVolumes()
	setPlaybackSpeed(playbackSpeed)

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

func applyAudioRoutingVolumes() -> void:
	if not is_instance_valid(mixPlayer) or not is_instance_valid(vocalPlayer):
		return
	var baseDb: float = linear_to_db(maxf(0.05, gameVolume))
	if audioSource == "vocals" and vocalsStream != null:
		mixPlayer.volume_db = -80.0
		vocalPlayer.volume_db = baseDb
	else:
		mixPlayer.volume_db = baseDb
		vocalPlayer.volume_db = -80.0

func setPlaybackSpeed(speed: float) -> void:
	playbackSpeed = clampf(speed, 0.25, 2.0)
	if is_instance_valid(mixPlayer):
		mixPlayer.pitch_scale = playbackSpeed
	if is_instance_valid(vocalPlayer):
		vocalPlayer.pitch_scale = playbackSpeed
	if pitchShiftEffect != null:
		pitchShiftEffect.pitch_scale = 1.0 / playbackSpeed
	var bypassBus: bool = absf(playbackSpeed - 1.0) < 0.01
	if collectorBusIdx >= 0 and collectorBusIdx < AudioServer.bus_count:
		for effIdx: int in range(AudioServer.get_bus_effect_count(collectorBusIdx)):
			if AudioServer.get_bus_effect(collectorBusIdx, effIdx) is AudioEffectPitchShift:
				AudioServer.set_bus_effect_enabled(collectorBusIdx, effIdx, not bypassBus)
		AudioServer.set_bus_bypass_effects(collectorBusIdx, bypassBus)
	updateControlStates()

func cyclePlaybackSpeed() -> void:
	if runState != STATE_IDLE:
		setToast("请先结束或放弃当前采集，再切换倍速", COL_GOLD)
		return
	if absf(playbackSpeed - 1.0) < 0.02:
		setPlaybackSpeed(0.75)
	elif absf(playbackSpeed - 0.75) < 0.02:
		setPlaybackSpeed(0.5)
	else:
		setPlaybackSpeed(1.0)
	setToast("倍速已切换为 %.2fx (音高保持已同步)" % playbackSpeed, COL_CYAN)

func cycleUiScaleFactor() -> void:
	var nextScale: float = 1.0
	if uiScaleFactor < 1.05:
		nextScale = 1.15
	elif uiScaleFactor < 1.22:
		nextScale = 1.30
	elif uiScaleFactor < 1.35:
		nextScale = 0.90
	else:
		nextScale = 1.0
	setUiScaleFactor(nextScale)

func setUiScaleFactor(scaleVal: float) -> void:
	uiScaleFactor = clampf(scaleVal, 0.80, 1.50)
	if DisplayServer.get_name() != "headless":
		var win: Window = get_window()
		if win != null:
			win.content_scale_factor = uiScaleFactor
	updateControlStates()
	if is_instance_valid(stageCanvas):
		stageCanvas.queue_redraw()

func toggleAudioSource() -> void:
	if audioSource == "mix":
		if vocalsStream == null:
			setToast("未检测到干声文件 .tools/vocals/vocals.wav，继续使用原曲混音", COL_GOLD)
			return
		audioSource = "vocals"
	else:
		audioSource = "mix"
	applyAudioRoutingVolumes()
	updateControlStates()
	setToast("音源切换为: %s" % ("纯人声干声" if audioSource == "vocals" else "原曲混音"), COL_CYAN)

func onRangePresetSelected(idx: int) -> void:
	if runState != STATE_IDLE:
		rangePresetOpt.selected = selectedPresetIdx
		setToast("采集中无法切换区间", COL_GOLD)
		return
	selectedPresetIdx = clampi(idx, 0, RANGE_PRESETS.size() - 1)
	var preset: Dictionary = RANGE_PRESETS[selectedPresetIdx]
	var isCustom: bool = bool(preset.get("custom", false))
	customRangeBox.visible = isCustom
	if not isCustom:
		rangeStartMs = int(preset["startMs"])
		rangeEndMs = int(preset["endMs"])
		customStartSpin.value = float(rangeStartMs) / 1000.0
		customEndSpin.value = float(rangeEndMs) / 1000.0
	else:
		syncCustomRangeFromSpins()
	currentSongPosSec = float(rangeStartMs) / 1000.0
	updateControlStates()
	stageCanvas.queue_redraw()

func onCustomSpinChanged(_val: float) -> void:
	if runState != STATE_IDLE:
		return
	syncCustomRangeFromSpins()
	currentSongPosSec = float(rangeStartMs) / 1000.0
	stageCanvas.queue_redraw()

func syncCustomRangeFromSpins() -> void:
	var sVal: float = clampf(float(customStartSpin.value), 0.0, float(durationMs) / 1000.0 - 1.5)
	var eVal: float = clampf(float(customEndSpin.value), sVal + 1.5, float(durationMs) / 1000.0)
	if absf(eVal - float(customEndSpin.value)) > 0.01:
		customEndSpin.set_value_no_signal(eVal)
	rangeStartMs = int(round(sVal * 1000.0))
	rangeEndMs = int(round(eVal * 1000.0))

func getActiveSectionLabel() -> String:
	var preset: Dictionary = RANGE_PRESETS[selectedPresetIdx]
	if bool(preset.get("custom", false)):
		return "自定义 (%s–%s)" % [formatTimeMs(rangeStartMs).substr(0, 5), formatTimeMs(rangeEndMs).substr(0, 5)]
	return str(preset["label"])

func onStartStopPressed() -> void:
	if runState == STATE_IDLE:
		startRecording()
	else:
		stopRecording(true)

func startRecording() -> void:
	releaseActiveTextFocus()
	if rangeEndMs <= rangeStartMs + 500:
		setToast("区间过短，请调整起止时间", COL_CRIMSON)
		return
	stopAllAudio()
	cachedOutputLatencySec = maxf(0.0, AudioServer.get_output_latency())
	currentTaps.clear()
	activeTapIdx = -1
	spaceHeld = false
	lastTapGapMs = -1
	lastTapGridErrMs = 0
	ripples.clear()
	padPulseAmp = 0.0
	recordedStartMs = rangeStartMs
	recordedEndMs = rangeStartMs
	lastMetronomeBeatIdx = -999
	preRollTargetStartSec = float(rangeStartMs) / 1000.0

	if preRollEnabled:
		runState = STATE_PREROLL
		if rangeStartMs < 1850:
			silentPreRollRemainingSec = 4.0 * BEAT_SEC / maxf(0.25, playbackSpeed)
			silentPreRollBeatIdx = -1
			currentSongPosSec = float(rangeStartMs) / 1000.0
			setToast("预备倒数 4 拍后开始采集 — 准备好后随音乐按 [空格]", COL_GOLD)
		else:
			silentPreRollRemainingSec = 0.0
			var preStartSec: float = maxf(0.0, preRollTargetStartSec - 4.0 * BEAT_SEC)
			beginAudioPlaybackAtSec(preStartSec)
			setToast("预备段播放中 (4拍后开始正式采集) — Esc 结束", COL_GOLD)
	else:
		enterRecordingState(true)
	updateControlStates()
	stageCanvas.queue_redraw()

func enterRecordingState(startAudioFromRange: bool) -> void:
	runState = STATE_RECORDING
	recordedStartMs = rangeStartMs
	recordedEndMs = rangeStartMs
	lastMetronomeBeatIdx = int(floor((float(rangeStartMs) - BEAT_OFFSET_MS) / BEAT_MS)) - 1
	if startAudioFromRange:
		beginAudioPlaybackAtSec(float(rangeStartMs) / 1000.0)
	setToast("◆ 采集中 — 随节拍或旋律按 [空格] 打点 · Esc 结束保存 · R 重录", COL_CYAN)
	updateControlStates()

func beginAudioPlaybackAtSec(startSec: float) -> void:
	var clampedStart: float = clampf(startSec, 0.0, float(durationMs) / 1000.0)
	hwClockAlive = false
	lastHwPosSec = -1.0
	fallbackClockSec = clampedStart
	currentSongPosSec = clampedStart
	applyAudioRoutingVolumes()
	if is_instance_valid(mixPlayer) and mixPlayer.stream != null:
		mixPlayer.play(clampedStart)
	if is_instance_valid(vocalPlayer) and vocalPlayer.stream != null:
		vocalPlayer.play(clampedStart)

func stopAllAudio() -> void:
	if is_instance_valid(mixPlayer):
		mixPlayer.stop()
	if is_instance_valid(vocalPlayer):
		vocalPlayer.stop()
	hwClockAlive = false
	lastHwPosSec = -1.0

func onAudioStreamFinished() -> void:
	if runState == STATE_RECORDING:
		stopRecording(true)

func discardAndRestartRecording() -> void:
	if runState == STATE_IDLE:
		return
	stopRecording(false)
	startRecording()

func stopRecording(saveIfNonEmpty: bool) -> String:
	var wasState: int = runState
	stopAllAudio()
	runState = STATE_IDLE
	spaceHeld = false
	if activeTapIdx >= 0 and activeTapIdx < currentTaps.size():
		finalizeOpenTapRelease(currentTaps.size() - 1, getCurrentSongPosMs())
	activeTapIdx = -1

	var savedPath: String = ""
	if saveIfNonEmpty and wasState == STATE_RECORDING and not currentTaps.is_empty():
		recordedEndMs = clampi(maxi(recordedEndMs, recordedStartMs + 1), recordedStartMs + 1, rangeEndMs)
		savedPath = saveTakeToDisk()
		reloadDataset()
		if not savedPath.is_empty():
			setToast("✓ 已保存本轮 (%d 次空格) -> %s" % [currentTaps.size(), savedPath.get_file()], COL_GOLD)
	elif saveIfNonEmpty:
		setToast("本轮未记录有效空格打点，已自动略过保存", COL_MUTED)
	else:
		setToast("已放弃本轮采集 (未写入数据集)", COL_MUTED)
	updateControlStates()
	stageCanvas.queue_redraw()
	return savedPath

func releaseActiveTextFocus() -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var ownerCtrl: Control = vp.gui_get_focus_owner()
	if ownerCtrl != null:
		ownerCtrl.release_focus()

func _process(delta: float) -> void:
	if padPulseAmp > 0.0:
		padPulseAmp = maxf(0.0, padPulseAmp - delta * 4.5)
	if not ripples.is_empty():
		for i: int in range(ripples.size() - 1, -1, -1):
			var rp: Dictionary = ripples[i]
			var age: float = float(rp["age"]) + delta
			rp["age"] = age
			if age >= 0.45:
				ripples.remove_at(i)
			else:
				ripples[i] = rp

	if runState == STATE_PREROLL:
		processPreRoll(delta)
		stageCanvas.queue_redraw()
		return
	elif runState == STATE_RECORDING:
		advancePlaybackClock(delta)
		var posMs: int = getCurrentSongPosMs()
		recordedEndMs = maxi(recordedEndMs, mini(rangeEndMs, posMs))
		if metronomeEnabled:
			processMetronomeTicks(posMs)
		if posMs >= rangeEndMs - 15:
			recordedEndMs = rangeEndMs
			stopRecording(true)
			return
		stageCanvas.queue_redraw()
	elif padPulseAmp > 0.0 or not ripples.is_empty():
		stageCanvas.queue_redraw()

func processPreRoll(delta: float) -> void:
	if rangeStartMs < 1850:
		var totalWaitSec: float = 4.0 * BEAT_SEC / maxf(0.25, playbackSpeed)
		silentPreRollRemainingSec -= delta
		var elapsedSec: float = clampf(totalWaitSec - silentPreRollRemainingSec, 0.0, totalWaitSec)
		var beatStepSec: float = BEAT_SEC / maxf(0.25, playbackSpeed)
		var beatIdx: int = mini(3, int(floor(elapsedSec / beatStepSec)))
		if beatIdx > silentPreRollBeatIdx:
			silentPreRollBeatIdx = beatIdx
			playMetronomeTick(beatIdx == 0)
		if silentPreRollRemainingSec <= 0.0:
			enterRecordingState(true)
	else:
		advancePlaybackClock(delta)
		var posMs: int = getCurrentSongPosMs()
		processMetronomeTicks(posMs)
		if posMs >= rangeStartMs:
			enterRecordingState(false)

func advancePlaybackClock(delta: float) -> void:
	fallbackClockSec = minf(float(durationMs) / 1000.0, fallbackClockSec + delta * playbackSpeed)
	var activePlayer: AudioStreamPlayer = getActiveStreamPlayer()
	if is_instance_valid(activePlayer) and activePlayer.playing:
		var hwPos: float = activePlayer.get_playback_position()
		if absf(hwPos - lastHwPosSec) > 0.00001:
			hwClockAlive = true
			lastHwPosSec = hwPos
		if hwClockAlive:
			var mixOffsetSec: float = (AudioServer.get_time_since_last_mix() - cachedOutputLatencySec) * playbackSpeed
			currentSongPosSec = clampf(hwPos + mixOffsetSec + float(gameOffsetMs) / 1000.0, 0.0, float(durationMs) / 1000.0)
			return
	currentSongPosSec = clampf(fallbackClockSec + float(gameOffsetMs) / 1000.0, 0.0, float(durationMs) / 1000.0)

func simulateAdvanceSec(seconds: float) -> void:
	# Used by headless verification tests to step deterministic time forward.
	fallbackClockSec = minf(float(durationMs) / 1000.0, fallbackClockSec + seconds * playbackSpeed)
	currentSongPosSec = clampf(fallbackClockSec + float(gameOffsetMs) / 1000.0, 0.0, float(durationMs) / 1000.0)
	if runState == STATE_RECORDING:
		recordedEndMs = maxi(recordedEndMs, mini(rangeEndMs, getCurrentSongPosMs()))

func getActiveStreamPlayer() -> AudioStreamPlayer:
	if audioSource == "vocals" and is_instance_valid(vocalPlayer) and vocalPlayer.stream != null:
		return vocalPlayer
	return mixPlayer

func getCurrentSongPosMs() -> int:
	return clampi(int(round(currentSongPosSec * 1000.0)), 0, durationMs)

func getRawPlaybackMs() -> int:
	if hwClockAlive and lastHwPosSec >= 0.0:
		var rawSec: float = lastHwPosSec + AudioServer.get_time_since_last_mix() * playbackSpeed
		return clampi(int(round(rawSec * 1000.0)), 0, durationMs)
	return clampi(int(round(fallbackClockSec * 1000.0)), 0, durationMs)

func processMetronomeTicks(posMs: int) -> void:
	var beatIdx: int = int(floor((float(posMs) - BEAT_OFFSET_MS) / BEAT_MS))
	if beatIdx > lastMetronomeBeatIdx and beatIdx >= 0:
		lastMetronomeBeatIdx = beatIdx
		playMetronomeTick((beatIdx % 4) == 0)

func playMetronomeTick(isDownbeat: bool) -> void:
	if not is_instance_valid(metronomePlayer) or DisplayServer.get_name() == "headless":
		return
	metronomePlayer.stream = metronomeAccentWav if isDownbeat else metronomeBeatWav
	metronomePlayer.play()

func playTapClick() -> void:
	if not clickSoundEnabled or not is_instance_valid(clickPlayer) or DisplayServer.get_name() == "headless":
		return
	clickPlayer.stream = woodblockWav
	clickPlayer.play()

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	var vp: Viewport = get_viewport()

	if runState == STATE_IDLE:
		if vp != null and vp.gui_get_focus_owner() is LineEdit:
			if ke.pressed and (ke.keycode == KEY_ESCAPE or ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER):
				vp.gui_get_focus_owner().release_focus()
				if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
					startRecording()
				vp.set_input_as_handled()
			return
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
				startRecording()
				if vp != null:
					vp.set_input_as_handled()
			elif ke.keycode == KEY_SPACE:
				setToast("请先按 Enter 或点击 [● 开始采集] 开始播放，之后按 [空格] 打点", COL_GOLD)
				stageCanvas.queue_redraw()
				if vp != null:
					vp.set_input_as_handled()
		return

	if runState == STATE_PREROLL:
		if ke.keycode == KEY_SPACE:
			if ke.pressed and not ke.echo and rangeStartMs >= 1850:
				var posMs: int = getCurrentSongPosMs()
				if rangeStartMs - posMs <= EARLY_PREROLL_GRACE_MS:
					enterRecordingState(false)
					recordTapAtMs(rangeStartMs, getRawPlaybackMs())
			if vp != null:
				vp.set_input_as_handled()
			return
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ESCAPE or ke.keycode == KEY_BACKSPACE or ke.keycode == KEY_DELETE:
				stopRecording(false)
				if vp != null:
					vp.set_input_as_handled()
		return

	if runState == STATE_RECORDING:
		if ke.keycode == KEY_SPACE:
			if ke.pressed:
				if not ke.echo:
					recordTapPress()
				if vp != null:
					vp.set_input_as_handled()
			else:
				recordTapRelease()
				if vp != null:
					vp.set_input_as_handled()
			return
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ESCAPE:
				stopRecording(true)
				if vp != null:
					vp.set_input_as_handled()
			elif ke.keycode == KEY_R:
				discardAndRestartRecording()
				if vp != null:
					vp.set_input_as_handled()
			elif ke.keycode == KEY_BACKSPACE or ke.keycode == KEY_DELETE:
				stopRecording(false)
				if vp != null:
					vp.set_input_as_handled()

func recordTapPress() -> void:
	if runState != STATE_RECORDING:
		return
	var pressMs: int = clampi(getCurrentSongPosMs(), rangeStartMs, rangeEndMs)
	var rawMs: int = getRawPlaybackMs()
	recordTapAtMs(pressMs, rawMs)

func recordTapAtMs(pressMs: int, rawMs: int) -> void:
	if not currentTaps.is_empty():
		var prevMs: int = int(currentTaps[currentTaps.size() - 1]["time_ms"])
		if abs(pressMs - prevMs) < DEBOUNCE_TAP_MS:
			return
	var snappedMs: int = snap16Ms(float(pressMs))
	var gridErr: int = pressMs - snappedMs
	if not currentTaps.is_empty():
		lastTapGapMs = pressMs - int(currentTaps[currentTaps.size() - 1]["time_ms"])
	else:
		lastTapGapMs = -1
	lastTapGridErrMs = gridErr
	var tapEntry: Dictionary = {
		"time_ms": pressMs,
		"raw_playback_ms": rawMs,
		"release_ms": pressMs,
		"hold_ms": 0,
		"grid16_err_ms": gridErr
	}
	currentTaps.append(tapEntry)
	activeTapIdx = currentTaps.size() - 1
	spaceHeld = true
	recordedEndMs = maxi(recordedEndMs, pressMs)
	padPulseAmp = 1.0
	ripples.append({"age": 0.0, "color": COL_CYAN if not isInJumpWindow(pressMs) else COL_BLUE_BORDER})
	playTapClick()
	stageCanvas.queue_redraw()

func recordTapRelease() -> void:
	spaceHeld = false
	if activeTapIdx >= 0 and activeTapIdx < currentTaps.size():
		finalizeOpenTapRelease(activeTapIdx, getCurrentSongPosMs())
		activeTapIdx = -1
	stageCanvas.queue_redraw()

func finalizeOpenTapRelease(idx: int, releaseMs: int) -> void:
	var item: Dictionary = currentTaps[idx]
	var pressMs: int = int(item["time_ms"])
	var clampedRel: int = maxi(pressMs, releaseMs)
	item["release_ms"] = clampedRel
	item["hold_ms"] = clampedRel - pressMs
	currentTaps[idx] = item

func handleStageGuiInput(event: InputEvent, canvasSize: Vector2) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				releaseActiveTextFocus()
				if runState == STATE_RECORDING:
					var padRect: Rect2 = getHitPadRect(canvasSize)
					if padRect.has_point(mb.position):
						recordTapPress()
						stageCanvas.accept_event()
			else:
				if spaceHeld and runState == STATE_RECORDING:
					recordTapRelease()

func getDatasetDirAbs() -> String:
	var dirPath: String = datasetDirOverride.strip_edges()
	if dirPath.is_empty():
		dirPath = ProjectSettings.globalize_path(DEFAULT_DATASET_DIR)
	DirAccess.make_dir_recursive_absolute(dirPath)
	return dirPath

func saveTakeToDisk() -> String:
	var dirAbs: String = getDatasetDirAbs()
	var dt: Dictionary = Time.get_datetime_dict_from_system(false)
	var stamp: String = "%04d%02d%02d_%02d%02d%02d" % [
		int(dt["year"]), int(dt["month"]), int(dt["day"]),
		int(dt["hour"]), int(dt["minute"]), int(dt["second"])
	]
	var seq: int = 1
	var takeId: String = "take_%s_%03d" % [stamp, seq]
	var outPath: String = dirAbs.path_join(takeId + ".json")
	while FileAccess.file_exists(outPath):
		seq += 1
		takeId = "take_%s_%03d" % [stamp, seq]
		outPath = dirAbs.path_join(takeId + ".json")

	var sortedTaps: Array[Dictionary] = currentTaps.duplicate(true)
	sortedTaps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["time_ms"]) < int(b["time_ms"]))

	var gaps: Array[int] = []
	var gridErrs: Array[float] = []
	for i: int in range(sortedTaps.size()):
		gridErrs.append(float(sortedTaps[i].get("grid16_err_ms", 0)))
		if i > 0:
			gaps.append(int(sortedTaps[i]["time_ms"]) - int(sortedTaps[i - 1]["time_ms"]))

	var minGap: int = 0
	var medianGap: float = 0.0
	if not gaps.is_empty():
		gaps.sort()
		minGap = gaps[0]
		medianGap = medianOfFloats(intsToFloats(gaps))

	var medianGridOffset: float = wrapGrid16OffsetMs(medianOfFloats(gridErrs)) if not gridErrs.is_empty() else 0.0
	var stdGridErr: float = stdDevOfFloats(gridErrs)
	var createdIso: String = "%04d-%02d-%02dT%02d:%02d:%02d" % [
		int(dt["year"]), int(dt["month"]), int(dt["day"]),
		int(dt["hour"]), int(dt["minute"]), int(dt["second"])
	]
	var completedFull: bool = (recordedStartMs <= rangeStartMs + 50) and (recordedEndMs >= rangeEndMs - 150)

	var takeDict: Dictionary = {
		"format_version": 1,
		"take_id": takeId,
		"created_at": createdIso,
		"song": "world.execute(me);",
		"bpm": BPM,
		"beat_offset_ms": BEAT_OFFSET_MS,
		"audio_source": audioSource,
		"speed": playbackSpeed,
		"range_start_ms": rangeStartMs,
		"range_end_ms": rangeEndMs,
		"recorded_start_ms": recordedStartMs,
		"recorded_end_ms": recordedEndMs,
		"completed_full_range": completedFull,
		"section_label": getActiveSectionLabel(),
		"blind_mode": blindMode,
		"metronome_on": metronomeEnabled,
		"output_latency_ms": round(cachedOutputLatencySec * 10000.0) / 10.0,
		"game_offset_ms": gameOffsetMs,
		"enabled": true,
		"weight": 1.0,
		"note": takeNoteEdit.text.strip_edges() if is_instance_valid(takeNoteEdit) else "",
		"tap_count": sortedTaps.size(),
		"stats": {
			"min_gap_ms": minGap,
			"median_gap_ms": round(medianGap * 10.0) / 10.0,
			"median_grid16_offset_ms": round(medianGridOffset * 10.0) / 10.0,
			"std_grid16_offset_ms": round(stdGridErr * 10.0) / 10.0
		},
		"taps": sortedTaps
	}
	var f: FileAccess = FileAccess.open(outPath, FileAccess.WRITE)
	if f == null:
		push_error("TapCollector: failed to write take to %s" % outPath)
		return ""
	f.store_string(JSON.stringify(takeDict, "\t") + "\n")
	f.close()
	return outPath

func reloadDataset() -> void:
	datasetTakes.clear()
	ghostTakesPoints.clear()
	var dirAbs: String = getDatasetDirAbs()
	var da: DirAccess = DirAccess.open(dirAbs)
	if da != null:
		var fileNames: PackedStringArray = da.get_files()
		var sortedNames: Array[String] = []
		for fn: String in fileNames:
			if fn.begins_with("take_") and fn.ends_with(".json"):
				sortedNames.append(fn)
		sortedNames.sort()
		sortedNames.reverse()
		for fn: String in sortedNames:
			var fullPath: String = dirAbs.path_join(fn)
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(fullPath))
			if parsed is Dictionary:
				var td: Dictionary = parsed as Dictionary
				td["_filePath"] = fullPath
				datasetTakes.append(td)
	computeConsensusPreview()
	rebuildDatasetUiList()
	stageCanvas.queue_redraw()

func computeConsensusPreview() -> void:
	ghostTakesPoints.clear()
	previewConsensusMs.clear()

	var enabledTakes: Array[Dictionary] = []
	var allPoints: Array[Dictionary] = []
	var allOffsets: Array[float] = []
	var totalRawTaps: int = 0

	for td: Dictionary in datasetTakes:
		if not bool(td.get("enabled", true)):
			continue
		enabledTakes.append(td)
		var statsDict: Dictionary = td.get("stats", {}) as Dictionary
		var estLagMs: float = clampf(float(statsDict.get("median_grid16_offset_ms", 0.0)), -45.0, 45.0)
		allOffsets.append(estLagMs)
		var takeId: String = str(td.get("take_id", ""))
		var recStart: int = int(td.get("recorded_start_ms", td.get("range_start_ms", 0)))
		var recEnd: int = int(td.get("recorded_end_ms", td.get("range_end_ms", durationMs)))
		var tapsRaw: Variant = td.get("taps", [])
		if tapsRaw is Array:
			for tapItem: Variant in tapsRaw:
				var tapDict: Dictionary = tapItem as Dictionary
				var tMs: int = int(tapDict.get("time_ms", -1))
				if tMs >= 0:
					totalRawTaps += 1
					var adjMs: float = clampf(float(tMs) - estLagMs, 0.0, float(durationMs))
					ghostTakesPoints.append({"time_ms": tMs, "adj_ms": adjMs, "take_id": takeId})
					allPoints.append({
						"adj_ms": adjMs,
						"take_id": takeId,
						"weight": float(td.get("weight", 1.0)),
						"rec_start": recStart,
						"rec_end": recEnd
					})

	allPoints.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["adj_ms"]) < float(b["adj_ms"]))

	# Lightweight 1D consensus estimator mirroring tools/fuse_tap_dataset.py
	var clusters: Array[Array] = []
	var curCluster: Array[Dictionary] = []
	var curTakeIds: Dictionary = {}
	for pt: Dictionary in allPoints:
		var adjMs: float = float(pt["adj_ms"])
		var tid: String = str(pt["take_id"])
		if curCluster.is_empty():
			curCluster.append(pt)
			curTakeIds[tid] = true
		else:
			var anchorMs: float = float(curCluster[0]["adj_ms"])
			if adjMs - anchorMs <= CLUSTER_RADIUS_MS and not curTakeIds.has(tid):
				curCluster.append(pt)
				curTakeIds[tid] = true
			else:
				clusters.append(curCluster)
				curCluster = [pt]
				curTakeIds = {tid: true}
	if not curCluster.is_empty():
		clusters.append(curCluster)

	for cl: Array in clusters:
		var vals: Array[float] = []
		var voteWeight: float = 0.0
		for item: Variant in cl:
			var ptDict: Dictionary = item as Dictionary
			vals.append(float(ptDict["adj_ms"]))
			voteWeight += float(ptDict["weight"])
		var centerMs: float = medianOfFloats(vals)
		var covWeight: float = 0.0
		var covCount: int = 0
		for td: Dictionary in enabledTakes:
			var rs: int = int(td.get("recorded_start_ms", td.get("range_start_ms", 0)))
			var re: int = int(td.get("recorded_end_ms", td.get("range_end_ms", durationMs)))
			if centerMs >= float(rs - 150) and centerMs <= float(re + 150):
				covWeight += float(td.get("weight", 1.0))
				covCount += 1
		var ratio: float = voteWeight / maxf(0.001, covWeight)
		var accepted: bool = (covCount <= 1) or (ratio >= 0.55)
		if accepted:
			var outMs: int = int(round(centerMs))
			if not isInJumpWindow(outMs):
				if previewConsensusMs.is_empty() or outMs - previewConsensusMs[previewConsensusMs.size() - 1] >= 180:
					previewConsensusMs.append(outMs)

	if is_instance_valid(datasetSummaryLabel):
		var medLagText: String = "--"
		if not allOffsets.is_empty():
			medLagText = "%+.1fms" % medianOfFloats(allOffsets)
		datasetSummaryLabel.text = "已启用: %d / %d 轮   ·   原始空格: %d 次\n平均节拍偏移: %s\n共识预估: ~%d 个折点   (当前谱面: %d)" % [
			enabledTakes.size(),
			datasetTakes.size(),
			totalRawTaps,
			medLagText,
			previewConsensusMs.size(),
			chartTurnsMs.size()
		]

func rebuildDatasetUiList() -> void:
	if not is_instance_valid(datasetListVBox):
		return
	for ch: Node in datasetListVBox.get_children():
		ch.queue_free()
	if datasetTakes.is_empty():
		var emptyLbl: Label = Label.new()
		emptyLbl.text = "当前数据集为空。\n点击左上角 [● 开始采集] 并随音乐按空格，每录完一轮会自动显示在这里。"
		emptyLbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		emptyLbl.add_theme_font_size_override("font_size", 15)
		emptyLbl.add_theme_color_override("font_color", COL_MUTED)
		datasetListVBox.add_child(emptyLbl)
		return

	for td: Dictionary in datasetTakes:
		var takeId: String = str(td.get("take_id", ""))
		var isEnabled: bool = bool(td.get("enabled", true))
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", makeCardStyle(COL_PANEL_ALT if isEnabled else Color(0.08, 0.11, 0.16, 0.72), COL_BORDER))
		datasetListVBox.add_child(card)

		var cm: MarginContainer = MarginContainer.new()
		cm.add_theme_constant_override("margin_left", 8)
		cm.add_theme_constant_override("margin_right", 8)
		cm.add_theme_constant_override("margin_top", 6)
		cm.add_theme_constant_override("margin_bottom", 6)
		card.add_child(cm)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 3)
		cm.add_child(cv)

		var topRow: HBoxContainer = HBoxContainer.new()
		topRow.add_theme_constant_override("separation", 4)
		cv.add_child(topRow)

		var enCheck: CheckBox = makeStyledCheck(takeId.replace("take_", ""), isEnabled)
		enCheck.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		enCheck.toggled.connect(func(on: bool) -> void: setTakeEnabled(takeId, on))
		topRow.add_child(enCheck)

		var isConfirming: bool = (pendingDeleteTakeId == takeId)
		var delBtn: Button = makeStyledButton("确认删?" if isConfirming else "✕", COL_IVORY, Color(0.55, 0.14, 0.20, 0.95) if isConfirming else Color(0.24, 0.14, 0.18, 0.95))
		delBtn.pressed.connect(func() -> void: onDeleteTakePressed(takeId))
		topRow.add_child(delBtn)

		var srcText: String = "人声干声" if str(td.get("audio_source", "mix")) == "vocals" else "原曲混音"
		var spd: float = float(td.get("speed", 1.0))
		var recStart: int = int(td.get("recorded_start_ms", 0))
		var recEnd: int = int(td.get("recorded_end_ms", 0))
		var statsDict: Dictionary = td.get("stats", {}) as Dictionary
		var lagMs: float = float(statsDict.get("median_grid16_offset_ms", 0.0))
		var infoLbl: Label = Label.new()
		infoLbl.text = "%s-%s | %s | %.2fx | %d下 | 偏移%+.0fms" % [
			formatTimeMs(recStart).substr(0, 5),
			formatTimeMs(recEnd).substr(0, 5),
			srcText,
			spd,
			int(td.get("tap_count", 0)),
			lagMs
		]
		infoLbl.add_theme_font_size_override("font_size", 14)
		infoLbl.add_theme_color_override("font_color", COL_CYAN if isEnabled else COL_MUTED)
		cv.add_child(infoLbl)

		var noteStr: String = str(td.get("note", "")).strip_edges()
		if not noteStr.is_empty():
			var noteLbl: Label = Label.new()
			noteLbl.text = "备注: %s" % noteStr
			noteLbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			noteLbl.add_theme_font_size_override("font_size", 14)
			noteLbl.add_theme_color_override("font_color", COL_GOLD)
			cv.add_child(noteLbl)

func setTakeEnabled(takeId: String, enabledVal: bool) -> bool:
	for i: int in range(datasetTakes.size()):
		var td: Dictionary = datasetTakes[i]
		if str(td.get("take_id", "")) == takeId:
			var filePath: String = str(td.get("_filePath", ""))
			td["enabled"] = enabledVal
			datasetTakes[i] = td
			if not filePath.is_empty():
				var saveCopy: Dictionary = td.duplicate(true)
				saveCopy.erase("_filePath")
				var f: FileAccess = FileAccess.open(filePath, FileAccess.WRITE)
				if f != null:
					f.store_string(JSON.stringify(saveCopy, "\t") + "\n")
					f.close()
			computeConsensusPreview()
			rebuildDatasetUiList()
			stageCanvas.queue_redraw()
			return true
	return false

func onDeleteTakePressed(takeId: String) -> void:
	if pendingDeleteTakeId != takeId:
		pendingDeleteTakeId = takeId
		setToast("再次点击 [确认删?] 将删除轮次 %s" % takeId, COL_CRIMSON)
		rebuildDatasetUiList()
		return
	deleteTakeById(takeId)

func deleteTakeById(takeId: String) -> bool:
	pendingDeleteTakeId = ""
	for td: Dictionary in datasetTakes:
		if str(td.get("take_id", "")) == takeId:
			var filePath: String = str(td.get("_filePath", ""))
			if not filePath.is_empty() and FileAccess.file_exists(filePath):
				DirAccess.remove_absolute(filePath)
			reloadDataset()
			setToast("已删除数据集文件: %s.json" % takeId, COL_MUTED)
			return true
	return false

func onOpenDatasetDirPressed() -> void:
	var dirAbs: String = getDatasetDirAbs()
	OS.shell_open(dirAbs)

func updateControlStates() -> void:
	if not is_instance_valid(startStopBtn):
		return
	var isIdle: bool = (runState == STATE_IDLE)
	rangePresetOpt.disabled = not isIdle
	customStartSpin.editable = isIdle
	customEndSpin.editable = isIdle
	speedBtn.disabled = not isIdle
	discardBtn.disabled = isIdle

	if isIdle:
		startStopBtn.text = "● 开始采集 (Enter)"
		applyButtonColors(startStopBtn, Color("09131a"), COL_CYAN)
	else:
		startStopBtn.text = "■ 结束并保存 (Esc)"
		applyButtonColors(startStopBtn, COL_IVORY, Color(0.62, 0.14, 0.22, 0.98))

	audioSourceBtn.text = "音源: 纯人声干声" if audioSource == "vocals" else "音源: 原曲混音"
	speedBtn.text = "倍速: %.2fx" % playbackSpeed
	if is_instance_valid(uiScaleBtn):
		uiScaleBtn.text = "缩放: %d%%" % int(round(uiScaleFactor * 100.0))

func setToast(msg: String, color: Color = COL_MUTED) -> void:
	toastText = msg
	toastColor = color
	if is_instance_valid(stageCanvas):
		stageCanvas.queue_redraw()

func getHitPadRect(canvasSize: Vector2) -> Rect2:
	var ribbonH: float = 122.0
	var topY: float = 226.0
	var availH: float = maxf(110.0, canvasSize.y - topY - ribbonH - 44.0)
	var padW: float = clampf(canvasSize.x * 0.72, 340.0, 760.0)
	var padH: float = clampf(availH * 0.72, 118.0, 210.0)
	var x0: float = (canvasSize.x - padW) * 0.5
	var y0: float = topY + (availH - padH) * 0.5
	return Rect2(x0, y0, padW, padH)

func drawStage(canvas: Control) -> void:
	var w: float = canvas.size.x
	var h: float = canvas.size.y
	if w < 100.0 or h < 180.0 or uiFont == null:
		return

	canvas.draw_rect(Rect2(0.0, 0.0, w, h), Color("0e1520"))

	var padX: float = 20.0
	# 1. Top Status Pill & Calibration Badge
	var stateStr: String = "待机中"
	var stateCol: Color = COL_MUTED
	if runState == STATE_PREROLL:
		stateStr = "● 预备倒数中"
		stateCol = COL_GOLD
	elif runState == STATE_RECORDING:
		stateStr = "● 正在采集 (请按空格)"
		stateCol = COL_CRIMSON

	canvas.draw_rect(Rect2(padX, 14.0, 210.0, 34.0), Color(stateCol.r, stateCol.g, stateCol.b, 0.18))
	canvas.draw_rect(Rect2(padX, 14.0, 210.0, 34.0), stateCol, false, 1.4)
	canvas.draw_string(uiFont, Vector2(padX + 12.0, 37.0), stateStr, HORIZONTAL_ALIGNMENT_LEFT, 190.0, 16, stateCol)

	var badgeStr: String = "%s   |   游戏延迟补偿: %+dms · 130.0 BPM" % [getActiveSectionLabel(), gameOffsetMs]
	canvas.draw_string(uiFont, Vector2(padX + 220.0, 37.0), badgeStr, HORIZONTAL_ALIGNMENT_RIGHT, maxf(120.0, w - padX * 2.0 - 220.0), 15, COL_MUTED)

	# 2. Big Time Clock + Progress Bar
	var posMs: int = getCurrentSongPosMs()
	var timeText: String = "%s  /  %s" % [formatTimeMs(posMs), formatTimeMs(rangeEndMs)]
	canvas.draw_string(uiFont, Vector2(padX, 94.0), timeText, HORIZONTAL_ALIGNMENT_LEFT, w - padX * 2.0, 42, COL_IVORY)

	var spanMs: float = maxf(1.0, float(rangeEndMs - rangeStartMs))
	var progressRatio: float = clampf(float(posMs - rangeStartMs) / spanMs, 0.0, 1.0)
	var progRect: Rect2 = Rect2(padX, 108.0, w - padX * 2.0, 8.0)
	canvas.draw_rect(progRect, Color(0.16, 0.22, 0.30, 0.9))
	canvas.draw_rect(Rect2(progRect.position.x, progRect.position.y, progRect.size.x * progressRatio, progRect.size.y), COL_CYAN)

	# 3. Synchronized Bilingual Lyric Box
	var lyricRect: Rect2 = Rect2(padX, 126.0, w - padX * 2.0, 88.0)
	canvas.draw_rect(lyricRect, Color(0.08, 0.12, 0.18, 0.92))
	canvas.draw_rect(lyricRect, Color(0.24, 0.34, 0.46, 0.65), false, 1.0)
	var zhPhrase: String = getCurrentChinesePhrase(currentSongPosSec)
	var wordStrip: String = getUpcomingWordsLine(posMs)
	canvas.draw_string(uiFont, Vector2(lyricRect.position.x + 14.0, lyricRect.position.y + 32.0), zhPhrase, HORIZONTAL_ALIGNMENT_LEFT, lyricRect.size.x - 28.0, 20, COL_GOLD)
	canvas.draw_string(uiFont, Vector2(lyricRect.position.x + 14.0, lyricRect.position.y + 68.0), wordStrip, HORIZONTAL_ALIGNMENT_LEFT, lyricRect.size.x - 28.0, 22, COL_IVORY)

	# 4. Central Spacebar Hit Pad
	var padRect: Rect2 = getHitPadRect(Vector2(w, h))
	var padCenter: Vector2 = padRect.get_center()
	var pulseFill: float = padPulseAmp * 0.28 + (0.14 if spaceHeld else 0.0)
	var padBg: Color = Color(0.10 + pulseFill * 0.4, 0.17 + pulseFill * 0.7, 0.26 + pulseFill * 0.9, 0.95)
	var padBorder: Color = COL_CRIMSON if runState == STATE_RECORDING and spaceHeld else (COL_CYAN if runState == STATE_RECORDING else COL_BORDER)
	canvas.draw_rect(padRect, padBg)
	canvas.draw_rect(padRect, padBorder, false, 2.0 + padPulseAmp * 2.0)

	for rp: Dictionary in ripples:
		var age: float = float(rp["age"])
		var tNorm: float = clampf(age / 0.45, 0.0, 1.0)
		var rpCol: Color = rp["color"] as Color
		rpCol.a = (1.0 - tNorm) * 0.75
		var grow: float = tNorm * 36.0
		var rRect: Rect2 = Rect2(padRect.position - Vector2(grow, grow * 0.45), padRect.size + Vector2(grow * 2.0, grow * 0.90))
		canvas.draw_rect(rRect, rpCol, false, 2.2)

	var preCountdownText: String = ""
	if runState == STATE_PREROLL:
		if rangeStartMs < 1850:
			var leftBeats: int = maxi(1, 4 - silentPreRollBeatIdx)
			preCountdownText = "预备倒数: %d" % leftBeats
		else:
			var secLeft: float = maxf(0.0, float(rangeStartMs - posMs) / 1000.0)
			preCountdownText = "即将在 %.1fs 后切入正片..." % secLeft

	if not preCountdownText.is_empty():
		canvas.draw_string(uiFont, Vector2(padRect.position.x, padCenter.y - 6.0), preCountdownText, HORIZONTAL_ALIGNMENT_CENTER, padRect.size.x, 34, COL_GOLD)
		canvas.draw_string(uiFont, Vector2(padRect.position.x, padCenter.y + 30.0), "听准节奏，正式开始后按下 [ SPACE 空格键 ]", HORIZONTAL_ALIGNMENT_CENTER, padRect.size.x, 16, COL_MUTED)
	else:
		var keyLabel: String = "[ SPACE 空格键 ]   本轮已采集: %d 次" % currentTaps.size()
		canvas.draw_string(uiFont, Vector2(padRect.position.x, padCenter.y - 6.0), keyLabel, HORIZONTAL_ALIGNMENT_CENTER, padRect.size.x, 28, COL_IVORY)
		var subMetrics: String = "等待击键..."
		if not currentTaps.is_empty():
			var gapStr: String = ("%dms" % lastTapGapMs) if lastTapGapMs >= 0 else "首击"
			subMetrics = "上次间隔: %s   ·   距130BPM网格: %+dms" % [gapStr, lastTapGridErrMs]
		canvas.draw_string(uiFont, Vector2(padRect.position.x, padCenter.y + 30.0), subMetrics, HORIZONTAL_ALIGNMENT_CENTER, padRect.size.x, 18, COL_CYAN if runState == STATE_RECORDING else COL_MUTED)

	# 5. Bottom Scrolling Mini-Ribbon (±3.0s centered on playhead)
	var ribbonRect: Rect2 = Rect2(padX, h - 154.0, w - padX * 2.0, 114.0)
	drawMiniRibbon(canvas, ribbonRect, posMs)

	# 6. Bottom Toast Bar
	canvas.draw_string(uiFont, Vector2(padX, h - 14.0), toastText, HORIZONTAL_ALIGNMENT_LEFT, w - padX * 2.0, 15, toastColor)

func drawMiniRibbon(canvas: Control, rect: Rect2, posMs: int) -> void:
	canvas.draw_rect(rect, Color(0.055, 0.082, 0.125, 0.96))
	canvas.draw_rect(rect, COL_BORDER, false, 1.0)
	var halfSpanMs: float = 3000.0
	var winStartMs: float = float(posMs) - halfSpanMs
	var winEndMs: float = float(posMs) + halfSpanMs
	var rw: float = rect.size.x
	var midY: float = rect.position.y + rect.size.y * 0.56

	# Jump protection bands
	for jWin: Vector2i in JUMP_WINDOWS_MS:
		var js: float = float(jWin.x - JUMP_GUARD_MS)
		var je: float = float(jWin.y + JUMP_GUARD_MS)
		if je < winStartMs or js > winEndMs:
			continue
		var jx0: float = rect.position.x + clampf((js - winStartMs) / (2.0 * halfSpanMs), 0.0, 1.0) * rw
		var jx1: float = rect.position.x + clampf((je - winStartMs) / (2.0 * halfSpanMs), 0.0, 1.0) * rw
		canvas.draw_rect(Rect2(jx0, rect.position.y, maxf(2.0, jx1 - jx0), rect.size.y), COL_BLUE_ZONE)
		canvas.draw_line(Vector2(jx0, rect.position.y), Vector2(jx0, rect.position.y + rect.size.y), COL_BLUE_BORDER, 1.0)
		canvas.draw_line(Vector2(jx1, rect.position.y), Vector2(jx1, rect.position.y + rect.size.y), COL_BLUE_BORDER, 1.0)

	# 130 BPM quarter beat ticks
	var firstBeat: int = maxi(0, int(floor((winStartMs - BEAT_OFFSET_MS) / BEAT_MS)))
	var lastBeat: int = int(ceil((winEndMs - BEAT_OFFSET_MS) / BEAT_MS))
	for bIdx: int in range(firstBeat, lastBeat + 1):
		var bMs: float = BEAT_OFFSET_MS + float(bIdx) * BEAT_MS
		if bMs < 0.0 or bMs > float(durationMs):
			continue
		var bx: float = rect.position.x + ((bMs - winStartMs) / (2.0 * halfSpanMs)) * rw
		var isBar: bool = (bIdx % 4) == 0
		canvas.draw_line(Vector2(bx, rect.position.y), Vector2(bx, rect.position.y + rect.size.y), Color(0.95, 0.82, 0.48, 0.25 if isBar else 0.10), 1.2 if isBar else 1.0)

	# Vocal / Mix envelope
	if not vocalEnv.is_empty():
		var px: float = 0.0
		var maxAmp: float = rect.size.y * 0.38
		while px < rw:
			var tMs: float = winStartMs + (px / rw) * (2.0 * halfSpanMs)
			if tMs >= 0.0 and tMs <= float(durationMs):
				var binIdx: int = clampi(int(tMs / float(envStepMs)), 0, vocalEnv.size() - 1)
				var mAmp: float = mixEnv[binIdx] * maxAmp
				var vAmp: float = vocalEnv[binIdx] * maxAmp * 0.9
				canvas.draw_line(Vector2(rect.position.x + px, midY - mAmp), Vector2(rect.position.x + px, midY + mAmp), COL_MIX_WAVE, 2.0)
				if vAmp > 1.0:
					canvas.draw_line(Vector2(rect.position.x + px, midY - vAmp), Vector2(rect.position.x + px, midY + vAmp), COL_VOCAL_WAVE, 1.8)
			px += 3.0

	# Optional non-blind overlays (OFF by default!)
	if not blindMode:
		for ctMs: int in chartTurnsMs:
			if float(ctMs) >= winStartMs and float(ctMs) <= winEndMs:
				var cx: float = rect.position.x + ((float(ctMs) - winStartMs) / (2.0 * halfSpanMs)) * rw
				canvas.draw_line(Vector2(cx, rect.position.y + 4.0), Vector2(cx, rect.position.y + 14.0), Color(0.55, 0.65, 0.78, 0.55), 1.5)
		for gp: Dictionary in ghostTakesPoints:
			var gMs: float = float(gp["adj_ms"])
			if gMs >= winStartMs and gMs <= winEndMs:
				var gx: float = rect.position.x + ((gMs - winStartMs) / (2.0 * halfSpanMs)) * rw
				canvas.draw_circle(Vector2(gx, rect.position.y + rect.size.y - 16.0), 3.0, Color(0.95, 0.81, 0.49, 0.55))

	# Current take taps (always visible so user gets immediate confirmation!)
	for tapItem: Dictionary in currentTaps:
		var tMs: float = float(tapItem["time_ms"])
		if tMs >= winStartMs and tMs <= winEndMs:
			var tx: float = rect.position.x + ((tMs - winStartMs) / (2.0 * halfSpanMs)) * rw
			drawDiamond(canvas, Vector2(tx, midY), 7.5, COL_GOLD)

	# Playhead center line
	var headX: float = rect.position.x + rw * 0.5
	canvas.draw_line(Vector2(headX, rect.position.y), Vector2(headX, rect.position.y + rect.size.y), COL_CRIMSON, 2.2)
	var tagLabel: String = "时间带 (±3s) · %s" % ("盲测中" if blindMode else "含历史参考点")
	canvas.draw_string(uiFont, Vector2(rect.position.x + 10.0, rect.position.y + 18.0), tagLabel, HORIZONTAL_ALIGNMENT_LEFT, 260.0, 14, COL_MUTED)

func drawDiamond(canvas: Control, center: Vector2, radius: float, color: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(radius * 0.78, 0.0),
		center + Vector2(0.0, radius),
		center + Vector2(-radius * 0.78, 0.0)
	])
	canvas.draw_colored_polygon(pts, color)

func getCurrentChinesePhrase(songSec: float) -> String:
	for ph: Dictionary in BILINGUAL_PHRASES:
		if songSec >= float(ph["start"]) - 0.15 and songSec <= float(ph["end"]) + 0.15:
			return str(ph["zh"])
	return "♪ 聆听音乐节奏 · 按 [空格] 记录你心中的折点"

func getUpcomingWordsLine(posMs: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for wItem: Dictionary in lyricWords:
		var ws: int = int(wItem["startMs"])
		var we: int = int(wItem["endMs"])
		if we >= posMs - 300 and ws <= posMs + 2800:
			var txt: String = str(wItem["text"])
			if posMs >= ws - 40 and posMs <= we + 60:
				parts.append("[%s]" % txt)
			else:
				parts.append(txt)
			if parts.size() >= 8:
				break
	if parts.is_empty():
		return "(纯音乐 / 间奏段)"
	return " ".join(parts)

func snap16Ms(ms: float) -> int:
	var k: int = roundi((ms - BEAT_OFFSET_MS) / SUB16_MS)
	return int(round(BEAT_OFFSET_MS + float(k) * SUB16_MS))

func isInJumpWindow(ms: int) -> bool:
	for jWin: Vector2i in JUMP_WINDOWS_MS:
		if ms >= jWin.x - JUMP_GUARD_MS and ms <= jWin.y + JUMP_GUARD_MS:
			return true
	return false

func wrapGrid16OffsetMs(val: float) -> float:
	var halfSub: float = SUB16_MS * 0.5
	var wrapped: float = fmod(val + halfSub, SUB16_MS)
	if wrapped < 0.0:
		wrapped += SUB16_MS
	return wrapped - halfSub

func intsToFloats(arr: Array[int]) -> Array[float]:
	var out: Array[float] = []
	for v: int in arr:
		out.append(float(v))
	return out

func medianOfFloats(vals: Array[float]) -> float:
	if vals.is_empty():
		return 0.0
	var s: Array[float] = vals.duplicate()
	s.sort()
	var n: int = s.size()
	if (n % 2) == 1:
		return s[int(n / 2)]
	return (s[int(n / 2) - 1] + s[int(n / 2)]) * 0.5

func stdDevOfFloats(vals: Array[float]) -> float:
	if vals.size() <= 1:
		return 0.0
	var sumVal: float = 0.0
	for v: float in vals:
		sumVal += v
	var meanVal: float = sumVal / float(vals.size())
	var sqSum: float = 0.0
	for v: float in vals:
		var d: float = v - meanVal
		sqSum += d * d
	return sqrt(sqSum / float(vals.size()))

func formatTimeMs(msVal: int) -> String:
	var clamped: int = maxi(0, msVal)
	var minutes: int = int(clamped / 60000)
	var remMs: int = clamped % 60000
	var secs: int = int(remMs / 1000)
	var millis: int = remMs % 1000
	return "%02d:%02d.%03d" % [minutes, secs, millis]
