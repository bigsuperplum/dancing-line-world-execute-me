extends Node3D

const ALONG: Vector3 = Vector3(0.7071067812, 0.0, 0.7071067812)
const SIDE: Vector3 = Vector3(-0.7071067812, 0.0, 0.7071067812)
const START_TIME: float = 33.48
const END_TIME: float = 37.22
const DT_GRID: float = 0.02
const DRAW_LEAD: float = 1.00
const DRAW_FRONT_SPAN: float = 0.16
const SINE_UNROLL_END: float = 38.34
const SINE_UNROLL_DUR: float = 0.52
const E02_PAD_TIME: float = 38.25
const RAIL_THICK: float = 0.18
const RAIL_HEIGHT_BASE: float = 0.36
const RAIL_HEIGHT_EXIT: float = 0.52
const COLLISION_HEIGHT: float = 0.90

# True constant-radius mathematical circular arcs in (s, lat) coordinates (s = t * road.speed):
# Both arcs curve convex-right around centers on the left (-SIDE), kissing the Giant Circle Well at t=35.31s.
const LEFT_CENTER_S: float = 356.0
const LEFT_CENTER_LAT: float = -78.0
const LEFT_RADIUS: float = 65.755
const RIGHT_CENTER_S: float = 347.0
const RIGHT_CENTER_LAT: float = -165.0
const RIGHT_RADIUS: float = 158.023
const REF_LAT_AT_35_31: float = -11.0676

const COL_INK: Color = Color("192b45")
const COL_SLATE: Color = Color("4a7ca5")
const COL_CLAY: Color = Color("cb5751")
const COL_GOLD: Color = Color("e8bd70")
const COL_PEARL: Color = Color("f6efe1")
const COL_CYAN: Color = Color("36c8f2")

var level: Node3D
var road: Node3D
var sampleTimes: PackedFloat64Array = []
var leftEdgeLat: PackedFloat64Array = []
var rightEdgeLat: PackedFloat64Array = []
var railMaterial: ShaderMaterial
var crestMaterial: ShaderMaterial
var railView: MeshInstance3D
var crestView: MeshInstance3D

# Live articulated twin-leg drafting compass rig anchored on CreationStage's Giant Circle Well apex
var compassRig: Node3D
var hubApex: Vector3 = Vector3.ZERO
var hubBase: Vector3 = Vector3.ZERO
var leftUpperLeg: MeshInstance3D
var leftCuff: MeshInstance3D
var leftRod: MeshInstance3D
var leftStylus: Node3D
var leftNibHalo: MeshInstance3D
var rightUpperLeg: MeshInstance3D
var rightCuff: MeshInstance3D
var rightRod: MeshInstance3D
var rightStylus: Node3D
var rightNibHalo: MeshInstance3D
var crossBrace: MeshInstance3D
var crossBoss: MeshInstance3D
var leftHaloMat: StandardMaterial3D
var rightHaloMat: StandardMaterial3D
var lastDrawTime: float = -999.0
var lastActorSide: int = 0
var latShift: float = 0.0
var revealActorsResolved: bool = false
var revealedDiamonds: Array[Dictionary] = []
var e02PadHolder: Node3D = null
var e02PadBaseY: float = 0.0
var e02FunnelMesh: MeshInstance3D = null

static func surfaceRevealFrontAt(time: float) -> float:
	var cDraw: float = clampf(time + DRAW_LEAD, START_TIME, END_TIME)
	var unrollStart: float = END_TIME - DRAW_LEAD
	var sUnroll: float = smoothstep(unrollStart, unrollStart + SINE_UNROLL_DUR, time)
	return lerpf(cDraw, SINE_UNROLL_END, sUnroll)

static func lateralShiftForRoad(ownerRoad: Node3D) -> float:
	if ownerRoad == null:
		return 0.0
	return float(ownerRoad.call("lateral", 35.31)) - REF_LAT_AT_35_31

static func arcLatAt(t: float, side: int, roadSpeed: float, shift: float = 0.0) -> float:
	var s: float = clampf(t, START_TIME, END_TIME) * roadSpeed
	if side < 0:
		var ds: float = s - LEFT_CENTER_S
		return LEFT_CENTER_LAT + shift + sqrt(maxf(0.0, LEFT_RADIUS * LEFT_RADIUS - ds * ds))
	var dsR: float = s - RIGHT_CENTER_S
	return RIGHT_CENTER_LAT + shift + sqrt(maxf(0.0, RIGHT_RADIUS * RIGHT_RADIUS - dsR * dsR))

func arcEdgeAt(t: float, side: int) -> float:
	if road == null:
		return 0.0
	return arcLatAt(t, side, float(road.speed), latShift)

func arcOuterAt(t: float, side: int) -> float:
	return arcEdgeAt(t, side) + float(side) * RAIL_THICK

func build(ownerLevel: Node3D, ownerRoad: Node3D) -> void:
	name = "CompassArcCorridor"
	level = ownerLevel
	road = ownerRoad
	latShift = lateralShiftForRoad(ownerRoad)
	sampleArcCurves()
	railMaterial = createRailMaterial()
	crestMaterial = createCrestMaterial()
	buildArcMeshes()
	buildCollisionArcs()
	buildCompassRig()
	updateWorld(0.0, 0.0)

func sampleArcCurves() -> void:
	var count: int = roundi((END_TIME - START_TIME) / DT_GRID) + 1
	sampleTimes.resize(count)
	leftEdgeLat.resize(count)
	rightEdgeLat.resize(count)
	var roadSpeed: float = float(road.speed)
	for i: int in range(count):
		var t: float = END_TIME if i == count - 1 else (START_TIME + float(i) * DT_GRID)
		sampleTimes[i] = t
		var latL: float = arcLatAt(t, -1, roadSpeed, latShift)
		var latR: float = arcLatAt(t, 1, roadSpeed, latShift)
		# Lock terminal seam at 37.22s onto LyricRoad's exact native sine-rail start vertices (0.000m seam gap).
		if i == count - 1:
			var cEnd: float = float(road.valueAt(road.centers, END_TIME))
			var spEnd: float = float(road.valueAt(road.spans, END_TIME))
			latL = cEnd - spEnd
			latR = cEnd + spEnd
		leftEdgeLat[i] = latL
		rightEdgeLat[i] = latR

func sampledEdgeAt(t: float, side: int) -> float:
	var arr: PackedFloat64Array = rightEdgeLat if side > 0 else leftEdgeLat
	if arr.is_empty():
		return arcEdgeAt(t, side)
	if t <= sampleTimes[0]:
		return arr[0]
	if t >= sampleTimes[arr.size() - 1]:
		return arr[arr.size() - 1]
	var f: float = (t - START_TIME) / DT_GRID
	var idx: int = mini(int(floor(f)), arr.size() - 2)
	return lerpf(arr[idx], arr[idx + 1], f - float(idx))

func railHeightAt(t: float) -> float:
	var entry: float = smoothstep(START_TIME, START_TIME + 0.14, t)
	var exitBlend: float = smoothstep(36.70, END_TIME, t)
	var h: float = lerpf(RAIL_HEIGHT_BASE, RAIL_HEIGHT_EXIT, exitBlend)
	return lerpf(0.08, h, entry)

func pointAt(t: float, sideCoord: float, yOffset: float = 0.0) -> Vector3:
	var baseY: float = float(level.plateauHeightAt(t)) - 0.5
	return road.origin + ALONG * (float(road.speed) * t) + SIDE * sideCoord + Vector3.UP * (baseY + yOffset)

func appendQuad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uvA: Vector2, uvB: Vector2, uvC: Vector2, uvD: Vector2, uv2A: Vector2, uv2B: Vector2, uv2C: Vector2, uv2D: Vector2, colA: Color, colB: Color, colC: Color, colD: Color) -> void:
	var n: Vector3 = (c - a).cross(b - a)
	var nrm: Vector3 = n.normalized() if n.length_squared() > 0.0000001 else Vector3.UP
	st.set_normal(nrm)
	st.set_uv(uvA); st.set_uv2(uv2A); st.set_color(colA); st.add_vertex(a)
	st.set_uv(uvB); st.set_uv2(uv2B); st.set_color(colB); st.add_vertex(b)
	st.set_uv(uvC); st.set_uv2(uv2C); st.set_color(colC); st.add_vertex(c)
	st.set_uv(uvA); st.set_uv2(uv2A); st.set_color(colA); st.add_vertex(a)
	st.set_uv(uvC); st.set_uv2(uv2C); st.set_color(colC); st.add_vertex(c)
	st.set_uv(uvD); st.set_uv2(uv2D); st.set_color(colD); st.add_vertex(d)

func buildArcMeshes() -> void:
	var stRail: SurfaceTool = SurfaceTool.new()
	stRail.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stCrest: SurfaceTool = SurfaceTool.new()
	stCrest.begin(Mesh.PRIMITIVE_TRIANGLES)

	var lastIdx: int = sampleTimes.size() - 1
	for side: int in [-1, 1]:
		var sFloat: float = float(side)
		var sCode: float = 0.0 if side < 0 else 1.0
		for i: int in range(lastIdx):
			var t0: float = sampleTimes[i]
			var t1: float = sampleTimes[i + 1]
			var in0: float = leftEdgeLat[i] if side < 0 else rightEdgeLat[i]
			var in1: float = leftEdgeLat[i + 1] if side < 0 else rightEdgeLat[i + 1]
			var out0: float = in0 + sFloat * RAIL_THICK
			var out1: float = in1 + sFloat * RAIL_THICK
			var h0: float = railHeightAt(t0)
			var h1: float = railHeightAt(t1)

			# 1. Crisp grounded contact-shadow hairline flush on the blueprint inner seam (role = 0.0)
			var shIn0: Vector3 = pointAt(t0, in0 - sFloat * 0.055, 0.004)
			var shOut0: Vector3 = pointAt(t0, in0 + sFloat * 0.015, 0.004)
			var shIn1: Vector3 = pointAt(t1, in1 - sFloat * 0.055, 0.004)
			var shOut1: Vector3 = pointAt(t1, in1 + sFloat * 0.015, 0.004)
			var cSh: Color = Color(0.0, sCode, 0.0, 0.0)
			appendQuad(stRail, shIn0, shIn1, shOut1, shOut0,
				Vector2(0.0, t0), Vector2(0.0, t1), Vector2(1.0, t1), Vector2(1.0, t0),
				Vector2(sFloat, 0.0), Vector2(sFloat, 0.0), Vector2(sFloat, 0.0), Vector2(sFloat, 0.0),
				cSh, cSh, cSh, cSh)

			# 2. Slender 0.18m architectural drafting rail profile (exact match to 37.22s native outer rail)
			var pBIn0: Vector3 = pointAt(t0, in0, 0.0)
			var pBIn1: Vector3 = pointAt(t1, in1, 0.0)
			var pTIn0: Vector3 = pointAt(t0, in0, h0)
			var pTIn1: Vector3 = pointAt(t1, in1, h1)
			var pTOut0: Vector3 = pointAt(t0, out0, h0)
			var pTOut1: Vector3 = pointAt(t1, out1, h1)
			var pBOut0: Vector3 = pointAt(t0, out0, 0.0)
			var pBOut1: Vector3 = pointAt(t1, out1, 0.0)

			# Color channels: r=role (0.35 inner face, 0.65 outer face, 0.95 top protractor cap), g=sideCode, b=hFrac, a=h
			var cInBot0: Color = Color(0.35, sCode, 0.0, h0)
			var cInBot1: Color = Color(0.35, sCode, 0.0, h1)
			var cInTop0: Color = Color(0.35, sCode, 1.0, h0)
			var cInTop1: Color = Color(0.35, sCode, 1.0, h1)
			var cOutBot0: Color = Color(0.65, sCode, 0.0, h0)
			var cOutBot1: Color = Color(0.65, sCode, 0.0, h1)
			var cOutTop0: Color = Color(0.65, sCode, 1.0, h0)
			var cOutTop1: Color = Color(0.65, sCode, 1.0, h1)
			var cCap0: Color = Color(0.95, sCode, 1.0, h0)
			var cCap1: Color = Color(0.95, sCode, 1.0, h1)

			# Inner vertical drafting face
			appendQuad(stRail, pBIn0, pBIn1, pTIn1, pTIn0,
				Vector2(0.0, t0), Vector2(0.0, t1), Vector2(1.0, t1), Vector2(1.0, t0),
				Vector2(sFloat, 0.0), Vector2(sFloat, 0.0), Vector2(sFloat, h1), Vector2(sFloat, h0),
				cInBot0, cInBot1, cInTop1, cInTop0)
			# Outer vertical flank
			appendQuad(stRail, pBOut0, pTOut0, pTOut1, pBOut1,
				Vector2(0.0, t0), Vector2(1.0, t0), Vector2(1.0, t1), Vector2(0.0, t1),
				Vector2(sFloat, 0.0), Vector2(sFloat, h0), Vector2(sFloat, h1), Vector2(sFloat, 0.0),
				cOutBot0, cOutTop0, cOutTop1, cOutBot1)
			# Precision graduated protractor top cap
			appendQuad(stRail, pTIn0, pTIn1, pTOut1, pTOut0,
				Vector2(0.0, t0), Vector2(0.0, t1), Vector2(1.0, t1), Vector2(1.0, t0),
				Vector2(sFloat, h0), Vector2(sFloat, h1), Vector2(sFloat, h1), Vector2(sFloat, h0),
				cCap0, cCap1, cCap1, cCap0)

			# Entry end cap (exit at 37.22s welds directly into LyricRoad's 37.22s native outer sine rail)
			if i == 0:
				appendQuad(stRail, pBIn0, pTIn0, pTOut0, pBOut0,
					Vector2(0.0, t0), Vector2(1.0, t0), Vector2(1.0, t0), Vector2(0.0, t0),
					Vector2(sFloat, 0.0), Vector2(sFloat, h0), Vector2(sFloat, h0), Vector2(sFloat, 0.0),
					cOutBot0, cCap0, cCap0, cOutBot0)

			# 3. Slender beveled luminous drafting-ink ridge sitting cleanly along the rail centerline
			var mid0: float = in0 + sFloat * (RAIL_THICK * 0.5)
			var mid1: float = in1 + sFloat * (RAIL_THICK * 0.5)
			var crestHalfW: float = 0.028
			var crestRise0: float = lerpf(0.032, 0.010, smoothstep(36.88, END_TIME, t0))
			var crestRise1: float = lerpf(0.032, 0.010, smoothstep(36.88, END_TIME, t1))
			var cL0: Vector3 = pointAt(t0, mid0 - crestHalfW, h0 + 0.002)
			var cR0: Vector3 = pointAt(t0, mid0 + crestHalfW, h0 + 0.002)
			var cT0: Vector3 = pointAt(t0, mid0, h0 + crestRise0)
			var cL1: Vector3 = pointAt(t1, mid1 - crestHalfW, h1 + 0.002)
			var cR1: Vector3 = pointAt(t1, mid1 + crestHalfW, h1 + 0.002)
			var cT1: Vector3 = pointAt(t1, mid1, h1 + crestRise1)
			var cc0: Color = Color(1.0, sCode, 1.0, h0)
			var cc1: Color = Color(1.0, sCode, 1.0, h1)
			appendQuad(stCrest, cL0, cL1, cT1, cT0,
				Vector2(0.0, t0), Vector2(0.0, t1), Vector2(0.5, t1), Vector2(0.5, t0),
				Vector2(sFloat, h0), Vector2(sFloat, h1), Vector2(sFloat, h1 + crestRise1), Vector2(sFloat, h0 + crestRise0),
				cc0, cc1, cc1, cc0)
			appendQuad(stCrest, cT0, cT1, cR1, cR0,
				Vector2(0.5, t0), Vector2(0.5, t1), Vector2(1.0, t1), Vector2(1.0, t0),
				Vector2(sFloat, h0 + crestRise0), Vector2(sFloat, h1 + crestRise1), Vector2(sFloat, h1), Vector2(sFloat, h0),
				cc0, cc1, cc1, cc0)

	railView = MeshInstance3D.new()
	railView.name = "CompassArcRailsMesh"
	railView.mesh = stRail.commit()
	railView.material_override = railMaterial
	railView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	railView.visibility_range_end = 165.0
	add_child(railView)

	crestView = MeshInstance3D.new()
	crestView.name = "CompassArcCrestMesh"
	crestView.mesh = stCrest.commit()
	crestView.material_override = crestMaterial
	crestView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crestView.visibility_range_end = 165.0
	add_child(crestView)

func buildCollisionArcs() -> void:
	# Watertight Layer-4 outer-perimeter arc collision shells mounted directly on road.body.
	var faces: PackedVector3Array = PackedVector3Array()
	var lastIdx: int = sampleTimes.size() - 1
	for side: int in [-1, 1]:
		var sFloat: float = float(side)
		for i: int in range(lastIdx):
			var t0: float = sampleTimes[i]
			var t1: float = sampleTimes[i + 1]
			var in0: float = leftEdgeLat[i] if side < 0 else rightEdgeLat[i]
			var in1: float = leftEdgeLat[i + 1] if side < 0 else rightEdgeLat[i + 1]
			var out0: float = in0 + sFloat * RAIL_THICK
			var out1: float = in1 + sFloat * RAIL_THICK
			var a0: Vector3 = pointAt(t0, in0, 0.0)
			var a1: Vector3 = pointAt(t1, in1, 0.0)
			var b0: Vector3 = pointAt(t0, in0, COLLISION_HEIGHT)
			var b1: Vector3 = pointAt(t1, in1, COLLISION_HEIGHT)
			var c0: Vector3 = pointAt(t0, out0, COLLISION_HEIGHT)
			var c1: Vector3 = pointAt(t1, out1, COLLISION_HEIGHT)
			var d0: Vector3 = pointAt(t0, out0, 0.0)
			var d1: Vector3 = pointAt(t1, out1, 0.0)
			faces.append_array(PackedVector3Array([a0, a1, b1, a0, b1, b0]))
			faces.append_array(PackedVector3Array([b0, b1, c1, b0, c1, c0]))
			faces.append_array(PackedVector3Array([c0, c1, d1, c0, d1, d0]))
			if i == 0:
				faces.append_array(PackedVector3Array([a0, b0, c0, a0, c0, d0]))
			if i == lastIdx - 1:
				faces.append_array(PackedVector3Array([d1, c1, b1, d1, b1, a1]))

	var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.name = "CompassArcCorridorCollider"
	collider.shape = shape
	road.body.add_child(collider)

func makeEnamelMaterial(col: Color, roughnessVal: float = 0.42, metallicVal: float = 0.25, emissionStrength: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = roughnessVal
	mat.metallic = metallicVal
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if emissionStrength > 0.001:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = emissionStrength
	return mat

func makeGlowMaterial(col: Color) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat

func makeUnitRodMesh(width: float, height: float) -> BoxMesh:
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(width, height, 1.0)
	return bm

func buildStylusAssembly(nodeName: String, accentCol: Color, glowCol: Color) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = nodeName

	var inkMat: StandardMaterial3D = makeEnamelMaterial(COL_INK, 0.48, 0.30, 0.0)
	var goldMat: StandardMaterial3D = makeEnamelMaterial(COL_GOLD, 0.26, 0.65, 0.12)
	var accentMat: StandardMaterial3D = makeEnamelMaterial(accentCol, 0.34, 0.20, 0.30)
	var tipMat: StandardMaterial3D = makeEnamelMaterial(COL_PEARL.lerp(glowCol, 0.55), 0.16, 0.05, 1.35)

	# Precision conical graphite nib touching the rail crest at local Y = 0
	var tipCone: CylinderMesh = CylinderMesh.new()
	tipCone.top_radius = 0.075
	tipCone.bottom_radius = 0.012
	tipCone.height = 0.22
	tipCone.radial_segments = 12
	var tipView: MeshInstance3D = MeshInstance3D.new()
	tipView.mesh = tipCone
	tipView.position = Vector3(0.0, 0.11, 0.0)
	tipView.material_override = tipMat
	tipView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tipView)

	# Upper dark drafting-ink pen barrel + brass chuck ring + accent sleeve
	var barrelMesh: CylinderMesh = CylinderMesh.new()
	barrelMesh.top_radius = 0.095
	barrelMesh.bottom_radius = 0.082
	barrelMesh.height = 0.44
	barrelMesh.radial_segments = 14
	var barrelView: MeshInstance3D = MeshInstance3D.new()
	barrelView.mesh = barrelMesh
	barrelView.position = Vector3(0.0, 0.44, 0.0)
	barrelView.material_override = inkMat
	barrelView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(barrelView)

	var collarMesh: CylinderMesh = CylinderMesh.new()
	collarMesh.top_radius = 0.135
	collarMesh.bottom_radius = 0.135
	collarMesh.height = 0.11
	collarMesh.radial_segments = 14
	var collarView: MeshInstance3D = MeshInstance3D.new()
	collarView.mesh = collarMesh
	collarView.position = Vector3(0.0, 0.26, 0.0)
	collarView.material_override = goldMat
	collarView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(collarView)

	var bandMesh: CylinderMesh = CylinderMesh.new()
	bandMesh.top_radius = 0.12
	bandMesh.bottom_radius = 0.12
	bandMesh.height = 0.14
	bandMesh.radial_segments = 14
	var bandView: MeshInstance3D = MeshInstance3D.new()
	bandView.mesh = bandMesh
	bandView.position = Vector3(0.0, 0.56, 0.0)
	bandView.material_override = accentMat
	bandView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bandView)

	# Brass spherical hinge joint at top of stylus (y = 0.68m) where telescoping leg connects
	var jointMesh: SphereMesh = SphereMesh.new()
	jointMesh.radius = 0.14
	jointMesh.height = 0.28
	jointMesh.radial_segments = 12
	jointMesh.rings = 6
	var jointView: MeshInstance3D = MeshInstance3D.new()
	jointView.mesh = jointMesh
	jointView.position = Vector3(0.0, 0.68, 0.0)
	jointView.material_override = goldMat
	jointView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(jointView)

	# Luminous flat drafting-ink contact halo ring around nib tip
	var haloTorus: TorusMesh = TorusMesh.new()
	haloTorus.inner_radius = 0.20
	haloTorus.outer_radius = 0.30
	haloTorus.rings = 24
	haloTorus.ring_segments = 6
	var haloMat: StandardMaterial3D = makeGlowMaterial(Color(glowCol.r, glowCol.g, glowCol.b, 0.92))
	var haloView: MeshInstance3D = MeshInstance3D.new()
	haloView.mesh = haloTorus
	haloView.position = Vector3(0.0, 0.03, 0.0)
	haloView.material_override = haloMat
	haloView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(haloView)

	return {"root": root, "halo": haloView, "haloMat": haloMat}

func buildCompassRig() -> void:
	# Anchor exact apex onto CreationStage's Giant Circle Well top brass sphere (t=35.31s, 4.37m outside left edge).
	hubBase = road.edgeAt(35.31, -1) - SIDE * 4.37
	hubApex = hubBase + Vector3.UP * 5.04

	compassRig = Node3D.new()
	compassRig.name = "DraftingCompassRig"
	add_child(compassRig)

	var clayMat: StandardMaterial3D = makeEnamelMaterial(COL_CLAY, 0.38, 0.22, 0.12)
	var slateMat: StandardMaterial3D = makeEnamelMaterial(COL_SLATE, 0.38, 0.28, 0.10)
	var goldMat: StandardMaterial3D = makeEnamelMaterial(COL_GOLD, 0.26, 0.68, 0.14)

	leftUpperLeg = MeshInstance3D.new()
	leftUpperLeg.name = "CompassInnerSleeve"
	leftUpperLeg.mesh = makeUnitRodMesh(0.24, 0.24)
	leftUpperLeg.material_override = clayMat
	leftUpperLeg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	compassRig.add_child(leftUpperLeg)

	leftCuff = MeshInstance3D.new()
	leftCuff.name = "CompassInnerCuff"
	leftCuff.mesh = makeUnitRodMesh(0.29, 0.29)
	leftCuff.material_override = makeEnamelMaterial(COL_INK, 0.40, 0.35, 0.0)
	leftCuff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	compassRig.add_child(leftCuff)

	leftRod = MeshInstance3D.new()
	leftRod.name = "CompassInnerRod"
	leftRod.mesh = makeUnitRodMesh(0.145, 0.145)
	leftRod.material_override = goldMat
	leftRod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	compassRig.add_child(leftRod)

	rightUpperLeg = MeshInstance3D.new()
	rightUpperLeg.name = "CompassOuterSleeve"
	rightUpperLeg.mesh = makeUnitRodMesh(0.24, 0.24)
	rightUpperLeg.material_override = slateMat
	rightUpperLeg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	compassRig.add_child(rightUpperLeg)

	rightCuff = MeshInstance3D.new()
	rightCuff.name = "CompassOuterCuff"
	rightCuff.mesh = makeUnitRodMesh(0.29, 0.29)
	rightCuff.material_override = makeEnamelMaterial(COL_INK, 0.40, 0.35, 0.0)
	rightCuff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	compassRig.add_child(rightCuff)

	rightRod = MeshInstance3D.new()
	rightRod.name = "CompassOuterRod"
	rightRod.mesh = makeUnitRodMesh(0.145, 0.145)
	rightRod.material_override = goldMat
	rightRod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	compassRig.add_child(rightRod)

	crossBrace = MeshInstance3D.new()
	crossBrace.name = "CompassDividerBrace"
	crossBrace.mesh = makeUnitRodMesh(0.11, 0.11)
	crossBrace.material_override = goldMat
	crossBrace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	compassRig.add_child(crossBrace)

	var bossMesh: CylinderMesh = CylinderMesh.new()
	bossMesh.top_radius = 0.20
	bossMesh.bottom_radius = 0.20
	bossMesh.height = 0.16
	bossMesh.radial_segments = 14
	crossBoss = MeshInstance3D.new()
	crossBoss.name = "CompassDividerNut"
	crossBoss.mesh = bossMesh
	crossBoss.material_override = makeEnamelMaterial(COL_INK, 0.42, 0.35, 0.0)
	crossBoss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	compassRig.add_child(crossBoss)

	var leftBuilt: Dictionary = buildStylusAssembly("InnerArcStylus", COL_CLAY, Color("ff7a52"))
	leftStylus = leftBuilt["root"] as Node3D
	leftNibHalo = leftBuilt["halo"] as MeshInstance3D
	leftHaloMat = leftBuilt["haloMat"] as StandardMaterial3D
	compassRig.add_child(leftStylus)

	var rightBuilt: Dictionary = buildStylusAssembly("OuterArcStylus", COL_SLATE, COL_CYAN)
	rightStylus = rightBuilt["root"] as Node3D
	rightNibHalo = rightBuilt["halo"] as MeshInstance3D
	rightHaloMat = rightBuilt["haloMat"] as StandardMaterial3D
	compassRig.add_child(rightStylus)

func orientRod(view: MeshInstance3D, fromPos: Vector3, toPos: Vector3) -> void:
	var delta: Vector3 = toPos - fromPos
	var dist: float = delta.length()
	if dist < 0.002:
		view.visible = false
		return
	view.visible = true
	var dir: Vector3 = delta / dist
	var upHint: Vector3 = Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.96 else Vector3.UP
	var b: Basis = Basis.looking_at(dir, upHint)
	view.transform = Transform3D(b * Basis.from_scale(Vector3(1.0, 1.0, dist)), (fromPos + toPos) * 0.5)

func updateCompassRig(time: float, beat: float) -> void:
	if not is_instance_valid(compassRig):
		return
	var rigActive: bool = time >= 31.3 and time <= 38.0
	compassRig.visible = rigActive
	if not rigActive:
		return

	var drawT: float = clampf(time + DRAW_LEAD, START_TIME, END_TIME)
	var arriveU: float = smoothstep(31.82, 32.48, time)
	var departU: float = smoothstep(36.30, 37.22, time)
	var activeInk: float = arriveU * (1.0 - smoothstep(36.22, 36.42, time))

	var liftY: float = 1.65 * (1.0 - arriveU) + 2.85 * departU
	var hAtNib: float = railHeightAt(drawT)

	# Target nib positions right on top of the left and right circular arc rail centerlines
	var targetL: Vector3 = pointAt(drawT, sampledEdgeAt(drawT, -1) - RAIL_THICK * 0.5, hAtNib + liftY)
	var targetR: Vector3 = pointAt(drawT, sampledEdgeAt(drawT, 1) + RAIL_THICK * 0.5, hAtNib + liftY)

	# Before arrival, fold slightly toward the hub; after completion, fold gracefully back over the left well
	var parkL: Vector3 = hubBase + Vector3(0.0, 0.65, 0.0) + SIDE * 2.2 - ALONG * 2.4
	var parkR: Vector3 = hubBase + Vector3(0.0, 0.90, 0.0) + SIDE * 3.6 + ALONG * 1.8
	var nibL: Vector3 = targetL.lerp(parkL, departU * 0.72)
	var nibR: Vector3 = targetR.lerp(parkR, departU * 0.72)

	leftStylus.position = nibL
	rightStylus.position = nibR

	var jointL: Vector3 = nibL + Vector3.UP * 0.68
	var jointR: Vector3 = nibR + Vector3.UP * 0.68
	var sleeveEndL: Vector3 = hubApex.lerp(jointL, 0.54)
	var sleeveEndR: Vector3 = hubApex.lerp(jointR, 0.54)
	var cuffStartL: Vector3 = hubApex.lerp(jointL, 0.51)
	var cuffStartR: Vector3 = hubApex.lerp(jointR, 0.51)

	orientRod(leftUpperLeg, hubApex, sleeveEndL)
	orientRod(leftCuff, cuffStartL, hubApex.lerp(jointL, 0.56))
	orientRod(leftRod, hubApex.lerp(jointL, 0.44), jointL)
	orientRod(rightUpperLeg, hubApex, sleeveEndR)
	orientRod(rightCuff, cuffStartR, hubApex.lerp(jointR, 0.56))
	orientRod(rightRod, hubApex.lerp(jointR, 0.44), jointR)

	var braceL: Vector3 = hubApex.lerp(jointL, 0.36)
	var braceR: Vector3 = hubApex.lerp(jointR, 0.36)
	orientRod(crossBrace, braceL, braceR)
	crossBoss.position = (braceL + braceR) * 0.5

	var haloShow: bool = activeInk > 0.02
	leftNibHalo.visible = haloShow
	rightNibHalo.visible = haloShow
	if haloShow:
		var pulseScale: float = 0.88 + 0.22 * sin(time * 16.0) + 0.14 * beat
		leftNibHalo.scale = Vector3(pulseScale, 1.0, pulseScale)
		rightNibHalo.scale = Vector3(pulseScale, 1.0, pulseScale)
		leftHaloMat.albedo_color.a = 0.90 * activeInk
		rightHaloMat.albedo_color.a = 0.90 * activeInk

func createRailMaterial() -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;

uniform float songTime = 0.0;
uniform float drawFront = 33.30;
uniform float beat = 0.0;

varying float v_t;
varying float v_role;
varying float v_side;
varying float v_hFrac;
varying float v_drawU;
varying float v_tipFlare;

void vertex() {
	float t = UV.y;
	float role = COLOR.r;
	float side = UV2.x;
	float localY = UV2.y;

	// Live compass-nib extrusion: emerges strictly behind the moving nib (0 stub ahead), 100% locked >=0.50s before player.
	float drawU = smoothstep(drawFront + 0.015, drawFront - 0.12, t);
	float tipFlare = exp(-pow((t - (drawFront - 0.03)) / 0.10, 2.0)) * step(33.44, drawFront) * (1.0 - smoothstep(37.24, 37.36, drawFront));

	if (role > 0.12) {
		VERTEX.y -= localY * (1.0 - drawU);
	}

	v_t = t;
	v_role = role;
	v_side = side;
	v_hFrac = COLOR.b;
	v_drawU = drawU;
	v_tipFlare = tipFlare;
}

void fragment() {
	if (v_t > drawFront + 0.015 || v_drawU < 0.015) {
		discard;
	}
	float t = v_t;
	// Role 0.0: crisp grounded dark blueprint contact-shadow hairline on inner seam
	if (v_role < 0.12) {
		ALBEDO = vec3(0.024, 0.052, 0.102);
		ROUGHNESS = 0.92;
		METALLIC = 0.0;
		EMISSION = vec3(0.0);
	} else {
		float sDist = t * 9.899495;
		float exitMix = smoothstep(36.84, 37.22, t);

		// Protractor degree ticks etched procedurally along the curved top cap & inner face (0 texture samples)
		float minorTick = 1.0 - smoothstep(0.04, 0.10, abs(fract(sDist / 0.45) - 0.5));
		float majorTick = 1.0 - smoothstep(0.025, 0.07, abs(fract(sDist / 2.25) - 0.5));
		float groove = 1.0 - smoothstep(0.03, 0.075, abs(v_hFrac - 0.52));

		// Match LyricSurface 37.22s native outer sine rail colors at exit (col = base*0.34, light = (0.025,0.39,0.62))
		vec3 exitBody = vec3(0.218, 0.269, 0.289);
		vec3 exitLight = vec3(0.025, 0.39, 0.62);

		vec3 bodyCol = mix(vec3(0.062, 0.118, 0.210), exitBody, exitMix);
		vec3 innerAccent = v_side < 0.0 ? vec3(0.80, 0.22, 0.20) : vec3(0.02, 0.36, 0.62);
		vec3 goldTick = vec3(0.96, 0.80, 0.42);
		vec3 accent = mix(innerAccent, exitLight, exitMix);

		float isInner = smoothstep(0.20, 0.30, v_role) * (1.0 - smoothstep(0.50, 0.58, v_role));
		float isTop = smoothstep(0.82, 0.90, v_role);
		float isOuter = smoothstep(0.54, 0.62, v_role) * (1.0 - isTop);

		float topBevel = smoothstep(0.76, 1.0, v_hFrac);
		float tickMask = (minorTick * 0.30 + majorTick * 0.78) * (1.0 - exitMix * 0.75);
		float pulse = exp(-abs(t - songTime) * 4.5);

		vec3 col = bodyCol;
		if (isInner > 0.5) {
			col = mix(bodyCol, accent, 0.45 + 0.35 * topBevel);
			col = mix(col, goldTick, (groove * 0.42 + majorTick * 0.38) * (1.0 - exitMix * 0.75));
		} else if (isTop > 0.5) {
			vec3 capBase = mix(mix(vec3(0.11, 0.19, 0.30), accent, 0.72), exitLight, exitMix);
			col = mix(capBase, goldTick, tickMask * 0.74);
		} else if (isOuter > 0.5) {
			col = mix(bodyCol * 0.82, exitBody, exitMix);
		}

		// Fresh incandescent ink flare right beneath the sweeping compass stylus nib
		vec3 flareCol = v_side < 0.0 ? vec3(1.0, 0.74, 0.46) : vec3(0.56, 0.92, 1.0);
		col = mix(col, flareCol, clamp(v_tipFlare * 0.70, 0.0, 1.0));

		float emitAmt = (isTop * mix(0.42, 0.84, exitMix) + isInner * (0.18 + 0.14 * topBevel) + pulse * 0.10 + beat * 0.05);
		ALBEDO = col;
		ROUGHNESS = mix(0.46, 0.22, max(isTop, topBevel));
		METALLIC = mix(0.26, 0.12, isTop);
		EMISSION = bodyCol * 0.05 + accent * emitAmt + goldTick * (majorTick * isTop * 0.26 * (1.0 - exitMix)) + flareCol * (v_tipFlare * 0.95);
	}
}
"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	return mat

func createCrestMaterial() -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, unshaded;

uniform float songTime = 0.0;
uniform float drawFront = 33.30;
uniform float beat = 0.0;

varying float v_t;
varying float v_side;
varying float v_drawU;
varying float v_tipFlare;

void vertex() {
	float t = UV.y;
	float localY = UV2.y;
	float drawU = smoothstep(drawFront + 0.015, drawFront - 0.12, t);
	float tipFlare = exp(-pow((t - (drawFront - 0.03)) / 0.10, 2.0)) * step(33.44, drawFront) * (1.0 - smoothstep(37.24, 37.36, drawFront));
	VERTEX.y -= localY * (1.0 - drawU);
	v_t = t;
	v_side = UV2.x;
	v_drawU = drawU;
	v_tipFlare = tipFlare;
}

void fragment() {
	if (v_t > drawFront + 0.015 || v_drawU < 0.015) {
		discard;
	}
	float t = v_t;
	float exitMix = smoothstep(36.84, 37.22, t);
	vec3 exitCyan = vec3(0.04, 0.52, 0.84);
	vec3 arcCol = v_side < 0.0 ? vec3(0.95, 0.32, 0.26) : vec3(0.08, 0.62, 0.90);
	vec3 col = mix(arcCol, exitCyan, exitMix);
	float flow = 0.90 + 0.15 * pow(0.5 + 0.5 * sin(t * 14.0 - songTime * 6.0), 3.0);
	float nearHead = exp(-abs(t - songTime) * 4.5);
	vec3 flareCol = vec3(1.0, 0.92, 0.70);
	vec3 finalCol = col * (flow + nearHead * 0.16 + beat * 0.06);
	finalCol = mix(finalCol, flareCol * 1.25, clamp(v_tipFlare * 0.78, 0.0, 1.0));
	ALBEDO = finalCol;
}
"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	return mat

func resolveRevealActors() -> void:
	if revealActorsResolved or not is_instance_valid(level):
		return
	var collectiblesVar: Variant = level.get("collectibles")
	var padVisualsVar: Variant = level.get("jumpPadVisuals")
	if not (collectiblesVar is Array) or not (padVisualsVar is Dictionary):
		return
	var collectiblesArr: Array = collectiblesVar as Array
	var padVisualsDict: Dictionary = padVisualsVar as Dictionary
	if collectiblesArr.is_empty() or padVisualsDict.is_empty():
		return

	revealedDiamonds.clear()
	for entry: Variant in collectiblesArr:
		if not (entry is Node) or not is_instance_valid(entry):
			continue
		var behavior: Node = entry as Node
		if str(behavior.get("kind")) != "diamond":
			continue
		var tGem: float = float(behavior.get_meta("song_time", -1.0))
		if tGem < START_TIME or tGem > E02_PAD_TIME + 0.05:
			continue
		var triggerArea: Node = behavior.get_parent()
		var holder: Node3D = triggerArea.get_parent() as Node3D if is_instance_valid(triggerArea) else null
		if is_instance_valid(holder):
			revealedDiamonds.append({
				"holder": holder,
				"time": tGem,
				"baseY": holder.position.y,
			})

	e02PadHolder = null
	for padKey: Variant in padVisualsDict.keys():
		var padNode: Node3D = padVisualsDict[padKey] as Node3D
		if is_instance_valid(padNode) and padNode.name.contains("E02"):
			e02PadHolder = padNode
			e02PadBaseY = padNode.position.y
			break
	if not is_instance_valid(e02PadHolder):
		var levelRoad: Node3D = level.get("road") as Node3D
		if is_instance_valid(levelRoad):
			var fallbackPad: Node3D = levelRoad.get_node_or_null("JumpPadVisual01_E02") as Node3D
			if is_instance_valid(fallbackPad):
				e02PadHolder = fallbackPad
				e02PadBaseY = fallbackPad.position.y

	e02FunnelMesh = null
	var funnelRoot: Node = level.get("cliffEdgeFunnel") as Node
	if is_instance_valid(funnelRoot):
		e02FunnelMesh = funnelRoot.find_child("CliffFunnelMesh_E02", true, false) as MeshInstance3D

	revealActorsResolved = true

func syncRevealedActors(time: float) -> void:
	resolveRevealActors()
	if not revealActorsResolved:
		return
	var front: float = surfaceRevealFrontAt(time)
	for entry: Dictionary in revealedDiamonds:
		var holder: Node3D = entry["holder"] as Node3D
		if not is_instance_valid(holder):
			continue
		var tGem: float = float(entry["time"])
		var baseY: float = float(entry["baseY"])
		var uGem: float = clampf((front - (tGem + 0.03)) / 0.24, 0.0, 1.0)
		if uGem <= 0.001:
			holder.visible = false
			holder.scale = Vector3(0.01, 0.01, 0.01)
			holder.position.y = baseY - 0.18
		elif uGem >= 0.999:
			holder.visible = true
			holder.scale = Vector3.ONE
			holder.position.y = baseY
		else:
			var easeOut: float = 1.0 - pow(1.0 - uGem, 3.0)
			var overshoot: float = sin(uGem * PI) * 0.14
			var sc: float = maxf(0.01, easeOut + overshoot)
			holder.visible = true
			holder.scale = Vector3(sc, sc, sc)
			holder.position.y = baseY - 0.18 * (1.0 - easeOut) + 0.08 * sin(uGem * PI)

	if is_instance_valid(e02PadHolder) or is_instance_valid(e02FunnelMesh):
		var uPad: float = clampf((front - 38.06) / 0.24, 0.0, 1.0)
		if is_instance_valid(e02PadHolder):
			if uPad <= 0.001:
				e02PadHolder.visible = false
				e02PadHolder.scale = Vector3(0.01, 0.01, 0.01)
				e02PadHolder.position.y = e02PadBaseY - 0.12
			elif uPad >= 0.999:
				e02PadHolder.visible = true
				e02PadHolder.scale = Vector3.ONE
				e02PadHolder.position.y = e02PadBaseY
			else:
				var easePad: float = 1.0 - pow(1.0 - uPad, 3.0)
				var scPad: float = maxf(0.01, easePad)
				e02PadHolder.visible = true
				e02PadHolder.scale = Vector3(scPad, scPad, scPad)
				e02PadHolder.position.y = e02PadBaseY - 0.12 * (1.0 - easePad)
		if is_instance_valid(e02FunnelMesh):
			e02FunnelMesh.visible = uPad > 0.001

func updateWorld(time: float, beat: float) -> void:
	var isActive: bool = time >= 30.2 and time <= 42.5
	if isActive:
		syncRevealedActors(time)
		lastActorSide = 0
	else:
		var actorSide: int = -1 if time < 30.2 else 1
		if actorSide != lastActorSide:
			syncRevealedActors(time)
			lastActorSide = actorSide
	visible = isActive
	if not isActive:
		return
	var drawFront: float = clampf(time + DRAW_LEAD, START_TIME - 0.08, END_TIME + 0.18)
	if is_instance_valid(railMaterial):
		railMaterial.set_shader_parameter("songTime", time)
		railMaterial.set_shader_parameter("drawFront", drawFront)
		railMaterial.set_shader_parameter("beat", beat)
	if is_instance_valid(crestMaterial):
		crestMaterial.set_shader_parameter("songTime", time)
		crestMaterial.set_shader_parameter("drawFront", drawFront)
		crestMaterial.set_shader_parameter("beat", beat)
	updateCompassRig(time, beat)
	lastDrawTime = drawFront
