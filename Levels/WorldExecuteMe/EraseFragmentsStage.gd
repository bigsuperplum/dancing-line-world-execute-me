extends Node3D

const ALONG: Vector3 = Vector3(0.7071067812, 0.0, 0.7071067812)
const SIDE: Vector3 = Vector3(-0.7071067812, 0.0, 0.7071067812)
const ROAD_BASIS: Basis = Basis(SIDE, Vector3.UP, -ALONG)
const SLAB_DEPTH: float = 0.58
const TILE_PITCH: float = 0.675
const ERASE_DURATION: float = 0.78
const SELECT_PHASE: float = 0.14
const M60_VOXEL_PITCH_PILLAR: float = 0.42
const M60_VOXEL_PITCH_TEXT: float = 0.24
const M60_POP_PHASE: float = 0.06
const M60_FLY_DURATION: float = 0.82
const ACTIVE_MIN_TIME: float = 115.2
const ACTIVE_MAX_TIME: float = 128.5

var level: Node3D
var road: Node3D
var storyRef: Node3D
var originRef: Vector3 = Vector3.ZERO
var deckY: float = -0.5
var roadSpeed: float = 9.899495

var tilesMM: MultiMeshInstance3D
var tileMat: ShaderMaterial
var tilesData: Array[Dictionary] = []
var tilesTriggerT: PackedFloat32Array = PackedFloat32Array()
var tilesState: PackedFloat32Array = PackedFloat32Array()
var tilesMouth: PackedVector3Array = PackedVector3Array()
var tilesMouthCached: bool = false

var blocksMM: MultiMeshInstance3D
var blockMat: ShaderMaterial
var blocksData: Array[Dictionary] = []
var blocksTriggerT: PackedFloat32Array = PackedFloat32Array()
var blocksState: PackedFloat32Array = PackedFloat32Array()
var blocksMouth: PackedVector3Array = PackedVector3Array()
var blocksMouthCached: bool = false

var waveView: MeshInstance3D
var waveMat: ShaderMaterial

var milestone60Tab: Node3D
var milestone60Label: MeshInstance3D
var milestone60Meshes: Array[MeshInstance3D] = []
var milestone60CutShader: Shader
var milestone60CutMats: Array[ShaderMaterial] = []
var milestone60VoxelsMM: MultiMeshInstance3D
var milestone60VoxelMat: ShaderMaterial
var milestone60VoxelsData: Array[Dictionary] = []
var m60TriggerT: PackedFloat32Array = PackedFloat32Array()
var m60State: PackedFloat32Array = PackedFloat32Array()
var m60Mouth: PackedVector3Array = PackedVector3Array()
var m60MouthCached: bool = false
var m60OutsideSettled: bool = false
var milestone60MinT: float = 122.90
var milestone60MaxT: float = 123.36
var milestone60MaxCutT: float = 123.45
var milestone60BaseDeckY: float = -0.5
var milestone60SongTime: float = 123.288
var milestone60Cached: bool = false

func hashFrac(v: float) -> float:
	var s: float = sin(v * 127.1 + 311.7) * 43758.5453123
	return s - floor(s)

func hash31(p: Vector3) -> float:
	var s: float = sin(p.dot(Vector3(127.1, 311.7, 74.7))) * 43758.5453123
	return s - floor(s)

func build(ownerLevel: Node3D, ownerRoad: Node3D) -> void:
	name = "EraseFragmentsStage"
	level = ownerLevel
	road = ownerRoad
	originRef = road.origin
	roadSpeed = float(road.speed)
	deckY = float(level.plateauHeightAt(120.5)) - 0.5
	tileMat = createTileMaterial()
	blockMat = createBlockMaterial()
	waveMat = createWaveMaterial()
	buildDataPlaneMeshes()
	buildEraseWaveMesh()
	visible = false
	updateWorld(0.0, 0.0)

func resolveTrashMouthAt(queryTime: float) -> Vector3:
	if not is_instance_valid(storyRef) and is_instance_valid(level) and level.get("mvStory") != null:
		storyRef = level.get("mvStory") as Node3D
	if is_instance_valid(storyRef) and storyRef.has_method("trashMouthWorldAt"):
		return storyRef.call("trashMouthWorldAt", queryTime) as Vector3
	var tFallback: float = lerpf(120.55, 125.55, smoothstep(118.95, 124.05, queryTime))
	return (road.sampleAt(tFallback) as Vector3) + SIDE * 11.2 + Vector3.UP * 3.4

func buildUnitSlabMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Unit box spanning X in [-0.5..0.5], Y in [-1.0..0.0] (top flush at Y=0), Z in [-0.5..0.5].
	# UV2.y = 0.0 for top face, 1.0 for side/bottom faces.
	var faces: Array[Array] = [
		[Vector3.UP, 0.0, Vector3(-0.5, 0.0, -0.5), Vector3(0.5, 0.0, -0.5), Vector3(0.5, 0.0, 0.5), Vector3(-0.5, 0.0, 0.5)],
		[Vector3.DOWN, 1.0, Vector3(-0.5, -1.0, 0.5), Vector3(0.5, -1.0, 0.5), Vector3(0.5, -1.0, -0.5), Vector3(-0.5, -1.0, -0.5)],
		[Vector3.LEFT, 1.0, Vector3(-0.5, 0.0, 0.5), Vector3(-0.5, 0.0, -0.5), Vector3(-0.5, -1.0, -0.5), Vector3(-0.5, -1.0, 0.5)],
		[Vector3.RIGHT, 1.0, Vector3(0.5, 0.0, -0.5), Vector3(0.5, 0.0, 0.5), Vector3(0.5, -1.0, 0.5), Vector3(0.5, -1.0, -0.5)],
		[Vector3.FORWARD, 1.0, Vector3(-0.5, 0.0, -0.5), Vector3(-0.5, -1.0, -0.5), Vector3(0.5, -1.0, -0.5), Vector3(0.5, 0.0, -0.5)],
		[Vector3.BACK, 1.0, Vector3(0.5, 0.0, 0.5), Vector3(0.5, -1.0, 0.5), Vector3(-0.5, -1.0, 0.5), Vector3(-0.5, 0.0, 0.5)],
	]
	for face: Array in faces:
		var nrm: Vector3 = face[0] as Vector3
		var kindVal: float = float(face[1])
		var v0: Vector3 = face[2] as Vector3
		var v1: Vector3 = face[3] as Vector3
		var v2: Vector3 = face[4] as Vector3
		var v3: Vector3 = face[5] as Vector3
		st.set_normal(nrm)
		st.set_color(Color.WHITE)
		st.set_uv2(Vector2(0.0, kindVal))
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(v0)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(v1)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(v2)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(v0)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(v2)
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v3)
	return st.commit()

func buildUnitBlockMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Unit data block spanning X in [-0.5..0.5], Y in [0.0..1.0] (bottom flush at Y=0), Z in [-0.5..0.5].
	var faces: Array[Array] = [
		[Vector3.UP, 0.0, Vector3(-0.5, 1.0, -0.5), Vector3(0.5, 1.0, -0.5), Vector3(0.5, 1.0, 0.5), Vector3(-0.5, 1.0, 0.5)],
		[Vector3.DOWN, 1.0, Vector3(-0.5, 0.0, 0.5), Vector3(0.5, 0.0, 0.5), Vector3(0.5, 0.0, -0.5), Vector3(-0.5, 0.0, -0.5)],
		[Vector3.LEFT, 1.0, Vector3(-0.5, 1.0, 0.5), Vector3(-0.5, 1.0, -0.5), Vector3(-0.5, 0.0, -0.5), Vector3(-0.5, 0.0, 0.5)],
		[Vector3.RIGHT, 1.0, Vector3(0.5, 1.0, -0.5), Vector3(0.5, 1.0, 0.5), Vector3(0.5, 0.0, 0.5), Vector3(0.5, 0.0, -0.5)],
		[Vector3.FORWARD, 1.0, Vector3(-0.5, 1.0, -0.5), Vector3(-0.5, 0.0, -0.5), Vector3(0.5, 0.0, -0.5), Vector3(0.5, 1.0, -0.5)],
		[Vector3.BACK, 1.0, Vector3(0.5, 1.0, 0.5), Vector3(0.5, 0.0, 0.5), Vector3(-0.5, 0.0, 0.5), Vector3(-0.5, 1.0, 0.5)],
	]
	for face: Array in faces:
		var nrm: Vector3 = face[0] as Vector3
		var kindVal: float = float(face[1])
		var v0: Vector3 = face[2] as Vector3
		var v1: Vector3 = face[3] as Vector3
		var v2: Vector3 = face[4] as Vector3
		var v3: Vector3 = face[5] as Vector3
		st.set_normal(nrm)
		st.set_color(Color.WHITE)
		st.set_uv2(Vector2(0.0, kindVal))
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(v0)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(v1)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(v2)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(v0)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(v2)
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v3)
	return st.commit()

func createTileMaterial() -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;

uniform float songTime = 0.0;
uniform float beat = 0.0;

varying vec2 vCellP;
varying vec2 vLocalUv;
varying float vKind;
varying float vFlash;
varying float vErase;
varying float vTileT;
varying float vOuterSide;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float stroke(float v, float width, float aa) {
	return 1.0 - smoothstep(width, width + aa, abs(v));
}

float gridLine(vec2 p, float pitch, float thickness, float aa) {
	vec2 d = abs(fract(p / pitch + 0.5) - 0.5) * pitch;
	return stroke(min(d.x, d.y), thickness, aa) * (1.0 - smoothstep(0.14, 0.45, aa / pitch));
}

void vertex() {
	// INSTANCE_CUSTOM: x = tile center local-X (relative to road center), y = tile center along-meters (t * speed), z = selectFlash, w = eraseProg
	// COLOR: r = tileW, g = tileL, b = tileT normalized, a = outerEdgeFlag
	float tileW = max(COLOR.r * 2.0, 0.05);
	float tileL = max(COLOR.g * 2.0, 0.05);
	vCellP = vec2(INSTANCE_CUSTOM.x + VERTEX.x * tileW, INSTANCE_CUSTOM.y - VERTEX.z * tileL);
	vLocalUv = UV;
	vKind = UV2.y;
	vFlash = INSTANCE_CUSTOM.z;
	vErase = INSTANCE_CUSTOM.w;
	vTileT = 119.0 + COLOR.b * 8.0;
	vOuterSide = COLOR.a;
}

void fragment() {
	float aa = clamp(length(fwidth(vCellP)) * 0.55, 0.008, 0.35);
	float disMix = smoothstep(122.05, 122.65, vTileT);
	vec3 base = mix(vec3(0.052, 0.115, 0.147), vec3(0.088, 0.068, 0.112), disMix);
	vec3 pen = mix(vec3(0.38, 0.82, 0.88), vec3(0.76, 0.42, 0.54), disMix);
	vec3 lightCol = mix(vec3(0.31, 0.68, 0.74), vec3(0.86, 0.34, 0.48), disMix);

	// Match LyricSurface.gdshader 118.32..125.66 arrival blend from ISOLATION
	float arrive = smoothstep(117.61, 118.32, songTime);
	float aheadSteps = 0.0;
	aheadSteps += smoothstep(111.88, 112.00, songTime);
	aheadSteps += smoothstep(112.83, 112.95, songTime);
	aheadSteps += smoothstep(113.78, 113.90, songTime);
	aheadSteps += smoothstep(114.69, 114.81, songTime);
	aheadSteps += smoothstep(115.64, 115.76, songTime);
	aheadSteps += smoothstep(116.62, 116.74, songTime);
	float aheadDrop = clamp(aheadSteps / 6.0, 0.0, 1.0);
	vec3 aheadTone = aheadDrop < 0.5
		? mix(vec3(0.71, 0.75, 0.80), vec3(0.41, 0.46, 0.54), aheadDrop * 2.0)
		: mix(vec3(0.41, 0.46, 0.54), vec3(0.17, 0.22, 0.31), (aheadDrop - 0.5) * 2.0);

	// Seamless 1.35m mosaic grid + subtle sub-cell memory ticks (matched to LyricSurface.gdshader)
	vec2 mCell = floor(vCellP / 1.35);
	float mTone = 0.85 + 0.30 * hash21(mCell);
	base *= mix(1.0, mTone, 0.48);
	float majorGrid = gridLine(vCellP, 1.35, 0.024, aa);
	float subGrid = gridLine(vCellP, 0.675, 0.011, aa) * 0.22;
	vec2 sCell = floor(vCellP / 0.675);
	vec2 sOff = fract(vCellP / 0.675) - 0.5;
	float cellBit = step(0.64, hash21(sCell + vec2(3.7, 9.1))) * (1.0 - smoothstep(0.09, 0.15, max(abs(sOff.x), abs(sOff.y))));
	float ink = clamp(majorGrid * 0.34 + subGrid + cellBit * 0.14, 0.0, 1.0);

	base = mix(aheadTone * aheadTone, base, arrive);
	ink *= arrive;
	lightCol *= arrive;

	vec3 col = mix(base, pen, ink);
	vec3 emit = col * 0.055;

	// Outer rim matching LyricRoad wide plane border on outermost tiles
	if (vKind < 0.5 && vOuterSide > 0.5) {
		float edgeD = vOuterSide > 0.75 ? (1.0 - vLocalUv.x) : vLocalUv.x;
		float outerRim = 1.0 - smoothstep(0.05, 0.17, edgeD);
		col = mix(col, lightCol, outerRim * 0.55);
		emit += lightCol * outerRim * 0.20;
	}

	if (vKind > 0.5) {
		col = base * 0.34;
		emit = base * 0.04;
	}

	// Erase selection border & hot crimson/coral disintegration glow
	float boxEdge = max(abs(vLocalUv.x - 0.5), abs(vLocalUv.y - 0.5));
	float selBorder = smoothstep(0.36, 0.46, boxEdge);
	vec3 delCrimson = vec3(1.00, 0.22, 0.40);
	vec3 delWarm = vec3(1.00, 0.52, 0.42);
	float selAmt = clamp(vFlash, 0.0, 1.0);
	float flyAmt = clamp(vErase, 0.0, 1.0);
	vec3 delTint = mix(delCrimson, delWarm, flyAmt * 0.65);

	col = mix(col, delTint, clamp(selAmt * (0.28 + 0.68 * selBorder) + flyAmt * 0.58, 0.0, 1.0));
	emit += delTint * (selAmt * (0.35 + 1.15 * selBorder) + flyAmt * (0.65 + 0.45 * selBorder));

	ALBEDO = col;
	EMISSION = emit + lightCol * (0.04 * beat * arrive);
	METALLIC = 0.025;
	ROUGHNESS = mix(0.765, 0.30, max(selAmt, flyAmt));
}
"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	return mat

func createBlockMaterial() -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;

uniform float songTime = 0.0;
uniform float beat = 0.0;

varying vec3 vCol;
varying float vKind;
varying float vFlash;
varying float vErase;
varying vec2 vUv;

void vertex() {
	vCol = COLOR.rgb;
	vKind = UV2.y;
	vFlash = INSTANCE_CUSTOM.z;
	vErase = INSTANCE_CUSTOM.w;
	vUv = UV;
}

void fragment() {
	float arrive = smoothstep(117.61, 118.32, songTime);
	vec3 baseCol = mix(vCol * 0.45, vCol, arrive);
	float topLift = vKind < 0.5 ? 1.14 : 0.74;
	vec3 col = baseCol * topLift;
	float boxBorder = smoothstep(0.34, 0.46, max(abs(vUv.x - 0.5), abs(vUv.y - 0.5)));
	vec3 delGlow = mix(vec3(1.00, 0.24, 0.44), vec3(1.00, 0.72, 0.44), vErase * 0.6);
	float hi = clamp(vFlash * 0.85 + vErase * 0.65, 0.0, 1.0);
	col = mix(col, delGlow, hi * (0.38 + 0.52 * boxBorder));
	ALBEDO = col;
	EMISSION = baseCol * (0.14 * arrive) + delGlow * (vFlash * (0.55 + 0.95 * boxBorder) + vErase * 0.78);
	METALLIC = 0.14;
	ROUGHNESS = mix(0.46, 0.20, hi);
}
"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	return mat

func createWaveMaterial() -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, unshaded, blend_add, depth_draw_never, fog_disabled;

uniform float songTime = 0.0;
uniform float waveAlpha = 0.0;
uniform float disMix = 0.0;

varying vec2 vUv;
varying float vRole;

void vertex() {
	vUv = UV;
	vRole = UV2.y;
}

void fragment() {
	float endFade = 1.0 - smoothstep(0.40, 0.50, abs(vUv.x - 0.5));
	float scanFlicker = 0.86 + 0.14 * sin(vUv.x * 68.0 + songTime * 24.0);
	float fogAtten = 1.0 - smoothstep(46.0, 82.0, length(VERTEX));
	vec3 trailCol = mix(vec3(0.24, 0.94, 0.98), vec3(0.96, 0.36, 0.56), disMix);
	vec3 frontCol = mix(vec3(1.00, 0.22, 0.44), vec3(1.00, 0.32, 0.34), disMix);
	vec3 bladeTip = mix(vec3(0.45, 0.98, 1.00), vec3(1.00, 0.74, 0.52), disMix);
	if (vRole < 0.5) {
		// Ground sweep glow band: crimson front -> electric cyan (erase) / rose-crimson (disheartened) trail
		float frontLine = exp(-pow((vUv.y - 0.18) / 0.09, 2.0));
		float trail = smoothstep(0.05, 0.22, vUv.y) * (1.0 - smoothstep(0.22, 0.98, vUv.y));
		vec3 col = mix(trailCol, frontCol, smoothstep(0.48, 0.16, vUv.y));
		float a = (frontLine * 1.15 + trail * 0.48) * endFade * scanFlicker * waveAlpha * fogAtten;
		ALBEDO = col * (1.35 + frontLine * 0.85) * fogAtten;
		ALPHA = clamp(a, 0.0, 0.95);
	} else {
		// Upright crisp laser blade crest
		float hFade = pow(1.0 - clamp(vUv.y, 0.0, 1.0), 1.6);
		vec3 col = mix(frontCol, bladeTip, clamp(vUv.y * 1.15, 0.0, 1.0));
		ALBEDO = col * 1.55 * fogAtten;
		ALPHA = clamp(hFade * endFade * scanFlicker * waveAlpha * 0.88 * fogAtten, 0.0, 0.92);
	}
}
"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	return mat

func appendSideSpanTiles(row: int, sideSign: int, spanA: float, spanB: float, outerLeftEdge: bool, outerRightEdge: bool, tMid: float, rowLen: float, cMid: float, rowDeckY: float, carvedEdge: float, blockPalette: Array[Color], disPalette: Array[Color]) -> void:
	var availW: float = spanB - spanA
	if availW < 0.06:
		return
	var tileCount: int = maxi(1, ceili(availW / TILE_PITCH))
	var stepW: float = availW / float(tileCount)
	var isDis: bool = tMid >= float(road.ERASE_ZONE_SPLIT)
	var maxOutDist: float = 2.6
	var waveHitT: float = float(road.eraseWaveSongTimeFor(tMid))
	var pal: Array[Color] = disPalette if isDis else blockPalette
	for colIdx: int in range(tileCount):
		var x0: float = spanA + float(colIdx) * stepW
		var x1: float = x0 + stepW
		var xMid: float = (x0 + x1) * 0.5
		var isOuter: bool = (outerLeftEdge and colIdx == 0) or (outerRightEdge and colIdx == tileCount - 1)
		var outerFlag: float = 0.0
		if isOuter:
			outerFlag = 0.90 if sideSign > 0 else 0.60
		var distFromPath: float = absf(xMid - carvedEdge)
		var seedVal: float = float(row * 53 + colIdx * 17 + (1 if sideSign < 0 else 2) * 7)
		var hA: float = hashFrac(seedVal * 1.13)
		var hB: float = hashFrac(seedVal * 2.41 + 9.2)
		var hC: float = hashFrac(seedVal * 3.77 + 4.1)
		var stagger: float = clampf(distFromPath * 0.014, 0.0, 0.075) + (hA - 0.5) * 0.032
		var triggerSongT: float = waveHitT + stagger
		# Route both erase fragments and disheartened wings cleanly into the gliding MemoryBin
		var toTrash: bool = (sideSign > 0) or (hB > 0.22)
		var basePos: Vector3 = originRef + ALONG * (tMid * roadSpeed) + SIDE * xMid + Vector3.UP * (rowDeckY - 0.001)
		var tileW: float = maxf(0.05, stepW)
		var tileL: float = maxf(0.05, rowLen)
		tilesData.append({
			"pos": basePos,
			"size": Vector3(tileW, SLAB_DEPTH, tileL),
			"gridX": xMid - cMid,
			"gridY": tMid * roadSpeed,
			"tileT": tMid,
			"deckY": rowDeckY,
			"outerFlag": outerFlag,
			"triggerT": triggerSongT,
			"side": sideSign,
			"toTrash": toTrash,
			"maxOut": maxOutDist,
			"hA": hA,
			"hB": hB,
			"hC": hC,
			"lastState": -2.0,
		})
		if availW > 0.35 and hC > 0.64 and distFromPath > 0.24:
			var bKind: int = int(floor(hA * 3.0)) % 3
			var bSize: Vector3
			if bKind == 0:
				bSize = Vector3(minf(tileW * 0.84, 0.56), 0.09 + hB * 0.08, minf(tileL * 0.44, 0.26))
			elif bKind == 1:
				bSize = Vector3(minf(tileW * 0.62, 0.38), 0.14 + hB * 0.14, minf(tileL * 0.62, 0.38))
			else:
				bSize = Vector3(minf(tileW * 0.42, 0.25), 0.22 + hB * 0.16, minf(tileL * 0.42, 0.25))
			var bCol: Color = pal[int(floor((hA + hB) * 13.0)) % pal.size()]
			blocksData.append({
				"pos": basePos + Vector3.UP * 0.004,
				"size": bSize,
				"color": bCol,
				"tileT": tMid,
				"deckY": rowDeckY,
				"triggerT": triggerSongT - 0.025,
				"side": sideSign,
				"toTrash": (sideSign > 0) or (hA > 0.15),
				"maxOut": maxOutDist,
				"hA": hA,
				"hB": hB,
				"hC": hC,
				"lastState": -2.0,
			})

func buildDataPlaneMeshes() -> void:
	tilesData.clear()
	blocksData.clear()
	var rowCount: int = int(road.eraseRowCount)
	if rowCount <= 0:
		return
	var blockPalette: Array[Color] = [
		Color("264662"),
		Color("3b8c9c"),
		Color("d6e5eb"),
		Color("e5be70"),
		Color("df4a64"),
		Color("4b6b88"),
	]
	var disPalette: Array[Color] = [
		Color("4e243e"),
		Color("9c2b48"),
		Color("df4a64"),
		Color("d8b8c4"),
		Color("e5be70"),
		Color("2b3c58"),
	]
	var hasHeart: bool = bool(road.hasHeartCut)
	var hStart: float = float(road.heartIslandStart)
	var hEnd: float = float(road.heartIslandEnd)
	var hLRel: float = float(road.HEART_ISLAND_LEFT)
	var hRRel: float = float(road.HEART_ISLAND_RIGHT)
	for row: int in range(rowCount):
		var t0: float = float(road.eraseRowStarts[row])
		var t1: float = float(road.eraseRowEnds[row])
		var tMid: float = (t0 + t1) * 0.5
		var rowLen: float = maxf(0.05, (t1 - t0) * roadSpeed)
		var cMid: float = float(road.valueAt(road.centers, tMid))
		var rowDeckY: float = float((road.sampleAt(tMid) as Vector3).y)
		var spMid: float = float(road.eraseSheetHalfSpanAt(tMid))
		var fullL: float = cMid - spMid
		var fullR: float = cMid + spMid
		var carvedL: float = float(road.eraseRowLeft[row])
		var carvedR: float = float(road.eraseRowRight[row])

		# Left erasable wing [fullL .. carvedL]
		appendSideSpanTiles(row, -1, fullL, carvedL, true, false, tMid, rowLen, cMid, rowDeckY, carvedL, blockPalette, disPalette)
		# Right erasable wing [carvedR .. fullR] — split cleanly around detached HeartCut island (124.58..125.02)
		if hasHeart and tMid >= hStart and tMid < hEnd:
			var islLAbs: float = cMid + hLRel
			var islRAbs: float = cMid + hRRel
			appendSideSpanTiles(row, 1, carvedR, minf(islLAbs, fullR), false, false, tMid, rowLen, cMid, rowDeckY, carvedR, blockPalette, disPalette)
			appendSideSpanTiles(row, 1, maxf(islRAbs, carvedR), fullR, false, true, tMid, rowLen, cMid, rowDeckY, carvedR, blockPalette, disPalette)
		else:
			appendSideSpanTiles(row, 1, carvedR, fullR, false, true, tMid, rowLen, cMid, rowDeckY, carvedR, blockPalette, disPalette)

		# Also scatter matching low-profile 0-collision data blocks over the central path BEFORE the wave hits,
		# so the intact plane shows uniform scattered data with ZERO route spoiler; the Erase Wave sweeps them
		# cleanly away >= 0.55s ahead of the player line!
		var pathW: float = carvedR - carvedL
		if pathW > 0.60:
			var isDisP: bool = tMid >= float(road.ERASE_ZONE_SPLIT)
			var palP: Array[Color] = disPalette if isDisP else blockPalette
			var pWaveHitT: float = float(road.eraseWaveSongTimeFor(tMid))
			var pCount: int = maxi(1, floori(pathW / TILE_PITCH))
			var pStep: float = pathW / float(pCount)
			for pCol: int in range(pCount):
				var px: float = carvedL + (float(pCol) + 0.5) * pStep
				var pSeed: float = float(row * 71 + pCol * 29 + 13)
				var phA: float = hashFrac(pSeed * 1.19)
				var phB: float = hashFrac(pSeed * 2.53 + 5.7)
				var phC: float = hashFrac(pSeed * 3.89 + 2.3)
				if phC <= 0.68:
					continue
				var pbKind: int = int(floor(phA * 3.0)) % 3
				var pbSize: Vector3
				if pbKind == 0:
					pbSize = Vector3(minf(pStep * 0.78, 0.52), 0.08 + phB * 0.07, minf(rowLen * 0.42, 0.24))
				elif pbKind == 1:
					pbSize = Vector3(minf(pStep * 0.58, 0.36), 0.12 + phB * 0.11, minf(rowLen * 0.58, 0.36))
				else:
					pbSize = Vector3(minf(pStep * 0.40, 0.24), 0.18 + phB * 0.12, minf(rowLen * 0.40, 0.24))
				var pbCol: Color = palP[int(floor((phA + phB) * 11.0)) % palP.size()]
				var pTrigT: float = pWaveHitT - 0.045
				var pPos: Vector3 = originRef + ALONG * (tMid * roadSpeed) + SIDE * px + Vector3.UP * (rowDeckY + 0.002)
				var pSideSign: int = 1 if px >= cMid else -1
				blocksData.append({
					"pos": pPos,
					"size": pbSize,
					"color": pbCol,
					"tileT": tMid,
					"deckY": rowDeckY,
					"triggerT": pTrigT,
					"side": pSideSign,
					"toTrash": phA > 0.15,
					"maxOut": 2.4,
					"hA": phA,
					"hB": phB,
					"hC": phC,
					"lastState": -2.0,
				})

	if not tilesData.is_empty():
		var mmT: MultiMesh = MultiMesh.new()
		mmT.transform_format = MultiMesh.TRANSFORM_3D
		mmT.use_colors = true
		mmT.use_custom_data = true
		mmT.mesh = buildUnitSlabMesh()
		mmT.instance_count = tilesData.size()
		tilesTriggerT.resize(tilesData.size())
		tilesState.resize(tilesData.size())
		for idx: int in range(tilesData.size()):
			var d: Dictionary = tilesData[idx]
			var sz: Vector3 = d["size"] as Vector3
			d["lastState"] = 0.0
			tilesTriggerT[idx] = float(d["triggerT"])
			tilesState[idx] = 0.0
			mmT.set_instance_transform(idx, Transform3D(ROAD_BASIS * Basis.from_scale(sz), d["pos"] as Vector3))
			mmT.set_instance_color(idx, Color(clampf(sz.x * 0.5, 0.01, 1.0), clampf(sz.z * 0.5, 0.01, 1.0), clampf((float(d["tileT"]) - 119.0) / 8.0, 0.0, 1.0), float(d["outerFlag"])))
			mmT.set_instance_custom_data(idx, Color(float(d["gridX"]), float(d["gridY"]), 0.0, 0.0))
		tilesMM = MultiMeshInstance3D.new()
		tilesMM.name = "EraseDataTilesMM"
		tilesMM.multimesh = mmT
		tilesMM.material_override = tileMat
		tilesMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tilesMM.extra_cull_margin = 24.0
		add_child(tilesMM)

	if not blocksData.is_empty():
		var mmB: MultiMesh = MultiMesh.new()
		mmB.transform_format = MultiMesh.TRANSFORM_3D
		mmB.use_colors = true
		mmB.use_custom_data = true
		mmB.mesh = buildUnitBlockMesh()
		mmB.instance_count = blocksData.size()
		blocksTriggerT.resize(blocksData.size())
		blocksState.resize(blocksData.size())
		for idx: int in range(blocksData.size()):
			var b: Dictionary = blocksData[idx]
			var sz: Vector3 = b["size"] as Vector3
			b["lastState"] = 0.0
			blocksTriggerT[idx] = float(b["triggerT"])
			blocksState[idx] = 0.0
			mmB.set_instance_transform(idx, Transform3D(ROAD_BASIS * Basis.from_scale(sz), b["pos"] as Vector3))
			mmB.set_instance_color(idx, b["color"] as Color)
			mmB.set_instance_custom_data(idx, Color(0.0, 0.0, 0.0, 0.0))
		blocksMM = MultiMeshInstance3D.new()
		blocksMM.name = "EraseDataBlocksMM"
		blocksMM.multimesh = mmB
		blocksMM.material_override = blockMat
		blocksMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blocksMM.extra_cull_margin = 24.0
		add_child(blocksMM)

func buildEraseWaveMesh() -> void:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var halfW: float = 6.75
	# Ground sweep ribbon (role = 0.0): spans Z in [-0.18..+0.95] (front = -Z = +ALONG in ROAD_BASIS)
	var g0: Vector3 = Vector3(-halfW, 0.032, -0.22)
	var g1: Vector3 = Vector3(halfW, 0.032, -0.22)
	var g2: Vector3 = Vector3(halfW, 0.032, 0.96)
	var g3: Vector3 = Vector3(-halfW, 0.032, 0.96)
	st.set_normal(Vector3.UP)
	st.set_color(Color.WHITE)
	st.set_uv2(Vector2(0.0, 0.0))
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(g0)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(g1)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(g2)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(g0)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(g2)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(g3)

	# Upright crisp laser blade crest (role = 1.0)
	var b0: Vector3 = Vector3(-halfW, 0.03, 0.0)
	var b1: Vector3 = Vector3(halfW, 0.03, 0.0)
	var b2: Vector3 = Vector3(halfW, 0.56, 0.0)
	var b3: Vector3 = Vector3(-halfW, 0.56, 0.0)
	st.set_normal(Vector3.BACK)
	st.set_color(Color.WHITE)
	st.set_uv2(Vector2(0.0, 1.0))
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(b0)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(b1)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(b2)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(b0)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(b2)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(b3)

	waveView = MeshInstance3D.new()
	waveView.name = "EraseWaveFront"
	waveView.mesh = st.commit()
	waveView.material_override = waveMat
	waveView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	waveView.visible = false
	add_child(waveView)

func computeErasedTransform(basePos: Vector3, sz: Vector3, age: float, sideSign: int, toTrash: bool, maxOut: float, tileT: float, rowDeckY: float, hA: float, hB: float, hC: float, mouthPos: Vector3) -> Dictionary:
	if age <= 0.0:
		return {"xf": Transform3D(ROAD_BASIS * Basis.from_scale(sz), basePos), "flash": 0.0, "erase": 0.0, "state": 0.0}
	if age >= ERASE_DURATION:
		return {"xf": Transform3D(Basis.from_scale(Vector3(0.0001, 0.0001, 0.0001)), basePos - Vector3.UP * 20.0), "flash": 0.0, "erase": 1.0, "state": 2.0}
	if age < SELECT_PHASE:
		var uSel: float = age / SELECT_PHASE
		var popY: float = sin(uSel * PI * 0.85) * (0.11 + hA * 0.06)
		var jitterX: float = sin(uSel * TAU * 2.5 + hB * 10.0) * 0.025 * uSel
		var tilt: Basis = Basis.from_euler(Vector3((hC - 0.5) * 0.14 * uSel, 0.0, -float(sideSign) * 0.09 * uSel))
		var sc: Vector3 = sz * (0.94 + 0.03 * sin(uSel * PI))
		return {
			"xf": Transform3D(ROAD_BASIS * tilt * Basis.from_scale(sc), basePos + Vector3.UP * popY + SIDE * jitterX),
			"flash": smoothstep(0.0, 0.45, uSel),
			"erase": 0.0,
			"state": 1.0 + age,
		}
	var flyDur: float = ERASE_DURATION - SELECT_PHASE
	var u: float = clampf((age - SELECT_PHASE) / flyDur, 0.0, 1.0)
	var uEase: float = u * u * (2.4 - 1.4 * u)
	var pos: Vector3
	var rotEuler: Vector3
	var scFactor: float
	if toTrash:
		# Quadratic Bezier arc into the moving MemoryBin mouth; split fluidly around 60% silver obelisk (t~122.91..123.36, relC~2.29..9.04)
		var startP: Vector3 = basePos + Vector3.UP * 0.10
		var ctrlP: Vector3 = startP.lerp(mouthPos, 0.46) + Vector3.UP * (3.5 + hA * 3.1) + ALONG * ((hB - 0.5) * 2.2)
		if tileT >= 122.15 and tileT <= 123.55:
			var cRef: float = float(road.valueAt(road.centers, tileT))
			if tileT < 122.95:
				# Curve cleanly outward past the front-right face of the 60% silver obelisk
				var skirtOut: float = smoothstep(122.15, 122.65, tileT)
				var outerTarget: Vector3 = originRef + ALONG * (minf(tileT + 0.05, 122.68) * roadSpeed) + SIDE * (cRef + 13.6 + hA * 2.0) + Vector3.UP * (rowDeckY + 4.4 + hB * 2.2)
				ctrlP = ctrlP.lerp(outerTarget, skirtOut)
			else:
				# Curve cleanly forward past the rear of the 60% silver obelisk before swinging into the bin
				var skirtRear: float = 1.0 - smoothstep(123.30, 123.62, tileT)
				var rearTarget: Vector3 = originRef + ALONG * (maxf(tileT + 0.65, 124.15) * roadSpeed) + SIDE * (cRef + 1.4 + (hA - 0.5) * 1.4) + Vector3.UP * (rowDeckY + 5.2 + hB * 2.0)
				ctrlP = ctrlP.lerp(rearTarget, skirtRear)
		var inv: float = 1.0 - uEase
		pos = inv * inv * startP + 2.0 * inv * uEase * ctrlP + uEase * uEase * mouthPos
		rotEuler = Vector3(u * (3.8 + hA * 3.0), u * (4.4 + hB * 2.8), -u * (3.2 + hC * 3.6))
		scFactor = maxf(0.02, 1.0 - pow(u, 1.45) * 0.92)
	else:
		# Subtle outward digital dust crumble on far left edge
		var rawOut: float = (1.5 + hA * 2.2) * u + 1.6 * u * u
		var outDist: float = minf(rawOut, maxOut * (0.35 + 0.65 * u))
		var dropY: float = 0.10 + 0.68 * u - 10.6 * u * u
		var driftAlong: float = (hB - 0.5) * 2.0 * u
		pos = basePos + SIDE * (float(sideSign) * outDist) + ALONG * driftAlong + Vector3.UP * dropY
		rotEuler = Vector3((hC - 0.5) * 3.4 * u, (hA - 0.5) * 2.8 * u, -float(sideSign) * (0.10 + (2.6 + hB * 2.2) * u))
		scFactor = maxf(0.02, 1.0 - pow(u, 1.25) * 0.94)
	var rotB: Basis = ROAD_BASIS * Basis.from_euler(rotEuler) * Basis.from_scale(sz * scFactor)
	return {
		"xf": Transform3D(rotB, pos),
		"flash": maxf(0.0, 1.0 - u * 2.4),
		"erase": u,
		"state": 1.0 + age,
	}

func buildUnitCenteredCubeMesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Unit cube centered at origin [-0.5..0.5]^3; UV2.y = 0.0 for top/front faces, 1.0 for flanks/bottom.
	var faces: Array[Array] = [
		[Vector3.UP, 0.0, Vector3(-0.5, 0.5, -0.5), Vector3(0.5, 0.5, -0.5), Vector3(0.5, 0.5, 0.5), Vector3(-0.5, 0.5, 0.5)],
		[Vector3.DOWN, 1.0, Vector3(-0.5, -0.5, 0.5), Vector3(0.5, -0.5, 0.5), Vector3(0.5, -0.5, -0.5), Vector3(-0.5, -0.5, -0.5)],
		[Vector3.LEFT, 1.0, Vector3(-0.5, 0.5, 0.5), Vector3(-0.5, 0.5, -0.5), Vector3(-0.5, -0.5, -0.5), Vector3(-0.5, -0.5, 0.5)],
		[Vector3.RIGHT, 1.0, Vector3(0.5, 0.5, -0.5), Vector3(0.5, 0.5, 0.5), Vector3(0.5, -0.5, 0.5), Vector3(0.5, -0.5, -0.5)],
		[Vector3.FORWARD, 0.0, Vector3(-0.5, 0.5, -0.5), Vector3(-0.5, -0.5, -0.5), Vector3(0.5, -0.5, -0.5), Vector3(0.5, 0.5, -0.5)],
		[Vector3.BACK, 0.0, Vector3(0.5, 0.5, 0.5), Vector3(0.5, -0.5, 0.5), Vector3(-0.5, -0.5, 0.5), Vector3(-0.5, 0.5, 0.5)],
	]
	for face: Array in faces:
		var nrm: Vector3 = face[0] as Vector3
		var kindVal: float = float(face[1])
		var v0: Vector3 = face[2] as Vector3
		var v1: Vector3 = face[3] as Vector3
		var v2: Vector3 = face[4] as Vector3
		var v3: Vector3 = face[5] as Vector3
		st.set_normal(nrm)
		st.set_color(Color.WHITE)
		st.set_uv2(Vector2(0.0, kindVal))
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(v0)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(v1)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(v2)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(v0)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(v2)
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v3)
	return st.commit()

func createMilestone60CutShader() -> Shader:
	var shader: Shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;

uniform vec3 originRef = vec3(2.0, 0.0, 0.0);
uniform float roadSpeed = 9.899495;
uniform float baseDeckY = -0.5;
uniform float waveT = 118.0;
uniform float voxelPitch = 0.42;
uniform float songTime = 0.0;
uniform vec3 baseAlbedo : source_color = vec3(0.79, 0.83, 0.87);
uniform vec3 baseEmission : source_color = vec3(0.0, 0.0, 0.0);
uniform float baseEmissionEnergy = 0.0;
uniform float baseMetallic = 0.32;
uniform float baseRoughness = 0.36;
uniform float isCrimson = 0.0;

varying vec3 vWorldPos;

float hash31(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453123);
}

void vertex() {
	vWorldPos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 alongDir = vec3(0.7071067812, 0.0, 0.7071067812);
	vec3 sideDir = vec3(-0.7071067812, 0.0, 0.7071067812);
	vec3 rel = vWorldPos - originRef;
	vec3 rCoord = vec3(dot(rel, sideDir), vWorldPos.y - baseDeckY, dot(rel, alongDir));
	vec3 cellIdx = floor(rCoord / voxelPitch);
	float h = hash31(cellIdx);
	float cellCenterT = (cellIdx.z + 0.5) * voxelPitch / roadSpeed;
	float cutT = cellCenterT + (h - 0.5) * 0.044;
	float remainT = cutT - waveT;
	if (remainT <= 0.0) {
		discard;
	}

	vec3 col = baseAlbedo;
	vec3 emit = baseEmission * baseEmissionEnergy;
	float rough = baseRoughness;
	float metal = baseMetallic;

	float pre = 1.0 - smoothstep(0.0, 0.072, remainT);
	float hotEdge = 1.0 - smoothstep(0.0, 0.022, remainT);
	float fragT = rCoord.z / roadSpeed;
	float scanLine = exp(-pow((fragT - waveT) / 0.0072, 2.0)) * smoothstep(122.70, 122.86, waveT);
	vec3 cellFrac = abs(fract(rCoord / voxelPitch) - 0.5);
	float gridEdge = smoothstep(0.35, 0.47, max(max(cellFrac.x, cellFrac.y), cellFrac.z));

	vec3 roseEdge = mix(vec3(0.96, 0.22, 0.46), vec3(1.00, 0.24, 0.36), isCrimson);
	vec3 whiteHot = vec3(1.00, 0.78, 0.86);
	vec3 laserCol = mix(roseEdge, whiteHot, clamp(hotEdge * 0.55 + scanLine * 0.58, 0.0, 1.0));

	if (!FRONT_FACING) {
		col = mix(col * 0.30, roseEdge * 0.55, clamp(0.18 + pre * 0.45, 0.0, 1.0));
		emit += roseEdge * (0.14 + pre * 0.38);
	} else if (pre > 0.001 || scanLine > 0.005) {
		float blendAmt = clamp(pre * (0.16 + 0.56 * gridEdge) + hotEdge * 0.48 + scanLine * 0.45, 0.0, 1.0);
		col = mix(col, laserCol, blendAmt);
		emit += laserCol * (pre * (0.18 + 0.58 * gridEdge) + hotEdge * 0.72 + scanLine * 0.88);
		rough = mix(rough, 0.26, clamp(pre + scanLine, 0.0, 1.0));
		metal = mix(metal, 0.12, clamp(pre + scanLine, 0.0, 1.0));
	}

	ALBEDO = col;
	EMISSION = emit;
	METALLIC = metal;
	ROUGHNESS = rough;
}
"""
	return shader

func createMilestone60VoxelMaterial() -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;

varying vec3 vBaseCol;
varying float vCrimson;
varying float vFlash;
varying float vFly;
varying float vMetal;
varying float vRough;
varying float vFaceKind;
varying vec2 vUv;

void vertex() {
	vBaseCol = COLOR.rgb;
	vCrimson = COLOR.a;
	vFlash = INSTANCE_CUSTOM.x;
	vFly = INSTANCE_CUSTOM.y;
	vMetal = INSTANCE_CUSTOM.z;
	vRough = INSTANCE_CUSTOM.w;
	vFaceKind = UV2.y;
	vUv = UV;
}

void fragment() {
	// Decode MultiMesh sRGB instance color to linear so silver/slate/crimson cubes match scene lighting cleanly without white blowout.
	vec3 linBase = pow(max(vBaseCol, vec3(0.0)), vec3(2.2));
	float faceLift = vFaceKind < 0.5 ? 1.02 : 0.60;
	vec3 col = linBase * faceLift;
	float boxBorder = smoothstep(0.39, 0.47, max(abs(vUv.x - 0.5), abs(vUv.y - 0.5)));

	vec3 silverRimCol = mix(vec3(0.95, 0.26, 0.48), vec3(1.00, 0.62, 0.74), clamp(vFlash * 0.65, 0.0, 1.0));
	vec3 crimsonRimCol = mix(vec3(1.00, 0.24, 0.36), vec3(1.00, 0.54, 0.60), clamp(vFlash * 0.55, 0.0, 1.0));
	vec3 rimCol = mix(silverRimCol, crimsonRimCol, vCrimson);

	float rimBlend = clamp(boxBorder * (0.64 + 0.22 * vFlash) + vFlash * 0.16, 0.0, 1.0);
	col = mix(col, rimCol, rimBlend);

	vec3 baseEmit = mix(linBase * 0.04, vec3(0.82, 0.05, 0.13) * 0.36, vCrimson);
	vec3 eraseEmit = rimCol * (boxBorder * (0.28 + 0.24 * (1.0 - vFly * 0.45)) + vFlash * (0.24 + 0.34 * boxBorder));

	ALBEDO = col;
	EMISSION = baseEmit + eraseEmit;
	METALLIC = mix(vMetal, 0.10, clamp(rimBlend, 0.0, 1.0));
	ROUGHNESS = mix(vRough, 0.30, clamp(vFlash * 0.6 + boxBorder * 0.4, 0.0, 1.0));
}
"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	return mat

func milestone60CutRoadT(worldPos: Vector3, voxelPitch: float) -> float:
	var rel: Vector3 = worldPos - originRef
	var rCoord: Vector3 = Vector3(rel.dot(SIDE), worldPos.y - milestone60BaseDeckY, rel.dot(ALONG))
	var cellIdx: Vector3 = Vector3(floor(rCoord.x / voxelPitch), floor(rCoord.y / voxelPitch), floor(rCoord.z / voxelPitch))
	var h: float = hash31(cellIdx)
	var cellCenterT: float = (cellIdx.z + 0.5) * voxelPitch / roadSpeed
	return cellCenterT + (h - 0.5) * 0.044

func appendMilestone60Voxel(worldPos: Vector3, sz: Vector3, baseCol: Color, isCrimson: bool, metallicVal: float, roughnessVal: float, voxelPitch: float, seedIdx: int) -> void:
	var cutRoadT: float = milestone60CutRoadT(worldPos, voxelPitch)
	var triggerSongT: float = float(road.eraseWaveSongTimeFor(cutRoadT))
	var sf: float = float(seedIdx)
	var hA: float = hashFrac(sf * 1.37 + 3.1)
	var hB: float = hashFrac(sf * 2.63 + 7.9)
	var hC: float = hashFrac(sf * 3.91 + 1.7)
	var shade: float = 0.93 + 0.14 * hA
	var tintedCol: Color = Color(
		clampf(baseCol.r * shade, 0.0, 1.0),
		clampf(baseCol.g * shade, 0.0, 1.0),
		clampf(baseCol.b * shade, 0.0, 1.0),
		1.0 if isCrimson else 0.0
	)
	milestone60VoxelsData.append({
		"pos": worldPos,
		"size": sz,
		"color": tintedCol,
		"metallic": metallicVal,
		"roughness": roughnessVal,
		"isCrimson": isCrimson,
		"triggerT": triggerSongT,
		"cutRoadT": cutRoadT,
		"hA": hA,
		"hB": hB,
		"hC": hC,
		"lastState": -2.0,
	})

func sampleMilestone60TextVoxels(lblNode: MeshInstance3D, baseCol: Color, metallicVal: float, roughnessVal: float) -> void:
	if lblNode.mesh == null:
		return
	var faces: PackedVector3Array = lblNode.mesh.get_faces()
	if faces.is_empty():
		return
	var aabb: AABB = lblNode.mesh.get_aabb()
	var midZ: float = aabb.get_center().z
	var cellPitch: float = 0.24
	var seenCells: Dictionary = {}
	var xf: Transform3D = lblNode.global_transform
	var seedCounter: int = 100
	var triCount: int = faces.size() / 3
	for ti: int in range(triCount):
		var a: Vector3 = faces[ti * 3]
		var b: Vector3 = faces[ti * 3 + 1]
		var c: Vector3 = faces[ti * 3 + 2]
		var samples: Array[Vector3] = [
			a, b, c,
			(a + b + c) / 3.0,
			(a + b) * 0.5,
			(b + c) * 0.5,
			(c + a) * 0.5,
		]
		for pt: Vector3 in samples:
			var cx: int = floori(pt.x / cellPitch)
			var cy: int = floori(pt.y / cellPitch)
			var key: Vector2i = Vector2i(cx, cy)
			if seenCells.has(key):
				continue
			seenCells[key] = true
			seedCounter += 1
			var localCenter: Vector3 = Vector3((float(cx) + 0.5) * cellPitch, (float(cy) + 0.5) * cellPitch, midZ)
			var worldPos: Vector3 = xf * localCenter
			var jitterSc: float = 0.86 + 0.24 * hashFrac(float(seedCounter) * 1.91)
			var sz: Vector3 = Vector3(0.25, 0.25, 0.25) * jitterSc
			appendMilestone60Voxel(worldPos, sz, baseCol, true, metallicVal, roughnessVal, M60_VOXEL_PITCH_TEXT, seedCounter)

func sampleMilestone60BoxVoxels(mi: MeshInstance3D, bMesh: BoxMesh, baseCol: Color, isCrimson: bool, metallicVal: float, roughnessVal: float, seedBase: int) -> void:
	var bSize: Vector3 = bMesh.size
	var xf: Transform3D = mi.global_transform
	var minVisY: float = milestone60BaseDeckY - 3.4
	var voxelPitch: float = M60_VOXEL_PITCH_TEXT if isCrimson else M60_VOXEL_PITCH_PILLAR
	var seedCounter: int = seedBase

	# Thin crimson bars (vertical fault stripe or horizontal underline)
	if isCrimson and (bSize.x < 0.30 or bSize.y < 0.30):
		if bSize.y > bSize.x:
			var stepY: float = 0.26
			var stepsY: int = maxi(1, roundi(bSize.y / stepY))
			for yi: int in range(stepsY):
				var ly: float = -bSize.y * 0.5 + (float(yi) + 0.5) * (bSize.y / float(stepsY))
				var wPos: Vector3 = xf * Vector3(0.0, ly, 0.0)
				if wPos.y < minVisY:
					continue
				seedCounter += 1
				appendMilestone60Voxel(wPos, Vector3(0.18, 0.24, 0.18), baseCol, true, metallicVal, roughnessVal, voxelPitch, seedCounter)
		else:
			var stepX: float = 0.24
			var stepsX: int = maxi(1, roundi(bSize.x / stepX))
			for xi: int in range(stepsX):
				var lx: float = -bSize.x * 0.5 + (float(xi) + 0.5) * (bSize.x / float(stepsX))
				var wPos2: Vector3 = xf * Vector3(lx, 0.0, 0.0)
				seedCounter += 1
				appendMilestone60Voxel(wPos2, Vector3(0.23, 0.19, 0.20), baseCol, true, metallicVal, roughnessVal, voxelPitch, seedCounter)
		return

	# Architectural silver/slate monolith blocks: sample visible front, top, and side shells cleanly without opaque clumping
	var pitch: float = 0.68
	var nx: int = maxi(2, roundi(bSize.x / pitch))
	var ny: int = maxi(2, roundi(bSize.y / pitch))
	var nz: int = maxi(2, roundi(bSize.z / pitch))
	var dx: float = bSize.x / float(nx)
	var dy: float = bSize.y / float(ny)
	var dz: float = bSize.z / float(nz)

	# Front face (+Z)
	var frontZ: float = bSize.z * 0.5 - minf(0.22, dz * 0.45)
	for yi: int in range(ny):
		var ly: float = -bSize.y * 0.5 + (float(yi) + 0.5) * dy
		for xi: int in range(nx):
			var lx: float = -bSize.x * 0.5 + (float(xi) + 0.5) * dx
			var wPos: Vector3 = xf * Vector3(lx, ly, frontZ)
			if wPos.y < minVisY:
				continue
			seedCounter += 1
			var isEdge: bool = (xi == 0 or xi == nx - 1 or yi == ny - 1)
			if not isEdge and hashFrac(float(seedCounter) * 2.17) < 0.34:
				continue
			var sc: float = 0.66 + 0.24 * hashFrac(float(seedCounter) * 1.43)
			var sz: Vector3 = Vector3(minf(dx, 0.52), minf(dy, 0.52), minf(dz, 0.46)) * sc
			appendMilestone60Voxel(wPos, sz, baseCol, false, metallicVal, roughnessVal, voxelPitch, seedCounter)

	# Top face (+Y) behind front row
	var topY: float = bSize.y * 0.5 - minf(0.20, dy * 0.45)
	for zi: int in range(nz - 1):
		var lz: float = -bSize.z * 0.5 + (float(zi) + 0.5) * dz
		for xi: int in range(nx):
			var lx: float = -bSize.x * 0.5 + (float(xi) + 0.5) * dx
			var wPosT: Vector3 = xf * Vector3(lx, topY, lz)
			if wPosT.y < minVisY:
				continue
			seedCounter += 1
			if hashFrac(float(seedCounter) * 3.11) < 0.22:
				continue
			var scT: float = 0.68 + 0.22 * hashFrac(float(seedCounter) * 1.71)
			var szT: Vector3 = Vector3(minf(dx, 0.52), minf(dy, 0.46), minf(dz, 0.52)) * scT
			appendMilestone60Voxel(wPosT, szT, baseCol, false, metallicVal, roughnessVal, voxelPitch, seedCounter)

	# Left & right side flanks (-X, +X) behind front row
	for sSign: float in [-1.0, 1.0]:
		var sideX: float = sSign * (bSize.x * 0.5 - minf(0.22, dx * 0.45))
		for zi: int in range(nz - 1):
			var lz: float = -bSize.z * 0.5 + (float(zi) + 0.5) * dz
			for yi: int in range(ny - 1):
				var ly: float = -bSize.y * 0.5 + (float(yi) + 0.5) * dy
				var wPosS: Vector3 = xf * Vector3(sideX, ly, lz)
				if wPosS.y < minVisY:
					continue
				seedCounter += 1
				if hashFrac(float(seedCounter) * 2.83) < 0.44:
					continue
				var scS: float = 0.66 + 0.22 * hashFrac(float(seedCounter) * 1.59)
				var szS: Vector3 = Vector3(minf(dx, 0.46), minf(dy, 0.52), minf(dz, 0.52)) * scS
				appendMilestone60Voxel(wPosS, szS, baseCol, false, metallicVal, roughnessVal, voxelPitch, seedCounter)

func ensureMilestone60Cached() -> bool:
	if milestone60Cached:
		return is_instance_valid(milestone60Tab) and is_instance_valid(milestone60Label)
	if not is_instance_valid(level) or level.get("road") == null:
		return false
	var levelRoad: Node = level.get("road") as Node
	if not is_instance_valid(levelRoad):
		return false
	var tabNode: Node3D = levelRoad.get_node_or_null("MilestoneTab_60") as Node3D
	var lblNode: MeshInstance3D = levelRoad.get_node_or_null("PercentageLabel_60") as MeshInstance3D
	if tabNode == null or lblNode == null:
		return false

	milestone60Tab = tabNode
	milestone60Label = lblNode
	milestone60SongTime = float(lblNode.get_meta("song_time", 123.288))
	milestone60BaseDeckY = float((road.sampleAt(123.15) as Vector3).y)
	milestone60Meshes.clear()
	milestone60CutMats.clear()
	milestone60VoxelsData.clear()

	for ch: Node in tabNode.get_children():
		if ch is MeshInstance3D:
			milestone60Meshes.append(ch as MeshInstance3D)
	milestone60Meshes.append(lblNode)

	milestone60CutShader = createMilestone60CutShader()
	milestone60VoxelMat = createMilestone60VoxelMaterial()

	var tMin: float = INF
	var tMax: float = -INF
	var maxCutT: float = -INF
	var boxSeedOffset: int = 1000

	for mi: MeshInstance3D in milestone60Meshes:
		if mi.mesh == null:
			continue
		var albCol: Color = Color("c9d3df")
		var emCol: Color = Color(0.0, 0.0, 0.0, 1.0)
		var emEnergy: float = 0.0
		var metVal: float = 0.32
		var roughVal: float = 0.36
		if mi.material_override is StandardMaterial3D:
			var sm: StandardMaterial3D = mi.material_override as StandardMaterial3D
			albCol = sm.albedo_color
			if sm.emission_enabled:
				emCol = sm.emission
				emEnergy = sm.emission_energy_multiplier
			metVal = sm.metallic
			roughVal = sm.roughness

		var isCrimson: bool = (mi == lblNode) or (albCol.r > 0.65 and albCol.g < 0.35)
		var vPitch: float = M60_VOXEL_PITCH_TEXT if isCrimson else M60_VOXEL_PITCH_PILLAR

		var aabb: AABB = mi.mesh.get_aabb()
		for ci: int in range(8):
			var wp: Vector3 = mi.global_transform * aabb.get_endpoint(ci)
			var wt: float = (wp - originRef).dot(ALONG) / roadSpeed
			tMin = minf(tMin, wt)
			tMax = maxf(tMax, wt)
		maxCutT = maxf(maxCutT, tMax + vPitch / roadSpeed + 0.03)

		var cutMat: ShaderMaterial = ShaderMaterial.new()
		cutMat.shader = milestone60CutShader
		cutMat.set_shader_parameter(&"originRef", originRef)
		cutMat.set_shader_parameter(&"roadSpeed", roadSpeed)
		cutMat.set_shader_parameter(&"baseDeckY", milestone60BaseDeckY)
		cutMat.set_shader_parameter(&"waveT", float(road.ERASE_ZONE_START) - 1.0)
		cutMat.set_shader_parameter(&"voxelPitch", vPitch)
		cutMat.set_shader_parameter(&"songTime", 0.0)
		cutMat.set_shader_parameter(&"baseAlbedo", albCol)
		cutMat.set_shader_parameter(&"baseEmission", emCol)
		cutMat.set_shader_parameter(&"baseEmissionEnergy", emEnergy)
		cutMat.set_shader_parameter(&"baseMetallic", metVal)
		cutMat.set_shader_parameter(&"baseRoughness", roughVal)
		cutMat.set_shader_parameter(&"isCrimson", 1.0 if isCrimson else 0.0)
		mi.material_override = cutMat
		milestone60CutMats.append(cutMat)

		if mi == lblNode:
			sampleMilestone60TextVoxels(mi, albCol, metVal, roughVal)
		elif mi.mesh is BoxMesh:
			sampleMilestone60BoxVoxels(mi, mi.mesh as BoxMesh, albCol, isCrimson, metVal, roughVal, boxSeedOffset)
			boxSeedOffset += 1000

	milestone60MinT = tMin
	milestone60MaxT = tMax
	milestone60MaxCutT = maxCutT

	if not milestone60VoxelsData.is_empty():
		var mmV: MultiMesh = MultiMesh.new()
		mmV.transform_format = MultiMesh.TRANSFORM_3D
		mmV.use_colors = true
		mmV.use_custom_data = true
		mmV.mesh = buildUnitCenteredCubeMesh()
		mmV.instance_count = milestone60VoxelsData.size()
		m60TriggerT.resize(milestone60VoxelsData.size())
		m60State.resize(milestone60VoxelsData.size())
		var hiddenXf: Transform3D = Transform3D(Basis.from_scale(Vector3(0.0001, 0.0001, 0.0001)), Vector3(0.0, milestone60BaseDeckY - 40.0, 0.0))
		for idx: int in range(milestone60VoxelsData.size()):
			var vd: Dictionary = milestone60VoxelsData[idx]
			vd["lastState"] = 0.0
			m60TriggerT[idx] = float(vd["triggerT"])
			m60State[idx] = 0.0
			mmV.set_instance_transform(idx, hiddenXf)
			mmV.set_instance_color(idx, vd["color"] as Color)
			mmV.set_instance_custom_data(idx, Color(0.0, 0.0, float(vd["metallic"]), float(vd["roughness"])))
		milestone60VoxelsMM = MultiMeshInstance3D.new()
		milestone60VoxelsMM.name = "Milestone60VoxelsMM"
		milestone60VoxelsMM.multimesh = mmV
		milestone60VoxelsMM.material_override = milestone60VoxelMat
		milestone60VoxelsMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		milestone60VoxelsMM.extra_cull_margin = 28.0
		add_child(milestone60VoxelsMM)

	milestone60Cached = true
	return true

func computeMilestone60VoxelState(vd: Dictionary, age: float, mouthPos: Vector3) -> Dictionary:
	var basePos: Vector3 = vd["pos"] as Vector3
	var sz: Vector3 = vd["size"] as Vector3
	if age <= 0.0:
		return {
			"xf": Transform3D(Basis.from_scale(Vector3(0.0001, 0.0001, 0.0001)), basePos - Vector3.UP * 36.0),
			"flash": 0.0,
			"fly": 0.0,
			"state": 0.0,
		}
	if age >= M60_FLY_DURATION:
		return {
			"xf": Transform3D(Basis.from_scale(Vector3(0.0001, 0.0001, 0.0001)), basePos - Vector3.UP * 36.0),
			"flash": 0.0,
			"fly": 1.0,
			"state": 2.0,
		}
	var hA: float = float(vd["hA"])
	var hB: float = float(vd["hB"])
	var hC: float = float(vd["hC"])
	var popDir: Vector3 = SIDE * (0.62 + hA * 0.58) + Vector3.UP * (0.34 + hB * 0.46) - ALONG * (0.36 + hC * 0.28)
	if age < M60_POP_PHASE:
		var uPop: float = age / M60_POP_PHASE
		var popEase: float = sin(uPop * PI * 0.5)
		var tilt: Basis = Basis.from_euler(Vector3((hA - 0.5) * 0.42 * uPop, (hB - 0.5) * 0.42 * uPop, -0.28 * uPop))
		var sc: Vector3 = sz * (0.98 + 0.08 * sin(uPop * PI))
		return {
			"xf": Transform3D(ROAD_BASIS * tilt * Basis.from_scale(sc), basePos + popDir * popEase),
			"flash": 1.0 - 0.20 * uPop,
			"fly": 0.0,
			"state": 1.0 + age,
		}
	var flyDur: float = M60_FLY_DURATION - M60_POP_PHASE
	var u: float = clampf((age - M60_POP_PHASE) / flyDur, 0.0, 1.0)
	var uEase: float = u * (1.35 - 0.35 * u)
	var startP: Vector3 = basePos + popDir
	var midP: Vector3 = startP.lerp(mouthPos, 0.46)
	var minArcTopY: float = maxf(startP.y, mouthPos.y) + 1.8 + hA * 2.2
	var liftY: float = maxf(2.1 + hA * 2.4, minArcTopY - midP.y)
	var ctrlP: Vector3 = midP + Vector3.UP * liftY + SIDE * (1.8 + hB * 2.4) - ALONG * (0.45 + (hC - 0.35) * 1.5)
	var inv: float = 1.0 - uEase
	var pos: Vector3 = inv * inv * startP + 2.0 * inv * uEase * ctrlP + uEase * uEase * mouthPos
	var rotEuler: Vector3 = Vector3(u * (3.6 + hA * 3.4), u * (4.2 + hB * 3.2), -u * (3.4 + hC * 3.8))
	var scFactor: float = maxf(0.03, 1.0 - pow(u, 1.50) * 0.90)
	var rotB: Basis = ROAD_BASIS * Basis.from_euler(rotEuler) * Basis.from_scale(sz * scFactor)
	return {
		"xf": Transform3D(rotB, pos),
		"flash": maxf(0.0, 1.0 - u * 2.8),
		"fly": u,
		"state": 1.0 + age,
	}

func ensureMouthCaches() -> void:
	if not is_instance_valid(storyRef) and is_instance_valid(level) and level.get("mvStory") != null:
		storyRef = level.get("mvStory") as Node3D
	if not is_instance_valid(storyRef):
		return
	if not tilesMouthCached and not tilesData.is_empty():
		tilesMouth.resize(tilesData.size())
		for i: int in range(tilesData.size()):
			tilesMouth[i] = resolveTrashMouthAt(tilesTriggerT[i] + ERASE_DURATION) if bool(tilesData[i]["toTrash"]) else Vector3.ZERO
		tilesMouthCached = true
	if not blocksMouthCached and not blocksData.is_empty():
		blocksMouth.resize(blocksData.size())
		for i: int in range(blocksData.size()):
			blocksMouth[i] = resolveTrashMouthAt(blocksTriggerT[i] + ERASE_DURATION) if bool(blocksData[i]["toTrash"]) else Vector3.ZERO
		blocksMouthCached = true
	if not m60MouthCached and not milestone60VoxelsData.is_empty():
		m60Mouth.resize(milestone60VoxelsData.size())
		for i: int in range(milestone60VoxelsData.size()):
			m60Mouth[i] = resolveTrashMouthAt(m60TriggerT[i] + M60_FLY_DURATION)
		m60MouthCached = true

func updateMilestone60Erase(time: float) -> void:
	var inWindow: bool = time >= ACTIVE_MIN_TIME and time <= ACTIVE_MAX_TIME
	if not inWindow and m60OutsideSettled and milestone60Cached:
		return
	if not ensureMilestone60Cached():
		return
	# Lock 60% monolith & text disintegration 1:1 to the exact ground erase wavefront (stationary & upright).
	var waveT: float = float(road.eraseWaveTimeAt(time))
	var showSolid: bool = waveT <= milestone60MaxCutT + 0.05
	if milestone60Tab.visible != showSolid:
		milestone60Tab.visible = showSolid
	if milestone60Label.visible != showSolid:
		milestone60Label.visible = showSolid
	for cutMat: ShaderMaterial in milestone60CutMats:
		cutMat.set_shader_parameter(&"waveT", waveT)
		cutMat.set_shader_parameter(&"songTime", time)

	if not is_instance_valid(milestone60VoxelsMM):
		m60OutsideSettled = not inWindow
		return
	if inWindow:
		ensureMouthCaches()
		m60OutsideSettled = false
	var mmV: MultiMesh = milestone60VoxelsMM.multimesh
	var vCount: int = m60TriggerT.size()
	for idx: int in range(vCount):
		var trigT: float = m60TriggerT[idx]
		var age: float = (time - trigT) if inWindow else -1.0
		var prevSt: float = m60State[idx]
		if age <= 0.0:
			if prevSt == 0.0:
				continue
		elif age >= M60_FLY_DURATION:
			if prevSt == 2.0:
				continue
		var vd: Dictionary = milestone60VoxelsData[idx]
		var mouthAtArrival: Vector3 = (m60Mouth[idx] if m60MouthCached else resolveTrashMouthAt(trigT + M60_FLY_DURATION)) if (age > 0.0 and age < M60_FLY_DURATION) else Vector3.ZERO
		var res: Dictionary = computeMilestone60VoxelState(vd, age, mouthAtArrival)
		var newSt: float = float(res["state"])
		m60State[idx] = newSt
		vd["lastState"] = newSt
		mmV.set_instance_transform(idx, res["xf"] as Transform3D)
		mmV.set_instance_custom_data(idx, Color(float(res["flash"]), float(res["fly"]), float(vd["metallic"]), float(vd["roughness"])))
	if not inWindow:
		m60OutsideSettled = true

func updateWorld(time: float, beat: float) -> void:
	updateMilestone60Erase(time)
	var active: bool = time >= ACTIVE_MIN_TIME and time <= ACTIVE_MAX_TIME
	if visible != active:
		visible = active
	if not active:
		return
	ensureMouthCaches()
	if is_instance_valid(tileMat):
		tileMat.set_shader_parameter("songTime", time)
		tileMat.set_shader_parameter("beat", beat)
	if is_instance_valid(blockMat):
		blockMat.set_shader_parameter("songTime", time)
		blockMat.set_shader_parameter("beat", beat)

	var waveT: float = float(road.eraseWaveTimeAt(time))
	if is_instance_valid(waveView) and is_instance_valid(waveMat):
		var waveOn: float = smoothstep(float(road.ERASE_WAVE_START_SONG) - 0.04, float(road.ERASE_WAVE_START_SONG) + 0.10, time) * (1.0 - smoothstep(float(road.ERASE_ZONE_END) - 0.12, float(road.ERASE_ZONE_END) + 0.22, waveT))
		waveView.visible = waveOn > 0.005
		if waveView.visible:
			var clampedWaveT: float = clampf(waveT, float(road.ERASE_ZONE_START), float(road.ERASE_ZONE_END))
			var waveSpan: float = float(road.eraseSheetHalfSpanAt(clampedWaveT))
			var widthScale: float = maxf(0.45, (waveSpan + 0.35) / 6.75)
			waveView.transform = Transform3D(ROAD_BASIS * Basis.from_scale(Vector3(widthScale, 1.0, 1.0)), road.sampleAt(clampedWaveT))
			waveMat.set_shader_parameter("songTime", time)
			waveMat.set_shader_parameter("waveAlpha", waveOn)
			waveMat.set_shader_parameter("disMix", smoothstep(122.05, 122.65, clampedWaveT))

	if is_instance_valid(tilesMM):
		var mmT: MultiMesh = tilesMM.multimesh
		var tCount: int = tilesTriggerT.size()
		for idx: int in range(tCount):
			var trigT: float = tilesTriggerT[idx]
			var age: float = time - trigT
			var prevSt: float = tilesState[idx]
			if age <= 0.0:
				if prevSt == 0.0:
					continue
			elif age >= ERASE_DURATION:
				if prevSt == 2.0:
					continue
			var d: Dictionary = tilesData[idx]
			var mouthAtArrival: Vector3 = (tilesMouth[idx] if tilesMouthCached else (resolveTrashMouthAt(trigT + ERASE_DURATION) if bool(d["toTrash"]) else Vector3.ZERO))
			var res: Dictionary = computeErasedTransform(
				d["pos"] as Vector3, d["size"] as Vector3, age,
				int(d["side"]), bool(d["toTrash"]), float(d["maxOut"]),
				float(d["tileT"]), float(d["deckY"]),
				float(d["hA"]), float(d["hB"]), float(d["hC"]), mouthAtArrival
			)
			var newSt: float = float(res["state"])
			tilesState[idx] = newSt
			d["lastState"] = newSt
			mmT.set_instance_transform(idx, res["xf"] as Transform3D)
			mmT.set_instance_custom_data(idx, Color(float(d["gridX"]), float(d["gridY"]), float(res["flash"]), float(res["erase"])))

	if is_instance_valid(blocksMM):
		var mmB: MultiMesh = blocksMM.multimesh
		var bCount: int = blocksTriggerT.size()
		for idx: int in range(bCount):
			var trigB: float = blocksTriggerT[idx]
			var ageB: float = time - trigB
			var prevStB: float = blocksState[idx]
			if ageB <= 0.0:
				if prevStB == 0.0:
					continue
			elif ageB >= ERASE_DURATION:
				if prevStB == 2.0:
					continue
			var b: Dictionary = blocksData[idx]
			var mouthAtArrivalB: Vector3 = (blocksMouth[idx] if blocksMouthCached else (resolveTrashMouthAt(trigB + ERASE_DURATION) if bool(b["toTrash"]) else Vector3.ZERO))
			var resB: Dictionary = computeErasedTransform(
				b["pos"] as Vector3, b["size"] as Vector3, ageB,
				int(b["side"]), bool(b["toTrash"]), float(b["maxOut"]),
				float(b["tileT"]), float(b["deckY"]),
				float(b["hA"]), float(b["hB"]), float(b["hC"]), mouthAtArrivalB
			)
			var newStB: float = float(resB["state"])
			blocksState[idx] = newStB
			b["lastState"] = newStB
			mmB.set_instance_transform(idx, resB["xf"] as Transform3D)
			mmB.set_instance_custom_data(idx, Color(0.0, 0.0, float(resB["flash"]), float(resB["erase"])))
