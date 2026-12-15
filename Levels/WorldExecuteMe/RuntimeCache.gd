class_name WEMRuntimeCache
extends RefCounted

const SCHEMA: int = 1
const DATA_PATH: String = "res://Levels/WorldExecuteMe/generated/runtime_data.res"
const TEXT_MESH_PATH: String = "res://Levels/WorldExecuteMe/generated/baked_text_meshes.res"

static var bypassCache: bool = false
static var _dataLoaded: bool = false
static var _dataRes: Resource = null
static var _textLoaded: bool = false
static var _textRes: Resource = null
static var _sourceValidChecked: bool = false
static var _sourceValid: bool = false

static func isExportedBuild() -> bool:
	return OS.has_feature("web") or OS.has_feature("standalone")

static func computeTurnsHash(turns: PackedFloat64Array, duration: float) -> String:
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(var_to_bytes({"turns": turns, "duration": snappedf(duration, 0.0001)}))
	return ctx.finish().hex_encode()

static func _ensureData() -> Resource:
	if bypassCache:
		return null
	if _dataLoaded:
		return _dataRes
	_dataLoaded = true
	if not ResourceLoader.exists(DATA_PATH):
		return null
	var res: Resource = ResourceLoader.load(DATA_PATH, "Resource")
	if res == null or int(res.get_meta("schema", -1)) != SCHEMA:
		return null
	if not isExportedBuild():
		if not _verifySourceHashes(res):
			return null
	_dataRes = res
	return _dataRes

static func _verifySourceHashes(res: Resource) -> bool:
	if _sourceValidChecked:
		return _sourceValid
	_sourceValidChecked = true
	var stored: Variant = res.get_meta("source_hashes", {})
	if not (stored is Dictionary):
		_sourceValid = false
		return false
	var hashes: Dictionary = stored as Dictionary
	for path: String in hashes:
		if FileAccess.file_exists(path):
			var actual: String = FileAccess.get_sha256(path)
			if actual != str(hashes[path]):
				_sourceValid = false
				return false
	_sourceValid = true
	return true

static func _ensureTextMeshes() -> Resource:
	if bypassCache:
		return null
	if _textLoaded:
		return _textRes
	_textLoaded = true
	if not ResourceLoader.exists(TEXT_MESH_PATH):
		return null
	var res: Resource = ResourceLoader.load(TEXT_MESH_PATH, "Resource")
	if res == null or int(res.get_meta("schema", -1)) != SCHEMA:
		return null
	_textRes = res
	return _textRes

static func getChart() -> Dictionary:
	var res: Resource = _ensureData()
	if res == null:
		return {}
	var v: Variant = res.get_meta("chart", {})
	return v as Dictionary if v is Dictionary else {}

static func getVocalEnvelope() -> PackedFloat32Array:
	var res: Resource = _ensureData()
	if res == null:
		return PackedFloat32Array()
	var v: Variant = res.get_meta("vocal_envelope", PackedFloat32Array())
	return v as PackedFloat32Array if v is PackedFloat32Array else PackedFloat32Array()

static func getVocalStudioData() -> Dictionary:
	var res: Resource = _ensureData()
	if res == null:
		return {}
	var v: Variant = res.get_meta("vocal_studio", {})
	return v as Dictionary if v is Dictionary else {}

static func getMvDirection() -> Dictionary:
	var res: Resource = _ensureData()
	if res == null:
		return {}
	var v: Variant = res.get_meta("mv_direction", {})
	return v as Dictionary if v is Dictionary else {}

static func getArtDirection() -> Dictionary:
	var res: Resource = _ensureData()
	if res == null:
		return {}
	var v: Variant = res.get_meta("art_direction", {})
	return v as Dictionary if v is Dictionary else {}

static func getSongStory() -> Dictionary:
	var res: Resource = _ensureData()
	if res == null:
		return {}
	var v: Variant = res.get_meta("song_story", {})
	return v as Dictionary if v is Dictionary else {}

static func getDetailGlyphs() -> Dictionary:
	var res: Resource = _ensureData()
	if res == null:
		return {}
	var v: Variant = res.get_meta("detail_glyphs", {})
	return v as Dictionary if v is Dictionary else {}

static func getStudioLyricWords() -> Array:
	var res: Resource = _ensureData()
	if res == null:
		return []
	var v: Variant = res.get_meta("studio_lyric_words", [])
	return v as Array if v is Array else []

static func getPlanSurface(turnsHash: String) -> Dictionary:
	var res: Resource = _ensureData()
	if res == null:
		return {}
	var plan: Variant = res.get_meta("plan_surface", {})
	if not (plan is Dictionary):
		return {}
	var planDict: Dictionary = plan as Dictionary
	if str(planDict.get("turns_hash", "")) != turnsHash:
		return {}
	return planDict

static func getBakedMilestoneSpec(cacheKey: String) -> Dictionary:
	var res: Resource = _ensureTextMeshes()
	if res == null:
		return {}
	var map: Variant = res.get_meta("milestones", {})
	if map is Dictionary and (map as Dictionary).has(cacheKey):
		return (map as Dictionary)[cacheKey] as Dictionary
	return {}

static var _sharedAddFadeShader: Shader = null

static func getSharedAddFadeShader() -> Shader:
	if _sharedAddFadeShader != null:
		return _sharedAddFadeShader
	var sh: Shader = Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, blend_add, depth_draw_never, unshaded, fog_disabled;

uniform float uColorMul = 1.0;
uniform float uAlphaMul = 1.0;
uniform float uAlphaMax = 1.0;
uniform float uFadeStart = 46.0;
uniform float uFadeEnd = 86.0;
uniform float uUseCustomAlpha = 0.0;
uniform vec3 uMixTint = vec3(1.0, 0.97, 0.86);
uniform float uMixAmt = 0.0;
uniform float uUseVertAlpha = 0.0;

varying vec4 vCol;
varying float vCustomA;

void vertex() {
	vCol = COLOR;
	vCustomA = INSTANCE_CUSTOM.x;
}

void fragment() {
	float aSrc = mix(mix(1.0, vCol.a, uUseVertAlpha), vCustomA, uUseCustomAlpha);
	if (uUseCustomAlpha > 0.5 && aSrc <= 0.005) {
		discard;
	}
	float distFade = 1.0 - smoothstep(uFadeStart, uFadeEnd, length(VERTEX));
	vec3 col = mix(vCol.rgb, uMixTint, uMixAmt);
	ALBEDO = col * (uColorMul * aSrc) * distFade;
	ALPHA = clamp(aSrc * uAlphaMul * distFade, 0.0, uAlphaMax);
}
"""
	_sharedAddFadeShader = sh
	return _sharedAddFadeShader

static func getBakedAloneText(content: String, fontSize: int) -> Dictionary:
	var res: Resource = _ensureTextMeshes()
	if res == null:
		return {}
	var map: Variant = res.get_meta("alone_texts", {})
	var key: String = "%s|%d" % [content, fontSize]
	if map is Dictionary and (map as Dictionary).has(key):
		return (map as Dictionary)[key] as Dictionary
	return {}
