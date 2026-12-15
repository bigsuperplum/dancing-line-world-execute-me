extends Node3D

## 终点金字塔：使用模板中的官方 HalfPyramid 模型拼成双半金字塔。
## 开启动画严格对齐官方 #Template/[Scripts]/Trigger/Pyramid.gd（width=1.8m 单侧 / 3.6m 总门缝、duration=2.0s、TRANS_LINEAR 匀速平推展开、展开后保持常开），
## 内部保持官方干净深色通廊（无金色光柱、无光环、无中轴光球），兼容 LevelUI 结算、Demo 拖动与重试恢复。
const HALF_PYRAMID: ArrayMesh = preload("res://#Template/[Resources]/Models/HalfPyramid.obj")
const MODEL_HEIGHT: float = 60.02878
const PYRAMID_SCALE: float = 0.16
const PYRAMID_HEIGHT: float = MODEL_HEIGHT * PYRAMID_SCALE
const PYRAMID_CENTER_Z: float = 8.0
const CLOSED_GAP: float = 0.02
const OPEN_HALF_WIDTH: float = 1.8
const OPEN_GAP: float = OPEN_HALF_WIDTH * 2.0
const OPEN_DURATION: float = 2.0
const OPEN_LEAD: float = 1.10
const POST_COMPLETE_HOLD: float = 2.40
const SLAB_SIZE: Vector3 = Vector3(22.0, 14.0, 24.0)
const SLAB_CENTER: Vector3 = Vector3(0.0, -7.0, 6.0)
const GOLD_CORE: Color = Color("fff3c8")
const CYAN_WIRE: Color = Color("46e6f2")
const SLAB_COLOR: Color = Color("101824")

var level: Node3D
var pyramidMesh: ArrayMesh
var shellBodies: Array[StaticBody3D] = []
var leftHalf: Node3D
var rightHalf: Node3D
var pyramidShaderMats: Array[ShaderMaterial] = []
var arcWallsView: MeshInstance3D
var arcWallsMaterial: ShaderMaterial
var pyramidHeight: float = PYRAMID_HEIGHT
var apexBeacon: Node3D
var baseMaterial: StandardMaterial3D
var collectionCount: int = 0
var completed: bool = false
var completionElapsed: float = -1.0
var approachProgress: float = 0.0
var idleElapsed: float = 0.0
var baseBody: StaticBody3D
var pilotLight: MeshInstance3D
var darkField: MeshInstance3D
var approachWire: MeshInstance3D
var contacts: Array[MeshInstance3D] = []

func makeMaterial(color: Color, glow: float = 0.0, unshaded: bool = false) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	else:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		material.metallic = 0.06
		material.roughness = 0.56
	material.albedo_color = color
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material

func scaledHalfPyramid() -> ArrayMesh:
	var arrays: Array = HALF_PYRAMID.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for index: int in range(vertices.size()):
		vertices[index] *= PYRAMID_SCALE
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func build(ownerLevel: Node3D) -> void:
	level = ownerLevel
	name = "FinalPyramid"
	set_meta("finish_pyramid", true)
	var forward: Vector3 = level.segmentVelocities[-1]
	forward.y = 0.0
	forward = forward.normalized()
	position = level.routePosition(level.duration) + forward * 3.0 - Vector3.UP * 0.5
	basis = Basis(Vector3.UP.cross(forward), Vector3.UP, forward)
	pyramidMesh = scaledHalfPyramid()
	buildBase()
	buildPyramid()
	buildConcentricArcWalls()
	buildApexMarker()
	buildStandby()
	resetFinish()
	LevelManager.add_revive_listener(onRevive)

static var sharedPyramidObsidianShader: Shader = null

func createPyramidObsidianMaterial(isViewerRight: bool) -> ShaderMaterial:
	if sharedPyramidObsidianShader == null:
		sharedPyramidObsidianShader = Shader.new()
		sharedPyramidObsidianShader.code = """
shader_type spatial;
render_mode cull_back;

uniform float u_song_time = 0.0;
uniform float u_chasm_open = 0.0;
uniform float u_charge = 1.0;
uniform float u_is_viewer_right = 0.0;

varying vec3 v_local_pos;
varying vec3 v_local_normal;

float sdSegment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
	return length(pa - ba * h);
}

void vertex() {
	v_local_pos = VERTEX;
	v_local_normal = normalize(NORMAL);
}

void fragment() {
	vec3 lp = v_local_pos;
	vec3 ln = normalize(v_local_normal);
	float aa = max(length(fwidth(lp)), 0.015);

	// Deep obsidian-violet pyramid face matching Ch.08C terminal aesthetic;
	// inner vertical cut walls stay dark and clean (no gold glare or flat-wall bloom).
	vec3 obsBase = vec3(0.022, 0.020, 0.044);
	vec3 cyanWire = vec3(0.14, 0.84, 0.94);

	float isCutFace = step(0.85, abs(ln.x));
	float dBase = abs(lp.y);
	float dSeam = abs(lp.x);
	float dSideHip = abs(lp.z);
	float dCutSlant = abs(lp.y + abs(lp.z) - 9.6046) * 0.7071;
	float dOuterEdge = min(dBase, min(dSeam, dSideHip));
	float dInnerEdge = min(dBase, dCutSlant);
	float dEdge = mix(dOuterEdge, dInnerEdge, isCutFace);

	float wire = 1.0 - smoothstep(0.052, 0.125 + aa, dEdge);
	float innerRule = (1.0 - smoothstep(0.02, 0.070 + aa, abs(dOuterEdge - 0.34))) * (1.0 - isCutFace);
	float scan = (1.0 - smoothstep(0.015, 0.055 + aa, abs(fract(lp.y * 0.65) - 0.5))) * (1.0 - isCutFace * 0.75);

	vec3 col = mix(obsBase, obsBase * 0.62, isCutFace) + vec3(0.008, 0.012, 0.024) * scan;
	float pulse = 0.78 + 0.22 * sin(u_song_time * 3.4);
	float edgeGain = mix(1.08, 0.42, isCutFace);
	vec3 em = cyanWire * (wire * edgeGain * pulse + innerRule * 0.16);

	// Etch glowing ">_" terminal prompt onto the viewer-right front-facing slant face (ln.z < -0.45)
	if (u_is_viewer_right > 0.5 && isCutFace < 0.5 && ln.z < -0.45 && lp.y > 0.8 && lp.y < 6.4 && lp.x < -0.4) {
		vec2 gp = vec2((-lp.x - 2.65) / 1.38, (lp.y - 2.95) / 1.38);
		float dGtTop = sdSegment(gp, vec2(-0.82, 0.40), vec2(-0.14, 0.0));
		float dGtBot = sdSegment(gp, vec2(-0.82, -0.40), vec2(-0.14, 0.0));
		float dGt = min(dGtTop, dGtBot);
		float dUs = sdSegment(gp, vec2(0.08, -0.40), vec2(0.86, -0.40));
		float gtMask = 1.0 - smoothstep(0.055, 0.115 + aa * 0.35, dGt);
		float blink = 0.35 + 0.65 * smoothstep(-0.15, 0.15, sin(u_song_time * 4.8));
		float usMask = (1.0 - smoothstep(0.055, 0.115 + aa * 0.35, dUs)) * mix(blink, 1.0, smoothstep(0.15, 0.65, u_chasm_open));
		float glyphGlow = max(gtMask, usMask);
		float halo = exp(-min(dGt, dUs) * 3.8) * 0.24;
		vec3 promptCol = mix(cyanWire, vec3(0.78, 0.98, 1.0), 0.35);
		em += promptCol * (glyphGlow * 1.40 + halo) * (1.0 - u_chasm_open * 0.18);
	}

	ALBEDO = col;
	EMISSION = em * clamp(u_charge, 0.0, 1.0);
	ROUGHNESS = mix(mix(0.46, 0.66, isCutFace), 0.26, wire);
	METALLIC = mix(mix(0.28, 0.12, isCutFace), 0.46, wire);
}
"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sharedPyramidObsidianShader
	mat.set_shader_parameter(&"u_song_time", 0.0)
	mat.set_shader_parameter(&"u_chasm_open", 0.0)
	mat.set_shader_parameter(&"u_charge", 1.0)
	mat.set_shader_parameter(&"u_is_viewer_right", 1.0 if isViewerRight else 0.0)
	pyramidShaderMats.append(mat)
	return mat

func buildConcentricArcWalls() -> void:
	# T02: 3 tiered concentric dark arc walls behind the pyramid (Z = +16 / +23 / +31m, single ArrayMesh = +1 DC, 0 colliders)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var specs: Array[Dictionary] = [
		{"z": 16.0, "radius": 18.5, "height": 11.5, "thick": 0.95, "span": 0.66, "tint": Color("111828")},
		{"z": 23.0, "radius": 25.0, "height": 15.5, "thick": 1.15, "span": 0.76, "tint": Color("0e1524")},
		{"z": 31.0, "radius": 32.5, "height": 20.5, "thick": 1.35, "span": 0.86, "tint": Color("0b111e")},
	]
	var rimCol: Color = Color("36b6c6")
	var segs: int = 18
	for sp: Dictionary in specs:
		var zCenter: float = float(sp["z"])
		var rad: float = float(sp["radius"])
		var wallH: float = float(sp["height"])
		var thick: float = float(sp["thick"])
		var halfAng: float = float(sp["span"])
		var baseTint: Color = sp["tint"] as Color
		for sIdx: int in range(segs):
			var a0: float = lerpf(-halfAng, halfAng, float(sIdx) / float(segs))
			var a1: float = lerpf(-halfAng, halfAng, float(sIdx + 1) / float(segs))
			var p0In: Vector3 = Vector3(sin(a0) * rad, -0.5, zCenter + (cos(a0) - 1.0) * rad * 0.55)
			var p1In: Vector3 = Vector3(sin(a1) * rad, -0.5, zCenter + (cos(a1) - 1.0) * rad * 0.55)
			var p0Top: Vector3 = p0In + Vector3(0.0, wallH, 0.0)
			var p1Top: Vector3 = p1In + Vector3(0.0, wallH, 0.0)
			var p0OutTop: Vector3 = p0Top + Vector3(sin(a0) * thick, 0.0, thick)
			var p1OutTop: Vector3 = p1Top + Vector3(sin(a1) * thick, 0.0, thick)
			var nFront: Vector3 = Vector3(-sin((a0 + a1) * 0.5), 0.0, -1.0).normalized()
			emitWallQuad(st, p0In, p1In, p1Top, p0Top, nFront, baseTint.darkened(0.20), baseTint.lightened(0.08))
			emitWallQuad(st, p0Top, p1Top, p1OutTop, p0OutTop, Vector3.UP, rimCol, rimCol)
	var mesh: ArrayMesh = st.commit()
	var wallShader: Shader = Shader.new()
	wallShader.code = """
shader_type spatial;
render_mode cull_disabled;

uniform float u_power = 1.0;

varying vec3 v_col;
varying float v_is_rim;

void vertex() {
	v_col = COLOR.rgb;
	v_is_rim = step(0.75, NORMAL.y);
}

void fragment() {
	vec3 obs = v_col * mix(0.18, 0.55, u_power);
	vec3 rimCyan = vec3(0.16, 0.80, 0.92);
	ALBEDO = mix(obs, rimCyan * (0.55 * u_power), v_is_rim);
	ROUGHNESS = mix(0.68, 0.28, v_is_rim);
	METALLIC = mix(0.20, 0.45, v_is_rim);
	EMISSION = rimCyan * (v_is_rim * 0.46 * u_power);
}
"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = wallShader
	mat.set_shader_parameter(&"u_power", 1.0)
	arcWallsMaterial = mat
	arcWallsView = MeshInstance3D.new()
	arcWallsView.name = "PyramidConcentricArcWalls"
	arcWallsView.mesh = mesh
	arcWallsView.material_override = mat
	arcWallsView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arcWallsView.visibility_range_end = 155.0
	add_child(arcWallsView)

func emitWallQuad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, colBot: Color, colTop: Color) -> void:
	st.set_normal(n)
	st.set_color(colBot)
	st.add_vertex(a)
	st.set_color(colBot)
	st.add_vertex(b)
	st.set_color(colTop)
	st.add_vertex(c)
	st.set_color(colBot)
	st.add_vertex(a)
	st.set_color(colTop)
	st.add_vertex(c)
	st.set_color(colTop)
	st.add_vertex(d)

func buildBase() -> void:
	baseMaterial = makeMaterial(SLAB_COLOR, 0.0, false)
	baseMaterial.roughness = 0.74
	var view: MeshInstance3D = makeBox(SLAB_CENTER, SLAB_SIZE, baseMaterial, false)
	view.name = "PyramidVisibleBase"
	baseBody = StaticBody3D.new()
	baseBody.name = "PyramidVisibleBaseBody"
	baseBody.collision_layer = 2
	baseBody.collision_mask = 0
	add_child(baseBody)
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = view.mesh.create_trimesh_shape()
	collision.position = SLAB_CENTER
	baseBody.add_child(collision)
	var top: PackedVector3Array = []
	var outline: PackedVector2Array = []
	for corner: Vector3 in [Vector3(-SLAB_SIZE.x, SLAB_SIZE.y, -SLAB_SIZE.z), Vector3(SLAB_SIZE.x, SLAB_SIZE.y, -SLAB_SIZE.z), Vector3(SLAB_SIZE.x, SLAB_SIZE.y, SLAB_SIZE.z), Vector3(-SLAB_SIZE.x, SLAB_SIZE.y, SLAB_SIZE.z)]:
		top.append(view.global_transform * (corner * 0.5))
		outline.append(Vector2(top[-1].x, top[-1].z))
	level.floorMeshPairs.append({"view": view, "collider": collision, "style": "finish-base", "start": level.duration - 1.0, "end": level.duration + 1.0, "outline": outline})
	for indices: Vector3i in [Vector3i(0, 1, 2), Vector3i(0, 2, 3)]:
		level.registerFloorSurface(PackedVector3Array([top[indices.x], top[indices.y], top[indices.z]]))

func makeBox(center: Vector3, size: Vector3, material: Material, castShadow: bool = false) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material
	view.position = center
	add_child(view)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if castShadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return view

func buildPyramid() -> void:
	pyramidShaderMats.clear()
	leftHalf = Node3D.new()
	leftHalf.name = "PyramidLeftHalf"
	leftHalf.position = Vector3(-CLOSED_GAP * 0.5, 0.0, PYRAMID_CENTER_Z)
	add_child(leftHalf)
	# Note: in FinalPyramid basis (X = UP x forward), -X is viewer's right side -> etch ">_" on leftHalf front slant face!
	buildHalfBody(leftHalf, false, createPyramidObsidianMaterial(true), "PyramidFaceLeft")

	rightHalf = Node3D.new()
	rightHalf.name = "PyramidRightHalf"
	rightHalf.position = Vector3(CLOSED_GAP * 0.5, 0.0, PYRAMID_CENTER_Z)
	add_child(rightHalf)
	buildHalfBody(rightHalf, true, createPyramidObsidianMaterial(false), "PyramidFaceRight")

func buildHalfBody(holder: Node3D, mirrored: bool, material: Material, viewName: String) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "PyramidVisibleShell"
	body.collision_layer = 4
	body.collision_mask = 0
	if mirrored:
		body.rotation.y = PI
	holder.add_child(body)
	var view: MeshInstance3D = MeshInstance3D.new()
	view.name = viewName
	view.mesh = pyramidMesh
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	body.add_child(view)
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = pyramidMesh.create_trimesh_shape()
	body.add_child(collision)
	body.set_meta("visible_mesh", view)
	shellBodies.append(body)

func buildApexMarker() -> void:
	# Pure logical reference node above the pyramid summit for ending camera framing audits (zero visual mesh/glow).
	apexBeacon = Node3D.new()
	apexBeacon.name = "PyramidApexBeacon"
	apexBeacon.position = Vector3(0.0, PYRAMID_HEIGHT + 2.0, PYRAMID_CENTER_Z)
	add_child(apexBeacon)

func buildStandby() -> void:
	approachWire = makeBox(Vector3.ZERO, Vector3(0.23, 0.07, 1.0), makeMaterial(GOLD_CORE, 1.4, true))
	approachWire.name = "LastConductingLine"
	var shade: StandardMaterial3D = makeMaterial(Color.BLACK, 0.0, true)
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.no_depth_test = true
	shade.disable_fog = true
	shade.render_priority = 110
	darkField = makeBox(Vector3(0.0, 5.1, 0.3), Vector3(240.0, 240.0, 0.02), shade)
	darkField.name = "PowerOff"
	var source: MeshInstance3D = level.mvGameplay.get_node("CreationStage").power
	pilotLight = MeshInstance3D.new()
	pilotLight.name = "PowerStandby"
	pilotLight.mesh = source.mesh
	var lamp: StandardMaterial3D = source.material_override.duplicate() as StandardMaterial3D
	lamp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lamp.no_depth_test = true
	lamp.disable_fog = true
	lamp.render_priority = 112
	pilotLight.material_override = lamp
	pilotLight.position = Vector3(0.0, 5.1, 0.21)
	pilotLight.rotation.x = PI * 0.5
	pilotLight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pilotLight)
	var wire: StandardMaterial3D = makeMaterial(CYAN_WIRE, 0.0, true)
	wire.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wire.no_depth_test = true
	wire.disable_fog = true
	wire.render_priority = 111
	for side: int in [-1, 1]:
		for i: int in range(5):
			var p: Vector3 = Vector3(side * (1.84 + 1.83 * i), 5.1 if i < 2 else 5.96, 0.20)
			var section: MeshInstance3D = makeBox(p, Vector3(2.0 if i == 2 else 1.79, 0.127, 0.11), wire)
			if i == 2:
				section.position.y -= 0.43
				section.rotation.z = side * 0.44
			contacts.append(section)

func updateStandby(elapsed: float) -> void:
	var close: float = smoothstep(0.82, 1.32, elapsed)
	darkField.visible = elapsed > 1.10
	pilotLight.visible = elapsed > 1.24
	if darkField.visible:
		darkField.material_override.albedo_color.a = smoothstep(1.10, 1.38, elapsed)
	if pilotLight.visible:
		pilotLight.scale = Vector3.ONE * lerpf(1.62, 0.84, smoothstep(1.24, 1.82, elapsed))
	for i: int in range(contacts.size()):
		contacts[i].visible = elapsed > 1.24 and close > 0.78 and elapsed < 1.86 - 0.075 * (i % 5)

func complete(crowns: int) -> void:
	collectionCount = clampi(crowns, 0, 3)
	if completed:
		return
	completed = true
	completionElapsed = 0.0
	for shell: StaticBody3D in shellBodies:
		shell.collision_layer = 0
	updateDoorState(0.0, -1.0)

func resetFinish() -> void:
	completed = false
	completionElapsed = -1.0
	approachProgress = 0.0
	collectionCount = 0
	for shell: StaticBody3D in shellBodies:
		shell.collision_layer = 4
	approachWire.visible = false
	updateStandby(0.0)
	for mat: ShaderMaterial in pyramidShaderMats:
		if is_instance_valid(mat):
			mat.set_shader_parameter(&"u_chasm_open", 0.0)
			mat.set_shader_parameter(&"u_charge", 1.0)
	if is_instance_valid(arcWallsMaterial):
		arcWallsMaterial.set_shader_parameter(&"u_power", 1.0)
	if is_instance_valid(leftHalf):
		leftHalf.position.x = -CLOSED_GAP * 0.5
	if is_instance_valid(rightHalf):
		rightHalf.position.x = CLOSED_GAP * 0.5

func onRevive() -> void:
	resetFinish()

func focusPoint() -> Vector3:
	return to_global(Vector3(0.0, PYRAMID_HEIGHT * 0.52, PYRAMID_CENTER_Z))

func evalAnimTime(overrideTime: float = -1.0) -> float:
	if overrideTime >= 0.0:
		return overrideTime
	if is_instance_valid(level):
		var rawSongTime: Variant = level.get("songTime")
		if rawSongTime != null:
			var st: float = float(rawSongTime)
			if st > 0.001:
				return st
	return idleElapsed

func updateDeterministic(time: float) -> void:
	var clamped: float = maxf(0.0, time)
	updateIdle(clamped)
	updateDoorState(0.0, clamped)

func _process(delta: float) -> void:
	idleElapsed += delta
	var animT: float = evalAnimTime()
	updateIdle(animT)
	updateDoorState(delta, -1.0)

func updateIdle(animTime: float = -1.0) -> void:
	var t: float = evalAnimTime(animTime)
	for pMat: ShaderMaterial in pyramidShaderMats:
		if is_instance_valid(pMat):
			pMat.set_shader_parameter(&"u_song_time", t)

func evalOpenProgress(effectiveTime: float, totalDuration: float) -> float:
	var openStart: float = totalDuration - OPEN_LEAD
	return clampf((effectiveTime - openStart) / OPEN_DURATION, 0.0, 1.0)

func updateDoorState(delta: float, overrideSongTime: float = -1.0) -> void:
	var currentSongTime: float = overrideSongTime if overrideSongTime >= 0.0 else 0.0
	var totalDuration: float = 206.08
	if is_instance_valid(level):
		if overrideSongTime < 0.0:
			var rawSongTime: Variant = level.get("songTime")
			if rawSongTime != null:
				currentSongTime = float(rawSongTime)
		var rawDuration: Variant = level.get("duration")
		if rawDuration != null:
			totalDuration = float(rawDuration)

	var openStart: float = totalDuration - OPEN_LEAD
	if overrideSongTime >= 0.0 and overrideSongTime < openStart:
		if completed or approachProgress > 0.0 or approachWire.visible:
			resetFinish()
		return
	if not completed and currentSongTime < openStart:
		if approachProgress > 0.0 or approachWire.visible:
			resetFinish()
		return

	if completed and completionElapsed >= 0.0 and delta > 0.0:
		completionElapsed = minf(completionElapsed + delta, POST_COMPLETE_HOLD)

	var elapsed: float = 0.0
	if completed:
		elapsed = POST_COMPLETE_HOLD if completionElapsed < 0.0 else completionElapsed
		if overrideSongTime > totalDuration:
			elapsed = maxf(elapsed, overrideSongTime - totalDuration)
	elif overrideSongTime > totalDuration:
		elapsed = overrideSongTime - totalDuration

	var effectiveTime: float = (totalDuration + elapsed) if completed else currentSongTime
	# Official Dancing Line Pyramid opening: linear glide from closed seam to +/-1.8m (3.6m total) over 2.0s, staying open.
	approachProgress = evalOpenProgress(effectiveTime, totalDuration)

	var arrival: float = to_local(level.player.global_position).z if is_instance_valid(level) and is_instance_valid(level.player) else -100.0
	var advance: float = smoothstep(-14.6, -8.5, arrival)
	approachWire.visible = advance > 0.0 and arrival < -1.7 and not completed
	if approachWire.visible:
		var reach: float = (-1.7 - arrival) * advance
		approachWire.position = Vector3(0.0, -0.029, arrival + reach * 0.5)
		approachWire.scale.z = reach

	var powerDown: float = smoothstep(0.22, 1.12, elapsed) if completed else 0.0
	if completed:
		updateStandby(elapsed)
	else:
		updateStandby(0.0)

	for pMat: ShaderMaterial in pyramidShaderMats:
		if is_instance_valid(pMat):
			pMat.set_shader_parameter(&"u_chasm_open", approachProgress)
			pMat.set_shader_parameter(&"u_charge", 1.0 - powerDown * 0.85)
	if is_instance_valid(arcWallsMaterial):
		arcWallsMaterial.set_shader_parameter(&"u_power", 1.0 - powerDown)

	var gap: float = lerpf(CLOSED_GAP, OPEN_GAP, approachProgress)
	if is_instance_valid(leftHalf):
		leftHalf.position.x = -gap * 0.5
	if is_instance_valid(rightHalf):
		rightHalf.position.x = gap * 0.5

func _exit_tree() -> void:
	LevelManager.remove_revive_listener(onRevive)
