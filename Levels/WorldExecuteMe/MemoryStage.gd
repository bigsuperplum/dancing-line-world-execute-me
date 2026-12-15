extends Node3D

const ACROSS: Vector3 = Vector3(-0.70710678, 0.0, 0.70710678)
const ALONG: Vector3 = Vector3(0.70710678, 0.0, 0.70710678)
const FRAME: Basis = Basis(ACROSS, Vector3.UP, -ALONG)
const U: Vector3 = Vector3.UP
const X: Vector3 = Vector3.RIGHT
const Z: Vector3 = Vector3.BACK
const INK: Color = Color("182036")
const PEWTER: Color = Color("4d6380")
const PLUM: Color = Color("532942")
const PAPER: Color = Color("fbf2db")
const MILK: Color = Color("d7e4ea")
const GOLD: Color = Color("f2b565")
const ROSE: Color = Color("ec5267")
const SKY: Color = Color("8ff9f6")
const FONT: Font = preload("res://Levels/WorldExecuteMe/fonts/MiSans-Subset.ttf")
const HANGUL: Font = preload("res://Levels/WorldExecuteMe/fonts/WorldExecuteHangul.otf")
const CAGE_SHADER: Shader = preload("res://Levels/WorldExecuteMe/CrystalFormulaCage.gdshader")
const AMETHYST: Color = Color("3a2248")
const BLUSH_CRYSTAL: Color = Color("f8b4cf")
const ICE_LILAC: Color = Color("c9a2f2")
const IVORY: Color = Color("fffaf5")
const HIDDEN_XFORM: Transform3D = Transform3D(Basis(Vector3(0.0001, 0.0, 0.0), Vector3(0.0, 0.0001, 0.0), Vector3(0.0, 0.0, 0.0001)), Vector3(0.0, -500.0, 0.0))

class Relief:
	var vertices: PackedVector3Array = []
	var colors: PackedColorArray = []

	func facet(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		vertices.append(a)
		vertices.append(b)
		vertices.append(c)
		for i: int in range(3):
			colors.append(col)

	func panel(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
		facet(a, b, c, col)
		facet(c, d, a, col)

	func block(pos: Vector3, size: Vector3, col: Color, frame: Basis = Basis.IDENTITY) -> void:
		var x: Vector3 = frame.x * size.x * 0.5
		var y: Vector3 = frame.y * size.y * 0.5
		var z: Vector3 = frame.z * size.z * 0.5
		var a: Vector3 = pos - x + y - z
		var b: Vector3 = pos + x + y - z
		var c: Vector3 = pos + x + y + z
		var d: Vector3 = pos - x + y + z
		var drop: Vector3 = 2.0 * y
		panel(a, b, c, d, col)
		panel(d, c, c - drop, d - drop, col.darkened(0.16))
		panel(a, d, d - drop, a - drop, col.darkened(0.28))
		panel(b, c, c - drop, b - drop, col.darkened(0.34))
		panel(a, b, b - drop, a - drop, col.darkened(0.23))
		panel(a - drop, d - drop, c - drop, b - drop, col.darkened(0.42))

	func beam(a: Vector3, b: Vector3, width: float, col: Color) -> void:
		var v: Vector3 = b - a
		if v.length_squared() < 0.00001:
			return
		var up: Vector3 = X if absf(v.normalized().y) > 0.96 else U
		block((a + b) * 0.5, Vector3(width, width, v.length() + 0.008), col, Basis.looking_at(v, up))

	func drum(bottom: Vector3, radius: float, height: float, col: Color, count: int = 16, taper: float = 1.0) -> void:
		var top: Vector3 = bottom + U * height
		var previous: Vector3 = X * radius
		for i: int in range(1, count + 1):
			var angle: float = TAU * i / count
			var next: Vector3 = Vector3(cos(angle), 0, sin(angle)) * radius
			panel(bottom + previous, bottom + next, top + next * taper, top + previous * taper, col.darkened(0.24 + 0.14 * cos(angle + 0.7)))
			facet(top, top + previous * taper, top + next * taper, col)
			previous = next

	func ring(center: Vector3, radius: float, width: float, col: Color, vertical: bool = false, count: int = 24) -> void:
		var previous: Vector3 = center + X * radius
		var axis: Vector3 = U if vertical else Z
		for i: int in range(1, count + 1):
			var angle: float = TAU * i / count
			var next: Vector3 = center + (X * cos(angle) + axis * sin(angle)) * radius
			beam(previous, next, width, col)
			previous = next

	func finish() -> ArrayMesh:
		var data: Array = []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = vertices
		data[Mesh.ARRAY_COLOR] = colors
		var result: ArrayMesh = ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		return result

var level: Node3D
var road: Node3D
var ceramic: StandardMaterial3D
var cuts: Array[Dictionary] = []
var presses: Array[Node3D] = []
var pulses: Array[Node3D] = []
var stations: Array[Dictionary] = []
var lenses: Array[Dictionary] = []
var receiver: Node3D
var counterSweep: Node3D
var ghostTrace: Node3D
var freeTrace: Node3D
var echoBeacon: Node3D
var rewindClockRoot: Node3D
var rewindHand: Node3D
var restoreHand: Node3D
var rewindGate: Node3D
var heartFeet: Array[StaticBody3D] = []
var teeth: Array[Node3D] = []
var dialGlows: Array[Node3D] = []
var joints: Array[Dictionary] = []
var shackles: Array[Dictionary] = []
var exercises: Array[Dictionary] = []
var solutions: Array[Dictionary] = []
var pencil: Node3D
var wings: Array[Dictionary] = []
var crystalWalls: Array[Dictionary] = []
var freedomDoorRoot: Node3D
var freedomDoorLeaf: Node3D
var freedomDoorRightLeaf: Node3D
var freedomDoorMat: StandardMaterial3D
var freedomDoorCurtain: MeshInstance3D
var freedomCarpet: MeshInstance3D
var freedomCurtainMat: ShaderMaterial
var freedomCarpetMat: ShaderMaterial
var freedomSentinelCrystals: Array[Node3D] = []
var freedomDoorBasePos: Vector3 = Vector3.ZERO
const HEART_SHATTER_TIME: float = 192.360
var freedomSideWings: Array[Dictionary] = []
var loveCurbClamps: Array[Dictionary] = []
var glassShatterMM: MultiMeshInstance3D
var glassShatterMat: StandardMaterial3D
var glassShatterShards: Array[Dictionary] = []
var clampShatterMM: MultiMeshInstance3D
var clampShatterMat: StandardMaterial3D
var clampShatterShards: Array[Dictionary] = []
var fragments: Array[Dictionary] = []
var ruledSheet: Node3D
var imprints: Array[Node3D] = []
var reflectedPositions: Dictionary = {}
var firstReflected: int = 0
var lastReflectTime: float = -1.0
var spineNormal: Vector3
var spineOffset: Vector3
var memoryEnds: Array[Dictionary] = []
var prevUpdateTime: float = -999.0
var heartCleared: bool = false
var _idleBeforeCh5: bool = false
var _pressLastY: PackedFloat32Array = PackedFloat32Array()
var _lastDoorAlpha: float = -1.0
var _lastDoorY: float = 99999.0
var _lastDoorSwing: float = -99999.0
var _imprintSettled: bool = false
var _imprintsHidden: bool = false
var _glassShardHidden: PackedByteArray = PackedByteArray()
var _clampShardHidden: PackedByteArray = PackedByteArray()
var capHolder: Node3D
var fixedCase: Node3D
var returnLamps: Array[Dictionary] = []
var lastRing: Array[Node3D] = []
var countCues: Array = []
var loveTimes: PackedFloat64Array = []
var echo: MultiMeshInstance3D
var signalTimes: PackedFloat64Array = []
var chantTimes: PackedFloat64Array = []

func build(ownerLevel: Node3D, ownerRoad: Node3D) -> void:
	name = "MemoryStage"
	level = ownerLevel
	road = ownerRoad
	ceramic = StandardMaterial3D.new()
	ceramic.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ceramic.vertex_color_use_as_albedo = true
	ceramic.vertex_color_is_srgb = true
	ceramic.cull_mode = BaseMaterial3D.CULL_DISABLED
	var score: Dictionary = WEMRuntimeCache.getSongStory()
	if score.is_empty():
		score = JSON.parse_string(FileAccess.get_file_as_string("res://Levels/WorldExecuteMe/song_story.json")) as Dictionary
	chantTimes = PackedFloat64Array(score["executionChantTimes"])
	countCues = score["countCues"]
	loveTimes = PackedFloat64Array(score["loveTripleBeatTimes"])
	makeEcho()
	makeTraces()
	makeResonance()
	makeEditor()
	makeMachine()
	makeCounter()
	makeRecovery()
	makeHeart()
	makeLastWalk()
	updateWorld(0.0)

func display(parent: Node3D, title: String, mesh: Relief, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.name = title
	view.mesh = mesh.finish()
	view.material_override = ceramic
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
	view.position = pos
	return view

func chapter(title: String, at: float, start: float, end: float) -> Node3D:
	var section: Node3D = Node3D.new()
	section.name = title
	add_child(section)
	section.transform = Transform3D(FRAME, road.sampleAt(at))
	cuts.append({"section": section, "start": start, "end": end})
	return section

func edge(parent: Node3D, at: float, side: int, margin: float = 0.0) -> Vector3:
	return parent.to_local(road.edgeAt(at, side)) + X * side * margin

func post(parent: Node3D, at: float, side: int, inset: float, radius: float, height: float) -> Vector3:
	for slot: Dictionary in road.slots:
		if at + 0.12 >= slot["start"] and at - 0.12 <= slot["end"]:
			side = -int(slot["side"])
	return parent.to_local(road.postAt(at, side, inset, radius, height))

func letters(parent: Node3D, pos: Vector3, value: String, size: float, tone: Color) -> Label3D:
	var label: Label3D = Label3D.new()
	label.font = HANGUL if value == "넷" else FONT
	label.font_size = 88
	label.pixel_size = size / 88.0
	label.text = value
	label.outline_size = 0
	label.modulate = tone
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(label)
	label.position = pos
	label.rotation.x = -PI * 0.5
	return label

func makeEcho() -> void:
	echo = MultiMeshInstance3D.new()
	echo.name = "OtherVoice"
	echo.multimesh = MultiMesh.new()
	echo.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	echo.multimesh.use_colors = true
	echo.multimesh.mesh = BoxMesh.new()
	echo.multimesh.instance_count = 25
	echo.material_override = ceramic
	echo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(echo)

func updateEcho(time: float) -> void:
	var wake: float = smoothstep(103.6, 104.64, time) * (1.0 - smoothstep(112.28, 112.88, time))
	var rewind: float = smoothstep(169.85, 171.48, time) * (1.0 - smoothstep(172.88, 173.16, time))
	var free: float = smoothstep(187.3, 188.64, time) * (1.0 - smoothstep(190.24, 190.88, time))
	var strength: float = wake + rewind + free
	echo.visible = strength > 0.001
	if not echo.visible:
		return
	for i: int in range(echo.multimesh.instance_count):
		var t: float = (minf(111.01, time) if wake > 0.0 else time) - i * 0.035
		var p: Vector3 = road.edgeAt(t, 1)
		var course: Vector3 = level.routePosition(t)
		var distance: float = (course - (road.sampleAt(t) as Vector3)).dot(ACROSS)
		var lift: float = maxf(t - 188.62, 0.0)
		var freeArc: float = smoothstep(188.55, 190.25, t)
		p += ACROSS * (0.95 - distance * 0.25 + lift * 5.6 + freeArc * 3.4) + U * (1.35 + 0.22 * sin(t * 5.8) + lift * 4.2 + freeArc * 1.4)
		var size: float = (0.50 if i == 0 else 0.25 * (1.0 - i / 27.0)) * strength
		var dims: Vector3 = Vector3(size, size, size if i == 0 else strength * 0.42)
		echo.multimesh.set_instance_transform(i, Transform3D(FRAME * Basis.from_scale(dims), p))
		echo.multimesh.set_instance_color(i, Color("ffffff") if i == 0 else SKY.darkened(0.35 * i / 25.0))

func makeResonance() -> void:
	# In-road vertical tuning forks & oscillator discs removed so horizontal guiding chime bars stay unobstructed.
	signalTimes.clear()
	pulses.clear()

func makeEditor() -> void:
	# Line0..Line6 ('{', '#', '+', '-', '/', '?', '}') symbol pucks and floating side bars removed
	# so the continuous real-time erase plane & companion trash collector stay visually pure.
	var faults: Node3D = chapter("UnmatchedArguments", 131.0, 125.1, 135.8)
	var sockets: Relief = Relief.new()
	for i: int in range(5):
		var side: int = 1 if i % 2 == 0 else -1
		var t: float = 129.46 if i == 0 else (129.2 + 1.04 * i)
		var at: Vector3 = faults.to_local(road.postAt(t, side, 2.15, 0.89, 1.52)) if i == 0 else post(faults, t, side, 1.13, 0.89, 1.52)
		sockets.drum(at, 0.9, 1.31, PLUM, 12)
		sockets.drum(at + U * 1.31, 0.92, 0.22, ROSE, 12)
		sockets.drum(at + U * 1.53, 0.51, 0.1, PAPER, 12)
		var slot: Vector3 = edge(faults, t, -side, 1.56)
		sockets.block(slot + U * 0.44, Vector3(3.0, 0.9, 3.0), INK)
		sockets.block(slot + U * 0.9, Vector3(2.26, 0.12, 2.26), ROSE)
		sockets.block(slot + U * 0.98, Vector3(1.82, 0.11, 1.82), PLUM)
		for a: float in [-0.785, 0.785]:
			sockets.block(slot + U * 1.06, Vector3(1.92, 0.1, 0.18), PAPER, Basis(U, a))
	display(faults, "PinsAndSockets", sockets)

func processor(model: Relief, at: Vector3, size: float, ink: Color) -> void:
	model.block(at, Vector3(4.6, 1.08, 4.6) * size, ink)
	model.block(at + U * (0.68 * size), Vector3(3.98, 0.3, 3.98) * size, PEWTER)
	model.block(at + U * (0.86 * size), Vector3(3.35, 0.12, 3.35) * size, INK)
	for i: int in range(5):
		for s: int in [-1, 1]:
			var offset: float = (i - 2) * 0.84
			model.block(at + Vector3(s * 2.53, 0, offset) * size, Vector3(0.94, 0.46, 0.38) * size, GOLD)
			model.block(at + Vector3(offset, 0, s * 2.53) * size, Vector3(0.38, 0.46, 0.94) * size, GOLD)
			model.block(at + Vector3(offset * 0.72, 0.94, s * 0.74) * size, Vector3(0.47, 0.07, 1.23) * size, ink.lightened(0.18))

func makeMachine() -> void:
	var approach: Node3D = chapter("CallStack", 141.0, 129.6, 151.0)
	var chips: Relief = Relief.new()
	var bankTimes: Array[float] = [136.56, 139.78, 142.17, 144.14]
	for i: int in range(bankTimes.size()):
		var t: float = bankTimes[i]
		var side: int = 1 if i % 2 == 0 else -1
		var anchor: Vector3 = edge(approach, t, side, 5.2)
		processor(chips, anchor - U * 1.06, 1.65, PLUM)
		for j: int in range(3):
			var pin: Vector3 = anchor + X * side * (3.13 + j * 0.83) - U * 1.09 - Z * 3.5
			chips.beam(pin, pin - Z * 4.1, 0.22, ROSE)
			chips.beam(pin - Z * 4.1, pin - Z * 4.1 - U * 8.0, 0.22, GOLD)
	display(approach, "ControlBanks", chips)
	var press: Node3D = chapter("PunchPress", 153.0, 143.1, 161.1)
	var cylinders: Relief = Relief.new()
	for i: int in range(chantTimes.size()):
		var t: float = 148.17 + 0.924 * i
		var pair: Relief = Relief.new()
		var stage: float = 1.0 - smoothstep(6.0, 12.0, float(i))
		for side: int in [-1, 1]:
			var p: Vector3 = edge(press, t, side, 1.15)
			var metal: Color = INK if i < 8 else PLUM
			cylinders.block(p - U * 0.73, Vector3(2.32, 1.07, 5.26), metal)
			cylinders.block(p - U * 0.13, Vector3(2.16, 0.15, 5.08), PEWTER)
			cylinders.block(p - X * side * 0.94, Vector3(0.08, 0.1, 4.76), ROSE)
			for s: int in [-1, 1]:
				var piston: Vector3 = p + X * side * 0.5 + Z * s * 1.58
				cylinders.drum(piston, 0.41, 1.91 * stage + 0.56, PLUM, 10)
				cylinders.drum(piston + U * (1.91 * stage + 0.55), 0.38, 0.11, GOLD, 10)
				pair.drum(piston + U * 0.11, 0.46, 0.41, PEWTER, 10)
			pair.block(p + U * 0.36 - X * side * 0.29, Vector3(1.44, 0.48, 3.7), metal)
			pair.block(p + U * 0.63 - X * side * 0.3, Vector3(1.24, 0.1, 3.45), ROSE if i >= 8 else MILK)
			for j: int in range(3):
				pair.block(p + U * 0.71 - X * side * 0.31 + Z * (j - 1) * 0.82, Vector3(0.89, 0.09, 0.31), INK, Basis(U, 0.35))
		presses.append(display(press, "Punch%02d" % i, pair))
	_pressLastY.resize(presses.size())
	_pressLastY.fill(99999.0)
	display(press, "Feed", cylinders)

func groupAt(parent: Node3D, label: String, p: Vector3) -> Node3D:
	var node: Node3D = Node3D.new()
	node.name = label
	parent.add_child(node)
	node.position = p
	return node

func glaze(view: MeshInstance3D, alpha: float) -> void:
	var mat: StandardMaterial3D = ceramic.duplicate() as StandardMaterial3D
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1,1,1,alpha)
	view.material_override = mat

func drawArc(mesh: Relief, p: Vector3, radius: float, start: float, stop: float, thickness: float, tone: Color, upright: bool, count: int = 20) -> void:
	var axis: Vector3 = U if upright else Z
	var previous: Vector3 = p + radius * (X * cos(start) + axis * sin(start))
	for k: int in range(1,count + 1):
		var a: float = lerpf(start, stop, float(k) / count)
		var q: Vector3 = p + radius * (X * cos(a) + axis * sin(a))
		mesh.beam(previous, q, thickness, tone)
		previous = q

func atTime(parent: Node3D, at: float) -> Vector3:
	return parent.to_local(road.sampleAt(at))

func afterTap(hit: float, time: float, duration: float) -> float:
	return smoothstep(hit, hit + duration, time) if hit >= 0.0 else 0.0

func outerSide(t: float) -> int:
	var index: int = level.turns.bsearch(t - 0.035)
	return 1 if index % 2 == 1 else -1

func makeTraces() -> void:
	var wakes: Node3D = chapter("AfterImage", 111.0, 108.9, 114.0)
	var chalk: Relief = Relief.new()
	var prev: Vector3 = Vector3.ZERO
	for i: int in range(26):
		var t: float = 110.16 + i * 0.034
		var distance: float = (level.routePosition(t) - road.sampleAt(t)).dot(ACROSS)
		var p: Vector3 = edge(wakes, t, 1, 0.85 - distance * 0.28) + U * 0.045
		if i:
			chalk.beam(p, prev, 0.018 + 0.009 * i, Color("599aaa"))
		prev = p
	ghostTrace = display(wakes, "ShortEcho", chalk)
	var shadow: Relief = Relief.new()
	shadow.block(Vector3.ZERO, Vector3(0.42,0.012,1.38), Color("739caa"))
	freeTrace = display(self, "DepartingShadow", shadow)
	freeTrace.basis = FRAME
	var spark: Relief = Relief.new()
	spark.drum(Vector3.ZERO, 0.39, 0.53, SKY)
	spark.ring(U * 0.27, 0.59, 0.083, PEWTER, true)
	echoBeacon = display(self, "WaitingSignal", spark)
	echoBeacon.basis = FRAME

func updateTraces(time: float) -> void:
	if time >= 108.9 and time <= 114.0:
		ghostTrace.visible = time > 112.24 and time < 113.48
		ghostTrace.scale.y = 1.0 - 0.999 * smoothstep(113.2, 113.48, time)
		ghostTrace.position.y = -0.24 * smoothstep(113.17, 113.48, time)
	echoBeacon.visible = false
	freeTrace.visible = time >= 187.6 and time < 189.48
	if freeTrace.visible:
		var detach: float = smoothstep(188.84,189.48,time)
		freeTrace.position = road.edgeAt(time,1) - ACROSS * (1.35 - 0.94 * detach) + U * 0.042
		freeTrace.scale = Vector3.ONE * (1.0 - detach)

func makeCounter() -> void:
	var rail: Node3D = chapter("SixLanguages", 160.0, 156.9, 164.2)
	var banks: Relief = Relief.new()
	var onset: PackedFloat64Array = [159.0,159.475,159.935,160.391,160.829,161.281]
	for i: int in range(countCues.size()):
		var side: int = 1 if i % 2 == 0 else -1
		var t: float = float(countCues[i]["start"])
		var p: Vector3 = edge(rail, t, side, 2.41)
		var face: Basis = Basis(X, 0.39)
		banks.block(p - U * 0.56, Vector3(4.54, 0.34, 3.11), PEWTER)
		banks.block(p - U * 0.14 - Z * 1.09, Vector3(4.53, 1.18, 0.43), INK)
		var key: Node3D = groupAt(rail, "Key%d" % (i+1),p)
		var plate: Relief = Relief.new()
		plate.block(U * 0.37, Vector3(4.53,0.32,2.97), INK, face)
		plate.block(-X * side * 2.15 + U * 0.37, Vector3(0.1,0.36,2.95), GOLD, face)
		var label: Label3D = letters(key,U * 0.69 - Z * 0.26,str(countCues[i]["text"]),1.44,PAPER)
		label.rotation.x += 0.39
		var bulbs: Array[Node3D] = []
		for j: int in range(i + 1):
			var q: Vector3 = U * 0.187 + Z * 0.98 + X * (j - i * 0.5) * 0.61 * side
			plate.drum(q,0.234,0.09,PEWTER,10)
			var lamp: Relief = Relief.new()
			lamp.drum(Vector3.ZERO,0.18,0.13,PAPER,10)
			bulbs.append(display(key,"Strike%d" % j,lamp,q + U * 0.095))
		display(key,"Enamel",plate)
		var scratch: Relief = Relief.new()
		scratch.block(Vector3.ZERO,Vector3(0.34,0.044,1.64),PAPER)
		scratch.block(U * 0.022,Vector3(0.36,0.042,0.19),INK,Basis(U,side * 0.37))
		var contact: Node3D = display(rail,"Score%d" % i,scratch,edge(rail,onset[i],side,0.09) + U * 0.557)
		stations.append({"at":onset[i],"key":key,"y":p.y,"lamp":bulbs,"letter":label,"score":contact})
	# 7th ("七") off-road counting plaque right behind Fem (160.803s) in exact cadence (161.700s, right side) for Crown #2 Sign (0 collision)
	var crownTerracePos: Vector3 = edge(rail, 161.700, 1, 2.49)
	banks.block(crownTerracePos - U * 0.16, Vector3(4.36, 0.32, 3.20), INK)
	banks.block(crownTerracePos - X * 2.13 - U * 0.165, Vector3(0.10, 0.33, 3.16), GOLD)
	banks.block(crownTerracePos - U * 0.48, Vector3(4.52, 0.32, 3.34), PEWTER)
	banks.block(crownTerracePos - U * 0.92, Vector3(3.80, 0.56, 2.74), INK)
	display(rail, "EngravedContacts", banks)
	var flash: Relief = Relief.new()
	flash.block(Vector3.ZERO,Vector3(8.14,0.006,0.22),Color("ff3349"))
	flash.block(-Z * 0.38, Vector3(8.14,0.005,0.053), Color("911446"))
	counterSweep = display(rail, "Scanline",flash)
	receiver = rail
	var exitReach: float = (4.45 * 0.5 + 1.08) / float(road.speed)
	var exitEnv: Vector2 = road.rangeAt(162.02 - exitReach, 162.02 + exitReach)
	for side: int in [-1,1]:
		var exitTip: float = (exitEnv.y + 0.94) if side > 0 else INF
		road.barrier(162.02,side,4.45,1.19,0.64, PLUM,ROSE, 0.0, -1.0, exitTip)

func updateCounter(time: float) -> void:
	if not receiver.visible:
		return
	for i: int in range(stations.size()):
		var key: Dictionary = stations[i]
		var since: float = minf(time,161.75) - float(countCues[i]["start"])
		var tap: float = road.hitAt(key["at"])
		var down: float = afterTap(tap,time,0.07)
		key["key"].position.y = key["y"] - 0.19 * down
		key["score"].visible = tap >= 0.0 and time >= tap and time < 161.75
		key["score"].scale.z = maxf(0.001,down)
		key["letter"].modulate = ROSE if time >= 161.75 else (PAPER if since >= 0.0 else PEWTER)
		key["letter"].scale = Vector3.ONE * (1.0 + 0.16 * exp(-pow(since / 0.13, 2.0)))
		for j: int in range(i+1):
			var lamp: Node3D = key["lamp"][j]
			lamp.visible = since >= (0.041 * j if i == 2 else 0.0)
	counterSweep.visible = time >= 161.75 and time < 162.18
	if counterSweep.visible:
		counterSweep.position = atTime(receiver,lerpf(161.65,162.61,smoothstep(161.75,162.18,time))) + U * 0.005

func modelAt(i: int, tone: Color) -> Relief:
	var kit: Relief = Relief.new()
	match i:
		0:
			processor(kit,U * 0.57,0.89, tone)
		1:
			kit.ring(U * 1.68,1.65,0.12,GOLD,true)
			kit.ring(U * 1.68,1.78,0.12,tone)
			kit.drum(U * 1.34,0.45,0.6,PAPER,12)
			kit.drum(U * 1.5 + X * 1.65,0.24,0.32,ROSE,10)
		2:
			for k: int in range(15):
				var x: float = -1.85 + k * 0.25
				kit.beam(Vector3(x,1.74 + sin(x*2),0),Vector3(x+0.25,1.74+sin((x+0.25)*2),0),0.19,tone)
			kit.block(Vector3(0,0.42,0),Vector3(3.75,0.14,0.15),GOLD)
		3:
			kit.drum(Vector3.ZERO,1.36,0.71,tone,16,1.18)
			kit.drum(U * 0.71,1.62,0.73,tone,16,0.82)
			kit.drum(U * 1.44,1.27,0.055,Color("ff946b"),16)
			for j: int in range(5):
				var ray: Basis = Basis(U,TAU*j/5.0)
				kit.block(U * 1.56 + ray.x * 0.66,Vector3(0.43,0.08,0.21),PAPER,ray)
				kit.block(U * 0.07 + ray.x * 1.55,Vector3(1.24,0.12,0.45),Color("75a88c"),ray)
		4:
			kit.ring(U * 1.53,1.47,0.2,tone,true)
			for j: int in range(12):
				var v: Vector3 = X.rotated(Z,j * PI / 6.0)
				kit.beam(U*1.53 + v*1.07,U*1.53 + v*1.37,0.1,GOLD)
		5:
			kit.block(U * 0.46,Vector3(1.53,0.94,1.2),INK)
			kit.block(U * 1.08,Vector3(2.33,0.31,1.94),tone)
			kit.block(U * 1.96-Z*0.94,Vector3(2.34,1.63,0.27),tone,Basis(X,-0.09))
			for side: int in [-1,1]:
				kit.block(U * 1.6 + X * side * 1.04,Vector3(0.18,0.13,1.93),GOLD)
		6:
			for j: int in range(6):
				kit.block(Vector3(-1.3+j*0.53,1.4+sin(j*2.3)*0.57,0.36*sin(j)),Vector3(0.47,0.47,0.47),tone if j%2 else GOLD,Basis(Z,0.44*j))
			kit.block(U*0.54,Vector3(3.6,0.4,1.5),INK)
		7:
			for j: int in range(4):
				kit.block(U * (0.23 + 0.79 * j),Vector3(3.91,0.43,0.21),tone)
			for j: int in range(6):
				kit.block(X * (-1.86 + 0.744 * j) + U * 1.36,Vector3(0.2,2.65,0.21),tone)
	return kit

func minimalMemoryEcho(kindIdx: int) -> Relief:
	var kit: Relief = Relief.new()
	match kindIdx:
		0:
			# Minimalist floating sine-wave line sculpture (Ch.02/03 echo)
			var waveCol: Color = Color("448ba8")
			for k: int in range(16):
				var x0: float = -1.68 + float(k) * 0.21
				var x1: float = x0 + 0.21
				kit.beam(Vector3(x0, 1.45 + sin(x0 * 1.9) * 0.72, 0.0), Vector3(x1, 1.45 + sin(x1 * 1.9) * 0.72, 0.0), 0.13, waveCol)
			kit.block(Vector3(0.0, 1.45, 0.0), Vector3(0.24, 0.24, 0.24), GOLD, Basis(Z, PI * 0.25))
		1:
			# Gossamer twin orbital rings (Ch.02 dimension/circle echo)
			kit.ring(U * 1.55, 1.42, 0.105, GOLD, true, 28)
			kit.ring(U * 1.55, 1.12, 0.09, Color("5eb6cc"), false, 24)
			kit.block(U * 1.55, Vector3(0.24, 0.24, 0.24), PAPER, Basis(U, PI * 0.25) * Basis(X, PI * 0.25))
		_:
			# Open wireframe crystal diamond (Ch.05/08 soul echo)
			var crystalCol: Color = Color("dc6a7e")
			var center: Vector3 = U * 1.55
			var top: Vector3 = center + U * 1.25
			var bot: Vector3 = center - U * 1.25
			var eq: Array[Vector3] = [center + X * 0.98, center + Z * 0.98, center - X * 0.98, center - Z * 0.98]
			for j: int in range(4):
				var a: Vector3 = eq[j]
				var b: Vector3 = eq[(j + 1) % 4]
				kit.beam(top, a, 0.095, crystalCol)
				kit.beam(bot, a, 0.095, crystalCol)
				kit.beam(a, b, 0.082, GOLD)
			kit.block(center, Vector3(0.36, 0.36, 0.36), GOLD, Basis(U, PI * 0.25) * Basis(X, PI * 0.25))
	return kit

func makeRecovery() -> void:
	var hall: Node3D = chapter("WorldRestore",167.7,159.15,178.4)
	# Ch.07 memory echoes, centered RewindChronometerArch & containment rib-vaults are authored in ExecutionEchoStage.gd.
	road.barrier(163.159,outerSide(163.159),3.7,1.6,0.68,INK,Color("badae9"),1.36,163.669)
	for side: int in [-1,1]:
		var a: Vector3 = hall.to_local(road.joinAt(road.JOIN_START))
		var b: Vector3 = hall.to_local(road.joinAt(road.JOIN_END))
		var seam: Vector3 = (a+b)*0.5
		var lip: Vector3 = X*side*road.JOIN_SPAN
		var far: Vector3 = lip
		var deck: StaticBody3D = StaticBody3D.new()
		deck.name = "RejoiningDeck%d" % side
		deck.collision_layer = 2
		deck.collision_mask = 0
		add_child(deck)
		deck.transform = Transform3D(FRAME,hall.to_global(seam))
		var surface: Relief = Relief.new()
		var color: Color = Color("e4ecf2") if side > 0 else Color("d8e3ec")
		surface.panel(a-seam,b-seam,b+far-seam,a+lip-seam,color)
		var shape: CollisionShape3D = road.addFaces(deck,surface.vertices)
		var faces: PackedVector3Array = deck.global_transform * surface.vertices
		var first: int = level.floorSurfaces.size()
		# Register the full travel envelope, then keep the two contact triangles on the moving half.
		for i: int in [0,3]:
			var travel: Vector3 = ACROSS*side*3.0
			var lo: Vector3 = faces[i].min(faces[i+1]).min(faces[i+2])
			var hi: Vector3 = faces[i].max(faces[i+1]).max(faces[i+2])
			level.registerFloorSurface(PackedVector3Array([lo.min(lo+travel),hi.max(hi+travel),faces[i]]))
			level.floorSurfaces[first+i/3] = faces.slice(i,i+3)
		var skirtColor: Color = Color("96a8b8")
		for pair: Array in [[a,b],[a+lip,b+far],[a,a+lip],[b,b+far]]:
			var p: Vector3 = pair[0]-seam
			var q: Vector3 = pair[1]-seam
			surface.panel(p,q,q-U*2.0,p-U*2.0,skirtColor)
		var view: MeshInstance3D = display(deck,"Platform",surface)
		level.floorMeshPairs.append({"view":view,"collider":shape,"style":"rejoining-deck","start":road.JOIN_START,"end":road.JOIN_END})
		var half: Relief = Relief.new()
		half.block(X*side*0.06+U*0.004,Vector3(0.06,0.005,3.53),GOLD)
		var contact: Relief = Relief.new()
		contact.block(Vector3.ZERO,Vector3(0.18,0.025,0.42),GOLD)
		display(deck,"Connection",half)
		joints.append({"side":side,"p":deck.position,"half":deck,"tip":display(deck,"Coupling",contact),"first":first,"faces":faces})
	var landing: Relief = Relief.new()
	for side: int in [-1,1]:
		var q: Vector3 = edge(hall,177.38,side,-0.44) + U * 0.11
		landing.block(q,Vector3(0.36,0.18,3.8),GOLD)
	rewindGate = display(hall,"LandingPins",landing)
	rewindGate.visible = false

func updateRecovery(time: float) -> void:
	var opening: float = smoothstep(161.0,162.0,time) * (1.0-smoothstep(171.2,172.01,time))
	var pull: float = smoothstep(172.59,172.88,time)
	var loss: float = smoothstep(172.88,173.32,time)
	var tipKey: Vector3 = Vector3(opening, pull, loss)
	for joint: Dictionary in joints:
		var side: float = joint["side"]
		var move: Vector3 = ACROSS*side*opening*3.0
		var deck: StaticBody3D = joint["half"]
		var targetPos: Vector3 = (joint["p"] as Vector3) + move
		if deck.position != targetPos:
			deck.position = targetPos
			for i: int in [0,3]:
				var face: PackedVector3Array = joint["faces"].slice(i,i+3)
				for j: int in range(3):
					face[j] += move
				level.floorSurfaces[joint["first"]+i/3] = face
		if joint.get("lastTipKey", Vector3(-1.0, -1.0, -1.0)) != tipKey:
			joint["lastTipKey"] = tipKey
			joint["tip"].position = X*side*(2.03-1.44*pull+1.52*loss) + Z*0.74 + U*0.008
			joint["tip"].scale = Vector3.ONE * maxf(0.001,(1.0-opening)*(1.0-loss))
	if time < 159.15 or time > 178.4:
		return
	if rewindGate.visible:
		rewindGate.visible = false

func makeNotebook() -> void:
	var page: Node3D = chapter("ExerciseBook",181.4,173.7,189.4)
	var binding: Relief = Relief.new()
	for i: int in range(19):
		var p: Vector3 = edge(page,177.7+i*0.323,-1,0.83)
		binding.ring(p,1.05,0.14,GOLD,true,14)
		binding.block(p-U*0.58-X*0.13,Vector3(1.89,0.22,3.24),PLUM)
		binding.block(p-U*0.23-X*0.13,Vector3(1.85,0.42,3.22),MILK)
	display(page,"Spiral",binding)
	var problems: Array[String] = ["f(0) = 1", "x² + y² = 1", "lim  1/x  →  0"]
	var starts: PackedFloat64Array = [178.388,178.805,179.536,180.234,180.921,181.152,182.1,182.511,183.034,183.68,183.936,184.602,184.826]
	for i: int in range(starts.size()):
		var t: float = starts[i]
		var side: int = outerSide(t)
		var stop: StaticBody3D = road.barrier(t, side, 2.43 if i<6 else 1.97, 1.54, 0.55, PLUM if i%2 else PEWTER, GOLD, 1.32)
		var clip: Relief = Relief.new()
		if i < 6:
			clip.block(Vector3(0,0.085,0),Vector3(1.48,0.17,2.32),ROSE if i%2 else INK)
			clip.beam(X*-0.61-Z*0.94,X*0.61-Z*0.94,0.105,GOLD)
			drawArc(clip,Z*0.21,0.43,0,PI,0.094,PAPER,false,10)
			clip.beam(X*0.43+Z*0.21,X*0.43-Z*0.71,0.092,PAPER)
			clip.beam(-X*0.43+Z*0.21,-X*0.43-Z*0.71,0.092,PAPER)
			if i%2==0:
				var note: Vector3 = edge(page,t-0.26,-side,-0.88)+U*0.038
				var text: Label3D = letters(page,note,problems[i/2],0.76, Color("956d73"))
				text.rotation.y = side*0.11
				var scrap: Label3D = letters(page, note+Z*0.79,["Σ x = 0", "x³ + y = 1", "y = x + 1"][i/2],0.63, Color("a379815c"))
				scrap.rotation.y = side*0.19
		elif i==6:
			clip.ring(U*1.45,1.10,0.17,GOLD,true)
			clip.beam(-X*0.39+U*0.5,-X*0.63-U*0.05,0.18,GOLD)
			clip.beam(X*0.39+U*0.5,X*0.63-U*0.05,0.18,GOLD)
		elif i==7 or i==9:
			var dot: Relief = Relief.new()
			dot.drum(Vector3.ZERO,0.51,0.38,ROSE,12)
			display(stop,"QuestionDot",dot,U*0.56)
			drawArc(clip,U*2.1,0.78,-PI*0.5,PI,0.27,INK,true)
			clip.beam(U*1.33,U*0.83,0.27,INK)
		elif i==8 or i==10:
			for k: int in range(12):
				var a: float = -1.19+k*0.20
				var b: float = a+0.20
				clip.beam(Vector3(0,1.25+sin(a)*1.35,1.23*cos(a)-0.73), Vector3(0,1.25+sin(b)*1.35,1.23*cos(b)-0.73),0.23,PLUM)
		else:
			clip.ring(U*1.1,0.79,0.29,PLUM,true)
			if i==11:
				clip.beam(U*0.28,U*1.94,0.27,ROSE)
		var moving: Node3D = display(stop,"Margin%d" % i,clip,U*0.56)
		exercises.append({"view":moving,"at":t,"side":side})
	for i: int in range(3):
		var t: float = [183.68,184.387,185.27][i]
		var side: int = outerSide(t)
		var q: Vector3 = edge(page,t,-side,-0.61)+U*0.042
		var gap: Relief = Relief.new()
		gap.block(Vector3.ZERO,Vector3(2.96,0.024,1.37),Color("dfb8ab"))
		gap.block(U*0.018,Vector3(2.78,0.025,1.21),PAPER)
		display(page,"EmptyAnswer",gap,q)
		var response: Node3D = letters(page,q+U*0.053,["x = 1","y = 0","= 1"][i],0.88,PLUM)
		solutions.append({"view":response,"at":t})
	var rule: Relief = Relief.new()
	rule.block(Vector3.ZERO,Vector3(0.084,0.003,3.21),PLUM)
	pencil = display(page,"ExtendedEquals",rule,atTime(page,185.43)+U*0.005)

func updateNotebook(time: float) -> void:
	if time < 173.7 or time > 189.4:
		return
	for i: int in range(exercises.size()):
		var e: Dictionary = exercises[i]
		var node: Node3D = e["view"]
		var t: float = e["at"]
		var open: float = 1.0-smoothstep(t-1.28,t-0.59,time)
		if i<6:
			node.rotation.z = open * float(e["side"]) * 0.86
			node.position.y = 0.56+open*0.74
		elif i==7 or i==9:
			node.position.y = 0.56+0.43*(1.0-open)
		elif i==8 or i==10:
			node.rotation.y = float(e["side"]) * (open*0.93+0.18)
	for slot: Dictionary in solutions:
		var reveal: float = afterTap(road.hitAt(slot["at"]),time,0.12)
		slot["view"].visible = reveal > 0.0
		slot["view"].scale.x = maxf(0.001,reveal)
	pencil.scale.z = maxf(0.001,afterTap(road.hitAt(185.27),time,0.26))

func lobeWidth(angle: float) -> float:
	var v: float = sin(angle)
	return 1.139028165*v*v*v

func chartPoint(angle: float, side: int) -> Vector3:
	var x: float = lobeWidth(angle)
	var u: float = pow(absf(x),2.0/3.0)
	var y: float = 0.5*(u + signf(cos(angle))*sqrt(maxf(0.0,u*u+4.0-4.0*x*x)))
	return atTime(ruledSheet,187.06+y*1.2)+U*0.059+X*(side*x*4.95)

func cageFoot(t: float, side: int) -> Vector3:
	var u: float = clampf((t-185.48)/6.93,0.0,1.0)
	var desired: float = 2.54 + 2.53*lobeWidth(acos(2.0*u-1.0))
	var mid: Vector3 = road.sampleAt(t)
	var extent: Vector2 = road.rangeAt(t-0.235,t+0.235)
	var far: float = extent.y if side>0 else -extent.x
	var margin: float = far - side*(mid-road.origin).dot(ACROSS) + 1.62
	return ruledSheet.to_local(mid) + X*side*maxf(desired,margin)

func makeHeart() -> void:
	ruledSheet = chapter("Algebra", 188.5, 181.6, 194.35)
	spineOffset = level.routePosition(186.918)
	spineNormal = (ACROSS - ALONG * 0.088).normalized()
	firstReflected = level.turns.bsearch(185.55)
	var path: Relief = Relief.new()
	path.block(Vector3.ZERO, Vector3(0.18, 0.006, 1.0), Color("f29eb6"))
	for i: int in range(15):
		var view: MeshInstance3D = display(ruledSheet, "EchoLine%d" % i, path)
		imprints.append(view)
	for side: int in [-1, 1]:
		makeHeartWalls(side)
	makeFreedomDoor()
	makeFreedomWingsAndClamps()
	buildHeartShatterDebris()

func addQuadWithNormal(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uvA: Vector2, uvB: Vector2, uvC: Vector2, uvD: Vector2, col: Color) -> void:
	var n: Vector3 = (b - a).cross(d - a)
	if n.length_squared() < 0.000001:
		n = U
	else:
		n = n.normalized()
	st.set_normal(n)
	st.set_color(col)
	st.set_uv(uvA); st.add_vertex(a)
	st.set_uv(uvB); st.add_vertex(b)
	st.set_uv(uvC); st.add_vertex(c)
	st.set_uv(uvA); st.add_vertex(a)
	st.set_uv(uvC); st.add_vertex(c)
	st.set_uv(uvD); st.add_vertex(d)

func islandWallFoot(t: float, side: int, islandId: int) -> Vector3:
	var mid: Vector3 = road.sampleAt(t)
	var latOffset: float = 2.95
	if islandId == 7:
		# Flair cleanly outside Island 7's Freedom Gate terrace (|lx|=5.95m near 189.70s), tapering smoothly to +/-3.15m along Island 7 approach/exit
		var gateProx: float = exp(-pow((t - 189.62) / 0.34, 2.0))
		latOffset = lerpf(3.15, 5.98, gateProx)
	else:
		# Island 9 LO-O-OVE ruby gallery flanking Island 9 cleanly at +/-2.75m outside its 1.32m path
		var u9: float = clampf((t - 191.22) / 1.30, 0.0, 1.0)
		latOffset = lerpf(2.85, 2.55, u9)
	var basePt: Vector3 = ruledSheet.to_local(mid)
	var routeLocalX: float = ruledSheet.to_local(level.routePosition(t)).x
	if islandId == 9:
		basePt.x = routeLocalX
	return basePt + X * (float(side) * latOffset)

func makeHeartWalls(side: int) -> void:
	# Segmented serene Fresnel crystal glass galleries anchored strictly to Island 7 (Freedom Sanctuary) & Island 9 (LO-O-OVE), zero gap spanning!
	var segments: Array[Dictionary] = [
		{"island": 7, "t0": 188.94, "t1": 190.42, "segs": 14, "bays": 2.4, "hTop": 4.55},
		{"island": 9, "t0": 191.22, "t1": 192.52, "segs": 14, "bays": 2.2, "hTop": 4.65},
	]
	var wallTint: Color = BLUSH_CRYSTAL if side > 0 else ICE_LILAC
	for segSpec: Dictionary in segments:
		var islId: int = int(segSpec["island"])
		var tA: float = float(segSpec["t0"])
		var tB: float = float(segSpec["t1"])
		var segCount: int = int(segSpec["segs"])
		var bayRepeat: float = float(segSpec["bays"])
		var hTop: float = float(segSpec["hTop"])
		var originLocal: Vector3 = islandWallFoot((tA + tB) * 0.5, side, islId)
		var wallRoot: Node3D = groupAt(ruledSheet, "CrystalWallRoot_I%d_%d" % [islId, side], originLocal)
		var wallSt: SurfaceTool = SurfaceTool.new()
		wallSt.begin(Mesh.PRIMITIVE_TRIANGLES)
		var profY: PackedFloat32Array = PackedFloat32Array([0.0, hTop * 0.44, hTop])
		var profOut: PackedFloat32Array = PackedFloat32Array([0.0, 0.36, 0.14])
		var profV: PackedFloat32Array = PackedFloat32Array([0.0, 0.44, 1.0])
		for sIdx: int in range(segCount):
			var u0: float = float(sIdx) / float(segCount)
			var u1: float = float(sIdx + 1) / float(segCount)
			var f0: Vector3 = islandWallFoot(lerpf(tA, tB, u0), side, islId) - originLocal
			var f1: Vector3 = islandWallFoot(lerpf(tA, tB, u1), side, islId) - originLocal
			var uvX0: float = u0 * bayRepeat
			var uvX1: float = u1 * bayRepeat
			for bandIdx: int in range(2):
				var p00: Vector3 = f0 + X * (float(side) * profOut[bandIdx]) + U * profY[bandIdx]
				var p10: Vector3 = f1 + X * (float(side) * profOut[bandIdx]) + U * profY[bandIdx]
				var p11: Vector3 = f1 + X * (float(side) * profOut[bandIdx + 1]) + U * profY[bandIdx + 1]
				var p01: Vector3 = f0 + X * (float(side) * profOut[bandIdx + 1]) + U * profY[bandIdx + 1]
				addQuadWithNormal(wallSt, p00, p10, p11, p01, Vector2(uvX0, profV[bandIdx]), Vector2(uvX1, profV[bandIdx]), Vector2(uvX1, profV[bandIdx + 1]), Vector2(uvX0, profV[bandIdx + 1]), wallTint)

		var wallMat: ShaderMaterial = ShaderMaterial.new()
		wallMat.shader = CAGE_SHADER
		wallMat.set_shader_parameter(&"uOpen", 0.0)
		wallMat.set_shader_parameter(&"uLockStage", 0.0)
		wallMat.set_shader_parameter(&"uBeatFlash", 0.0)
		wallMat.set_shader_parameter(&"uSongTime", 190.0)
		wallMat.set_shader_parameter(&"uSideSign", float(side))
		wallMat.set_shader_parameter(&"uStyleMode", 0.0)

		var wallView: MeshInstance3D = MeshInstance3D.new()
		wallView.name = "CrystalFresnelWall_I%d_%d" % [islId, side]
		wallView.mesh = wallSt.commit()
		wallView.material_override = wallMat
		wallView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wallRoot.add_child(wallView)
		crystalWalls.append({"root": wallRoot, "wall": wallView, "mat": wallMat, "side": side, "island": islId, "base": originLocal})

func addFreedomDiamond(mesh: Relief, center: Vector3, radius: float, halfH: float, topCol: Color, botCol: Color) -> void:
	var apex: Vector3 = center + U * halfH
	var nadir: Vector3 = center - U * halfH
	var ringPts: Array[Vector3] = [
		center + X * radius,
		center + Z * radius,
		center - X * radius,
		center - Z * radius,
	]
	for idx: int in range(4):
		var a: Vector3 = ringPts[idx]
		var b: Vector3 = ringPts[(idx + 1) % 4]
		var shadeTop: Color = topCol if idx % 2 == 0 else topCol.darkened(0.14)
		var shadeBot: Color = botCol if idx % 2 == 0 else botCol.darkened(0.18)
		mesh.facet(apex, b, a, shadeTop)
		mesh.facet(nadir, a, b, shadeBot)

func makeFreedomDoorLeafMesh(dirSign: float, leafW: float, leafH: float) -> Relief:
	var leaf: Relief = Relief.new()
	var midX: float = dirSign * (leafW * 0.5)
	var halfY: float = leafH * 0.5
	# Solid alabaster door slab with front & rear coffered relief panels
	leaf.block(Vector3(midX, halfY, 0.0), Vector3(leafW, leafH, 0.18), Color("f5efe9"))
	for faceZ: float in [-0.10, 0.10]:
		leaf.block(Vector3(midX, halfY + 0.06, faceZ), Vector3(leafW - 0.58, leafH - 0.84, 0.04), IVORY)
		leaf.block(Vector3(midX, halfY + 0.06, faceZ * 1.15), Vector3(leafW - 0.92, leafH - 1.24, 0.03), Color("efe8f2"))
		leaf.beam(Vector3(dirSign * 0.24, 0.34, faceZ * 1.25), Vector3(dirSign * (leafW - 0.22), 0.34, faceZ * 1.25), 0.075, GOLD)
		leaf.beam(Vector3(dirSign * 0.24, leafH - 0.30, faceZ * 1.25), Vector3(dirSign * (leafW - 0.22), leafH - 0.30, faceZ * 1.25), 0.075, GOLD)
		leaf.beam(Vector3(dirSign * (leafW - 0.16), 0.28, faceZ * 1.25), Vector3(dirSign * (leafW - 0.16), leafH - 0.24, faceZ * 1.25), 0.065, GOLD)
		# Sculpted vertical gold door handle near center meeting stile
		leaf.block(Vector3(dirSign * (leafW - 0.38), 2.15, faceZ * 1.65), Vector3(0.11, 0.56, 0.09), GOLD)
	# Soft cyan luminous edge strip along meeting stile
	leaf.block(Vector3(dirSign * (leafW - 0.03), halfY, 0.0), Vector3(0.06, leafH - 0.18, 0.10), SKY)
	return leaf

func makeFreedomDoor() -> void:
	# Road-integrated white-gold-cyan Freedom Gate straddling 189.70s ("Though you're free"), zero physics colliders.
	# Clear aperture x in [-3.45, +3.45] (6.90m wide), y in [0.0, 5.20m], >= 2.30m clear of player trajectory & turns.
	freedomDoorBasePos = atTime(ruledSheet, 189.70)
	freedomDoorRoot = groupAt(ruledSheet, "FreedomDoorMonolith", freedomDoorBasePos)
	freedomDoorMat = ceramic.duplicate() as StandardMaterial3D
	# Keep alpha mode fixed from build time with depth writes so StartPage prewarms the exact shader
	# and zero runtime shader recompiles occur when the gate fades out at 190.02..190.38s.
	freedomDoorMat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	freedomDoorMat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	freedomSentinelCrystals.clear()

	var stoneShadow: Color = Color("dcd3e4")
	var stoneMid: Color = Color("ece4f0")
	var warmAlabaster: Color = Color("f6f0ea")
	var openHalf: float = 3.45
	var pierCenterX: float = 4.02
	var pierW: float = 1.14
	var lintelY: float = 5.05

	var frame: Relief = Relief.new()
	# 1. Flush road-inlaid threshold sill (paper-thin, non-blocking, grounds gate directly into road surface)
	frame.block(Vector3(0.0, 0.011, 0.0), Vector3(9.10, 0.022, 1.26), stoneMid)
	frame.block(Vector3(0.0, 0.016, 0.0), Vector3(6.92, 0.016, 0.78), IVORY)
	for edgeZ: float in [-0.58, 0.58]:
		frame.block(Vector3(0.0, 0.018, edgeZ), Vector3(8.90, 0.020, 0.085), GOLD)
	frame.block(Vector3(0.0, 0.017, 0.0), Vector3(6.84, 0.018, 0.06), SKY)

	# 2. Heavy twin gatehouse piers, deep abyssal footings, stepped outer wing-walls & forward approach balustrades
	for side: int in [-1, 1]:
		var s: float = float(side)
		var px: float = s * pierCenterX
		# Flush-seated marble plinth anchoring pier seamlessly into Island 7's floating sanctuary terrace (0 protruding stilts!)
		frame.block(Vector3(px, -0.09, 0.0), Vector3(pierW + 0.28, 0.18, 1.62), stoneShadow)
		# Stepped base plinth + gold collar
		frame.block(Vector3(px, 0.21, 0.0), Vector3(pierW + 0.20, 0.42, 1.54), stoneMid)
		frame.block(Vector3(px, 0.47, 0.0), Vector3(pierW + 0.12, 0.10, 1.44), GOLD)
		# Main architectural pier column (inner face at |x|=3.45m, outer face at |x|=4.59m)
		frame.block(Vector3(px, 2.78, 0.0), Vector3(pierW, 4.52, 1.24), IVORY)
		# Front & rear fluted pilaster reliefs + gold vertical trim channels
		for faceZ: float in [-0.64, 0.64]:
			frame.block(Vector3(px, 2.78, faceZ), Vector3(0.68, 4.18, 0.10), warmAlabaster)
			frame.beam(Vector3(s * (openHalf + 0.10), 0.50, faceZ * 0.94), Vector3(s * (openHalf + 0.10), lintelY + 0.04, faceZ * 0.94), 0.10, GOLD)
			frame.beam(Vector3(s * (pierCenterX + 0.48), 0.50, faceZ * 0.94), Vector3(s * (pierCenterX + 0.48), lintelY + 0.04, faceZ * 0.94), 0.085, GOLD)
			# Properly tucked inner corner arch spandrels (/ on left, \ on right) flush against pier & lintel
			frame.block(Vector3(s * 3.22, lintelY - 0.28, faceZ * 0.72), Vector3(0.64, 0.20, 0.26), IVORY, Basis(Z, -s * deg_to_rad(45.0)))
			frame.block(Vector3(s * 3.18, lintelY - 0.32, faceZ * 0.80), Vector3(0.58, 0.07, 0.10), GOLD, Basis(Z, -s * deg_to_rad(45.0)))
		# Pier capital abacus
		frame.block(Vector3(px, 4.95, 0.0), Vector3(pierW + 0.28, 0.22, 1.50), stoneMid)
		frame.block(Vector3(px, 5.08, 0.0), Vector3(pierW + 0.34, 0.08, 1.56), GOLD)

		# Stepped outer buttress wing-walls seated squarely on Island 7's marble terrace (|x| <= 5.80m)
		frame.block(Vector3(s * 4.98, 0.15, 0.0), Vector3(0.92, 0.30, 1.06), stoneShadow)
		frame.block(Vector3(s * 4.98, 1.66, 0.0), Vector3(0.84, 2.74, 0.96), stoneMid)
		frame.block(Vector3(s * 4.98, 3.08, 0.0), Vector3(0.92, 0.10, 1.04), GOLD)
		frame.block(Vector3(s * 5.52, 0.91, 0.0), Vector3(0.56, 1.82, 0.80), stoneShadow)
		frame.block(Vector3(s * 5.52, 1.86, 0.0), Vector3(0.62, 0.09, 0.86), SKY)

		# Forward-reaching low approach parapet + crystal sentinel pedestal seated cleanly on Island 7 terrace (z = +2.38m <= +2.90m)
		var railX: float = s * 4.58
		frame.block(Vector3(railX, 0.30, 1.48), Vector3(0.36, 0.60, 1.56), stoneMid)
		frame.block(Vector3(railX, 0.63, 1.48), Vector3(0.42, 0.08, 1.62), GOLD)
		# Sentinel pedestal at z = +2.38m
		frame.block(Vector3(railX, 0.05, 2.38), Vector3(0.76, 0.14, 0.76), stoneShadow)
		frame.block(Vector3(railX, 0.44, 2.38), Vector3(0.66, 0.88, 0.66), IVORY)
		frame.block(Vector3(railX, 0.91, 2.38), Vector3(0.74, 0.08, 0.74), GOLD)
		frame.block(Vector3(railX, 0.97, 2.38), Vector3(0.48, 0.05, 0.48), SKY)

	# 3. Grand layered entablature, stepped pediment crown & cyan top trim (y = 5.05..6.06m)
	frame.block(Vector3(0.0, 5.30, 0.0), Vector3(9.55, 0.50, 1.38), IVORY)
	# Crisp gold soffit trim flush beneath the main lintel (no floating bar!)
	frame.block(Vector3(0.0, 5.03, 0.0), Vector3(6.90, 0.08, 0.86), GOLD)
	for faceZ: float in [-0.71, 0.71]:
		frame.block(Vector3(0.0, 5.30, faceZ), Vector3(8.88, 0.11, 0.08), GOLD)
		frame.beam(Vector3(-4.84, 5.76, faceZ * 1.12), Vector3(4.84, 5.76, faceZ * 1.12), 0.10, SKY)
	frame.block(Vector3(0.0, 5.65, 0.0), Vector3(10.05, 0.20, 1.60), stoneMid)
	# Gold outer cornice end-caps echoing the original white-gold-cyan lintel signature
	for side: int in [-1, 1]:
		frame.block(Vector3(float(side) * 4.94, 5.55, 0.0), Vector3(0.24, 0.58, 1.64), GOLD)
	# Central stepped inscription pedestal supporting "lim -> inf"
	frame.block(Vector3(0.0, 5.88, 0.0), Vector3(5.60, 0.26, 1.24), IVORY)
	frame.block(Vector3(0.0, 6.04, 0.0), Vector3(5.74, 0.09, 1.30), SKY)

	var frameView: MeshInstance3D = display(freedomDoorRoot, "DoorFrame", frame)
	frameView.material_override = freedomDoorMat

	# Hovering faceted cyan-ivory crystal sentinels above the twin approach pedestals
	for side: int in [-1, 1]:
		var s: float = float(side)
		var crystalNode: Node3D = groupAt(freedomDoorRoot, "SentinelCrystal_%d" % (side + 1), Vector3(s * 4.58, 1.54, 2.38))
		var gemRelief: Relief = Relief.new()
		addFreedomDiamond(gemRelief, Vector3.ZERO, 0.27, 0.44, Color("c4fbff"), Color("5fd4ec"))
		var gemView: MeshInstance3D = display(crystalNode, "CrystalMesh", gemRelief)
		gemView.material_override = freedomDoorMat
		freedomSentinelCrystals.append(crystalNode)

	# 4. Grand double-leaf alabaster & gold doors hinged cleanly at |x| = 3.40m, swinging forward (-Z) & wide outward
	var leafW: float = 3.36
	var leafH: float = 4.92
	freedomDoorLeaf = groupAt(freedomDoorRoot, "DoorLeafLeft", Vector3(-3.40, 0.04, -0.06))
	var leftLeafView: MeshInstance3D = display(freedomDoorLeaf, "LeafMeshLeft", makeFreedomDoorLeafMesh(1.0, leafW, leafH))
	leftLeafView.material_override = freedomDoorMat

	freedomDoorRightLeaf = groupAt(freedomDoorRoot, "DoorLeafRight", Vector3(3.40, 0.04, -0.06))
	var rightLeafView: MeshInstance3D = display(freedomDoorRightLeaf, "LeafMeshRight", makeFreedomDoorLeafMesh(-1.0, leafW, leafH))
	rightLeafView.material_override = freedomDoorMat

	# 5. Soft white-gold-cyan portal light curtain (shines through ajar gap, clears completely as doors throw open!)
	freedomCurtainMat = ShaderMaterial.new()
	freedomCurtainMat.shader = CAGE_SHADER
	freedomCurtainMat.set_shader_parameter(&"uOpen", 0.0)
	freedomCurtainMat.set_shader_parameter(&"uStyleMode", 2.0)
	freedomCurtainMat.set_shader_parameter(&"uSongTime", 189.0)

	var veilSt: SurfaceTool = SurfaceTool.new()
	veilSt.begin(Mesh.PRIMITIVE_TRIANGLES)
	addQuadWithNormal(veilSt, Vector3(-3.36, 0.04, -0.02), Vector3(3.36, 0.04, -0.02), Vector3(3.36, 4.96, -0.02), Vector3(-3.36, 4.96, -0.02), Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0), IVORY)
	freedomDoorCurtain = MeshInstance3D.new()
	freedomDoorCurtain.name = "PortalLightCurtain"
	freedomDoorCurtain.mesh = veilSt.commit()
	freedomDoorCurtain.material_override = freedomCurtainMat
	freedomDoorCurtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	freedomDoorRoot.add_child(freedomDoorCurtain)

	# 6. Subtle threshold light spill flush with full portal opening width (softly disappears before crossing)
	freedomCarpetMat = ShaderMaterial.new()
	freedomCarpetMat.shader = CAGE_SHADER
	freedomCarpetMat.set_shader_parameter(&"uOpen", 0.0)
	freedomCarpetMat.set_shader_parameter(&"uStyleMode", 2.0)
	freedomCarpetMat.set_shader_parameter(&"uSongTime", 189.0)

	var carpetSt: SurfaceTool = SurfaceTool.new()
	carpetSt.begin(Mesh.PRIMITIVE_TRIANGLES)
	addQuadWithNormal(carpetSt, Vector3(-3.35, 0.024, 0.62), Vector3(3.35, 0.024, 0.62), Vector3(3.65, 0.020, 3.10), Vector3(-3.65, 0.020, 3.10), Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0), IVORY)
	freedomCarpet = MeshInstance3D.new()
	freedomCarpet.name = "FreedomLightCarpet"
	freedomCarpet.mesh = carpetSt.commit()
	freedomCarpet.material_override = freedomCarpetMat
	freedomCarpet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	freedomDoorRoot.add_child(freedomCarpet)

func makeFreedomWingsAndClamps() -> void:
	freedomSideWings.clear()
	loveCurbClamps.clear()
	# #44A: Two slender luminous ivory-rose "Freedom Side-Wings" anchored strictly to Island 7 (188.94..190.42s, 0 collision).
	for side: int in [-1, 1]:
		var wingOrigin: Vector3 = islandWallFoot(189.68, side, 7) + X * (float(side) * 0.25) + U * 0.14
		var wb: Relief = Relief.new()
		var segN: int = 10
		for s: int in range(segN):
			var u0: float = float(s) / float(segN)
			var u1: float = float(s + 1) / float(segN)
			var ta: float = lerpf(188.94, 190.42, u0)
			var tb: float = lerpf(188.94, 190.42, u1)
			var taperA: float = 0.26 + 0.74 * sin(u0 * PI)
			var taperB: float = 0.26 + 0.74 * sin(u1 * PI)
			var inA: Vector3 = islandWallFoot(ta, side, 7) + X * (float(side) * 0.25) + U * 0.14 - wingOrigin
			var inB: Vector3 = islandWallFoot(tb, side, 7) + X * (float(side) * 0.25) + U * 0.14 - wingOrigin
			var outA: Vector3 = inA + X * (float(side) * (1.32 * taperA))
			var outB: Vector3 = inB + X * (float(side) * (1.32 * taperB))
			var thick: Vector3 = U * 0.11
			wb.panel(inA + thick, inB + thick, outB + thick * 0.65, outA + thick * 0.65, IVORY)
			wb.panel(inA, inB, outB, outA, BLUSH_CRYSTAL)
			wb.panel(outA + thick * 0.65, outB + thick * 0.65, outB, outA, BLUSH_CRYSTAL)
			wb.panel(inA + thick, inB + thick, inB, inA, GOLD)
			wb.beam(inA + thick * 1.15, inB + thick * 1.15, 0.055, GOLD)
			wb.beam(outA + thick * 0.75, outB + thick * 0.75, 0.048, BLUSH_CRYSTAL)
			if s % 2 == 1:
				wb.beam(inA + thick * 1.10, outA + thick * 0.75, 0.036, SKY)
		var wingView: MeshInstance3D = display(ruledSheet, "FreedomSideWing_%d" % (side + 1), wb, wingOrigin)
		freedomSideWings.append({
			"node": wingView,
			"base": wingOrigin,
			"side": side,
		})

	# #44B: 3-Beat LO-O-OVE Sculpted Floating Ruby-Gold Crystal Wing-Rails anchored strictly to Island 9 (191.24..192.42s, 0 collision).
	var clampSamples: int = 8
	for side: int in [-1, 1]:
		var sSign: float = float(side)
		var clampOrigin: Vector3 = islandWallFoot(191.82, side, 9) - X * (sSign * 0.24) + U * 0.12
		var clampGroup: Node3D = groupAt(ruledSheet, "LoveCurbClamp_%d" % (side + 1), clampOrigin)
		var bodyBatch: Relief = Relief.new()
		var glowBatch: Relief = Relief.new()
		for sIdx: int in range(clampSamples):
			var u0: float = float(sIdx) / float(clampSamples)
			var u1: float = float(sIdx + 1) / float(clampSamples)
			var tA: float = lerpf(191.24, 192.42, u0)
			var tB: float = lerpf(191.24, 192.42, u1)
			var envA: float = 0.28 + 0.72 * sin(u0 * PI)
			var envB: float = 0.28 + 0.72 * sin(u1 * PI)
			var pA: Vector3 = islandWallFoot(tA, side, 9) - X * (sSign * 0.24) + U * 0.12 - clampOrigin
			var pB: Vector3 = islandWallFoot(tB, side, 9) - X * (sSign * 0.24) + U * 0.12 - clampOrigin
			var inA: Vector3 = pA - X * (sSign * (0.14 * envA))
			var inB: Vector3 = pB - X * (sSign * (0.14 * envB))
			var outA: Vector3 = pA + X * (sSign * (0.46 * envA))
			var outB: Vector3 = pB + X * (sSign * (0.46 * envB))
			var hA: Vector3 = U * (0.34 * envA)
			var hB: Vector3 = U * (0.34 * envB)
			var keelA: Vector3 = -U * (0.30 * envA)
			var keelB: Vector3 = -U * (0.30 * envB)
			# Faceted ruby-obsidian crystal blade rail (no boxy blocks or spindly rods!)
			bodyBatch.panel(inA + hA, inB + hB, outB + hB * 0.55, outA + hA * 0.55, Color("3c183c"))
			bodyBatch.panel(inA + hA, inB + hB, inB, inA, ROSE)
			bodyBatch.panel(inA, inB, pB + keelB, pA + keelA, Color("220e2a"))
			bodyBatch.panel(outA + hA * 0.55, outB + hB * 0.55, pB + keelB, pA + keelA, PLUM)
			bodyBatch.beam(outA + hA * 0.58, outB + hB * 0.58, 0.048, GOLD)
			glowBatch.beam(inA + hA * 0.96, inB + hB * 0.96, 0.068, Color("ff5c8a"))
			glowBatch.beam(inA + hA * 0.45, inB + hB * 0.45, 0.042, IVORY)
		display(clampGroup, "CurbBrackets", bodyBatch)
		var glowView: MeshInstance3D = display(clampGroup, "CurbGlow", glowBatch)
		loveCurbClamps.append({
			"node": clampGroup,
			"glow": glowView,
			"base": clampOrigin,
			"side": side,
		})

func heartShatterHash(seedVal: float) -> float:
	return fposmod(sin(seedVal * 91.7 + 173.3) * 29713.421, 1.0)

func buildGlassShardMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a: Vector3 = Vector3(-0.46, -0.34, 0.0)
	var b: Vector3 = Vector3(0.52, -0.18, 0.0)
	var c: Vector3 = Vector3(0.06, 0.64, 0.0)
	var d: Vector3 = Vector3(-0.34, 0.28, 0.0)
	var colA: Color = Color(1.0, 0.94, 0.98, 0.72)
	var colB: Color = Color(0.82, 0.94, 1.0, 0.66)
	var n: Vector3 = Vector3.BACK
	st.set_normal(n); st.set_color(colA); st.add_vertex(a)
	st.set_normal(n); st.set_color(colB); st.add_vertex(b)
	st.set_normal(n); st.set_color(colA); st.add_vertex(c)
	st.set_normal(n); st.set_color(colA); st.add_vertex(a)
	st.set_normal(n); st.set_color(colA); st.add_vertex(c)
	st.set_normal(n); st.set_color(colB); st.add_vertex(d)
	return st.commit()

func buildClampSplinterMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var topP: Vector3 = Vector3(0.0, 0.0, 0.65)
	var botP: Vector3 = Vector3(0.0, 0.0, -0.65)
	var ringPts: Array[Vector3] = [
		Vector3(0.18, 0.0, 0.0),
		Vector3(0.0, 0.24, 0.0),
		Vector3(-0.18, 0.0, 0.0),
		Vector3(0.0, -0.16, 0.0),
	]
	for i: int in range(4):
		var p0: Vector3 = ringPts[i]
		var p1: Vector3 = ringPts[(i + 1) % 4]
		var nF: Vector3 = (p1 - topP).cross(p0 - topP).normalized()
		if nF.dot(p0 + p1 + topP) < 0.0:
			nF = -nF
		var nB: Vector3 = (p0 - botP).cross(p1 - botP).normalized()
		if nB.dot(p0 + p1 + botP) < 0.0:
			nB = -nB
		st.set_normal(nF); st.set_color(Color.WHITE); st.add_vertex(topP)
		st.set_normal(nF); st.set_color(Color(0.90, 0.90, 0.90, 1.0)); st.add_vertex(p1)
		st.set_normal(nF); st.set_color(Color(0.84, 0.84, 0.84, 1.0)); st.add_vertex(p0)
		st.set_normal(nB); st.set_color(Color(0.72, 0.72, 0.72, 1.0)); st.add_vertex(botP)
		st.set_normal(nB); st.set_color(Color(0.82, 0.82, 0.82, 1.0)); st.add_vertex(p0)
		st.set_normal(nB); st.set_color(Color(0.76, 0.76, 0.76, 1.0)); st.add_vertex(p1)
	return st.commit()

func buildHeartShatterDebris() -> void:
	glassShatterShards.clear()
	clampShatterShards.clear()
	# 40 Translucent Sharp Crystal Glass Wall Shards along Island 9 left & right Fresnel galleries
	for side: int in [-1, 1]:
		var sF: float = float(side)
		for row: int in range(2):
			for colIdx: int in range(10):
				var seedIdx: float = float((side + 2) * 31 + row * 13 + colIdx)
				var u: float = (float(colIdx) + 0.2 + 0.6 * heartShatterHash(seedIdx * 1.3)) / 10.0
				var tSample: float = lerpf(191.22, 192.52, u)
				var footPt: Vector3 = islandWallFoot(tSample, side, 9)
				var hY: float = lerpf(0.65, 2.15, heartShatterHash(seedIdx * 2.1)) if row == 0 else lerpf(2.35, 4.35, heartShatterHash(seedIdx * 2.9))
				var originPt: Vector3 = footPt + U * hY
				var vel: Vector3 = Vector3(
					sF * lerpf(5.4, 11.4, heartShatterHash(seedIdx * 3.7)),
					lerpf(0.8, 3.2, heartShatterHash(seedIdx * 4.9)),
					lerpf(-3.8, 3.8, heartShatterHash(seedIdx * 6.1))
				)
				var spin: Vector3 = Vector3(
					lerpf(-13.0, 13.0, heartShatterHash(seedIdx * 7.3)),
					lerpf(-13.0, 13.0, heartShatterHash(seedIdx * 8.5)),
					lerpf(-14.0, 14.0, heartShatterHash(seedIdx * 9.7))
				)
				var sc: Vector3 = Vector3(
					lerpf(0.55, 1.15, heartShatterHash(seedIdx * 11.1)),
					lerpf(0.65, 1.35, heartShatterHash(seedIdx * 12.3)),
					1.0
				)
				var tintCol: Color = Color("ffd2e4") if side > 0 else Color("cbe8ff")
				glassShatterShards.append({
					"origin": originPt,
					"vel": vel,
					"gravity": 13.5,
					"spin": spin,
					"rot0": Vector3(heartShatterHash(seedIdx * 13.7) * 0.6, PI * 0.5, heartShatterHash(seedIdx * 14.9) * TAU),
					"scale": sc,
					"color": tintCol,
					"life": lerpf(1.25, 1.80, heartShatterHash(seedIdx * 16.3)),
				})

	var glassMM: MultiMesh = MultiMesh.new()
	glassMM.transform_format = MultiMesh.TRANSFORM_3D
	glassMM.use_colors = true
	glassMM.mesh = buildGlassShardMesh()
	glassMM.instance_count = glassShatterShards.size()
	_glassShardHidden.resize(glassShatterShards.size())
	_glassShardHidden.fill(1)
	for i: int in range(glassShatterShards.size()):
		glassMM.set_instance_color(i, glassShatterShards[i]["color"] as Color)
		glassMM.set_instance_transform(i, HIDDEN_XFORM)

	glassShatterMat = StandardMaterial3D.new()
	glassShatterMat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glassShatterMat.cull_mode = BaseMaterial3D.CULL_DISABLED
	glassShatterMat.vertex_color_use_as_albedo = true
	glassShatterMat.vertex_color_is_srgb = true
	glassShatterMat.roughness = 0.08
	glassShatterMat.metallic = 0.16
	glassShatterMat.emission_enabled = true
	glassShatterMat.emission = Color("ffeef6")
	glassShatterMat.emission_energy_multiplier = 0.85
	# No fog_disabled: blend_mix glass shards naturally enter Wave 7 cold-blue depth fog!

	glassShatterMM = MultiMeshInstance3D.new()
	glassShatterMM.name = "GlassWallShatterMM"
	glassShatterMM.multimesh = glassMM
	glassShatterMM.material_override = glassShatterMat
	glassShatterMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glassShatterMM.custom_aabb = AABB(Vector3(-60.0, -40.0, -60.0), Vector3(120.0, 90.0, 120.0))
	glassShatterMM.visible = false
	ruledSheet.add_child(glassShatterMM)

	# 20 Faceted Ruby-Gold Wing-Rail Splinters along Island 9 LoveCurbClamps
	var clampPalette: Array[Color] = [Color("ff5c8a"), GOLD, Color("3c183c"), IVORY]
	for side2: int in [-1, 1]:
		var sF2: float = float(side2)
		for ci: int in range(10):
			var seedC: float = float((side2 + 3) * 47 + ci * 7)
			var tC: float = lerpf(191.24, 192.42, (float(ci) + 0.5) / 10.0)
			var baseC: Vector3 = islandWallFoot(tC, side2, 9) - X * (sF2 * 0.24) + U * 0.36
			var velC: Vector3 = Vector3(
				sF2 * lerpf(4.6, 9.4, heartShatterHash(seedC * 1.9)),
				lerpf(1.0, 3.0, heartShatterHash(seedC * 3.1)),
				lerpf(-3.2, 3.2, heartShatterHash(seedC * 4.3))
			)
			var spinC: Vector3 = Vector3(
				lerpf(-11.0, 11.0, heartShatterHash(seedC * 5.7)),
				lerpf(-11.0, 11.0, heartShatterHash(seedC * 6.9)),
				lerpf(-12.0, 12.0, heartShatterHash(seedC * 8.1))
			)
			clampShatterShards.append({
				"origin": baseC,
				"vel": velC,
				"gravity": 14.8,
				"spin": spinC,
				"rot0": Vector3(0.0, sF2 * 0.35, float(ci) * 0.4),
				"scale": Vector3(lerpf(0.75, 1.25, heartShatterHash(seedC * 9.3)), lerpf(0.85, 1.35, heartShatterHash(seedC * 10.5)), lerpf(0.85, 1.45, heartShatterHash(seedC * 11.7))),
				"color": clampPalette[(ci + (0 if side2 < 0 else 1)) % clampPalette.size()],
				"life": lerpf(1.20, 1.70, heartShatterHash(seedC * 12.9)),
			})

	var clampMM: MultiMesh = MultiMesh.new()
	clampMM.transform_format = MultiMesh.TRANSFORM_3D
	clampMM.use_colors = true
	clampMM.mesh = buildClampSplinterMesh()
	clampMM.instance_count = clampShatterShards.size()
	_clampShardHidden.resize(clampShatterShards.size())
	_clampShardHidden.fill(1)
	for j: int in range(clampShatterShards.size()):
		clampMM.set_instance_color(j, clampShatterShards[j]["color"] as Color)
		clampMM.set_instance_transform(j, HIDDEN_XFORM)

	clampShatterMat = StandardMaterial3D.new()
	clampShatterMat.vertex_color_use_as_albedo = true
	clampShatterMat.vertex_color_is_srgb = true
	clampShatterMat.roughness = 0.24
	clampShatterMat.metallic = 0.32
	clampShatterMat.emission_enabled = true
	clampShatterMat.emission = Color("ff5c8a")
	clampShatterMat.emission_energy_multiplier = 0.65

	clampShatterMM = MultiMeshInstance3D.new()
	clampShatterMM.name = "CurbClampShatterMM"
	clampShatterMM.multimesh = clampMM
	clampShatterMM.material_override = clampShatterMat
	clampShatterMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clampShatterMM.custom_aabb = AABB(Vector3(-60.0, -40.0, -60.0), Vector3(120.0, 90.0, 120.0))
	clampShatterMM.visible = false
	ruledSheet.add_child(clampShatterMM)

func updateImprint(time: float) -> void:
	if time < lastReflectTime or time < 185.54:
		reflectedPositions.clear()
		_imprintSettled = false
	var prevReflect: float = lastReflectTime
	lastReflectTime = time
	if time < 185.55 or time > 192.58:
		_imprintSettled = false
		if not _imprintsHidden:
			for imprint: Node3D in imprints:
				if imprint.visible:
					imprint.visible = false
			_imprintsHidden = true
		return
	if time >= 189.0 and time <= 192.014 and _imprintSettled and time >= prevReflect:
		return
	_imprintsHidden = false
	var prevT: float = 185.55
	var p: Vector3 = level.routePosition(prevT)
	var now: float = minf(time, 188.62)
	var liftZ: float = 6.0 * smoothstep(192.014, 192.58, time)
	var printed: int = 0
	for i: int in range(imprints.size()):
		var index: int = firstReflected + i
		if index >= level.turns.size():
			break
		var hit: float = road.turnAt(index)
		var end: bool = hit < 0.0 or hit >= now
		var segEndT: float = now if end else float(level.turns[index])
		var q: Vector3 = level.routePosition(now)
		if not end:
			if not reflectedPositions.has(index):
				var corner: Vector3 = level.routePosition(level.turns[index])
				if level.running and not level.demoModeActive and time - hit < 0.13:
					corner = level.player.tailPosition
				reflectedPositions[index] = corner
			q = reflectedPositions[index]
		elif time < 188.62 and level.running and not level.demoModeActive:
			q = level.player.global_position
		var mark: Node3D = imprints[i]
		# Do not stretch mirror ribbon across F5 chasm between Island 5 and Island 6
		var crossesF5: bool = (prevT < 186.918 and segEndT > 186.918) or level.inGap((prevT + segEndT) * 0.5)
		if crossesF5:
			if mark.visible:
				mark.visible = false
			p = q
			prevT = segEndT
			printed += 1
			if end:
				break
			continue
		var aWorld: Vector3 = p - 2.0 * spineNormal * (p - spineOffset).dot(spineNormal)
		var bWorld: Vector3 = q - 2.0 * spineNormal * (q - spineOffset).dot(spineNormal)
		var segDeckY: float = float(level.plateauHeightAt((prevT + segEndT) * 0.5)) - 0.5 + 0.016
		aWorld.y = segDeckY
		bWorld.y = segDeckY
		var a: Vector3 = ruledSheet.to_local(aWorld)
		var b: Vector3 = ruledSheet.to_local(bWorld)
		var d: Vector3 = b - a
		var mVis: bool = d.length_squared() > 0.0001
		if mark.visible != mVis:
			mark.visible = mVis
		if mVis:
			mark.transform = Transform3D(Basis.looking_at(d, U).scaled_local(Vector3(1, 1, d.length())), (a + b) * 0.5 + U * liftZ)
		p = q
		prevT = segEndT
		printed += 1
		if end:
			break
	for i: int in range(printed, imprints.size()):
		if imprints[i].visible:
			imprints[i].visible = false
	_imprintSettled = time >= 189.0 and time <= 192.014

func updateHeart(time: float) -> void:
	if not ruledSheet.visible:
		if heartCleared:
			return
		lastReflectTime = -1.0
		_imprintSettled = false
		_imprintsHidden = false
		reflectedPositions.clear()
		if freedomDoorRoot != null:
			freedomDoorRoot.visible = false
		if is_instance_valid(glassShatterMM):
			glassShatterMM.visible = false
		if is_instance_valid(clampShatterMM):
			clampShatterMM.visible = false
		heartCleared = true
		return
	heartCleared = false
	updateImprint(time)

	var b0: float = loveTimes[0]
	var b1: float = loveTimes[1]
	var b2: float = loveTimes[2]
	var stage1: float = smoothstep(b0 - 0.10, b0 + 0.12, time)
	var stage2: float = smoothstep(b1 - 0.10, b1 + 0.12, time)
	var stage3: float = smoothstep(b2 - 0.10, b2 + 0.12, time)
	var lockStage: float = stage1 + stage2 + stage3
	var flash1: float = exp(-pow((time - b0) / 0.16, 2.0))
	var flash2: float = exp(-pow((time - b1) / 0.16, 2.0))
	var flash3: float = exp(-pow((time - b2) / 0.22, 2.0))
	var beatFlash: float = clampf(maxf(maxf(flash1 * 0.65, flash2 * 0.78), flash3 * 0.95), 0.0, 1.0)
	var shattered: bool = time >= HEART_SHATTER_TIME
	var crackStress: float = 0.0 if shattered else smoothstep(HEART_SHATTER_TIME - 0.08, HEART_SHATTER_TIME, time)

	# Island 7 exact cubic rise curve (synced 1:1 with AloneArchipelagoStage Island 7: 186.60..187.85s, drop 6.8m)
	var isl7Prog: float = clampf((time - 186.60) / 1.25, 0.0, 1.0)
	var isl7Rem: float = 1.0 - isl7Prog
	var isl7RiseU: float = isl7Rem * isl7Rem * isl7Rem
	var isl7YOff: float = -6.8 * isl7RiseU

	# Island 9 exact rise & enclose curve (synced 1:1 with AloneArchipelagoStage Island 9: 189.30..190.46s)
	var isl9Prog: float = clampf((time - 189.30) / 1.16, 0.0, 1.0)
	var isl9Rem: float = 1.0 - isl9Prog
	var isl9RiseU: float = isl9Rem * isl9Rem * isl9Rem
	var enclose9: float = smoothstep(190.75, 191.95, time)

	# Serene pure Fresnel crystal glass side walls anchored strictly to Island 7 & Island 9 (Island 9 shatters at 192.360s!)
	for cw: Dictionary in crystalWalls:
		var side: int = int(cw["side"])
		var islId: int = int(cw["island"])
		var wRoot: Node3D = cw["root"]
		var wMat: ShaderMaterial = cw["mat"]
		var wBase: Vector3 = cw["base"] as Vector3
		if islId == 7:
			var w7Fade: float = 1.0 - smoothstep(190.06, 190.48, time)
			var w7Open: float = (1.0 - isl7RiseU) * w7Fade * 0.74
			var show7: bool = time >= 186.58 and w7Open > 0.004
			if wRoot.visible != show7:
				wRoot.visible = show7
			if show7:
				wRoot.position = wBase + Vector3(0.0, isl7YOff, 0.0)
				wRoot.scale = Vector3(1.0, maxf(0.001, lerpf(0.38, 1.0, 1.0 - isl7RiseU)), 1.0)
				wRoot.rotation = Vector3.ZERO
				wMat.set_shader_parameter(&"uOpen", w7Open)
				wMat.set_shader_parameter(&"uLockStage", 0.0)
				wMat.set_shader_parameter(&"uBeatFlash", 0.0)
				wMat.set_shader_parameter(&"uSongTime", time)
		else:
			var w9Open: float = 0.0 if shattered else ((1.0 - isl9RiseU) * (0.58 + 0.42 * enclose9))
			var show9: bool = time >= 189.26 and w9Open > 0.004 and not shattered
			if wRoot.visible != show9:
				wRoot.visible = show9
			if show9:
				var glideInX: float = -float(side) * (0.28 * enclose9 + 0.06 * stage1 + 0.06 * stage2 + 0.08 * stage3)
				var liftOutY: float = -5.8 * isl9RiseU
				var shakeX: float = sin(time * 180.0 + float(side)) * 0.045 * crackStress
				wRoot.position = wBase + Vector3(glideInX + shakeX, liftOutY, 0.0)
				wRoot.scale = Vector3(1.0, maxf(0.001, lerpf(0.32, 1.0, 1.0 - isl9RiseU)), 1.0)
				wRoot.rotation.z = float(side) * (-0.014 * enclose9)
				wMat.set_shader_parameter(&"uOpen", w9Open)
				wMat.set_shader_parameter(&"uLockStage", lockStage)
				wMat.set_shader_parameter(&"uBeatFlash", maxf(beatFlash, crackStress * 1.45))
				wMat.set_shader_parameter(&"uSongTime", time)

	# Road-integrated Marble Freedom Gate (189.70s) rising 1:1 with Island 7 marble terrace!
	if freedomDoorRoot != null:
		var doorPassFade: float = 1.0 - smoothstep(190.02, 190.38, time)
		var doorVisible: bool = time >= 186.58 and doorPassFade > 0.005
		if freedomDoorRoot.visible != doorVisible:
			freedomDoorRoot.visible = doorVisible
		if doorVisible:
			if absf(isl7YOff - _lastDoorY) > 0.0001:
				_lastDoorY = isl7YOff
				freedomDoorRoot.position = freedomDoorBasePos + Vector3(0.0, isl7YOff, 0.0)
				freedomDoorRoot.rotation = Vector3.ZERO
				freedomDoorRoot.scale = Vector3.ONE
			if freedomDoorMat != null:
				var clampedFade: float = 1.0 if doorPassFade >= 0.998 else doorPassFade
				if absf(clampedFade - _lastDoorAlpha) > 0.0005:
					_lastDoorAlpha = clampedFade
					freedomDoorMat.albedo_color = Color(1.0, 1.0, 1.0, clampedFade)
			var openU: float = smoothstep(188.40, 189.18, time)
			var openEase: float = openU * openU * (3.0 - 2.0 * openU)
			var swingRad: float = deg_to_rad(lerpf(18.0, 104.0, openEase))
			if absf(swingRad - _lastDoorSwing) > 0.0001:
				_lastDoorSwing = swingRad
				if freedomDoorLeaf != null:
					freedomDoorLeaf.rotation.y = swingRad
				if freedomDoorRightLeaf != null:
					freedomDoorRightLeaf.rotation.y = -swingRad
			for cIdx: int in range(freedomSentinelCrystals.size()):
				var gemNode: Node3D = freedomSentinelCrystals[cIdx]
				var cSide: float = -1.0 if cIdx == 0 else 1.0
				gemNode.position.y = 1.54 + 0.10 * sin(time * 3.0 + cSide * 0.8) + 0.14 * openEase
				gemNode.rotation.y = time * 1.45 * cSide
			if freedomCurtainMat != null and freedomDoorCurtain != null:
				var slitGlow: float = (1.0 - isl7RiseU) * (1.0 - smoothstep(188.45, 189.08, time)) * doorPassFade
				var curtainVis: bool = slitGlow > 0.008
				if freedomDoorCurtain.visible != curtainVis:
					freedomDoorCurtain.visible = curtainVis
				if curtainVis:
					freedomCurtainMat.set_shader_parameter(&"uOpen", slitGlow * 0.88)
					freedomCurtainMat.set_shader_parameter(&"uSongTime", time)
			if freedomCarpet != null and freedomCarpetMat != null:
				var carpetGlow: float = (1.0 - isl7RiseU) * lerpf(0.28, 0.14, openEase) * (1.0 - smoothstep(189.20, 189.68, time)) * doorPassFade
				var carpetVis: bool = carpetGlow > 0.008
				if freedomCarpet.visible != carpetVis:
					freedomCarpet.visible = carpetVis
				if carpetVis:
					freedomCarpetMat.set_shader_parameter(&"uOpen", carpetGlow)
					freedomCarpetMat.set_shader_parameter(&"uSongTime", time)
					freedomCarpet.scale = Vector3(lerpf(0.45, 1.0, openEase), 1.0, 1.0)

	# #44A: Freedom Side-Wings synced strictly to Island 7
	var wingDrift: float = smoothstep(188.90, 190.28, time)
	var wingOut: float = smoothstep(190.15, 190.68, time)
	var wVis: bool = time >= 186.60 and wingOut < 0.995
	for fw: Dictionary in freedomSideWings:
		var wView: Node3D = fw["node"] as Node3D
		if wView.visible != wVis:
			wView.visible = wVis
		if wVis:
			var wSide: float = float(fw["side"])
			var wBase: Vector3 = fw["base"] as Vector3
			var hoverWave: float = 0.06 * sin(time * 2.4 + wSide * 0.7) * wingDrift
			wView.position = wBase + Vector3(wSide * (2.6 * wingDrift + 1.3 * wingOut), isl7YOff + 0.95 * wingDrift + 0.55 * wingOut + hoverWave, 0.0)
			wView.rotation.z = wSide * deg_to_rad(11.0) * wingDrift
			var wScale: float = maxf(0.01, (1.0 - isl7RiseU) * (1.0 - wingOut))
			wView.scale = Vector3(wScale, wScale, 1.0)

	# #44B: 3-Beat LO-O-OVE Crystal Curb Clamps anchored strictly to Island 9 (shatter cleanly at 192.360s!)
	var clampIn: float = smoothstep(190.35, 191.05, time)
	var cStep1: float = smoothstep(b0 - 0.04, b0 + 0.07, time)
	var cStep2: float = smoothstep(b1 - 0.04, b1 + 0.07, time)
	var cStep3: float = smoothstep(b2 - 0.04, b2 + 0.07, time)
	var clampStepNorm: float = (cStep1 + cStep2 + cStep3) / 3.0
	var cVis: bool = clampIn > 0.005 and not shattered
	for lc: Dictionary in loveCurbClamps:
		var cNode: Node3D = lc["node"] as Node3D
		var cGlow: Node3D = lc["glow"] as Node3D
		if cNode.visible != cVis:
			cNode.visible = cVis
		if cVis:
			var cSide: float = float(lc["side"])
			var cBase: Vector3 = lc["base"] as Vector3
			var outOff: float = 0.55 * (1.0 - clampStepNorm)
			var yOff: float = -0.35 * (1.0 - clampIn)
			cNode.position = cBase + Vector3(cSide * outOff, yOff, 0.0)
			var pulseY: float = maxf(0.01, clampIn * (1.0 + 0.24 * beatFlash + 0.28 * crackStress))
			cNode.scale = Vector3(1.0, pulseY, 1.0)
			var glowVis: bool = beatFlash > 0.03 or clampStepNorm > 0.15 or crackStress > 0.01
			if cGlow.visible != glowVis:
				cGlow.visible = glowVis
			if glowVis:
				cGlow.scale = Vector3(1.0 + 0.45 * beatFlash + 0.55 * crackStress, 1.0 + 0.85 * beatFlash + 0.75 * crackStress, 1.0)

	# #44C: Deterministic Explosive Glass Wall & Wing-Rail Shatter Debris (192.360s..194.25s, Demo scrubbable!)
	var dtShat: float = time - HEART_SHATTER_TIME
	var showDebris: bool = shattered and dtShat <= 1.88
	var halfDtSq: float = 0.5 * dtShat * dtShat
	if is_instance_valid(glassShatterMM):
		if glassShatterMM.visible != showDebris:
			glassShatterMM.visible = showDebris
		if showDebris:
			if glassShatterMat != null:
				var coolG: float = smoothstep(0.0, 0.46, dtShat)
				glassShatterMat.emission = Color("fff2f8").lerp(Color("68c6ff"), coolG)
				glassShatterMat.emission_energy_multiplier = lerpf(1.15, 0.22, coolG)
			var gmm: MultiMesh = glassShatterMM.multimesh
			for gi: int in range(glassShatterShards.size()):
				var gsh: Dictionary = glassShatterShards[gi]
				var gLife: float = float(gsh["life"])
				if dtShat >= gLife:
					if _glassShardHidden[gi] == 0:
						gmm.set_instance_transform(gi, HIDDEN_XFORM)
						_glassShardHidden[gi] = 1
					continue
				_glassShardHidden[gi] = 0
				var gOrig: Vector3 = gsh["origin"] as Vector3
				var gVel: Vector3 = gsh["vel"] as Vector3
				var gGrav: float = float(gsh["gravity"])
				var gPos: Vector3 = gOrig + gVel * dtShat + Vector3(0.0, -gGrav * halfDtSq, 0.0)
				var gShrink: float = 1.0 - smoothstep(gLife * 0.44, gLife, dtShat)
				var gRot: Basis = Basis.from_euler((gsh["rot0"] as Vector3) + (gsh["spin"] as Vector3) * dtShat) * Basis.from_scale((gsh["scale"] as Vector3) * maxf(0.001, gShrink))
				gmm.set_instance_transform(gi, Transform3D(gRot, gPos))
	if is_instance_valid(clampShatterMM):
		if clampShatterMM.visible != showDebris:
			clampShatterMM.visible = showDebris
		if showDebris:
			if clampShatterMat != null:
				var coolC: float = smoothstep(0.0, 0.46, dtShat)
				clampShatterMat.emission = Color("ffe6f0").lerp(Color("4ea4e8"), coolC)
				clampShatterMat.emission_energy_multiplier = lerpf(1.10, 0.16, coolC)
			var cmm: MultiMesh = clampShatterMM.multimesh
			for ci2: int in range(clampShatterShards.size()):
				var csh: Dictionary = clampShatterShards[ci2]
				var cLife: float = float(csh["life"])
				if dtShat >= cLife:
					if _clampShardHidden[ci2] == 0:
						cmm.set_instance_transform(ci2, HIDDEN_XFORM)
						_clampShardHidden[ci2] = 1
					continue
				_clampShardHidden[ci2] = 0
				var cOrig: Vector3 = csh["origin"] as Vector3
				var cVel: Vector3 = csh["vel"] as Vector3
				var cGrav: float = float(csh["gravity"])
				var cPos: Vector3 = cOrig + cVel * dtShat + Vector3(0.0, -cGrav * halfDtSq, 0.0)
				var cShrink: float = 1.0 - smoothstep(cLife * 0.44, cLife, dtShat)
				var cRot: Basis = Basis.from_euler((csh["rot0"] as Vector3) + (csh["spin"] as Vector3) * dtShat) * Basis.from_scale((csh["scale"] as Vector3) * maxf(0.001, cShrink))
				cmm.set_instance_transform(ci2, Transform3D(cRot, cPos))

func makeLastWalk() -> void:
	var times: PackedFloat64Array = [194.123,195.047,195.964,196.900,197.766,198.728,199.642,200.593,201.464,202.431,203.353,204.249,205.164]
	for i: int in range(times.size()):
		var t: float = times[i]
		var side: int = outerSide(t)
		var anchor: Node3D = chapter("Memory%02d" % i,t,t-4.8,t+1.14)
		var p: Vector3 = anchor.to_local(level.routePosition(t)) + X*side*7.43 - U*2.45
		var desk: Node3D = groupAt(anchor,"Desk",p)
		var slab: Relief = Relief.new()
		slab.block(-U * 0.51,Vector3(4.93,0.75,4.63),PLUM)
		slab.block(-U * 0.13,Vector3(4.94,0.13,4.64),GOLD)
		slab.block(-U * 0.03,Vector3(4.91,0.078,4.62),Color("412341"))
		display(desk,"CableTray",slab)
		var relic: Relief = Relief.new()
		var move: Relief = Relief.new()
		var pivot: Vector3 = Vector3.ZERO
		if i<2:
			processor(relic,U*0.62,1.05,INK)
			for j: int in range(4):
				var q: Vector3 = U*0.073+Z*(j-1.5)*0.78
				move.beam(q+X*side*0.65,q-X*side*2.36,0.124,SKY)
				move.drum(q-X*side*2.19,0.15,0.16,GOLD,10)
		elif i==2:
			relic.ring(U*1.84,1.7,0.085,SKY,true)
			relic.ring(U*1.84,1.86,0.067,GOLD)
			move.beam(-X*1.66,U*1.96,0.14,PAPER)
			move.beam(U*1.96,X*1.66,0.14,PAPER)
			move.drum(-X*1.66,0.21,0.38,ROSE,10)
			pivot = U*1.68
		elif i==3:
			relic.beam(-X*2.12,-X*2.12+U*3.95,0.28,GOLD)
			pivot = -X*2.12+U*1.77
			var prev: Vector3 = Vector3.ZERO
			for n: int in range(1,25):
				var q: Vector3 = X*n*0.18 + U*1.21*sin(TAU*n/24.0)
				move.beam(prev,q,0.136,SKY)
				prev = q
		elif i==4:
			relic = modelAt(3,Color("9a6774"))
			pivot = U*1.51
			move.drum(Vector3.ZERO,1.32,0.08,ROSE,24)
			for j: int in range(6):
				var angle: Basis = Basis(U,j*PI/3.0)
				move.block(angle.x*0.83+U*0.14,Vector3(0.51,0.08,0.22),GOLD,angle)
		elif i==5:
			relic.drum(U*0.16,1.27,1.46,Color("d48677"),16)
			pivot = U*1.12
			drawArc(move,Vector3.ZERO,1.68,0.24,6.22,0.23,ROSE,true)
			drawArc(move,Vector3.ZERO,1.73,-0.93,4.57,0.14,GOLD,false)
			move.beam(X*1.64,U*-0.79+X*2.28,0.18,ROSE)
		elif i==6:
			relic = modelAt(4,PAPER)
			pivot = U*1.53+Z*0.12
			move.beam(Vector3.ZERO,X*1.26,0.18,ROSE)
			move.beam(Vector3.ZERO,U*0.8,0.14,SKY)
		elif i==7:
			relic.block(U*0.48,Vector3(1.54,1.0,1.22),INK)
			relic.block(U*1.13,Vector3(2.51,0.25,2.46),Color("439caa"))
			pivot = U*1.27-Z*1.19
			move.block(U*1.08,Vector3(2.5,2.16,0.29),Color("43a1aa"))
			move.block(U*1.55 + Z*0.16,Vector3(1.64,0.39,0.06),MILK)
		elif i==8:
			relic = modelAt(7,GOLD)
			for j: int in range(15):
				move.block(X*((j%5)-2)*0.74+U*(0.61+floorf(j/5.0)*0.79),Vector3(0.39,0.22,0.13),ROSE)
		elif i==9:
			relic = modelAt(6,ROSE)
			for j: int in range(3):
				relic.block(X*-1.22+U*(j*0.63+0.51),Vector3(1.62,0.41,0.36),GOLD)
				move.block(X*1.19+U*(j*0.63+0.51),Vector3(1.68,0.41,0.36),GOLD)
		else:
			pivot = X*side*1.92+U*0.13
			relic.block(-X*side*0.44+U*0.13,Vector3(4.01,0.13,3.62),Color("8a818d"))
			move.block(-X*side*2.02,Vector3(4.04,0.09,3.61),PAPER)
			move.block(-X*side*0.22+U*0.12,Vector3(0.65,0.24,2.22),PEWTER)
			drawArc(move,U*0.28+X*side*0.26,0.34,0.0,PI,0.068,GOLD,false,10)
		display(desk,"Etch",relic)
		var gesture: Node3D = display(desk,"Release",move,pivot)
		memoryEnds.append({"at":t,"desk":desk,"pivot":pivot,"side":side,"gesture":gesture,"home":p})

func makeReturn() -> void:
	var key: Node3D = chapter("Return",206.315,200.9,209.25)
	fixedCase = groupAt(key,"Socket",Vector3.ZERO)
	capHolder = groupAt(key,"KeyCap",Vector3.ZERO)
	var lower: Relief = Relief.new()
	var top: Relief = Relief.new()
	for side: int in [-1,1]:
		var p: Vector3 = edge(key,206.31,side,0.22)
		lower.block(p - U*0.93,Vector3(0.74,1.43,10.27),PEWTER)
		lower.block(p - U*0.27,Vector3(0.78,0.088,10.31),GOLD)
		lower.block(p - U*1.53,Vector3(1.0,0.26,10.45),INK)
		var edgeStop: StaticBody3D = road.barrier(206.32,side,9.22,0.58,0.27,PEWTER,GOLD,0.0,206.99)
		edgeStop.name = "ReturnSlot%d" % side
	lower.block(-U * 1.86,Vector3(12.9,0.75,10.54),INK)
	display(fixedCase,"SwitchBase",lower)
	var p: Vector3 = -X*4.97+U*0.048+Z*1.81
	var dark: Color = Color("877272")
	top.block(p,Vector3(0.23,0.06,2.62),dark)
	top.block(p+Vector3(0.65,0,1.24),Vector3(1.42,0.06,0.21),dark)
	top.beam(p+Vector3(1.29,0,1.24),p+Vector3(0.90,0,1.63),0.18,dark)
	top.beam(p+Vector3(1.29,0,1.24),p+Vector3(0.90,0,0.85),0.18,dark)
	var legend: Label3D = letters(capHolder,-X*4.39+U*0.056-Z*2.06,"ENTER",1.03,dark)
	legend.rotation.y = PI*0.5
	display(capHolder,"KeyLegend",top)
	var times: PackedFloat64Array = [206.079,206.237,206.347,206.555,206.768]
	for i: int in range(5):
		var q: Vector3 = X*4.49+U*0.032+Z*(2-i)*1.60
		var pit: Relief = Relief.new()
		pit.drum(Vector3.ZERO,0.358,0.049,INK,14)
		display(capHolder,"Aperture",pit,q)
		var plunger: Relief = Relief.new()
		plunger.drum(Vector3.ZERO,0.296,0.075,PEWTER,14)
		var latch: Node3D = display(capHolder,"Plunger%d" % i,plunger,q+U*0.102)
		var red: Relief = Relief.new()
		red.drum(U*0.076,0.225,0.067,ROSE,14)
		red.ring(U*0.138,0.236,0.037,PAPER,false,12)
		var lamp: Node3D = display(latch,"Lamp",red)
		var spring: Relief = Relief.new()
		for j: int in range(3):
			spring.ring(U*(0.22+j*0.22),0.30,0.098,GOLD,false,12)
		var coil: Node3D = display(fixedCase,"Spring%d" % i,spring,Vector3(-5.74,-0.97,3.34-i*1.65))
		returnLamps.append({"at":times[i],"latch":latch,"lamp":lamp,"coil":coil})
	for i: int in range(12):
		var sector: Relief = Relief.new()
		drawArc(sector,Vector3.ZERO,4.49,TAU*i/12.0,TAU*(i+0.93)/12.0,0.08,ROSE,false,6)
		var stroke: Node3D = display(capHolder,"PowerDown%d"%i,sector,U*0.006)
		stroke.scale.y = 0.08
		lastRing.append(stroke)

func updateLastWalk(time: float) -> void:
	for i: int in range(memoryEnds.size()):
		var step: Dictionary = memoryEnds[i]
		var t: float = step["at"]
		if time < t-4.85 or time > t+1.19:
			continue
		var hit: float = road.hitAt(t)
		var action: float = afterTap(hit,time,0.51)
		var loss: float = afterTap(hit+0.25 if hit>=0.0 else -1.0,time,0.65)
		var side: float = step["side"]
		var unit: Node3D = step["gesture"]
		var body: Node3D = step["desk"]
		body.position = step["home"] - U*loss*3.7
		body.scale = Vector3.ONE * maxf(0.001,0.69*(1.0-loss))
		unit.position = step["pivot"]
		unit.scale = Vector3.ONE
		if i==2 or i==6:
			unit.rotation.z = (minf(time,hit) if hit>=0.0 else time)*2.29 - t*2.29
		elif i==3 or i<2:
			unit.scale.x = maxf(0.001,1.0-action)
		elif i==7:
			unit.rotation.x = action*1.48
		elif i==5:
			unit.rotation.z = side*action*1.94
			unit.position += X*side*action*1.52
		elif i==9:
			unit.rotation.z = -action*0.94
			unit.position += X*action*1.18
		elif i>=10:
			unit.rotation.z = side*action*1.53
		else:
			unit.scale = Vector3.ONE*maxf(0.001,1.0-action)
	if is_instance_valid(capHolder) and time > 200.9 and time < 209.25:
		var click: float = road.finalClick()
		capHolder.position.y = road.keyOffset
		for lamp: Dictionary in returnLamps:
			var tap: float = road.hitAt(lamp["at"])
			var caught: float = afterTap(tap,time,0.048)
			lamp["latch"].position.y = 0.134-0.086*caught
			lamp["lamp"].visible = tap>=0 and tap<=time
			lamp["coil"].scale.y = 1.0-0.69*caught
		for i: int in range(lastRing.size()):
			lastRing[i].visible = click>=0.0 and time>=click and time<click+0.71-i*0.036

func updateWorld(time: float) -> void:
	var initOrJump: bool = prevUpdateTime < -99.0 or absf(time - prevUpdateTime) > 0.5
	if time < 99.8 and not initOrJump and _idleBeforeCh5:
		prevUpdateTime = time
		return
	for cut: Dictionary in cuts:
		var g: Node3D = cut["section"]
		var cutVis: bool = time > float(cut["start"]) and time < float(cut["end"])
		if g.visible != cutVis:
			g.visible = cutVis
		if not cutVis:
			continue
		if cut.has("erase"):
			var image: Node3D = g.get_child(-1) as Node3D
			var onset: float = cut["erase"]
			var shrink: float = smoothstep(onset, onset + 0.58, time)
			image.scale = Vector3.ONE * maxf(0.001, 1.0 - shrink)
			var imgVis: bool = shrink < 1.0
			if image.visible != imgVis:
				image.visible = imgVis
	var inEcho: bool = (time >= 103.4 and time <= 113.1) or (time >= 169.6 and time <= 173.4) or (time >= 187.0 and time <= 191.2)
	if inEcho or echo.visible or initOrJump:
		updateEcho(time)
	if not pulses.is_empty() and time > 99.8 and time < 112.1:
		for i: int in range(pulses.size()):
			var hitSurge: float = exp(-pow((time - signalTimes[i]) / 0.14, 2.0)) * 0.72
			var wave: float = 0.74 + 0.40 * absf(sin(time * 5.0 + float(i) * 0.63))
			pulses[i].scale.y = wave + hitSurge
	if time > 143.1 and time < 161.1:
		for i: int in range(presses.size()):
			var d: float = time - chantTimes[i]
			var lift: float = 1.0 - smoothstep(-0.14, 0.045, d) + smoothstep(0.08, 0.41, d)
			var targetY: float = lift * (1.28 - 1.12 * smoothstep(6.0, 12.0, float(i)))
			var stop: float = 157.27 + 0.096 * i
			targetY -= 2.55 * smoothstep(stop, stop + 0.35, time)
			if absf(targetY - _pressLastY[i]) > 0.00001:
				_pressLastY[i] = targetY
				presses[i].position.y = targetY
	var inTracesNow: bool = (time >= 108.5 and time <= 114.5) or (time >= 187.2 and time <= 189.8)
	var inTracesPrev: bool = (prevUpdateTime >= 108.5 and prevUpdateTime <= 114.5) or (prevUpdateTime >= 187.2 and prevUpdateTime <= 189.8)
	if inTracesNow or inTracesPrev or initOrJump:
		updateTraces(time)
	updateCounter(time)
	var inRecoveryNow: bool = time >= 159.0 and time <= 178.6
	var inRecoveryPrev: bool = prevUpdateTime >= 159.0 and prevUpdateTime <= 178.6
	if inRecoveryNow or inRecoveryPrev or initOrJump:
		updateRecovery(time)
	updateHeart(time)
	if time >= 189.0 or prevUpdateTime >= 189.0 or initOrJump:
		updateLastWalk(time)
	_idleBeforeCh5 = time < 99.8
	prevUpdateTime = time
