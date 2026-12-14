extends Node

const POST_SHADER: Shader = preload("res://Levels/WorldExecuteMe/MVPost.gdshader")
const EFFECT_KEYS: Array[String] = [
	"rgb",
	"tear",
	"scan",
	"noise",
	"invert",
	"red",
	"vignette",
	"blind",
	"prism",
	"letterbox",
	"crtShutdown",
]
const EFFECT_UNIFORM_MAP: Dictionary = {
	"rgb": "rgbAmount",
	"tear": "tearAmount",
	"scan": "scanAmount",
	"noise": "noiseAmount",
	"invert": "invertAmount",
	"red": "redAmount",
	"vignette": "vignetteAmount",
	"blind": "blindAmount",
	"prism": "prismAmount",
	"letterbox": "letterboxAmount",
	"crtShutdown": "crtShutdown",
}

var shots: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var looks: Array[Dictionary] = []
var shotStarts: PackedFloat32Array = PackedFloat32Array()
var shotEnds: PackedFloat32Array = PackedFloat32Array()
var shotFades: PackedFloat32Array = PackedFloat32Array()
var effectStarts: PackedFloat32Array = PackedFloat32Array()
var effectEnds: PackedFloat32Array = PackedFloat32Array()
var effectFades: PackedFloat32Array = PackedFloat32Array()
var lookStarts: PackedFloat32Array = PackedFloat32Array()
var lookEnds: PackedFloat32Array = PackedFloat32Array()
var lookFades: PackedFloat32Array = PackedFloat32Array()
var postLayer: CanvasLayer
var postRect: ColorRect
var postMaterial: ShaderMaterial
var storyRed: float = 0.0
var completionPowerOff: float = 0.0
var postAllowed: bool = true
var webSmartPostEnabled: bool = false
var webMinimalPostEnabled: bool = false
var forcePrewarmPost: bool = false
var level: Node3D
var levelCamera: Camera3D
var levelPlayer: Node3D

func build(ownerLevel: Node3D, data: Dictionary) -> void:
	level = ownerLevel
	levelCamera = ownerLevel.get("camera") as Camera3D
	levelPlayer = ownerLevel.get("player") as Node3D
	shots.assign(data.get("shots", []))
	effects.assign(data.get("effects", []))
	looks.assign(data.get("looks", []))
	shotStarts.resize(shots.size())
	shotEnds.resize(shots.size())
	shotFades.resize(shots.size())
	for i: int in range(shots.size()):
		var c: Dictionary = shots[i]
		var st: float = float(c.get("start", 0.0))
		var en: float = float(c.get("end", st))
		shotStarts[i] = st
		shotEnds[i] = en
		shotFades[i] = minf(float(c.get("fade", 0.6)), (en - st) * 0.5)
	effectStarts.resize(effects.size())
	effectEnds.resize(effects.size())
	effectFades.resize(effects.size())
	for i: int in range(effects.size()):
		var c: Dictionary = effects[i]
		var st: float = float(c.get("start", 0.0))
		var en: float = float(c.get("end", st))
		effectStarts[i] = st
		effectEnds[i] = en
		effectFades[i] = minf(float(c.get("fade", 0.12)), (en - st) * 0.5)
	lookStarts.resize(looks.size())
	lookEnds.resize(looks.size())
	lookFades.resize(looks.size())
	for i: int in range(looks.size()):
		var c: Dictionary = looks[i]
		var st: float = float(c.get("start", 0.0))
		var en: float = float(c.get("end", st))
		lookStarts[i] = st
		lookEnds[i] = en
		lookFades[i] = minf(float(c.get("fade", 0.35)), (en - st) * 0.5)
	postLayer = CanvasLayer.new()
	postLayer.name = "MVPostLayer"
	postLayer.layer = 4
	add_child(postLayer)
	postRect = ColorRect.new()
	postRect.name = "MVPost"
	postRect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	postRect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	postMaterial = ShaderMaterial.new()
	postMaterial.shader = POST_SHADER
	postRect.material = postMaterial
	postLayer.add_child(postRect)
	updateWorld(0.0, 0.0)

func windowWeight(cue: Dictionary, time: float, defaultFade: float) -> float:
	var start: float = float(cue.get("start", 0.0))
	var end: float = float(cue.get("end", start))
	if time <= start or time >= end:
		return 0.0
	var fade: float = minf(float(cue.get("fade", defaultFade)), (end - start) * 0.5)
	if fade <= 0.0:
		return 1.0
	return smoothstep(start, start + fade, time) * (1.0 - smoothstep(end - fade, end, time))

const ZONE_A_START: float = 44.52
const ZONE_A_END: float = 55.60
const ZONE_B_START: float = 159.01
const ZONE_B_END: float = 162.72

func isLockedBenchmarkZone(time: float) -> bool:
	return (time >= ZONE_A_START and time <= ZONE_A_END) or (time >= ZONE_B_START and time <= ZONE_B_END)

func cameraState(time: float) -> Dictionary:
	var state: Dictionary = {"yaw": 0.0, "roll": 0.0, "zoom": 1.0, "height": 0.0, "lateral": 0.0, "focusWeight": 1.0}
	for i: int in range(shotStarts.size()):
		var start: float = shotStarts[i]
		var end: float = shotEnds[i]
		if time <= start or time >= end:
			continue
		var fade: float = shotFades[i]
		var weight: float = 1.0 if fade <= 0.0 else (smoothstep(start, start + fade, time) * (1.0 - smoothstep(end - fade, end, time)))
		if weight <= 0.0:
			continue
		var cue: Dictionary = shots[i]
		for key: String in ["yaw", "roll", "height", "lateral"]:
			state[key] = float(state[key]) + float(cue.get(key, 0.0)) * weight
		state["zoom"] = float(state["zoom"]) * lerpf(1.0, float(cue.get("zoom", 1.0)), weight)
		state["focusWeight"] = lerpf(float(state["focusWeight"]), float(cue.get("focusWeight", 1.0)), weight)
	# Neutralize camera micro-offsets during C4_ORBIT 360-degree spherical orbit (147.80-158.90s)
	# and lock/soften micro-jitter across C1 (18.20s) & C5 (193.00s) reverse-flip transitions + 1.5s calibration spans.
	# Strictly untouched inside locked Benchmark Zones A (44.52-55.60s) & B (159.01-162.72s).
	if not isLockedBenchmarkZone(time):
		var orbitLock: float = smoothstep(147.45, 147.85, time) * (1.0 - smoothstep(158.55, 158.90, time))
		var c1EntryLock: float = smoothstep(16.70, 17.20, time) * (1.0 - smoothstep(20.50, 21.30, time))
		var c1ExitLock: float = smoothstep(26.95, 27.40, time) * (1.0 - smoothstep(29.35, 29.85, time))
		var c5EntryLock: float = smoothstep(191.45, 191.95, time) * (1.0 - smoothstep(195.30, 196.10, time))
		var c5ExitLock: float = smoothstep(201.75, 202.20, time) * (1.0 - smoothstep(204.15, 204.65, time))
		var heartCorridorLock: float = smoothstep(187.10, 187.85, time) * (1.0 - smoothstep(191.85, 192.45, time))
		var camLock: float = maxf(maxf(orbitLock, heartCorridorLock), maxf(maxf(c1EntryLock, c1ExitLock), maxf(c5EntryLock, c5ExitLock)))
		if camLock > 0.0001:
			var invLock: float = 1.0 - camLock
			state["yaw"] = float(state["yaw"]) * invLock
			state["roll"] = float(state["roll"]) * invLock
			state["height"] = float(state["height"]) * invLock
			state["lateral"] = float(state["lateral"]) * invLock
			state["zoom"] = lerpf(float(state["zoom"]), 1.0, camLock)
			state["focusWeight"] = float(state["focusWeight"]) * invLock
	return state

func lookState(time: float) -> Dictionary:
	var state: Dictionary = {
		"contrast": 1.0,
		"saturation": 1.0,
		"scanlines": 0.08,
		"warmth": 0.0,
		"backgroundWeight": 0.0,
		"floorWeight": 0.0,
	}
	for i: int in range(lookStarts.size()):
		var start: float = lookStarts[i]
		var end: float = lookEnds[i]
		if time <= start or time >= end:
			continue
		var fade: float = lookFades[i]
		var weight: float = 1.0 if fade <= 0.0 else (smoothstep(start, start + fade, time) * (1.0 - smoothstep(end - fade, end, time)))
		if weight <= 0.0:
			continue
		var cue: Dictionary = looks[i]
		for key: String in ["contrast", "saturation", "scanlines"]:
			state[key] = lerpf(float(state[key]), float(cue.get(key, state[key])), weight)
		if cue.has("warmth") or cue.has("warmthEnd"):
			var warmthStart: float = float(cue.get("warmth", state["warmth"]))
			var warmthTarget: float = warmthStart
			if cue.has("warmthEnd"):
				var startTime: float = float(cue.get("start", 0.0))
				var endTime: float = float(cue.get("end", startTime))
				var span: float = maxf(endTime - startTime, 0.001)
				var progress: float = clampf((time - startTime) / span, 0.0, 1.0)
				warmthTarget = lerpf(warmthStart, float(cue.get("warmthEnd", warmthStart)), progress)
			state["warmth"] = lerpf(float(state["warmth"]), warmthTarget, weight)
		for key: String in ["background", "floor"]:
			if cue.has(key):
				state[key] = cue[key] if cue[key] is Color else Color(str(cue[key]))
				state[key + "Weight"] = weight
	# Continuous AM -> PM sundial warmth sweep across Plaza P4 (93.60-96.40s)
	var amPmBlend: float = smoothstep(93.35, 93.75, time) * (1.0 - smoothstep(96.25, 96.85, time))
	if amPmBlend > 0.0001:
		var pmSweep: float = smoothstep(93.60, 96.40, time)
		var amPmWarmth: float = lerpf(0.48, -0.42, pmSweep)
		state["warmth"] = lerpf(float(state["warmth"]), amPmWarmth, amPmBlend)
	# Deterministic v26 micro-staging outside locked Benchmark Zones A & B
	if not isLockedBenchmarkZone(time):
		# PROTECTION shield lock-in cool cyan crispness (3.10-3.90s, peak 3.213s)
		var protBlend: float = smoothstep(3.05, 3.24, time) * (1.0 - smoothstep(3.78, 4.00, time))
		if protBlend > 0.0001:
			state["contrast"] = lerpf(float(state["contrast"]), 1.05, protBlend * 0.65)
			state["warmth"] = lerpf(float(state["warmth"]), -0.10, protBlend * 0.55)
		# Fill-white / INITIALIZATION clean PV black-on-white contrast (7.56-11.20s)
		var fillBlend: float = smoothstep(7.52, 7.82, time) * (1.0 - smoothstep(11.12, 11.35, time))
		if fillBlend > 0.0001:
			var fillProg: float = smoothstep(7.56, 11.16, time)
			state["scanlines"] = lerpf(float(state["scanlines"]), 0.045, fillBlend)
			state["contrast"] = lerpf(float(state["contrast"]), 1.05, fillBlend * 0.75)
			state["warmth"] = lerpf(float(state["warmth"]), lerpf(-0.07, 0.04, fillProg), fillBlend * 0.60)
		# Six Departures / "You have left" x6 stepped power-down (110.96-118.32s):
		# Prevents art_direction.json (113.8s dce2e8) bleed-through at cue boundaries and locks crisp 6-tier cooling.
		var depWin: float = smoothstep(110.88, 111.04, time) * (1.0 - smoothstep(118.26, 118.42, time))
		if depWin > 0.0001:
			var depSteps: float = 0.0
			for leftT: float in [111.922, 112.873, 113.821, 114.729, 115.677, 116.665]:
				depSteps += smoothstep(leftT - 0.04, leftT + 0.08, time)
			var depDrop: float = clampf(depSteps / 6.0, 0.0, 1.0)
			var depBg: Color = Color("9aa7b8").lerp(Color("3a4a62"), depDrop * 2.0) if depDrop < 0.5 else Color("3a4a62").lerp(Color("090f1c"), (depDrop - 0.5) * 2.0)
			var depFloor: Color = Color("b4c0ce").lerp(Color("4a5b73"), depDrop * 2.0) if depDrop < 0.5 else Color("4a5b73").lerp(Color("101828"), (depDrop - 0.5) * 2.0)
			var prevBg: Color = state["background"] as Color if state.has("background") else depBg
			var prevFloor: Color = state["floor"] as Color if state.has("floor") else depFloor
			state["background"] = prevBg.lerp(depBg, depWin)
			state["backgroundWeight"] = maxf(float(state["backgroundWeight"]), depWin)
			state["floor"] = prevFloor.lerp(depFloor, depWin)
			state["floorWeight"] = maxf(float(state["floorWeight"]), depWin)
			state["warmth"] = lerpf(float(state["warmth"]), lerpf(-0.10, -0.62, depDrop), depWin)
			state["saturation"] = lerpf(float(state["saturation"]), lerpf(0.90, 0.56, depDrop), depWin)
			state["contrast"] = lerpf(float(state["contrast"]), lerpf(1.04, 1.10, depDrop), depWin)
			state["scanlines"] = lerpf(float(state["scanlines"]), lerpf(0.055, 0.085, depDrop), depWin)
		# Rear-erase stark clinical clarity (118.20-125.50s)
		var eraseBlend: float = smoothstep(118.15, 118.60, time) * (1.0 - smoothstep(125.10, 125.65, time))
		if eraseBlend > 0.0001:
			state["contrast"] = lerpf(float(state["contrast"]), 1.06, eraseBlend * 0.65)
		# C4_ORBIT 3-Part MV visual progression (147.80-158.90s):
		# Part 1 (147.80-151.52): calm clean terminal; Part 2 (151.52-155.22): MV cold grey CRT static;
		# Part 3 (155.22-158.92): MV blood-crimson corruption before sharp cut to B&W count at 159.0s.
		var orbitBlend: float = smoothstep(147.65, 148.05, time) * (1.0 - smoothstep(158.72, 158.95, time))
		if orbitBlend > 0.0001:
			var part2: float = smoothstep(151.50, 151.68, time)
			var part3: float = smoothstep(155.20, 155.38, time)
			var targetSat: float = lerpf(0.96, lerpf(0.60, 1.14, part3), part2)
			var targetContrast: float = lerpf(1.04, lerpf(1.10, 1.15, part3), part2)
			var targetScan: float = lerpf(0.055, lerpf(0.14, 0.18, part3), part2)
			var targetWarmth: float = lerpf(-0.10, lerpf(-0.22, 0.24, part3), part2)
			state["saturation"] = lerpf(float(state["saturation"]), targetSat, orbitBlend * 0.85)
			state["contrast"] = lerpf(float(state["contrast"]), targetContrast, orbitBlend * 0.80)
			state["scanlines"] = lerpf(float(state["scanlines"]), targetScan, orbitBlend * 0.85)
			state["warmth"] = lerpf(float(state["warmth"]), targetWarmth, orbitBlend)
		# Post-LO-O-OVE instant desolate cold-blue solitude snap (192.34-192.44s -> 205.84s)
		var coldSolitude: float = smoothstep(192.34, 192.44, time) * (1.0 - smoothstep(205.80, 206.30, time))
		if coldSolitude > 0.0001:
			var solBg: Color = Color("070d1e")
			var solFloor: Color = Color("101b32")
			var prevSolBg: Color = state["background"] as Color if state.has("background") else solBg
			var prevSolFloor: Color = state["floor"] as Color if state.has("floor") else solFloor
			state["background"] = prevSolBg.lerp(solBg, coldSolitude)
			state["backgroundWeight"] = maxf(float(state["backgroundWeight"]), coldSolitude)
			state["floor"] = prevSolFloor.lerp(solFloor, coldSolitude)
			state["floorWeight"] = maxf(float(state["floorWeight"]), coldSolitude)
			state["warmth"] = lerpf(float(state["warmth"]), -0.36, coldSolitude)
			state["saturation"] = lerpf(float(state["saturation"]), 0.90, coldSolitude)
			state["contrast"] = lerpf(float(state["contrast"]), 1.06, coldSolitude)
	state["warmth"] = clampf(float(state["warmth"]), -1.0, 1.0)
	return state

func atmosphereState(time: float, rhythm: Dictionary = {}) -> Dictionary:
	var state: Dictionary = {
		"lightEnergyMul": 1.0,
		"lightTint": Color.WHITE,
		"lightTintWeight": 0.0,
		"fogBeginDelta": 0.0,
		"fogEndDelta": 0.0,
		"ambientEnergyMul": 1.0,
		"glowDelta": 0.0,
		"orbitWeight": 0.0,
	}
	# Strictly zero intrusion inside locked Benchmark Zones A (44.52-55.60s) & B (159.01-162.72s)
	if isLockedBenchmarkZone(time):
		return state
	var halfBarPulse: float = clampf(float(rhythm.get("halfBarPulse", 0.0)), 0.0, 1.0)
	# 1. PROTECTION shield frame lighting clarity (1.90-3.95s)
	var protEnv: float = smoothstep(1.88, 2.35, time) * (1.0 - smoothstep(3.78, 4.10, time))
	if protEnv > 0.0001:
		var protSnap: float = exp(-pow((time - 3.24) / 0.20, 2.0))
		state["lightEnergyMul"] = lerpf(1.0, 1.06 + protSnap * 0.08, protEnv)
		state["lightTint"] = Color("d8f7ff")
		state["lightTintWeight"] = 0.22 * protEnv
	# 2. Fill-white / INITIALIZATION clean glow suppression so white road never clips (7.56-11.25s)
	var fillEnv: float = smoothstep(7.52, 7.85, time) * (1.0 - smoothstep(11.12, 11.40, time))
	if fillEnv > 0.0001:
		state["lightEnergyMul"] = lerpf(float(state["lightEnergyMul"]), 1.07, fillEnv)
		state["lightTint"] = Color("f2f8ff")
		state["lightTintWeight"] = maxf(float(state["lightTintWeight"]), 0.24 * fillEnv)
		state["glowDelta"] = -0.05 * fillEnv
	# 2b. Six Departures / "You have left" x6 stepped power-down atmosphere (110.96-118.32s)
	var depAtmoEnv: float = smoothstep(110.88, 111.04, time) * (1.0 - smoothstep(118.26, 118.42, time))
	if depAtmoEnv > 0.0001:
		var depAtmoSteps: float = 0.0
		for leftT: float in [111.922, 112.873, 113.821, 114.729, 115.677, 116.665]:
			depAtmoSteps += smoothstep(leftT - 0.04, leftT + 0.08, time)
		var depAtmoDrop: float = clampf(depAtmoSteps / 6.0, 0.0, 1.0)
		state["lightEnergyMul"] = lerpf(float(state["lightEnergyMul"]), lerpf(1.0, 0.52, depAtmoDrop), depAtmoEnv)
		state["ambientEnergyMul"] = lerpf(float(state["ambientEnergyMul"]), lerpf(1.0, 0.28, depAtmoDrop), depAtmoEnv)
		state["lightTint"] = Color("dce8f6").lerp(Color("5a7fb8"), depAtmoDrop)
		state["lightTintWeight"] = maxf(float(state["lightTintWeight"]), lerpf(0.12, 0.42, depAtmoDrop) * depAtmoEnv)
	# 3. Rear-erase crisp lighting clarity (rear falling blocks are <28m ahead of fog_depth_begin; keep forward fog tight to veil Ch.06A)
	var eraseEnv: float = smoothstep(118.15, 118.60, time) * (1.0 - smoothstep(125.10, 125.65, time))
	if eraseEnv > 0.0001:
		state["lightEnergyMul"] = lerpf(float(state["lightEnergyMul"]), 1.05, eraseEnv)
		state["lightTint"] = Color("e2ecf5")
		state["lightTintWeight"] = maxf(float(state["lightTintWeight"]), 0.16 * eraseEnv)
	# 4. C4_ORBIT 3-Part MV lighting escalation (Part 1 clean ivory-steel -> Part 2 cold CRT grey -> Part 3 deep blood-crimson)
	var orbitEnv: float = smoothstep(147.60, 148.05, time) * (1.0 - smoothstep(158.72, 158.95, time))
	if orbitEnv > 0.0001:
		var part2: float = smoothstep(151.50, 151.68, time)
		var part3: float = smoothstep(155.20, 155.38, time)
		state["orbitWeight"] = orbitEnv
		state["lightEnergyMul"] = lerpf(1.0, lerpf(1.04, lerpf(1.00, 1.12, part3), part2) + halfBarPulse * 0.08, orbitEnv)
		var part1Tint: Color = Color("dbe8f6")
		var part2Tint: Color = Color("bcc8d8")
		var part3Tint: Color = Color("ff4d60")
		state["lightTint"] = part1Tint.lerp(part2Tint.lerp(part3Tint, part3), part2)
		state["lightTintWeight"] = lerpf(0.20, lerpf(0.30, 0.44, part3), part2) * orbitEnv
		# Push fog outward (+10m/+34m from +18/+58 base -> +28/+92m) so 40m outer-ring EXECUTE monoliths stay crisp across 360deg orbit
		state["fogBeginDelta"] = 10.0 * orbitEnv
		state["fogEndDelta"] = 34.0 * orbitEnv
		state["ambientEnergyMul"] = lerpf(1.0, lerpf(1.08, 1.14, part3), orbitEnv)
		state["glowDelta"] = -0.04 * orbitEnv
	return state

func effectState(time: float, rhythm: Dictionary = {}) -> Dictionary:
	var state: Dictionary = {}
	for key: String in EFFECT_KEYS:
		state[key] = 0.0
	var beatPulse: float = clampf(float(rhythm.get("beatPulse", 0.0)), 0.0, 1.0)
	var halfBarPulse: float = clampf(float(rhythm.get("halfBarPulse", 0.0)), 0.0, 1.0)
	var barWave: float = clampf(float(rhythm.get("barWave", 0.0)), 0.0, 1.0)
	var vocalEnv: float = clampf(float(rhythm.get("vocalEnv", 0.0)), 0.0, 1.0)
	var sineWave: float = 0.5 + 0.5 * sin(time * 4.2)
	for i: int in range(effectStarts.size()):
		var start: float = effectStarts[i]
		var end: float = effectEnds[i]
		if time <= start or time >= end:
			continue
		var fade: float = effectFades[i]
		var weight: float = 1.0 if fade <= 0.0 else (smoothstep(start, start + fade, time) * (1.0 - smoothstep(end - fade, end, time)))
		if weight <= 0.0:
			continue
		var cue: Dictionary = effects[i]
		for key: String in EFFECT_KEYS:
			var baseVal: float = float(cue.get(key, 0.0))
			if baseVal > 0.0:
				state[key] = clampf(float(state[key]) + baseVal * weight, 0.0, 1.0)
		if cue.has("beatPrism"):
			state["prism"] = clampf(float(state["prism"]) + float(cue["beatPrism"]) * beatPulse * weight, 0.0, 1.0)
		if cue.has("halfBarPrism"):
			state["prism"] = clampf(float(state["prism"]) + float(cue["halfBarPrism"]) * halfBarPulse * weight, 0.0, 1.0)
		if cue.has("vocalPrism"):
			state["prism"] = clampf(float(state["prism"]) + float(cue["vocalPrism"]) * vocalEnv * weight, 0.0, 1.0)
		if cue.has("sinePrism"):
			state["prism"] = clampf(float(state["prism"]) + float(cue["sinePrism"]) * sineWave * weight, 0.0, 1.0)
		if cue.has("vocalRgb"):
			state["rgb"] = clampf(float(state["rgb"]) + float(cue["vocalRgb"]) * vocalEnv * weight, 0.0, 1.0)
		if cue.has("beatTear"):
			state["tear"] = clampf(float(state["tear"]) + float(cue["beatTear"]) * beatPulse * weight, 0.0, 1.0)
		if cue.has("halfBarScan"):
			state["scan"] = clampf(float(state["scan"]) + float(cue["halfBarScan"]) * halfBarPulse * weight, 0.0, 1.0)
		if cue.has("beatVignette"):
			state["vignette"] = clampf(float(state["vignette"]) + float(cue["beatVignette"]) * beatPulse * weight, 0.0, 1.0)
		if cue.has("barVignette"):
			state["vignette"] = clampf(float(state["vignette"]) + float(cue["barVignette"]) * barWave * weight, 0.0, 1.0)
	return state

func updateWorld(time: float, _delta: float, rhythm: Dictionary = {}) -> void:
	if postMaterial == null:
		return
	if forcePrewarmPost:
		if is_instance_valid(postLayer) and not postLayer.visible:
			postLayer.visible = true
		if is_instance_valid(postRect) and not postRect.visible:
			postRect.visible = true
		postMaterial.set_shader_parameter("postMix", 0.0)
		return
	if not postAllowed:
		if is_instance_valid(postLayer) and postLayer.visible:
			postLayer.visible = false
		if is_instance_valid(postRect) and postRect.visible:
			postRect.visible = false
		return
	if is_instance_valid(postLayer) and not postLayer.visible:
		postLayer.visible = true
	if is_instance_valid(level):
		if not is_instance_valid(levelCamera):
			levelCamera = level.get("camera") as Camera3D
		if not is_instance_valid(levelPlayer):
			levelPlayer = level.get("player") as Node3D
	var beatPulse: float = clampf(float(rhythm.get("beatPulse", 0.0)), 0.0, 1.0)
	var vocalEnv: float = clampf(float(rhythm.get("vocalEnv", 0.0)), 0.0, 1.0)
	var effect: Dictionary = effectState(time, rhythm)
	# 3-Part MV EXECUTION visual escalation (Part 1 clean -> Part 2 151.55s CRT static -> Part 3 155.25s blood-crimson corruption)
	var execGate: float = smoothstep(147.74, 147.92, time) * (1.0 - smoothstep(158.82, 158.96, time))
	var execPart: float = 0.0
	var execBurst: float = 0.0
	if execGate > 0.0001:
		var p2: float = smoothstep(151.50, 151.64, time)
		var p3: float = smoothstep(155.20, 155.34, time)
		execPart = (p2 + p3) * execGate
		var burst2: float = smoothstep(151.48, 151.60, time) * (1.0 - smoothstep(151.84, 152.28, time))
		var burst3: float = smoothstep(155.18, 155.30, time) * (1.0 - smoothstep(155.56, 156.00, time))
		execBurst = maxf(burst2, burst3) * execGate
		# Keep Part 1 crisp & calm; trigger MV static on Part 2 start and crimson overload on Part 3 start
		var part1Clean: float = (1.0 - p2) * execGate
		effect["red"] = lerpf(float(effect["red"]), 0.04, part1Clean * 0.78)
		effect["noise"] = clampf(float(effect["noise"]) * (1.0 - part1Clean * 0.8) + p2 * (1.0 - p3) * 0.24 + burst2 * 0.42 + p3 * 0.16 + burst3 * 0.28, 0.0, 1.0)
		effect["tear"] = clampf(float(effect["tear"]) * (1.0 - part1Clean * 0.7) + burst2 * 0.34 + burst3 * 0.42 + p3 * 0.08, 0.0, 1.0)
		effect["rgb"] = clampf(float(effect["rgb"]) * (1.0 - part1Clean * 0.5) + burst2 * 0.26 + burst3 * 0.36, 0.0, 1.0)
		effect["scan"] = clampf(float(effect["scan"]) + burst2 * 0.28 + burst3 * 0.38, 0.0, 1.0)
		effect["red"] = clampf(float(effect["red"]) + p3 * 0.26 + burst3 * 0.20, 0.0, 1.0)
	effect["red"] = maxf(float(effect["red"]), storyRed)
	if completionPowerOff > 0.001:
		var cp: float = clampf(completionPowerOff, 0.0, 1.0)
		var cutSpark: float = exp(-pow((cp - 0.12) / 0.10, 2.0)) * smoothstep(0.0, 0.02, cp)
		effect["crtShutdown"] = maxf(float(effect["crtShutdown"]), lerpf(0.65, 0.94, cp))
		effect["vignette"] = maxf(float(effect["vignette"]), lerpf(0.44, 0.86, cp))
		effect["scan"] = maxf(float(effect["scan"]), lerpf(0.30, 0.42, cp) * (1.0 - smoothstep(0.65, 1.0, cp) * 0.55))
		effect["rgb"] = maxf(float(effect["rgb"]), cutSpark * 0.34)
		effect["tear"] = maxf(float(effect["tear"]), cutSpark * 0.24)
		effect["red"] = maxf(float(effect["red"]) * (1.0 - smoothstep(0.35, 0.85, cp)), cutSpark * 0.42)
	var postMixVal: float = 1.0
	if webSmartPostEnabled:
		var drama: float = maxf(float(effect["blind"]), float(effect["crtShutdown"]))
		drama = maxf(drama, maxf(execPart, execBurst))
		if webMinimalPostEnabled:
			drama = maxf(drama, maxf(0.0, float(effect["red"]) - 0.24) * 2.5)
		else:
			drama = maxf(drama, maxf(0.0, float(effect["red"]) - 0.14) * 2.5)
			drama = maxf(drama, maxf(0.0, float(effect["invert"]) - 0.04) * 5.0)
			drama = maxf(drama, maxf(0.0, float(effect["tear"]) - 0.16) * 4.0)
			drama = maxf(drama, maxf(0.0, float(effect["letterbox"]) - 0.08) * 3.0)
		postMixVal = clampf(drama * 2.8, 0.0, 1.0)
		if postMixVal <= 0.002:
			if is_instance_valid(postRect) and postRect.visible:
				postRect.visible = false
			return
	if is_instance_valid(postRect) and not postRect.visible:
		postRect.visible = true
	var look: Dictionary = lookState(time)
	postMaterial.set_shader_parameter("postMix", postMixVal)
	postMaterial.set_shader_parameter("songTime", time)
	postMaterial.set_shader_parameter("beatPulse", beatPulse)
	postMaterial.set_shader_parameter("vocalEnv", vocalEnv)
	postMaterial.set_shader_parameter("execPart", execPart)
	postMaterial.set_shader_parameter("execBurst", execBurst)
	if is_instance_valid(levelCamera) and levelCamera.is_inside_tree():
		var viewport: Viewport = levelCamera.get_viewport()
		if viewport != null:
			var visibleRect: Rect2 = viewport.get_visible_rect()
			var viewportSize: Vector2 = visibleRect.size
			if is_instance_valid(postRect) and viewportSize.x > 1.0 and viewportSize.y > 1.0 and not postRect.size.is_equal_approx(viewportSize):
				postRect.position = visibleRect.position
				postRect.size = viewportSize
			if is_instance_valid(levelPlayer) and viewportSize.x > 1.0 and viewportSize.y > 1.0 and not levelCamera.is_position_behind(levelPlayer.global_position):
				var rawUV: Vector2 = (levelCamera.unproject_position(levelPlayer.global_position) - visibleRect.position) / viewportSize
				postMaterial.set_shader_parameter("playerUV", rawUV.clamp(Vector2(0.08, 0.08), Vector2(0.92, 0.92)))
	for key: String in EFFECT_KEYS:
		var uniformName: String = str(EFFECT_UNIFORM_MAP[key])
		postMaterial.set_shader_parameter(uniformName, clampf(float(effect[key]), 0.0, 1.0))
	postMaterial.set_shader_parameter("contrast", clampf(float(look["contrast"]), 0.5, 1.5))
	postMaterial.set_shader_parameter("saturation", clampf(float(look["saturation"]), 0.0, 1.5))
	postMaterial.set_shader_parameter("scanlines", clampf(float(look["scanlines"]), 0.0, 1.0))
	postMaterial.set_shader_parameter("warmthShift", clampf(float(look["warmth"]), -1.0, 1.0))
