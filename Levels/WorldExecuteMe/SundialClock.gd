extends Node3D

# Concentric AM->PM Pocket-Watch Plaza (93.66..95.80s)
# 100% dead-center concentric timepiece (C_floor == C_dial == (-3.95, +0.10), zero eccentricity):
# - 10.0m symmetric MV gender pointer (+---O--->, ARM_LENGTH = 5.00m both M & F) with calm MV half-bar
#   tick-pause cadence (+60 deg over 0.42s smoothstep + 0.503s hold @ 130 BPM) achieving TRUE 2-stage
#   blocking reuse: Block #1 at Turn 256 (94.336s, Female arm @ 120 deg) -> +60 deg smooth glide ->
#   Block #2 at Turn 258 (95.054s, Male arm @ 0 deg / 12:00 XII), zero trail clipping on both ends;
# - Concentric 12-hour Roman chapter ring (R = 5.35..6.90m, 35cm from pointer tips closing left bypass);
# - Concentric carved watch-case bezel (R = 8.90..9.80m, 18 seamless 15-deg arcs + 3 o'clock crown).

const HUB_OFFSET_SIDE: float = -3.95
const HUB_OFFSET_ALONG: float = 0.10

# Exact 1ms-verified calm MV Half-Bar Tick-Pause kinematics (130 BPM, clockwise phi: 0=XII/+ALONG, 90=III/+SIDE).
# Every 2-beat half-bar (0.9231s), glides +60 deg over 0.42s cubic smoothstep (143 deg/s avg, 214 deg/s peak)
# then holds dead still for 0.503s:
#   - 94.06..94.56s: dead-still hold at 300/120 deg (X/IV) -> Female arm blocks Turn 256 (94.336s) in +80ms;
#   - 94.56..94.98s: calm +60 deg glide (300->360 deg, 120->180 deg) clearing 1.0m trail by +34cm;
#   - >= 94.98s: dead-still lock at 360/180 deg (12:00 XII/VI) -> Male arm blocks Turn 258 (95.054s) in +95ms
#     with +48cm full-trail clearance on both 5.00m arms.
const SNAP_STOP_DEG: float = 360.0
const SNAP_STEP_DEG: float = 60.0
const SNAP_PERIOD: float = 120.0 / 130.0
const SNAP_DURATION: float = 0.42
const SNAP_FINAL_END: float = 94.98

const SPINDLE_RADIUS: float = 0.88
const SPINDLE_INNER_RADIUS: float = 0.50

const ARM_LENGTH: float = 5.00
const ARM_HALF_W: float = 0.24
const HEAD_LENGTH: float = 0.90
const HEAD_HALF_W: float = 0.68
const MALE_HEAD_Z0: float = ARM_LENGTH - HEAD_LENGTH
const FEMALE_CROSS_Z: float = ARM_LENGTH - HEAD_LENGTH * 0.50
const FEMALE_CROSS_THICK: float = 0.36

const NUMERAL_R_IN: float = 5.35
const NUMERAL_R_OUT: float = 6.90
const NUMERAL_R_MID: float = 6.125
const NUMERAL_HEIGHT: float = 0.76

const BEZEL_R_IN: float = 8.90
const BEZEL_R_OUT: float = 9.80
const BEZEL_R_MID: float = 9.35
const BEZEL_HEIGHT: float = 0.64

# Vertex-color palette (alpha encodes shader material channel: 0.0=stone/obsidian, 0.5=brass/gold, 1.0=luminous face/accent).
const COL_SHADOW: Color = Color(0.04, 0.06, 0.12, 0.0)
const COL_OBSIDIAN: Color = Color(0.10, 0.15, 0.27, 0.0)
const COL_SLATE: Color = Color(0.22, 0.31, 0.46, 0.0)
const COL_BRONZE: Color = Color(0.56, 0.34, 0.14, 0.40)
const COL_BRASS: Color = Color(0.86, 0.62, 0.22, 0.55)
const COL_GOLD_BRIGHT: Color = Color(0.96, 0.74, 0.26, 0.64)
const COL_IVORY: Color = Color(0.96, 0.94, 0.88, 1.0)
const COL_RING_IVORY: Color = Color(0.98, 0.96, 0.90, 0.48)
const COL_CYAN_ACCENT: Color = Color(0.40, 0.92, 1.00, 0.96)
const COL_MALE_IVORY: Color = Color(0.94, 0.98, 1.00, 0.98)
const COL_FEMALE_PLUM: Color = Color(0.24, 0.11, 0.22, 0.0)
const COL_FEMALE_GOLD: Color = Color(0.95, 0.65, 0.54, 0.44)
const COL_FEMALE_ROSE: Color = Color(0.99, 0.48, 0.60, 0.72)

const ROMAN_LABELS: Array[String] = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
const ROMAN_HALF_WIDTHS: Array[float] = [1.00, 0.45, 0.65, 0.88, 1.12, 0.72, 0.85, 1.00, 1.15, 0.90, 0.72, 0.92]
const SOLID_HOURS: Array[int] = [0, 2, 5, 6, 7, 8, 9, 10, 11]
const SOLID_BEZEL_ARCS_DEG: Array[float] = [
	37.5, 52.5, 67.5, 82.5, 97.5, 112.5,
	187.5, 202.5, 217.5, 232.5, 247.5, 262.5, 277.5, 292.5, 307.5, 322.5, 337.5, 352.5
]


class ClockMesh:
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()

	func tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		var n: Vector3 = (c - a).cross(b - a)
		var nl: float = n.length()
		var nrm: Vector3 = (n / nl) if nl > 0.00001 else Vector3.UP
		verts.append(a)
		verts.append(b)
		verts.append(c)
		norms.append(nrm)
		norms.append(nrm)
		norms.append(nrm)
		cols.append(col)
		cols.append(col)
		cols.append(col)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
		tri(a, b, c, col)
		tri(a, c, d, col)

	func shade(col: Color, factor: float) -> Color:
		return Color(col.r * factor, col.g * factor, col.b * factor, col.a)

	func block(center: Vector3, size: Vector3, col: Color, rot: Basis = Basis.IDENTITY) -> void:
		var hx: Vector3 = rot.x * (size.x * 0.5)
		var hy: Vector3 = rot.y * (size.y * 0.5)
		var hz: Vector3 = rot.z * (size.z * 0.5)
		var t0: Vector3 = center - hx + hy - hz
		var t1: Vector3 = center + hx + hy - hz
		var t2: Vector3 = center + hx + hy + hz
		var t3: Vector3 = center - hx + hy + hz
		var b0: Vector3 = t0 - hy * 2.0
		var b1: Vector3 = t1 - hy * 2.0
		var b2: Vector3 = t2 - hy * 2.0
		var b3: Vector3 = t3 - hy * 2.0
		quad(t0, t1, t2, t3, col)
		quad(b0, b3, b2, b1, shade(col, 0.58))
		quad(t3, t2, b2, b3, shade(col, 0.86))
		quad(t0, t3, b3, b0, shade(col, 0.74))
		quad(t2, t1, b1, b2, shade(col, 0.70))
		quad(t1, t0, b0, b1, shade(col, 0.80))

	func prism(bottom: Vector3, rBot: float, rTop: float, h: float, sides: int, col: Color, yaw: float = 0.0) -> void:
		var top: Vector3 = bottom + Vector3.UP * h
		var prevAng: float = yaw
		var prevDir: Vector3 = Vector3(cos(prevAng), 0.0, sin(prevAng))
		for i: int in range(1, sides + 1):
			var ang: float = yaw + TAU * float(i) / float(sides)
			var nextDir: Vector3 = Vector3(cos(ang), 0.0, sin(ang))
			var sideLit: float = 0.72 + 0.18 * cos(ang + 0.65)
			var p0: Vector3 = bottom + prevDir * rBot
			var p1: Vector3 = bottom + nextDir * rBot
			var q0: Vector3 = top + prevDir * rTop
			var q1: Vector3 = top + nextDir * rTop
			quad(p0, p1, q1, q0, shade(col, sideLit))
			if rTop > 0.0005:
				tri(top, q0, q1, col)
			prevDir = nextDir

	func taperedBlade(z0: float, z1: float, w0: float, w1: float, y0: float, y1: float, col: Color) -> void:
		var hw0: float = w0 * 0.5
		var hw1: float = w1 * 0.5
		var t0: Vector3 = Vector3(-hw0, y1, z0)
		var t1: Vector3 = Vector3(hw0, y1, z0)
		var t2: Vector3 = Vector3(hw1, y1, z1)
		var t3: Vector3 = Vector3(-hw1, y1, z1)
		var b0: Vector3 = Vector3(-hw0, y0, z0)
		var b1: Vector3 = Vector3(hw0, y0, z0)
		var b2: Vector3 = Vector3(hw1, y0, z1)
		var b3: Vector3 = Vector3(-hw1, y0, z1)
		quad(t0, t1, t2, t3, col)
		quad(b0, b3, b2, b1, shade(col, 0.60))
		quad(t0, t3, b3, b0, shade(col, 0.76))
		quad(t2, t1, b1, b2, shade(col, 0.72))
		quad(t1, t0, b0, b1, shade(col, 0.82))
		if w1 > 0.002:
			quad(t3, t2, b2, b3, shade(col, 0.88))

	func hollowRing(rIn: float, rOut: float, y0: float, y1: float, sides: int, col: Color, center: Vector3 = Vector3.ZERO) -> void:
		for i: int in range(sides):
			var a0: float = TAU * float(i) / float(sides)
			var a1: float = TAU * float(i + 1) / float(sides)
			var d0: Vector3 = Vector3(cos(a0), 0.0, sin(a0))
			var d1: Vector3 = Vector3(cos(a1), 0.0, sin(a1))
			var litOut: float = 0.72 + 0.18 * cos(a0 + 0.65)
			var litIn: float = 0.64 + 0.16 * cos(a0 - 2.2)
			var ob0: Vector3 = center + d0 * rOut + Vector3.UP * y0
			var ob1: Vector3 = center + d1 * rOut + Vector3.UP * y0
			var ot0: Vector3 = center + d0 * rOut + Vector3.UP * y1
			var ot1: Vector3 = center + d1 * rOut + Vector3.UP * y1
			var ib0: Vector3 = center + d0 * rIn + Vector3.UP * y0
			var ib1: Vector3 = center + d1 * rIn + Vector3.UP * y0
			var it0: Vector3 = center + d0 * rIn + Vector3.UP * y1
			var it1: Vector3 = center + d1 * rIn + Vector3.UP * y1
			quad(it0, ot0, ot1, it1, col)
			quad(ob0, ob1, ot1, ot0, shade(col, litOut))
			quad(ib1, ib0, it0, it1, shade(col, litIn))
			quad(ob0, ib0, ib1, ob1, shade(col, 0.56))

	func commit() -> ArrayMesh:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_COLOR] = cols
		var mesh: ArrayMesh = ArrayMesh.new()
		if not verts.is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh


var clockMaterial: ShaderMaterial
var pointerMaterial: ShaderMaterial
var pointerBody: StaticBody3D
var lastTime: float = -999.0


func build(hubBaseLocal: Vector3) -> void:
	name = "SundialClock"
	# CreationStage local +X = -SIDE, +Z = +ALONG, so (du=-3.95 SIDE, ds=+0.10 ALONG) => (+3.95, 0, +0.10).
	position = hubBaseLocal + Vector3(-HUB_OFFSET_SIDE, 0.0, HUB_OFFSET_ALONG)
	clockMaterial = createClockMaterial()
	pointerMaterial = createPointerMaterial()
	buildGenderPointer()
	buildRomanNumerals()
	buildOuterBezel()
	updateWorld(0.0)


func createClockMaterial() -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;

uniform float pmMix = 0.0;
uniform float strikePulse = 0.0;

varying vec4 vCol;

void vertex() {
	vCol = COLOR;
}

void fragment() {
	float tag = vCol.a;
	vec3 baseCol = vCol.rgb;
	float isLuminous = smoothstep(0.70, 0.96, tag);
	float isMetal = smoothstep(0.32, 0.62, tag) * (1.0 - isLuminous);
	float topCatch = smoothstep(0.45, 0.96, NORMAL.y);

	vec3 pmStoneTint = mix(baseCol, baseCol * vec3(0.76, 0.84, 1.08), pmMix * (1.0 - isLuminous) * (1.0 - isMetal));
	vec3 pmGoldTint = mix(pmStoneTint, vec3(0.96, 0.72, 0.24), pmMix * isMetal * 0.42);
	vec3 finalAlbedo = mix(pmGoldTint, vec3(0.98, 0.94, 0.82), pmMix * isLuminous * 0.68);
	finalAlbedo *= (0.88 + 0.15 * topCatch);

	ALBEDO = finalAlbedo;
	METALLIC = mix(0.10, 0.48, isMetal);
	ROUGHNESS = mix(0.58, 0.24, max(isMetal * 0.8, isLuminous));

	float baseEmit = isLuminous * mix(0.04, 0.84, pmMix) + isMetal * mix(0.04, 0.18, pmMix);
	float pulseEmit = (isLuminous * 0.42 + isMetal * 0.22) * strikePulse;
	EMISSION = finalAlbedo * (baseEmit + pulseEmit);
}
"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("pmMix", 0.0)
	mat.set_shader_parameter("strikePulse", 0.0)
	return mat


func createPointerMaterial() -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;

uniform float fmShift = 0.0;
uniform float pmMix = 0.0;
uniform float strikePulse = 0.0;

varying vec4 vCol;

void vertex() {
	vCol = COLOR;
}

void fragment() {
	// Channel encoding in vCol.a: 0.0=base obsidian/plum, ~0.45=ring brass/ivory, ~0.72=Female rose, ~0.97=Male cyan/ivory.
	float tag = vCol.a;
	vec3 baseCol = vCol.rgb;
	float isMale = smoothstep(0.84, 0.94, tag);
	float isFemale = smoothstep(0.62, 0.70, tag) * (1.0 - isMale);
	float isRing = smoothstep(0.32, 0.42, tag) * (1.0 - isFemale) * (1.0 - isMale);
	float topCatch = smoothstep(0.45, 0.96, NORMAL.y);

	vec3 col = baseCol;
	col = mix(col, col * vec3(0.76, 0.86, 1.12), pmMix * (1.0 - isMale - isFemale - isRing));
	col = mix(col, vec3(1.0, 0.54, 0.68), isFemale * mix(0.35, 0.65, pmMix));
	col = mix(col, vec3(0.48, 0.94, 1.00), isMale * pmMix * 0.45);
	col *= (0.88 + 0.15 * topCatch);

	ALBEDO = col;
	METALLIC = mix(0.12, 0.46, isRing);
	ROUGHNESS = mix(0.54, 0.22, clamp(isRing * 0.7 + isMale + isFemale, 0.0, 1.0));

	float fEmit = isFemale * mix(0.55 - 0.25 * fmShift, 0.85, pmMix);
	float mEmit = isMale * mix(0.12 + 0.42 * fmShift, 0.92, pmMix);
	float rEmit = isRing * mix(0.14, 0.46, pmMix);
	float pulseEmit = (isMale * 0.44 + isFemale * 0.36 + isRing * 0.26) * strikePulse;
	EMISSION = col * (fEmit + mEmit + rEmit + pulseEmit);
}
"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("fmShift", 0.0)
	mat.set_shader_parameter("pmMix", 0.0)
	mat.set_shader_parameter("strikePulse", 0.0)
	return mat


func attachMesh(parent: Node3D, label: String, mesh: ArrayMesh, mat: Material) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.name = label
	view.mesh = mesh
	view.material_override = mat
	view.visibility_range_end = 110.0
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
	return view


func buildGenderPointer() -> void:
	pointerBody = StaticBody3D.new()
	pointerBody.name = "ClockGenderPointer"
	pointerBody.collision_layer = 4
	pointerBody.collision_mask = 0
	add_child(pointerBody)

	# Collider 1: central open hollow ring O (r = 0.88m).
	var ringCyl: CylinderShape3D = CylinderShape3D.new()
	ringCyl.radius = SPINDLE_RADIUS
	ringCyl.height = 0.90
	var ringCol: CollisionShape3D = CollisionShape3D.new()
	ringCol.shape = ringCyl
	ringCol.position = Vector3(0.0, 0.45, 0.0)
	pointerBody.add_child(ringCol)

	# Collider 2: Male '->' shaft (+Z, z = 0.82..4.14m).
	var mShaftStart: float = SPINDLE_RADIUS - 0.06
	var mShaftEnd: float = MALE_HEAD_Z0 + 0.04
	var mShaftLen: float = mShaftEnd - mShaftStart
	var mShaftBox: BoxShape3D = BoxShape3D.new()
	mShaftBox.size = Vector3(ARM_HALF_W * 2.0, 0.72, mShaftLen)
	var mShaftCol: CollisionShape3D = CollisionShape3D.new()
	mShaftCol.shape = mShaftBox
	mShaftCol.position = Vector3(0.0, 0.46, mShaftStart + mShaftLen * 0.5)
	pointerBody.add_child(mShaftCol)

	# Collider 3: exact ConvexPolygonShape3D triangular prism matching Male '->' arrowhead (z = 4.10..5.00m, width 1.36m).
	var headPoly: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	var hw: float = HEAD_HALF_W
	var z0: float = MALE_HEAD_Z0
	var z1: float = ARM_LENGTH
	headPoly.points = PackedVector3Array([
		Vector3(-hw, 0.12, z0), Vector3(hw, 0.12, z0), Vector3(-0.03, 0.12, z1), Vector3(0.03, 0.12, z1),
		Vector3(-hw, 0.82, z0), Vector3(hw, 0.82, z0), Vector3(-0.03, 0.82, z1), Vector3(0.03, 0.82, z1),
	])
	var headCol: CollisionShape3D = CollisionShape3D.new()
	headCol.shape = headPoly
	pointerBody.add_child(headCol)

	# Collider 4: Female '+' equal-length stem (180 deg opposite, -Z, z = -5.00..-0.82m).
	var fStemLen: float = ARM_LENGTH - mShaftStart
	var fStemBox: BoxShape3D = BoxShape3D.new()
	fStemBox.size = Vector3(ARM_HALF_W * 2.0, 0.72, fStemLen)
	var fStemCol: CollisionShape3D = CollisionShape3D.new()
	fStemCol.shape = fStemBox
	fStemCol.position = Vector3(0.0, 0.46, -(mShaftStart + fStemLen * 0.5))
	pointerBody.add_child(fStemCol)

	# Collider 5: Female '+' equal-span orthogonal crossbar (z = -4.55m, width 1.36m, thick 0.36m).
	var fCrossBox: BoxShape3D = BoxShape3D.new()
	fCrossBox.size = Vector3(HEAD_HALF_W * 2.0, 0.72, FEMALE_CROSS_THICK)
	var fCrossCol: CollisionShape3D = CollisionShape3D.new()
	fCrossCol.shape = fCrossBox
	fCrossCol.position = Vector3(0.0, 0.46, -FEMALE_CROSS_Z)
	pointerBody.add_child(fCrossCol)

	# Monolithic 100% symmetric flat-plane MV coaxial geometry (+---O--->, L=5.00m each side, y = 0.12..0.78m):
	var m: ClockMesh = ClockMesh.new()
	# 1. Central open hollow ring O (r = 0.50..0.88m).
	m.hollowRing(SPINDLE_INNER_RADIUS - 0.04, SPINDLE_RADIUS + 0.06, 0.02, 0.07, 32, COL_SHADOW)
	m.hollowRing(SPINDLE_INNER_RADIUS, SPINDLE_RADIUS, 0.07, 0.62, 32, COL_OBSIDIAN)
	m.hollowRing(SPINDLE_INNER_RADIUS + 0.02, SPINDLE_RADIUS - 0.02, 0.62, 0.69, 32, COL_BRASS)
	m.hollowRing(SPINDLE_INNER_RADIUS + 0.05, SPINDLE_RADIUS - 0.05, 0.69, 0.78, 32, COL_RING_IVORY)
	m.hollowRing(SPINDLE_INNER_RADIUS - 0.01, SPINDLE_INNER_RADIUS + 0.05, 0.14, 0.72, 32, COL_GOLD_BRIGHT)

	# 2. Male '->' arm (+Z, z = 0.80..5.00m): obsidian walls + electric ice-cyan & ivory spine + brass bands.
	m.taperedBlade(0.80, MALE_HEAD_Z0 + 0.06, ARM_HALF_W * 2.0 + 0.05, ARM_HALF_W * 2.0 + 0.05, 0.07, 0.12, COL_SHADOW)
	m.taperedBlade(0.80, MALE_HEAD_Z0 + 0.06, ARM_HALF_W * 2.0, ARM_HALF_W * 2.0, 0.12, 0.62, COL_OBSIDIAN)
	m.taperedBlade(0.84, MALE_HEAD_Z0 + 0.05, ARM_HALF_W * 2.0 - 0.08, ARM_HALF_W * 2.0 - 0.08, 0.62, 0.68, COL_SLATE)
	m.taperedBlade(0.88, MALE_HEAD_Z0 + 0.05, ARM_HALF_W * 2.0 - 0.18, ARM_HALF_W * 2.0 - 0.18, 0.68, 0.75, COL_CYAN_ACCENT)
	m.taperedBlade(1.05, MALE_HEAD_Z0 - 0.05, 0.10, 0.10, 0.75, 0.78, COL_MALE_IVORY)
	for bandZ: float in [1.85, 3.05]:
		m.block(Vector3(0.0, 0.67, bandZ), Vector3(ARM_HALF_W * 2.0 + 0.02, 0.14, 0.14), COL_BRASS)
	# Bold MV triangular arrowhead (z = 4.10..5.00m, width 1.36m -> sharp tip).
	m.taperedBlade(MALE_HEAD_Z0, ARM_LENGTH, HEAD_HALF_W * 2.0 + 0.06, 0.06, 0.07, 0.12, COL_SHADOW)
	m.taperedBlade(MALE_HEAD_Z0, ARM_LENGTH, HEAD_HALF_W * 2.0, 0.04, 0.12, 0.62, COL_OBSIDIAN)
	m.taperedBlade(MALE_HEAD_Z0 + 0.04, ARM_LENGTH - 0.03, HEAD_HALF_W * 2.0 - 0.16, 0.03, 0.62, 0.72, COL_CYAN_ACCENT)
	m.taperedBlade(MALE_HEAD_Z0 + 0.12, ARM_LENGTH - 0.10, HEAD_HALF_W * 2.0 - 0.54, 0.025, 0.72, 0.77, COL_MALE_IVORY)

	# 3. Female '+' equal-length & equal-size arm (-Z, z = -5.00..-0.80m, exact 180 deg opposite).
	m.taperedBlade(-ARM_LENGTH, -0.80, ARM_HALF_W * 2.0 + 0.05, ARM_HALF_W * 2.0 + 0.05, 0.07, 0.12, COL_SHADOW)
	m.taperedBlade(-ARM_LENGTH, -0.80, ARM_HALF_W * 2.0, ARM_HALF_W * 2.0, 0.12, 0.62, COL_FEMALE_PLUM)
	m.taperedBlade(-ARM_LENGTH + 0.03, -0.84, ARM_HALF_W * 2.0 - 0.08, ARM_HALF_W * 2.0 - 0.08, 0.62, 0.68, COL_FEMALE_GOLD)
	m.taperedBlade(-ARM_LENGTH + 0.06, -0.88, ARM_HALF_W * 2.0 - 0.18, ARM_HALF_W * 2.0 - 0.18, 0.68, 0.75, COL_FEMALE_ROSE)
	m.taperedBlade(-FEMALE_CROSS_Z + 0.42, -1.05, 0.10, 0.10, 0.75, 0.78, COL_RING_IVORY)
	for bandZ: float in [-1.85, -3.05]:
		m.block(Vector3(0.0, 0.67, bandZ), Vector3(ARM_HALF_W * 2.0 + 0.02, 0.14, 0.14), COL_FEMALE_GOLD)
	# Sculpted orthogonal '+' crossbar matching arrowhead span (width 1.36m, centered at z = -4.55m).
	var cw: float = HEAD_HALF_W * 2.0
	var ct: float = FEMALE_CROSS_THICK
	m.block(Vector3(0.0, 0.095, -FEMALE_CROSS_Z), Vector3(cw + 0.06, 0.05, ct + 0.06), COL_SHADOW)
	m.block(Vector3(0.0, 0.37, -FEMALE_CROSS_Z), Vector3(cw, 0.50, ct), COL_FEMALE_PLUM)
	m.block(Vector3(0.0, 0.65, -FEMALE_CROSS_Z), Vector3(cw - 0.08, 0.06, ct - 0.08), COL_FEMALE_GOLD)
	m.block(Vector3(0.0, 0.715, -FEMALE_CROSS_Z), Vector3(cw - 0.16, 0.07, ct - 0.16), COL_FEMALE_ROSE)
	m.block(Vector3(0.0, 0.76, -FEMALE_CROSS_Z), Vector3(cw - 0.34, 0.035, 0.14), COL_RING_IVORY)
	m.block(Vector3(0.0, 0.76, -FEMALE_CROSS_Z), Vector3(0.14, 0.035, HEAD_LENGTH - 0.14), COL_RING_IVORY)

	attachMesh(pointerBody, "GenderPointerMesh", m.commit(), pointerMaterial)


func addGlyphStroke(m: ClockMesh, center: Vector3, rightAxis: Vector3, upAxis: Vector3, p0: Vector2, p1: Vector2, strokeW: float, yBase: float, height: float, col: Color) -> void:
	var d2: Vector2 = p1 - p0
	var segLen: float = d2.length()
	if segLen < 0.001:
		return
	var dir2: Vector2 = d2 / segLen
	var perp2: Vector2 = Vector2(-dir2.y, dir2.x)
	var mid2: Vector2 = (p0 + p1) * 0.5
	var pos3: Vector3 = center + rightAxis * mid2.x + upAxis * mid2.y + Vector3.UP * (yBase + height * 0.5)
	var axisZ: Vector3 = (rightAxis * dir2.x + upAxis * dir2.y).normalized()
	var axisX: Vector3 = (rightAxis * perp2.x + upAxis * perp2.y).normalized()
	if axisX.cross(Vector3.UP).dot(axisZ) < 0.0:
		axisX = -axisX
	m.block(pos3, Vector3(strokeW, height, segLen + strokeW * 0.22), col, Basis(axisX, Vector3.UP, axisZ))


func buildRomanGlyph(m: ClockMesh, text: String, center: Vector3, rightAxis: Vector3, upAxis: Vector3, totalW: float, glyphH: float, yBase: float, height: float, col: Color) -> void:
	var nChars: int = text.length()
	var weights: Array[float] = []
	var sumW: float = 0.0
	for idx: int in range(nChars):
		var ch: String = text.substr(idx, 1)
		var w: float = 0.46 if ch == "I" else 0.95
		weights.append(w)
		sumW += w
	var gapFrac: float = 0.16
	var totalUnits: float = sumW + gapFrac * float(maxi(0, nChars - 1))
	var unitW: float = totalW / totalUnits
	var strokeW: float = clampf(minf(unitW * 0.24, glyphH * 0.145), 0.10, 0.18)
	var serifH: float = strokeW * 0.85
	var hh: float = glyphH * 0.5
	var cursorX: float = -totalW * 0.5

	for idx: int in range(nChars):
		var ch: String = text.substr(idx, 1)
		var cw: float = weights[idx] * unitW
		var cx: float = cursorX + cw * 0.5
		var halfCw: float = cw * 0.44
		if ch == "I":
			addGlyphStroke(m, center, rightAxis, upAxis, Vector2(cx, -hh), Vector2(cx, hh), strokeW, yBase, height, col)
			addGlyphStroke(m, center, rightAxis, upAxis, Vector2(cx - halfCw * 0.95, hh - serifH * 0.4), Vector2(cx + halfCw * 0.95, hh - serifH * 0.4), serifH, yBase, height, col)
			addGlyphStroke(m, center, rightAxis, upAxis, Vector2(cx - halfCw * 0.95, -hh + serifH * 0.4), Vector2(cx + halfCw * 0.95, -hh + serifH * 0.4), serifH, yBase, height, col)
		elif ch == "V":
			addGlyphStroke(m, center, rightAxis, upAxis, Vector2(cx - halfCw, hh), Vector2(cx, -hh), strokeW, yBase, height, col)
			addGlyphStroke(m, center, rightAxis, upAxis, Vector2(cx + halfCw, hh), Vector2(cx, -hh), strokeW, yBase, height, col)
			addGlyphStroke(m, center, rightAxis, upAxis, Vector2(cx - halfCw - strokeW * 0.45, hh - serifH * 0.4), Vector2(cx - halfCw + strokeW * 0.55, hh - serifH * 0.4), serifH, yBase, height, col)
			addGlyphStroke(m, center, rightAxis, upAxis, Vector2(cx + halfCw - strokeW * 0.55, hh - serifH * 0.4), Vector2(cx + halfCw + strokeW * 0.45, hh - serifH * 0.4), serifH, yBase, height, col)
		elif ch == "X":
			addGlyphStroke(m, center, rightAxis, upAxis, Vector2(cx - halfCw, -hh), Vector2(cx + halfCw, hh), strokeW, yBase, height, col)
			addGlyphStroke(m, center, rightAxis, upAxis, Vector2(cx + halfCw, -hh), Vector2(cx - halfCw, hh), strokeW, yBase, height, col)
			for sy: float in [-hh + serifH * 0.4, hh - serifH * 0.4]:
				addGlyphStroke(m, center, rightAxis, upAxis, Vector2(cx - halfCw - strokeW * 0.35, sy), Vector2(cx - halfCw + strokeW * 0.55, sy), serifH, yBase, height, col)
				addGlyphStroke(m, center, rightAxis, upAxis, Vector2(cx + halfCw - strokeW * 0.55, sy), Vector2(cx + halfCw + strokeW * 0.35, sy), serifH, yBase, height, col)
		cursorX += cw + gapFrac * unitW


func buildRomanNumerals() -> void:
	var solidMesh: ClockMesh = ClockMesh.new()
	var flushMesh: ClockMesh = ClockMesh.new()
	var radialDepth: float = NUMERAL_R_OUT - NUMERAL_R_IN

	for hourIdx: int in range(12):
		var label: String = ROMAN_LABELS[hourIdx]
		var hw: float = ROMAN_HALF_WIDTHS[hourIdx]
		var phi: float = deg_to_rad(float(hourIdx) * 30.0)
		var radDir: Vector3 = Vector3(-sin(phi), 0.0, cos(phi))
		var tanCW: Vector3 = Vector3(-cos(phi), 0.0, -sin(phi))
		var centerPos: Vector3 = radDir * NUMERAL_R_MID
		var isLowerHalf: bool = hourIdx >= 4 and hourIdx <= 8
		var letterUp: Vector3 = -radDir if isLowerHalf else radDir
		var letterRight: Vector3 = -tanCW if isLowerHalf else tanCW
		var plinthBasis: Basis = Basis(letterRight, Vector3.UP, -letterUp)
		var isSolid: bool = hourIdx in SOLID_HOURS
		var isCardinal: bool = (hourIdx % 3) == 0

		if isSolid:
			var body: StaticBody3D = StaticBody3D.new()
			body.name = "RomanNumeral_%s" % label
			body.collision_layer = 4
			body.collision_mask = 0
			body.transform = Transform3D(plinthBasis, centerPos)
			add_child(body)

			var box: BoxShape3D = BoxShape3D.new()
			box.size = Vector3(hw * 2.0, NUMERAL_HEIGHT, radialDepth)
			var colShape: CollisionShape3D = CollisionShape3D.new()
			colShape.shape = box
			colShape.position = Vector3(0.0, NUMERAL_HEIGHT * 0.5, 0.0)
			body.add_child(colShape)

			var fullW: float = hw * 2.0
			solidMesh.block(centerPos + Vector3.UP * 0.015, Vector3(fullW + 0.08, 0.030, radialDepth + 0.06), COL_SHADOW, plinthBasis)
			solidMesh.block(centerPos + Vector3.UP * 0.21, Vector3(fullW, 0.38, radialDepth), COL_OBSIDIAN, plinthBasis)
			solidMesh.block(centerPos + Vector3.UP * 0.43, Vector3(fullW * 0.94, 0.075, radialDepth * 0.92), COL_BRASS if isCardinal else COL_SLATE, plinthBasis)
			solidMesh.block(centerPos + Vector3.UP * 0.48, Vector3(fullW * 0.88, 0.035, radialDepth * 0.84), COL_OBSIDIAN, plinthBasis)
			for sgn: float in [-1.0, 1.0]:
				var barPos: Vector3 = centerPos + letterUp * (sgn * (radialDepth * 0.43)) + Vector3.UP * 0.495
				solidMesh.block(barPos, Vector3(fullW * 0.90, 0.045, 0.075), COL_GOLD_BRIGHT, plinthBasis)
			var glyphW: float = minf(fullW * 0.78, 1.88)
			var glyphH: float = radialDepth * 0.66
			buildRomanGlyph(solidMesh, label, centerPos, letterRight, letterUp, glyphW, glyphH, 0.49, 0.14, COL_SLATE)
			buildRomanGlyph(solidMesh, label, centerPos, letterRight, letterUp, glyphW, glyphH, 0.63, 0.13, COL_IVORY)
		else:
			# Flush gilded-bronze threshold inlay (0 collision) for I, III, IV where the line sweeps the chapter ring.
			var fullW: float = hw * 2.0
			flushMesh.block(centerPos + Vector3.UP * 0.006, Vector3(fullW * 0.96, 0.012, radialDepth * 0.94), COL_BRONZE, plinthBasis)
			for sgn: float in [-1.0, 1.0]:
				var rimPos: Vector3 = centerPos + letterUp * (sgn * (radialDepth * 0.44)) + Vector3.UP * 0.014
				flushMesh.block(rimPos, Vector3(fullW * 0.96, 0.014, 0.070), COL_BRASS, plinthBasis)
			var glyphW: float = minf(fullW * 0.78, 1.84)
			var glyphH: float = radialDepth * 0.68
			buildRomanGlyph(flushMesh, label, centerPos, letterRight, letterUp, glyphW, glyphH, 0.012, 0.018, COL_GOLD_BRIGHT)

	attachMesh(self, "RomanNumeralsSolid", solidMesh.commit(), clockMaterial)
	attachMesh(self, "RomanNumeralsFlush", flushMesh.commit(), clockMaterial)


func buildOuterBezel() -> void:
	var bezelMesh: ClockMesh = ClockMesh.new()
	var bezelDepth: float = BEZEL_R_OUT - BEZEL_R_IN
	var colWidth: float = 2.0 * BEZEL_R_MID * sin(deg_to_rad(7.6))
	var subCount: int = 2

	for arcDeg: float in SOLID_BEZEL_ARCS_DEG:
		var phiMid: float = deg_to_rad(arcDeg)
		var radMid: Vector3 = Vector3(-sin(phiMid), 0.0, cos(phiMid))
		var tanMid: Vector3 = Vector3(-cos(phiMid), 0.0, -sin(phiMid))
		var midBasis: Basis = Basis(tanMid, Vector3.UP, -radMid)

		var arcBody: StaticBody3D = StaticBody3D.new()
		arcBody.name = "DialBezel_%03d" % floori(arcDeg)
		arcBody.collision_layer = 4
		arcBody.collision_mask = 0
		arcBody.transform = Transform3D(midBasis, radMid * BEZEL_R_MID)
		add_child(arcBody)

		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(colWidth, BEZEL_HEIGHT + 0.08, bezelDepth)
		var colShape: CollisionShape3D = CollisionShape3D.new()
		colShape.shape = box
		colShape.position = Vector3(0.0, (BEZEL_HEIGHT + 0.08) * 0.5, 0.0)
		arcBody.add_child(colShape)

		var arcStart: float = deg_to_rad(arcDeg - 7.65)
		var arcEnd: float = deg_to_rad(arcDeg + 7.65)
		for sIdx: int in range(subCount):
			var a0: float = lerpf(arcStart, arcEnd, float(sIdx) / float(subCount))
			var a1: float = lerpf(arcStart, arcEnd, float(sIdx + 1) / float(subCount))
			var am: float = (a0 + a1) * 0.5
			var segChord: float = 2.0 * BEZEL_R_MID * sin((a1 - a0) * 0.5) + 0.06
			var rDir: Vector3 = Vector3(-sin(am), 0.0, cos(am))
			var tDir: Vector3 = Vector3(-cos(am), 0.0, -sin(am))
			var segBasis: Basis = Basis(tDir, Vector3.UP, -rDir)
			var segCenter: Vector3 = rDir * BEZEL_R_MID
			bezelMesh.block(segCenter + Vector3.UP * 0.015, Vector3(segChord + 0.06, 0.030, bezelDepth + 0.14), COL_SHADOW, segBasis)
			bezelMesh.block(segCenter + Vector3.UP * 0.29, Vector3(segChord, 0.56, bezelDepth), COL_OBSIDIAN, segBasis)
			bezelMesh.block(segCenter + Vector3.UP * 0.60, Vector3(segChord + 0.02, 0.085, bezelDepth * 0.88), COL_BRASS, segBasis)
			var innerLip: Vector3 = rDir * (BEZEL_R_IN + 0.05) + Vector3.UP * 0.61
			bezelMesh.block(innerLip, Vector3(segChord, 0.055, 0.09), COL_GOLD_BRIGHT, segBasis)

	# Decorative brass watch-bezel hour boss studs aligned cleanly on the concentric bezel.
	for studDeg: float in [45.0, 60.0, 90.0, 120.0, 210.0, 240.0, 270.0, 300.0, 330.0]:
		var sp: float = deg_to_rad(studDeg)
		var sDir: Vector3 = Vector3(-sin(sp), 0.0, cos(sp))
		var isCard: bool = (roundi(studDeg) % 90) == 0
		bezelMesh.prism(sDir * BEZEL_R_MID + Vector3.UP * 0.64, 0.23 if isCard else 0.17, 0.16 if isCard else 0.12, 0.12, 12, COL_GOLD_BRIGHT)

	# Decorative fluted pocket-watch winding crown mounted outside 3 o'clock (90 deg, R = 9.80..10.65m, 0 collision).
	var crownDir: Vector3 = Vector3(-1.0, 0.0, 0.0)
	var crownBasis: Basis = Basis(Vector3(0.0, 0.0, -1.0), Vector3.UP, -crownDir)
	bezelMesh.block(crownDir * 10.00 + Vector3.UP * 0.34, Vector3(0.85, 0.42, 0.42), COL_BRONZE, crownBasis)
	bezelMesh.block(crownDir * 10.45 + Vector3.UP * 0.36, Vector3(1.55, 0.56, 0.52), COL_BRASS, crownBasis)
	for rib: int in range(-2, 3):
		bezelMesh.block(crownDir * 10.48 + Vector3(0.0, 0.38, float(rib) * 0.30), Vector3(0.11, 0.62, 0.60), COL_GOLD_BRIGHT, crownBasis)

	# Flush golden threshold arcs completing the 360-deg bezel silhouette across South (120..180 deg) & North (0..30 deg) portals.
	var portalArcs: Array[Vector2] = [Vector2(119.5, 180.5), Vector2(-0.5, 30.5)]
	for arc: Vector2 in portalArcs:
		var steps: int = 8 if (arc.y - arc.x) > 40.0 else 4
		for k: int in range(steps):
			var a0: float = deg_to_rad(lerpf(arc.x, arc.y, float(k) / float(steps)))
			var a1: float = deg_to_rad(lerpf(arc.x, arc.y, float(k + 1) / float(steps)))
			var am: float = (a0 + a1) * 0.5
			var segChord: float = 2.0 * BEZEL_R_MID * sin((a1 - a0) * 0.5) + 0.05
			var rDir: Vector3 = Vector3(-sin(am), 0.0, cos(am))
			var tDir: Vector3 = Vector3(-cos(am), 0.0, -sin(am))
			var segBasis: Basis = Basis(tDir, Vector3.UP, -rDir)
			bezelMesh.block(rDir * BEZEL_R_MID + Vector3.UP * 0.010, Vector3(segChord, 0.020, 0.36), COL_BRASS, segBasis)

	attachMesh(self, "DialOuterBezel", bezelMesh.commit(), clockMaterial)


static func pointerAngleDeg(time: float) -> float:
	var s: float = time - (SNAP_FINAL_END - SNAP_DURATION)
	if s >= SNAP_DURATION:
		return SNAP_STOP_DEG
	var cycleIdx: float = floor(s / SNAP_PERIOD)
	var fracT: float = s - cycleIdx * SNAP_PERIOD
	var u: float = clampf(fracT / SNAP_DURATION, 0.0, 1.0)
	var eased: float = u * u * (3.0 - 2.0 * u)
	return SNAP_STOP_DEG + (cycleIdx - 1.0 + eased) * SNAP_STEP_DEG


func updateWorld(time: float) -> void:
	if absf(time - lastTime) < 0.00001:
		return
	lastTime = time
	var phiRad: float = deg_to_rad(pointerAngleDeg(time))
	if is_instance_valid(pointerBody):
		pointerBody.rotation.y = -phiRad
	var fmShift: float = smoothstep(90.90, 92.20, time)
	var pmMix: float = smoothstep(94.14, 95.55, time)
	var strikePulse: float = exp(-pow((time - SNAP_FINAL_END) / 0.24, 2.0))
	if is_instance_valid(clockMaterial):
		clockMaterial.set_shader_parameter("pmMix", pmMix)
		clockMaterial.set_shader_parameter("strikePulse", strikePulse)
	if is_instance_valid(pointerMaterial):
		pointerMaterial.set_shader_parameter("fmShift", fmShift)
		pointerMaterial.set_shader_parameter("pmMix", pmMix)
		pointerMaterial.set_shader_parameter("strikePulse", strikePulse)
