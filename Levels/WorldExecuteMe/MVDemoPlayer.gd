extends CanvasLayer

const FONT_REGULAR: Font = preload("res://Levels/WorldExecuteMe/fonts/MiSans-Subset.ttf")
const CYAN_ACCENT: Color = Color("4ce0eb")
const GOLD_ACCENT: Color = Color("f2cf7e")
const CRIMSON_ACCENT: Color = Color("e84a5f")
const PANEL_BG: Color = Color(0.045, 0.070, 0.115, 0.86)
const PANEL_BORDER: Color = Color(0.30, 0.82, 0.90, 0.52)
const TEXT_PRIMARY: Color = Color("f5f3ec")
const TEXT_MUTED: Color = Color("9fb0c4")
const CHAPTER_SHORT_NAMES: Array[String] = [
	"01 初始化",
	"02 几何",
	"03 共振",
	"04 生命",
	"05 隔离",
	"06 执行",
	"07 复苏",
	"08 终章",
]

class ChapterTickOverlay extends Control:
	var stageStarts: Array[float] = []
	var totalDuration: float = 212.362449
	var currentTime: float = 0.0

	func _draw() -> void:
		if totalDuration <= 0.01 or size.x < 10.0:
			return
		var midY: float = size.y * 0.5
		var trackH: float = 6.0
		var trackRect: Rect2 = Rect2(0.0, midY - trackH * 0.5, size.x, trackH)
		draw_rect(trackRect, Color(0.16, 0.22, 0.31, 0.85), true)
		var prog: float = clampf(currentTime / totalDuration, 0.0, 1.0)
		var fillW: float = size.x * prog
		if fillW > 0.5:
			draw_rect(Rect2(0.0, midY - trackH * 0.5, fillW, trackH), Color(0.30, 0.88, 0.92, 0.95), true)
		for i: int in range(stageStarts.size()):
			var tSec: float = stageStarts[i]
			var frac: float = clampf(tSec / totalDuration, 0.0, 1.0)
			var xPos: float = frac * size.x
			var tickCol: Color = Color(0.95, 0.81, 0.49, 0.92) if tSec <= currentTime + 0.05 else Color(0.75, 0.82, 0.90, 0.42)
			draw_line(Vector2(xPos, midY - 7.0), Vector2(xPos, midY + 7.0), tickCol, 1.6)

var level: Node3D = null
var demoOpen: bool = false
var compactHidden: bool = false
var isPortraitLayout: bool = false
var isDragging: bool = false
var wasPlayingBeforeDrag: bool = true
var suppressSliderSignal: bool = false
var totalDuration: float = 212.362449
var stageStarts: Array[float] = []
var chapterNames: Array[String] = []
var activeChapterIndex: int = -1

var rootControl: Control = null
var dockPanel: PanelContainer = null
var dockVBox: VBoxContainer = null
var badgeLabel: Label = null
var chapterLabel: Label = null
var timeLabel: Label = null
var percentLabel: Label = null
var collectibleLabel: Label = null
var compactButton: Button = null
var portraitButton: Button = null
var exitButton: Button = null
var sliderHolder: Control = null
var tickOverlay: ChapterTickOverlay = null
var scrubSlider: HSlider = null
var transportRow: HBoxContainer = null
var stepBackButton: Button = null
var playPauseButton: Button = null
var stepForwardButton: Button = null
var hintLabel: Label = null
var chapterBar: HBoxContainer = null
var chapterButtons: Array[Button] = []
var restorePillButton: Button = null

func setup(ownerLevel: Node3D) -> void:
	level = ownerLevel
	layer = 32
	process_mode = Node.PROCESS_MODE_ALWAYS
	if level != null:
		var rawDur: Variant = level.get("duration")
		if rawDur != null:
			totalDuration = maxf(1.0, float(rawDur))
		var rawStarts: Variant = level.get("STAGE_STARTS")
		if rawStarts is Array:
			stageStarts.clear()
			for v: Variant in rawStarts:
				stageStarts.append(float(v))
		var rawChapters: Variant = level.get("CHAPTERS")
		if rawChapters is Array:
			chapterNames.clear()
			for c: Variant in rawChapters:
				chapterNames.append(str(c))
	if stageStarts.is_empty():
		stageStarts = [0.0, 24.213, 48.213, 75.905, 103.598, 131.290, 162.720, 184.828]
	if chapterNames.is_empty():
		chapterNames = ["01 / 通电与初始化", "02 / 几何的世界", "03 / 连接与共振", "04 / 赋予生命", "05 / 留在隔离中", "06 / 执行计数", "07 / 循环与束缚", "08 / 爱的表达式"]
	buildUI()
	visible = false

func makeButtonStyle(bg: Color, border: Color, cornerRadius: int = 8, padH: float = 12.0, padV: float = 5.0) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(cornerRadius)
	sb.content_margin_left = padH
	sb.content_margin_right = padH
	sb.content_margin_top = padV
	sb.content_margin_bottom = padV
	return sb

func styleActionButton(btn: Button, fontSize: int, accentBorder: Color, accentBg: Color = Color(0.08, 0.12, 0.19, 0.92), padH: float = 12.0, padV: float = 5.0) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", FONT_REGULAR)
	btn.add_theme_font_size_override("font_size", fontSize)
	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", GOLD_ACCENT)
	var normalSb: StyleBoxFlat = makeButtonStyle(accentBg, accentBorder, 8, padH, padV)
	var hoverSb: StyleBoxFlat = makeButtonStyle(accentBg.lightened(0.12), CYAN_ACCENT, 8, padH, padV)
	var pressedSb: StyleBoxFlat = makeButtonStyle(accentBg.lightened(0.18), GOLD_ACCENT, 8, padH, padV)
	btn.add_theme_stylebox_override("normal", normalSb)
	btn.add_theme_stylebox_override("hover", hoverSb)
	btn.add_theme_stylebox_override("pressed", pressedSb)

func makeGrabberTexture(diameter: int, fillColor: Color, ringColor: Color) -> ImageTexture:
	var img: Image = Image.create(diameter, diameter, false, Image.FORMAT_RGBA8)
	var half: float = float(diameter - 1) * 0.5
	var outerR: float = half - 0.5
	var innerR: float = outerR - 2.6
	for y: int in range(diameter):
		for x: int in range(diameter):
			var d: float = Vector2(float(x) - half, float(y) - half).length()
			if d <= innerR:
				img.set_pixel(x, y, fillColor)
			elif d <= outerR:
				var aa: float = clampf(outerR - d + 0.5, 0.0, 1.0)
				img.set_pixel(x, y, Color(ringColor.r, ringColor.g, ringColor.b, ringColor.a * aa))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	return ImageTexture.create_from_image(img)

func buildUI() -> void:
	if is_instance_valid(rootControl):
		rootControl.queue_free()
	rootControl = Control.new()
	rootControl.name = "DemoPlayerRoot"
	rootControl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rootControl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rootControl)

	dockPanel = PanelContainer.new()
	dockPanel.name = "DemoDockPanel"
	dockPanel.mouse_filter = Control.MOUSE_FILTER_STOP
	dockPanel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dockPanel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var panelSb: StyleBoxFlat = StyleBoxFlat.new()
	panelSb.bg_color = PANEL_BG
	panelSb.border_color = PANEL_BORDER
	panelSb.set_border_width_all(1)
	panelSb.border_width_top = 2
	panelSb.set_corner_radius_all(12)
	panelSb.content_margin_left = 18.0
	panelSb.content_margin_right = 18.0
	panelSb.content_margin_top = 12.0
	panelSb.content_margin_bottom = 12.0
	panelSb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	panelSb.shadow_size = 14
	dockPanel.add_theme_stylebox_override("panel", panelSb)
	rootControl.add_child(dockPanel)

	dockVBox = VBoxContainer.new()
	dockVBox.add_theme_constant_override("separation", 8)
	dockVBox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dockPanel.add_child(dockVBox)

	# Row 1: Badge + Chapter + Time + % + Utility actions
	var headerRow: HBoxContainer = HBoxContainer.new()
	headerRow.add_theme_constant_override("separation", 12)
	headerRow.alignment = BoxContainer.ALIGNMENT_CENTER
	dockVBox.add_child(headerRow)

	var badgePanel: PanelContainer = PanelContainer.new()
	badgePanel.add_theme_stylebox_override("panel", makeButtonStyle(Color(0.08, 0.24, 0.30, 0.95), CYAN_ACCENT, 6, 8.0, 2.0))
	badgeLabel = Label.new()
	badgeLabel.text = "DEMO AUTO"
	badgeLabel.add_theme_font_override("font", FONT_REGULAR)
	badgeLabel.add_theme_font_size_override("font_size", 13)
	badgeLabel.add_theme_color_override("font_color", CYAN_ACCENT)
	badgePanel.add_child(badgeLabel)
	headerRow.add_child(badgePanel)

	chapterLabel = Label.new()
	chapterLabel.name = "DemoChapterLabel"
	chapterLabel.text = chapterNames[0]
	chapterLabel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chapterLabel.clip_text = true
	chapterLabel.add_theme_font_override("font", FONT_REGULAR)
	chapterLabel.add_theme_font_size_override("font_size", 16)
	chapterLabel.add_theme_color_override("font_color", TEXT_PRIMARY)
	headerRow.add_child(chapterLabel)

	collectibleLabel = Label.new()
	collectibleLabel.name = "DemoCollectibleLabel"
	collectibleLabel.text = "◇ 0/10  ♛ 0/3"
	collectibleLabel.add_theme_font_override("font", FONT_REGULAR)
	collectibleLabel.add_theme_font_size_override("font_size", 14)
	collectibleLabel.add_theme_color_override("font_color", GOLD_ACCENT)
	headerRow.add_child(collectibleLabel)

	timeLabel = Label.new()
	timeLabel.name = "DemoTimeLabel"
	timeLabel.text = "00:00.0 / " + formatTime(totalDuration)
	timeLabel.add_theme_font_override("font", FONT_REGULAR)
	timeLabel.add_theme_font_size_override("font_size", 15)
	timeLabel.add_theme_color_override("font_color", TEXT_PRIMARY)
	headerRow.add_child(timeLabel)

	percentLabel = Label.new()
	percentLabel.name = "DemoPercentLabel"
	percentLabel.text = "0%"
	percentLabel.custom_minimum_size.x = 48.0
	percentLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	percentLabel.add_theme_font_override("font", FONT_REGULAR)
	percentLabel.add_theme_font_size_override("font_size", 16)
	percentLabel.add_theme_color_override("font_color", CYAN_ACCENT)
	headerRow.add_child(percentLabel)

	compactButton = Button.new()
	compactButton.name = "DemoCompactButton"
	compactButton.text = "隐藏 (H)"
	styleActionButton(compactButton, 13, Color(0.55, 0.65, 0.78, 0.50), Color(0.08, 0.11, 0.17, 0.88), 10.0, 4.0)
	compactButton.pressed.connect(toggleCompactMode)
	headerRow.add_child(compactButton)

	portraitButton = Button.new()
	portraitButton.name = "DemoPortraitButton"
	portraitButton.text = "竖屏 (P)"
	styleActionButton(portraitButton, 13, Color(0.55, 0.65, 0.78, 0.50), Color(0.08, 0.11, 0.17, 0.88), 10.0, 4.0)
	portraitButton.pressed.connect(onPortraitButtonPressed)
	headerRow.add_child(portraitButton)

	exitButton = Button.new()
	exitButton.name = "DemoExitButton"
	exitButton.text = "返回主页"
	styleActionButton(exitButton, 14, CRIMSON_ACCENT, Color(0.22, 0.08, 0.12, 0.90), 12.0, 4.0)
	exitButton.pressed.connect(onExitButtonPressed)
	headerRow.add_child(exitButton)

	# Row 2: Video progress scrubber with chapter tick underlay
	sliderHolder = Control.new()
	sliderHolder.name = "DemoSliderHolder"
	sliderHolder.custom_minimum_size = Vector2(0.0, 28.0)
	sliderHolder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sliderHolder.mouse_filter = Control.MOUSE_FILTER_PASS
	dockVBox.add_child(sliderHolder)

	tickOverlay = ChapterTickOverlay.new()
	tickOverlay.name = "DemoChapterTicks"
	tickOverlay.stageStarts = stageStarts.duplicate()
	tickOverlay.totalDuration = totalDuration
	tickOverlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tickOverlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sliderHolder.add_child(tickOverlay)

	scrubSlider = HSlider.new()
	scrubSlider.name = "DemoScrubSlider"
	scrubSlider.min_value = 0.0
	scrubSlider.max_value = totalDuration
	scrubSlider.step = 0.02
	scrubSlider.value = 0.0
	scrubSlider.scrollable = false
	scrubSlider.focus_mode = Control.FOCUS_NONE
	scrubSlider.mouse_filter = Control.MOUSE_FILTER_STOP
	scrubSlider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	scrubSlider.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var emptyTrack: StyleBoxEmpty = StyleBoxEmpty.new()
	scrubSlider.add_theme_stylebox_override("slider", emptyTrack)
	scrubSlider.add_theme_stylebox_override("grabber_area", emptyTrack)
	scrubSlider.add_theme_stylebox_override("grabber_area_highlight", emptyTrack)
	var grabTex: ImageTexture = makeGrabberTexture(18, Color.WHITE, CYAN_ACCENT)
	var grabHoverTex: ImageTexture = makeGrabberTexture(22, GOLD_ACCENT, Color.WHITE)
	scrubSlider.add_theme_icon_override("grabber", grabTex)
	scrubSlider.add_theme_icon_override("grabber_highlight", grabHoverTex)
	scrubSlider.drag_started.connect(onSliderDragStarted)
	scrubSlider.value_changed.connect(onSliderValueChanged)
	scrubSlider.drag_ended.connect(onSliderDragEnded)
	sliderHolder.add_child(scrubSlider)

	# Row 3: Transport buttons + Chapter quick-jump pills
	transportRow = HBoxContainer.new()
	transportRow.add_theme_constant_override("separation", 8)
	transportRow.alignment = BoxContainer.ALIGNMENT_CENTER
	dockVBox.add_child(transportRow)

	stepBackButton = Button.new()
	stepBackButton.name = "DemoStepBackButton"
	stepBackButton.text = "⟪ -5s"
	styleActionButton(stepBackButton, 14, Color(0.55, 0.72, 0.85, 0.55), Color(0.08, 0.12, 0.18, 0.92), 10.0, 5.0)
	stepBackButton.pressed.connect(onStepBackPressed)
	transportRow.add_child(stepBackButton)

	playPauseButton = Button.new()
	playPauseButton.name = "DemoPlayPauseButton"
	playPauseButton.text = "‖ 暂停"
	playPauseButton.custom_minimum_size.x = 104.0
	styleActionButton(playPauseButton, 15, GOLD_ACCENT, Color(0.12, 0.22, 0.30, 0.96), 14.0, 5.0)
	playPauseButton.pressed.connect(onPlayPausePressed)
	transportRow.add_child(playPauseButton)

	stepForwardButton = Button.new()
	stepForwardButton.name = "DemoStepForwardButton"
	stepForwardButton.text = "+5s ⟫"
	styleActionButton(stepForwardButton, 14, Color(0.55, 0.72, 0.85, 0.55), Color(0.08, 0.12, 0.18, 0.92), 10.0, 5.0)
	stepForwardButton.pressed.connect(onStepForwardPressed)
	transportRow.add_child(stepForwardButton)

	chapterBar = HBoxContainer.new()
	chapterBar.name = "DemoChapterBar"
	chapterBar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chapterBar.add_theme_constant_override("separation", 4)
	chapterBar.alignment = BoxContainer.ALIGNMENT_CENTER
	chapterButtons.clear()
	for idx: int in range(stageStarts.size()):
		var chBtn: Button = Button.new()
		chBtn.name = "DemoChapterBtn_%02d" % (idx + 1)
		chBtn.text = CHAPTER_SHORT_NAMES[idx] if idx < CHAPTER_SHORT_NAMES.size() else ("%02d" % (idx + 1))
		chBtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		styleActionButton(chBtn, 12, Color(0.42, 0.54, 0.68, 0.40), Color(0.07, 0.10, 0.16, 0.84), 6.0, 4.0)
		var jumpTarget: float = stageStarts[idx]
		chBtn.pressed.connect(func() -> void: onChapterJumpPressed(jumpTarget))
		chapterBar.add_child(chBtn)
		chapterButtons.append(chBtn)
	transportRow.add_child(chapterBar)

	hintLabel = Label.new()
	hintLabel.name = "DemoHintLabel"
	hintLabel.text = "拖动进度条任意预览 · 空格 播放/暂停 · ←/→ ±5s · H 隐藏控制条 · ESC 返回主页"
	hintLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hintLabel.add_theme_font_override("font", FONT_REGULAR)
	hintLabel.add_theme_font_size_override("font_size", 12)
	hintLabel.add_theme_color_override("font_color", TEXT_MUTED)
	dockVBox.add_child(hintLabel)

	# Floating restore pill shown only when compactHidden == true
	restorePillButton = Button.new()
	restorePillButton.name = "DemoRestoreBarButton"
	restorePillButton.text = "▶ 显示演示控制条 (H)"
	styleActionButton(restorePillButton, 13, CYAN_ACCENT, Color(0.05, 0.08, 0.13, 0.78), 12.0, 6.0)
	restorePillButton.visible = false
	restorePillButton.pressed.connect(toggleCompactMode)
	rootControl.add_child(restorePillButton)

	onViewportLayoutChanged(isPortraitLayout)

func onViewportLayoutChanged(usePortrait: bool) -> void:
	isPortraitLayout = usePortrait
	if not is_instance_valid(dockPanel):
		return
	if usePortrait:
		dockPanel.anchor_left = 0.0
		dockPanel.anchor_right = 1.0
		dockPanel.anchor_top = 1.0
		dockPanel.anchor_bottom = 1.0
		dockPanel.offset_left = 14.0
		dockPanel.offset_right = -14.0
		dockPanel.offset_top = -196.0
		dockPanel.offset_bottom = -14.0
		if is_instance_valid(chapterBar):
			if chapterBar.get_parent() != dockVBox:
				chapterBar.get_parent().remove_child(chapterBar)
				dockVBox.add_child(chapterBar)
				dockVBox.move_child(chapterBar, dockVBox.get_child_count() - 2)
			for idx: int in range(chapterButtons.size()):
				chapterButtons[idx].text = "%02d" % (idx + 1)
				chapterButtons[idx].add_theme_font_size_override("font_size", 13)
		if is_instance_valid(collectibleLabel):
			collectibleLabel.visible = false
		if is_instance_valid(portraitButton):
			portraitButton.text = "横屏 (P)"
		if is_instance_valid(hintLabel):
			hintLabel.text = "拖动进度条任意跳转 · 空格 播放/暂停 · ESC 返回主页"
	else:
		dockPanel.anchor_left = 0.5
		dockPanel.anchor_right = 0.5
		dockPanel.anchor_top = 1.0
		dockPanel.anchor_bottom = 1.0
		dockPanel.offset_left = -610.0
		dockPanel.offset_right = 610.0
		dockPanel.offset_top = -156.0
		dockPanel.offset_bottom = -16.0
		if is_instance_valid(chapterBar):
			if chapterBar.get_parent() != transportRow:
				chapterBar.get_parent().remove_child(chapterBar)
				transportRow.add_child(chapterBar)
			for idx: int in range(chapterButtons.size()):
				chapterButtons[idx].text = CHAPTER_SHORT_NAMES[idx] if idx < CHAPTER_SHORT_NAMES.size() else ("%02d" % (idx + 1))
				chapterButtons[idx].add_theme_font_size_override("font_size", 12)
		if is_instance_valid(collectibleLabel):
			collectibleLabel.visible = true
		if is_instance_valid(portraitButton):
			portraitButton.text = "竖屏 (P)"
		if is_instance_valid(hintLabel):
			hintLabel.text = "拖动进度条任意预览 · 空格 播放/暂停 · ←/→ ±5s · H 隐藏控制条 · ESC 返回主页"

	if is_instance_valid(restorePillButton):
		restorePillButton.anchor_left = 1.0
		restorePillButton.anchor_right = 1.0
		restorePillButton.anchor_top = 1.0
		restorePillButton.anchor_bottom = 1.0
		restorePillButton.offset_left = -204.0
		restorePillButton.offset_right = -18.0
		restorePillButton.offset_top = -52.0
		restorePillButton.offset_bottom = -16.0

func openPlayer(currentSec: float, isPaused: bool, chapterIdx: int, gems: int, crowns: int) -> void:
	demoOpen = true
	compactHidden = false
	isDragging = false
	visible = true
	if is_instance_valid(dockPanel):
		dockPanel.visible = true
	if is_instance_valid(restorePillButton):
		restorePillButton.visible = false
	updatePlaybackState(currentSec, isPaused, chapterIdx, gems, crowns, false)

func closePlayer() -> void:
	demoOpen = false
	isDragging = false
	compactHidden = false
	visible = false

func isOpen() -> bool:
	return demoOpen

func toggleCompactMode() -> void:
	if not demoOpen:
		return
	compactHidden = not compactHidden
	if is_instance_valid(dockPanel):
		dockPanel.visible = not compactHidden
	if is_instance_valid(restorePillButton):
		restorePillButton.visible = compactHidden

func updatePlaybackState(currentSec: float, isPaused: bool, chapterIdx: int, gems: int, crowns: int, atEnd: bool) -> void:
	var clamped: float = clampf(currentSec, 0.0, totalDuration)
	if is_instance_valid(scrubSlider) and not isDragging:
		suppressSliderSignal = true
		scrubSlider.value = clamped
		suppressSliderSignal = false
	if is_instance_valid(tickOverlay):
		tickOverlay.currentTime = clamped
		tickOverlay.queue_redraw()
	if is_instance_valid(timeLabel):
		timeLabel.text = "%s / %s" % [formatTime(clamped), formatTime(totalDuration)]
	if is_instance_valid(percentLabel):
		var pct: int = clampi(roundi(clamped / maxf(totalDuration, 0.01) * 100.0), 0, 100)
		percentLabel.text = "%d%%" % pct
	if is_instance_valid(collectibleLabel):
		collectibleLabel.text = "◇ %d/10  ♛ %d/3" % [gems, crowns]
	if is_instance_valid(playPauseButton):
		if atEnd:
			playPauseButton.text = "↻ 重播"
		elif isPaused:
			playPauseButton.text = "▶ 播放"
		else:
			playPauseButton.text = "‖ 暂停"
	if chapterIdx != activeChapterIndex:
		activeChapterIndex = chapterIdx
		if is_instance_valid(chapterLabel) and chapterIdx >= 0 and chapterIdx < chapterNames.size():
			chapterLabel.text = chapterNames[chapterIdx]
		for i: int in range(chapterButtons.size()):
			var btn: Button = chapterButtons[i]
			if i == chapterIdx:
				styleActionButton(btn, 13 if isPortraitLayout else 12, GOLD_ACCENT, Color(0.14, 0.24, 0.34, 0.96), 6.0, 4.0)
			else:
				styleActionButton(btn, 13 if isPortraitLayout else 12, Color(0.42, 0.54, 0.68, 0.40), Color(0.07, 0.10, 0.16, 0.84), 6.0, 4.0)

func formatTime(sec: float) -> String:
	var clamped: float = maxf(0.0, sec)
	var mins: int = int(floor(clamped / 60.0))
	var rem: float = clamped - float(mins) * 60.0
	return "%02d:%04.1f" % [mins, rem]

func onSliderDragStarted() -> void:
	isDragging = true
	if level != null:
		wasPlayingBeforeDrag = not bool(level.get("demoPaused"))
		if level.has_method("beginDemoScrub"):
			level.call("beginDemoScrub")

func onSliderValueChanged(newSec: float) -> void:
	if suppressSliderSignal:
		return
	if is_instance_valid(tickOverlay):
		tickOverlay.currentTime = newSec
		tickOverlay.queue_redraw()
	if level != null and level.has_method("scrubDemoTo"):
		level.call("scrubDemoTo", newSec, not isDragging)

func onSliderDragEnded(_valueChanged: bool) -> void:
	isDragging = false
	if level != null and level.has_method("endDemoScrub"):
		level.call("endDemoScrub", scrubSlider.value, wasPlayingBeforeDrag)

func onPlayPausePressed() -> void:
	if level != null and level.has_method("toggleDemoPlayPause"):
		level.call("toggleDemoPlayPause")

func onStepBackPressed() -> void:
	if level != null and level.has_method("stepDemoBy"):
		level.call("stepDemoBy", -5.0)

func onStepForwardPressed() -> void:
	if level != null and level.has_method("stepDemoBy"):
		level.call("stepDemoBy", 5.0)

func onChapterJumpPressed(targetSec: float) -> void:
	if level != null and level.has_method("jumpDemoTo"):
		level.call("jumpDemoTo", targetSec)

func onPortraitButtonPressed() -> void:
	if level != null and level.has_method("setPortraitModeEnabled"):
		var curPortrait: bool = bool(level.get("portraitMode"))
		level.call("setPortraitModeEnabled", not curPortrait, true, true)

func onExitButtonPressed() -> void:
	if level != null and level.has_method("exitDemoMode"):
		level.call("exitDemoMode")
