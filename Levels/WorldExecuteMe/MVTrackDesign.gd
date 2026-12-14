extends RefCounted
class_name WorldExecuteTrackDesign

const ALONG: Vector2 = Vector2(0.7071067812, 0.7071067812)
const ACROSS: Vector2 = Vector2(-0.7071067812, 0.7071067812)

const IMAGERY_PLAZA_ZONES: Array[Dictionary] = [
	{"id": "P1", "start": 0.00, "end": 10.62, "style": "circuit_courtyard", "radius": 6.4},
	{"id": "P2", "start": 29.22, "end": 37.50, "style": "disc_compass", "radius": 6.8},
	{"id": "P3", "start": 75.88, "end": 79.66, "style": "garden_terrace", "radius": 6.6},
	{"id": "P3B", "start": 83.26, "end": 87.12, "style": "garden_terrace", "radius": 6.6},
	{"id": "P4", "start": 88.72, "end": 99.22, "style": "clock_terrace", "radius": 6.6},
	{"id": "P5", "start": 109.22, "end": 117.92, "style": "isolation_grid", "radius": 6.4},
	{"id": "P6", "start": 169.72, "end": 175.12, "style": "restore_dial", "radius": 6.6},
	{"id": "P7", "start": 184.92, "end": 193.22, "style": "heart_plaza", "radius": 7.0},
]

const ROUTE_FORM_REGULAR: String = "regular"
const ROUTE_FORM_ASYMMETRIC: String = "asymmetric"
const ROUTE_FORM_FLUSH_PLAZA: String = "flush_plaza"
const ROUTE_FORM_FRAGMENTS: String = "fragments"

const ROUTE_FORM_TIMELINE: Array[Dictionary] = [
	{"id": "v1_p1_ch1c_regular", "start": -5.0, "end": 29.22, "mode": ROUTE_FORM_REGULAR, "family": "A1_C1", "styleTag": "regular"},
	{"id": "v2_p2_asymmetric", "start": 29.22, "end": 40.80, "mode": ROUTE_FORM_ASYMMETRIC, "family": "A2", "styleTag": "blueprint_slab"},
	{"id": "n1_zone_a_ch3b_regular", "start": 40.80, "end": 75.88, "mode": ROUTE_FORM_REGULAR, "family": "B1_C1", "styleTag": "regular"},
	{"id": "v3_p3_flush_plaza", "start": 75.88, "end": 79.66, "mode": ROUTE_FORM_FLUSH_PLAZA, "family": "A3", "styleTag": "garden_flush", "plazaId": "P3"},
	{"id": "v3_mid_corner_regular", "start": 79.66, "end": 83.26, "mode": ROUTE_FORM_REGULAR, "family": "A3_mid", "styleTag": "regular"},
	{"id": "v3_p3b_flush_plaza", "start": 83.26, "end": 87.12, "mode": ROUTE_FORM_FLUSH_PLAZA, "family": "A3", "styleTag": "garden_flush", "plazaId": "P3B"},
	{"id": "ch4a_exit_regular", "start": 87.12, "end": 88.72, "mode": ROUTE_FORM_REGULAR, "family": "trans", "styleTag": "regular"},
	{"id": "pc2_p4_asymmetric", "start": 88.72, "end": 99.22, "mode": ROUTE_FORM_ASYMMETRIC, "family": "B2", "styleTag": "sundial_slab"},
	{"id": "ch4b_ch5a_regular", "start": 99.22, "end": 109.22, "mode": ROUTE_FORM_REGULAR, "family": "trans", "styleTag": "regular"},
	{"id": "ch5a_p5_flush_plaza", "start": 109.22, "end": 117.92, "mode": ROUTE_FORM_FLUSH_PLAZA, "family": "C2", "styleTag": "isolation_flush", "plazaId": "P5"},
	{"id": "ch5b_ch6a_regular", "start": 117.92, "end": 147.80, "mode": ROUTE_FORM_REGULAR, "family": "trans", "styleTag": "regular"},
	{"id": "exec12_fragments", "start": 147.80, "end": 158.95, "mode": ROUTE_FORM_FRAGMENTS, "family": "D", "styleTag": "exec_island"},
	{"id": "zone_b_regular", "start": 158.95, "end": 162.72, "mode": ROUTE_FORM_REGULAR, "family": "locked_b", "styleTag": "regular"},
	{"id": "ch7a_void_fragments", "start": 162.72, "end": 169.72, "mode": ROUTE_FORM_FRAGMENTS, "family": "C3_void", "styleTag": "void_monolith"},
	{"id": "ch7a_p6_flush_plaza", "start": 169.72, "end": 175.12, "mode": ROUTE_FORM_FLUSH_PLAZA, "family": "C3_p6", "styleTag": "restore_flush", "plazaId": "P6"},
	{"id": "ch7b_regular", "start": 175.12, "end": 184.92, "mode": ROUTE_FORM_REGULAR, "family": "trans", "styleTag": "regular"},
	{"id": "ch8a_p7_asymmetric", "start": 184.92, "end": 193.22, "mode": ROUTE_FORM_ASYMMETRIC, "family": "C4", "styleTag": "heart_slab"},
	{"id": "ch8b_outro_regular", "start": 193.22, "end": 225.00, "mode": ROUTE_FORM_REGULAR, "family": "outro", "styleTag": "regular"},
]

var sections: Array[Dictionary] = []
var sectionStarts: PackedFloat64Array = []
var phraseCache: Dictionary = {}
var widthStarts: PackedFloat64Array = []
var widthEnds: PackedFloat64Array = []
var widthStartVals: PackedFloat64Array = []
var widthEndVals: PackedFloat64Array = []
var n3ZoneIndex: int = -1
var plazaStarts: PackedFloat64Array = []
var plazaEnds: PackedFloat64Array = []
var routeFormStarts: PackedFloat64Array = []
var routeFormEnds: PackedFloat64Array = []
var routeFormModes: PackedStringArray = []

func _init() -> void:
	for i: int in range(WIDTH_TIMELINE.size()):
		var z: Dictionary = WIDTH_TIMELINE[i]
		widthStarts.append(float(z["start"]))
		widthEnds.append(float(z["end"]))
		widthStartVals.append(float(z["widthStart"]))
		widthEndVals.append(float(z["widthEnd"]))
		if str(z["id"]) == "n3_exec_corridor":
			n3ZoneIndex = i
	for pz: Dictionary in IMAGERY_PLAZA_ZONES:
		plazaStarts.append(float(pz["start"]))
		plazaEnds.append(float(pz["end"]))
	for rf: Dictionary in ROUTE_FORM_TIMELINE:
		routeFormStarts.append(float(rf["start"]))
		routeFormEnds.append(float(rf["end"]))
		routeFormModes.append(str(rf["mode"]))

func build(data: Dictionary, duration: float) -> void:
	sections.clear()
	sectionStarts.clear()
	phraseCache.clear()
	var cues: Array = data.get("details", [])
	for index: int in range(cues.size()):
		var cue: Dictionary = cues[index]
		var start: float = float(cue["start"])
		var end: float = float(cues[index + 1]["start"]) if index + 1 < cues.size() else duration
		if str(cue["kind"]) == "cupcat":
			appendSection(cue, start, 81.5, "cup")
			appendSection(cue, 81.5, end, "cat")
		elif str(cue["kind"]) == "points":
			appendSection(cue, start, 30.4, "beam")
			appendSection(cue, 30.4, 31.5, "ruler")
			appendSection(cue, 31.5, end, "plane")
		else:
			appendSection(cue, start, end, modeFor(str(cue["kind"]), index))

func appendSection(cue: Dictionary, start: float, end: float, style: String) -> void:
	sections.append({"id": cue["id"], "kind": cue["kind"], "start": start, "end": end, "style": style, "index": sections.size()})
	sectionStarts.append(start)

func inImageryPlaza(time: float) -> bool:
	for i: int in range(plazaStarts.size()):
		if time < plazaStarts[i]:
			return false
		if time <= plazaEnds[i]:
			return true
	return false

func imageryPlazaAt(time: float) -> Dictionary:
	for zone: Dictionary in IMAGERY_PLAZA_ZONES:
		if time >= float(zone["start"]) and time <= float(zone["end"]):
			return zone
	return {}

func routeFormIndexAt(time: float) -> int:
	if routeFormStarts.is_empty():
		return 0
	return clampi(routeFormStarts.bsearch(time, false) - 1, 0, ROUTE_FORM_TIMELINE.size() - 1)

func routeFormZoneAt(time: float) -> Dictionary:
	return ROUTE_FORM_TIMELINE[routeFormIndexAt(time)]

func routeFormModeAt(time: float) -> String:
	if routeFormModes.is_empty():
		return ROUTE_FORM_REGULAR
	return routeFormModes[routeFormIndexAt(time)]

func inFlushObstaclePlaza(time: float) -> bool:
	return routeFormModeAt(time) == ROUTE_FORM_FLUSH_PLAZA

func isNonRegularPlaza(time: float) -> bool:
	return routeFormModeAt(time) != ROUTE_FORM_REGULAR

func execIslandStageAt(time: float) -> int:
	if time < 147.80 or time > 158.95:
		return 0
	# Stage boundaries sit cleanly inside the E12_03 (150.486..150.615) and E12_08 (155.082..155.235) gaps
	if time < 150.56:
		return 1
	if time < 155.16:
		return 2
	return 3

func routeFormBoundaries() -> PackedFloat64Array:
	var cuts: PackedFloat64Array = []
	for rf: Dictionary in ROUTE_FORM_TIMELINE:
		var s: float = float(rf["start"])
		var e: float = float(rf["end"])
		if s > 0.0 and s < 220.0:
			cuts.append(s)
		if e > 0.0 and e < 220.0:
			cuts.append(e)
	return cuts

func fragmentSkirtDepthAt(time: float, segIdx: int, blockHash: float) -> float:
	var execStage: int = execIslandStageAt(time)
	if execStage > 0:
		return 0.45
	if time >= 162.72 and time <= 169.72:
		var tiers: Array[float] = [0.46, 0.88, 1.38]
		return tiers[segIdx % 3] + (blockHash - 0.5) * 0.16
	return skirtDepthAt(time)

func hasAsymmetricNegBalcony(time: float, segIdx: int, segLen: float) -> bool:
	var zone: Dictionary = routeFormZoneAt(time)
	var mode: String = str(zone["mode"])
	if mode != ROUTE_FORM_ASYMMETRIC and mode != ROUTE_FORM_FRAGMENTS:
		return false
	var tag: String = str(zone.get("styleTag", ""))
	if tag == "blueprint_slab":
		if segLen < 2.95:
			return false
		if segLen >= 4.4:
			return true
		return (segIdx % 5) in [0, 2]
	if tag == "sundial_slab":
		if segLen < 2.95:
			return false
		if segLen >= 4.2:
			return (segIdx % 4) != 1
		return (segIdx % 5) in [0, 2]
	if tag == "heart_slab":
		if segLen < 2.95:
			return false
		if segLen >= 4.4:
			return true
		return (segIdx % 5) in [0, 2]
	if tag == "void_monolith":
		if segLen < 2.85:
			return false
		if segLen >= 4.4:
			return true
		return (segIdx % 5) in [0, 2]
	return false

func flatBalconyEnvelope(u: float, spanM: float, startPadM: float, bevelInM: float, bevelOutM: float, endPadM: float, flushEndCorner: bool) -> float:
	var effSpan: float = maxf(spanM, 0.1)
	var s: float = clampf(u, 0.0, 1.0) * effSpan
	var sIn0: float = startPadM
	var sIn1: float = minf(effSpan, startPadM + bevelInM)
	if flushEndCorner:
		if s <= sIn0:
			return 0.0
		if s < sIn1:
			return (s - sIn0) / maxf(sIn1 - sIn0, 0.001)
		return 1.0
	var sOut1: float = maxf(sIn1 + 0.10, effSpan - endPadM)
	var sOut0: float = maxf(sIn1, sOut1 - bevelOutM)
	if s <= sIn0 or s >= sOut1:
		return 0.0
	if s < sIn1:
		return (s - sIn0) / maxf(sIn1 - sIn0, 0.001)
	if s <= sOut0:
		return 1.0
	return (sOut1 - s) / maxf(sOut1 - sOut0, 0.001)

func asymmetricNegSpec(tag: String, execStage: int, segIdx: int) -> Dictionary:
	if tag == "blueprint_slab":
		return {"startPad": 0.22, "bevelIn": 0.36, "bevelOut": 0.34, "endPad": 0.12, "flushEnd": (segIdx % 2 == 0), "ampMin": 1.28, "ampMax": 2.05}
	if tag == "sundial_slab":
		return {"startPad": 0.24, "bevelIn": 0.40, "bevelOut": 0.36, "endPad": 0.12, "flushEnd": (segIdx % 3 == 0), "ampMin": 1.35, "ampMax": 2.35}
	if tag == "heart_slab":
		return {"startPad": 0.22, "bevelIn": 0.40, "bevelOut": 0.36, "endPad": 0.12, "flushEnd": false, "ampMin": 1.28, "ampMax": 2.15}
	if tag == "void_monolith":
		return {"startPad": 0.22, "bevelIn": 0.32, "bevelOut": 0.32, "endPad": 0.12, "flushEnd": (segIdx % 2 == 0), "ampMin": 0.95, "ampMax": 1.80}
	return {}

func asymmetricSlabCutParams(time: float, segIdx: int, segLen: float, allowPosSide: bool = false, maxPosExt: float = 0.0) -> PackedFloat64Array:
	var uCuts: PackedFloat64Array = []
	var effLen: float = maxf(segLen, 0.1)
	var zone: Dictionary = routeFormZoneAt(time)
	var tag: String = str(zone.get("styleTag", ""))
	var execStage: int = execIslandStageAt(time)
	if hasAsymmetricNegBalcony(time, segIdx, segLen):
		var spec: Dictionary = asymmetricNegSpec(tag, execStage, segIdx)
		if not spec.is_empty():
			var sIn0: float = float(spec["startPad"])
			var sIn1: float = minf(effLen, sIn0 + float(spec["bevelIn"]))
			uCuts.append(clampf(sIn0 / effLen, 0.01, 0.99))
			uCuts.append(clampf(sIn1 / effLen, 0.01, 0.99))
			if not bool(spec["flushEnd"]):
				var sOut1: float = maxf(sIn1 + 0.10, effLen - float(spec["endPad"]))
				var sOut0: float = maxf(sIn1, sOut1 - float(spec["bevelOut"]))
				uCuts.append(clampf(sOut0 / effLen, 0.01, 0.99))
				uCuts.append(clampf(sOut1 / effLen, 0.01, 0.99))
	if allowPosSide and maxPosExt >= 0.55 and segLen >= 4.4 and tag != "exec_island":
		var posSpan: float = 0.42 * effLen
		if posSpan >= 1.65:
			var pIn0: float = 0.24
			var pIn1: float = pIn0 + 0.34
			var pOut1: float = maxf(pIn1 + 0.10, posSpan - 0.14)
			var pOut0: float = maxf(pIn1, pOut1 - 0.34)
			for pDist: float in [pIn0, pIn1, pOut0, pOut1]:
				uCuts.append(clampf(pDist / effLen, 0.01, 0.99))
	return uCuts

func asymmetricSlabProfile(time: float, segIdx: int, u: float, segLen: float, allowPosSide: bool = false, maxPosExt: float = 0.0) -> Vector2:
	var zone: Dictionary = routeFormZoneAt(time)
	var mode: String = str(zone["mode"])
	if mode != ROUTE_FORM_ASYMMETRIC and mode != ROUTE_FORM_FRAGMENTS:
		return Vector2.ZERO
	var tag: String = str(zone.get("styleTag", ""))
	if tag == "exec_island":
		return Vector2.ZERO
	var execStage: int = execIslandStageAt(time)

	var uc: float = clampf(u, 0.0, 1.0)
	var hA: float = fposmod(sin(float(segIdx) * 12.9898 + 4.1414) * 43758.5453, 1.0)
	var hB: float = fposmod(sin(float(segIdx) * 78.233 + 1.6180) * 43758.5453, 1.0)
	var negExtra: float = 0.0
	var posExtra: float = 0.0

	# Flat-topped trapezoidal / orthogonal architectural balconies (zero spiky triangles, breathing rhythm):
	# - Negative cross-flank (-Z on +X segments, -X on +Z segments) faces open void with >= 1.95m flat outer edge.
	# - Positive cross-flank ONLY appears on cleared long spans (u in [0..0.42]) when next segment breathes clean.
	if hasAsymmetricNegBalcony(time, segIdx, segLen):
		var spec: Dictionary = asymmetricNegSpec(tag, execStage, segIdx)
		if not spec.is_empty():
			var negAmp: float = lerpf(float(spec["ampMin"]), float(spec["ampMax"]), hA)
			var envNeg: float = flatBalconyEnvelope(
				uc,
				segLen,
				float(spec["startPad"]),
				float(spec["bevelIn"]),
				float(spec["bevelOut"]),
				float(spec["endPad"]),
				bool(spec["flushEnd"])
			)
			negExtra = negAmp * envNeg

	if allowPosSide and maxPosExt >= 0.55 and segLen >= 4.4 and tag != "exec_island" and uc <= 0.42:
		var posSpan: float = 0.42 * segLen
		if posSpan >= 1.65:
			var posMin: float = 1.00 if tag == "sundial_slab" else 0.85
			var posMax: float = 2.10 if tag == "sundial_slab" else (1.85 if tag != "void_monolith" else 1.55)
			var posAmp: float = minf(maxPosExt, lerpf(posMin, posMax, hB))
			var envPos: float = flatBalconyEnvelope(uc / 0.42, posSpan, 0.24, 0.34, 0.34, 0.14, false)
			posExtra = posAmp * envPos
	return Vector2(negExtra, posExtra)

func modeFor(kind: String, index: int) -> String:
	match kind:
		"power", "database", "current", "cpu":
			return "circuit"
		"protection", "shield", "unlock", "search", "question":
			return "shield"
		"objects", "cube":
			return "beam" if index in [6, 21, 48, 53] else "blocks"
		"loading", "memory", "recovery", "stable":
			return "memory"
		"circle", "gender", "feeling", "vibrations":
			return "disc"
		"sine":
			return "wave"
		"warning", "error", "announce":
			return "triangle"
		"timeline":
			return "ruler"
		"fastforward", "exit":
			return "arrow"
		"eggplant":
			return "leaf"
		"tomato":
			return "fruit"
		"angel", "crown":
			return "crown"
		"isolation", "trap", "spider":
			return "cell"
		"trash":
			return "bin"
		"access", "arguments", "code":
			return "beam" if index in [39, 40, 41, 63] else "keys"
		"heart":
			return "heart"
		"shutdown":
			return "beam" if index == 60 else "blocks"
	return "plane"

func sectionIndexAt(time: float) -> int:
	if sectionStarts.is_empty():
		return 0
	return clampi(sectionStarts.bsearch(time, false) - 1, 0, sections.size() - 1)

func sectionAt(time: float) -> Dictionary:
	return sections[sectionIndexAt(time)]

func chunkSeconds(time: float) -> float:
	match str(sectionAt(time)["style"]):
		"beam":
			return 1.6
		"memory", "keys":
			return 2.2
		"blocks", "circuit", "cell":
			return 2.6
		"ruler":
			return 2.0
	return 4.5

const WIDTH_TAPER_SECONDS: float = 0.45

const WIDTH_TIMELINE: Array[Dictionary] = [
	{"id": "intro_ch1_wide", "tier": "L1", "start": -5.0, "end": 14.05, "widthStart": 1.65, "widthEnd": 1.65},
	{"id": "ch1c_c1_drop", "tier": "L4", "start": 14.05, "end": 29.80, "widthStart": 1.18, "widthEnd": 1.18},
	{"id": "ch2a_blueprint", "tier": "L3", "start": 29.80, "end": 40.80, "widthStart": 1.45, "widthEnd": 1.45},
	{"id": "n1_limitations", "tier": "L5", "start": 40.80, "end": 44.10, "widthStart": 1.40, "widthEnd": 0.96},
	{"id": "zone_a_benchmark", "tier": "L3", "start": 44.10, "end": 57.35, "widthStart": 1.45, "widthEnd": 1.45},
	{"id": "ch3b_convergence", "tier": "L4", "start": 57.35, "end": 73.40, "widthStart": 1.16, "widthEnd": 1.16},
	{"id": "ch4a_garden_wide", "tier": "L1", "start": 73.40, "end": 85.20, "widthStart": 1.55, "widthEnd": 1.55},
	{"id": "ch4a_angel_trans", "tier": "L3", "start": 85.20, "end": 88.80, "widthStart": 1.55, "widthEnd": 1.45},
	{"id": "ch4b_sundial", "tier": "L3", "start": 88.80, "end": 103.50, "widthStart": 1.45, "widthEnd": 1.45},
	{"id": "ch5a_resonance", "tier": "L3", "start": 103.50, "end": 111.50, "widthStart": 1.45, "widthEnd": 1.45},
	{"id": "n2_isolation_narrow", "tier": "L5", "start": 111.50, "end": 125.50, "widthStart": 0.98, "widthEnd": 0.94},
	{"id": "ch5b_god_landing", "tier": "L3", "start": 125.50, "end": 131.30, "widthStart": 1.40, "widthEnd": 1.40},
	{"id": "ch6a_protocol", "tier": "L4", "start": 131.30, "end": 147.80, "widthStart": 1.15, "widthEnd": 1.15},
	{"id": "n3_exec_corridor", "tier": "L5", "start": 147.80, "end": 158.90, "widthStart": 1.37, "widthEnd": 1.35},
	{"id": "zone_b_benchmark", "tier": "L3", "start": 158.90, "end": 162.72, "widthStart": 1.55, "widthEnd": 1.55},
	{"id": "ch7a_void_bridge", "tier": "L4", "start": 162.72, "end": 173.40, "widthStart": 1.20, "widthEnd": 1.20},
	{"id": "n4_trapped_narrow", "tier": "L5", "start": 173.40, "end": 175.60, "widthStart": 0.94, "widthEnd": 0.92},
	{"id": "ch7b_purple_night", "tier": "L3", "start": 175.60, "end": 184.83, "widthStart": 1.42, "widthEnd": 1.42},
	{"id": "ch8a_love_plaza", "tier": "L3", "start": 184.83, "end": 193.22, "widthStart": 1.50, "widthEnd": 1.50},
	{"id": "ch8b_c5_shutdown", "tier": "L4", "start": 193.22, "end": 207.50, "widthStart": 1.12, "widthEnd": 1.12},
	{"id": "ch8b_pyramid_wide", "tier": "L1", "start": 207.50, "end": 225.00, "widthStart": 1.75, "widthEnd": 1.75},
]

const NARROW_DANGER_ZONES: Array[Dictionary] = [
	{"id": "N1", "start": 40.80, "end": 44.10, "fadeIn": 0.45, "fadeOut": 0.40},
	{"id": "N2", "start": 111.50, "end": 125.50, "fadeIn": 0.45, "fadeOut": 0.40},
	{"id": "N3", "start": 147.80, "end": 158.90, "fadeIn": 0.45, "fadeOut": 0.35},
	{"id": "N4", "start": 173.40, "end": 175.60, "fadeIn": 0.40, "fadeOut": 0.30},
]

func styleHalfWidth(style: String) -> float:
	match style:
		"beam":
			return 1.28
		"ruler", "cell", "bin", "triangle":
			return 1.32
		"arrow", "keys", "circuit", "memory", "blocks":
			return 1.35
	return 1.38

func widthZoneIndexAt(time: float) -> int:
	if widthStarts.is_empty():
		return 0
	return clampi(widthStarts.bsearch(time, false) - 1, 0, widthStarts.size() - 1)

func widthTierAt(time: float) -> String:
	return str(WIDTH_TIMELINE[widthZoneIndexAt(time)]["tier"])

func rawZoneWidthAtIndex(idx: int, time: float) -> float:
	var wStart: float = widthStartVals[idx]
	var wEnd: float = widthEndVals[idx]
	if is_equal_approx(wStart, wEnd):
		return wStart
	var zStart: float = widthStarts[idx]
	if idx == n3ZoneIndex:
		var rawSteps: float = clampf((time - zStart) / 0.92307692, 0.0, 11.0)
		var stepBase: float = floor(rawSteps)
		var stepFrac: float = smoothstep(0.0, 0.35, rawSteps - stepBase)
		var prog: float = clampf((stepBase + stepFrac) / 11.0, 0.0, 1.0)
		return lerpf(wStart, wEnd, prog)
	var u: float = clampf((time - zStart) / maxf(widthEnds[idx] - zStart, 0.001), 0.0, 1.0)
	return lerpf(wStart, wEnd, u)

func rawZoneWidthAt(zone: Dictionary, time: float) -> float:
	var zStart: float = float(zone["start"])
	var zEnd: float = float(zone["end"])
	var wStart: float = float(zone["widthStart"])
	var wEnd: float = float(zone["widthEnd"])
	if is_equal_approx(wStart, wEnd):
		return wStart
	if str(zone["id"]) == "n3_exec_corridor":
		var rawSteps: float = clampf((time - zStart) / 0.92307692, 0.0, 11.0)
		var stepBase: float = floor(rawSteps)
		var stepFrac: float = smoothstep(0.0, 0.35, rawSteps - stepBase)
		var prog: float = clampf((stepBase + stepFrac) / 11.0, 0.0, 1.0)
		return lerpf(wStart, wEnd, prog)
	var u: float = clampf((time - zStart) / maxf(zEnd - zStart, 0.001), 0.0, 1.0)
	return lerpf(wStart, wEnd, u)

func halfWidthAt(time: float) -> float:
	var idx: int = widthZoneIndexAt(time)
	var rawW: float = rawZoneWidthAtIndex(idx, time)
	var zStart: float = widthStarts[idx]
	if idx > 0 and time < zStart + WIDTH_TAPER_SECONDS:
		var prevEndW: float = widthEndVals[idx - 1]
		var taperU: float = clampf((time - zStart) / WIDTH_TAPER_SECONDS, 0.0, 1.0)
		return lerpf(prevEndW, rawW, taperU)
	return rawW

func narrowZoneWeight(time: float) -> float:
	var best: float = 0.0
	for zone: Dictionary in NARROW_DANGER_ZONES:
		var zStart: float = float(zone["start"])
		var zEnd: float = float(zone["end"])
		var fIn: float = float(zone["fadeIn"])
		var fOut: float = float(zone["fadeOut"])
		if time < zStart - 0.10 or time > zEnd + fOut:
			continue
		var wIn: float = smoothstep(zStart - 0.10, zStart + fIn, time)
		var wOut: float = 1.0 - smoothstep(zEnd - 0.10, zEnd + fOut, time)
		best = maxf(best, wIn * wOut)
	return best

func isNarrowDangerZone(time: float) -> bool:
	for zone: Dictionary in NARROW_DANGER_ZONES:
		if time >= float(zone["start"]) and time <= float(zone["end"]):
			return true
	return false

func skirtDepthAt(time: float) -> float:
	if inImageryPlaza(time):
		return 22.5
	match str(sectionAt(time)["style"]):
		"beam":
			return 15.0
		"ruler":
			return 16.5
		"arrow", "keys", "cell":
			return 18.5
		"blocks", "memory", "circuit":
			return 20.5
	return 22.0

func depthAt(time: float) -> float:
	return skirtDepthAt(time)

func colorAt(time: float, base: Color) -> Color:
	var style: String = str(sectionAt(time)["style"])
	match style:
		"beam":
			return base.lightened(0.05)
		"ruler", "arrow":
			return base.lightened(0.02)
		"cell", "bin", "triangle":
			return base.darkened(0.04)
	return base

func hasScenicTerrace(style: String) -> bool:
	return style in ["disc", "wave", "shield", "leaf", "fruit", "cup", "cat", "crown", "heart"]

func scenicTerraceRadius(style: String) -> float:
	match style:
		"heart":
			return 5.4
		"disc", "crown", "cup", "cat":
			return 4.8
		"leaf", "fruit":
			return 4.5
		"wave", "shield":
			return 4.2
	return 4.0

func routeSamples(level: Node3D, start: float, end: float) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for time: float in [start, end]:
		var point: Vector3 = level.routePosition(time)
		result.append(Vector2(point.x, point.z))
	for time: float in level.turns:
		if time > start and time < end:
			var point: Vector3 = level.routePosition(time)
			result.append(Vector2(point.x, point.z))
	return result

func ellipse(width: float, length: float, count: int = 44) -> PackedVector2Array:
	var result: PackedVector2Array = []
	for index: int in range(count):
		var angle: float = TAU * float(index) / float(count)
		result.append(Vector2(cos(angle) * width, sin(angle) * length))
	return result

func chamferedTerrace(width: float, length: float, bevelRatio: float = 0.26) -> PackedVector2Array:
	var bevelX: float = minf(width * 0.45, minf(width, length) * bevelRatio + 0.35)
	var bevelY: float = minf(length * 0.45, minf(width, length) * bevelRatio + 0.35)
	return PackedVector2Array([
		Vector2(-width + bevelX, -length),
		Vector2(width - bevelX, -length),
		Vector2(width, -length + bevelY),
		Vector2(width, length - bevelY),
		Vector2(width - bevelX, length),
		Vector2(-width + bevelX, length),
		Vector2(-width, length - bevelY),
		Vector2(-width, -length + bevelY),
	])

func steppedCitadel(width: float, length: float) -> PackedVector2Array:
	var insetX: float = width * 0.16
	var shoulderY: float = length * 0.62
	var endBevel: float = minf(0.85, width * 0.22)
	return PackedVector2Array([
		Vector2(-width + insetX + endBevel, -length),
		Vector2(width - insetX - endBevel, -length),
		Vector2(width - insetX, -length + endBevel),
		Vector2(width - insetX, -shoulderY),
		Vector2(width, -shoulderY + insetX * 0.65),
		Vector2(width, shoulderY - insetX * 0.65),
		Vector2(width - insetX, shoulderY),
		Vector2(width - insetX, length - endBevel),
		Vector2(width - insetX - endBevel, length),
		Vector2(-width + insetX + endBevel, length),
		Vector2(-width + insetX, length - endBevel),
		Vector2(-width + insetX, shoulderY),
		Vector2(-width, shoulderY - insetX * 0.65),
		Vector2(-width, -shoulderY + insetX * 0.65),
		Vector2(-width + insetX, -shoulderY),
		Vector2(-width + insetX, -length + endBevel),
	])

func localShape(style: String, width: float, length: float) -> PackedVector2Array:
	match style:
		"disc", "fruit", "disc_compass", "restore_dial":
			return ellipse(maxf(width, length * 0.72), length * 1.04, 44)
		"leaf":
			var result: PackedVector2Array = []
			for index: int in range(40):
				var angle: float = TAU * float(index) / 40.0
				result.append(Vector2(cos(angle) * width * (1.0 + 0.16 * sin(angle)), sin(angle) * length * 1.04))
			return result
		"triangle", "shield":
			return PackedVector2Array([
				Vector2(-width * 0.88, -length),
				Vector2(width * 0.88, -length),
				Vector2(width, -length * 0.35),
				Vector2(width * 0.84, length * 0.38),
				Vector2(0.0, length * 1.06),
				Vector2(-width * 0.84, length * 0.38),
				Vector2(-width, -length * 0.35),
			])
		"cat", "cup", "bin", "crown", "circuit_courtyard", "garden_terrace":
			return steppedCitadel(width, length)
		"clock_terrace":
			return chamferedTerrace(width, length, 0.32)
		"isolation_grid":
			return chamferedTerrace(width, length, 0.14)
		"heart":
			var result: PackedVector2Array = []
			var scaleX: float = maxf(width * 1.06, length * 0.82)
			var scaleY: float = length * 1.08
			for index: int in range(56):
				var angle: float = TAU * float(index) / 56.0
				var x: float = pow(sin(angle), 3.0)
				var y: float = (13.0 * cos(angle) - 5.0 * cos(2.0 * angle) - 2.0 * cos(3.0 * angle) - cos(4.0 * angle) + 2.5) / 14.5
				result.append(Vector2(x * scaleX, y * scaleY))
			return result
		"heart_plaza":
			var result: PackedVector2Array = []
			var scaleX: float = maxf(width * 1.24, length * 1.02)
			for index: int in range(64):
				var angle: float = TAU * float(index) / 64.0
				var x: float = pow(sin(angle), 3.0)
				var rawY: float = (13.0 * cos(angle) - 5.0 * cos(2.0 * angle) - 2.0 * cos(3.0 * angle) - cos(4.0 * angle) + 2.5) / 14.5
				var normY: float = (rawY + 1.0) / 1.5172414
				var mappedY: float = lerpf(-1.16, 1.12, normY) * length
				result.append(Vector2(x * scaleX, mappedY))
			return result
		"wave":
			var result: PackedVector2Array = []
			for side: int in [-1, 1]:
				for index: int in range(21):
					var progress: float = float(index if side < 0 else 20 - index) / 20.0
					var y: float = lerpf(-length, length, progress)
					var swell: float = sin(progress * PI) * 1.05
					result.append(Vector2(float(side) * (width + swell), y))
			return result
	return chamferedTerrace(width, length, 0.26)

func buildSpanPolygon(level: Node3D, pStart: float, pEnd: float, style: String, radius: float, alongPad: float = 0.45) -> PackedVector2Array:
	var samples: Array[Vector2] = routeSamples(level, pStart, pEnd)
	var from: Vector3 = level.routePosition(pStart)
	var to: Vector3 = level.routePosition(pEnd)
	var center: Vector2 = Vector2((from.x + to.x) * 0.5, (from.z + to.z) * 0.5)
	var length: float = maxf(2.6, Vector2(to.x - from.x, to.z - from.z).dot(ALONG) * 0.50 + alongPad)
	var minAcross: float = 0.0
	var maxAcross: float = 0.0
	for point: Vector2 in samples:
		var x: float = (point - center).dot(ACROSS)
		minAcross = minf(minAcross, x)
		maxAcross = maxf(maxAcross, x)
	center += ACROSS * (minAcross + maxAcross) * 0.5
	var width: float = (maxAcross - minAcross) * 0.5 + radius
	var feature: PackedVector2Array = []
	for point: Vector2 in localShape(style, width, length):
		feature.append(center + ACROSS * point.x + ALONG * point.y)
	return feature

func routeHull(samples: Array[Vector2], radius: float) -> PackedVector2Array:
	var vertices: PackedVector2Array = []
	for point: Vector2 in samples:
		for index: int in range(12):
			var angle: float = float(index) * TAU / 12.0
			vertices.append(point + Vector2(cos(angle), sin(angle)) * radius)
	var hull: PackedVector2Array = Geometry2D.convex_hull(vertices)
	if hull.size() > 1 and hull[0].is_equal_approx(hull[-1]):
		hull.remove_at(hull.size() - 1)
	return hull

func imageryPlazaSpecs(level: Node3D) -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	for zone: Dictionary in IMAGERY_PLAZA_ZONES:
		var zStart: float = float(zone["start"])
		var zEnd: float = float(zone["end"])
		var style: String = str(zone["style"])
		var radius: float = float(zone["radius"])
		var zoneId: String = str(zone["id"])
		var isTieredGarden: bool = (zoneId == "P3" or zoneId == "P3B")
		var alongPad: float = 0.45 if isTieredGarden else 1.95
		var coreMarginSec: float = 0.04 if isTieredGarden else 0.30
		var coreHullRadius: float = 2.85 if zoneId == "P3B" else (2.05 if isTieredGarden else 2.65)
		var poly: PackedVector2Array = buildSpanPolygon(level, zStart, zEnd, style, radius, alongPad)
		var coreSamples: Array[Vector2] = routeSamples(level, maxf(0.0, zStart - coreMarginSec), zEnd + coreMarginSec)
		var coreHull: PackedVector2Array = routeHull(coreSamples, coreHullRadius)
		var merged: Array[PackedVector2Array] = Geometry2D.merge_polygons(poly, coreHull)
		var finalPoly: PackedVector2Array = poly
		for candidate: PackedVector2Array in merged:
			if not Geometry2D.is_polygon_clockwise(candidate) and candidate.size() >= 3:
				finalPoly = candidate
				break
		if finalPoly.size() >= 3:
			specs.append({
				"id": str(zone["id"]),
				"style": style,
				"start": zStart,
				"end": zEnd,
				"radius": radius,
				"outline": finalPoly,
			})
	return specs

func phrasePolygon(level: Node3D, section: Dictionary, subPhrase: int, totalSubPhrases: int) -> PackedVector2Array:
	var secStart: float = float(section["start"])
	var secEnd: float = float(section["end"])
	var pStart: float = lerpf(secStart, secEnd, float(subPhrase) / float(totalSubPhrases))
	var pEnd: float = lerpf(secStart, secEnd, float(subPhrase + 1) / float(totalSubPhrases))
	var cacheKey: String = "%d:%d:%d" % [int(section["index"]), subPhrase, totalSubPhrases]
	if phraseCache.has(cacheKey):
		return phraseCache[cacheKey]
	var style: String = str(section["style"])
	var radius: float = scenicTerraceRadius(style)
	var feature: PackedVector2Array = buildSpanPolygon(level, pStart, pEnd, style, radius, 0.20)
	phraseCache[cacheKey] = feature
	return feature

func scenicTerraceSpecs(level: Node3D) -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	for section: Dictionary in sections:
		var style: String = str(section["style"])
		if not hasScenicTerrace(style):
			continue
		var secStart: float = float(section["start"])
		var secEnd: float = float(section["end"])
		var secSpan: float = maxf(0.01, secEnd - secStart)
		var maxPhraseSec: float = 9.5 if style in ["heart", "disc", "crown"] else 7.5
		var subCount: int = maxi(1, ceili(secSpan / maxPhraseSec))
		for subIdx: int in range(subCount):
			var pStart: float = lerpf(secStart, secEnd, float(subIdx) / float(subCount))
			var pEnd: float = lerpf(secStart, secEnd, float(subIdx + 1) / float(subCount))
			var mid: float = (pStart + pEnd) * 0.5
			if inImageryPlaza(mid) or inImageryPlaza(pStart + 0.4) or inImageryPlaza(pEnd - 0.4):
				continue
			if level.has_method("inGap") and (bool(level.call("inGap", mid)) or bool(level.call("inGap", pStart + 0.3)) or bool(level.call("inGap", pEnd - 0.3))):
				continue
			if level.has_method("getAirborneEvents"):
				var overlapsAirborne: bool = false
				for evVar: Variant in level.call("getAirborneEvents") as Array:
					if evVar is Dictionary:
						var evD: Dictionary = evVar as Dictionary
						if pEnd >= float(evD["start"]) - 0.35 and pStart <= float(evD["end"]) + 0.35:
							overlapsAirborne = true
							break
				if overlapsAirborne:
					continue
			var poly: PackedVector2Array = phrasePolygon(level, section, subIdx, subCount)
			if poly.size() >= 3:
				specs.append({"style": style, "start": pStart, "end": pEnd, "outline": poly})
	return specs

func outlines(level: Node3D, start: float, end: float) -> Array[PackedVector2Array]:
	var a: Vector3 = level.routePosition(start)
	var b: Vector3 = level.routePosition(end)
	var hw: float = halfWidthAt((start + end) * 0.5)
	var minX: float = minf(a.x, b.x) - hw
	var maxX: float = maxf(a.x, b.x) + hw
	var minZ: float = minf(a.z, b.z) - hw
	var maxZ: float = maxf(a.z, b.z) + hw
	return [PackedVector2Array([Vector2(minX, minZ), Vector2(minX, maxZ), Vector2(maxX, maxZ), Vector2(maxX, minZ)])]
