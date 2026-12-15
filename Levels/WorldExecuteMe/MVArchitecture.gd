extends Node3D

const ANCHORS: Array[float] = [3.0, 12.0, 21.0, 29.0, 38.0, 45.0, 54.0, 63.0, 71.0, 79.0, 89.0, 98.0, 108.0, 117.0, 126.0, 136.0, 145.0, 154.0, 163.0, 172.0, 181.0, 189.0, 199.0]
const MEANINGS: Array[String] = [
	"Viaduct power colonnades and busbar trusses feeding the simulation",
	"Armillary orbital rings and descriptive-geometry coordinate spires",
	"Twin suspension signal aqueducts converging into one channel",
	"Botanical conservatory lattice pavilions framing living objects",
	"Deconstructed monolith cages and severed bridge cantilevers",
	"Cathedral of execution spire blades and crimson buttresses",
	"Horological escapement wheels and concentric recovery dials",
	"Converging catenary rib vaults framing the final threshold"
]
const BEAT_SECONDS: float = 0.46153846
const HALF_BAR_SECONDS: float = 0.92307692
const BAR_SECONDS: float = 1.84615384
const BEAT_OFFSET: float = 0.213

var groups: Array[Node3D] = []
var level: Node3D
var cube: BoxMesh
var batches: Dictionary = {}
var kineticTransforms: Array[Transform3D] = []
var kineticColors: Array[Color] = []
var instanceCount: int = 0
var batchCount: int = 0
var materials: Array[StandardMaterial3D] = []
var _accentPalette: Array[Color] = []
var _bodyPalette: Array[Color] = []
var _trimPalette: Array[Color] = []
var _nextAnchorIdx: int = 0
var _buildDone: bool = false

func beginBuild(ownerLevel: Node3D, syncAnchors: int = 3) -> void:
	level = ownerLevel
	name = "MVArchitecture"
	cube = BoxMesh.new()
	cube.size = Vector3.ONE
	_accentPalette = [
		Color("54d9d5"),
		Color("f2bf74"),
		Color("7ec8f8"),
		Color("d47963"),
		Color("e29b57"),
		Color("e32643"),
		Color("d49a59"),
		Color("efb581")
	]
	_bodyPalette = [
		Color("294360"),
		Color("325577"),
		Color("30466f"),
		Color("799674"),
		Color("434061"),
		Color("4f263b"),
		Color("53647f"),
		Color("483259")
	]
	_trimPalette = [
		Color("c79465"),
		Color("78bcce"),
		Color("9f91da"),
		Color("326456"),
		Color("8985ae"),
		Color("9c4a66"),
		Color("93b0b9"),
		Color("dd8194")
	]
	_nextAnchorIdx = 0
	_buildDone = false
	var target: int = mini(syncAnchors, ANCHORS.size())
	while _nextAnchorIdx < target:
		_buildAnchorAt(_nextAnchorIdx)
		_nextAnchorIdx += 1
	if _nextAnchorIdx >= ANCHORS.size():
		_buildDone = true
	updateWorld(0.0, level.routePosition(0.0), 0.0)

func _buildAnchorAt(index: int) -> void:
	var time: float = ANCHORS[index]
	var group: Node3D = Node3D.new()
	var chapter: int = phaseAt(time)
	group.name = "StageFoundation%02d" % index
	group.position = level.routePosition(time) - Vector3.UP * 6.2
	var direction: Vector3 = level.routePosition(minf(time + 2.0, level.duration)) - level.routePosition(maxf(time - 2.0, 0.0))
	direction.y = 0.0
	group.rotation.y = atan2(direction.x, direction.z)
	group.set_meta("time", time)
	group.set_meta("basePosition", group.position)
	group.set_meta("chapter", chapter)
	group.set_meta("meaning", MEANINGS[chapter])
	group.set_meta("activeState", true)
	add_child(group)
	batches.clear()
	kineticTransforms.clear()
	kineticColors.clear()
	var accent: Color = _accentPalette[chapter]
	var body: Color = _bodyPalette[chapter]
	var trim: Color = _trimPalette[chapter]
	match chapter:
		0: buildCircuit(body, trim, accent, index)
		1: buildCoordinates(body, trim, accent, index)
		2: buildChannels(body, trim, accent, index)
		3: buildChamber(body, trim, accent, index)
		4: buildCells(body, trim, accent, index)
		5: buildProcessor(body, trim, accent, index)
		6: buildRestore(body, trim, accent, index)
		7: buildConvergence(body, trim, accent, time, group)
	flush(group, accent)
	buildKineticAssembly(group, chapter, body, trim, accent, time, index)
	groups.append(group)

func stepBuild(budgetUsec: int = 6000) -> bool:
	if _buildDone:
		return true
	var startUsec: int = Time.get_ticks_usec()
	while _nextAnchorIdx < ANCHORS.size():
		_buildAnchorAt(_nextAnchorIdx)
		_nextAnchorIdx += 1
		if budgetUsec > 0 and (Time.get_ticks_usec() - startUsec) >= budgetUsec:
			break
	if _nextAnchorIdx >= ANCHORS.size():
		_buildDone = true
	var curT: float = float(level.get("songTime")) if is_instance_valid(level) else 0.0
	updateWorld(curT, level.routePosition(curT), 0.0)
	return _buildDone

func build(ownerLevel: Node3D) -> void:
	beginBuild(ownerLevel, ANCHORS.size())

func phaseAt(time: float) -> int:
	var starts: Array[float] = [0.0, 24.213, 48.213, 75.1, 103.6, 131.3, 161.75, 184.9]
	for index: int in range(starts.size() - 1, -1, -1):
		if time >= starts[index]:
			return index
	return 0

func box(position: Vector3, size: Vector3, color: Color, glow: bool = false, frame: Basis = Basis.IDENTITY) -> void:
	var key: String = "light" if glow else "solid"
	if not batches.has(key):
		batches[key] = {"transforms": [], "colors": []}
	var batch: Dictionary = batches[key]
	batch["transforms"].append(Transform3D(frame * Basis.from_scale(size), position))
	batch["colors"].append(color)
	instanceCount += 1

func beam(from: Vector3, to: Vector3, width: float, color: Color, glow: bool = false) -> void:
	var direction: Vector3 = to - from
	var length: float = direction.length()
	if length < 0.001:
		return
	var up: Vector3 = Vector3.RIGHT if absf(direction.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP
	box((from + to) * 0.5, Vector3(width, width, length), color, glow, Basis.looking_at(direction, up))

func arc(center: Vector3, radius: Vector2, start: float, end: float, width: float, color: Color, vertical: bool = false, glow: bool = false, tilt: Basis = Basis.IDENTITY) -> void:
	var count: int = maxi(6, ceili(absf(end - start) * 8.0))
	for index: int in range(count):
		var a: float = lerpf(start, end, float(index) / float(count))
		var b: float = lerpf(start, end, float(index + 1) / float(count))
		var localA: Vector3 = Vector3(cos(a) * radius.x, sin(a) * radius.y if vertical else 0.0, 0.0 if vertical else sin(a) * radius.y)
		var localB: Vector3 = Vector3(cos(b) * radius.x, sin(b) * radius.y if vertical else 0.0, 0.0 if vertical else sin(b) * radius.y)
		beam(center + tilt * localA, center + tilt * localB, width, color, glow)

func buildCircuit(body: Color, trim: Color, accent: Color, variant: int) -> void:
	var reverseWindow: bool = variant == 2
	for side: float in [-1.0, 1.0]:
		var baseX: float = side * (16.4 if reverseWindow else 14.4)
		for bay: int in range(4):
			var z: float = -12.0 + float(bay) * 8.0
			var towerHeight: float = (2.2 + float(bay % 2) * 0.9) if reverseWindow else (5.5 + float((bay + variant + int(side > 0.0)) % 3) * 2.2)
			var cap: Vector3 = Vector3(baseX, towerHeight - 0.9, z)
			var shoulder: float = towerHeight - 2.1
			box(Vector3(baseX, shoulder * 0.5 - 10.0, z), Vector3(3.6, shoulder + 20.0, 3.9), body)
			box(cap - Vector3.UP * 0.75, Vector3(2.6, 1.5, 2.8), body.lightened(0.13))
			box(cap - Vector3.UP * 1.18, Vector3(3.72, 0.16, 4.02), trim)
			box(cap, Vector3(2.18, 0.38, 2.36), trim.darkened(0.22))
			box(cap + Vector3.UP * 0.38, Vector3(1.25, 0.50, 1.42), body.darkened(0.3))
			box(cap + Vector3.UP * 0.68, Vector3(1.02, 0.14, 1.19), accent, true)
			for flank: float in [-1.0, 1.0]:
				box(cap + Vector3(flank * 1.36, -6.8, -1.96), Vector3(0.48, 11.1, 0.28), body.lightened(0.07))
			box(cap + Vector3(0.0, -4.25, -1.96), Vector3(0.72, 5.9, 0.20), body.darkened(0.45))
			box(cap + Vector3(0.0, -3.60, -2.09), Vector3(0.22, 3.95, 0.09), accent, true)
			box(cap + Vector3(-1.86 * side, -4.85, 0.0), Vector3(0.18, 6.5, 1.72), body.darkened(0.42))
			box(cap + Vector3(-1.97 * side, -3.16, 0.0), Vector3(0.08, 2.60, 0.38), trim)
			var feedOuterY: float = -7.8 if reverseWindow else -1.8
			var feedCenterY: float = -10.8 if reverseWindow else -5.4
			var feed: Vector3 = Vector3(0.0, feedCenterY, z)
			beam(Vector3(baseX, feedOuterY, z), feed, 0.42, body.lightened(0.06))
			if not reverseWindow and (bay + variant) % 2 == int(side > 0.0):
				beam(Vector3(baseX, -1.5, z), feed + Vector3.UP * 0.3, 0.12, accent, true)
				beam(feed + Vector3.UP * 0.3, feed + Vector3(0.0, 0.3, 7.0), 0.12, accent, true)
			if bay < 3:
				beam(Vector3(baseX, 0.9 if reverseWindow else 1.8, z), Vector3(baseX, 0.9 if reverseWindow else 1.8, z + 8.0), 0.24, trim)
				beam(Vector3(baseX - side * 0.7, 1.25 if reverseWindow else 2.15, z), Vector3(baseX - side * 0.7, 1.25 if reverseWindow else 2.15, z + 8.0), 0.11, accent, true)
		if not reverseWindow:
			for bay: int in range(5):
				var cx: float = side * (22.2 + float(bay % 2) * 4.0)
				var cz: float = float(bay - 2) * 12.0 + 4.0 * side
				var cy: float = -3.0 + float((bay * 2 + variant + int(side > 0.0)) % 5) * 2.5
				box(Vector3(cx, cy - 14.0, cz), Vector3(6.8, 28.0, 8.4), body.darkened(0.34))
				box(Vector3(cx, cy + 0.6, cz), Vector3(5.2, 1.2, 6.8), body.darkened(0.18))
				box(Vector3(cx - side * 1.9, cy + 1.26, cz), Vector3(0.32, 0.13, 5.6), trim)
	var arcY: float = -10.6 if reverseWindow else -5.8
	var tieY: float = -10.2 if reverseWindow else -5.2
	for z: float in [-8.0, 8.0]:
		arc(Vector3(0.0, arcY, z), Vector2(16.4 if reverseWindow else 14.4, 4.2), PI, TAU, 0.48, body, true)
		beam(Vector3(-13.8, tieY, z), Vector3(13.8, tieY, z), 0.12, accent, true)

func buildCoordinates(body: Color, trim: Color, accent: Color, variant: int) -> void:
	var tiltA: Basis = Basis(Vector3.FORWARD, deg_to_rad(18.0 if variant % 2 == 0 else -18.0))
	var tiltB: Basis = Basis(Vector3.RIGHT, deg_to_rad(14.0))
	arc(Vector3(0.0, -1.6, 0.0), Vector2(19.5, 19.5), 0.08, TAU - 0.08, 0.62, trim, false, false, tiltA)
	arc(Vector3(0.0, -1.4, 0.0), Vector2(16.2, 16.2), 0.0, TAU, 0.48, body.lightened(0.04), false, false, tiltB)
	arc(Vector3(0.0, -1.35, 0.0), Vector2(16.8, 16.8), float(variant) * 0.7, float(variant) * 0.7 + PI * 0.85, 0.11, accent, false, true, tiltB)
	for tick: int in range(16):
		var angle: float = float(tick) * TAU / 16.0
		var inner: Vector3 = tiltA * Vector3(cos(angle) * 18.6, 0.0, sin(angle) * 18.6)
		var outer: Vector3 = tiltA * Vector3(cos(angle) * (20.4 if tick % 4 == 0 else 19.7), 0.0, sin(angle) * (20.4 if tick % 4 == 0 else 19.7))
		beam(Vector3(0.0, -1.6, 0.0) + inner, Vector3(0.0, -1.6, 0.0) + outer, 0.12 if tick % 4 == 0 else 0.07, accent if tick % 4 == 0 else trim, tick % 4 == 0)
	for side: float in [-1.0, 1.0]:
		var x: float = side * (21.0 if variant == 4 else 16.5)
		var pedestal: Vector3 = Vector3(x, 1.95, 0.0)
		var orient: Basis = Basis(Vector3.UP, PI * 0.25)
		box(pedestal - Vector3.UP * 11.2, Vector3(4.2, 21.6, 4.2), body, false, orient)
		box(pedestal - Vector3.UP * 0.28, Vector3(4.5, 0.24, 4.5), trim, false, orient)
		box(pedestal + Vector3.UP * 0.36, Vector3(3.65, 1.05, 3.65), body.lightened(0.09), false, orient)
		box(pedestal + Vector3.UP * 1.05, Vector3(2.1, 0.35, 2.1), accent, false, orient)
		beam(pedestal, Vector3(x, 7.2, 0.0), 0.62, body.lightened(0.18))
		arc(pedestal + Vector3.UP * 5.45, Vector2(3.1, 3.1), 0.0, TAU, 0.26, trim, true, false, Basis(Vector3.UP, -side * 0.45))
		arc(pedestal + Vector3.UP * 5.45, Vector2(2.65, 2.65), 0.0, TAU, 0.16, accent, false, true, Basis(Vector3.RIGHT, side * 0.26))
		beam(Vector3(x, -2.4, 0.0), Vector3(0.0, -5.8, 0.0), 0.34, body)
		beam(Vector3(x - 3.2, 2.4, 0.0), Vector3(x + 3.2, 2.4, 0.0), 0.12, trim)
		beam(Vector3(x, 2.4, -3.2), Vector3(x, 2.4, 3.2), 0.12, trim)
		box(Vector3(x, 7.4, 0.0), Vector3.ONE * 1.24, accent, true, Basis(Vector3.UP, PI * 0.25) * Basis(Vector3.RIGHT, PI * 0.25))

func buildChannels(body: Color, trim: Color, accent: Color, variant: int) -> void:
	for side: float in [-1.0, 1.0]:
		var strandColor: Color = accent if side < 0.0 else trim
		var count: int = 12
		for index: int in range(count):
			var p0: float = float(index) / float(count)
			var p1: float = float(index + 1) / float(count)
			var z0: float = lerpf(-16.0, 16.0, p0)
			var z1: float = lerpf(-16.0, 16.0, p1)
			var x0: float = side * (15.5 - 4.2 * sin(p0 * PI))
			var x1: float = side * (15.5 - 4.2 * sin(p1 * PI))
			var archY0: float = -1.2 + sin(p0 * PI) * (5.2 + float(variant % 2) * 1.2)
			var archY1: float = -1.2 + sin(p1 * PI) * (5.2 + float(variant % 2) * 1.2)
			beam(Vector3(x0, archY0, z0), Vector3(x1, archY1, z1), 0.88, body.lightened(0.12))
			beam(Vector3(x0, archY0 + 0.53, z0), Vector3(x1, archY1 + 0.53, z1), 0.17, strandColor, true)
			beam(Vector3(x0, -3.2, z0), Vector3(x1, -3.2, z1), 0.78, body)
			if index % 2 == 0:
				beam(Vector3(x0, -3.2, z0), Vector3(x0, archY0, z0), 0.10, trim)
		for z: float in [-14.0, 0.0, 14.0]:
			var pierX: float = side * (15.5 if absf(z) > 1.0 else 11.3)
			box(Vector3(pierX, -11.5, z), Vector3(3.8, 17.6, 4.4), body)
			box(Vector3(pierX, -2.54, z), Vector3(4.1, 0.26, 4.68), trim)
			box(Vector3(pierX, -2.1, z), Vector3(2.6, 0.66, 3.2), body.lightened(0.14))
			beam(Vector3(pierX, -3.2, z), Vector3(0.0, -6.2, z), 0.45, body.lightened(0.08))
		if variant >= 7:
			for subZ: float in [-9.5, 9.5]:
				var towerX: float = side * 19.2
				var towerTop: float = 8.2 if side < 0.0 else 6.8
				var wing: Basis = Basis(Vector3.FORWARD, side * 0.18)
				box(Vector3(towerX - side * 1.5, -4.0, subZ), Vector3(3.0, 21.0, 3.7), body, false, wing)
				box(Vector3(towerX - side * 1.5, -4.0, subZ - 1.86), Vector3(1.0, 20.0, 0.24), trim, false, wing)
				box(Vector3(towerX + side * 0.64, towerTop - 2.8, subZ), Vector3(1.38, 5.6, 2.1), strandColor, false, wing)

func buildChamber(body: Color, trim: Color, accent: Color, variant: int) -> void:
	for side: float in [-1.0, 1.0]:
		var center: Vector3 = Vector3(side * (23.5 if variant == 11 else 18.5), 0.1, side * float((variant % 2) * 2 - 1) * 4.2)
		arc(center, Vector2(7.6, 10.6), 0.0, TAU, 0.55, body)
		arc(center + Vector3.UP * 0.42, Vector2(7.6, 10.6), 0.0, TAU, 0.12, accent, false, true)
		box(center - Vector3.UP * 9.5, Vector3(6.6, 18.4, 9.4), body.darkened(0.19))
		for strip: int in range(-6, 7):
			var span: float = sqrt(1.0 - pow(float(strip) / 6.5, 2.0))
			var dy: float = float(absi(strip) % 2) * 0.05
			box(center + Vector3(0.0, -0.6 - dy, float(strip) * 1.6), Vector3(14.72 * span, 1.12, 1.6), body.lightened(0.2), false)
		for petal: int in range(12):
			var a: float = float(petal) * TAU / 12.0
			var b: Basis = Basis(Vector3.UP, -a)
			var spur: Vector3 = center + Vector3(cos(a) * 6.85, 0.15, sin(a) * 9.65)
			box(spur, Vector3(1.32, 0.88, 2.75), body.darkened(0.12), false, b)
			if petal % 2 == 0:
				box(spur + Vector3.UP * 0.75, Vector3(0.78, 0.95, 1.45), accent, false, b)
		for leaf: int in range(7):
			var a: float = TAU * float(leaf) / 7.0
			var b: Basis = Basis(Vector3.UP, a) * Basis(Vector3.FORWARD, -0.53)
			box(center + Vector3(cos(a) * 1.6, 1.35, -sin(a) * 1.6), Vector3(4.45, 0.54, 1.68), accent.lightened(float(leaf % 2) * 0.16), false, b)
		box(center + Vector3.UP * 2.25, Vector3.ONE * 1.65, Color("e9b260"), false, Basis(Vector3.UP, 0.54) * Basis(Vector3.RIGHT, 0.45))
		for rib: int in range(6):
			var angle: float = float(rib) * TAU / 6.0
			var foot: Vector3 = center + Vector3(cos(angle) * 7.4, 0.0, sin(angle) * 10.4)
			var shoulder: Vector3 = center + Vector3(cos(angle) * 5.2, 5.4, sin(angle) * 7.2)
			var crown: Vector3 = center + Vector3(0.0, 8.6, 0.0)
			var knee: Vector3 = center + Vector3(cos(angle) * 6.95, 3.1, sin(angle) * 9.8)
			var arch: Vector3 = center + Vector3(cos(angle) * 3.0, 7.65, sin(angle) * 4.1)
			beam(foot, knee, 0.26, body)
			beam(knee, shoulder, 0.24, body)
			beam(shoulder, arch, 0.20, trim)
			beam(arch, crown, 0.16, trim)
			box(foot + Vector3.UP * 0.3, Vector3(0.75, 0.6, 0.75), body.darkened(0.08))
		arc(center + Vector3.UP * 5.4, Vector2(5.2, 7.2), 0.0, TAU, 0.14, trim)
		box(center + Vector3.UP * 8.7, Vector3(1.15, 0.53, 1.15), accent, true, Basis(Vector3.UP, PI * 0.25))
		beam(center - Vector3.UP * 1.2, Vector3(0.0, -5.2, center.z), 0.38, trim)

func buildCells(body: Color, trim: Color, accent: Color, variant: int) -> void:
	for side: float in [-1.0, 1.0]:
		for index: int in range(3):
			var z: float = -12.0 + float(index) * 12.0
			var x: float = side * (13.8 + float((index + variant) % 2) * 2.6)
			var y: float = -1.6 + float((index + int(side > 0.0)) % 3) * 1.9
			var w: float = 2.6
			var h: float = 5.6
			box(Vector3(x, y - 9.2, z), Vector3(3.75, 18.0, 3.75), body.darkened(0.16))
			var p: Vector3 = Vector3(x, y, z)
			var paneH: float = 1.25 + 1.55 * float((index + variant + int(side > 0.0)) % 3)
			box(p - Vector3.UP * 0.64, Vector3(w * 1.95, 1.08, w * 1.95), body.lightened(0.12))
			box(p - Vector3.UP * 1.28, Vector3(w * 1.68, 0.24, w * 1.68), trim)
			box(p + Vector3(side * 2.44, 2.9, 0.0), Vector3(0.34, 5.4, 4.95), body)
			box(p + Vector3(0.0, paneH * 0.5, 2.46), Vector3(4.94, paneH, 0.3), body.lightened(0.07))
			box(p + Vector3(0.0, paneH, 2.46), Vector3(4.94, 0.16, 0.36), accent)
			box(p + Vector3(side * 1.55, 5.58, 0.0), Vector3(2.1, 0.36, 5.25), body)
			box(p + Vector3(side * 1.55, 5.79, 0.0), Vector3(0.52, 0.08, 3.75), trim)
			box(Vector3(x, y, z), Vector3(w * 2.1, 0.36, w * 2.1), body)
			for cx: float in [-w, w]:
				for cz: float in [-w, w]:
					beam(Vector3(x + cx, y, z + cz), Vector3(x + cx, y + h, z + cz), 0.20, trim)
			for edge: float in [-w, w]:
				beam(Vector3(x - w, y + h, z + edge), Vector3(x + w, y + h, z + edge), 0.18, trim)
				beam(Vector3(x + edge, y + h, z - w), Vector3(x + edge, y + h, z + w), 0.18, trim)
			if index == 1:
				beam(Vector3(x - side * w, y + 0.25, z), Vector3(x - side * (w + 3.2), y + 0.25, z), 0.42, body.lightened(0.08))
				box(Vector3(x - side * (w + 3.35), y + 0.32, z), Vector3(0.22, 0.22, 1.4), accent, true)
				beam(Vector3(x, y - 1.6, z), Vector3(0.0, -5.6, z), 0.34, body)
			else:
				box(Vector3(x, y + h * 0.5, z), Vector3(1.96, 0.32, 1.96), trim, false)

func buildProcessor(body: Color, trim: Color, accent: Color, variant: int) -> void:
	var orbitCleared: bool = (variant == 17)
	for side: float in [-1.0, 1.0]:
		var baseX: float = (side * 34.0) if orbitCleared else (-14.8 if side < 0.0 else 26.5)
		box(Vector3(baseX, -3.2, 0.0), Vector3(4.2, 1.4, 30.0), body)
		box(Vector3(baseX, -11.5, 0.0), Vector3(2.4, 16.5, 24.0), body.darkened(0.12))
		for spire: int in range(6):
			var z: float = -12.5 + float(spire) * 5.0
			var wave: float = absf(float(spire) - 2.5)
			var height: float = 12.6 - wave * 2.1 + float(variant % 2) * 1.2
			var offsetX: float = baseX + side * (float(spire % 2) * 1.4)
			box(Vector3(offsetX, height * 0.5 - 2.6, z), Vector3(2.35, height, 2.32), body)
			var tip: Vector3 = Vector3(offsetX, height - 2.6, z)
			box(tip + Vector3(0.0, -2.18, 0.0), Vector3(2.67, 0.42, 2.62), trim)
			box(tip + Vector3(side * 0.7, -0.14, 0.0), Vector3(1.1, 3.8, 1.78), body.lightened(0.12))
			box(tip + Vector3(side * 0.96, 1.1, 0.0), Vector3(0.66, 3.6, 1.15), trim)
			var back: Vector3 = tip + Vector3(side * 4.5, -height * 0.5 - 5.4, 0.0)
			box(back, Vector3(3.8, height + 16.8, 3.32), body.darkened(0.19))
			box(back + Vector3(0.0, height * 0.5 + 2.84, 0.0), Vector3(3.92, 0.18, 3.46), trim)
			beam(back + Vector3(-side * 1.78, height * 0.5 + 2.52, 0.0), tip, 0.68, body.lightened(0.08))
			box(Vector3(offsetX - side * 1.21, height * 0.48 - 2.4, z), Vector3(0.14, height * 0.82, 0.38), accent, true)
			box(Vector3(offsetX, height - 2.45, z), Vector3(1.75, 0.18, 1.12), trim)
			if orbitCleared:
				beam(Vector3(offsetX - side * 0.7, -3.5, z), Vector3(side * 24.0, -11.5, z), 0.38, body.lightened(0.04))
			else:
				beam(Vector3(offsetX - side * 0.7, -2.5, z), Vector3(0.0, -6.2, z), 0.38, body.lightened(0.04))
		var railX: float = baseX - side * 2.8
		beam(Vector3(railX, -2.35, -14.5), Vector3(railX, -2.35, 14.5), 0.15, accent, true)

func buildRestore(_body: Color, _trim: Color, _accent: Color, variant: int) -> void:
	# Keep Ch.07A white void (163s & 172s) pure and uncluttered; keep only Ch.07B night obelisks at 181s.
	if variant != 20:
		return
	for side: float in [-1.0, 1.0]:
		for nz: float in [-10.0, 10.0]:
			var ox: float = side * 20.4
			box(Vector3(ox, -9.5, nz), Vector3(1.25, 18.0, 1.25), Color("261e3e"))
			box(Vector3(ox, 2.4, nz), Vector3(0.86, 6.0, 0.86), Color("3b2e5e"))
			beam(Vector3(ox - side * 0.50, 0.0, nz), Vector3(ox - side * 0.50, 5.6, nz), 0.12, Color("efb581"), true)

func buildConvergence(body: Color, trim: Color, accent: Color, time: float, group: Node3D) -> void:
	var reverseWindow: bool = time >= 192.0 and time <= 204.5
	var finalWeight: float = smoothstep(185.0, 210.0, time)
	var spanX: float = 16.2 if reverseWindow else lerpf(14.8, 10.4, finalWeight)
	var leanDeg: float = 10.0 if reverseWindow else lerpf(16.0, 32.0, finalWeight)
	for side: float in [-1.0, 1.0]:
		if time > 205.0:
			var forward: Vector3 = level.segmentVelocities[-1].normalized()
			var finish: Vector3 = group.to_local(level.routePosition(level.duration) + forward * 15.5)
			var yaw: Basis = group.basis.inverse() * Basis(Vector3.UP.cross(forward), Vector3.UP, forward)
			for wing: int in range(5):
				var step: float = float(wing)
				var height: float = 4.0 + (4.0 - absf(step - 3.0)) * 2.15
				var crown: Vector3 = finish + yaw * Vector3(side * (17.4 + step * 4.4), height, step * 2.0)
				box(crown - Vector3.UP * 19.4, Vector3(3.45, 38.8, 5.0), Color("24344e"), false, yaw)
				box(crown - Vector3.UP * 0.64, Vector3(3.6, 0.24, 5.2), Color("7e7266"), false, yaw)
				box(crown + Vector3.UP * 0.65, Vector3(2.12, 1.36, 3.3), Color("405070"), false, yaw)
				box(crown + yaw * Vector3(0.0, -5.6, -2.54), Vector3(0.44, 8.8, 0.2), Color("52778c"), false, yaw)
		var baseCenter: Vector3 = Vector3(side * spanX, -3.4 if reverseWindow else -2.4, 0.0)
		var lean: Basis = Basis(Vector3.FORWARD, -side * deg_to_rad(leanDeg))
		arc(baseCenter, Vector2(7.2, 13.5), -PI * 0.48 if side < 0.0 else PI * 0.52, PI * 0.48 if side < 0.0 else PI * 1.48, 0.52, body, false, false, lean)
		arc(baseCenter + Vector3.UP * 0.38, Vector2(7.2, 13.5), -PI * 0.44 if side < 0.0 else PI * 0.56, PI * 0.44 if side < 0.0 else PI * 1.44, 0.12, accent, false, true, lean)
		for z: float in [-9.0, 0.0, 9.0]:
			var archTop: Vector3 = baseCenter + lean * Vector3(-side * (3.2 if reverseWindow else 5.8), 2.1 if reverseWindow else 4.6, z * 0.65)
			var keel: Vector3 = Vector3(side * (spanX + 2.2), -15.5, z)
			beam(keel, archTop, 1.08, body.lightened(0.08))
			beam(keel + Vector3(side * 0.59, 0.0, 0.0), archTop + Vector3(side * 0.59, 0.0, 0.0), 0.18, trim)
			box(keel + Vector3(side * 2.5, 5.4, 0.0), Vector3(3.85, 19.2, 5.2), body)
			box(keel + Vector3(side * 2.5, 14.96, 0.0), Vector3(4.12, 0.20, 5.6), trim.darkened(0.22))
			box(keel + Vector3(side * 2.5, 15.36, 0.0), Vector3(3.62, 0.62, 5.08), body.lightened(0.09))
			box(keel + Vector3(side * 2.5, 15.70, 0.0), Vector3(1.6, 0.16, 2.8), body.darkened(0.22))
			box(keel + Vector3(side * 2.5, 15.82, 0.0), Vector3(0.48, 0.12, 1.32), accent, true)
			box(keel + Vector3(side * 0.56, 11.05, 0.0), Vector3(0.18, 6.9, 0.54), trim.darkened(0.20))
			beam(Vector3(side * spanX, -3.2, z), Vector3(0.0, -6.2, z), 0.34, body)
			beam(archTop, archTop + Vector3(-side * 1.1, 1.1 if reverseWindow else 1.9, 0.0), 0.16, trim)
			box(archTop + Vector3(-side * 1.15, 1.15 if reverseWindow else 1.95, 0.0), Vector3.ONE * 0.38, accent, true)

func flush(group: Node3D, accent: Color) -> void:
	for key: String in batches:
		var batch: Dictionary = batches[key]
		var multimesh: MultiMesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = cube
		multimesh.instance_count = batch["transforms"].size()
		for index: int in range(multimesh.instance_count):
			multimesh.set_instance_transform(index, batch["transforms"][index])
			multimesh.set_instance_color(index, batch["colors"][index])
		var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
		view.name = "SignalContacts" if key == "light" else "StructuralFrame"
		view.multimesh = multimesh
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		material.roughness = 0.42 if key == "light" else 0.58
		if key == "light":
			material.emission_enabled = true
			material.emission = accent
			material.emission_energy_multiplier = 0.55
			group.set_meta("signalMaterial", material)
			group.set_meta("signalBaseColor", accent)
		materials.append(material)
		view.material_override = material
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(view)
		batchCount += 1

func kineticBox(position: Vector3, size: Vector3, color: Color, frame: Basis = Basis.IDENTITY) -> void:
	kineticTransforms.append(Transform3D(frame * Basis.from_scale(size), position))
	kineticColors.append(color)
	instanceCount += 1

func kineticBeam(from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var direction: Vector3 = to - from
	var length: float = direction.length()
	if length < 0.001:
		return
	var up: Vector3 = Vector3.RIGHT if absf(direction.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP
	kineticBox((from + to) * 0.5, Vector3(width, width, length), color, Basis.looking_at(direction, up))

func kineticArc(center: Vector3, radius: Vector2, start: float, end: float, width: float, color: Color, vertical: bool = false, tilt: Basis = Basis.IDENTITY) -> void:
	var count: int = maxi(8, ceili(absf(end - start) * 7.0))
	for index: int in range(count):
		var a: float = lerpf(start, end, float(index) / float(count))
		var b: float = lerpf(start, end, float(index + 1) / float(count))
		var localA: Vector3 = Vector3(cos(a) * radius.x, sin(a) * radius.y if vertical else 0.0, 0.0 if vertical else sin(a) * radius.y)
		var localB: Vector3 = Vector3(cos(b) * radius.x, sin(b) * radius.y if vertical else 0.0, 0.0 if vertical else sin(b) * radius.y)
		kineticBeam(center + tilt * localA, center + tilt * localB, width, color)

func buildKineticAssembly(group: Node3D, chapter: int, _body: Color, trim: Color, accent: Color, time: float, variant: int) -> void:
	kineticTransforms.clear()
	kineticColors.clear()
	var pivot: Node3D = Node3D.new()
	pivot.name = "KineticAssembly"
	group.add_child(pivot)
	match chapter:
		0:
			var reverseWindow: bool = variant == 2
			var baseX: float = 16.4 if reverseWindow else 14.4
			for side: float in [-1.0, 1.0]:
				for bay: int in range(4):
					var z: float = -12.0 + float(bay) * 8.0
					var topY: float = (3.4 + float(bay % 2) * 0.8) if reverseWindow else (6.6 + float((bay + variant + int(side > 0.0)) % 3) * 2.2)
					kineticBox(Vector3(side * baseX, topY - 0.50, z), Vector3(0.52, 2.22, 0.52), accent)
		1:
			pivot.position = Vector3(0.0, -1.35, 0.0)
			var tiltA: Basis = Basis(Vector3.FORWARD, deg_to_rad(22.0 if variant % 2 == 0 else -22.0))
			kineticArc(Vector3.ZERO, Vector2(18.0, 18.0), 0.0, TAU, 0.16, accent, false, tiltA)
			for idx: int in range(8):
				var ang: float = float(idx) * TAU / 8.0
				var p: Vector3 = tiltA * Vector3(cos(ang) * 18.0, 0.0, sin(ang) * 18.0)
				kineticBox(p, Vector3.ONE * 0.62, trim if idx % 2 == 0 else accent, Basis(Vector3.UP, ang))
		2:
			for side: float in [-1.0, 1.0]:
				var col: Color = accent if side < 0.0 else trim
				for idx: int in range(7):
					var p: float = float(idx) / 6.0
					var z: float = lerpf(-14.0, 14.0, p)
					var x: float = side * (15.0 - 3.8 * sin(p * PI))
					var y: float = 1.6 + sin(p * PI) * 4.6
					kineticBox(Vector3(x, y, z), Vector3(0.36, 0.36, 2.2), col)
		3:
			pivot.position = Vector3(0.0, 4.4, 0.0)
			for side: float in [-1.0, 1.0]:
				var cx: float = side * (23.5 if variant == 11 else 18.5)
				var cz: float = side * float((variant % 2) * 2 - 1) * 4.2
				kineticBox(Vector3(cx, 4.8, cz), Vector3.ONE * 0.78, trim, Basis(Vector3.UP, PI * 0.25))
		4:
			for side: float in [-1.0, 1.0]:
				for idx: int in range(3):
					var z: float = -12.0 + float(idx) * 12.0
					var x: float = side * (13.8 + float((idx + variant) % 2) * 2.6)
					var y: float = 1.6 + float((idx + int(side > 0.0)) % 3) * 1.9
					kineticBox(Vector3(x, y, z), Vector3(1.04, 2.0, 1.04), accent, Basis(Vector3.UP, 0.78))
					kineticBox(Vector3(x, y + 1.47, z), Vector3(0.50, 0.20, 0.50), trim)
		5:
			var orbitCleared: bool = (variant == 17)
			for side: float in [-1.0, 1.0]:
				var baseX: float = (side * 34.0) if orbitCleared else (-26.5 if side < 0.0 else 14.8)
				for spire: int in range(6):
					var z: float = -12.5 + float(spire) * 5.0
					var wave: float = absf(float(spire) - 2.5)
					var topY: float = 10.6 - wave * 2.1 + float(variant % 2) * 1.2
					var ox: float = baseX + side * (float(spire % 2) * 1.4)
					kineticBox(Vector3(ox, topY, z), Vector3(0.55, 2.2, 0.45), accent)
		6:
			pass
		7:
			var reverseWindow: bool = time >= 192.0 and time <= 204.5
			var spanX: float = 16.2 if reverseWindow else 13.6
			for side: float in [-1.0, 1.0]:
				for z: float in [-9.0, 0.0, 9.0]:
					kineticBox(Vector3(side * (spanX - 2.2), 1.6 if reverseWindow else 4.2, z), Vector3(0.48, 1.35, 0.48), accent)
					kineticBox(Vector3(side * (spanX - 1.2), 2.5 if reverseWindow else 5.2, z), Vector3(0.32, 0.32, 0.32), trim)
	if kineticTransforms.is_empty():
		return
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = cube
	mm.instance_count = kineticTransforms.size()
	for i: int in range(mm.instance_count):
		mm.set_instance_transform(i, kineticTransforms[i])
		mm.set_instance_color(i, kineticColors[i])
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.name = "KineticContacts"
	view.multimesh = mm
	var kMat: StandardMaterial3D = (group.get_meta("signalMaterial") as StandardMaterial3D) if group.has_meta("signalMaterial") else null
	if kMat == null:
		kMat = StandardMaterial3D.new()
		kMat.vertex_color_use_as_albedo = true
		kMat.vertex_color_is_srgb = true
		kMat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		kMat.roughness = 0.42
		kMat.emission_enabled = true
		kMat.emission = accent
		kMat.emission_energy_multiplier = 0.55
		materials.append(kMat)
		group.set_meta("signalMaterial", kMat)
	view.material_override = kMat
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(view)
	group.set_meta("kineticPivot", pivot)
	group.set_meta("kineticBasePos", pivot.position)
	group.set_meta("variant", variant)
	batchCount += 1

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

func easeOutExpo(value: float) -> float:
	var clamped: float = clampf(value, 0.0, 1.0)
	return 1.0 if clamped >= 0.999 else 1.0 - pow(2.0, -9.0 * clamped)

func updateWorld(time: float, playerPosition: Vector3, voice: float, rhythm: Dictionary = {}) -> void:
	var rState: Dictionary = resolveRhythm(time, voice, rhythm)
	var beatAccent: float = float(rState.get("beatPulse", 0.0))
	var halfBarPulse: float = float(rState.get("halfBarPulse", 0.0))
	var barWave: float = float(rState.get("barWave", 0.5))
	var avEnergy: float = float(rState.get("avEnergy", clampf(voice, 0.0, 1.0)))
	var vocalVal: float = clampf(voice, 0.0, 1.0)
	var chantSurge: float = halfBarPulse if (time >= 147.80 and time <= 158.65) else 0.0
	var lovePulse: float = 0.0
	if time >= 190.5 and time <= 193.0:
		for lb: float in [191.495, 191.723, 192.014]:
			lovePulse = maxf(lovePulse, exp(-pow((time - lb) / 0.12, 2.0)))
	for group: Node3D in groups:
		var anchor: float = float(group.get_meta("time"))
		var base: Vector3 = group.get_meta("basePosition")
		var shown: bool = (time < 159.0 or time >= 161.74) and absf(time - anchor) < 16.5 and base.distance_squared_to(playerPosition) < 162.0 * 162.0
		if anchor >= 180.5 and anchor <= 181.5 and time < 176.0:
			shown = false
		if not shown:
			if group.visible:
				group.visible = false
			continue
		if not group.visible:
			group.visible = true
		var riseStart: float = 176.0 if (anchor >= 180.5 and anchor <= 181.5) else (anchor - 12.5)
		var riseDuration: float = 1.8 if (anchor >= 180.5 and anchor <= 181.5) else 3.6
		var riseWindow: float = clampf((time - riseStart) / riseDuration, 0.0, 1.0)
		var rise: float = easeOutExpo(riseWindow)
		var collapseWindow: float = clampf((time - (anchor + 8.5)) / 5.0, 0.0, 1.0)
		var collapse: float = collapseWindow * collapseWindow
		var countShade: float = smoothstep(158.25,158.96,time) * (1.0-smoothstep(161.75,162.65,time))
		var fadeRoom: float = smoothstep(113.0,117.35,time) * (1.0-smoothstep(118.35,119.82,time))
		var blind: float = smoothstep(47.50,48.64,time) * (1.0-smoothstep(50.18,51.72,time))
		group.position = base - Vector3.UP * ((1.0 - rise) * 4.8 + collapse * 4.5 + 35.0 * maxf(blind, maxf(countShade, fadeRoom)))
		var chapterIdx: int = int(group.get_meta("chapter", 0))
		var variantIdx: int = int(group.get_meta("variant", 0))
		if group.has_meta("kineticPivot"):
			var kPivot: Node3D = group.get_meta("kineticPivot") as Node3D
			var kBase: Vector3 = group.get_meta("kineticBasePos") as Vector3
			kPivot.position = kBase
			kPivot.rotation = Vector3.ZERO
			kPivot.scale = Vector3.ONE
			match chapterIdx:
				0:
					kPivot.position.y = kBase.y + beatAccent * 0.43 + halfBarPulse * 0.26
				1:
					kPivot.rotation.y = time * 0.34 + float(variantIdx) * 0.65
					kPivot.rotation.z = sin(time * 0.52 + float(variantIdx)) * 0.14
				2:
					kPivot.position.y = kBase.y + sin(time * 3.1 + float(variantIdx)) * 0.62 + avEnergy * 0.38
				3:
					kPivot.position.y = kBase.y + sin(time * 1.8 + float(variantIdx)) * 0.42 + barWave * 0.35
				4:
					kPivot.position.y = kBase.y + vocalVal * 0.85 + beatAccent * 0.32
					kPivot.scale = Vector3(1.0, 1.0 + vocalVal * 0.18 + beatAccent * 0.08, 1.0)
				5:
					kPivot.position.y = kBase.y + halfBarPulse * 0.82 + chantSurge * 1.15
				6:
					kPivot.rotation.y = 0.12 * sin(time * 0.84) - beatAccent * 0.05
				7:
					var shutDim: float = 1.0 - smoothstep(194.0, 205.5, time) * 0.65 if (time >= 193.0 and time <= 206.5) else 1.0
					kPivot.position.y = kBase.y + (barWave * 0.52 + halfBarPulse * 0.32 + lovePulse * 0.65) * shutDim
		if group.has_meta("signalMaterial"):
			var signalMat: StandardMaterial3D = group.get_meta("signalMaterial") as StandardMaterial3D
			var baseSigCol: Color = group.get_meta("signalBaseColor", signalMat.emission) as Color
			var chantBoost: float = chantSurge * 0.52 if chapterIdx == 5 else 0.0
			var loveBoost: float = lovePulse * 0.55 if chapterIdx == 7 else 0.0
			var shutFactor: float = lerpf(1.0, 0.38, smoothstep(193.5, 205.6, time)) if (chapterIdx == 7 and time >= 193.0 and time <= 206.5) else 1.0
			# T03 (69.41-69.59s): 6-frame Chorus 1 crimson error flash on distant Ch.03 architecture
			var c1ErrFlash: float = 0.0
			if chapterIdx == 2 and time >= 69.39 and time <= 69.62:
				c1ErrFlash = smoothstep(69.39, 69.44, time) * (1.0 - smoothstep(69.54, 69.61, time))
			# T04 (111.92-117.50s): 6-step progressive power-down of surrounding Ch.05 lights
			var isoDimFactor: float = 1.0
			if chapterIdx == 0:
				isoDimFactor = lerpf(0.06, 1.0, smoothstep(anchor - 5.0, anchor - 1.0, time))
			if chapterIdx == 4 and time >= 111.50 and time <= 118.40:
				var isoSteps: float = 0.0
				for leftT: float in [111.922, 112.873, 113.821, 114.729, 115.677, 116.665]:
					isoSteps += smoothstep(leftT - 0.06, leftT + 0.10, time)
				isoDimFactor = lerpf(1.0, 0.14, clampf(isoSteps / 6.0, 0.0, 1.0))
			signalMat.emission = baseSigCol.lerp(Color("ff223a"), c1ErrFlash * 0.92)
			signalMat.emission_energy_multiplier = ((0.38 + avEnergy * 0.32 + beatAccent * 0.14 + halfBarPulse * 0.10 + chantBoost + loveBoost) * shutFactor * isoDimFactor) + c1ErrFlash * 0.85
