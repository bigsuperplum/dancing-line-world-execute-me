extends Control

signal playRequested
signal autoRequested
signal retryRequested

const PAPER_IVORY: Color = Color("f5f2eb")
const PAPER_HOVER: Color = Color("eae4d8")
const PAPER_PRESSED: Color = Color("ded7c8")
const INK_BLACK: Color = Color("14161c")
const INK_BODY: Color = Color("2e323d")
const INK_MUTED: Color = Color("5c6170")
const DARK_SCENE_SUBTEXT: Color = Color("cfc9be")
const DARK_SCENE_MUTED: Color = Color("9c968c")
const CRIMSON: Color = Color("d92638")
const CRIMSON_PRESSED: Color = Color("b01c2b")
const LATENCY_TOAST_SECONDS: float = 1.5
const LAYOUT_PORTRAIT: int = 0
const LAYOUT_COMPACT: int = 1
const LAYOUT_WIDESCREEN: int = 2

var collectionLabel: Label
var titleLabel: Label
var chapterLabel: Label
var progressLabel: Label
var statusLabel: Label
var timingLabel: Label
var modal: PanelContainer
var modalTitle: Label
var modalBody: Label
var playButton: Button
var autoButton: Button
var meter: ProgressBar
var chapterBanner: Label
var controlsLabel: Label
var creditLabel: Label
var frameMargin: MarginContainer
var modalContent: VBoxContainer
var modalEyebrow: Label
var panelStyle: StyleBoxFlat
var interfaceInset: float = 36.0
var vocalStrength: float = 0.0
var chapterTween: Tween
var cueTime: float = 2.0
var accent: Color = CRIMSON
var readoutLabels: Array[Label] = []
var darkForeground: bool = false

var meterFillStyle: StyleBoxFlat
var meterBgStyle: StyleBoxFlat
var modalTopRule: ColorRect
var modalTitleRule: ColorRect
var modalButtonRule: ColorRect
var buttonsBox: HBoxContainer
var headerStack: VBoxContainer
var headerTopRow: HBoxContainer
var latencyToastLabel: Label
var introToastLabel: Label
var autoBadgeLabel: Label
var autoPlayActive: bool = false
var portraitModeHint: bool = false
var lastLayoutMode: int = LAYOUT_WIDESCREEN
var safeAreaInsets: Vector4 = Vector4.ZERO
var pauseButtonReserveRight: float = 0.0
var offsetInitialized: bool = false
var lastOffsetMs: int = 0
var latencyToastTimer: float = 0.0
var uiScale: float = 1.0

@onready var sceneCamera: Camera3D = get_viewport().get_camera_3d()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var interfaceTheme: Theme = Theme.new()
	interfaceTheme.default_font = preload("res://Levels/WorldExecuteMe/fonts/MiSans-Subset.ttf")
	theme = interfaceTheme

	frameMargin = MarginContainer.new()
	frameMargin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge: String in ["left", "top", "right", "bottom"]:
		frameMargin.add_theme_constant_override("margin_" + edge, 36)
	frameMargin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frameMargin.visible = false
	add_child(frameMargin)

	headerStack = VBoxContainer.new()
	headerStack.add_theme_constant_override("separation", 9)
	headerStack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frameMargin.add_child(headerStack)

	headerTopRow = HBoxContainer.new()
	headerTopRow.add_theme_constant_override("separation", 20)
	headerTopRow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	headerStack.add_child(headerTopRow)

	var left: VBoxContainer = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 4)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	headerTopRow.add_child(left)

	titleLabel = makeLabel("world.execute(me);", 20, PAPER_IVORY)
	titleLabel.set_meta("role", "primary")
	left.add_child(titleLabel)

	collectionLabel = makeLabel("◇ 00 / 10    ···", 14, DARK_SCENE_SUBTEXT)
	collectionLabel.set_meta("role", "secondary")
	left.add_child(collectionLabel)

	creditLabel = makeLabel("MILI  ·  MIRACLE MILK", 11, DARK_SCENE_MUTED)
	creditLabel.set_meta("role", "muted")
	left.add_child(creditLabel)

	var right: VBoxContainer = VBoxContainer.new()
	right.add_theme_constant_override("separation", 4)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	headerTopRow.add_child(right)

	progressLabel = makeLabel("0%", 26, PAPER_IVORY)
	progressLabel.set_meta("role", "primary")
	progressLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(progressLabel)

	statusLabel = makeLabel("MANUAL", 11, DARK_SCENE_MUTED)
	statusLabel.set_meta("role", "muted")
	statusLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(statusLabel)

	meter = ProgressBar.new()
	meter.custom_minimum_size.y = 2.0
	meter.show_percentage = false
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meterFillStyle = StyleBoxFlat.new()
	meterFillStyle.bg_color = CRIMSON
	meter.add_theme_stylebox_override("fill", meterFillStyle)
	meterBgStyle = StyleBoxFlat.new()
	meterBgStyle.bg_color = Color(PAPER_IVORY.r, PAPER_IVORY.g, PAPER_IVORY.b, 0.18)
	meter.add_theme_stylebox_override("background", meterBgStyle)
	headerStack.add_child(meter)

	chapterLabel = makeLabel("01 / 通电与初始化", 13, DARK_SCENE_SUBTEXT)
	chapterLabel.set_meta("role", "secondary")
	headerStack.add_child(chapterLabel)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	headerStack.add_child(spacer)

	timingLabel = makeLabel("", 14, PAPER_IVORY)
	timingLabel.set_meta("role", "primary")
	timingLabel.custom_minimum_size.y = 22.0
	timingLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	headerStack.add_child(timingLabel)

	controlsLabel = makeLabel(getControlHintText(), 12, DARK_SCENE_MUTED)
	controlsLabel.set_meta("role", "muted")
	controlsLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controlsLabel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	headerStack.add_child(controlsLabel)

	chapterBanner = Label.new()
	chapterBanner.text = ""
	chapterBanner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	chapterBanner.offset_top = 24.0
	chapterBanner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chapterBanner.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	chapterBanner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chapterBanner.modulate.a = 0.0
	chapterBanner.visible = false
	add_child(chapterBanner)

	latencyToastLabel = Label.new()
	latencyToastLabel.text = ""
	latencyToastLabel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	latencyToastLabel.offset_top = 24.0
	latencyToastLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	latencyToastLabel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	latencyToastLabel.modulate.a = 0.0
	latencyToastLabel.visible = false
	add_child(latencyToastLabel)

	introToastLabel = Label.new()
	introToastLabel.text = ""
	introToastLabel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	introToastLabel.offset_top = 24.0
	introToastLabel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	introToastLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	introToastLabel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	introToastLabel.modulate.a = 0.0
	introToastLabel.visible = false
	add_child(introToastLabel)

	autoBadgeLabel = Label.new()
	autoBadgeLabel.name = "AutoCompleteWhisperBadge"
	autoBadgeLabel.text = "●  自动完成"
	autoBadgeLabel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	autoBadgeLabel.offset_top = 24.0
	autoBadgeLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	autoBadgeLabel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	autoBadgeLabel.modulate.a = 0.0
	autoBadgeLabel.visible = false
	add_child(autoBadgeLabel)

	modal = PanelContainer.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	modal.offset_left = -270.0
	modal.offset_right = 270.0
	modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.visible = false
	panelStyle = StyleBoxFlat.new()
	panelStyle.bg_color = Color(PAPER_IVORY.r, PAPER_IVORY.g, PAPER_IVORY.b, 0.975)
	panelStyle.border_color = INK_BLACK
	panelStyle.set_border_width_all(1)
	panelStyle.shadow_color = Color(0.05, 0.06, 0.09, 0.28)
	panelStyle.shadow_size = 20
	panelStyle.shadow_offset = Vector2(0.0, 8.0)
	panelStyle.content_margin_left = 34.0
	panelStyle.content_margin_right = 34.0
	panelStyle.content_margin_top = 26.0
	panelStyle.content_margin_bottom = 28.0
	modal.add_theme_stylebox_override("panel", panelStyle)
	add_child(modal)

	modalContent = VBoxContainer.new()
	modalContent.add_theme_constant_override("separation", 14)
	modalContent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(modalContent)

	modalTopRule = ColorRect.new()
	modalTopRule.color = CRIMSON
	modalTopRule.custom_minimum_size = Vector2(0.0, 3.0)
	modalTopRule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modalContent.add_child(modalTopRule)

	modalEyebrow = makeModalLabel("MILI  ·  MIRACLE MILK", 11, CRIMSON)
	modalContent.add_child(modalEyebrow)

	modalTitle = makeModalLabel("world.execute(me);", 30, INK_BLACK)
	modalTitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modalContent.add_child(modalTitle)

	modalTitleRule = ColorRect.new()
	modalTitleRule.color = Color(INK_BLACK.r, INK_BLACK.g, INK_BLACK.b, 0.16)
	modalTitleRule.custom_minimum_size = Vector2(0.0, 1.0)
	modalTitleRule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modalContent.add_child(modalTitleRule)

	modalBody = makeModalLabel("循着音乐，在每个转折按一下。\n穿过八个世界，执行最后一条指令。", 16, INK_BODY)
	modalBody.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modalBody.add_theme_constant_override("line_spacing", 6)
	modalContent.add_child(modalBody)

	modalButtonRule = ColorRect.new()
	modalButtonRule.color = Color(INK_BLACK.r, INK_BLACK.g, INK_BLACK.b, 0.10)
	modalButtonRule.custom_minimum_size = Vector2(0.0, 1.0)
	modalButtonRule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modalContent.add_child(modalButtonRule)

	buttonsBox = HBoxContainer.new()
	buttonsBox.add_theme_constant_override("separation", 12)
	buttonsBox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modalContent.add_child(buttonsBox)

	playButton = makePrimaryButton("开始 / RUN")
	playButton.mouse_filter = Control.MOUSE_FILTER_IGNORE
	playButton.pressed.connect(func() -> void: playRequested.emit())
	buttonsBox.add_child(playButton)

	autoButton = makeButton("演示 / AUTO", INK_BLACK)
	autoButton.mouse_filter = Control.MOUSE_FILTER_IGNORE
	autoButton.pressed.connect(func() -> void: autoRequested.emit())
	buttonsBox.add_child(autoButton)

	applyForegroundPalette(false)
	resized.connect(updateLayout)
	modal.minimum_size_changed.connect(centerModal)
	updateLayout()
	call_deferred("centerModal")

func _exit_tree() -> void:
	if chapterTween and chapterTween.is_valid():
		chapterTween.kill()

func isNonDesktopPlatform() -> bool:
	return OS.has_feature("web") or OS.has_feature("android") or OS.has_feature("ios")

func getControlHintText() -> String:
	if isNonDesktopPlatform():
		return "点击屏幕转向  ·  右上角暂停与校准"
	return "空格 / 点击  转向     A  演示     R  重试     ESC  暂停     ← / →  校准"

func setPortraitModeHint(enabled: bool) -> void:
	if portraitModeHint != enabled:
		portraitModeHint = enabled
		updateLayout()

func setResponsiveContext(insets: Vector4, rightPauseReserve: float) -> void:
	safeAreaInsets = insets
	pauseButtonReserveRight = maxf(0.0, rightPauseReserve)
	updateLayout()

func currentLayoutMode() -> int:
	if size.y > 0.0:
		var aspect: float = size.x / size.y
		if aspect < 0.85:
			return LAYOUT_PORTRAIT
		if aspect <= 1.45:
			return LAYOUT_COMPACT
		return LAYOUT_WIDESCREEN
	return LAYOUT_PORTRAIT if portraitModeHint else LAYOUT_WIDESCREEN

func isPortraitLayout() -> bool:
	return currentLayoutMode() == LAYOUT_PORTRAIT

func computeUiScale(layoutMode: int) -> float:
	if layoutMode == LAYOUT_PORTRAIT:
		if size.x > 0.0 and size.x <= 540.0:
			return clampf(size.x / 430.0, 0.82, 1.05)
		return clampf(size.x / 900.0, 0.90, 1.15)
	if layoutMode == LAYOUT_COMPACT:
		return clampf(size.x / 1280.0, 0.86, 1.0)
	if size.x > 0.0 and size.x < 1100.0:
		return clampf(size.x / 1280.0, 0.72, 1.0)
	return 1.0

func scaledPx(basePx: float) -> int:
	return maxi(1, roundi(basePx * uiScale))

func isNativeOverlayActive() -> bool:
	if LevelManager.GameState != LevelManager.GameStatus.Playing:
		return true
	if LevelUI.instance != null and is_instance_valid(LevelUI.instance) and LevelUI.instance.visible:
		return true
	if Player.instance != null and is_instance_valid(Player.instance):
		var startNode: Node = Player.instance.get_node_or_null("StartPage")
		if startNode is CanvasLayer and (startNode as CanvasLayer).visible:
			return true
	return false

func updateLayout() -> void:
	var layoutMode: int = currentLayoutMode()
	var portrait: bool = layoutMode == LAYOUT_PORTRAIT
	var compact: bool = layoutMode == LAYOUT_COMPACT
	lastLayoutMode = layoutMode
	uiScale = computeUiScale(layoutMode)
	interfaceInset = (24.0 if portrait else (28.0 if compact else 36.0)) * uiScale
	var safeLeft: float = safeAreaInsets.x
	var safeTopInset: float = safeAreaInsets.y
	var safeRight: float = safeAreaInsets.z
	var safeBottom: float = safeAreaInsets.w
	frameMargin.add_theme_constant_override("margin_left", roundi(interfaceInset + safeLeft))
	frameMargin.add_theme_constant_override("margin_top", roundi(interfaceInset + safeTopInset))
	frameMargin.add_theme_constant_override("margin_right", roundi(interfaceInset + safeRight + pauseButtonReserveRight))
	frameMargin.add_theme_constant_override("margin_bottom", roundi(interfaceInset + safeBottom))

	headerStack.add_theme_constant_override("separation", scaledPx(7.0 if portrait else 9.0))
	headerTopRow.add_theme_constant_override("separation", scaledPx(12.0 if portrait else 20.0))
	titleLabel.add_theme_font_size_override("font_size", scaledPx(22.0 if portrait else (18.0 if compact else 20.0)))
	progressLabel.add_theme_font_size_override("font_size", scaledPx(30.0 if portrait else (24.0 if compact else 26.0)))
	collectionLabel.add_theme_font_size_override("font_size", scaledPx(19.0 if portrait else 14.0))
	creditLabel.add_theme_font_size_override("font_size", scaledPx(14.0 if portrait else 11.0))
	statusLabel.add_theme_font_size_override("font_size", scaledPx(15.0 if portrait else 11.0))
	chapterLabel.add_theme_font_size_override("font_size", scaledPx(18.0 if portrait else 13.0))
	timingLabel.add_theme_font_size_override("font_size", scaledPx(19.0 if portrait else 14.0))
	timingLabel.custom_minimum_size.y = (28.0 if portrait else 20.0) * uiScale
	controlsLabel.text = getControlHintText()
	controlsLabel.add_theme_font_size_override("font_size", scaledPx(16.0 if portrait else 12.0))
	creditLabel.visible = not portrait
	meter.custom_minimum_size.y = maxf(1.0, roundf((1.5 if portrait else 2.0) * uiScale))

	for label: Label in readoutLabels:
		label.add_theme_constant_override("shadow_outline_size", scaledPx(3.0))
		label.add_theme_constant_override("shadow_offset_y", scaledPx(1.0))

	var safeTop: float = safeTopInset + (22.0 if portrait else 24.0) * uiScale
	var rightClearance: float = safeRight + interfaceInset + pauseButtonReserveRight
	var leftClearance: float = safeLeft + interfaceInset
	var symmetricInset: float = maxf(leftClearance, rightClearance)

	chapterBanner.add_theme_font_size_override("font_size", scaledPx(20.0 if portrait else 15.0))
	chapterBanner.add_theme_constant_override("shadow_outline_size", scaledPx(3.0))
	chapterBanner.offset_left = leftClearance
	chapterBanner.offset_right = -rightClearance
	chapterBanner.offset_top = safeTop

	latencyToastLabel.add_theme_font_size_override("font_size", scaledPx(18.0 if portrait else 13.0))
	latencyToastLabel.add_theme_constant_override("shadow_outline_size", scaledPx(3.0))
	latencyToastLabel.offset_left = leftClearance
	latencyToastLabel.offset_right = -rightClearance
	latencyToastLabel.offset_top = safeTop

	introToastLabel.add_theme_font_size_override("font_size", scaledPx(20.0 if portrait else 13.0))
	introToastLabel.add_theme_constant_override("line_spacing", scaledPx(5.0 if portrait else 4.0))
	introToastLabel.add_theme_constant_override("shadow_outline_size", scaledPx(3.0))
	introToastLabel.offset_left = symmetricInset
	introToastLabel.offset_right = -symmetricInset
	introToastLabel.offset_top = safeTop

	autoBadgeLabel.add_theme_font_size_override("font_size", scaledPx(18.0 if portrait else 12.0))
	autoBadgeLabel.add_theme_constant_override("shadow_outline_size", scaledPx(3.0))
	autoBadgeLabel.offset_left = leftClearance
	autoBadgeLabel.offset_right = -rightClearance
	autoBadgeLabel.offset_top = safeTop

	var maxCardWidth: float = (354.0 if portrait else 540.0) * uiScale
	var availCardW: float = maxf(180.0, size.x - leftClearance - safeRight - interfaceInset)
	var cardWidth: float = minf(maxCardWidth, availCardW)
	modal.offset_left = -cardWidth * 0.5
	modal.offset_right = cardWidth * 0.5

	panelStyle.content_margin_left = (22.0 if portrait else 34.0) * uiScale
	panelStyle.content_margin_right = (22.0 if portrait else 34.0) * uiScale
	panelStyle.content_margin_top = (20.0 if portrait else 26.0) * uiScale
	panelStyle.content_margin_bottom = (22.0 if portrait else 28.0) * uiScale
	panelStyle.set_border_width_all(maxi(1, roundi(1.0 * uiScale)))
	panelStyle.shadow_size = scaledPx(16.0 if portrait else 20.0)
	panelStyle.shadow_offset = Vector2(0.0, 6.0 * uiScale)

	modalContent.add_theme_constant_override("separation", scaledPx(11.0 if portrait else 14.0))
	modalTopRule.custom_minimum_size.y = maxf(2.0, roundf(3.0 * uiScale))
	modalTitleRule.custom_minimum_size.y = maxf(1.0, roundf(1.0 * uiScale))
	modalButtonRule.custom_minimum_size.y = maxf(1.0, roundf(1.0 * uiScale))
	modalEyebrow.add_theme_font_size_override("font_size", scaledPx(15.0 if portrait else 11.0))
	modalTitle.add_theme_font_size_override("font_size", scaledPx(30.0))
	modalBody.add_theme_font_size_override("font_size", scaledPx(20.0 if portrait else 16.0))
	modalBody.add_theme_constant_override("line_spacing", scaledPx(5.0 if portrait else 6.0))

	buttonsBox.add_theme_constant_override("separation", scaledPx(10.0 if portrait else 12.0))
	var buttonHeight: float = (44.0 if portrait else 46.0) * uiScale
	playButton.custom_minimum_size = Vector2(0.0, buttonHeight)
	autoButton.custom_minimum_size = Vector2(0.0, buttonHeight)
	playButton.add_theme_font_size_override("font_size", scaledPx(20.0 if portrait else 15.0))
	autoButton.add_theme_font_size_override("font_size", scaledPx(20.0 if portrait else 15.0))

	centerModal()

func centerModal() -> void:
	if not is_instance_valid(modal):
		return
	var cardHeight: float = modal.get_combined_minimum_size().y
	modal.offset_top = -cardHeight * 0.5
	modal.offset_bottom = modal.offset_top + cardHeight

func makeLabel(value: String, fontSize: int, color: Color) -> Label:
	var result: Label = Label.new()
	result.text = value
	result.add_theme_font_size_override("font_size", fontSize)
	result.add_theme_color_override("font_color", color)
	result.add_theme_constant_override("shadow_offset_x", 0)
	result.add_theme_constant_override("shadow_offset_y", 1)
	result.add_theme_constant_override("shadow_outline_size", 3)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not is_instance_valid(modal):
		result.set_meta("baseFontColor", color)
		readoutLabels.append(result)
	return result

func makeModalLabel(value: String, fontSize: int, color: Color) -> Label:
	var result: Label = Label.new()
	result.text = value
	result.add_theme_font_size_override("font_size", fontSize)
	result.add_theme_color_override("font_color", color)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

func makePrimaryButton(value: String) -> Button:
	var result: Button = Button.new()
	result.text = value
	result.focus_mode = Control.FOCUS_NONE
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.custom_minimum_size = Vector2(0.0, 46.0)
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.add_theme_font_size_override("font_size", 15)
	for stateColor: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		result.add_theme_color_override(stateColor, PAPER_IVORY)
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = CRIMSON
	normal.border_color = CRIMSON
	normal.set_border_width_all(1)
	result.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = INK_BLACK
	hover.border_color = INK_BLACK
	result.add_theme_stylebox_override("hover", hover)
	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = CRIMSON_PRESSED
	pressed.border_color = CRIMSON_PRESSED
	result.add_theme_stylebox_override("pressed", pressed)
	return result

func makeButton(value: String, color: Color) -> Button:
	var result: Button = Button.new()
	result.text = value
	result.focus_mode = Control.FOCUS_NONE
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.custom_minimum_size = Vector2(0.0, 46.0)
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.add_theme_font_size_override("font_size", 15)
	result.add_theme_color_override("font_color", color)
	result.add_theme_color_override("font_hover_color", CRIMSON)
	result.add_theme_color_override("font_pressed_color", INK_BLACK)
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = PAPER_IVORY
	normal.border_color = INK_BLACK
	normal.set_border_width_all(1)
	result.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = PAPER_HOVER
	hover.border_color = CRIMSON
	result.add_theme_stylebox_override("hover", hover)
	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = PAPER_PRESSED
	pressed.border_color = INK_BLACK
	result.add_theme_stylebox_override("pressed", pressed)
	return result

func sampleBackdropLuminance() -> float:
	if not is_instance_valid(sceneCamera):
		sceneCamera = get_viewport().get_camera_3d()
	if not sceneCamera or not sceneCamera.environment:
		return 0.05
	var env: Environment = sceneCamera.environment
	var luma: float = env.background_color.get_luminance()
	if env.fog_enabled:
		luma = maxf(luma, env.fog_light_color.get_luminance())
	if env.background_mode == Environment.BG_SKY and env.sky and env.sky.sky_material:
		var mat: Material = env.sky.sky_material
		if mat is ProceduralSkyMaterial:
			var procSky: ProceduralSkyMaterial = mat as ProceduralSkyMaterial
			luma = maxf(luma, procSky.sky_top_color.get_luminance())
		elif mat is ShaderMaterial:
			var shaderSky: ShaderMaterial = mat as ShaderMaterial
			var zenithParam: Variant = shaderSky.get_shader_parameter("zenithColor")
			if zenithParam is Color:
				luma = maxf(luma, (zenithParam as Color).get_luminance())
	return luma

func applyForegroundPalette(useDark: bool) -> void:
	darkForeground = useDark
	var shadowColor: Color = Color(PAPER_IVORY.r, PAPER_IVORY.g, PAPER_IVORY.b, 0.68) if useDark else Color(INK_BLACK.r, INK_BLACK.g, INK_BLACK.b, 0.65)
	for label: Label in readoutLabels:
		var role: String = str(label.get_meta("role", "primary"))
		var target: Color = PAPER_IVORY
		if useDark:
			if role == "secondary":
				target = INK_BODY
			elif role == "muted":
				target = INK_MUTED
			else:
				target = INK_BLACK
		else:
			if role == "secondary":
				target = DARK_SCENE_SUBTEXT
			elif role == "muted":
				target = DARK_SCENE_MUTED
			else:
				target = PAPER_IVORY
		label.add_theme_color_override("font_color", target)
		label.add_theme_color_override("font_shadow_color", shadowColor)
	var whisperColor: Color = INK_BLACK if useDark else PAPER_IVORY
	chapterBanner.add_theme_color_override("font_color", whisperColor)
	chapterBanner.add_theme_color_override("font_shadow_color", shadowColor)
	latencyToastLabel.add_theme_color_override("font_color", CRIMSON if useDark else PAPER_IVORY)
	latencyToastLabel.add_theme_color_override("font_shadow_color", shadowColor)
	introToastLabel.add_theme_color_override("font_color", whisperColor)
	introToastLabel.add_theme_color_override("font_shadow_color", shadowColor)
	autoBadgeLabel.add_theme_color_override("font_color", CRIMSON if useDark else PAPER_IVORY)
	autoBadgeLabel.add_theme_color_override("font_shadow_color", shadowColor)

func setAutoPlayBadge(enabled: bool) -> void:
	autoPlayActive = enabled
	if not is_instance_valid(autoBadgeLabel):
		return
	var pausedNow: bool = get_tree() != null and get_tree().paused
	if isNativeOverlayActive() or pausedNow or not enabled:
		autoBadgeLabel.modulate.a = 0.0
		autoBadgeLabel.hide()
	else:
		autoBadgeLabel.text = "●  自动完成"
		autoBadgeLabel.modulate.a = 0.65
		autoBadgeLabel.visible = true

func _process(delta: float) -> void:
	var layoutMode: int = currentLayoutMode()
	var portrait: bool = layoutMode == LAYOUT_PORTRAIT
	if layoutMode != lastLayoutMode:
		updateLayout()

	var backdropLuma: float = sampleBackdropLuminance()
	var useDark: bool = backdropLuma > (0.42 if darkForeground else 0.48)
	if useDark != darkForeground:
		applyForegroundPalette(useDark)

	if is_instance_valid(modal) and modal.visible:
		modal.hide()
	if is_instance_valid(frameMargin) and frameMargin.visible:
		frameMargin.hide()
	if is_instance_valid(chapterBanner) and (chapterBanner.visible or chapterBanner.modulate.a > 0.0):
		chapterBanner.modulate.a = 0.0
		chapterBanner.hide()

	var safeTop: float = safeAreaInsets.y + (22.0 if portrait else 24.0) * uiScale
	if isNativeOverlayActive():
		if chapterTween and chapterTween.is_valid():
			chapterTween.kill()
		if is_instance_valid(chapterBanner) and chapterBanner.visible:
			chapterBanner.modulate.a = 0.0
			chapterBanner.hide()
		if is_instance_valid(latencyToastLabel) and latencyToastLabel.visible:
			latencyToastLabel.modulate.a = 0.0
			latencyToastLabel.hide()
		var levelUIOpen: bool = LevelUI.instance != null and is_instance_valid(LevelUI.instance) and LevelUI.instance.visible
		var startPageOpen: bool = false
		if Player.instance != null and is_instance_valid(Player.instance):
			var startNode: Node = Player.instance.get_node_or_null("StartPage")
			if startNode is CanvasLayer and (startNode as CanvasLayer).visible:
				startPageOpen = true
		var continueWhisper: bool = not levelUIOpen and not startPageOpen and is_instance_valid(timingLabel) and timingLabel.text.begins_with("点击")
		if is_instance_valid(introToastLabel):
			if continueWhisper:
				introToastLabel.offset_top = safeTop
				introToastLabel.text = timingLabel.text
				introToastLabel.modulate.a = 0.88
				introToastLabel.visible = true
			elif introToastLabel.visible:
				introToastLabel.modulate.a = 0.0
				introToastLabel.hide()
		if is_instance_valid(autoBadgeLabel) and autoBadgeLabel.visible:
			autoBadgeLabel.modulate.a = 0.0
			autoBadgeLabel.hide()
		latencyToastTimer = 0.0
		return

	var pausedWhisper: bool = get_tree() != null and get_tree().paused
	var introWhisper: bool = is_instance_valid(timingLabel) and (timingLabel.text.begins_with("MUSIC IN") or timingLabel.text.begins_with("EXECUTING") or timingLabel.text.begins_with("正在") or timingLabel.text.begins_with("LOADING") or timingLabel.text.begins_with("PREPARING") or timingLabel.text.begins_with("WARMING"))

	if is_instance_valid(autoBadgeLabel):
		if autoPlayActive and not pausedWhisper:
			autoBadgeLabel.text = "●  自动完成"
			autoBadgeLabel.modulate.a = 0.65
			autoBadgeLabel.visible = true
		elif autoBadgeLabel.visible:
			autoBadgeLabel.modulate.a = 0.0
			autoBadgeLabel.hide()

	if pausedWhisper:
		if is_instance_valid(introToastLabel) and introToastLabel.visible:
			introToastLabel.modulate.a = 0.0
			introToastLabel.hide()
	elif introWhisper:
		introToastLabel.offset_top = safeTop
		introToastLabel.text = timingLabel.text
		introToastLabel.modulate.a = 0.78
		introToastLabel.visible = true
	elif is_instance_valid(introToastLabel) and introToastLabel.visible:
		introToastLabel.modulate.a = 0.0
		introToastLabel.hide()

	if latencyToastTimer > 0.0:
		latencyToastTimer = maxf(0.0, latencyToastTimer - delta)
		latencyToastLabel.offset_top = safeTop + (24.0 * uiScale if (autoPlayActive and not pausedWhisper) else 0.0)
		latencyToastLabel.modulate.a = clampf(latencyToastTimer / 0.35, 0.0, 0.90)
		latencyToastLabel.visible = latencyToastLabel.modulate.a > 0.003
	elif is_instance_valid(latencyToastLabel) and latencyToastLabel.visible:
		latencyToastLabel.modulate.a = 0.0
		latencyToastLabel.hide()

func updateReadout(progress: float, chapter: String, automatic: bool, offset: int, nextCue: float) -> void:
	autoPlayActive = automatic
	var clampedProgress: float = clampf(progress, 0.0, 1.0)
	var percent: int = clampi(roundi(clampedProgress * 100.0), 0, 100)
	progressLabel.text = "%d%%" % percent
	meter.value = clampedProgress * 100.0
	chapterLabel.text = chapter
	statusLabel.text = "AUTO" if automatic else "MANUAL"
	if offset != 0:
		statusLabel.text += "  %+d ms" % offset

	if not offsetInitialized:
		offsetInitialized = true
		lastOffsetMs = offset
	elif offset != lastOffsetMs:
		lastOffsetMs = offset
		if not isNativeOverlayActive():
			latencyToastLabel.text = "AUDIO OFFSET  %+d ms" % offset
			latencyToastTimer = LATENCY_TOAST_SECONDS
			latencyToastLabel.visible = true

	cueTime = nextCue

func updateVocalMeter(strength: float) -> void:
	vocalStrength = clampf(strength, 0.0, 1.0)

func showChapter(value: String) -> void:
	if chapterTween and chapterTween.is_valid():
		chapterTween.kill()
	if is_instance_valid(chapterBanner):
		chapterBanner.text = value
		chapterBanner.modulate.a = 0.0
		chapterBanner.hide()

func showMessage(heading: String, body: String, primary: String = "重试 / RETRY", secondary: String = "演示 / AUTO") -> void:
	modalTitle.text = heading
	modalBody.text = body
	playButton.text = primary
	var resolvedSecondary: String = secondary
	if primary == secondary and primary == "RESUME":
		resolvedSecondary = "重试 / RETRY"
	autoButton.text = resolvedSecondary
	modal.hide()
	frameMargin.hide()

func updateCollectibles(diamonds: int, crowns: int) -> void:
	var clampedCrowns: int = clampi(crowns, 0, 3)
	collectionLabel.text = "◇ %02d / 10    %s" % [maxi(0, diamonds), "♛".repeat(clampedCrowns) + "·".repeat(maxi(0, 3 - clampedCrowns))]
