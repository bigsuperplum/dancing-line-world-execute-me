extends Node3D

const STORY_PATH: String = "res://Levels/WorldExecuteMe/song_story.json"
const FONT: Font = preload("res://Levels/WorldExecuteMe/fonts/MiSans-Subset.ttf")
const DISPLAY_FONT: Font = preload("res://#Template/[Resources]/CaviarDreams.TTF")
const KOREAN_FONT: Font = preload("res://Levels/WorldExecuteMe/fonts/WorldExecuteHangul.otf")
const OBSIDIAN: Color = Color("101a24")
const CERAMIC: Color = Color("e9ede5")
const SLATE: Color = Color("314553")
const CYAN: Color = Color("65d5df")
const BLUE: Color = Color("6e99d2")
const GOLD: Color = Color("dec783")
const RED: Color = Color("e35e70")
const GREEN: Color = Color("9cbf86")
const VIOLET: Color = Color("9a7be8")
const INDIGO: Color = Color("4c6bd8")
const BEAT_SECONDS: float = 0.46153846
const HALF_BAR_SECONDS: float = 0.92307692
const BAR_SECONDS: float = 1.84615384
const BEAT_OFFSET: float = 0.213
const EXECUTION_SCREEN_SHADER_PATH: String = "res://Levels/WorldExecuteMe/ExecutionScreen.gdshader"
const CIRCUIT_FLOOR_SHADER: Shader = preload("res://Levels/WorldExecuteMe/CircuitFloor.gdshader")
const HIDDEN_XFORM: Transform3D = Transform3D(Basis(Vector3(0.0001, 0.0, 0.0), Vector3(0.0, 0.0001, 0.0), Vector3(0.0, 0.0, 0.0001)), Vector3(0.0, -500.0, 0.0))

static var sharedStoryData: Dictionary = {}
static var sharedTextFont: FontFile = null
static var sharedUnitCube: BoxMesh = null
static var sharedUnitSphere: SphereMesh = null
static var sharedRingMeshes: Dictionary = {}
static var sharedStoryAddShader: Shader = null

var groups: Array[Node3D] = []
var level: Node3D
var data: Dictionary = {}
var countCues: Array[Dictionary] = []
var materials: Dictionary = {}
var pulseMaterials: Dictionary[MeshInstance3D, StandardMaterial3D] = {}
var batchSolidMaterial: StandardMaterial3D
var batchGlowMaterials: Dictionary = {}
var unitCube: BoxMesh
var unitSphere: SphereMesh
var ringMeshes: Dictionary = {}
var movingParts: Array[Dictionary] = []
var displays: Array[Dictionary] = []
var countDisplay: Label3D
var countCaption: Label3D
var countBoard: Node3D
var countGroup: Node3D
var countLights: Array[MeshInstance3D] = []
var countText: String = ""
var lastCountStep: int = -1
var countEvents: Array[Dictionary] = []
var calendarDisplay: Label3D
var movingAnchors: Dictionary = {}
var textFont: Font
var signalWave: Node3D
var signalInfinity: Node3D
var signalLimitFrame: Node3D
var signalACState: Node3D
var signalMemoryText: Label3D
var signalLimited: bool = false
var configurationDisplay: Label3D
var configurationGender: Node3D
var configurationDayNight: Node3D
var configurationHand: Node3D
var configurationSun: MeshInstance3D
var configurationMoon: MeshInstance3D
var algebraFormula: Node3D
var heartFacets: Array[Node3D] = []
var heartGroupNode: Node3D
var heartResultNode: Node3D
var heartOutlineRedMM: MultiMeshInstance3D
var heartOutlineGoldMM: MultiMeshInstance3D
var heartOutlineItems: Array[Dictionary] = []
var heartFacetEdgesMM: MultiMeshInstance3D
var heartFacetEdges: Array[Dictionary] = []
var countPortals: Node3D
var countPortalParts: Array[Dictionary] = []
var executionHeaderArch: Node3D
var storyFoundations: Node3D
var foundationLinks: Array[Dictionary] = []
var roadArchesRoot: Node3D
var airborneLandscapesRoot: Node3D
var synesthesiaArches: Array[Dictionary] = []
var airborneLandscapes: Array[Dictionary] = []
var cachedAirborneEvents: Array[Dictionary] = []
var executionChantTimes: Array[float] = []
var loveTripleBeatTimes: Array[float] = []
var routeSegmentGrid: Dictionary = {}
var routeSegmentVisit: PackedInt32Array = []
var routeVisitToken: int = 0
var routePoints2D: PackedVector2Array = []
var protocolGroupNode: Node3D
var protocolRigNode: Node3D
var protocolScreenMaterial: ShaderMaterial
var protocolVentMaterial: StandardMaterial3D
var protocolExecuteLabels: Array[Label3D] = []
var protocolMonolithNodes: Array[Node3D] = []
const LOVE_SHATTER_TIME: float = 192.360
var crystalSanctuaryRoot: Node3D
var crystalHeartArches: Array[Dictionary] = []
var crystalJewelRig: Node3D
var crystalJewelMesh: MeshInstance3D
var crystalJewelMat: StandardMaterial3D
var crystalJewelRingA: MeshInstance3D
var crystalJewelRingAMat: StandardMaterial3D
var crystalJewelBase: Vector3 = Vector3.ZERO
var crystalShatterMM: MultiMeshInstance3D
var crystalShatterMat: StandardMaterial3D
var crystalShatterShards: Array[Dictionary] = []
var crystalShardHidden: PackedByteArray = PackedByteArray()
const TRASH_HOVER_SCALE: float = 0.80
var trashGroupNode: Node3D
var trashLidPivot: Node3D
var trashHoverGlowMat: ShaderMaterial
var trashMouthRingMat: StandardMaterial3D
var lastUpdateTime: float = -1.0

func build(ownerLevel: Node3D, _mvData: Dictionary) -> void:
	level = ownerLevel
	name = "MVStoryWorld"
	buildRouteSpatialIndex()
	storyFoundations = Node3D.new()
	storyFoundations.name = "StoryPierFoundations"
	add_child(storyFoundations)
	if sharedTextFont == null:
		sharedTextFont = FONT.duplicate() as FontFile
		sharedTextFont.allow_system_fallback = false
		sharedTextFont.fallbacks.assign([KOREAN_FONT])
	textFont = sharedTextFont
	if sharedStoryData.is_empty():
		var cachedStory: Dictionary = WEMRuntimeCache.getSongStory()
		if not cachedStory.is_empty():
			sharedStoryData = cachedStory
		else:
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORY_PATH))
			sharedStoryData = parsed as Dictionary
	data = sharedStoryData
	countCues.assign(data.get("countCues", []))
	executionChantTimes.clear()
	var rawChants: Array = data.get("executionChantTimes", [147.86, 148.98, 149.91, 150.84, 151.73, 152.66, 153.60, 154.53, 155.45, 156.35, 157.29, 158.21])
	for rawTime: Variant in rawChants:
		executionChantTimes.append(float(rawTime))
	loveTripleBeatTimes.clear()
	var rawLove: Array = data.get("loveTripleBeatTimes", [191.495, 191.723, 192.014])
	for rawBeat: Variant in rawLove:
		loveTripleBeatTimes.append(float(rawBeat))
	cachedAirborneEvents = resolveAirborneEvents()
	if sharedUnitCube == null:
		sharedUnitCube = BoxMesh.new()
		sharedUnitCube.size = Vector3.ONE
	unitCube = sharedUnitCube
	if sharedUnitSphere == null:
		sharedUnitSphere = SphereMesh.new()
		sharedUnitSphere.radius = 0.5
		sharedUnitSphere.height = 1.0
		sharedUnitSphere.radial_segments = 14
		sharedUnitSphere.rings = 7
	unitSphere = sharedUnitSphere
	ringMeshes = sharedRingMeshes
	batchSolidMaterial = StandardMaterial3D.new()
	batchSolidMaterial.vertex_color_use_as_albedo = true
	batchSolidMaterial.vertex_color_is_srgb = true
	batchSolidMaterial.roughness = 0.58
	batchSolidMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	batchSolidMaterial.cull_mode = BaseMaterial3D.CULL_DISABLED
	for raw: Variant in data.get("scenes", []):
		var cue: Dictionary = raw as Dictionary
		if cue["kind"] in ["initialization", "protocol", "heart", "isolation", "shutdown", "calendar", "configuration", "error", "dimension", "recovery", "signals", "password"]:
			continue
		var group: Node3D = Node3D.new()
		group.name = str(cue["id"])
		group.set_meta("cue", cue)
		group.set_meta("kind", str(cue["kind"]))
		group.set_meta("story_landmark", true)
		add_child(group)
		var cueKind: String = str(cue["kind"])
		if cueKind == "protocol":
			group.global_transform = Transform3D(Basis.IDENTITY, level.routePosition(153.30))
			group.set_meta("anchor_side", 0.0)
			group.set_meta("anchor_radius", 40.0)
			buildScene(group, cueKind)
		else:
			placeGroup(group, float(cue["anchor"]), float(cue["side"]))
			if cueKind == "calendar":
				var along: Vector3 = Vector3(1,0,1).normalized()
				var side: Vector3 = Vector3.UP.cross(along)
				group.global_transform = Transform3D(Basis(side,Vector3.UP,along),level.routePosition(55.4)-side*11.8-Vector3.UP*0.5)
			else:
				applyCompactStoryPlacement(group, cueKind, float(cue["anchor"]), float(cue["side"]))
			buildScene(group, cueKind)
			if cueKind == "count":
				cacheMovingAnchors(group, float(cue["start"]), float(cue["end"]), float(cue["side"]))
		groups.append(group)
	buildAirborneLandscapes()
	buildCrystalLoveSanctuary()
	updateWorld(0.0, level.routePosition(0.0), 0.0, 0.0)

func resolveRhythm(time: float, voice: float, rhythm: Dictionary) -> Dictionary:
	if not rhythm.is_empty():
		return rhythm
	if level != null and level.has_method("computeRhythmState"):
		var res: Variant = level.call("computeRhythmState", time, voice)
		if res is Dictionary and not (res as Dictionary).is_empty():
			return res as Dictionary
	var vocalVal: float = clampf(voice, 0.0, 1.0)
	if time < BEAT_OFFSET:
		return {
			"beatPhase": 0.0,
			"beatPulse": 0.0,
			"halfBarPulse": 0.0,
			"barWave": 0.5,
			"avEnergy": vocalVal,
			"vocalEnv": vocalVal,
		}
	var elapsed: float = time - BEAT_OFFSET
	var beatPhase: float = fposmod(elapsed, BEAT_SECONDS) / BEAT_SECONDS
	var beatPulse: float = pow(1.0 - beatPhase, 3.0)
	var halfBarPhase: float = fposmod(elapsed, HALF_BAR_SECONDS) / HALF_BAR_SECONDS
	var halfBarPulse: float = pow(1.0 - halfBarPhase, 2.6)
	var barWave: float = 0.5 + 0.5 * sin(elapsed * TAU / BAR_SECONDS)
	var avEnergy: float = clampf(maxf(vocalVal, beatPulse * 0.68 + halfBarPulse * 0.32), 0.0, 1.0)
	return {
		"beatPhase": beatPhase,
		"beatPulse": beatPulse,
		"halfBarPulse": halfBarPulse,
		"barWave": barWave,
		"avEnergy": avEnergy,
		"vocalEnv": vocalVal,
	}

func resolveAirborneEvents() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if level != null and level.has_method("getAirborneEvents"):
		var rawList: Variant = level.call("getAirborneEvents")
		if rawList is Array:
			for item: Variant in rawList as Array:
				if item is Dictionary:
					result.append((item as Dictionary).duplicate())
	if not result.is_empty():
		return result
	var fallbackList: Array = data.get("airborneScenicDefaults", [])
	for item: Variant in fallbackList:
		if item is Dictionary:
			result.append((item as Dictionary).duplicate())
	return result

func isNearAirborneEvent(time: float, margin: float = 0.55) -> bool:
	for ev: Dictionary in cachedAirborneEvents:
		if time >= float(ev.get("start", 0.0)) - margin and time <= float(ev.get("end", 0.0)) + margin:
			return true
	return false

func resolveAirborneApexAt(time: float, floorY: float) -> float:
	if level != null and level.has_method("airborneApexAt"):
		return float(level.call("airborneApexAt", time))
	var bestApex: float = floorY
	for ev: Dictionary in cachedAirborneEvents:
		var evStart: float = float(ev.get("start", 0.0))
		var evEnd: float = float(ev.get("end", 0.0))
		if time >= evStart - 0.55 and time <= evEnd + 0.55:
			var startY: float = float(ev.get("startY", floorY))
			var endY: float = float(ev.get("endY", floorY))
			var lift: float = float(ev.get("apexLift", 0.0))
			var u: float = clampf((time - evStart) / maxf(0.01, evEnd - evStart), 0.0, 1.0)
			var kindStr: String = str(ev.get("kind", "ascent"))
			var trajY: float = lerpf(startY, endY, u * u) if kindStr == "drop" else (lerpf(startY, endY, u) + 4.0 * u * (1.0 - u) * lift)
			bestApex = maxf(bestApex, maxf(trajY, maxf(startY, endY) + lift * 0.85))
	return bestApex

func safeBeamHeightAt(sampleTime: float, floorY: float, desiredLocalHeight: float = 4.75) -> float:
	var minLocal: float = maxf(4.50, desiredLocalHeight)
	if isNearAirborneEvent(sampleTime, 0.60):
		var apexWorldY: float = resolveAirborneApexAt(sampleTime, floorY)
		var requiredWorldY: float = maxf(floorY + 4.50, apexWorldY + 2.95)
		minLocal = maxf(minLocal, requiredWorldY - floorY)
	return minLocal

func glowBatchMaterial(color: Color, emission: float, unique: bool = false) -> StandardMaterial3D:
	var key: String = color.to_html() + ":" + str(snappedf(emission, 0.05))
	if not unique and batchGlowMaterials.has(key):
		return batchGlowMaterials[key] as StandardMaterial3D
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.44
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = emission * 0.65
	if not unique:
		batchGlowMaterials[key] = mat
	return mat

func batchNew() -> Dictionary:
	return {}

func batchBox(batch: Dictionary, pos: Vector3, size: Vector3, color: Color, emission: float = 0.0, frame: Basis = Basis.IDENTITY) -> void:
	var key: String = ("G:" + color.to_html() + ":" + str(snappedf(emission, 0.05))) if emission > 0.001 else "S"
	if not batch.has(key):
		batch[key] = {"t": [] as Array[Transform3D], "c": [] as Array[Color], "col": color, "em": emission}
	var bucket: Dictionary = batch[key]
	(bucket["t"] as Array[Transform3D]).append(Transform3D(frame * Basis.from_scale(size), pos))
	(bucket["c"] as Array[Color]).append(color)

func batchBeam(batch: Dictionary, from: Vector3, to: Vector3, width: float, color: Color, emission: float = 0.0) -> void:
	var delta: Vector3 = to - from
	var length: float = delta.length()
	if length < 0.001:
		return
	var helper: Vector3 = Vector3.RIGHT if absf(delta.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP
	batchBox(batch, (from + to) * 0.5, Vector3(width, width, length), color, emission, Basis.looking_at(delta, helper))

func batchRing(batch: Dictionary, center: Vector3, radius: float, thickness: float, color: Color, vertical: bool = false, emission: float = 0.0, segments: int = 24, tilt: Basis = Basis.IDENTITY) -> void:
	for seg: int in range(segments):
		var a0: float = float(seg) * TAU / float(segments)
		var a1: float = float(seg + 1) * TAU / float(segments)
		var p0: Vector3 = Vector3(cos(a0) * radius, sin(a0) * radius if vertical else 0.0, 0.0 if vertical else sin(a0) * radius)
		var p1: Vector3 = Vector3(cos(a1) * radius, sin(a1) * radius if vertical else 0.0, 0.0 if vertical else sin(a1) * radius)
		batchBeam(batch, center + tilt * p0, center + tilt * p1, thickness, color, emission)

func flushBatch(parent: Node3D, batch: Dictionary, namePrefix: String = "Batch", uniqueGlowMats: bool = false) -> Dictionary:
	var out: Dictionary = {"views": [] as Array[MultiMeshInstance3D], "glowMats": [] as Array[StandardMaterial3D]}
	var idx: int = 0
	for key: String in batch.keys():
		var bucket: Dictionary = batch[key]
		var transforms: Array[Transform3D] = bucket["t"]
		var colors: Array[Color] = bucket["c"]
		if transforms.is_empty():
			continue
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var isSolid: bool = key == "S"
		mm.use_colors = isSolid
		mm.mesh = unitCube
		mm.instance_count = transforms.size()
		for i: int in range(transforms.size()):
			mm.set_instance_transform(i, transforms[i])
			if isSolid:
				mm.set_instance_color(i, colors[i])
		var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
		view.name = "%s_%s_%d" % [namePrefix, "Solid" if isSolid else "Glow", idx]
		view.multimesh = mm
		if isSolid:
			view.material_override = batchSolidMaterial
		else:
			var gMat: StandardMaterial3D = glowBatchMaterial(bucket["col"] as Color, float(bucket["em"]), uniqueGlowMats)
			view.material_override = gMat
			(out["glowMats"] as Array[StandardMaterial3D]).append(gMat)
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(view)
		(out["views"] as Array[MultiMeshInstance3D]).append(view)
		idx += 1
	return out

func createDynamicMultiMesh(parent: Node3D, nodeName: String, count: int, color: Color, emission: float = 0.0, useColors: bool = false, uniqueMat: bool = false) -> MultiMeshInstance3D:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = useColors
	mm.mesh = unitCube
	mm.instance_count = count
	for i: int in range(count):
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.01), Vector3.ZERO))
		if useColors:
			mm.set_instance_color(i, color)
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.name = nodeName
	view.multimesh = mm
	if emission > 0.001:
		view.material_override = glowBatchMaterial(color, emission, uniqueMat)
	elif useColors:
		view.material_override = batchSolidMaterial
	else:
		view.material_override = material(color, 0.0)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
	return view

func material(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var key: String = color.to_html() + ":" + str(emission)
	if materials.has(key):
		return materials[key]
	var result: StandardMaterial3D = StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.58
	result.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	result.cull_mode = BaseMaterial3D.CULL_DISABLED
	result.emission_enabled = true
	result.emission = color
	result.emission_energy_multiplier = emission * 0.65
	materials[key] = result
	return result

func setPulse(view: MeshInstance3D, color: Color, emission: float, opacity: float = 1.0) -> void:
	var mat: StandardMaterial3D = pulseMaterials.get(view) as StandardMaterial3D
	if mat == null:
		mat = view.material_override.duplicate() as StandardMaterial3D
		mat.emission_enabled = true
		pulseMaterials[view] = mat
		view.material_override = mat
	if opacity < 1.0 and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_BACK
	if mat.emission != color:
		mat.emission = color
	var tint: Color = Color(color, opacity)
	if mat.albedo_color != tint:
		mat.albedo_color = tint
	mat.emission_energy_multiplier = emission * 0.65

func box(parent: Node3D, position: Vector3, size: Vector3, color: Color, emission: float = 0.0) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = unitCube
	view.position = position
	view.scale = size
	view.material_override = material(color, emission)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
	return view

func sphere(parent: Node3D, position: Vector3, size: Vector3, color: Color, emission: float = 0.0) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = unitSphere
	view.position = position
	view.scale = size
	view.material_override = material(color, emission)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
	return view

func cone(parent: Node3D, position: Vector3, bottom: float, top: float, height: float, color: Color) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 16
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = mesh
	view.position = position
	view.material_override = material(color)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
	return view

func _beamTransform(from: Vector3, to: Vector3, width: float) -> Transform3D:
	var delta: Vector3 = to - from
	var helper: Vector3 = Vector3.RIGHT if absf(delta.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP
	return Transform3D(Basis.looking_at(delta, helper) * Basis.from_scale(Vector3(width, width, delta.length())), (from + to) * 0.5)

func createStaticMultiMesh(parent: Node3D, nodeName: String, meshRes: Mesh, mat: Material, transforms: Array[Transform3D]) -> MultiMeshInstance3D:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = false
	mm.mesh = meshRes
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.name = nodeName
	view.multimesh = mm
	view.material_override = mat
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
	return view

func _getStoryAddShader() -> Shader:
	if sharedStoryAddShader == null:
		var sh: Shader = Shader.new()
		sh.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_never, blend_add, unshaded, fog_disabled;

uniform float u_mode = 0.0;
uniform highp float songTime = 0.0;
uniform float disMix = 0.0;
uniform float swallowPulse = 0.0;
uniform vec3 u_beam_color = vec3(0.98, 0.90, 0.68);
uniform float u_strength = 0.22;
uniform highp float u_song_time = 0.0;
uniform float u_beat_pulse = 0.0;

varying vec3 v_col;
varying vec2 v_uv;

void vertex() {
	v_col = COLOR.rgb;
	v_uv = UV;
}

void fragment() {
	float viewDist = length(VERTEX);
	if (u_mode < 0.5) {
		float fogAtten = 1.0 - smoothstep(46.0, 82.0, viewDist);
		float pulse = 0.78 + 0.22 * sin(songTime * 6.5) + swallowPulse * 0.65;
		vec3 col = mix(vec3(0.28, 0.92, 0.98), vec3(1.00, 0.30, 0.48), disMix);
		col = mix(col, vec3(1.00, 0.72, 0.42), swallowPulse * 0.45);
		ALBEDO = col * (1.15 * pulse) * fogAtten;
		ALPHA = clamp(0.72 * pulse * fogAtten, 0.0, 0.92);
	} else if (u_mode < 1.5) {
		float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
		float softEdge = pow(ndv, 1.6);
		float vFade = smoothstep(0.0, 0.25, v_uv.y) * smoothstep(1.0, 0.22, v_uv.y);
		float fogAtten = 1.0 - smoothstep(48.0, 88.0, viewDist);
		ALBEDO = u_beam_color * softEdge * vFade * u_strength * fogAtten;
		ALPHA = clamp(softEdge * vFade * u_strength * fogAtten, 0.0, 0.35);
	} else if (u_mode < 2.5) {
		float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
		float fres = pow(1.0 - ndv, 2.5);
		float edgeStrip = 1.0 - smoothstep(0.02, 0.08, min(min(v_uv.x, 1.0 - v_uv.x), min(v_uv.y, 1.0 - v_uv.y)));
		float fogAtten = 1.0 - smoothstep(46.0, 84.0, viewDist);
		float intensity = (0.14 + fres * 0.56 + edgeStrip * 0.68) * (0.78 + 0.34 * u_beat_pulse) * fogAtten;
		ALBEDO = v_col * intensity;
		ALPHA = clamp(intensity * 0.62, 0.0, 0.72);
	} else {
		float travel = exp(-pow(fract(v_uv.x - u_song_time * 1.65) - 0.5, 2.0) * 26.0);
		float endFade = smoothstep(0.0, 0.12, v_uv.x) * smoothstep(1.0, 0.88, v_uv.x);
		float fogAtten = 1.0 - smoothstep(46.0, 84.0, viewDist);
		vec3 goldCol = mix(vec3(0.96, 0.72, 0.24), vec3(1.0, 0.96, 0.84), travel * 0.75);
		float lum = (0.32 + travel * 0.85 + u_beat_pulse * 0.28) * endFade * fogAtten;
		ALBEDO = goldCol * lum;
		ALPHA = clamp(lum * 0.78, 0.0, 0.88);
	}
}
"""
		sharedStoryAddShader = sh
	return sharedStoryAddShader

func beam(parent: Node3D, from: Vector3, to: Vector3, width: float, color: Color, emission: float = 0.0) -> MeshInstance3D:
	var delta: Vector3 = to - from
	var view: MeshInstance3D = box(parent, (from + to) * 0.5, Vector3(width, width, delta.length()), color, emission)
	var helper: Vector3 = Vector3.RIGHT if absf(delta.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP
	view.basis = Basis.looking_at(delta, helper) * Basis.from_scale(Vector3(width, width, delta.length()))
	return view

func ring(parent: Node3D, position: Vector3, radius: float, thickness: float, color: Color, vertical: bool = false, emission: float = 0.0) -> MeshInstance3D:
	var key: String = str(snappedf(radius, 0.05)) + ":" + str(snappedf(thickness, 0.01))
	if not ringMeshes.has(key):
		var mesh: TorusMesh = TorusMesh.new()
		mesh.inner_radius = radius - thickness * 0.5
		mesh.outer_radius = radius + thickness * 0.5
		mesh.rings = 24
		mesh.ring_segments = 8
		ringMeshes[key] = mesh
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = ringMeshes[key]
	view.position = position
	view.rotation.x = PI * 0.5 if vertical else 0.0
	view.material_override = material(color, emission)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
	return view

func text(parent: Node3D, position: Vector3, value: String, height: float, color: Color, width: float = 0.0, displayFont: bool = false) -> Label3D:
	var view: Label3D = Label3D.new()
	view.font = DISPLAY_FONT if displayFont else textFont
	view.text = value
	view.font_size = 80
	view.pixel_size = height / 80.0
	view.outline_size = 0
	view.modulate = color
	view.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	view.position = position
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
	if width > 0.0:
		var textWidth: float = view.font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, view.font_size).x * view.pixel_size
		if textWidth > width:
			view.scale *= width / textWidth
	return view

func changeText(view: Label3D, value: String) -> void:
	if view.text != value:
		view.text = value

const ROUTE_GRID_CELL: float = 24.0

func buildRouteSpatialIndex() -> void:
	routeSegmentGrid.clear()
	routePoints2D = PackedVector2Array()
	var pts: PackedVector3Array = level.points
	routePoints2D.resize(pts.size())
	for idx: int in range(pts.size()):
		routePoints2D[idx] = Vector2(pts[idx].x, pts[idx].z)
	routeSegmentVisit = PackedInt32Array()
	routeSegmentVisit.resize(maxi(0, pts.size() - 1))
	routeSegmentVisit.fill(0)
	routeVisitToken = 0
	for segIdx: int in range(pts.size() - 1):
		var a: Vector2 = routePoints2D[segIdx]
		var b: Vector2 = routePoints2D[segIdx + 1]
		var minCx: int = int(floor(minf(a.x, b.x) / ROUTE_GRID_CELL))
		var maxCx: int = int(floor(maxf(a.x, b.x) / ROUTE_GRID_CELL))
		var minCz: int = int(floor(minf(a.y, b.y) / ROUTE_GRID_CELL))
		var maxCz: int = int(floor(maxf(a.y, b.y) / ROUTE_GRID_CELL))
		for cx: int in range(minCx, maxCx + 1):
			for cz: int in range(minCz, maxCz + 1):
				var key: Vector2i = Vector2i(cx, cz)
				if not routeSegmentGrid.has(key):
					routeSegmentGrid[key] = PackedInt32Array()
				var bucket: PackedInt32Array = routeSegmentGrid[key]
				bucket.append(segIdx)
				routeSegmentGrid[key] = bucket

func distanceToRoute(position: Vector3) -> float:
	var point: Vector2 = Vector2(position.x, position.z)
	var cx: int = int(floor(point.x / ROUTE_GRID_CELL))
	var cz: int = int(floor(point.y / ROUTE_GRID_CELL))
	var bestSq: float = INF
	routeVisitToken += 1
	if routeVisitToken > 2000000000:
		routeVisitToken = 1
		routeSegmentVisit.fill(0)
	var token: int = routeVisitToken
	for dx: int in range(-1, 2):
		for dz: int in range(-1, 2):
			var bucketVar: Variant = routeSegmentGrid.get(Vector2i(cx + dx, cz + dz), null)
			if bucketVar == null:
				continue
			var bucket: PackedInt32Array = bucketVar
			for segIdx: int in bucket:
				if routeSegmentVisit[segIdx] == token:
					continue
				routeSegmentVisit[segIdx] = token
				var a: Vector2 = routePoints2D[segIdx]
				var b: Vector2 = routePoints2D[segIdx + 1]
				var delta: Vector2 = b - a
				var lenSq: float = delta.length_squared()
				var weight: float = clampf((point - a).dot(delta) / maxf(lenSq, 0.00001), 0.0, 1.0)
				bestSq = minf(bestSq, point.distance_squared_to(a + delta * weight))
	if not is_inf(bestSq):
		return sqrt(bestSq)
	for index: int in range(routePoints2D.size() - 1):
		var a: Vector2 = routePoints2D[index]
		var b: Vector2 = routePoints2D[index + 1]
		var delta: Vector2 = b - a
		var weight: float = clampf((point - a).dot(delta) / maxf(delta.length_squared(), 0.00001), 0.0, 1.0)
		bestSq = minf(bestSq, point.distance_squared_to(a + delta * weight))
	return sqrt(bestSq) if not is_inf(bestSq) else INF

func placeGroup(group: Node3D, time: float, side: float) -> void:
	var position: Vector3 = level.routePosition(time)
	var direction: Vector3 = level.routePosition(minf(time + 0.35, level.duration)) - level.routePosition(maxf(0.0, time - 0.35))
	direction.y = 0.0
	direction = direction.normalized()
	var across: Vector3 = Vector3.UP.cross(direction)
	var offset: float = maxf(13.4, float(level.corridorHalfWidthAt(time)) + 9.8)
	for attempt: int in range(9):
		var candidate: Vector3 = position + across * side * offset
		if distanceToRoute(candidate) >= 10.4:
			break
		offset += 1.5
	group.global_position = position + across * side * offset - Vector3.UP * 0.5
	group.global_basis = Basis(across, Vector3.UP, direction)
	group.set_meta("anchor_side", side)
	group.set_meta("anchor_radius", 8.0)

func applyCompactStoryPlacement(group: Node3D, kind: String, anchorTime: float, side: float) -> void:
	if absf(side) < 0.1 or level == null or not is_instance_valid(level.mvGameplay):
		return
	var specs: Dictionary = {
		"initialization": {"t": 7.60, "plinthW": 9.4, "scale": 0.74, "gap": 2.45, "yLift": 0.0, "probe": 0.45},
		"dimension": {"t": 33.60, "plinthW": 9.6, "scale": 0.72, "gap": 0.65, "yLift": 0.0, "probe": 0.30},
		"unite": {"t": 61.80, "plinthW": 11.0, "scale": 0.76, "gap": 2.70, "yLift": 0.0, "probe": 0.45},
		"garden": {"t": 76.60, "side": -1.0, "plinthW": 11.4, "scale": 0.68, "gap": 0.70, "yLift": 0.0, "probe": 0.15},
		"angel": {"t": 86.25, "plinthW": 8.4, "scale": 0.76, "gap": 0.80, "yLift": 0.55, "probe": 0.35},
		"vibration": {"t": 106.40, "plinthW": 13.5, "scale": 0.68, "gap": 0.70, "yLift": 0.0, "probe": 0.45},
		"password": {"t": 181.20, "plinthW": 9.6, "scale": 0.72, "gap": 2.05, "yLift": 0.0, "probe": 0.45},
	}
	if not specs.has(kind):
		return
	var spec: Dictionary = specs[kind] as Dictionary
	var sampleT: float = float(spec.get("t", anchorTime))
	var placedSide: float = float(spec.get("side", side))
	var plinthW: float = float(spec["plinthW"])
	var compactScale: float = float(spec["scale"])
	var edgeGap: float = float(spec["gap"])
	var yLift: float = float(spec["yLift"])
	var probeSpan: float = float(spec.get("probe", 0.45))
	var roadNode: Node3D = level.mvGameplay
	var roadCenter: Vector3 = roadNode.sampleAt(sampleT)
	var maxSpan: float = float(roadNode.valueAt(roadNode.spans, sampleT))
	for frac: float in [-1.0, -0.5, 0.5, 1.0]:
		var probeT: float = clampf(sampleT + frac * probeSpan, 0.0, level.duration)
		maxSpan = maxf(maxSpan, float(roadNode.valueAt(roadNode.spans, probeT)))
	var along: Vector3 = Vector3(1.0, 0.0, 1.0).normalized()
	var across: Vector3 = Vector3.UP.cross(along)
	var halfFootprint: float = (plinthW * 0.5) * compactScale
	var offset: float = maxSpan + halfFootprint + edgeGap
	for _attempt: int in range(8):
		var candidate: Vector3 = roadCenter + across * (placedSide * offset)
		if distanceToRoute(candidate) >= halfFootprint + 1.8:
			break
		offset += 0.5
	var worldPos: Vector3 = roadCenter + across * (placedSide * offset) + Vector3.UP * yLift
	group.global_transform = Transform3D(Basis(across, Vector3.UP, along) * Basis.from_scale(Vector3.ONE * compactScale), worldPos)
	group.set_meta("anchor_side", placedSide)
	group.set_meta("anchor_radius", halfFootprint + 1.0)

func cacheMovingAnchors(group: Node3D, start: float, end: float, side: float) -> void:
	var anchors: Array[Transform3D] = []
	var count: int = ceili((end - start) / 0.5)
	for index: int in range(count + 1):
		placeGroup(group, minf(end, start + float(index) * 0.5), side)
		anchors.append(group.global_transform)
	movingAnchors[group.get_instance_id()] = {"start": start, "end": end, "step": 0.5, "cubic": false, "anchors": anchors}

func cacheProtocolTrajectory(group: Node3D, start: float, end: float, side: float) -> void:
	var padStart: float = maxf(0.0, start - 1.5)
	var padEnd: float = minf(level.duration, end + 1.5)
	var step: float = 0.50
	var count: int = ceili((padEnd - padStart) / step)
	var rawCenters: Array[Vector3] = []
	var rawDirs: Array[Vector3] = []
	var rawOffsets: Array[float] = []
	for index: int in range(count + 1):
		var sampleTime: float = minf(padEnd, padStart + float(index) * step)
		var avgCenter: Vector3 = Vector3.ZERO
		for tap: int in range(-4, 5):
			avgCenter += level.routePosition(clampf(sampleTime + float(tap) * 0.38, 0.0, level.duration))
		avgCenter /= 9.0
		var macroDir: Vector3 = level.routePosition(minf(sampleTime + 3.6, level.duration)) - level.routePosition(maxf(0.0, sampleTime - 3.6))
		macroDir.y = 0.0
		macroDir = macroDir.normalized() if macroDir.length_squared() > 0.0001 else Vector3(1.0, 0.0, 1.0).normalized()
		var across: Vector3 = Vector3.UP.cross(macroDir)
		var offsetVal: float = maxf(14.8, float(level.corridorHalfWidthAt(sampleTime)) + 10.8)
		for attempt: int in range(28):
			if distanceToRoute(avgCenter + across * side * offsetVal) >= 11.6:
				break
			offsetVal += 0.35
		rawCenters.append(avgCenter)
		rawDirs.append(macroDir)
		rawOffsets.append(offsetVal)
	for _passIdx: int in range(8):
		var nextCenters: Array[Vector3] = []
		var nextDirs: Array[Vector3] = []
		var nextOffsets: Array[float] = []
		for idx: int in range(rawCenters.size()):
			var prevIdx: int = maxi(0, idx - 1)
			var nextIdx: int = mini(rawCenters.size() - 1, idx + 1)
			nextCenters.append(rawCenters[prevIdx] * 0.25 + rawCenters[idx] * 0.50 + rawCenters[nextIdx] * 0.25)
			var blendedDir: Vector3 = (rawDirs[prevIdx] * 0.25 + rawDirs[idx] * 0.50 + rawDirs[nextIdx] * 0.25)
			blendedDir.y = 0.0
			nextDirs.append(blendedDir.normalized() if blendedDir.length_squared() > 0.0001 else rawDirs[idx])
			nextOffsets.append(rawOffsets[prevIdx] * 0.25 + rawOffsets[idx] * 0.50 + rawOffsets[nextIdx] * 0.25)
		rawCenters = nextCenters
		rawDirs = nextDirs
		rawOffsets = nextOffsets
	var anchors: Array[Transform3D] = []
	for idx: int in range(rawCenters.size()):
		var dirVec: Vector3 = rawDirs[idx]
		var acrossVec: Vector3 = Vector3.UP.cross(dirVec).normalized()
		var finalOffset: float = rawOffsets[idx]
		while distanceToRoute(rawCenters[idx] + acrossVec * side * finalOffset) < 10.8 and finalOffset < 28.0:
			finalOffset += 0.25
		var worldOrigin: Vector3 = rawCenters[idx] + acrossVec * side * finalOffset - Vector3.UP * 0.5
		anchors.append(Transform3D(Basis(acrossVec, Vector3.UP, dirVec), worldOrigin))
	if not anchors.is_empty():
		group.global_transform = anchors[0]
	movingAnchors[group.get_instance_id()] = {"start": padStart, "end": padEnd, "step": step, "cubic": true, "anchors": anchors}

func sampleMovingAnchor(cache: Dictionary, queryTime: float) -> Transform3D:
	var anchors: Array[Transform3D] = cache["anchors"]
	var step: float = float(cache.get("step", 0.5))
	var start: float = float(cache["start"])
	var cursor: float = clampf((queryTime - start) / step, 0.0, float(anchors.size() - 1))
	var i1: int = int(floor(cursor))
	var i2: int = mini(i1 + 1, anchors.size() - 1)
	var t: float = cursor - float(i1)
	if not bool(cache.get("cubic", false)):
		return anchors[i1].interpolate_with(anchors[i2], t)
	var i0: int = maxi(0, i1 - 1)
	var i3: int = mini(anchors.size() - 1, i1 + 2)
	var p0: Vector3 = anchors[i0].origin
	var p1: Vector3 = anchors[i1].origin
	var p2: Vector3 = anchors[i2].origin
	var p3: Vector3 = anchors[i3].origin
	var t2: float = t * t
	var t3: float = t2 * t
	var cubicOrigin: Vector3 = 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
	var q1: Quaternion = anchors[i1].basis.get_rotation_quaternion()
	var q2: Quaternion = anchors[i2].basis.get_rotation_quaternion()
	var smoothRot: Basis = Basis(q1.slerp(q2, t))
	return Transform3D(smoothRot, cubicOrigin)

func plinthPalette(group: Node3D) -> Dictionary:
	var cue: Dictionary = group.get_meta("cue") as Dictionary
	var anchor: float = float(cue.get("anchor", 0.0))
	if anchor >= 74.0 and anchor < 103.5:
		return {"deck": Color("cfc6b4"), "pier": Color("9d9483"), "rib": Color("b8af9e"), "trim": Color("5f7d61")}
	if anchor >= 103.5 and anchor < 131.0:
		return {"deck": Color("383754"), "pier": Color("25253d"), "rib": Color("686681"), "trim": Color("efba81")}
	if anchor >= 162.5 and anchor < 184.5:
		return {"deck": Color("d2cec4"), "pier": Color("8d949e"), "rib": Color("b2b6bc"), "trim": RED}
	if anchor >= 184.5:
		return {"deck": Color("1f1833"), "pier": Color("140f24"), "rib": Color("2e2447"), "trim": Color("e5a496")}
	return {"deck": Color("14202e"), "pier": Color("0f1824"), "rib": SLATE, "trim": CYAN}

func plinth(group: Node3D, size: Vector2 = Vector2(11.0, 9.0)) -> void:
	var palette: Dictionary = plinthPalette(group)
	var deckColor: Color = palette["deck"]
	var pierColor: Color = palette["pier"]
	var ribColor: Color = palette["rib"]
	var trimColor: Color = palette["trim"]
	var deckBatch: Dictionary = batchNew()
	batchBox(deckBatch, Vector3(0.0, -0.22, 0.0), Vector3(size.x, 0.44, size.y), deckColor)
	batchBox(deckBatch, Vector3(0.0, -0.60, 0.0), Vector3(size.x - 0.48, 0.32, size.y - 0.48), pierColor)
	for side: float in [-1.0, 1.0]:
		batchBox(deckBatch, Vector3(side * (size.x * 0.5 - 0.12), -0.12, 0.0), Vector3(0.28, 0.28, size.y), ribColor)
		for edge: float in [-1.0, 1.0]:
			batchBox(deckBatch, Vector3(side * (size.x * 0.5 - 0.45), -0.35, edge * (size.y * 0.5 - 0.45)), Vector3(0.94, 0.8, 0.94), GOLD)
		batchBeam(deckBatch, Vector3(-size.x * 0.5, 0.035, side * size.y * 0.5), Vector3(size.x * 0.5, 0.035, side * size.y * 0.5), 0.055, trimColor, 0.2)
	for index: int in range(4):
		batchBox(deckBatch, Vector3(-size.x * 0.5 + 0.15, 0.025, -size.y * 0.35 + float(index) * size.y * 0.22), Vector3(0.45, 0.05, 0.08), GOLD, 0.1)
	flushBatch(group, deckBatch, "PlinthDeck")
	var pierRoot: Node3D = Node3D.new()
	pierRoot.name = "PierFoundation_" + group.name
	storyFoundations.add_child(pierRoot)
	pierRoot.global_transform = group.global_transform
	var pierBatch: Dictionary = batchNew()
	batchBox(pierBatch, Vector3(0.0, -1.08, 0.0), Vector3(size.x * 0.84, 0.68, size.y * 0.84), ribColor)
	batchBox(pierBatch, Vector3(0.0, -10.4, 0.0), Vector3(size.x * 0.56, 18.0, size.y * 0.56), pierColor)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			batchBox(pierBatch, Vector3(sx * size.x * 0.34, -10.4, sz * size.y * 0.34), Vector3(0.46, 18.0, 0.46), ribColor)
	var anchorSide: float = float(group.get_meta("anchor_side", (group.get_meta("cue") as Dictionary).get("side", 0.0)))
	if absf(anchorSide) > 0.1:
		for sz: float in [-1.0, 1.0]:
			var zPos: float = sz * size.y * 0.28
			batchBeam(pierBatch, Vector3(-anchorSide * size.x * 0.38, -1.35, zPos), Vector3(-anchorSide * (size.x * 0.5 + 5.8), -5.8, zPos), 0.38, ribColor)
	flushBatch(pierRoot, pierBatch, "PlinthPier")
	foundationLinks.append({"pier": pierRoot, "group": group, "target": group})

func faceYaw(group: Node3D) -> float:
	var side: float = float((group.get_meta("cue") as Dictionary).get("side", 0.0))
	return atan2(-0.4 * side, -1.0)

func faceHolder(group: Node3D, holder: Node3D) -> void:
	holder.rotation.y = faceYaw(group)
	displays.append({"holder": holder, "group": group})

func board(group: Node3D, title: String, width: float = 11.0, height: float = 6.2) -> Dictionary:
	var pivot: Node3D = Node3D.new()
	pivot.name = "EditorialMonolith"
	pivot.rotation.y = faceYaw(group)
	group.add_child(pivot)
	var holder: Node3D = Node3D.new()
	holder.name = "TerminalDisplay"
	holder.position = Vector3(0.0, 3.2 + height * 0.5, 0.0)
	pivot.add_child(holder)
	box(holder, Vector3(0.0, 0.0, -0.06), Vector3(width, height, 0.1), OBSIDIAN)
	for edge: float in [-1.0, 1.0]:
		box(holder, Vector3(0.0, edge * (height * 0.5 + 0.03), 0.0), Vector3(width + 0.12, 0.05, 0.14), CERAMIC)
		box(holder, Vector3(edge * (width * 0.5 + 0.03), 0.0, 0.0), Vector3(0.05, height + 0.12, 0.14), CERAMIC)
	box(holder, Vector3(0.0, height * 0.5 - 0.95, 0.0), Vector3(width - 1.0, 0.03, 0.04), CYAN, 0.3)
	var heading: Label3D = text(holder, Vector3(-width * 0.5 + 0.5, height * 0.5 - 0.55, 0.06), title, 0.32, BLUE, width * 0.7)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for post: float in [-1.0, 1.0]:
		var x: float = post * (width * 0.5 - 0.7)
		box(pivot, Vector3(x, 1.6, -0.1), Vector3(0.22, 3.2, 0.22), CERAMIC)
		box(pivot, Vector3(x, 0.14, -0.1), Vector3(1.2, 0.28, 1.2), SLATE)
	displays.append({"holder": holder, "group": group})
	return {"holder": holder, "pivot": pivot, "width": width, "height": height}

func rotatePart(node: Node3D, kind: String, index: int = 0) -> void:
	var group: Node3D = node
	while not group.has_meta("cue") and group != self:
		group = group.get_parent() as Node3D
	movingParts.append({"node": node, "base": node.transform, "kind": kind, "index": index, "group": group})

func buildScene(group: Node3D, kind: String) -> void:
	match kind:
		"initialization": buildInitialization(group)
		"dimension": buildDimension(group)
		"signals": buildSignals(group)
		"calendar": buildCalendar(group)
		"unite": buildUnite(group)
		"garden": buildGarden(group)
		"angel": buildAngel(group)
		"configuration": buildConfiguration(group)
		"vibration": buildVibration(group)
		"isolation": buildIsolation(group)
		"trash": buildTrash(group)
		"error": buildError(group)
		"protocol": buildProtocol(group)
		"count": buildCount(group)
		"recovery": buildRecovery(group)
		"password": buildPassword(group)
		"heart": buildHeart(group)
		"shutdown": buildShutdown(group)

func buildInitialization(group: Node3D) -> void:
	plinth(group, Vector2(9.4, 8.2))
	box(group, Vector3(0.0, 0.5, 0.0), Vector3(5.4, 0.9, 5.4), SLATE)
	var core: MeshInstance3D = box(group, Vector3(0.0, 2.8, 0.0), Vector3(2.2, 2.2, 2.2), CERAMIC)
	rotatePart(core, "core")
	for index: int in range(3):
		var orbit: MeshInstance3D = ring(group, Vector3(0.0, 2.8, 0.0), 2.8 + float(index) * 0.45, 0.12, CYAN if index == 0 else BLUE, true, 0.25)
		orbit.rotation.z = float(index) * PI / 3.0
		rotatePart(orbit, "orbit", index)
	for side: float in [-1.0, 1.0]:
		for index: int in range(6):
			var cell: MeshInstance3D = box(group, Vector3(side * 4.0, 0.3, float(index - 3) * 0.85), Vector3(1.0, 0.45, 0.55), CYAN if index % 2 == 0 else SLATE, 0.15)
			rotatePart(cell, "boot-cell", index)
		beam(group, Vector3(side * 4.0, 0.07, -3.2), Vector3(side * 2.2, 0.07, -3.2), 0.08, CYAN, 0.2)

func buildDimension(group: Node3D) -> void:
	plinth(group, Vector2(9.6, 8.2))
	var center: Vector3 = Vector3(-1.0, 2.8, 0.0)
	beam(group, center - Vector3.RIGHT * 3.5, center + Vector3.RIGHT * 3.5, 0.11, RED, 0.2)
	beam(group, center - Vector3.UP * 2.5, center + Vector3.UP * 3.0, 0.11, GREEN, 0.2)
	beam(group, center - Vector3.BACK * 3.5, center + Vector3.BACK * 3.5, 0.11, BLUE, 0.2)
	for index: int in range(5):
		var position: Vector3 = center + Vector3(float(index - 2) * 1.2, sin(float(index) * 1.3), cos(float(index)) * 1.6)
		sphere(group, position, Vector3.ONE * 0.27, CERAMIC, 0.2)
	var circle: MeshInstance3D = ring(group, Vector3(1.7, 3.0, 0.0), 2.5, 0.15, CERAMIC, true)
	rotatePart(circle, "slow-ring")
	beam(group, Vector3(4.2, 0.3, 0.0), Vector3(4.2, 6.0, 0.0), 0.10, GOLD, 0.25)
	sphere(group, Vector3(4.2, 3.0, 0.0), Vector3.ONE * 0.3, GOLD, 0.45)

func buildSignals(group: Node3D) -> void:
	plinth(group, Vector2(12.5, 8.0))
	var holder: Node3D = Node3D.new()
	holder.position = Vector3(0.0, 3.6, 0.0)
	group.add_child(holder)
	faceHolder(group, holder)
	signalWave = Node3D.new()
	signalWave.name = "SineConductor"
	holder.add_child(signalWave)
	for index: int in range(24):
		var x: float = -5.5 + float(index) * 11.0 / 23.0
		var toX: float = -5.5 + float(index + 1) * 11.0 / 23.0
		beam(signalWave, Vector3(x, sin(float(index) * TAU / 12.0) * 1.3, 0.0), Vector3(toX, sin(float(index + 1) * TAU / 12.0) * 1.3, 0.0), 0.13, CYAN, 0.3)
	for index: int in range(8):
		var cell: MeshInstance3D = box(group, Vector3(-4.8 + float(index) * 1.35, 0.55, 2.6), Vector3(0.9, 1.0, 0.8), BLUE if index < 4 else SLATE)
		rotatePart(cell, "memory-cell", index)
	signalInfinity = Node3D.new()
	signalInfinity.name = "InfinityConductor"
	signalInfinity.set_meta("meaning", "The unbounded signal reaches a finite memory limit")
	holder.add_child(signalInfinity)
	for index: int in range(48):
		var a: float = float(index) * TAU / 48.0
		var b: float = float(index + 1) * TAU / 48.0
		var from: Vector3 = Vector3(sin(a) * 4.1, sin(a * 2.0) * 1.7, cos(a) * 0.13)
		var to: Vector3 = Vector3(sin(b) * 4.1, sin(b * 2.0) * 1.7, cos(b) * 0.13)
		beam(signalInfinity, from, to, 0.17, CYAN, 0.3)
	signalLimitFrame = Node3D.new()
	signalLimitFrame.name = "FiniteMemoryClamps"
	holder.add_child(signalLimitFrame)
	for side: float in [-1.0, 1.0]:
		beam(signalLimitFrame, Vector3(side * 4.75, -2.0, 0.0), Vector3(side * 4.75, 2.0, 0.0), 0.17, GOLD, 0.15)
		for height: float in [-2.0, 2.0]:
			beam(signalLimitFrame, Vector3(side * 3.9, height, 0.0), Vector3(side * 4.75, height, 0.0), 0.17, GOLD, 0.15)
	signalMemoryText = text(holder, Vector3(0.0, -2.55, 0.1), "MEMORY 64%", 0.43, BLUE, 8.0, true)
	signalACState = Node3D.new()
	signalACState.name = "ACtoDC"
	holder.add_child(signalACState)
	text(signalACState, Vector3(-3.8, 2.2, 0.0), "AC", 0.9, CERAMIC, 2.8, true)
	text(signalACState, Vector3(3.8, 2.2, 0.0), "DC", 0.9, GOLD, 2.8, true)
	beam(signalACState, Vector3(2.4, -1.5, -0.1), Vector3(5.2, -1.5, -0.1), 0.13, GOLD, 0.2)

func buildCalendar(group: Node3D) -> void:
	plinth(group, Vector2(13.0, 10.0))
	var face: Dictionary = board(group, "TIME / REVERSE", 9.0, 6.0)
	var pivot: Node3D = face["pivot"]
	pivot.position = pivot.basis.x * 1.5
	var holder: Node3D = face["holder"]
	calendarDisplay = text(holder, Vector3(0.0, 0.2, 0.12), "A.D. 100", 1.55, CERAMIC, 8.0, true)
	text(holder, Vector3(0.0, -1.9, 0.12), "A.D.   →   B.C.", 0.65, GOLD, 8.0, true)
	for index: int in range(13):
		var tick: MeshInstance3D = box(group, Vector3(-5.4 + float(index) * 0.9, 0.1, 3.2), Vector3(0.12, 0.16, 1.4 if index % 3 == 0 else 0.65), CERAMIC)
		rotatePart(tick, "timeline-tick", index)
	beam(group, Vector3(-5.6, 0.10, 3.2), Vector3(5.6, 0.10, 3.2), 0.07, BLUE, 0.2)
	for side: float in [-1.0, 1.0]:
		var dial: MeshInstance3D = ring(group, Vector3(side * 5.2, 2.0, 0.0), 1.45, 0.22, SLATE, true)
		rotatePart(dial, "clock", int(side))

func buildUnite(group: Node3D) -> void:
	plinth(group)
	var cyanBeams: Array[Transform3D] = []
	var goldBeams: Array[Transform3D] = []
	var coneXforms: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		var targetBeams: Array[Transform3D] = cyanBeams if side < 0.0 else goldBeams
		for index: int in range(12):
			var p: float = float(index) / 12.0
			var q: float = float(index + 1) / 12.0
			var from: Vector3 = Vector3(side * 3.7 * (1.0 - p), 1.0 + p * 3.1, -3.7 + p * 7.4)
			var to: Vector3 = Vector3(side * 3.7 * (1.0 - q), 1.0 + q * 3.1, -3.7 + q * 7.4)
			targetBeams.append(_beamTransform(from, to, 0.14))
		for index: int in range(3):
			coneXforms.append(Transform3D(Basis.IDENTITY, Vector3(side * 3.7, 0.65, -3.7 + float(index) * 1.3)))
	createStaticMultiMesh(group, "UniteBeamsCyanMM", unitCube, material(CYAN, 0.35), cyanBeams)
	createStaticMultiMesh(group, "UniteBeamsGoldMM", unitCube, material(GOLD, 0.35), goldBeams)
	var uniteConeMesh: CylinderMesh = CylinderMesh.new()
	uniteConeMesh.bottom_radius = 0.4
	uniteConeMesh.top_radius = 0.15
	uniteConeMesh.height = 1.2
	uniteConeMesh.radial_segments = 16
	createStaticMultiMesh(group, "UniteConesMM", uniteConeMesh, material(SLATE), coneXforms)
	sphere(group, Vector3(0.0, 4.1, 3.7), Vector3.ONE * 0.65, CERAMIC, 0.65)
	ring(group, Vector3(0.0, 4.1, 3.7), 1.2, 0.12, CERAMIC, true, 0.2)

func leaf(parent: Node3D, position: Vector3, angle: float, color: Color, length: float = 1.0) -> void:
	var view: MeshInstance3D = sphere(parent, position, Vector3(0.35, 0.12, length), color)
	view.rotation.y = angle

func buildGarden(group: Node3D) -> void:
	plinth(group, Vector2(11.4, 9.2))
	const PROP_Z: float = 1.15
	var pedXforms: Array[Transform3D] = []
	var lineXforms: Array[Transform3D] = []
	for index: int in range(3):
		var x: float = -4.4 + float(index) * 4.4
		pedXforms.append(Transform3D(Basis.IDENTITY, Vector3(x, 0.45, PROP_Z)))
		lineXforms.append(_beamTransform(Vector3(x, 0.06, PROP_Z), Vector3(x, 0.06, 4.10), 0.09))
	lineXforms.append(_beamTransform(Vector3(-4.4, 0.06, 4.10), Vector3(4.4, 0.06, 4.10), 0.09))
	var pedMesh: CylinderMesh = CylinderMesh.new()
	pedMesh.bottom_radius = 1.1
	pedMesh.top_radius = 1.35
	pedMesh.height = 0.9
	pedMesh.radial_segments = 16
	createStaticMultiMesh(group, "GardenPedestalsMM", pedMesh, material(SLATE), pedXforms)
	createStaticMultiMesh(group, "GardenLinesMM", unitCube, material(GREEN, 0.2), lineXforms)
	var eggplant: MeshInstance3D = sphere(group, Vector3(-4.4, 2.2, PROP_Z), Vector3(1.6, 3.0, 1.5), Color("7f65a3"))
	eggplant.rotation.z = -0.23
	var leafXforms: Array[Transform3D] = []
	for index: int in range(5):
		leafXforms.append(Transform3D(Basis(Vector3.UP, float(index) * TAU / 5.0) * Basis.from_scale(Vector3(0.35, 0.12, 1.2)), Vector3(-4.4, 3.45, PROP_Z)))
	cone(group, Vector3(-4.4, 3.8, PROP_Z), 0.14, 0.09, 0.9, GREEN)
	sphere(group, Vector3(0.0, 2.0, PROP_Z), Vector3(2.7, 2.35, 2.7), Color("cd6470"))
	for index: int in range(6):
		leafXforms.append(Transform3D(Basis(Vector3.UP, float(index) * TAU / 6.0) * Basis.from_scale(Vector3(0.35, 0.12, 1.5)), Vector3(0.0, 3.05, PROP_Z)))
	createStaticMultiMesh(group, "GardenLeavesMM", unitSphere, material(GREEN), leafXforms)
	cone(group, Vector3(4.4, 1.7, PROP_Z), 1.05, 1.3, 2.5, CERAMIC)
	ring(group, Vector3(4.4, 3.0, PROP_Z), 1.24, 0.16, CERAMIC)
	sphere(group, Vector3(4.4, 2.95, PROP_Z), Vector3(2.15, 0.07, 2.15), Color("77584a"))
	ring(group, Vector3(5.8, 1.9, PROP_Z), 0.76, 0.23, CERAMIC, true)
	var cat: Node3D = Node3D.new()
	cat.position = Vector3(2.0, 0.0, 3.60)
	group.add_child(cat)
	var catBodyXforms: Array[Transform3D] = [
		Transform3D(Basis.from_scale(Vector3(1.3, 1.65, 1.2)), Vector3(0.0, 0.8, 0.0)),
		Transform3D(Basis.from_scale(Vector3(1.5, 1.3, 1.3)), Vector3(0.0, 1.9, 0.0)),
	]
	createStaticMultiMesh(cat, "CatBodyMM", unitSphere, material(CERAMIC), catBodyXforms)
	var earMesh: CylinderMesh = CylinderMesh.new()
	earMesh.bottom_radius = 0.32
	earMesh.top_radius = 0.0
	earMesh.height = 0.75
	earMesh.radial_segments = 16
	var earXforms: Array[Transform3D] = []
	var eyeXforms: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		earXforms.append(Transform3D(Basis(Vector3.BACK, -side * 0.2), Vector3(side * 0.48, 2.65, 0.0)))
		eyeXforms.append(Transform3D(Basis.from_scale(Vector3(0.12, 0.18, 0.06)), Vector3(side * 0.28, 2.0, 0.59)))
	createStaticMultiMesh(cat, "CatEarsMM", earMesh, material(CERAMIC), earXforms)
	createStaticMultiMesh(cat, "CatEyesMM", unitSphere, material(OBSIDIAN), eyeXforms)
	var tailXforms: Array[Transform3D] = [
		_beamTransform(Vector3(0.45, 0.4, -0.3), Vector3(1.7, 0.6, -0.8), 0.22),
		_beamTransform(Vector3(1.7, 0.6, -0.8), Vector3(1.7, 1.3, -0.8), 0.22),
	]
	createStaticMultiMesh(cat, "CatTailMM", unitCube, material(CERAMIC), tailXforms)
	rotatePart(cat, "cat")

func buildAngel(group: Node3D) -> void:
	plinth(group, Vector2(8.4, 7.6))
	var angel: Node3D = Node3D.new()
	angel.position.y = 2.3
	group.add_child(angel)
	cone(angel, Vector3(0.0, 0.4, 0.0), 1.0, 0.18, 2.1, CERAMIC)
	sphere(angel, Vector3(0.0, 1.8, 0.0), Vector3.ONE * 0.9, CERAMIC)
	ring(angel, Vector3(0.0, 2.6, 0.0), 0.85, 0.10, GOLD, false, 0.6)
	var featherXforms: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		for feather: int in range(6):
			var from: Vector3 = Vector3(side * 0.4, 0.5, 0.0)
			var to: Vector3 = Vector3(side * (2.0 + float(feather) * 0.45), 1.8 - float(feather) * 0.30, -0.15 * float(feather))
			featherXforms.append(_beamTransform(from, to, 0.35))
	createStaticMultiMesh(angel, "AngelFeathersMM", unitCube, material(CERAMIC), featherXforms)
	rotatePart(angel, "hover")

func buildConfiguration(group: Node3D) -> void:
	plinth(group, Vector2(11.4, 8.2))
	var holder: Node3D = Node3D.new()
	holder.position = Vector3(0.0, 3.5, 0.0)
	group.add_child(holder)
	faceHolder(group, holder)
	configurationGender = Node3D.new()
	configurationGender.name = "GenderConfiguration"
	holder.add_child(configurationGender)
	for side: float in [-1.0, 1.0]:
		var center: Vector3 = Vector3(side * 3.1, 0.0, 0.0)
		ring(configurationGender, center, 1.75, 0.20, CERAMIC, true)
		if side < 0.0:
			beam(configurationGender, center + Vector3.DOWN * 1.7, center + Vector3.DOWN * 3.0, 0.18, RED)
			beam(configurationGender, center + Vector3(-0.7, -2.4, 0.0), center + Vector3(0.7, -2.4, 0.0), 0.18, RED)
		else:
			beam(configurationGender, center + Vector3(1.2, 1.2, 0.0), center + Vector3(2.3, 2.3, 0.0), 0.18, BLUE)
			beam(configurationGender, center + Vector3(1.3, 2.3, 0.0), center + Vector3(2.3, 2.3, 0.0), 0.18, BLUE)
			beam(configurationGender, center + Vector3(2.3, 1.3, 0.0), center + Vector3(2.3, 2.3, 0.0), 0.18, BLUE)
	configurationDayNight = Node3D.new()
	configurationDayNight.name = "AMtoPMClock"
	configurationDayNight.set_meta("meaning", "Clock crosses noon from AM to PM; sun becomes moon")
	holder.add_child(configurationDayNight)
	ring(configurationDayNight, Vector3.ZERO, 2.7, 0.22, CERAMIC, true)
	for index: int in range(12):
		var angle: float = float(index) * TAU / 12.0
		beam(configurationDayNight, Vector3(sin(angle) * 2.2, cos(angle) * 2.2, 0.0), Vector3(sin(angle) * 2.5, cos(angle) * 2.5, 0.0), 0.10, GOLD)
	configurationSun = sphere(configurationDayNight, Vector3(-4.1, 0.0, 0.0), Vector3.ONE * 1.05, GOLD, 0.3)
	for index: int in range(8):
		var angle: float = float(index) * TAU / 8.0
		beam(configurationDayNight, Vector3(-4.1 + sin(angle) * 0.75, cos(angle) * 0.75, 0.0), Vector3(-4.1 + sin(angle) * 1.1, cos(angle) * 1.1, 0.0), 0.08, GOLD)
	configurationMoon = sphere(configurationDayNight, Vector3(4.1, 0.0, 0.0), Vector3.ONE * 1.45, BLUE, 0.1)
	sphere(configurationDayNight, Vector3(4.45, 0.25, 0.27), Vector3.ONE * 1.30, OBSIDIAN)
	configurationHand = Node3D.new()
	configurationHand.position.z = 0.22
	configurationDayNight.add_child(configurationHand)
	beam(configurationHand, Vector3.ZERO, Vector3(0.0, 2.0, 0.0), 0.12, CYAN, 0.25)
	sphere(configurationDayNight, Vector3(0.0, 0.0, 0.25), Vector3.ONE * 0.32, CERAMIC)
	configurationDisplay = text(holder, Vector3(0.0, 3.25, 0.15), "F  /  M", 0.7, GOLD, 9.0, true)

func buildVibration(group: Node3D) -> void:
	plinth(group, Vector2(13.5, 8.0))
	var rack: Node3D = Node3D.new()
	rack.name = "SpectrumRack"
	rack.rotation.y = 0.28
	group.add_child(rack)
	var padXforms: Array[Transform3D] = []
	var padScale: Basis = Basis.from_scale(Vector3(0.35, 0.1, 1.0))
	for index: int in range(19):
		var x: float = -5.7 + float(index) * 0.63
		var column: MeshInstance3D = box(rack, Vector3(x, 1.6, 0.0), Vector3(0.33, 3.0, 0.7), CYAN if index % 3 else CERAMIC, 0.2)
		rotatePart(column, "spectrum", index)
		padXforms.append(Transform3D(padScale, Vector3(x, 0.08, 1.4)))
	createStaticMultiMesh(rack, "SpectrumPadsMM", unitCube, material(SLATE), padXforms)
	beam(rack, Vector3(-6.1, 0.12, 0.0), Vector3(6.1, 0.12, 0.0), 0.06, GOLD, 0.2)

func buildIsolation(group: Node3D) -> void:
	plinth(group, Vector2(11.5, 9.5))
	var chambers: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		var tone: Color = Color("85e8ff") if side < 0.0 else Color("ff816f")
		var foot: Vector3 = Vector3(side * 2.45, 0.0, 0.0)
		var center: Vector3 = foot + Vector3.UP * 3.2
		cone(group, foot + Vector3.UP * 0.55, 2.08, 1.67, 1.10, Color("242136"))
		cone(group, foot + Vector3.UP * 5.65, 1.64, 1.15, 0.48, Color("514d6e"))
		batchRing(chambers, foot + Vector3.UP * 1.12, 1.55, 0.18, tone, false, 0.68)
		batchRing(chambers, foot + Vector3.UP * 5.39, 1.56, 0.16, GOLD)
		for z: float in [-1.0, 1.0]:
			for x: float in [-1.0, 1.0]:
				batchBox(chambers, center + Vector3(x * 1.21, 0.0, z * 1.21), Vector3(0.17, 4.7, 0.17), Color("827b9b"))
		var light: MeshInstance3D = sphere(group, center, Vector3.ONE * 1.86, tone, 0.84)
		light.mesh = buildOctahedronMesh(0.62)
		rotatePart(light, "paired-light", int(side))
		var halo: MeshInstance3D = ring(group, center, 1.4, 0.12, tone, false, 0.47)
		halo.rotation.z = 0.3 * side
		rotatePart(halo, "paired-light", int(side))
	batchBox(chambers, Vector3(0.0, 3.22, 0.0), Vector3(0.45, 6.44, 4.84), Color("161a35"))
	batchBox(chambers, Vector3(0.0, 6.52, 0.0), Vector3(0.5, 0.16, 4.84), RED, 0.55)
	for z: float in [-2.46, 2.46]:
		batchBox(chambers, Vector3(0.0, 3.22, z), Vector3(0.21, 6.44, 0.11), RED, 0.55)
	flushBatch(group, chambers, "Quarantine")

func trashGlideTimeAt(time: float) -> float:
	var glideU: float = smoothstep(118.95, 124.00, time)
	return lerpf(120.55, 125.10, glideU)

func trashWorldPosAt(time: float) -> Vector3:
	var along: Vector3 = Vector3(0.7071067812, 0.0, 0.7071067812)
	var sideVec: Vector3 = Vector3(-0.7071067812, 0.0, 0.7071067812)
	var tBin: float = trashGlideTimeAt(time)
	var roadCenter: Vector3
	if is_instance_valid(level) and is_instance_valid(level.mvGameplay):
		roadCenter = level.mvGameplay.sampleAt(tBin) as Vector3
	elif is_instance_valid(level):
		roadCenter = (level.routePosition(tBin) as Vector3) - Vector3.UP * 0.5
	else:
		roadCenter = along * (tBin * 9.899495)
	var baseSide: float = lerpf(12.6, 10.4, smoothstep(123.4, 125.00, tBin))
	var bypass60: float = exp(-pow((tBin - 123.10) / 0.92, 2.0))
	var sideOff: float = baseSide + bypass60 * 3.1
	var hoverBob: float = 1.54 + 0.14 * sin(time * 2.8)
	var dip60U: float = clampf((time - 124.20) / 0.34, 0.0, 1.0)
	var recoil60: float = -0.22 * sin(dip60U * PI) * (1.0 - 0.30 * dip60U)
	var swallowU: float = clampf((time - 124.92) / 0.40, 0.0, 1.0)
	var recoilHeart: float = -0.28 * sin(swallowU * PI) * (1.0 - 0.35 * swallowU)
	return roadCenter + sideVec * sideOff + Vector3.UP * (hoverBob + recoil60 + recoilHeart)

func trashMouthWorldAt(time: float) -> Vector3:
	return trashWorldPosAt(time) + Vector3.UP * (3.55 * TRASH_HOVER_SCALE)

func trashTransformAt(time: float) -> Transform3D:
	var along: Vector3 = Vector3(0.7071067812, 0.0, 0.7071067812)
	var across: Vector3 = Vector3.UP.cross(along).normalized()
	var glideSlope: float = smoothstep(118.95, 119.55, time) * (1.0 - smoothstep(123.45, 124.10, time))
	var pitchTilt: Basis = Basis(Vector3.RIGHT, 0.075 * glideSlope)
	return Transform3D(Basis(across, Vector3.UP, along) * pitchTilt * Basis.from_scale(Vector3.ONE * TRASH_HOVER_SCALE), trashWorldPosAt(time))

func createTrashHoverMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _getStoryAddShader()
	mat.set_shader_parameter(&"u_mode", 0.0)
	mat.set_shader_parameter(&"songTime", 0.0)
	mat.set_shader_parameter(&"disMix", 0.0)
	mat.set_shader_parameter(&"swallowPulse", 0.0)
	return mat

func updateTrashEffects(time: float) -> void:
	var swallowPulse: float = maxf(exp(-pow((time - 124.30) / 0.18, 2.0)) * 0.85, exp(-pow((time - 125.06) / 0.22, 2.0)))
	var disMix: float = smoothstep(122.05, 122.65, trashGlideTimeAt(time))
	if is_instance_valid(trashLidPivot):
		var openAmt: float = smoothstep(118.45, 119.08, time) * (1.0 - smoothstep(125.16, 125.50, time))
		var gulpExtra: float = 0.18 * smoothstep(124.05, 124.45, time) * (1.0 - smoothstep(125.08, 125.28, time))
		var breathe: float = 0.045 * sin(time * 4.2) * openAmt
		trashLidPivot.rotation.x = clampf(openAmt * (1.22 + gulpExtra) + breathe, 0.0, 1.48)
	if is_instance_valid(trashMouthRingMat):
		trashMouthRingMat.emission_energy_multiplier = 0.62 + 1.25 * swallowPulse
	if is_instance_valid(trashHoverGlowMat):
		trashHoverGlowMat.set_shader_parameter(&"songTime", time)
		trashHoverGlowMat.set_shader_parameter(&"disMix", disMix)
		trashHoverGlowMat.set_shader_parameter(&"swallowPulse", swallowPulse)

func buildTrash(group: Node3D) -> void:
	trashGroupNode = group
	group.global_transform = trashTransformAt(118.5)
	group.set_meta("anchor_side", -1.0)
	group.set_meta("anchor_radius", 2.8)
	var shell: Dictionary = batchNew()
	# Sleek hovering magnetic-levitation cradle (no static concrete pier)
	cone(group, Vector3(0.0, -0.18, 0.0), 1.62, 2.18, 0.36, Color("262140"))
	batchRing(shell, Vector3.UP * -0.02, 2.30, 0.15, Color("8a87ad"))
	batchRing(shell, Vector3.UP * -0.34, 1.68, 0.12, Color("dbaf83"))
	for finIdx: int in range(4):
		var fa: float = float(finIdx) * PI * 0.5 + PI * 0.25
		var fDir: Vector3 = Vector3(cos(fa), 0.0, sin(fa))
		batchBeam(shell, fDir * 1.75 + Vector3.UP * -0.22, fDir * 2.58 + Vector3.UP * -0.04, 0.16, Color("5a587a"))
		batchBox(shell, fDir * 2.60 + Vector3.UP * -0.04, Vector3(0.24, 0.18, 0.24), Color("dbaf83"), 0.25)
	# Iconic tapered MemoryBin shell & vertical ribs
	cone(group, Vector3(0.0, 1.8, 0.0), 1.65, 2.34, 3.6, Color("201a35"))
	batchRing(shell, Vector3.UP * 3.6, 2.33, 0.29, Color("dbaf83"))
	batchRing(shell, Vector3.UP * 0.25, 1.75, 0.28, Color("b69282"))
	batchBox(shell, Vector3(0.0, 3.62, 2.32), Vector3(0.76, 0.26, 0.26), Color("8a87ad"))
	for i: int in range(16):
		var spoke: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, float(i) * TAU / 16.0)
		batchBeam(shell, spoke * 1.79 + Vector3.UP * 0.51, spoke * 2.30 + Vector3.UP * 3.18, 0.28, Color("77759b"))
	flushBatch(group, shell, "MemoryBin")
	# Dedicated emissive mouth ring for heart-swallow feedback
	trashMouthRingMat = material(RED, 0.62).duplicate() as StandardMaterial3D
	var mouthRing: MeshInstance3D = ring(group, Vector3.UP * 3.64, 2.04, 0.11, RED, false, 0.62)
	mouthRing.material_override = trashMouthRingMat
	# Additive magnetic hover thruster ring with Wave 7 depth-fog distance fade
	trashHoverGlowMat = createTrashHoverMaterial()
	var hoverGlow: MeshInstance3D = ring(group, Vector3.UP * -0.44, 1.88, 0.14, CYAN, false, 0.0)
	hoverGlow.material_override = trashHoverGlowMat
	# Rear-hinged lid that opens wide for both erase acts and closes smoothly after swallowing the broken heart
	trashLidPivot = Node3D.new()
	trashLidPivot.name = "BinLidPivot"
	trashLidPivot.position = Vector3(0.0, 3.62, 2.25)
	group.add_child(trashLidPivot)
	var lid: MeshInstance3D = cone(trashLidPivot, Vector3(0.0, 0.16, -2.25), 2.43, 2.19, 0.36, Color("958dad"))
	ring(lid, Vector3(0.0, -0.19, 0.0), 1.74, 0.13, RED, false, 0.48)

func buildError(group: Node3D) -> void:
	plinth(group, Vector2(13.0, 10.0))
	var face: Dictionary = board(group, "REFERENCE / ACCESS", 11.5, 6.2)
	var holder: Node3D = face["holder"]
	var message: Label3D = text(holder, Vector3(0.0, 0.4, 0.12), "REFERENCE ERROR", 1.0, RED, 10.1)
	message.set_meta("error_message", true)
	text(holder, Vector3(0.0, -1.4, 0.12), "ACCESS DENIED", 0.54, CERAMIC, 9.0, true)
	for index: int in range(5):
		var block: MeshInstance3D = box(group, Vector3(-4.8 + float(index) * 2.4, 0.35, 3.0), Vector3(1.4, 0.6, 1.0), RED if index % 2 else SLATE)
		rotatePart(block, "error-block", index)

func addProtocolBox(listT: Array[Transform3D], monXform: Transform3D, localPos: Vector3, size: Vector3, localBasis: Basis = Basis.IDENTITY) -> void:
	listT.append(monXform * Transform3D(localBasis * Basis.from_scale(size), localPos))

func addProtocolBeam(listT: Array[Transform3D], monXform: Transform3D, fromLocal: Vector3, toLocal: Vector3, width: float, depth: float = -1.0) -> void:
	var delta: Vector3 = toLocal - fromLocal
	var length: float = delta.length()
	if length < 0.002:
		return
	var dir: Vector3 = delta / length
	var upVec: Vector3 = Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.96 else Vector3.UP
	var dVal: float = depth if depth > 0.0 else width
	addProtocolBox(listT, monXform, (fromLocal + toLocal) * 0.5, Vector3(width, dVal, length), Basis.looking_at(dir, upVec))

func buildProtocol(group: Node3D) -> void:
	protocolGroupNode = group
	protocolExecuteLabels.clear()
	protocolMonolithNodes.clear()
	protocolRigNode = Node3D.new()
	protocolRigNode.name = "ExecutionMonolithRig"
	group.add_child(protocolRigNode)

	var spineDir: Vector3 = level.routePosition(minf(158.90, level.duration)) - level.routePosition(147.80)
	spineDir.y = 0.0
	spineDir = spineDir.normalized() if spineDir.length_squared() > 0.0001 else Vector3(1.0, 0.0, 1.0).normalized()
	var spineAcross: Vector3 = Vector3.UP.cross(spineDir).normalized()

	# Shared smoked tempered-glass ExecutionScreen.gdshader material (0 texture samples)
	protocolScreenMaterial = ShaderMaterial.new()
	var execShader: Shader = load(EXECUTION_SCREEN_SHADER_PATH) as Shader
	if execShader != null:
		protocolScreenMaterial.shader = execShader
		protocolScreenMaterial.set_shader_parameter(&"u_song_time", 147.50)
		protocolScreenMaterial.set_shader_parameter(&"u_intensity", 1.0)
		protocolScreenMaterial.set_shader_parameter(&"u_chant_pulse", 0.0)

	# Heavy industrial PBR brushed-steel materials
	var steelArmorMat: StandardMaterial3D = StandardMaterial3D.new()
	steelArmorMat.albedo_color = Color("181d26")
	steelArmorMat.metallic = 0.78
	steelArmorMat.roughness = 0.34
	steelArmorMat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	steelArmorMat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var armorRibMat: StandardMaterial3D = StandardMaterial3D.new()
	armorRibMat.albedo_color = Color("2a3140")
	armorRibMat.metallic = 0.65
	armorRibMat.roughness = 0.42
	armorRibMat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	armorRibMat.cull_mode = BaseMaterial3D.CULL_DISABLED

	protocolVentMaterial = StandardMaterial3D.new()
	protocolVentMaterial.albedo_color = Color("4a1118")
	protocolVentMaterial.metallic = 0.35
	protocolVentMaterial.roughness = 0.48
	protocolVentMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	protocolVentMaterial.emission_enabled = true
	protocolVentMaterial.emission = Color("b82230")
	protocolVentMaterial.emission_energy_multiplier = 0.45

	var screenQuad: QuadMesh = QuadMesh.new()
	screenQuad.size = Vector2(16.5, 9.2)

	var armorTransforms: Array[Transform3D] = []
	var ribTransforms: Array[Transform3D] = []
	var ventTransforms: Array[Transform3D] = []

	# 4 Staggered Outer-Ring Heavy Industrial Execution Monoliths (lateralOffset = 40.0m, >= 3.5m clear of 9:16 max orbit camera)
	var monolithSpecs: Array[Dictionary] = [
		{"t": 149.5, "side": -1.0},
		{"t": 152.2, "side": 1.0},
		{"t": 155.0, "side": -1.0},
		{"t": 157.5, "side": 1.0},
	]
	var screenW: float = 16.5
	var screenH: float = 9.2
	var screenCenterY: float = 2.5 + screenH * 0.5
	var tilt8: Basis = Basis(Vector3.RIGHT, deg_to_rad(8.0))
	var hoodTilt: Basis = tilt8 * Basis(Vector3.RIGHT, deg_to_rad(22.0))

	for idx: int in range(monolithSpecs.size()):
		var spec: Dictionary = monolithSpecs[idx]
		var tAnchor: float = float(spec["t"])
		var side: float = float(spec["side"])
		var refPt: Vector3 = level.routePosition(tAnchor)
		var roadY: float = float(level.call("plateauHeightAt", tAnchor)) - 0.5 if level.has_method("plateauHeightAt") else (refPt.y - 0.5)
		var latOff: float = 40.0
		var worldPos: Vector3 = Vector3(refPt.x, roadY, refPt.z) + spineAcross * (side * latOff)
		while distanceToRoute(worldPos) < 40.5 and latOff < 52.0:
			latOff += 0.5
			worldPos = Vector3(refPt.x, roadY, refPt.z) + spineAcross * (side * latOff)
		var inwardDir: Vector3 = (-spineAcross * side).normalized()
		var rightVec: Vector3 = Vector3.UP.cross(inwardDir).normalized()
		var monBasis: Basis = Basis(rightVec, Vector3.UP, inwardDir)
		var monLocalPos: Vector3 = worldPos - group.global_position
		var monXform: Transform3D = Transform3D(monBasis, monLocalPos)

		var monNode: Node3D = Node3D.new()
		monNode.name = "ExecutionMonolith%02d" % (idx + 1)
		monNode.transform = monXform
		monNode.set_meta("execution_monolith", true)
		monNode.set_meta("lateral_offset", latOff)
		monNode.set_meta("anchor_time", tAnchor)
		protocolRigNode.add_child(monNode)
		protocolMonolithNodes.append(monNode)

		# 1. Heavy A-Frame Splayed Double Steel Towers (1.25m x 1.10m pylons rooted deep to -16.0m abyss)
		for legSide: float in [-1.0, 1.0]:
			var lx: float = legSide * 6.85
			# Front & rear A-frame splayed legs (height 28m spanning -16m..+12m)
			addProtocolBeam(armorTransforms, monXform, Vector3(lx + legSide * 1.45, -16.0, 1.85), Vector3(lx, 12.15, -0.35), 1.25, 1.10)
			addProtocolBeam(armorTransforms, monXform, Vector3(lx + legSide * 1.45, -16.0, -3.45), Vector3(lx, 12.15, -1.25), 1.25, 1.10)
			# Heavy stepped counterweight base plinths
			addProtocolBox(armorTransforms, monXform, Vector3(lx + legSide * 0.72, -0.65, -0.80), Vector3(3.4, 1.65, 5.8))
			addProtocolBox(ribTransforms, monXform, Vector3(lx + legSide * 0.72, 0.35, -0.80), Vector3(2.8, 0.55, 4.9))
			# Horizontal & diagonal A-frame bracing trusses
			for brY: float in [-9.5, -3.8, 1.65]:
				addProtocolBeam(ribTransforms, monXform, Vector3(lx + legSide * 0.85, brY, 1.25), Vector3(lx + legSide * 0.85, brY, -2.65), 0.44, 0.44)
			addProtocolBeam(ribTransforms, monXform, Vector3(lx + legSide * 1.05, -8.8, 1.10), Vector3(lx + legSide * 0.45, 1.65, -2.40), 0.36, 0.36)
		# Heavy cross-tower seismic tie girders behind housing
		addProtocolBeam(armorTransforms, monXform, Vector3(-7.4, 2.0, -1.35), Vector3(7.4, 2.0, -1.35), 0.95, 0.95)
		addProtocolBeam(armorTransforms, monXform, Vector3(-7.4, 11.9, -1.15), Vector3(7.4, 11.9, -1.15), 0.88, 0.88)
		addProtocolBeam(ribTransforms, monXform, Vector3(-6.85, 2.0, -1.45), Vector3(6.85, 11.8, -1.25), 0.48, 0.48)
		addProtocolBeam(ribTransforms, monXform, Vector3(6.85, 2.0, -1.45), Vector3(-6.85, 11.8, -1.25), 0.48, 0.48)

		# 2. Heavy Armored Screen Housing tilted downward 8 deg, physically recessing smoked glass by -0.38m
		var screenXform: Transform3D = monXform * Transform3D(tilt8, Vector3(0.0, screenCenterY, 0.0))
		# Main armor bulkhead behind glass
		addProtocolBox(armorTransforms, screenXform, Vector3(0.0, 0.0, -0.78), Vector3(screenW + 1.50, screenH + 1.45, 1.38))
		# Thick recessed armor surround projecting +0.38m in front of the glass plane
		addProtocolBox(armorTransforms, screenXform, Vector3(0.0, screenH * 0.5 + 0.46, 0.02), Vector3(screenW + 1.85, 0.92, 0.78))
		addProtocolBox(armorTransforms, screenXform, Vector3(0.0, -screenH * 0.5 - 0.46, 0.02), Vector3(screenW + 1.85, 0.92, 0.78))
		addProtocolBox(armorTransforms, screenXform, Vector3(-screenW * 0.5 - 0.48, 0.0, 0.02), Vector3(0.96, screenH + 0.4, 0.78))
		addProtocolBox(armorTransforms, screenXform, Vector3(screenW * 0.5 + 0.48, 0.0, 0.02), Vector3(0.96, screenH + 0.4, 0.78))
		# 45-degree chamfered inner armor ribs framing glass recess
		for cornerX: float in [-1.0, 1.0]:
			for cornerY: float in [-1.0, 1.0]:
				addProtocolBox(ribTransforms, screenXform, Vector3(cornerX * (screenW * 0.5 + 0.35), cornerY * (screenH * 0.5 + 0.35), 0.38), Vector3(1.45, 0.42, 0.36), Basis(Vector3.FORWARD, cornerX * cornerY * PI * 0.25))
		# Top anti-glare industrial sun-hood / visor
		var hoodXform: Transform3D = monXform * Transform3D(hoodTilt, Vector3(0.0, screenCenterY, 0.0) + tilt8 * Vector3(0.0, screenH * 0.5 + 0.78, 0.92))
		addProtocolBox(ribTransforms, hoodXform, Vector3.ZERO, Vector3(screenW + 2.1, 0.24, 1.65))
		# Physical 12-slot vertical industrial steel mullions dividing the bottom segment bar (uv.y 0.786..0.910 -> localY -3.77..-2.63)
		for divIdx: int in range(13):
			var dx: float = lerpf(-screenW * 0.46, screenW * 0.46, float(divIdx) / 12.0)
			addProtocolBox(ribTransforms, screenXform, Vector3(dx, -3.20, 0.09), Vector3(0.10, 1.24, 0.16))
		addProtocolBox(ribTransforms, screenXform, Vector3(0.0, -2.56, 0.10), Vector3(screenW * 0.94, 0.10, 0.18))
		addProtocolBox(ribTransforms, screenXform, Vector3(0.0, -3.84, 0.10), Vector3(screenW * 0.94, 0.10, 0.18))

		# 3. Side Crimson Cooling Louver Vent Banks (6 slots per flank)
		for flank: float in [-1.0, 1.0]:
			for louver: int in range(6):
				var ly: float = -3.0 + float(louver) * 1.22
				addProtocolBox(ventTransforms, screenXform, Vector3(flank * (screenW * 0.5 + 0.98), ly, -0.35), Vector3(0.24, 0.42, 0.95))

		# 4. Recessed Smoked Tempered Glass Screen (MeshInstance3D sharing ExecutionScreen.gdshader + u_monolith_id)
		var screenView: MeshInstance3D = MeshInstance3D.new()
		screenView.name = "RecessedExecutionScreen"
		screenView.mesh = screenQuad
		screenView.transform = Transform3D(tilt8, Vector3(0.0, screenCenterY, 0.0))
		screenView.material_override = protocolScreenMaterial
		screenView.set_instance_shader_parameter(&"u_monolith_id", float(idx))
		screenView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		monNode.add_child(screenView)

		# 5. Restrained Industrial Typography aligned to ExecutionScreen.gdshader reserve zones
		var textHolder: Node3D = Node3D.new()
		textHolder.name = "MonolithTypography"
		textHolder.transform = Transform3D(tilt8, Vector3(0.0, screenCenterY, 0.0))
		monNode.add_child(textHolder)
		var topHdr: Label3D = text(textHolder, Vector3(-screenW * 0.44, 3.68, 0.08), "// EMERGENCY PROTOCOL", 0.58, Color("7d98b5"), 12.5, false)
		topHdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		topHdr.visibility_range_end = 155.0
		var execLbl: Label3D = text(textHolder, Vector3(0.0, 0.32, 0.10), "EXECUTE", 2.38, Color("c6d4e0"), 14.0, true)
		execLbl.visibility_range_end = 165.0
		protocolExecuteLabels.append(execLbl)
		var botLine: Label3D = text(textHolder, Vector3(0.0, -2.18, 0.08), "0xEXEC :: THREAD_LOCK", 0.44, Color("7d98b5"), 12.0, false)
		botLine.visibility_range_end = 145.0

	# Flush all 4 monolith towers' steel armor, chamfered ribs, and crimson cooling vents into just 3 shared MultiMeshes!
	var mmSpecs: Array[Dictionary] = [
		{"name": "ExecutionArmorTowersMM", "t": armorTransforms, "mat": steelArmorMat},
		{"name": "ExecutionArmorRibsMM", "t": ribTransforms, "mat": armorRibMat},
		{"name": "ExecutionCoolingVentsMM", "t": ventTransforms, "mat": protocolVentMaterial},
	]
	for ms: Dictionary in mmSpecs:
		var tList: Array[Transform3D] = ms["t"]
		if tList.is_empty():
			continue
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = false
		mm.mesh = unitCube
		mm.instance_count = tList.size()
		for i: int in range(tList.size()):
			mm.set_instance_transform(i, tList[i])
		var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
		view.name = str(ms["name"])
		view.multimesh = mm
		view.material_override = ms["mat"] as Material
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		protocolRigNode.add_child(view)

	group.visible = false

func buildCount(group: Node3D) -> void:
	countGroup = group
	for side: float in [-1.0, 1.0]:
		box(group, Vector3(side * 5.2, 0.12, 0.0), Vector3(0.14, 0.18, 2.4), SLATE)
	var pivot: Node3D = Node3D.new()
	pivot.name = "ExecutionHeaderArch"
	pivot.rotation.y = PI
	pivot.visible = false
	group.add_child(pivot)
	executionHeaderArch = pivot
	countBoard = Node3D.new()
	countBoard.name = "TerminalDisplay"
	countBoard.position = Vector3(0.0, 7.8, 0.0)
	pivot.add_child(countBoard)
	var gantry: Dictionary = batchNew()
	batchBox(gantry, Vector3(0.0, 0.08, -0.22), Vector3(13.6, 3.95, 0.42), Color("250b25"))
	batchBox(gantry, Vector3(0.0, 2.05, 0.0), Vector3(13.6, 0.14, 0.17), GOLD, 0.51)
	batchBox(gantry, Vector3(0.0, -1.95, 0.0), Vector3(13.6, 0.11, 0.17), RED, 0.58)
	for side: float in [-1.0, 1.0]:
		for index: int in range(3):
			var x: float = side * (5.25 + 0.42 * index)
			batchBeam(gantry, Vector3(x - 0.24, -0.6, 0.05), Vector3(x + 0.24, 0.6, 0.05), 0.19, RED, 0.58)
		batchBox(gantry, Vector3(side * 6.8, 0.1, -0.12), Vector3(0.36, 4.6, 0.66), Color("ad3145"))
		beam(pivot, Vector3(side * 6.8, 0.0, 0.0), Vector3(side * 6.8, 10.25, 0.0), 0.28, Color("63344a"))
		box(pivot, Vector3(side * 6.8, 0.14, 0.0), Vector3(1.1, 0.28, 1.1), SLATE)
	flushBatch(countBoard, gantry, "ExecutionShutters")
	var countPier: Node3D = Node3D.new()
	countPier.name = "PierFoundation_ExecutionArch"
	storyFoundations.add_child(countPier)
	for side: float in [-1.0, 1.0]:
		box(countPier, Vector3(side * 6.8, -8.5, 0.0), Vector3(0.76, 17.0, 0.76), SLATE)
		beam(countPier, Vector3(side * 6.8, -1.6, 0.0), Vector3(side * 1.8, -4.8, 0.0), 0.32, SLATE)
	foundationLinks.append({"pier": countPier, "group": group, "target": pivot})
	countDisplay = text(countBoard, Vector3(0.0, 0.1, 0.06), "", 2.9, CERAMIC, 10.5)
	countDisplay.outline_size = 8
	countDisplay.outline_modulate = Color("380c1b")
	countCaption = text(countBoard, Vector3(0.0, -1.75, 0.06), "", 0.45, GOLD, 10.0)
	for index: int in range(6):
		var light: MeshInstance3D = box(countBoard, Vector3(-4.5 + float(index) * 1.8, -1.44, 0.06), Vector3(1.28, 0.1, 0.06), SLATE)
		countLights.append(light)
	displays.append({"holder": countBoard, "group": group})

func buildCountPortals() -> void:
	countPortals = Node3D.new()
	countPortals.name = "CountdownPortals"
	add_child(countPortals)
	for index: int in range(countCues.size()):
		var start: float = float(countCues[index]["start"])
		var point: Vector3 = level.routePosition(start)
		var heading: Vector3 = level.routePosition(minf(start + 0.45, level.duration)) - level.routePosition(maxf(0.0, start - 0.45))
		heading.y = 0.0
		heading = heading.normalized() if heading.length_squared() > 0.0001 else Vector3.FORWARD
		var across: Vector3 = Vector3.UP.cross(heading)
		var surface: Dictionary = level.floorSurfaceAt(point) as Dictionary
		var floorY: float = float(surface["position"].y) if not surface.is_empty() else point.y - 0.5
		var half: float = maxf(3.35, float(level.corridorHalfWidthAt(start)) + 1.65)
		for attempt: int in range(8):
			if distanceToRoute(point + across * half) >= 2.25 and distanceToRoute(point - across * half) >= 2.25:
				break
			half += 0.45
		var portal: Node3D = Node3D.new()
		portal.name = "CountdownPortal%d" % (index + 1)
		countPortals.add_child(portal)
		portal.global_transform = Transform3D(Basis(across, Vector3.UP, heading), Vector3(point.x, floorY, point.z))
		var meshes: Array[MeshInstance3D] = []
		for side: float in [-1.0, 1.0]:
			box(portal, Vector3(side * half, -8.4, 0.0), Vector3(0.58, 16.8, 0.58), Color("16202c"))
			box(portal, Vector3(side * half, -0.18, 0.0), Vector3(0.92, 0.36, 0.92), SLATE)
			beam(portal, Vector3(side * half, -1.4, 0.0), Vector3(side * 1.4, -3.8, 0.0), 0.24, Color("16202c"))
			meshes.append(beam(portal, Vector3(side * half, 0.0, 0.0), Vector3(side * half, 5.4, 0.0), 0.2, SLATE))
		meshes.append(beam(portal, Vector3(-half, 5.4, 0.0), Vector3(half, 5.4, 0.0), 0.12, SLATE))
		var face: Node3D = Node3D.new()
		face.position.y = 7.35
		portal.add_child(face)
		var nameplate: Dictionary = batchNew()
		batchBox(nameplate, Vector3(0.0, 0.0, -0.16), Vector3(7.6, 3.58, 0.30), Color("231832"))
		for side: float in [-1.0, 1.0]:
			batchBox(nameplate, Vector3(side * 3.8, 0.0, 0.0), Vector3(0.15, 3.66, 0.38), GOLD, 0.55)
			batchBox(nameplate, Vector3(0.0, side * 1.74, 0.0), Vector3(7.4, 0.08, 0.2), GOLD, 0.55)
		flushBatch(face, nameplate, "Call")
		text(face, Vector3(-3.18, 1.18, 0.07), "%02d" % (index + 1), 0.54, GOLD)
		text(face, Vector3(0.0, -1.1, 0.07), str(countCues[index].get("language", "")), 0.66, GOLD, 5.6)
		text(face, Vector3(0.0, 0.35, 0.07), str(countCues[index]["text"]), 2.15, CERAMIC, 5.4)
		countPortalParts.append({"meshes": meshes, "face": face, "state": -1})

func buildRecovery(group: Node3D) -> void:
	plinth(group, Vector2(8.8, 7.6))
	ring(group, Vector3(0.0, 3.4, 0.0), 3.0, 0.3, SLATE, true)
	for index: int in range(12):
		var angle: float = float(index) * TAU / 12.0
		box(group, Vector3(sin(angle) * 2.6, 3.4 + cos(angle) * 2.6, 0.06), Vector3(0.12, 0.32, 0.12), RED if index % 3 == 0 else GOLD)
	var hand: Node3D = Node3D.new()
	hand.position = Vector3(0.0, 3.4, 0.1)
	group.add_child(hand)
	beam(hand, Vector3.ZERO, Vector3(0.0, 2.2, 0.0), 0.12, CYAN, 0.25)
	rotatePart(hand, "rewind")
	for index: int in range(8):
		var piece: MeshInstance3D = box(group, Vector3(float(index % 2) * 0.9 - 0.45, 0.9 + float((index / 2) % 2) * 0.9, 2.3 + float(index / 4) * 0.9), Vector3.ONE * 0.75, BLUE)
		rotatePart(piece, "recover-piece", index)

func buildPassword(group: Node3D) -> void:
	plinth(group, Vector2(9.6, 7.6))
	var pivot: Node3D = Node3D.new()
	pivot.name = "PasswordLintel"
	pivot.rotation.y = faceYaw(group)
	group.add_child(pivot)
	ring(pivot, Vector3(-2.6, 3.2, 0.0), 1.9, 0.22, CERAMIC, true)
	beam(pivot, Vector3(-1.26, 1.86, 0.0), Vector3(0.0, 0.6, 0.0), 0.34, CERAMIC)
	var key: Node3D = Node3D.new()
	key.position = Vector3(2.6, 3.0, 0.0)
	pivot.add_child(key)
	ring(key, Vector3(0.0, 1.1, 0.0), 0.9, 0.23, GOLD, true)
	beam(key, Vector3(0.0, 0.2, 0.0), Vector3(0.0, -1.9, 0.0), 0.25, GOLD)
	box(key, Vector3(0.4, -1.2, 0.0), Vector3(0.8, 0.25, 0.25), GOLD)
	box(key, Vector3(0.4, -1.8, 0.0), Vector3(0.8, 0.25, 0.25), GOLD)
	rotatePart(key, "key")
	for side: float in [-1.0, 1.0]:
		beam(pivot, Vector3(side * 5.2, 0.0, 0.0), Vector3(side * 5.2, 7.6, 0.0), 0.18, CERAMIC)
	beam(pivot, Vector3(-5.2, 7.6, 0.0), Vector3(5.2, 7.6, 0.0), 0.18, CERAMIC)
	beam(pivot, Vector3(-5.2, 6.1, 0.0), Vector3(5.2, 6.1, 0.0), 0.05, GOLD, 0.2)
	var holder: Node3D = Node3D.new()
	holder.position = Vector3(0.0, 6.9, 0.0)
	pivot.add_child(holder)
	text(holder, Vector3.ZERO, "PASSWORD", 0.85, BLUE, 8.0, true)
	displays.append({"holder": holder, "group": group})

func heartPoint(angle: float) -> Vector3:
	return Vector3(16.0 * pow(sin(angle), 3.0) / 16.0, (13.0 * cos(angle) - 5.0 * cos(2.0 * angle) - 2.0 * cos(3.0 * angle) - cos(4.0 * angle)) / 16.0, 0.0)

func createExtrudedText3D(parent: Node3D, pos: Vector3, content: String, fontSize: int, depthVal: float, color: Color, glow: float = 0.45) -> MeshInstance3D:
	var tm: TextMesh = TextMesh.new()
	tm.text = content
	tm.font = textFont
	tm.font_size = fontSize
	tm.pixel_size = 0.015
	tm.depth = depthVal
	tm.curve_step = 1.2
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = tm
	view.position = pos
	view.material_override = material(color, glow)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
	return view

func buildOctahedronMesh(radius: float) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var topP: Vector3 = Vector3(0.0, radius * 1.28, 0.0)
	var botP: Vector3 = Vector3(0.0, -radius * 1.28, 0.0)
	var ringPts: Array[Vector3] = [
		Vector3(radius, 0.0, 0.0),
		Vector3(0.0, 0.0, radius),
		Vector3(-radius, 0.0, 0.0),
		Vector3(0.0, 0.0, -radius),
	]
	for i: int in range(4):
		var a: Vector3 = ringPts[i]
		var b: Vector3 = ringPts[(i + 1) % 4]
		var nTop: Vector3 = (b - topP).cross(a - topP).normalized()
		st.set_normal(nTop); st.add_vertex(topP)
		st.set_normal(nTop); st.add_vertex(b)
		st.set_normal(nTop); st.add_vertex(a)
		var nBot: Vector3 = (a - botP).cross(b - botP).normalized()
		st.set_normal(nBot); st.add_vertex(botP)
		st.set_normal(nBot); st.add_vertex(a)
		st.set_normal(nBot); st.add_vertex(b)
	return st.commit()

func createFresnelBeamConeMaterial(col: Color) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _getStoryAddShader()
	mat.set_shader_parameter(&"u_mode", 1.0)
	mat.set_shader_parameter(&"u_beam_color", Vector3(col.r, col.g, col.b))
	mat.set_shader_parameter(&"u_strength", 0.22)
	return mat

func buildHeart(group: Node3D) -> void:
	plinth(group)
	heartGroupNode = group
	var holder: Node3D = Node3D.new()
	holder.position = Vector3(0.0, 4.0, 0.0)
	group.add_child(holder)
	faceHolder(group, holder)
	algebraFormula = Node3D.new()
	algebraFormula.name = "LoveAlgebraInputs"
	algebraFormula.set_meta("expression", "(x² + y² - 1)³ - x²y³ = 0")
	algebraFormula.set_meta("meaning", "Implicit algebraic heart curve flanking the radiant heart sanctuary")
	algebraFormula.position = Vector3(-4.2, 0.6, 0.0)
	holder.add_child(algebraFormula)
	createExtrudedText3D(algebraFormula, Vector3.ZERO, "(x² + y² - 1)³ - x²y³ = 0", 36, 0.14, Color("f6d2c8"), 0.52)
	var heart: Node3D = Node3D.new()
	heart.name = "LoveAlgebraResult"
	holder.add_child(heart)
	heartResultNode = heart
	heartOutlineItems.clear()
	var redCount: int = 0
	var goldCount: int = 0
	for index: int in range(48):
		var a: Vector3 = heartPoint(float(index) * TAU / 48.0) * 3.7
		var b: Vector3 = heartPoint(float(index + 1) * TAU / 48.0) * 3.7
		var delta: Vector3 = b - a
		var mid: Vector3 = (a + b) * 0.5
		var helper: Vector3 = Vector3.RIGHT if absf(delta.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP
		var baseBasis: Basis = Basis.looking_at(delta, helper) * Basis.from_scale(Vector3(0.20, 0.20, delta.length()))
		var isGold: bool = (index % 6 == 0)
		var slot: int = goldCount if isGold else redCount
		if isGold:
			goldCount += 1
		else:
			redCount += 1
		heartOutlineItems.append({
			"origin": mid,
			"dir": mid.normalized(),
			"basis": baseBasis,
			"index": index,
			"gold": isGold,
			"slot": slot,
		})
	heartOutlineRedMM = createDynamicMultiMesh(heart, "HeartOutlineRedMM", redCount, RED, 0.25, false)
	heartOutlineGoldMM = createDynamicMultiMesh(heart, "HeartOutlineGoldMM", goldCount, GOLD, 0.25, false)
	buildHeartFacets(heart)
	sphere(heart, Vector3(0.0, -0.1, 0.2), Vector3.ONE * 0.75, CERAMIC, 0.6)
	rotatePart(heart, "heart")

func buildHeartFacets(heart: Node3D) -> void:
	heartFacetEdges.clear()
	var outline: PackedVector2Array = []
	for index: int in range(24):
		var point: Vector3 = heartPoint(float(index) * TAU / 24.0) * 3.7 * 0.78
		outline.append(Vector2(point.x, point.y))
	var indices: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
	for index: int in range(0, indices.size(), 3):
		var points: PackedVector3Array = []
		for corner: int in range(3):
			var point: Vector2 = outline[indices[index + corner]]
			points.append(Vector3(point.x, point.y, 0.04))
		var center: Vector3 = (points[0] + points[1] + points[2]) / 3.0
		var fragment: Node3D = Node3D.new()
		fragment.name = "HeartFacet_%02d" % (index / 3)
		fragment.position = center
		fragment.set_meta("heart_facet", true)
		heart.add_child(fragment)
		for corner: int in range(3):
			points[corner] -= center
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
		var mesh: ArrayMesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var face: MeshInstance3D = MeshInstance3D.new()
		face.name = "CeramicTriangle"
		face.mesh = mesh
		face.material_override = material(CERAMIC if (index / 3) % 3 != 0 else Color("9cabb1"))
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fragment.add_child(face)
		for corner: int in range(3):
			var from: Vector3 = points[corner] + Vector3.BACK * 0.035
			var to: Vector3 = points[(corner + 1) % 3] + Vector3.BACK * 0.035
			var edgeDelta: Vector3 = to - from
			var edgeLen: float = edgeDelta.length()
			if edgeLen > 0.0005:
				var edgeHelper: Vector3 = Vector3.RIGHT if absf(edgeDelta.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP
				var edgeXform: Transform3D = Transform3D(Basis.looking_at(edgeDelta, edgeHelper) * Basis.from_scale(Vector3(0.026, 0.026, edgeLen)), (from + to) * 0.5)
				heartFacetEdges.append({"fragment": fragment, "local": edgeXform})
		heartFacets.append(fragment)
		rotatePart(fragment, "heart-facet", index / 3)
	heartFacetEdgesMM = createDynamicMultiMesh(heart, "HeartFacetEdgesMM", heartFacetEdges.size(), CYAN, 0.12, false)

func buildShutdown(group: Node3D) -> void:
	plinth(group)
	for index: int in range(8):
		var piece: MeshInstance3D = box(group, Vector3(float(index % 2) * 1.7 - 0.85, 1.25 + float((index / 2) % 2) * 1.35, float(index / 4) * 1.7 - 0.85), Vector3.ONE * 1.22, CERAMIC if index % 3 else BLUE)
		rotatePart(piece, "shutdown-piece", index)
	for index: int in range(8):
		var cell: MeshInstance3D = box(group, Vector3(-4.5 + float(index) * 1.28, 0.25, 3.2), Vector3(0.74, 0.20, 0.65), CYAN, 0.2)
		rotatePart(cell, "shutdown-cell", index)

func placeRoadArch(archName: String, sampleTime: float, minHalf: float = 3.65, buildSubPiers: bool = true) -> Dictionary:
	var clampedTime: float = clampf(sampleTime, 0.0, level.duration)
	var point: Vector3 = level.routePosition(clampedTime)
	var heading: Vector3 = level.routePosition(minf(clampedTime + 0.42, level.duration)) - level.routePosition(maxf(0.0, clampedTime - 0.42))
	heading.y = 0.0
	heading = heading.normalized() if heading.length_squared() > 0.0001 else Vector3.FORWARD
	var across: Vector3 = Vector3.UP.cross(heading).normalized()
	var surface: Dictionary = level.floorSurfaceAt(point) as Dictionary
	var floorY: float = float(surface["position"].y) if not surface.is_empty() else point.y - 0.5
	var half: float = maxf(minHalf, float(level.corridorHalfWidthAt(clampedTime)) + 1.85)
	for _attempt: int in range(10):
		if distanceToRoute(point + across * half) >= 2.35 and distanceToRoute(point - across * half) >= 2.35:
			break
		half += 0.45
	var arch: Node3D = Node3D.new()
	arch.name = archName
	roadArchesRoot.add_child(arch)
	arch.global_transform = Transform3D(Basis(across, Vector3.UP, heading), Vector3(point.x, floorY, point.z))
	if buildSubPiers:
		var pierBatch: Dictionary = batchNew()
		for side: float in [-1.0, 1.0]:
			batchBox(pierBatch, Vector3(side * half, -7.8, 0.0), Vector3(0.48, 15.6, 0.48), Color("16202c"))
			batchBox(pierBatch, Vector3(side * half, 0.12, 0.0), Vector3(0.84, 0.24, 0.84), SLATE)
		flushBatch(arch, pierBatch, "Pier")
	var beamY: float = safeBeamHeightAt(clampedTime, floorY, 4.75)
	return {"node": arch, "half": half, "time": clampedTime, "floorY": floorY, "beamY": beamY, "point": point, "heading": heading, "across": across}

func buildRoadSynesthesiaArches() -> void:
	roadArchesRoot = Node3D.new()
	roadArchesRoot.name = "RoadSynesthesiaArches"
	add_child(roadArchesRoot)
	# 1. Power-Breaker Ring Arch ("Switch on the power line", 0.229-1.807s)
	var pwr: Dictionary = placeRoadArch("PowerBreakerArch", 1.65, 3.70, false)
	var pwrNode: Node3D = pwr["node"]
	var pwrHalf: float = float(pwr["half"])
	for side: float in [-1.0, 1.0]:
		beam(pwrNode, Vector3(side * pwrHalf, 0.0, 0.0), Vector3(side * pwrHalf, 4.95, 0.0), 0.22, OBSIDIAN)
		beam(pwrNode, Vector3(side * pwrHalf, 4.95, 0.0), Vector3(side * 1.75, 5.35, 0.0), 0.18, SLATE)
	var pwrRingMeshes: Array[MeshInstance3D] = []
	for seg: int in range(16):
		var a0: float = lerpf(PI * 0.20, PI * 1.80, float(seg) / 16.0)
		var a1: float = lerpf(PI * 0.20, PI * 1.80, float(seg + 1) / 16.0)
		var p0: Vector3 = Vector3(sin(a0) * 1.55, 5.35 + cos(a0) * 1.55, 0.0)
		var p1: Vector3 = Vector3(sin(a1) * 1.55, 5.35 + cos(a1) * 1.55, 0.0)
		pwrRingMeshes.append(beam(pwrNode, p0, p1, 0.18, CYAN, 0.45))
	var pwrBladePivot: Node3D = Node3D.new()
	pwrBladePivot.position = Vector3(0.0, 6.95, 0.0)
	pwrNode.add_child(pwrBladePivot)
	var pwrBladeMesh: MeshInstance3D = beam(pwrBladePivot, Vector3.ZERO, Vector3(0.0, -1.75, 0.0), 0.22, GOLD, 0.55)
	sphere(pwrBladePivot, Vector3.ZERO, Vector3.ONE * 0.34, CERAMIC, 0.35)
	synesthesiaArches.append({"kind": "power_breaker", "node": pwrNode, "start": -2.8, "end": 5.6, "pivot": pwrBladePivot, "blade": pwrBladeMesh, "rings": pwrRingMeshes})

	# 2. Protection Unfolding Shield Vault ("PROTECTION", 1.90-3.82s)
	var prot: Dictionary = placeRoadArch("ProtectionVaultArch", 3.25, 3.70, false)
	var protNode: Node3D = prot["node"]
	var protHalf: float = float(prot["half"])
	var protLeft: Node3D = Node3D.new()
	protLeft.position = Vector3(-protHalf, 0.0, 0.0)
	protNode.add_child(protLeft)
	beam(protLeft, Vector3.ZERO, Vector3(0.35, 3.6, 0.0), 0.22, CERAMIC)
	beam(protLeft, Vector3(0.35, 3.6, 0.0), Vector3(protHalf, 5.25, 0.0), 0.20, CYAN, 0.38)
	var protRight: Node3D = Node3D.new()
	protRight.position = Vector3(protHalf, 0.0, 0.0)
	protNode.add_child(protRight)
	beam(protRight, Vector3.ZERO, Vector3(-0.35, 3.6, 0.0), 0.22, CERAMIC)
	beam(protRight, Vector3(-0.35, 3.6, 0.0), Vector3(-protHalf, 5.25, 0.0), 0.20, CYAN, 0.38)
	synesthesiaArches.append({"kind": "protection_vault", "node": protNode, "start": 1.0, "end": 6.4, "left": protLeft, "right": protRight})

	# 3A. Point-Constellation XYZ Truss ("set of points -> DIMENSION", 29.81-33.38s)
	var pts: Dictionary = placeRoadArch("PointConstellationTruss", 32.15, 4.10, false)
	var ptsNode: Node3D = pts["node"]
	var ptsHalf: float = float(pts["half"])
	var ptsNodes: Array[Vector3] = [
		Vector3(-ptsHalf, 1.8, -1.2), Vector3(-ptsHalf, 1.8, 1.2),
		Vector3(ptsHalf, 1.8, -1.2), Vector3(ptsHalf, 1.8, 1.2),
		Vector3(-ptsHalf * 0.62, 4.75, -1.2), Vector3(-ptsHalf * 0.62, 4.75, 1.2),
		Vector3(ptsHalf * 0.62, 4.75, -1.2), Vector3(ptsHalf * 0.62, 4.75, 1.2)
	]
	for ptPos: Vector3 in ptsNodes:
		sphere(ptsNode, ptPos, Vector3.ONE * 0.38, GOLD, 0.45)
	var ptsPairs: Array[Vector2i] = [
		Vector2i(0, 1), Vector2i(2, 3), Vector2i(0, 4), Vector2i(1, 5), Vector2i(2, 6), Vector2i(3, 7),
		Vector2i(4, 5), Vector2i(6, 7), Vector2i(4, 6), Vector2i(5, 7), Vector2i(4, 7), Vector2i(5, 6)
	]
	var ptsBeams: Array[Dictionary] = []
	for bIdx: int in range(ptsPairs.size()):
		var pair: Vector2i = ptsPairs[bIdx]
		var bMesh: MeshInstance3D = beam(ptsNode, ptsNodes[pair.x], ptsNodes[pair.y], 0.11, CYAN if bIdx % 2 == 0 else GOLD, 0.42)
		ptsBeams.append({"mesh": bMesh, "baseScale": bMesh.scale, "index": bIdx})
	synesthesiaArches.append({"kind": "constellation", "node": ptsNode, "start": 28.8, "end": 36.2, "beams": ptsBeams})

	# 3B. 360-Degree Sweeping Drafting Compass Arch + T09 7-Ring Beat-Threading MultiMesh ("circle -> CIRCUMFERENCE", 33.4-37.2s)
	var cmp: Dictionary = placeRoadArch("CompassSweepArch", 35.85, 4.35, false)
	var cmpNode: Node3D = cmp["node"]
	var cmpHalf: float = float(cmp["half"])
	for side: float in [-1.0, 1.0]:
		beam(cmpNode, Vector3(side * (cmpHalf + 0.55), 0.0, 0.0), Vector3(0.0, 6.55, 0.0), 0.22, GOLD, 0.20)
	sphere(cmpNode, Vector3(0.0, 6.55, 0.0), Vector3.ONE * 0.54, CERAMIC, 0.40)
	var cmpArmPivot: Node3D = Node3D.new()
	cmpArmPivot.position = Vector3(0.0, 4.65, 0.0)
	cmpNode.add_child(cmpArmPivot)
	beam(cmpArmPivot, Vector3(0.0, 1.90, 0.0), Vector3(3.65, 0.0, 0.0), 0.14, GOLD, 0.55)
	sphere(cmpArmPivot, Vector3(3.65, 0.0, 0.0), Vector3.ONE * 0.30, CYAN, 0.65)
	var cmpArcSegs: Array[MeshInstance3D] = []
	for seg: int in range(24):
		var a0: float = float(seg) * TAU / 24.0
		var a1: float = float(seg + 1) * TAU / 24.0
		var r: float = 3.65
		var segMesh: MeshInstance3D = beam(cmpNode, Vector3(cos(a0) * r, 4.65, sin(a0) * r), Vector3(cos(a1) * r, 4.65, sin(a1) * r), 0.14, CYAN if seg % 2 == 0 else CERAMIC, 0.42)
		cmpArcSegs.append(segMesh)
	# T09: 7 beat-anchored Ring-Threading portals along 33.80..36.56s (single MultiMesh = +1 DC local, +0 DC at peaks, r >= hw+2.4m, top >= 5.2m)
	var ringTimes: Array[float] = [33.80, 34.26, 34.72, 35.18, 35.64, 36.10, 36.56]
	var ringBaseXforms: Array[Transform3D] = []
	var invCmp: Transform3D = cmpNode.transform.affine_inverse()
	for rIdx: int in range(ringTimes.size()):
		var rt: float = ringTimes[rIdx]
		var rPt: Vector3 = level.routePosition(rt)
		var rFwd: Vector3 = level.routePosition(minf(rt + 0.35, level.duration)) - level.routePosition(maxf(0.0, rt - 0.35))
		rFwd.y = 0.0
		rFwd = rFwd.normalized() if rFwd.length_squared() > 0.0001 else Vector3.FORWARD
		var rAcross: Vector3 = Vector3.UP.cross(rFwd).normalized()
		var rFloorY: float = level.heightAt(rt)
		var rRad: float = maxf(float(level.corridorHalfWidthAt(rt)) + 2.55, 4.55)
		var worldXform: Transform3D = Transform3D(Basis(rAcross, Vector3.UP, rFwd) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * (rRad / 4.55)), Vector3(rPt.x, rFloorY + 1.55, rPt.z))
		ringBaseXforms.append(invCmp * worldXform)
	var ringTorus: TorusMesh = TorusMesh.new()
	ringTorus.inner_radius = 4.42
	ringTorus.outer_radius = 4.66
	ringTorus.rings = 28
	ringTorus.ring_segments = 6
	var ringMM: MultiMesh = MultiMesh.new()
	ringMM.transform_format = MultiMesh.TRANSFORM_3D
	ringMM.use_colors = true
	ringMM.mesh = ringTorus
	ringMM.instance_count = ringBaseXforms.size()
	for rIdx: int in range(ringBaseXforms.size()):
		ringMM.set_instance_transform(rIdx, ringBaseXforms[rIdx])
		ringMM.set_instance_color(rIdx, CYAN if rIdx % 2 == 0 else GOLD)
	var ringMat: StandardMaterial3D = StandardMaterial3D.new()
	ringMat.vertex_color_use_as_albedo = true
	ringMat.vertex_color_is_srgb = true
	ringMat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ringMat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ringMMView: MultiMeshInstance3D = MultiMeshInstance3D.new()
	ringMMView.name = "CircumferenceRingThreadingMM"
	ringMMView.multimesh = ringMM
	ringMMView.material_override = ringMat
	ringMMView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cmpNode.add_child(ringMMView)
	synesthesiaArches.append({
		"kind": "compass_arch",
		"node": cmpNode,
		"start": 31.0,
		"end": 39.5,
		"arm": cmpArmPivot,
		"arcs": cmpArcSegs,
		"ringMM": ringMMView,
		"ringTimes": ringTimes,
		"ringBases": ringBaseXforms,
	})

	# 4A. Limit Calipers Arch ("infinity -> LIMITATIONS", 40.84-44.52s)
	var lim: Dictionary = placeRoadArch("LimitCalipersArch", 43.65, 3.85, true)
	var limNode: Node3D = lim["node"]
	var limHalf: float = float(lim["half"])
	for side: float in [-1.0, 1.0]:
		beam(limNode, Vector3(side * limHalf, 0.0, 0.0), Vector3(side * limHalf, 5.25, 0.0), 0.18, SLATE)
	beam(limNode, Vector3(-limHalf, 5.25, 0.0), Vector3(limHalf, 5.25, 0.0), 0.16, SLATE)
	var limLoop: Node3D = Node3D.new()
	limLoop.position = Vector3(0.0, 5.25, 0.0)
	limNode.add_child(limLoop)
	for seg: int in range(24):
		var a0: float = float(seg) * TAU / 24.0
		var a1: float = float(seg + 1) * TAU / 24.0
		beam(limLoop, Vector3(sin(a0) * 2.1, sin(a0 * 2.0) * 0.85, 0.0), Vector3(sin(a1) * 2.1, sin(a1 * 2.0) * 0.85, 0.0), 0.12, CYAN, 0.35)
	var limLeftJaw: Node3D = Node3D.new()
	limLeftJaw.position = Vector3(-limHalf, 5.25, 0.0)
	limNode.add_child(limLeftJaw)
	box(limLeftJaw, Vector3.ZERO, Vector3(0.32, 2.2, 0.36), RED, 0.35)
	var limRightJaw: Node3D = Node3D.new()
	limRightJaw.position = Vector3(limHalf, 5.25, 0.0)
	limNode.add_child(limRightJaw)
	box(limRightJaw, Vector3.ZERO, Vector3(0.32, 2.2, 0.36), RED, 0.35)
	synesthesiaArches.append({"kind": "limit_calipers", "node": limNode, "start": 40.5, "end": 45.4, "half": limHalf, "left": limLeftJaw, "right": limRightJaw})

	# 4B. AC -> DC Bi-Polar Commutator Arch ("AC to DC", 44.55-47.78s)
	var acdc: Dictionary = placeRoadArch("ACDCCommutatorArch", 47.15, 3.85, true)
	var acdcNode: Node3D = acdc["node"]
	var acdcHalf: float = float(acdc["half"])
	for seg: int in range(10):
		var y0: float = float(seg) * 0.48
		var y1: float = float(seg + 1) * 0.48
		beam(acdcNode, Vector3(-acdcHalf + sin(float(seg) * 1.1) * 0.32, y0, 0.0), Vector3(-acdcHalf + sin(float(seg + 1) * 1.1) * 0.32, y1, 0.0), 0.16, CYAN, 0.38)
	beam(acdcNode, Vector3(acdcHalf, 0.0, 0.0), Vector3(acdcHalf, 4.85, 0.0), 0.20, GOLD, 0.38)
	beam(acdcNode, Vector3(-acdcHalf, 4.85, 0.0), Vector3(acdcHalf, 4.85, 0.0), 0.16, CERAMIC)
	var acdcSwitch: Node3D = Node3D.new()
	acdcSwitch.position = Vector3(0.0, 4.85, 0.0)
	acdcNode.add_child(acdcSwitch)
	beam(acdcSwitch, Vector3.ZERO, Vector3(0.0, 1.65, 0.0), 0.20, GOLD, 0.50)
	var acdcFace: Node3D = Node3D.new()
	acdcFace.rotation.y = PI
	acdcNode.add_child(acdcFace)
	text(acdcFace, Vector3(acdcHalf - 0.85, 5.45, 0.05), "AC", 0.68, CYAN, 2.0, true)
	text(acdcFace, Vector3(-acdcHalf + 0.85, 5.45, 0.05), "DC", 0.68, GOLD, 2.0, true)
	synesthesiaArches.append({"kind": "acdc_switch", "node": acdcNode, "start": 44.2, "end": 49.0, "arm": acdcSwitch})

	# 5. "Dizzy, so dizzy" Counter-Rotating Gyroscope Rings (49.79-51.42s)
	var gyroTimes: Array[float] = [50.10, 50.65, 51.20]
	for gIdx: int in range(gyroTimes.size()):
		var gyro: Dictionary = placeRoadArch("DizzyGyroRing%d" % (gIdx + 1), gyroTimes[gIdx], 4.65, false)
		var gyroNode: Node3D = gyro["node"]
		var radiusVal: float = maxf(float(gyro["half"]) + 0.65, 4.75 + float(gIdx) * 0.38)
		var spinner: Node3D = Node3D.new()
		spinner.position = Vector3(0.0, 2.55, 0.0)
		gyroNode.add_child(spinner)
		ring(spinner, Vector3.ZERO, radiusVal, 0.18, CYAN if gIdx % 2 == 0 else GOLD, true, 0.42)
		for tickIdx: int in range(8):
			var tAng: float = float(tickIdx) * TAU / 8.0
			beam(spinner, Vector3(cos(tAng) * (radiusVal - 0.42), sin(tAng) * (radiusVal - 0.42), 0.0), Vector3(cos(tAng) * (radiusVal + 0.32), sin(tAng) * (radiusVal + 0.32), 0.0), 0.12, CERAMIC, 0.30)
		synesthesiaArches.append({"kind": "gyro_ring", "node": gyroNode, "start": 48.6, "end": 52.8, "spinner": spinner, "index": gIdx})

	# 6. "A.D. -> B.C." Backward-Revolving Epoch Dial Arches (53.75s & 54.95s)
	var epochTimes: Array[float] = [53.75, 54.95]
	var epochLabels: Array[String] = ["A.D.", "B.C."]
	for eIdx: int in range(2):
		var ep: Dictionary = placeRoadArch("EpochDialArch_%d" % eIdx, epochTimes[eIdx], 3.95, true)
		var epNode: Node3D = ep["node"]
		var epHalf: float = float(ep["half"])
		for side: float in [-1.0, 1.0]:
			beam(epNode, Vector3(side * epHalf, 0.0, 0.0), Vector3(side * epHalf, 5.25, 0.0), 0.20, SLATE)
		beam(epNode, Vector3(-epHalf, 5.25, 0.0), Vector3(epHalf, 5.25, 0.0), 0.18, CERAMIC)
		ring(epNode, Vector3(0.0, 5.55, 0.0), 1.85, 0.18, GOLD if eIdx == 1 else CYAN, true, 0.35)
		for rTick: int in range(12):
			var rAng: float = float(rTick) * TAU / 12.0
			beam(epNode, Vector3(sin(rAng) * 1.45, 5.55 + cos(rAng) * 1.45, 0.0), Vector3(sin(rAng) * 1.78, 5.55 + cos(rAng) * 1.78, 0.0), 0.09, CERAMIC)
		var epHand: Node3D = Node3D.new()
		epHand.position = Vector3(0.0, 5.55, 0.0)
		epNode.add_child(epHand)
		beam(epHand, Vector3.ZERO, Vector3(0.0, 1.52, 0.0), 0.13, GOLD if eIdx == 1 else CYAN, 0.45)
		var epFace: Node3D = Node3D.new()
		epFace.rotation.y = PI
		epNode.add_child(epFace)
		text(epFace, Vector3(0.0, 7.95, 0.08), epochLabels[eIdx], 0.86, GOLD if eIdx == 1 else CYAN, 3.6, true)
		synesthesiaArches.append({"kind": "epoch_dial", "node": epNode, "start": 51.0, "end": 57.6, "hand": epHand})

	# 7A. T08 White-Gold Sanctuary Canopy ("only god / proof of my EXISTENCE", 84.8-88.9s):
	# Floating white octahedron + dual counter-rotating concentric halos (inner white, outer gold) at Y >= 8.65m +
	# 3 low-poly Fresnel soft light-beam cones (+1 DC) + 87.80-87.94s Observer Paradox wireframe flicker.
	var ang: Dictionary = placeRoadArch("AngelWingCanopy", 88.10, 4.15, true)
	var angNode: Node3D = ang["node"]
	var angHalf: float = float(ang["half"])
	var octaY: float = 8.75
	var octaCrystal: MeshInstance3D = MeshInstance3D.new()
	octaCrystal.name = "ExistenceOctahedronCore"
	octaCrystal.mesh = buildOctahedronMesh(1.18)
	var octaMat: StandardMaterial3D = StandardMaterial3D.new()
	octaMat.albedo_color = Color("fcfaf5")
	octaMat.roughness = 0.22
	octaMat.metallic = 0.18
	octaMat.emission_enabled = true
	octaMat.emission = Color("fff7e6")
	octaMat.emission_energy_multiplier = 0.42
	octaCrystal.material_override = octaMat
	octaCrystal.position = Vector3(0.0, octaY, 0.0)
	octaCrystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	angNode.add_child(octaCrystal)

	var innerHaloPivot: Node3D = Node3D.new()
	innerHaloPivot.position = Vector3(0.0, octaY, 0.0)
	angNode.add_child(innerHaloPivot)
	var innerHaloMesh: MeshInstance3D = ring(innerHaloPivot, Vector3.ZERO, 2.05, 0.09, Color("fbf8f2"), true, 0.52)
	var outerHaloPivot: Node3D = Node3D.new()
	outerHaloPivot.position = Vector3(0.0, octaY, 0.0)
	angNode.add_child(outerHaloPivot)
	var outerHaloMesh: MeshInstance3D = ring(outerHaloPivot, Vector3.ZERO, 2.95, 0.11, GOLD, true, 0.56)

	# 3 low-poly Fresnel soft volumetric light-beam cones batched into 1 ArrayMesh (+1 DC, blend_add, depth_draw_never, 0 textures)
	var coneST: SurfaceTool = SurfaceTool.new()
	coneST.begin(Mesh.PRIMITIVE_TRIANGLES)
	var coneSpecs: Array[Dictionary] = [
		{"pos": Vector3(-7.6, 0.4, -1.5), "rBot": 2.4, "rTop": 0.45, "h": 14.5},
		{"pos": Vector3(7.6, 0.4, -1.5), "rBot": 2.4, "rTop": 0.45, "h": 14.5},
		{"pos": Vector3(0.0, 7.6, 0.0), "rBot": 3.2, "rTop": 0.55, "h": 12.5},
	]
	var cSegs: int = 12
	for csp: Dictionary in coneSpecs:
		var cBase: Vector3 = csp["pos"] as Vector3
		var rb: float = float(csp["rBot"])
		var rt: float = float(csp["rTop"])
		var ch: float = float(csp["h"])
		for sIdx: int in range(cSegs):
			var a0: float = float(sIdx) * TAU / float(cSegs)
			var a1: float = float(sIdx + 1) * TAU / float(cSegs)
			var n0: Vector3 = Vector3(cos(a0), 0.14, sin(a0)).normalized()
			var n1: Vector3 = Vector3(cos(a1), 0.14, sin(a1)).normalized()
			var b0: Vector3 = cBase + Vector3(cos(a0) * rb, 0.0, sin(a0) * rb)
			var b1: Vector3 = cBase + Vector3(cos(a1) * rb, 0.0, sin(a1) * rb)
			var t0: Vector3 = cBase + Vector3(cos(a0) * rt, ch, sin(a0) * rt)
			var t1: Vector3 = cBase + Vector3(cos(a1) * rt, ch, sin(a1) * rt)
			coneST.set_normal(n0); coneST.set_uv(Vector2(0.0, 0.0)); coneST.add_vertex(b0)
			coneST.set_normal(n1); coneST.set_uv(Vector2(1.0, 0.0)); coneST.add_vertex(b1)
			coneST.set_normal(n1); coneST.set_uv(Vector2(1.0, 1.0)); coneST.add_vertex(t1)
			coneST.set_normal(n0); coneST.set_uv(Vector2(0.0, 0.0)); coneST.add_vertex(b0)
			coneST.set_normal(n1); coneST.set_uv(Vector2(1.0, 1.0)); coneST.add_vertex(t1)
			coneST.set_normal(n0); coneST.set_uv(Vector2(0.0, 1.0)); coneST.add_vertex(t0)
	var beamConeMat: ShaderMaterial = createFresnelBeamConeMaterial(Color("fff1d0"))
	var beamConesView: MeshInstance3D = MeshInstance3D.new()
	beamConesView.name = "SanctuaryFresnelLightCones"
	beamConesView.mesh = coneST.commit()
	beamConesView.material_override = beamConeMat
	beamConesView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	angNode.add_child(beamConesView)

	var angLeft: Node3D = Node3D.new()
	angLeft.position = Vector3(-angHalf, 3.85, 0.0)
	angNode.add_child(angLeft)
	var angRight: Node3D = Node3D.new()
	angRight.position = Vector3(angHalf, 3.85, 0.0)
	angNode.add_child(angRight)
	for fIdx: int in range(6):
		var spanLen: float = angHalf + 0.15 - float(fIdx) * 0.35
		var liftY: float = 1.85 - float(fIdx) * 0.24
		beam(angLeft, Vector3.ZERO, Vector3(spanLen, liftY, float(fIdx) * 0.12), 0.26, CERAMIC, 0.18)
		beam(angRight, Vector3.ZERO, Vector3(-spanLen, liftY, float(fIdx) * 0.12), 0.26, CERAMIC, 0.18)
	for side: float in [-1.0, 1.0]:
		beam(angNode, Vector3(side * angHalf, 0.0, 0.0), Vector3(side * angHalf, 3.95, 0.0), 0.20, CERAMIC)
	synesthesiaArches.append({
		"kind": "angel_wings",
		"node": angNode,
		"start": 84.2,
		"end": 90.2,
		"left": angLeft,
		"right": angRight,
		"octa": octaCrystal,
		"octaMat": octaMat,
		"innerHalo": innerHaloPivot,
		"outerHalo": outerHaloPivot,
		"innerHaloMesh": innerHaloMesh,
		"outerHaloMesh": outerHaloMesh,
		"coneMat": beamConeMat,
	})

	# 7B. Sun-to-Moon AM/PM Meridian Arch ("From AM to PM", 95.15s)
	var ampm: Dictionary = placeRoadArch("AmPmMeridianArch", 95.15, 4.25, false)
	var ampmNode: Node3D = ampm["node"]
	var ampmHalf: float = float(ampm["half"])
	for seg: int in range(16):
		var a0: float = lerpf(0.0, PI, float(seg) / 16.0)
		var a1: float = lerpf(0.0, PI, float(seg + 1) / 16.0)
		beam(ampmNode, Vector3(cos(a0) * ampmHalf, sin(a0) * 5.35, 0.0), Vector3(cos(a1) * ampmHalf, sin(a1) * 5.35, 0.0), 0.16, GOLD if seg < 8 else BLUE, 0.28)
	var ampmArm: Node3D = Node3D.new()
	ampmArm.position = Vector3(0.0, 5.35, 0.0)
	ampmNode.add_child(ampmArm)
	beam(ampmArm, Vector3(-2.35, 0.0, 0.0), Vector3(2.35, 0.0, 0.0), 0.12, CERAMIC)
	sphere(ampmArm, Vector3(-2.45, 0.0, 0.0), Vector3.ONE * 0.72, GOLD, 0.55)
	sphere(ampmArm, Vector3(2.45, 0.0, 0.0), Vector3.ONE * 0.68, BLUE, 0.45)
	var ampmFace: Node3D = Node3D.new()
	ampmFace.rotation.y = PI
	ampmNode.add_child(ampmFace)
	text(ampmFace, Vector3(ampmHalf - 1.15, 5.65, 0.06), "AM", 0.72, GOLD, 2.2, true)
	text(ampmFace, Vector3(-ampmHalf + 1.15, 5.65, 0.06), "PM", 0.72, BLUE, 2.2, true)
	synesthesiaArches.append({"kind": "ampm_arch", "node": ampmNode, "start": 91.8, "end": 98.4, "arm": ampmArm})

	# 8A. 4x Vocal-Reactive Resonance Arches ("feel your VIBRATIONS", 104.6-108.4s)
	var resTimes: Array[float] = [104.60, 105.80, 106.85, 108.35]
	for rIdx: int in range(resTimes.size()):
		var res: Dictionary = placeRoadArch("ResonanceArch%d" % (rIdx + 1), resTimes[rIdx], 3.75, true)
		var resNode: Node3D = res["node"]
		var resHalf: float = float(res["half"])
		var bars: Array[MeshInstance3D] = []
		for side: float in [-1.0, 1.0]:
			beam(resNode, Vector3(side * resHalf, 0.0, 0.0), Vector3(side * resHalf, 4.85, 0.0), 0.18, CERAMIC)
			for bIdx: int in range(4):
				var bar: MeshInstance3D = box(resNode, Vector3(side * (resHalf + 0.45 + float(bIdx) * 0.36), 1.6, 0.0), Vector3(0.22, 2.4, 0.28), CYAN if bIdx % 2 == 0 else GOLD, 0.35)
				bars.append(bar)
		beam(resNode, Vector3(-resHalf, 4.85, 0.0), Vector3(resHalf, 4.85, 0.0), 0.16, CYAN, 0.32)
		synesthesiaArches.append({"kind": "resonance_arch", "node": resNode, "start": 103.0, "end": 111.5, "bars": bars, "index": rIdx})

	# 8B. T04 Split Semicircular "COMPLETION" Ring Arch (110.35s) with deliberate 15% top keystone gap
	# that drops weightlessly into the abyss on 1st "You have left" (111.922s)!
	var comp: Dictionary = placeRoadArch("CompletionRingArch", 110.35, 3.85, false)
	var compNode: Node3D = comp["node"]
	var compRadius: float = maxf(float(comp["half"]), 3.85)
	var compLeft: Node3D = Node3D.new()
	compLeft.position = Vector3(0.0, 2.85, 0.0)
	compNode.add_child(compLeft)
	var compRight: Node3D = Node3D.new()
	compRight.position = Vector3(0.0, 2.85, 0.0)
	compNode.add_child(compRight)
	for seg: int in range(2, 12):
		var aL0: float = lerpf(PI * 0.5, PI * 1.5, float(seg) / 12.0)
		var aL1: float = lerpf(PI * 0.5, PI * 1.5, float(seg + 1) / 12.0)
		beam(compLeft, Vector3(cos(aL0) * compRadius, sin(aL0) * 2.55, 0.0), Vector3(cos(aL1) * compRadius, sin(aL1) * 2.55, 0.0), 0.22, CYAN, 0.45)
	for seg: int in range(0, 10):
		var aR0: float = lerpf(-PI * 0.5, PI * 0.5, float(seg) / 12.0)
		var aR1: float = lerpf(-PI * 0.5, PI * 0.5, float(seg + 1) / 12.0)
		beam(compRight, Vector3(cos(aR0) * compRadius, sin(aR0) * 2.55, 0.0), Vector3(cos(aR1) * compRadius, sin(aR1) * 2.55, 0.0), 0.22, GOLD, 0.45)
	# Missing top 15% keystone segment hovering tantalizingly above the gap, then dropping at 111.922s!
	var compKeystone: Node3D = Node3D.new()
	compKeystone.position = Vector3(0.0, 2.85, 0.0)
	compNode.add_child(compKeystone)
	for seg: int in range(0, 2):
		var aKL0: float = lerpf(PI * 0.5, PI * 1.5, float(seg) / 12.0)
		var aKL1: float = lerpf(PI * 0.5, PI * 1.5, float(seg + 1) / 12.0)
		beam(compKeystone, Vector3(cos(aKL0) * compRadius, sin(aKL0) * 2.55, 0.0), Vector3(cos(aKL1) * compRadius, sin(aKL1) * 2.55, 0.0), 0.22, CERAMIC, 0.55)
	for seg: int in range(10, 12):
		var aKR0: float = lerpf(-PI * 0.5, PI * 0.5, float(seg) / 12.0)
		var aKR1: float = lerpf(-PI * 0.5, PI * 0.5, float(seg + 1) / 12.0)
		beam(compKeystone, Vector3(cos(aKR0) * compRadius, sin(aKR0) * 2.55, 0.0), Vector3(cos(aKR1) * compRadius, sin(aKR1) * 2.55, 0.0), 0.22, GOLD, 0.55)
	synesthesiaArches.append({"kind": "completion_ring", "node": compNode, "start": 108.2, "end": 113.5, "left": compLeft, "right": compRight, "keystone": compKeystone})

	# 9. 6x "You Have Left" Sky-Dropped Containment Cages (111.92-116.85s)
	var cageTimes: Array[float] = [111.92, 112.87, 113.82, 114.73, 115.68, 116.85]
	for cIdx: int in range(cageTimes.size()):
		var cg: Dictionary = placeRoadArch("IsolationSkyCage%d" % (cIdx + 1), cageTimes[cIdx], 3.70, false)
		var cgNode: Node3D = cg["node"]
		var cgHalf: float = float(cg["half"])
		var cgRig: Node3D = Node3D.new()
		cgNode.add_child(cgRig)
		var cgBatch: Dictionary = batchNew()
		for side: float in [-1.0, 1.0]:
			for zOff: float in [-0.95, 0.95]:
				batchBeam(cgBatch, Vector3(side * cgHalf, 0.0, zOff), Vector3(side * cgHalf, 4.65, zOff), 0.16, SLATE)
			batchBeam(cgBatch, Vector3(side * cgHalf, 4.65, -0.95), Vector3(side * cgHalf, 4.65, 0.95), 0.16, CERAMIC)
		for zOff: float in [-0.95, 0.95]:
			batchBeam(cgBatch, Vector3(-cgHalf, 4.65, zOff), Vector3(cgHalf, 4.65, zOff), 0.16, CERAMIC)
		flushBatch(cgRig, cgBatch, "CageFrame")
		var cgRedBar: MeshInstance3D = beam(cgRig, Vector3(-cgHalf, 4.42, 0.0), Vector3(cgHalf, 4.42, 0.0), 0.11, RED, 0.48)
		var cgRipple: MeshInstance3D = box(cgNode, Vector3(0.0, 0.04, 0.0), Vector3(cgHalf * 1.9, 0.03, 0.16), RED, 0.55)
		cgRipple.visible = false
		synesthesiaArches.append({"kind": "sky_cage", "node": cgNode, "start": 110.0, "end": 119.2, "rig": cgRig, "dropTime": cageTimes[cIdx], "redBar": cgRedBar, "ripple": cgRipple, "half": cgHalf})

	# 10. 6x Ultra-Wide Outer-Ring EXECUTION Industrial Gantries (+/-6.5m, top >= 7.5m, Rib01 >= 7.2m clear for 70% sign) + 6x Low Odd Scan Fins (<= 0.85m) + 2x Void Arches
	var scanTimes: Array[float] = []
	for ct: float in executionChantTimes:
		scanTimes.append(ct)
	scanTimes.append(164.78)
	scanTimes.append(169.05)
	var chantCount: int = executionChantTimes.size()
	for sIdx: int in range(scanTimes.size()):
		var isChantRib: bool = sIdx < chantCount
		var chantProgress: float = clampf(float(sIdx) / float(maxi(1, chantCount - 1)), 0.0, 1.0) if isChantRib else 1.0
		if isChantRib and (sIdx % 2 == 1):
			# Odd chant beats: low roadside scan fins strictly <= roadY + 0.78m (zero 360-deg camera occlusion!)
			var finArch: Dictionary = placeRoadArch("ExecutionScanFin%02d" % (sIdx + 1), scanTimes[sIdx], 2.55, false)
			var finNode: Node3D = finArch["node"]
			var finHalf: float = maxf(2.45, float(level.corridorHalfWidthAt(scanTimes[sIdx])) + 1.15)
			var finBatch: Dictionary = batchNew()
			for side: float in [-1.0, 1.0]:
				batchBox(finBatch, Vector3(side * finHalf, 0.32, 0.0), Vector3(0.26, 0.64, 1.15), Color("181d26"))
				batchBox(finBatch, Vector3(side * (finHalf - 0.14), 0.68, 0.0), Vector3(0.08, 0.10, 1.05), RED, 0.42 + chantProgress * 0.25)
			var finFlush: Dictionary = flushBatch(finNode, finBatch, "ScanFin", true)
			synesthesiaArches.append({
				"kind": "scan_fin",
				"node": finNode,
				"start": scanTimes[sIdx] - 5.2,
				"end": minf(158.95, scanTimes[sIdx] + 2.2),
				"hitTime": scanTimes[sIdx],
				"glowMats": finFlush["glowMats"],
				"escalate": chantProgress,
			})
			continue
		var minHalfW: float = 6.50 if isChantRib else 3.75
		var sc: Dictionary = placeRoadArch("ExecutionScanRib%02d" % (sIdx + 1), scanTimes[sIdx], minHalfW, true)
		var scNode: Node3D = sc["node"]
		var scHalf: float = maxf(minHalfW, float(sc["half"]))
		var scFloorY: float = float(sc["floorY"])
		# Rib01 @ 147.86s leaves >= 7.2m underside clearance for Item 8's double-sided 70% gantry sign; all 6 outer gantries >= 7.5m top
		var targetTopY: float = (8.25 if sIdx == 0 else 7.85) if isChantRib else 5.15
		var safeTopY: float = safeBeamHeightAt(scanTimes[sIdx], scFloorY, targetTopY)
		var strutColor: Color = Color("181d26").lerp(Color("3a1922"), chantProgress * 0.55) if isChantRib else SLATE
		var scBatch: Dictionary = batchNew()
		for side: float in [-1.0, 1.0]:
			batchBeam(scBatch, Vector3(side * (scHalf + 0.45), 0.0, 0.0), Vector3(side * scHalf, safeTopY, 0.0), 0.34 if isChantRib else 0.21, strutColor)
			batchBeam(scBatch, Vector3(side * (scHalf + 0.18), 0.4, 0.0), Vector3(side * (scHalf - 0.18), safeTopY - 0.35, 0.0), 0.09, RED, 0.30 + chantProgress * 0.32)
		flushBatch(scNode, scBatch, "ScanFrame")
		var topBar: MeshInstance3D = beam(scNode, Vector3(-scHalf, safeTopY, 0.0), Vector3(scHalf, safeTopY, 0.0), 0.26 if isChantRib else 0.19, RED, 0.45 + chantProgress * 0.25)
		var scanCurtain: MeshInstance3D = beam(scNode, Vector3(-(scHalf - 0.35), safeTopY - 0.28, 0.0), Vector3(scHalf - 0.35, safeTopY - 0.28, 0.0), 0.06, RED, 0.65)
		scanCurtain.visible = false
		var visStart: float = scanTimes[sIdx] - (5.6 if isChantRib else 3.2)
		var visEnd: float = minf(158.95, scanTimes[sIdx] + 2.4) if isChantRib else (scanTimes[sIdx] + 2.6)
		synesthesiaArches.append({
			"kind": "scan_rib",
			"node": scNode,
			"start": visStart,
			"end": visEnd,
			"hitTime": scanTimes[sIdx],
			"bar": topBar,
			"curtain": scanCurtain,
			"topY": safeTopY,
			"isChant": isChantRib,
			"escalate": chantProgress,
		})

	var rw: Dictionary = placeRoadArch("RewindClockArch", 171.20, 4.05, false)
	var rwNode: Node3D = rw["node"]
	var rwHalf: float = float(rw["half"])
	var rwBatch: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(rwBatch, Vector3(side * rwHalf, 0.0, 0.0), Vector3(side * rwHalf, 5.20, 0.0), 0.18, SLATE)
	batchBeam(rwBatch, Vector3(-rwHalf, 5.20, 0.0), Vector3(rwHalf, 5.20, 0.0), 0.16, CERAMIC)
	flushBatch(rwNode, rwBatch, "RewindFrame")
	ring(rwNode, Vector3(0.0, 5.45, 0.0), 1.75, 0.18, RED, true, 0.32)
	var rwHand: Node3D = Node3D.new()
	rwHand.position = Vector3(0.0, 5.45, 0.0)
	rwNode.add_child(rwHand)
	beam(rwHand, Vector3.ZERO, Vector3(0.0, 1.48, 0.0), 0.14, CYAN, 0.45)
	synesthesiaArches.append({"kind": "epoch_dial", "node": rwNode, "start": 168.8, "end": 175.4, "hand": rwHand})

	# 11. 7x Interlocking Left + Right Half-Heart Tunnel Arches ("algebraic expression of love -> LOVE x3", 185.65-192.15s)
	var heartTimes: Array[float] = [185.65, 186.85, 187.95, 188.95, 190.35, 191.45, 192.15]
	for hIdx: int in range(heartTimes.size()):
		var ht: Dictionary = placeRoadArch("HeartTunnelArch%d" % (hIdx + 1), heartTimes[hIdx], 4.15, false)
		var htNode: Node3D = ht["node"]
		var scaleX: float = maxf(float(ht["half"]) + 0.55, 4.45)
		var scaleY: float = 3.05
		var centerY: float = 3.40
		var leftRib: Node3D = Node3D.new()
		htNode.add_child(leftRib)
		var rightRib: Node3D = Node3D.new()
		htNode.add_child(rightRib)
		var leftBatch: Dictionary = batchNew()
		var rightBatch: Dictionary = batchNew()
		for seg: int in range(14):
			var aR0: float = lerpf(0.0, PI * 0.73, float(seg) / 14.0)
			var aR1: float = lerpf(0.0, PI * 0.73, float(seg + 1) / 14.0)
			var pR0: Vector3 = heartPoint(aR0)
			var pR1: Vector3 = heartPoint(aR1)
			batchBeam(rightBatch, Vector3(pR0.x * scaleX, centerY + pR0.y * scaleY, 0.0), Vector3(pR1.x * scaleX, centerY + pR1.y * scaleY, 0.0), 0.22, CERAMIC if seg % 3 != 0 else GOLD, 0.36)
			var aL0: float = lerpf(TAU, PI * 1.27, float(seg) / 14.0)
			var aL1: float = lerpf(TAU, PI * 1.27, float(seg + 1) / 14.0)
			var pL0: Vector3 = heartPoint(aL0)
			var pL1: Vector3 = heartPoint(aL1)
			batchBeam(leftBatch, Vector3(pL0.x * scaleX, centerY + pL0.y * scaleY, 0.0), Vector3(pL1.x * scaleX, centerY + pL1.y * scaleY, 0.0), 0.22, RED if seg % 4 != 0 else GOLD, 0.42)
		var endR: Vector3 = heartPoint(PI * 0.73)
		var endL: Vector3 = heartPoint(PI * 1.27)
		batchBeam(rightBatch, Vector3(endR.x * scaleX, centerY + endR.y * scaleY, 0.0), Vector3(endR.x * scaleX, 0.0, 0.0), 0.22, CERAMIC, 0.26)
		batchBeam(leftBatch, Vector3(endL.x * scaleX, centerY + endL.y * scaleY, 0.0), Vector3(endL.x * scaleX, 0.0, 0.0), 0.22, RED, 0.32)
		var heartMats: Array[StandardMaterial3D] = flushBatch(leftRib, leftBatch, "HeartLeft", true)["glowMats"]
		heartMats.append_array(flushBatch(rightRib, rightBatch, "HeartRight", true)["glowMats"])
		for mat: StandardMaterial3D in heartMats:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.cull_mode = BaseMaterial3D.CULL_BACK
		var lockCore: MeshInstance3D = sphere(rightRib, Vector3(0.0, centerY + 0.3125 * scaleY, 0.0), Vector3.ONE * 0.36, GOLD, 0.60)
		var htTime: float = heartTimes[hIdx]
		var finalHeart: bool = hIdx == heartTimes.size() - 1
		if finalHeart:
			var gem: MeshInstance3D = buildHeartJewel()
			gem.name = "LoveJewel"
			htNode.add_child(gem)
			gem.position = Vector3(0.0, 11.1, 0.0)
		var fadeEnd: float = 193.4 if finalHeart else minf(htTime + 1.05, loveTripleBeatTimes[0] - 0.05)
		synesthesiaArches.append({"kind": "heart_tunnel", "node": htNode, "start": maxf(183.8, htTime - 4.2), "end": fadeEnd, "lockTime": htTime, "left": leftRib, "right": rightRib, "lockCore": lockCore, "finalHeart": finalHeart, "glowMats": heartMats})

	# 12. Final Whispered "EXECUTION." Power-Off Ring Arch (205.62s — frames FinalPyramid directly on the final straight)
	var finPwr: Dictionary = placeRoadArch("FinalPowerOffArch", 205.62, 3.95, true)
	var finNode: Node3D = finPwr["node"]
	var finHalf: float = float(finPwr["half"])
	var finBatch: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(finBatch, Vector3(side * finHalf, 0.0, 0.0), Vector3(side * finHalf, 4.95, 0.0), 0.20, OBSIDIAN)
		batchBeam(finBatch, Vector3(side * finHalf, 4.95, 0.0), Vector3(side * 1.65, 5.30, 0.0), 0.16, GOLD, 0.28)
	for seg: int in range(16):
		var a0: float = lerpf(PI * 0.20, PI * 1.80, float(seg) / 16.0)
		var a1: float = lerpf(PI * 0.20, PI * 1.80, float(seg + 1) / 16.0)
		batchBeam(finBatch, Vector3(sin(a0) * 1.50, 5.30 + cos(a0) * 1.50, 0.0), Vector3(sin(a1) * 1.50, 5.30 + cos(a1) * 1.50, 0.0), 0.18, RED, 0.48)
	var finFlush: Dictionary = flushBatch(finNode, finBatch, "FinalPower", true)
	var finPivot: Node3D = Node3D.new()
	finPivot.position = Vector3(0.0, 6.85, 0.0)
	finNode.add_child(finPivot)
	var finBlade: MeshInstance3D = beam(finPivot, Vector3.ZERO, Vector3(0.0, -1.70, 0.0), 0.22, GOLD, 0.55)
	var finGlowMats: Array[StandardMaterial3D] = []
	finGlowMats.append_array(finFlush["glowMats"])
	if finBlade.material_override is StandardMaterial3D:
		finGlowMats.append(finBlade.material_override as StandardMaterial3D)
	synesthesiaArches.append({"kind": "power_off", "node": finNode, "start": 203.2, "end": 209.0, "pivot": finPivot, "glowMats": finGlowMats})

	buildExtendedSynesthesiaArches()

func buildHeartJewel() -> MeshInstance3D:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palette: Array[Color] = [Color("f45279"), Color("ff8792"), Color("db315e"), Color("ffd6ac"), Color("ffa595")]
	for i: int in range(32):
		var a: Vector3 = heartPoint(TAU * i / 32.0)
		var b: Vector3 = heartPoint(TAU * (i + 1) / 32.0)
		var p: Vector3 = a * 0.67 + Vector3.BACK * 0.24
		var q: Vector3 = b * 0.67 + Vector3.BACK * 0.24
		var corners: Array[Vector3] = [a, b, q, q, p, a, p, q, Vector3(0.0, -0.12, 0.41)]
		for f: int in range(3):
			var n: Vector3 = (corners[3*f+2] - corners[3*f]).cross(corners[3*f+1] - corners[3*f]).normalized()
			st.set_normal(n)
			st.set_color(palette[(i / 2 + f * 2) % palette.size()])
			for j: int in range(3):
				st.add_vertex(corners[3*f+j])
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = st.commit()
	var mat: StandardMaterial3D = batchSolidMaterial.duplicate() as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = Color("dd2650")
	view.material_override = mat
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return view

func buildExtendedSynesthesiaArches() -> void:
	# === Ch.01A: StartPowerGate (0.25s) & inner ProtectionShieldFrame (2.60s) ===
	var startGate: Dictionary = placeRoadArch("StartPowerGate", 0.25, 3.85, false)
	var sgNode: Node3D = startGate["node"]
	var sgHalf: float = float(startGate["half"])
	var sgBase: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(sgBase, Vector3(side * sgHalf, 0.0, 0.0), Vector3(side * sgHalf, 4.95, 0.0), 0.24, OBSIDIAN)
		batchBox(sgBase, Vector3(side * sgHalf, 0.14, 0.0), Vector3(0.82, 0.28, 0.82), SLATE)
	flushBatch(sgNode, sgBase, "StartGateBase")
	var sgBars: Array[MeshInstance3D] = []
	for segIdx: int in range(6):
		var barY: float = 0.65 + float(segIdx) * 0.70
		for side: float in [-1.0, 1.0]:
			sgBars.append(box(sgNode, Vector3(side * (sgHalf - 0.18), barY, 0.0), Vector3(0.14, 0.46, 0.22), CYAN, 0.55))
	synesthesiaArches.append({"kind": "start_power_gate", "node": sgNode, "start": -2.8, "end": 4.2, "bars": sgBars})

	var shFrame: Dictionary = placeRoadArch("ProtectionShieldFrame", 2.60, 3.85, false)
	var sfNode: Node3D = shFrame["node"]
	var sfHalf: float = float(shFrame["half"])
	var sfBeamY: float = float(shFrame["beamY"])
	var sfBatch: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(sfBatch, Vector3(side * sfHalf, 0.0, 0.0), Vector3(side * (sfHalf - 0.45), sfBeamY * 0.68, 0.0), 0.12, CYAN, 0.45)
		batchBeam(sfBatch, Vector3(side * (sfHalf - 0.45), sfBeamY * 0.68, 0.0), Vector3(0.0, sfBeamY + 0.65, 0.0), 0.12, CYAN, 0.55)
	var sfFlush: Dictionary = flushBatch(sfNode, sfBatch, "ShieldInner", true)
	synesthesiaArches.append({"kind": "shield_inner", "node": sfNode, "start": 0.6, "end": 5.6, "glowMats": sfFlush["glowMats"]})

	# === Ch.01B (4 arches): ObjectCreationGantry, ParameterBusArch, InitBufferGate, SimulationFramePortal ===
	var objGantry: Dictionary = placeRoadArch("ObjectCreationGantry", 6.65, 3.85, true)
	var ogNode: Node3D = objGantry["node"]
	var ogHalf: float = float(objGantry["half"])
	var ogTopY: float = safeBeamHeightAt(6.65, float(objGantry["floorY"]), 5.75)
	var ogBatch: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(ogBatch, Vector3(side * ogHalf, 0.0, 0.0), Vector3(side * ogHalf, ogTopY, 0.0), 0.22, OBSIDIAN)
		batchBox(ogBatch, Vector3(side * ogHalf, 2.25, 0.0), Vector3(0.95, 0.95, 0.95), SLATE)
	batchBeam(ogBatch, Vector3(-ogHalf, ogTopY, 0.0), Vector3(ogHalf, ogTopY, 0.0), 0.22, CERAMIC)
	batchBeam(ogBatch, Vector3(-ogHalf, ogTopY - 0.35, 0.0), Vector3(ogHalf, ogTopY - 0.35, 0.0), 0.08, CYAN, 0.42)
	flushBatch(ogNode, ogBatch, "GantryFrame")
	var ogDrops: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var payload: Node3D = Node3D.new()
		payload.position = Vector3(side * ogHalf, 2.25, 0.0)
		ogNode.add_child(payload)
		var pBatch: Dictionary = batchNew()
		var s: float = 0.52
		for cx: float in [-s, s]:
			for cz: float in [-s, s]:
				batchBeam(pBatch, Vector3(cx, -s, cz), Vector3(cx, s, cz), 0.07, CYAN, 0.58)
		for cy: float in [-s, s]:
			batchBeam(pBatch, Vector3(-s, cy, -s), Vector3(s, cy, -s), 0.07, GOLD, 0.52)
			batchBeam(pBatch, Vector3(-s, cy, s), Vector3(s, cy, s), 0.07, GOLD, 0.52)
			batchBeam(pBatch, Vector3(-s, cy, -s), Vector3(-s, cy, s), 0.07, GOLD, 0.52)
			batchBeam(pBatch, Vector3(s, cy, -s), Vector3(s, cy, s), 0.07, GOLD, 0.52)
		flushBatch(payload, pBatch, "WireCube")
		ogDrops.append(payload)
	synesthesiaArches.append({"kind": "object_gantry", "node": ogNode, "start": 2.4, "end": 10.6, "drops": ogDrops, "baseY": 2.25})

	var paramArch: Dictionary = placeRoadArch("ParameterBusArch", 8.85, 3.85, true)
	var paNode: Node3D = paramArch["node"]
	var paHalf: float = float(paramArch["half"])
	var paTopY: float = safeBeamHeightAt(8.85, float(paramArch["floorY"]), 5.25)
	var paBatch: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(paBatch, Vector3(side * paHalf, 0.0, 0.0), Vector3(side * paHalf, paTopY, 0.0), 0.20, OBSIDIAN)
	batchBeam(paBatch, Vector3(-paHalf, paTopY, 0.0), Vector3(paHalf, paTopY, 0.0), 0.24, SLATE)
	batchBox(paBatch, Vector3(0.0, paTopY, 0.0), Vector3(1.1, 0.72, 0.56), CERAMIC)
	flushBatch(paNode, paBatch, "ParamFrame")
	var paBars: Array[Dictionary] = []
	for side: float in [-1.0, 1.0]:
		for laneIdx: int in range(4):
			var barY: float = paTopY - 0.22 + float(laneIdx) * 0.16
			var barZ: float = -0.24 + float(laneIdx % 2) * 0.48
			var barMesh: MeshInstance3D = box(paNode, Vector3(side * (paHalf * 0.55), barY, barZ), Vector3(paHalf * 0.65, 0.08, 0.10), CYAN if laneIdx % 2 == 0 else GOLD, 0.52)
			paBars.append({"mesh": barMesh, "side": side, "lane": laneIdx, "baseY": barY, "baseZ": barZ, "half": paHalf})
	synesthesiaArches.append({"kind": "parameter_bus", "node": paNode, "start": 5.2, "end": 12.8, "bars": paBars})

	var initGate: Dictionary = placeRoadArch("InitBufferGate", 10.55, 3.85, true)
	var igNode: Node3D = initGate["node"]
	var igHalf: float = float(initGate["half"])
	var igTopY: float = safeBeamHeightAt(10.55, float(initGate["floorY"]), 5.20)
	var igBatch: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(igBatch, Vector3(side * igHalf, 0.0, 0.0), Vector3(side * igHalf, igTopY, 0.0), 0.20, OBSIDIAN)
	batchBeam(igBatch, Vector3(-igHalf, igTopY + 0.35, 0.0), Vector3(igHalf, igTopY + 0.35, 0.0), 0.14, CERAMIC)
	batchBeam(igBatch, Vector3(-igHalf, igTopY - 0.35, 0.0), Vector3(igHalf, igTopY - 0.35, 0.0), 0.14, SLATE)
	flushBatch(igNode, igBatch, "InitFrame")
	var igCells: Array[MeshInstance3D] = []
	for cellIdx: int in range(6):
		var cx: float = lerpf(-igHalf + 1.1, igHalf - 1.1, float(cellIdx) / 5.0)
		igCells.append(box(igNode, Vector3(cx, igTopY, 0.0), Vector3(0.75, 0.44, 0.18), SLATE))
	synesthesiaArches.append({"kind": "init_buffer", "node": igNode, "start": 7.0, "end": 14.4, "cells": igCells})

	var simPortal: Dictionary = placeRoadArch("SimulationFramePortal", 14.15, 4.05, false)
	var spNode: Node3D = simPortal["node"]
	var spHalf: float = float(simPortal["half"])
	var spTopY: float = safeBeamHeightAt(14.15, float(simPortal["floorY"]), 5.40)
	var spFoldPivot: Node3D = Node3D.new()
	spNode.add_child(spFoldPivot)
	var spBatch: Dictionary = batchNew()
	for zOff: float in [-1.25, 1.25]:
		for side: float in [-1.0, 1.0]:
			batchBeam(spBatch, Vector3(side * spHalf, 0.0, zOff), Vector3(side * spHalf, spTopY, zOff), 0.16, CYAN, 0.48)
		batchBeam(spBatch, Vector3(-spHalf, spTopY, zOff), Vector3(spHalf, spTopY, zOff), 0.16, CERAMIC, 0.25)
	for side: float in [-1.0, 1.0]:
		batchBeam(spBatch, Vector3(side * spHalf, spTopY, -1.25), Vector3(side * spHalf, spTopY, 1.25), 0.16, GOLD, 0.45)
		batchBeam(spBatch, Vector3(side * spHalf, 0.0, -1.25), Vector3(side * spHalf, 0.0, 1.25), 0.16, SLATE)
	flushBatch(spFoldPivot, spBatch, "SimCube")
	synesthesiaArches.append({"kind": "sim_portal", "node": spNode, "start": 10.2, "end": 18.0, "pivot": spFoldPivot})

	# === Ch.01C (4 arches, C1 ZERO-OCCLUSION high open-cantilevered ribs): DropRunwayRib1..4 ===
	var dropRibTimes: Array[float] = [16.80, 19.80, 22.80, 26.20]
	for dIdx: int in range(dropRibTimes.size()):
		var dt: float = dropRibTimes[dIdx]
		var dr: Dictionary = placeRoadArch("DropRunwayRib%d" % (dIdx + 1), dt, 4.25, true)
		var drNode: Node3D = dr["node"]
		var drHalf: float = float(dr["half"])
		var drTopY: float = safeBeamHeightAt(dt, float(dr["floorY"]), 6.40)
		var leanOut: float = tan(deg_to_rad(22.0)) * drTopY
		var drBatch: Dictionary = batchNew()
		var ribAccent: Color = CYAN if dIdx < 2 else GOLD
		for side: float in [-1.0, 1.0]:
			var basePt: Vector3 = Vector3(side * drHalf, 0.0, 0.0)
			var tipPt: Vector3 = Vector3(side * (drHalf + leanOut), drTopY, 0.0)
			batchBeam(drBatch, basePt, tipPt, 0.17, OBSIDIAN)
			batchBeam(drBatch, basePt + Vector3(side * 0.28, 0.25, 0.0), tipPt + Vector3(-side * 0.18, -0.25, 0.0), 0.08, ribAccent, 0.55)
			batchBox(drBatch, Vector3(side * (drHalf + 0.55), 0.42, 0.0), Vector3(0.72, 0.18, 1.35), ribAccent, 0.42)
		# Ultra-fine high-clearance overhead energy filament (+6.4m) - zero C1 sightline occlusion
		batchBeam(drBatch, Vector3(-(drHalf + leanOut), drTopY, 0.0), Vector3(drHalf + leanOut, drTopY, 0.0), 0.055, ribAccent, 0.62)
		var drFlush: Dictionary = flushBatch(drNode, drBatch, "DropRib", true)
		synesthesiaArches.append({"kind": "drop_runway_rib", "node": drNode, "start": dt - 6.8, "end": dt + 5.2, "index": dIdx, "hitTime": dt, "glowMats": drFlush["glowMats"]})

	# === Ch.02A: DimensionAxisRing (30.80s) ===
	var dimArch: Dictionary = placeRoadArch("DimensionAxisRing", 30.80, 4.10, false)
	var daNode: Node3D = dimArch["node"]
	var daHalf: float = float(dimArch["half"])
	var daTopY: float = safeBeamHeightAt(30.80, float(dimArch["floorY"]), 5.45)
	var daBase: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(daBase, Vector3(side * daHalf, 0.0, 0.0), Vector3(side * daHalf, daTopY, 0.0), 0.14, SLATE)
	flushBatch(daNode, daBase, "DimPosts")
	var daRingX: Node3D = Node3D.new()
	daRingX.position = Vector3(0.0, daTopY, 0.0)
	daNode.add_child(daRingX)
	ring(daRingX, Vector3.ZERO, 2.05, 0.10, RED, true, 0.45)
	var daRingY: Node3D = Node3D.new()
	daRingY.position = Vector3(0.0, daTopY, 0.0)
	daNode.add_child(daRingY)
	ring(daRingY, Vector3.ZERO, 2.35, 0.10, GREEN, false, 0.45)
	var daRingZ: Node3D = Node3D.new()
	daRingZ.position = Vector3(0.0, daTopY, 0.0)
	daNode.add_child(daRingZ)
	var zRingMesh: MeshInstance3D = ring(daRingZ, Vector3.ZERO, 2.65, 0.10, CYAN, true, 0.50)
	zRingMesh.rotation.y = PI * 0.5
	synesthesiaArches.append({"kind": "dimension_axis", "node": daNode, "start": 27.6, "end": 35.2, "rx": daRingX, "ry": daRingY, "rz": daRingZ})

	# === Ch.02B (3 arches): SineWaveCanopy1, SineWaveCanopy2, InfinityExpansionHalo ===
	var sineTimes: Array[float] = [38.10, 39.45]
	for swIdx: int in range(sineTimes.size()):
		var swt: float = sineTimes[swIdx]
		var sw: Dictionary = placeRoadArch("SineWaveCanopy%d" % (swIdx + 1), swt, 3.95, true)
		var swNode: Node3D = sw["node"]
		var swHalf: float = float(sw["half"])
		var swBaseY: float = safeBeamHeightAt(swt, float(sw["floorY"]), 5.20)
		var swFrame: Dictionary = batchNew()
		for side: float in [-1.0, 1.0]:
			batchBeam(swFrame, Vector3(side * swHalf, 0.0, 0.0), Vector3(side * swHalf, swBaseY + 1.1, 0.0), 0.16, SLATE)
		flushBatch(swNode, swFrame, "SineFrame")
		var swNodesMM: MultiMeshInstance3D = createDynamicMultiMesh(swNode, "SineNodesMM", 16, CYAN, 0.58)
		var swTangent: Node3D = Node3D.new()
		swTangent.position = Vector3(0.0, swBaseY + 0.95, 0.0)
		swNode.add_child(swTangent)
		beam(swTangent, Vector3(-swHalf * 0.78, 0.0, 0.0), Vector3(swHalf * 0.78, 0.0, 0.0), 0.14, GOLD, 0.58)
		sphere(swTangent, Vector3.ZERO, Vector3.ONE * 0.28, CERAMIC, 0.55)
		synesthesiaArches.append({"kind": "sine_canopy", "node": swNode, "start": swt - 4.2, "end": swt + 4.4, "mm": swNodesMM, "tangent": swTangent, "half": swHalf, "baseY": swBaseY, "index": swIdx})

	var infHalo: Dictionary = placeRoadArch("InfinityExpansionHalo", 41.95, 4.05, true)
	var ihNode: Node3D = infHalo["node"]
	var ihHalf: float = float(infHalo["half"])
	var ihTopY: float = safeBeamHeightAt(41.95, float(infHalo["floorY"]), 5.45)
	var ihBase: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(ihBase, Vector3(side * ihHalf, 0.0, 0.0), Vector3(side * ihHalf, ihTopY, 0.0), 0.18, SLATE)
	flushBatch(ihNode, ihBase, "InfPosts")
	var ihLoop: Node3D = Node3D.new()
	ihLoop.position = Vector3(0.0, ihTopY, 0.0)
	ihNode.add_child(ihLoop)
	var ihLoopBatch: Dictionary = batchNew()
	for seg: int in range(32):
		var a0: float = float(seg) * TAU / 32.0
		var a1: float = float(seg + 1) * TAU / 32.0
		batchBeam(ihLoopBatch, Vector3(sin(a0) * 3.1, sin(a0 * 2.0) * 1.15, 0.0), Vector3(sin(a1) * 3.1, sin(a1 * 2.0) * 1.15, 0.0), 0.16, CYAN, 0.55)
	var ihFlush: Dictionary = flushBatch(ihLoop, ihLoopBatch, "InfLoop", true)
	synesthesiaArches.append({"kind": "infinity_halo", "node": ihNode, "start": 38.4, "end": 44.8, "loop": ihLoop, "glowMats": ihFlush["glowMats"]})

	# === Ch.03B (7 arches): UniteAqueductArch1-2, FastForwardChevron1-3, TrappedSimulationCube, GardenThresholdFrame ===
	var uniteTimes: Array[float] = [56.55, 58.15]
	for uIdx: int in range(uniteTimes.size()):
		var ut: float = uniteTimes[uIdx]
		var ua: Dictionary = placeRoadArch("UniteAqueductArch%d" % (uIdx + 1), ut, 4.35, uIdx == 0)
		var uaNode: Node3D = ua["node"]
		var uaHalf: float = float(ua["half"])
		var uaTopY: float = safeBeamHeightAt(ut, float(ua["floorY"]), 5.20)
		var leftCh: Node3D = Node3D.new()
		uaNode.add_child(leftCh)
		var rightCh: Node3D = Node3D.new()
		uaNode.add_child(rightCh)
		var lBatch: Dictionary = batchNew()
		var rBatch: Dictionary = batchNew()
		for seg: int in range(10):
			var p0: float = float(seg) / 10.0
			var p1: float = float(seg + 1) / 10.0
			var lx0: float = lerpf(-uaHalf - 0.6, 0.0, p0)
			var lx1: float = lerpf(-uaHalf - 0.6, 0.0, p1)
			var y0: float = sin(p0 * PI * 0.5) * uaTopY
			var y1: float = sin(p1 * PI * 0.5) * uaTopY
			batchBeam(lBatch, Vector3(lx0, y0, 0.0), Vector3(lx1, y1, 0.0), 0.20, CYAN, 0.52)
			batchBeam(rBatch, Vector3(-lx0, y0, 0.0), Vector3(-lx1, y1, 0.0), 0.20, GOLD, 0.52)
		flushBatch(leftCh, lBatch, "UniteLeft")
		flushBatch(rightCh, rBatch, "UniteRight")
		var uCore: MeshInstance3D = sphere(uaNode, Vector3(0.0, uaTopY, 0.0), Vector3.ONE * 0.62, CERAMIC, 0.72)
		synesthesiaArches.append({"kind": "unite_aqueduct", "node": uaNode, "start": 55.45 if uIdx == 0 else 55.65, "end": ut + 4.8, "left": leftCh, "right": rightCh, "core": uCore, "hitTime": ut})

	var ffTimes: Array[float] = [61.15, 63.20, 65.70]
	for ffIdx: int in range(ffTimes.size()):
		var fft: float = ffTimes[ffIdx]
		var ff: Dictionary = placeRoadArch("FastForwardChevron%d" % (ffIdx + 1), fft, 3.85, true)
		var ffNode: Node3D = ff["node"]
		var ffHalf: float = float(ff["half"])
		var ffTopY: float = safeBeamHeightAt(fft, float(ff["floorY"]), 5.05)
		var ffBatch: Dictionary = batchNew()
		for side: float in [-1.0, 1.0]:
			batchBeam(ffBatch, Vector3(side * ffHalf, 0.0, -0.55), Vector3(side * (ffHalf - 0.45), ffTopY, 0.65), 0.22, OBSIDIAN)
			batchBeam(ffBatch, Vector3(side * ffHalf, 0.25, -0.45), Vector3(side * (ffHalf - 0.42), ffTopY - 0.15, 0.72), 0.10, CYAN if ffIdx % 2 == 0 else GOLD, 0.58)
			batchBeam(ffBatch, Vector3(side * (ffHalf - 0.45), ffTopY, 0.65), Vector3(0.0, ffTopY + 0.95, 1.35), 0.16, GOLD, 0.55)
			batchBeam(ffBatch, Vector3(side * (ffHalf - 0.45), ffTopY, -0.65), Vector3(0.0, ffTopY + 0.95, 0.05), 0.12, CYAN, 0.48)
		var ffFlush: Dictionary = flushBatch(ffNode, ffBatch, "Chevron", true)
		synesthesiaArches.append({"kind": "fast_forward", "node": ffNode, "start": fft - 4.8, "end": fft + 4.2, "hitTime": fft, "index": ffIdx, "glowMats": ffFlush["glowMats"]})

	var trapCube: Dictionary = placeRoadArch("TrappedSimulationCube", 71.20, 3.85, false)
	var tcNode: Node3D = trapCube["node"]
	var tcHalf: float = float(trapCube["half"])
	var tcTopY: float = safeBeamHeightAt(71.20, float(trapCube["floorY"]), 5.15)
	var tcRig: Node3D = Node3D.new()
	tcNode.add_child(tcRig)
	var tcBatch: Dictionary = batchNew()
	for zOff: float in [-1.55, 1.55]:
		for side: float in [-1.0, 1.0]:
			batchBeam(tcBatch, Vector3(side * tcHalf, 0.0, zOff), Vector3(side * tcHalf, tcTopY, zOff), 0.16, BLUE, 0.38)
		batchBeam(tcBatch, Vector3(-tcHalf, tcTopY, zOff), Vector3(tcHalf, tcTopY, zOff), 0.16, CERAMIC, 0.28)
	for side: float in [-1.0, 1.0]:
		batchBeam(tcBatch, Vector3(side * tcHalf, tcTopY, -1.55), Vector3(side * tcHalf, tcTopY, 1.55), 0.15, RED, 0.42)
	flushBatch(tcRig, tcBatch, "TrapCube")
	synesthesiaArches.append({"kind": "trapped_cube", "node": tcNode, "start": 68.4, "end": 74.2, "rig": tcRig, "hitTime": 71.20})

	var gardThresh: Dictionary = placeRoadArch("GardenThresholdFrame", 73.45, 4.25, false)
	var gtNode: Node3D = gardThresh["node"]
	var gtHalf: float = float(gardThresh["half"])
	var gtTopY: float = safeBeamHeightAt(73.45, float(gardThresh["floorY"]), 5.65)
	var gtPivot: Node3D = Node3D.new()
	gtNode.add_child(gtPivot)
	var gtBatch: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(gtBatch, Vector3(side * gtHalf, 0.0, 0.0), Vector3(side * gtHalf, gtTopY, 0.0), 0.22, CERAMIC, 0.18)
		batchBeam(gtBatch, Vector3(side * (gtHalf - 0.35), 0.2, 0.0), Vector3(side * (gtHalf - 0.35), gtTopY - 0.2, 0.0), 0.10, GOLD, 0.48)
	batchBeam(gtBatch, Vector3(-gtHalf, gtTopY, 0.0), Vector3(gtHalf, gtTopY, 0.0), 0.24, CERAMIC, 0.20)
	batchBeam(gtBatch, Vector3(-gtHalf + 0.35, gtTopY - 0.35, 0.0), Vector3(gtHalf - 0.35, gtTopY - 0.35, 0.0), 0.10, GREEN, 0.45)
	flushBatch(gtPivot, gtBatch, "PageTurn")
	synesthesiaArches.append({"kind": "garden_threshold", "node": gtNode, "start": 70.6, "end": 77.2, "pivot": gtPivot})

	# === Ch.04A (3 origami hinge arches): ConservatoryTrellis1, ConservatoryTrellis2, CatRibbonArch ===
	var tr1: Dictionary = placeRoadArch("ConservatoryTrellis1", 76.80, 4.10, false)
	var tr1Node: Node3D = tr1["node"]
	var tr1Half: float = float(tr1["half"])
	var tr1TopY: float = safeBeamHeightAt(76.80, float(tr1["floorY"]), 5.15)
	var tr1Left: Node3D = Node3D.new()
	tr1Left.position = Vector3(-tr1Half, 0.0, 0.0)
	tr1Node.add_child(tr1Left)
	var tr1Right: Node3D = Node3D.new()
	tr1Right.position = Vector3(tr1Half, 0.0, 0.0)
	tr1Node.add_child(tr1Right)
	var tr1LB: Dictionary = batchNew()
	var tr1RB: Dictionary = batchNew()
	batchBeam(tr1LB, Vector3.ZERO, Vector3(0.0, tr1TopY * 0.78, 0.0), 0.20, CERAMIC)
	batchBeam(tr1LB, Vector3(0.0, tr1TopY * 0.78, 0.0), Vector3(tr1Half, tr1TopY + 0.45, 0.0), 0.18, Color("7f65a3"), 0.32)
	batchBeam(tr1LB, Vector3(0.2, tr1TopY * 0.55, 0.0), Vector3(tr1Half * 0.65, tr1TopY + 0.15, 0.0), 0.10, GREEN, 0.48)
	batchBeam(tr1RB, Vector3.ZERO, Vector3(0.0, tr1TopY * 0.78, 0.0), 0.20, CERAMIC)
	batchBeam(tr1RB, Vector3(0.0, tr1TopY * 0.78, 0.0), Vector3(-tr1Half, tr1TopY + 0.45, 0.0), 0.18, Color("7f65a3"), 0.32)
	batchBeam(tr1RB, Vector3(-0.2, tr1TopY * 0.55, 0.0), Vector3(-tr1Half * 0.65, tr1TopY + 0.15, 0.0), 0.10, GREEN, 0.48)
	flushBatch(tr1Left, tr1LB, "Trellis1L")
	flushBatch(tr1Right, tr1RB, "Trellis1R")
	synesthesiaArches.append({"kind": "origami_trellis", "node": tr1Node, "start": 74.0, "end": 80.6, "left": tr1Left, "right": tr1Right, "hitTime": 76.80})

	var tr2: Dictionary = placeRoadArch("ConservatoryTrellis2", 78.65, 4.10, false)
	var tr2Node: Node3D = tr2["node"]
	var tr2Half: float = float(tr2["half"])
	var tr2TopY: float = safeBeamHeightAt(78.65, float(tr2["floorY"]), 5.20)
	var tr2Left: Node3D = Node3D.new()
	tr2Left.position = Vector3(-tr2Half, 0.0, 0.0)
	tr2Node.add_child(tr2Left)
	var tr2Right: Node3D = Node3D.new()
	tr2Right.position = Vector3(tr2Half, 0.0, 0.0)
	tr2Node.add_child(tr2Right)
	var tr2LB: Dictionary = batchNew()
	var tr2RB: Dictionary = batchNew()
	batchBeam(tr2LB, Vector3.ZERO, Vector3(0.0, tr2TopY * 0.80, 0.0), 0.20, CERAMIC)
	batchBeam(tr2LB, Vector3(0.0, tr2TopY * 0.80, 0.0), Vector3(tr2Half, tr2TopY + 0.42, 0.0), 0.18, Color("cd6470"), 0.35)
	batchBeam(tr2RB, Vector3.ZERO, Vector3(0.0, tr2TopY * 0.80, 0.0), 0.20, CERAMIC)
	batchBeam(tr2RB, Vector3(0.0, tr2TopY * 0.80, 0.0), Vector3(-tr2Half, tr2TopY + 0.42, 0.0), 0.18, Color("cd6470"), 0.35)
	flushBatch(tr2Left, tr2LB, "Trellis2L")
	flushBatch(tr2Right, tr2RB, "Trellis2R")
	var tr2SteamRings: Array[MeshInstance3D] = []
	for srIdx: int in range(3):
		tr2SteamRings.append(ring(tr2Node, Vector3(0.0, tr2TopY + 0.85 + float(srIdx) * 0.72, 0.0), 0.75 + float(srIdx) * 0.18, 0.07, CERAMIC, false, 0.35))
	synesthesiaArches.append({"kind": "origami_trellis", "node": tr2Node, "start": 75.8, "end": 82.4, "left": tr2Left, "right": tr2Right, "hitTime": 78.65, "steamRings": tr2SteamRings, "topY": tr2TopY})

	var catArch: Dictionary = placeRoadArch("CatRibbonArch", 83.85, 4.10, false)
	var caNode: Node3D = catArch["node"]
	var caHalf: float = float(catArch["half"])
	var caTopY: float = safeBeamHeightAt(83.85, float(catArch["floorY"]), 5.05)
	var caLeft: Node3D = Node3D.new()
	caLeft.position = Vector3(-caHalf, 0.0, 0.0)
	caNode.add_child(caLeft)
	var caRight: Node3D = Node3D.new()
	caRight.position = Vector3(caHalf, 0.0, 0.0)
	caNode.add_child(caRight)
	var caLB: Dictionary = batchNew()
	var caRB: Dictionary = batchNew()
	batchBeam(caLB, Vector3.ZERO, Vector3(0.0, caTopY, 0.0), 0.18, CERAMIC)
	batchBeam(caLB, Vector3(0.0, caTopY, 0.0), Vector3(caHalf, caTopY, 0.0), 0.18, CERAMIC)
	# Cat-ear silhouettes on top
	batchBeam(caLB, Vector3(caHalf * 0.42, caTopY, 0.0), Vector3(caHalf * 0.62, caTopY + 1.35, 0.0), 0.16, GOLD, 0.45)
	batchBeam(caLB, Vector3(caHalf * 0.62, caTopY + 1.35, 0.0), Vector3(caHalf * 0.85, caTopY, 0.0), 0.16, GOLD, 0.45)
	batchBeam(caRB, Vector3.ZERO, Vector3(0.0, caTopY, 0.0), 0.18, CERAMIC)
	batchBeam(caRB, Vector3(0.0, caTopY, 0.0), Vector3(-caHalf, caTopY, 0.0), 0.18, CERAMIC)
	batchBeam(caRB, Vector3(-caHalf * 0.42, caTopY, 0.0), Vector3(-caHalf * 0.62, caTopY + 1.35, 0.0), 0.16, GOLD, 0.45)
	batchBeam(caRB, Vector3(-caHalf * 0.62, caTopY + 1.35, 0.0), Vector3(-caHalf * 0.85, caTopY, 0.0), 0.16, GOLD, 0.45)
	flushBatch(caLeft, caLB, "CatArchL")
	flushBatch(caRight, caRB, "CatArchR")
	var catTailPivot: Node3D = Node3D.new()
	catTailPivot.position = Vector3(0.0, caTopY + 0.15, 0.0)
	caNode.add_child(catTailPivot)
	var tailBatch: Dictionary = batchNew()
	for seg: int in range(8):
		var p0: float = float(seg) / 8.0
		var p1: float = float(seg + 1) / 8.0
		batchBeam(tailBatch, Vector3(sin(p0 * PI) * 0.85, p0 * 1.95, 0.0), Vector3(sin(p1 * PI) * 0.85, p1 * 1.95, 0.0), 0.13, GOLD, 0.55)
	flushBatch(catTailPivot, tailBatch, "CatTail")
	synesthesiaArches.append({"kind": "cat_arch", "node": caNode, "start": 80.6, "end": 87.6, "left": caLeft, "right": caRight, "tail": catTailPivot, "hitTime": 83.85})

	# === Ch.04B (4 arches): GenderFlipPortal, RoleCrownArch, TranceVortexRing1-2 ===
	var genArch: Dictionary = placeRoadArch("GenderFlipPortal", 91.15, 3.95, true)
	var gaNode: Node3D = genArch["node"]
	var gaHalf: float = float(genArch["half"])
	var gaTopY: float = safeBeamHeightAt(91.15, float(genArch["floorY"]), 5.20)
	var gaFrame: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(gaFrame, Vector3(side * gaHalf, 0.0, 0.0), Vector3(side * gaHalf, gaTopY, 0.0), 0.18, SLATE)
	batchBeam(gaFrame, Vector3(-gaHalf, gaTopY, 0.0), Vector3(gaHalf, gaTopY, 0.0), 0.14, CERAMIC)
	flushBatch(gaNode, gaFrame, "GenderFrame")
	var gaFlip: Node3D = Node3D.new()
	gaFlip.position = Vector3(0.0, gaTopY + 1.15, 0.0)
	gaNode.add_child(gaFlip)
	var gaSymBatch: Dictionary = batchNew()
	batchRing(gaSymBatch, Vector3.ZERO, 1.05, 0.15, RED, true, 0.50, 20)
	batchBeam(gaSymBatch, Vector3(0.0, -1.05, 0.05), Vector3(0.0, -2.05, 0.05), 0.15, RED, 0.50)
	batchBeam(gaSymBatch, Vector3(-0.55, -1.60, 0.05), Vector3(0.55, -1.60, 0.05), 0.15, RED, 0.50)
	batchBeam(gaSymBatch, Vector3(0.74, 0.74, -0.05), Vector3(1.55, 1.55, -0.05), 0.15, BLUE, 0.55)
	batchBeam(gaSymBatch, Vector3(0.95, 1.55, -0.05), Vector3(1.55, 1.55, -0.05), 0.15, BLUE, 0.55)
	batchBeam(gaSymBatch, Vector3(1.55, 0.95, -0.05), Vector3(1.55, 1.55, -0.05), 0.15, BLUE, 0.55)
	flushBatch(gaFlip, gaSymBatch, "GenderSym")
	synesthesiaArches.append({"kind": "gender_flip", "node": gaNode, "start": 88.4, "end": 94.8, "flip": gaFlip})

	var roleArch: Dictionary = placeRoadArch("RoleCrownArch", 98.55, 3.95, true)
	var raNode: Node3D = roleArch["node"]
	var raHalf: float = float(roleArch["half"])
	var raTopY: float = safeBeamHeightAt(98.55, float(roleArch["floorY"]), 5.20)
	var raFrame: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(raFrame, Vector3(side * raHalf, 0.0, 0.0), Vector3(side * raHalf, raTopY, 0.0), 0.18, SLATE)
	batchBeam(raFrame, Vector3(-raHalf, raTopY, 0.0), Vector3(raHalf, raTopY, 0.0), 0.16, CERAMIC)
	flushBatch(raNode, raFrame, "RoleFrame")
	var raCrown: Node3D = Node3D.new()
	raCrown.position = Vector3(0.0, raTopY + 0.45, 0.0)
	raNode.add_child(raCrown)
	var raBatch: Dictionary = batchNew()
	batchBeam(raBatch, Vector3(-1.8, 0.0, 0.0), Vector3(1.8, 0.0, 0.0), 0.16, GOLD, 0.52)
	batchBeam(raBatch, Vector3(-1.8, 0.0, 0.0), Vector3(-1.3, 1.35, 0.0), 0.15, GOLD, 0.52)
	batchBeam(raBatch, Vector3(-1.3, 1.35, 0.0), Vector3(-0.55, 0.55, 0.0), 0.15, GOLD, 0.52)
	batchBeam(raBatch, Vector3(-0.55, 0.55, 0.0), Vector3(0.0, 1.65, 0.0), 0.16, GOLD, 0.55)
	batchBeam(raBatch, Vector3(0.0, 1.65, 0.0), Vector3(0.55, 0.55, 0.0), 0.15, GOLD, 0.52)
	batchBeam(raBatch, Vector3(0.55, 0.55, 0.0), Vector3(1.3, 1.35, 0.0), 0.15, GOLD, 0.52)
	batchBeam(raBatch, Vector3(1.3, 1.35, 0.0), Vector3(1.8, 0.0, 0.0), 0.15, GOLD, 0.52)
	var raFlush: Dictionary = flushBatch(raCrown, raBatch, "RoleCrown", true)
	synesthesiaArches.append({"kind": "role_crown", "node": raNode, "start": 95.6, "end": 101.8, "crown": raCrown, "glowMats": raFlush["glowMats"]})

	var tv: Dictionary = placeRoadArch("TranceVortexRing1", 101.18, 4.55, false)
	var tvNode: Node3D = tv["node"]
	var archRadius: float = maxf(float(tv["half"]) + 0.35, 4.95)
	var archHeight: float = archRadius * 0.92
	var archTone: Color = INDIGO.lerp(VIOLET, 0.45)
	var tvBatch: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBox(tvBatch, Vector3(side * archRadius, -0.75, 0.0), Vector3(0.34, 1.75, 0.34), SLATE)
		batchBox(tvBatch, Vector3(side * archRadius, 0.16, 0.0), Vector3(0.46, 0.16, 0.46), archTone, 0.24)
	var archSegs: int = 38
	for seg: int in range(archSegs):
		var a0: float = PI * float(seg) / float(archSegs)
		var a1: float = PI * float(seg + 1) / float(archSegs)
		var p0: Vector3 = Vector3(cos(a0) * archRadius, sin(a0) * archHeight, 0.0)
		var p1: Vector3 = Vector3(cos(a1) * archRadius, sin(a1) * archHeight, 0.0)
		batchBeam(tvBatch, p0, p1, 0.15, archTone, 0.28)
	var tvFlush: Dictionary = flushBatch(tvNode, tvBatch, "TranceArch", true)
	synesthesiaArches.append({"kind": "trance_vortex", "node": tvNode, "start": 98.0, "end": 105.0, "glowMats": tvFlush["glowMats"], "pulseTime": 101.20})

	# === Ch.05B (4 arches): FragmentDisintegrationArch, FracturedErrorPortal, GodChallengeApexArch, AccessDeniedLaserGate ===
	var fragArch: Dictionary = placeRoadArch("FragmentDisintegrationArch", 121.20, 3.85, true)
	var faNode: Node3D = fragArch["node"]
	var faHalf: float = float(fragArch["half"])
	var faTopY: float = safeBeamHeightAt(121.20, float(fragArch["floorY"]), 5.10)
	var faPosts: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(faPosts, Vector3(side * faHalf, 0.0, 0.0), Vector3(side * faHalf, faTopY, 0.0), 0.18, SLATE)
	flushBatch(faNode, faPosts, "FragPosts")
	var faCubesMM: MultiMeshInstance3D = createDynamicMultiMesh(faNode, "FragCubesMM", 14, CYAN, 0.45)
	synesthesiaArches.append({"kind": "fragment_arch", "node": faNode, "start": 117.6, "end": 124.8, "mm": faCubesMM, "half": faHalf, "topY": faTopY})

	var errPortal: Dictionary = placeRoadArch("FracturedErrorPortal", 125.15, 4.15, true)
	var epNode: Node3D = errPortal["node"]
	var epHalf: float = float(errPortal["half"])
	var epTopY: float = safeBeamHeightAt(125.15, float(errPortal["floorY"]), 5.45)
	var epLeft: Node3D = Node3D.new()
	epNode.add_child(epLeft)
	var epRight: Node3D = Node3D.new()
	epNode.add_child(epRight)
	var epLB: Dictionary = batchNew()
	var epRB: Dictionary = batchNew()
	batchBeam(epLB, Vector3(-epHalf, 0.0, 0.0), Vector3(-epHalf, epTopY, 0.0), 0.24, RED, 0.52)
	batchBeam(epLB, Vector3(-epHalf, epTopY, 0.0), Vector3(-0.35, epTopY + 0.45, 0.0), 0.22, RED, 0.58)
	batchBeam(epRB, Vector3(epHalf, 0.0, 0.0), Vector3(epHalf, epTopY, 0.0), 0.24, RED, 0.52)
	batchBeam(epRB, Vector3(epHalf, epTopY, 0.0), Vector3(0.35, epTopY - 0.35, 0.0), 0.22, RED, 0.58)
	flushBatch(epLeft, epLB, "ErrLeft")
	flushBatch(epRight, epRB, "ErrRight")
	synesthesiaArches.append({"kind": "fractured_error", "node": epNode, "start": 121.8, "end": 128.4, "left": epLeft, "right": epRight})

	var godArch: Dictionary = placeRoadArch("GodChallengeApexArch", 126.25, 4.35, false)
	var gdaNode: Node3D = godArch["node"]
	var gdaHalf: float = float(godArch["half"])
	var gdaTopY: float = safeBeamHeightAt(126.25, float(godArch["floorY"]), 7.35)
	var gdaBatch: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(gdaBatch, Vector3(side * gdaHalf, -4.5, 0.0), Vector3(side * gdaHalf, gdaTopY, 0.0), 0.24, CERAMIC, 0.22)
		batchBeam(gdaBatch, Vector3(side * gdaHalf, gdaTopY - 1.2, 0.0), Vector3(side * (gdaHalf + 2.8), gdaTopY + 1.6, 0.0), 0.20, GOLD, 0.58)
	batchBeam(gdaBatch, Vector3(-gdaHalf, gdaTopY, 0.0), Vector3(gdaHalf, gdaTopY, 0.0), 0.20, RED, 0.55)
	flushBatch(gdaNode, gdaBatch, "GodArch")
	var gdaHalo: Node3D = Node3D.new()
	gdaHalo.position = Vector3(0.0, gdaTopY + 1.45, 0.0)
	gdaNode.add_child(gdaHalo)
	var gdaHaloB: Dictionary = batchNew()
	for seg: int in range(18):
		if seg == 5 or seg == 12:
			continue
		var a0: float = float(seg) * TAU / 18.0
		var a1: float = float(seg + 1) * TAU / 18.0
		batchBeam(gdaHaloB, Vector3(cos(a0) * 2.4, sin(a0) * 1.15, 0.0), Vector3(cos(a1) * 2.4, sin(a1) * 1.15, 0.0), 0.16, GOLD, 0.62)
	flushBatch(gdaHalo, gdaHaloB, "GodHalo")
	synesthesiaArches.append({"kind": "god_apex", "node": gdaNode, "start": 122.8, "end": 130.2, "halo": gdaHalo})

	var deniedGate: Dictionary = placeRoadArch("AccessDeniedLaserGate", 128.45, 3.85, true)
	var dgNode: Node3D = deniedGate["node"]
	var dgHalf: float = float(deniedGate["half"])
	var dgTopY: float = safeBeamHeightAt(128.45, float(deniedGate["floorY"]), 4.95)
	var dgPosts: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(dgPosts, Vector3(side * dgHalf, 0.0, 0.0), Vector3(side * dgHalf, dgTopY + 0.6, 0.0), 0.20, OBSIDIAN)
	flushBatch(dgNode, dgPosts, "DeniedPosts")
	var dgBars: Array[MeshInstance3D] = []
	for bIdx: int in range(3):
		dgBars.append(beam(dgNode, Vector3(-dgHalf, dgTopY + float(bIdx) * 0.24, 0.0), Vector3(dgHalf, dgTopY + float(bIdx) * 0.24, 0.0), 0.12, RED, 0.62))
	synesthesiaArches.append({"kind": "denied_gate", "node": dgNode, "start": 125.2, "end": 132.2, "bars": dgBars, "topY": dgTopY, "hitTime": 128.45})

	# === Ch.06A (5 arches): IllegalArgMismatchArch, ProtocolJumpPortal1-2, ProcessorGantry1-2 ===
	var argArch: Dictionary = placeRoadArch("IllegalArgMismatchArch", 132.45, 3.95, true)
	var aaNode: Node3D = argArch["node"]
	var aaHalf: float = float(argArch["half"])
	var aaTopY: float = safeBeamHeightAt(132.45, float(argArch["floorY"]), 5.20)
	var aaPosts: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(aaPosts, Vector3(side * aaHalf, 0.0, 0.0), Vector3(side * aaHalf, aaTopY + 0.4, 0.0), 0.20, OBSIDIAN)
	flushBatch(aaNode, aaPosts, "ArgPosts")
	var aaLeft: Node3D = Node3D.new()
	aaLeft.position = Vector3(0.0, aaTopY + 0.35, 0.0)
	aaNode.add_child(aaLeft)
	var aaLB: Dictionary = batchNew()
	batchBox(aaLB, Vector3(-aaHalf * 0.55, 0.0, 0.0), Vector3(aaHalf * 0.85, 0.48, 0.44), RED, 0.55)
	batchBox(aaLB, Vector3(-0.35, 0.14, 0.0), Vector3(0.55, 0.14, 0.16), GOLD, 0.50)
	flushBatch(aaLeft, aaLB, "ArgPlugL")
	var aaRight: Node3D = Node3D.new()
	aaRight.position = Vector3(0.0, aaTopY - 0.35, 0.0)
	aaNode.add_child(aaRight)
	var aaRB: Dictionary = batchNew()
	batchBox(aaRB, Vector3(aaHalf * 0.55, 0.0, 0.0), Vector3(aaHalf * 0.85, 0.48, 0.44), CYAN, 0.55)
	batchBox(aaRB, Vector3(0.35, -0.14, 0.0), Vector3(0.55, 0.14, 0.16), GOLD, 0.50)
	flushBatch(aaRight, aaRB, "ArgPlugR")
	synesthesiaArches.append({"kind": "illegal_arg", "node": aaNode, "start": 129.0, "end": 135.4, "left": aaLeft, "right": aaRight, "topY": aaTopY})

	var jpTimes: Array[float] = [135.45, 138.65]
	for jpIdx: int in range(jpTimes.size()):
		var jpt: float = jpTimes[jpIdx]
		var jp: Dictionary = placeRoadArch("ProtocolJumpPortal%d" % (jpIdx + 1), jpt, 4.45, false)
		var jpNode: Node3D = jp["node"]
		var jpHalf: float = float(jp["half"])
		var jpTopY: float = safeBeamHeightAt(jpt, float(jp["floorY"]), 7.55)
		var jpBatch: Dictionary = batchNew()
		for side: float in [-1.0, 1.0]:
			batchBeam(jpBatch, Vector3(side * jpHalf, -9.0, 0.0), Vector3(side * jpHalf, jpTopY, 0.0), 0.24, OBSIDIAN)
			batchBeam(jpBatch, Vector3(side * (jpHalf - 0.22), -5.0, 0.0), Vector3(side * (jpHalf - 0.22), jpTopY - 0.3, 0.0), 0.09, CYAN if jpIdx == 0 else RED, 0.55)
			for tickIdx: int in range(7):
				var ty: float = -2.0 + float(tickIdx) * 1.4
				batchBox(jpBatch, Vector3(side * (jpHalf - 0.48), ty, 0.0), Vector3(0.45, 0.09, 0.14), GOLD if tickIdx % 2 == 0 else CYAN, 0.52)
		batchBeam(jpBatch, Vector3(-jpHalf, jpTopY, 0.0), Vector3(jpHalf, jpTopY, 0.0), 0.24, SLATE)
		batchBeam(jpBatch, Vector3(-jpHalf, jpTopY - 0.32, 0.0), Vector3(jpHalf, jpTopY - 0.32, 0.0), 0.10, RED if jpIdx == 1 else CYAN, 0.62)
		var jpFlush: Dictionary = flushBatch(jpNode, jpBatch, "JumpPortal", true)
		synesthesiaArches.append({"kind": "protocol_jump_portal", "node": jpNode, "start": jpt - 5.2, "end": jpt + 5.0, "glowMats": jpFlush["glowMats"], "index": jpIdx})

	var procTimes: Array[float] = [142.40]
	for pgIdx: int in range(procTimes.size()):
		var pgt: float = procTimes[pgIdx]
		var pg: Dictionary = placeRoadArch("ProcessorGantry%d" % (pgIdx + 1), pgt, 3.85, true)
		var pgNode: Node3D = pg["node"]
		var pgHalf: float = float(pg["half"])
		var pgTopY: float = safeBeamHeightAt(pgt, float(pg["floorY"]), 5.35)
		var pgBatch: Dictionary = batchNew()
		for side: float in [-1.0, 1.0]:
			batchBeam(pgBatch, Vector3(side * pgHalf, 0.0, 0.0), Vector3(side * pgHalf, pgTopY + 0.85, 0.0), 0.24, OBSIDIAN)
			batchBox(pgBatch, Vector3(side * (pgHalf + 0.45), pgTopY * 0.55, 0.0), Vector3(0.45, pgTopY * 0.75, 0.55), SLATE)
		batchBeam(pgBatch, Vector3(-pgHalf, pgTopY + 0.85, 0.0), Vector3(pgHalf, pgTopY + 0.85, 0.0), 0.24, SLATE)
		flushBatch(pgNode, pgBatch, "ProcFrame")
		var scanBar: MeshInstance3D = beam(pgNode, Vector3(-pgHalf + 0.2, pgTopY, 0.0), Vector3(pgHalf - 0.2, pgTopY, 0.0), 0.16, RED if pgIdx == 1 else CYAN, 0.62)
		synesthesiaArches.append({"kind": "processor_gantry", "node": pgNode, "start": pgt - 5.0, "end": pgt + 4.2, "bar": scanBar, "baseY": pgTopY, "index": pgIdx})

	# === Ch.07A (4 arches): VoidMatrixFrame, BackupConvergeArch, TrapCollapseWebArch, EscapeRiftPortal ===
	var voidArch: Dictionary = placeRoadArch("VoidMatrixFrame", 166.85, 3.95, false)
	var vmNode: Node3D = voidArch["node"]
	var vmHalf: float = float(voidArch["half"])
	var vmTopY: float = safeBeamHeightAt(166.85, float(voidArch["floorY"]), 5.25)
	var vmMM: MultiMeshInstance3D = createDynamicMultiMesh(vmNode, "VoidMatrixMM", 12, RED, 0.48)
	var vmSolid: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(vmSolid, Vector3(side * vmHalf, 0.0, 0.0), Vector3(side * vmHalf, vmTopY, 0.0), 0.18, CERAMIC)
	flushBatch(vmNode, vmSolid, "VoidPosts")
	synesthesiaArches.append({"kind": "void_matrix", "node": vmNode, "start": 163.0, "end": 170.5, "mm": vmMM, "half": vmHalf, "topY": vmTopY, "hitTime": 166.85})

	var bakArch: Dictionary = placeRoadArch("BackupConvergeArch", 172.65, 3.95, false)
	var bkNode: Node3D = bakArch["node"]
	var bkHalf: float = float(bakArch["half"])
	var bkTopY: float = safeBeamHeightAt(172.65, float(bakArch["floorY"]), 5.15)
	var bkSpinA: Node3D = Node3D.new()
	bkSpinA.position = Vector3(0.0, bkTopY * 0.55, 0.0)
	bkNode.add_child(bkSpinA)
	ring(bkSpinA, Vector3.ZERO, maxf(bkHalf + 0.35, 4.35), 0.16, BLUE, true, 0.45)
	var bkSpinB: Node3D = Node3D.new()
	bkSpinB.position = Vector3(0.0, bkTopY * 0.55, 0.0)
	bkNode.add_child(bkSpinB)
	ring(bkSpinB, Vector3.ZERO, maxf(bkHalf + 0.75, 4.75), 0.14, CERAMIC, true, 0.35)
	synesthesiaArches.append({"kind": "backup_helix", "node": bkNode, "start": 169.4, "end": 175.8, "ringA": bkSpinA, "ringB": bkSpinB, "hitTime": 172.65})

	var trapWeb: Dictionary = placeRoadArch("TrapCollapseWebArch", 174.65, 3.85, false)
	var twNode: Node3D = trapWeb["node"]
	var twHalf: float = float(trapWeb["half"])
	var twTopY: float = safeBeamHeightAt(174.65, float(trapWeb["floorY"]), 5.05)
	var twBatch: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(twBatch, Vector3(side * twHalf, 0.0, 0.0), Vector3(side * twHalf, twTopY + 1.55, 0.0), 0.16, SLATE)
		batchBeam(twBatch, Vector3(side * twHalf, twTopY + 1.55, 0.0), Vector3(0.0, twTopY + 0.10, 0.0), 0.09, RED, 0.52)
		batchBeam(twBatch, Vector3(side * twHalf, twTopY + 0.75, 0.0), Vector3(0.0, twTopY + 1.65, 0.0), 0.08, RED, 0.45)
		batchBeam(twBatch, Vector3(side * (twHalf * 0.5), twTopY + 0.85, -0.65), Vector3(side * (twHalf * 0.5), twTopY + 0.85, 0.65), 0.07, RED, 0.48)
	batchBeam(twBatch, Vector3(-twHalf, twTopY + 1.55, 0.0), Vector3(twHalf, twTopY + 1.55, 0.0), 0.14, RED, 0.48)
	var twFlush: Dictionary = flushBatch(twNode, twBatch, "TrapWeb", true)
	synesthesiaArches.append({"kind": "trap_web", "node": twNode, "start": 171.6, "end": 177.2, "hitTime": 174.65, "glowMats": twFlush["glowMats"]})

	var escArch: Dictionary = placeRoadArch("EscapeRiftPortal", 176.45, 4.45, false)
	var esNode: Node3D = escArch["node"]
	var esHalf: float = float(escArch["half"])
	var esTopY: float = safeBeamHeightAt(176.45, float(escArch["floorY"]), 7.35)
	var esBatch: Dictionary = batchNew()
	# Left half: fractured ivory-white frame; Right half: starlit deep-violet frame
	batchBeam(esBatch, Vector3(-esHalf, -3.5, 0.0), Vector3(-esHalf, esTopY, 0.0), 0.24, CERAMIC, 0.35)
	batchBeam(esBatch, Vector3(-esHalf, esTopY, 0.0), Vector3(-0.35, esTopY + 0.55, 0.0), 0.20, CERAMIC, 0.42)
	batchBeam(esBatch, Vector3(-esHalf * 0.65, esTopY - 0.15, 0.0), Vector3(-0.45, esTopY + 0.15, 0.0), 0.09, RED, 0.58)
	batchBeam(esBatch, Vector3(esHalf, -6.5, 0.0), Vector3(esHalf, esTopY, 0.0), 0.24, VIOLET, 0.55)
	batchBeam(esBatch, Vector3(esHalf, esTopY, 0.0), Vector3(0.35, esTopY - 0.25, 0.0), 0.20, VIOLET, 0.62)
	batchBeam(esBatch, Vector3(esHalf * 0.65, esTopY - 0.45, 0.0), Vector3(0.45, esTopY - 0.15, 0.0), 0.09, GOLD, 0.55)
	var esFlush: Dictionary = flushBatch(esNode, esBatch, "EscapeRift", true)
	synesthesiaArches.append({"kind": "escape_rift", "node": esNode, "start": 172.8, "end": 180.5, "glowMats": esFlush["glowMats"]})

	# === Ch.07B (3 arches): SilkWebCanopyArch, SearchSpotlightArch, PasswordKeyholeArch ===
	var silkArch: Dictionary = placeRoadArch("SilkWebCanopyArch", 177.85, 4.05, false)
	var skNode: Node3D = silkArch["node"]
	var skHalf: float = float(silkArch["half"])
	var skTopY: float = safeBeamHeightAt(177.85, float(silkArch["floorY"]), 5.30)
	var skBatch: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(skBatch, Vector3(side * skHalf, 0.0, 0.0), Vector3(side * skHalf, skTopY + 0.9, 0.0), 0.16, Color("382d54"))
	batchRing(skBatch, Vector3(0.0, skTopY + 0.9, 0.0), skHalf * 0.88, 0.07, CERAMIC, false, 0.35, 8)
	batchRing(skBatch, Vector3(0.0, skTopY + 0.9, 0.0), skHalf * 0.48, 0.06, VIOLET, false, 0.48, 8)
	for spk: int in range(8):
		var sa: float = float(spk) * TAU / 8.0
		batchBeam(skBatch, Vector3(0.0, skTopY + 0.9, 0.0), Vector3(cos(sa) * skHalf * 0.88, skTopY + 0.9, sin(sa) * skHalf * 0.88), 0.05, CERAMIC, 0.32)
	flushBatch(skNode, skBatch, "SilkDome")
	var spiderRig: Node3D = Node3D.new()
	spiderRig.position = Vector3(0.0, skTopY + 0.9, 0.0)
	skNode.add_child(spiderRig)
	var spdrB: Dictionary = batchNew()
	batchBeam(spdrB, Vector3.ZERO, Vector3(0.0, -0.85, 0.0), 0.035, CERAMIC, 0.35)
	batchBox(spdrB, Vector3(0.0, -0.95, 0.0), Vector3(0.46, 0.32, 0.56), OBSIDIAN)
	for side: float in [-1.0, 1.0]:
		batchBox(spdrB, Vector3(side * 0.14, -0.92, -0.28), Vector3(0.08, 0.08, 0.06), RED, 0.72)
		for legIdx: int in range(4):
			var lz: float = -0.20 + float(legIdx) * 0.14
			batchBeam(spdrB, Vector3(side * 0.22, -0.95, lz), Vector3(side * 0.78, -0.78, lz * 1.4), 0.05, VIOLET, 0.42)
	flushBatch(spiderRig, spdrB, "SpiderDrop")
	synesthesiaArches.append({"kind": "silk_spider", "node": skNode, "start": 175.0, "end": 181.8, "spider": spiderRig})

	var searchArch: Dictionary = placeRoadArch("SearchSpotlightArch", 179.80, 4.05, true)
	var srNode: Node3D = searchArch["node"]
	var srHalf: float = float(searchArch["half"])
	var srTopY: float = safeBeamHeightAt(179.80, float(searchArch["floorY"]), 5.30)
	var srBatch: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(srBatch, Vector3(side * srHalf, 0.0, 0.0), Vector3(side * srHalf, srTopY, 0.0), 0.18, Color("382d54"))
	batchRing(srBatch, Vector3(0.0, srTopY + 1.35, 0.0), 1.65, 0.16, GOLD, true, 0.52, 24)
	batchBeam(srBatch, Vector3(1.18, srTopY + 0.18, 0.0), Vector3(2.45, srTopY - 0.95, 0.0), 0.22, GOLD, 0.45)
	flushBatch(srNode, srBatch, "SearchFrame")
	var beamL: Node3D = Node3D.new()
	beamL.position = Vector3(-srHalf + 0.25, srTopY, 0.0)
	srNode.add_child(beamL)
	beam(beamL, Vector3.ZERO, Vector3(srHalf * 0.95, -2.2, 1.8), 0.09, CYAN, 0.58)
	var beamR: Node3D = Node3D.new()
	beamR.position = Vector3(srHalf - 0.25, srTopY, 0.0)
	srNode.add_child(beamR)
	beam(beamR, Vector3.ZERO, Vector3(-srHalf * 0.95, -2.2, 1.8), 0.09, GOLD, 0.58)
	synesthesiaArches.append({"kind": "search_spotlight", "node": srNode, "start": 176.8, "end": 183.6, "beamL": beamL, "beamR": beamR})

	var passArch: Dictionary = placeRoadArch("PasswordKeyholeArch", 183.40, 4.05, true)
	var pkNode: Node3D = passArch["node"]
	var pkHalf: float = float(passArch["half"])
	var pkTopY: float = safeBeamHeightAt(183.40, float(passArch["floorY"]), 5.25)
	var pkBatch: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		batchBeam(pkBatch, Vector3(side * pkHalf, 0.0, 0.0), Vector3(side * pkHalf, pkTopY, 0.0), 0.22, OBSIDIAN)
		batchBeam(pkBatch, Vector3(side * (pkHalf - 0.22), 0.2, 0.0), Vector3(side * (pkHalf - 0.22), pkTopY - 0.2, 0.0), 0.08, GOLD, 0.48)
	batchBeam(pkBatch, Vector3(-pkHalf, pkTopY, 0.0), Vector3(pkHalf, pkTopY, 0.0), 0.22, OBSIDIAN)
	batchRing(pkBatch, Vector3(0.0, pkTopY + 1.25, 0.0), 0.95, 0.16, GOLD, true, 0.52, 20)
	flushBatch(pkNode, pkBatch, "PassFrame")
	var pkCells: Array[MeshInstance3D] = []
	for pIdx: int in range(6):
		var px: float = lerpf(-pkHalf + 1.05, pkHalf - 1.05, float(pIdx) / 5.0)
		pkCells.append(box(pkNode, Vector3(px, pkTopY, 0.0), Vector3(0.55, 0.28, 0.22), SLATE))
	var pkKeyPivot: Node3D = Node3D.new()
	pkKeyPivot.position = Vector3(0.0, pkTopY + 1.25, 0.0)
	pkNode.add_child(pkKeyPivot)
	var keyB: Dictionary = batchNew()
	batchBeam(keyB, Vector3(0.0, -0.75, 0.0), Vector3(0.0, 0.75, 0.0), 0.15, GOLD, 0.65)
	batchBox(keyB, Vector3(0.28, -0.45, 0.0), Vector3(0.45, 0.14, 0.14), GOLD, 0.65)
	batchBox(keyB, Vector3(0.28, -0.15, 0.0), Vector3(0.45, 0.14, 0.14), GOLD, 0.65)
	flushBatch(pkKeyPivot, keyB, "PassKey")
	synesthesiaArches.append({"kind": "password_arch", "node": pkNode, "start": 180.0, "end": 186.8, "cells": pkCells, "keyPivot": pkKeyPivot})

	# === Ch.08A: T01-b LoveAlgebraFloatingGlyphs (186.60s) -> Extruded 3D Math Sanctuary ===
	# Face the diagonal spine camera directly (-SPINE_DIR, pitched gently toward viewer) so every 3D equation is razor-legible!
	var algArch: Dictionary = placeRoadArch("LoveAlgebraFloatingGlyphs", 186.60, 4.35, false)
	var alNode: Node3D = algArch["node"]
	var alTopY: float = safeBeamHeightAt(186.60, float(algArch["floorY"]), 6.65)
	var spineFwd: Vector3 = Vector3(0.70710678, 0.0, 0.70710678)
	var spineRight: Vector3 = Vector3(-0.70710678, 0.0, 0.70710678)
	var invAlBasis: Basis = alNode.transform.basis.inverse()
	var faceCamWorld: Basis = Basis.looking_at(spineFwd, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(-24.0))
	var faceCamLocal: Basis = invAlBasis * faceCamWorld
	var rightLocal: Vector3 = (invAlBasis * spineRight).normalized()
	var alLeftEq: Node3D = Node3D.new()
	alLeftEq.position = -rightLocal * 12.2 + Vector3(0.0, alTopY + 2.1, 0.0)
	alLeftEq.basis = faceCamLocal * Basis(Vector3.UP, deg_to_rad(14.0))
	alNode.add_child(alLeftEq)
	createExtrudedText3D(alLeftEq, Vector3.ZERO, "(x² + y² - 1)³ - x²y³ = 0", 44, 0.14, Color("f8d6cc"), 0.62)
	var alCenter: Node3D = Node3D.new()
	alCenter.position = Vector3(0.0, alTopY + 1.1, 0.0)
	alCenter.basis = faceCamLocal
	alNode.add_child(alCenter)
	createExtrudedText3D(alCenter, Vector3.ZERO, "(me, you)", 44, 0.12, Color("fff3e2"), 0.65)
	var orbitRing: MeshInstance3D = ring(alCenter, Vector3.ZERO, 2.35, 0.075, Color("f29ea8"), true, 0.58)
	orbitRing.scale = Vector3(1.25, 0.52, 1.0)
	orbitRing.rotation.z = deg_to_rad(14.0)
	var alRightLim: Node3D = Node3D.new()
	alRightLim.position = rightLocal * 9.8 + Vector3(0.0, alTopY + 0.5, 0.0)
	alRightLim.basis = faceCamLocal * Basis(Vector3.UP, deg_to_rad(-14.0))
	alNode.add_child(alRightLim)
	createExtrudedText3D(alRightLim, Vector3.ZERO, "lim → ∞", 48, 0.14, Color("84e4f2"), 0.60)
	synesthesiaArches.append({
		"kind": "love_algebra",
		"node": alNode,
		"start": 183.8,
		"end": 193.0,
		"glyphX": alLeftEq,
		"glyphPlus": alCenter,
		"glyphY": alRightLim,
		"orbitRing": orbitRing,
		"topY": alTopY,
	})

	# === Ch.08B (5 arches, C5 ZERO-OCCLUSION open ribs + FinalAscentGate): ShutdownDeconstructRib1..4, FinalAscentGate ===
	var shutTimes: Array[float] = [195.20, 198.20, 201.00, 203.40]
	for shIdx: int in range(shutTimes.size()):
		var sht: float = shutTimes[shIdx]
		var sh: Dictionary = placeRoadArch("ShutdownDeconstructRib%d" % (shIdx + 1), sht, 4.30, false)
		var shNode: Node3D = sh["node"]
		var shHalf: float = float(sh["half"])
		var shLeft: Node3D = Node3D.new()
		shLeft.position = Vector3(-shHalf, 0.0, 0.0)
		shNode.add_child(shLeft)
		var shRight: Node3D = Node3D.new()
		shRight.position = Vector3(shHalf, 0.0, 0.0)
		shNode.add_child(shRight)
		var shLB: Dictionary = batchNew()
		var shRB: Dictionary = batchNew()
		# Completely open overhead (no top crossbar) -> 0 occlusion for C5 front_reverse camera!
		batchBeam(shLB, Vector3.ZERO, Vector3(-1.35, 5.2, 0.0), 0.20, Color("2e2545"))
		batchBeam(shLB, Vector3(-0.22, 0.35, 0.0), Vector3(-1.52, 4.95, 0.0), 0.09, GOLD if shIdx >= 2 else VIOLET, 0.52)
		batchBeam(shRB, Vector3.ZERO, Vector3(1.35, 5.2, 0.0), 0.20, Color("2e2545"))
		batchBeam(shRB, Vector3(0.22, 0.35, 0.0), Vector3(1.52, 4.95, 0.0), 0.09, GOLD if shIdx >= 2 else VIOLET, 0.52)
		var shFL: Dictionary = flushBatch(shLeft, shLB, "ShutRibL", true)
		var shFR: Dictionary = flushBatch(shRight, shRB, "ShutRibR", true)
		var combinedMats: Array[StandardMaterial3D] = []
		combinedMats.append_array(shFL["glowMats"])
		combinedMats.append_array(shFR["glowMats"])
		synesthesiaArches.append({"kind": "shutdown_rib", "node": shNode, "start": sht - 6.5, "end": sht + 4.8, "left": shLeft, "right": shRight, "hitTime": sht, "glowMats": combinedMats})

	var corona: Node3D = Node3D.new()
	corona.name = "TerminalSunrise"
	roadArchesRoot.add_child(corona)
	var forward: Vector3 = level.segmentVelocities[-1]
	forward.y = 0.0
	forward = forward.normalized()
	corona.global_position = level.routePosition(level.duration) + forward * 15.1 + Vector3.UP * 1.95
	corona.global_basis = Basis(Vector3.UP.cross(forward), Vector3.UP, forward)
	var rays: Dictionary = batchNew()
	for side: float in [-1.0, 1.0]:
		for i: int in range(22):
			var angle: float = deg_to_rad(2.0 + i * 4.0)
			var axis: Vector3 = Vector3(cos(angle) * side, sin(angle), 0.0)
			var edge: Vector3 = Vector3(cos(angle + deg_to_rad(4.0)) * side, sin(angle + deg_to_rad(4.0)), 0.0)
			batchBeam(rays, axis * 8.5, edge * 8.5, 0.12, GOLD, 0.68)
			batchBeam(rays, axis * 9.1, edge * 9.1, 0.075, CYAN, 0.35)
			var length: float = 11.6 if i % 4 == 0 else (10.6 if i % 2 == 0 else 9.85)
			batchBeam(rays, axis * 9.38, axis * length, 0.16 if i % 4 == 0 else 0.08, GOLD, 0.68)
			if i % 4 == 0:
				batchBox(rays, axis * (length + 0.6), Vector3(0.4, 0.4, 0.35), GOLD, 0.68, Basis(Vector3.BACK, PI * 0.25))
	var sunrise: Dictionary = flushBatch(corona, rays, "Aurora", true)
	synesthesiaArches.append({"kind": "terminal_sunrise", "node": corona, "start": 202.5, "end": 212.0, "glowMats": sunrise["glowMats"]})

	buildT07StimulationsAndTangentFolds()

func createFresnelPrismMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _getStoryAddShader()
	mat.set_shader_parameter(&"u_mode", 2.0)
	mat.set_shader_parameter(&"u_beat_pulse", 0.0)
	return mat

func createGoldenArcMaterial() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _getStoryAddShader()
	mat.set_shader_parameter(&"u_mode", 3.0)
	mat.set_shader_parameter(&"u_song_time", 0.0)
	mat.set_shader_parameter(&"u_beat_pulse", 0.0)
	return mat

func buildT07StimulationsAndTangentFolds() -> void:
	# 1. T07 Ch.03B STIMULATIONS (56.5-75.5s exclusive window: +3 DC local, +0 DC at peaks, 0 colliders)
	var stimRoot: Node3D = Node3D.new()
	stimRoot.name = "StimulationsStageSetpiece"
	var pStart: Vector3 = level.routePosition(59.0)
	var pEnd: Vector3 = level.routePosition(73.2)
	var stimMid: Vector3 = (pStart + pEnd) * 0.5
	var stimFloorY: float = level.heightAt(65.5)
	var stimDir: Vector3 = pEnd - pStart
	stimDir.y = 0.0
	var stimSpan: float = maxf(stimDir.length(), 40.0)
	stimDir = stimDir.normalized() if stimDir.length_squared() > 0.0001 else Vector3(0.70710678, 0.0, 0.70710678)
	var stimAcross: Vector3 = Vector3.UP.cross(stimDir).normalized()
	stimRoot.transform = Transform3D(Basis(stimAcross, Vector3.UP, stimDir), Vector3(stimMid.x, stimFloorY, stimMid.z))
	roadArchesRoot.add_child(stimRoot)

	# 1A. Sunken (-2.4m) analytical neural-circuit floor deck (+1 DC, 0 textures, 0 colliders)
	var circuitPlane: PlaneMesh = PlaneMesh.new()
	circuitPlane.size = Vector2(56.0, stimSpan + 36.0)
	var circuitMat: ShaderMaterial = ShaderMaterial.new()
	circuitMat.shader = CIRCUIT_FLOOR_SHADER
	circuitMat.set_shader_parameter(&"u_song_time", 0.0)
	circuitMat.set_shader_parameter(&"u_beat_pulse", 0.0)
	var circuitView: MeshInstance3D = MeshInstance3D.new()
	circuitView.name = "StimulationsNeuralCircuitDeck"
	circuitView.mesh = circuitPlane
	circuitView.material_override = circuitMat
	circuitView.position = Vector3(0.0, -2.4, 0.0)
	circuitView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stimRoot.add_child(circuitView)

	# 1B. Translucent Amber (#f5b83d) & Magenta (#c842e6) Fresnel Vertical Prisms (outside >= hw+5.2m, +1 DC)
	var invStim: Transform3D = stimRoot.transform.affine_inverse()
	var prismTimes: Array[float] = [60.2, 61.8, 63.4, 65.0, 66.6, 68.2, 69.8, 71.4]
	var prismXforms: Array[Transform3D] = []
	var prismCols: Array[Color] = []
	var amberCol: Color = Color("f5b83d")
	var magentaCol: Color = Color("c842e6")
	for pIdx: int in range(prismTimes.size()):
		var ptT: float = prismTimes[pIdx]
		var rPos: Vector3 = level.routePosition(ptT)
		var rDir: Vector3 = level.routePosition(minf(ptT + 0.35, level.duration)) - level.routePosition(maxf(0.0, ptT - 0.35))
		rDir.y = 0.0
		rDir = rDir.normalized() if rDir.length_squared() > 0.0001 else stimDir
		var rSide: Vector3 = Vector3.UP.cross(rDir).normalized()
		var hw: float = float(level.corridorHalfWidthAt(ptT))
		var fy: float = level.heightAt(ptT)
		for side: float in [-1.0, 1.0]:
			var latDist: float = maxf(hw + 6.4, 8.6) + float((pIdx + (0 if side < 0.0 else 1)) % 2) * 2.4
			var worldPos: Vector3 = Vector3(rPos.x, fy - 2.3, rPos.z) + rSide * (side * latDist)
			if distanceToRoute(worldPos) < hw + 4.5:
				worldPos += rSide * (side * 3.2)
			var hVal: float = 5.4 + float((pIdx * 3 + (1 if side > 0.0 else 0)) % 4) * 1.45
			var worldXf: Transform3D = Transform3D(Basis(rSide, Vector3.UP, rDir) * Basis.from_scale(Vector3(1.15, hVal, 1.15)), worldPos + Vector3(0.0, hVal * 0.5, 0.0))
			prismXforms.append(invStim * worldXf)
			prismCols.append(amberCol if (pIdx + (0 if side < 0.0 else 1)) % 2 == 0 else magentaCol)
	var prismBox: BoxMesh = BoxMesh.new()
	prismBox.size = Vector3.ONE
	var prismMM: MultiMesh = MultiMesh.new()
	prismMM.transform_format = MultiMesh.TRANSFORM_3D
	prismMM.use_colors = true
	prismMM.mesh = prismBox
	prismMM.instance_count = prismXforms.size()
	for i: int in range(prismXforms.size()):
		prismMM.set_instance_transform(i, prismXforms[i])
		prismMM.set_instance_color(i, prismCols[i])
	var prismMat: ShaderMaterial = createFresnelPrismMaterial()
	var prismView: MultiMeshInstance3D = MultiMeshInstance3D.new()
	prismView.name = "StimulationsFresnelPrismsMM"
	prismView.multimesh = prismMM
	prismView.material_override = prismMat
	prismView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stimRoot.add_child(prismView)

	# 1C. Parabolic Golden Energy Arcs rising from outer nodes strictly overhead at Y >= 7.8m (+1 DC, 0 textures, 0 colliders)
	var arcST: SurfaceTool = SurfaceTool.new()
	arcST.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arcTimes: Array[float] = [60.9, 63.1, 65.5, 67.8, 70.6]
	var arcSteps: int = 16
	var halfThick: float = 0.12
	for aIdx: int in range(arcTimes.size()):
		var at: float = arcTimes[aIdx]
		var rPos: Vector3 = level.routePosition(at)
		var rDir: Vector3 = level.routePosition(minf(at + 0.35, level.duration)) - level.routePosition(maxf(0.0, at - 0.35))
		rDir.y = 0.0
		rDir = rDir.normalized() if rDir.length_squared() > 0.0001 else stimDir
		var rSide: Vector3 = Vector3.UP.cross(rDir).normalized()
		var hw: float = float(level.corridorHalfWidthAt(at))
		var fy: float = level.heightAt(at)
		var spanX: float = maxf(hw + 5.8, 8.2)
		var peakY: float = maxf(safeBeamHeightAt(at, fy, 8.4), 8.2)
		var startW: Vector3 = Vector3(rPos.x, fy - 2.2, rPos.z) - rSide * spanX
		var endW: Vector3 = Vector3(rPos.x, fy - 2.2, rPos.z) + rSide * spanX
		var prevL: Vector3 = Vector3.ZERO
		var prevR: Vector3 = Vector3.ZERO
		for s: int in range(arcSteps + 1):
			var u: float = float(s) / float(arcSteps)
			var midW: Vector3 = startW.lerp(endW, u)
			# Parabolic apex strictly >= peakY (>= 8.2m > 7.5m ceiling across full corridor!)
			midW.y = lerpf(fy - 2.2, fy + peakY, sin(u * PI))
			var localMid: Vector3 = invStim * midW
			var offDir: Vector3 = (invStim.basis * rDir).normalized() * halfThick
			var curL: Vector3 = localMid - offDir
			var curR: Vector3 = localMid + offDir
			if s > 0:
				var u0: float = float(s - 1) / float(arcSteps)
				arcST.set_normal(Vector3.UP); arcST.set_uv(Vector2(u0, 0.0)); arcST.add_vertex(prevL)
				arcST.set_normal(Vector3.UP); arcST.set_uv(Vector2(u0, 1.0)); arcST.add_vertex(prevR)
				arcST.set_normal(Vector3.UP); arcST.set_uv(Vector2(u, 1.0)); arcST.add_vertex(curR)
				arcST.set_normal(Vector3.UP); arcST.set_uv(Vector2(u0, 0.0)); arcST.add_vertex(prevL)
				arcST.set_normal(Vector3.UP); arcST.set_uv(Vector2(u, 1.0)); arcST.add_vertex(curR)
				arcST.set_normal(Vector3.UP); arcST.set_uv(Vector2(u, 0.0)); arcST.add_vertex(curL)
			prevL = curL
			prevR = curR
	var goldenArcMat: ShaderMaterial = createGoldenArcMaterial()
	var goldenArcView: MeshInstance3D = MeshInstance3D.new()
	goldenArcView.name = "StimulationsParabolicGoldArcs"
	goldenArcView.mesh = arcST.commit()
	goldenArcView.material_override = goldenArcMat
	goldenArcView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stimRoot.add_child(goldenArcView)

	synesthesiaArches.append({
		"kind": "stimulations_stage",
		"node": stimRoot,
		"start": 56.5,
		"end": 75.5,
		"circuitMat": circuitMat,
		"prismMat": prismMat,
		"arcMat": goldenArcMat,
	})

	# 2. T07-A2: 90-Degree Tangent Light-Folding Beams (SINE 37.8-41.0s & STIMULATIONS 60.5-66.8s)
	# Strictly outside >= hw+1.8m with overhead fold leg at Y >= 5.6m (SINE) / Y >= 7.6m (STIM), 0 colliders, 1 MultiMesh per window!
	var foldWindows: Array[Dictionary] = [
		{"name": "TangentFold_Sine", "start": 36.8, "end": 42.5, "times": [38.05, 38.75, 39.45, 40.15], "topY": 5.85, "col": CYAN},
		{"name": "TangentFold_Stim", "start": 59.0, "end": 68.0, "times": [60.90, 62.10, 63.35, 64.60, 65.85], "topY": 7.65, "col": GOLD},
	]
	for fw: Dictionary in foldWindows:
		var fTimes: Array = fw["times"] as Array
		var midT: float = float(fTimes[fTimes.size() / 2])
		var fRoot: Node3D = Node3D.new()
		fRoot.name = str(fw["name"])
		fRoot.position = level.routePosition(midT)
		roadArchesRoot.add_child(fRoot)
		var invF: Transform3D = fRoot.transform.affine_inverse()
		var slots: Array[Dictionary] = []
		var topClear: float = float(fw["topY"])
		for tIdx: int in range(fTimes.size()):
			var ft: float = float(fTimes[tIdx])
			var rPos: Vector3 = level.routePosition(ft)
			var rDir: Vector3 = level.routePosition(minf(ft + 0.35, level.duration)) - level.routePosition(maxf(0.0, ft - 0.35))
			rDir.y = 0.0
			rDir = rDir.normalized() if rDir.length_squared() > 0.0001 else Vector3.FORWARD
			var rAcross: Vector3 = Vector3.UP.cross(rDir).normalized()
			var fy: float = level.heightAt(ft)
			var latOff: float = maxf(float(level.corridorHalfWidthAt(ft)) + 2.25, 4.35)
			var sideSign: float = -1.0 if (tIdx % 2 == 0) else 1.0
			var baseW: Vector3 = Vector3(rPos.x, fy, rPos.z) + rAcross * (sideSign * latOff)
			var kneeW: Vector3 = baseW + Vector3(0.0, topClear, 0.0)
			var tipW: Vector3 = kneeW - rAcross * (sideSign * (latOff * 1.92))
			slots.append({
				"hitTime": ft,
				"baseLocal": invF * baseW,
				"kneeLocal": invF * kneeW,
				"tipLocal": invF * tipW,
			})
		# 2 beam segments per L-fold (vertical riser + 90-deg horizontal tangent crossbar)
		var fMMView: MultiMeshInstance3D = createDynamicMultiMesh(fRoot, str(fw["name"]) + "MM", slots.size() * 2, fw["col"] as Color, 0.72, false, true)
		synesthesiaArches.append({
			"kind": "tangent_fold",
			"node": fRoot,
			"start": float(fw["start"]),
			"end": float(fw["end"]),
			"mm": fMMView,
			"slots": slots,
		})

func findAirborneEvent(idStr: String) -> Dictionary:
	for ev: Dictionary in cachedAirborneEvents:
		if str(ev.get("id", "")) == idStr:
			return ev
	return {}

func sampleAirbornePoint(ev: Dictionary, u: float) -> Vector3:
	var evStart: float = float(ev.get("start", 0.0))
	var evEnd: float = float(ev.get("end", evStart + 1.0))
	var pStart: Vector3 = level.routePosition(evStart)
	var pEnd: Vector3 = level.routePosition(evEnd)
	var pos: Vector3 = pStart.lerp(pEnd, u)
	var startY: float = float(ev.get("startY", pStart.y))
	var endY: float = float(ev.get("endY", pEnd.y))
	var kindStr: String = str(ev.get("kind", "ascent"))
	var lift: float = float(ev.get("apexLift", 0.0))
	if kindStr == "drop":
		pos.y = lerpf(startY, endY, u * u)
	else:
		pos.y = lerpf(startY, endY, u) + 4.0 * u * (1.0 - u) * lift
	return pos

func airborneFrameAt(ev: Dictionary) -> Dictionary:
	var evStart: float = float(ev.get("start", 0.0))
	var evEnd: float = float(ev.get("end", evStart + 1.0))
	var pStart: Vector3 = level.routePosition(evStart)
	var pEnd: Vector3 = level.routePosition(evEnd)
	var dir: Vector3 = pEnd - pStart
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	var across: Vector3 = Vector3.UP.cross(dir).normalized()
	var midTime: float = (evStart + evEnd) * 0.5
	var hw: float = maxf(float(level.corridorHalfWidthAt(midTime)), float(ev.get("padHalfWidth", 2.0)))
	var safeRadius: float = maxf(4.65, hw + 2.05)
	return {"start": evStart, "end": evEnd, "pStart": pStart, "pEnd": pEnd, "dir": dir, "across": across, "hw": hw, "radius": safeRadius}

func buildAirborneLandscapes() -> void:
	airborneLandscapesRoot = Node3D.new()
	airborneLandscapesRoot.name = "AirborneShaftLandscapes"
	add_child(airborneLandscapesRoot)
	airborneLandscapes.clear()

	# 1. E01 (15.20-15.95s, Drop -3.8m): 4-tier cyan-blue deep-dive circuit ring shaft
	var ev01: Dictionary = findAirborneEvent("E01")
	if not ev01.is_empty():
		var f01: Dictionary = airborneFrameAt(ev01)
		var root01: Node3D = Node3D.new()
		root01.name = "ShaftE01_CircuitDive"
		airborneLandscapesRoot.add_child(root01)
		var r01: float = float(f01["radius"])
		var dir01: Vector3 = f01["dir"]
		var across01: Vector3 = f01["across"]
		var rings01: Array[MeshInstance3D] = []
		var shaftB01: Dictionary = batchNew()
		var pTop01: Vector3 = sampleAirbornePoint(ev01, 0.08)
		var pBot01: Vector3 = sampleAirbornePoint(ev01, 0.92)
		for side: float in [-1.0, 1.0]:
			batchBeam(shaftB01, pTop01 + across01 * (side * (r01 + 0.45)) + Vector3.UP * 2.2, pBot01 + across01 * (side * (r01 + 0.45)) - Vector3.UP * 3.5, 0.16, OBSIDIAN)
			batchBeam(shaftB01, pTop01 + across01 * (side * (r01 + 0.18)) + Vector3.UP * 1.8, pBot01 + across01 * (side * (r01 + 0.18)) - Vector3.UP * 2.5, 0.08, BLUE, 0.45)
		flushBatch(root01, shaftB01, "E01Rails")
		for tier: int in range(4):
			var u: float = lerpf(0.16, 0.86, float(tier) / 3.0)
			var pt: Vector3 = sampleAirbornePoint(ev01, u)
			var holder: Node3D = Node3D.new()
			holder.global_transform = Transform3D(Basis(across01, Vector3.UP, dir01), pt)
			root01.add_child(holder)
			var rMesh: MeshInstance3D = ring(holder, Vector3.ZERO, r01 + float(tier) * 0.22, 0.16, CYAN if tier % 2 == 0 else BLUE, true, 0.52)
			rMesh.rotation.x = deg_to_rad(52.0)
			rings01.append(rMesh)
		airborneLandscapes.append({"kind": "e01_shaft", "node": root01, "start": float(f01["start"]) - 6.0, "end": float(f01["end"]) + 5.5, "evStart": float(f01["start"]), "evEnd": float(f01["end"]), "rings": rings01, "anchor": sampleAirbornePoint(ev01, 0.5)})

	# 2. E02 (38.25-38.72s, Micro-Hop +1.8m): Sine crest flanking telemetry masts
	var ev02: Dictionary = findAirborneEvent("E02")
	if not ev02.is_empty():
		var f02: Dictionary = airborneFrameAt(ev02)
		var root02: Node3D = Node3D.new()
		root02.name = "AerialE02_SineCrest"
		airborneLandscapesRoot.add_child(root02)
		var mid02: Vector3 = sampleAirbornePoint(ev02, 0.5)
		var across02: Vector3 = f02["across"]
		var r02: float = float(f02["radius"])
		var b02: Dictionary = batchNew()
		for side: float in [-1.0, 1.0]:
			var basePt: Vector3 = mid02 + across02 * (side * r02)
			batchBeam(b02, basePt - Vector3.UP * 5.0, basePt + Vector3.UP * 4.2, 0.16, SLATE)
			batchBeam(b02, basePt - Vector3.UP * 1.2, basePt + Vector3.UP * 3.8, 0.08, CYAN, 0.58)
			batchBox(b02, basePt + Vector3.UP * 4.2, Vector3(0.55, 0.16, 0.55), GOLD, 0.55)
		var fl02: Dictionary = flushBatch(root02, b02, "E02Masts", true)
		airborneLandscapes.append({"kind": "pulse_landmark", "node": root02, "start": float(f02["start"]) - 5.5, "end": float(f02["end"]) + 5.0, "glowMats": fl02["glowMats"], "anchor": mid02})

	# 3. E03 ("So deeply", 57.35-58.65s, -7.2m SHOWPIECE): 5-tier cyan-gold shaft rings + water-cooling cascades + mirror basin!
	var ev03: Dictionary = findAirborneEvent("E03")
	if not ev03.is_empty():
		var f03: Dictionary = airborneFrameAt(ev03)
		var root03: Node3D = Node3D.new()
		root03.name = "ShaftE03_SoDeeplyWaterfall"
		airborneLandscapesRoot.add_child(root03)
		var r03: float = maxf(4.85, float(f03["hw"]) + 2.25)
		var dir03: Vector3 = f03["dir"]
		var across03: Vector3 = f03["across"]
		var startY03: float = float(ev03.get("startY", 5.2))
		var endY03: float = float(ev03.get("endY", -2.0))
		var pEnd03: Vector3 = f03["pEnd"]
		var shaftRings03: Array[Node3D] = []
		for tier: int in range(5):
			var u: float = lerpf(0.12, 0.88, float(tier) / 4.0)
			var pt: Vector3 = sampleAirbornePoint(ev03, u)
			var ringR: float = r03 + float(tier) * 0.26
			var ringHolder: Node3D = Node3D.new()
			ringHolder.global_transform = Transform3D(Basis(across03, Vector3.UP, dir03), pt)
			root03.add_child(ringHolder)
			var colMain: Color = CYAN if tier % 2 == 0 else GOLD
			var mainTorus: MeshInstance3D = ring(ringHolder, Vector3.ZERO, ringR, 0.20, colMain, true, 0.62)
			mainTorus.rotation.x = deg_to_rad(46.0)
			var innerB: Dictionary = batchNew()
			var tilt46: Basis = Basis(Vector3.RIGHT, deg_to_rad(46.0))
			for tick: int in range(8):
				var ang: float = float(tick) * TAU / 8.0
				var vIn: Vector3 = tilt46 * Vector3(cos(ang) * (ringR + 0.15), sin(ang) * (ringR + 0.15), 0.0)
				var vOut: Vector3 = tilt46 * Vector3(cos(ang) * (ringR + 0.72), sin(ang) * (ringR + 0.72), 0.0)
				batchBeam(innerB, vIn, vOut, 0.10, GOLD if tier % 2 == 0 else CYAN, 0.55)
			flushBatch(ringHolder, innerB, "E03RingTicks")
			shaftRings03.append(ringHolder)

		# Flanking water-cooling vertical light columns & lower mirror-basin halo
		var staticB03: Dictionary = batchNew()
		var fallAnchorPts: Array[Vector3] = []
		for colIdx: int in range(6):
			var fu: float = lerpf(0.08, 0.92, float(colIdx) / 5.0)
			var fPt: Vector3 = sampleAirbornePoint(ev03, fu)
			for side: float in [-1.0, 1.0]:
				var colXZ: Vector3 = Vector3(fPt.x, 0.0, fPt.z) + across03 * (side * (r03 + 0.95 + float(colIdx) * 0.14))
				var topP: Vector3 = Vector3(colXZ.x, startY03 + 2.2, colXZ.z)
				var botP: Vector3 = Vector3(colXZ.x, endY03 - 4.5, colXZ.z)
				batchBeam(staticB03, topP, botP, 0.24, Color("13263a"))
				batchBeam(staticB03, topP - across03 * (side * 0.18), botP - across03 * (side * 0.18), 0.10, CYAN if colIdx % 2 == 0 else GOLD, 0.58)
				fallAnchorPts.append(Vector3(colXZ.x, 0.0, colXZ.z) - across03 * (side * 0.34))
		# Lower mirror basin glowing perimeter below landing deck (endY - 0.68 -> zero Z-fighting!)
		var basinCenter: Vector3 = Vector3(pEnd03.x, endY03 - 0.68, pEnd03.z) + dir03 * 1.5
		batchRing(staticB03, basinCenter, r03 + 1.4, 0.18, CYAN, false, 0.52, 28)
		batchRing(staticB03, basinCenter - Vector3.UP * 0.25, r03 + 3.4, 0.14, GOLD, false, 0.42, 28)
		batchRing(staticB03, basinCenter - Vector3.UP * 0.55, r03 + 5.6, 0.12, BLUE, false, 0.35, 28)
		flushBatch(root03, staticB03, "E03BasinCols")

		# Animated cascading waterfall light streaks (single MultiMeshInstance3D, 24 streams = 1 Draw Call!)
		var dropMM03: MultiMeshInstance3D = createDynamicMultiMesh(root03, "E03WaterfallStreaksMM", 24, CYAN, 0.72)
		airborneLandscapes.append({
			"kind": "e03_deeply_shaft",
			"node": root03,
			"start": float(f03["start"]) - 6.8,
			"end": float(f03["end"]) + 6.5,
			"evStart": float(f03["start"]),
			"evEnd": float(f03["end"]),
			"rings": shaftRings03,
			"dropMM": dropMM03,
			"fallAnchors": fallAnchorPts,
			"topY": startY03 + 1.8,
			"botY": endY03 - 1.2,
			"anchor": sampleAirbornePoint(ev03, 0.5),
		})

	# 4A-C. E04A/B/C (74.36..75.58, 79.90..81.12, 81.74..82.96s, 3-tier garden drops): Framed storybook light shafts
	for dropSpec: Array in [["E04A", "AerialE04A_GardenDrop1", Color("86b87d"), Color("f3eadc")], ["E04B", "AerialE04B_GardenDrop2", Color("e07b64"), Color("f3eadc")], ["E04C", "AerialE04C_GardenDrop3", Color("6fa8c9"), Color("f3eadc")]]:
		var evDropId: String = str(dropSpec[0])
		var evDrop: Dictionary = findAirborneEvent(evDropId)
		if not evDrop.is_empty():
			var fd: Dictionary = airborneFrameAt(evDrop)
			var rootD: Node3D = Node3D.new()
			rootD.name = str(dropSpec[1])
			airborneLandscapesRoot.add_child(rootD)
			var midD: Vector3 = sampleAirbornePoint(evDrop, 0.5)
			var acrossD: Vector3 = fd["across"]
			var dirD: Vector3 = fd["dir"]
			var rD: float = maxf(4.6, float(fd["hw"]) + 2.35)
			var accCol: Color = dropSpec[2] as Color
			var creamCol: Color = dropSpec[3] as Color
			var bD: Dictionary = batchNew()
			for stepIdx: int in range(3):
				var uD: float = 0.20 + float(stepIdx) * 0.30
				var pD: Vector3 = sampleAirbornePoint(evDrop, uD)
				for sideD: float in [-1.0, 1.0]:
					var postBase: Vector3 = pD + acrossD * (sideD * rD)
					batchBeam(bD, postBase - Vector3.UP * 4.5, postBase + Vector3.UP * 4.2, 0.13, accCol if stepIdx == 1 else creamCol, 0.42)
			var flD: Dictionary = flushBatch(rootD, bD, evDropId + "DropShaft", true)
			airborneLandscapes.append({"kind": "pulse_landmark", "node": rootD, "start": float(fd["start"]) - 5.5, "end": float(fd["end"]) + 5.5, "glowMats": flD["glowMats"], "anchor": midD})

	# 4D. E04D (87.38-88.64s, EXISTENCE Soaring Ascent -13.4m -> +3.0m): Tall vertical sunlit cathedral skylight shafts
	var ev04: Dictionary = findAirborneEvent("E04D")
	if ev04.is_empty():
		ev04 = findAirborneEvent("E04")
	if not ev04.is_empty():
		var f04: Dictionary = airborneFrameAt(ev04)
		var root04: Node3D = Node3D.new()
		root04.name = "AerialE04_GardenSkylight"
		airborneLandscapesRoot.add_child(root04)
		var mid04: Vector3 = sampleAirbornePoint(ev04, 0.5)
		var across04: Vector3 = f04["across"]
		var r04: float = maxf(4.8, float(f04["radius"]))
		var b04: Dictionary = batchNew()
		for side: float in [-1.0, 1.0]:
			for stepIdx: int in range(4):
				var sp: Vector3 = sampleAirbornePoint(ev04, 0.15 + float(stepIdx) * 0.24) + across04 * (side * (r04 + 0.35))
				batchBeam(b04, sp - Vector3.UP * 5.5, sp + Vector3.UP * 7.5, 0.16, CERAMIC if stepIdx > 0 else GOLD, 0.56)
		var fl04: Dictionary = flushBatch(root04, b04, "E04Skylight", true)
		airborneLandscapes.append({"kind": "pulse_landmark", "node": root04, "start": float(f04["start"]) - 6.0, "end": float(f04["end"]) + 5.5, "glowMats": fl04["glowMats"], "anchor": mid04})

	# 5. E05 (101.40-103.42s, Drop -11.0m): 3-tier calm coaxial horizontal luminous rings tracking the parabolic trance plunge
	var ev05: Dictionary = findAirborneEvent("E05")
	if not ev05.is_empty():
		var f05: Dictionary = airborneFrameAt(ev05)
		var root05: Node3D = Node3D.new()
		root05.name = "ShaftE05_TranceRipple"
		airborneLandscapesRoot.add_child(root05)
		var dir05: Vector3 = f05["dir"]
		var across05: Vector3 = f05["across"]
		var startY05: float = float(ev05.get("startY", 3.0))
		var endY05: float = float(ev05.get("endY", -8.0))
		var shaftSpecs: Array[Dictionary] = [
			{"u": 0.34, "y": lerpf(startY05, endY05, 0.34 * 0.34) - 0.30, "r": 3.05, "col": INDIGO.lerp(VIOLET, 0.30), "em": 0.38},
			{"u": 0.54, "y": lerpf(startY05, endY05, 0.54 * 0.54) - 0.30, "r": 3.28, "col": INDIGO.lerp(VIOLET, 0.48), "em": 0.36},
			{"u": 0.72, "y": lerpf(startY05, endY05, 0.72 * 0.72) - 0.30, "r": 3.50, "col": VIOLET.lerp(INDIGO, 0.25), "em": 0.34},
		]
		var rings05: Array[Node3D] = []
		for tier: int in range(shaftSpecs.size()):
			var sp: Dictionary = shaftSpecs[tier]
			var pt: Vector3 = sampleAirbornePoint(ev05, float(sp["u"]))
			pt.y = float(sp["y"])
			var holder: Node3D = Node3D.new()
			holder.global_transform = Transform3D(Basis(across05, Vector3.UP, dir05), pt)
			root05.add_child(holder)
			var rVal: float = float(sp["r"])
			var torus: TorusMesh = TorusMesh.new()
			torus.inner_radius = rVal - 0.065
			torus.outer_radius = rVal + 0.065
			torus.rings = 48
			torus.ring_segments = 12
			var rMesh: MeshInstance3D = MeshInstance3D.new()
			rMesh.name = "ShaftRing%d" % tier
			rMesh.mesh = torus
			rMesh.material_override = material(sp["col"] as Color, float(sp["em"]))
			rMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(rMesh)
			rings05.append(holder)
		airborneLandscapes.append({"kind": "e05_trance_shaft", "node": root05, "start": float(f05["start"]) - 6.0, "end": float(f05["end"]) + 5.8, "rings": rings05, "anchor": sampleAirbornePoint(ev05, 0.48)})

	# 6. E06 (125.65-126.75s, Ascent +4.5m): Fractured monolith shards flanking Jump #1
	var ev06: Dictionary = findAirborneEvent("E06")
	if not ev06.is_empty():
		var f06: Dictionary = airborneFrameAt(ev06)
		var root06: Node3D = Node3D.new()
		root06.name = "AerialE06_GodRiftShards"
		airborneLandscapesRoot.add_child(root06)
		var across06: Vector3 = f06["across"]
		var r06: float = float(f06["radius"])
		var b06: Dictionary = batchNew()
		for i: int in range(6):
			var side: float = -1.0 if i % 2 == 0 else 1.0
			var u: float = lerpf(0.42, 0.90, float(i / 2) / 2.0) if (i % 2 == 0) else lerpf(0.16, 0.88, float(i / 2) / 2.0)
			var sp: Vector3 = sampleAirbornePoint(ev06, u) + across06 * (side * (r06 + 0.65 + float(i % 2) * 0.8))
			var tilt: Basis = Basis(Vector3.FORWARD, side * deg_to_rad(14.0 + float(i) * 3.0))
			batchBox(b06, sp - Vector3.UP * 1.5, Vector3(0.75, 3.6 + float(i % 3) * 1.2, 0.75), SLATE, 0.0, tilt)
			batchBeam(b06, sp - Vector3.UP * 3.2, sp + Vector3.UP * 2.8, 0.10, RED if i % 2 == 0 else GOLD, 0.58)
		var fl06: Dictionary = flushBatch(root06, b06, "E06Shards", true)
		airborneLandscapes.append({"kind": "pulse_landmark", "node": root06, "start": float(f06["start"]) - 5.5, "end": float(f06["end"]) + 5.0, "glowMats": fl06["glowMats"], "anchor": sampleAirbornePoint(ev06, 0.5)})

	# 7. E07-E08 (C4 Deep-V Industrial Canyon, 134.50-139.65s): Glowing reactor core + red/blue altitude ruler columns
	var ev07: Dictionary = findAirborneEvent("E07")
	var ev08: Dictionary = findAirborneEvent("E08")
	if not ev07.is_empty() and not ev08.is_empty():
		var f07: Dictionary = airborneFrameAt(ev07)
		var f08: Dictionary = airborneFrameAt(ev08)
		var rootC4: Node3D = Node3D.new()
		rootC4.name = "CanyonE07E08_ReactorAbyss"
		airborneLandscapesRoot.add_child(rootC4)
		var valleyPt: Vector3 = (sampleAirbornePoint(ev07, 0.92) + sampleAirbornePoint(ev08, 0.08)) * 0.5
		var valleyFloorY: float = minf(float(ev07.get("endY", 1.0)), float(ev08.get("startY", 1.0)))
		# Place reactor core deep in canyon chasm on background flank (clear of route >= 6.5m & below deck)
		var reactorCenter: Vector3 = Vector3(valleyPt.x, valleyFloorY - 4.6, valleyPt.z) + (f07["across"] as Vector3) * 7.8
		var reactorPivot: Node3D = Node3D.new()
		reactorPivot.position = reactorCenter
		rootC4.add_child(reactorPivot)
		var rcBatch: Dictionary = batchNew()
		batchRing(rcBatch, Vector3.ZERO, 3.1, 0.24, CYAN, false, 0.65, 24)
		batchRing(rcBatch, Vector3.UP * 1.4, 2.3, 0.18, RED, false, 0.62, 20)
		batchRing(rcBatch, Vector3.DOWN * 1.4, 2.3, 0.18, RED, false, 0.62, 20)
		batchRing(rcBatch, Vector3.ZERO, 2.7, 0.16, GOLD, true, 0.55, 20)
		for fin: int in range(6):
			var fa: float = float(fin) * TAU / 6.0
			batchBeam(rcBatch, Vector3(cos(fa) * 3.1, -3.2, sin(fa) * 3.1), Vector3(cos(fa) * 3.1, 3.2, sin(fa) * 3.1), 0.20, OBSIDIAN)
		flushBatch(reactorPivot, rcBatch, "ReactorCage")
		var reactorCore: MeshInstance3D = sphere(reactorPivot, Vector3.ZERO, Vector3.ONE * 2.15, CYAN, 0.80)

		# Red/Blue altitude scale ruler columns flanking E07 & E08 gaps
		var rulerBatch: Dictionary = batchNew()
		for evPair: Dictionary in [{"ev": ev07, "f": f07, "isAscent": false}, {"ev": ev08, "f": f08, "isAscent": true}]:
			var eDict: Dictionary = evPair["ev"]
			var fDict: Dictionary = evPair["f"]
			var rVal: float = float(fDict["radius"]) + 0.35
			var acVec: Vector3 = fDict["across"]
			var isAsc: bool = bool(evPair["isAscent"])
			for uStep: float in [0.28, 0.72]:
				var basePt: Vector3 = sampleAirbornePoint(eDict, uStep)
				for side: float in [-1.0, 1.0]:
					var colBase: Vector3 = Vector3(basePt.x, valleyFloorY - 6.0, basePt.z) + acVec * (side * rVal)
					var colTop: Vector3 = Vector3(basePt.x, valleyFloorY + 7.5, basePt.z) + acVec * (side * rVal)
					batchBeam(rulerBatch, colBase, colTop, 0.22, OBSIDIAN)
					for tIdx: int in range(8):
						var ty: float = lerpf(valleyFloorY - 2.0, valleyFloorY + 6.8, float(tIdx) / 7.0)
						var tickCol: Color = RED if tIdx >= 4 else CYAN
						batchBox(rulerBatch, Vector3(colBase.x, ty, colBase.z) - acVec * (side * 0.38), Vector3(0.62, 0.11, 0.16), tickCol, 0.60)
					if isAsc:
						batchBeam(rulerBatch, Vector3(colBase.x, valleyFloorY + 6.6, colBase.z) - acVec * (side * 0.22), Vector3(colBase.x, valleyFloorY - 5.2, colBase.z) - acVec * (side * 0.22), 0.09, CYAN, 0.55)
		var flC4: Dictionary = flushBatch(rootC4, rulerBatch, "C4Rulers", true)
		airborneLandscapes.append({
			"kind": "c4_reactor",
			"node": rootC4,
			"start": float(f07["start"]) - 5.5,
			"end": float(f08["end"]) + 5.5,
			"pivot": reactorPivot,
			"core": reactorCore,
			"glowMats": flC4["glowMats"],
			"anchor": valleyPt,
		})

	# 8. E09-E10 (Basketball micro-hops, 141.52-143.88s): Processor stepped glowing heatsink wings (E11 is high cloud sea)
	var stepIds: Array[String] = ["E09", "E10"]
	for stIdx: int in range(stepIds.size()):
		var evStep: Dictionary = findAirborneEvent(stepIds[stIdx])
		if evStep.is_empty():
			continue
		var fSt: Dictionary = airborneFrameAt(evStep)
		var rootSt: Node3D = Node3D.new()
		rootSt.name = "HeatsinkStep_%s" % stepIds[stIdx]
		airborneLandscapesRoot.add_child(rootSt)
		var midSt: Vector3 = sampleAirbornePoint(evStep, 0.5)
		var acSt: Vector3 = fSt["across"]
		var dirSt: Vector3 = fSt["dir"]
		var rSt: float = maxf(4.15, float(fSt["hw"]) + 1.95)
		var wingRig: Node3D = Node3D.new()
		wingRig.global_transform = Transform3D(Basis(acSt, Vector3.UP, dirSt), midSt)
		rootSt.add_child(wingRig)
		var wingBatch: Dictionary = batchNew()
		for side: float in [-1.0, 1.0]:
			for finIdx: int in range(4):
				var fz: float = -1.65 + float(finIdx) * 1.10
				var finH: float = 2.6 + float(finIdx) * 0.45
				batchBox(wingBatch, Vector3(side * (rSt + 0.35), finH * 0.3 - 1.2, fz), Vector3(0.85, finH, 0.24), OBSIDIAN)
				batchBox(wingBatch, Vector3(side * (rSt - 0.08), finH * 0.3 - 1.2, fz), Vector3(0.10, finH * 0.92, 0.14), CYAN if stIdx < 2 else RED, 0.62)
		var flSt: Dictionary = flushBatch(wingRig, wingBatch, "HeatsinkWings", true)
		airborneLandscapes.append({
			"kind": "heatsink_step",
			"node": rootSt,
			"start": float(fSt["start"]) - 5.2,
			"end": float(fSt["end"]) + 4.8,
			"rig": wingRig,
			"baseY": midSt.y,
			"hitTime": (float(fSt["start"]) + float(fSt["end"])) * 0.5,
			"glowMats": flSt["glowMats"],
			"anchor": midSt,
		})

	# 9. (E12a/E12b StepRisers removed in v26 for clean floating E12_01..11 island hops & 360-deg orbit clearance)

	# 10. E13 (Jump #4, 175.82-177.30s, -6.1m Plunge): Minimalist 2-ring ivory-to-violet cloud-rift descent portal
	var ev13: Dictionary = findAirborneEvent("E13")
	if not ev13.is_empty():
		var f13: Dictionary = airborneFrameAt(ev13)
		var root13: Node3D = Node3D.new()
		root13.name = "ShaftE13_CloudRiftPlunge"
		airborneLandscapesRoot.add_child(root13)
		var r13: float = maxf(4.80, float(f13["hw"]) + 2.05)
		var dir13: Vector3 = f13["dir"]
		var ac13: Vector3 = f13["across"]
		var rings13: Array[Node3D] = []
		for tier: int in range(2):
			var u: float = 0.24 if tier == 0 else 0.78
			var pt: Vector3 = sampleAirbornePoint(ev13, u)
			var blendNight: float = float(tier)
			var ringCol: Color = Color("eef2f7").lerp(Color("9d82e3"), blendNight * 0.85)
			var holder: Node3D = Node3D.new()
			holder.global_transform = Transform3D(Basis(ac13, Vector3.UP, dir13), pt)
			root13.add_child(holder)
			var rMesh: MeshInstance3D = ring(holder, Vector3.ZERO, r13 + float(tier) * 0.45, 0.095, ringCol, true, 0.36 + blendNight * 0.14)
			rMesh.rotation.x = deg_to_rad(86.0 + blendNight * 22.0)
			rings13.append(holder)
		airborneLandscapes.append({"kind": "e13_cloud_rift", "node": root13, "start": float(f13["start"]) - 3.0, "end": float(f13["end"]) + 5.0, "evStart": float(f13["start"]), "rings": rings13, "anchor": sampleAirbornePoint(ev13, 0.5)})

	# 11. E14 (Jump #5, 207.50-209.25s, +5.5m Temple Ascent): Golden sanctuary light pillars
	var ev14: Dictionary = findAirborneEvent("E14")
	if not ev14.is_empty():
		var f14: Dictionary = airborneFrameAt(ev14)
		var root14: Node3D = Node3D.new()
		root14.name = "AerialE14_TemplePillars"
		airborneLandscapesRoot.add_child(root14)
		var ac14: Vector3 = f14["across"]
		var r14: float = maxf(5.05, float(f14["hw"]) + 2.35)
		var b14: Dictionary = batchNew()
		for colIdx: int in range(4):
			var u: float = lerpf(0.14, 0.88, float(colIdx) / 3.0)
			var pt: Vector3 = sampleAirbornePoint(ev14, u)
			for side: float in [-1.0, 1.0]:
				var basePt: Vector3 = pt + ac14 * (side * (r14 + float(colIdx) * 0.35))
				batchBeam(b14, basePt - Vector3.UP * 8.5, basePt + Vector3.UP * (5.5 + float(colIdx) * 0.9), 0.30, OBSIDIAN)
				batchBeam(b14, basePt - Vector3.UP * 7.5 - ac14 * (side * 0.22), basePt + Vector3.UP * (6.2 + float(colIdx) * 0.9) - ac14 * (side * 0.22), 0.12, GOLD, 0.72)
				batchBox(b14, basePt + Vector3.UP * (6.3 + float(colIdx) * 0.9), Vector3(0.55, 0.22, 0.55), CERAMIC, 0.60)
		var fl14: Dictionary = flushBatch(root14, b14, "TemplePillars", true)
		airborneLandscapes.append({"kind": "pulse_landmark", "node": root14, "start": float(f14["start"]) - 6.5, "end": 213.0, "glowMats": fl14["glowMats"], "anchor": sampleAirbornePoint(ev14, 0.5)})

func updateAirborneLandscapes(time: float, playerPosition: Vector3, _voice: float, rhythm: Dictionary) -> void:
	var beatPulse: float = float(rhythm.get("beatPulse", 0.0))
	var halfBarPulse: float = float(rhythm.get("halfBarPulse", 0.0))
	var barWave: float = float(rhythm.get("barWave", 0.5))
	var avEnergy: float = float(rhythm.get("avEnergy", 0.0))
	for entry: Dictionary in airborneLandscapes:
		var node: Node3D = entry["node"]
		var start: float = float(entry["start"])
		var end: float = float(entry["end"])
		var anchorPt: Vector3 = entry["anchor"] as Vector3
		var shown: bool = time >= start and time <= end and anchorPt.distance_squared_to(playerPosition) < 200.0 * 200.0
		if node.visible != shown:
			node.visible = shown
		if not shown:
			continue
		var kind: String = str(entry["kind"])
		match kind:
			"e01_shaft":
				var evStart: float = float(entry["evStart"])
				var evEnd: float = float(entry["evEnd"])
				var prog: float = clampf((time - (evStart - 0.55)) / maxf(0.1, (evEnd - evStart) + 0.55), 0.0, 1.0)
				var ringsList: Array = entry["rings"]
				for i: int in range(ringsList.size()):
					var rMesh: MeshInstance3D = ringsList[i] as MeshInstance3D
					var lit: float = smoothstep(float(i) * 0.22, float(i) * 0.22 + 0.24, prog)
					setPulse(rMesh, CYAN if i % 2 == 0 else BLUE, 0.28 + lit * 0.45 + beatPulse * 0.22)
			"e03_deeply_shaft":
				var ringsList: Array = entry["rings"]
				for i: int in range(ringsList.size()):
					var rHolder: Node3D = ringsList[i] as Node3D
					var sPulse: float = 1.0 + 0.035 * sin(time * 3.8 - float(i) * 0.85) + avEnergy * 0.025
					rHolder.scale = Vector3(sPulse, sPulse, 1.0)
				var dropMM: MultiMeshInstance3D = entry["dropMM"] as MultiMeshInstance3D
				var mm: MultiMesh = dropMM.multimesh
				var anchors: Array = entry["fallAnchors"]
				var topY: float = float(entry["topY"])
				var botY: float = float(entry["botY"])
				var spanY: float = maxf(1.0, topY - botY)
				var anchorCount: int = anchors.size()
				if anchorCount > 0:
					for dIdx: int in range(mm.instance_count):
						var baseXZ: Vector3 = anchors[dIdx % anchorCount] as Vector3
						var phase: float = fposmod(time * 0.88 + float(dIdx) * 0.173, 1.0)
						var curY: float = topY - phase * spanY
						var streakLen: float = 1.45 + avEnergy * 0.65
						mm.set_instance_transform(dIdx, Transform3D(Basis.from_scale(Vector3(0.11, streakLen, 0.11)), Vector3(baseXZ.x, curY, baseXZ.z)))
			"e05_trance_shaft":
				var ringsList: Array = entry["rings"]
				for i: int in range(ringsList.size()):
					var rHolder: Node3D = ringsList[i] as Node3D
					var breathe: float = 1.0 + 0.025 * sin(time * 2.8 - float(i) * 0.9) + avEnergy * 0.02
					rHolder.scale = Vector3(breathe, 1.0, breathe)
			"c4_reactor":
				var piv: Node3D = entry["pivot"] as Node3D
				piv.rotation.y = time * 0.62
				var coreMesh: MeshInstance3D = entry["core"] as MeshInstance3D
				coreMesh.scale = Vector3.ONE * (2.05 + beatPulse * 0.35 + halfBarPulse * 0.25)
				for gMat: StandardMaterial3D in entry["glowMats"]:
					gMat.emission_energy_multiplier = 0.34 + halfBarPulse * 0.28 + beatPulse * 0.14
			"heatsink_step":
				var rig: Node3D = entry["rig"] as Node3D
				var baseY: float = float(entry["baseY"])
				var hitTime: float = float(entry["hitTime"])
				var hopBoost: float = exp(-pow((time - hitTime) / 0.38, 2.0)) * 0.55
				rig.position.y = baseY + beatPulse * 0.28 + hopBoost
				for gMat: StandardMaterial3D in entry["glowMats"]:
					gMat.emission_energy_multiplier = 0.35 + beatPulse * 0.26 + hopBoost * 0.45
			"e13_cloud_rift":
				var ringsList: Array = entry["rings"]
				var evStart13: float = float(entry.get("evStart", 175.82))
				var emerge13: float = smoothstep(evStart13 - 3.0, evStart13 - 1.2, time)
				for i: int in range(ringsList.size()):
					var rHolder: Node3D = ringsList[i] as Node3D
					var sVal: float = maxf(0.001, emerge13 * (1.0 + 0.03 * sin(time * 2.4 - float(i) * 0.7)))
					rHolder.scale = Vector3(sVal, sVal, 1.0)
			"pulse_landmark":
				for gMat: StandardMaterial3D in entry["glowMats"]:
					gMat.emission_energy_multiplier = 0.32 + avEnergy * 0.28 + barWave * 0.10

func updateRoadSynesthesiaArches(time: float, playerPosition: Vector3, voice: float, rhythm: Dictionary = {}) -> void:
	var beatPulse: float = float(rhythm.get("beatPulse", 0.0))
	var halfBarPulse: float = float(rhythm.get("halfBarPulse", 0.0))
	var barWave: float = float(rhythm.get("barWave", 0.5))
	var avEnergy: float = float(rhythm.get("avEnergy", clampf(voice, 0.0, 1.0)))
	var vocalVal: float = clampf(voice, 0.0, 1.0)
	for entry: Dictionary in synesthesiaArches:
		var node: Node3D = entry["node"]
		var start: float = float(entry["start"])
		var end: float = float(entry["end"])
		var shown: bool = time >= start and time <= end and node.global_position.distance_squared_to(playerPosition) < 195.0 * 195.0
		if node.visible != shown:
			node.visible = shown
		if not shown:
			continue
		var kind: String = str(entry["kind"])
		match kind:
			"power_breaker":
				var closeU: float = smoothstep(0.229, 1.52, time)
				var pivotNode: Node3D = entry["pivot"]
				pivotNode.rotation.z = deg_to_rad(78.0 * (1.0 - closeU))
			"protection_vault":
				var foldU: float = smoothstep(1.90, 2.48, time)
				(entry["left"] as Node3D).rotation.z = deg_to_rad(68.0 * (1.0 - foldU))
				(entry["right"] as Node3D).rotation.z = deg_to_rad(-68.0 * (1.0 - foldU))
			"start_power_gate":
				var barsList: Array = entry["bars"]
				for idx: int in range(barsList.size()):
					var tier: int = idx / 2
					var litU: float = smoothstep(float(tier) * 0.12, float(tier) * 0.12 + 0.18, time)
					var barMesh: MeshInstance3D = barsList[idx] as MeshInstance3D
					setPulse(barMesh, CYAN if litU > 0.15 else SLATE, litU * (0.58 + beatPulse * 0.25))
			"shield_inner":
				var shieldU: float = smoothstep(1.85, 2.55, time)
				node.scale = Vector3(lerpf(1.22, 1.0, shieldU), lerpf(0.75, 1.0, shieldU), 1.0)
				for gMat: StandardMaterial3D in entry["glowMats"]:
					gMat.emission_energy_multiplier = 0.22 + shieldU * 0.35 + beatPulse * 0.18
			"object_gantry":
				var lowerU: float = smoothstep(5.20, 6.48, time)
				var baseY: float = float(entry["baseY"])
				var drops: Array = entry["drops"]
				for dIdx: int in range(drops.size()):
					var dropNode: Node3D = drops[dIdx] as Node3D
					dropNode.position.y = lerpf(baseY + 5.2, baseY, lowerU)
					dropNode.rotation.y = (1.0 - lowerU) * PI * 0.5 + time * 0.35 * (1.0 if dIdx == 0 else -1.0)
			"parameter_bus":
				var insertU: float = smoothstep(7.56, 9.80, time)
				var barsList: Array = entry["bars"]
				for bInfo: Dictionary in barsList:
					var bMesh: MeshInstance3D = bInfo["mesh"]
					var side: float = float(bInfo["side"])
					var lane: int = int(bInfo["lane"])
					var halfSpan: float = float(bInfo["half"])
					var laneU: float = smoothstep(float(lane) * 0.16, float(lane) * 0.16 + 0.45, insertU)
					bMesh.position.x = side * lerpf(halfSpan * 0.78, halfSpan * 0.36, laneU)
			"init_buffer":
				var cells: Array = entry["cells"]
				for cIdx: int in range(cells.size()):
					var cTime: float = 10.20 + float(cIdx) * 0.16
					var lit: bool = time >= cTime
					var cMesh: MeshInstance3D = cells[cIdx] as MeshInstance3D
					setPulse(cMesh, CYAN if lit else SLATE, (0.55 + beatPulse * 0.25) if lit else 0.0)
			"sim_portal":
				var foldU: float = smoothstep(12.90, 14.04, time)
				(entry["pivot"] as Node3D).rotation.x = deg_to_rad(-90.0 * (1.0 - foldU))
			"drop_runway_rib":
				var dIdx: int = int(entry["index"])
				var wavePhase: float = 0.5 + 0.5 * sin(time * TAU / HALF_BAR_SECONDS - float(dIdx) * 0.95)
				for gMat: StandardMaterial3D in entry["glowMats"]:
					gMat.emission_energy_multiplier = 0.28 + halfBarPulse * 0.32 + beatPulse * 0.18 + wavePhase * 0.22
			"dimension_axis":
				var u1: float = smoothstep(29.82, 30.55, time)
				var u2: float = smoothstep(30.55, 31.35, time)
				var u3: float = smoothstep(31.35, 32.35, time)
				var rx: Node3D = entry["rx"] as Node3D
				var ry: Node3D = entry["ry"] as Node3D
				var rz: Node3D = entry["rz"] as Node3D
				rx.scale = Vector3.ONE * maxf(0.05, u1)
				ry.scale = Vector3.ONE * maxf(0.05, u2)
				rz.scale = Vector3.ONE * maxf(0.05, u3)
				rx.rotation.y = time * 0.35
				ry.rotation.z = time * 0.28
				rz.rotation.x = time * 0.32
			"constellation":
				var beamsList: Array = entry["beams"]
				for bInfo: Dictionary in beamsList:
					var bMesh: MeshInstance3D = bInfo["mesh"]
					var bBase: Vector3 = bInfo["baseScale"]
					var bIdx: int = int(bInfo["index"])
					var bStart: float = 29.82 + float(bIdx) * 0.21
					var bProgress: float = smoothstep(bStart, bStart + 0.55, time)
					bMesh.visible = bProgress > 0.02
					bMesh.scale = Vector3(bBase.x, bBase.y, maxf(0.02, bBase.z * bProgress))
			"compass_arch":
				var sweepU: float = clampf((time - 33.522) / (36.442 - 33.522), 0.0, 1.0)
				(entry["arm"] as Node3D).rotation.y = -sweepU * TAU
				var arcsList: Array = entry["arcs"]
				var litCount: int = int(ceil(sweepU * float(arcsList.size())))
				var fullFlash: bool = time >= 36.35
				for aIdx: int in range(arcsList.size()):
					var segView: MeshInstance3D = arcsList[aIdx] as MeshInstance3D
					segView.visible = aIdx < litCount
					if segView.visible:
						segView.material_override = material(CERAMIC if fullFlash else (CYAN if aIdx % 2 == 0 else GOLD), 0.58 if fullFlash else 0.38)
				# T09: 7-ring beat-anchored radial pop (+8.5% scale + bright cyan flash, 0.28s decay)
				if entry.has("ringMM"):
					var rMMView: MultiMeshInstance3D = entry["ringMM"] as MultiMeshInstance3D
					var rMM: MultiMesh = rMMView.multimesh
					var rTimes: Array = entry["ringTimes"] as Array
					var rBases: Array = entry["ringBases"] as Array
					var popCol: Color = Color("9afaff")
					for rIdx: int in range(rTimes.size()):
						var dt: float = time - float(rTimes[rIdx])
						var pop: float = exp(-maxf(0.0, dt) / 0.28) * smoothstep(-0.04, 0.01, dt) if dt >= -0.05 else 0.0
						var bXf: Transform3D = rBases[rIdx] as Transform3D
						var sc: float = 1.0 + pop * 0.085
						rMM.set_instance_transform(rIdx, Transform3D(bXf.basis * Basis.from_scale(Vector3(sc, 1.0, sc)), bXf.origin))
						var baseC: Color = CYAN if rIdx % 2 == 0 else GOLD
						rMM.set_instance_color(rIdx, baseC.lerp(popCol, pop))
			"sine_canopy":
				var mmView: MultiMeshInstance3D = entry["mm"] as MultiMeshInstance3D
				var mm: MultiMesh = mmView.multimesh
				var halfSpan: float = float(entry["half"])
				var baseY: float = float(entry["baseY"])
				var swIdx: int = int(entry["index"])
				var amp: float = (0.45 + vocalVal * 0.55) * 0.72
				var lockTangent: float = smoothstep(40.15, 40.36, time)
				var phaseBase: float = time * 4.6 + float(swIdx) * 1.4
				for i: int in range(mm.instance_count):
					var nx: float = lerpf(-halfSpan + 0.35, halfSpan - 0.35, float(i) / float(mm.instance_count - 1))
					var wy: float = baseY + sin(nx * 0.85 - phaseBase) * amp
					mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.32, 0.16, 0.24)), Vector3(nx, wy, 0.0)))
				var tanNode: Node3D = entry["tangent"] as Node3D
				var slopeAngle: float = cos(-phaseBase) * amp * 0.42
				tanNode.position.y = baseY + sin(-phaseBase) * amp + 0.85
				tanNode.rotation.z = lerpf(slopeAngle, 0.0, lockTangent)
			"infinity_halo":
				var expU: float = smoothstep(40.84, 43.50, time)
				var loopNode: Node3D = entry["loop"] as Node3D
				loopNode.scale = Vector3.ONE * lerpf(0.45, 1.28, expU)
				var isLimited: bool = time >= 43.55
				for gMat: StandardMaterial3D in entry["glowMats"]:
					gMat.albedo_color = RED if isLimited else CYAN
					gMat.emission = RED if isLimited else CYAN
					gMat.emission_energy_multiplier = 0.42 + expU * 0.32 + beatPulse * 0.14
			"limit_calipers":
				var slamRaw: float = clampf((time - 43.48) / 0.18, 0.0, 1.0)
				var slamU: float = 1.0 - pow(1.0 - slamRaw, 3.0)
				var halfSpan: float = float(entry["half"])
				var jawX: float = lerpf(halfSpan + 1.8, 2.05, slamU)
				(entry["left"] as Node3D).position.x = -jawX
				(entry["right"] as Node3D).position.x = jawX
			"acdc_switch":
				var throwU: float = smoothstep(47.16, 47.34, time)
				(entry["arm"] as Node3D).rotation.z = deg_to_rad(lerpf(38.0, -38.0, throwU))
			"gyro_ring":
				var gIdx: int = int(entry["index"])
				var dirSign: float = 1.0 if gIdx % 2 == 0 else -1.0
				(entry["spinner"] as Node3D).rotation.z = dirSign * time * (2.05 + float(gIdx) * 0.42)
			"epoch_dial":
				(entry["hand"] as Node3D).rotation.z = time * 2.85
			"unite_aqueduct":
				var hitTime: float = float(entry["hitTime"])
				var mergeU: float = smoothstep(hitTime - 2.2, hitTime - 0.55, time)
				var sep: float = 2.6 * pow(1.0 - mergeU, 2.0)
				(entry["left"] as Node3D).position.x = -sep
				(entry["right"] as Node3D).position.x = sep
				(entry["core"] as MeshInstance3D).scale = Vector3.ONE * (0.48 + mergeU * 0.42 + avEnergy * 0.20)
			"fast_forward":
				var hitTime: float = float(entry["hitTime"])
				var ffIdx: int = int(entry["index"])
				var stimFlash: float = exp(-pow((time - 60.91) / 0.38, 2.0)) + exp(-pow((time - 65.69) / 0.38, 2.0))
				var chaseWave: float = 0.5 + 0.5 * sin(time * TAU / BEAT_SECONDS - float(ffIdx) * 1.15)
				for gMat: StandardMaterial3D in entry["glowMats"]:
					gMat.emission_energy_multiplier = 0.30 + vocalVal * 0.35 + chaseWave * 0.22 + stimFlash * 0.45
				node.scale = Vector3.ONE * (1.0 + exp(-pow((time - hitTime) / 0.35, 2.0)) * 0.04)
			"trapped_cube":
				var hitTime: float = float(entry["hitTime"])
				var dropU: float = smoothstep(hitTime - 1.85, hitTime - 0.75, time)
				(entry["rig"] as Node3D).position.y = (1.0 - dropU) * 7.5
			"garden_threshold":
				var flipU: float = smoothstep(71.60, 73.65, time)
				(entry["pivot"] as Node3D).rotation.y = deg_to_rad(lerpf(62.0, 0.0, flipU))
			"origami_trellis":
				var hitTime: float = float(entry["hitTime"])
				var unfoldU: float = smoothstep(hitTime - 1.80, hitTime - 0.80, time)
				var sway: float = sin(time * 2.4) * 0.03 * vocalVal
				(entry["left"] as Node3D).rotation.z = deg_to_rad(86.0 * (1.0 - unfoldU)) + sway
				(entry["right"] as Node3D).rotation.z = deg_to_rad(-86.0 * (1.0 - unfoldU)) - sway
				if entry.has("steamRings"):
					var sRings: Array = entry["steamRings"]
					var topY: float = float(entry["topY"])
					for srIdx: int in range(sRings.size()):
						var srMesh: MeshInstance3D = sRings[srIdx] as MeshInstance3D
						var cyc: float = fposmod(time * 0.45 + float(srIdx) * 0.333, 1.0)
						srMesh.position.y = topY + 0.65 + cyc * 2.2
						var sc: float = maxf(0.15, lerpf(0.65, 1.35, cyc) * sin(cyc * PI))
						srMesh.scale = Vector3(sc, 1.0, sc)
			"cat_arch":
				var hitTime: float = float(entry["hitTime"])
				var unfoldU: float = smoothstep(hitTime - 1.80, hitTime - 0.80, time)
				(entry["left"] as Node3D).rotation.z = deg_to_rad(86.0 * (1.0 - unfoldU))
				(entry["right"] as Node3D).rotation.z = deg_to_rad(-86.0 * (1.0 - unfoldU))
				var purrEnv: float = exp(-pow((time - 83.75) / 0.55, 2.0))
				var purrShimmer: float = sin(time * TAU * 12.0) * 0.045 * purrEnv
				(entry["tail"] as Node3D).rotation.z = sin(time * 2.8) * 0.28 + purrShimmer
			"angel_wings":
				var openU: float = smoothstep(86.10, 88.20, time)
				var vocalLift: float = vocalVal * 4.5
				(entry["left"] as Node3D).rotation.z = deg_to_rad(-48.0 * (1.0 - openU) + vocalLift)
				(entry["right"] as Node3D).rotation.z = deg_to_rad(48.0 * (1.0 - openU) - vocalLift)
				# T08: Floating white octahedron + dual counter-rotating halos + 87.80-87.94s Observer Paradox flash
				var paradoxFlash: float = smoothstep(87.78, 87.82, time) * (1.0 - smoothstep(87.91, 87.95, time))
				if entry.has("octa"):
					var octaNode: MeshInstance3D = entry["octa"] as MeshInstance3D
					octaNode.rotation = Vector3(time * 0.42, time * 0.78, 0.0)
					octaNode.position.y = 8.75 + sin(time * 2.2) * 0.24 + beatPulse * 0.14
					var oMat: StandardMaterial3D = entry["octaMat"] as StandardMaterial3D
					oMat.albedo_color = Color("fcfaf5").lerp(Color("45e8f2"), paradoxFlash * 0.85)
					oMat.emission = Color("fff7e6").lerp(Color("45e8f2"), paradoxFlash * 0.90)
					oMat.emission_energy_multiplier = 0.42 + beatPulse * 0.14 + paradoxFlash * 0.75
				if entry.has("innerHalo"):
					var ih: Node3D = entry["innerHalo"] as Node3D
					ih.rotation = Vector3(sin(time * 0.7) * 0.28, time * 0.85, time * 0.42)
					var oh: Node3D = entry["outerHalo"] as Node3D
					oh.rotation = Vector3(cos(time * 0.5) * 0.22, -time * 0.55, -time * 0.30)
				if entry.has("coneMat"):
					var cMat: ShaderMaterial = entry["coneMat"] as ShaderMaterial
					cMat.set_shader_parameter(&"u_strength", 0.18 + openU * 0.12 + beatPulse * 0.05 + paradoxFlash * 0.16)
			"gender_flip":
				var flipU: float = smoothstep(90.41, 92.15, time)
				(entry["flip"] as Node3D).rotation.y = flipU * PI
			"ampm_arch":
				var pmU: float = smoothstep(94.136, 95.650, time)
				(entry["arm"] as Node3D).rotation.z = -pmU * PI
			"role_crown":
				var roleU: float = smoothstep(98.35, 98.85, time)
				var crownNode: Node3D = entry["crown"] as Node3D
				crownNode.rotation.z = roleU * PI
				var col: Color = GOLD.lerp(RED, roleU)
				for gMat: StandardMaterial3D in entry["glowMats"]:
					gMat.albedo_color = col
					gMat.emission = col
					gMat.emission_energy_multiplier = 0.36 + avEnergy * 0.25
			"trance_vortex":
				var pulseT: float = float(entry["pulseTime"])
				var glowPulse: float = 0.24 + 0.08 * sin((time - pulseT) * 3.0) + avEnergy * 0.14
				for gMat: StandardMaterial3D in entry["glowMats"]:
					gMat.emission_energy_multiplier = glowPulse
			"resonance_arch":
				var rIdx: int = int(entry["index"])
				var barsList: Array = entry["bars"]
				for bIdx: int in range(barsList.size()):
					var barMesh: MeshInstance3D = barsList[bIdx] as MeshInstance3D
					var hVal: float = 0.75 + vocalVal * 2.8 + 1.15 * absf(sin(time * 5.6 + float(bIdx) * 0.8 + float(rIdx)))
					barMesh.scale.y = hVal
					barMesh.position.y = hVal * 0.5 + 0.15
			"completion_ring":
				var lockU: float = smoothstep(109.05, 110.30, time)
				var sepX: float = 3.25 * pow(1.0 - lockU, 2.0)
				(entry["left"] as Node3D).position.x = -sepX
				(entry["right"] as Node3D).position.x = sepX
				# T04: Top 15% keystone hovers tantalizingly, then drops weightlessly on 1st "You have left" (111.922s)
				if entry.has("keystone"):
					var ks: Node3D = entry["keystone"] as Node3D
					var dropU: float = smoothstep(111.90, 113.05, time)
					var hoverY: float = 0.42 * (1.0 - dropU) + sin(time * 4.2) * 0.08 * (1.0 - dropU)
					ks.position = Vector3(dropU * 2.2, 2.85 + hoverY - dropU * dropU * 13.5, dropU * 1.4)
					ks.rotation.z = dropU * 1.45
					ks.visible = dropU < 0.98
			"sky_cage":
				var dropTime: float = float(entry["dropTime"])
				var dropU: float = smoothstep(dropTime - 1.55, dropTime - 0.75, time)
				(entry["rig"] as Node3D).position.y = (1.0 - dropU) * 8.5
				if entry.has("redBar"):
					setPulse(entry["redBar"], RED, 0.36 + beatPulse * 0.38)
				if entry.has("ripple"):
					var rippleMesh: MeshInstance3D = entry["ripple"] as MeshInstance3D
					var rippleAge: float = time - (dropTime - 0.75)
					var showRipple: bool = rippleAge >= 0.0 and rippleAge <= 0.85
					rippleMesh.visible = showRipple
					if showRipple:
						var uRip: float = rippleAge / 0.85
						rippleMesh.position.z = -uRip * 7.5
						rippleMesh.scale = Vector3(float(entry["half"]) * 1.9 * (1.0 - uRip * 0.35), 0.03, 0.16)
			"fragment_arch":
				var mmView: MultiMeshInstance3D = entry["mm"] as MultiMeshInstance3D
				var mm: MultiMesh = mmView.multimesh
				var halfSpan: float = float(entry["half"])
				var topY: float = float(entry["topY"])
				for i: int in range(mm.instance_count):
					var baseX: float = lerpf(-halfSpan + 0.4, halfSpan - 0.4, float(i) / float(mm.instance_count - 1))
					var peelStart: float = 119.30 + float(i) * 0.17
					var fallU: float = smoothstep(peelStart, peelStart + 1.35, time)
					var sideSign: float = -1.0 if baseX < 0.0 else 1.0
					var pos: Vector3 = Vector3(baseX + sideSign * fallU * 3.8, topY - fallU * fallU * 9.5, sin(float(i) * 1.7) * fallU * 1.8)
					var rot: Basis = Basis(Vector3(0.4, 0.8, 0.3).normalized(), fallU * 3.2)
					var sc: float = maxf(0.01, (1.0 - fallU * 0.85) * 0.58)
					mm.set_instance_transform(i, Transform3D(rot * Basis.from_scale(Vector3.ONE * sc), pos))
			"fractured_error":
				var splitU: float = smoothstep(124.40, 125.06, time)
				(entry["left"] as Node3D).position = Vector3(-splitU * 1.15, splitU * 0.45, 0.0)
				(entry["right"] as Node3D).position = Vector3(splitU * 1.15, -splitU * 0.35, 0.0)
			"god_apex":
				var haloNode: Node3D = entry["halo"] as Node3D
				haloNode.rotation.z = time * 0.55
				haloNode.scale = Vector3.ONE * (1.0 + beatPulse * 0.08 + vocalVal * 0.08)
			"denied_gate":
				var hitTime: float = float(entry["hitTime"])
				var openU: float = smoothstep(hitTime - 1.30, hitTime - 0.85, time)
				var topY: float = float(entry["topY"])
				var barsList: Array = entry["bars"]
				for bIdx: int in range(barsList.size()):
					var bMesh: MeshInstance3D = barsList[bIdx] as MeshInstance3D
					var startY: float = 1.6 + float(bIdx) * 0.95
					var endY: float = topY + float(bIdx) * 0.24
					bMesh.position.y = lerpf(startY, endY, openU)
					setPulse(bMesh, CYAN if openU > 0.95 else RED, 0.48 + beatPulse * 0.25)
			"illegal_arg":
				var topY: float = float(entry["topY"])
				var osc: float = absf(sin(time * 5.4))
				(entry["left"] as Node3D).position = Vector3(-0.35 - osc * 0.85, topY + 0.35, 0.0)
				(entry["right"] as Node3D).position = Vector3(0.35 + osc * 0.85, topY - 0.35, 0.0)
			"protocol_jump_portal":
				for gMat: StandardMaterial3D in entry["glowMats"]:
					gMat.emission_energy_multiplier = 0.34 + halfBarPulse * 0.30 + beatPulse * 0.14
			"processor_gantry":
				var baseY: float = float(entry["baseY"])
				var pgIdx: int = int(entry["index"])
				var barMesh: MeshInstance3D = entry["bar"] as MeshInstance3D
				barMesh.position.y = baseY + 0.38 * (0.5 + 0.5 * sin(time * TAU / HALF_BAR_SECONDS + float(pgIdx) * PI))
				setPulse(barMesh, RED if pgIdx == 1 else CYAN, 0.42 + halfBarPulse * 0.45)
			"scan_fin":
				var hitFin: float = float(entry["hitTime"])
				var escFin: float = float(entry.get("escalate", 0.5))
				var finPulse: float = exp(-pow((time - hitFin) / 0.28, 2.0))
				for gMat: StandardMaterial3D in entry["glowMats"]:
					gMat.emission_energy_multiplier = 0.28 + finPulse * 0.62 + halfBarPulse * (0.20 + escFin * 0.28)
			"scan_rib":
				var hitTime: float = float(entry["hitTime"])
				var isChant: bool = bool(entry.get("isChant", false))
				var escalate: float = float(entry.get("escalate", 0.5))
				var pulseVal: float = exp(-pow((time - hitTime) / 0.32, 2.0))
				var chantBoost: float = halfBarPulse * (0.28 + escalate * 0.38) if isChant else 0.0
				var bar: MeshInstance3D = entry["bar"]
				var opacity: float = 1.0
				if isChant:
					var halfBar: Vector3 = bar.global_basis.z * 0.5
					var nearest: PackedVector3Array = Geometry3D.get_closest_points_between_segments(
						level.camera.global_position, playerPosition, bar.global_position - halfBar, bar.global_position + halfBar)
					opacity = smoothstep(1.6, 4.3, nearest[0].distance_to(nearest[1]))
				setPulse(bar, RED, 0.30 + pulseVal * 0.65 + chantBoost, opacity)
				if entry.has("curtain"):
					var curtain: MeshInstance3D = entry["curtain"] as MeshInstance3D
					var topY: float = float(entry["topY"])
					var sweepU: float = clampf((time - (hitTime - 1.25)) / 1.05, 0.0, 1.0)
					var showCurtain: bool = isChant and time >= hitTime - 1.25 and time <= hitTime + 0.35
					curtain.visible = showCurtain
					if showCurtain:
						curtain.position.y = lerpf(topY - 0.12, maxf(7.25, topY - 0.52), sweepU)
						setPulse(curtain, RED, 0.45 + halfBarPulse * 0.45, opacity)
			"void_matrix":
				var hitTime: float = float(entry["hitTime"])
				var lockU: float = smoothstep(hitTime - 1.65, hitTime - 0.85, time)
				var mmView: MultiMeshInstance3D = entry["mm"] as MultiMeshInstance3D
				var mm: MultiMesh = mmView.multimesh
				var halfSpan: float = float(entry["half"])
				var topY: float = float(entry["topY"])
				var scatter: float = 1.0 - lockU
				for i: int in range(mm.instance_count):
					var isHoriz: bool = i < 6
					var idxSub: int = i % 6
					var targetPos: Vector3 = Vector3(0.0, topY + float(idxSub - 2) * 0.24, float(idxSub % 2) * 0.9 - 0.45) if isHoriz else Vector3((-halfSpan if idxSub < 3 else halfSpan), topY * 0.55, float(idxSub % 3 - 1) * 0.85)
					var flyDir: Vector3 = Vector3(sin(float(i) * 2.1), 0.75, cos(float(i) * 1.7)).normalized()
					var curPos: Vector3 = targetPos + flyDir * (scatter * 5.8)
					var dim: Vector3 = Vector3(halfSpan * 2.0, 0.10, 0.10) if isHoriz else Vector3(0.10, topY, 0.10)
					mm.set_instance_transform(i, Transform3D(Basis.from_scale(dim), curPos))
			"backup_helix":
				var hitTime: float = float(entry["hitTime"])
				var convU: float = smoothstep(hitTime - 2.0, hitTime - 0.6, time)
				var rA: Node3D = entry["ringA"] as Node3D
				var rB: Node3D = entry["ringB"] as Node3D
				rA.rotation.z = time * 1.15
				rB.rotation.z = -time * 0.92
				var sc: float = lerpf(1.24, 1.0, convU)
				rA.scale = Vector3.ONE * sc
				rB.scale = Vector3.ONE * sc
			"trap_web":
				var hitTime: float = float(entry["hitTime"])
				var prox: float = exp(-pow((time - hitTime) / 0.85, 2.0))
				for gMat: StandardMaterial3D in entry["glowMats"]:
					gMat.emission_energy_multiplier = 0.30 + prox * 0.52 + beatPulse * 0.18
			"escape_rift":
				for gMat: StandardMaterial3D in entry["glowMats"]:
					gMat.emission_energy_multiplier = 0.38 + avEnergy * 0.34
			"silk_spider":
				(entry["spider"] as Node3D).rotation.z = sin(time * 2.2) * 0.16 + beatPulse * 0.05
			"search_spotlight":
				var sweep: float = sin(time * 2.1) * 0.45
				(entry["beamL"] as Node3D).rotation.y = sweep
				(entry["beamR"] as Node3D).rotation.y = -sweep
			"password_arch":
				var cells: Array = entry["cells"]
				for pIdx: int in range(cells.size()):
					var lit: bool = time >= 181.20 + float(pIdx) * 0.36
					var cMesh: MeshInstance3D = cells[pIdx] as MeshInstance3D
					setPulse(cMesh, GOLD if lit else SLATE, (0.60 + beatPulse * 0.22) if lit else 0.0)
				var unlockU: float = smoothstep(183.35, 183.75, time)
				(entry["keyPivot"] as Node3D).rotation.z = deg_to_rad(-90.0 * unlockU)
			"heart_tunnel":
				var lockTime: float = float(entry["lockTime"])
				var interlockU: float = smoothstep(lockTime - 1.95, lockTime - 0.75, time)
				var heartSep: float = 5.6 * pow(1.0 - interlockU, 2.0)
				(entry["left"] as Node3D).position.x = -heartSep
				(entry["right"] as Node3D).position.x = heartSep
				var lockImpact: float = exp(-pow((time - (lockTime - 0.75)) / 0.18, 2.0))
				var loveBeat: float = 0.0
				if entry["finalHeart"]:
					for lbTime: float in loveTripleBeatTimes:
						loveBeat = maxf(loveBeat, exp(-pow((time - lbTime) / 0.11, 2.0)))
					node.scale.y = 1.0 + loveBeat * 0.065
					var jewel: MeshInstance3D = node.get_node("LoveJewel") as MeshInstance3D
					var reveal: float = smoothstep(189.63, 191.4, time) * (1.0 - smoothstep(192.08, 192.72, time))
					jewel.visible = reveal > 0.0
					if jewel.visible:
						var radius: float = reveal * (2.16 + 0.46 * loveBeat)
						jewel.global_basis = level.camera.global_basis * Basis(Vector3.UP, sin(time * 3.0) * 0.35) * Basis.from_scale(Vector3.ONE * radius)
						(jewel.material_override as StandardMaterial3D).emission_energy_multiplier = 0.18 + loveBeat * 0.54
				var opacity: float = 1.0 - smoothstep(end - 0.44, end, time)
				for mat: StandardMaterial3D in entry["glowMats"]:
					mat.albedo_color.a = opacity
					mat.emission_energy_multiplier = 0.24 + loveBeat * 0.48
				var core: MeshInstance3D = entry["lockCore"]
				core.scale = Vector3.ONE * 0.36 * (1.0 + lockImpact * 0.48 + loveBeat * 0.85)
				setPulse(core, GOLD, 0.60 + loveBeat * 0.75, opacity)
			"love_algebra":
				var topY: float = float(entry["topY"])
				var gx: Node3D = entry["glyphX"] as Node3D
				var gp: Node3D = entry["glyphPlus"] as Node3D
				var gy: Node3D = entry["glyphY"] as Node3D
				var bob: float = sin(time * 2.4) * 0.18 + beatPulse * 0.10
				gx.position.y = topY + 0.5 + bob
				gp.position.y = topY + 0.85 - bob * 0.45
				gy.position.y = topY + 0.4 + bob
				if entry.has("orbitRing"):
					var oRing: MeshInstance3D = entry["orbitRing"] as MeshInstance3D
					oRing.rotation.y = time * 0.65
			"stimulations_stage":
				(entry["circuitMat"] as ShaderMaterial).set_shader_parameter(&"u_song_time", time)
				(entry["circuitMat"] as ShaderMaterial).set_shader_parameter(&"u_beat_pulse", beatPulse)
				(entry["prismMat"] as ShaderMaterial).set_shader_parameter(&"u_beat_pulse", beatPulse)
				(entry["arcMat"] as ShaderMaterial).set_shader_parameter(&"u_song_time", time)
				(entry["arcMat"] as ShaderMaterial).set_shader_parameter(&"u_beat_pulse", beatPulse)
			"tangent_fold":
				# T07-A2: 90-degree beat-synced light-folding beams (vertical riser shoots up then folds 90 deg overhead)
				var tfMMView: MultiMeshInstance3D = entry["mm"] as MultiMeshInstance3D
				var tfMM: MultiMesh = tfMMView.multimesh
				var slotsList: Array = entry["slots"] as Array
				for sIdx: int in range(slotsList.size()):
					var sl: Dictionary = slotsList[sIdx] as Dictionary
					var hitT: float = float(sl["hitTime"])
					var riserU: float = smoothstep(hitT - 1.35, hitT - 0.75, time)
					var foldU: float = smoothstep(hitT - 0.65, hitT - 0.08, time)
					var pBase: Vector3 = sl["baseLocal"] as Vector3
					var pKnee: Vector3 = sl["kneeLocal"] as Vector3
					var pTip: Vector3 = sl["tipLocal"] as Vector3
					var pulseW: float = 0.14 + beatPulse * 0.06 + exp(-pow((time - hitT) / 0.22, 2.0)) * 0.10
					var curKnee: Vector3 = pBase.lerp(pKnee, maxf(0.01, riserU))
					var vDir: Vector3 = curKnee - pBase
					var vLen: float = maxf(0.01, vDir.length())
					var vUp: Vector3 = Vector3.RIGHT if absf(vDir.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP
					tfMM.set_instance_transform(sIdx * 2, Transform3D(Basis.looking_at(vDir, vUp) * Basis.from_scale(Vector3(pulseW, pulseW, vLen)), (pBase + curKnee) * 0.5))
					var curTip: Vector3 = pKnee.lerp(pTip, maxf(0.01, foldU))
					var hDir: Vector3 = curTip - pKnee
					var hLen: float = maxf(0.01, hDir.length())
					var hUp: Vector3 = Vector3.RIGHT if absf(hDir.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP
					var hScale: float = pulseW if foldU > 0.02 else 0.005
					tfMM.set_instance_transform(sIdx * 2 + 1, Transform3D(Basis.looking_at(hDir, hUp) * Basis.from_scale(Vector3(hScale, hScale, hLen)), (pKnee + curTip) * 0.5))
			"shutdown_rib":
				var hitTime: float = float(entry["hitTime"])
				var foldDownU: float = smoothstep(hitTime - 0.35, hitTime + 1.85, time)
				(entry["left"] as Node3D).rotation.z = deg_to_rad(58.0 * foldDownU)
				(entry["right"] as Node3D).rotation.z = deg_to_rad(-58.0 * foldDownU)
				var powerLevel: float = maxf(0.06, (1.0 - foldDownU * 0.85) * (0.36 + halfBarPulse * 0.32))
				for gMat: StandardMaterial3D in entry["glowMats"]:
					gMat.emission_energy_multiplier = powerLevel
			"terminal_sunrise":
				var rise: float = smoothstep(203.8, 205.85, time)
				var pwrOff: float = float(level.get("completePowerOff")) if is_instance_valid(level) and level.get("completePowerOff") != null else 0.0
				var alive: float = 1.0 - smoothstep(0.05, 0.65, pwrOff)
				node.scale.y = lerpf(0.04, 1.0, rise * alive)
				for mat: StandardMaterial3D in entry["glowMats"]:
					mat.emission_energy_multiplier = (0.4 + rise * 0.36 + beatPulse * 0.20) * rise * alive
			"power_off":
				var openBladeU: float = smoothstep(205.35, 206.04, time)
				(entry["pivot"] as Node3D).rotation.z = deg_to_rad(78.0 * openBladeU)
				var pwrCut: float = float(level.get("completePowerOff")) if is_instance_valid(level) and level.get("completePowerOff") != null else 0.0
				var pwrAlive: float = 1.0 - smoothstep(0.05, 0.58, pwrCut)
				if entry.has("glowMats"):
					for gMat: StandardMaterial3D in entry["glowMats"]:
						gMat.emission_energy_multiplier = 0.52 * pwrAlive

func countStepAt(time: float) -> int:
	var step: int = -1
	for index: int in range(countCues.size()):
		if time >= float(countCues[index]["start"]):
			step = index
	return step

func cameraState(time: float) -> Dictionary:
	var start: float = float(countCues[0]["start"]) if not countCues.is_empty() else 100000.0
	var end: float = float(data.get("executionEnd", 165.72))
	var active: float = smoothstep(start - 0.55, start, time) * (1.0 - smoothstep(end - 0.3, end + 0.65, time))
	var step: int = countStepAt(time)
	var stage: float = float(maxi(0, step + 1))
	var executionStart: float = float(data.get("executionStart", end))
	var red: float = smoothstep(executionStart, executionStart + 0.12, time) * (1.0 - smoothstep(end, end + 0.6, time))
	return {"countStep": step, "zoomMultiplier": lerpf(1.0, 1.03 - stage * 0.043, active), "fovDelta": -stage * 0.72 * active, "heightDelta": -stage * 0.19 * active, "focusWeight": 0.58 * active, "executionRed": red}

func updateCount(time: float) -> void:
	if countDisplay == null or countCues.is_empty():
		return
	var step: int = countStepAt(time)
	if step < lastCountStep:
		for index: int in range(countEvents.size() - 1, -1, -1):
			if int(countEvents[index]["step"]) > step + 1:
				countEvents.remove_at(index)
		lastCountStep = step
	var strike: float = float(data.get("executionStart", 161.75))
	var execution: bool = time >= strike
	executionHeaderArch.visible = execution and time < 163.12
	if executionHeaderArch.visible:
		var slam: float = smoothstep(strike, strike + 0.14, time)
		countBoard.position.y = 7.8 + (1.0 - slam) * 1.8
		countBoard.scale.y = (0.18 + slam * 0.82) * maxf(0.001, 1.0 - smoothstep(162.8, 163.12, time))
	var value: String = "EXECUTION" if execution else (str(countCues[step]["text"]) if step >= 0 else "")
	changeText(countDisplay, value)
	countDisplay.scale = Vector3.ONE * (0.59 if execution else 1.0)
	countDisplay.modulate = Color("fff2da") if execution else CERAMIC
	var caption: String = "" if step < 0 or execution else str(countCues[step].get("language", ""))
	changeText(countCaption, caption)
	for index: int in range(countLights.size()):
		countLights[index].material_override = material(RED if execution else (GOLD if index <= step else SLATE), 0.2 if execution or index <= step else 0.0)
	for index: int in range(countPortalParts.size()):
		var parts: Dictionary = countPortalParts[index]
		var state: int = 0
		if execution:
			state = 4
		elif index == step:
			state = 3
		elif index == step - 1 and step >= 0:
			state = 2
		elif index < step:
			state = 1
		var face: Node3D = parts["face"]
		face.visible = state == 3
		if face.visible:
			var cam: Camera3D = level.camera
			var portrait: float = level.portraitBlendWeight()
			face.global_basis = cam.global_basis * Basis.from_scale(Vector3.ONE * lerpf(0.86, 0.76, portrait))
			var age: float = time - float(countCues[index]["start"])
			face.position = Vector3.UP * (lerpf(10.6, 16.35, portrait) + 0.35 * (1.0 - smoothstep(0.0, 0.14, age)))
			var localX: float = cam.to_local(face.global_position).x
			face.global_position += cam.global_basis.x * (lerpf(6.8, 1.75, portrait) - 0.94 * localX)
		if int(parts["state"]) == state:
			continue
		parts["state"] = state
		var tone: Color = SLATE
		var glow: float = 0.0
		if state == 4:
			tone = RED
			glow = 0.32
		elif state == 3:
			tone = GOLD
			glow = 0.35
		elif state >= 1:
			tone = GOLD.darkened(0.28)
			glow = 0.12
		for mesh: MeshInstance3D in parts["meshes"]:
			mesh.material_override = material(tone, glow)
			mesh.visible = state == 3
	if step > lastCountStep and step >= 0:
		for scheduled: int in range(lastCountStep + 1, step + 1):
			var present: bool = false
			for event: Dictionary in countEvents:
				if int(event["step"]) == scheduled + 1:
					present = true
			if not present:
				countEvents.append({"step": scheduled + 1, "time": time, "scheduled": countCues[scheduled]["start"], "text": countCues[scheduled]["text"]})
		lastCountStep = step

func algebraWeightAt(time: float) -> float:
	var start: float = float(data.get("algebraStart", 185.842))
	var end: float = float(data.get("algebraEnd", 188.002))
	return smoothstep(start - 0.25, start + 0.1, time) * (1.0 - smoothstep(end - 0.1, end + 0.35, time))

func updateSymbolicScenes(time: float) -> void:
	if signalInfinity != null and signalLimitFrame != null and signalMemoryText != null and signalWave != null and signalACState != null:
		var infinityStart: float = float(data.get("infinityStart", 41.622))
		var limitStart: float = float(data.get("limitStart", 43.682))
		var limitEnd: float = float(data.get("limitEnd", 44.522))
		var infinityActive: bool = time >= infinityStart - 0.25 and time < limitEnd
		signalInfinity.visible = infinityActive
		signalLimitFrame.visible = infinityActive
		signalMemoryText.visible = time >= 40.72 and time < limitEnd
		signalWave.visible = not infinityActive
		signalACState.visible = time >= limitEnd
		var overflow: float = smoothstep(infinityStart - 0.2, limitStart, time)
		signalInfinity.scale = Vector3.ONE * lerpf(0.72, 1.0, overflow)
		signalLimitFrame.scale.x = lerpf(1.10, 1.0, overflow)
		var limited: bool = time >= limitStart
		var memory: int = int(lerpf(64.0, 128.0, overflow))
		changeText(signalMemoryText, "MEMORY %d%%" % memory + (" / LIMIT" if limited else ""))
		signalMemoryText.modulate = RED if limited else BLUE
		if limited != signalLimited:
			signalLimited = limited
			for part: Node in signalInfinity.get_children():
				(part as MeshInstance3D).material_override = material(RED if limited else CYAN, 0.3)
			for part: Node in signalLimitFrame.get_children():
				(part as MeshInstance3D).material_override = material(RED if limited else GOLD, 0.15)
	if configurationDayNight != null and configurationGender != null and configurationDisplay != null and configurationHand != null and configurationSun != null and configurationMoon != null:
		var am: float = float(data.get("configurationAM", 94.222))
		var pm: float = float(data.get("configurationPM", 95.302))
		var timeActive: bool = time >= 92.02 and time < 96.02
		configurationDayNight.visible = timeActive
		configurationGender.visible = not timeActive
		var state: String = "F  /  M"
		if timeActive:
			state = "TIME" if time < am else ("AM" if time < pm else "PM")
		elif time >= 96.02:
			state = "ROLE / ASSIGNED"
		changeText(configurationDisplay, state)
		configurationHand.rotation.z = -TAU * smoothstep(am, pm, time)
		configurationSun.material_override = material(SLATE if time >= pm else GOLD, 0.0 if time >= pm else 0.3)
		configurationMoon.material_override = material(BLUE, 0.45 if time >= pm else 0.0)

func updateWorld(time: float, playerPosition: Vector3, _delta: float, voice: float, rhythm: Dictionary = {}) -> void:
	var rhythmState: Dictionary = resolveRhythm(time, voice, rhythm)
	updateSymbolicScenes(time)
	updateRoadSynesthesiaArches(time, playerPosition, voice, rhythmState)
	updateAirborneLandscapes(time, playerPosition, voice, rhythmState)
	updateCrystalLoveSanctuary(time, rhythmState)
	for group: Node3D in groups:
		var cue: Dictionary = group.get_meta("cue")
		var start: float = float(cue["start"])
		var end: float = float(cue["end"])
		var kindStr: String = str(cue["kind"])
		if kindStr == "protocol":
			# Strict Item 6 visibility gate: completely hidden before 147.50s and after 158.95s
			var protoShown: bool = time >= 147.50 and time <= 158.95
			if group.visible != protoShown:
				group.visible = protoShown
			group.set_meta("phase", clampf((time - 147.80) / maxf(0.1, 158.95 - 147.80), 0.0, 1.0))
			if protoShown:
				var riseU: float = clampf((time - 147.50) / 0.36, 0.0, 1.0)
				var easeRise: float = 1.0 - pow(1.0 - riseU, 3.0)
				if protocolRigNode != null:
					protocolRigNode.position.y = -(1.0 - easeRise) * 8.5
				var chantPulse: float = 0.0
				var litChants: int = 0
				for ct: float in executionChantTimes:
					if time >= ct:
						litChants += 1
					chantPulse = maxf(chantPulse, exp(-pow((time - ct) / 0.14, 2.0)))
				if protocolScreenMaterial != null:
					protocolScreenMaterial.set_shader_parameter(&"u_song_time", time)
					protocolScreenMaterial.set_shader_parameter(&"u_intensity", lerpf(0.20, 1.0, easeRise))
					protocolScreenMaterial.set_shader_parameter(&"u_chant_pulse", chantPulse)
				if protocolVentMaterial != null:
					protocolVentMaterial.emission_energy_multiplier = 0.45 + 0.65 * chantPulse
				var warmU: float = smoothstep(5.5, 11.5, float(litChants))
				var titleCol: Color = Color("c6d4e0").lerp(Color("e08642"), clampf(warmU * 1.4, 0.0, 1.0)).lerp(Color("e8484f"), smoothstep(0.45, 1.0, warmU))
				for lbl: Label3D in protocolExecuteLabels:
					lbl.modulate = titleCol
			elif protocolScreenMaterial != null:
				protocolScreenMaterial.set_shader_parameter(&"u_song_time", time)
			continue
		if kindStr == "trash":
			var trashShown: bool = time >= 117.0 and time <= 127.4
			if group.visible != trashShown:
				group.visible = trashShown
			if trashShown:
				group.global_transform = trashTransformAt(time)
				updateTrashEffects(time)
			group.set_meta("phase", clampf((time - 118.32) / maxf(0.1, 126.20 - 118.32), 0.0, 1.0))
			continue
		var wantVis: bool = time >= start - 1.25 and time <= end + 1.5
		if kindStr == "calendar":
			group.scale = Vector3.ONE * lerpf(0.74,0.01,smoothstep(55.02,55.78,time))
			wantVis = wantVis and time < 55.78
		if kindStr == "count" and wantVis:
			var cache: Dictionary = movingAnchors[group.get_instance_id()]
			var leadTime: float = time + 0.45
			group.global_transform = sampleMovingAnchor(cache, leadTime)
		wantVis = wantVis and group.global_position.distance_squared_to(playerPosition) < 190.0 * 190.0
		if group.visible != wantVis:
			group.visible = wantVis
		if wantVis:
			group.set_meta("phase", clampf((time - start) / maxf(0.1, end - start), 0.0, 1.0))
	for item: Dictionary in movingParts:
		var group: Node3D = item["group"]
		if not group.visible:
			continue
		var node: Node3D = item["node"]
		if not node.is_visible_in_tree():
			continue
		var base: Transform3D = item["base"]
		node.transform = base
		var index: int = int(item["index"])
		var kind: String = str(item["kind"])
		var phase: float = float(group.get_meta("phase", 0.0))
		match kind:
			"core": node.rotation += Vector3(time * 0.25, time * 0.36, 0.0)
			"orbit": node.rotation += Vector3(time * (0.18 + float(index) * 0.09), 0.0, 0.0)
			"slow-ring", "clock": node.rotation.y += time * 0.18 * (-1.0 if index < 0 else 1.0)
			"hover", "cat", "key": node.position.y += sin(time * 1.7) * (0.12 if kind == "cat" else 0.3)
			"boot-cell": node.scale.y *= 0.2 + 0.8 * smoothstep(float(index) / 10.0, float(index) / 10.0 + 0.25, phase)
			"memory-cell": node.scale.y *= 0.35 + 0.65 * smoothstep(float(index) / 11.0, float(index) / 11.0 + 0.2, phase)
			"timeline-tick": node.position.x += fposmod(-time * 2.0 + float(index) * 0.9, 0.9)
			"spectrum":
				var height: float = 0.4 + 4.4 * (0.25 + voice * 0.75) * (0.35 + 0.65 * absf(sin(time * 4.8 + float(index) * 0.57)))
				node.scale.y = height
				node.position.y = height * 0.5 + 0.1
			"paired-light":
				var fade: float = 1.0 - smoothstep(0.38, 0.68, phase) if index > 0 else 1.0
				node.position.y += 0.25 * sin(time * 3.4)
				node.rotation.y = time * 1.6 * float(index)
				node.scale *= maxf(0.001, fade)
			"bin-lid": node.rotation.x -= sin(phase * PI) * 0.35
			"trash-fragment":
				var drop: float = smoothstep(0.12 + float(index) * 0.045, 0.65 + float(index) * 0.03, phase)
				node.position = base.origin.rotated(Vector3.UP, drop * 3.6).lerp(Vector3(0.0, 3.55, 0.0), drop)
				node.rotation = Vector3(phase * 4.0, float(index), drop * PI)
				node.scale *= 1.0 - drop * 0.99
			"error-block": node.position.y += stepPulse(time * 3.0 + float(index)) * 0.2
			"rewind": node.rotation.z += time * 1.8
			"recover-piece": node.position += base.origin.normalized() * (1.0 - smoothstep(0.0, 0.6, phase)) * 2.4
			"heart-piece":
				var dissolve: float = 1.0 - smoothstep(0.0, 0.3, phase) + smoothstep(0.76, 1.0, phase)
				node.position += base.origin.normalized() * dissolve * 1.8
				node.rotation.y += dissolve * 0.4 * float(index % 3 - 1)
			"heart-facet":
				var assembled: float = smoothstep(float(data.get("algebraStart", 185.842)) + float(index % 4) * 0.06, 187.50, time)
				var scatter: float = smoothstep(187.76, 188.32, time)
				node.position = base.origin * lerpf(0.60, 1.0, assembled) * (1.0 - scatter * 0.22)
				node.scale *= lerpf(0.58, 1.0, assembled) * (1.0 - scatter * 0.43)
				var glitch: float = smoothstep(187.76, 187.82, time) * (1.0 - smoothstep(188.10, 188.32, time))
				node.position += Vector3(float(index % 3 - 1) * 0.07, float(index % 2) * 0.035, sin(float(index) * 1.7) * 0.12) * glitch
				var face: MeshInstance3D = node.get_child(0) as MeshInstance3D
				var baseColor: Color = CERAMIC if index % 3 != 0 else Color("9cabb1")
				var channelColor: Color = RED if index % 3 == 0 else (CYAN if index % 3 == 1 else GREEN)
				face.material_override = material(channelColor if glitch > 0.05 else baseColor, 0.1 if glitch > 0.05 else 0.0)
			"heart":
				var algebra: float = algebraWeightAt(time)
				node.position.x += algebra * 3.35
				node.scale *= (1.0 - algebra * 0.35) * (1.0 + sin(time * 4.0) * 0.025)
			"shutdown-piece": node.position += base.origin.normalized() * (1.0 - smoothstep(0.0, 0.6, phase)) * 2.3
			"shutdown-cell": node.scale.y *= 1.0 - smoothstep(float(7 - index) / 11.0, float(7 - index) / 11.0 + 0.25, phase) * 0.97
		if kind == "cat":
			var catFacing: Vector3 = level.camera.global_position - node.global_position
			catFacing.y = 0.0
			node.global_basis = Basis.looking_at(catFacing, Vector3.UP, true).scaled(group.scale)
	if heartResultNode != null and heartGroupNode != null and heartResultNode.is_visible_in_tree():
		var heartPhase: float = float(heartGroupNode.get_meta("phase", 0.0))
		var heartDissolve: float = 1.0 - smoothstep(0.0, 0.3, heartPhase) + smoothstep(0.76, 1.0, heartPhase)
		var redMM: MultiMesh = heartOutlineRedMM.multimesh if heartOutlineRedMM != null else null
		var goldMM: MultiMesh = heartOutlineGoldMM.multimesh if heartOutlineGoldMM != null else null
		for segItem: Dictionary in heartOutlineItems:
			var sIdx: int = int(segItem["index"])
			var sPos: Vector3 = (segItem["origin"] as Vector3) + (segItem["dir"] as Vector3) * (heartDissolve * 1.8)
			var sRotY: float = heartDissolve * 0.4 * float(sIdx % 3 - 1)
			var sXform: Transform3D = Transform3D(Basis(Vector3.UP, sRotY) * (segItem["basis"] as Basis), sPos)
			if bool(segItem["gold"]):
				if goldMM != null:
					goldMM.set_instance_transform(int(segItem["slot"]), sXform)
			else:
				if redMM != null:
					redMM.set_instance_transform(int(segItem["slot"]), sXform)
	if heartFacetEdgesMM != null:
		var showFacetEdges: bool = not heartFacets.is_empty() and heartFacets[0].is_visible_in_tree()
		if heartFacetEdgesMM.visible != showFacetEdges:
			heartFacetEdgesMM.visible = showFacetEdges
		if showFacetEdges:
			var edgeMM: MultiMesh = heartFacetEdgesMM.multimesh
			for edgeIdx: int in range(heartFacetEdges.size()):
				var edgeInfo: Dictionary = heartFacetEdges[edgeIdx]
				var fragNode: Node3D = edgeInfo["fragment"]
				edgeMM.set_instance_transform(edgeIdx, fragNode.transform * (edgeInfo["local"] as Transform3D))
	if calendarDisplay != null and calendarDisplay.is_visible_in_tree():
		var ad: float = float(data.get("calendarAD", 53.722))
		var bc: float = float(data.get("calendarBC", 54.722))
		var year: int = 1
		if time < bc:
			year = maxi(1, int(lerpf(100.0, 1.0, clampf((time - ad) / maxf(bc - ad, 0.01), 0.0, 1.0))))
		else:
			year = maxi(1, int(lerpf(1.0, 100.0, clampf((time - bc) / maxf(57.22 - bc, 0.01), 0.0, 1.0))))
		changeText(calendarDisplay, ("A.D. " if time < bc else "B.C. ") + "%03d" % year)
	if countPortals != null and not countCues.is_empty():
		countPortals.visible = time >= float(countCues[0]["start"]) - 1.5 and time <= float(data.get("executionEnd", 162.72)) + 1.5
	if countGroup != null and (countGroup.visible or time < lastUpdateTime or (lastCountStep >= 0 and time < float(countCues[0]["start"]))):
		updateCount(time)
	for link: Dictionary in foundationLinks:
		var pierNode: Node3D = link["pier"]
		var hostGroup: Node3D = link["group"]
		if not hostGroup.visible:
			if pierNode.visible:
				pierNode.visible = false
			continue
		var targetNode: Node3D = link["target"]
		var showPier: bool = targetNode.is_visible_in_tree()
		if pierNode.visible != showPier:
			pierNode.visible = showPier
		if showPier:
			var hostXform: Transform3D = hostGroup.global_transform
			if pierNode.global_transform != hostXform:
				pierNode.global_transform = hostXform
	lastUpdateTime = time

func stepPulse(value: float) -> float:
	return floor(sin(value * 2.73) * 2.0) * 0.5

func sanctuaryRoadPoint(sampleTime: float) -> Vector3:
	if level != null and level.get("mvGameplay") != null:
		var roadNode: Node = level.get("mvGameplay") as Node
		if roadNode != null and roadNode.has_method("sampleAt"):
			return roadNode.call("sampleAt", sampleTime) as Vector3
	var p: Vector3 = level.routePosition(sampleTime)
	return Vector3(p.x, p.y - 0.5, p.z)

func buildCrystalLoveSanctuary() -> void:
	var along: Vector3 = Vector3(0.70710678, 0.0, 0.70710678)
	var across: Vector3 = Vector3(-0.70710678, 0.0, 0.70710678)
	var spineFrame: Basis = Basis(across, Vector3.UP, -along)

	crystalSanctuaryRoot = Node3D.new()
	crystalSanctuaryRoot.name = "CrystalLoveSanctuary"
	crystalSanctuaryRoot.transform = Transform3D(spineFrame, sanctuaryRoadPoint(188.5))
	crystalSanctuaryRoot.visible = false
	add_child(crystalSanctuaryRoot)

	# 1. ONE Unified Set of 5 Soaring Minimalist Crystal Cathedral Sky-Arches anchored to Islands 5, 6, 7, 9
	# (FloatingLoveEquation plaque & FreedomLimitGlyph "lim -> inf" retired so road-side 3D Mathematics curve/equation guardrails & marble Freedom Gate shine cleanly.)
	crystalHeartArches.clear()
	var archSpecs: Array[Dictionary] = [
		{"t": 186.38, "scaleX": 6.45, "scaleY": 3.05, "centerY": 5.45, "riseStart": 184.40, "beatGroup": 0},
		{"t": 187.85, "scaleX": 6.45, "scaleY": 3.05, "centerY": 5.45, "riseStart": 185.50, "beatGroup": 0},
		{"t": 189.05, "scaleX": 6.55, "scaleY": 3.10, "centerY": 5.65, "riseStart": 186.60, "beatGroup": 1},
		{"t": 190.30, "scaleX": 6.55, "scaleY": 3.15, "centerY": 6.05, "riseStart": 187.20, "beatGroup": 1},
		{"t": 191.85, "scaleX": 6.45, "scaleY": 3.25, "centerY": 5.60, "riseStart": 189.20, "beatGroup": 2},
	]
	var pillarStone: Color = Color("3a264d")
	var roseArch: Color = Color("f278a0")
	var ivoryArch: Color = Color("f8e2cc")
	for aIdx: int in range(archSpecs.size()):
		var spec: Dictionary = archSpecs[aIdx]
		var archT: float = float(spec["t"])
		var archLocal: Vector3 = crystalSanctuaryRoot.to_local(sanctuaryRoadPoint(archT))
		var archNode: Node3D = Node3D.new()
		archNode.name = "CrystalCathedralArch%d" % aIdx
		archNode.position = archLocal
		crystalSanctuaryRoot.add_child(archNode)

		var leftRib: Node3D = Node3D.new()
		leftRib.name = "LeftHalf"
		archNode.add_child(leftRib)
		var rightRib: Node3D = Node3D.new()
		rightRib.name = "RightHalf"
		archNode.add_child(rightRib)

		var sx: float = float(spec["scaleX"])
		var sy: float = float(spec["scaleY"])
		var cy: float = float(spec["centerY"])
		var leftBatch: Dictionary = batchNew()
		var rightBatch: Dictionary = batchNew()

		# Smooth clean soaring heart-arch crown (a: 0..0.50*PI right, 2*PI..1.50*PI left -> lands cleanly at |x|=sx!)
		for seg: int in range(14):
			var aR0: float = lerpf(0.0, PI * 0.50, float(seg) / 14.0)
			var aR1: float = lerpf(0.0, PI * 0.50, float(seg + 1) / 14.0)
			var pR0: Vector3 = heartPoint(aR0)
			var pR1: Vector3 = heartPoint(aR1)
			batchBeam(rightBatch, Vector3(pR0.x * sx, cy + pR0.y * sy, 0.0), Vector3(pR1.x * sx, cy + pR1.y * sy, 0.0), 0.24, ivoryArch, 0.45)

			var aL0: float = lerpf(TAU, PI * 1.50, float(seg) / 14.0)
			var aL1: float = lerpf(TAU, PI * 1.50, float(seg + 1) / 14.0)
			var pL0: Vector3 = heartPoint(aL0)
			var pL1: Vector3 = heartPoint(aL1)
			batchBeam(leftBatch, Vector3(pL0.x * sx, cy + pL0.y * sy, 0.0), Vector3(pL1.x * sx, cy + pL1.y * sy, 0.0), 0.24, roseArch, 0.48)

		# Sculpted tapered floating crystal pendant piers (zero blunt cut-off box bottoms!)
		var shoulderY: float = cy + 0.25 * sy
		var upperH: float = shoulderY + 0.35
		var upperCenterY: float = (shoulderY - 0.35) * 0.5
		batchBox(rightBatch, Vector3(sx, upperCenterY, 0.0), Vector3(0.46, upperH, 0.54), pillarStone, 0.12)
		batchBox(rightBatch, Vector3(sx, shoulderY - 0.14, 0.0), Vector3(0.72, 0.26, 0.76), ivoryArch, 0.38)
		batchBeam(rightBatch, Vector3(sx - 0.25, -0.30, 0.0), Vector3(sx - 0.25, shoulderY, 0.0), 0.085, ivoryArch, 0.46)
		batchBox(rightBatch, Vector3(sx, -0.82, 0.0), Vector3(0.32, 0.94, 0.38), pillarStone, 0.14)
		batchBox(rightBatch, Vector3(sx, -1.56, 0.0), Vector3(0.18, 0.62, 0.22), ivoryArch, 0.42)
		batchBox(rightBatch, Vector3(sx, -2.06, 0.0), Vector3(0.08, 0.42, 0.10), GOLD, 0.62)

		batchBox(leftBatch, Vector3(-sx, upperCenterY, 0.0), Vector3(0.46, upperH, 0.54), pillarStone, 0.12)
		batchBox(leftBatch, Vector3(-sx, shoulderY - 0.14, 0.0), Vector3(0.72, 0.26, 0.76), roseArch, 0.40)
		batchBeam(leftBatch, Vector3(-sx + 0.25, -0.30, 0.0), Vector3(-sx + 0.25, shoulderY, 0.0), 0.085, roseArch, 0.48)
		batchBox(leftBatch, Vector3(-sx, -0.82, 0.0), Vector3(0.32, 0.94, 0.38), pillarStone, 0.14)
		batchBox(leftBatch, Vector3(-sx, -1.56, 0.0), Vector3(0.18, 0.62, 0.22), roseArch, 0.44)
		batchBox(leftBatch, Vector3(-sx, -2.06, 0.0), Vector3(0.08, 0.42, 0.10), GOLD, 0.62)

		var archGlowMats: Array[StandardMaterial3D] = []
		archGlowMats.append_array(flushBatch(leftRib, leftBatch, "ArchLeft%d" % aIdx, true)["glowMats"])
		archGlowMats.append_array(flushBatch(rightRib, rightBatch, "ArchRight%d" % aIdx, true)["glowMats"])
		for mat: StandardMaterial3D in archGlowMats:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.cull_mode = BaseMaterial3D.CULL_BACK

		var cleftY: float = cy + 0.3125 * sy
		var lockCore: MeshInstance3D = sphere(archNode, Vector3(0.0, cleftY, 0.0), Vector3.ONE * 0.34, GOLD, 0.72)
		crystalHeartArches.append({
			"node": archNode,
			"base": archLocal,
			"left": leftRib,
			"right": rightRib,
			"core": lockCore,
			"glowMats": archGlowMats,
			"time": archT,
			"riseStart": float(spec["riseStart"]),
			"beatGroup": int(spec["beatGroup"]),
		})

	# 4. Vanishing-Point Centerpiece: Calm Faceted Ruby LoveJewel + Single Soft Golden Halo (Y=5.25m, Dream-of-Sky focal!)
	crystalJewelBase = crystalSanctuaryRoot.to_local(sanctuaryRoadPoint(192.15)) + Vector3(0.0, 5.25, 0.0)
	crystalJewelRig = Node3D.new()
	crystalJewelRig.name = "VanishingPointLoveJewelRig"
	crystalJewelRig.position = crystalJewelBase
	crystalSanctuaryRoot.add_child(crystalJewelRig)

	crystalJewelMesh = buildHeartJewel()
	crystalJewelMesh.name = "VanishingPointLoveJewel"
	crystalJewelMat = crystalJewelMesh.material_override as StandardMaterial3D
	crystalJewelMat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crystalJewelMat.albedo_color = Color("ff8aa8")
	crystalJewelMat.emission = Color("d81d52")
	crystalJewelRig.add_child(crystalJewelMesh)

	crystalJewelRingA = ring(crystalJewelRig, Vector3(0.0, 0.0, -0.22), 1.62, 0.062, GOLD, true, 0.65)
	crystalJewelRingAMat = (crystalJewelRingA.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
	crystalJewelRingAMat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crystalJewelRingA.material_override = crystalJewelRingAMat

	# 3. Deterministic 48-Shard Shatter MultiMesh (24 Ruby Heart + 8 Snapped Gold Halo + 16 Arch4 Crystal Splinters)
	buildLoveSanctuaryShatter()

func buildLoveShardPrismMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var topP: Vector3 = Vector3(0.0, 1.0, 0.08)
	var botP: Vector3 = Vector3(0.0, -1.0, -0.06)
	var ringPts: Array[Vector3] = [
		Vector3(0.58, 0.12, 0.0),
		Vector3(0.08, -0.05, 0.36),
		Vector3(-0.54, 0.16, -0.04),
		Vector3(-0.06, -0.10, -0.34),
	]
	for i: int in range(4):
		var a: Vector3 = ringPts[i]
		var b: Vector3 = ringPts[(i + 1) % 4]
		var nTop: Vector3 = (b - topP).cross(a - topP).normalized()
		if nTop.dot(a + b + topP) < 0.0:
			nTop = -nTop
		var nBot: Vector3 = (a - botP).cross(b - botP).normalized()
		if nBot.dot(a + b + botP) < 0.0:
			nBot = -nBot
		st.set_normal(nTop); st.set_color(Color.WHITE); st.add_vertex(topP)
		st.set_normal(nTop); st.set_color(Color(0.92, 0.92, 0.92, 1.0)); st.add_vertex(b)
		st.set_normal(nTop); st.set_color(Color(0.84, 0.84, 0.84, 1.0)); st.add_vertex(a)
		st.set_normal(nBot); st.set_color(Color(0.70, 0.70, 0.70, 1.0)); st.add_vertex(botP)
		st.set_normal(nBot); st.set_color(Color(0.82, 0.82, 0.82, 1.0)); st.add_vertex(a)
		st.set_normal(nBot); st.set_color(Color(0.76, 0.76, 0.76, 1.0)); st.add_vertex(b)
	return st.commit()

func shatterHash(seedVal: float) -> float:
	return fposmod(sin(seedVal * 127.1 + 311.7) * 43758.5453, 1.0)

func buildLoveSanctuaryShatter() -> void:
	crystalShatterShards.clear()
	var heartPalette: Array[Color] = [Color("ff3562"), Color("ff7aa0"), Color("d81d52"), Color("ffd4e2"), Color("ff9eb8")]
	# 24 Faceted Ruby Heart Shards bursting radially from VanishingPointLoveJewel
	for i: int in range(24):
		var ang: float = TAU * (float(i) + 0.35 * shatterHash(float(i) * 1.7)) / 24.0
		var radFrac: float = lerpf(0.32, 1.06, shatterHash(float(i) * 3.1 + 2.0))
		var hp: Vector3 = heartPoint(ang) * (1.28 * radFrac)
		var zOff: float = lerpf(-0.28, 0.28, shatterHash(float(i) * 4.3 + 5.0))
		var originP: Vector3 = crystalJewelBase + Vector3(hp.x, hp.y, zOff)
		var radDir: Vector3 = Vector3(hp.x, hp.y + 0.15, zOff * 1.8)
		if radDir.length_squared() < 0.001:
			radDir = Vector3(cos(ang), sin(ang), 0.3)
		radDir = radDir.normalized()
		var speedOut: float = lerpf(5.4, 11.4, shatterHash(float(i) * 5.7 + 9.0))
		var vel: Vector3 = radDir * speedOut + Vector3(0.0, lerpf(1.2, 3.6, shatterHash(float(i) * 6.9 + 1.0)), lerpf(-4.2, 4.2, shatterHash(float(i) * 8.1 + 3.0)))
		var spin: Vector3 = Vector3(
			lerpf(-12.0, 12.0, shatterHash(float(i) * 9.3 + 4.0)),
			lerpf(-12.0, 12.0, shatterHash(float(i) * 10.7 + 6.0)),
			lerpf(-12.0, 12.0, shatterHash(float(i) * 11.9 + 8.0))
		)
		var sc: Vector3 = Vector3(
			lerpf(0.24, 0.44, shatterHash(float(i) * 13.1)),
			lerpf(0.32, 0.58, shatterHash(float(i) * 14.3)),
			lerpf(0.16, 0.28, shatterHash(float(i) * 15.7))
		)
		crystalShatterShards.append({
			"origin": originP,
			"vel": vel,
			"gravity": 15.5,
			"spin": spin,
			"rot0": Vector3(ang, radFrac * 2.1, zOff * 3.0),
			"scale": sc,
			"color": heartPalette[i % heartPalette.size()],
			"life": lerpf(1.25, 1.72, shatterHash(float(i) * 17.3)),
		})

	# 8 Snapped Golden Halo Arc Splinters
	for j: int in range(8):
		var aG: float = TAU * float(j) / 8.0
		var ringPt: Vector3 = Vector3(cos(aG) * 1.56, sin(aG) * 1.56, -0.22)
		var outG: Vector3 = Vector3(cos(aG), sin(aG) + 0.18, lerpf(-0.4, 0.4, shatterHash(float(j) * 7.7 + 40.0))).normalized()
		crystalShatterShards.append({
			"origin": crystalJewelBase + ringPt,
			"vel": outG * lerpf(6.2, 9.8, shatterHash(float(j) * 3.9 + 50.0)) + Vector3(0.0, 1.6, 0.0),
			"gravity": 14.8,
			"spin": Vector3(lerpf(-10.0, 10.0, shatterHash(float(j) * 5.1 + 60.0)), lerpf(-10.0, 10.0, shatterHash(float(j) * 6.3 + 61.0)), lerpf(-13.0, 13.0, shatterHash(float(j) * 7.5 + 62.0))),
			"rot0": Vector3(0.0, 0.0, aG + PI * 0.5),
			"scale": Vector3(0.11, 0.52, 0.09),
			"color": GOLD,
			"life": lerpf(1.15, 1.55, shatterHash(float(j) * 9.1 + 70.0)),
		})

	# 16 CrystalCathedralArch4 (191.85s) Fracture Chunks along ribs & piers
	var arch4Base: Vector3 = crystalHeartArches[4]["base"] as Vector3 if crystalHeartArches.size() >= 5 else crystalSanctuaryRoot.to_local(sanctuaryRoadPoint(191.85))
	var archColors: Array[Color] = [Color("f278a0"), Color("f8e2cc"), Color("563c74"), Color("ffd082")]
	for k: int in range(16):
		var sideF: float = -1.0 if k < 8 else 1.0
		var subI: int = k % 8
		var localPt: Vector3 = Vector3.ZERO
		if subI < 5:
			var fracA: float = float(subI + 1) / 6.0
			var angA: float = lerpf(0.0, PI * 0.50, fracA) if sideF > 0.0 else lerpf(TAU, PI * 1.50, fracA)
			var hpA: Vector3 = heartPoint(angA)
			localPt = Vector3(hpA.x * 6.45, 5.60 + hpA.y * 3.25, 0.0)
		else:
			var pierY: float = lerpf(0.6, 5.6, float(subI - 5) / 2.0)
			localPt = Vector3(sideF * 6.45, pierY, 0.0)
		var outA: Vector3 = Vector3(sideF * lerpf(5.2, 10.2, shatterHash(float(k) * 4.7 + 90.0)), lerpf(0.8, 3.2, shatterHash(float(k) * 6.1 + 91.0)), lerpf(-3.8, 3.8, shatterHash(float(k) * 8.3 + 92.0)))
		crystalShatterShards.append({
			"origin": arch4Base + localPt,
			"vel": outA,
			"gravity": 14.5,
			"spin": Vector3(lerpf(-9.0, 9.0, shatterHash(float(k) * 9.7 + 93.0)), lerpf(-9.0, 9.0, shatterHash(float(k) * 10.9 + 94.0)), lerpf(-11.0, 11.0, shatterHash(float(k) * 11.3 + 95.0))),
			"rot0": Vector3(float(k) * 0.4, float(k) * 0.7, sideF * 0.5),
			"scale": Vector3(lerpf(0.26, 0.46, shatterHash(float(k) * 12.1 + 96.0)), lerpf(0.45, 0.82, shatterHash(float(k) * 13.3 + 97.0)), lerpf(0.22, 0.36, shatterHash(float(k) * 14.5 + 98.0))),
			"color": Color("f278a0") if (sideF < 0.0 and subI < 5) else (Color("f8e2cc") if (sideF > 0.0 and subI < 5) else archColors[k % archColors.size()]),
			"life": lerpf(1.30, 1.80, shatterHash(float(k) * 15.9 + 99.0)),
		})

	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = buildLoveShardPrismMesh()
	mm.instance_count = crystalShatterShards.size()
	crystalShardHidden.resize(crystalShatterShards.size())
	crystalShardHidden.fill(1)
	for idx: int in range(crystalShatterShards.size()):
		mm.set_instance_color(idx, crystalShatterShards[idx]["color"] as Color)
		mm.set_instance_transform(idx, HIDDEN_XFORM)

	crystalShatterMat = StandardMaterial3D.new()
	crystalShatterMat.vertex_color_use_as_albedo = true
	crystalShatterMat.vertex_color_is_srgb = true
	crystalShatterMat.roughness = 0.20
	crystalShatterMat.metallic = 0.28
	crystalShatterMat.emission_enabled = true
	crystalShatterMat.emission = Color("ff5c8a")
	crystalShatterMat.emission_energy_multiplier = 0.72
	# No fog_disabled: tumbling shatter shards dissolve naturally into Wave 7 cold-blue depth fog!

	crystalShatterMM = MultiMeshInstance3D.new()
	crystalShatterMM.name = "LoveSanctuaryShatterMM"
	crystalShatterMM.multimesh = mm
	crystalShatterMM.material_override = crystalShatterMat
	crystalShatterMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crystalShatterMM.custom_aabb = AABB(Vector3(-60.0, -40.0, -60.0), Vector3(120.0, 90.0, 120.0))
	crystalShatterMM.visible = false
	crystalSanctuaryRoot.add_child(crystalShatterMM)

func updateCrystalLoveSanctuary(time: float, _rhythmState: Dictionary) -> void:
	if crystalSanctuaryRoot == null:
		return
	var active: bool = time >= 184.3 and time <= 194.30
	if crystalSanctuaryRoot.visible != active:
		crystalSanctuaryRoot.visible = active
	if not active:
		if is_instance_valid(crystalShatterMM):
			crystalShatterMM.visible = false
		return

	var b0: float = loveTripleBeatTimes[0] if loveTripleBeatTimes.size() >= 1 else 191.495
	var b1: float = loveTripleBeatTimes[1] if loveTripleBeatTimes.size() >= 2 else 191.723
	var b2: float = loveTripleBeatTimes[2] if loveTripleBeatTimes.size() >= 3 else 192.014
	var stage1: float = smoothstep(b0 - 0.10, b0 + 0.12, time)
	var stage2: float = smoothstep(b1 - 0.10, b1 + 0.12, time)
	var stage3: float = smoothstep(b2 - 0.10, b2 + 0.12, time)
	var flash1: float = exp(-pow((time - b0) / 0.16, 2.0))
	var flash2: float = exp(-pow((time - b1) / 0.16, 2.0))
	var flash3: float = exp(-pow((time - b2) / 0.22, 2.0))
	var loveFlash: float = clampf(maxf(maxf(flash1 * 0.65, flash2 * 0.78), flash3 * 0.95), 0.0, 1.0)
	var shattered: bool = time >= LOVE_SHATTER_TIME
	var crackStress: float = 0.0 if shattered else smoothstep(LOVE_SHATTER_TIME - 0.08, LOVE_SHATTER_TIME, time)

	# 1. 5x Unified Soaring Minimalist Crystal Cathedral Portal Arches (Arch4 shatters instantaneously at 192.360s!)
	var enclose: float = smoothstep(189.20, 191.90, time)
	for aIdx: int in range(crystalHeartArches.size()):
		var archInfo: Dictionary = crystalHeartArches[aIdx]
		var aNode: Node3D = archInfo["node"] as Node3D
		var aBase: Vector3 = archInfo["base"] as Vector3
		var archT: float = float(archInfo["time"])
		var rStart: float = float(archInfo["riseStart"])
		var bGroup: int = int(archInfo["beatGroup"])
		var archIn: float = smoothstep(rStart, rStart + 2.00, time)
		# Passed arches fade before trailing camera crosses their plane; final Arch4 (aIdx==4) stays intact until shattering at 192.360s!
		var passFade: float = 1.0 if aIdx == 4 else (1.0 - smoothstep(archT + 0.08, archT + 0.58, time))
		var archAlpha: float = 0.0 if shattered else (archIn * passFade)
		var showArch: bool = archAlpha > 0.004 and not shattered
		aNode.visible = showArch
		if not showArch:
			continue
		var groupStage: float = stage1 if bGroup == 0 else (stage2 if bGroup == 1 else stage3)
		var groupFlash: float = flash1 if bGroup == 0 else (flash2 if bGroup == 1 else flash3)
		var closeProg: float = clampf(0.75 * enclose + 0.25 * groupStage, 0.0, 1.0)
		var sep: float = lerpf(0.95, 0.0, closeProg)
		(archInfo["left"] as Node3D).position.x = -sep
		(archInfo["right"] as Node3D).position.x = sep
		var easeRise: float = 1.0 - pow(1.0 - archIn, 2.2)
		var liftArch: float = -(1.0 - easeRise) * 2.6
		var archTremor: float = (sin(time * 165.0) * 0.04 * crackStress) if aIdx == 4 else 0.0
		aNode.position = aBase + Vector3(archTremor, liftArch, 0.0)
		aNode.scale = Vector3(1.0, 1.0 + groupFlash * 0.025 + (crackStress * 0.04 if aIdx == 4 else 0.0), 1.0)
		var glowEnergy: float = 0.28 + 0.14 * closeProg + 0.36 * groupFlash + 0.12 * loveFlash + (crackStress * 1.45 if aIdx == 4 else 0.0)
		for mat: StandardMaterial3D in archInfo["glowMats"]:
			mat.albedo_color.a = archAlpha
			mat.emission_energy_multiplier = glowEnergy
		var coreMesh: MeshInstance3D = archInfo["core"] as MeshInstance3D
		var coreLit: float = clampf((closeProg - 0.35) / 0.65, 0.0, 1.0)
		coreMesh.visible = coreLit > 0.05 and archAlpha > 0.02
		if coreMesh.visible:
			coreMesh.scale = Vector3.ONE * (0.24 + 0.16 * coreLit + 0.18 * groupFlash)
			setPulse(coreMesh, GOLD if bGroup < 2 else RED, 0.45 + groupFlash * 0.72 + (crackStress * 1.4 if aIdx == 4 else 0.0), archAlpha * coreLit)

	# 2. Vanishing-Point Faceted Ruby LoveJewel (white-rose pre-fracture flash -> shatters instantaneously at 192.360s!)
	var jewelIn: float = smoothstep(186.80, 189.20, time)
	var jewelVis: float = 0.0 if shattered else jewelIn
	crystalJewelRig.visible = jewelVis > 0.005 and not shattered
	if crystalJewelRig.visible:
		var stepBoost: float = 1.0 + 0.08 * stage1 + 0.09 * stage2 + 0.14 * stage3 + 0.14 * loveFlash + 0.12 * crackStress
		var jLift: float = -(1.0 - jewelIn) * 1.4 + sin(time * 2.1) * 0.12
		var jShake: Vector3 = Vector3(sin(time * 185.0), cos(time * 210.0), 0.0) * (0.055 * crackStress)
		crystalJewelRig.position = crystalJewelBase + Vector3(0.0, jLift, 0.0) + jShake
		var jScale: float = maxf(0.001, lerpf(0.75, 1.24, jewelIn) * stepBoost)
		crystalJewelMesh.basis = Basis(Vector3.UP, sin(time * 1.5) * 0.32) * Basis.from_scale(Vector3.ONE * jScale)
		var hotTint: Color = Color("ff8aa8").lerp(Color("fff6fa"), crackStress)
		crystalJewelMat.albedo_color = Color(hotTint.r, hotTint.g, hotTint.b, jewelVis)
		crystalJewelMat.emission = Color("d81d52").lerp(Color("fff0f6"), crackStress * 0.85)
		crystalJewelMat.emission_energy_multiplier = 0.28 + 0.12 * (stage1 + stage2 + stage3) + loveFlash * 0.52 + crackStress * 2.25
		var ringScale: float = lerpf(1.18, 0.94, (stage1 + stage2 + stage3) / 3.0) * (1.0 + loveFlash * 0.06 + crackStress * 0.12) * maxf(0.001, jewelIn)
		crystalJewelRingA.rotation = Vector3(0.0, sin(time * 1.1) * 0.24, time * 0.42)
		crystalJewelRingA.scale = Vector3.ONE * ringScale
		if crystalJewelRingAMat != null:
			crystalJewelRingAMat.albedo_color.a = jewelVis * 0.85
			crystalJewelRingAMat.emission_energy_multiplier = 0.65 + crackStress * 1.85

	# 3. Deterministic Explosive Shatter Debris Update (192.360s..194.25s, 100% pure songTime -> Demo scrubbable!)
	if is_instance_valid(crystalShatterMM):
		var dtShatter: float = time - LOVE_SHATTER_TIME
		var showShards: bool = shattered and dtShatter <= 1.88
		if crystalShatterMM.visible != showShards:
			crystalShatterMM.visible = showShards
		if showShards:
			if crystalShatterMat != null:
				var coolU: float = smoothstep(0.0, 0.48, dtShatter)
				crystalShatterMat.emission = Color("fff2f8").lerp(Color("52a8e8"), coolU)
				crystalShatterMat.emission_energy_multiplier = lerpf(1.35, 0.18, coolU)
			var mm: MultiMesh = crystalShatterMM.multimesh
			var halfDtShatSq: float = 0.5 * dtShatter * dtShatter
			for idx: int in range(crystalShatterShards.size()):
				var sh: Dictionary = crystalShatterShards[idx]
				var life: float = float(sh["life"])
				if dtShatter >= life:
					if crystalShardHidden[idx] == 0:
						mm.set_instance_transform(idx, HIDDEN_XFORM)
						crystalShardHidden[idx] = 1
					continue
				crystalShardHidden[idx] = 0
				var orig: Vector3 = sh["origin"] as Vector3
				var vel: Vector3 = sh["vel"] as Vector3
				var grav: float = float(sh["gravity"])
				var posS: Vector3 = orig + vel * dtShatter + Vector3(0.0, -grav * halfDtShatSq, 0.0)
				var rot0: Vector3 = sh["rot0"] as Vector3
				var spin: Vector3 = sh["spin"] as Vector3
				var shrink: float = 1.0 - smoothstep(life * 0.42, life, dtShatter)
				var scVec: Vector3 = (sh["scale"] as Vector3) * maxf(0.001, shrink)
				var bS: Basis = Basis.from_euler(rot0 + spin * dtShatter) * Basis.from_scale(scVec)
				mm.set_instance_transform(idx, Transform3D(bS, posS))
