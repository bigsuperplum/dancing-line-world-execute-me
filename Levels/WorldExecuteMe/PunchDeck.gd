extends Node3D

const Relief = preload("res://Levels/WorldExecuteMe/MemoryStage.gd").Relief
const Obstacles = preload("res://Levels/WorldExecuteMe/LyricObstacles.gd")
const X: Vector3 = Vector3.RIGHT
const U: Vector3 = Vector3.UP
const Z: Vector3 = Vector3.BACK
const BONE: Color = Color("fce4bd")
const SAND: Color = Color("dfa773")
const RED: Color = Color("cf293d")
const INK: Color = Color("381e36")
const IRON: Color = Color("693449")
const LIGHT: Color = Color("ffb854")
const FONT: Font = preload("res://Levels/WorldExecuteMe/fonts/MiSans-Subset.ttf")

var road: Node3D
var levelRef: Node3D
var beats: Array
var paper: StandardMaterial3D
var slabMat: StandardMaterial3D
var pieces: Array[Dictionary] = []
var breakaways: Array[Dictionary] = []
var wheels: Array[Dictionary] = []
var fasteners: Array[Dictionary] = []
var jaws: Array[Dictionary] = []
var transfer: Array[Dictionary] = []
var belts: Array[Dictionary] = []
var shockFrames: Array[Dictionary] = []
var cardFeeders: Array[Dictionary] = []
var inkNumber: Label3D

func build(ownerLevel: Node3D, ownerRoad: Node3D) -> void:
	name = "PunchDeck"
	levelRef = ownerLevel
	road = ownerRoad
	var cachedStory: Dictionary = WEMRuntimeCache.getSongStory()
	if not cachedStory.is_empty():
		beats = cachedStory["executionChantTimes"]
	else:
		beats = JSON.parse_string(FileAccess.get_file_as_string("res://Levels/WorldExecuteMe/song_story.json"))["executionChantTimes"]
	paper = StandardMaterial3D.new()
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.vertex_color_use_as_albedo = true
	paper.vertex_color_is_srgb = true
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Lit PBR card-stock material matching LyricSurface.gdshader warm-ivory response so all 12 cards look seamless before shatter.
	slabMat = StandardMaterial3D.new()
	slabMat.vertex_color_use_as_albedo = true
	slabMat.vertex_color_is_srgb = false
	slabMat.cull_mode = BaseMaterial3D.CULL_DISABLED
	slabMat.metallic = 0.22 * 0.25
	slabMat.roughness = 0.83 - 0.22 * 0.65
	slabMat.emission_enabled = true
	slabMat.emission = Color(0.78, 0.70, 0.58) * 0.055
	for i: int in range(road.cardRanges.size()):
		makeCard(i+1,road.cardRanges[i])
	visible = false

func draw(parent: Node3D, title: String, batch: Relief, p: Vector3) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.name = title
	view.mesh = batch.finish()
	view.material_override = paper
	view.position = p
	view.visibility_range_end = 58.0
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
	return view

func makeCard(number: int, bounds: Vector2) -> void:
	var card: Node3D = Node3D.new()
	card.name = "Card%02d" % number
	add_child(card)
	var middle: float = (bounds.x+bounds.y)*0.5
	var length: float = (bounds.y-bounds.x)*road.speed
	var beat: float = beats[number-1]
	var baseBasis: Basis = Basis(road.SIDE,U,-road.ALONG)
	var basePos: Vector3 = road.sampleAt(middle)
	card.transform = Transform3D(baseBasis,basePos)
	var feedSide: int = -1 if number % 2 == 1 else 1
	cardFeeders.append({
		"node": card,
		"number": number,
		"bounds": bounds,
		"basePos": basePos,
		"baseBasis": baseBasis,
		"feedSide": feedSide,
	})
	var frame: Relief = Relief.new()
	# Subtle outer card-feeder guide rail strictly on the outer rim (0 collision, preserves seamless warm-ivory top surface).
	var rimTone: Color = IRON if number <= 4 else (SAND if number <= 8 else RED)
	frame.block(X * (float(feedSide) * 6.08) - U * 0.11, Vector3(0.20, 0.14, length * 0.94), rimTone)
	frame.block(X * (float(feedSide) * 6.20) - U * 0.09, Vector3(0.16, 0.09, 0.72), LIGHT)
	var index: int = 0
	var cardSlotsBySide: Dictionary = {}
	for slot: Dictionary in road.slots:
		if slot.get("card",0) != number:
			continue
		var side: int = slot.side
		if not cardSlotsBySide.has(side):
			cardSlotsBySide[side] = []
		(cardSlotsBySide[side] as Array).append(slot)
		var width: float = slot.outer-slot.inner
		var z: float = (middle-(slot.start+slot.end)*0.5)*road.speed
		var depth: float = (slot.end-slot.start)*road.speed
		var pivot: Vector3 = X*side*slot.inner+Z*z
		var p: Vector3 = pivot+X*side*width*0.5
		if number >= 5 and number <= 8 and not road.isSideHollowAt((slot.start + slot.end) * 0.5, side):
			frame.block(pivot-X*side*0.04,Vector3(0.05,0.018,depth),SAND)
		var delay: float = 0.0
		match number:
			1,2,3,4: delay = (0.5-z/length)*0.18
			5,6,7,8: delay = (0.5-z/length)*0.26 + float(index % 2) * 0.06
			9: delay = (0.5-z/length)*0.34
			10,11: delay = index*0.045
			12: delay = maxf(0.0,middle-z/road.speed-beat+0.08)
		if number <= 9:
			if not bool(slot.get("preTorn", false)):
				makePiece(card,number,beat+delay,side,pivot,Vector3(width,0.20,depth),false,index)
			if number >= 5 and number <= 8:
				for j: int in range(2):
					rivet(card,pivot+X*side*0.32+Z*(2*j-1)*depth*0.34,beat+delay+j*0.14,side,j,false)
			elif number == 9:
				for j: int in range(3):
					rivet(card,p,beat+delay+0.06*j,side,j,true)
		else:
			var strut: Relief = Relief.new()
			var size: Vector3 = Vector3(width,0.16,0.28 if number==12 else 0.44)
			strut.block(X*side*width*0.5,size,INK if number==12 else IRON)
			strut.block(X*side*width*0.5+U*0.088,Vector3(width,0.022,0.085),RED if number==10 else (LIGHT if number==11 else BONE))
			var support: Node3D = draw(card,"Crossmember",strut,pivot-U*0.26)
			pieces.append({"node":support,"number":number,"side":side,"start":beat+delay,"base":support.position})
			if number == 10 or number == 11:
				for j: int in range(3):
					rivet(card,p,beat+delay+0.08,side,j,true)
		index += 1
	if number >= 5:
		makeHollowBreakaways(card, number, bounds, cardSlotsBySide)
		makeCardFallingStops(card, number, bounds)
	# Part 2 (Card 5) & Part 3 (Card 9) 3D outer MV stage hollow scan-frame (0 collision, zero blocking walls)
	if number == 5 or number == 9:
		var isPart3: bool = number == 9
		var shockCol: Color = Color("ff2842") if isPart3 else Color("d8f0ff")
		var shockAccent: Color = Color("ffb854") if isPart3 else Color("85a8c0")
		var sb: Relief = Relief.new()
		for side: int in [-1, 1]:
			sb.block(X * side * 6.55 + U * 0.14, Vector3(0.16, 0.18, length * 1.04), shockCol)
			sb.block(X * side * 6.55 + U * 1.95, Vector3(0.14, 0.14, length * 1.04), shockCol)
			for endZ: float in [-length * 0.50, length * 0.50]:
				sb.block(X * side * 6.55 + U * 1.04 + Z * endZ, Vector3(0.16, 1.95, 0.16), shockCol)
			for pIdx: int in range(5):
				var pz: float = lerpf(-length * 0.42, length * 0.42, float(pIdx) / 4.0)
				sb.block(X * side * 6.72 + U * 0.52 + Z * pz, Vector3(0.20, 0.24, 0.34), shockAccent)
		var shockNode: MeshInstance3D = draw(card, "MVStageShock_%d" % number, sb, Vector3.ZERO)
		shockNode.visible = false
		shockFrames.append({"node": shockNode, "start": beat - 0.16, "duration": 0.65, "isPart3": isPart3})
	for side: int in [-1,1]:
		if number == 7 or number == 8:
			if not road.isSideHollowAt(middle, side):
				var rail: float = 2.15
				frame.block(X*side*rail-U*0.24,Vector3(0.30,0.40,length),IRON)
			else:
				var outerRail2: float = 5.45
				frame.block(X*side*outerRail2-U*0.36,Vector3(0.34,0.38,length),INK)
		elif number >= 9:
			# Outer shattered punch-card carriage rails strictly outside the Part 3 raised zigzag path.
			var outerRail: float = 5.45
			frame.block(X*side*outerRail-U*0.36,Vector3(0.34,0.38,length),INK)
			frame.block(X*side*outerRail-U*0.15,Vector3(0.14,0.042,length),RED if number < 12 else BONE)
		var jaw: Relief = Relief.new()
		jaw.block(U*0.16,Vector3(0.58,0.36,1.52),INK)
		jaw.block(U*0.36,Vector3(0.46,0.06,1.30),IRON if number <= 4 else (SAND if number <= 8 else RED))
		var grip: StaticBody3D = StaticBody3D.new()
		grip.name = "DieClamp"
		grip.position = X*side*6.05+Z*length*0.34
		grip.collision_layer = 0
		grip.collision_mask = 0
		card.add_child(grip)
		var contact: CollisionShape3D = CollisionShape3D.new()
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = Vector3(0.58,0.44,1.52)
		contact.position.y = 0.20
		contact.shape = shape
		grip.add_child(contact)
		draw(grip,"ClampTip",jaw,Vector3.ZERO)
		jaws.append({"node":grip,"side":side,"base":grip.position,"start":beat,"number":number})
		if number in [5,6,9,10,11,12]:
			makeWheel(card,number,side)
		if number>=9:
			for k: int in range(8):
				var belt: Relief = Relief.new()
				belt.block(Vector3.ZERO,Vector3(0.38,0.13,length/8.0+0.03),INK)
				belt.block(U*0.074,Vector3(0.30,0.016,0.18),RED)
				var link: Node3D = draw(card,"DriveBelt",belt,X*side*5.30+Z*((k-3.5)*length/8.0)-U*0.54)
				belts.append({"node":link,"index":k,"start":156.90+(number-9)*0.24})
	var stamp: Label3D = Label3D.new()
	stamp.name = "Serial"
	stamp.text = "%02d" % number
	stamp.font = FONT
	stamp.font_size = 84
	stamp.outline_size = 0
	stamp.pixel_size = 0.014
	stamp.modulate = INK
	var stampSide: int = 1 if number % 2 == 0 else -1
	stamp.position = X * (1.58 * stampSide) - Z * (length * 0.37) + U * 0.036
	stamp.rotation.x = -PI * 0.5
	card.add_child(stamp)
	if number == 8:
		inkNumber = stamp
	if number >= 5:
		var stampTime: float = lerpf(bounds.x, bounds.y, 0.84)
		if number >= 9 or road.isSideHollowAt(stampTime, stampSide):
			var sIsP3: bool = number >= 9
			var sAncT: float = 155.14 if sIsP3 else 151.50
			var sAncB: float = 155.24 if sIsP3 else 151.55
			var stampDropAt: float = maxf(sAncT + (stampTime - sAncB) * 0.22, stampTime - 0.64)
			breakaways.append({
				"node": stamp,
				"base": stamp.position,
				"baseRot": stamp.rotation,
				"side": stampSide,
				"start": stampDropAt,
				"seed": float(number * 31 + 5),
				"outVel": 2.6,
				"popVel": 1.1,
				"zVel": 0.4,
				"rollVel": 2.4,
				"pitchVel": 0.9,
				"yawVel": 0.8,
			})
	if number == 8 or number == 9:
		var roll: Relief = Relief.new()
		var rollOffset: float = 5.15 if number == 9 else 4.48
		var rollWidth: float = 1.95 if number == 9 else 3.25
		for i: int in range(14):
			var angle: float = TAU*i/14.0
			for side: int in [-1,1]:
				roll.block(X*rollOffset*side+Vector3(0,cos(angle),sin(angle))*0.28,Vector3(rollWidth,0.08,0.145),BONE if number==9 else (RED if i%3==0 else INK),Basis(X,angle))
		var roller: Node3D = draw(card,"StripRoll",roll,Z*length*0.5)
		transfer.append({"node":roller,"number":number,"start":beat,"length":length})
	if not frame.vertices.is_empty():
		draw(card,"StampBed",frame,Vector3.ZERO)

func shardSeamShift(number: int, side: int, seamIdx: int, finalTs: Array[float], zStart: float, zEnd: float, sideSlots: Array) -> float:
	if seamIdx <= 0 or seamIdx >= finalTs.size() - 1:
		return 0.0
	var tSeam: float = finalTs[seamIdx]
	if tSeam <= zStart + 0.02 or tSeam >= zEnd - 0.02:
		return 0.0
	for slVar: Variant in sideSlots:
		var sl: Dictionary = slVar as Dictionary
		if absf(tSeam - float(sl["start"])) < 0.025 or absf(tSeam - float(sl["end"])) < 0.025:
			return 0.0
	var lenBefore: float = (tSeam - finalTs[seamIdx - 1]) * road.speed
	var lenAfter: float = (finalTs[seamIdx + 1] - tSeam) * road.speed
	var maxShift: float = minf(0.22, minf(lenBefore, lenAfter) * 0.22)
	if maxShift < 0.03:
		return 0.0
	var h: float = road.roadHashFrac(float(number * 47 + seamIdx * 19 + (side + 2) * 11))
	var sgn: float = -1.0 if h < 0.5 else 1.0
	var mag: float = lerpf(0.45, 1.0, absf(h * 2.0 - 1.0))
	return sgn * maxShift * mag

func makeHollowBreakaways(card: Node3D, number: int, bounds: Vector2, cardSlotsBySide: Dictionary) -> void:
	var deckTone: Color = Color(0.78, 0.70, 0.58)
	var edgeTone: Color = Color(0.28, 0.24, 0.20)
	var tornInnerTone: Color = Color(0.36, 0.27, 0.20)
	var slabDrop: Vector3 = U * 0.24
	var isPart3: bool = number >= 9
	var anchorT: float = 155.14 if isPart3 else 151.50
	var anchorBase: float = 155.24 if isPart3 else 151.55
	var leadTime: float = 0.66 if isPart3 else 0.62
	var tornStep: float = float(road.CARD_TORN_STEP)
	for hz: Dictionary in road.cardHollowZones:
		if int(hz["card"]) != number:
			continue
		var side: int = int(hz["side"])
		var zStart: float = maxf(bounds.x, float(hz["start"]))
		var zEnd: float = minf(bounds.y, float(hz["end"]))
		if zEnd - zStart < 0.03:
			continue
		var sideSlots: Array = cardSlotsBySide.get(side, [])
		var ts: Array[float] = [zStart]
		var tStartIdx: int = levelRef.turns.bsearch(zStart + 0.015)
		var tEndIdx: int = levelRef.turns.bsearch(zEnd - 0.015)
		for i: int in range(tStartIdx, tEndIdx):
			ts.append(float(levelRef.turns[i]))
		if number <= 9:
			for slVar: Variant in sideSlots:
				var sl: Dictionary = slVar as Dictionary
				var sA: float = float(sl["start"])
				var sB: float = float(sl["end"])
				if sA > zStart + 0.015 and sA < zEnd - 0.015:
					ts.append(sA)
				if sB > zStart + 0.015 and sB < zEnd - 0.015:
					ts.append(sB)
		ts.append(zEnd)
		ts.sort()
		var cleanTs: Array[float] = []
		for tVal: float in ts:
			if cleanTs.is_empty() or tVal - cleanTs[-1] > 0.025:
				cleanTs.append(tVal)
		var finalTs: Array[float] = []
		for k: int in range(cleanTs.size()):
			finalTs.append(cleanTs[k])
			if k + 1 < cleanTs.size() and cleanTs[k + 1] - cleanTs[k] > 0.21:
				finalTs.append((cleanTs[k] + cleanTs[k + 1]) * 0.5)
		for segIdx: int in range(finalTs.size() - 1):
			var t0: float = finalTs[segIdx]
			var t1: float = finalTs[segIdx + 1]
			var tMid: float = (t0 + t1) * 0.5
			var seamShift0: float = shardSeamShift(number, side, segIdx, finalTs, zStart, zEnd, sideSlots)
			var seamShift1: float = shardSeamShift(number, side, segIdx + 1, finalTs, zStart, zEnd, sideSlots)
			var ptsT: Array[float] = [t0]
			var tkStart: int = ceili((t0 + 0.001) / tornStep)
			var tkEnd: int = floori((t1 - 0.001) / tornStep)
			for tkIdx: int in range(tkStart, tkEnd + 1):
				ptsT.append(float(tkIdx) * tornStep)
			ptsT.append(t1)
			var inPts: Array[Vector3] = []
			var outPts: Array[Vector3] = []
			var maxWidth: float = 0.0
			var dtSpan: float = maxf(t1 - t0, 0.0005)
			for pIdx: int in range(ptsT.size()):
				var tk: float = ptsT[pIdx]
				var baseK: Vector3 = card.to_local(road.sampleAt(tk))
				var spanK: float = road.valueAt(road.spans, tk)
				var outLimK: float = spanK
				if number <= 9:
					for slVar: Variant in sideSlots:
						var sl: Dictionary = slVar as Dictionary
						if tMid >= float(sl["start"]) and tMid <= float(sl["end"]):
							outLimK = minf(outLimK, float(sl["inner"]) - 0.004)
				var inX: float = baseK.x + road.cardHollowEdgeAt(tk, side, number, spanK) + float(side) * 0.003
				var outX: float = baseK.x + float(side) * outLimK
				var wK: float = float(side) * (outX - inX)
				maxWidth = maxf(maxWidth, wK)
				if wK < 0.03:
					outX = inX + float(side) * 0.03
				var uSeg: float = clampf((tk - t0) / dtSpan, 0.0, 1.0)
				var outZ: float = baseK.z + lerpf(seamShift0, seamShift1, uSeg)
				inPts.append(Vector3(inX, 0.0, baseK.z))
				outPts.append(Vector3(outX, 0.0, outZ))
			if maxWidth < 0.14 or inPts.size() < 2:
				continue
			var lastIdx: int = inPts.size() - 1
			var pivot: Vector3 = (inPts[0] + inPts[lastIdx] + outPts[0] + outPts[lastIdx]) * 0.25 - U * 0.12
			var st: SurfaceTool = SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i: int in range(lastIdx):
				var la: Vector3 = inPts[i] - pivot
				var lb: Vector3 = inPts[i + 1] - pivot
				var lc: Vector3 = outPts[i + 1] - pivot
				var ld: Vector3 = outPts[i] - pivot
				addLitQuad(st, la, lb, lc, ld, U, deckTone)
				addLitQuad(st, la - slabDrop, ld - slabDrop, lc - slabDrop, lb - slabDrop, -U, edgeTone * 0.72)
				var nIn: Vector3 = ((lb - la).cross(-U)).normalized() * float(side)
				addLitQuad(st, la, lb, lb - slabDrop, la - slabDrop, nIn, tornInnerTone)
				addLitQuad(st, lc, ld, ld - slabDrop, lc - slabDrop, X * float(side), edgeTone * 0.78)
			var lStartIn: Vector3 = inPts[0] - pivot
			var lStartOut: Vector3 = outPts[0] - pivot
			var lEndIn: Vector3 = inPts[lastIdx] - pivot
			var lEndOut: Vector3 = outPts[lastIdx] - pivot
			addLitQuad(st, lEndIn, lEndOut, lEndOut - slabDrop, lEndIn - slabDrop, -Z, edgeTone * 0.85)
			addLitQuad(st, lStartOut, lStartIn, lStartIn - slabDrop, lStartOut - slabDrop, Z, edgeTone * 0.90)
			var view: MeshInstance3D = MeshInstance3D.new()
			view.name = "Shard_%02d_%d_%d" % [number, side + 1, segIdx]
			view.mesh = st.commit()
			view.material_override = slabMat
			view.position = pivot
			view.visibility_range_end = 182.0
			view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			card.add_child(view)
			var asym: float = 0.045 * float((segIdx + (1 if side > 0 else 0)) % 2)
			var shatterAt: float = maxf(anchorT + (tMid - anchorBase) * 0.22, tMid - leadTime) + asym
			var seedVal: float = float(number * 17 + segIdx * 7 + (side + 2) * 3)
			breakaways.append({
				"node": view,
				"base": pivot,
				"side": side,
				"start": shatterAt,
				"seed": seedVal,
				"outVel": 2.4 + 1.5 * fmod(seedVal * 0.37, 1.0),
				"popVel": 0.95 + 0.75 * fmod(seedVal * 0.53, 1.0),
				"zVel": (fmod(seedVal * 0.71, 1.0) - 0.5) * 2.2,
				"rollVel": 2.2 + 1.4 * fmod(seedVal * 0.43, 1.0),
				"pitchVel": (fmod(seedVal * 0.61, 1.0) - 0.5) * 1.9,
				"yawVel": 0.7 + 0.9 * fmod(seedVal * 0.29, 1.0),
			})
			rivet(card, (inPts[0] + inPts[lastIdx]) * 0.5 + U * 0.08, shatterAt, side, segIdx % 3, true)

func addLitQuad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, norm: Vector3, col: Color) -> void:
	var n: Vector3 = norm.normalized() if norm.length_squared() > 0.0001 else U
	if (b - a).cross(c - a).dot(n) > 0.0:
		var tmp: Vector3 = b
		b = d
		d = tmp
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(d)

func makeCardFallingStops(card: Node3D, number: int, bounds: Vector2) -> void:
	var models: Dictionary[String, ArrayMesh] = {}
	var starts: Array[int] = []
	for ms: int in road.CORNER_STARTS:
		var tMs: float = float(ms) * 0.001
		if tMs >= bounds.x - 0.02 and tMs <= bounds.y + 0.02:
			starts.append(ms)
	var cardIdx: int = number - 1
	if cardIdx >= 4 and cardIdx < road.cardRanges.size():
		var landing: int = levelRef.turns.bsearch(road.cardRanges[cardIdx].x)
		for idx: int in [landing - 2, landing - 1]:
			if idx >= 0 and idx < levelRef.turns.size():
				var msCross: int = roundi(levelRef.turns[idx] * 1000.0)
				if msCross not in starts:
					starts.append(msCross)
	var cardInv: Transform3D = card.transform.affine_inverse()
	var isPart3: bool = number >= 9
	var anchorT: float = 155.14 if isPart3 else 151.50
	var anchorBase: float = 155.24 if isPart3 else 151.55
	var leadTime: float = 0.68 if isPart3 else 0.64
	for stopIdx: int in range(starts.size()):
		var ms: int = starts[stopIdx]
		var i: int = levelRef.turns.bsearch((ms - 0.5) * 0.001)
		if i + 3 >= levelRef.points.size():
			continue
		var t: float = levelRef.turns[i]
		var a: Vector3 = levelRef.points[i + 1]
		var b: Vector3 = levelRef.points[i + 2]
		var c: Vector3 = levelRef.points[i + 3]
		var crossing: bool = a.y != c.y
		b.y = a.y
		c.y = a.y
		var incoming: Vector3 = (c - b).normalized()
		var outgoing: Vector3 = (b - a).normalized()
		var stepIn: float = b.distance_to(c)
		var stepOut: float = b.distance_to(a)
		var gap: float = 1.36
		var sizeIn: float = clampf(stepIn - gap + 0.13, 0.68, 1.62)
		var sizeOut: float = clampf(stepOut - gap + 0.13, 0.68, 1.62)
		var x: float = minf(maxf(gap, stepIn - sizeIn), stepIn - 0.39)
		var z: float = maxf(maxf(gap, stepOut - sizeOut), minf(stepOut - 0.01, 1.56))
		var inner: float = minf(x, maxf(0.95, stepIn - 0.94))
		sizeIn += x - inner
		x = inner
		if crossing:
			x = minf(stepIn - 0.39, 1.62)
			z = minf(stepOut - 0.04, 1.70)
			sizeIn = minf(1.85, stepIn - x + 0.53)
			sizeOut = minf(1.85, stepOut - z + 0.53)
		var pWorld: Vector3 = a + incoming * (x + sizeIn * 0.5) + outgoing * (stepOut - z - sizeOut * 0.5)
		pWorld.y = levelRef.plateauHeightAt(t) - 0.5
		if not road.isPointHollowedOnCard(t, pWorld):
			continue
		var h: float = 0.40
		var size: Vector3 = incoming * sizeIn + outgoing * sizeOut + U * h
		var kind: String = "CardClamp" if crossing else ("Card" if number <= 6 else "TornCard")
		if not models.has(kind):
			models[kind] = Obstacles.sculpt(kind)
		var view: MeshInstance3D = MeshInstance3D.new()
		view.name = "FallStop_%02d_%06d" % [number, ms]
		view.mesh = models[kind]
		view.material_override = paper
		view.visibility_range_end = 182.0
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var worldBasis: Basis = Basis.IDENTITY if size.x >= size.z else Basis(U, PI * 0.5)
		var localScale: Vector3 = size if size.x >= size.z else Vector3(size.z, h, size.x)
		var localPos: Vector3 = cardInv * pWorld
		var localBasis: Basis = (cardInv.basis * worldBasis).orthonormalized()
		view.position = localPos
		view.rotation = localBasis.get_euler()
		view.scale = localScale
		card.add_child(view)
		var dropSide: int = 1 if localPos.x >= 0.0 else -1
		var refT: float = maxf(bounds.x, t)
		var dropAt: float = maxf(anchorT + (refT - anchorBase) * 0.22, refT - leadTime)
		var seedVal: float = float(number * 23 + stopIdx * 11 + 7)
		breakaways.append({
			"node": view,
			"base": localPos,
			"baseRot": view.rotation,
			"side": dropSide,
			"start": dropAt,
			"seed": seedVal,
			"outVel": 2.8 + 1.4 * fmod(seedVal * 0.31, 1.0),
			"popVel": 1.35 + 0.85 * fmod(seedVal * 0.47, 1.0),
			"zVel": (fmod(seedVal * 0.67, 1.0) - 0.5) * 2.0,
			"rollVel": 2.8 + 1.5 * fmod(seedVal * 0.53, 1.0),
			"pitchVel": (fmod(seedVal * 0.37, 1.0) - 0.5) * 2.4,
			"yawVel": 1.1 + 1.0 * fmod(seedVal * 0.29, 1.0),
		})

func makePiece(card: Node3D, number: int, hit: float, side: int, p: Vector3, size: Vector3, roundPlug: bool, slotIndex: int = 0) -> void:
	var plug: StaticBody3D = StaticBody3D.new()
	plug.name = "Paper"
	plug.collision_layer = 0
	plug.collision_mask = 0
	plug.position = p
	card.add_child(plug)
	var center: Vector3 = Vector3.ZERO if roundPlug else X*side*size.x*0.5
	var sheet: Relief = Relief.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.position = center-U*size.y*0.5
	if roundPlug:
		sheet.drum(-U*size.y,1.27,size.y,BONE,40)
		sheet.ring(U*0.008,1.14,0.026,SAND,false,32)
		var disc: CylinderShape3D = CylinderShape3D.new()
		disc.radius = 1.27
		disc.height = size.y
		shape.shape = disc
	else:
		var box: BoxShape3D = BoxShape3D.new()
		box.size = size
		shape.shape = box
	plug.add_child(shape)
	if roundPlug:
		draw(plug,"Veneer",sheet,Vector3.ZERO)
	else:
		var stP: SurfaceTool = SurfaceTool.new()
		stP.begin(Mesh.PRIMITIVE_TRIANGLES)
		var topTone: Color = Color(0.78, 0.70, 0.58)
		var sideTone: Color = Color(0.28, 0.24, 0.20)
		var hx: float = size.x * 0.5
		var hy: float = size.y
		var hz: float = size.z * 0.5
		var pa: Vector3 = center + Vector3(-hx, 0.0, -hz)
		var pb: Vector3 = center + Vector3(hx, 0.0, -hz)
		var pc: Vector3 = center + Vector3(hx, 0.0, hz)
		var pd: Vector3 = center + Vector3(-hx, 0.0, hz)
		var pDrop: Vector3 = U * hy
		addLitQuad(stP, pa, pb, pc, pd, U, topTone)
		addLitQuad(stP, pa - pDrop, pd - pDrop, pc - pDrop, pb - pDrop, -U, sideTone * 0.72)
		addLitQuad(stP, pa, pb, pb - pDrop, pa - pDrop, -Z, sideTone * 0.85)
		addLitQuad(stP, pb, pc, pc - pDrop, pb - pDrop, X, sideTone * 0.82)
		addLitQuad(stP, pc, pd, pd - pDrop, pc - pDrop, Z, sideTone * 0.90)
		addLitQuad(stP, pd, pa, pa - pDrop, pd - pDrop, -X, sideTone * 0.82)
		var veneer: MeshInstance3D = MeshInstance3D.new()
		veneer.name = "Veneer"
		veneer.mesh = stP.commit()
		veneer.material_override = slabMat
		veneer.visibility_range_end = 182.0
		veneer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plug.add_child(veneer)
	var part: Dictionary = {"node":plug,"number":number,"side":side,"start":hit,"base":p}
	if number<=4 or number==5 or number==7:
		var punch: Relief = Relief.new()
		var stamp: Vector3 = Vector3(minf(1.22,size.x*0.78),0.48,minf(0.95,size.z*0.80))
		punch.block(U*0.24,stamp,INK if number<=4 else IRON)
		punch.block(U*0.50,Vector3(stamp.x,0.06,stamp.z),RED)
		part["punch"] = draw(card,"Punch",punch,p+center)
	pieces.append(part)

func makeWheel(card: Node3D, number: int, side: int) -> void:
	var wheel: Relief = Relief.new()
	wheel.drum(-U*0.25,1.41,0.35,RED,20)
	wheel.drum(U*0.1,0.61,0.26,INK)
	wheel.drum(U*0.37,0.27,0.11,LIGHT,8)
	for i: int in range(12):
		var frame: Basis = Basis(U,i*TAU/12.0)
		wheel.block(frame.x*1.49,Vector3(0.39,0.23,0.33),RED,frame)
		if i%3==0:
			wheel.block(frame.x*1.02+U*0.11,Vector3(0.61,0.035,0.15),LIGHT,frame)
	var view: Node3D = draw(card,"Drive",wheel,X*4.18*side-U*1.22)
	wheels.append({"node":view,"stop":157.16+number*0.074,"side":side})

func rivet(card: Node3D, p: Vector3, start: float, side: int, j: int, spark: bool) -> void:
	var detail: Relief = Relief.new()
	if spark:
		detail.block(Vector3.ZERO,Vector3(0.08,0.29,0.067),LIGHT)
	else:
		detail.drum(Vector3.ZERO,0.205,0.13,INK,8)
		detail.drum(U*0.136,0.136,0.051,LIGHT,8)
	var node: MeshInstance3D = draw(card,"Spark" if spark else "Rivet",detail,p)
	var velocity: Vector3 = Vector3((2.2+0.96*j)*side,4.0+1.52*j,(j-1.3)*2.4)
	fasteners.append({"node":node,"base":p,"velocity":velocity,"start":start,"spark":spark})

func surfaceAt(point: Vector3) -> Dictionary:
	for part: Dictionary in pieces:
		if part.number>9 or part.node.collision_layer==0:
			continue
		var hull: CollisionShape3D = part.node.get_child(0)
		var p: Vector3 = hull.to_local(point)
		if hull.shape is CylinderShape3D:
			if Vector2(p.x,p.z).length()>hull.shape.radius:
				continue
		elif absf(p.x)>hull.shape.size.x*0.5 or absf(p.z)>hull.shape.size.z*0.5:
			continue
		point.y = part.node.global_position.y
		return {"found":true,"position":point,"normal":U}
	return {}

func updateWorld(time: float) -> void:
	var active: bool = time>=142.0 and time<162.0
	if not active and not visible:
		return
	if visible != active:
		visible = active
		for grip: Dictionary in jaws:
			grip.node.collision_layer = 4 if active else 0
	if active:
		var hasRoadFeeder: bool = road.has_method("cardFeederState")
		for feeder: Dictionary in cardFeeders:
			var cardNode: Node3D = feeder["node"] as Node3D
			var cardNum: int = int(feeder["number"])
			var cardBounds: Vector2 = feeder["bounds"] as Vector2
			var basePos: Vector3 = feeder["basePos"] as Vector3
			var baseBasis: Basis = feeder["baseBasis"] as Basis
			var feedSide: int = int(feeder["feedSide"])
			var slideOffset: float = 0.0
			var yawJitter: float = 0.0
			var cardVis: bool = true
			if hasRoadFeeder:
				var state: Dictionary = road.call("cardFeederState", cardNum, cardBounds, time) as Dictionary
				cardVis = bool(state.get("visible", true))
				slideOffset = float(state.get("slideOffset", 0.0))
				yawJitter = float(state.get("yawJitter", 0.0))
			else:
				var dt: float = cardBounds.x - time
				if cardNum == 1:
					cardVis = time >= 145.0
					if time < 147.15:
						var u1: float = clampf((time - 146.55) / 0.60, 0.0, 1.0)
						var ease1: float = lerpf(u1, smoothstep(0.0, 1.0, u1), 0.32)
						slideOffset = float(feedSide) * 4.8 * (1.0 - ease1)
				else:
					cardVis = dt <= 2.35
					if dt <= 0.46:
						slideOffset = 0.0
					elif dt >= 1.85:
						slideOffset = float(feedSide) * 4.8
					else:
						var u: float = clampf((1.85 - dt) / (1.85 - 0.46), 0.0, 1.0)
						if cardNum <= 4:
							var p1: float = lerpf(u, smoothstep(0.0, 1.0, u), 0.30)
							slideOffset = float(feedSide) * 4.8 * (1.0 - p1)
						elif cardNum <= 8:
							var p2: float = 0.0
							if u < 0.42:
								p2 = smoothstep(0.0, 0.42, u) * 0.56
							elif u < 0.72:
								var jU: float = (u - 0.42) / 0.30
								var jEnv: float = sin(jU * PI)
								p2 = 0.56 + 0.048 * sin(jU * TAU * 3.5) * jEnv
								yawJitter = float(feedSide) * 0.028 * cos(jU * TAU * 3.0) * jEnv
							else:
								var sU: float = clampf((u - 0.72) / 0.28, 0.0, 1.0)
								p2 = lerpf(0.56, 1.0, smoothstep(0.0, 1.0, sU))
							slideOffset = float(feedSide) * 4.8 * (1.0 - p2)
						else:
							if dt >= 1.16:
								slideOffset = float(feedSide) * 4.8
							elif dt > 0.72:
								var slamU: float = clampf((1.16 - dt) / 0.44, 0.0, 1.0)
								var slamRem: float = 1.0 - slamU
								slideOffset = float(feedSide) * 4.8 * (slamRem * slamRem * slamRem)
							else:
								slideOffset = 0.0
			var prevSlide: float = float(feeder.get("lastSlide", 999.0))
			var prevYaw: float = float(feeder.get("lastYaw", 999.0))
			if cardNode.visible != cardVis or absf(slideOffset - prevSlide) > 0.0001 or absf(yawJitter - prevYaw) > 0.0001:
				feeder["lastSlide"] = slideOffset
				feeder["lastYaw"] = yawJitter
				cardNode.visible = cardVis
				cardNode.position = basePos + road.SIDE * slideOffset
				cardNode.basis = baseBasis * Basis(U, yawJitter) if absf(yawJitter) > 0.0001 else baseBasis
	for item: Dictionary in pieces:
		var part: Node3D = item.node
		var age: float = time-item.start
		var n: int = item.number
		var side: int = item.side
		if n<=9:
			var plate: StaticBody3D = part as StaticBody3D
			var mask: int = 2 if active and age<=0.0 else 0
			if plate.collision_layer!=mask:
				plate.collision_layer = mask
		if not active:
			continue
		part.visible = age<0.90
		if item.has("punch"):
			var stroke: float = smoothstep(-0.14,0.0,age)*(1.0-smoothstep(0.03,0.23,age))
			item.punch.position.y = 1.42-stroke*1.55
			item.punch.visible = age > -0.23 and age<0.21
		if not part.visible:
			continue
		if age < 0.0:
			if n >= 5 and n <= 9 and age > -0.34:
				var qU: float = clampf((age + 0.34) / 0.34, 0.0, 1.0)
				var qPow: float = qU * qU
				var buzz: float = sin(time * 52.0 + float(n * 7 + side)) * 0.025 * qPow
				part.position = item.base + X * (float(side) * 0.08 * qPow) + U * (0.07 * qPow + buzz)
				part.rotation.z = -float(side) * 0.10 * qPow
			else:
				part.position = item.base
				part.rotation.z = 0.0
			continue
		var hinge: float = smoothstep(0.0,0.29 if n==6 else 0.19,age)
		var release: float = 0.34 if n==6 else (0.025 if n<=3 else 0.14)
		var fall: float = maxf(age-release,0.0)
		var angle: float = hinge*(0.34 if n<=3 else 1.52)+fall*2.4
		part.position = item.base- U*(fall*fall*27.0) + X*side*fall*1.62
		part.rotation.z = -side*angle
		if n==9:
			part.rotation.z = side*hinge*1.21
			part.position += X*side*hinge*4.65+U*hinge*0.55
		elif n==5:
			part.position += X*side*hinge*1.78
		elif n==11:
			part.rotation.z = -side*hinge*0.68
			part.position = item.base-U*hinge*0.57
	if not active:
		return
	for shard: Dictionary in breakaways:
		var sView: Node3D = shard["node"] as Node3D
		var sAge: float = time - float(shard["start"])
		var sBase: Vector3 = shard["base"] as Vector3
		var sBaseRot: Vector3 = shard.get("baseRot", Vector3.ZERO) as Vector3
		var sSide: int = int(shard["side"])
		if sAge < -0.40:
			if int(shard.get("lastBucket", -9)) != 0:
				shard["lastBucket"] = 0
				sView.visible = true
				sView.position = sBase
				sView.rotation = sBaseRot
		elif sAge < 0.0:
			shard["lastBucket"] = 1
			sView.visible = true
			var u: float = clampf((sAge + 0.40) / 0.40, 0.0, 1.0)
			var q: float = u * u
			var seedVal: float = float(shard["seed"])
			var buzzY: float = sin(time * 54.0 + seedVal) * 0.032 * q
			var buzzR: float = cos(time * 47.0 + seedVal * 1.3) * 0.045 * q
			sView.position = sBase + Vector3(float(sSide) * 0.10 * q, 0.12 * q + buzzY, 0.0)
			sView.rotation = sBaseRot + Vector3(buzzR, 0.0, -float(sSide) * (0.14 * q + buzzR * 0.6))
		elif sAge < 1.45:
			shard["lastBucket"] = 2
			sView.visible = true
			var popY: float = sAge * float(shard["popVel"]) - sAge * sAge * 24.0
			var kickX: float = float(sSide) * (0.10 + sAge * float(shard["outVel"]) + sAge * sAge * 2.2)
			var kickZ: float = sAge * float(shard["zVel"])
			sView.position = sBase + Vector3(kickX, 0.12 + popY, kickZ)
			sView.rotation = sBaseRot + Vector3(
				sAge * float(shard["pitchVel"]),
				float(sSide) * sAge * float(shard["yawVel"]),
				-float(sSide) * (0.14 + sAge * float(shard["rollVel"]))
			)
		else:
			if int(shard.get("lastBucket", -9)) != 3:
				shard["lastBucket"] = 3
				sView.visible = false
	for grip: Dictionary in jaws:
		var age: float = time-grip.start
		var open: float = 1.0-smoothstep(-0.68,-0.32,age)
		if grip.number==12 or (grip.number==6 and grip.side<0):
			open += smoothstep(0.01,0.24,age)
		grip.node.position = grip.base+X*grip.side*open*1.71
	for wheel: Dictionary in wheels:
		var dt: float = clampf(time-wheel.stop,-0.45,0.0)
		wheel.node.rotation.y = wheel.side*5.3*(minf(time,wheel.stop-0.45)+0.225-dt*dt/0.9)
	for link: Dictionary in belts:
		var slack: float = smoothstep(link.start,link.start+0.4,time)
		var phase: float = PI*(link.index+0.5)/8.0
		link.node.position.y = -0.54-1.92*slack*sin(phase)
		link.node.rotation.x = slack*0.76*cos(phase)
	for bolt: Dictionary in fasteners:
		var elapsed: float = maxf(0.0,time-bolt.start)
		bolt.node.visible = elapsed<0.54 and (elapsed>0.0 or not bolt.spark)
		bolt.node.position = bolt.base + bolt.velocity*elapsed-U*(elapsed*elapsed*24.5)
		bolt.node.rotation.z = elapsed*13.0
	for roll: Dictionary in transfer:
		var advance: float = smoothstep(roll.start,roll.start+0.42,time)
		roll.node.visible = advance>0.0 and advance<1.0
		roll.node.position = Z*roll.length*(0.5-advance)+U*0.35
		roll.node.rotation.x = -advance*17.2
		if roll.number==8:
			inkNumber.visible = advance<0.82
	for shock: Dictionary in shockFrames:
		var sNode: MeshInstance3D = shock["node"] as MeshInstance3D
		var sAge: float = time - float(shock["start"])
		var sDur: float = float(shock["duration"])
		var sOn: bool = sAge >= 0.0 and sAge <= sDur
		sNode.visible = sOn
		if sOn:
			var u: float = clampf(sAge / maxf(sDur, 0.01), 0.0, 1.0)
			var expand: float = 1.0 + u * (0.42 if bool(shock["isPart3"]) else 0.28)
			sNode.scale = Vector3(expand, 1.0 + (1.0 - u) * 0.45, 1.0)
			sNode.position.y = (1.0 - u) * (1.2 if bool(shock["isPart3"]) else 0.7)
