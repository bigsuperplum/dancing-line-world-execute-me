extends Node3D

const ALONG: Vector3 = Vector3(0.7071067812, 0.0, 0.7071067812)
const SIDE: Vector3 = Vector3(-0.7071067812, 0.0, 0.7071067812)
const SQRT2: float = 1.4142135624
const SPEED: float = 14.0
const WALL_FRONT_BACK: float = 0.06
const WALL_REAR_BACK: float = 0.46
const WALL_HEIGHT: float = 0.44
const COLLISION_HEIGHT: float = 0.56
const CHEEK_WIDTH: float = 0.20
const CHEEK_HEIGHT: float = 0.30
const MIN_WING_FRONT: float = 0.35

var levelRef: Node3D
var roadRef: Node3D
var funnelMaterial: ShaderMaterial
var wingCount: int = 0
var cheekCount: int = 0
var eventCount: int = 0

func build(ownerLevel: Node3D) -> void:
	name = "CliffEdgeFunnel"
	levelRef = ownerLevel
	roadRef = ownerLevel.mvGameplay as Node3D
	if roadRef == null:
		return
	funnelMaterial = createFunnelMaterial()
	wingCount = 0
	cheekCount = 0
	eventCount = 0

	var events: Array = levelRef.airborneEvents
	for evIdx: int in range(events.size()):
		var ev: Dictionary = events[evIdx] as Dictionary
		if shouldGuardEvent(ev):
			if buildEventFunnel(evIdx, ev):
				eventCount += 1
	updateWorld(0.0)

func updateWorld(time: float) -> void:
	if funnelMaterial != null:
		funnelMaterial.set_shader_parameter(&"songTime", time)

static func shouldGuardEvent(ev: Dictionary) -> bool:
	var evKind: String = str(ev.get("kind", ""))
	if evKind == "island_hop" or evKind == "pillar_hop" or evKind == "alone_hop":
		return false
	if evKind == "drop":
		return true
	if evKind in ["jump", "micro_hop", "ascent", "soaring_leap"]:
		return true
	return float(ev.get("launchVelocity", 0.0)) > 0.001

func createFunnelMaterial() -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_back;

uniform float songTime = 0.0;

const vec3 SIDE = vec3(-0.7071067812, 0.0, 0.7071067812);

varying vec3 v_col;
varying float v_emissive;
varying float v_bright;
varying float v_eventT;
varying float v_role;

void applyRoll(inout vec3 v, inout vec3 n, float u, float ang) {
	if (abs(ang) <= 0.0001) {
		return;
	}
	float c = cos(ang);
	float s = sin(ang);
	v += SIDE * (u * (c - 1.0));
	v.y += u * s;
	float ns = dot(n, SIDE);
	float ny = n.y;
	n += SIDE * (ns * (c - 1.0) - ny * s);
	n.y = ns * s + ny * c;
}

void vertex() {
	float u = UV.x;
	float t = UV.y;
	float ahead = t - songTime;
	float lockStd = smoothstep(0.42, 0.78, ahead);

	// Match LyricSurface.gdshader ahead-only deck deformations so embankments stay locked to the road.
	if (t > 11.18 && t < 14.05) {
		float e6 = smoothstep(11.18, 11.65, t) * (1.0 - smoothstep(13.75, 14.05, t));
		VERTEX.y -= 2.6 * smoothstep(2.25, 4.40, ahead) * smoothstep(11.20, 12.30, t) * (1.0 - smoothstep(13.80, 14.05, t));
		float roll6 = 0.384 * sin((t - 11.22) * 3.70) * smoothstep(1.48, 2.75, ahead) * e6;
		applyRoll(VERTEX, NORMAL, u, roll6);
	}
	if (t > 37.18 && t < 40.82) {
		float e10 = smoothstep(37.18, 37.42, t) * (1.0 - smoothstep(40.55, 40.82, t));
		float tangDamp = 1.0 - smoothstep(38.68, 39.15, t) * smoothstep(38.60, 39.10, songTime);
		float ph10 = t * 5.8 - songTime * 4.4;
		float amp10 = e10 * tangDamp * lockStd;
		VERTEX.y += 0.58 * sin(ph10) * amp10;
		VERTEX += SIDE * (0.46 * cos(ph10) * amp10);
	}
	if (t > 81.45 && t < 85.18) {
		float e22 = smoothstep(81.45, 81.85, t) * (1.0 - smoothstep(84.78, 85.18, t)) * lockStd;
		float purr = sin(t * 9.2 - songTime * 11.5) * (0.65 + 0.35 * sin(songTime * 4.2));
		VERTEX.y += 0.14 * purr * e22;
	}

	v_col = COLOR.rgb;
	v_role = COLOR.a;
	v_emissive = UV2.x;
	v_bright = UV2.y;
	v_eventT = t;
}

void fragment() {
	float topSheen = smoothstep(0.45, 0.95, NORMAL.y);
	float dt = v_eventT - songTime;
	float approach = smoothstep(3.4, 0.30, dt) * (1.0 - smoothstep(0.25, 1.20, -dt));
	if (v_emissive > 0.5) {
		float pulse = 0.92 + 0.14 * approach + 0.06 * topSheen;
		vec3 darkCol = v_col * (0.98 + 0.08 * approach);
		vec3 paperCol = v_col * (0.86 + 0.10 * approach);
		vec3 emitCol = mix(darkCol, paperCol, v_bright);
		ALBEDO = emitCol;
		ROUGHNESS = mix(0.32, 0.46, v_bright);
		METALLIC = mix(0.10, 0.04, v_bright);
		EMISSION = v_col * mix(0.46, 0.14, v_bright) * pulse;
	} else if (v_role < 0.25) {
		// Ground contact shadow plinth skirt
		ALBEDO = v_col;
		ROUGHNESS = 0.92;
		METALLIC = 0.0;
		EMISSION = vec3(0.0);
	} else {
		// Architectural chamfered wall body
		ALBEDO = v_col * (0.90 + 0.18 * topSheen);
		ROUGHNESS = mix(0.44, 0.62, v_bright);
		METALLIC = mix(0.26, 0.08, v_bright);
		EMISSION = v_col * mix(0.10, 0.02, v_bright) * (0.75 + 0.25 * approach);
	}
}
"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	return mat

func eventPalette(evId: String, evKind: String, startTime: float) -> Dictionary:
	var theme: Dictionary = levelRef.artDirectionAt(startTime)
	var bgCol: Color = theme.get("background", Color("0c121a")) as Color
	var isBright: bool = bgCol.get_luminance() > 0.52
	var brightFlag: float = 1.0 if isBright else 0.0
	if evKind == "drop":
		match evId:
			"E01":
				return {"base": Color("1e3847"), "accent": Color("3cdcd2"), "bright": 0.0}
			"E03":
				return {"base": Color("223a5c"), "accent": Color("f2b846"), "bright": 0.15}
			"E04A":
				return {"base": Color("473c54"), "accent": Color("ebb04c"), "bright": 0.35}
			"E04B", "E04C":
				return {"base": Color("4f453d"), "accent": Color("248f82"), "bright": 0.92}
			"E05":
				return {"base": Color("1b1d36"), "accent": Color("8d82d6"), "bright": 0.0}
			"E13":
				return {"base": Color("28203d"), "accent": Color("e66235"), "bright": 0.88}
			_:
				return {"base": Color("223a4a"), "accent": Color("3cdcd2"), "bright": brightFlag}

	var isOrangePad: bool = (evId == "E02" or evId == "E04D")
	if isOrangePad:
		if evId == "E02":
			return {"base": Color("263448"), "accent": Color("f07622"), "bright": 0.92}
		return {"base": Color("35483a"), "accent": Color("ee6b1c"), "bright": 0.95}

	var obsCol: Color = theme.get("obstacle", Color("2d3848")) as Color
	var baseCol: Color = obsCol.darkened(0.32)
	if evId == "E06":
		baseCol = Color("2a1326")
	elif startTime >= 131.0 and startTime <= 147.0:
		baseCol = Color("1d2638")
	return {"base": baseCol, "accent": Color("34d4dc"), "bright": brightFlag}

func deckBoundsAt(t: float) -> Vector2:
	var c: float = float(roadRef.valueAt(roadRef.centers, t))
	var sp: float = float(roadRef.valueAt(roadRef.spans, t))
	var br: int = int(roadRef.bridgeAt(t))
	if br >= 0:
		var prof: Vector2 = roadRef.bridgeProfile(t, br)
		c += prof.x
		sp = prof.y
	elif t >= 146.73 and t < 147.80:
		var profObs: Vector2 = roadRef.obsRunwayProfile(t)
		c += profObs.x
		sp = profObs.y
	elif t >= 192.68:
		var profWalk: Vector2 = roadRef.walkProfile(t)
		c += profWalk.x
		sp = profWalk.y
	var leftSide: float = c + float(roadRef.sheetEdge(t, -1, sp))
	var rightSide: float = c + float(roadRef.sheetEdge(t, 1, sp))
	return Vector2(leftSide, rightSide)

func isPointBlockedByRoadObstacles(worldPos: Vector3, margin: float) -> bool:
	var rBodies: Array = roadRef.obstacleBodies
	for bVar: Variant in rBodies:
		if not (bVar is StaticBody3D):
			continue
		var body: StaticBody3D = bVar as StaticBody3D
		if not is_instance_valid(body):
			continue
		var inv: Transform3D = body.global_transform.affine_inverse()
		var localP: Vector3 = inv * worldPos
		for child: Node in body.get_children():
			if not (child is CollisionShape3D):
				continue
			var col: CollisionShape3D = child as CollisionShape3D
			if col.disabled or col.shape == null:
				continue
			var rel: Vector3 = localP - col.position
			if col.shape is BoxShape3D:
				var half: Vector3 = (col.shape as BoxShape3D).size * 0.5 + Vector3(margin, margin, margin)
				if absf(rel.x) <= half.x and absf(rel.y) <= half.y and absf(rel.z) <= half.z:
					return true
			elif col.shape is CylinderShape3D:
				var cyl: CylinderShape3D = col.shape as CylinderShape3D
				var rLim: float = cyl.radius + margin
				if absf(rel.y) <= cyl.height * 0.5 + margin and (rel.x * rel.x + rel.z * rel.z) <= rLim * rLim:
					return true
	return false

func findOtherBank5() -> Dictionary:
	for stage: Node3D in roadRef.stages:
		if not is_instance_valid(stage):
			continue
		var unionsVar: Variant = stage.get("unions")
		if not (unionsVar is Array):
			continue
		for itemVar: Variant in unionsVar as Array:
			if not (itemVar is Dictionary):
				continue
			var item: Dictionary = itemVar as Dictionary
			var nodeVar: Variant = item.get("node")
			if nodeVar is StaticBody3D and (nodeVar as StaticBody3D).name == "OtherBank5":
				var bankBody: StaticBody3D = nodeVar as StaticBody3D
				var closedOrigin: Vector3 = item.get("origin", bankBody.position) as Vector3
				var parentNode: Node3D = bankBody.get_parent() as Node3D
				var closedGlobalPos: Vector3 = parentNode.to_global(closedOrigin) if parentNode != null else closedOrigin
				var closedGlobalXform: Transform3D = Transform3D(bankBody.global_transform.basis, closedGlobalPos)
				return {"node": bankBody, "closedXform": closedGlobalXform}
	return {}

func vertexUVForWorld(wp: Vector3) -> Vector2:
	var tWorld: float = (wp - roadRef.origin).dot(ALONG) / float(roadRef.speed)
	var uRel: float = (wp - roadRef.origin).dot(SIDE) - float(roadRef.valueAt(roadRef.centers, clampf(tWorld, 0.0, float(roadRef.endTime))))
	return Vector2(uRel, tWorld)

func addQuad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normalHint: Vector3, col: Color, emissiveFlag: float, brightFlag: float, worldA: Vector3, worldB: Vector3, worldC: Vector3, worldD: Vector3) -> void:
	var n: Vector3 = normalHint.normalized() if normalHint.length_squared() > 0.000001 else Vector3.UP
	var uvA: Vector2 = vertexUVForWorld(worldA)
	var uvB: Vector2 = vertexUVForWorld(worldB)
	var uvC: Vector2 = vertexUVForWorld(worldC)
	var uvD: Vector2 = vertexUVForWorld(worldD)
	var uv2Val: Vector2 = Vector2(emissiveFlag, brightFlag)
	st.set_normal(n)
	st.set_color(col)
	st.set_uv2(uv2Val)
	if (c - a).cross(b - a).dot(n) >= 0.0:
		st.set_uv(uvA); st.add_vertex(a)
		st.set_uv(uvB); st.add_vertex(b)
		st.set_uv(uvC); st.add_vertex(c)
		st.set_uv(uvA); st.add_vertex(a)
		st.set_uv(uvC); st.add_vertex(c)
		st.set_uv(uvD); st.add_vertex(d)
	else:
		st.set_uv(uvA); st.add_vertex(a)
		st.set_uv(uvC); st.add_vertex(c)
		st.set_uv(uvB); st.add_vertex(b)
		st.set_uv(uvA); st.add_vertex(a)
		st.set_uv(uvD); st.add_vertex(d)
		st.set_uv(uvC); st.add_vertex(c)

func appendPrism(st: SurfaceTool, wPts: Array[Vector3], y0: float, y1: float, col: Color, emissiveFlag: float, brightFlag: float, invXform: Transform3D, hasXform: bool) -> void:
	# wPts is 4 planar corner points [p0, p1, p2, p3] at y = 0 in CCW order when viewed from +Y
	var bW: Array[Vector3] = []
	var tW: Array[Vector3] = []
	var bL: Array[Vector3] = []
	var tL: Array[Vector3] = []
	for i: int in range(4):
		var wb: Vector3 = Vector3(wPts[i].x, y0, wPts[i].z)
		var wt: Vector3 = Vector3(wPts[i].x, y1, wPts[i].z)
		bW.append(wb)
		tW.append(wt)
		bL.append(invXform * wb if hasXform else wb)
		tL.append(invXform * wt if hasXform else wt)
	var upN: Vector3 = (invXform.basis * Vector3.UP).normalized() if hasXform else Vector3.UP
	# Top face
	addQuad(st, tL[0], tL[1], tL[2], tL[3], upN, col, emissiveFlag, brightFlag, tW[0], tW[1], tW[2], tW[3])
	# 4 vertical side faces
	var centerW: Vector3 = (wPts[0] + wPts[1] + wPts[2] + wPts[3]) * 0.25
	for i: int in range(4):
		var j: int = (i + 1) % 4
		var edgeDir: Vector3 = wPts[j] - wPts[i]
		edgeDir.y = 0.0
		if edgeDir.length_squared() < 0.000001:
			continue
		var outN: Vector3 = Vector3(edgeDir.z, 0.0, -edgeDir.x).normalized()
		var edgeMid: Vector3 = (wPts[i] + wPts[j]) * 0.5
		if outN.dot(edgeMid - centerW) < 0.0:
			outN = -outN
		var nL: Vector3 = (invXform.basis * outN).normalized() if hasXform else outN
		addQuad(st, bL[i], bL[j], tL[j], tL[i], nL, col, emissiveFlag, brightFlag, bW[i], bW[j], tW[j], tW[i])

func appendBoxPrism(st: SurfaceTool, centerXZ: Vector3, dirX: Vector3, dirZ: Vector3, halfX: float, halfZ: float, y0: float, y1: float, col: Color, emissiveFlag: float, brightFlag: float, invXform: Transform3D, hasXform: bool) -> void:
	var pts: Array[Vector3] = [
		centerXZ - dirX * halfX - dirZ * halfZ,
		centerXZ + dirX * halfX - dirZ * halfZ,
		centerXZ + dirX * halfX + dirZ * halfZ,
		centerXZ - dirX * halfX + dirZ * halfZ,
	]
	appendPrism(st, pts, y0, y1, col, emissiveFlag, brightFlag, invXform, hasXform)

func addConvexPrismCollider(parentBody: StaticBody3D, wPts: Array[Vector3], y0: float, y1: float, invXform: Transform3D, hasXform: bool) -> void:
	var verts: PackedVector3Array = PackedVector3Array()
	for i: int in range(4):
		var wb: Vector3 = Vector3(wPts[i].x, y0, wPts[i].z)
		var wt: Vector3 = Vector3(wPts[i].x, y1, wPts[i].z)
		verts.append(invXform * wb if hasXform else wb)
		verts.append(invXform * wt if hasXform else wt)
	var shape: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	shape.points = verts
	var col: CollisionShape3D = CollisionShape3D.new()
	col.shape = shape
	parentBody.add_child(col)

func insetTrapezoid(pts: Array[Vector3], insetAlong: float, insetSide: float) -> Array[Vector3]:
	# pts = [frontOuter, frontInner, backInner, backOuter]
	var out: Array[Vector3] = []
	var c: Vector3 = (pts[0] + pts[1] + pts[2] + pts[3]) * 0.25
	var sideVec0: Vector3 = (pts[1] - pts[0])
	sideVec0.y = 0.0
	var sideDir: Vector3 = sideVec0.normalized() if sideVec0.length_squared() > 0.0001 else SIDE
	for i: int in range(4):
		var p: Vector3 = pts[i]
		var toC: Vector3 = c - p
		toC.y = 0.0
		var alongSgn: float = 1.0 if toC.dot(ALONG) >= 0.0 else -1.0
		var sideSgn: float = 1.0 if toC.dot(sideDir) >= 0.0 else -1.0
		var moved: Vector3 = p + ALONG * (alongSgn * insetAlong) + sideDir * (sideSgn * insetSide)
		# Clamp so we never invert narrow wedges
		if (moved - c).dot(p - c) < 0.0:
			moved = c.lerp(p, 0.25)
		out.append(moved)
	return out

func buildWingGeometry(st: SurfaceTool, colBody: StaticBody3D, frontOuter: Vector3, frontInner: Vector3, backInner: Vector3, backOuter: Vector3, deckY: float, baseCol: Color, accentCol: Color, brightFlag: float, pillarH: float, addPillar: bool, invXform: Transform3D, hasXform: bool) -> void:
	var pts: Array[Vector3] = [frontOuter, frontInner, backInner, backOuter]
	addConvexPrismCollider(colBody, pts, deckY, deckY + COLLISION_HEIGHT, invXform, hasXform)

	var shadowCol: Color = Color(baseCol.r * 0.42, baseCol.g * 0.42, baseCol.b * 0.42, 0.10)
	var bodyCol: Color = Color(baseCol.r, baseCol.g, baseCol.b, 1.0)
	var grooveCol: Color = Color(baseCol.r * 0.62, baseCol.g * 0.62, baseCol.b * 0.62, 1.0)
	var glowCol: Color = Color(accentCol.r, accentCol.g, accentCol.b, 1.0)

	# 1. Grounded contact skirt apron
	var apronPts: Array[Vector3] = [
		frontOuter + ALONG * 0.025,
		frontInner + ALONG * 0.025,
		backInner - ALONG * 0.035,
		backOuter - ALONG * 0.035,
	]
	appendPrism(st, apronPts, deckY + 0.002, deckY + 0.026, shadowCol, 0.0, brightFlag, invXform, hasXform)

	# 2. Architectural main wall plinth (0.00..0.34m)
	appendPrism(st, pts, deckY, deckY + 0.34, bodyCol, 0.0, brightFlag, invXform, hasXform)

	# 3. Recessed shadow reveal band (0.34..0.38m)
	var revealPts: Array[Vector3] = insetTrapezoid(pts, 0.02, 0.02)
	appendPrism(st, revealPts, deckY + 0.34, deckY + 0.38, grooveCol, 0.0, brightFlag, invXform, hasXform)

	# 4. Crisp luminous top crest bar (0.38..0.44m)
	var crestPts: Array[Vector3] = insetTrapezoid(pts, 0.035, 0.035)
	appendPrism(st, crestPts, deckY + 0.38, deckY + WALL_HEIGHT, glowCol, 1.0, brightFlag, invXform, hasXform)

	# 5. Architectural structural ribs along long wings (prevents plain flat-bar look)
	var spanVec: Vector3 = frontOuter - frontInner
	spanVec.y = 0.0
	var wingSpanLen: float = spanVec.length()
	if wingSpanLen >= 1.65:
		var sideOutDir: Vector3 = spanVec.normalized()
		var ribCount: int = mini(5, int(floor(wingSpanLen / 1.45)))
		for rIdx: int in range(1, ribCount + 1):
			var frac: float = float(rIdx) / float(ribCount + 1)
			var ribFront: Vector3 = frontInner.lerp(frontOuter, frac)
			var ribBack: Vector3 = backInner.lerp(backOuter, frac)
			var ribCenter: Vector3 = (ribFront + ribBack) * 0.5
			var ribLenA: float = clampf((ribFront - ribBack).length() * 0.5 + 0.02, 0.14, 0.23)
			appendBoxPrism(st, ribCenter, sideOutDir, ALONG, 0.065, ribLenA, deckY + 0.02, deckY + 0.37, grooveCol, 0.0, brightFlag, invXform, hasXform)

	# 6. Gateway inner portal pylon right at the 45-degree chamfered mouth
	if addPillar:
		var cheekDir: Vector3 = backInner - frontInner
		cheekDir.y = 0.0
		var cheekLen: float = cheekDir.length()
		var sideOutDir: Vector3 = spanVec.normalized() if wingSpanLen > 0.001 else SIDE
		if cheekLen >= 0.22 and wingSpanLen >= 0.30:
			var cDir: Vector3 = cheekDir.normalized()
			var pDepth: float = minf(0.14, wingSpanLen * 0.38)
			var pHalfL: float = minf(0.20, cheekLen * 0.44)
			var pCenter: Vector3 = (frontInner + backInner) * 0.5 + sideOutDir * pDepth
			appendBoxPrism(st, pCenter, sideOutDir, cDir, pDepth, pHalfL, deckY, deckY + pillarH - 0.07, bodyCol, 0.0, brightFlag, invXform, hasXform)
			appendBoxPrism(st, pCenter, sideOutDir, cDir, pDepth * 0.88, pHalfL * 0.88, deckY + pillarH - 0.07, deckY + pillarH, glowCol, 1.0, brightFlag, invXform, hasXform)
			# Crisp luminous vertical beacon stripe on the gateway-facing cheek
			var stripeCenter: Vector3 = (frontInner + backInner) * 0.5 + sideOutDir * 0.015
			appendBoxPrism(st, stripeCenter, sideOutDir, cDir, 0.022, minf(0.055, pHalfL * 0.45), deckY + 0.08, deckY + pillarH - 0.07, glowCol, 1.0, brightFlag, invXform, hasXform)

func buildEventFunnel(evIdx: int, ev: Dictionary) -> bool:
	var evId: String = str(ev.get("id", "E%02d" % evIdx))
	var evKind: String = str(ev.get("kind", "jump"))
	var evStart: float = float(ev["start"])
	var gapStart: float = float(ev["gapStart"])
	var gapEnd: float = float(ev["gapEnd"])
	var padHalfW: float = float(ev["padHalfWidth"])
	var isDrop: bool = (evKind == "drop")
	var deckY: float = float(ev["startY"]) - 0.5

	var turns: PackedFloat64Array = levelRef.turns
	var prevIdx: int = turns.bsearch(gapStart, false) - 1
	var prevTurnT: float = turns[prevIdx] if prevIdx >= 0 else 0.0
	var dtGap: float = maxf(0.05, gapStart - prevTurnT)
	var approachLenM: float = dtGap * SPEED

	var segIdx: int = clampi(turns.bsearch(evStart, false), 0, levelRef.segmentVelocities.size() - 1)
	var segVel: Vector3 = levelRef.segmentVelocities[segIdx]
	var fwd: Vector3 = Vector3(segVel.x, 0.0, segVel.z)
	if fwd.length_squared() < 0.0001:
		fwd = Vector3.RIGHT if segIdx % 2 == 0 else Vector3.BACK
	fwd = fwd.normalized()
	var fwdSideSign: float = -1.0 if absf(fwd.x) > absf(fwd.z) else 1.0
	var perpAxis: Vector3 = Vector3.UP.cross(fwd).normalized()
	if perpAxis.dot(SIDE) < 0.0:
		perpAxis = -perpAxis

	var tSample: float = maxf(0.0, gapStart - 0.01)
	var routeGap: Vector3 = levelRef.routePosition(gapStart)
	var routeSideGap: float = (routeGap - roadRef.origin).dot(SIDE)
	var bounds: Vector2 = deckBoundsAt(tSample)
	var wingMinRel: float = bounds.x - routeSideGap
	var wingMaxRel: float = bounds.y - routeSideGap

	# Check landing deck width so takeoff opening guarantees landing on narrow runways (e.g., E11)
	var tLand: float = minf(float(levelRef.duration) - 0.05, gapEnd + 0.04)
	var landBounds: Vector2 = deckBoundsAt(tLand)
	var landRouteSide: float = (levelRef.routePosition(tLand) - roadRef.origin).dot(SIDE)
	var landMinPerp: float = minf(landRouteSide - landBounds.x, landBounds.y - landRouteSide) / SQRT2

	var baseGatePerp: float = 1.40 if isDrop else 1.38
	var gateHalfPerp: float = clampf(minf(baseGatePerp, minf(padHalfW - 0.35, landMinPerp - 0.22)), 1.28, 1.42)
	var openHalfLip: float = gateHalfPerp * SQRT2

	var hasOuterRail: bool = float(roadRef.railHeight(tSample)) > 0.0 or int(roadRef.dynamicRailCorridorAt(tSample)) >= 0
	var outerInset: float = 0.24 if hasOuterRail else 0.08
	var pal: Dictionary = eventPalette(evId, evKind, evStart)
	var baseCol: Color = pal["base"] as Color
	var accentCol: Color = pal["accent"] as Color
	var brightFlag: float = float(pal["bright"])
	var pillarH: float = 0.48 if evId == "E02" else 0.54

	# Determine parent node for moving decks (E03 dropDeck, E04B TomatoUpperSlice)
	var attachParent: Node3D = self
	var isE03DropDeck: bool = is_instance_valid(roadRef.dropDeck) and absf(gapStart - 57.37) < 0.15
	var isTomatoUpper: bool = false
	if not roadRef.tomatoSlice.is_empty():
		var tomStart: float = float(roadRef.tomatoSlice.get("start", -1.0))
		var tomEnd: float = float(roadRef.tomatoSlice.get("end", -1.0))
		if gapStart >= tomStart and gapStart <= tomEnd + 0.02 and is_instance_valid(roadRef.tomatoSlice.get("view")):
			isTomatoUpper = true
	if isE03DropDeck:
		attachParent = roadRef.dropDeck as Node3D
	elif isTomatoUpper:
		attachParent = roadRef.tomatoSlice["view"] as Node3D

	var cFront: float = -fwdSideSign * WALL_FRONT_BACK
	var cBack: float = -fwdSideSign * WALL_REAR_BACK
	var alongBase: float = float(roadRef.speed) * gapStart

	var sideWings: Array[Dictionary] = []
	for sideSign: int in [-1, 1]:
		var sFloat: float = float(sideSign)
		var outerRel: float = (wingMinRel + outerInset) if sideSign < 0 else (wingMaxRel - outerInset)
		var innerFrontRel: float = cFront + sFloat * openHalfLip
		var frontSpan: float = sFloat * (outerRel - innerFrontRel)
		if frontSpan >= MIN_WING_FRONT:
			sideWings.append({
				"sideSign": sideSign,
				"sFloat": sFloat,
				"outerRel": outerRel,
				"innerFrontRel": innerFrontRel,
			})

	# When the takeoff floor is already compressed tightly around the pad/drop mouth (exposed cliff < 0.35m on both sides),
	# skip all cliff embankments and approach cheeks so the narrowed runway speaks clearly on its own.
	if sideWings.is_empty():
		if isE03DropDeck:
			buildE03OtherBankWing(gapStart, routeSideGap, bounds.y - routeSideGap, deckY, baseCol, accentCol, brightFlag)
			return true
		return false

	var holder: Node3D = Node3D.new()
	holder.name = "CliffFunnel_%02d_%s" % [evIdx, evId]
	attachParent.add_child(holder)

	var colBody: StaticBody3D = StaticBody3D.new()
	colBody.name = "CliffFunnelBody_%s" % evId
	colBody.collision_layer = 4
	colBody.collision_mask = 0
	colBody.set_meta("route_barrier", true)
	colBody.set_meta("barrier_style", "cliff-edge-funnel")
	colBody.set_meta("event_id", evId)
	holder.add_child(colBody)

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hasVisualMesh: bool = false

	for wingSpec: Dictionary in sideWings:
		var sFloat: float = float(wingSpec["sFloat"])
		var outerRel: float = float(wingSpec["outerRel"])
		var innerFrontRel: float = float(wingSpec["innerFrontRel"])
		var innerBackRel: float = cBack + sFloat * openHalfLip

		var bBackEff: float = WALL_REAR_BACK
		var backSpan: float = sFloat * (outerRel - innerBackRel)
		if backSpan < 0.08:
			# Clamp rear depth smoothly if outer deck edge is tight on a narrow wing
			var denom: float = sFloat * (-fwdSideSign)
			if denom > 0.0:
				bBackEff = clampf((sFloat * (outerRel - (sFloat * openHalfLip)) - 0.08) / denom, WALL_FRONT_BACK + 0.14, WALL_REAR_BACK)
			else:
				bBackEff = WALL_FRONT_BACK + 0.14
			innerBackRel = (-fwdSideSign * bBackEff) + sFloat * openHalfLip
			if sFloat * (outerRel - innerBackRel) < 0.06:
				outerRel = innerBackRel + sFloat * 0.06

		var pFrontOuter: Vector3 = roadRef.origin + ALONG * (alongBase - WALL_FRONT_BACK) + SIDE * (routeSideGap + outerRel)
		var pFrontInner: Vector3 = roadRef.origin + ALONG * (alongBase - WALL_FRONT_BACK) + SIDE * (routeSideGap + innerFrontRel)
		var pBackInner: Vector3 = roadRef.origin + ALONG * (alongBase - bBackEff) + SIDE * (routeSideGap + innerBackRel)
		var pBackOuter: Vector3 = roadRef.origin + ALONG * (alongBase - bBackEff) + SIDE * (routeSideGap + outerRel)

		buildWingGeometry(st, colBody, pFrontOuter, pFrontInner, pBackInner, pBackOuter, deckY, baseCol, accentCol, brightFlag, pillarH, true, Transform3D.IDENTITY, false)
		hasVisualMesh = true
		wingCount += 1

	# Approach short guide cheeks along -fwd (visual+physical on jump pads outside SineWaveCorridor; physical-only inside WorldArt visual rails on drops)
	var hasSineCorridor: bool = (roadRef.get_node_or_null("SineWaveCorridor") != null) and gapStart >= 37.20 and gapStart <= 47.05
	var prevGapEndT: float = -10.0
	if evIdx > 0:
		prevGapEndT = float((levelRef.airborneEvents[evIdx - 1] as Dictionary).get("gapEnd", -10.0))

	if not hasSineCorridor:
		var cheekW: float = 0.16 if isDrop else CHEEK_WIDTH
		var latCenter: float = 1.48 if isDrop else (gateHalfPerp + cheekW * 0.5)
		var cheekVisual: bool = not isDrop
		var maxCheekLen: float = 2.85 if not isDrop else 3.20

		for sideSign: int in [-1, 1]:
			var sFloat: float = float(sideSign)
			# Exact s along fwd where the cheek center seats cleanly into the back of the cliff embankment
			var sEnd: float = (-(WALL_REAR_BACK - 0.08) - sFloat * latCenter * perpAxis.dot(ALONG)) / 0.7071067812
			var isTurnSide: bool = (sFloat * (-fwdSideSign) > 0.0)
			# On the turn-coming side, stop strictly ahead of the +90ms late-turn corner (1.26m past prevTurn + 0.18m buffer)
			var minSAllowed: float = -(approachLenM - 1.44) if isTurnSide else -(approachLenM - 0.35)
			var sStart: float = maxf(sEnd - maxCheekLen, minSAllowed)
			if sEnd - sStart < 0.52:
				continue

			var validPts: Array[Vector3] = []
			var validS: Array[float] = []
			var steps: int = maxi(4, ceili((sEnd - sStart) / 0.18))
			for k: int in range(steps + 1):
				var frac: float = float(k) / float(steps)
				var sDist: float = lerpf(sStart, sEnd, frac)
				var wp: Vector3 = Vector3(routeGap.x, deckY, routeGap.z) + fwd * sDist + perpAxis * (sFloat * latCenter)
				var tP: float = (wp - roadRef.origin).dot(ALONG) / float(roadRef.speed)
				if tP <= prevGapEndT + 0.08 or tP >= gapStart - (WALL_FRONT_BACK + 0.10) / float(roadRef.speed):
					continue
				if levelRef.inGap(tP):
					continue
				var dBounds: Vector2 = deckBoundsAt(clampf(tP, 0.0, float(roadRef.endTime)))
				var sideP: float = (wp - roadRef.origin).dot(SIDE)
				if sideP < dBounds.x + 0.22 or sideP > dBounds.y - 0.22:
					continue
				var halfBoxXZ: Vector2 = Vector2(cheekW * 0.5, cheekW * 0.5)
				if not levelRef.boxClearsAllRouteSegments(Vector2(wp.x, wp.z), halfBoxXZ, gateHalfPerp - 0.08):
					continue
				if isPointBlockedByRoadObstacles(Vector3(wp.x, deckY + 0.22, wp.z), 0.26):
					continue
				validPts.append(wp)
				validS.append(sDist)

			# Pick longest contiguous run attached nearest to the cliff gate jamb
			var runA: int = -1
			var runB: int = -1
			var curA: int = 0
			for vi: int in range(validPts.size()):
				if vi > 0 and (validS[vi] - validS[vi - 1]) > 0.42:
					curA = vi
				if vi - curA >= 1:
					if runA < 0 or validS[vi] >= validS[runB]:
						runA = curA
						runB = vi
			if runA >= 0 and runB > runA:
				var pA: Vector3 = validPts[runA]
				var pB: Vector3 = validPts[runB]
				var runLen: float = Vector2(pB.x - pA.x, pB.z - pA.z).length()
				if runLen >= 0.55:
					var midP: Vector3 = (pA + pB) * 0.5
					var boxCol: CollisionShape3D = CollisionShape3D.new()
					var boxShape: BoxShape3D = BoxShape3D.new()
					var colH: float = 0.42 if isDrop else 0.46
					boxShape.size = Vector3(cheekW, colH, runLen)
					boxCol.shape = boxShape
					var cheekZ: Vector3 = perpAxis.cross(Vector3.UP).normalized()
					var basisCheek: Basis = Basis(perpAxis, Vector3.UP, cheekZ)
					boxCol.transform = Transform3D(basisCheek, Vector3(midP.x, deckY + colH * 0.5, midP.z))
					colBody.add_child(boxCol)
					cheekCount += 1

					if cheekVisual:
						var shadowCol: Color = Color(baseCol.r * 0.42, baseCol.g * 0.42, baseCol.b * 0.42, 0.10)
						var bodyCol: Color = Color(baseCol.r, baseCol.g, baseCol.b, 1.0)
						var glowCol: Color = Color(accentCol.r, accentCol.g, accentCol.b, 1.0)
						appendBoxPrism(st, midP, perpAxis, fwd, cheekW * 0.62, runLen * 0.5 + 0.03, deckY + 0.002, deckY + 0.022, shadowCol, 0.0, brightFlag, Transform3D.IDENTITY, false)
						appendBoxPrism(st, midP, perpAxis, fwd, cheekW * 0.5, runLen * 0.5, deckY, deckY + CHEEK_HEIGHT - 0.06, bodyCol, 0.0, brightFlag, Transform3D.IDENTITY, false)
						appendBoxPrism(st, midP, perpAxis, fwd, cheekW * 0.36, runLen * 0.5 + 0.01, deckY + CHEEK_HEIGHT - 0.06, deckY + CHEEK_HEIGHT, glowCol, 1.0, brightFlag, Transform3D.IDENTITY, false)
						# Subtle directional forward-raked guide fins along the cheek
						var finCount: int = maxi(2, mini(4, int(floor(runLen / 0.85)) + 1))
						for fi: int in range(finCount):
							var fu: float = float(fi) / float(maxi(1, finCount - 1))
							var finP: Vector3 = pA.lerp(pB, fu)
							var finH: float = lerpf(CHEEK_HEIGHT + 0.02, CHEEK_HEIGHT + 0.07, fu)
							appendBoxPrism(st, finP, perpAxis, fwd, cheekW * 0.58, 0.042, deckY + 0.04, deckY + finH, bodyCol, 0.0, brightFlag, Transform3D.IDENTITY, false)
						hasVisualMesh = true

	if hasVisualMesh:
		var meshView: MeshInstance3D = MeshInstance3D.new()
		meshView.name = "CliffFunnelMesh_%s" % evId
		meshView.mesh = st.commit()
		meshView.material_override = funnelMaterial
		meshView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		meshView.visibility_range_end = 175.0
		meshView.visibility_range_end_margin = 16.0
		holder.add_child(meshView)

	# Special E03 united right-bank cliff continuation (OtherBank5 slides in + drops with dropOffset)
	if isE03DropDeck:
		buildE03OtherBankWing(gapStart, routeSideGap, bounds.y - routeSideGap, deckY, baseCol, accentCol, brightFlag)
	return true

func buildE03OtherBankWing(gapStart: float, routeSideGap: float, deckRightRel: float, deckY: float, baseCol: Color, accentCol: Color, brightFlag: float) -> void:
	var bankInfo: Dictionary = findOtherBank5()
	if bankInfo.is_empty():
		return
	var bankBody: StaticBody3D = bankInfo["node"] as StaticBody3D
	var closedXform: Transform3D = bankInfo["closedXform"] as Transform3D
	var invClosed: Transform3D = closedXform.affine_inverse()

	var alongBase: float = float(roadRef.speed) * gapStart
	var innerRel: float = deckRightRel + 0.04
	var outerRel: float = deckRightRel + 3.76
	var curbRearBack: float = 0.34

	var pFrontOuter: Vector3 = roadRef.origin + ALONG * (alongBase - WALL_FRONT_BACK) + SIDE * (routeSideGap + outerRel)
	var pFrontInner: Vector3 = roadRef.origin + ALONG * (alongBase - WALL_FRONT_BACK) + SIDE * (routeSideGap + innerRel)
	var pBackInner: Vector3 = roadRef.origin + ALONG * (alongBase - curbRearBack) + SIDE * (routeSideGap + innerRel)
	var pBackOuter: Vector3 = roadRef.origin + ALONG * (alongBase - curbRearBack) + SIDE * (routeSideGap + outerRel)
	var pts: Array[Vector3] = [pFrontOuter, pFrontInner, pBackInner, pBackOuter]

	var subHolder: Node3D = Node3D.new()
	subHolder.name = "CliffFunnel_E03_OtherBank5"
	bankBody.add_child(subHolder)

	var colBody: StaticBody3D = StaticBody3D.new()
	colBody.name = "CliffFunnelBody_E03_OtherBank5"
	colBody.collision_layer = 4
	colBody.collision_mask = 0
	colBody.set_meta("route_barrier", true)
	colBody.set_meta("barrier_style", "cliff-edge-funnel")
	colBody.set_meta("event_id", "E03")
	subHolder.add_child(colBody)
	addConvexPrismCollider(colBody, pts, deckY, deckY + 0.52, invClosed, true)

	# Plan A1: Minimal sleek low-profile gold quay curb along OtherBank5's leading edge
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shadowCol: Color = Color(baseCol.r * 0.42, baseCol.g * 0.42, baseCol.b * 0.42, 0.10)
	var bodyCol: Color = Color(baseCol.r, baseCol.g, baseCol.b, 1.0)
	var glowCol: Color = Color(accentCol.r, accentCol.g, accentCol.b, 1.0)
	var apronPts: Array[Vector3] = [
		pFrontOuter + ALONG * 0.02,
		pFrontInner + ALONG * 0.02,
		pBackInner - ALONG * 0.025,
		pBackOuter - ALONG * 0.025,
	]
	appendPrism(st, apronPts, deckY + 0.002, deckY + 0.022, shadowCol, 0.0, brightFlag, invClosed, true)
	appendPrism(st, pts, deckY, deckY + 0.145, bodyCol, 0.0, brightFlag, invClosed, true)
	var crestPts: Array[Vector3] = insetTrapezoid(pts, 0.022, 0.022)
	appendPrism(st, crestPts, deckY + 0.145, deckY + 0.215, glowCol, 1.0, brightFlag, invClosed, true)

	var meshView: MeshInstance3D = MeshInstance3D.new()
	meshView.name = "CliffFunnelMesh_E03_OtherBank5"
	meshView.mesh = st.commit()
	meshView.material_override = funnelMaterial
	meshView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	meshView.visibility_range_end = 175.0
	meshView.visibility_range_end_margin = 16.0
	subHolder.add_child(meshView)
	wingCount += 1
