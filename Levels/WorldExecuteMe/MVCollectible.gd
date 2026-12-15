extends Node3D

const GEM_SCENE: PackedScene = preload("res://#Template/Gem.tscn")
const CROWN_CHECKPOINT_SCENE: PackedScene = preload("res://#Template/CrownCheckPoint.tscn")
const CROWN_INSIDE_TEXTURE: Texture2D = preload("res://#Template/[Textures]/CrownInside.png")
const CROWN_OUTLINE_TEXTURE: Texture2D = preload("res://#Template/[Textures]/CrownOutline.png")
const CRYSTAL_SHADER: Shader = preload("res://#Template/[Materials]/Shaders/crystal_gradient.gdshader")
const FLIGHT_DURATION: float = 1.25
const CROWN_MARKER_LEAD_SECONDS: float = 0.86
const EMBLEM_ELEVATION: float = 0.045
const EMBLEM_PIXEL_SIZE: float = 0.0095
const CROWN_EMBLEM_HALF_W: float = 1.21125
const CROWN_EMBLEM_HALF_H: float = 1.12100
const CROWN_EMBLEM_SAFETY_MARGIN: float = 0.25
const SPINE_UP: Vector3 = Vector3(0.70710678, 0.0, 0.70710678)
const GOLD: Color = Color("ffe15a")
const CROWN_OUTLINE_GOLD: Color = Color(1.0, 0.86, 0.20, 0.96)
const CROWN_INSIDE_GOLD: Color = Color(1.0, 0.85, 0.14, 1.0)

static var sharedDiamondMaterial: ShaderMaterial = null
static var sharedCrownMaterial: StandardMaterial3D = null
static var sharedShadowMaterial: StandardMaterial3D = null

var kind: String = "diamond"
var itemIndex: int = 0
var got: bool = false
var collectedCheckpointIndex: int = -1
var level: Node
var visual: MeshInstance3D
var crownMarker: MeshInstance3D:
	set = setCrownMarker
var templateGem: Node3D
var templateGemRoot: Node3D
var contactShadow: MeshInstance3D
var idleCircle: CPUParticles3D
var flightRoot: Node3D
var flightParticles: CPUParticles3D
var flightCircle: CPUParticles3D
var flightSource: Vector3 = Vector3.ZERO
var flightTarget: Vector3 = Vector3.ZERO
var crownSprites: Array[Sprite3D] = []
var markerLit: bool = false
var flightTween: Tween
var fadeTween: Tween
var pulseTween: Tween

static func getDiamondMaterial() -> ShaderMaterial:
	if sharedDiamondMaterial == null:
		sharedDiamondMaterial = ShaderMaterial.new()
		sharedDiamondMaterial.shader = CRYSTAL_SHADER
		sharedDiamondMaterial.set_shader_parameter("top_color", Color("1b7bb8"))
		sharedDiamondMaterial.set_shader_parameter("bottom_color", Color("5cf0f5"))
		sharedDiamondMaterial.set_shader_parameter("split_pos", Vector3(0.0, 0.55, 0.0))
		sharedDiamondMaterial.set_shader_parameter("split_normal_vector", Vector3(0.0, 1.0, 0.0))
		sharedDiamondMaterial.set_shader_parameter("gradient_power", 1.65)
		sharedDiamondMaterial.set_shader_parameter("reflect_color", Color(1.55, 1.72, 1.85, 1.0))
		sharedDiamondMaterial.set_shader_parameter("reflect_power", 6.2)
	return sharedDiamondMaterial

static func getCrownMaterial() -> StandardMaterial3D:
	if sharedCrownMaterial == null:
		sharedCrownMaterial = StandardMaterial3D.new()
		sharedCrownMaterial.albedo_color = Color("ffd85c")
		sharedCrownMaterial.metallic = 0.35
		sharedCrownMaterial.roughness = 0.28
		sharedCrownMaterial.emission_enabled = true
		sharedCrownMaterial.emission = Color("ffd85c")
		sharedCrownMaterial.emission_energy_multiplier = 0.72
	return sharedCrownMaterial

static func getShadowMaterial() -> StandardMaterial3D:
	if sharedShadowMaterial == null:
		var tex: GradientTexture2D = GradientTexture2D.new()
		tex.width = 64
		tex.height = 64
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		var grad: Gradient = Gradient.new()
		var offsets: PackedFloat32Array = PackedFloat32Array([0.0, 0.08, 0.22, 0.38, 0.54, 0.70, 0.85, 1.0])
		var colors: PackedColorArray = PackedColorArray()
		for r: float in offsets:
			var falloff: float = pow(1.0 - smoothstep(0.08, 1.0, r), 1.75)
			colors.append(Color(0.03, 0.04, 0.07, falloff * 0.42))
		grad.offsets = offsets
		grad.colors = colors
		tex.gradient = grad
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_texture = tex
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat.texture_repeat = false
		sharedShadowMaterial = mat
	return sharedShadowMaterial

static func stripLegacyEmblemPlinth(node: Node3D) -> void:
	if not is_instance_valid(node):
		return
	for child: Node in node.get_children():
		if child.name.contains("Plinth") or child.name.contains("Shrine"):
			node.remove_child(child)
			child.queue_free()

static func cameraOrientedEmblemBasis(normal: Vector3, fallbackForward: Vector3) -> Basis:
	var unitNormal: Vector3 = normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	var upDir: Vector3 = SPINE_UP - unitNormal * SPINE_UP.dot(unitNormal)
	if upDir.length_squared() < 0.0001:
		upDir = fallbackForward - unitNormal * fallbackForward.dot(unitNormal)
	if upDir.length_squared() < 0.0001:
		upDir = Vector3.RIGHT - unitNormal * Vector3.RIGHT.dot(unitNormal)
	upDir = upDir.normalized()
	var rightDir: Vector3 = upDir.cross(unitNormal).normalized()
	upDir = unitNormal.cross(rightDir).normalized()
	return Basis(rightDir, upDir, unitNormal)

static func isCrownEmblemGrounded(levelNode: Node, centerPos: Vector3, emblemBasis: Basis, halfW: float, halfH: float, safetyMargin: float = CROWN_EMBLEM_SAFETY_MARGIN) -> bool:
	if not is_instance_valid(levelNode) or not levelNode.has_method("floorSurfaceAt"):
		return false
	var centerSurface: Dictionary = levelNode.call("floorSurfaceAt", centerPos) as Dictionary
	if centerSurface.is_empty():
		return false
	var baseY: float = float((centerSurface["position"] as Vector3).y)
	var baseNorm: Vector3 = centerSurface["normal"] as Vector3
	if baseNorm.y < 0.98:
		return false
	var rx: Vector3 = emblemBasis.x.normalized()
	var uy: Vector3 = emblemBasis.y.normalized()
	var hw: float = halfW + safetyMargin
	var hh: float = halfH + safetyMargin
	var offsets: Array[Vector2] = [
		Vector2(-hw, hh),
		Vector2(hw, hh),
		Vector2(-hw, -hh),
		Vector2(hw, -hh),
		Vector2(0.0, hh),
		Vector2(0.0, -hh),
		Vector2(-hw, 0.0),
		Vector2(hw, 0.0),
	]
	for off: Vector2 in offsets:
		var pt: Vector3 = centerPos + rx * off.x + uy * off.y
		var surf: Dictionary = levelNode.call("floorSurfaceAt", pt) as Dictionary
		if surf.is_empty():
			return false
		var hitPos: Vector3 = surf["position"] as Vector3
		var hitNorm: Vector3 = surf["normal"] as Vector3
		if absf(hitPos.y - baseY) > 0.12 or hitNorm.y < 0.98:
			return false
	return true

static func styleCrownCheckpointEmblem(cp: CrownCheckpoint, levelNode: Node3D) -> void:
	if not is_instance_valid(cp) or not is_instance_valid(levelNode):
		return
	var container: Node3D = cp.checkpointContainer
	if not is_instance_valid(container):
		return
	var spriteHolder: Node3D = container.get_node_or_null("CrownSprite") as Node3D
	if not is_instance_valid(spriteHolder):
		return

	# Always purge any legacy octagonal plinth / shrine nodes — pure flat golden crown silhouette only
	stripLegacyEmblemPlinth(spriteHolder)
	stripLegacyEmblemPlinth(container)

	var baseTime: float = float(cp.get_meta("song_time", cp.GameTime))
	var rawDuration: Variant = levelNode.get("duration")
	var totalDuration: float = float(rawDuration) if rawDuration != null else 212.362449
	var originXZ: Vector2 = Vector2(container.global_position.x, container.global_position.z)
	var holderXZ: Vector2 = Vector2(spriteHolder.global_position.x, spriteHolder.global_position.z)
	var preservedScale: float = maxf(spriteHolder.global_basis.x.length(), 0.001)
	var isPrePlaced: bool = (
		bool(cp.get_meta("ground_emblem_placed", false))
		or bool(container.get_meta("ground_emblem_placed", false))
		or bool(spriteHolder.get_meta("ground_emblem_placed", false))
		or bool(cp.get_meta("outer_emblem_placed", false))
		or bool(container.get_meta("outer_emblem_placed", false))
		or bool(spriteHolder.get_meta("outer_emblem_placed", false))
	)

	if not isPrePlaced and originXZ.distance_to(holderXZ) < 9.5 and levelNode.has_method("routePosition") and levelNode.has_method("floorSurfaceAt"):
		var rawTurns: Variant = levelNode.get("turns")
		for passIndex: int in range(2):
			var placed: bool = false
			for leadSeconds: float in [CROWN_MARKER_LEAD_SECONDS, 0.78, 0.96, 1.08, 2.45, 0.62]:
				var targetTime: float = minf(baseTime + leadSeconds, totalDuration - 0.35)
				if targetTime <= baseTime + 0.15:
					continue
				if levelNode.has_method("inGap") and bool(levelNode.call("inGap", targetTime)):
					continue
				if passIndex == 0 and rawTurns is PackedFloat64Array:
					var turnsArr: PackedFloat64Array = rawTurns
					var idx: int = turnsArr.bsearch(targetTime)
					var nearTurn: bool = false
					if idx < turnsArr.size() and absf(turnsArr[idx] - targetTime) < 0.22:
						nearTurn = true
					if idx > 0 and absf(turnsArr[idx - 1] - targetTime) < 0.22:
						nearTurn = true
					if nearTurn:
						continue
				var aheadPoint: Vector3 = levelNode.call("routePosition", targetTime)
				var surface: Dictionary = levelNode.call("floorSurfaceAt", aheadPoint) as Dictionary
				if surface.is_empty():
					continue
				var aheadFloor: Vector3 = surface["position"]
				var aheadNormal: Vector3 = surface["normal"]
				var nextSample: Vector3 = levelNode.call("routePosition", minf(targetTime + 0.02, totalDuration))
				var routeDir: Vector3 = nextSample - aheadPoint
				routeDir.y = 0.0
				routeDir = routeDir.normalized() if routeDir.length_squared() > 0.00001 else Vector3.RIGHT
				var candBasis: Basis = cameraOrientedEmblemBasis(aheadNormal, routeDir)
				var candPos: Vector3 = aheadFloor + aheadNormal * EMBLEM_ELEVATION
				if not isCrownEmblemGrounded(levelNode, candPos, candBasis, CROWN_EMBLEM_HALF_W, CROWN_EMBLEM_HALF_H, CROWN_EMBLEM_SAFETY_MARGIN):
					continue
				spriteHolder.global_position = candPos
				spriteHolder.global_basis = candBasis.scaled(Vector3.ONE * preservedScale)
				placed = true
				break
			if placed:
				break
	elif not isPrePlaced and levelNode.has_method("floorSurfaceAt"):
		var currentSurface: Dictionary = levelNode.call("floorSurfaceAt", spriteHolder.global_position) as Dictionary
		if not currentSurface.is_empty():
			var floorPos: Vector3 = currentSurface["position"]
			var floorNorm: Vector3 = currentSurface["normal"]
			spriteHolder.global_position = floorPos + floorNorm * EMBLEM_ELEVATION
			spriteHolder.global_basis = cameraOrientedEmblemBasis(floorNorm, SPINE_UP).scaled(Vector3.ONE * preservedScale)
	elif isPrePlaced:
		var groundSurface: Dictionary = levelNode.call("floorSurfaceAt", spriteHolder.global_position) as Dictionary if levelNode.has_method("floorSurfaceAt") else {}
		if not groundSurface.is_empty():
			var groundedPos: Vector3 = groundSurface["position"]
			var groundedNorm: Vector3 = groundSurface["normal"]
			spriteHolder.global_position = groundedPos + groundedNorm * EMBLEM_ELEVATION
			spriteHolder.global_basis = cameraOrientedEmblemBasis(groundedNorm, SPINE_UP).scaled(Vector3.ONE * preservedScale)
		else:
			spriteHolder.global_basis = cameraOrientedEmblemBasis(Vector3.UP, SPINE_UP).scaled(Vector3.ONE * preservedScale)

	var holderScaleX: float = maxf(spriteHolder.global_basis.x.length(), 0.001)
	var targetLocalPixelSize: float = EMBLEM_PIXEL_SIZE / holderScaleX

	var outlineColor: Color = spriteHolder.get_meta("crown_outline_color", CROWN_OUTLINE_GOLD) as Color
	var insideColor: Color = spriteHolder.get_meta("crown_inside_color", CROWN_INSIDE_GOLD) as Color

	var outlineSpr: Sprite3D = spriteHolder.get_node_or_null("CrownOutline") as Sprite3D
	if is_instance_valid(outlineSpr):
		outlineSpr.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		outlineSpr.shaded = false
		outlineSpr.double_sided = true
		outlineSpr.render_priority = 2
		outlineSpr.pixel_size = targetLocalPixelSize
		outlineSpr.position = Vector3(0.0, 0.0, 0.008 / holderScaleX)
		outlineSpr.modulate = outlineColor

	var insideSpr: Sprite3D = spriteHolder.get_node_or_null("CrownInside") as Sprite3D
	if is_instance_valid(insideSpr):
		insideSpr.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		insideSpr.shaded = false
		insideSpr.double_sided = true
		insideSpr.render_priority = 1
		insideSpr.pixel_size = targetLocalPixelSize
		insideSpr.position = Vector3(0.0, 0.0, 0.004 / holderScaleX)
		insideSpr.modulate = Color(insideColor.r, insideColor.g, insideColor.b, insideSpr.modulate.a)

	cp.auraColor = Color(1.0, 0.88, 0.22, 1.0)
	if is_instance_valid(cp.crownAura):
		cp.crownAura.amount = maxi(cp.crownAura.amount, 12)
		cp.crownAura.scale_amount_min = maxf(cp.crownAura.scale_amount_min, 0.85)
		cp.crownAura.scale_amount_max = maxf(cp.crownAura.scale_amount_max, 2.2)
	if is_instance_valid(cp.crownCircle):
		cp.crownCircle.amount = maxi(cp.crownCircle.amount, 8)
		cp.crownCircle.scale_amount_min = maxf(cp.crownCircle.scale_amount_min, 0.55)
		cp.crownCircle.scale_amount_max = maxf(cp.crownCircle.scale_amount_max, 1.35)

func _ready() -> void:
	call_deferred("setupContactShadow")
	if kind == "diamond" and itemIndex == 0:
		call_deferred("enhanceLevelCrownCheckpoints")
	if kind == "crown":
		setupCrownVisuals()
		return
	if kind != "diamond":
		return
	var legacyVisual: MeshInstance3D = visual
	var targetScale: Vector3 = legacyVisual.scale if is_instance_valid(legacyVisual) else Vector3.ONE * 0.58
	templateGemRoot = GEM_SCENE.instantiate() as Node3D
	templateGemRoot.name = "TemplateDiamond"
	var templateArea: Area3D = templateGemRoot.get_node("Area3D") as Area3D
	templateArea.monitoring = false
	templateArea.monitorable = false
	templateArea.collision_mask = 0
	templateGem = templateArea.get_node("Gem") as Node3D
	var templateView: MeshInstance3D = templateGemRoot.get_node("MeshInstance3D") as MeshInstance3D
	templateView.scale = targetScale
	templateView.material_override = getDiamondMaterial()
	templateView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	visual = templateView
	add_child(templateGemRoot)
	if is_instance_valid(legacyVisual) and legacyVisual != templateView:
		legacyVisual.queue_free()

func enhanceLevelCrownCheckpoints() -> void:
	if not is_inside_tree() or not is_instance_valid(level):
		return
	var levelNode: Node3D = level as Node3D
	if levelNode == null or not ("crownCheckpoints" in levelNode):
		return
	var checkpoints: Variant = levelNode.get("crownCheckpoints")
	if checkpoints is Array:
		for entry: Variant in checkpoints:
			var cp: CrownCheckpoint = entry as CrownCheckpoint
			if cp != null:
				styleCrownCheckpointEmblem(cp, levelNode)

func setupCrownVisuals() -> void:
	if is_instance_valid(visual):
		visual.material_override = getCrownMaterial()
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var prefab: Node3D = CROWN_CHECKPOINT_SCENE.instantiate() as Node3D
	var circleSource: CPUParticles3D = prefab.get_node_or_null("FX_CrownAura/FX_CrownCircle") as CPUParticles3D
	if circleSource != null:
		var auraParent: Node = circleSource.get_parent()
		auraParent.remove_child(circleSource)
		circleSource.owner = null
		circleSource.name = "IdleCrownCircle"
		circleSource.position = Vector3.ZERO
		circleSource.one_shot = false
		circleSource.explosiveness = 0.0
		circleSource.amount = 4
		circleSource.lifetime = 1.5
		circleSource.emitting = true
		add_child(circleSource)
		idleCircle = circleSource
	prefab.queue_free()

func setupContactShadow() -> void:
	if not is_inside_tree() or is_instance_valid(contactShadow):
		return
	var shadowY: float = -0.78
	var shadowNormal: Vector3 = Vector3.UP
	if is_instance_valid(level) and level.has_method("floorSurfaceAt"):
		var surface: Dictionary = level.call("floorSurfaceAt", global_position) as Dictionary
		if not surface.is_empty():
			var floorPos: Vector3 = surface["position"]
			shadowNormal = surface["normal"]
			shadowY = floorPos.y - global_position.y + 0.018
	var disc: MeshInstance3D = MeshInstance3D.new()
	disc.name = "CollectibleContactShadow"
	var quad: QuadMesh = QuadMesh.new()
	var diameter: float = 1.75 if kind == "crown" else 1.35
	quad.size = Vector2(diameter, diameter)
	disc.mesh = quad
	disc.material_override = getShadowMaterial()
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tangent: Vector3 = Vector3.RIGHT if absf(shadowNormal.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var bitangent: Vector3 = tangent.cross(shadowNormal).normalized()
	tangent = shadowNormal.cross(bitangent).normalized()
	disc.basis = Basis(tangent, bitangent, shadowNormal)
	disc.position = Vector3(0.0, shadowY, 0.0)
	disc.visibility_range_end = 135.0
	disc.visibility_range_end_margin = 15.0
	disc.visible = not got
	add_child(disc)
	contactShadow = disc

func setCrownMarker(value: MeshInstance3D) -> void:
	crownMarker = value
	if is_instance_valid(crownMarker):
		call_deferred("alignCrownMarkerForward")

func alignCrownMarkerForward() -> void:
	if not is_inside_tree() or not is_instance_valid(crownMarker) or not is_instance_valid(level):
		return
	var markerNode: Node3D = crownMarker.get_parent() as Node3D
	if markerNode == null:
		return
	stripLegacyEmblemPlinth(markerNode)
	if crownMarker.mesh is QuadMesh:
		(crownMarker.mesh as QuadMesh).size = Vector2(2.40, 2.00)
	var quadHalf: Vector2 = (crownMarker.mesh as QuadMesh).size * 0.5 if crownMarker.mesh is QuadMesh else Vector2(CROWN_EMBLEM_HALF_W, CROWN_EMBLEM_HALF_H)
	var isPrePlaced: bool = (
		bool(get_meta("ground_emblem_placed", false))
		or bool(markerNode.get_meta("ground_emblem_placed", false))
		or bool(get_meta("outer_emblem_placed", false))
		or bool(markerNode.get_meta("outer_emblem_placed", false))
	)
	var planarDelta: Vector2 = Vector2(markerNode.global_position.x - global_position.x, markerNode.global_position.z - global_position.z)
	if not isPrePlaced and planarDelta.length() < 9.5 and has_meta("song_time") and level.has_method("routePosition") and level.has_method("floorSurfaceAt"):
		var baseTime: float = float(get_meta("song_time"))
		var rawDuration: Variant = level.get("duration")
		var totalDuration: float = float(rawDuration) if rawDuration != null else 212.362449
		for leadSeconds: float in [CROWN_MARKER_LEAD_SECONDS, 0.78, 0.96, 2.45, 0.62]:
			var targetTime: float = minf(baseTime + leadSeconds, totalDuration - 0.35)
			if targetTime <= baseTime + 0.15:
				continue
			if level.has_method("inGap") and bool(level.call("inGap", targetTime)):
				continue
			var aheadPoint: Vector3 = level.call("routePosition", targetTime)
			var surface: Dictionary = level.call("floorSurfaceAt", aheadPoint) as Dictionary
			if surface.is_empty():
				continue
			var normal: Vector3 = surface["normal"]
			var nextSample: Vector3 = level.call("routePosition", minf(targetTime + 0.02, totalDuration))
			var direction: Vector3 = nextSample - aheadPoint
			direction.y = 0.0
			direction = direction.normalized() if direction.length_squared() > 0.00001 else Vector3.RIGHT
			var candBasis: Basis = cameraOrientedEmblemBasis(normal, direction)
			var candPos: Vector3 = (surface["position"] as Vector3) + normal * EMBLEM_ELEVATION
			if not isCrownEmblemGrounded(level, candPos, candBasis, quadHalf.x, quadHalf.y, CROWN_EMBLEM_SAFETY_MARGIN):
				continue
			markerNode.global_position = candPos
			markerNode.global_basis = candBasis
			break
	elif level.has_method("floorSurfaceAt"):
		var currentSurface: Dictionary = level.call("floorSurfaceAt", markerNode.global_position) as Dictionary
		if not currentSurface.is_empty():
			var floorPos: Vector3 = currentSurface["position"]
			var floorNorm: Vector3 = currentSurface["normal"]
			markerNode.global_position = floorPos + floorNorm * EMBLEM_ELEVATION
			markerNode.global_basis = cameraOrientedEmblemBasis(floorNorm, SPINE_UP)
	var markerMat: StandardMaterial3D = crownMarker.material_override as StandardMaterial3D
	if markerMat != null:
		markerMat.albedo_color = CROWN_OUTLINE_GOLD
		markerMat.emission_enabled = true
		markerMat.emission = CROWN_INSIDE_GOLD
		markerMat.emission_energy_multiplier = 0.55

func trigger(body: Node3D) -> bool:
	if got or body != Player.instance:
		return false
	if kind == "diamond" and (not is_instance_valid(templateGem) or not bool(templateGem.call("trigger", body))):
		return false
	got = true
	collectedCheckpointIndex = LevelManager.checkpointCount
	if is_instance_valid(contactShadow):
		contactShadow.visible = false
	if is_instance_valid(idleCircle):
		idleCircle.emitting = false
	if is_instance_valid(level) and level.has_method("onCollectiblePicked"):
		level.call("onCollectiblePicked", self)
	if kind == "diamond":
		LevelManager.add_revive_listener(onRevive)
	elif kind == "crown":
		startCrownFlight()
	return true

func onRevive() -> void:
	if kind != "diamond":
		return
	var shouldRestore: bool = collectedCheckpointIndex >= LevelManager.checkpointCount
	if is_instance_valid(templateGem) and not bool(templateGem.get("got")):
		shouldRestore = true
	if shouldRestore:
		restoreDiamondState()
		LevelManager.remove_revive_listener(onRevive)

func restoreDiamondState() -> void:
	got = false
	collectedCheckpointIndex = -1
	if is_instance_valid(templateGem):
		if bool(templateGem.get("got")):
			templateGem.set("got", false)
			if bool(templateGem.get("countedInGemTotal")):
				LevelManager.gem = maxi(LevelManager.gem - 1, 0)
				templateGem.set("countedInGemTotal", false)
			templateGem.call("_clear_fragments")
			templateGem.call("_reset_collection_effect")
	if is_instance_valid(visual):
		visual.visible = true
	if is_instance_valid(contactShadow):
		contactShadow.visible = true
	var parentTrigger: BaseTrigger = get_parent() as BaseTrigger
	if parentTrigger != null:
		parentTrigger.used = false
		parentTrigger.set_deferred("monitoring", true)
	if is_instance_valid(level) and "gemCount" in level:
		level.set("gemCount", LevelManager.gem)

func resetCollectible() -> void:
	killActiveTweens()
	LevelManager.remove_revive_listener(onRevive)
	if kind == "diamond":
		restoreDiamondState()
		return
	got = false
	collectedCheckpointIndex = -1
	markerLit = false
	if is_instance_valid(visual):
		visual.visible = true
	if is_instance_valid(contactShadow):
		contactShadow.visible = true
	if is_instance_valid(idleCircle):
		idleCircle.restart()
		idleCircle.emitting = true
	if is_instance_valid(flightRoot):
		flightRoot.queue_free()
		flightRoot = null
	for sprite: Sprite3D in crownSprites:
		if is_instance_valid(sprite):
			sprite.queue_free()
	crownSprites.clear()
	if is_instance_valid(crownMarker):
		crownMarker.visible = true
		crownMarker.set_meta("collected", false)
	var parentTrigger: BaseTrigger = get_parent() as BaseTrigger
	if parentTrigger != null:
		parentTrigger.used = false
		parentTrigger.set_deferred("monitoring", true)

func startCrownFlight() -> void:
	killActiveTweens()
	flightSource = visual.global_position
	var marker: Node3D = (crownMarker.get_parent() as Node3D) if is_instance_valid(crownMarker) else null
	flightTarget = crownMarker.global_position if is_instance_valid(crownMarker) else flightSource + Vector3.UP * 2.5
	visual.hide()
	flightRoot = Node3D.new()
	flightRoot.name = "CrownCollectedSpirit"
	add_child(flightRoot)
	var prefab: Node3D = CROWN_CHECKPOINT_SCENE.instantiate() as Node3D
	flightParticles = prefab.get_node("FX_CrownAura") as CPUParticles3D
	prefab.remove_child(flightParticles)
	prefab.queue_free()
	flightParticles.owner = null
	flightParticles.amount = 12
	flightParticles.scale_amount_min = 0.85
	flightParticles.scale_amount_max = 2.2
	flightRoot.add_child(flightParticles)
	flightParticles.global_position = flightSource
	flightParticles.emitting = false
	flightParticles.restart()
	flightParticles.emitting = true
	flightCircle = flightParticles.get_node_or_null("FX_CrownCircle") as CPUParticles3D
	if is_instance_valid(flightCircle):
		flightCircle.one_shot = false
		flightCircle.explosiveness = 0.25
		flightCircle.amount = 8
		flightCircle.scale_amount_min = 0.55
		flightCircle.scale_amount_max = 1.35
		flightCircle.emitting = false
		flightCircle.restart()
		flightCircle.emitting = true
	if marker != null and is_instance_valid(crownMarker):
		crownMarker.visible = false
		var markerScaleX: float = maxf(marker.global_basis.x.length(), 0.001)
		var localPixelSize: float = EMBLEM_PIXEL_SIZE / markerScaleX
		var outlineSprite: Sprite3D = Sprite3D.new()
		outlineSprite.name = "CrownOutlineSprite"
		outlineSprite.texture = CROWN_OUTLINE_TEXTURE
		outlineSprite.modulate = Color(CROWN_OUTLINE_GOLD.r, CROWN_OUTLINE_GOLD.g, CROWN_OUTLINE_GOLD.b, 0.0)
		outlineSprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		outlineSprite.shaded = false
		outlineSprite.double_sided = true
		outlineSprite.render_priority = 2
		outlineSprite.pixel_size = localPixelSize
		outlineSprite.position = crownMarker.position + Vector3(0.0, 0.0, 0.008 / markerScaleX)
		marker.add_child(outlineSprite)
		var insideSprite: Sprite3D = Sprite3D.new()
		insideSprite.name = "CrownInsideSprite"
		insideSprite.texture = CROWN_INSIDE_TEXTURE
		insideSprite.modulate = Color(CROWN_INSIDE_GOLD.r, CROWN_INSIDE_GOLD.g, CROWN_INSIDE_GOLD.b, 0.0)
		insideSprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		insideSprite.shaded = false
		insideSprite.double_sided = true
		insideSprite.render_priority = 1
		insideSprite.pixel_size = localPixelSize
		insideSprite.position = crownMarker.position + Vector3(0.0, 0.0, 0.004 / markerScaleX)
		marker.add_child(insideSprite)
		crownSprites = [outlineSprite, insideSprite]
	var halfDuration: float = FLIGHT_DURATION * 0.5
	flightTween = create_tween()
	flightTween.set_parallel(true)
	var xTweener: PropertyTweener = flightTween.tween_property(flightParticles, "global_position:x", flightTarget.x, FLIGHT_DURATION)
	xTweener.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var zTweener: PropertyTweener = flightTween.tween_property(flightParticles, "global_position:z", flightTarget.z, FLIGHT_DURATION)
	zTweener.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var riseTweener: PropertyTweener = flightTween.tween_property(flightParticles, "global_position:y", maxf(flightSource.y, flightTarget.y) + 2.6, halfDuration)
	riseTweener.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var descendTweener: PropertyTweener = flightTween.tween_property(flightParticles, "global_position:y", flightTarget.y, halfDuration)
	descendTweener.set_delay(halfDuration)
	descendTweener.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	flightTween.tween_callback(showCrownSprites).set_delay(halfDuration)
	flightTween.tween_callback(finishCrownFlight).set_delay(FLIGHT_DURATION)

func showCrownSprites() -> void:
	if not is_inside_tree() or crownSprites.is_empty():
		return
	var validSprites: Array[Sprite3D] = []
	for sprite: Sprite3D in crownSprites:
		if is_instance_valid(sprite):
			validSprites.append(sprite)
	if validSprites.is_empty():
		return
	if fadeTween != null and fadeTween.is_valid():
		fadeTween.kill()
	fadeTween = create_tween()
	fadeTween.set_parallel(true)
	var insideColor: Color = CROWN_INSIDE_GOLD
	var outlineColor: Color = CROWN_OUTLINE_GOLD
	for index: int in range(crownSprites.size()):
		var sprite: Sprite3D = crownSprites[index]
		if not is_instance_valid(sprite):
			continue
		var targetColor: Color = outlineColor if index == 0 else insideColor
		fadeTween.tween_property(sprite, "modulate", targetColor, FLIGHT_DURATION * 0.2)

func finishCrownFlight() -> void:
	if not is_inside_tree():
		return
	if is_instance_valid(flightParticles):
		flightParticles.emitting = false
	if is_instance_valid(flightCircle):
		flightCircle.emitting = false
	markerLit = true
	if is_instance_valid(crownMarker):
		crownMarker.set_meta("collected", true)
	if crownSprites.size() >= 2 and is_instance_valid(crownSprites[1]):
		var insideSprite: Sprite3D = crownSprites[1]
		var baseScale: Vector3 = insideSprite.scale
		if pulseTween != null and pulseTween.is_valid():
			pulseTween.kill()
		pulseTween = create_tween()
		pulseTween.tween_property(insideSprite, "scale", baseScale * 1.25, 0.12)
		pulseTween.tween_property(insideSprite, "scale", baseScale, 0.35)
	if is_instance_valid(flightRoot):
		flightRoot.queue_free()
		flightRoot = null
	crownSprites.clear()

func killActiveTweens() -> void:
	for activeTween: Tween in [flightTween, fadeTween, pulseTween]:
		if activeTween != null and activeTween.is_valid():
			activeTween.kill()
	flightTween = null
	fadeTween = null
	pulseTween = null

func _exit_tree() -> void:
	killActiveTweens()
	LevelManager.remove_revive_listener(onRevive)
