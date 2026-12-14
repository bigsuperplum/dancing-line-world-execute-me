extends Node3D

const CYAN: Color = Color("42b9bc")
const ORANGE_ALBEDO: Color = Color("ff4c00")
const ORANGE_EMISSION: Color = Color("ff4200")
const ORANGE_BASE_EMISSION: float = 0.44
const ORANGE_FLASH_CORE: Color = Color("ffae34")
const ORANGE_FLASH_WARM: Color = Color("ff6a08")

var face: StandardMaterial3D
var padBody: MeshInstance3D
var halo: MeshInstance3D = MeshInstance3D.new()
var light: StandardMaterial3D = StandardMaterial3D.new()
var isOrange: bool = false
var isLit: bool = false

static func glowTexture() -> GradientTexture2D:
	var glow: GradientTexture2D = GradientTexture2D.new()
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.55, 0.82, 1.0])
	glow.gradient.colors = PackedColorArray([Color.WHITE, Color("ffffffb0"), Color("ffffff42"), Color("ffffff0c"), Color("ffffff00")])
	return glow

static func appendQuad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	var n: Vector3 = normal.normalized()
	st.set_normal(n)
	if (c - a).cross(b - a).dot(n) >= 0.0:
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(d)
	else:
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b)
		st.add_vertex(a)
		st.add_vertex(d)
		st.add_vertex(c)

static func buildRaisedPadMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var halfOuter: float = 0.96
	var halfTop: float = 0.925
	var yBottom: float = -0.04
	var yBevel: float = 0.215
	var yTop: float = 0.25
	var t0: Vector3 = Vector3(-halfTop, yTop, -halfTop)
	var t1: Vector3 = Vector3(halfTop, yTop, -halfTop)
	var t2: Vector3 = Vector3(halfTop, yTop, halfTop)
	var t3: Vector3 = Vector3(-halfTop, yTop, halfTop)
	var m0: Vector3 = Vector3(-halfOuter, yBevel, -halfOuter)
	var m1: Vector3 = Vector3(halfOuter, yBevel, -halfOuter)
	var m2: Vector3 = Vector3(halfOuter, yBevel, halfOuter)
	var m3: Vector3 = Vector3(-halfOuter, yBevel, halfOuter)
	var b0: Vector3 = Vector3(-halfOuter, yBottom, -halfOuter)
	var b1: Vector3 = Vector3(halfOuter, yBottom, -halfOuter)
	var b2: Vector3 = Vector3(halfOuter, yBottom, halfOuter)
	var b3: Vector3 = Vector3(-halfOuter, yBottom, halfOuter)
	# Top face
	appendQuad(st, t0, t1, t2, t3, Vector3.UP)
	# Top bevel strips (45 deg)
	appendQuad(st, m0, m1, t1, t0, Vector3(0.0, 1.0, -1.0))
	appendQuad(st, m1, m2, t2, t1, Vector3(1.0, 1.0, 0.0))
	appendQuad(st, m2, m3, t3, t2, Vector3(0.0, 1.0, 1.0))
	appendQuad(st, m3, m0, t0, t3, Vector3(-1.0, 1.0, 0.0))
	# Vertical side walls
	appendQuad(st, b0, b1, m1, m0, Vector3.FORWARD)
	appendQuad(st, b1, b2, m2, m1, Vector3.RIGHT)
	appendQuad(st, b2, b3, m3, m2, Vector3.BACK)
	appendQuad(st, b3, b0, m0, m3, Vector3.LEFT)
	return st.commit()

func build(level: Node3D, glow: GradientTexture2D, orangeStyle: bool = false) -> void:
	isOrange = orangeStyle
	if isOrange:
		face = level.makeMaterial(ORANGE_ALBEDO)
		face.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		face.roughness = 0.78
		face.metallic = 0.0
		face.emission_enabled = true
		face.emission = ORANGE_EMISSION
		face.emission_energy_multiplier = ORANGE_BASE_EMISSION
		padBody = MeshInstance3D.new()
		padBody.mesh = buildRaisedPadMesh()
		padBody.material_override = face
		padBody.visibility_range_end = 165.0
		padBody.visibility_range_end_margin = 18.0
		padBody.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(padBody)
	else:
		face = level.makeMaterial(CYAN)
		face.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		padBody = level.box(self, Vector3(0.0, 0.007, 0.0), Vector3(1.91, 0.014, 1.91), face)
		padBody.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.disable_fog = true
	light.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	light.albedo_texture = glow
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(8.0, 8.0)
	halo.mesh = quad
	halo.material_override = light
	halo.position.y = 0.50 if isOrange else 0.38
	halo.visibility_range_end = 68.0
	halo.visibility_range_end_margin = 14.0
	halo.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.hide()
	add_child(halo)

func updateLight(elapsed: float) -> void:
	if elapsed < 0.0 or elapsed >= 1.25:
		if isLit or halo.visible:
			isLit = false
			halo.hide()
			if isOrange:
				face.albedo_color = ORANGE_ALBEDO
				face.emission = ORANGE_EMISSION
				face.emission_energy_multiplier = ORANGE_BASE_EMISSION
				padBody.scale = Vector3.ONE
			else:
				face.albedo_color = CYAN
		return
	isLit = true
	halo.show()
	var release: float = 1.0 - smoothstep(0.32, 1.25, elapsed)
	var shift: float = smoothstep(0.04, 0.55, elapsed)
	if isOrange:
		face.albedo_color = ORANGE_ALBEDO.lerp(ORANGE_FLASH_CORE.lerp(ORANGE_FLASH_WARM, shift), release * 0.75)
		face.emission = ORANGE_EMISSION.lerp(ORANGE_FLASH_CORE.lerp(ORANGE_FLASH_WARM, shift), release)
		face.emission_energy_multiplier = lerpf(ORANGE_BASE_EMISSION, 0.96, release)
		light.albedo_color = Color("ffa630").lerp(Color("ff5e00"), shift)
		light.albedo_color.a = 0.56 * release
		var pressDip: float = exp(-elapsed * 18.0) * 0.24
		var rebound: float = sin(elapsed * 22.0) * exp(-elapsed * 9.0) * 0.14
		padBody.scale = Vector3(1.0, clampf(1.0 - pressDip + rebound, 0.72, 1.16), 1.0)
	else:
		face.albedo_color = CYAN.lerp(Color.WHITE.lerp(Color("d6c1ff"), shift), release)
		light.albedo_color = Color(1.0, 0.93, 1.0).lerp(Color("be6bff"), shift)
		light.albedo_color.a = 0.86 * release
	halo.scale = Vector3.ONE * lerpf(0.54, 1.0, smoothstep(0.0, 0.32, elapsed))
