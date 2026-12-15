class_name SetLatency
extends RefCounted

## 音画延迟/音量设置持久化工具
## 对齐 Unity SetLatency.cs 的 PlayerPrefs 行为
## Unity 用 PlayerPrefs.GetFloat/SetFloat("MusicDelay"/"MusicVolume")
## Godot 用 ConfigFile 存到 user://settings.cfg

const SETTINGS_PATH: String = "user://settings.cfg"
const SECTION: String = "audio"

static var _pendingSaveGen: int = 0
static var _pendingDelay: float = 0.0
static var _pendingVolume: float = 1.0

## 保存当前延迟和音量设置
static func save_settings(delay: float, volume: float) -> void:
	_pendingDelay = delay
	_pendingVolume = volume
	_pendingSaveGen += 1
	var gen: int = _pendingSaveGen
	var mainLoop: MainLoop = Engine.get_main_loop()
	if mainLoop is SceneTree and DisplayServer.get_name() != "headless":
		var tree: SceneTree = mainLoop as SceneTree
		var timer: SceneTreeTimer = tree.create_timer(0.35, true)
		if timer != null:
			timer.timeout.connect(_flush_save_settings.bind(gen))
			return
	_flush_save_settings(gen)

static func _flush_save_settings(gen: int) -> void:
	if gen != _pendingSaveGen:
		return
	var config: ConfigFile = ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value(SECTION, "music_delay", _pendingDelay)
	config.set_value(SECTION, "music_volume", _pendingVolume)
	var error: Error = config.save(SETTINGS_PATH)
	if error != OK:
		push_error("SetLatency.gd: failed to save settings (%s)" % error_string(error))

## 加载已保存的设置，返回 { "delay": float, "volume": float }
## 首次使用时自动回退为默认值（delay=0.0, volume=1.0）
static func load_settings() -> Dictionary:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return { "delay": 0.0, "volume": 1.0 }
	return {
		"delay": config.get_value(SECTION, "music_delay", 0.0),
		"volume": config.get_value(SECTION, "music_volume", 1.0)
	}
