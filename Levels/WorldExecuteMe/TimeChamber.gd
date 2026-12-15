extends Node3D

const Relief = preload("res://Levels/WorldExecuteMe/MemoryStage.gd").Relief
const SIDE: Vector3 = Vector3(-0.7071067812, 0.0, 0.7071067812)
const ALONG: Vector3 = Vector3(0.7071067812, 0.0, 0.7071067812)
const FRAME: Basis = Basis(SIDE, Vector3.UP, -ALONG)
const X: Vector3 = Vector3.RIGHT
const U: Vector3 = Vector3.UP
const Z: Vector3 = Vector3.BACK
const INK: Color = Color("18243c")
const BLUE: Color = Color("435b7c")
const SKY: Color = Color("65e5e2")
const GOLD: Color = Color("efb55e")
const PAPER: Color = Color("fff0cd")
const STONE: Color = Color("cddae5")
const RED: Color = Color("df445d")
const WINE: Color = Color("652f49")
const TEAL: Color = Color("398f9d")
const SEA: Color = Color("254463")

var road: Node3D
var solid: StandardMaterial3D
var window: StandardMaterial3D
var cuts: Array[Dictionary] = []
var root: Node3D
var polarity: Array[Node3D] = []
var polarityCarriers: Array[Dictionary] = []
var switchArm: Node3D
var hoops: Array[Node3D] = []
var spinners: Array[Node3D] = []
var binding: Vector3
var clocks: Array[Node3D] = []
var towers: Array[Dictionary] = []
var flipParapets: Array[Dictionary] = []
var unions: Array[Dictionary] = []
var pool: Array[Node3D] = []
var lanes: Array[Node3D] = []
var litKeys: Array[Node3D] = []
var keyTimes: PackedFloat64Array = []
var cages: Array[Node3D] = []
var membranes: Array[Node3D] = []
var crown: Node3D
var ringLight: Node3D
var chambers: Array[Dictionary] = []
var crossBenches: Array[Dictionary] = []
var prevUpdateTime: float = -999.0
var chairs: Array[Dictionary] = []
var traces: Array[Node3D] = []
var panels: Array[Dictionary] = []
var panelsForText: Array[Node3D] = []
var fragments: Array[Node3D] = []
var symbols: Array[Dictionary] = []
var cursor: Node3D
var shards: Array[Node3D] = []
var remnants: Array[Node3D] = []
var heart: Array[Node3D] = []
var bits: Array[Node3D] = []
var lock: Node3D
var sockets: Array[Dictionary] = []
var fissures: Array[Node3D] = []
var segments: Array[Node3D] = []
var reels: Array[Node3D] = []
var cables: Array[Node3D] = []
var drums: Array[Dictionary] = []
var magazine: Array[Node3D] = []
var weldBeam: Node3D
var weldHalo: Node3D
var cliffLip: Node3D
var cliffLipBase: Vector3 = Vector3.ZERO
var completionWings: Array[Dictionary] = []
var completionHalo: Node3D
var isolationWings: Array[Dictionary] = []
var heartCoverHalves: Array[Dictionary] = []
var heartCrackGlow: Node3D
var heartCenterPos: Vector3 = Vector3.ZERO
var eraseRibbonNodes: Array[Dictionary] = []
var eraseCutNodes: Array[Dictionary] = []
var crown1TerraceWorldPos: Vector3 = Vector3.ZERO
var _buildStep: int = 0
var _buildDone: bool = false
var _switchArmState: int = -1
var _hoopData: Array[Dictionary] = []
var _clockStates: PackedInt32Array = PackedInt32Array([-1, -1])
var _weldVis: int = -1
var _cliffLipState: int = -1
var _cliffLipDrop: float = NAN
var _poolState: int = -1
var _litKeyVis: PackedByteArray = PackedByteArray()
var _lanes5BaseY: float = 0.0
var _lanes5State: int = -1
var _cageAt70Y: float = 0.0
var _cageStates: PackedInt32Array = PackedInt32Array([-1, -1, -1, -1])
var _crownBasePos: Vector3 = Vector3.ZERO
var _crownState: int = -1
var _compHaloVis: int = -1
var _chairBaseY: float = 0.0
var _cursorDefaultPos: Vector3 = Vector3.ZERO
var _cursorVis: int = -1
var _cursorAtDefault: bool = false
var _panelsForTextStates: PackedInt32Array = PackedInt32Array()
var _heartState: int = -1
var _heartCrackVis: int = -1
var _bitsStates: PackedInt32Array = PackedInt32Array([-1, -1])
var _lockState: int = -1
var _crashCableState: int = -1
var _crashReelState: int = -1
var _crashMagState: int = -1

func beginBuild(_level: Node3D, ownerRoad: Node3D) -> void:
	name = "TimeChamber"
	road = ownerRoad
	basis = FRAME
	_buildStep = 0
	_buildDone = false
	_switchArmState = -1
	_hoopData.clear()
	_clockStates = PackedInt32Array([-1, -1])
	_weldVis = -1
	_cliffLipState = -1
	_cliffLipDrop = NAN
	_poolState = -1
	_litKeyVis = PackedByteArray()
	_lanes5State = -1
	_cageStates = PackedInt32Array([-1, -1, -1, -1])
	_crownState = -1
	_compHaloVis = -1
	_cursorVis = -1
	_cursorAtDefault = false
	_panelsForTextStates = PackedInt32Array()
	_heartState = -1
	_heartCrackVis = -1
	_bitsStates = PackedInt32Array([-1, -1])
	_lockState = -1
	_crashCableState = -1
	_crashReelState = -1
	_crashMagState = -1
	solid = StandardMaterial3D.new()
	solid.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	solid.vertex_color_use_as_albedo = true
	solid.vertex_color_is_srgb = true
	solid.cull_mode = BaseMaterial3D.CULL_DISABLED
	window = solid.duplicate() as StandardMaterial3D
	window.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	window.albedo_color = Color(1, 1, 1, 0.23)

func stepBuild() -> bool:
	if _buildDone:
		return true
	match _buildStep:
		0:
			makeCurrent()
			makeDials()
			makeUnion()
		1:
			makeKeyboard()
			makeSimulation()
			makeResonance()
		2:
			makeRoom()
			makeEditor()
		3:
			makeArguments()
			makeCrash()
			_buildDone = true
			prevUpdateTime = -999.0
			updateWorld(float(road.level.get("songTime")) if (is_instance_valid(road) and is_instance_valid(road.level)) else 0.0)
			return true
	_buildStep += 1
	return false

func build(_level: Node3D, ownerRoad: Node3D) -> void:
	beginBuild(_level, ownerRoad)
	while not stepBuild():
		pass

func at(t: float) -> Vector3:
	return FRAME.transposed() * Vector3(road.sampleAt(t))

func edge(t: float, side: int, margin: float = 0.0) -> Vector3:
	return FRAME.transposed() * Vector3(road.edgeAt(t, side)) + X * side * margin

func post(t: float, side: int, length: float, depth: float, height: float, base: Color, line: Color, travel: float = 0.0, release: float = -1.0, tip: float = INF) -> StaticBody3D:
	return road.barrier(t, side, length, depth, height, base, line, travel, release, tip)

func group(parent: Node3D, title: String, point: Vector3 = Vector3.ZERO) -> Node3D:
	var pivot: Node3D = Node3D.new()
	pivot.name = title
	parent.add_child(pivot)
	pivot.position = point
	return pivot

func section(title: String, start: float, end: float) -> void:
	root = group(self, title)
	cuts.append({"node": root, "from": start, "until": end, "vis": -1})

func showMesh(parent: Node3D, title: String, batch: Relief, point: Vector3 = Vector3.ZERO, glass: bool = false) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.name = title
	view.mesh = batch.finish()
	if parent is StaticBody3D and parent.get_parent() == road:
		view.visibility_range_end = 76.0
	else:
		var halfSpan: float = view.mesh.get_aabb().size.length() * 0.5 if view.mesh != null else 0.0
		view.visibility_range_end = 92.0 + halfSpan
	view.material_override = window if glass else solid
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
	view.position = point
	return view

func slab(parent: Node3D, title: String, pos: Vector3, size: Vector3, color: Color, glass: bool = false) -> MeshInstance3D:
	var b: Relief = Relief.new()
	b.block(Vector3.ZERO, size, color)
	return showMesh(parent, title, b, pos, glass)

func loadBearing(parent: Node3D, title: String, batch: Relief, point: Vector3) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = title
	body.collision_layer = 2
	body.collision_mask = 0
	parent.add_child(body)
	body.position = point
	var mesh: MeshInstance3D = showMesh(body, "Deck", batch)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var surface: ConcavePolygonShape3D = mesh.mesh.create_trimesh_shape()
	surface.backface_collision = true
	shape.shape = surface
	body.add_child(shape)
	return body

func direction(a: float) -> Vector3:
	return X * cos(a) + U * sin(a)

func arc(b: Relief, c: Vector3, radius: float, a: float, z: float, width: float, color: Color, n: int) -> void:
	for i: int in range(n):
		b.beam(c + direction(lerpf(a, z, float(i) / n)) * radius, c + direction(lerpf(a, z, float(i + 1) / n)) * radius, width, color)

func acRailShiftAt(s: float, time: float) -> float:
	var ahead: float = s - time
	var shift: float = 0.0
	var wTime: float = time
	if time >= 43.56 and time < 44.52:
		var bU: float = clampf((time - 43.56) / 0.06, 0.0, 1.0)
		var frozenT: float = 43.56 + 0.03 * (2.0 * bU - bU * bU)
		wTime = lerpf(frozenT, time, smoothstep(44.38, 44.52, time))
	var wave: float = sin(s * 7.4 - wTime * 5.6)
	if s > 38.92 and s < 44.82:
		var lockStd: float = smoothstep(0.42, 0.78, ahead)
		var waterEnv: float = smoothstep(38.92, 39.32, s) * (1.0 - smoothstep(44.50, 44.82, s)) * lockStd
		var waterAmp: float = lerpf(0.34, 1.05, smoothstep(41.05, 42.10, s))
		shift += waterAmp * wave * waterEnv
	if s > 44.50 and s < 48.85:
		var acLock: float = smoothstep(0.28, 0.62, ahead)
		var acEnv: float = smoothstep(44.50, 44.82, s) * (1.0 - smoothstep(48.42, 48.82, s)) * acLock
		var acAmp: float = lerpf(1.85, 2.75, smoothstep(46.25, 47.00, s))
		var acGain: float = 1.0
		if time >= 47.04:
			var dcFront: float = 47.04 + (time - 47.04) * 7.2
			var dcAge: float = (dcFront - s) / 7.2
			if dcAge > 0.0:
				var uSnap: float = clampf(dcAge / 0.30, 0.0, 1.0)
				acGain = (1.0 - smoothstep(0.0, 1.0, uSnap)) * exp(-uSnap * 3.8) * cos(uSnap * PI * 1.5)
		shift += acAmp * wave * acGain * acEnv
	return shift

func registerPolarityCarrier(pivot: Node3D, t: float, side: int, radius: float, clearance: float) -> void:
	var roadSpeed: float = maxf(1.0, float(road.speed))
	var dtFoot: float = (radius + 0.25) / roadSpeed
	var samples: Array[Vector3] = []
	var maxS: float = -INF
	var restOuter: float = -INF
	for k: float in [-1.0, -0.66, -0.33, 0.0, 0.33, 0.66, 1.0]:
		var s: float = t + k * dtFoot
		var edgeX: float = edge(s, side).x
		var chordR: float = radius * sqrt(maxf(0.0, 1.0 - k * k * 0.80))
		samples.append(Vector3(s, edgeX, chordR))
		maxS = maxf(maxS, s)
		restOuter = maxf(restOuter, edgeX * float(side) + 0.32 + chordR + clearance)
	polarityCarriers.append({
		"node": pivot,
		"side": side,
		"clearance": clearance,
		"samples": samples,
		"restX": restOuter * float(side),
		"activeEnd": maxS - 0.28,
		"settled": false,
	})

func updatePolarityCarriers(time: float) -> void:
	for entry: Dictionary in polarityCarriers:
		var activeEnd: float = float(entry["activeEnd"])
		if time >= activeEnd:
			if not bool(entry["settled"]):
				(entry["node"] as Node3D).position.x = float(entry["restX"])
				entry["settled"] = true
			continue
		entry["settled"] = false
		var pivot: Node3D = entry["node"] as Node3D
		var side: int = int(entry["side"])
		var clearance: float = float(entry["clearance"])
		var samples: Array[Vector3] = entry["samples"] as Array[Vector3]
		var reqOuter: float = -INF
		for sample: Vector3 in samples:
			var railOuterSigned: float = (sample.y + acRailShiftAt(sample.x, time)) * float(side) + 0.32
			reqOuter = maxf(reqOuter, railOuterSigned + sample.z + clearance)
		pivot.position.x = reqOuter * float(side)

func makeCurrent() -> void:
	section("Polarity", 41.0, 50.55)
	for i: int in range(6):
		var t: float = 44.67 + i * 0.45
		var side: int = -1 if i % 2 else 1
		var p: Vector3 = edge(t, side, 1.36)
		var carrier: Node3D = group(root, "PolarityDisc%d" % i, p)
		var disc: Relief = Relief.new()
		disc.drum(Vector3.ZERO, 0.74, 0.16, INK, 10)
		disc.ring(U * 0.17, 0.69, 0.06, TEAL if side > 0 else WINE)
		showMesh(carrier, "Base%d" % i, disc)
		var pole: Relief = Relief.new()
		pole.block(U * 0.20, Vector3(0.89, 0.08, 0.17), SKY if side > 0 else RED)
		if side > 0:
			pole.block(U * 0.20, Vector3(0.17, 0.08, 0.89), SKY)
		polarity.append(showMesh(carrier, "Terminal%d" % i, pole))
		registerPolarityCarrier(carrier, t, side, 0.74, 0.62)
	var base: Vector3 = edge(47.15, -1, 2.35)
	var commCarrier: Node3D = group(root, "CommutatorPivot", base)
	var rail: Relief = Relief.new()
	rail.drum(Vector3.ZERO, 1.28, 0.29, INK, 16)
	rail.ring(U * 0.3, 1.18, 0.12, GOLD)
	for s: int in [-1, 1]:
		rail.drum(Z * s * 0.96 + U * 0.32, 0.21, 0.22, SKY if s < 0 else RED)
	showMesh(commCarrier, "Commutator", rail)
	var arm: Relief = Relief.new()
	arm.block(Z * 0.52, Vector3(0.23, 0.24, 1.47), PAPER)
	arm.drum(Vector3.ZERO, 0.35, 0.24, GOLD)
	arm.drum(Z * 1.1, 0.24, 0.35, RED)
	switchArm = showMesh(commCarrier, "Switch", arm, U * 0.64)
	registerPolarityCarrier(commCarrier, 47.15, -1, 1.28, 0.72)
	updatePolarityCarriers(44.52)
	section("DizzyGyroscope", 47.42, 52.92)
	binding = edge(51.95, 1, 0.14) + U * 0.24
	for i: int in range(3):
		var t: float = [50.10, 50.65, 51.20][i]
		var center: Vector3 = at(t)
		var radius: float = edge(t, 1).x - center.x + 0.6
		var tone: Color = GOLD if i == 1 else SKY
		var plinth: Relief = Relief.new()
		for side: int in [-1, 1]:
			var p: Vector3 = edge(t, side, 0.34)
			plinth.block(p + U * 0.45, Vector3(0.72, 0.9, 1.12), SEA)
			plinth.block(p + U * 0.92, Vector3(0.54, 0.08, 0.86), tone)
			plinth.beam(p + U * 0.78, center + X * side * radius + U * 2.0, 0.15, BLUE)
		showMesh(root, "Bearing%d" % i, plinth)
		var loop: Node3D = group(root, "DizzyGyroRing%d" % (i+1), center + U * 2.0)
		var ring: Relief = Relief.new()
		arc(ring, Vector3.ZERO, radius, -0.31, PI + 0.31, 0.17, tone, 42)
		arc(ring, Vector3.ZERO, radius + 0.36, -0.19, PI + 0.19, 0.055, TEAL if i != 1 else GOLD, 36)
		showMesh(loop, "OpenArc", ring)
		var spin: Node3D = group(loop, "EightTicks")
		var ticks: Array[Node3D] = []
		for n: int in range(8):
			var mark: Relief = Relief.new()
			var length: float = 1.14 if n == 0 else 0.73
			mark.block(X * (radius + 0.03), Vector3(length, 0.19, 0.20), PAPER if n != 0 else tone)
			mark.block(X * (radius + length * 0.5), Vector3(0.28, 0.30, 0.28), tone)
			if n == 0:
				arc(mark, Vector3.ZERO, radius - 0.30, 0.02, 0.48, 0.12, PAPER, 6)
			ticks.append(showMesh(spin, "Scale%d" % n, mark))
		hoops.append(loop)
		spinners.append(spin)
		_hoopData.append({
			"loop": loop,
			"spin": spin,
			"openArc": loop.get_child(0) as Node3D,
			"ticks": ticks,
			"basePos": center + U * 2.0,
			"t": t,
			"start": 49.72 + i * 0.29,
			"lightStart": 48.20 + i * 0.27,
			"lightEnd": 48.86 + i * 0.25,
			"hideAt": 51.94 if i == 1 else t + 0.56,
			"rotY0": -0.06 if i == 0 else 0.10,
			"state": -1,
			"bound": false,
		})

func current(time: float) -> void:
	if time < 50.55:
		updatePolarityCarriers(time)
		for i: int in range(polarity.size()):
			var signX: float = 1.0 if i % 2 == 0 else -1.0
			var pulse: float = cos((time - 44.61) * 13.6) * signX
			polarity[i].scale = Vector3.ONE * (0.70 + 0.30 * pulse) * (1.0 - 0.99 * smoothstep(47.15, 47.78, time))
		if time <= 46.96:
			if _switchArmState != 0:
				switchArm.rotation.y = 0.0
				_switchArmState = 0
		elif time >= 47.21:
			if _switchArmState != 2:
				switchArm.rotation.y = PI
				_switchArmState = 2
		else:
			switchArm.rotation.y = PI * smoothstep(46.96, 47.21, time)
			_switchArmState = 1
	if time < 47.42:
		return
	for i: int in range(_hoopData.size()):
		var hd: Dictionary = _hoopData[i]
		var loop: Node3D = hd["loop"] as Node3D
		var hideAt: float = float(hd["hideAt"])
		var prevState: int = int(hd["state"])
		if time >= hideAt:
			if prevState != 0:
				loop.visible = false
				hd["state"] = 0
			continue
		var lightStart: float = float(hd["lightStart"])
		var basePos: Vector3 = hd["basePos"] as Vector3
		var rotY0: float = float(hd["rotY0"])
		var spin: Node3D = hd["spin"] as Node3D
		var openArc: Node3D = hd["openArc"] as Node3D
		var ticks: Array = hd["ticks"] as Array
		if time <= lightStart:
			if prevState != 2:
				loop.position = basePos
				loop.scale = Vector3.ONE
				loop.rotation.y = rotY0
				loop.visible = true
				openArc.visible = false
				spin.position = direction(0.0) * 0.37 if i == 2 else Vector3.ZERO
				for n: int in range(8):
					(ticks[n] as Node3D).visible = false
				hd["state"] = 2
				hd["bound"] = false
			continue
		var start: float = float(hd["start"])
		var t: float = float(hd["t"])
		var light: float = smoothstep(lightStart, float(hd["lightEnd"]), time)
		var angle: float = (1.0 if i != 1 else -1.0) * (2.88 + 0.39 * i) * clampf(time - start, 0.0, 51.49 - start)
		var bind: float = smoothstep(50.91, 51.86, time) if i == 1 else 0.0
		if prevState != 1:
			loop.visible = true
			if i != 1:
				loop.position = basePos
				loop.scale = Vector3.ONE
				loop.rotation.y = rotY0
			if i != 2:
				spin.position = Vector3.ZERO
		if i == 1:
			if time > 50.91:
				var lPos: Vector3 = basePos.lerp(binding, bind)
				lPos.y += sin(PI * bind) * 2.1
				loop.position = lPos
				loop.scale = Vector3.ONE * lerpf(1.0, 0.082, bind)
				loop.rotation.y = rotY0 + bind * 1.43
				hd["bound"] = true
			elif prevState != 1 or bool(hd["bound"]):
				loop.position = basePos
				loop.scale = Vector3.ONE
				loop.rotation.y = rotY0
				hd["bound"] = false
		var ease: float = smoothstep(t + 0.10, t + 0.55, time) if i != 1 else bind
		var arcVis: bool = light > 0.58 and (ease < 0.93 or i == 1)
		if openArc.visible != arcVis:
			openArc.visible = arcVis
		if i == 2:
			spin.position = direction(angle) * 0.37
		var tickScaleY: float = maxf(0.05, 1.0 - ease)
		for n: int in range(8):
			var tick: Node3D = ticks[n] as Node3D
			var phase: float = TAU * n / 8.0 + angle
			var tVis: bool = sin(phase) > -0.28 and light > (n + 1) * 0.105
			if tick.visible != tVis:
				tick.visible = tVis
			if tVis:
				tick.rotation.z = phase
				tick.scale.y = tickScaleY
		hd["state"] = 1

func makeDials() -> void:
	section("ReverseCentury", 49.9, 58.52)
	for i: int in range(2):
		var t: float = [53.75, 54.95][i]
		var p: Vector3 = edge(t, 1, 1.48) + U * 1.24
		var dial: Relief = Relief.new()
		dial.ring(Vector3.ZERO, 1.52, 0.14, GOLD, true, 30)
		dial.block(-U * 1.32, Vector3(2.35, 0.24, 1.29), BLUE)
		for n: int in range(12):
			var a: float = TAU * n / 12
			dial.beam(direction(a) * 1.17, direction(a) * 1.45, 0.13, GOLD if n % 3 else RED)
		var clock: Node3D = showMesh(root, "EpochClock%d" % i, dial, p)
		clock.rotation.x = -0.71
		clock.rotation.y = -0.41
		var hands: Relief = Relief.new()
		hands.block(U * 0.55, Vector3(0.13, 1.4, 0.14), RED)
		hands.beam(Vector3.ZERO, Vector3(0.65, 0.24, 0.0), 0.21, INK)
		clocks.append(showMesh(clock, "Hands", hands))
	for i: int in range(3):
		var t: float = 55.32 + 0.59 * i
		var p: Vector3 = edge(t, -1, 3.62) - U * 1.32
		var times: int = [5, 8, 6][i]
		var h: float = times * 1.01
		var tower: Node3D = group(root, "GlassToStone%d" % i, p)
		tower.rotation.y = 0.28
		var b: Relief = Relief.new()
		for step: int in range(3):
			b.block(U * (0.215 + step * 0.43), Vector3(6.24 - step * 0.46, 0.43, 5.59 - step * 0.49), [INK,BLUE,STONE][step])
		b.block(U * 1.27, Vector3(5.38, 0.10, 4.73), GOLD)
		showMesh(tower, "ThreeSteps", b)
		var storeys: Node3D = group(tower, "Storeys", U * 1.32)
		var spine: Node3D = slab(storeys, "GoldenRib", Vector3(0,h*0.50,2.07), Vector3(0.44,h,0.27), GOLD)
		var waveR: Relief = Relief.new()
		waveR.ring(Vector3.ZERO, 3.38, 0.14, GOLD, false, 30)
		waveR.ring(U * 0.10, 3.12, 0.075, SKY, false, 30)
		var waveRing: Node3D = showMesh(storeys, "TimeWaveRing", waveR, U * h)
		waveRing.visible = false
		var antMesh: Relief = Relief.new()
		antMesh.block(U * 0.16, Vector3(2.45, 0.32, 1.95), BLUE)
		antMesh.block(U * 0.34, Vector3(2.15, 0.08, 1.65), SKY)
		antMesh.ring(U * 0.42, 0.85, 0.075, SKY, false, 20)
		antMesh.block(Vector3(0.55, 0.72, -0.25), Vector3(0.11, 1.05, 0.11), STONE)
		antMesh.block(Vector3(-0.48, 0.56, 0.22), Vector3(0.095, 0.72, 0.095), GOLD)
		var antenna: Node3D = showMesh(storeys, "ModernSpire", antMesh, U * (h + 0.28))
		var walls: Array[Node3D] = []
		var bands: Array[Node3D] = []
		var columns: Array[Node3D] = []
		var rubble: Array[Node3D] = []
		for j: int in range(times):
			var floorRoot: Node3D = group(storeys,"Level%d" % j,U * (j * 1.01))
			var facade: Relief = Relief.new()
			facade.block(U * 0.53, Vector3(4.63, 0.93, 3.93), BLUE if j % 2 == 0 else SEA)
			for k: int in range(5):
				var x: float = (k - 2) * 0.92
				facade.block(Vector3(x, 0.54, 1.98), Vector3(0.74, 0.68, 0.04), SKY if (k + j) % 4 else PAPER)
				facade.block(Vector3(2.33, 0.52, x * 0.83), Vector3(0.05, 0.68, 0.63), TEAL if k % 2 else SKY)
			walls.append(showMesh(floorRoot, "CurtainWall", facade))
			var band: Relief = Relief.new()
			for k: int in [-1,0,1]:
				band.block(X * k * 1.58, Vector3(1.58, 0.18, 4.07), STONE)
			bands.append(showMesh(floorRoot,"FloorSlab",band))
			var col: Relief = Relief.new()
			for k: int in [-1,0,1]:
				for s: int in [-1,1]:
					if k == -1 and s == 1 and j % 2 == 1:
						continue
					var base: Vector3 = X * k * 1.79 + Z * s * 1.65
					col.drum(base, 0.41, 1.015, PAPER, 12, 0.975)
					col.drum(base, 0.43, 0.079, STONE, 12)
			columns.append(showMesh(floorRoot, "FlutedDrum", col))
			if j % 2:
				var stone: Relief = Relief.new()
				stone.drum(Vector3.ZERO, 0.415, 1.013, PAPER, 12)
				stone.drum(Vector3.ZERO, 0.444, 0.11, GOLD, 12)
				rubble.append(showMesh(floorRoot, "ReturningStone", stone))
		var capital: Relief = Relief.new()
		capital.block(Vector3.ZERO, Vector3(5.26,0.46,4.72),STONE)
		capital.block(U * 0.25,Vector3(5.39,0.11,4.80),GOLD)
		for k: int in [-1,0,1]:
			capital.block(Vector3(k*1.79,-0.27,1.65),Vector3(1.18,0.23,1.17),PAPER)
		var roofBeam: Node3D = showMesh(storeys,"Architrave",capital,U*h)
		var pediment: Relief = Relief.new()
		for s: int in [-1,1]:
			var a: Vector3 = Vector3(-2.73,0.32,s*2.35)
			var b1: Vector3 = Vector3(2.73,0.32,s*2.35)
			var tip: Vector3 = Vector3(0,1.77,s*2.35)
			pediment.facet(a,b1,tip,PAPER)
			pediment.beam(a,tip,0.19,GOLD)
			pediment.beam(b1,tip,0.19,GOLD)
			pediment.panel(a,tip,Vector3(0,1.77,0),Vector3(-2.73,0.32,0),STONE)
			pediment.panel(b1,tip,Vector3(0,1.77,0),Vector3(2.73,0.32,0),STONE)
		var crownRoof: Node3D = showMesh(storeys,"Pediment",pediment,U*h)
		towers.append({"floors":bands,"walls":walls,"columns":columns,"spine":spine,"stones":rubble,"beam":roofBeam,"roof":crownRoof,"shaft":storeys,"node":tower,"waveRing":waveRing,"antenna":antenna,"height":h,"morphState":-1,"nodeVis":-1,"antState":-1})

func dials(time: float) -> void:
	for i: int in range(2):
		var t: float = 53.722 + i
		var dt: float = time - t
		if dt <= -0.92:
			if _clockStates[i] != 0:
				clocks[i].rotation.z = -0.92 * -1.86
				_clockStates[i] = 0
		elif dt >= 1.45:
			if _clockStates[i] != 2:
				clocks[i].rotation.z = 1.45 * 7.42
				_clockStates[i] = 2
		else:
			clocks[i].rotation.z = dt * (-1.86 if dt < 0.0 else 7.42)
			_clockStates[i] = 1
	# Unified BC transformation in unison with all on-road buildings right on "B C" (54.52..55.28s, zero tower stagger).
	var mU: float = clampf((time - 54.52) / 0.76, 0.0, 1.0)
	var targetMorphState: int = 0 if mU <= 0.0 else (2 if mU >= 1.0 else 1)
	var change: float = 0.0 if targetMorphState == 0 else (1.0 if targetMorphState == 2 else smoothstep(0.14, 0.80, mU))
	var pedU: float = 0.0 if targetMorphState == 0 else (1.0 if targetMorphState == 2 else smoothstep(0.54, 0.98, mU))
	var ringU: float = clampf(mU / 0.74, 0.0, 1.0)
	var antOut: float = 0.0 if targetMorphState == 0 else (1.0 if targetMorphState == 2 else smoothstep(0.0, 0.34, mU))
	for i: int in range(towers.size()):
		var d: Dictionary = towers[i]
		var h: float = float(d["height"])
		var nodeVis: bool = time < 56.65 + i * 0.41
		var nodeVisInt: int = 1 if nodeVis else 0
		if int(d["nodeVis"]) != nodeVisInt:
			d.node.visible = nodeVis
			d["nodeVis"] = nodeVisInt
		if not nodeVis:
			if int(d["antState"]) != 0:
				(d["antenna"] as Node3D).visible = false
				d["antState"] = 0
			continue
		if targetMorphState == 1 or int(d["morphState"]) != targetMorphState:
			var shaft: Node3D = d.shaft
			shaft.scale.y = 1.0 - change * 0.27
			d.spine.scale.x = 1.0 - change * 0.66
			d.beam.scale.x = 0.92 + 0.08 * change
			var roofVis: bool = pedU > 0.01
			if d.roof.visible != roofVis:
				d.roof.visible = roofVis
			if roofVis:
				var pedBounce: float = 1.0 + 0.065 * sin(PI * clampf((pedU - 0.68) / 0.32, 0.0, 1.0))
				d.roof.scale.y = maxf(0.001, pedU * pedBounce)
			var waveRing: Node3D = d["waveRing"] as Node3D
			var wantWave: bool = mU > 0.008 and mU < 0.74
			if waveRing.visible != wantWave:
				waveRing.visible = wantWave
			if wantWave:
				var rGlow: float = sin(PI * ringU)
				waveRing.position.y = lerpf(h + 0.35, 0.25, smoothstep(0.0, 1.0, ringU))
				waveRing.scale = Vector3(0.95 + 0.28 * rGlow, 0.7 + 1.2 * rGlow, 0.95 + 0.28 * rGlow)
				waveRing.rotation.y = -ringU * TAU * 0.75
			var floors: int = d.walls.size()
			for j: int in range(floors):
				var f: float = float(floors - j - 1) / float(floors)
				var curtain: float = smoothstep(0.02 + f * 0.24, 0.42 + f * 0.24, mU)
				var collapse: float = smoothstep(0.16 + (1.0 - f) * 0.14, 0.64 + (1.0 - f) * 0.14, mU)
				var wall: Node3D = d.walls[j]
				var wVis: bool = curtain < 0.99
				if wall.visible != wVis:
					wall.visible = wVis
				if wVis:
					wall.scale = Vector3.ONE * maxf(0.001, 1.0 - curtain)
					wall.position.y = curtain * 0.92
					wall.rotation.y = (1.0 if j % 2 == 0 else -1.0) * curtain * 0.28
				var col: Node3D = d.columns[j]
				var cVis: bool = collapse > 0.015
				if col.visible != cVis:
					col.visible = cVis
				if cVis:
					col.scale.y = maxf(0.04, collapse)
				var fl: Node3D = d.floors[j]
				var fVis: bool = collapse < 0.96
				if fl.visible != fVis:
					fl.visible = fVis
				if fVis:
					var fs: float = 1.0 - 0.95 * collapse
					fl.scale = Vector3(fs, 1.0, fs)
			for j: int in range(d.stones.size()):
				var stone: Node3D = d.stones[j]
				var rise: float = smoothstep(0.12 + 0.06 * float(j), 0.76 + 0.05 * float(j), mU)
				var sVis: bool = rise > 0.01
				if stone.visible != sVis:
					stone.visible = sVis
				if sVis:
					stone.position = Vector3(-1.79, 0, 1.65) + Vector3(-2.5 - j * 0.42, -4.2 - j * 2.6, 1.9) * (1.0 - rise)
					stone.rotation.z = (1.0 - rise) * (2.33 + 1.1 * j)
			d["morphState"] = targetMorphState
		var antenna: Node3D = d["antenna"] as Node3D
		var antVis: bool = antOut < 0.98
		var prevAnt: int = int(d["antState"])
		if not antVis:
			if prevAnt != 0:
				antenna.visible = false
				d["antState"] = 0
		elif targetMorphState == 0:
			if prevAnt != 2:
				antenna.visible = true
				antenna.position.y = h + 0.28
				antenna.scale = Vector3.ONE
				d["antState"] = 2
			antenna.rotation.y = time * (1.8 + 0.3 * float(i))
		else:
			if prevAnt != 1:
				antenna.visible = true
				d["antState"] = 1
			antenna.position.y = h + 0.28 - antOut * 0.95
			antenna.rotation.y = time * (1.8 + 0.3 * float(i)) - antOut * 3.5
			antenna.scale = Vector3.ONE * maxf(0.01, 1.0 - antOut)
	updateFlipParapets(time)

func updateFlipParapets(time: float) -> void:
	for fp: Dictionary in flipParapets:
		var fStart: float = float(fp["flipStart"])
		var fEnd: float = float(fp["flipEnd"])
		var prevState: int = int(fp["state"])
		if time <= fStart + 0.02:
			if prevState == 0:
				continue
			var adNode0: Node3D = fp["ad"] as Node3D
			var bcNode0: Node3D = fp["bc"] as Node3D
			adNode0.visible = true
			adNode0.scale = Vector3.ONE
			bcNode0.visible = false
			fp["state"] = 0
			continue
		if time >= fEnd + 0.24:
			if prevState == 2:
				continue
			var adNode2: Node3D = fp["ad"] as Node3D
			var bcNode2: Node3D = fp["bc"] as Node3D
			adNode2.visible = false
			bcNode2.visible = true
			bcNode2.scale = Vector3.ONE
			fp["state"] = 2
			continue
		var adNode: Node3D = fp["ad"] as Node3D
		var bcNode: Node3D = fp["bc"] as Node3D
		var adFade: float = 1.0 - smoothstep(fStart + 0.02, fStart + 0.14, time)
		var adVis: bool = adFade > 0.01
		if adNode.visible != adVis:
			adNode.visible = adVis
		if adVis:
			adNode.scale = Vector3(1.0, maxf(0.01, adFade), 1.0)
		var bcRise: float = smoothstep(fEnd - 0.10, fEnd + 0.24, time)
		var bcVis: bool = bcRise > 0.01
		if bcNode.visible != bcVis:
			bcNode.visible = bcVis
		if bcVis:
			var bounce: float = 1.0 + 0.08 * sin(PI * clampf((bcRise - 0.64) / 0.36, 0.0, 1.0))
			bcNode.scale = Vector3(1.0, maxf(0.01, bcRise * bounce), 1.0)
		fp["state"] = 1

func makeWing(t0: float, t1: float, side: int, width: float, paint: Color, stripe: Color, title: String) -> StaticBody3D:
	var c: Vector3 = edge(t0, side)
	var b: Relief = Relief.new()
	var count: int = ceili((t1 - t0) / 0.04)
	var stretch: Vector3 = X * side * width
	for i: int in range(count):
		var a: Vector3 = edge(lerpf(t0,t1,float(i)/count),side) - c
		var p: Vector3 = edge(lerpf(t0,t1,float(i+1)/count),side) - c
		b.panel(a,p,p+stretch,a+stretch,paint)
		b.panel(a,p,p-U*0.44,a-U*0.44,BLUE)
		b.panel(a+stretch,p+stretch,p+stretch-U*0.44,a+stretch-U*0.44,BLUE)
		if i == 0 or i == count - 1:
			var end: Vector3 = a if i == 0 else p
			b.panel(end,end+stretch,end+stretch-U*0.44,end-U*0.44,INK)
	var plate: StaticBody3D = loadBearing(root,title,b,c)
	var rim: Relief = Relief.new()
	for i: int in range(count):
		var a: Vector3 = edge(lerpf(t0,t1,float(i)/count),side) - c + U * 0.01
		var p: Vector3 = edge(lerpf(t0,t1,float(i+1)/count),side) - c + U * 0.01
		rim.beam(a+stretch,p+stretch,0.09,stripe)
		rim.beam(a,p,0.06,stripe)
	showMesh(plate,"Glaze",rim)
	return plate

func makeUnion() -> void:
	section("Confluence",52.2,61.6)
	for i: int in range(6):
		var a: float = 55.20 + 0.35 * i
		var end: float = 57.37 if i == 5 else a+0.35
		var plank: StaticBody3D = makeWing(a,end,1,3.82,SEA,SKY,"OtherBank%d" % i)
		var pin: Relief = Relief.new()
		pin.block(X*1.14-U*0.07-Z*0.48,Vector3(1.77,0.21,0.34),TEAL)
		pin.block(X*1.14-U*0.07-Z*1.18,Vector3(1.77,0.21,0.34),TEAL)
		showMesh(plank,"Connector",pin)
		var line: Relief = Relief.new()
		var rim: Vector3 = edge(a,1)
		for k: int in range(6):
			line.beam(edge(lerpf(a,end,k/6.0),1)-rim,edge(lerpf(a,end,(k+1)/6.0),1)-rim,0.14,GOLD)
		var seam: Node3D = showMesh(plank,"Seal",line,U*0.064)
		unions.append({"node":plank,"origin":plank.position,"start":56.71 + i*0.067,"side":1,"distance":1.91,"glow":seam,"drop":i == 5,"state":-1,"dropOff":NAN,"glowVis":-1})
	var flipSpecs: Array[Dictionary] = [
		{"t": 55.42, "side":  1, "len": 3.36, "wid": 0.42, "h": 0.51, "fStart": 54.36, "fEnd": 54.84, "colH": 0.72},
		{"t": 56.48, "side": -1, "len": 4.20, "wid": 0.55, "h": 0.49, "fStart": 54.96, "fEnd": 55.44, "colH": 0.90},
	]
	for fpIdx: int in range(flipSpecs.size()):
		var fs: Dictionary = flipSpecs[fpIdx]
		var fpLen: float = float(fs["len"])
		var fpWid: float = float(fs["wid"])
		var fpH: float = float(fs["h"])
		var colH: float = float(fs["colH"])
		var fpBody: StaticBody3D = post(float(fs["t"]), int(fs["side"]), fpLen, fpWid, fpH, SEA, GOLD)
		var adB: Relief = Relief.new()
		adB.block(U * 0.24, Vector3(fpWid * 0.76, 0.44, fpLen * 0.94), BLUE)
		for k: int in range(5):
			var kz: float = (float(k) - 2.0) * (fpLen * 0.19)
			adB.block(Vector3(0.0, 0.24, kz), Vector3(fpWid * 0.84, 0.30, fpLen * 0.14), SKY if k % 2 == 0 else TEAL)
		adB.block(U * 0.48, Vector3(fpWid * 0.92, 0.06, fpLen * 0.98), SKY)
		var adMesh: Node3D = showMesh(fpBody, "AdGlassParapet%d" % fpIdx, adB, U * fpH)
		var bcB: Relief = Relief.new()
		bcB.block(U * 0.04, Vector3(fpWid * 1.12, 0.08, fpLen * 1.02), STONE)
		for k: int in range(5):
			var kz: float = (float(k) - 2.0) * (fpLen * 0.205)
			var cRad: float = minf(fpWid * 0.38, 0.16)
			bcB.drum(Vector3(0.0, 0.08, kz), cRad, colH, PAPER, 10, 0.95)
			bcB.drum(Vector3(0.0, 0.08, kz), cRad * 1.16, 0.06, STONE, 10)
			bcB.block(Vector3(0.0, 0.08 + colH, kz), Vector3(cRad * 2.5, 0.08, cRad * 2.5), PAPER)
		bcB.block(U * (0.14 + colH), Vector3(fpWid * 1.18, 0.14, fpLen * 1.04), STONE)
		bcB.block(U * (0.23 + colH), Vector3(fpWid * 1.24, 0.065, fpLen * 1.06), GOLD)
		var bcMesh: Node3D = showMesh(fpBody, "BcColonnadeParapet%d" % fpIdx, bcB, U * fpH)
		flipParapets.append({"ad": adMesh, "bc": bcMesh, "flipStart": float(fs["fStart"]), "flipEnd": float(fs["fEnd"]), "state": -1})
	updateFlipParapets(0.0)
	var ripple: Relief = Relief.new()
	ripple.ring(Vector3.ZERO,1.0,0.046,SKY,false,40)
	var p: Vector3 = FRAME.transposed() * Vector3(road.level.routePosition(58.66)) - U*0.50
	for i: int in range(3):
		pool.append(showMesh(root,"Echo%d" % i,ripple,p+U*0.006))
	var film: Relief = Relief.new()
	var heading: Vector3 = (FRAME.transposed() * (Vector3(road.level.routePosition(58.90))-Vector3(road.level.routePosition(58.66)))).normalized()
	var across: Vector3 = U.cross(heading)
	for n: int in range(32):
		var a: float = TAU*n/32.0
		var b: float = TAU*(n+1)/32.0
		var left: Vector3 = Vector3(cos(a),0,sin(a))*2.57
		var right: Vector3 = Vector3(cos(b),0,sin(b))*2.57
		var bowA: float = 0.69*smoothstep(1.76,2.5,absf(left.dot(across)))
		var bowB: float = 0.69*smoothstep(1.76,2.5,absf(right.dot(across)))
		film.facet(Vector3.ZERO,left*0.78,right*0.78,SKY)
		film.panel(left*0.78,left+U*bowA,right+U*bowB,right*0.78,SKY)
	pool.append(showMesh(root,"BowedMembrane",film,p+U*0.002,true))
	# #15: Golden center weld-seam beam & halo flashing as the two banks unite (56.1..56.8s) + tipping cliff-lip accent at 57.18s.
	var weldOrigin: Vector3 = at(55.25)
	var weldBatch: Relief = Relief.new()
	var haloBatch: Relief = Relief.new()
	var weldSteps: int = 12
	for s: int in range(weldSteps):
		var ta: float = lerpf(55.25, 57.28, float(s) / float(weldSteps))
		var tb: float = lerpf(55.25, 57.28, float(s + 1) / float(weldSteps))
		var seamA: Vector3 = edge(ta, 1, 0.0) - weldOrigin + U * 0.048
		var seamB: Vector3 = edge(tb, 1, 0.0) - weldOrigin + U * 0.048
		weldBatch.beam(seamA, seamB, 0.22, GOLD)
		weldBatch.beam(seamA + U * 0.04, seamB + U * 0.04, 0.095, PAPER)
		var midA: Vector3 = at(ta) - weldOrigin + U * 0.022
		var midB: Vector3 = at(tb) - weldOrigin + U * 0.022
		weldBatch.beam(midA, midB, 0.12, GOLD)
		haloBatch.panel(seamA - X * 0.42 + U * 0.02, seamB - X * 0.42 + U * 0.02, seamB + X * 0.42 + U * 0.02, seamA + X * 0.42 + U * 0.02, GOLD)
		haloBatch.panel(seamA, seamB, seamB + U * 0.85, seamA + U * 0.85, PAPER)
	weldBeam = showMesh(root, "UniteWeldSeam", weldBatch, weldOrigin)
	weldHalo = showMesh(root, "UniteWeldHalo", haloBatch, weldOrigin, true)
	cliffLipBase = at(57.18)
	var lipLeft: float = edge(57.18, -1, 0.08).x - cliffLipBase.x
	var lipRight: float = edge(57.18, 1, 0.08).x - cliffLipBase.x
	var lipW: float = lipRight - lipLeft
	var lipMidX: float = (lipLeft + lipRight) * 0.5
	var lipDepth: float = (57.35 - 57.18) * road.speed
	var lipBatch: Relief = Relief.new()
	# Pure visual overhanging cliff-lip fascia & downward-leading golden bevel right at E03 brink (0 collision).
	lipBatch.block(Vector3(lipMidX, -0.14, -(lipDepth + 0.36)), Vector3(lipW + 0.22, 0.24, 0.72), SEA)
	lipBatch.block(Vector3(lipMidX, -0.02, -(lipDepth + 0.36)), Vector3(lipW + 0.26, 0.045, 0.68), GOLD)
	lipBatch.block(Vector3(lipMidX, -0.015, -(lipDepth + 0.64)), Vector3(lipW * 0.76, 0.05, 0.14), SKY)
	for side: int in [-1, 1]:
		var sx: float = lipRight if side > 0 else lipLeft
		lipBatch.beam(Vector3(sx, -0.02, 0.0), Vector3(sx, -0.02, -(lipDepth + 0.68)), 0.11, GOLD)
	cliffLip = showMesh(root, "DeeplyCliffLip", lipBatch, cliffLipBase)

func updateUnion(time: float) -> void:
	for d: Dictionary in unions:
		var start: float = float(d["start"])
		var hasGlow: bool = d.has("glow")
		var isDrop: bool = hasGlow and bool(d["drop"])
		var endT: float = start + (0.61 if hasGlow else 0.27)
		var curDrop: float = road.dropOffset if isDrop else 0.0
		var prevState: int = int(d["state"])
		if time <= start:
			if prevState == 0 and (not isDrop or float(d["dropOff"]) == curDrop):
				continue
			var pos0: Vector3 = (d["origin"] as Vector3) + X * (float(d["side"]) * float(d["distance"]))
			if isDrop:
				pos0.y += curDrop
			(d["node"] as Node3D).position = pos0
			if hasGlow and int(d["glowVis"]) != 0:
				(d["glow"] as Node3D).visible = false
				d["glowVis"] = 0
			d["state"] = 0
			d["dropOff"] = curDrop
			continue
		if time >= endT:
			if prevState == 2 and (not isDrop or float(d["dropOff"]) == curDrop):
				continue
			var pos2: Vector3 = d["origin"] as Vector3
			if isDrop:
				pos2 = Vector3(pos2.x, pos2.y + curDrop, pos2.z)
			(d["node"] as Node3D).position = pos2
			if hasGlow and int(d["glowVis"]) != 0:
				(d["glow"] as Node3D).visible = false
				d["glowVis"] = 0
			d["state"] = 2
			d["dropOff"] = curDrop
			continue
		var close: float = smoothstep(start, start + 0.27, time)
		var pos1: Vector3 = (d["origin"] as Vector3) + X * (float(d["side"]) * float(d["distance"]) * (1.0 - close))
		if isDrop:
			pos1.y += curDrop
		(d["node"] as Node3D).position = pos1
		if hasGlow:
			var gVis: bool = time > start + 0.10 and time < start + 0.61
			var gVisInt: int = 1 if gVis else 0
			var glowNode: Node3D = d["glow"] as Node3D
			if int(d["glowVis"]) != gVisInt:
				glowNode.visible = gVis
				d["glowVis"] = gVisInt
			if gVis:
				glowNode.scale.y = 0.34 + 1.3 * sin(PI * smoothstep(start + 0.10, start + 0.61, time))
		d["state"] = 1
		d["dropOff"] = curDrop
	if is_instance_valid(weldBeam) and is_instance_valid(weldHalo):
		var weldIn: float = smoothstep(56.05, 56.24, time)
		var weldOut: float = 1.0 - smoothstep(56.78, 57.12, time)
		var weldAmp: float = weldIn * weldOut
		var weldVis: bool = weldAmp > 0.005
		var wVisInt: int = 1 if weldVis else 0
		if _weldVis != wVisInt:
			weldBeam.visible = weldVis
			weldHalo.visible = weldVis
			_weldVis = wVisInt
		if weldVis:
			var sweepZ: float = maxf(0.04, smoothstep(56.06, 56.66, time))
			var shimmer: float = 0.80 + 0.20 * sin(time * 28.0)
			weldBeam.scale = Vector3(1.0 + 0.45 * weldAmp, 0.35 + 2.2 * weldAmp * shimmer, sweepZ)
			weldHalo.scale = Vector3(1.0, 0.25 + 1.65 * weldAmp * shimmer, sweepZ)
	if is_instance_valid(cliffLip):
		if time < 52.2 or time >= 59.4:
			if _cliffLipState != 0:
				cliffLip.visible = false
				_cliffLipState = 0
		elif time <= 57.18 and road.dropOffset == 0.0:
			if _cliffLipState != 2:
				cliffLip.visible = true
				cliffLip.position = cliffLipBase
				cliffLip.rotation.x = 0.0
				_cliffLipState = 2
				_cliffLipDrop = 0.0
		else:
			if _cliffLipState != 1 and not cliffLip.visible:
				cliffLip.visible = true
			var tipU: float = smoothstep(57.18, 57.52, time)
			var dropTip: float = smoothstep(57.51, 58.35, time)
			cliffLip.position = cliffLipBase + Vector3(0.0, road.dropOffset, 0.0)
			cliffLip.rotation.x = -(deg_to_rad(15.0) * tipU + deg_to_rad(20.0) * dropTip)
			_cliffLipState = 1
			_cliffLipDrop = road.dropOffset
	if time < 61.6:
		if time <= 58.49 or time >= 59.89:
			if _poolState != 0:
				for i: int in range(3):
					pool[i].visible = false
				pool[3].scale.y = 0.05
				_poolState = 0
		else:
			_poolState = 1
			for i: int in range(3):
				var phase: float = smoothstep(58.57, 59.56, time - i * 0.11)
				var pVis: bool = phase > 0.005 and phase < 0.99
				if pool[i].visible != pVis:
					pool[i].visible = pVis
				if pVis:
					var radius: float = 0.01 + phase * 3.28
					pool[i].scale = Vector3(radius, 0.08, radius)
			pool[3].scale.y = 0.05 + 0.52 * sin(PI * smoothstep(58.49, 59.16, time))

func appendSculptedOrangeArc(
	meshBatch: Relief,
	colBody: StaticBody3D,
	centerPos: Vector3,
	side: int,
	inPts: PackedVector2Array,
	outPts: PackedVector2Array,
	arcHeight: float,
	colHeight: float,
	innerTone: Color,
	outerTone: Color,
	bevelTone: Color,
	topTone: Color,
	crestTone: Color,
	colStride: int = 2
) -> void:
	var count: int = inPts.size()
	if count < 2 or outPts.size() != count:
		return
	var plinthCol: Color = Color("2a1424")
	var capCol: Color = outerTone.lerp(innerTone, 0.45)
	var outerBevelCol: Color = outerTone.lerp(bevelTone, 0.55)
	var yBase: float = -0.04
	var yPlinth: float = 0.04
	var yBevel: float = arcHeight - 0.08
	var yTop: float = arcHeight
	var yCrest: float = arcHeight + 0.026

	var normals: PackedVector2Array = PackedVector2Array()
	normals.resize(count)
	for i: int in range(count):
		var dVec: Vector2 = outPts[i] - inPts[i]
		normals[i] = dVec.normalized() if dVec.length_squared() > 0.000001 else Vector2(float(side), 0.0)

	for i: int in range(count - 1):
		var in0: Vector2 = inPts[i]
		var in1: Vector2 = inPts[i + 1]
		var out0: Vector2 = outPts[i]
		var out1: Vector2 = outPts[i + 1]
		var n0: Vector2 = normals[i]
		var n1: Vector2 = normals[i + 1]

		var plIn0: Vector2 = in0 - n0 * 0.022
		var plIn1: Vector2 = in1 - n1 * 0.022
		var plOut0: Vector2 = out0 + n0 * 0.022
		var plOut1: Vector2 = out1 + n1 * 0.022
		var bevIn0: Vector2 = in0 + n0 * 0.055
		var bevIn1: Vector2 = in1 + n1 * 0.055
		var bevOut0: Vector2 = out0 - n0 * 0.055
		var bevOut1: Vector2 = out1 - n1 * 0.055
		var crOut0: Vector2 = bevIn0 + n0 * 0.095
		var crOut1: Vector2 = bevIn1 + n1 * 0.095

		var pBaseIn0: Vector3 = centerPos + Vector3(plIn0.x, yBase, plIn0.y)
		var pBaseIn1: Vector3 = centerPos + Vector3(plIn1.x, yBase, plIn1.y)
		var pBaseOut0: Vector3 = centerPos + Vector3(plOut0.x, yBase, plOut0.y)
		var pBaseOut1: Vector3 = centerPos + Vector3(plOut1.x, yBase, plOut1.y)

		var pPlIn0: Vector3 = centerPos + Vector3(plIn0.x, yPlinth, plIn0.y)
		var pPlIn1: Vector3 = centerPos + Vector3(plIn1.x, yPlinth, plIn1.y)
		var pPlOut0: Vector3 = centerPos + Vector3(plOut0.x, yPlinth, plOut0.y)
		var pPlOut1: Vector3 = centerPos + Vector3(plOut1.x, yPlinth, plOut1.y)

		var pWallIn0: Vector3 = centerPos + Vector3(in0.x, yPlinth, in0.y)
		var pWallIn1: Vector3 = centerPos + Vector3(in1.x, yPlinth, in1.y)
		var pWallOut0: Vector3 = centerPos + Vector3(out0.x, yPlinth, out0.y)
		var pWallOut1: Vector3 = centerPos + Vector3(out1.x, yPlinth, out1.y)

		var pMidIn0: Vector3 = centerPos + Vector3(in0.x, yBevel, in0.y)
		var pMidIn1: Vector3 = centerPos + Vector3(in1.x, yBevel, in1.y)
		var pMidOut0: Vector3 = centerPos + Vector3(out0.x, yBevel, out0.y)
		var pMidOut1: Vector3 = centerPos + Vector3(out1.x, yBevel, out1.y)

		var pTopIn0: Vector3 = centerPos + Vector3(bevIn0.x, yTop, bevIn0.y)
		var pTopIn1: Vector3 = centerPos + Vector3(bevIn1.x, yTop, bevIn1.y)
		var pTopOut0: Vector3 = centerPos + Vector3(bevOut0.x, yTop, bevOut0.y)
		var pTopOut1: Vector3 = centerPos + Vector3(bevOut1.x, yTop, bevOut1.y)

		var pCrIn0: Vector3 = centerPos + Vector3(bevIn0.x, yCrest, bevIn0.y)
		var pCrIn1: Vector3 = centerPos + Vector3(bevIn1.x, yCrest, bevIn1.y)
		var pCrOut0: Vector3 = centerPos + Vector3(crOut0.x, yCrest, crOut0.y)
		var pCrOut1: Vector3 = centerPos + Vector3(crOut1.x, yCrest, crOut1.y)
		var pCrBaseOut0: Vector3 = centerPos + Vector3(crOut0.x, yTop, crOut0.y)
		var pCrBaseOut1: Vector3 = centerPos + Vector3(crOut1.x, yTop, crOut1.y)

		# Grounded plinth skirt
		meshBatch.panel(pBaseIn0, pBaseIn1, pPlIn1, pPlIn0, plinthCol)
		meshBatch.panel(pPlIn0, pPlIn1, pWallIn1, pWallIn0, plinthCol)
		meshBatch.panel(pBaseOut0, pPlOut0, pPlOut1, pBaseOut1, plinthCol)
		meshBatch.panel(pPlOut0, pWallOut0, pWallOut1, pPlOut1, plinthCol)

		# Curved warm-orange body walls, chamfer bevels, top deck, and luminous inner crest
		meshBatch.panel(pWallIn0, pWallIn1, pMidIn1, pMidIn0, innerTone)
		meshBatch.panel(pMidIn0, pMidIn1, pTopIn1, pTopIn0, bevelTone)
		meshBatch.panel(pWallOut0, pMidOut0, pMidOut1, pWallOut1, outerTone)
		meshBatch.panel(pMidOut0, pTopOut0, pTopOut1, pMidOut1, outerBevelCol)
		meshBatch.panel(pTopIn0, pTopIn1, pTopOut1, pTopOut0, topTone)
		meshBatch.panel(pTopIn0, pTopIn1, pCrIn1, pCrIn0, crestTone)
		meshBatch.panel(pCrIn0, pCrIn1, pCrOut1, pCrOut0, crestTone)
		meshBatch.panel(pCrOut0, pCrOut1, pCrBaseOut1, pCrBaseOut0, bevelTone)

		if i == 0:
			meshBatch.panel(pBaseIn0, pPlIn0, pPlOut0, pBaseOut0, plinthCol)
			meshBatch.panel(pWallIn0, pMidIn0, pMidOut0, pWallOut0, capCol)
			meshBatch.panel(pMidIn0, pTopIn0, pTopOut0, pMidOut0, outerBevelCol)
		if i == count - 2:
			meshBatch.panel(pBaseOut1, pPlOut1, pPlIn1, pBaseIn1, plinthCol)
			meshBatch.panel(pWallOut1, pMidOut1, pMidIn1, pWallIn1, capCol)
			meshBatch.panel(pMidOut1, pTopOut1, pTopIn1, pMidIn1, outerBevelCol)

	if colBody != null and colHeight > 0.0:
		var idx: int = 0
		while idx < count - 1:
			var nextIdx: int = mini(count - 1, idx + colStride)
			var segIn0: Vector2 = inPts[idx]
			var segIn1: Vector2 = inPts[nextIdx]
			var segOut0: Vector2 = outPts[idx]
			var segOut1: Vector2 = outPts[nextIdx]
			var segVec: Vector2 = segIn1 - segIn0
			var segLen: float = segVec.length()
			if segLen > 0.02:
				var segDir: Vector2 = segVec / segLen
				var segOutN: Vector2 = Vector2(segDir.y, -segDir.x)
				if segOutN.x * float(side) < 0.0:
					segOutN = -segOutN
				var midIn: Vector2 = (segIn0 + segIn1) * 0.5
				var midOut: Vector2 = (segOut0 + segOut1) * 0.5
				var segThick: float = maxf(0.24, (midOut - midIn).dot(segOutN))
				var boxCenterXZ: Vector2 = midIn + segOutN * (segThick * 0.5)
				var axisX: Vector3 = Vector3(segOutN.x, 0.0, segOutN.y).normalized()
				var axisZ: Vector3 = axisX.cross(U).normalized()
				var boxShape: BoxShape3D = BoxShape3D.new()
				boxShape.size = Vector3(segThick, colHeight, segLen + 0.04)
				var colShape: CollisionShape3D = CollisionShape3D.new()
				colShape.shape = boxShape
				colShape.transform = Transform3D(Basis(axisX, U, axisZ), centerPos + Vector3(boxCenterXZ.x, colHeight * 0.5, boxCenterXZ.y))
				colBody.add_child(colShape)
			idx = nextIdx

func buildPoolOrangeArcs(poolCenter: Vector3) -> void:
	var arcBody: StaticBody3D = StaticBody3D.new()
	arcBody.name = "PoolOrangeArcs"
	arcBody.collision_layer = 4
	arcBody.collision_mask = 0
	root.add_child(arcBody)

	var arcBatch: Relief = Relief.new()
	var innerSteps: int = 32
	var innerSpecs: Array[Dictionary] = [
		{"side": -1, "zStart": -7.60, "zEnd": 6.75, "xBelly": 3.48, "xStart": 2.74, "xEnd": 2.46, "thickMid": 0.58, "thickTip": 0.30},
		{"side":  1, "zStart": -7.60, "zEnd": 6.50, "xBelly": 3.48, "xStart": 2.52, "xEnd": 2.90, "thickMid": 0.58, "thickTip": 0.30},
	]
	for spec: Dictionary in innerSpecs:
		var side: int = int(spec["side"])
		var zStart: float = float(spec["zStart"])
		var zEnd: float = float(spec["zEnd"])
		var xBelly: float = float(spec["xBelly"])
		var xStart: float = float(spec["xStart"])
		var xEnd: float = float(spec["xEnd"])
		var thickMid: float = float(spec["thickMid"])
		var thickTip: float = float(spec["thickTip"])
		var inPts: PackedVector2Array = PackedVector2Array()
		var outPts: PackedVector2Array = PackedVector2Array()
		inPts.resize(innerSteps + 1)
		outPts.resize(innerSteps + 1)
		for i: int in range(innerSteps + 1):
			var u: float = float(i) / float(innerSteps)
			var zVal: float = lerpf(zStart, zEnd, u)
			var sVal: float = 2.0 * u - 1.0
			var arch: float = maxf(0.0, 1.0 - pow(absf(sVal), 1.85))
			var xLinear: float = lerpf(xStart, xEnd, u)
			var xIn: float = float(side) * lerpf(xLinear, xBelly, arch)
			inPts[i] = Vector2(xIn, zVal)
		for i: int in range(innerSteps + 1):
			var u: float = float(i) / float(innerSteps)
			var pPrev: Vector2 = inPts[maxi(0, i - 1)]
			var pNext: Vector2 = inPts[mini(innerSteps, i + 1)]
			var tang: Vector2 = (pNext - pPrev).normalized()
			var nOut: Vector2 = Vector2(tang.y, -tang.x)
			if nOut.x * float(side) < 0.0:
				nOut = -nOut
			var thick: float = lerpf(thickTip, thickMid, pow(sin(u * PI), 0.7))
			outPts[i] = inPts[i] + nOut * thick
		appendSculptedOrangeArc(
			arcBatch, arcBody, poolCenter, side, inPts, outPts,
			0.54, 0.72,
			Color("ef721c"), Color("c64e12"), Color("ff9b30"), Color("ffb142"), Color("ffd470"),
			2
		)

	# Concentric outer circular rim orange arcs hugging the circular deck contour (100% grounded inside rim)
	var outerSteps: int = 28
	var tOuterStart: float = 65.34
	var tOuterEnd: float = 66.38
	for side: int in [-1, 1]:
		var outPts: PackedVector2Array = PackedVector2Array()
		var inPts: PackedVector2Array = PackedVector2Array()
		outPts.resize(outerSteps + 1)
		inPts.resize(outerSteps + 1)
		for i: int in range(outerSteps + 1):
			var u: float = float(i) / float(outerSteps)
			var tSample: float = lerpf(tOuterEnd, tOuterStart, u)
			var rimPt: Vector3 = edge(tSample, side, -0.24) - poolCenter
			outPts[i] = Vector2(rimPt.x, rimPt.z)
		for i: int in range(outerSteps + 1):
			var u: float = float(i) / float(outerSteps)
			var pPrev: Vector2 = outPts[maxi(0, i - 1)]
			var pNext: Vector2 = outPts[mini(outerSteps, i + 1)]
			var tang: Vector2 = (pNext - pPrev).normalized()
			var nOut: Vector2 = Vector2(tang.y, -tang.x)
			if nOut.x * float(side) < 0.0:
				nOut = -nOut
			var thick: float = lerpf(0.28, 0.40, pow(sin(u * PI), 0.65))
			inPts[i] = outPts[i] - nOut * thick
		appendSculptedOrangeArc(
			arcBatch, arcBody, poolCenter, side, inPts, outPts,
			0.42, 0.64,
			Color("e66b1a"), Color("b84710"), Color("f89228"), Color("ffa93c"), Color("ffcc66"),
			2
		)

	var arcView: MeshInstance3D = showMesh(arcBody, "PoolOrangeArcsMesh", arcBatch)
	arcView.visibility_range_end = 96.0
	road.obstacleBodies.append(arcBody)

func makeKeyboard() -> void:
	section("ResonanceChannels",57.8,71.7)
	var bed: Relief = Relief.new()
	var poolCenter: Vector3 = at(65.86)
	for side: int in [-1,1]:
		var channels: Relief = Relief.new()
		for i: int in range(14):
			var a: Vector3 = edge(62.94 + 0.145 * i,side,-0.18) + U * 0.08
			var b: Vector3 = edge(63.085 + 0.145 * i,side,-0.18) + U * 0.08
			channels.beam(a,b,0.12,SKY)
			bed.beam(a-U*0.14,b-U*0.14,0.29,INK)
		var end: Vector3 = edge(64.96,side)
		bed.block(end + U*0.21,Vector3(0.85,0.43,0.56),INK)
		lanes.append(showMesh(root,"OuterChannel",channels))
		var light: Relief = Relief.new()
		light.drum(Vector3.ZERO,0.35,0.12,SKY)
		lanes.append(showMesh(root,"Signal",light,poolCenter))
		var longSlot: Relief = Relief.new()
		for i: int in range(1):
			var a: Vector3 = edge(66.64 + 0.202 * i,side,-0.19)
			var b: Vector3 = edge(66.842 + 0.202 * i,side,-0.19)
			longSlot.beam(a,b,0.42 if side < 0 else 0.12,SKY if side > 0 else BLUE)
		showMesh(root,"ShallowChannel",longSlot)
	buildPoolOrangeArcs(poolCenter)
	showMesh(root,"EndCaps",bed)
	var wave: Relief = Relief.new()
	wave.ring(Vector3.ZERO,1.0,0.051,PAPER,false,40)
	lanes.append(showMesh(root,"ConvergedWave",wave,at(65.86)+U*0.005))
	var enterDummy: Node3D = group(root,"FirstEnterBase",at(69.47)-U*0.077)
	_lanes5BaseY = at(69.47).y
	enterDummy.visible = false
	lanes.append(enterDummy)
	for t: float in road.level.turns:
		if t >= 60.63 and t <= 63.12:
			keyTimes.append(t)
			litKeys.append(slab(root,"Pulse%d" % keyTimes.size(),at(t),Vector3(1.85,0.050,0.25),SKY))
	_litKeyVis = PackedByteArray()
	_litKeyVis.resize(litKeys.size())
	_litKeyVis.fill(2)

func makeSimulation() -> void:
	section("Simulation",65.96,76.4)
	for layer: int in range(2):
		var box: Node3D = group(root,"GlassBox%d" % layer)
		var shell: Relief = Relief.new()
		var facade: Relief = Relief.new()
		for side: int in [-1,1]:
			var height: float = 3.44 + layer*2.06
			var lip: Relief = Relief.new()
			for i: int in range(11):
				var t: float = 69.97 + i * 0.310
				var a: Vector3 = edge(t,side,0.34 + 2.32*layer)
				var b: Vector3 = edge(t+0.310,side,0.34 + 2.32*layer)
				facade.panel(a,b,b+U*height,a+U*height,SKY if layer == 0 else BLUE)
				shell.beam(a+U*height,b+U*height,0.13,SKY if layer == 0 else BLUE)
				shell.beam(a,b,0.32,INK)
				if i % 4 == 0 or i == 10:
					shell.beam(a,a+U*height,0.24,BLUE)
					shell.block(a+U*height,Vector3.ONE*0.43,PAPER)
				if layer == 1:
					lip.panel(a,b,b-X*side*2.34,a-X*side*2.34,TEAL)
			if layer == 1:
				showMesh(box, "OuterHatch%d" % side,lip)
		for t: float in [69.97,73.32]:
			var a: Vector3 = edge(t,-1,0.34+2.32*layer)
			var b: Vector3 = edge(t,1,0.34+2.32*layer)
			var high: Vector3 = U * (3.44 + layer*2.06)
			shell.beam(a+high,b+high,0.16,SKY)
			if t > 73.0:
				facade.panel(a+high,b+high,b+high*0.76,a+high*0.76,STONE)
		showMesh(box,"CornerPosts",shell)
		showMesh(box,"Panes",facade,Vector3.ZERO,true)
		cages.append(box)
	var back: Vector3 = edge(69.97,1) - edge(69.97,-1)
	var wall: Node3D = group(root,"EndOfSimulation",at(69.97))
	slab(wall,"ClosingPane",U*1.68,Vector3(back.length(),3.28,0.13),SKY,true)
	slab(wall,"Crack",U*0.1,Vector3(back.length(),0.13,0.17),RED)
	cages.append(wall)
	for side: int in [-1,1]:
		post(71.22 if side > 0 else 72.12,side,2.2,0.88,0.91,SEA,SKY)
	var exitRight: Vector3 = edge(73.38, 1)
	var crownTerracePos: Vector3 = exitRight + Vector3(0.53, 1.60, -11.50)
	crown1TerraceWorldPos = FRAME * crownTerracePos
	var terrace: Relief = Relief.new()
	terrace.block(crownTerracePos - U * 0.18, Vector3(4.20, 0.36, 3.60), INK)
	terrace.block(crownTerracePos + Vector3(0.0, -0.055, -1.755), Vector3(4.24, 0.09, 0.09), SKY)
	terrace.block(crownTerracePos + Vector3(0.0, -0.055, 1.755), Vector3(4.24, 0.09, 0.09), SKY)
	terrace.block(crownTerracePos + Vector3(-2.055, -0.055, 0.0), Vector3(0.09, 0.09, 3.60), SKY)
	terrace.block(crownTerracePos + Vector3(2.055, -0.055, 0.0), Vector3(0.09, 0.09, 3.60), SKY)
	for cxSign: float in [-1.0, 1.0]:
		for czSign: float in [-1.0, 1.0]:
			terrace.block(crownTerracePos + Vector3(cxSign * 2.02, -0.06, czSign * 1.72), Vector3(0.26, 0.24, 0.26), PAPER)
	terrace.block(crownTerracePos - U * 0.54, Vector3(4.42, 0.36, 3.82), SEA)
	terrace.block(crownTerracePos - U * 0.74, Vector3(4.06, 0.08, 3.46), TEAL)
	terrace.block(crownTerracePos - U * 0.96, Vector3(3.84, 0.48, 3.24), BLUE)
	terrace.block(crownTerracePos - U * 13.20, Vector3(3.26, 24.0, 2.72), INK)
	for pxSign: float in [-1.0, 1.0]:
		for pzSign: float in [-1.0, 1.0]:
			terrace.block(crownTerracePos + Vector3(pxSign * 1.56, -13.20, pzSign * 1.28), Vector3(0.34, 24.0, 0.34), SEA)
		terrace.block(crownTerracePos + Vector3(pxSign * 0.88, -12.60, 1.37), Vector3(0.12, 22.0, 0.06), TEAL)
	showMesh(root, "Crown1SignTerrace", terrace)
	_cageAt70Y = at(70.0).y

func keysAndGlass(time: float) -> void:
	if time < 71.7:
		for i: int in range(litKeys.size()):
			var t: float = keyTimes[i]
			var hit: float = road.hitAt(t)
			var pulse: float = smoothstep(hit, hit + 0.39, time)
			var kVis: bool = hit >= 0.0 and time >= hit and pulse < 0.999
			if not kVis:
				if _litKeyVis[i] != 0:
					litKeys[i].visible = false
					_litKeyVis[i] = 0
				continue
			if _litKeyVis[i] != 1:
				litKeys[i].visible = true
				_litKeyVis[i] = 1
			var side: int = 1 if road.lateral(t) > road.valueAt(road.centers, t) else -1
			litKeys[i].position = edge(t, side).lerp(edge(t, -side), pulse) + U * 0.08
		for side: int in range(2):
			var chVis: bool = time < 63.37 + side * 0.94
			var chNode: Node3D = lanes[2 * side]
			if chNode.visible != chVis:
				chNode.visible = chVis
			var sigNode: Node3D = lanes[2 * side + 1]
			var sigVis: bool = time > 64.8 and time < 65.8
			if sigNode.visible != sigVis:
				sigNode.visible = sigVis
			if sigVis:
				sigNode.position = edge(65.86, side * 2 - 1).lerp(at(65.86), smoothstep(64.94, 65.69, time)) + U * 0.10
		var w4Vis: bool = time > 65.69 and time < 66.62
		if lanes[4].visible != w4Vis:
			lanes[4].visible = w4Vis
		if w4Vis:
			var radius: float = 0.01 + 6.89 * smoothstep(65.69, 66.62, time)
			lanes[4].scale = Vector3(radius, 0.08, radius)
		if time <= 67.78:
			if _lanes5State != 0:
				lanes[5].position.y = _lanes5BaseY - 1.277
				_lanes5State = 0
		elif time >= 68.33:
			if _lanes5State != 2:
				lanes[5].position.y = _lanes5BaseY - 0.077
				_lanes5State = 2
		else:
			lanes[5].position.y = _lanes5BaseY - 0.077 - 1.2 * (1.0 - smoothstep(67.78, 68.33, time))
			_lanes5State = 1
	if time >= 65.96:
		for i: int in range(2):
			var rStart: float = 69.45 + 1.42 * i
			var rEnd: float = 70.09 + 1.5 * i
			if time <= rStart:
				if _cageStates[i] != 0:
					cages[i].scale.y = 0.004
					cages[i].position.y = _cageAt70Y * 0.996
					cages[i].visible = false
					_cageStates[i] = 0
			elif time >= rEnd:
				if _cageStates[i] != 2:
					cages[i].scale.y = 1.0
					cages[i].position.y = 0.0
					cages[i].visible = true
					_cageStates[i] = 2
			else:
				var raise: float = smoothstep(rStart, rEnd, time)
				var sy: float = maxf(0.004, raise)
				cages[i].scale.y = sy
				cages[i].position.y = _cageAt70Y * (1.0 - sy)
				var cVis: bool = raise > 0.01
				if cages[i].visible != cVis:
					cages[i].visible = cVis
				_cageStates[i] = 1
		if time <= 72.45:
			if _cageStates[3] != 0:
				for i: int in range(2):
					var ch: Node3D = cages[1].get_child(i) as Node3D
					ch.position.y = 0.0
					ch.position.x = 0.0
				_cageStates[3] = 0
		elif time >= 73.32:
			if _cageStates[3] != 2:
				for i: int in range(2):
					var ch: Node3D = cages[1].get_child(i) as Node3D
					ch.position.y = -4.5
					ch.position.x = (i * 2 - 1) * 2.86
				_cageStates[3] = 2
		else:
			var hSlide: float = smoothstep(72.45, 73.32, time)
			for i: int in range(2):
				var ch: Node3D = cages[1].get_child(i) as Node3D
				ch.position.y = -4.5 * hSlide
				ch.position.x = (i * 2 - 1) * 2.86 * hSlide
			_cageStates[3] = 1
		if time < 70.08:
			if _cageStates[2] != 0:
				cages[2].visible = false
				cages[2].scale.y = 0.001
				_cageStates[2] = 0
		elif time >= 70.7:
			if _cageStates[2] != 2:
				cages[2].visible = true
				cages[2].scale.y = 1.0
				_cageStates[2] = 2
		else:
			if _cageStates[2] != 1:
				cages[2].visible = true
			cages[2].scale.y = maxf(0.001, smoothstep(70.08, 70.7, time))
			_cageStates[2] = 1

func makeResonance() -> void:
	section("TuningGlass",99.9,113.4)
	# Keep a zero-render motion anchor for TuningGlass/ResonanceFilm15 (monitored by motion_audit) without in-road vertical clipping geometry.
	var filmAnchor: Node3D = group(root, "ResonanceFilm15", edge(107.66, 1, 0.47) + U * 0.27)
	filmAnchor.set_meta("filmIndex", 15)
	membranes.append(filmAnchor)
	for i: int in range(8):
		var a: float = 108.00 + i*0.3
		for side: int in [-1,1]:
			var tile: StaticBody3D = makeWing(a,a+0.3,side,2.8 if i % 2 else 3.53,STONE,TEAL if side > 0 else GOLD,"PuzzleHalf")
			var start: float = 109.85 if i == 7 and side > 0 else 107.44 + i*0.28
			unions.append({"node":tile,"origin":tile.position,"start":start,"side":side,"distance":5.32 if start > 109.7 else 3.16,"state":-1,"dropOff":NAN,"glowVis":-1})
	var p: Vector3 = at(110.35)
	_crownBasePos = p
	var baseRadius: float = edge(110.35,1).x - p.x + 0.25
	var frame: Relief = Relief.new()
	for side: int in [-1,1]:
		var leg: Vector3 = edge(110.35,side,0.25)
		frame.block(leg+U*0.82,Vector3(0.66,1.64,0.82),INK)
		frame.block(leg+U*1.62,Vector3(0.68,0.14,0.84),GOLD)
	var center: Vector3 = p+U*1.60
	arc(frame,center,baseRadius,0,PI*0.39,0.34,SKY,18)
	arc(frame,center,baseRadius,PI*0.61,PI,0.34,RED,18)
	showMesh(root,"CompletionRing",frame)
	var final: Relief = Relief.new()
	arc(final,Vector3.ZERO,baseRadius,PI*0.39,PI*0.61,0.34,PAPER,12)
	final.block(U*baseRadius,Vector3(0.72,0.58,0.77),GOLD)
	crown = showMesh(root,"LastPiece",final,center)
	var light: Relief = Relief.new()
	arc(light,center,baseRadius+0.26,0,PI,0.14,PAPER,48)
	ringLight = showMesh(root,"CrownFlash",light)
	# #29: Symmetrical left/right geometric completion wing plates framing 108.0..110.6s (+/-1.1m -> 0.0) + warm-white halo.
	completionWings.clear()
	for k: int in range(6):
		var t0: float = 108.02 + float(k) * 0.42
		var t1: float = t0 + 0.40
		for side: int in [-1, 1]:
			var pivot: Vector3 = edge(t0, side, 0.04) + U * 0.024
			var wingBatch: Relief = Relief.new()
			var subN: int = 3
			var wWidth: float = 1.18
			var trimCol: Color = SKY if side > 0 else GOLD
			for s: int in range(subN):
				var ta: float = lerpf(t0, t1, float(s) / float(subN))
				var tb: float = lerpf(t0, t1, float(s + 1) / float(subN))
				var a0: Vector3 = edge(ta, side, 0.04) - pivot + U * 0.024
				var b0: Vector3 = edge(tb, side, 0.04) - pivot + U * 0.024
				var outV: Vector3 = X * (float(side) * wWidth)
				wingBatch.panel(a0, b0, b0 + outV, a0 + outV, STONE)
				wingBatch.panel(a0 + outV * 0.14 + U * 0.014, b0 + outV * 0.14 + U * 0.014, b0 + outV * 0.72 + U * 0.014, a0 + outV * 0.72 + U * 0.014, PAPER)
				wingBatch.beam(a0 + U * 0.02, b0 + U * 0.02, 0.075, GOLD)
				wingBatch.beam(a0 + outV + U * 0.02, b0 + outV + U * 0.02, 0.065, trimCol)
				wingBatch.panel(a0 + outV, b0 + outV, b0 + outV - U * 0.18, a0 + outV - U * 0.18, BLUE)
			var wNode: MeshInstance3D = showMesh(root, "CompletionWing_%d_%d" % [k, side + 1], wingBatch, pivot)
			var tLock: float = t0 - 0.48
			completionWings.append({
				"node": wNode,
				"origin": pivot,
				"side": side,
				"start": tLock - 0.56,
				"lock": tLock,
				"state": -1,
			})
	var haloOrigin: Vector3 = at(110.35) + U * 0.032
	var compHalo: Relief = Relief.new()
	compHalo.ring(Vector3.ZERO, baseRadius + 0.16, 0.12, Color("fffaf0"), false, 44)
	for side: int in [-1, 1]:
		for s: int in range(10):
			var ta: float = lerpf(108.02, 110.54, float(s) / 10.0)
			var tb: float = lerpf(108.02, 110.54, float(s + 1) / 10.0)
			var ea: Vector3 = edge(ta, side, 0.02) - haloOrigin + U * 0.038
			var eb: Vector3 = edge(tb, side, 0.02) - haloOrigin + U * 0.038
			compHalo.beam(ea, eb, 0.095, Color("fff8e8"))
	completionHalo = showMesh(root, "CompletionHaloDeck", compHalo, haloOrigin, true)

func resonate(time: float) -> void:
	for i: int in range(membranes.size()):
		var pane: Node3D = membranes[i]
		var idx: int = int(pane.get_meta("filmIndex", i))
		var hit: float = 106.0 + 0.083 * (15 - idx)
		var u: float = time - hit
		var v: float = time - 103.45 - 0.041 * (15 - idx)
		var echo: float = sin(22.0 * v) * exp(-absf(v) * 5.0) * float(idx) / 15.0 + sin(27.0 * u) * exp(-absf(u) * 4.0)
		pane.rotation.z = 0.23 * echo - 0.16 * sin(PI * smoothstep(104.47, 105.84, time - float(idx) * 0.027))
		if pane.get_child_count() > 1:
			pane.get_child(1).scale = Vector3.ONE * (1.0 + absf(echo))
	if time <= 109.50:
		if _crownState != 0:
			crown.position = _crownBasePos + U * 6.50
			crown.rotation.z = 0.0
			_crownState = 0
	elif time >= 110.31 and time <= 111.91:
		if _crownState != 2:
			crown.position = _crownBasePos + U * 1.60
			crown.rotation.z = 0.0
			_crownState = 2
	elif time >= 112.76:
		if _crownState != 4:
			crown.position = _crownBasePos + U * (1.60 - 14.3)
			crown.rotation.z = 0.76
			_crownState = 4
	else:
		var leave: float = smoothstep(111.91, 112.76, time)
		crown.position = _crownBasePos + U * (1.60 + 4.9 * (1.0 - smoothstep(109.50, 110.31, time)) - leave * 14.3)
		crown.rotation.z = leave * 0.76
		_crownState = 1
	var rlVis: bool = time > 110.30 and time < 110.65
	if ringLight.visible != rlVis:
		ringLight.visible = rlVis
	var compFade: float = 1.0 - smoothstep(111.05, 111.65, time)
	var wingsVis: bool = time >= 106.2 and compFade > 0.01
	for cw: Dictionary in completionWings:
		var prevState: int = int(cw["state"])
		if not wingsVis:
			if prevState != 0:
				(cw["node"] as Node3D).visible = false
				cw["state"] = 0
			continue
		var wStart: float = float(cw["start"])
		var wLock: float = float(cw["lock"])
		if time >= wLock:
			if prevState != 2:
				var wNode2: Node3D = cw["node"] as Node3D
				if prevState <= 0:
					wNode2.visible = true
				wNode2.position = cw["origin"] as Vector3
				cw["state"] = 2
			continue
		if time <= wStart:
			if prevState != 3:
				var wNode3: Node3D = cw["node"] as Node3D
				if prevState <= 0:
					wNode3.visible = true
				wNode3.position = (cw["origin"] as Vector3) + X * (float(cw["side"]) * 1.1)
				cw["state"] = 3
			continue
		var wNode: Node3D = cw["node"] as Node3D
		if prevState <= 0:
			wNode.visible = true
		var slideU: float = smoothstep(wStart, wLock, time)
		wNode.position = (cw["origin"] as Vector3) + X * (float(cw["side"]) * 1.1 * (1.0 - slideU))
		cw["state"] = 1
	if is_instance_valid(completionHalo):
		var haloOn: float = smoothstep(107.60, 108.35, time) * (1.0 - smoothstep(110.75, 111.15, time))
		var hVis: bool = haloOn > 0.01
		var hVisInt: int = 1 if hVis else 0
		if _compHaloVis != hVisInt:
			completionHalo.visible = hVis
			_compHaloVis = hVisInt
		if hVis:
			var bloom: float = 1.0 + 0.85 * exp(-pow((time - 110.35) / 0.28, 2.0))
			completionHalo.scale = Vector3(1.0, maxf(0.05, haloOn * bloom), 1.0)

func hideBarrierBoxes(unit: StaticBody3D) -> void:
	for child: Node in unit.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).visible = false

func alignBarrierStartX(unit: StaticBody3D, side: int, targetRowX: float) -> Dictionary:
	for idx: int in range(road.mechanisms.size() - 1, -1, -1):
		var mech: Dictionary = road.mechanisms[idx]
		if mech["unit"] == unit:
			var baseLocal: Vector3 = FRAME.transposed() * Vector3(mech["base"])
			var exactTravel: float = float(side) * (targetRowX - baseLocal.x)
			mech["delta"] = SIDE * (float(side) * exactTravel)
			return mech
	return {}

func buildIsolationRowSeat(parent: Node3D, side: int, tint: Color, depthX: float, lengthZ: float, innerDist: float, backFrameX: float, inUnitFrame: bool) -> Node3D:
	var dirOut: float = -float(side) if inUnitFrame else float(side)
	var dirIn: float = -dirOut
	var centerX: float = dirIn * (innerDist - depthX * 0.5)
	var armZ: float = -lengthZ * 0.475 if inUnitFrame else lengthZ * 0.475
	var tiltZ: float = 0.11 * float(side) if inUnitFrame else -0.11 * float(side)
	var seat: Relief = Relief.new()
	seat.block(Vector3(centerX, 0.105, 0.0), Vector3(minf(1.40, depthX * 0.78), 0.18, minf(1.60, lengthZ * 0.78)), BLUE)
	seat.block(Vector3(centerX, 0.495, 0.0), Vector3(0.61, 0.83, 0.76), INK)
	seat.block(Vector3(centerX, 0.865, 0.0), Vector3(depthX, 0.18, lengthZ), INK)
	seat.block(Vector3(centerX, 0.965, 0.0), Vector3(depthX - 0.22, 0.02, lengthZ - 0.24), BLUE)
	seat.block(Vector3(dirOut * backFrameX, 1.745, 0.0), Vector3(0.14, 1.79, lengthZ - 0.02), INK)
	seat.block(Vector3(centerX, 1.275, armZ), Vector3(depthX - 0.28, 0.15, 0.15), GOLD)
	showMesh(parent, "ChairFrame", seat)
	var pad: Relief = Relief.new()
	pad.block(Vector3(centerX, 0.185, 0.0), Vector3(depthX - 0.06, 0.34, lengthZ - 0.14), tint)
	pad.block(Vector3(dirOut * (backFrameX - 0.21), 0.915, 0.0), Vector3(0.28, 1.75, lengthZ - 0.14), tint, Basis(Z, tiltZ))
	pad.block(Vector3(dirOut * (backFrameX - 0.30), 1.485, 0.0), Vector3(0.26, 0.53, minf(1.29, lengthZ * 0.62)), PAPER)
	return showMesh(parent, "Upholstery", pad, U * 0.96)

func buildCrossBenchSeat(parent: Node3D, tint: Color) -> void:
	var frame: Relief = Relief.new()
	frame.block(Vector3(0.0, 0.105, 0.0), Vector3(1.56, 0.18, 0.96), BLUE)
	frame.block(Vector3(0.0, 0.495, 0.0), Vector3(0.76, 0.83, 0.60), INK)
	frame.block(Vector3(0.0, 0.865, 0.0), Vector3(2.20, 0.18, 1.16), INK)
	frame.block(Vector3(0.0, 0.965, 0.0), Vector3(1.94, 0.02, 0.96), BLUE)
	frame.block(Vector3(0.0, 1.745, 0.51), Vector3(2.16, 1.79, 0.14), INK)
	for endSign: float in [-1.0, 1.0]:
		frame.block(Vector3(endSign * 1.03, 1.275, 0.0), Vector3(0.14, 0.15, 1.04), GOLD)
	showMesh(parent, "ChairFrame", frame)
	var pad: Relief = Relief.new()
	pad.block(Vector3(0.0, 0.185, -0.02), Vector3(2.04, 0.34, 1.08), tint)
	pad.block(Vector3(0.0, 0.915, 0.34), Vector3(2.04, 1.75, 0.26), tint, Basis(X, 0.11))
	pad.block(Vector3(0.0, 1.485, 0.25), Vector3(1.29, 0.53, 0.24), PAPER)
	showMesh(parent, "Upholstery", pad, U * 0.96)

func collectStaticSeatTimes(reserved: Array[Vector2]) -> PackedFloat64Array:
	var times: PackedFloat64Array = PackedFloat64Array()
	var spd: float = float(road.speed)
	var seatLen: float = 2.21
	var minGap: float = 0.28
	var spans: Array[Vector2] = reserved.duplicate()
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var rowStart: float = 111.02
	if not spans.is_empty():
		var firstAvailM: float = (spans[0].x - rowStart) * spd
		var firstCount: int = maxi(1, floori((firstAvailM - 0.08) / (seatLen + minGap)))
		if firstCount == 1:
			var centerT: float = clampf((rowStart + spans[0].x) * 0.5, rowStart + seatLen * 0.5 / spd, spans[0].x - (seatLen * 0.5 + minGap) / spd)
			times.append(centerT)
		else:
			var firstGapM: float = (firstAvailM - float(firstCount) * seatLen - 0.06) / float(firstCount)
			var cursorM: float = 0.06 + seatLen * 0.5
			for k: int in range(firstCount):
				times.append(rowStart + cursorM / spd)
				cursorM += seatLen + firstGapM
	for idx: int in range(spans.size() - 1):
		var aT: float = spans[idx].y
		var bT: float = spans[idx + 1].x
		var availM: float = (bT - aT) * spd
		var count: int = maxi(0, floori((availM - minGap) / (seatLen + minGap)))
		if count <= 0:
			continue
		var gapM: float = (availM - float(count) * seatLen) / float(count + 1)
		var cursorM: float = gapM + seatLen * 0.5
		for k: int in range(count):
			times.append(aT + cursorM / spd)
			cursorM += seatLen + gapM
	return times

func makeRoom() -> void:
	section("SixDepartures",106.40,120.0)
	chambers.clear()
	crossBenches.clear()
	chairs.clear()
	traces.clear()
	panels.clear()
	var begins: Array[float] = [111.439,112.342,113.304,114.205,115.138,116.082]
	var gates: Array[float] = [111.92,112.87,113.82,114.73,115.68,116.85]
	var reservedLeft: Array[Vector2] = []
	var reservedRight: Array[Vector2] = []
	var spd: float = float(road.speed)
	for i: int in range(6):
		var t: float = gates[i]
		var first: float = begins[i]
		var side: int = 1 if road.lateral(first) > road.lateral(first - 0.03) else -1
		var second: float = [111.652,112.572,113.522,114.416,115.336,116.288][i]
		var single: int = -side
		var cbTime: float = second + (0.08 if i == 5 else 0.11)
		var cbRelease: float = maxf(cbTime+0.56,115.16 if single>0 else 116.09)
		var chairEnd: StaticBody3D = post(cbTime,single,1.18,2.24,1.24,INK,tintColor(single),2.26,cbRelease)
		hideBarrierBoxes(chairEnd)
		var cbMech: Dictionary = alignBarrierStartX(chairEnd, single, edge(cbTime, single, 1.94).x)
		var cbPivot: Node3D = group(chairEnd, "CrossBench", Vector3.ZERO)
		buildCrossBenchSeat(cbPivot, tintColor(single))
		crossBenches.append({
			"pivot": cbPivot,
			"side": single,
			"land": float(cbMech.get("land", cbTime - 0.50)),
			"release": cbRelease,
			"state": -1,
		})
		var cbHalfT: float = 1.12 / spd
		if single < 0:
			reservedLeft.append(Vector2(cbTime - cbHalfT, cbTime + cbHalfT))
		else:
			reservedRight.append(Vector2(cbTime - cbHalfT, cbTime + cbHalfT))
		var tbTime: float = first if i == 5 else first + 0.07
		var release: float = maxf(tbTime + 0.56, (115.11 + float(i) * 0.115) if side > 0 else (116.12 + float(i) * 0.13))
		var end: StaticBody3D = post(tbTime,side,1.94,1.66,1.03,BLUE,SKY if side > 0 else GOLD,2.86,release)
		hideBarrierBoxes(end)
		alignBarrierStartX(end, side, edge(tbTime, side, 1.46).x)
		var pivot: Node3D = group(end,"TurningBench",Vector3.ZERO)
		buildIsolationRowSeat(pivot, side, TEAL if side > 0 else RED, 1.78, 1.94, 0.83, 1.02, true)
		slab(pivot,"FrostedPartition",Vector3(-float(side)*0.06,1.76,0.94),Vector3(1.66,1.52,0.065),STONE,true)
		var tbHalfT: float = 0.99 / spd
		if side < 0:
			reservedLeft.append(Vector2(tbTime - tbHalfT, tbTime + tbHalfT))
		else:
			reservedRight.append(Vector2(tbTime - tbHalfT, tbTime + tbHalfT))
		var frame: Relief = Relief.new()
		var mid: Vector3 = at(t)
		var height: float = 4.71
		for s: int in [-1,1]:
			var a: Vector3 = edge(t,s,0.14)-mid
			frame.block(a+U*height*0.5,Vector3(0.16,height,0.18),BLUE)
			frame.block(a+U*(height-0.37),Vector3(0.31,0.69,0.43),RED if s<0 else TEAL)
		frame.beam(edge(t,-1,0.14)-mid+U*height,edge(t,1,0.14)-mid+U*height,0.17,BLUE)
		frame.beam(edge(t,-1)-mid+U*(height-0.21),edge(t,1)-mid+U*(height-0.21),0.08,RED)
		var roof: Node3D = showMesh(root,"Containment%d" % (i+1),frame,mid)
		chambers.append({"gate":roof,"seat":pivot,"start":first,"t":t,"side":side,"base":mid,"state":-1})
		if i == 1:
			for k: int in [-1,1]:
				var reflection: Relief = Relief.new()
				reflection.beam(Vector3(-0.58,0.23,0),Vector3(0.20,0.78,0),0.075, SKY if k>0 else PAPER)
				reflection.beam(Vector3(0.20,0.78,0),Vector3(-0.51,1.30,0),0.075,SKY if k>0 else PAPER)
				traces.append(showMesh(pivot,"Reflection",reflection,Vector3(-float(side)*0.06,0.38*k+1.16,0.88)))
	for side: int in [-1,1]:
		var seatTimes: PackedFloat64Array = collectStaticSeatTimes(reservedLeft if side < 0 else reservedRight)
		var seatDenom: float = maxf(1.0, float(seatTimes.size() - 1))
		for i: int in range(seatTimes.size()):
			var t: float = seatTimes[i]
			var p: Vector3 = edge(t,side,1.46)
			var tint: Color = TEAL if side>0 else RED
			var joint: Node3D = group(root,"Seat%d_%02d" % [side,i],p)
			var cushion: Node3D = buildIsolationRowSeat(joint, side, tint, 1.97, 2.21, 0.985, 1.02, false)
			var object: Node3D = null
			if i%3:
				var item: Relief = Relief.new()
				if i%3 == 1:
					item.drum(Vector3.ZERO,0.31,0.59,PAPER,12)
					item.drum(U*0.13,0.32,0.19,GOLD,12)
					item.drum(U*0.59,0.27,0.04,WINE,12)
					var mark: Relief = Relief.new()
					mark.ring(U*0.353,0.31,0.06,WINE,false,12)
					showMesh(cushion,"CoffeeRing",mark)
				else:
					item.block(U*0.07,Vector3(1.12,0.14,1.52),INK,Basis(U,0.3))
					item.block(U*0.17,Vector3(1.03,0.10,1.38),PAPER,Basis(U,0.3))
					item.block(U*0.24,Vector3(1.12,0.09,1.53),GOLD,Basis(U,0.3))
				object = showMesh(joint,"Belonging",item,U*1.32)
			chairs.append({"chair":joint,"side":side,"pad":cushion,"object":object,"order":float(i)/seatDenom,"time":t,"index":i,"wingBeat":-1.0,"startT":0.0,"state":-1})
		for i: int in range(7):
			var a: float = 110.90 + 0.82*i
			var panel: StaticBody3D = makeWing(a,a+0.82,side,5.04,STONE,BLUE,"FallingWing")
			var deckChild: Node = panel.get_node_or_null("Deck")
			if deckChild is Node3D:
				(deckChild as Node3D).visible = false
			var glazeChild: Node = panel.get_node_or_null("Glaze")
			if glazeChild is Node3D:
				(glazeChild as Node3D).visible = false
			var corner: Vector3 = Vector3(3.09*side,0,-4.03)
			var fence: Node3D = group(panel,"WallHinge",corner)
			slab(fence,"Wall",U*2.28,Vector3(0.16,4.6,8.12),STONE)
			slab(fence,"Trim",U*3.65-X*side*0.09,Vector3(0.16,0.25,8.06),tintColor(side))
			var roof: Node3D = group(panel,"RoofRunner",corner+U*4.69)
			slab(roof,"GlassCeiling",-X*side*1.86,Vector3(3.72,0.11,8.03),TEAL,true)
			slab(roof,"Guide",-X*side*2.15,Vector3(4.31,0.16,0.14),BLUE)
			panels.append({"wing":panel,"fence":fence,"roof":roof,"side":side,"order":i,"base":panel.position,"top":roof.position,"midT":a+0.41,"wingBeat":-1.0,"startT":0.0,"state":-1,"wingMoved":false})
	# #30: 6 pairs of pure-visual breakaway outer floor wing slabs (0 collision), 1 pair per "You have left" beat.
	isolationWings.clear()
	var leftBeats: PackedFloat64Array = PackedFloat64Array([111.922, 112.873, 113.821, 114.729, 115.677, 116.665])
	var wingSpans: Array[Vector2] = [
		Vector2(111.02, 112.66), Vector2(112.68, 113.62), Vector2(113.64, 114.48),
		Vector2(114.50, 115.32), Vector2(115.34, 116.12), Vector2(116.14, 116.82),
	]
	for k: int in range(6):
		var t0: float = wingSpans[k].x
		var t1: float = wingSpans[k].y
		var beatT: float = float(leftBeats[k])
		var dimAmt: float = 0.05 * float(k)
		var deckCol: Color = STONE.darkened(dimAmt)
		var skirtCol: Color = BLUE.darkened(dimAmt * 0.8)
		for side: int in [-1, 1]:
			var hingeOrigin: Vector3 = edge(t0, side, 0.04)
			var wb: Relief = Relief.new()
			var subN: int = 4
			var stretch: Vector3 = X * (float(side) * 5.04)
			var stripeCol: Color = tintColor(side).darkened(dimAmt * 0.5)
			for s: int in range(subN):
				var ta: float = lerpf(t0, t1, float(s) / float(subN))
				var tb: float = lerpf(t0, t1, float(s + 1) / float(subN))
				var a0: Vector3 = edge(ta, side, 0.04) - hingeOrigin
				var b0: Vector3 = edge(tb, side, 0.04) - hingeOrigin
				wb.panel(a0, b0, b0 + stretch, a0 + stretch, deckCol)
				wb.panel(a0, b0, b0 - U * 0.44, a0 - U * 0.44, skirtCol)
				wb.panel(a0 + stretch, b0 + stretch, b0 + stretch - U * 0.44, a0 + stretch - U * 0.44, skirtCol)
				wb.beam(a0 + U * 0.004, b0 + U * 0.004, 0.075, stripeCol)
				wb.beam(a0 + stretch + U * 0.004, b0 + stretch + U * 0.004, 0.095, BLUE)
				if s == 0 or s == subN - 1:
					var capP: Vector3 = a0 if s == 0 else b0
					wb.panel(capP, capP + stretch, capP + stretch - U * 0.44, capP - U * 0.44, INK)
			var wingNode: MeshInstance3D = showMesh(root, "IsolationWing_%d_%d" % [k, side + 1], wb, hingeOrigin)
			isolationWings.append({
				"node": wingNode,
				"base": hingeOrigin,
				"side": side,
				"beat": beatT,
				"t0": t0,
				"t1": t1,
				"state": -1,
			})
	_chairBaseY = at(111.60).y
	for ch: Dictionary in chairs:
		var cSide: int = int(ch["side"])
		var cCyan: bool = cSide > 0
		var wingBeat: float = -1.0
		if int(ch["index"]) > 0:
			var cT: float = float(ch["time"])
			for iw: Dictionary in isolationWings:
				if int(iw["side"]) == cSide and cT >= float(iw["t0"]) - 0.04 and cT <= float(iw["t1"]) + 0.04:
					wingBeat = float(iw["beat"])
					break
		var startT: float = (113.20 if (cCyan and ch["object"] != null) else (114.15 if cCyan else 116.09)) + float(ch["order"]) * 0.56
		if wingBeat >= 0.0:
			startT = minf(startT, wingBeat)
		ch["wingBeat"] = wingBeat
		ch["startT"] = startT
	for pn: Dictionary in panels:
		var pSide: int = int(pn["side"])
		var pMidT: float = float(pn["midT"])
		var pWingBeat: float = -1.0
		for iw: Dictionary in isolationWings:
			if int(iw["side"]) == pSide and pMidT >= float(iw["t0"]) - 0.15 and pMidT <= float(iw["t1"]) + 0.15:
				pWingBeat = float(iw["beat"])
				break
		var pStartT: float = (115.18 if pSide > 0 else 116.10) + float(pn["order"]) * 0.086
		if pWingBeat >= 0.0:
			pStartT = minf(pStartT, pWingBeat - 0.04)
		pn["wingBeat"] = pWingBeat
		pn["startT"] = pStartT

func tintColor(side: int) -> Color:
	return TEAL if side > 0 else RED

func waiting(time: float) -> void:
	for i: int in range(chambers.size()):
		var d: Dictionary = chambers[i]
		var prevState: int = int(d["state"])
		if prevState == -1:
			(d["seat"] as Node3D).rotation.y = 0.0
		var gate: Node3D = d["gate"] as Node3D
		var dStart: float = float(d["start"])
		var dT: float = float(d["t"])
		var departStart: float = 116.26 + float(i) * 0.096
		var depart: float = smoothstep(departStart, departStart + 0.62, time)
		if depart >= 0.95 or time >= dT + 0.32:
			if prevState != 3:
				gate.visible = false
				d["state"] = 3
			continue
		if time <= dStart - 0.93:
			if prevState != 0:
				gate.position = (d["base"] as Vector3) + U * 7.1
				gate.visible = true
				d["state"] = 0
			continue
		if time >= dStart - 0.41 and time <= departStart:
			if prevState != 2:
				gate.position = d["base"] as Vector3
				gate.visible = true
				d["state"] = 2
			continue
		var slide: float = smoothstep(dStart - 0.93, dStart - 0.41, time)
		gate.position = (d["base"] as Vector3) + U * (7.1 * (1.0 - slide) + depart * 4.98)
		if prevState != 1 and not gate.visible:
			gate.visible = true
		d["state"] = 1
	for cb: Dictionary in crossBenches:
		var cbLand: float = float(cb["land"])
		var cbRel: float = float(cb["release"])
		var prevState: int = int(cb["state"])
		if time <= cbLand - 0.53 or time >= cbRel + 0.50:
			if prevState != 0:
				(cb["pivot"] as Node3D).rotation.y = -float(cb["side"]) * PI * 0.5
				cb["state"] = 0
			continue
		if time >= cbLand and time <= cbRel:
			if prevState != 2:
				(cb["pivot"] as Node3D).rotation.y = 0.0
				cb["state"] = 2
			continue
		var slideU: float = smoothstep(cbLand - 0.53, cbLand, time)
		var depU: float = smoothstep(cbRel, cbRel + 0.50, time)
		var rotU: float = smoothstep(0.28, 0.92, slideU) * (1.0 - smoothstep(0.0, 0.60, depU))
		(cb["pivot"] as Node3D).rotation.y = -float(cb["side"]) * (1.0 - rotU) * PI * 0.5
		cb["state"] = 1
	var tr0Vis: bool = time < 116.07
	if traces[0].visible != tr0Vis:
		traces[0].visible = tr0Vis
	var tr1Vis: bool = time < 112.42
	if traces[1].visible != tr1Vis:
		traces[1].visible = tr1Vis
	for d: Dictionary in chairs:
		var prevState: int = int(d["state"])
		var startT: float = float(d["startT"])
		var cyan: bool = int(d["side"]) > 0
		if time <= startT:
			if prevState != 0:
				var ch0: Node3D = d["chair"] as Node3D
				ch0.rotation.z = 0.0
				ch0.position.y = _chairBaseY
				ch0.visible = true
				var pad0: Node3D = d["pad"] as Node3D
				pad0.scale.y = 1.0
				pad0.visible = true
				if cyan and d["object"] != null:
					var obj0: Node3D = d["object"] as Node3D
					obj0.scale = Vector3.ONE
					obj0.visible = true
				d["state"] = 0
			continue
		var t: float = time - float(d["order"]) * 0.56
		var leave: float = smoothstep(115.08, 115.48, t) if cyan else smoothstep(116.09, 116.55, t)
		var wingBeat: float = float(d["wingBeat"])
		if wingBeat >= 0.0:
			leave = maxf(leave, smoothstep(wingBeat, wingBeat + 0.52, time))
		if leave >= 0.987:
			if prevState != 2:
				(d["chair"] as Node3D).visible = false
				d["state"] = 2
			continue
		var ch1: Node3D = d["chair"] as Node3D
		if prevState != 1:
			ch1.visible = true
		ch1.rotation.z = -float(d["side"]) * leave * 1.6
		ch1.position.y = _chairBaseY - leave * 1.62
		var pad1: Node3D = d["pad"] as Node3D
		if cyan:
			var padVis: bool = t < 114.50
			if pad1.visible != padVis:
				pad1.visible = padVis
			if padVis:
				pad1.scale.y = maxf(0.018, 1.0 - smoothstep(114.15, 114.50, t))
			if d["object"] != null:
				var obj1: Node3D = d["object"] as Node3D
				var objVis: bool = t < 113.56
				if obj1.visible != objVis:
					obj1.visible = objVis
				if objVis:
					obj1.scale = Vector3.ONE * maxf(0.01, 1.0 - smoothstep(113.20, 113.56, t))
		elif prevState != 1:
			pad1.scale.y = 1.0
			pad1.visible = true
		d["state"] = 1
	for iw: Dictionary in isolationWings:
		var beatT: float = float(iw["beat"])
		var prevState: int = int(iw["state"])
		if time <= beatT - 0.08:
			if prevState != 0:
				var wn0: MeshInstance3D = iw["node"] as MeshInstance3D
				wn0.visible = true
				wn0.rotation.z = 0.0
				wn0.position = iw["base"] as Vector3
				iw["state"] = 0
			continue
		var dropU: float = clampf((time - (beatT + 0.16)) / 0.89, 0.0, 1.0)
		if dropU >= 0.995:
			if prevState != 2:
				(iw["node"] as MeshInstance3D).visible = false
				iw["state"] = 2
			continue
		var wNode: MeshInstance3D = iw["node"] as MeshInstance3D
		if prevState != 1:
			wNode.visible = true
		var basePos: Vector3 = iw["base"] as Vector3
		var sideSign: float = float(iw["side"])
		var preCrack: float = smoothstep(beatT - 0.08, beatT, time)
		var hingeU: float = smoothstep(beatT, beatT + 0.44, time)
		wNode.rotation.z = -sideSign * (deg_to_rad(2.5) * preCrack + deg_to_rad(80.0) * hingeU)
		wNode.position = basePos + Vector3(sideSign * 1.45 * dropU, -0.03 * preCrack - 11.5 * dropU * dropU, 0.0)
		iw["state"] = 1
	for d: Dictionary in panels:
		var prevState: int = int(d["state"])
		var startT: float = float(d["startT"])
		var orderF: float = float(d["order"])
		if time <= startT:
			if prevState != 0:
				var f0: Node3D = d["fence"] as Node3D
				f0.rotation.z = 0.0
				f0.visible = true
				var r0: Node3D = d["roof"] as Node3D
				r0.position = d["top"] as Vector3
				r0.visible = true
				var w0: StaticBody3D = d["wing"] as StaticBody3D
				w0.rotation.z = 0.0
				w0.position = d["base"] as Vector3
				w0.visible = true
				w0.collision_layer = 2
				d["wingMoved"] = false
				d["state"] = 0
			continue
		var t: float = time - orderF * 0.086
		var fall: float = smoothstep(116.45, 116.95, t)
		if fall >= 0.985:
			if prevState != 2:
				(d["fence"] as Node3D).visible = false
				(d["roof"] as Node3D).visible = false
				var w2: StaticBody3D = d["wing"] as StaticBody3D
				w2.visible = false
				w2.collision_layer = 0
				d["wingMoved"] = true
				d["state"] = 2
			continue
		var cyan: bool = int(d["side"]) > 0
		var roll: float = smoothstep(115.18, 115.63, t) if cyan else smoothstep(116.12, 116.58, t)
		var slide: float = smoothstep(116.10, 116.62, t)
		var wbT: float = float(d["wingBeat"])
		if wbT >= 0.0:
			roll = maxf(roll, smoothstep(wbT - 0.04, wbT + 0.42, time))
			slide = maxf(slide, smoothstep(wbT, wbT + 0.46, time))
		var fence: Node3D = d["fence"] as Node3D
		var fVis: bool = roll < 0.98
		if fence.visible != fVis:
			fence.visible = fVis
		if fVis:
			fence.rotation.z = -float(d["side"]) * roll * 1.82
		var roof: Node3D = d["roof"] as Node3D
		var rVis: bool = slide < 0.98
		if roof.visible != rVis:
			roof.visible = rVis
		if rVis:
			roof.position = (d["top"] as Vector3) + X * (float(d["side"]) * slide * 7.2)
		var wing: StaticBody3D = d["wing"] as StaticBody3D
		if fall > 0.0:
			wing.rotation.z = -float(d["side"]) * fall * 1.5
			wing.position = (d["base"] as Vector3) - U * (fall * 8.6)
			if not wing.visible:
				wing.visible = true
			if wing.collision_layer != 2:
				wing.collision_layer = 2
			d["wingMoved"] = true
		elif bool(d["wingMoved"]) or prevState != 1:
			wing.rotation.z = 0.0
			wing.position = d["base"] as Vector3
			if not wing.visible:
				wing.visible = true
			if wing.collision_layer != 2:
				wing.collision_layer = 2
			d["wingMoved"] = false
		d["state"] = 1

func makeEditor() -> void:
	section("EraseHistory",115.80,130.8)
	cursor = slab(root,"InsertionPoint",Vector3.ZERO,Vector3(0.17,0.092,1.04),SKY)
	_cursorDefaultPos = at(118.68) - X * 1.67 + U * 0.126
	for i: int in range(8):
		var side: int = 1 if i%2 else -1
		var t: float = 118.74 + floori(i/2.0)*0.21
		var extent: Vector2 = road.rangeAt(t-0.18,t+0.18)
		var limit: float = extent.y if side>0 else extent.x
		var p: Vector3 = at(t)+X*side*maxf(2.10,1.24+side*(limit-road.valueAt(road.centers,t)))
		var wing: Relief = Relief.new()
		wing.block(X*side*0.92-U*0.07,Vector3(1.81,0.22,2.01),WINE)
		wing.block(X*side*1.72+U*0.05,Vector3(0.08,0.07,1.87),SKY)
		panelsForText.append(showMesh(root,"WriteCell",wing,p))
	_panelsForTextStates = PackedInt32Array()
	_panelsForTextStates.resize(panelsForText.size())
	_panelsForTextStates.fill(-1)
	var bracket: StaticBody3D = post(118.92,-1,2.27,1.02,0.83,INK,GOLD)
	var braces: Relief = Relief.new()
	for s: int in [-1,1]:
		braces.beam(Vector3(0,0.89,s*0.98),Vector3(0.34,0.89,s*0.88),0.15,SKY)
		braces.beam(Vector3(0.34,0.89,s*0.88),Vector3(0.36,0.89,s*0.23),0.15,SKY)
		braces.beam(Vector3(0.36,0.89,s*0.23),Vector3(0.53,0.89,0),0.15,SKY)
	showMesh(bracket,"OpenBrace",braces)
	eraseRibbonNodes.clear()
	eraseCutNodes.clear()
	var code: Relief = Relief.new()
	for i: int in range(8):
		var t: float = 119.38 + i*0.62
		var side: int = 1 if i%2 else -1
		var extent: Vector2 = road.rangeAt(t-0.13,t+0.13)
		var limit: float = extent.y if side>0 else extent.x
		var inner: Vector3 = at(t)+X*(limit-road.valueAt(road.centers,t)+side*1.46)
		for j: int in range(4):
			var p: Vector3 = inner + X*side*(0.46*j+0.35)
			var letter: Relief = Relief.new()
			var c: Color = [SKY,PAPER,GOLD,RED][j]
			for row: int in range(3):
				for col: int in range(2):
					if (i+row+col+j)%4:
						letter.block(Vector3((col-0.5)*0.16,0,(row-1)*0.2),Vector3(0.145,0.10,0.17),c)
			var gl: Node3D = showMesh(root,"DeleteChar",letter,p)
			var symT: float = t + 0.32 + (3 - j) * 0.071
			symbols.append({"node":gl,"t":symT,"appearT":maxf(118.89, symT - 1.96),"rowT":t,"base":p,"side":side,"state":-1})
		if t >= 119.36 and t <= 125.80:
			var rib: Relief = Relief.new()
			rib.block(inner+X*side*1.04+U*0.017,Vector3(2.08,0.025,0.86),INK)
			eraseRibbonNodes.append({"node": showMesh(root, "TerminalRibbon_%d" % i, rib), "t": t, "vis": -1})
		else:
			code.block(inner+X*side*1.04+U*0.017,Vector3(2.08,0.025,0.86),INK)
	if not code.vertices.is_empty():
		showMesh(root,"TerminalRibbons",code)
	for slot: Dictionary in road.slots:
		if slot.start < 118.5 or slot.start > 124.0:
			continue
		var tint: Relief = Relief.new()
		var a: Vector3 = at(slot.start)+X*slot.side*slot.inner
		var b: Vector3 = at(slot.end)+X*slot.side*slot.inner
		tint.beam(a,b,0.16,RED)
		for p: Vector3 in [a,b]:
			tint.beam(p,p+X*slot.side*(slot.outer-slot.inner),0.16,RED)
			tint.beam(p,p-U*0.52,0.26,WINE)
		var cutView: MeshInstance3D = showMesh(root,"CutCorners",tint)
		var spill: Relief = Relief.new()
		for n: int in range(8):
			var k: float = (n-3.5)/4.0
			spill.block(Vector3(k*(slot.outer-slot.inner)*0.41,-0.4-n*0.39,sin(n)*0.63),Vector3.ONE*0.23,[GOLD,STONE,SKY,RED][n%4],Basis(Z,float(n)))
		var cascadeView: MeshInstance3D = showMesh(root,"PixelCascade",spill,(a+b)*0.5+X*slot.side*(slot.outer-slot.inner)*0.5)
		shards.append(cascadeView)
		eraseCutNodes.append({"cut": cutView, "cascade": cascadeView, "t": (float(slot.start) + float(slot.end)) * 0.5, "vis": -1})
	for i: int in range(2):
		var side: int = 1 if i%2 else -1
		if not road.hasHeartCut:
			continue
		for j: int in range(4):
			var block: Relief = Relief.new()
			var center: Vector3 = at(124.8) + X*5.85
			var line: Relief = Relief.new()
			for n: int in range(8):
				var t: float = 124.66 + 0.28*(j*8+n)/32.0
				var end: float = t+0.28/32.0
				var rangeA: Vector2 = road.heartAt(t)
				var rangeB: Vector2 = road.heartAt(end)
				var a: Vector3 = at(t)+X*5.85
				var b: Vector3 = at(end)+X*5.85
				var c: Vector3 = a+X*side*rangeA.y
				var d: Vector3 = b+X*side*rangeB.y
				block.panel(c-center,d-center,b-center+X*side*rangeB.x,a-center+X*side*rangeA.x,RED)
				block.panel(c-center,d-center,d-center-U*0.33,c-center-U*0.33,WINE)
				line.beam(c+U*0.04,d+U*0.04,0.125,GOLD)
				if rangeB.x > 0.001:
					line.beam(a+X*side*rangeA.x+U*0.04,b+X*side*rangeB.x+U*0.04,0.125,GOLD)
			showMesh(root,"BrokenRim",line)
			heart.append(showMesh(group(root,"HeartCut",center),"FallingPiece",block))
	# #32: Intact 2-half dark-crimson heart cover cap flush inside the 124.66..124.94s heartCut hole (NO SPOILER before 123.85s!).
	heartCoverHalves.clear()
	if road.hasHeartCut:
		heartCenterPos = at(124.80) + X * 5.85
		var coverTopCol: Color = WINE.lerp(RED, 0.26)
		var coverEdgeCol: Color = WINE.darkened(0.32)
		var coverFractureCol: Color = Color("ff304d")
		for side: int in [-1, 1]:
			var capBatch: Relief = Relief.new()
			for n: int in range(32):
				var tA: float = 124.66 + 0.28 * float(n) / 32.0
				var tB: float = tA + 0.28 / 32.0
				var rA: Vector2 = road.heartAt(tA)
				var rB: Vector2 = road.heartAt(tB)
				var aBase: Vector3 = at(tA) + X * 5.85 - heartCenterPos + U * 0.012
				var bBase: Vector3 = at(tB) + X * 5.85 - heartCenterPos + U * 0.012
				var inA: Vector3 = aBase + X * (float(side) * rA.x)
				var inB: Vector3 = bBase + X * (float(side) * rB.x)
				var outA: Vector3 = aBase + X * (float(side) * rA.y)
				var outB: Vector3 = bBase + X * (float(side) * rB.y)
				capBatch.panel(outA, outB, inB, inA, coverTopCol)
				capBatch.panel(outA, outB, outB - U * 0.32, outA - U * 0.32, coverEdgeCol)
				if rA.x < 0.002 and rB.x < 0.002:
					capBatch.panel(inA, inB, inB - U * 0.32, inA - U * 0.32, coverFractureCol)
				else:
					capBatch.panel(inA, inB, inB - U * 0.32, inA - U * 0.32, coverEdgeCol)
			var capNode: MeshInstance3D = showMesh(root, "HeartCover_%d" % (side + 1), capBatch, heartCenterPos)
			heartCoverHalves.append({
				"node": capNode,
				"side": side,
			})
		var crackBatch: Relief = Relief.new()
		var crackSteps: int = 8
		var prevPt: Vector3 = at(124.66) + X * 5.85 - heartCenterPos + U * 0.030
		for cIdx: int in range(1, crackSteps + 1):
			var frac: float = float(cIdx) / float(crackSteps)
			var ct: float = lerpf(124.66, 124.862, frac)
			var jagX: float = (0.09 if cIdx % 2 == 1 else -0.09) * sin(frac * PI)
			var nextPt: Vector3 = at(ct) + X * (5.85 + jagX) - heartCenterPos + U * 0.030
			crackBatch.beam(prevPt, nextPt, 0.145, Color("ff2846"))
			crackBatch.beam(prevPt + U * 0.025, nextPt + U * 0.025, 0.068, PAPER)
			prevPt = nextPt
		heartCrackGlow = showMesh(root, "HeartCrackGlow", crackBatch, heartCenterPos)
	for side: int in [-1,1]:
		var rise: Relief = Relief.new()
		for i: int in range(18):
			var p: Vector3 = (at(126.05 + i*0.065) + X*(3.0 + 0.35*(i%4)) - U*2.1) if side > 0 else (edge(125.43 + i*0.086,side,1.18+0.57*(i%4)) - U*2.1)
			rise.block(p,Vector3(0.63,0.33,0.81),[STONE,GOLD,RED][i%3],Basis(X,i*0.67)*Basis(Z,i*1.41))
		bits.append(showMesh(root,"AscendingCode",rise))
	var support: StaticBody3D = post(128.45,1,2.41,1.96,1.08,WINE,RED)
	var frame: Relief = Relief.new()
	frame.block(U*2.29,Vector3(0.92,2.57,1.28),INK)
	frame.block(U*3.61+X*0.33,Vector3(1.81,0.47,1.42),RED)
	showMesh(support,"BrokenGate",frame)
	var latch: Relief = Relief.new()
	latch.block(U*1.83,Vector3(1.52,0.88,1.46),RED)
	latch.block(U*1.83-Z*0.75,Vector3(1.15,0.24,0.1),PAPER)
	lock = showMesh(support,"AccessDenied",latch)
	post(127.17,-1,2.14,1.26,1.01,BLUE,RED)

func resolveHeartTrashMouthInRoot(queryTime: float) -> Vector3:
	var mouthWorld: Vector3 = road.sampleAt(125.55) + SIDE * 9.8 + Vector3.UP * 3.35
	if is_instance_valid(road) and is_instance_valid(road.level) and road.level.get("mvStory") != null:
		var storyNode: Node = road.level.get("mvStory") as Node
		if is_instance_valid(storyNode) and storyNode.has_method("trashMouthWorldAt"):
			mouthWorld = storyNode.call("trashMouthWorldAt", queryTime) as Vector3
	return FRAME.transposed() * mouthWorld

func backspace(time: float) -> void:
	for i: int in range(panelsForText.size()):
		var pStart: float = 117.90 + float(i) * 0.039
		var pEnd: float = 118.42 + float(i) * 0.039
		var prevP: int = _panelsForTextStates[i]
		if time <= pStart:
			if prevP != 0:
				panelsForText[i].visible = false
				panelsForText[i].rotation.z = 1.56 if i % 2 == 0 else -1.56
				_panelsForTextStates[i] = 0
		elif time >= pEnd:
			if prevP != 2:
				panelsForText[i].visible = true
				panelsForText[i].rotation.z = 0.0
				_panelsForTextStates[i] = 2
		else:
			var spread: float = smoothstep(pStart, pEnd, time)
			if prevP != 1:
				panelsForText[i].visible = true
			panelsForText[i].rotation.z = (1.0 - spread) * (1.56 if i % 2 == 0 else -1.56)
			_panelsForTextStates[i] = 1
	var wantCursorVis: bool = (time >= 118.12 and time < 118.36) or (time >= 118.46 and time < 118.74)
	var cursorCustom: bool = false
	var wantCursorPos: Vector3 = _cursorDefaultPos
	var waveT: float = float(road.eraseWaveTimeAt(time)) if road.has_method("eraseWaveTimeAt") else 0.0
	for d: Dictionary in symbols:
		var appearT: float = float(d["appearT"])
		var prevState: int = int(d["state"])
		if time < appearT:
			if prevState != 0:
				(d["node"] as Node3D).visible = false
				d["state"] = 0
			continue
		var symT: float = float(d["t"])
		var uOrig: float = smoothstep(symT, symT + 0.16, time)
		var rowT: float = float(d["rowT"])
		var waveU: float = smoothstep(rowT - 0.02, rowT + 0.24, waveT) if (rowT >= 119.36 and rowT <= 125.80) else 0.0
		var u: float = maxf(uOrig, waveU)
		if u >= 1.0:
			if prevState != 3:
				(d["node"] as Node3D).visible = false
				d["state"] = 3
			continue
		if uOrig <= 0.0 and waveU <= 0.0:
			if prevState != 2:
				var n2: Node3D = d["node"] as Node3D
				n2.visible = true
				n2.position = (d["base"] as Vector3) + U * 0.10
				d["state"] = 2
			continue
		var n1: Node3D = d["node"] as Node3D
		if prevState != 1 and prevState != 2:
			n1.visible = true
		var baseP: Vector3 = d["base"] as Vector3
		var sideF: float = float(d["side"])
		n1.position = baseP + U * (0.10 + waveU * 0.55 - uOrig * 0.39) - X * (sideF * (uOrig * 0.40 - waveU * 0.35))
		d["state"] = 1
		if uOrig > 0.0 and uOrig < 1.0 and waveU < 0.05:
			wantCursorVis = true
			cursorCustom = true
			wantCursorPos = baseP + U * 0.178 + X * (sideF * (0.22 - uOrig * 0.76))
	var cVisInt: int = 1 if wantCursorVis else 0
	if _cursorVis != cVisInt:
		cursor.visible = wantCursorVis
		_cursorVis = cVisInt
	if cursorCustom:
		cursor.position = wantCursorPos
		_cursorAtDefault = false
	elif wantCursorVis and not _cursorAtDefault:
		cursor.position = _cursorDefaultPos
		_cursorAtDefault = true
	for rib: Dictionary in eraseRibbonNodes:
		var rVis: bool = waveT < float(rib["t"]) + 0.04
		var rVisInt: int = 1 if rVis else 0
		if int(rib["vis"]) != rVisInt:
			(rib["node"] as Node3D).visible = rVis
			rib["vis"] = rVisInt
	for i: int in range(eraseCutNodes.size()):
		var ec: Dictionary = eraseCutNodes[i]
		var ecT: float = float(ec["t"])
		var ecVis: bool = waveT >= ecT - 0.14 and waveT < ecT + 0.12
		var ecVisInt: int = 1 if ecVis else 0
		if int(ec["vis"]) != ecVisInt:
			(ec["cut"] as Node3D).visible = ecVis
			(ec["cascade"] as Node3D).visible = ecVis
			ec["vis"] = ecVisInt
		if ecVis and i < shards.size():
			shards[i].position.y = -fposmod((time - 118.90 - 0.29 * i) * 4.25, 2.8)
	if time <= 123.85:
		if _heartState != 0:
			for i: int in range(heart.size()):
				heart[i].visible = true
				heart[i].position = Vector3(0.0, -0.09, 0.0)
				heart[i].rotation = Vector3.ZERO
				heart[i].scale = Vector3.ONE
			if is_instance_valid(heartCrackGlow):
				heartCrackGlow.visible = false
				_heartCrackVis = 0
			for hc: Dictionary in heartCoverHalves:
				var hNode0: MeshInstance3D = hc["node"] as MeshInstance3D
				hNode0.visible = true
				hNode0.position = heartCenterPos
				hNode0.rotation = Vector3.ZERO
				hNode0.scale = Vector3.ONE
			_heartState = 0
	elif time >= 125.25:
		if _heartState != 2:
			for i: int in range(heart.size()):
				heart[i].visible = false
			if is_instance_valid(heartCrackGlow):
				heartCrackGlow.visible = false
				_heartCrackVis = 0
			for hc: Dictionary in heartCoverHalves:
				(hc["node"] as MeshInstance3D).visible = false
			_heartState = 2
	else:
		_heartState = 1
		var mouthInRoot: Vector3 = resolveHeartTrashMouthInRoot(maxf(time, 124.85)) if time > 124.02 else Vector3.ZERO
		var mouthFromHeart: Vector3 = mouthInRoot - heartCenterPos
		for i: int in range(heart.size()):
			var shardSide: float = 1.0 if i >= 4 else -1.0
			var tLaunch: float = 124.02 + float(i % 4) * 0.065 + (0.04 if i >= 4 else 0.0)
			var shardU: float = clampf((time - tLaunch) / 0.94, 0.0, 1.0)
			if shardU <= 0.0:
				if not heart[i].visible:
					heart[i].visible = true
				heart[i].position = Vector3(0.0, -0.09, 0.0)
				heart[i].rotation = Vector3.ZERO
				heart[i].scale = Vector3.ONE
			else:
				var sVis: bool = shardU < 0.995
				if heart[i].visible != sVis:
					heart[i].visible = sVis
				if sVis:
					var uEase: float = shardU * shardU * (2.5 - 1.5 * shardU)
					var startS: Vector3 = Vector3(0.0, -0.09, 0.0)
					var ctrlS: Vector3 = startS.lerp(mouthFromHeart, 0.45) + Vector3(shardSide * (1.25 + 0.42 * float(i % 4)), 3.35 + 0.55 * float(i % 4), (float(i % 4) - 1.5) * 0.65)
					var invS: float = 1.0 - uEase
					heart[i].position = invS * invS * startS + 2.0 * invS * uEase * ctrlS + uEase * uEase * mouthFromHeart
					heart[i].rotation = Vector3(shardU * 2.8, shardU * shardSide * 3.2, shardU * (float(i) + 2.0) * 0.85)
					var scS: float = maxf(0.01, 1.0 - pow(shardU, 2.1) * 0.92)
					heart[i].scale = Vector3(scS, scS, scS)
		if is_instance_valid(heartCrackGlow):
			var crackFlash: float = smoothstep(123.85, 123.98, time) * (1.0 - smoothstep(124.16, 124.42, time))
			var crVis: bool = crackFlash > 0.01
			var crVisInt: int = 1 if crVis else 0
			if _heartCrackVis != crVisInt:
				heartCrackGlow.visible = crVis
				_heartCrackVis = crVisInt
			if crVis:
				heartCrackGlow.scale = Vector3(1.0 + 1.65 * crackFlash, 1.0 + 3.2 * crackFlash, 1.0)
		for hc: Dictionary in heartCoverHalves:
			var hNode: MeshInstance3D = hc["node"] as MeshInstance3D
			var hSide: float = float(hc["side"])
			if time <= 123.92:
				if not hNode.visible:
					hNode.visible = true
				hNode.position = heartCenterPos
				hNode.rotation = Vector3.ZERO
				hNode.scale = Vector3.ONE
			else:
				var crackU: float = smoothstep(123.92, 124.28, time)
				var popPos: Vector3 = heartCenterPos + Vector3(hSide * 1.05 * crackU, 1.45 * crackU, hSide * 0.22 * crackU)
				var flyStartT: float = 124.22 + (0.06 if hSide < 0.0 else 0.0)
				var flyU: float = clampf((time - flyStartT) / 0.90, 0.0, 1.0)
				var hcVis: bool = flyU < 0.995
				if hNode.visible != hcVis:
					hNode.visible = hcVis
				if hcVis:
					if flyU <= 0.0:
						hNode.position = popPos
						hNode.rotation = Vector3(0.18 * crackU, hSide * 0.16 * crackU, -hSide * 0.36 * crackU)
						hNode.scale = Vector3.ONE
					else:
						var fEase: float = flyU * flyU * (2.4 - 1.4 * flyU)
						var ctrlH: Vector3 = popPos.lerp(mouthInRoot, 0.44) + Vector3(hSide * 1.35, 3.85 + (0.85 if hSide > 0.0 else 0.0), hSide * 0.55)
						var invH: float = 1.0 - fEase
						hNode.position = invH * invH * popPos + 2.0 * invH * fEase * ctrlH + fEase * fEase * mouthInRoot
						hNode.rotation = Vector3(0.18 + flyU * 3.1, hSide * (0.16 + flyU * 2.6), -hSide * (0.36 + flyU * 3.4))
						var scH: float = maxf(0.02, 1.0 - smoothstep(0.58, 1.0, flyU) * 0.86)
						hNode.scale = Vector3(scH, scH, scH)
	for i: int in range(bits.size()):
		var bT: float = time - float(i) * 0.13
		if bT <= 125.41:
			if _bitsStates[i] != 0:
				bits[i].position.y = -4.8
				_bitsStates[i] = 0
		elif bT >= 126.97:
			if _bitsStates[i] != 2:
				bits[i].position.y = 5.44
				_bitsStates[i] = 2
		else:
			bits[i].position.y = -4.8 + 10.24 * smoothstep(125.41, 126.97, bT)
			_bitsStates[i] = 1
	if time <= 127.5:
		if _lockState != 0:
			lock.position.x = -2.4
			_lockState = 0
	elif time >= 128.08:
		if _lockState != 2:
			lock.position.x = 0.0
			_lockState = 2
	else:
		var jam: float = smoothstep(127.5, 127.8, time)
		lock.position.x = -2.4 * (1.0 - jam) - sin(PI * smoothstep(127.78, 128.08, time)) * 0.39
		_lockState = 1

func makeArguments() -> void:
	section("IllegalArguments",123.8,136.7)
	var ducts: Relief = Relief.new()
	var previous: Vector3 = Vector3.ZERO
	for slot: Dictionary in road.slots:
		if slot.start < 129.0 or slot.start > 133.56:
			continue
		var index: int = sockets.size()
		var t: float = (float(slot.start)+float(slot.end))*0.5
		var side: int = slot.side
		var entry: Vector3 = at(t)+X*side*slot.outer
		var inside: Vector3 = at(t)+X*side*slot.inner
		var fault: bool = index >= 3
		var col: Color = RED if fault else SKY
		var length: float = maxf(0.56,float(slot.outer)-float(slot.inner))
		var connector: Relief = Relief.new()
		var axis: Vector3 = X*side
		connector.block(axis*0.4+U*0.59,Vector3(1.0,1.16,2.31),INK)
		connector.block(axis*0.33+U*1.18,Vector3(0.89,0.10,2.19),col)
		for n: int in [-1,0,1]:
			connector.block(-axis*0.19+U*0.39+Z*n*0.71,Vector3(0.55,0.51,0.31),GOLD)
		if fault:
			connector.block(U*1.62+axis*0.4,Vector3(0.46,0.87,0.54),RED)
		var node: Node3D
		if fault:
			var stop: StaticBody3D = StaticBody3D.new()
			stop.name = "FaultyPlug%d" % index
			stop.collision_layer = 4
			stop.collision_mask = 0
			root.add_child(stop)
			showMesh(stop,"Connector",connector)
			road.addFaces(stop,connector.vertices)
			road.obstacleBodies.append(stop)
			node = stop
		else:
			node = showMesh(root,"Plug%d" % index,connector,entry)
		node.position = entry
		for signZ: int in [-1,1]:
			var a: Vector3 = at(t-0.19*signZ)+axis*slot.outer
			var b: Vector3 = at(t-0.19*signZ)+axis*slot.inner
			ducts.beam(a,b,0.18,col)
			ducts.beam(a-U*0.47,b-U*0.47,0.21,WINE)
		var to: Vector3 = inside + axis * minf(0.44*length,0.47)
		sockets.append({"entry":entry+axis*1.64,"node":node,"to":to,"start":t-1.29,"fault":fault,"side":side,"plugState":-1,"segState":-1,"fisState":-1})
		if fault:
			post(t,-side,1.47,1.13,1.24,WINE,RED,2.02)
		if previous != Vector3.ZERO:
			var rip: Relief = Relief.new()
			var diff: Vector3 = inside-previous
			var pivot: Vector3 = diff*0.58 - Z*1.21
			rip.beam(Vector3.ZERO,pivot,0.103,RED)
			rip.beam(pivot,diff,0.103,RED)
			rip.beam(pivot,pivot+X*side*1.23-Z*1.4,0.068,GOLD)
			var crack: Node3D = showMesh(root,"Fracture",rip,previous+U*0.005)
			fissures.append(crack)
		previous = inside
		var base: Vector3 = edge(t,side)
		var tile: Relief = Relief.new()
		tile.block(axis*1.11-U*0.32,Vector3(2.26,0.47,3.57),WINE)
		tile.block(axis*1.11-U*0.039,Vector3(2.23,0.12,3.55),BLUE)
		for digit: int in [-1,0,1]:
			tile.block(axis*1.18+Z*digit*0.71,Vector3(1.34,0.13,0.19),PAPER)
		segments.append(showMesh(group(root,"CrumblingBoard",base),"Debris",tile))
		for n: int in range(4):
			ducts.block(base-U*(0.55+n*0.44),Vector3(1.53,0.18,3.69),WINE if n%2 else RED)
	showMesh(root,"SocketRims",ducts)

func arguments(time: float) -> void:
	for i: int in range(sockets.size()):
		var d: Dictionary = sockets[i]
		var t: float = time - float(d["start"])
		var isFault: bool = bool(d["fault"])
		var plugEnd: float = 0.81 if isFault else 0.61
		var prevPlug: int = int(d["plugState"])
		if t <= 0.0:
			if prevPlug != 0:
				var p0: Node3D = d["node"] as Node3D
				p0.position = d["entry"] as Vector3
				p0.rotation.y = 0.0
				d["plugState"] = 0
		elif t >= plugEnd:
			if prevPlug != 2:
				var p2: Node3D = d["node"] as Node3D
				var finalSlide: float = 0.87 if isFault else 1.0
				var pPos2: Vector3 = (d["entry"] as Vector3).lerp(d["to"] as Vector3, finalSlide)
				if not isFault:
					pPos2.y -= 0.72
				p2.position = pPos2
				p2.rotation.y = 0.26 * float(d["side"]) if isFault else 0.0
				d["plugState"] = 2
		else:
			var slide: float = smoothstep(0.0, 0.47, t)
			if isFault:
				slide -= 0.13 * smoothstep(0.47, 0.62, t) + sin(PI * smoothstep(0.47, 0.81, t)) * 0.135
			var plug: Node3D = d["node"] as Node3D
			var pPos: Vector3 = (d["entry"] as Vector3).lerp(d["to"] as Vector3, slide)
			if not isFault:
				pPos.y -= 0.72 * smoothstep(0.35, 0.61, t)
			plug.position = pPos
			plug.rotation.y = 0.26 * float(d["side"]) * smoothstep(0.4, 0.58, t) if isFault else 0.0
			d["plugState"] = 1
		var segT: float = time - float(i) * 0.21
		var prevSeg: int = int(d["segState"])
		if segT <= 131.27:
			if prevSeg != 0:
				segments[i].position.y = 0.0
				segments[i].rotation.z = 0.0
				d["segState"] = 0
		elif segT >= 132.79:
			if prevSeg != 2:
				segments[i].position.y = -7.92
				segments[i].rotation.z = -float(d["side"]) * 2.65 * 0.78
				d["segState"] = 2
		else:
			var cut: float = smoothstep(131.27, 132.79, segT)
			segments[i].position.y = -cut * 7.92
			segments[i].rotation.z = -float(d["side"]) * 2.65 * maxf(0.0, cut - 0.22)
			d["segState"] = 1
		if i < fissures.size():
			var fisT: float = time - float(i) * 0.12
			var prevFis: int = int(d["fisState"])
			if fisT <= 131.18:
				if prevFis != 0:
					fissures[i].visible = false
					fissures[i].scale = Vector3(0.001, 0.06, 0.001)
					d["fisState"] = 0
			elif fisT >= 131.65:
				if prevFis != 2:
					fissures[i].visible = true
					fissures[i].scale = Vector3(1.0, 0.06, 1.0)
					d["fisState"] = 2
			else:
				var growth: float = smoothstep(131.18, 131.65, fisT)
				var fVis: bool = growth > 0.0
				if fissures[i].visible != fVis:
					fissures[i].visible = fVis
				var gSc: float = maxf(0.001, growth)
				fissures[i].scale = Vector3(gSc, 0.06, gSc)
				d["fisState"] = 1

func makeCrash() -> void:
	section("WindowFailure",130.4,150.5)
	var slot: Relief = Relief.new()
	var joint: Vector3 = at(134.49)
	var half: float = edge(134.49,1).x-joint.x
	slot.block(joint+U*0.003,Vector3(half*2.0,0.004,0.22),RED)
	for side: int in [-1,1]:
		var pivot: Node3D = group(root,"ShatteringWindow",edge(134.49,side))
		var pane: Relief = Relief.new()
		pane.block(U*2.28,Vector3(0.31,4.56,0.32),BLUE)
		pane.block(U*4.52-X*side*half*0.5,Vector3(half,0.68,0.36),INK)
		for n: int in range(3):
			pane.block(Vector3(-side*(0.48+n*0.46),4.56,0.22),Vector3(0.21,0.22,0.11),[RED,GOLD,SKY][n])
		pane.panel(Vector3.ZERO,U*4.26,U*4.26-X*side*1.42,U*1.35-X*side*0.82,RED)
		var sidePiece: Node3D = showMesh(pivot,"HalfFrame",pane)
		cables.append(sidePiece)
		var bank: Vector3 = edge(136.61,side,1.78)
		slot.block(bank-U*0.59,Vector3(2.41,1.25,6.88),INK)
		slot.block(bank-U*0.43,Vector3(2.46,0.15,6.92),GOLD)
		for i: int in range(5):
			var p: Vector3 = bank+Z*(i-2)*1.23
			slot.block(p,Vector3(1.67,0.32,0.89),WINE if i%2 else BLUE)
			slot.block(p+U*0.18,Vector3(0.93,0.07,0.41),GOLD)
		post(136.85,side,2.23,1.22,0.94,INK,GOLD)
		var lead: Vector3 = edge(137.85,side,1.07)
		var cable: Relief = Relief.new()
		for i: int in range(3):
			var p: Vector3 = U*i*0.56
			var q: Vector3 = p+X*side*1.25-U*1.41-Z*4.63
			cable.beam(p,q,0.22,RED if i%2 else BLUE)
			cable.beam(q,q-Z*1.45+U*0.8,0.13,GOLD)
			cable.block(p,Vector3(0.9,0.39,0.64),STONE)
		reels.append(showMesh(group(root,"RewindAnchor",lead),"CutLead",cable))
		post(139.88,side,1.50,1.02,0.78,INK,SKY,1.1)
	showMesh(root,"MemoryBus",slot)
	for i: int in range(2):
		var t: float = [141.33, 143.20][i]
		var landing: float = [142.13, 144.07][i]
		var crashReach: float = (1.88 * 0.5 + 1.08) / float(road.speed)
		var crashEnv: Vector2 = road.rangeAt(t - crashReach, t + crashReach)
		var crashCenter: float = road.valueAt(road.centers, t)
		var crashSide: int = 1 if road.lateral(t) >= crashCenter else -1
		for side: int in [-1,1]:
			var crashTip: float = INF
			if side == crashSide:
				var crashPad: float = 0.96 if i == 0 else 0.94
				crashTip = (crashEnv.y + crashPad) if side > 0 else (-crashEnv.x + crashPad)
			post(t,side,1.88,1.02,0.64,INK,RED,1.78,-1.0,crashTip)
			var chassis: Node3D = group(root,"Stack%d" % i,edge(landing,side,0.98))
			var ledge: Relief = Relief.new()
			ledge.block(-U*0.76,Vector3(2.36,1.41,4.92),INK)
			ledge.block(-U*0.19,Vector3(2.47,0.27,4.94),WINE)
			ledge.block(U*0.04,Vector3(1.66,0.14,4.47),BLUE)
			showMesh(chassis,"StackRail",ledge)
			var row: Relief = Relief.new()
			for j: int in range(5):
				var p: Vector3 = X*side*0.24 + Z*(j-2)*0.93
				row.block(p+U*0.65,Vector3(0.36,1.34,0.34),GOLD)
				row.block(p+U*1.32,Vector3(0.62,0.23,0.45),PAPER)
			var pin: Node3D = showMesh(chassis,"ClosingPins",row)
			var alert: Node3D = slab(chassis,"FaultLamp",U*0.12-X*side*0.57,Vector3(0.35,0.08,4.61),RED)
			drums.append({"mount":chassis,"pin":pin,"lamp":alert,"side":side,"time":t,"y":chassis.position.y,"index":i,"pinState":-1,"lampState":-1,"mountState":-1})
	for side: int in [-1,1]:
		var p: Vector3 = edge(148.14,side,0.58)
		var out: Relief = Relief.new()
		out.block(U*1.09,Vector3(1.0,2.25,5.07),INK)
		out.block(U*2.25,Vector3(1.06,0.15,5.11),RED)
		for j: int in range(5):
			out.block(-X*side*0.54+U*(0.42+0.29*j),Vector3(0.22,0.13,4.14),GOLD)
		showMesh(root,"CardBay",out,p)
		var cover: Relief = Relief.new()
		cover.block(-X*side*2.70,Vector3(5.41,0.18,4.83),WINE)
		cover.block(-X*side*5.31,Vector3(0.18,0.24,4.87),RED)
		for i: int in range(3):
			cover.block(-X*side*1.37+U*0.14+Z*(i-1)*0.78,Vector3(1.27,0.17,0.27),GOLD)
		magazine.append(showMesh(root,"CardHatch",cover,p+U*2.49))

func collapse(time: float) -> void:
	if time <= 133.88:
		if _crashCableState != 0:
			for i: int in range(2):
				cables[i].position.x = 0.0
				cables[i].rotation.z = 0.0
				cables[i].rotation.x = 0.0
			_crashCableState = 0
	elif time >= 134.77:
		if _crashCableState != 2:
			for i: int in range(2):
				var side2: int = 2 * i - 1
				cables[i].position.x = side2 * 2.36
				cables[i].rotation.z = -side2 * 1.43
				cables[i].rotation.x = 0.61
			_crashCableState = 2
	else:
		var blast: float = smoothstep(133.88, 134.77, time)
		for i: int in range(2):
			var side: int = 2 * i - 1
			cables[i].position.x = side * blast * 2.36
			cables[i].rotation.z = -side * 1.43 * blast
			cables[i].rotation.x = blast * 0.61
		_crashCableState = 1
	if time <= 137.64:
		if _crashReelState != 0:
			for i: int in range(2):
				reels[i].rotation.x = 0.0
				reels[i].scale.z = 1.0
			_crashReelState = 0
	elif time >= 139.13:
		if _crashReelState != 2:
			for i: int in range(2):
				reels[i].rotation.x = -1.88
				reels[i].scale.z = 0.09
			_crashReelState = 2
	else:
		var rx: float = -1.88 * smoothstep(137.64, 138.87, time)
		var sz: float = 1.0 - 0.91 * smoothstep(137.91, 139.13, time)
		for i: int in range(2):
			reels[i].rotation.x = rx
			reels[i].scale.z = sz
		_crashReelState = 1
	if time <= 144.65:
		if _crashMagState != 0:
			for i: int in range(2):
				magazine[i].rotation.z = 0.0
				magazine[i].visible = true
			_crashMagState = 0
	elif time >= 148.78:
		if _crashMagState != 3:
			for i: int in range(2):
				magazine[i].visible = false
			_crashMagState = 3
	elif time >= 146.15:
		if _crashMagState != 2:
			for i: int in range(2):
				var sideM: int = 2 * i - 1
				magazine[i].rotation.z = -sideM * 2.47
				magazine[i].visible = true
			_crashMagState = 2
	else:
		var magU: float = smoothstep(144.65, 146.15, time)
		for i: int in range(2):
			var sideM1: int = 2 * i - 1
			magazine[i].rotation.z = -sideM1 * 2.47 * magU
			if _crashMagState != 1:
				magazine[i].visible = true
		_crashMagState = 1
	for d: Dictionary in drums:
		var age: float = time - float(d["time"])
		var prevPin: int = int(d["pinState"])
		if age <= -1.12:
			if prevPin != 0:
				var pin0: Node3D = d["pin"] as Node3D
				pin0.scale.y = 0.03
				pin0.rotation.z = -float(d["side"]) * 1.01
				d["pinState"] = 0
		elif age >= -0.43:
			if prevPin != 2:
				var pin2: Node3D = d["pin"] as Node3D
				pin2.scale.y = 1.0
				pin2.rotation.z = 0.0
				d["pinState"] = 2
		else:
			var rise: float = smoothstep(-1.12, -0.43, age)
			var pin1: Node3D = d["pin"] as Node3D
			pin1.scale.y = 0.03 + 0.97 * rise
			pin1.rotation.z = -float(d["side"]) * (1.0 - rise) * 1.01
			d["pinState"] = 1
		var prevLamp: int = int(d["lampState"])
		if age <= -0.32:
			if prevLamp != 0:
				(d["lamp"] as Node3D).scale.z = 0.01
				d["lampState"] = 0
		elif age >= 0.58:
			if prevLamp != 2:
				(d["lamp"] as Node3D).scale.z = 1.0
				d["lampState"] = 2
		else:
			(d["lamp"] as Node3D).scale.z = 0.01 + 0.99 * smoothstep(-0.32, 0.58, age)
			d["lampState"] = 1
		var prevMount: int = int(d["mountState"])
		if int(d["index"]) >= 2 or age <= 2.09:
			if prevMount != 0:
				(d["mount"] as Node3D).position.y = float(d["y"])
				d["mountState"] = 0
		elif age >= 2.92:
			if prevMount != 2:
				(d["mount"] as Node3D).position.y = float(d["y"]) - 4.65
				d["mountState"] = 2
		else:
			(d["mount"] as Node3D).position.y = float(d["y"]) - 4.65 * smoothstep(2.09, 2.92, age)
			d["mountState"] = 1

func updateWorld(time: float) -> void:
	if not _buildDone:
		return
	for cut: Dictionary in cuts:
		var wantVis: bool = time >= float(cut["from"]) and time < float(cut["until"])
		var visInt: int = 1 if wantVis else 0
		if int(cut["vis"]) != visInt:
			cut["vis"] = visInt
			(cut["node"] as Node3D).visible = wantVis
	if time >= 41.0 and time < 52.92:
		current(time)
	if time >= 49.90 and time < 58.52:
		dials(time)
	elif not flipParapets.is_empty() and (prevUpdateTime < -99.0 or (prevUpdateTime >= 49.90 and prevUpdateTime < 58.52) or absf(time - prevUpdateTime) > 0.5):
		updateFlipParapets(time)
	if (time >= 52.20 and time < 61.60) or (time >= 99.9 and time < 113.4):
		updateUnion(time)
	if time >= 57.8 and time < 76.40:
		keysAndGlass(time)
	if time >= 99.9 and time < 113.4:
		resonate(time)
	if time >= 106.40 and time < 120.0:
		waiting(time)
	if time >= 115.80 and time < 130.8:
		backspace(time)
	if time >= 123.80 and time < 136.7:
		arguments(time)
	if time >= 130.4 and time < 150.5:
		collapse(time)
	prevUpdateTime = time
