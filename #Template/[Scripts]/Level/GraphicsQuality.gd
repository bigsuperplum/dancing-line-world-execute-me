class_name GraphicsQuality
extends RefCounted

## Runtime graphics settings shared by StartPage, ActiveByQuality, and gameplay triggers.
const SETTINGS_PATH: String = "user://settings.cfg"
const SECTION: String = "graphics"
const QUALITY_LABELS: Array[String] = ["低", "中", "高", "极高"]
const ANTIALIASING_LABELS: Array[String] = ["Off", "x2", "x4", "x8"]

## 0: 低 (Low), 1: 中 (Medium), 2: 高 (High), 3: 极高 (Ultra)
static var qualityLevel: int = 2
static var antiAliasLevel: int = 0
static var shadowsEnabled: bool = true
static var postProcessEnabled: bool = true

static var shadowDefaults: Dictionary[int, bool] = {}
static var postProcessDefaults: Dictionary[int, Dictionary] = {}
static var _cachedLightsSceneId: int = 0
static var _cachedLights: Array[Light3D] = []
static var _lastShadowAtlasSize: int = -1
static var _lastShadowAtlas16Bit: bool = true
static var _pendingSaveGen: int = 0

static func setLevel(value: int) -> void:
	qualityLevel = clampi(value, 0, 3)

static func qualityLevelFromValue(value: Variant) -> int:
	if value is String:
		var labelIndex: int = QUALITY_LABELS.find(value)
		if labelIndex >= 0:
			return labelIndex
	return clampi(int(value), 0, 3)

static func antialiasingLevelFromValue(value: Variant) -> int:
	if value is String:
		var labelIndex: int = ANTIALIASING_LABELS.find(value)
		if labelIndex >= 0:
			return labelIndex
	return clampi(int(value), 0, 3)

static func getQualityLabel() -> String:
	return QUALITY_LABELS[qualityLevel]

static func getAntialiasingLabel() -> String:
	return ANTIALIASING_LABELS[antiAliasLevel]

static func loadSettings() -> Dictionary:
	var config: ConfigFile = ConfigFile.new()
	config.load(SETTINGS_PATH)
	qualityLevel = clampi(int(config.get_value(SECTION, "quality_level", 2)), 0, 3)
	antiAliasLevel = clampi(int(config.get_value(SECTION, "antialiasing_level", 0)), 0, 3)
	shadowsEnabled = bool(config.get_value(SECTION, "shadows_enabled", true))
	postProcessEnabled = bool(config.get_value(SECTION, "post_process_enabled", true))
	return {
		"quality_level": qualityLevel,
		"antialiasing_level": antiAliasLevel,
		"shadows_enabled": shadowsEnabled,
		"post_process_enabled": postProcessEnabled,
	}

static func saveSettings() -> void:
	_pendingSaveGen += 1
	var gen: int = _pendingSaveGen
	var mainLoop: MainLoop = Engine.get_main_loop()
	if mainLoop is SceneTree and DisplayServer.get_name() != "headless":
		var tree: SceneTree = mainLoop as SceneTree
		var timer: SceneTreeTimer = tree.create_timer(0.35, true)
		if timer != null:
			timer.timeout.connect(_flushSaveSettings.bind(gen))
			return
	_flushSaveSettings(gen)

static func _flushSaveSettings(gen: int) -> void:
	if gen != _pendingSaveGen:
		return
	var config: ConfigFile = ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value(SECTION, "quality_level", qualityLevel)
	config.set_value(SECTION, "antialiasing_level", antiAliasLevel)
	config.set_value(SECTION, "shadows_enabled", shadowsEnabled)
	config.set_value(SECTION, "post_process_enabled", postProcessEnabled)
	var error: Error = config.save(SETTINGS_PATH)
	if error != OK:
		push_error("GraphicsQuality.gd: failed to save settings (%s)" % error_string(error))

static func applyToScene(viewport: Viewport, sceneTree: SceneTree, environment: Environment) -> void:
	applyAntialiasing(viewport)
	applyShadows(sceneTree)
	applyPostProcess(environment)
	if not OS.has_feature("web"):
		applyRenderingQuality()
	if sceneTree:
		sceneTree.call_group("active_by_quality", "applyQuality", qualityLevel)

static func applyAntialiasing(viewport: Viewport) -> void:
	if not viewport:
		return
	var targetMsaa: Viewport.MSAA = Viewport.MSAA_DISABLED
	match antiAliasLevel:
		0:
			targetMsaa = Viewport.MSAA_DISABLED
		1:
			targetMsaa = Viewport.MSAA_2X
		2:
			targetMsaa = Viewport.MSAA_4X
		_:
			targetMsaa = Viewport.MSAA_8X
	if viewport.msaa_3d != targetMsaa:
		viewport.msaa_3d = targetMsaa

static func applyShadowAtlasSize(targetSize: int, is16Bits: bool = true) -> void:
	if _lastShadowAtlasSize == targetSize and _lastShadowAtlas16Bit == is16Bits:
		return
	_lastShadowAtlasSize = targetSize
	_lastShadowAtlas16Bit = is16Bits
	RenderingServer.directional_shadow_atlas_set_size(targetSize, is16Bits)

static func applyRenderingQuality() -> void:
	# 根据画质档位调节阴影贴图分辨率
	match qualityLevel:
		0:
			applyShadowAtlasSize(1024, true)
		1:
			applyShadowAtlasSize(2048, true)
		2:
			applyShadowAtlasSize(4096, true)
		_:
			applyShadowAtlasSize(4096, true)

static func applyShadows(sceneTree: SceneTree) -> void:
	if not sceneTree:
		return
	var root: Node = sceneTree.current_scene
	if not root:
		return
	var sceneId: int = root.get_instance_id()
	if _cachedLightsSceneId != sceneId or _cachedLights.is_empty():
		_cachedLightsSceneId = sceneId
		_cachedLights.clear()
		var lightNodes: Array[Node] = root.find_children("*", "Light3D", true, false)
		for node: Node in lightNodes:
			var foundLight: Light3D = node as Light3D
			if foundLight != null:
				_cachedLights.append(foundLight)
	for light: Light3D in _cachedLights:
		if not is_instance_valid(light):
			continue
		var instanceId: int = light.get_instance_id()
		if not shadowDefaults.has(instanceId):
			shadowDefaults[instanceId] = light.shadow_enabled
		var targetEnabled: bool = bool(shadowDefaults[instanceId]) if shadowsEnabled else false
		if light.shadow_enabled != targetEnabled:
			light.shadow_enabled = targetEnabled

static func applyPostProcess(environment: Environment) -> void:
	if not environment:
		return
	var instanceId: int = environment.get_instance_id()
	if not postProcessDefaults.has(instanceId):
		var defaults: Dictionary = {}
		for propertyName: StringName in _get_post_process_properties(environment):
			defaults[propertyName] = environment.get(propertyName)
		postProcessDefaults[instanceId] = defaults
	var savedDefaults: Dictionary = postProcessDefaults[instanceId]
	for propertyName: StringName in savedDefaults:
		var targetVal: Variant = savedDefaults[propertyName] if postProcessEnabled else false
		if environment.get(propertyName) != targetVal:
			environment.set(propertyName, targetVal)

static func _get_post_process_properties(environment: Environment) -> Array[StringName]:
	var supported: Array[StringName] = []
	var candidates: Array[StringName] = [
		&"glow_enabled",
		&"ssao_enabled",
		&"ssil_enabled",
		&"adjustment_enabled",
	]
	var available: Dictionary[StringName, bool] = {}
	for propertyData: Dictionary in environment.get_property_list():
		available[StringName(propertyData.get("name", ""))] = true
	for propertyName: StringName in candidates:
		if available.has(propertyName):
			supported.append(propertyName)
	return supported

# ========== 兼容旧别名 ==========
static func set_level(value: int) -> void: setLevel(value)
static func quality_level_from_value(value: Variant) -> int: return qualityLevelFromValue(value)
static func antialiasing_level_from_value(value: Variant) -> int: return antialiasingLevelFromValue(value)
static func get_quality_label() -> String: return getQualityLabel()
static func get_antialiasing_label() -> String: return getAntialiasingLabel()
static func load_settings() -> Dictionary: return loadSettings()
static func save_settings() -> void: saveSettings()
static func apply_to_scene(viewport: Viewport, sceneTree: SceneTree, environment: Environment) -> void: applyToScene(viewport, sceneTree, environment)
static func apply_antialiasing(viewport: Viewport) -> void: applyAntialiasing(viewport)
static func apply_rendering_quality() -> void: applyRenderingQuality()
static func apply_shadows(sceneTree: SceneTree) -> void: applyShadows(sceneTree)
static func apply_post_process(environment: Environment) -> void: applyPostProcess(environment)
