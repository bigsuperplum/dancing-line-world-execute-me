extends Node3D

const Workshop = preload("res://Levels/WorldExecuteMe/MeshBufHelper.gd")
const VIEW: Basis = Basis(Vector3(0.70710678, 0, -0.70710678), Vector3.UP, Vector3(0.70710678, 0, 0.70710678))
const INK: Color = Color("192b45")
const SLATE: Color = Color("587d9e")
const PEARL: Color = Color("f6efe1")
const AQUA: Color = Color("76e9e0")
const GOLD: Color = Color("e8bd70")
const CLAY: Color = Color("cb5751")
const LEAF: Color = Color("38846a")
const MOSS: Color = Color("88bd68")
const WOOL: Color = Color("bd4a52")
const DUSK: Color = Color("504368")

const CLIP_BUCKET_SEC: float = 2.0
const CLIP_BUCKET_COUNT: int = 60
const STAR_BASIS: Basis = Basis(Vector3.UP, PI * 0.25)

var craft: Workshop
var deck: Node3D
var enamel: StandardMaterial3D
var lit: StandardMaterial3D
var buffer: Workshop.MeshBuf
var power: MeshInstance3D
var eraBuildings: Array[Dictionary] = []
var keys: Array[MeshInstance3D] = []
var notes: PackedFloat32Array
var keyHeight: float
var star: MultiMeshInstance3D
var trail: PackedVector3Array
var yarn: MeshInstance3D
var paw: MeshInstance3D
var sundialClock: Node3D
var fmPillarMaterial: ShaderMaterial
var enter: MeshInstance3D
var ripples: Array[MeshInstance3D] = []
var springs: Array[MeshInstance3D] = []
var frosted: StandardMaterial3D
var blackGlass: StandardMaterial3D
var mirrorLight: StandardMaterial3D
var previous: float = -100.0
var clips: Array[Callable] = []
var windows: Array[Vector2] = []
var startBranch: Vector3
var keyCap: MeshInstance3D
var stormCubes: Array[Dictionary] = []
var pieceTiles: Array[Dictionary] = []
var pieceSockets: MeshInstance3D
var cloudVeils: Array[Dictionary] = []
var cloudVeilMat: StandardMaterial3D
var simBuildings: Array[Dictionary] = []
var _buildLevel: Node3D
var _buildStep: int = 0
var _buildDone: bool = false
var _clipStarts: PackedFloat32Array = PackedFloat32Array()
var _clipEnds: PackedFloat32Array = PackedFloat32Array()
var _clipBuckets: Array[PackedInt32Array] = []
var _clipVisitStamp: PackedInt32Array = PackedInt32Array()
var _clipVisitId: int = 0
var _fmPillarState: int = -1
var _fmPinkMix: float = -1.0
var _fmBlueMix: float = -1.0
var _fmSwapFlash: float = -1.0
var _pieceTilesState: int = -1
var _pieceMaxLockTime: float = 0.0
var _cloudVeilsHidden: bool = false
var _powerState: int = -1
var _keyAtRest: PackedByteArray = PackedByteArray()
var _enterBaseY: float = 0.0
var _enterState: int = -1
var _starAlpha: float = 1.0


func beginBuild(level: Node3D, road: Node3D) -> void:
	name = "CreationStage"
	basis = VIEW
	deck = road
	_buildLevel = level
	_buildStep = 0
	_buildDone = false
	previous = -100.0
	windows.clear()
	clips.clear()
	_clipStarts = PackedFloat32Array()
	_clipEnds = PackedFloat32Array()
	_clipVisitStamp = PackedInt32Array()
	_clipVisitId = 0
	_clipBuckets.clear()
	_clipBuckets.resize(CLIP_BUCKET_COUNT)
	for bk: int in range(CLIP_BUCKET_COUNT):
		_clipBuckets[bk] = PackedInt32Array()
	_fmPillarState = -1
	_fmPinkMix = -1.0
	_fmBlueMix = -1.0
	_fmSwapFlash = -1.0
	_pieceTilesState = -1
	_pieceMaxLockTime = 0.0
	_cloudVeilsHidden = false
	_powerState = -1
	_keyAtRest = PackedByteArray()
	_enterState = -1
	_starAlpha = 1.0
	craft = Workshop.new()
	enamel = StandardMaterial3D.new()
	enamel.vertex_color_use_as_albedo = true
	enamel.vertex_color_is_srgb = true
	enamel.cull_mode = BaseMaterial3D.CULL_DISABLED
	enamel.roughness = 0.72
	lit = enamel.duplicate() as StandardMaterial3D
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	buffer = Workshop.MeshBuf.new()
	frosted = glassMaterial(0.19)
	blackGlass = glassMaterial(0.36)
	cloudVeilMat = glassMaterial(0.42)
	cloudVeilMat.albedo_color = Color(1.0, 0.985, 0.95, 0.42)
	# Build Chapter 1 opening immediately so StartPage (t=0) is 100% identical on Frame 1
	motherboard()
	buildPieceOverlayTiles()
	_buildStep = 2
	updateWorld(0.0)

func stepBuild() -> bool:
	if _buildDone:
		return true
	match _buildStep:
		2: simulation()
		3: geometry()
		4: buildEraArchitecture()
		5: resonance(_buildLevel)
		6: garden()
		7: buildCloudVeilSlabs()
		8: sundial()
		9:
			companion(_buildLevel)
			if craft != null:
				craft.free()
				craft = null
			_buildDone = true
			previous = -100.0
			updateWorld(float(_buildLevel.get("songTime")) if is_instance_valid(_buildLevel) else 0.0)
			return true
	_buildStep += 1
	return false

func build(level: Node3D, road: Node3D) -> void:
	beginBuild(level, road)
	while not stepBuild():
		pass

func edge(time: float, side: int, offset: float = 0.0) -> Vector3:
	return VIEW.transposed() * Vector3(deck.edgeAt(time, -side)) + Vector3.RIGHT * offset * side

func middle(time: float) -> Vector3:
	return VIEW.transposed() * Vector3(deck.sampleAt(time))

func post(time: float, side: int, inset: float, radius: float, height: float) -> Vector3:
	return VIEW.transposed() * Vector3(deck.postAt(time, -side, inset, radius, height))

func postExact(time: float, sideOffset: float, radius: float, height: float) -> Vector3:
	var worldPos: Vector3 = deck.sampleAt(time) + deck.SIDE * sideOffset
	return VIEW.transposed() * Vector3(deck.postShape(worldPos, radius, height))

func finish(label: String, origin: Vector3 = Vector3.ZERO, light: bool = false) -> MeshInstance3D:
	var part: MeshInstance3D = craft.attachMacroBuf(self, label, buffer, lit if light else enamel, 84.0)
	part.position = origin
	buffer = Workshop.MeshBuf.new()
	return part

func block(p: Vector3, size: Vector3, color: Color, pose: Basis = Basis.IDENTITY) -> void:
	craft.bufBox(buffer, p, size, color, pose)

func beam(a: Vector3, b: Vector3, w: float, color: Color) -> void:
	craft.bufBeam(buffer, a, b, w, color)

func barrel(p: Vector3, r: float, h: float, color: Color, count: int = 12) -> void:
	craft.bufPrism3D(buffer, p, r, r, h, count, color)

func ring(p: Vector3, r: float, width: float, color: Color, pose: Basis = Basis.IDENTITY) -> void:
	craft.bufRing3D(buffer, p, r, width, 24, color, false, 0.0, TAU, pose)

func fruit(p: Vector3, radii: Vector3, color: Color, pose: Basis = Basis.IDENTITY) -> void:
	var shape: Basis = pose * Basis.from_scale(radii)
	var lower: float = -1.0
	var bottom: float = 0.0
	for band: int in range(5):
		var angle: float = (band + 1) * PI / 5.0
		var upper: float = -cos(angle)
		var top: float = sin(angle)
		craft.bufPrism3D(buffer, p + shape.y * lower, bottom, top, upper - lower, 10, color, shape)
		lower = upper
		bottom = top

func interval(a: float, b: float, action: Callable) -> void:
	var idx: int = windows.size()
	windows.append(Vector2(a, b))
	clips.append(action)
	_clipStarts.append(a)
	_clipEnds.append(b)
	_clipVisitStamp.append(0)
	if _clipBuckets.size() < CLIP_BUCKET_COUNT:
		var oldSize: int = _clipBuckets.size()
		_clipBuckets.resize(CLIP_BUCKET_COUNT)
		for bk: int in range(oldSize, CLIP_BUCKET_COUNT):
			_clipBuckets[bk] = PackedInt32Array()
	var b0: int = clampi(floori(minf(a, b) / CLIP_BUCKET_SEC), 0, CLIP_BUCKET_COUNT - 1)
	var b1: int = clampi(floori(maxf(a, b) / CLIP_BUCKET_SEC), 0, CLIP_BUCKET_COUNT - 1)
	for bk: int in range(b0, b1 + 1):
		var arr: PackedInt32Array = _clipBuckets[bk]
		arr.append(idx)
		_clipBuckets[bk] = arr

func grow(node: Node3D, a: float, b: float, axis: Vector3 = Vector3.UP) -> void:
	interval(a,b,func(u: float) -> void:
		node.visible = u > 0.001
		node.scale = Vector3.ONE - axis * (0.998 * (1.0-u))
	)

func slide(node: Node3D, a: float, b: float, delta: Vector3) -> void:
	var end: Vector3 = node.position
	interval(a,b,func(u: float) -> void: node.position = end + delta * (1.0-u))

func clampBase(t: float, side: int, length: float, width: float, height: float, tone: Color, trim: Color, travel: float = 0.0, release: float = -1.0, tip: float = INF) -> StaticBody3D:
	return deck.barrier(t,-side,length,width,height,tone,trim,travel,release,tip)

func mounted(parent: Node3D, label: String, at: Vector3, material: StandardMaterial3D = null) -> MeshInstance3D:
	var view: MeshInstance3D = craft.attachMacroBuf(parent,label,buffer,material if material != null else enamel,84.0)
	view.position = at
	buffer = Workshop.MeshBuf.new()
	return view

func glassMaterial(alpha: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = lit.duplicate() as StandardMaterial3D
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = alpha
	mat.disable_receive_shadows = true
	return mat

func onRoute(t: float) -> Vector3:
	var p: Vector3 = VIEW.transposed() * Vector3(deck.level.routePosition(t))
	p.y -= 0.5
	return p

func motherboard() -> void:
	var source: Vector3 = post(0.81, -1, 1.45, 1.08, 0.76)
	barrel(source, 1.20, 0.036, Color("0a101d"), 24)
	barrel(source, 1.08, 0.44, SLATE, 24)
	barrel(source + Vector3.UP * 0.44, 0.98, 0.32, INK, 24)
	finish("SwitchBody")
	craft.bufRing3D(buffer, Vector3.ZERO, 0.65, 0.13, 24, AQUA, false, -PI * 0.26, PI * 1.26)
	block(Vector3(0, 0, -0.45), Vector3(0.14, 0.13, 0.86), PEARL)
	power = finish("Contact", source + Vector3.UP * 0.80, true)
	power.rotation.y = PI
	startBranch = onRoute(0.229) + Vector3.UP*0.004
	for side: int in [-1,1]:
		var plug: StaticBody3D = clampBase(0.44,side,2.0,1.04,0.74,INK,GOLD)
		barrel(Vector3.ZERO,0.41,0.12,GOLD,10)
		barrel(Vector3.UP*0.12,0.26,0.05,INK,10)
		mounted(plug,"Socket",Vector3.UP*0.74)
		var end: Vector3 = edge(0.229,side,-0.12)
		var span: float = absf(end.x-startBranch.x)
		var springLength: float = span*0.46
		var x: Vector3 = Vector3.RIGHT*side
		block(x*((span+0.45)*0.5),Vector3(span-0.45,0.004,0.062),Color("734a2b"))
		finish("OpenCircuit",startBranch)
		block(x*springLength*0.5,Vector3(springLength,0.009,0.21),GOLD)
		springs.append(finish("CopperReed",startBranch,true))
		for k: int in range(4):
			var z: float = float(k)*2.94
			var p: Vector3 = x*(span-0.12-k%2*0.55) + Vector3.BACK*z
			var q: Vector3 = p + Vector3.BACK*2.94 - x*(0.55 if k%2 == 0 else -0.55)
			beam(p,q,0.093,AQUA)
			beam(p+x*0.36,q+x*0.36,0.041,PEARL)
			barrel(p,0.147,0.05,GOLD)
			if k == 0:
				block(p*0.5,Vector3(absf(p.x),0.004,0.081),AQUA)
			ripples.append(finish("Charge",startBranch+Vector3.UP*0.005,true))
		for i: int in range(4):
			var t: float = 2.08 + i*0.48
			var foot: Vector3 = edge(t,side,0.16)
			var shoulder: Vector3 = Vector3(0.52*side,1.55,0)
			var crest: Vector3 = Vector3(0.31*side,2.76,0)
			beam(Vector3.ZERO,shoulder,0.26,SLATE)
			beam(shoulder,crest,0.22,PEARL)
			block(crest,Vector3(0.5,0.24,0.51),GOLD)
			beam(crest-Vector3.BACK*2.32,crest+Vector3.BACK*2.32,0.092,AQUA)
			var rail: MeshInstance3D = finish("ShieldLatch",foot)
			slide(rail, t-1.45, t-0.90, x*2.3)
			var rz: Vector3 = Vector3.BACK*2.31
			craft.bufQuad(buffer,-rz,rz,shoulder+rz,shoulder-rz,x,AQUA,INK)
			craft.bufQuad(buffer,shoulder-rz,shoulder+rz,crest+rz,crest-rz,x,INK,AQUA)
			mounted(rail,"Shield",Vector3.ZERO,frosted)
			var meet: Vector3 = Vector3(-side*absf(foot.x+crest.x-middle(t).x),0.61,0)
			craft.bufQuad(buffer,-rz,rz,meet+rz,meet-rz,Vector3.UP,AQUA,INK)
			beam(meet-rz,meet+rz,0.046,AQUA)
			var lid: MeshInstance3D = mounted(rail,"Canopy",crest,frosted)
			interval(1.90+i*0.12,2.45+i*0.09,func(u: float) -> void: lid.rotation.z = -side*(1.0-u)*1.16)
			var arc: Vector3 = Vector3.ZERO
			for k: int in range(6):
				var tip: Vector3 = Vector3(side*(0.93+(k%2)*0.48),0.52+0.38*k,0.45*sin(7.0*k))
				beam(arc,tip,0.086,PEARL if k%2 == 0 else AQUA)
				arc = tip
			var spark: MeshInstance3D = finish("OuterShort",foot,true)
			interval(3.06+0.08*i,3.54+i*0.05,func(u: float) -> void:
				spark.visible = u>0.002 and u<0.998 and sin(u*23.0+side)>-0.45
				spark.scale.y = 0.5+0.47*sin(PI*u)
			)
	workbench()

func workbench() -> void:
	var a: StaticBody3D = clampBase(4.34,-1,5.40,7.95,0.84,INK,GOLD)
	var guide: StaticBody3D = clampBase(4.54,1,9.80,6.76,0.78,SLATE,AQUA)
	var b: StaticBody3D = clampBase(5.05,-1,5.28,6.7,0.78,INK,GOLD,1.9)
	for rack: StaticBody3D in [a,guide,b]:
		var side: int = 1 if rack == guide else -1
		var surface: float = 0.84 if rack == a else 0.78
		var inset: float = (2.88 if rack == a else 2.32)*-side
		var onset: float = 3.32 if rack == a else (3.32 if rack == guide else 4.25)
		for i: int in range(2):
			var socket: Vector3 = Vector3(inset,surface,-1.08+i*2.12)
			barrel(Vector3.ZERO,0.84,0.65,INK,8)
			barrel(Vector3.UP*0.65,0.84,0.18,GOLD if side<0 else AQUA,8)
			var cap: MeshInstance3D = mounted(rack,"Bolt",socket)
			interval(onset-0.66+i*0.09,onset-0.21+i*0.09,func(u: float) -> void:
				cap.rotation.y = u*3.62
				cap.position.y = surface+0.8*(1.0-u)
			)
		for z: int in [-1,1]:
			beam(Vector3(0,0,z*1.63),Vector3(0,1.38,z*1.63),0.13,SLATE)
		mounted(rack,"GuidePins",Vector3.UP*surface)
		block(Vector3.ZERO,Vector3(1.52,0.63,3.65),PEARL)
		for j: int in range(4):
			block(Vector3(0,0.34,j*0.64-0.9),Vector3(1.53,0.08,0.21),CLAY if j%2 else GOLD)
		var resistor: MeshInstance3D = mounted(rack,"Resistor",Vector3.UP*(surface+0.43))
		slide(resistor,onset-0.62,onset-0.24,Vector3.UP*2.2)
	for side: int in [-1,1]:
		var time: float = 5.95 if side>0 else 5.96
		var rackLen: float = 8.31 if side>0 else 9.20
		var rack: StaticBody3D = clampBase(time,side,rackLen,6.82,0.78,INK,AQUA,2.42 if side>0 else 0.0)
		if side > 0 and not deck.mechanisms.is_empty():
			deck.mechanisms[deck.mechanisms.size() - 1]["land"] = 4.85
		for j: int in range(2):
			var x: Vector3 = Vector3(side*-2.02,0.78,j*3.13-1.48)
			ring(Vector3.ZERO,1.17,0.13,GOLD)
			mounted(rack,"Groove",x)
			barrel(Vector3.ZERO,0.99,1.27,SLATE)
			barrel(Vector3.UP*1.27,0.97,0.16,AQUA)
			var cap: MeshInstance3D = mounted(rack,"Capacitor",x)
			var capEnd: float = 4.42 if side < 0 else 4.70
			slide(cap,capEnd-0.36+0.14*j,capEnd+0.14*j,Vector3(side*3.45,1.98,0))
		var jaw: StaticBody3D = clampBase(6.95,side,7.80,6.27,0.80,SLATE,PEARL,1.83)
		if not deck.mechanisms.is_empty():
			deck.mechanisms[deck.mechanisms.size() - 1]["land"] = 5.82
		for k: int in range(2):
			var origin: Vector3 = Vector3(-side*1.54,0.81,k*3.69-2.0)
			var rect: bool = side<0 and k == 0
			if rect:
				for n: int in [-1,1]:
					block(Vector3(n*1.02,0,0),Vector3(0.13,0.06,2.15),GOLD)
					block(Vector3(0,0,n*1.02),Vector3(2.15,0.06,0.13),GOLD)
			else:
				ring(Vector3.ZERO,1.08,0.13,GOLD)
			mounted(jaw,"ObjectOutline",origin)
			if rect:
				block(Vector3.UP*1.04,Vector3(2.02,2.08,2.02),AQUA)
			elif k == 0:
				barrel(Vector3.ZERO,1.02,1.92,CLAY,12)
				barrel(Vector3.UP*1.92,1.02,0.1,PEARL,12)
			else:
				fruit(Vector3.UP*1.03,Vector3.ONE*1.03,PEARL if side>0 else GOLD)
			var object: MeshInstance3D = mounted(jaw,"Object",origin)
			grow(object,5.26+0.16*k,5.74+0.14*k)
		block(Vector3.ZERO,Vector3(3.21,0.29,7.16),INK)
		block(Vector3.DOWN*0.22,Vector3(3.0,0.16,6.68),GOLD)
		beam(Vector3.RIGHT*side,Vector3(side*1.63,1.52,0),0.34,SLATE)
		var cover: MeshInstance3D = mounted(jaw,"Mould",Vector3(-side*1.36,3.93,0))
		slide(cover,5.42,5.86,Vector3.DOWN*2.21)
		for j: int in range(5):
			var onset: float = 7.86 + j * 0.72 + 0.16 * side
			if j == 4 and side < 0:
				onset = 10.74
			elif j == 3 and side > 0:
				onset = 10.22
			var narrow: bool = (j % 2 == (0 if side > 0 else 1)) and not (j == 4 and side < 0)
			var w: float = 6.0 if narrow else (6.20 if (j == 4 and side < 0) else 7.81)
			var chipLen: float = 5.28 if narrow else 6.49
			var chipZMid: float = middle(onset).z
			var chipZMin: float = chipZMid - chipLen * 0.5 - 0.12
			var chipZMax: float = chipZMid + chipLen * 0.5 + 0.12
			var maxFlipEnd: float = -1.0
			for fSlab: Dictionary in deck.flipSlabs:
				if str(fSlab.get("kind", "")) != "data":
					continue
				var fsA: float = float(fSlab["start"])
				var fsB: float = float(fSlab["end"])
				var fzMin: float = middle(fsA).z - 0.16
				var fzMax: float = middle(fsB).z + 0.16
				if chipZMax <= fzMin or chipZMin >= fzMax:
					continue
				maxFlipEnd = maxf(maxFlipEnd, float(fSlab["flipEnd"]))
			var useFlipDeploy: bool = maxFlipEnd > 0.0
			var chip: StaticBody3D = clampBase(onset, side, chipLen, w, 0.80, INK, AQUA, 0.0 if useFlipDeploy else (2.91 if narrow else 1.85))
			var earlyChipLand: float = 6.28 if side < 0 else 6.74
			if not useFlipDeploy and not deck.mechanisms.is_empty():
				deck.mechanisms[deck.mechanisms.size() - 1]["land"] = earlyChipLand
			for n: int in range(5):
				block(Vector3(0,0,n*1.13-2.25),Vector3(w-0.13,0.1,0.25),GOLD)
				block(Vector3(-side*(w*0.5-0.27),0.19,n*1.09-2.15),Vector3(0.39,0.22,0.24),GOLD)
			block(Vector3.UP*0.41,Vector3(w-1.06,0.81,4.93),SLATE)
			block(Vector3.UP*0.82,Vector3(w-1.43,0.058,4.61),INK)
			barrel(Vector3(side*(w*0.5-1.36),0.86,-1.68),0.25,0.076,GOLD,8)
			mounted(chip,"Register",Vector3.UP*0.80)
			var bitRun: float = earlyChipLand if not useFlipDeploy else (10.11 if j == 4 else onset - 1.26)
			if useFlipDeploy:
				var deployMeshes: Array[MeshInstance3D] = []
				var deployBaseY: PackedFloat32Array = PackedFloat32Array()
				for ch: Node in chip.get_children():
					if ch is MeshInstance3D:
						var mi: MeshInstance3D = ch as MeshInstance3D
						deployMeshes.append(mi)
						deployBaseY.append(mi.position.y)
				var deployStart: float = maxFlipEnd + 0.01
				var deployDur: float = 0.16
				var deployEnd: float = deployStart + deployDur
				bitRun = deployEnd
				interval(deployStart, deployEnd, func(u: float) -> void:
					var shown: bool = u > 0.001
					chip.visible = shown
					chip.collision_layer = 4 if shown else 0
					if shown:
						var sy: float = maxf(0.01, u)
						for mIdx: int in range(deployMeshes.size()):
							deployMeshes[mIdx].position.y = deployBaseY[mIdx] * sy
							deployMeshes[mIdx].scale.y = sy
				)
			for pulse: int in range(3):
				for m: int in range(2):
					block(Vector3(0,0,0.71*m),Vector3(w*0.45 if (pulse+m)%2 else w*0.21,0.04,0.29),AQUA)
				var bits: MeshInstance3D = mounted(chip,"BitPair",Vector3(0,1.69,pulse*1.41-1.76))
				grow(bits,bitRun+pulse*0.068,bitRun+0.12+pulse*0.068,Vector3.RIGHT)

func simulation() -> void:
	simBuildings.clear()
	# Wave-safe horizontal dock-and-lock windows for all 6 simulation racks so pads sit strictly clear
	# outside the rolling #6 deck (|s| > 6.10m) until each footprint unrolls flat, then lock cleanly into place.
	var rightSlideWins: Array[Vector2] = [Vector2(10.22, 10.58), Vector2(10.52, 10.90), Vector2(11.52, 11.86)]
	var leftSlideWins: Array[Vector2] = [Vector2(10.14, 10.50), Vector2(11.16, 11.44), Vector2(11.96, 12.30)]
	for side: int in [-1,1]:
		var offset: float = side*0.23
		var rackTimes: PackedFloat32Array = PackedFloat32Array([11.48, 12.14, 12.80]) if side < 0 else PackedFloat32Array([11.65, 12.45, 13.21])
		var slideWins: Array[Vector2] = rightSlideWins if side < 0 else leftSlideWins
		for i: int in range(3):
			var t: float = rackTimes[i]
			var h: float = (2.0+0.9*(i%4))*(1.55 if side == -1 else 0.84)
			var base: StaticBody3D = clampBase(t,side,5.25,3.8,0.55,INK,AQUA,0.0)
			var dockTravel: float = 3.10 if i == 1 else 2.75
			var restPos: Vector3 = base.position
			var dockOffset: Vector3 = deck.SIDE * (float(-side) * dockTravel)
			var sWin: Vector2 = slideWins[i]
			base.position = restPos + dockOffset
			interval(sWin.x, sWin.y, func(u: float) -> void:
				base.position = restPos + dockOffset * (1.0 - u)
			)
			var at: Vector3 = Vector3.UP*0.56
			for j: int in [-1,1]:
				for k: int in [-1,1]:
					var top: Vector3 = Vector3(1.56*j,h,1.56*k)
					beam(top,top-Vector3.UP*h,0.1,AQUA)
					beam(top,top-Vector3.RIGHT*j*3.12,0.08,AQUA)
					beam(top,top-Vector3.BACK*k*3.12,0.08,AQUA)
			var frame: MeshInstance3D = mounted(base,"BuildingFrame",at)
			block(Vector3.UP*h*0.5,Vector3(3.09,h,3.09),INK)
			for j: int in range(4):
				block(Vector3.UP*h*(j+0.68)*0.24,Vector3(3.14,0.17,3.14),SLATE)
			block(Vector3.UP*h,Vector3(2.84,0.12,2.84),SLATE)
			var building: MeshInstance3D = mounted(base,"ChipTown",at)
			for j: int in range(4):
				for k: int in range(3):
					block(Vector3(-1.58*side,h*(j+0.69)*0.24,k-1),Vector3(0.09,0.11,0.58),GOLD if j==k else AQUA)
					block(Vector3(k-1,h*(j+0.69)*0.24,-1.58),Vector3(0.58,0.11,0.09),AQUA)
			var lights: MeshInstance3D = mounted(base,"Windows",at,lit)
			for j: int in range(12):
				block(Vector3(1.34*(j%3-1),0.8+0.7*(j%4),(j%5-2)*0.7),Vector3.ONE*(0.23+j%2*0.12),AQUA if j%2 else PEARL)
			var dots: MeshInstance3D = mounted(base,"Coordinates",at,lit)
			simBuildings.append({
				"frame": frame,
				"building": building,
				"lights": lights,
				"dots": dots,
				"at": at,
				"side": side,
				"riseStart": sWin.x - 0.16,
				"riseEnd": sWin.y - 0.06,
				"fillStart": sWin.x - 0.04,
				"fillEnd": sWin.y,
				"split": 24.0 + offset,
				"state": -1,
			})
		var flapWins: Array[Vector2] = [Vector2(13.78, 13.86), Vector2(13.88, 13.95), Vector2(13.97, 14.04)]
		for i: int in range(3):
			var tA: float = flapWins[i].x
			var tB: float = flapWins[i].y
			var pA: Vector3 = edge(tA, side, 0.0)
			var pB: Vector3 = edge(tB, side, 0.0)
			var segVec: Vector3 = Vector3(pB.x - pA.x, 0.0, pB.z - pA.z)
			var segLen: float = maxf(0.45, segVec.length() - 0.12)
			var dirZ: Vector3 = segVec.normalized()
			var outX: Vector3 = Vector3(dirZ.z, 0.0, -dirZ.x) * float(side)
			var maxBulge: float = 0.0
			for sIdx: int in range(7):
				var pS: Vector3 = edge(lerpf(tA, tB, float(sIdx) / 6.0), side, 0.0)
				maxBulge = maxf(maxBulge, (pS - pA).dot(outX))
			var hingePos: Vector3 = (pA + pB) * 0.5 + outX * (maxBulge + 0.12) + Vector3.DOWN * 0.195
			var baseBasis: Basis = Basis(outX * float(side), Vector3.UP, dirZ)
			var flapW: float = 1.48
			block(Vector3(side * flapW * 0.5, 0.105, 0.0), Vector3(flapW, 0.21, segLen), SLATE)
			block(Vector3(side * (flapW - 0.12), 0.221, 0.0), Vector3(0.12, 0.05, maxf(0.30, segLen - 0.10)), GOLD)
			var hatch: MeshInstance3D = finish("OpenSide_%d_%d" % [i, 1 if side > 0 else 0], hingePos)
			hatch.basis = baseBasis
			interval(13.22 + i * 0.12, 13.84 + i * 0.12, func(u: float) -> void:
				hatch.basis = baseBasis * Basis(Vector3.BACK, -float(side) * 1.53 * u)
			)
	buildBridgeCubes()

func isRectClearOfBridge(xMin: float, xMax: float, zMin: float, zMax: float, segs: Array[Vector4], clearance: float) -> bool:
	for seg: Vector4 in segs:
		var dx: float = maxf(0.0, maxf(seg.x - xMax, xMin - seg.y))
		var dz: float = maxf(0.0, maxf(seg.z - zMax, zMin - seg.w))
		if maxf(dx, dz) < clearance - 0.001:
			return false
	return true

func rectDistToPointXZ(xMin: float, xMax: float, zMin: float, zMax: float, p: Vector2) -> float:
	var dx: float = maxf(0.0, maxf(xMin - p.x, p.x - xMax))
	var dz: float = maxf(0.0, maxf(zMin - p.y, p.y - zMax))
	return sqrt(dx * dx + dz * dz)

func rectDistToRectXZ(a: Vector4, b: Vector4) -> float:
	var dx: float = maxf(0.0, maxf(a.x - b.y, b.x - a.y))
	var dz: float = maxf(0.0, maxf(a.z - b.w, b.z - a.w))
	return sqrt(dx * dx + dz * dz)

func isRectClearOfFunnels(xMin: float, xMax: float, zMin: float, zMax: float, funnelPts: Array[Vector3]) -> bool:
	for fp: Vector3 in funnelPts:
		if rectDistToPointXZ(xMin, xMax, zMin, zMax, Vector2(fp.x, fp.y)) < fp.z:
			return false
	return true

func buildBridgeCubes() -> void:
	stormCubes.clear()
	var level: Node3D = deck.level
	var turns: PackedFloat64Array = level.turns
	var points: PackedVector3Array = level.points
	if turns.size() < 4 or points.size() < turns.size() + 2:
		return

	# World-orthogonal container: VIEW * VIEW.transposed() == Basis.IDENTITY (+X / +Z parallel to zigzag bridge edges).
	var stormRoot: Node3D = Node3D.new()
	stormRoot.name = "StormBridgeCubes"
	stormRoot.basis = VIEW.transposed()
	add_child(stormRoot)

	var bridgeClearance: float = 1.73
	var roadSegs: Array[Vector4] = []
	for idx: int in range(turns.size()):
		var t0: float = 0.0 if idx == 0 else float(turns[idx - 1])
		var t1: float = float(turns[idx])
		if t1 < 15.95 or t0 > 29.60:
			continue
		var a: Vector3 = points[idx]
		var b: Vector3 = points[idx + 1]
		roadSegs.append(Vector4(minf(a.x, b.x), maxf(a.x, b.x), minf(a.z, b.z), maxf(a.z, b.z)))

	# Sample rendered bridge entrance (16.00..16.60s) and exit (29.10..29.60s) widened taper edges.
	var funnelExclusions: Array[Vector3] = []
	for win: Vector2 in [Vector2(16.00, 16.60), Vector2(29.10, 29.60)]:
		var ts: float = win.x
		while ts <= win.y + 0.001:
			var centerPt: Vector3 = deck.sampleAt(ts)
			var spanVal: float = deck.valueAt(deck.spans, ts)
			var bIdx: int = deck.bridgeAt(ts)
			if bIdx >= 0:
				var prof: Vector2 = deck.bridgeProfile(ts, bIdx)
				centerPt += deck.SIDE * prof.x
				spanVal = prof.y
			var halfCross: float = spanVal + 0.18
			for stepIdx: int in range(-4, 5):
				var frac: float = float(stepIdx) * 0.25
				var pt: Vector3 = centerPt + deck.SIDE * (halfCross * frac)
				funnelExclusions.append(Vector3(pt.x, pt.z, 0.42))
			ts += 0.06

	# Keep bridge cubes clear of the 10% milestone popup window.
	var propExclusions: Array[Vector3] = []

	if level.has_method("milestoneTime") and level.has_method("chooseSafeSideMilestoneBoxXZ"):
		var t10: float = float(level.call("milestoneTime", minf(level.duration * 0.10, level.duration - 0.3)))
		var p10: Vector3 = level.routePosition(t10)
		var surf10: Dictionary = level.floorSurfaceAt(p10)
		if not surf10.is_empty():
			var floorPt10: Vector3 = surf10["position"] as Vector3
			var winBasis10: Basis = level.call("orientMilestoneFacing", deck.ALONG, 72.0) as Basis
			var localHw10: float = float(level.call("corridorHalfWidthAt", t10))
			var anchor10: Vector3 = level.call("chooseSafeSideMilestoneBoxXZ", floorPt10, -deck.SIDE, localHw10 + 3.8, winBasis10, 2.75, 1.85, 0.55, t10) as Vector3
			var axisX10: Vector3 = Vector3(winBasis10.x.x, 0.0, winBasis10.x.z).normalized()
			for sIdx: int in range(-3, 4):
				var wp: Vector3 = anchor10 + axisX10 * (float(sIdx) * 0.90)
				propExclusions.append(Vector3(wp.x, wp.z, 2.40))
			# Keep C1 reverse-camera sightline directly in front of the 10% popup window unobstructed.
			for fwd: float in [1.6, 3.2, 4.8]:
				for sIdx: int in range(-2, 3):
					var sightPt: Vector3 = anchor10 + deck.ALONG * fwd + axisX10 * (float(sIdx) * 1.15)
					propExclusions.append(Vector3(sightPt.x, sightPt.z, 2.25))

	# Collect orthogonal concave L-pocket candidates across 16.45..28.95s.
	var candidates: Array[Dictionary] = []
	var kStart: int = turns.bsearch(16.45)
	var kEnd: int = mini(turns.bsearch(28.95), turns.size() - 1)
	for k: int in range(kStart, kEnd):
		if k <= 0 or k + 2 >= points.size():
			continue
		var tCorner: float = float(turns[k])
		var pPrev: Vector3 = points[k]
		var pCorner: Vector3 = points[k + 1]
		var pNext: Vector3 = points[k + 2]
		var dIn: Vector3 = pCorner - pPrev
		var dOut: Vector3 = pNext - pCorner
		var lenIn: float = absf(dIn.x) + absf(dIn.z)
		var lenOut: float = absf(dOut.x) + absf(dOut.z)
		var inAlongX: bool = absf(dIn.x) > absf(dIn.z)

		var rawX: float = (lenIn if inAlongX else lenOut) - 0.30
		var rawZ: float = (lenOut if inAlongX else lenIn) - 0.30
		if rawX < 2.15 or rawZ < 2.15:
			continue
		var sizeX: float = clampf(rawX, 2.20, 4.75)
		var sizeZ: float = clampf(rawZ, 2.20, 4.75)
		sizeX = minf(sizeX, sizeZ * 1.55)
		sizeZ = minf(sizeZ, sizeX * 1.55)

		var xMin: float = 0.0
		var xMax: float = 0.0
		var zMin: float = 0.0
		var zMax: float = 0.0
		var sideSign: int = 1
		if inAlongX:
			# +X -> +Z bend: concave pocket sits on +SIDE (-X, +Z) side of the corner.
			xMax = pCorner.x - bridgeClearance
			xMin = xMax - sizeX
			zMin = pCorner.z + bridgeClearance
			zMax = zMin + sizeZ
			sideSign = 1
		else:
			# +Z -> +X bend: concave pocket sits on -SIDE (+X, -Z) side of the corner.
			xMin = pCorner.x + bridgeClearance
			xMax = xMin + sizeX
			zMax = pCorner.z - bridgeClearance
			zMin = zMax - sizeZ
			sideSign = -1

		if not isRectClearOfBridge(xMin, xMax, zMin, zMax, roadSegs, bridgeClearance):
			continue
		if not isRectClearOfFunnels(xMin, xMax, zMin, zMax, funnelExclusions):
			continue
		var propBlocked: bool = false
		for pe: Vector3 in propExclusions:
			if rectDistToPointXZ(xMin, xMax, zMin, zMax, Vector2(pe.x, pe.y)) < pe.z:
				propBlocked = true
				break
		if propBlocked:
			continue

		candidates.append({
			"k": k,
			"tCorner": tCorner,
			"sideSign": sideSign,
			"xMin": xMin,
			"xMax": xMax,
			"zMin": zMin,
			"zMax": zMax,
			"sizeX": sizeX,
			"sizeZ": sizeZ,
			"area": sizeX * sizeZ,
			"deckY": level.plateauHeightAt(tCorner) - 0.5,
		})

	# Prioritize larger sculptural pockets first while maintaining clean breathing space between blocks.
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var areaDiff: float = float(a["area"]) - float(b["area"])
		if absf(areaDiff) > 0.05:
			return areaDiff > 0.0
		return float(a["tCorner"]) < float(b["tCorner"])
	)

	var selected: Array[Dictionary] = []
	for cand: Dictionary in candidates:
		var rectA: Vector4 = Vector4(float(cand["xMin"]), float(cand["xMax"]), float(cand["zMin"]), float(cand["zMax"]))
		var crowded: bool = false
		for placed: Dictionary in selected:
			var rectB: Vector4 = Vector4(float(placed["xMin"]), float(placed["xMax"]), float(placed["zMin"]), float(placed["zMax"]))
			if rectDistToRectXZ(rectA, rectB) < 0.88:
				crowded = true
				break
		if not crowded:
			selected.append(cand)

	selected.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["tCorner"]) < float(b["tCorner"])
	)

	var plinthDark: Color = INK.darkened(0.32)
	var fluteTint: Color = SLATE.darkened(0.38)
	var deckRecess: Color = INK.lightened(0.06)
	var roofRecess: Color = INK.darkened(0.18)

	for idx: int in range(selected.size()):
		var item: Dictionary = selected[idx]
		var tCorner: float = float(item["tCorner"])
		var sideSign: int = int(item["sideSign"])
		var sizeX: float = float(item["sizeX"])
		var sizeZ: float = float(item["sizeZ"])
		var area: float = float(item["area"])
		var deckY: float = float(item["deckY"])
		var cx: float = (float(item["xMin"]) + float(item["xMax"])) * 0.5
		var cz: float = (float(item["zMin"]) + float(item["zMax"])) * 0.5
		var baseY: float = deckY - 0.04

		# Sightline-safe architectural height hierarchy for C1 reverse camera (48 deg pitch) & 9:16 portrait.
		var coreH: float = 0.0
		if area >= 18.0:
			coreH = 2.30 + 0.30 * float(idx % 3)
		elif area >= 12.0:
			coreH = 1.90 + 0.28 * float(idx % 3)
		else:
			coreH = 1.52 + 0.24 * float(idx % 3)
		var frameH: float = coreH + 0.36 + 0.18 * float((idx + 1) % 3)
		var plinthDepth: float = 4.4 + 0.16 * float(idx % 4)

		# 1) Deep monolithic plinth anchored below deck level (0 collision, pure visual).
		block(Vector3(0.0, -plinthDepth * 0.5, 0.0), Vector3(sizeX, plinthDepth, sizeZ), plinthDark)
		block(Vector3(0.0, -0.20, 0.0), Vector3(sizeX + 0.02, 0.36, sizeZ + 0.02), INK)
		block(Vector3(0.0, -0.01, 0.0), Vector3(sizeX - 0.20, 0.04, sizeZ - 0.20), deckRecess)
		var rimW: float = 0.085
		var rimH: float = 0.042
		block(Vector3(0.0, 0.01, (sizeZ - rimW) * 0.5), Vector3(sizeX, rimH, rimW), AQUA)
		block(Vector3(0.0, 0.01, -(sizeZ - rimW) * 0.5), Vector3(sizeX, rimH, rimW), AQUA)
		block(Vector3((sizeX - rimW) * 0.5, 0.01, 0.0), Vector3(rimW, rimH, sizeZ - rimW * 2.0), AQUA)
		block(Vector3(-(sizeX - rimW) * 0.5, 0.01, 0.0), Vector3(rimW, rimH, sizeZ - rimW * 2.0), AQUA)
		var fluteH: float = plinthDepth - 0.75
		for sx: int in [-1, 1]:
			for sz: int in [-1, 1]:
				block(Vector3(float(sx) * (sizeX * 0.5 - 0.05), -0.35 - fluteH * 0.5, float(sz) * (sizeZ * 0.5 - 0.05)), Vector3(0.11, fluteH, 0.11), fluteTint)
		var basePos: Vector3 = Vector3(cx, baseY, cz)
		var plinth: MeshInstance3D = mounted(stormRoot, "StormPlinth_%02d" % idx, basePos)

		var at: Vector3 = Vector3(0.0, 0.03, 0.0)
		var fw: float = sizeX - 0.26
		var fd: float = sizeZ - 0.26
		var hfw: float = fw * 0.5
		var hfd: float = fd * 0.5

		# 2) Crisp world-orthogonal cyan wireframe cage (BuildingFrame).
		for sx: int in [-1, 1]:
			for sz: int in [-1, 1]:
				var postX: float = float(sx) * hfw
				var postZ: float = float(sz) * hfd
				beam(Vector3(postX, 0.0, postZ), Vector3(postX, frameH, postZ), 0.085, AQUA)
		beam(Vector3(-hfw, frameH, -hfd), Vector3(hfw, frameH, -hfd), 0.075, AQUA)
		beam(Vector3(-hfw, frameH, hfd), Vector3(hfw, frameH, hfd), 0.075, AQUA)
		beam(Vector3(-hfw, frameH, -hfd), Vector3(-hfw, frameH, hfd), 0.075, AQUA)
		beam(Vector3(hfw, frameH, -hfd), Vector3(hfw, frameH, hfd), 0.075, AQUA)
		beam(Vector3(-hfw, 0.04, -hfd), Vector3(hfw, 0.04, -hfd), 0.052, AQUA.darkened(0.20))
		beam(Vector3(-hfw, 0.04, hfd), Vector3(hfw, 0.04, hfd), 0.052, AQUA.darkened(0.20))
		beam(Vector3(-hfw, 0.04, -hfd), Vector3(-hfw, 0.04, hfd), 0.052, AQUA.darkened(0.20))
		beam(Vector3(hfw, 0.04, -hfd), Vector3(hfw, 0.04, hfd), 0.052, AQUA.darkened(0.20))
		if maxf(fw, fd) >= 3.6:
			var midH: float = frameH * 0.54
			beam(Vector3(-hfw, midH, -hfd), Vector3(hfw, midH, -hfd), 0.046, AQUA.darkened(0.14))
			beam(Vector3(-hfw, midH, hfd), Vector3(hfw, midH, hfd), 0.046, AQUA.darkened(0.14))
			beam(Vector3(-hfw, midH, -hfd), Vector3(-hfw, midH, hfd), 0.046, AQUA.darkened(0.14))
			beam(Vector3(hfw, midH, -hfd), Vector3(hfw, midH, hfd), 0.046, AQUA.darkened(0.14))
		var frame: MeshInstance3D = mounted(plinth, "BuildingFrame", at)

		# 3) Layered dark-blue architectural core (ChipTown) fitted to the pocket footprint.
		var cw: float = sizeX - 0.36
		var cd: float = sizeZ - 0.36
		var storeys: int = 3 if coreH < 2.15 else 4
		block(Vector3(0.0, coreH * 0.5, 0.0), Vector3(cw, coreH, cd), INK)
		for j: int in range(storeys):
			var bandY: float = coreH * (float(j) + 0.65) / float(storeys)
			block(Vector3(0.0, bandY, 0.0), Vector3(cw + 0.06, 0.13, cd + 0.06), SLATE)
		block(Vector3(0.0, coreH, 0.0), Vector3(cw - 0.12, 0.10, cd - 0.12), SLATE)
		block(Vector3(0.0, coreH + 0.04, 0.0), Vector3(maxf(0.6, cw - 0.54), 0.05, maxf(0.6, cd - 0.54)), roofRecess)
		if sizeX >= 4.2 and sizeZ >= 4.2:
			# Subtle setback crown shifted away from the road corner to add skyline depth without blocking sightlines.
			var awayX: float = -float(sideSign) * cw * 0.16
			var awayZ: float = float(sideSign) * cd * 0.16
			var crownH: float = 0.44
			block(Vector3(awayX, coreH + crownH * 0.5, awayZ), Vector3(cw * 0.50, crownH, cd * 0.50), INK.lightened(0.05))
			block(Vector3(awayX, coreH + crownH, awayZ), Vector3(cw * 0.46, 0.08, cd * 0.46), SLATE)
		var building: MeshInstance3D = mounted(plinth, "ChipTown", at)

		# 4) Glowing windows along orthogonal faces (visible in both forward and C1 reverse cameras).
		var colsZ: int = 3 if cd >= 3.3 else 2
		var colsX: int = 3 if cw >= 3.3 else 2
		var winLenZ: float = cd * (0.20 if colsZ == 3 else 0.28)
		var winLenX: float = cw * (0.20 if colsX == 3 else 0.28)
		for j: int in range(storeys):
			var wy: float = coreH * (float(j) + 0.65) / float(storeys)
			for m: int in range(colsZ):
				var fracZ: float = (float(m) - float(colsZ - 1) * 0.5) * (cd * 0.29)
				var wColX: Color = GOLD if (j + m + idx) % 4 == 0 else AQUA
				block(Vector3(cw * 0.5 + 0.035, wy, fracZ), Vector3(0.06, 0.095, winLenZ), wColX)
				block(Vector3(-(cw * 0.5 + 0.035), wy, fracZ), Vector3(0.06, 0.095, winLenZ), wColX)
			for m: int in range(colsX):
				var fracX: float = (float(m) - float(colsX - 1) * 0.5) * (cw * 0.29)
				var wColZ: Color = GOLD if (j + m + idx + 1) % 5 == 0 else AQUA
				block(Vector3(fracX, wy, cd * 0.5 + 0.035), Vector3(winLenX, 0.095, 0.06), wColZ)
				block(Vector3(fracX, wy, -(cd * 0.5 + 0.035)), Vector3(winLenX, 0.095, 0.06), wColZ)
		var lights: MeshInstance3D = mounted(plinth, "Windows", at, lit)

		# 5) Dissolving coordinate micro-cubes (24.0..28.8s narrative dissolve).
		for j: int in range(12):
			var px: float = (float(j % 3) - 1.0) * cw * 0.34
			var py: float = 0.35 + float(j % 4) * (coreH * 0.25)
			var pz: float = (float(j % 5) - 2.0) * cd * 0.19
			block(Vector3(px, py, pz), Vector3.ONE * (0.20 + float(j % 2) * 0.10), AQUA if j % 2 == 1 else PEARL)
		var dots: MeshInstance3D = mounted(plinth, "Coordinates", at, lit)

		var liftStart: float = tCorner
		var rise: float = liftStart - 0.62
		var fill: float = maxf(rise + 0.40, 18.55 + clampf((tCorner - 16.6) / 12.0, 0.0, 1.0) * 1.45)
		var split: float = 24.05 + clampf((tCorner - 16.6) * 0.06, 0.0, 0.55)
		if tCorner > 24.0:
			split = maxf(fill + 0.55, 24.60 + (tCorner - 24.0) * 0.86)
		var awayVec: Vector3 = deck.SIDE * float(sideSign)

		var frameDoneTime: float = maxf(liftStart - 0.30, rise + 0.46)
		var settledTime: float = maxf(frameDoneTime, fill + 0.72)

		stormCubes.append({
			"plinth": plinth,
			"frame": frame,
			"building": building,
			"lights": lights,
			"dots": dots,
			"basePos": basePos,
			"baseY": baseY,
			"at": at,
			"liftStart": liftStart,
			"rise": rise,
			"fill": fill,
			"split": split,
			"away": awayVec,
			"frameDoneTime": frameDoneTime,
			"settledTime": settledTime,
			"state": -1,
			"plinthVis": -1,
			"frameVis": -1,
			"buildVis": -1,
			"lightsVis": -1,
			"dotsVis": -1,
		})

func updateStormCubes(time: float) -> void:
	if stormCubes.is_empty():
		return
	var tMin: float = minf(previous, time)
	var tMax: float = maxf(previous, time)
	var inRange: bool = previous < -99.0 or (tMax >= 13.5 and tMin <= 33.0)
	if not inRange:
		return
	if previous > -99.0 and time == previous:
		return
	for entry: Dictionary in stormCubes:
		var liftStart: float = float(entry["liftStart"])
		var split: float = float(entry["split"])
		var prevState: int = int(entry["state"])

		# State 0: hidden before arrival (dtLift >= 0.90 => uSlide == 1.0, plinthVis == false)
		if time <= liftStart - 0.90:
			if prevState == 0:
				continue
			var plinth0: MeshInstance3D = entry["plinth"] as MeshInstance3D
			var frame0: MeshInstance3D = entry["frame"] as MeshInstance3D
			var building0: MeshInstance3D = entry["building"] as MeshInstance3D
			var lights0: MeshInstance3D = entry["lights"] as MeshInstance3D
			var dots0: MeshInstance3D = entry["dots"] as MeshInstance3D
			var basePos0: Vector3 = entry["basePos"] as Vector3
			var at0: Vector3 = entry["at"] as Vector3
			var awayVec0: Vector3 = entry["away"] as Vector3
			plinth0.visible = false
			plinth0.position = basePos0 + awayVec0 * 5.8 + Vector3.DOWN * 1.1
			frame0.visible = false
			frame0.scale.y = 0.01
			building0.visible = false
			building0.scale.y = 0.01
			lights0.visible = false
			lights0.scale.y = 0.01
			dots0.visible = false
			dots0.position = at0
			dots0.scale = Vector3.ONE
			entry["state"] = 0
			entry["plinthVis"] = 0
			entry["frameVis"] = 0
			entry["buildVis"] = 0
			entry["lightsVis"] = 0
			entry["dotsVis"] = 0
			continue

		# State 4: fully dissolved after split + 2.15
		if time >= split + 2.15 and time >= liftStart - 0.30:
			if prevState == 4:
				continue
			var plinth4: MeshInstance3D = entry["plinth"] as MeshInstance3D
			var frame4: MeshInstance3D = entry["frame"] as MeshInstance3D
			var building4: MeshInstance3D = entry["building"] as MeshInstance3D
			var lights4: MeshInstance3D = entry["lights"] as MeshInstance3D
			var dots4: MeshInstance3D = entry["dots"] as MeshInstance3D
			var basePos4: Vector3 = entry["basePos"] as Vector3
			var at4: Vector3 = entry["at"] as Vector3
			plinth4.visible = true
			plinth4.position = basePos4
			frame4.visible = false
			frame4.scale.y = 0.01
			building4.visible = false
			building4.scale.y = 0.01
			lights4.visible = false
			lights4.scale.y = 0.01
			dots4.visible = false
			dots4.position = at4
			dots4.scale = Vector3.ONE
			entry["state"] = 4
			entry["plinthVis"] = 1
			entry["frameVis"] = 0
			entry["buildVis"] = 0
			entry["lightsVis"] = 0
			entry["dotsVis"] = 0
			continue

		var settledTime: float = float(entry["settledTime"])
		# State 2: fully standing before split - 0.08
		if time >= settledTime and time <= split - 0.08:
			if prevState == 2:
				continue
			var plinth2: MeshInstance3D = entry["plinth"] as MeshInstance3D
			var frame2: MeshInstance3D = entry["frame"] as MeshInstance3D
			var building2: MeshInstance3D = entry["building"] as MeshInstance3D
			var lights2: MeshInstance3D = entry["lights"] as MeshInstance3D
			var dots2: MeshInstance3D = entry["dots"] as MeshInstance3D
			var basePos2: Vector3 = entry["basePos"] as Vector3
			var at2: Vector3 = entry["at"] as Vector3
			plinth2.visible = true
			plinth2.position = basePos2
			frame2.visible = true
			frame2.scale.y = 1.0
			building2.visible = true
			building2.scale.y = 1.0
			lights2.visible = true
			lights2.scale.y = 1.0
			dots2.visible = false
			dots2.position = at2
			dots2.scale = Vector3.ONE
			entry["state"] = 2
			entry["plinthVis"] = 1
			entry["frameVis"] = 1
			entry["buildVis"] = 1
			entry["lightsVis"] = 1
			entry["dotsVis"] = 0
			continue

		var frameDoneTime: float = float(entry["frameDoneTime"])
		var fill: float = float(entry["fill"])
		# State 3: plinth + frame settled, waiting for fill
		if time >= frameDoneTime and time <= fill and time <= split - 0.08:
			if prevState == 3:
				continue
			var plinth3: MeshInstance3D = entry["plinth"] as MeshInstance3D
			var frame3: MeshInstance3D = entry["frame"] as MeshInstance3D
			var building3: MeshInstance3D = entry["building"] as MeshInstance3D
			var lights3: MeshInstance3D = entry["lights"] as MeshInstance3D
			var dots3: MeshInstance3D = entry["dots"] as MeshInstance3D
			var basePos3: Vector3 = entry["basePos"] as Vector3
			var at3: Vector3 = entry["at"] as Vector3
			plinth3.visible = true
			plinth3.position = basePos3
			frame3.visible = true
			frame3.scale.y = 1.0
			building3.visible = false
			building3.scale.y = 0.01
			lights3.visible = false
			lights3.scale.y = 0.01
			dots3.visible = false
			dots3.position = at3
			dots3.scale = Vector3.ONE
			entry["state"] = 3
			entry["plinthVis"] = 1
			entry["frameVis"] = 1
			entry["buildVis"] = 0
			entry["lightsVis"] = 0
			entry["dotsVis"] = 0
			continue

		# State 1: active animation
		entry["state"] = 1
		var plinth: MeshInstance3D = entry["plinth"] as MeshInstance3D
		var frame: MeshInstance3D = entry["frame"] as MeshInstance3D
		var building: MeshInstance3D = entry["building"] as MeshInstance3D
		var lights: MeshInstance3D = entry["lights"] as MeshInstance3D
		var dots: MeshInstance3D = entry["dots"] as MeshInstance3D
		var basePos: Vector3 = entry["basePos"] as Vector3
		var at: Vector3 = entry["at"] as Vector3
		var rise: float = float(entry["rise"])
		var awayVec: Vector3 = entry["away"] as Vector3

		# Glide in from outside the concave pocket as the adjacent bridge slab locks flat (dt=0.55),
		# staying strictly clear of LyricRoad.moveBridges(bridge==0) 3D swing envelope (dt in [0.55, 1.23]).
		var dtLift: float = liftStart - time
		var uSlide: float = smoothstep(0.30, 0.90, dtLift)
		var plinthVis: bool = uSlide < 0.995
		var pVisInt: int = 1 if plinthVis else 0
		if int(entry["plinthVis"]) != pVisInt:
			plinth.visible = plinthVis
			entry["plinthVis"] = pVisInt
		plinth.position = basePos + awayVec * (5.8 * uSlide) + Vector3.DOWN * (1.1 * uSlide)
		if not plinthVis:
			if int(entry["frameVis"]) != 0:
				frame.visible = false
				entry["frameVis"] = 0
			frame.scale.y = 0.01
			if int(entry["buildVis"]) != 0:
				building.visible = false
				entry["buildVis"] = 0
			building.scale.y = 0.01
			if int(entry["lightsVis"]) != 0:
				lights.visible = false
				entry["lightsVis"] = 0
			lights.scale.y = 0.01
			if int(entry["dotsVis"]) != 0:
				dots.visible = false
				entry["dotsVis"] = 0
			dots.position = at
			dots.scale = Vector3.ONE
			continue

		var shrink: float = 1.0 - smoothstep(split, split + 0.44, time)
		var frameU: float = smoothstep(rise, rise + 0.46, time) * shrink
		var buildU: float = smoothstep(fill, fill + 0.72, time) * shrink

		var fVis: bool = frameU > 0.004
		var fVisInt: int = 1 if fVis else 0
		if int(entry["frameVis"]) != fVisInt:
			frame.visible = fVis
			entry["frameVis"] = fVisInt
		frame.scale.y = maxf(0.01, frameU)

		var bVis: bool = buildU > 0.004
		var bVisInt: int = 1 if bVis else 0
		if int(entry["buildVis"]) != bVisInt:
			building.visible = bVis
			entry["buildVis"] = bVisInt
		building.scale.y = maxf(0.01, buildU)

		var lVis: bool = buildU > 0.42 and time < split + 0.22
		var lVisInt: int = 1 if lVis else 0
		if int(entry["lightsVis"]) != lVisInt:
			lights.visible = lVis
			entry["lightsVis"] = lVisInt
		lights.scale.y = maxf(0.01, buildU)

		var showDots: bool = time > split - 0.08 and time < split + 2.15
		var dVisInt: int = 1 if showDots else 0
		var prevDVis: int = int(entry["dotsVis"])
		if prevDVis != dVisInt:
			dots.visible = showDots
			entry["dotsVis"] = dVisInt
		if showDots:
			var drift: float = smoothstep(split, split + 2.15, time)
			var driftOffset: Vector3 = awayVec * (2.2 * drift) + Vector3.UP * ((2.05 + 1.45 * sin(PI * drift)) * drift) + deck.ALONG * (4.6 * drift)
			dots.position = at + driftOffset
			dots.scale = Vector3.ONE * maxf(0.02, 1.0 + 0.42 * sin(PI * drift) - 0.94 * drift)
		elif prevDVis != 0:
			dots.position = at
			dots.scale = Vector3.ONE

func geometry() -> void:
	# 29.45-33.48s ("If I'm a set of points / Then I will give you my DIMENSION") is owned by PointsDimensionStage.gd
	compass()
	tangents()

func compass() -> void:
	var center: Vector3 = edge(35.31, 1, 4.37)
	for i: int in range(44):
		var a: float = TAU*i/44.0
		var b: float = TAU*(i+1)/44.0
		var va: Vector3 = Vector3(cos(a),0,sin(a))
		var vb: Vector3 = Vector3(cos(b),0,sin(b))
		var p: Vector3 = center+va*3.64
		var q: Vector3 = center+vb*3.64
		craft.bufQuad(buffer,p,q,q-Vector3.UP*4.8,p-Vector3.UP*4.8,-va,SLATE,INK)
		craft.bufQuad(buffer,p,q,center+vb*4.19,center+va*4.19,Vector3.UP,PEARL,GOLD)
	beam(center+Vector3.UP*0.03,edge(35.31,1,0.18),0.14,INK)
	ring(center+Vector3.UP*0.08,3.64,0.11,INK)
	ring(center-Vector3.UP*1.94,3.64,0.079,GOLD)
	barrel(center-Vector3.UP*4.87,3.69,0.12,INK,44)
	finish("CutPaperWell")
	barrel(Vector3.DOWN*0.25,3.63,0.25,PEARL,40)
	ring(Vector3.UP*0.01,3.25,0.05,INK)
	var disc: MeshInstance3D = finish("PaperCore",center)
	interval(34.18,35.32,func(u: float) -> void:
		disc.position.y = center.y-u*7.8
		disc.visible = u<0.95
		disc.rotation.z = 0.32*sin(PI*u)
	)
	var pin: Vector3 = edge(35.31, 1, 0.68)
	barrel(pin,0.48,0.52,INK)
	barrel(pin+Vector3.UP*0.52,0.40,0.44,GOLD)
	beam(pin+Vector3.UP*0.86,center+Vector3.UP*5.04,0.20,SLATE)
	beam(center,center+Vector3.UP*5.04,0.17,INK)
	fruit(center+Vector3.UP*5.04,Vector3.ONE*0.47,GOLD)
	finish("CompassNeedle")
	for side: int in [-1,1]:
		for i: int in range(13):
			var t: float = 36.83 + i * 0.094
			var tNext: float = t + 0.094
			var p: Vector3 = edge(t, side, 0.09)
			var q: Vector3 = edge(tNext, side, 0.09)
			var envP: float = smoothstep(36.85, 37.30, t) * (1.0 - smoothstep(37.76, 38.05, t))
			var envQ: float = smoothstep(36.85, 37.30, tNext) * (1.0 - smoothstep(37.76, 38.05, tNext))
			p.y += 0.58 + 0.85 * envP * (0.52 + 0.46 * sin((t - 36.83) * TAU))
			q.y += 0.58 + 0.85 * envQ * (0.52 + 0.46 * sin((tNext - 36.83) * TAU))
			beam(Vector3.ZERO, q - p, 0.14, CLAY if side > 0 else GOLD)
			var wave: MeshInstance3D = finish("Projection", p)
			grow(wave, 35.68 + 0.089 * i, 36.01 + 0.089 * i)
	fruit(Vector3.ZERO,Vector3.ONE*0.31,CLAY)
	var tracer: MeshInstance3D = finish("SineMarker",center,true)
	interval(35.31,38.05,func(u: float) -> void:
		var arc: float = TAU*(1.0-u)
		var p: Vector3 = center+Vector3(cos(arc),0.04,sin(arc))*3.72
		var t: float = 36.82+1.23*smoothstep(0.41,1.0,u)
		var envT: float = smoothstep(36.85, 37.30, t) * (1.0 - smoothstep(37.76, 38.05, t))
		var q: Vector3 = edge(t, 1, 0.09) + Vector3.UP * (0.58 + 0.85 * envT * (0.52 + 0.46 * sin((t - 36.83) * TAU)))
		tracer.position = p.lerp(q,smoothstep(0.32,0.54,u))
	)

func tangents() -> void:
	for side: int in [-1,1]:
		for k: int in range(6):
			if side < 0 and k == 0:
				# Leave clean visual framing around the 20% blueprint ground tile on the right road edge at 40.74s.
				continue
			var length: float = 2.40 * pow(0.84, k)
			var frameOffset: float = length + 0.55 + k * 0.35
			var frame: Vector3 = edge(40.86 + k * 0.48, side, frameOffset)
			for s: int in [-1,1]:
				block(Vector3(s*length,0,0),Vector3(0.13,2.0*length,0.13),CLAY)
				block(Vector3(0,s*length,0),Vector3(2.0*length,0.13,0.13),GOLD)
			var square: MeshInstance3D = finish("LimitFrame",frame+Vector3.UP*length)
			interval(39.42+k*0.18,43.95,func(u: float) -> void:
				var span: float = smoothstep(0.0,0.28,u)*(1.0-smoothstep(0.8,1.0,u))
				square.scale = Vector3.ONE*maxf(0.001,span)
				square.visible = span>0.01
				if side>0:
					square.position.x=frame.x+1.15*smoothstep(0.02,0.66,u)
			)
		var roadSide: int = -side
		var outerMax: float = maxf(
			float(roadSide) * float(deck.valueAt(deck.centers, 43.54)) + float(deck.valueAt(deck.spans, 43.54)),
			float(roadSide) * float(deck.valueAt(deck.centers, 44.02)) + float(deck.valueAt(deck.spans, 44.02))
		)
		var viseTip: float = outerMax + 0.42
		var vise: StaticBody3D = clampBase(43.78,side,4.75,2.16,0.63,INK,CLAY,3.12,-1.0,viseTip)
		block(Vector3(0,0.31,-1.89),Vector3(2.08,0.62,0.51),SLATE)
		block(Vector3(0,0.61,-1.9),Vector3(2.14,0.1,0.59),CLAY)
		for i: int in range(6):
			block(Vector3(-side*0.37,0,i*0.69-1.38),Vector3(0.8,0.11,0.078),GOLD)
		mounted(vise,"Caliper",Vector3.UP*0.63)
		block(Vector3.ZERO,Vector3(1.58,0.18,0.34),GOLD)
		var catch: MeshInstance3D = mounted(vise,"Locked",Vector3(0,0.78,1.8))
		slide(catch,43.48,43.66,Vector3(side*1.45,0.5,0))

func buildEraArchitecture() -> void:
	eraBuildings.clear()
	var archBlue: Color = Color("435b7c")
	var archSea: Color = Color("254463")
	var archSky: Color = Color("65e5e2")
	var archTeal: Color = Color("398f9d")
	var archStone: Color = Color("cddae5")
	var archPaper: Color = Color("fff0cd")
	var archGold: Color = Color("efb55e")
	var archTerra: Color = Color("c9624c")

	# 7 solid on-road era-morphing architectural obstacles across 51.92..54.64s.
	# All stay 100% modern AD glass through "We can travel A D", then transform in unison on "B C" (54.52..55.28s).
	# side: +1 = LEFT (-SIDE), -1 = RIGHT (+SIDE) in CreationStage space.
	var unifiedMorph: Vector2 = Vector2(54.52, 55.28)
	var specs: Array[Dictionary] = [
		{"t": 51.92, "side":  1, "kind": "tower",   "len": 2.85, "wid": 2.65, "push": 0.00, "floors": 4, "fh": 0.72, "rise": Vector2(50.45, 51.20), "morph": unifiedMorph},
		{"t": 52.34, "side": -1, "kind": "portico", "len": 2.90, "wid": 2.35, "push": 0.00, "floors": 2, "fh": 0.62, "rise": Vector2(50.75, 51.50), "morph": unifiedMorph},
		{"t": 52.86, "side":  1, "kind": "tower",   "len": 2.85, "wid": 2.40, "push": 0.00, "floors": 4, "fh": 0.68, "rise": Vector2(51.05, 51.80), "morph": unifiedMorph},
		{"t": 53.02, "side": -1, "kind": "portico", "len": 2.85, "wid": 2.08, "push": 0.00, "floors": 2, "fh": 0.44, "rise": Vector2(51.30, 52.00), "morph": unifiedMorph},
		{"t": 53.84, "side":  1, "kind": "tower",   "len": 3.00, "wid": 2.80, "push": 0.00, "floors": 5, "fh": 0.76, "rise": Vector2(51.45, 52.15), "morph": unifiedMorph},
		{"t": 54.36, "side":  1, "kind": "obelisk", "len": 2.45, "wid": 1.75, "push": 0.00, "floors": 4, "fh": 0.74, "rise": Vector2(51.62, 52.32), "morph": unifiedMorph},
		{"t": 54.88, "side": -1, "kind": "portico", "len": 3.15, "wid": 1.90, "push": 0.00, "floors": 3, "fh": 0.64, "rise": Vector2(51.78, 52.50), "morph": unifiedMorph},
	]

	for idx: int in range(specs.size()):
		var sp: Dictionary = specs[idx]
		var t: float = float(sp["t"])
		var side: int = int(sp["side"])
		var kind: String = str(sp["kind"])
		var length: float = float(sp["len"])
		var width: float = float(sp["wid"])
		var push: float = float(sp["push"])
		var floors: int = int(sp["floors"])
		var fh: float = float(sp["fh"])
		var roadSide: int = -side
		var reach: float = (length * 0.5 + 1.08) / float(deck.speed)
		var env: Vector2 = deck.rangeAt(t - reach, t + reach)
		var minInner: float = (env.y if roadSide > 0 else -env.x) + 1.18
		var tip: float = minInner + push
		var baseH: float = 0.34
		var plinth: StaticBody3D = clampBase(t, side, length, width, baseH, INK, archGold, 0.0, -1.0, tip)

		# Stepped architectural podium seated directly atop the solid barrier plinth (matches GlassToStone ThreeSteps).
		var podW: float = width * 0.94
		var podL: float = length * 0.94
		block(Vector3(0.0, 0.09, 0.0), Vector3(podW, 0.18, podL), archBlue)
		block(Vector3(0.0, 0.23, 0.0), Vector3(podW * 0.92, 0.12, podL * 0.92), archStone)
		block(Vector3(0.0, 0.305, 0.0), Vector3(podW * 0.94, 0.045, podL * 0.94), archGold)
		mounted(plinth, "EraPodium_%d" % idx, Vector3.UP * baseH, lit)

		var podiumTop: float = baseH + 0.325
		var shaft: Node3D = Node3D.new()
		shaft.name = "EraShaft_%d" % idx
		shaft.position = Vector3.UP * podiumTop
		plinth.add_child(shaft)

		var totalH: float = float(floors) * fh
		var bw: float = width * 0.78
		var bl: float = length * 0.78

		# Sweeping golden time-rewind energy ring framing the transformation wave.
		var ringR: float = maxf(bw, bl) * 0.64
		craft.bufRing3D(buffer, Vector3.ZERO, ringR, 0.068, 24, archGold, false, 0.0, TAU)
		craft.bufRing3D(buffer, Vector3.UP * 0.06, ringR * 0.93, 0.036, 24, archSky, false, 0.0, TAU)
		var waveRing: MeshInstance3D = mounted(shaft, "TimeWaveRing_%d" % idx, Vector3.UP * totalH, lit)
		waveRing.visible = false

		if kind == "obelisk":
			var glassPanels: Array[Node3D] = []
			var decks: Array[Node3D] = []
			var obeliskTiers: Array[Node3D] = []
			var colPairs: Array[Node3D] = []
			for j: int in range(floors):
				var floorRoot: Node3D = Node3D.new()
				floorRoot.name = "SpireFloor_%d_%d" % [idx, j]
				floorRoot.position = Vector3.UP * (float(j) * fh)
				shaft.add_child(floorRoot)
				var frac0: float = float(j) / float(floors)
				var frac1: float = float(j + 1) / float(floors)
				var gw: float = lerpf(bw, bw * 0.62, frac0)
				var gl: float = lerpf(bl, bl * 0.62, frac0)
				# AD sleek cyan-glass spire shell + corner mullions
				block(Vector3(0.0, fh * 0.50, 0.0), Vector3(gw * 0.90, fh * 0.90, gl * 0.90), archBlue if j % 2 == 0 else archSea)
				for k: int in [-1, 0, 1]:
					var ux: float = float(k) * gw * 0.28
					var uz: float = float(k) * gl * 0.28
					block(Vector3(ux, fh * 0.50, -gl * 0.46), Vector3(gw * 0.21, fh * 0.68, 0.04), archSky if (j + k) % 2 == 0 else archPaper)
					block(Vector3(ux, fh * 0.50,  gl * 0.46), Vector3(gw * 0.21, fh * 0.68, 0.04), archTeal if k == 0 else archSky)
					block(Vector3(-gw * 0.46, fh * 0.50, uz), Vector3(0.04, fh * 0.68, gl * 0.21), archSky if (j + k) % 2 == 0 else archTeal)
					block(Vector3( gw * 0.46, fh * 0.50, uz), Vector3(0.04, fh * 0.68, gl * 0.21), archTeal)
				glassPanels.append(mounted(floorRoot, "SpireGlass_%d" % j, Vector3.ZERO, lit))
				# AD cantilevered steel/glass observation fin
				block(Vector3(0.0, fh * 0.94, 0.0), Vector3(gw * 1.18, 0.075, gl * 1.18), archStone)
				block(Vector3(0.0, fh * 0.99, 0.0), Vector3(gw * 1.22, 0.032, gl * 1.22), archSky)
				decks.append(mounted(floorRoot, "ObsDeck_%d" % j, Vector3.ZERO, lit))
				# BC tapered carved sandstone obelisk tier (rotates 45 deg into lock)
				var rBot: float = lerpf(minf(bw, bl) * 0.44, minf(bw, bl) * 0.22, frac0)
				var rTop: float = lerpf(minf(bw, bl) * 0.44, minf(bw, bl) * 0.22, frac1)
				craft.bufPrism3D(buffer, Vector3.ZERO, rBot, rTop, fh * 1.02, 4, archPaper if j % 2 == 0 else archStone, Basis(Vector3.UP, PI * 0.25))
				craft.bufPrism3D(buffer, Vector3.UP * (fh * 0.02), rBot * 1.05, rBot * 1.05, 0.06, 4, archGold, Basis(Vector3.UP, PI * 0.25))
				obeliskTiers.append(mounted(floorRoot, "ObeliskTier_%d" % j, Vector3.ZERO, lit))
			# Twin flanking BC Doric columns rising beside the obelisk
			for sx: int in [-1, 1]:
				var cPos: Vector3 = Vector3(float(sx) * bw * 0.42, 0.0, -bl * 0.34)
				craft.bufPrism3D(buffer, cPos, 0.17, 0.155, totalH * 0.58, 10, archPaper)
				craft.bufPrism3D(buffer, cPos, 0.21, 0.21, 0.09, 10, archStone)
				craft.bufPrism3D(buffer, cPos + Vector3.UP * (totalH * 0.56), 0.21, 0.23, 0.11, 10, archGold)
			colPairs.append(mounted(shaft, "FlankColumns_%d" % idx, Vector3.ZERO, lit))
			# AD sleek modern spire crown: twin offset steel needles + rotating cyan rooftop radar ring
			block(Vector3(-0.14, 0.34, -0.08), Vector3(0.065, 0.68, 0.065), archStone)
			block(Vector3( 0.14, 0.24,  0.10), Vector3(0.055, 0.48, 0.055), archGold)
			craft.bufRing3D(buffer, Vector3(0.0, 0.22, 0.0), 0.34, 0.042, 16, archSky, false, 0.0, TAU)
			block(Vector3(-0.14, 0.69, -0.08), Vector3(0.11, 0.09, 0.11), archSky)
			var antenna: MeshInstance3D = mounted(shaft, "SpireAntenna_%d" % idx, Vector3.UP * totalH, lit)
			# BC golden pyramidion apex cap
			var pyrR: float = minf(bw, bl) * 0.25
			craft.bufPrism3D(buffer, Vector3.ZERO, pyrR, 0.008, 0.62, 4, archGold, Basis(Vector3.UP, PI * 0.25))
			craft.bufPrism3D(buffer, Vector3.DOWN * 0.06, pyrR * 1.12, pyrR * 1.05, 0.08, 4, archTerra, Basis(Vector3.UP, PI * 0.25))
			var pyramidion: MeshInstance3D = mounted(shaft, "Pyramidion_%d" % idx, Vector3.UP * totalH, lit)
			eraBuildings.append({
				"kind": "obelisk",
				"index": idx,
				"side": side,
				"shaft": shaft,
				"totalH": totalH,
				"rise": sp["rise"],
				"morph": sp["morph"],
				"waveRing": waveRing,
				"glassPanels": glassPanels,
				"decks": decks,
				"obeliskTiers": obeliskTiers,
				"colPairs": colPairs,
				"antenna": antenna,
				"pyramidion": pyramidion,
				"riseState": -1,
				"morphState": -1,
				"antState": -1,
			})
			continue

		# Archetype A ("tower") & Archetype C ("portico"): Modern Glass Curtain-Wall -> Ancient Greek Temple!
		# Iconic golden vertical structural rib on front (-Z) and camera-visible (-X) facades
		block(Vector3(0.0, totalH * 0.50, -bl * 0.505), Vector3(0.24, totalH, 0.12), archGold)
		block(Vector3(-bw * 0.505, totalH * 0.50, 0.0), Vector3(0.12, totalH, 0.24), archGold)
		var spine: MeshInstance3D = mounted(shaft, "GoldenRib_%d" % idx, Vector3.ZERO, lit)

		var walls: Array[Node3D] = []
		var bands: Array[Node3D] = []
		var columns: Array[Node3D] = []
		var rubble: Array[Dictionary] = []
		var winColsX: int = 3 if bw < 2.1 else 4
		var winColsZ: int = 3 if bl < 2.3 else 4
		var colOffX: float = bw * 0.39
		var colOffZ: float = bl * 0.39
		var colRad: float = 0.175 if kind == "tower" else 0.155
		var missingBayX: float = float(side) * colOffX

		for j: int in range(floors):
			var floorRoot: Node3D = Node3D.new()
			floorRoot.name = "Level_%d_%d" % [idx, j]
			floorRoot.position = Vector3.UP * (float(j) * fh)
			shaft.add_child(floorRoot)

			# AD Modern Curtain-Wall facade with bright cyan/teal glass & warm cream office panes on ALL 4 sides
			block(Vector3(0.0, fh * 0.52, 0.0), Vector3(bw, fh * 0.90, bl), archBlue if j % 2 == 0 else archSea)
			var paneW: float = (bw * 0.84) / float(winColsX)
			var paneL: float = (bl * 0.84) / float(winColsZ)
			for kx: int in range(winColsX):
				var px: float = ((float(kx) + 0.5) / float(winColsX) - 0.5) * (bw * 0.86)
				var cFront: Color = archPaper if (kx + j + idx) % 4 == 0 else (archSky if (kx + j) % 2 == 0 else archTeal)
				block(Vector3(px, fh * 0.52, -bl * 0.504), Vector3(paneW * 0.78, fh * 0.66, 0.036), cFront)
				block(Vector3(px, fh * 0.52,  bl * 0.504), Vector3(paneW * 0.78, fh * 0.66, 0.036), archSky if kx % 2 == 0 else archTeal)
			for kz: int in range(winColsZ):
				var pz: float = ((float(kz) + 0.5) / float(winColsZ) - 0.5) * (bl * 0.86)
				var cSide: Color = archPaper if (kz + j + idx) % 5 == 0 else (archSky if (kz + j) % 2 == 0 else archTeal)
				block(Vector3(-bw * 0.504, fh * 0.52, pz), Vector3(0.036, fh * 0.66, paneL * 0.78), cSide)
				block(Vector3( bw * 0.504, fh * 0.52, pz), Vector3(0.036, fh * 0.66, paneL * 0.78), archSky if kz % 2 == 0 else archTeal)
			walls.append(mounted(floorRoot, "CurtainWall_%d" % j, Vector3.ZERO, lit))

			# AD concrete floor divider slab
			block(Vector3(0.0, fh * 0.04, 0.0), Vector3(bw * 1.05, 0.095, bl * 1.05), archStone)
			bands.append(mounted(floorRoot, "FloorSlab_%d" % j, Vector3.ZERO, lit))

			# BC Fluted classical stone columns (6-column peripteral ring, with front-outer corner drum arriving dynamically!)
			for sx: int in [-1, 1]:
				for sz: int in [-1, 0, 1]:
					if sx == side and sz == -1 and j % 2 == 1:
						continue
					var cBase: Vector3 = Vector3(float(sx) * colOffX, 0.0, float(sz) * colOffZ)
					craft.bufPrism3D(buffer, cBase, colRad, colRad * 0.96, fh * 1.02, 10, archPaper)
					craft.bufPrism3D(buffer, cBase, colRad * 1.12, colRad * 1.12, 0.055, 10, archStone)
			columns.append(mounted(floorRoot, "FlutedCol_%d" % j, Vector3.ZERO, lit))

			if j % 2 == 1:
				craft.bufPrism3D(buffer, Vector3.ZERO, colRad * 1.02, colRad * 0.98, fh * 1.02, 10, archPaper)
				craft.bufPrism3D(buffer, Vector3.ZERO, colRad * 1.16, colRad * 1.16, 0.075, 10, archGold)
				var stoneNode: MeshInstance3D = mounted(floorRoot, "ReturnDrum_%d" % j, Vector3(missingBayX, 0.0, -colOffZ), lit)
				rubble.append({"node": stoneNode, "target": Vector3(missingBayX, 0.0, -colOffZ), "floorIdx": j})

		# AD modern rooftop skylight penthouse + glowing cyan architectural parapet + offset twin mast
		block(Vector3(0.0, 0.09, 0.0), Vector3(bw * 0.96, 0.14, bl * 0.96), archSea)
		block(Vector3(0.0, 0.19, 0.0), Vector3(bw * 0.56, 0.14, bl * 0.54), archBlue)
		block(Vector3(0.0, 0.27, 0.0), Vector3(bw * 0.48, 0.045, bl * 0.46), archSky)
		block(Vector3(0.0, 0.18, -bl * 0.44), Vector3(bw * 0.92, 0.05, 0.08), archSky)
		block(Vector3(-bw * 0.44, 0.18, 0.0), Vector3(0.08, 0.05, bl * 0.92), archSky)
		var roofDeck: MeshInstance3D = mounted(shaft, "ModernRoof_%d" % idx, Vector3.UP * totalH, lit)

		var antH: float = 0.54 if kind == "tower" else 0.30
		var ringRad: float = bw * 0.22
		craft.bufRing3D(buffer, Vector3(0.0, 0.18, 0.0), ringRad, 0.042, 16, archSky, false, 0.0, TAU)
		block(Vector3(ringRad * 0.65, antH * 0.50, -0.06), Vector3(0.06, antH, 0.06), archStone)
		block(Vector3(-ringRad * 0.55, antH * 0.36, 0.08), Vector3(0.055, antH * 0.72, 0.055), archGold)
		block(Vector3(ringRad * 0.65, antH + 0.04, -0.06), Vector3(0.11, 0.08, 0.11), archGold)
		var antennaNode: MeshInstance3D = mounted(shaft, "RoofAntenna_%d" % idx, Vector3.UP * (totalH + 0.16), lit)

		# BC Carved Classical Architrave + Terracotta Frieze + Golden Cornice
		var capW: float = bw * 1.14
		var capL: float = bl * 1.12
		block(Vector3(0.0, 0.04, 0.0), Vector3(capW, 0.22, capL), archStone)
		block(Vector3(0.0, 0.11, -capL * 0.505), Vector3(capW * 0.94, 0.08, 0.03), archTerra)
		block(Vector3(-capW * 0.505, 0.11, 0.0), Vector3(0.03, 0.08, capL * 0.94), archTerra)
		block(Vector3(0.0, 0.18, 0.0), Vector3(capW * 1.04, 0.075, capL * 1.04), archGold)
		for sx: int in [-1, 1]:
			for sz: int in [-1, 0, 1]:
				block(Vector3(float(sx) * colOffX, -0.10, float(sz) * colOffZ), Vector3(colRad * 2.55, 0.11, colRad * 2.55), archPaper)
		var architrave: MeshInstance3D = mounted(shaft, "Architrave_%d" % idx, Vector3.UP * totalH, lit)

		# BC Triangular Classical Greek Pediment facing camera (-Z) and forward (+Z) with golden raking cornices
		var pedHalfW: float = capW * 0.54
		var pedHalfL: float = capL * 0.52
		var pedBaseY: float = 0.22
		var pedPeakY: float = 0.22 + (0.86 if kind == "tower" else (0.58 if floors >= 3 else 0.46))
		var triPoly: PackedVector2Array = PackedVector2Array([
			Vector2(-pedHalfW, pedBaseY),
			Vector2( pedHalfW, pedBaseY),
			Vector2(0.0, pedPeakY),
		])
		craft.bufFlatPoly(buffer, triPoly, 0.12, archPaper, Basis(Vector3.UP, PI), Vector3(0.0, 0.0, -pedHalfL + 0.06))
		craft.bufFlatPoly(buffer, triPoly, 0.12, archPaper, Basis.IDENTITY, Vector3(0.0, 0.0, pedHalfL - 0.06))
		var pL0: Vector3 = Vector3(-pedHalfW, pedBaseY, -pedHalfL)
		var pR0: Vector3 = Vector3( pedHalfW, pedBaseY, -pedHalfL)
		var pT0: Vector3 = Vector3(0.0, pedPeakY, -pedHalfL)
		var pL1: Vector3 = Vector3(-pedHalfW, pedBaseY,  pedHalfL)
		var pR1: Vector3 = Vector3( pedHalfW, pedBaseY,  pedHalfL)
		var pT1: Vector3 = Vector3(0.0, pedPeakY,  pedHalfL)
		craft.bufQuad(buffer, pL0, pT0, pT1, pL1, Vector3(-0.5, 0.86, 0.0), archPaper, archStone)
		craft.bufQuad(buffer, pT0, pR0, pR1, pT1, Vector3( 0.5, 0.86, 0.0), archPaper, archStone)
		for szf: float in [-pedHalfL, pedHalfL]:
			beam(Vector3(-pedHalfW, pedBaseY, szf), Vector3(0.0, pedPeakY, szf), 0.10, archGold)
			beam(Vector3( pedHalfW, pedBaseY, szf), Vector3(0.0, pedPeakY, szf), 0.10, archGold)
		beam(pT0, pT1, 0.095, archGold)
		var pediment: MeshInstance3D = mounted(shaft, "Pediment_%d" % idx, Vector3.UP * totalH, lit)

		eraBuildings.append({
			"kind": kind,
			"index": idx,
			"side": side,
			"shaft": shaft,
			"totalH": totalH,
			"rise": sp["rise"],
			"morph": sp["morph"],
			"waveRing": waveRing,
			"spine": spine,
			"walls": walls,
			"bands": bands,
			"columns": columns,
			"rubble": rubble,
			"roofDeck": roofDeck,
			"antenna": antennaNode,
			"architrave": architrave,
			"pediment": pediment,
			"riseState": -1,
			"morphState": -1,
			"antState": -1,
		})

func updateEraArchitecture(time: float) -> void:
	if eraBuildings.is_empty():
		return
	var tMin: float = minf(previous, time)
	var tMax: float = maxf(previous, time)
	var inRange: bool = previous < -99.0 or (tMax >= 48.0 and tMin <= 60.0)
	if not inRange:
		return
	if previous > -99.0 and time == previous:
		return
	for b: Dictionary in eraBuildings:
		var kind: String = str(b["kind"])
		var isObelisk: bool = (kind == "obelisk")
		var idx: int = int(b["index"])
		var side: int = int(b["side"])
		var shaft: Node3D = b["shaft"] as Node3D
		var totalH: float = float(b["totalH"])
		var riseWin: Vector2 = b["rise"] as Vector2
		var morphWin: Vector2 = b["morph"] as Vector2

		var riseU: float = smoothstep(riseWin.x, riseWin.y, time)
		var mSpan: float = maxf(0.1, morphWin.y - morphWin.x)
		var mU: float = clampf((time - morphWin.x) / mSpan, 0.0, 1.0)
		var targetRiseState: int = 0 if riseU <= 0.0 else (2 if riseU >= 1.0 else 1)
		var targetMorphState: int = 0 if mU <= 0.0 else (2 if mU >= 1.0 else 1)
		var prevRiseState: int = int(b["riseState"])
		var prevMorphState: int = int(b["morphState"])
		var needMorph: bool = (targetMorphState == 1) or (prevMorphState != targetMorphState)
		var needShaft: bool = (targetRiseState == 1) or (targetMorphState == 1) or (prevRiseState != targetRiseState) or (prevMorphState != targetMorphState)
		var change: float = smoothstep(0.14, 0.78, mU) if (needShaft or needMorph) else 0.0

		if needShaft:
			var riseBounce: float = 1.0 + 0.045 * sin(PI * clampf((riseU - 0.65) / 0.35, 0.0, 1.0))
			if isObelisk:
				var heightFactor: float = lerpf(0.04, 1.0, riseU) * riseBounce * lerpf(1.0, 0.94, change)
				var xzOb: float = lerpf(0.65, 1.0, riseU)
				shaft.scale = Vector3(xzOb, heightFactor, xzOb)
			else:
				var compY: float = 0.80 if kind == "tower" else 0.88
				var xzTw: float = lerpf(0.72, 1.0, riseU)
				shaft.scale = Vector3(xzTw, lerpf(0.03, 1.0, riseU) * riseBounce * lerpf(1.0, compY, change), xzTw)

		if needMorph:
			var waveRing: MeshInstance3D = b["waveRing"] as MeshInstance3D
			var ringU: float = clampf(mU / 0.74, 0.0, 1.0)
			var ringAlpha: float = sin(PI * ringU)
			var wantWave: bool = riseU > 0.85 and mU > 0.008 and mU < 0.74
			if waveRing.visible != wantWave:
				waveRing.visible = wantWave
			if wantWave:
				waveRing.position.y = lerpf(totalH + 0.25, 0.14, smoothstep(0.0, 1.0, ringU))
				var rPulse: float = 0.92 + 0.34 * ringAlpha
				waveRing.scale = Vector3(rPulse, 0.65 + 1.45 * ringAlpha, rPulse)
				waveRing.rotation.y = -ringU * TAU * 0.85

			if isObelisk:
				var gPanels: Array = b["glassPanels"] as Array
				var decks: Array = b["decks"] as Array
				var tiers: Array = b["obeliskTiers"] as Array
				var nF: int = gPanels.size()
				for j: int in range(nF):
					var topFirst: float = float(nF - 1 - j) / float(nF)
					var peel: float = smoothstep(0.04 + topFirst * 0.24, 0.44 + topFirst * 0.24, mU)
					var gNode: Node3D = gPanels[j] as Node3D
					var gVis: bool = peel < 0.99
					if gNode.visible != gVis:
						gNode.visible = gVis
					if gVis:
						gNode.position.y = peel * 0.82
						gNode.rotation.y = float(side) * peel * 0.55
						var gs: float = maxf(0.001, 1.0 - peel)
						gNode.scale = Vector3(gs, gs, gs)
					var dNode: Node3D = decks[j] as Node3D
					var deckRetract: float = smoothstep(0.08 + topFirst * 0.22, 0.46 + topFirst * 0.22, mU)
					var dVis: bool = deckRetract < 0.98
					if dNode.visible != dVis:
						dNode.visible = dVis
					if dVis:
						dNode.rotation.y = -float(side) * deckRetract * 1.15
						var ds: float = maxf(0.001, 1.0 - deckRetract)
						dNode.scale = Vector3(ds, 1.0, ds)
					var lockU: float = smoothstep(0.10 + float(j) * 0.08, 0.54 + float(j) * 0.07, mU)
					var tNode: Node3D = tiers[j] as Node3D
					var tVis: bool = lockU > 0.01
					if tNode.visible != tVis:
						tNode.visible = tVis
					if tVis:
						var tXZ: float = lerpf(0.76, 1.0, lockU)
						tNode.scale = Vector3(tXZ, maxf(0.02, lockU), tXZ)
						tNode.rotation.y = (1.0 - lockU) * PI * 0.5 * float(side)
				var flankNode: Node3D = (b["colPairs"] as Array)[0] as Node3D
				var flankU: float = smoothstep(0.24, 0.72, mU)
				var flVis: bool = flankU > 0.01
				if flankNode.visible != flVis:
					flankNode.visible = flVis
				flankNode.scale = Vector3(1.0, maxf(0.02, flankU), 1.0)
				var pyr: Node3D = b["pyramidion"] as Node3D
				var pyrU: float = smoothstep(0.36, 0.88, mU)
				var pyrVis: bool = pyrU > 0.01
				if pyr.visible != pyrVis:
					pyr.visible = pyrVis
				if pyrVis:
					pyr.position.y = totalH + (1.0 - pyrU) * 1.15
					pyr.rotation.y = (1.0 - pyrU) * PI * 0.75
					pyr.scale = Vector3.ONE * lerpf(0.32, 1.0, pyrU)
			else:
				var spine: Node3D = b["spine"] as Node3D
				var spXZ: float = lerpf(1.0, 0.36, change)
				spine.scale = Vector3(spXZ, 1.0, spXZ)

				var walls: Array = b["walls"] as Array
				var bands: Array = b["bands"] as Array
				var columns: Array = b["columns"] as Array
				var nFloors: int = walls.size()
				for j: int in range(nFloors):
					var topOrder: float = float(nFloors - 1 - j) / float(nFloors)
					var curtain: float = smoothstep(0.02 + topOrder * 0.24, 0.42 + topOrder * 0.24, mU)
					var colGrow: float = smoothstep(0.16 + (1.0 - topOrder) * 0.14, 0.62 + (1.0 - topOrder) * 0.14, mU)
					var wall: Node3D = walls[j] as Node3D
					var wVis: bool = curtain < 0.99
					if wall.visible != wVis:
						wall.visible = wVis
					if wVis:
						var ws: float = maxf(0.001, 1.0 - curtain)
						wall.scale = Vector3(ws, ws, ws)
						wall.position.y = curtain * 0.84
						wall.rotation.y = float(side) * curtain * 0.34 * (1.0 if j % 2 == 0 else -1.0)
					var band: Node3D = bands[j] as Node3D
					var bVis: bool = colGrow < 0.95
					if band.visible != bVis:
						band.visible = bVis
					if bVis:
						var bs: float = maxf(0.02, 1.0 - 0.96 * colGrow)
						band.scale = Vector3(bs, 1.0, bs)
					var col: Node3D = columns[j] as Node3D
					var cVis: bool = colGrow > 0.015
					if col.visible != cVis:
						col.visible = cVis
					if cVis:
						col.scale = Vector3(1.0, maxf(0.03, colGrow), 1.0)
						col.rotation.y = (1.0 - colGrow) * 0.38 * float(side)

				# Flying Returning Stone Drums arcing inward from the building's OUTER side (zero intrusion into road lane!)
				var rubbleList: Array = b["rubble"] as Array
				for rIdx: int in range(rubbleList.size()):
					var rd: Dictionary = rubbleList[rIdx] as Dictionary
					var sNode: Node3D = rd["node"] as Node3D
					var targetPos: Vector3 = rd["target"] as Vector3
					var flyU: float = smoothstep(0.12 + 0.07 * float(rIdx), 0.74 + 0.06 * float(rIdx), mU)
					var sVis: bool = flyU > 0.01
					if sNode.visible != sVis:
						sNode.visible = sVis
					if sVis:
						var rem: float = 1.0 - flyU
						var arcLift: float = sin(PI * flyU) * 0.88
						var startOff: Vector3 = Vector3(float(side) * (1.28 + 0.32 * float(rIdx)), -1.45 - 0.65 * float(rIdx), -1.05)
						sNode.position = targetPos + startOff * rem + Vector3.UP * arcLift
						sNode.rotation = Vector3(rem * 1.35, 0.0, float(side) * rem * (2.55 + 0.95 * float(rIdx)))

				var roofDeck: Node3D = b["roofDeck"] as Node3D
				var roofOut: float = smoothstep(0.04, 0.38, mU)
				var rdVis: bool = roofOut < 0.98
				if roofDeck.visible != rdVis:
					roofDeck.visible = rdVis
				if rdVis:
					var rds: float = maxf(0.02, 1.0 - roofOut)
					roofDeck.scale = Vector3(rds, rds, rds)

				var architrave: Node3D = b["architrave"] as Node3D
				var archU: float = smoothstep(0.42, 0.78, mU)
				var arVis: bool = archU > 0.02
				if architrave.visible != arVis:
					architrave.visible = arVis
				if arVis:
					var asXZ: float = lerpf(0.84, 1.04, archU)
					architrave.scale = Vector3(asXZ, lerpf(0.15, 1.0, archU), asXZ)

				var pediment: Node3D = b["pediment"] as Node3D
				var pedU: float = smoothstep(0.54, 0.98, mU)
				var pVis: bool = pedU > 0.01
				if pediment.visible != pVis:
					pediment.visible = pVis
				if pVis:
					var pedBounce: float = 1.0 + 0.075 * sin(PI * clampf((pedU - 0.68) / 0.32, 0.0, 1.0))
					var pXZ: float = lerpf(0.86, 1.0, pedU)
					pediment.scale = Vector3(pXZ, maxf(0.001, pedU * pedBounce), pXZ)

		# Rotating AD rooftop antenna (only live-rotating part while AD building stands)
		var ant: Node3D = b["antenna"] as Node3D
		var antOut: float = 0.0 if targetMorphState == 0 else (1.0 if targetMorphState == 2 else smoothstep(0.0, 0.28 if isObelisk else 0.30, mU))
		var antVis: bool = antOut < 0.98 and riseU > (0.35 if isObelisk else 0.30)
		var prevAntState: int = int(b["antState"])
		if not antVis:
			if prevAntState != 0:
				ant.visible = false
				b["antState"] = 0
		elif targetMorphState == 0:
			if prevAntState != 2:
				ant.visible = true
				ant.position.y = totalH if isObelisk else totalH + 0.16
				ant.scale = Vector3.ONE
				b["antState"] = 2
			ant.rotation.y = (time * 2.6 + float(idx)) if isObelisk else (time * (2.2 + 0.35 * float(idx)))
		else:
			if prevAntState != 1:
				ant.visible = true
				b["antState"] = 1
			if isObelisk:
				ant.position.y = totalH - antOut * 0.55
				ant.rotation.y = time * 2.6 + float(idx) - antOut * 3.8
			else:
				ant.position.y = totalH + 0.16 - antOut * 0.52
				ant.rotation.y = time * (2.2 + 0.35 * float(idx)) - antOut * 3.9
			ant.scale = Vector3.ONE * maxf(0.01, 1.0 - antOut)

		b["riseState"] = targetRiseState
		b["morphState"] = targetMorphState

func resonance(level: Node3D) -> void:
	keyHeight = middle(61.0).y
	for t: float in level.turns:
		if t < 60.63 or t > 63.12:
			continue
		var playerPoint: Vector3 = VIEW.transposed() * Vector3(level.routePosition(t))
		var side: int = 1 if playerPoint.x > middle(t).x else -1
		var p: Vector3 = edge(t, side, 0.12)
		block(p + Vector3(1.24 * side, -0.32, 0), Vector3(2.82, 0.42, 3.9), INK)
		block(p + Vector3(2.63 * side, -0.005, 0), Vector3(0.13, 0.18, 3.91), GOLD)
		finish("Resonator")
		for i: int in [-1, 0, 1]:
			block(Vector3(1.22 * side, 0.09, i * 1.24), Vector3(2.42, 0.25, 1.18), PEARL)
			if i != 0:
				block(Vector3(1.87 * side, 0.31, i * 0.62), Vector3(1.16, 0.18, 0.4), INK)
		block(Vector3(0.14 * side, 0.24, 0), Vector3(0.13, 0.06, 3.6), AQUA)
		notes.append(t)
		keys.append(finish("Ivory", p))
	_keyAtRest = PackedByteArray()
	_keyAtRest.resize(keys.size())
	_keyAtRest.fill(0)
	for side: int in [-1, 1]:
		for i: int in range(2):
			var p: Vector3 = edge(65.68, side, 1.2)
			var r: float = 1.14 + i * 0.80
			ring(p - Vector3.UP * 0.2, r, 0.08, GOLD if i == 0 else AQUA)
		finish("Waves")
	var p: Vector3 = middle(69.47)
	_enterBaseY = p.y
	_enterState = -1
	enter = MeshInstance3D.new()
	enter.name = "Return"
	enter.position = p + Vector3.UP * 0.008
	enter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	enter.visible = false
	add_child(enter)
	keyCap = MeshInstance3D.new()
	keyCap.name = "EnterStem"
	keyCap.position = p - Vector3.UP * 0.04
	keyCap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	keyCap.visible = false
	add_child(keyCap)
	for side: int in [-1,1]:
		var frame: Vector3 = edge(69.97,side,0.34)
		beam(Vector3.ZERO,Vector3.UP*3.44,0.18,Color("f34255"))
		var hinge: MeshInstance3D = finish("GlassHinge",frame)
		grow(hinge,69.48,70.08,Vector3.ONE)

func garden() -> void:
	var p: Vector3 = edge(76.32, 1, 1.81)
	var tilt: Basis = Basis(Vector3.BACK, -0.39)
	var crown: Vector3 = p + Vector3(1.17, 2.68, 0)
	fruit(p + Vector3(0.33, 0.96, 0), Vector3(1.56, 2.13, 1.56), Color("624584"), tilt)
	fruit(p + Vector3(0.86, 2.15, 0), Vector3(0.98, 1.75, 1.0), Color("865888"), tilt)
	beam(crown, crown + Vector3(0.86, 1.8, 0), 0.28, LEAF)
	finish("Aubergine")
	for i: int in range(5):
		var pose: Basis = Basis(Vector3.UP, i * TAU / 5.0)
		fruit(crown + pose * Vector3(0.69, 0.35, 0), Vector3(0.96, 0.19, 0.43), MOSS if i % 2 == 0 else LEAF, pose * Basis(Vector3.BACK, -0.3))
	finish("Calyx")
	for side: int in [-1,1]:
		var leafStartT: float = 75.50 if side > 0 else 75.46
		var leafStepT: float = 0.145 if side > 0 else 0.105
		var leafSpanT: float = 0.21 if side > 0 else 0.18
		var leafFwdSweep: float = 1.25 if side > 0 else -0.45
		for j: int in range(5):
			var tB: float = leafStartT + float(j) * leafStepT
			var tA: float = tB + leafSpanT
			var pB: Vector3 = edge(tB, side, -0.24)
			var pA: Vector3 = edge(tA, side, -0.24)
			var edgeVec: Vector3 = pA - pB
			var edgeLen: float = maxf(edgeVec.length(), 0.25)
			var dirZ: Vector3 = edgeVec / edgeLen
			var dirX: Vector3 = Vector3.UP.cross(dirZ).normalized()
			var leafBasis: Basis = Basis(dirX, Vector3.UP, dirZ)
			var pivot: Vector3 = (pB + pA) * 0.5 + Vector3(0.0, -0.14, 0.0)
			var halfZ: float = edgeLen * 0.54
			var tuckX: float = -float(side) * 0.42
			var reach: float = (2.55 + 1.20 * sin(PI * float(j) / 4.0)) if side > 0 else (2.25 + 0.90 * sin(PI * float(j) / 4.0))
			var rootBack: Vector3 = Vector3(tuckX, 0.0, -halfZ)
			var rootFront: Vector3 = Vector3(tuckX, 0.0, halfZ)
			var tip: Vector3 = Vector3(float(side) * reach, 0.72 if side > 0 else 0.62, leafFwdSweep)
			craft.bufQuad(buffer, rootBack, rootFront, tip + Vector3.BACK * 0.58, tip - Vector3.BACK * 0.52, Vector3.UP, LEAF, MOSS)
			beam(Vector3(0.0, 0.03, 0.0), tip + Vector3(0.0, 0.03, 0.0), 0.084, Color("ceeb82"))
			var leafTag: String = "L" if side > 0 else "R"
			var petal: MeshInstance3D = finish("LeafFan_%s_%d" % [leafTag, j], pivot)
			petal.basis = leafBasis
			interval(75.49, 76.26, func(u: float) -> void:
				var hingeAng: float = float(side) * (-0.32 * sin(TAU * u) * (1.0 - u) + 0.43 * smoothstep(0.25, 1.0, u))
				petal.basis = leafBasis * Basis(Vector3.BACK, hingeAng)
			)
		var curbStartT: float = 75.78 if side > 0 else 75.72
		var curbEndT: float = 76.26 if side > 0 else 76.16
		var curbInA: float = 0.54 if side > 0 else 0.60
		var curbInB: float = 1.05 if side > 0 else 0.60
		var curbStart: Vector3 = edge(curbStartT, side, -curbInA)
		var curbEnd: Vector3 = edge(curbEndT, side, -curbInB)
		var curbVec: Vector3 = curbEnd - curbStart
		var curbLen: float = maxf(curbVec.length(), 1.0)
		var curbZ: Vector3 = curbVec / curbLen
		var curbX: Vector3 = Vector3.UP.cross(curbZ).normalized()
		var curbBasis: Basis = Basis(curbX, Vector3.UP, curbZ)
		var curbMid: Vector3 = (curbStart + curbEnd) * 0.5
		var branch: StaticBody3D = clampBase(75.92, side, curbLen, 0.94, 0.53, LEAF, MOSS)
		branch.transform = Transform3D(VIEW * curbBasis, VIEW * curbMid)
		var ribStep: float = curbLen * 0.35
		var rodHalf: float = curbLen * 0.18
		for j: int in range(3):
			var o: Vector3 = Vector3(float(side) * 0.28, 0.53, float(j - 1) * ribStep)
			craft.bufRing3D(buffer, o - Vector3.RIGHT * float(side) * 0.62, 0.64, 0.11, 14, MOSS, true, 0.0 if side > 0 else 1.51, 1.52 if side > 0 else PI)
			for q: int in range(3):
				var a: float = float(q) * 0.52
				var off: Vector3 = Vector3(float(side) * 0.80 * (cos(a) - 1.0), 0.80 * sin(a), 0.0)
				beam(o + off - Vector3.BACK * rodHalf, o + off + Vector3.BACK * rodHalf, 0.08, PEARL if q == 2 else LEAF)
		mounted(branch, "Xylem", Vector3.ZERO)
		block(Vector3.ZERO, Vector3(0.28, 0.24, curbLen - 0.14), AQUA)
		var flow: MeshInstance3D = mounted(branch, "Midrib", Vector3.UP * 0.63, lit)
		grow(flow, 75.56, 75.91, Vector3.BACK)
		for j: int in range(3):
			var t: float = 75.56 + float(j) * 0.27
			var p0: Vector3 = edge(t, side, -0.26)
			var p1: Vector3 = edge(t + 0.14, side, -0.26)
			beam(p0, p1, 0.20, LEAF)
			beam(p0 + Vector3.UP * 0.02, edge(t + 0.08, side, 0.68) + Vector3.UP * 0.24, 0.14, MOSS)
		finish("Veins")
	for i: int in range(4):
		var side: int = -1 if i%2==0 else 1
		var radius: float = 0.84 if i==2 else 0.57
		var nutrientTime: float = 75.64 if i == 0 else (77.35 if i == 3 else (75.97 + i * 0.54))
		p = post(nutrientTime,side,1.79,radius,0.86)
		barrel(Vector3.ZERO, radius * 1.15, 0.035, Color("0a101d"))
		fruit(Vector3.UP*0.42,Vector3(radius,0.48,radius),GOLD)
		fruit(Vector3.UP*0.82,Vector3(0.18,0.10,0.34),LEAF,Basis(Vector3.UP,i))
		var stop: MeshInstance3D = finish("Nutrients",p)
		interval(74.72+i*0.54,75.32+i*0.54,func(u: float) -> void:
			stop.scale = Vector3.ONE*lerpf(0.41,1.0,u)
		)
		for k: int in range(4):
			fruit(Vector3(0.17*sin(k*3.72),0,k*0.47),Vector3.ONE*(0.13+0.03*k),Color("fff189"))
		var grains: MeshInstance3D = finish("Sap",p,true)
		var end: Vector3 = p
		var from: Vector3 = edge(maxf(75.54,75.06+i*0.5),side)
		interval(74.63+i*0.54,75.32+i*0.54,func(u: float) -> void:
			grains.position = from.lerp(end,u)+Vector3.UP*(0.47+0.89*sin(PI*u))
			grains.visible = u>0.005 and u<0.997
		)
	var plateCenter: Vector3 = middle(77.98)
	for side: int in [-1,1]:
		var angle: float = PI if side<0 else 0.0
		for j: int in range(2):
			craft.bufRing3D(buffer,Vector3.ZERO,5.48+0.33*j,0.32 if j==0 else 0.16,18,PEARL if j==0 else GOLD,false,angle-0.56,angle+0.56)
	var plate: MeshInstance3D = finish("PlateNotch",plateCenter+Vector3.UP*0.074)
	interval(76.74,77.60,func(u: float) -> void: plate.rotation.y = -0.91*(1.0-u))
	for j: int in range(3):
		fruit(Vector3.ZERO,Vector3.ONE*0.18,GOLD)
		var loose: MeshInstance3D = finish("FallingPip",plateCenter)
		interval(77.03+j*0.082,77.66+j*0.077,func(u: float) -> void:
			loose.position = plateCenter+Vector3(4.55+0.42*j,0.17+1.43*(1.0-u)+0.6*sin(PI*u),u*3.45-4.54)
			loose.visible = u>0.005
		)
	tomato()
	catAndFeathers()

func tomato() -> void:
	for side: int in [-1,1]:
		var t: float = 78.48 if side>0 else 79.34
		var center: Vector3 = middle(t)+Vector3.RIGHT*(1.28 if side>0 else -3.14)
		var phase: float = 0.0 if side>0 else PI
		var start: float = 76.46 if side>0 else 76.78
		for k: int in range(16):
			var a: float = phase-1.11+k*0.136
			var b: float = a+0.139
			var va: Vector3 = Vector3(cos(a),0,sin(a))
			var vb: Vector3 = Vector3(cos(b),0,sin(b))
			var p: Vector3 = va*5.97
			var q: Vector3 = vb*5.97
			craft.bufQuad(buffer,p,q,q-Vector3.UP*0.78,p-Vector3.UP*0.78,va,Color("c73831"),Color("e54d34"))
			craft.bufQuad(buffer,p,q,4.7*vb,4.7*va,Vector3.UP,Color("f56331"),Color("ff9672"))
		var shell: MeshInstance3D = finish("Rind",center+Vector3.UP*0.06)
		slide(shell,start,start+0.92,Vector3(4.2*side,0.77,0.51))
		var centerCap: Vector3 = center+Vector3.RIGHT*side*4.49
		for i: int in range(5):
			var turn: float = TAU/5.0*i
			fruit(Vector3(cos(turn)*0.57,0.13,sin(turn)*0.57),Vector3(0.31,0.11,0.72),MOSS,Basis(Vector3.UP,-turn+PI*0.5))
		fruit(Vector3.DOWN*0.91,Vector3(2.45,1.21,2.45),Color("dc4528"))
		var cover: MeshInstance3D = finish("Peel",centerCap)
		var cutting: float = 76.63 if side>0 else 77.07
		interval(cutting,79.36 if side<0 else 78.48,func(progress: float) -> void:
			var split: float = smoothstep(0.0,0.46,progress)
			var u: float = smoothstep(0.65 if side<0 else 0.48,1.0,progress)
			cover.position = center.lerp(centerCap,split)+Vector3(side*(1.83*u-0.71*split),2.15-0.88*split-0.42*u-2.06*u*u,0)
			cover.rotation.z = side*(0.22*sin(PI*split)-u*1.57)
			cover.scale=Vector3.ONE*lerpf(2.31,1.0,split)*maxf(0.01,1.0-smoothstep(0.76,1.0,u))
			cover.visible=u<0.99
		)
		# Real lethal tomato-core pylon (>=0.94m tall + dark contact shadow); pure decorative Pulp pushed outside walkway rim.
		var p: Vector3 = post(t,side,2.46,0.82,0.94)
		barrel(Vector3.ZERO, 0.96, 0.04, Color("0a101d"), 16)
		barrel(Vector3.UP*0.04, 0.82, 0.72, Color("c4362a"), 16)
		ring(Vector3.UP*0.76, 0.78, 0.16, Color("ffbe5c"))
		barrel(Vector3.UP*0.76, 0.68, 0.14, Color("df4e34"), 16)
		var pocket: MeshInstance3D = finish("SeedPocket",p)
		slide(pocket,start,start+0.91,Vector3(side*4.2,0.77,0.51))
		for n: int in range(4):
			var theta: float = TAU/4*n
			fruit(Vector3(cos(theta)*0.40,0,sin(theta)*0.40),Vector3(0.16,0.08,0.26),Color("fff1b4"),Basis(Vector3.UP,theta))
		var seeds: MeshInstance3D = mounted(pocket,"Seeds",Vector3.UP*0.92)
		interval(t-0.29,t+0.45,func(u: float) -> void: seeds.position.y = 0.92+0.42*absf(sin(TAU*u))*(1.0-u))
		for i: int in range(2):
			var theta: float = phase-0.64+i*1.34
			var flesh: Vector3 = center+Vector3(cos(theta),0.06,sin(theta))*6.45
			fruit(Vector3.ZERO,Vector3(0.84,0.08,1.10),Color("ee6130"))
			for k: int in range(6):
				var ang: float = TAU*k/6
				fruit(Vector3(cos(ang)*0.38,0.06,sin(ang)*0.72),Vector3(0.14,0.055,0.22),Color("ffd792"),Basis(Vector3.UP,ang))
			var pod: MeshInstance3D = finish("Pulp",flesh)
			slide(pod,start,start+0.91,Vector3(4.2*side,0.74,0.52))
		var peel: Vector3 = edge(79.72,side,0.52)
		block(Vector3.ZERO,Vector3(1.16,0.47,2.23),CLAY)
		var shred: MeshInstance3D = finish("LooseRind",peel)
		interval(79.46,80.81,func(u: float) -> void:
			shred.position=peel+Vector3(1.52*side,-5.36*u,2.71)*u
			shred.rotation.x=u*2.65
		)
	for side: int in [-1,1]:
		clampBase(81.37,side,3.52,1.33,0.74,Color("43777b"),AQUA)
		for i: int in range(3):
			var center: Vector3 = edge(81.23+0.16*i,side,0.66+1.3*(i%2))
			var pose: Basis = Basis(Vector3.BACK,side*0.47)
			ring(Vector3.ZERO,1.2,0.092,AQUA,pose)
			var cell: MeshInstance3D = finish("CellMembrane",center+Vector3.UP*0.23)
			fruit(Vector3.ZERO,Vector3.ONE*1.28,AQUA)
			mounted(cell,"CellGlass",Vector3.ZERO,frosted)
			fruit(Vector3.ZERO,Vector3(0.62,0.62,0.62),MOSS if side==1 else CLAY)
			mounted(cell,"Nucleus",Vector3.ZERO)
			var source: Vector3 = edge(79.72,side,-0.35)+Vector3.UP*0.23
			var onset: float = 79.53+i*0.12
			interval(onset,80.75+i*0.08,func(u: float) -> void:
				cell.position = source.lerp(center+Vector3.UP*0.23,u)
				cell.scale = Vector3.ONE*lerpf(0.18,1.0,u)
			)
			var patch: Vector3 = onRoute(81.21+0.21*i)+Vector3(side*(2.47+0.38*i),0.008,0)
			for k: int in range(5):
				var dot: Vector3 = Vector3(sin(11.7*k)*0.73,0,cos(11.7*k)*0.54)
				barrel(dot,0.53,0.008,Color("241e2b"),9)
			var bruise: MeshInstance3D = finish("Oxide",patch)
			interval(80.05+i*0.051,81.27+i*0.18,func(u: float) -> void:
				var radius: float = smoothstep(0,0.24,u)*(1.0-smoothstep(0.61,1.0,u))
				bruise.visible=radius>0.02
				bruise.scale=Vector3.ONE*maxf(radius,0.01)
			)
			barrel(Vector3.ZERO,0.78,0.014,Color("61d8ac"),10)
			ring(Vector3.UP*0.024,0.71,0.067,PEARL)
			var heal: MeshInstance3D = finish("Restore",patch)
			grow(heal,81.02+i*0.16,81.31+i*0.16,Vector3.ONE)

func catAndFeathers() -> void:
	var p: Vector3 = edge(83.89, 1, 2.15)
	var fur: Color = Color("d4905f")
	var spoolTimes: PackedFloat32Array = PackedFloat32Array([83.18, 84.30, 85.00, 85.74])
	for i: int in range(4):
		var spool: Vector3 = post(spoolTimes[i], 1 if i % 2 == 0 else -1, 2.74, 0.61, 0.93)
		barrel(spool, 0.72, 0.032, Color("0a101d"))
		barrel(spool, 0.61, 0.12, GOLD)
		barrel(spool + Vector3.UP * 0.12, 0.52, 0.71, WOOL if i < 2 else LEAF)
		barrel(spool + Vector3.UP * 0.83, 0.61, 0.10, GOLD)
		barrel(spool + Vector3.UP * 0.93, 0.19, 0.015, DUSK)
		finish("Spool")
	var head: Vector3 = p + Vector3(3.35, -0.75, -1.0)
	fruit(head - Vector3.UP * 1.58, Vector3(3.65, 0.93, 3.55), LEAF)
	fruit(head, Vector3(2.66, 2.15, 2.41), fur)
	finish("Ginger")
	for side: int in [-1, 1]:
		var ear: Vector3 = head + Vector3(1.44 * side, 1.2, -0.49)
		craft.bufPrism3D(buffer, ear, 1.15, 0.07, 1.91, 5, fur)
		craft.bufPrism3D(buffer, ear - Vector3.BACK * 0.49, 0.73, 0.04, 1.51, 5, WOOL)
		var eye: Vector3 = head + Vector3(1.02 * side, 1.02, -1.77)
		beam(eye - Vector3(0.44, -0.14, 0.01), eye, 0.12, INK)
		beam(eye + Vector3(0.44, 0.14, 0.01), eye, 0.12, INK)
		fruit(head + Vector3(0.5 * side, 0.21, -2.09), Vector3(0.66, 0.47, 0.48), PEARL)
		for i: int in [-1, 1]:
			beam(head + Vector3(side * 0.77, 0.31, -2.37), head + Vector3(side * 3.13, i * 0.44, -1.82), 0.053, DUSK)
		finish("Whiskers")
	fruit(head + Vector3(0, 0.51, -2.4), Vector3(0.27, 0.19, 0.26), DUSK)
	finish("Nose")
	fruit(Vector3(1.85, -0.65, 0.0), Vector3(2.45, 1.05, 1.42), fur)
	fruit(Vector3.ZERO, Vector3(1.66, 1.04, 1.73), PEARL)
	for i: int in [-1, 0, 1]:
		var toe: Vector3 = Vector3(-(1.33 - absf(i) * 0.36), 0.09, 1.03 * i)
		fruit(toe, Vector3(0.83, 0.82, 0.71), PEARL)
		fruit(toe + Vector3(-0.18, 0.73, 0), Vector3(0.43, 0.14, 0.34), Color("e7958a"))
	fruit(Vector3(0.17, 0.96, 0), Vector3(0.77, 0.19, 0.8), Color("df8e85"))
	paw = finish("Tabby", p)
	paw.rotation.z = 0.12
	p = edge(84.01, 1, 1.05)
	fruit(Vector3.ZERO, Vector3.ONE * 1.48, WOOL)
	for i: int in range(6):
		var pose: Basis = Basis(Vector3.BACK, i * 0.51) * Basis(Vector3.RIGHT, 0.73)
		ring(Vector3.ZERO, 1.49, 0.106, Color("f69278") if i % 2 == 0 else Color("ea6858"), pose)
	yarn = finish("YarnBall", p + Vector3.UP * 1.04)
	var ballStart: Vector3 = yarn.position
	var pawStart: Vector3 = paw.position
	interval(82.35,84.95,func(u: float) -> void:
		var press: float = smoothstep(0.15,0.35,u)
		var flick: float = sin(PI*smoothstep(0.53,0.93,u))
		paw.position = pawStart+Vector3(-0.61*flick,0.77*(1.0-press)+0.35*flick,flick*2.06)
		paw.rotation.z = 0.12-flick*0.31
	)
	interval(84.04,85.34,func(u: float) -> void:
		yarn.position = ballStart+Vector3(-1.23*u,0.52*sin(PI*u),3.73*u)
		yarn.rotation.z = u*3.56
		yarn.scale=Vector3.ONE*(1.0-0.25*u)
	)
	for k: int in range(2):
		var t: float = 83.51+1.82*k
		var tint: Color = WOOL if k==0 else Color("db8246")
		var ends: Array[Vector3] = []
		for side: int in [-1,1]:
			var shoe: StaticBody3D = clampBase(t+side*0.065,side,2.89,1.46,0.56,DUSK,GOLD)
			barrel(Vector3.ZERO,0.66,0.43,tint)
			ring(Vector3.UP*0.37,0.57,0.082,PEARL)
			mounted(shoe,"LoopHeel",Vector3.UP*0.56)
			ends.append(VIEW.transposed()*shoe.position+Vector3.UP*0.99)
		var a: Vector3 = ends[0]
		var b: Vector3 = ends[1]
		var prev: Vector3 = a
		for j: int in range(1,21):
			var phi: float = PI*j/20.0
			var q: Vector3 = a.lerp(b,0.5-0.5*cos(phi))+Vector3.UP*6.02*sin(phi)
			beam(prev-a,q-a,0.23,tint)
			beam(prev-a+Vector3.BACK*0.094,q-a+Vector3.BACK*0.094,0.13,PEARL)
			prev=q
		var bow: MeshInstance3D = finish("PurrLoop",a)
		interval(t-1.02,t+0.65,func(u: float) -> void:
			bow.scale.y=1.0+0.18*(1.0-smoothstep(0.0,0.31,u))+0.046*sin(TAU*u*7.0)*sin(PI*u)
		)
	for k: int in range(3):
		var point: Vector3 = edge(83.76+k*0.63,1,-0.17)
		craft.bufRing3D(buffer,Vector3.ZERO,1.36+k*0.62,0.056,28,WOOL,false,PI-1.73,PI+1.73)
		var crease: MeshInstance3D = finish("PurrWave",point+Vector3.UP*0.041)
		interval(83.01+k*0.21,84.84+k*0.21,func(u: float) -> void:
			crease.scale=Vector3.ONE*(0.38+u)
			crease.visible=u>0.01 and u<0.95
		)
	for side: int in [-1,1]:
		var last: Vector3 = ballStart
		for i: int in range(16):
			var t: float = 84.39+i*0.179
			var q: Vector3 = edge(t,side,0.13)
			q.y += 0.69+0.94*sin(i*0.55)+1.11*smoothstep(6,15,i)
			if side<0:
				q=ballStart.lerp(q,smoothstep(0,5,i))
				q.y+=5.31*sin(PI*smoothstep(0,5,i))
			if i>0 or side>0:
				beam(Vector3.ZERO,q-last,0.194,WOOL.lerp(GOLD,smoothstep(2,10,i)))
				var thread: MeshInstance3D = finish("SpunGold",last)
				grow(thread,84.10+i*0.126,84.31+i*0.126,Vector3.ONE)
			last=q
		for k: int in range(4):
			var t: float = 85.65+k*0.42
			for i: int in range(3):
				fruit(Vector3(1.7*i*side,-0.32*i,0.38*i),Vector3(2.04,1.08,1.67),PEARL)
			var cloud: MeshInstance3D = finish("Fleece",edge(t,side,2.13)-Vector3.UP*1.29)
			grow(cloud,t-1.27,t-0.25,Vector3.ONE)
	var feather: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2(0.34, -0.48), Vector2(0.77, -0.36), Vector2(1, 0.04), Vector2(0.64, 0.32), Vector2(0.28, 0.36)])
	for side: int in [-1, 1]:
		for i: int in range(7):
			var incline: float = 0.08 + i * 0.115
			var length: float = 5.18 + 0.81 * i
			var pose: Basis = Basis(Vector3.BACK, incline * side) * Basis.from_scale(Vector3(length * side, 1.98, -1))
			var root: Vector3 = edge(87.11,side,0.12)+Vector3(0,0.53*i,0.09*i)
			craft.bufFlatPoly(buffer,feather,0.22,PEARL.lerp(GOLD,0.09*(6-i)),pose)
			beam(-Vector3.BACK*0.12,pose.x*0.78-Vector3.BACK*0.12,0.055,GOLD)
			var plume: MeshInstance3D = finish("WovenFeather",root,true)
			interval(85.71+i*0.143,88.51,func(u: float) -> void:
				var unfold: float = smoothstep(0.01,0.37,u)
				plume.visible = unfold>0.008
				plume.scale = Vector3(maxf(0.002,unfold),maxf(0.01,unfold),1)
				plume.rotation.z = side*(0.66*(1.0-unfold)-0.45*smoothstep(0.49,0.97,u))
			)
		clampBase(87.11,side,2.81,1.36,0.71,LEAF,GOLD)

func createFmPillarMaterial() -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;

uniform float pinkMix = 0.0;
uniform float blueMix = 0.0;
uniform float swapFlash = 0.0;

varying vec4 vCol;

void vertex() {
	vCol = COLOR;
}

void fragment() {
	float tag = vCol.a;
	float shade = clamp(vCol.r, 0.35, 1.0);
	float isCap = smoothstep(0.75, 0.96, tag);
	float isCollar = smoothstep(0.30, 0.65, tag) * (1.0 - isCap);
	float isShadow = 1.0 - smoothstep(0.05, 0.22, tag);
	float isBase = (1.0 - isCap) * (1.0 - isCollar) * (1.0 - isShadow);
	float topCatch = smoothstep(0.45, 0.96, NORMAL.y);

	vec3 grayBase = vec3(0.20, 0.23, 0.28);
	vec3 grayCollar = vec3(0.36, 0.40, 0.46);
	vec3 grayCap = vec3(0.48, 0.52, 0.58);

	vec3 pinkBase = vec3(0.44, 0.09, 0.26);
	vec3 pinkCollar = vec3(0.84, 0.20, 0.50);
	vec3 pinkCap = vec3(0.96, 0.28, 0.58);

	vec3 blueBase = vec3(0.06, 0.16, 0.42);
	vec3 blueCollar = vec3(0.10, 0.40, 0.86);
	vec3 blueCap = vec3(0.16, 0.56, 0.98);

	vec3 baseCol = mix(mix(grayBase, pinkBase, pinkMix), blueBase, blueMix);
	vec3 collarCol = mix(mix(grayCollar, pinkCollar, pinkMix), blueCollar, blueMix);
	vec3 capCol = mix(mix(grayCap, pinkCap, pinkMix), blueCap, blueMix);
	vec3 col = vec3(0.06, 0.08, 0.12) * isShadow + baseCol * isBase + collarCol * isCollar + capCol * isCap;
	col *= shade * (0.86 + 0.08 * topCatch);

	ALBEDO = col;
	METALLIC = mix(0.08, 0.24, isCollar);
	ROUGHNESS = mix(0.58, 0.34, clamp(isCollar * 0.6 + isCap, 0.0, 1.0));

	float activeTone = max(pinkMix, blueMix);
	float emitBase = isCap * mix(0.0, 0.20, activeTone) + isCollar * mix(0.0, 0.10, activeTone);
	float emitPulse = (isCap * 0.38 + isCollar * 0.20) * swapFlash;
	EMISSION = col * (emitBase + emitPulse);
}
"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("pinkMix", 0.0)
	mat.set_shader_parameter("blueMix", 0.0)
	mat.set_shader_parameter("swapFlash", 0.0)
	return mat

func updateFmPillars(time: float) -> void:
	if not is_instance_valid(fmPillarMaterial):
		return
	if time < 88.0:
		if _fmPillarState == 0:
			return
		_fmPillarState = 0
		if _fmPinkMix != 0.0:
			_fmPinkMix = 0.0
			fmPillarMaterial.set_shader_parameter("pinkMix", 0.0)
		if _fmBlueMix != 0.0:
			_fmBlueMix = 0.0
			fmPillarMaterial.set_shader_parameter("blueMix", 0.0)
		if _fmSwapFlash != 0.0:
			_fmSwapFlash = 0.0
			fmPillarMaterial.set_shader_parameter("swapFlash", 0.0)
		return
	if time > 94.0:
		if _fmPillarState == 2:
			return
		_fmPillarState = 2
		if _fmPinkMix != 1.0:
			_fmPinkMix = 1.0
			fmPillarMaterial.set_shader_parameter("pinkMix", 1.0)
		if _fmBlueMix != 1.0:
			_fmBlueMix = 1.0
			fmPillarMaterial.set_shader_parameter("blueMix", 1.0)
		if _fmSwapFlash != 0.0:
			_fmSwapFlash = 0.0
			fmPillarMaterial.set_shader_parameter("swapFlash", 0.0)
		return
	_fmPillarState = 1
	var pinkMix: float = smoothstep(90.38, 90.48, time)
	var blueMix: float = smoothstep(91.36, 91.46, time)
	var swapFlash: float = exp(-pow((time - 90.42) / 0.12, 2.0)) + exp(-pow((time - 91.40) / 0.12, 2.0))
	if pinkMix != _fmPinkMix:
		_fmPinkMix = pinkMix
		fmPillarMaterial.set_shader_parameter("pinkMix", pinkMix)
	if blueMix != _fmBlueMix:
		_fmBlueMix = blueMix
		fmPillarMaterial.set_shader_parameter("blueMix", blueMix)
	if swapFlash != _fmSwapFlash:
		_fmSwapFlash = swapFlash
		fmPillarMaterial.set_shader_parameter("swapFlash", swapFlash)

func mirrors() -> void:
	# Clean minimalist cylindrical pillar colonnade for "Switch my gender from F to M" (88.8..91.60s approach):
	# Zero long dark bars/slabs, and ZERO pillars on the 91.60..93.38s flip slabs (flip-slab edges motivate turns).
	# All approach pillars shift in unison:
	#   t < 90.38s -> Neutral Gray | 90.40s ("to F") -> Vivid Pink | 91.38s ("to M") -> Vivid Blue (zero lag).
	fmPillarMaterial = createFmPillarMaterial()
	_fmPillarState = 0
	_fmPinkMix = 0.0
	_fmBlueMix = 0.0
	_fmSwapFlash = 0.0
	var pillarRadius: float = 0.66
	var pillarHeight: float = 0.80
	var colShadow: Color = Color(1.0, 1.0, 1.0, 0.0)
	var colBase: Color = Color(1.0, 1.0, 1.0, 0.25)
	var colCollar: Color = Color(1.0, 1.0, 1.0, 0.50)
	var colCap: Color = Color(1.0, 1.0, 1.0, 1.0)
	# Entries: [timeSec, sideOffsetFromCenterM] on static pre-flip deck (< 91.60s)
	var specs: Array[Array] = [
		[88.94,  4.05], # seals Turn @ 88.834s ("Switch")
		[89.00, -3.45], # balanced left colonnade (seated cleanly on-deck)
		[89.87,  2.18], # seals Turn @ 89.763s ("gender")
		[90.40, -2.35], # balanced left colonnade on "to F"
		[90.56,  2.28], # seals Turn @ 90.450s ("to F")
		[91.12, -2.55], # balanced left colonnade beside Diamond
		[91.50,  2.72], # seals Turn @ 91.390s ("to M")
	]
	for idx: int in range(specs.size()):
		var spec: Array = specs[idx]
		var tp: float = float(spec[0])
		var sideOff: float = float(spec[1])
		var posLocal: Vector3 = postExact(tp, sideOff, pillarRadius, pillarHeight)
		barrel(posLocal, 0.70, 0.04, colShadow, 20)
		barrel(posLocal + Vector3.UP * 0.04, 0.66, 0.36, colBase, 20)
		barrel(posLocal + Vector3.UP * 0.40, 0.62, 0.24, colCollar, 20)
		barrel(posLocal + Vector3.UP * 0.64, 0.57, 0.11, colCap, 20)
		barrel(posLocal + Vector3.UP * 0.75, 0.48, 0.05, colCap, 20)
		craft.attachMacroBuf(self, "FMPillar_%02d" % idx, buffer, fmPillarMaterial, 92.0)
		buffer = Workshop.MeshBuf.new()

func sundial() -> void:
	mirrors()
	var hub: Vector3 = middle(94.72)
	sundialClock = load("res://Levels/WorldExecuteMe/SundialClock.gd").new()
	add_child(sundialClock)
	sundialClock.build(hub)
	var sun: Vector3 = hub + Vector3(1.25, 3.16, 6.93)
	fruit(Vector3.ZERO, Vector3.ONE * 0.88, Color("ffdc7b"))
	for j: int in range(8):
		var dir: Vector3 = Vector3(cos(j * PI * 0.25), sin(j * PI * 0.25), 0)
		beam(dir * 1.07, dir * 1.46, 0.083, GOLD)
	var light: MeshInstance3D = finish("EveningSun", sun, true)
	interval(93.39, 95.62, func(u: float) -> void:
		light.position = sun + Vector3(10.51 * cos(PI * u), 2.88 * sin(PI * u) - 3.15 * u, 0)
		light.scale = Vector3.ONE * maxf(0.01, 1.0 - smoothstep(0.8, 1.0, u))
	)
	roleBridge()
	trance()

func partner(t: float) -> Vector3:
	var swap: float = smoothstep(97.98,98.92,t)
	var far: float = 1.0-smoothstep(99.49,100.68,t)
	var height: float = 3.09-4.08*smoothstep(98.53,99.05,t)
	var rail: Vector3 = edge(t,1,0.72).lerp(edge(t,-1,0.74),swap)
	rail.y += height
	rail.x = lerpf(middle(t).x,rail.x,far)
	return rail

func roleBridge() -> void:
	for j: int in range(50):
		var t: float = 96.11+j*0.088
		var p: Vector3 = partner(t)
		var q: Vector3 = partner(t+0.088)
		var x: Vector3 = Vector3.RIGHT*0.54
		craft.bufQuad(buffer,p-x,p+x,q+x,q-x,Vector3.UP,AQUA,SLATE)
		beam(p-x,q-x,0.097,PEARL)
		beam(p+x,q+x,0.097,AQUA)
		if j%4==0 and (t<97.98 or t>99.21):
			beam(p,p-Vector3.UP*2.68,0.17,SLATE)
			beam(p-x,p+x,0.13,GOLD)
		if j%10==9:
			var section: MeshInstance3D = mounted(self,"CompanionGlass",Vector3.ZERO,blackGlass)
			slide(section,t-1.92,t-1.44,Vector3.UP*1.71)
	for j: int in range(14):
		var t: float = 96.31+j*0.12
		var p: Vector3 = edge(t,1,-0.29)
		beam(p,p-Vector3.BACK*0.97,0.175,SLATE)
	finish("GuideShadow")

func trance() -> void:
	var center: Vector3 = middle(101.42)
	var rimTone: Color = Color("7d8cb0")
	for side: int in [-1,1]:
		for i: int in range(2):
			var t: float = 99.84+i*0.692+0.093*side
			var foot: StaticBody3D = clampBase(t,side,4.72,1.56,0.39,INK,PEARL)

			craft.bufRing3D(buffer,Vector3(-side*4.7,0,0),4.81,0.14,18,rimTone,false,(-0.51 if side>0 else PI-0.51),(0.51 if side>0 else PI+0.51))
			mounted(foot,"HypnoticRim",Vector3.UP*0.45)
	var dropMid: Vector3 = onRoute(101.42).lerp(onRoute(103.42), 0.22)
	var aperture: Vector3 = Vector3(dropMid.x, center.y - 0.55, dropMid.z)
	var seamTone: Color = SLATE.lightened(0.22)
	for i: int in range(6):
		var phase: float = float(i)*TAU/6.0
		var radial: Vector3 = Vector3(cos(phase),0.0,sin(phase))
		var a: Vector3 = radial.rotated(Vector3.UP,0.535)
		var b: Vector3 = radial.rotated(Vector3.UP,-0.535)
		craft.bufQuad(buffer,a*0.22,b*0.22,b*2.85,a*2.85,Vector3.UP,SLATE if i%2 else INK,DUSK)
		beam(a*0.22,a*2.82,0.030,seamTone)
		var blade: MeshInstance3D = finish("Iris_%d" % i,aperture)
		interval(100.88,101.55,func(u: float) -> void:
			blade.position = aperture+radial*3.35*u-Vector3.UP*(1.65*u)
			blade.rotation.y=0.62*u
			blade.visible=u<0.997
		)
	craft.bufRing3D(buffer,Vector3.ZERO,3.00,0.15,40,INK,false,0.0,TAU)
	craft.bufRing3D(buffer,Vector3.ZERO,2.88,0.045,40,Color("a9b8d8"),false,0.0,TAU)
	var seat: MeshInstance3D = finish("IrisSeat",aperture)
	interval(100.88,101.70,func(u: float) -> void:
		var radius: float = 1.0+0.15*u
		seat.scale = Vector3(radius,1.0,radius)
	)

func companion(level: Node3D) -> void:
	star = MultiMeshInstance3D.new()
	star.name = "SecondVoice"
	var ticks: MultiMesh = MultiMesh.new()
	ticks.transform_format = MultiMesh.TRANSFORM_3D
	ticks.mesh = BoxMesh.new()
	ticks.instance_count = 22
	star.multimesh = ticks
	var light: StandardMaterial3D = StandardMaterial3D.new()
	light.albedo_color = Color("8ff9f6")
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mirrorLight = light
	star.material_override = light
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(star)
	for i: int in range(1961):
		var t: float = 54.0 + i * 0.025
		var p: Vector3 = VIEW.transposed() * Vector3(level.routePosition(t))
		var center: Vector3 = middle(t)
		var mirrorX: float = center.x + (center.x - p.x) * 0.77
		var pairing: float = smoothstep(58.65, 60.6, t)
		var dist: float = lerpf(3.6,0.8,smoothstep(56.7,57.25,t))
		var approach: float = edge(t,-1,dist).x
		var merge: float = smoothstep(57.33,57.90,t)
		p.x = lerpf(lerpf(approach,p.x,merge),mirrorX,pairing)
		if t >= 57.35 and t <= 58.65:
			p.y = Vector3(level.demoPlayerStateAt(t)["pos"]).y
		p.y += (0.91+0.18*sin(t*5.2))*(1.0-smoothstep(57.35,57.90,t)*(1.0-smoothstep(58.60,58.91,t)))
		if t>=85.0 and t<88.76:
			var lift: float = smoothstep(85.12,86.31,t)
			var aim: Vector3 = edge(lerpf(85.14,87.11,lift),1,0.21)
			var feather: float = 6.0*smoothstep(86.12,87.39,t)
			var phase: float = smoothstep(85.71+feather*0.143,88.51,t)
			var extend: float = smoothstep(0.01,0.37,phase)
			var angle: float = 0.08+feather*0.115+0.66*(1.0-extend)-0.45*smoothstep(0.49,0.97,phase)
			aim += Vector3(0,0.53*feather+0.27,0.09*feather)
			aim += Vector3(cos(angle),sin(angle),0)*extend*(5.18+feather*0.81)
			if t>=87.4 and t<=88.66:
				p.y = Vector3(level.demoPlayerStateAt(t)["pos"]).y+0.41
			p = aim.lerp(p,smoothstep(87.37,88.68,t))
		if t>=88.76 and t<92.21:
			var reflected: Vector3 = edge(t,1,1.25).lerp(edge(t,-1,1.26),smoothstep(91.28,91.65,t))
			reflected.x += (center.x-Vector3(VIEW.transposed()*Vector3(level.routePosition(t))).x)*0.67
			reflected.y += 1.28
			p = p.lerp(reflected,smoothstep(88.76,89.21,t)*(1.0-smoothstep(91.71,92.21,t)))
		if t>95.84 and t<100.55:
			var travel: float = t+0.23-0.44*smoothstep(97.83,99.03,t)
			var q: Vector3 = partner(travel)+Vector3.UP*0.24
			q.y = lerpf(q.y,p.y,smoothstep(99.65,100.13,t))
			p = p.lerp(q,smoothstep(95.84,96.37,t)*(1.0-smoothstep(99.8,100.55,t)))
		trail.append(p)

func updateWorld(time: float) -> void:
	var wantVisible: bool = time < 112.0
	if visible != wantVisible:
		visible = wantVisible
	if not wantVisible:
		return
	var prevTime: float = previous
	if prevTime <= -99.0:
		for i: int in range(clips.size()):
			clips[i].call(smoothstep(_clipStarts[i], _clipEnds[i], time))
	elif time != prevTime:
		var tMinC: float = minf(prevTime, time)
		var tMaxC: float = maxf(prevTime, time)
		var b0: int = clampi(floori(tMinC / CLIP_BUCKET_SEC), 0, CLIP_BUCKET_COUNT - 1)
		var b1: int = clampi(floori(tMaxC / CLIP_BUCKET_SEC), 0, CLIP_BUCKET_COUNT - 1)
		if b0 == b1:
			var bucket: PackedInt32Array = _clipBuckets[b0]
			for idx: int in bucket:
				var a: float = _clipStarts[idx]
				var b: float = _clipEnds[idx]
				if tMaxC <= a or tMinC >= b:
					continue
				clips[idx].call(smoothstep(a, b, time))
		elif b1 - b0 <= 4:
			_clipVisitId += 1
			for bk: int in range(b0, b1 + 1):
				var bucket: PackedInt32Array = _clipBuckets[bk]
				for idx: int in bucket:
					if _clipVisitStamp[idx] == _clipVisitId:
						continue
					_clipVisitStamp[idx] = _clipVisitId
					var a: float = _clipStarts[idx]
					var b: float = _clipEnds[idx]
					if tMaxC <= a or tMinC >= b:
						continue
					clips[idx].call(smoothstep(a, b, time))
		else:
			for i: int in range(clips.size()):
				var a: float = _clipStarts[i]
				var b: float = _clipEnds[i]
				if tMaxC <= a or tMinC >= b:
					continue
				clips[i].call(smoothstep(a, b, time))
	updateStormCubes(time)
	updatePieceOverlayTiles(time)
	updateEraArchitecture(time)
	updateCloudVeilSlabs(time)
	updateSimBuildings(time)
	previous = time
	if prevTime < -99.0 or minf(prevTime, time) <= 4.5:
		var press: float = deck.turnAt(0)
		var current: float = time - press if press >= 0.0 else -1.0
		if current <= -0.08:
			if _powerState != 0:
				_powerState = 0
				power.scale = Vector3.ONE * 0.51
				for i: int in range(springs.size()):
					var side: float = 1.0 if i == 1 else -1.0
					springs[i].position.x = startBranch.x + side * 0.71
				for i: int in range(ripples.size()):
					if ripples[i].visible:
						ripples[i].visible = false
		elif current >= 0.30:
			if _powerState != 2:
				_powerState = 2
				power.scale = Vector3.ONE
				for i: int in range(springs.size()):
					springs[i].position.x = startBranch.x
				for i: int in range(ripples.size()):
					if not ripples[i].visible:
						ripples[i].visible = true
		else:
			_powerState = 1
			power.scale = Vector3.ONE * lerpf(0.51, 1.0, smoothstep(-0.08, 0.14, current))
			var springInv: float = 1.0 - smoothstep(0.0, 0.111, current)
			for i: int in range(springs.size()):
				var side: float = 1.0 if i == 1 else -1.0
				springs[i].position.x = startBranch.x + side * 0.71 * springInv
			for i: int in range(ripples.size()):
				var rVis: bool = current >= 0.09 + (i % 4) * 0.067
				if ripples[i].visible != rVis:
					ripples[i].visible = rVis
	var tMinW: float = minf(prevTime, time)
	var tMaxW: float = maxf(prevTime, time)
	if prevTime < -99.0 or (tMaxW >= 56.5 and tMinW <= 71.0):
		for i: int in range(keys.size()):
			var hit: float = deck.hitAt(notes[i])
			var age: float = time - hit if hit >= 0.0 else -1.0
			if age <= -0.005 or age >= 0.23:
				if _keyAtRest[i] == 1:
					continue
				keys[i].position.y = keyHeight + 0.28
				_keyAtRest[i] = 1
			else:
				_keyAtRest[i] = 0
				keys[i].position.y = keyHeight + 0.28 * (1.0 - smoothstep(-0.005, 0.055, age) + smoothstep(0.069, 0.23, age))
	if is_instance_valid(keyCap) and is_instance_valid(enter) and (prevTime < -99.0 or (tMaxW >= 67.2 and tMinW <= 71.0)):
		if time <= 67.78:
			if _enterState != 0:
				_enterState = 0
				keyCap.position.y = _enterBaseY - 0.073
				enter.position.y = _enterBaseY + 0.008
				enter.scale = Vector3(1.0, 0.03, 1.0)
		elif time >= 69.84:
			if _enterState != 2:
				_enterState = 2
				keyCap.position.y = _enterBaseY - 0.073 + 0.114
				enter.position.y = _enterBaseY + 0.008
				enter.scale = Vector3(1.0, 0.03, 1.0)
		else:
			_enterState = 1
			var pressure: float = smoothstep(69.37, 69.48, time) * (1.0 - smoothstep(69.56, 69.84, time))
			keyCap.position.y = _enterBaseY - 0.073 + 0.114 * (smoothstep(67.78, 68.33, time) - pressure)
			enter.position.y = _enterBaseY + 0.008 - 0.002 * pressure
			enter.scale = Vector3(1.0 - 0.12 * pressure, 0.03, 1.0 - 0.12 * pressure)
	if is_instance_valid(sundialClock) and (prevTime < -99.0 or (tMaxW >= 84.0 and tMinW <= 104.0)):
		sundialClock.updateWorld(time)
	updateFmPillars(time)
	if not is_instance_valid(star):
		return
	var wantStarVis: bool = (time > 55.20 and time < 73.48) or (time > 85.61 and time < 101.38)
	if star.visible != wantStarVis:
		star.visible = wantStarVis
	if wantStarVis:
		var fade: float = smoothstep(55.20, 55.93, time) * (1.0 - smoothstep(72.90, 73.45, time)) if time < 75.0 else smoothstep(85.61, 86.25, time) * (1.0 - smoothstep(100.90, 101.38, time))
		var targetAlpha: float = 1.0 - 0.48 * smoothstep(88.76, 89.12, time) * (1.0 - smoothstep(91.61, 92.36, time))
		if targetAlpha != _starAlpha:
			_starAlpha = targetAlpha
			mirrorLight.albedo_color.a = targetAlpha
		var actual: Vector3 = VIEW.transposed() * Vector3(deck.level.player.global_position)
		var alignment: float = smoothstep(57.33, 57.90, time) * (1.0 - smoothstep(72.95, 73.40, time))
		var anchor: Vector3 = VIEW.transposed() * Vector3(deck.level.routePosition(time))
		if time >= 57.35 and time <= 58.65:
			anchor.y = Vector3(deck.level.demoPlayerStateAt(time)["pos"]).y
		var correction: Vector3 = (actual - anchor).limit_length(2.25) if deck.level.running else Vector3.ZERO
		correction.x *= 1.0 - 1.77 * smoothstep(58.65, 60.6, time)
		var corrAligned: Vector3 = correction * alignment
		var mm: MultiMesh = star.multimesh
		var mmCount: int = mm.instance_count
		var baseIdx: float = (time - 54.0) * 40.0
		for i: int in range(mmCount):
			var index: float = baseIdx - i
			var k: int = floori(index)
			var p: Vector3 = trail[k].lerp(trail[k + 1], index - k) + corrAligned
			var size: float = (0.39 if i == 0 else 0.22 - i * 0.009) * fade
			mm.set_instance_transform(i, Transform3D(STAR_BASIS.scaled(Vector3.ONE * size), p))

func buildPieceOverlayTiles() -> void:
	pieceTiles.clear()
	# 9 modular PCB/chess-tile decorative overlay plates in open concave workbench deck bays (0 collision, 0 desk clipping).
	var specs: Array[Vector2] = [
		Vector2(3.94, -1.0),
		Vector2(4.24, 1.0), Vector2(4.39, 1.0), Vector2(4.54, 1.0),
		Vector2(4.76, -1.0), Vector2(4.92, -1.0),
		Vector2(5.18, 1.0), Vector2(5.32, 1.0), Vector2(5.46, 1.0),
	]
	var tileW: float = 1.76
	var tileH: float = 0.068
	var tileL: float = 1.08
	var socketBuf: Workshop.MeshBuf = Workshop.MeshBuf.new()
	var invView: Basis = VIEW.transposed()
	for idx: int in range(specs.size()):
		var t: float = specs[idx].x
		var side: int = int(specs[idx].y)
		var midPt: Vector3 = middle(t)
		var sw: float = tileW + 0.14
		var sl: float = tileL + 0.14
		var extX: float = onRoute(t).x
		for dt: float in [-0.14, -0.07, 0.07, 0.14]:
			var rx: float = onRoute(t + dt).x
			extX = maxf(extX, rx) if side > 0 else minf(extX, rx)
		var outerLimitX: float = edge(t, side, -0.35).x
		var zMin: float = midPt.z - sl * 0.5 - 0.35
		var zMax: float = midPt.z + sl * 0.5 + 0.35
		for bar: StaticBody3D in deck.barriers:
			var hull: CollisionShape3D = bar.get_child(0) as CollisionShape3D if bar.get_child_count() > 0 else null
			if hull == null or not (hull.shape is BoxShape3D):
				continue
			var bPos: Vector3 = invView * bar.position
			var bSize: Vector3 = (hull.shape as BoxShape3D).size
			if bPos.z + bSize.z * 0.5 < zMin or bPos.z - bSize.z * 0.5 > zMax:
				continue
			if side > 0 and bPos.x > midPt.x:
				outerLimitX = minf(outerLimitX, bPos.x - bSize.x * 0.5 - 0.35)
			elif side < 0 and bPos.x < midPt.x:
				outerLimitX = maxf(outerLimitX, bPos.x + bSize.x * 0.5 + 0.35)
		var targetX: float = extX + float(side) * (1.42 + sw * 0.5)
		if side > 0:
			targetX = minf(targetX, outerLimitX - sw * 0.5)
		else:
			targetX = maxf(targetX, outerLimitX + sw * 0.5)
		var restPos: Vector3 = Vector3(targetX, midPt.y + 0.010, midPt.z)
		var accent: Color = AQUA if idx % 2 == 0 else GOLD
		var padA: Color = PEARL if idx % 2 == 0 else SLATE
		var padB: Color = SLATE if idx % 2 == 0 else PEARL
		# Flush socket perimeter outline batched into one static MeshInstance3D.
		var sy: float = midPt.y + 0.008
		craft.bufBox(socketBuf, Vector3(targetX, sy, midPt.z - sl * 0.5), Vector3(sw, 0.012, 0.055), accent)
		craft.bufBox(socketBuf, Vector3(targetX, sy, midPt.z + sl * 0.5), Vector3(sw, 0.012, 0.055), accent)
		craft.bufBox(socketBuf, Vector3(targetX - sw * 0.5, sy, midPt.z), Vector3(0.055, 0.012, sl), accent)
		craft.bufBox(socketBuf, Vector3(targetX + sw * 0.5, sy, midPt.z), Vector3(0.055, 0.012, sl), accent)
		# Modular PCB / chess-tile plate geometry (0 collision, pure visual).
		block(Vector3(0.0, tileH * 0.5, 0.0), Vector3(tileW, tileH, tileL), INK)
		for gx: int in [-1, 1]:
			for gz: int in [-1, 1]:
				var isLight: bool = ((gx + gz) == 0)
				block(Vector3(float(gx) * 0.40, tileH + 0.012, float(gz) * 0.23), Vector3(0.72, 0.022, 0.40), padA if isLight else padB)
				barrel(Vector3(float(gx) * (tileW * 0.43), tileH, float(gz) * (tileL * 0.40)), 0.072, 0.026, GOLD, 8)
		beam(Vector3(-tileW * 0.44, tileH + 0.018, 0.0), Vector3(tileW * 0.44, tileH + 0.018, 0.0), 0.046, accent)
		beam(Vector3(0.0, tileH + 0.018, -tileL * 0.42), Vector3(0.0, tileH + 0.018, tileL * 0.42), 0.046, accent)
		var tileNode: MeshInstance3D = finish("PieceOverlay_%02d" % idx, restPos)
		var tLock: float = t - 0.85
		var dropStart: float = tLock - 0.34
		_pieceMaxLockTime = maxf(_pieceMaxLockTime, tLock)
		pieceTiles.append({
			"node": tileNode,
			"rest": restPos,
			"side": side,
			"index": idx,
			"dropStart": dropStart,
			"lockTime": tLock,
			"dur": maxf(0.05, tLock - dropStart),
			"rotZ": float(side) * deg_to_rad(12.0),
			"rotX": (1.0 if idx % 2 == 0 else -1.0) * deg_to_rad(7.5),
			"state": -1,
		})
	pieceSockets = craft.attachMacroBuf(self, "PieceSockets", socketBuf, lit, 84.0)
	_pieceTilesState = -1

func updatePieceOverlayTiles(time: float) -> void:
	if pieceTiles.is_empty():
		return
	var tMin: float = minf(previous, time)
	var tMax: float = maxf(previous, time)
	var inRange: bool = previous < -99.0 or (tMax >= -0.1 and tMin <= 12.0)
	if not inRange:
		return
	if previous > -99.0 and time == previous:
		return
	var visNow: bool = time <= 11.4
	if not visNow and _pieceTilesState == 0:
		return
	if visNow and time >= _pieceMaxLockTime and _pieceTilesState == 2:
		return
	if is_instance_valid(pieceSockets) and pieceSockets.visible != visNow:
		pieceSockets.visible = visNow
	for entry: Dictionary in pieceTiles:
		var node: MeshInstance3D = entry["node"] as MeshInstance3D
		var prevState: int = int(entry["state"])
		if not visNow:
			if prevState != 0:
				node.visible = false
				entry["state"] = 0
			continue
		var lockTime: float = float(entry["lockTime"])
		if time >= lockTime:
			if prevState != 2:
				if prevState <= 0:
					node.visible = true
				node.position = entry["rest"] as Vector3
				node.rotation = Vector3.ZERO
				entry["state"] = 2
			continue
		if prevState <= 0:
			node.visible = true
		var rest: Vector3 = entry["rest"] as Vector3
		var dropStart: float = float(entry["dropStart"])
		var baseRotZ: float = float(entry["rotZ"])
		var baseRotX: float = float(entry["rotX"])
		if time <= dropStart:
			var idx: int = int(entry["index"])
			var yOff: float = 1.45 + 0.045 * sin(time * 3.1 + float(idx) * 0.85)
			if prevState != 1:
				node.rotation = Vector3(baseRotX, 0.0, baseRotZ)
				node.position = rest + Vector3.UP * yOff
				entry["state"] = 1
			else:
				node.position.y = rest.y + yOff
			continue
		var dur: float = float(entry["dur"])
		var u: float = clampf((time - dropStart) / dur, 0.0, 1.0)
		var yOffA: float = 0.0
		var rotZ: float = 0.0
		var rotX: float = 0.0
		if u < 0.62:
			var f: float = u / 0.62
			var dropEase: float = f * f
			yOffA = 1.45 * (1.0 - dropEase)
			rotZ = baseRotZ * (1.0 - dropEase)
			rotX = baseRotX * (1.0 - dropEase)
		elif u < 1.0:
			var b: float = (u - 0.62) / 0.38
			yOffA = 0.06 * sin(b * PI) * (1.0 - 0.55 * b)
		node.position = rest + Vector3.UP * yOffA
		node.rotation = Vector3(rotX, 0.0, rotZ)
		entry["state"] = 3
	_pieceTilesState = 0 if not visNow else (2 if time >= _pieceMaxLockTime else 1)

func buildCloudVeilSlabs() -> void:
	cloudVeils.clear()
	_cloudVeilsHidden = false
	# 6 pairs of soft translucent ivory cloud-veil slabs parting smoothly (+/-5.5m) ahead of player on 85.3..87.4s.
	var times: PackedFloat32Array = PackedFloat32Array([85.45, 85.80, 86.15, 86.50, 86.85, 87.20])
	for idx: int in range(times.size()):
		var t: float = times[idx]
		var center: Vector3 = middle(t)
		for side: int in [-1, 1]:
			var basePos: Vector3 = center + Vector3(float(side) * 1.92, 0.42, 0.0)
			block(Vector3(0.0, 0.0, 0.0), Vector3(3.64, 0.22, 2.86), PEARL)
			block(Vector3(float(side) * 0.48, 0.14, 0.14 * (1.0 if idx % 2 == 0 else -1.0)), Vector3(2.68, 0.16, 2.12), Color("fff9ee"))
			block(Vector3(-float(side) * 1.76, -0.02, 0.0), Vector3(0.12, 0.05, 2.74), GOLD)
			var slabNode: MeshInstance3D = mounted(self, "CloudVeil_%d_%d" % [idx, side + 1], basePos, cloudVeilMat)
			cloudVeils.append({
				"node": slabNode,
				"base": basePos,
				"side": side,
				"t": t,
				"index": idx,
				"vis": -1,
				"scaleOne": false,
			})

func updateCloudVeilSlabs(time: float) -> void:
	if cloudVeils.is_empty():
		return
	var tMin: float = minf(previous, time)
	var tMax: float = maxf(previous, time)
	var inRange: bool = previous < -99.0 or (tMax >= 82.6 and tMin <= 89.5)
	if not inRange:
		return
	if previous > -99.0 and time == previous:
		return
	var winVis: bool = time >= 82.8 and time <= 89.2
	if not winVis:
		if _cloudVeilsHidden:
			return
		for entry: Dictionary in cloudVeils:
			if int(entry["vis"]) != 0:
				(entry["node"] as MeshInstance3D).visible = false
				entry["vis"] = 0
		_cloudVeilsHidden = true
		return
	_cloudVeilsHidden = false
	for entry: Dictionary in cloudVeils:
		var node: MeshInstance3D = entry["node"] as MeshInstance3D
		var t: float = float(entry["t"])
		var dt: float = t - time
		var fadeOut: float = smoothstep(-1.15, -0.35, dt)
		var wantVis: bool = fadeOut > 0.01
		var visInt: int = 1 if wantVis else 0
		if int(entry["vis"]) != visInt:
			node.visible = wantVis
			entry["vis"] = visInt
		if not wantVis:
			continue
		var basePos: Vector3 = entry["base"] as Vector3
		var side: int = int(entry["side"])
		var idx: int = int(entry["index"])
		var part: float = 1.0 - smoothstep(0.55, 1.85, dt)
		var bob: float = 0.065 * sin(time * 2.2 + float(idx) * 0.9 + float(side) * 0.5) * (1.0 - 0.5 * part)
		node.position = basePos + Vector3(float(side) * 5.5 * part, 0.48 * part + bob, 0.0)
		if part <= 0.0 and fadeOut >= 1.0:
			if not bool(entry["scaleOne"]):
				node.scale = Vector3.ONE
				entry["scaleOne"] = true
		else:
			entry["scaleOne"] = false
			node.scale = Vector3(1.0, maxf(0.05, fadeOut * (1.0 - 0.25 * part)), maxf(0.05, fadeOut))

func updateSimBuildings(time: float) -> void:
	if simBuildings.is_empty():
		return
	var tMin: float = minf(previous, time)
	var tMax: float = maxf(previous, time)
	var inRange: bool = previous < -99.0 or (tMax >= 8.0 and tMin <= 28.0)
	if not inRange:
		return
	if previous > -99.0 and time == previous:
		return
	for entry: Dictionary in simBuildings:
		var riseStart: float = float(entry["riseStart"])
		var fillEnd: float = float(entry["fillEnd"])
		var split: float = float(entry["split"])
		var prevState: int = int(entry["state"])

		# State 0: pre-rise
		if time <= riseStart:
			if prevState == 0:
				continue
			var frame0: MeshInstance3D = entry["frame"] as MeshInstance3D
			var building0: MeshInstance3D = entry["building"] as MeshInstance3D
			var lights0: MeshInstance3D = entry["lights"] as MeshInstance3D
			var dots0: MeshInstance3D = entry["dots"] as MeshInstance3D
			var at0: Vector3 = entry["at"] as Vector3
			frame0.scale.y = 0.012
			building0.scale.y = 0.035
			lights0.scale.y = 0.035
			lights0.visible = false
			dots0.visible = false
			dots0.position = at0
			dots0.scale = Vector3.ONE
			entry["state"] = 0
			continue

		# State 2: fully standing (12.3s .. 23.68s)
		if time >= fillEnd and time <= split - 0.09:
			if prevState == 2:
				continue
			var frame2: MeshInstance3D = entry["frame"] as MeshInstance3D
			var building2: MeshInstance3D = entry["building"] as MeshInstance3D
			var lights2: MeshInstance3D = entry["lights"] as MeshInstance3D
			var dots2: MeshInstance3D = entry["dots"] as MeshInstance3D
			var at2: Vector3 = entry["at"] as Vector3
			frame2.scale.y = 1.012
			building2.scale.y = 1.035
			lights2.scale.y = 1.035
			lights2.visible = true
			dots2.visible = false
			dots2.position = at2
			dots2.scale = Vector3.ONE
			entry["state"] = 2
			continue

		# State 4: fully dissolved after split + 2.21
		if time >= split + 2.21:
			if prevState == 4:
				continue
			var frame4: MeshInstance3D = entry["frame"] as MeshInstance3D
			var building4: MeshInstance3D = entry["building"] as MeshInstance3D
			var lights4: MeshInstance3D = entry["lights"] as MeshInstance3D
			var dots4: MeshInstance3D = entry["dots"] as MeshInstance3D
			var at4: Vector3 = entry["at"] as Vector3
			var side4: int = int(entry["side"])
			frame4.scale.y = 0.012
			building4.scale.y = 0.035
			lights4.scale.y = 0.035
			lights4.visible = false
			dots4.visible = false
			dots4.position = at4 + Vector3(side4 * 1.73, 1.97, 7.7)
			dots4.scale = Vector3.ONE * 0.07
			entry["state"] = 4
			continue

		# Active rising (state 1) or splitting/drifting (state 3)
		var frame: MeshInstance3D = entry["frame"] as MeshInstance3D
		var building: MeshInstance3D = entry["building"] as MeshInstance3D
		var lights: MeshInstance3D = entry["lights"] as MeshInstance3D
		var dots: MeshInstance3D = entry["dots"] as MeshInstance3D
		var at: Vector3 = entry["at"] as Vector3
		var side: int = int(entry["side"])
		var riseEnd: float = float(entry["riseEnd"])
		var fillStart: float = float(entry["fillStart"])
		if time < fillEnd:
			frame.scale.y = 0.012 + smoothstep(riseStart, riseEnd, time)
			var bSY: float = 0.035 + smoothstep(fillStart, fillEnd, time)
			building.scale.y = bSY
			lights.scale.y = bSY
			var lVis: bool = time > fillEnd - 0.04
			if lights.visible != lVis:
				lights.visible = lVis
			if prevState != 0 and prevState != 1:
				dots.visible = false
				dots.position = at
				dots.scale = Vector3.ONE
			entry["state"] = 1
		else:
			var shrink: float = 1.0 - smoothstep(split, split + 0.43, time)
			frame.scale.y = 0.012 + shrink
			var bSY2: float = 0.035 + shrink
			building.scale.y = bSY2
			lights.scale.y = bSY2
			var lVis2: bool = time < split + 0.22
			if lights.visible != lVis2:
				lights.visible = lVis2
			if not dots.visible:
				dots.visible = true
			var drift: float = smoothstep(split, split + 2.21, time)
			dots.position = at + Vector3(side * 1.73, 1.97 + 1.51 * sin(PI * drift), 7.7) * drift
			dots.scale = Vector3.ONE * (1.0 + 0.42 * sin(PI * drift) - 0.93 * drift)
			entry["state"] = 3
