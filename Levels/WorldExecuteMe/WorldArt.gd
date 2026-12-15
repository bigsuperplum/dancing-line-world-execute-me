class_name WorldExecuteArt
extends Node3D

const INK: Color = Color("eeeeee")
const CHARCOAL: Color = Color("17181c")
const CYAN: Color = Color("26dfdc")
const RED: Color = Color("ed3038")
const VIOLET: Color = Color("7772ed")
const FONT: Font = preload("res://Levels/WorldExecuteMe/fonts/MiSans-Subset.ttf")

var stageStarts: PackedFloat64Array = PackedFloat64Array([0.0, 24.213, 48.213, 75.9053077, 103.5976154, 131.2899231, 162.72, 184.8283846])
var stageNames: Array[String] = ["01 / 电源与进程", "02 / 坐标与图形", "03 / 连接与集合", "04 / 对象与机械", "05 / 错误与隔离", "06 / 执行序列", "07 / 无法逃离的循环", "08 / 爱的表达式"]
var stageColors: Array[Color] = [INK, CYAN, INK, VIOLET, RED, RED, INK, INK]
var route: PackedVector3Array = []
var routeTimes: PackedFloat64Array = []
var routeMargins: PackedFloat64Array = []
var routeSections: Array[Dictionary] = []
var corridorEnvelopes: Array[Dictionary] = []
var obstacleBoxes: Array[Dictionary] = []
var songDuration: float = 212.362
var chunkCount: int = 0
var instanceCount: int = 0
var drawBatchCount: int = 0
var obstacleCount: int = 0
var routeGuideCount: int = 0
var landingMarkerCount: int = 0
var supportFrameCount: int = 0
var viaductPierCount: int = 0
var cornerCurbCount: int = 0
var funnelCurbCount: int = 0
var cornerStopperCount: int = 0
var flankStopperCount: int = 0
var obstacleBodies: Array[StaticBody3D] = []
var stopperBody: StaticBody3D
var stopperShapeCache: Dictionary = {}
var meshLibrary: Dictionary = {}
var chunkData: Array[Dictionary] = []
var chunkNodes: Array[Node3D] = []
var chunkCenters: PackedVector3Array = []
var cueNodes: Array[Node3D] = []
var floorFootprints: Array[PackedVector2Array] = []
var motifCollisionCount: int = 0
var layoutFailures: Array[String] = []
var material: StandardMaterial3D
var stopperMaterial: StandardMaterial3D
var luminousMaterial: StandardMaterial3D
var floorGraphicMaterial: StandardMaterial3D
var bootBusbarMaterial: StandardMaterial3D
var bootBusbarView: MultiMeshInstance3D
var bootBusbarTimes: PackedFloat64Array = []
var bootIgnitionState: int = -999
var chapterRailMaterial: StandardMaterial3D
var chapterRailView: MultiMeshInstance3D
var chapterRailTimes: PackedFloat64Array = []
var chapterRailNarrowFlags: PackedByteArray = []
var chapterRailBaseColors: PackedColorArray = []
var lastRailBrightPaper: int = -1
var railDirtyAll: bool = true
var atmosphereMaterial: StandardMaterial3D
var atmosphere: MultiMeshInstance3D
var atmosphereSeeds: PackedVector4Array = []
var atmosphereFrameSkip: int = 0
var lastAtmoTime: float = -999.0
var protectionGuardRailMM: MultiMeshInstance3D
var protectionGuardRailMaterial: ShaderMaterial
var pieceImpactRippleMM: MultiMeshInstance3D
var pieceImpactRippleMaterial: ShaderMaterial
var eraseDebrisMM: MultiMeshInstance3D
var eraseDebrisMaterial: ShaderMaterial
var routeTurnAnchorsMM: MultiMeshInstance3D
var routeTurnAnchorsMaterial: ShaderMaterial
var execStage3ShardsMM: MultiMeshInstance3D
var execStage3ShardsMaterial: ShaderMaterial
var dropChuteRailsMM: MultiMeshInstance3D
var dropChuteRailsMaterial: ShaderMaterial
var dropChuteFlowMM: MultiMeshInstance3D
var dropChuteFlowMaterial: ShaderMaterial
var dropForwardGuidesMM: MultiMeshInstance3D
var dropForwardGuidesMaterial: ShaderMaterial
var dropGuideWindows: Array[Vector2] = []
var dropDeckOffsetY: float = 0.0
var cloudCruiseRingsMM: MultiMeshInstance3D
var cloudCruiseRingsMaterial: ShaderMaterial
var cloudCruiseRaftsMM: MultiMeshInstance3D
var cloudCruiseRaftsMaterial: ShaderMaterial
var cloudCruiseStreaksMM: MultiMeshInstance3D
var cloudCruiseStreaksMaterial: ShaderMaterial
var cloudCruiseRingData: Array[Dictionary] = []
var cloudCruiseRaftData: Array[Dictionary] = []
var cloudCruiseStreakData: Array[Dictionary] = []
var dropChuteCount: int = 0
var turnAnchorCount: int = 0
var execStage3ShardCount: int = 0
var cullAccumulator: float = 1.0

func setRouteSections(sections: Array[Dictionary]) -> void:
	routeSections = sections.duplicate(true)

func setDropDeckOffset(offset: float) -> void:
	dropDeckOffsetY = offset

func stageAt(time: float) -> int:
	for index: int in range(stageStarts.size() - 1, -1, -1):
		if time >= stageStarts[index]:
			return index
	return 0

func visualThemeAt(time: float) -> Dictionary:
	if get_parent() != null and get_parent().has_method("artDirectionAt"):
		return get_parent().call("artDirectionAt", time) as Dictionary
	if time >= 161.75 and time < 177.0:
		return {"background": Color("f5f4f0"), "floor": Color("eceae4"), "obstacle": Color("b82638"), "ink": Color("181a20"), "accent": RED}
	if time >= 146.0 and time < 161.75:
		return {"background": Color("08080c"), "floor": Color("18141c"), "obstacle": Color("8a2230"), "ink": INK, "accent": RED}
	if time >= 75.0 and time < 103.6:
		return {"background": Color("f2ede2"), "floor": Color("d8d0c2"), "obstacle": Color("5c3f54"), "ink": Color("1c2028"), "accent": VIOLET}
	return {"background": Color("0c0d11"), "floor": Color("1c242b"), "obstacle": Color("5c7f8e"), "ink": INK, "accent": CYAN if time < 75.0 else RED}

func buildWorld(routePoints: PackedVector3Array, turnTimes: PackedFloat64Array, duration: float) -> void:
	route = routePoints.duplicate()
	routeTimes = PackedFloat64Array([0.0])
	routeTimes.append_array(turnTimes)
	routeTimes.append(duration)
	routeMargins.clear()
	corridorEnvelopes.clear()
	obstacleBoxes.clear()
	songDuration = duration

	for index: int in range(route.size() - 1):
		var t0: float = routeTimes[index]
		var t1: float = routeTimes[index + 1]
		var segHw: float = segmentHalfWidthAtIndex(index, (t0 + t1) * 0.5)
		routeMargins.append(segHw + 0.30)
		var a: Vector3 = route[index]
		var b: Vector3 = route[index + 1]
		var latSafe: float = maxf(1.18, segHw + 0.20)
		var startSafe: float = maxf(1.45, segHw + 0.20)
		var endSafe: float = maxf(1.76, segHw + 0.42)
		if index % 2 == 0:
			corridorEnvelopes.append({
				"t0": t0,
				"t1": t1,
				"minX": minf(a.x, b.x) - startSafe,
				"maxX": maxf(a.x, b.x) + endSafe,
				"minZ": minf(a.z, b.z) - latSafe,
				"maxZ": maxf(a.z, b.z) + latSafe,
			})
		else:
			corridorEnvelopes.append({
				"t0": t0,
				"t1": t1,
				"minX": minf(a.x, b.x) - latSafe,
				"maxX": maxf(a.x, b.x) + latSafe,
				"minZ": minf(a.z, b.z) - startSafe,
				"maxZ": maxf(a.z, b.z) + endSafe,
			})

	createMeshes()
	material = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	material.roughness = 0.78
	material.metallic = 0.05
	material.albedo_color = Color("222c36")

	stopperMaterial = StandardMaterial3D.new()
	stopperMaterial.vertex_color_use_as_albedo = true
	stopperMaterial.vertex_color_is_srgb = true
	stopperMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	stopperMaterial.roughness = 0.54
	stopperMaterial.metallic = 0.08
	stopperMaterial.albedo_color = Color("5c7f8e")

	luminousMaterial = StandardMaterial3D.new()
	luminousMaterial.vertex_color_use_as_albedo = true
	luminousMaterial.vertex_color_is_srgb = true
	luminousMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	luminousMaterial.roughness = 0.45
	luminousMaterial.emission_enabled = true
	luminousMaterial.emission = CYAN
	luminousMaterial.emission_energy_multiplier = 1.15

	floorGraphicMaterial = StandardMaterial3D.new()
	floorGraphicMaterial.vertex_color_use_as_albedo = true
	floorGraphicMaterial.vertex_color_is_srgb = true
	floorGraphicMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	floorGraphicMaterial.cull_mode = BaseMaterial3D.CULL_DISABLED
	floorGraphicMaterial.emission_enabled = true
	floorGraphicMaterial.emission = CYAN
	floorGraphicMaterial.emission_energy_multiplier = 0.95

	stopperBody = StaticBody3D.new()
	stopperBody.name = "MVRhythmStoppers"
	stopperBody.collision_layer = 4
	stopperBody.collision_mask = 0
	var stopperHost: Node = get_parent().get_node_or_null("Road") if get_parent() != null else null
	if stopperHost != null:
		stopperHost.add_child(stopperBody)
	else:
		add_child(stopperBody)
	obstacleBodies.append(stopperBody)

	chunkData.clear()
	chunkCenters.clear()
	for section: int in range(ceili(duration / 6.0)):
		var center: Vector3 = pointAt(minf(float(section) * 6.0 + 3.0, duration))
		chunkData.append({"center": center, "batches": {}})
		chunkCenters.append(center)

	buildEraseDebrisMM()
	buildDropChuteGuides()
	buildCloudCruiseDecor()
	createAtmosphere()
	chunkCount = chunkNodes.size()
	updateWorld(0.0, route[0], 1.0, 0.0, {})

func segmentHalfWidthAtIndex(segIdx: int, midTime: float) -> float:
	if get_parent() != null and get_parent().has_method("segmentHalfWidth"):
		return float(get_parent().call("segmentHalfWidth", segIdx))
	return routeWidthAt(midTime) * 0.5

func pointAt(time: float) -> Vector3:
	var index: int = clampi(routeTimes.bsearch(time, false) - 1, 0, route.size() - 2)
	var span: float = maxf(routeTimes[index + 1] - routeTimes[index], 0.0001)
	return route[index].lerp(route[index + 1], clampf((time - routeTimes[index]) / span, 0.0, 1.0))

func orthogonalFrameAt(time: float) -> Basis:
	var index: int = clampi(routeTimes.bsearch(time, false) - 1, 0, route.size() - 2)
	var direction: Vector3 = route[index + 1] - route[index]
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		direction = Vector3.RIGHT if index % 2 == 0 else Vector3.BACK
	direction = direction.normalized()
	return Basis(Vector3.UP, atan2(direction.x, direction.z))

func frameAt(time: float) -> Basis:
	return orthogonalFrameAt(time)

func sectionAt(time: float) -> Dictionary:
	for section: Dictionary in routeSections:
		if time >= float(section["start"]) and time < float(section["end"]):
			return section
	return {"kind": "platform", "halfWidth": 1.35}

func hasGap(time: float) -> bool:
	if get_parent() != null and get_parent().has_method("inGap"):
		return bool(get_parent().call("inGap", time))
	var kind: String = str(sectionAt(time).get("kind", "platform"))
	return kind == "gap" or kind == "jump"

func inJumpRamp(time: float) -> bool:
	if get_parent() != null and get_parent().has_method("inJumpRamp"):
		return bool(get_parent().call("inJumpRamp", time))
	for section: Dictionary in routeSections:
		if str(section.get("kind", "")) == "jump":
			if time >= float(section["start"]) - 0.60 and time <= float(section["end"]) + 0.60:
				return true
	return false

func isNarrowDangerZone(time: float) -> bool:
	var parentNode: Node = get_parent()
	if parentNode != null and parentNode.has_method("isNarrowDangerZone"):
		return bool(parentNode.call("isNarrowDangerZone", time))
	return false

func inImageryPlaza(time: float) -> bool:
	if get_parent() != null and get_parent().has_method("inImageryPlaza"):
		return bool(get_parent().call("inImageryPlaza", time))
	return false

func routeWidthAt(time: float) -> float:
	if get_parent() != null and get_parent().has_method("routeWidthAt"):
		return float(get_parent().call("routeWidthAt", time))
	return float(sectionAt(time).get("halfWidth", 1.35)) * 2.0

func routeMarginAt(time: float) -> float:
	if get_parent() != null and get_parent().has_method("corridorClearanceAt"):
		return float(get_parent().call("corridorClearanceAt", time))
	return 1.65

func surfaceAt(position: Vector3) -> Dictionary:
	if get_parent() != null and get_parent().has_method("floorSurfaceAt"):
		return get_parent().call("floorSurfaceAt", position) as Dictionary
	return {}

func pointSegmentDistance(point: Vector2, from: Vector2, to: Vector2) -> float:
	var delta: Vector2 = to - from
	var progress: float = clampf((point - from).dot(delta) / maxf(delta.length_squared(), 0.00001), 0.0, 1.0)
	return point.distance_to(from + delta * progress)

func routeClearance(position: Vector3) -> float:
	var distance: float = INF
	var point: Vector2 = Vector2(position.x, position.z)
	for index: int in range(route.size() - 1):
		distance = minf(distance, pointSegmentDistance(point, Vector2(route[index].x, route[index].z), Vector2(route[index + 1].x, route[index + 1].z)))
	return distance

func routeClearanceNear(position: Vector3, approxTime: float, windowSec: float = 4.5) -> float:
	if route.size() < 2 or routeTimes.size() < 2:
		return INF
	var startIdx: int = maxi(0, routeTimes.bsearch(maxf(0.0, approxTime - windowSec), false) - 1)
	var endIdx: int = mini(route.size() - 2, routeTimes.bsearch(approxTime + windowSec, false))
	var distance: float = INF
	var point: Vector2 = Vector2(position.x, position.z)
	for index: int in range(startIdx, endIdx + 1):
		distance = minf(distance, pointSegmentDistance(point, Vector2(route[index].x, route[index].z), Vector2(route[index + 1].x, route[index + 1].z)))
	return distance

func segmentClearance(from: Vector3, to: Vector3) -> float:
	var a: Vector2 = Vector2(from.x, from.z)
	var b: Vector2 = Vector2(to.x, to.z)
	var distance: float = INF
	for index: int in range(route.size() - 1):
		var c: Vector2 = Vector2(route[index].x, route[index].z)
		var d: Vector2 = Vector2(route[index + 1].x, route[index + 1].z)
		if Geometry2D.segment_intersects_segment(a, b, c, d) != null:
			return 0.0
		distance = minf(distance, minf(minf(pointSegmentDistance(a, c, d), pointSegmentDistance(b, c, d)), minf(pointSegmentDistance(c, a, b), pointSegmentDistance(d, a, b))))
	return distance

func isLegalCorridorClear(cx: float, cz: float, hx: float, hz: float, approxTime: float) -> bool:
	var startIdx: int = maxi(0, routeTimes.bsearch(maxf(0.0, approxTime - 7.5), false) - 1)
	var endIdx: int = mini(corridorEnvelopes.size() - 1, routeTimes.bsearch(approxTime + 7.5, false))
	for i: int in range(startIdx, endIdx + 1):
		var env: Dictionary = corridorEnvelopes[i]
		if float(env["t1"]) < approxTime - 7.5 or float(env["t0"]) > approxTime + 7.5:
			continue
		if not (cx + hx < float(env["minX"]) or cx - hx > float(env["maxX"]) or cz + hz < float(env["minZ"]) or cz - hz > float(env["maxZ"])):
			return false
	return true

func getCachedBoxShape(size: Vector3) -> BoxShape3D:
	var key: String = "%.3f:%.3f:%.3f" % [size.x, size.y, size.z]
	if stopperShapeCache.has(key):
		return stopperShapeCache[key] as BoxShape3D
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	stopperShapeCache[key] = shape
	return shape

func addStopperCollider(center: Vector3, size: Vector3, timeTag: float) -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	col.shape = getCachedBoxShape(size)
	col.position = center
	stopperBody.add_child(col)
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	obstacleBoxes.append({
		"time": timeTag,
		"minX": center.x - hx,
		"maxX": center.x + hx,
		"minY": center.y - hy,
		"maxY": center.y + hy,
		"minZ": center.z - hz,
		"maxZ": center.z + hz,
	})
	obstacleCount += 1

func sweptStopperHit(from: Vector3, to: Vector3, approxTime: float) -> bool:
	var playerHalfXZ: float = 0.15
	var playerHalfY: float = 0.45
	for sampleIdx: int in range(5):
		var p: Vector3 = from.lerp(to, float(sampleIdx) / 4.0)
		for boxData: Dictionary in obstacleBoxes:
			if absf(float(boxData["time"]) - approxTime) > 5.0:
				continue
			if p.x + playerHalfXZ >= float(boxData["minX"]) and p.x - playerHalfXZ <= float(boxData["maxX"]) and p.z + playerHalfXZ >= float(boxData["minZ"]) and p.z - playerHalfXZ <= float(boxData["maxZ"]) and p.y + playerHalfY >= float(boxData["minY"]) and p.y - playerHalfY <= float(boxData["maxY"]):
				return true
	return false

func createMeshes() -> void:
	var cube: BoxMesh = BoxMesh.new()
	cube.size = Vector3.ONE
	meshLibrary["box"] = cube
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 6
	meshLibrary["sphere"] = sphere

func piece(section: int, shape: String, position: Vector3, size: Vector3, color: Color, frame: Basis = Basis.IDENTITY, glow: bool = false, shadowStopper: bool = false) -> void:
	var suffix: String = "Stopper" if shadowStopper else ("Light" if glow else "Solid")
	var key: String = shape + suffix
	var batches: Dictionary = chunkData[section]["batches"]
	if not batches.has(key):
		batches[key] = {"shape": shape, "glow": glow, "stopper": shadowStopper, "transforms": [], "colors": []}
	var batch: Dictionary = batches[key]
	batch["transforms"].append(Transform3D(frame * Basis.from_scale(size), position - Vector3(chunkData[section]["center"])))
	batch["colors"].append(color)
	instanceCount += 1

func strutPiece(section: int, from: Vector3, to: Vector3, thickness: Vector2, color: Color, glow: bool = false) -> void:
	var delta: Vector3 = to - from
	var length: float = delta.length()
	if length < 0.05:
		return
	var dir: Vector3 = delta / length
	var up: Vector3 = Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.96 else Vector3.UP
	var frame: Basis = Basis.looking_at(dir, up)
	piece(section, "box", (from + to) * 0.5, Vector3(thickness.x, thickness.y, length), color, frame, glow)

func floorStrip(section: int, from: Vector3, to: Vector3, width: float, color: Color) -> bool:
	var surfaceFrom: Dictionary = surfaceAt(from)
	var surfaceTo: Dictionary = surfaceAt(to)
	if surfaceFrom.is_empty() or surfaceTo.is_empty():
		return false
	var a3: Vector3 = surfaceFrom["position"] + Vector3.UP * 0.018
	var b3: Vector3 = surfaceTo["position"] + Vector3.UP * 0.018
	var flatDelta: Vector3 = Vector3(b3.x - a3.x, 0.0, b3.z - a3.z)
	if flatDelta.length_squared() < 0.0001:
		return false
	var lateral: Vector3 = flatDelta.normalized().cross(Vector3.UP).normalized() * (width * 0.5)
	var c0: Vector3 = a3 - lateral - Vector3(chunkData[section]["center"])
	var c1: Vector3 = a3 + lateral - Vector3(chunkData[section]["center"])
	var c2: Vector3 = b3 + lateral - Vector3(chunkData[section]["center"])
	var c3: Vector3 = b3 - lateral - Vector3(chunkData[section]["center"])
	var vertices: PackedVector3Array = chunkData[section].get("floorVertices", PackedVector3Array())
	var normals: PackedVector3Array = chunkData[section].get("floorNormals", PackedVector3Array())
	var colors: PackedColorArray = chunkData[section].get("floorColors", PackedColorArray())
	for v: Vector3 in [c0, c2, c1, c0, c3, c2]:
		vertices.append(v)
		normals.append(Vector3.UP)
		colors.append(color)
	chunkData[section]["floorVertices"] = vertices
	chunkData[section]["floorNormals"] = normals
	chunkData[section]["floorColors"] = colors
	return true

func isDynamicRoadPerformWindow(time: float) -> bool:
	return (time >= 11.15 and time <= 15.25) or (time >= 118.15 and time <= 125.70) or (time >= 162.70 and time <= 175.85)

func deckTopAtTime(time: float) -> float:
	var parentNode: Node = get_parent()
	if parentNode != null and parentNode.has_method("plateauHeightAt"):
		return float(parentNode.call("plateauHeightAt", time)) - 0.5
	var pt: Vector3 = pointAt(time)
	var surf: Dictionary = surfaceAt(pt)
	if not surf.is_empty():
		return float(surf["position"].y)
	return pt.y - 0.5

func isIslandHopJump(section: Dictionary) -> bool:
	var evKind: String = str(section.get("airborneKind", section.get("eventKind", "")))
	var padStyle: String = str(section.get("padStyle", ""))
	if evKind == "island_hop" or evKind == "alone_hop" or padStyle == "clean_seam":
		return true
	if section.has("showJumpArrow") and not bool(section.get("showJumpArrow", true)):
		return true
	var parentNode: Node = get_parent()
	if parentNode != null and parentNode.has_method("getAirborneEvents"):
		var sTime: float = float(section.get("start", -1.0))
		var eTime: float = float(section.get("end", -1.0))
		var rawEvents: Variant = parentNode.call("getAirborneEvents")
		if rawEvents is Array:
			for evVar: Variant in rawEvents as Array:
				if not (evVar is Dictionary):
					continue
				var ev: Dictionary = evVar as Dictionary
				var evS: float = float(ev.get("start", -99.0))
				var evE: float = float(ev.get("end", -99.0))
				if absf(evS - sTime) < 0.25 and absf(evE - eTime) < 0.25:
					if str(ev.get("kind", "")) == "island_hop" or str(ev.get("kind", "")) == "alone_hop" or str(ev.get("padStyle", "")) == "clean_seam" or not bool(ev.get("showJumpArrow", true)):
						return true
	return false

func flatFloorStripAtY(section: int, from: Vector3, to: Vector3, yLevel: float, width: float, color: Color) -> bool:
	var a3: Vector3 = Vector3(from.x, yLevel, from.z)
	var b3: Vector3 = Vector3(to.x, yLevel, to.z)
	var flatDelta: Vector3 = Vector3(b3.x - a3.x, 0.0, b3.z - a3.z)
	if flatDelta.length_squared() < 0.0001:
		return false
	var lateral: Vector3 = flatDelta.normalized().cross(Vector3.UP).normalized() * (width * 0.5)
	var c0: Vector3 = a3 - lateral - Vector3(chunkData[section]["center"])
	var c1: Vector3 = a3 + lateral - Vector3(chunkData[section]["center"])
	var c2: Vector3 = b3 + lateral - Vector3(chunkData[section]["center"])
	var c3: Vector3 = b3 - lateral - Vector3(chunkData[section]["center"])
	var vertices: PackedVector3Array = chunkData[section].get("floorVertices", PackedVector3Array())
	var normals: PackedVector3Array = chunkData[section].get("floorNormals", PackedVector3Array())
	var colors: PackedColorArray = chunkData[section].get("floorColors", PackedColorArray())
	for v: Vector3 in [c0, c2, c1, c0, c3, c2]:
		vertices.append(v)
		normals.append(Vector3.UP)
		colors.append(color)
	chunkData[section]["floorVertices"] = vertices
	chunkData[section]["floorNormals"] = normals
	chunkData[section]["floorColors"] = colors
	return true

func buildViaductSubstructure() -> void:
	var sampleTime: float = 3.6
	while sampleTime < songDuration - 3.0:
		if hasGap(sampleTime) or hasGap(sampleTime - 0.8) or hasGap(sampleTime + 0.8) or isDynamicRoadPerformWindow(sampleTime):
			sampleTime += 4.0
			continue
		var center: Vector3 = pointAt(sampleTime)
		var surface: Dictionary = surfaceAt(center)
		if surface.is_empty():
			sampleTime += 4.5
			continue
		var deckTop: float = float(surface["position"].y)
		var frame: Basis = orthogonalFrameAt(sampleTime)
		var chunk: int = mini(int(sampleTime / 6.0), chunkData.size() - 1)
		var spanWidth: float = clampf(routeWidthAt(sampleTime) * 0.94, 2.5, 4.8)
		var pierDepth: float = 24.0
		piece(chunk, "box", Vector3(center.x, deckTop - 0.82, center.z), Vector3(spanWidth + 0.44, 0.64, 1.38), Color(0.84, 0.85, 0.88), frame)
		piece(chunk, "box", Vector3(center.x, deckTop - 1.42, center.z), Vector3(spanWidth * 0.80, 0.56, 1.06), Color(0.70, 0.72, 0.76), frame)
		piece(chunk, "box", Vector3(center.x, deckTop - 1.98, center.z), Vector3(1.52, 0.56, 1.52), Color(0.76, 0.78, 0.82), frame)
		piece(chunk, "box", Vector3(center.x, deckTop - (2.26 + pierDepth * 0.5), center.z), Vector3(1.16, pierDepth, 1.16), Color(0.54, 0.56, 0.62), frame)
		piece(chunk, "box", Vector3(center.x, deckTop - 1.74, center.z), Vector3(1.60, 0.07, 1.60), Color.WHITE, frame, true)
		viaductPierCount += 1
		sampleTime += 6.8

func buildJumpBridgeAbutment(chunk: int, anchorTime: float, towardGapSign: float) -> void:
	var anchor: Vector3 = pointAt(anchorTime)
	var surface: Dictionary = surfaceAt(anchor)
	var deckTop: float = float(surface["position"].y) if not surface.is_empty() else anchor.y - 0.5
	var supportFrame: Basis = orthogonalFrameAt(anchorTime)
	var pierDepth: float = 25.0
	var pierSpread: float = 1.55
	var baseCenter: Vector3 = Vector3(anchor.x, deckTop, anchor.z)
	piece(chunk, "box", baseCenter - Vector3.UP * 0.72, Vector3(4.5, 0.82, 2.0), Color(0.88, 0.89, 0.92), supportFrame)
	piece(chunk, "box", baseCenter - Vector3.UP * 1.42, Vector3(4.0, 0.62, 1.58), Color(0.74, 0.76, 0.80), supportFrame)
	piece(chunk, "box", baseCenter - Vector3.UP * 0.36 + supportFrame * Vector3(0.0, 0.0, towardGapSign * 0.96), Vector3(4.58, 0.09, 0.14), Color.WHITE, supportFrame, true)
	for side: float in [-1.0, 1.0]:
		var pierTop: Vector3 = baseCenter + supportFrame * Vector3(side * pierSpread, -1.73, 0.0)
		piece(chunk, "box", pierTop - Vector3.UP * 0.28, Vector3(1.36, 0.56, 1.36), Color(0.78, 0.80, 0.84), supportFrame)
		piece(chunk, "box", pierTop - Vector3.UP * (0.56 + pierDepth * 0.5), Vector3(1.04, pierDepth, 1.04), Color(0.55, 0.57, 0.63), supportFrame)
		var cantileverTip: Vector3 = baseCenter + supportFrame * Vector3(side * (pierSpread * 0.86), -0.78, towardGapSign * 1.50)
		var pierHaunch: Vector3 = pierTop - Vector3.UP * 5.2
		strutPiece(chunk, pierHaunch, cantileverTip, Vector2(0.34, 0.40), Color(0.68, 0.70, 0.75))
	piece(chunk, "box", baseCenter - Vector3.UP * 7.2, Vector3(pierSpread * 2.0 + 1.0, 0.46, 0.66), Color(0.50, 0.52, 0.58), supportFrame)
	piece(chunk, "box", baseCenter - Vector3.UP * 14.4, Vector3(pierSpread * 2.0 + 1.0, 0.46, 0.66), Color(0.42, 0.44, 0.50), supportFrame)
	supportFrameCount += 1

func buildLandingMarkers() -> void:
	for section: Dictionary in routeSections:
		if str(section["kind"]) != "jump":
			continue
		if isIslandHopJump(section):
			continue
		var startTime: float = float(section["start"])
		var endTime: float = float(section["end"])
		var evKind: String = str(section.get("airborneKind", "soaring_leap"))
		var landingTime: float = endTime + (0.14 if evKind == "micro_hop" else 0.22)
		var center: Vector3 = pointAt(landingTime)
		var frame: Basis = orthogonalFrameAt(landingTime)
		var chunk: int = mini(int(landingTime / 6.0), chunkData.size() - 1)
		var centerSurface: Dictionary = surfaceAt(center)
		if not centerSurface.is_empty():
			var markerHalfX: float = clampf(routeWidthAt(landingTime) * 0.34, 0.85, 1.30)
			for x: float in [-markerHalfX, markerHalfX]:
				for z: float in [-0.85, 0.85]:
					var corner: Vector3 = center + frame * Vector3(x, 0.0, z)
					floorStrip(chunk, corner, corner - frame.x * signf(x) * 0.52, 0.10, Color.WHITE)
					floorStrip(chunk, corner, corner - frame.z * signf(z) * 0.52, 0.10, Color.WHITE)
			for index: int in range(3):
				var tip: Vector3 = center + frame.z * (float(index) * 0.44 - 0.12)
				for side: float in [-1.0, 1.0]:
					floorStrip(chunk, tip - frame.z * 0.30 + frame.x * side * 0.36, tip, 0.09, Color.WHITE)
			landingMarkerCount += 1
		var takeoffAnchor: float = maxf(0.2, startTime - (0.18 if evKind == "micro_hop" else 0.28))
		var takeoffChunk: int = mini(maxi(0, int(takeoffAnchor / 6.0)), chunkData.size() - 1)
		buildJumpBridgeAbutment(takeoffChunk, takeoffAnchor, 1.0)
		buildJumpBridgeAbutment(chunk, minf(songDuration - 0.2, landingTime), -1.0)

func buildBootPowerAndGridInlays() -> void:
	bootBusbarTimes.clear()
	var busbarTransforms: Array[Transform3D] = []
	var sampleTime: float = 0.08
	while sampleTime <= 5.50:
		var center: Vector3 = pointAt(sampleTime)
		var frame: Basis = orthogonalFrameAt(sampleTime)
		var hw: float = routeWidthAt(sampleTime) * 0.5
		var lateralOffset: float = hw + 0.06
		var deckY: float = deckTopAtTime(sampleTime) + 0.014
		for side: float in [-1.0, 1.0]:
			var busPos: Vector3 = center + frame.x * (side * lateralOffset)
			if routeClearanceNear(busPos, sampleTime, 2.2) < hw - 0.06:
				continue
			busbarTransforms.append(Transform3D(frame * Basis.from_scale(Vector3(0.085, 0.014, 1.24)), Vector3(busPos.x, deckY, busPos.z)))
			bootBusbarTimes.append(sampleTime)
		sampleTime += 0.22

	for tapTime: float in [0.55, 1.18, 1.51, 2.20, 3.22]:
		var tapCenter: Vector3 = pointAt(tapTime)
		var tapFrame: Basis = orthogonalFrameAt(tapTime)
		var tapHw: float = routeWidthAt(tapTime) * 0.5
		var innerOff: float = tapHw + 0.22
		var stageY: float = deckTopAtTime(tapTime) - 0.65 + 0.018
		for side: float in [-1.0, 1.0]:
			var innerPt: Vector3 = tapCenter + tapFrame.x * (side * innerOff)
			var outerPt: Vector3 = tapCenter + tapFrame.x * (side * (innerOff + 1.85))
			var midPt: Vector3 = (innerPt + outerPt) * 0.5
			if routeClearanceNear(midPt, tapTime, 2.4) < tapHw + 0.12:
				continue
			busbarTransforms.append(Transform3D(tapFrame * Basis.from_scale(Vector3(1.85, 0.013, 0.075)), Vector3(midPt.x, stageY, midPt.z)))
			bootBusbarTimes.append(tapTime)

	if not busbarTransforms.is_empty():
		bootBusbarMaterial = StandardMaterial3D.new()
		bootBusbarMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bootBusbarMaterial.vertex_color_use_as_albedo = true
		bootBusbarMaterial.vertex_color_is_srgb = true
		bootBusbarMaterial.emission_enabled = true
		bootBusbarMaterial.emission = CYAN
		bootBusbarMaterial.emission_energy_multiplier = 0.08
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshLibrary["box"] as Mesh
		mm.instance_count = busbarTransforms.size()
		for i: int in range(busbarTransforms.size()):
			mm.set_instance_transform(i, busbarTransforms[i])
			mm.set_instance_color(i, Color(0.11, 0.15, 0.20, 1.0))
		bootBusbarView = MultiMeshInstance3D.new()
		bootBusbarView.name = "MVBootPowerBusbars"
		bootBusbarView.multimesh = mm
		bootBusbarView.material_override = bootBusbarMaterial
		bootBusbarView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bootBusbarView.visibility_range_end = 155.0
		add_child(bootBusbarView)
		drawBatchCount += 1

	# Flush P1 chess/drafting grid inlay on sunken -0.65m visual stage (3.4s - 10.4s)
	# Clipped strictly inside P1 MVScenicPlazaStage polygon (inset -0.42m) to prevent midair grid overhang
	var p1StartPt: Vector3 = pointAt(3.4)
	var p1EndPt: Vector3 = pointAt(10.4)
	var p1StageY: float = deckTopAtTime(6.0) - 0.65 + 0.018
	var p1ClipPolys: Array[PackedVector2Array] = []
	var parentNode: Node = get_parent()
	if parentNode != null:
		var trackDesignObj: Variant = parentNode.get("trackDesign")
		if trackDesignObj != null and trackDesignObj.has_method("imageryPlazaSpecs"):
			var plazaSpecs: Variant = trackDesignObj.call("imageryPlazaSpecs", parentNode)
			if plazaSpecs is Array:
				for specVar: Variant in plazaSpecs as Array:
					if specVar is Dictionary and str((specVar as Dictionary).get("id", "")) == "P1":
						var rawOutline: PackedVector2Array = (specVar as Dictionary).get("outline", PackedVector2Array()) as PackedVector2Array
						if rawOutline.size() >= 3:
							var insetPolys: Array[PackedVector2Array] = Geometry2D.offset_polygon(rawOutline, -0.42)
							for insetPoly: PackedVector2Array in insetPolys:
								if insetPoly.size() >= 3 and not Geometry2D.is_polygon_clockwise(insetPoly):
									p1ClipPolys.append(insetPoly)
						break
	var gridMinX: float = floorf((minf(p1StartPt.x, p1EndPt.x) - 6.6) / 2.2) * 2.2
	var gridMaxX: float = ceilf((maxf(p1StartPt.x, p1EndPt.x) + 6.6) / 2.2) * 2.2
	var gridMinZ: float = floorf((minf(p1StartPt.z, p1EndPt.z) - 6.6) / 2.2) * 2.2
	var gridMaxZ: float = ceilf((maxf(p1StartPt.z, p1EndPt.z) + 6.6) / 2.2) * 2.2
	var gridChunk: int = mini(1, chunkData.size() - 1)
	var gridColor: Color = Color(0.56, 0.80, 0.86, 1.0)
	var gx: float = gridMinX
	while gx <= gridMaxX:
		var gz: float = gridMinZ
		while gz < gridMaxZ:
			var aPt: Vector3 = Vector3(gx, 0.0, gz)
			var bPt: Vector3 = Vector3(gx, 0.0, gz + 1.1)
			emitClippedP1GridSegment(gridChunk, aPt, bPt, p1StageY, gridColor, p1ClipPolys)
			gz += 1.1
		gx += 2.2
	var gzLine: float = gridMinZ
	while gzLine <= gridMaxZ:
		var gxSeg: float = gridMinX
		while gxSeg < gridMaxX:
			var aPt2: Vector3 = Vector3(gxSeg, 0.0, gzLine)
			var bPt2: Vector3 = Vector3(gxSeg + 1.1, 0.0, gzLine)
			emitClippedP1GridSegment(gridChunk, aPt2, bPt2, p1StageY, gridColor, p1ClipPolys)
			gxSeg += 1.1
		gzLine += 2.2

func emitClippedP1GridSegment(gridChunk: int, aPt: Vector3, bPt: Vector3, stageY: float, gridColor: Color, clipPolys: Array[PackedVector2Array]) -> void:
	if clipPolys.is_empty():
		var fallbackMid: Vector3 = (aPt + bPt) * 0.5
		var fallbackDist: float = routeClearanceNear(fallbackMid, 6.9, 6.0)
		if fallbackDist >= 1.95 and fallbackDist <= 5.20:
			flatFloorStripAtY(gridChunk, aPt, bPt, stageY, 0.048, gridColor)
		return
	var segLine: PackedVector2Array = PackedVector2Array([Vector2(aPt.x, aPt.z), Vector2(bPt.x, bPt.z)])
	for poly: PackedVector2Array in clipPolys:
		var clippedLines: Array[PackedVector2Array] = Geometry2D.intersect_polyline_with_polygon(segLine, poly)
		for clipped: PackedVector2Array in clippedLines:
			for k: int in range(clipped.size() - 1):
				var pA: Vector2 = clipped[k]
				var pB: Vector2 = clipped[k + 1]
				if pA.distance_squared_to(pB) < 0.015:
					continue
				var segA: Vector3 = Vector3(pA.x, 0.0, pA.y)
				var segB: Vector3 = Vector3(pB.x, 0.0, pB.y)
				var segMid: Vector3 = (segA + segB) * 0.5
				if routeClearanceNear(segMid, 6.9, 6.0) >= 1.95:
					flatFloorStripAtY(gridChunk, segA, segB, stageY, 0.048, gridColor)

func buildChapterEnergyRails() -> void:
	chapterRailTimes.clear()
	chapterRailNarrowFlags.clear()
	chapterRailBaseColors.clear()
	var transforms: Array[Transform3D] = []
	var sampleTime: float = 5.65
	var stepSec: float = 0.46153846
	while sampleTime < songDuration - 1.0:
		if hasGap(sampleTime) or hasGap(sampleTime - 0.16) or hasGap(sampleTime + 0.16):
			sampleTime += stepSec
			continue
		if isDynamicRoadPerformWindow(sampleTime) or (sampleTime >= 146.50 and sampleTime <= 158.95):
			sampleTime += stepSec
			continue
		var center: Vector3 = pointAt(sampleTime)
		var centerSurf: Dictionary = surfaceAt(center)
		if centerSurf.is_empty():
			sampleTime += stepSec
			continue
		var frame: Basis = orthogonalFrameAt(sampleTime)
		var hw: float = routeWidthAt(sampleTime) * 0.5
		var isFlushP5: bool = sampleTime >= 109.22 and sampleTime <= 117.92
		var isNarrow: bool = isNarrowDangerZone(sampleTime)
		var theme: Dictionary = visualThemeAt(sampleTime)
		var baseAccent: Color = Color("ff243c") if isNarrow else (theme.get("accent", CYAN) as Color)
		var lateralOffset: float = (hw + 0.48) if isFlushP5 else (hw + 0.05)
		var barLen: float = 1.95 if isNarrow else 2.25
		var baseDeckY: float = float(centerSurf["position"].y)
		for side: float in [-1.0, 1.0]:
			var railPos: Vector3 = center + frame.x * (side * lateralOffset)
			if routeClearanceNear(railPos, sampleTime, 3.8) < hw - 0.06:
				continue
			var deckY: float = baseDeckY + 0.018
			if isFlushP5:
				var railSurf: Dictionary = surfaceAt(railPos)
				if railSurf.is_empty():
					continue
				deckY = float(railSurf["position"].y) + 0.015
			var barWidth: float = 0.085 if isNarrow else 0.072
			var barHeight: float = 0.032 if isNarrow else 0.024
			transforms.append(Transform3D(frame * Basis.from_scale(Vector3(barWidth, barHeight, barLen)), Vector3(railPos.x, deckY, railPos.z)))
			chapterRailTimes.append(sampleTime)
			chapterRailNarrowFlags.append(1 if isNarrow else 0)
			chapterRailBaseColors.append(baseAccent)
		sampleTime += stepSec

	if transforms.is_empty():
		return
	chapterRailMaterial = StandardMaterial3D.new()
	chapterRailMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chapterRailMaterial.vertex_color_use_as_albedo = true
	chapterRailMaterial.vertex_color_is_srgb = true
	chapterRailMaterial.emission_enabled = true
	chapterRailMaterial.emission = Color.WHITE
	chapterRailMaterial.emission_energy_multiplier = 0.85
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = meshLibrary["box"] as Mesh
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, chapterRailBaseColors[i])
	chapterRailView = MultiMeshInstance3D.new()
	chapterRailView.name = "MVChapterRailPulse"
	chapterRailView.multimesh = mm
	chapterRailView.material_override = chapterRailMaterial
	chapterRailView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chapterRailView.visibility_range_end = 0.0
	add_child(chapterRailView)
	drawBatchCount += 1

func updateChapterEnergyRails(time: float, accentColor: Color, rhythm: Dictionary) -> void:
	if chapterRailView == null or chapterRailView.multimesh == null or chapterRailTimes.is_empty():
		return
	var mm: MultiMesh = chapterRailView.multimesh
	var beatPulse: float = float(rhythm.get("beatPulse", 0.0))
	var halfBarPulse: float = float(rhythm.get("halfBarPulse", 0.0))
	var avEnergy: float = float(rhythm.get("avEnergy", 0.0))
	var themeBg: Color = visualThemeAt(time).get("background", Color.BLACK) as Color
	var brightPaper: bool = themeBg.get_luminance() > 0.55
	var brightInt: int = 1 if brightPaper else 0
	if brightInt != lastRailBrightPaper:
		lastRailBrightPaper = brightInt
		railDirtyAll = true
	if chapterRailMaterial:
		chapterRailMaterial.emission = accentColor.lerp(Color.WHITE, 0.35)
		chapterRailMaterial.emission_energy_multiplier = 0.0 if brightPaper else (0.78 + beatPulse * 0.48 + halfBarPulse * 0.22)
	var crimsonAlert: Color = Color("ff243c")
	var whiteFlash: Color = Color(1.0, 0.96, 0.92, 1.0)
	for i: int in range(chapterRailTimes.size()):
		var bt: float = chapterRailTimes[i]
		if not railDirtyAll and absf(bt - time) > 12.0:
			continue
		var isNarrow: bool = chapterRailNarrowFlags[i] == 1
		var baseCol: Color = crimsonAlert if isNarrow else chapterRailBaseColors[i]
		var wave: float = 0.5 + 0.5 * sin((bt - time * 1.85) * TAU / 1.84615384)
		var leadGlow: float = exp(-pow((bt - (time + 1.15)) / 3.4, 2.0))
		var pulseGain: float = clampf(wave * 0.42 + beatPulse * 0.38 + leadGlow * 0.52 + avEnergy * 0.18, 0.0, 1.0)
		if isNarrow:
			var warnCol: Color = crimsonAlert.lerp(Color("ff707e"), clampf(beatPulse * 0.55 + halfBarPulse * 0.35 + leadGlow * 0.35, 0.0, 1.0))
			mm.set_instance_color(i, warnCol)
		elif brightPaper:
			var paperCol: Color = baseCol.darkened(0.22).lerp(baseCol, pulseGain)
			mm.set_instance_color(i, paperCol)
		else:
			var darkBase: Color = baseCol.darkened(0.42)
			var litCol: Color = darkBase.lerp(baseCol.lightened(0.18), pulseGain).lerp(whiteFlash, leadGlow * beatPulse * 0.35)
			mm.set_instance_color(i, litCol)
	railDirtyAll = false

func buildStopperSupportPier(chunk: int, stopperPos: Vector3, deckTop: float, backToViaduct: Vector3, sizeXZ: Vector2) -> void:
	# Cantilevered architectural corbel tying outer corner monolith back into the viaduct + vertical pier into fog
	var corbelDir: Vector3 = backToViaduct.normalized()
	var corbelBasis: Basis = Basis(Vector3.UP, atan2(corbelDir.x, corbelDir.z))
	piece(chunk, "box", Vector3(stopperPos.x, deckTop - 0.34, stopperPos.z) + corbelDir * 0.46, Vector3(sizeXZ.x * 0.92, 0.56, sizeXZ.y + 0.96), Color(0.76, 0.78, 0.83), corbelBasis)
	piece(chunk, "box", Vector3(stopperPos.x, deckTop - 0.92, stopperPos.z) + corbelDir * 0.24, Vector3(sizeXZ.x * 0.78, 0.62, sizeXZ.y * 0.84), Color(0.64, 0.66, 0.72), corbelBasis)
	var pierDepth: float = 17.5
	piece(chunk, "box", Vector3(stopperPos.x, deckTop - (1.23 + pierDepth * 0.5), stopperPos.z), Vector3(sizeXZ.x * 0.66, pierDepth, sizeXZ.y * 0.66), Color(0.50, 0.52, 0.58), Basis.IDENTITY)

func buildRhythmStoppers() -> void:
	# Official Dancing Line minimalism:
	# - ZERO generic WorldArt stoppers inside P1..P7 Imagery Plazas (guided by lyric-imagery Layer 3 sculptures)
	# - Outside plazas, 90-degree cliff drops (Border death) handle turns cleanly; place only sparse, low 0.34m architectural corner capstones on phrase downbeats or overlapping rapid staircase notches
	for index: int in range(1, route.size() - 1):
		var turnTime: float = routeTimes[index]
		if hasGap(turnTime) or inJumpRamp(turnTime) or inJumpRamp(turnTime - 0.25) or inJumpRamp(turnTime + 0.25):
			continue
		if inImageryPlaza(turnTime) or inImageryPlaza(turnTime - 0.15) or inImageryPlaza(turnTime + 0.15):
			continue
		if turnTime >= 147.00 and turnTime <= 162.72:
			continue
		var approachSpan: float = turnTime - routeTimes[index - 1]
		var nextSpan: float = routeTimes[index + 1] - turnTime
		var isPhraseDownbeat: bool = approachSpan >= 0.72
		var isTightStaircaseNotch: bool = approachSpan < 0.21 and nextSpan < 0.21 and (index % 4 == 0)
		var isPostZoneBCorner: bool = turnTime > 162.72 and turnTime <= 165.55 and (approachSpan >= 0.36 or (approachSpan < 0.26 and nextSpan < 0.26 and (index % 2 == 0)))
		if not isPhraseDownbeat and not isTightStaircaseNotch and not isPostZoneBCorner:
			continue

		var corner: Vector3 = route[index]
		var surf: Dictionary = surfaceAt(corner)
		var deckTop: float = float(surf["position"].y) if not surf.is_empty() else (corner.y - 0.5)
		var incomingEven: bool = (index - 1) % 2 == 0
		var chunk: int = mini(int(turnTime / 6.0), chunkData.size() - 1)
		var placed: bool = false
		var localHw: float = routeWidthAt(turnTime) * 0.5
		var distCandidates: Array[float] = [maxf(1.85, localHw + 0.85), maxf(2.15, localHw + 1.10), maxf(2.45, localHw + 1.38)]
		for shiftAway: float in [0.0, 0.24, 0.36]:
			for dist: float in distCandidates:
				var sx: float = corner.x + dist if incomingEven else corner.x - shiftAway
				var sz: float = corner.z - shiftAway if incomingEven else corner.z + dist
				var hx: float = 0.38 if incomingEven else 0.42
				var hz: float = 0.42 if incomingEven else 0.38
				if not isLegalCorridorClear(sx, sz, hx, hz, turnTime):
					continue
				var colliderH: float = 0.72
				var colliderCenter: Vector3 = Vector3(sx, deckTop + colliderH * 0.5 - 0.06, sz)
				var colliderSize: Vector3 = Vector3(hx * 2.0, colliderH, hz * 2.0)
				addStopperCollider(colliderCenter, colliderSize, turnTime)
				var visH: float = 0.34
				var visCenter: Vector3 = Vector3(sx, deckTop + visH * 0.5 - 0.04, sz)
				var visSize: Vector3 = Vector3(hx * 1.85, visH, hz * 1.85)
				piece(chunk, "box", visCenter, visSize, Color(0.92, 0.94, 0.98), Basis.IDENTITY, false, true)
				piece(chunk, "box", visCenter + Vector3(0.0, visH * 0.5 + 0.020, 0.0), Vector3(visSize.x * 0.72, 0.036, visSize.z * 0.72), Color.WHITE, Basis.IDENTITY, true, false)
				var backDir: Vector3 = Vector3(-1.0, 0.0, 0.0) if incomingEven else Vector3(0.0, 0.0, -1.0)
				buildStopperSupportPier(chunk, Vector3(sx, deckTop, sz), deckTop, backDir, Vector2(visSize.x, visSize.z))
				cornerStopperCount += 1
				cornerCurbCount += 1
				placed = true
				break
			if placed:
				break

func flushBatches() -> void:
	for data: Dictionary in chunkData:
		var chunk: Node3D = Node3D.new()
		chunk.position = data["center"]
		chunk.name = "MVGraphicChunk%02d" % chunkNodes.size()
		add_child(chunk)
		chunkNodes.append(chunk)
		var batches: Dictionary = data["batches"]
		for key: String in batches:
			var batch: Dictionary = batches[key]
			var transforms: Array = batch["transforms"]
			var colors: Array = batch["colors"]
			if transforms.is_empty():
				continue
			var multimesh: MultiMesh = MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.use_colors = true
			multimesh.mesh = meshLibrary[batch["shape"]] as Mesh
			multimesh.instance_count = transforms.size()
			for instance: int in range(transforms.size()):
				multimesh.set_instance_transform(instance, transforms[instance])
				multimesh.set_instance_color(instance, colors[instance])
			var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
			view.multimesh = multimesh
			var isStopper: bool = bool(batch.get("stopper", false))
			if isStopper:
				view.material_override = stopperMaterial
				view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			else:
				view.material_override = luminousMaterial if bool(batch["glow"]) else material
				view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			view.visibility_range_end = 185.0
			view.visibility_range_end_margin = 20.0
			chunk.add_child(view)
			drawBatchCount += 1
		var floorVertices: PackedVector3Array = data.get("floorVertices", PackedVector3Array())
		if not floorVertices.is_empty():
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = floorVertices
			arrays[Mesh.ARRAY_NORMAL] = data["floorNormals"]
			arrays[Mesh.ARRAY_COLOR] = data["floorColors"]
			var floorMesh: ArrayMesh = ArrayMesh.new()
			floorMesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var floorView: MeshInstance3D = MeshInstance3D.new()
			floorView.name = "MVFloorGraphics"
			floorView.mesh = floorMesh
			floorView.material_override = floorGraphicMaterial
			floorView.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			floorView.visibility_range_end = 165.0
			chunk.add_child(floorView)
			drawBatchCount += 1
	chunkData.clear()

func updateBootPowerIgnition(time: float, accentColor: Color) -> void:
	if bootBusbarView == null or bootBusbarView.multimesh == null or bootBusbarTimes.is_empty():
		return
	var targetState: int = -1 if time < 0.229 else (1 if time > 7.2 else 0)
	if targetState != 0 and targetState == bootIgnitionState:
		return
	var mm: MultiMesh = bootBusbarView.multimesh
	var unpowered: Color = Color(0.10, 0.14, 0.19, 1.0)
	if time < 0.229:
		if bootBusbarMaterial:
			bootBusbarMaterial.emission = accentColor
			bootBusbarMaterial.emission_energy_multiplier = 0.06
		for i: int in range(bootBusbarTimes.size()):
			mm.set_instance_color(i, unpowered)
		bootIgnitionState = -1
		return
	var waveFrontTime: float = 0.229 + (time - 0.229) * 3.15
	var poweredCol: Color = accentColor.lightened(0.08)
	var crestCol: Color = Color(0.90, 0.99, 1.0, 1.0)
	if bootBusbarMaterial:
		bootBusbarMaterial.emission = accentColor
		var surge: float = smoothstep(0.229, 0.65, time) * (1.0 - smoothstep(4.6, 6.4, time) * 0.38)
		bootBusbarMaterial.emission_energy_multiplier = lerpf(0.18, 1.42, surge)
	for i: int in range(bootBusbarTimes.size()):
		var bt: float = bootBusbarTimes[i]
		if waveFrontTime < bt - 0.14:
			mm.set_instance_color(i, unpowered)
		else:
			var ignite: float = smoothstep(bt - 0.14, bt + 0.05, waveFrontTime)
			var crest: float = exp(-pow((waveFrontTime - bt) / 0.26, 2.0))
			mm.set_instance_color(i, unpowered.lerp(poweredCol, ignite).lerp(crestCol, crest * 0.85))
	bootIgnitionState = targetState

func createAtmosphere() -> void:
	if atmosphere != null and is_instance_valid(atmosphere):
		atmosphere.queue_free()
	atmosphereMaterial = StandardMaterial3D.new()
	atmosphereMaterial.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	atmosphereMaterial.vertex_color_use_as_albedo = true
	atmosphereMaterial.vertex_color_is_srgb = true
	atmosphereMaterial.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	atmosphereMaterial.emission_enabled = true
	atmosphereMaterial.emission = CYAN
	atmosphereMaterial.emission_energy_multiplier = 0.85
	atmosphere = MultiMeshInstance3D.new()
	atmosphere.name = "MVSignalFragments"
	atmosphere.material_override = atmosphereMaterial
	atmosphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = meshLibrary["box"] as Mesh
	var moteCount: int = 56
	multimesh.instance_count = moteCount
	atmosphereSeeds.clear()
	for idx: int in range(moteCount):
		var angle: float = float(idx) * 2.3999632
		var radius: float = 9.5 + fposmod(float(idx) * 5.17, 26.0)
		var heightOffset: float = -7.0 + fposmod(float(idx) * 3.13, 18.0)
		var scaleVal: float = 0.055 + fposmod(float(idx) * 0.037, 0.095)
		atmosphereSeeds.append(Vector4(angle, radius, heightOffset, scaleVal))
		multimesh.set_instance_transform(idx, Transform3D(Basis.from_scale(Vector3.ONE * scaleVal), Vector3(cos(angle) * radius, heightOffset, sin(angle) * radius)))
		multimesh.set_instance_color(idx, Color(1.0, 1.0, 1.0, 0.42))
	atmosphere.multimesh = multimesh
	add_child(atmosphere)

func updateAtmosphere(time: float, playerPosition: Vector3, accent: Color, ink: Color, vocalStrength: float) -> void:
	if atmosphere == null or atmosphere.multimesh == null:
		return
	if OS.has_feature("web") and time > 0.01 and absf(time - lastAtmoTime) <= 0.25:
		atmosphereFrameSkip += 1
		if (atmosphereFrameSkip & 1) == 1:
			return
	lastAtmoTime = time
	var mm: MultiMesh = atmosphere.multimesh
	var themeBg: Color = visualThemeAt(time).get("background", Color.BLACK) as Color
	var brightPaper: bool = themeBg.get_luminance() > 0.55
	var moteAlpha: float = 0.22 if brightPaper else 0.40
	if atmosphereMaterial:
		atmosphereMaterial.emission = accent
		atmosphereMaterial.emission_energy_multiplier = 0.0 if brightPaper else (0.85 + vocalStrength * 0.35)
	for idx: int in range(atmosphereSeeds.size()):
		var seed: Vector4 = atmosphereSeeds[idx]
		var orbit: float = seed.x + time * (0.045 + float(idx % 5) * 0.008)
		var driftY: float = seed.z + sin(time * 0.55 + float(idx) * 0.9) * 1.35
		var pos: Vector3 = playerPosition + Vector3(cos(orbit) * seed.y, driftY, sin(orbit) * seed.y)
		var spin: Basis = Basis(Vector3.UP, time * 0.6 + float(idx)) * Basis(Vector3.RIGHT, time * 0.4 + float(idx) * 0.5)
		var pulseScale: float = seed.w * (1.0 + vocalStrength * 0.22)
		mm.set_instance_transform(idx, Transform3D(spin * Basis.from_scale(Vector3(pulseScale, pulseScale * 0.35, pulseScale)), pos))
		var tint: Color = accent if idx % 3 != 0 else ink
		mm.set_instance_color(idx, Color(tint.r, tint.g, tint.b, moteAlpha))

func syncViaductColors(floorColor: Color, accentColor: Color, inkColor: Color, vocalStrength: float) -> void:
	var brightPaper: bool = floorColor.get_luminance() > 0.55
	if material:
		material.albedo_color = floorColor.darkened(0.06) if brightPaper else floorColor.lightened(0.04)
	if stopperMaterial:
		var stopperTarget: Color = floorColor.darkened(0.24).lerp(accentColor, 0.22) if brightPaper else floorColor.lightened(0.22).lerp(inkColor, 0.28)
		stopperMaterial.albedo_color = stopperTarget
	if luminousMaterial:
		luminousMaterial.albedo_color = accentColor
		luminousMaterial.emission = accentColor
		luminousMaterial.emission_energy_multiplier = (0.35 if brightPaper else 1.25) + vocalStrength * 0.28
	if floorGraphicMaterial:
		floorGraphicMaterial.albedo_color = accentColor
		floorGraphicMaterial.emission = accentColor
		floorGraphicMaterial.emission_energy_multiplier = (0.28 if brightPaper else 1.05) + vocalStrength * 0.20

func buildProtectionGuardRailMM() -> void:
	if protectionGuardRailMM != null and is_instance_valid(protectionGuardRailMM):
		protectionGuardRailMM.queue_free()
	var transforms: Array[Transform3D] = []
	var customs: Array[Color] = []
	var maxT: float = 3.82
	for segIdx: int in range(route.size() - 1):
		var t0: float = routeTimes[segIdx]
		var t1: float = routeTimes[segIdx + 1]
		if t1 < 0.18:
			continue
		if t0 > maxT:
			break
		var s0: float = maxf(t0 + 0.03, 0.18)
		var s1: float = minf(t1 - 0.03, maxT)
		if s1 - s0 < 0.06:
			continue
		var midT: float = (s0 + s1) * 0.5
		var frame: Basis = orthogonalFrameAt(midT)
		var hw: float = routeWidthAt(midT) * 0.5
		var deckY: float = deckTopAtTime(midT)
		var railOffset: float = hw + 0.18
		var pStart: Vector3 = pointAt(s0)
		var pEnd: Vector3 = pointAt(s1)
		var segLen: float = Vector2(pEnd.x - pStart.x, pEnd.z - pStart.z).length()
		var subSteps: int = maxi(1, ceili(segLen / 2.2))
		for sideInt: int in [-1, 1]:
			var sideSign: float = float(sideInt)
			var lastValidValid: bool = false
			var lastValidPos: Vector3 = Vector3.ZERO
			for k: int in range(subSteps + 1):
				var u: float = float(k) / float(subSteps)
				var sampleT: float = lerpf(s0, s1, u)
				var pt: Vector3 = pointAt(sampleT)
				var postPos: Vector3 = pt + frame.x * (sideSign * railOffset)
				if routeClearanceNear(postPos, sampleT, 0.85) < hw - 0.04:
					lastValidValid = false
					continue
				var basePos: Vector3 = Vector3(postPos.x, deckY, postPos.z)
				var spawnTime: float = clampf(0.23 + (sampleT / maxT) * 2.10, 0.23, 2.78)
				var postHeight: float = 0.54 if (k % 2 == 0) else 0.46
				transforms.append(Transform3D(frame * Basis.from_scale(Vector3(0.078, postHeight, 0.078)), basePos))
				customs.append(Color(spawnTime, 3.213, sideSign, 0.0))
				if lastValidValid:
					var spanDelta: Vector3 = basePos - lastValidPos
					var spanLen: float = Vector2(spanDelta.x, spanDelta.z).length()
					if spanLen > 0.20 and spanLen < 4.8:
						var midPos: Vector3 = (lastValidPos + basePos) * 0.5
						var dirVec: Vector3 = Vector3(spanDelta.x, 0.0, spanDelta.z).normalized()
						var beamBasis: Basis = Basis.looking_at(dirVec, Vector3.UP)
						# Top protective lock beam (closes sharply at 3.213s PROTECTION)
						transforms.append(Transform3D(beamBasis * Basis.from_scale(Vector3(0.058, 0.058, spanLen + 0.06)), Vector3(midPos.x, deckY + 0.50, midPos.z)))
						customs.append(Color(spawnTime, 3.213, sideSign, 1.0))
						# Mid energy insulator bar
						transforms.append(Transform3D(beamBasis * Basis.from_scale(Vector3(0.036, 0.036, spanLen + 0.04)), Vector3(midPos.x, deckY + 0.28, midPos.z)))
						customs.append(Color(spawnTime, 2.45 + (sampleT / maxT) * 0.65, sideSign, 2.0))
				lastValidPos = basePos
				lastValidValid = true

	if transforms.is_empty():
		return
	var guardShader: Shader = Shader.new()
	guardShader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float u_song_time = 0.0;
uniform float u_beat_pulse = 0.0;

varying float v_kind;
varying float v_lock_u;
varying float v_fade;
varying float v_surge;

void vertex() {
	float spawn_t = INSTANCE_CUSTOM.r;
	float lock_t = INSTANCE_CUSTOM.g;
	float kind = INSTANCE_CUSTOM.a;
	float fade = 1.0 - smoothstep(3.74, 3.89, u_song_time);
	float appear = 0.0;
	if (kind < 0.5) {
		appear = smoothstep(spawn_t, spawn_t + 0.34, u_song_time);
		float y01 = VERTEX.y + 0.5;
		VERTEX.y = y01 * appear;
	} else {
		appear = smoothstep(lock_t - 0.16, lock_t + 0.12, u_song_time);
		VERTEX.z *= appear;
		VERTEX.y -= (1.0 - appear) * 2.2;
	}
	if (appear <= 0.002 || fade <= 0.002) {
		VERTEX = vec3(0.0);
	}
	v_kind = kind;
	v_lock_u = smoothstep(3.15, 3.28, u_song_time);
	v_fade = fade;
	float dt_prot = u_song_time - 3.213;
	v_surge = exp(-(dt_prot * dt_prot) / 0.065);
}

void fragment() {
	vec3 cyan_col = vec3(0.22, 0.88, 0.95);
	vec3 gold_col = vec3(0.96, 0.82, 0.42);
	vec3 white_col = vec3(0.92, 0.99, 1.0);
	vec3 base_col = mix(cyan_col, gold_col, v_lock_u * (v_kind > 0.5 ? 0.55 : 0.25));
	float boost = 1.15 + u_beat_pulse * 0.35 + v_surge * 1.10;
	ALBEDO = mix(base_col, white_col, v_surge * 0.55) * boost * v_fade;
}
"""
	protectionGuardRailMaterial = ShaderMaterial.new()
	protectionGuardRailMaterial.shader = guardShader
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = false
	mm.use_custom_data = true
	mm.mesh = meshLibrary["box"] as Mesh
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_custom_data(i, customs[i])
	protectionGuardRailMM = MultiMeshInstance3D.new()
	protectionGuardRailMM.name = "ProtectionGuardRailMM"
	protectionGuardRailMM.multimesh = mm
	protectionGuardRailMM.material_override = protectionGuardRailMaterial
	protectionGuardRailMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	protectionGuardRailMM.custom_aabb = AABB(Vector3(-4000.0, -200.0, -4000.0), Vector3(8000.0, 400.0, 8000.0))
	protectionGuardRailMM.visible = false
	add_child(protectionGuardRailMM)
	drawBatchCount += 1

func buildPieceImpactRippleShader() -> ShaderMaterial:
	if pieceImpactRippleMaterial != null:
		return pieceImpactRippleMaterial
	var rippleShader: Shader = Shader.new()
	rippleShader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;

uniform float u_song_time = 0.0;

varying float v_age;
varying float v_layer;
varying float v_seed;

void vertex() {
	float impact_t = INSTANCE_CUSTOM.r;
	float dt = u_song_time - impact_t;
	if (dt < 0.0 || dt > 1.15) {
		VERTEX = vec3(0.0);
		v_age = 1.0;
	} else {
		v_age = clamp(dt / 1.15, 0.0, 1.0);
	}
	v_layer = INSTANCE_CUSTOM.a;
	v_seed = INSTANCE_CUSTOM.b;
}

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float r = length(p);
	if (r > 1.0 || v_age >= 0.995) {
		discard;
	}
	float ease_out = 1.0 - pow(1.0 - v_age, 3.0);
	float wave_r = mix(0.14, 0.96, ease_out);
	float ring_w = mix(0.11, 0.032, v_age);
	float main_ring = smoothstep(ring_w, 0.0, abs(r - wave_r));
	float inner_ring = smoothstep(ring_w * 0.7, 0.0, abs(r - wave_r * 0.64)) * 0.55;
	float cross_ticks = (smoothstep(0.032, 0.0, abs(p.x)) + smoothstep(0.032, 0.0, abs(p.y))) * step(wave_r * 0.45, r) * step(r, wave_r) * 0.35;
	float impact_flash = exp(-r * 4.5) * exp(-v_age * 7.2) * 0.95;
	float fade = (1.0 - v_age) * (1.0 - v_age);
	float fogAtten = 1.0 - smoothstep(48.0, 86.0, length(VERTEX));
	float intensity = (main_ring + inner_ring + cross_ticks + impact_flash) * fade * fogAtten;
	if (intensity < 0.015) {
		discard;
	}
	vec3 cyan_col = vec3(0.24, 0.90, 0.96);
	vec3 gold_col = vec3(0.96, 0.80, 0.42);
	vec3 col = mix(gold_col, cyan_col, clamp(v_age * 1.45 + v_layer * 0.35, 0.0, 1.0));
	ALBEDO = col * intensity * 1.35;
	ALPHA = clamp(intensity, 0.0, 1.0);
}
"""
	pieceImpactRippleMaterial = ShaderMaterial.new()
	pieceImpactRippleMaterial.shader = rippleShader
	return pieceImpactRippleMaterial

func registerPieceImpactRipples(impacts: Array[Dictionary]) -> void:
	if impacts.is_empty():
		return
	var quadMesh: PlaneMesh = PlaneMesh.new()
	quadMesh.size = Vector2(2.0, 2.0)
	var transforms: Array[Transform3D] = []
	var customs: Array[Color] = []
	for idx: int in range(impacts.size()):
		var item: Dictionary = impacts[idx]
		var pos: Vector3 = item.get("pos", Vector3.ZERO) as Vector3
		var impactTime: float = float(item.get("impactTime", 4.0))
		var maxRadius: float = float(item.get("radius", 3.6))
		var seedVal: float = float(idx) * 0.371
		for layer: int in range(2):
			var layerDelay: float = 0.0 if layer == 0 else 0.14
			var layerRad: float = maxRadius if layer == 0 else (maxRadius * 0.78)
			transforms.append(Transform3D(Basis.from_scale(Vector3(layerRad, 1.0, layerRad)), Vector3(pos.x, pos.y + 0.024 + float(layer) * 0.006, pos.z)))
			customs.append(Color(impactTime + layerDelay, layerRad, seedVal, float(layer)))
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = false
	mm.use_custom_data = true
	mm.mesh = quadMesh
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_custom_data(i, customs[i])
	if pieceImpactRippleMM == null or not is_instance_valid(pieceImpactRippleMM):
		pieceImpactRippleMM = MultiMeshInstance3D.new()
		pieceImpactRippleMM.name = "PieceImpactRippleMM"
		pieceImpactRippleMM.material_override = buildPieceImpactRippleShader()
		pieceImpactRippleMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pieceImpactRippleMM.custom_aabb = AABB(Vector3(-4000.0, -200.0, -4000.0), Vector3(8000.0, 400.0, 8000.0))
		pieceImpactRippleMM.visible = false
		add_child(pieceImpactRippleMM)
		drawBatchCount += 1
	pieceImpactRippleMM.multimesh = mm

func buildPieceImpactRippleMM() -> void:
	var fallbackImpacts: Array[Dictionary] = []
	var beatTimes: Array[float] = [4.05, 4.51, 4.97, 5.43, 5.90, 6.36, 6.82, 7.28]
	for idx: int in range(beatTimes.size()):
		var t: float = beatTimes[idx]
		var pt: Vector3 = pointAt(t)
		var frame: Basis = orthogonalFrameAt(t)
		var hw: float = routeWidthAt(t) * 0.5
		var side: float = -1.0 if idx % 2 == 0 else 1.0
		var stageY: float = deckTopAtTime(t) - 0.65
		var ripplePos: Vector3 = pt + frame.x * (side * (hw + 3.2))
		fallbackImpacts.append({
			"pos": Vector3(ripplePos.x, stageY, ripplePos.z),
			"impactTime": maxf(3.93, t - 0.95),
			"radius": 3.6 + float(idx % 3) * 0.45,
		})
	registerPieceImpactRipples(fallbackImpacts)

func buildEraseDebrisMM() -> void:
	if eraseDebrisMM != null and is_instance_valid(eraseDebrisMM):
		eraseDebrisMM.queue_free()
	var count: int = 64
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var customs: Array[Color] = []
	for i: int in range(count):
		var frac: float = float(i) / float(count - 1)
		var blockT: float = lerpf(118.25, 125.55, frac)
		var pt: Vector3 = pointAt(blockT)
		var frame: Basis = orthogonalFrameAt(blockT)
		var hw: float = routeWidthAt(blockT) * 0.5
		var deckY: float = deckTopAtTime(blockT)
		var h1: float = fposmod(float(i) * 0.6180339 + 0.13, 1.0)
		var h2: float = fposmod(float(i) * 0.3819660 + 0.41, 1.0)
		var h3: float = fposmod(float(i) * 0.7548776 + 0.27, 1.0)
		var sideSign: float = -1.0 if (i % 2 == 0) else 1.0
		var latOffset: float = sideSign * lerpf(0.28, hw * 0.92, h1)
		var basePos: Vector3 = Vector3(pt.x, deckY - 0.16, pt.z) + frame.x * latOffset
		var outVec: Vector3 = (frame.x * sideSign * lerpf(2.2, 5.2, h2)) - (frame.z * lerpf(0.6, 2.4, h3))
		var detachTime: float = blockT + 0.14 + h3 * 0.22
		var spinSpeed: float = lerpf(2.4, 6.4, h2) * sideSign
		var sizeX: float = lerpf(0.26, 0.56, h1)
		var sizeY: float = lerpf(0.14, 0.30, h2)
		var sizeZ: float = lerpf(0.28, 0.58, h3)
		transforms.append(Transform3D(Basis.IDENTITY, basePos))
		colors.append(Color(sizeX, sizeY, sizeZ, h1))
		customs.append(Color(detachTime, outVec.x, outVec.z, spinSpeed))

	var debrisShader: Shader = Shader.new()
	debrisShader.code = """
shader_type spatial;
render_mode cull_disabled;

uniform float u_song_time = 0.0;

varying float v_dt;
varying float v_seed;

void vertex() {
	float detach_t = INSTANCE_CUSTOM.r;
	float vx = INSTANCE_CUSTOM.g;
	float vz = INSTANCE_CUSTOM.b;
	float spin = INSTANCE_CUSTOM.a;
	float dt = u_song_time - detach_t;
	v_dt = dt;
	v_seed = COLOR.a;
	if (dt <= 0.0 || dt > 1.50) {
		VERTEX = vec3(0.0);
	} else {
		float pop_in = smoothstep(0.0, 0.05, dt);
		float fade_out = 1.0 - smoothstep(0.92, 1.50, dt);
		vec3 dims = COLOR.rgb * (pop_in * fade_out);
		vec3 p = VERTEX * dims;
		vec3 axis = normalize(vec3(vx + 0.31, 0.74, vz - 0.27));
		float ang = dt * spin;
		float ca = cos(ang);
		float sa = sin(ang);
		vec3 rot_p = p * ca + cross(axis, p) * sa + axis * dot(axis, p) * (1.0 - ca);
		vec3 rot_n = NORMAL * ca + cross(axis, NORMAL) * sa + axis * dot(axis, NORMAL) * (1.0 - ca);
		vec3 disp = vec3(vx * dt, 1.45 * dt - 7.2 * dt * dt, vz * dt);
		VERTEX = rot_p + disp;
		NORMAL = normalize(rot_n);
	}
}

void fragment() {
	if (v_dt <= 0.0 || v_dt > 1.50) {
		discard;
	}
	float glow = exp(-v_dt * 2.5);
	vec3 shard_col = mix(vec3(0.14, 0.18, 0.24), vec3(0.24, 0.29, 0.36), v_seed);
	vec3 crimson = vec3(0.94, 0.16, 0.25);
	ALBEDO = mix(shard_col, crimson, glow * 0.45);
	ROUGHNESS = 0.46;
	METALLIC = 0.25;
	EMISSION = crimson * (glow * 1.45 + 0.22);
}
"""
	eraseDebrisMaterial = ShaderMaterial.new()
	eraseDebrisMaterial.shader = debrisShader
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = meshLibrary["box"] as Mesh
	mm.instance_count = count
	for i: int in range(count):
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])
		mm.set_instance_custom_data(i, customs[i])
	eraseDebrisMM = MultiMeshInstance3D.new()
	eraseDebrisMM.name = "EraseDebrisMM"
	eraseDebrisMM.multimesh = mm
	eraseDebrisMM.material_override = eraseDebrisMaterial
	eraseDebrisMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eraseDebrisMM.custom_aabb = AABB(Vector3(-4000.0, -200.0, -4000.0), Vector3(8000.0, 400.0, 8000.0))
	eraseDebrisMM.visible = false
	add_child(eraseDebrisMM)
	drawBatchCount += 1

func irregularTurnAnchorStyle(turnTime: float) -> int:
	if turnTime >= 29.20 and turnTime <= 40.82:
		return 0 # P2 Blueprint Drafting Board
	if turnTime >= 74.60 and turnTime <= 84.35:
		return 1 # P3 Storybook Garden Flush Plaza
	if turnTime >= 88.70 and turnTime <= 99.25:
		return 2 # P4 Sundial Fan Stone
	if turnTime >= 109.20 and turnTime <= 117.95:
		return 3 # P5 Isolation Flush Plaza
	if turnTime >= 162.72 and turnTime < 169.72:
		return 4 # Ch.07A Void Bridge Fragments
	if turnTime >= 169.72 and turnTime <= 175.15:
		return 5 # P6 Astronomical Dial Flush Plaza
	return -1

func buildRouteTurnAnchorsMM() -> void:
	if routeTurnAnchorsMM != null and is_instance_valid(routeTurnAnchorsMM):
		routeTurnAnchorsMM.queue_free()
	turnAnchorCount = 0
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var customs: Array[Color] = []
	for index: int in range(1, route.size() - 1):
		var turnTime: float = routeTimes[index]
		var styleId: int = irregularTurnAnchorStyle(turnTime)
		if styleId < 0 or hasGap(turnTime):
			continue
		var corner: Vector3 = route[index]
		var deckY: float = deckTopAtTime(turnTime) + 0.016
		var inVec: Vector3 = corner - route[index - 1]
		inVec.y = 0.0
		if inVec.length_squared() < 0.0001:
			inVec = Vector3.RIGHT if (index - 1) % 2 == 0 else Vector3.BACK
		inVec = inVec.normalized()
		var outVec: Vector3 = route[index + 1] - corner
		outVec.y = 0.0
		if outVec.length_squared() < 0.0001:
			outVec = Vector3.RIGHT if index % 2 == 0 else Vector3.BACK
		outVec = outVec.normalized()
		var turnSign: float = 1.0 if inVec.cross(outVec).y >= 0.0 else -1.0
		var anchorBasis: Basis = Basis(Vector3.UP, atan2(outVec.x, outVec.z))
		var prevLen: float = Vector2(corner.x - route[index - 1].x, corner.z - route[index - 1].z).length()
		var nextLen: float = Vector2(route[index + 1].x - corner.x, route[index + 1].z - corner.z).length()
		var hw: float = routeWidthAt(turnTime) * 0.5
		var isFlushPlazaStyle: bool = styleId == 1 or styleId == 3 or styleId == 5
		# Bordered slabs (P2/P4/P7/Ch.07A): ~45% smaller minimalist corner mark; Flush plazas (P3/P5/P6): tasteful stepping tile
		var radius: float = clampf(minf(hw * 0.60, minf(prevLen, nextLen) * 0.36), 0.36, 0.64) if isFlushPlazaStyle else clampf(minf(hw * 0.44, minf(prevLen, nextLen) * 0.28), 0.28, 0.48)
		var brightFlag: float = 0.0
		var anchorColor: Color = CYAN
		match styleId:
			0:
				anchorColor = Color("5cc8eb") # P2 blueprint subtle cyan
				brightFlag = 0.0
			1:
				anchorColor = Color("b6616a") if (index % 2 == 0) else Color("4f897e") # P3 soft storybook dusty-rose / sage-teal
				brightFlag = 1.0
			2:
				anchorColor = Color("966e32") # P4 warm antique bronze
				brightFlag = 1.0
			3:
				anchorColor = Color("6b8098") # P5 restrained clinical slate
				brightFlag = 1.0
			4:
				anchorColor = Color("4672ad") # Ch.07A glacial slate-blue
				brightFlag = 1.0
			5:
				anchorColor = Color("a98540") # P6 antique brass astrolabe tile
				brightFlag = 1.0
			6:
				anchorColor = Color("e8789a") if (index % 2 == 0) else Color("e6bd88") # P7 restrained rose-gold / champagne
				brightFlag = 0.0
		transforms.append(Transform3D(anchorBasis * Basis.from_scale(Vector3(radius, 1.0, radius)), Vector3(corner.x, deckY, corner.z)))
		colors.append(anchorColor)
		customs.append(Color(turnTime, float(styleId), turnSign, brightFlag))

	if transforms.is_empty():
		return
	var anchorShader: Shader = Shader.new()
	anchorShader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform highp float u_song_time = 0.0;
uniform float u_beat_pulse = 0.0;

varying vec3 v_col;
varying float v_turn_t;
varying float v_style;
varying float v_turn_sign;
varying float v_bright;

float sdRoundedSquare(vec2 q, float half_size, float corner_r) {
	vec2 d = abs(q) - vec2(half_size);
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - corner_r;
}

void vertex() {
	v_col = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	v_turn_t = INSTANCE_CUSTOM.r;
	v_style = INSTANCE_CUSTOM.g;
	v_turn_sign = INSTANCE_CUSTOM.b;
	v_bright = INSTANCE_CUSTOM.a;
}

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	if (abs(p.x) > 0.99 || abs(p.y) > 0.99) {
		discard;
	}
	float dt_ahead = v_turn_t - u_song_time;
	bool is_p3_garden = abs(v_style - 1.0) < 0.25;
	bool is_p5_iso    = abs(v_style - 3.0) < 0.25;
	bool is_void_br   = abs(v_style - 4.0) < 0.25;
	bool is_p6_dial   = abs(v_style - 5.0) < 0.25;
	bool is_flush     = is_p3_garden || is_p5_iso || is_p6_dial;

	// Synchronize Ch.07A marks with void_reveal materialization; fade out cleanly behind tail
	float vis_ahead = is_void_br
		? smoothstep(1.60, 1.00, dt_ahead)
		: smoothstep(7.20, 4.80, dt_ahead);
	float vis_behind = 1.0 - smoothstep(1.65, 2.85, -dt_ahead);
	float post_settle = mix(1.0, 0.26, smoothstep(0.02, 0.48, -dt_ahead));
	float vis_env = vis_ahead * vis_behind;
	if (vis_env < 0.01) {
		discard;
	}

	// Smooth beat-approach & on-beat confirmation envelope (zero circular radar gizmos)
	float approach_u = smoothstep(0.95, 0.02, dt_ahead) * (1.0 - smoothstep(-0.02, 0.14, -dt_ahead));
	float hit_flash = exp(-pow(dt_ahead / 0.12, 2.0));
	float hit_age = clamp(-dt_ahead / 0.38, 0.0, 1.0);
	float hit_echo_env = step(0.0, -dt_ahead) * (1.0 - hit_age) * (1.0 - hit_age);

	vec3 base_col = v_col;
	float final_alpha = 0.0;
	vec3 out_col = base_col;

	if (is_flush) {
		// FlushObstaclePlaza (P3 / P5 / P6): warm rounded-diamond stepping-stone tile with delicate twin frame
		vec2 q = vec2(p.x + p.y, p.y - p.x) * 0.70710678;
		float sd_tile = sdRoundedSquare(q, 0.44, 0.11);
		float tile_fill = 1.0 - smoothstep(-0.025, 0.020, sd_tile);
		float outer_frame = 1.0 - smoothstep(0.016, 0.042, abs(sd_tile));
		float inner_frame = 1.0 - smoothstep(0.014, 0.036, abs(sd_tile + 0.12));
		float center_lozenge = 1.0 - smoothstep(0.075, 0.125, abs(p.x) + abs(p.y));
		float echo_ring = (1.0 - smoothstep(0.016, 0.042, abs(sd_tile - mix(0.0, 0.16, hit_age)))) * hit_echo_env;

		if (is_p5_iso) {
			// P5 Isolation: ultra-restrained clinical ceramic double hairline
			float iso_shift = smoothstep(112.4, 114.2, u_song_time);
			vec3 iso_crimson = vec3(0.56, 0.11, 0.16);
			vec3 frame_col = mix(base_col, iso_crimson, iso_shift * 0.72);
			float line_mask = max(outer_frame * 0.72, max(inner_frame * 0.45, center_lozenge * 0.55));
			float base_op = mix(0.30, 0.54, approach_u * 0.75 + hit_flash * 0.55);
			final_alpha = clamp((line_mask * post_settle + echo_ring * 0.45) * base_op + tile_fill * 0.05 * post_settle, 0.0, 0.62) * vis_env;
			out_col = mix(vec3(0.76, 0.80, 0.85), frame_col, clamp(line_mask + echo_ring, 0.0, 1.0));
		} else if (is_p3_garden) {
			// P3 Storybook Garden: warm pale-ivory stepping stone + dusty-rose / sage-teal twin hairline
			vec3 warm_stone = vec3(0.92, 0.88, 0.80);
			float line_mask = max(outer_frame * 0.84, max(inner_frame * 0.52, center_lozenge * 0.62));
			float fill_op = (0.20 + 0.14 * approach_u + 0.14 * hit_flash) * post_settle;
			float line_op = (0.50 + 0.24 * approach_u + 0.22 * hit_flash) * post_settle;
			final_alpha = clamp(max(tile_fill * fill_op, line_mask * line_op) + echo_ring * 0.45, 0.0, 0.82) * vis_env;
			out_col = mix(warm_stone, base_col, clamp(line_mask * 0.92 + echo_ring * 0.85, 0.0, 1.0));
			out_col = mix(out_col, vec3(0.98, 0.94, 0.88), hit_flash * 0.25);
		} else {
			// P6 Astronomical Dial: soft silver-ivory stepping tile + antique-brass outer & slate-blue inner frame
			float n4_shift = smoothstep(173.2, 173.9, v_turn_t);
			vec3 dial_ivory = vec3(0.92, 0.95, 0.98);
			vec3 inner_slate = mix(vec3(0.16, 0.30, 0.54), vec3(0.68, 0.10, 0.16), n4_shift);
			vec3 outer_brass = mix(base_col, vec3(0.68, 0.10, 0.16), n4_shift * 0.55);
			float line_mask = max(outer_frame * 0.86, max(inner_frame * 0.62, center_lozenge * 0.64));
			float fill_op = (0.22 + 0.14 * approach_u + 0.14 * hit_flash) * post_settle;
			float line_op = (0.52 + 0.24 * approach_u + 0.22 * hit_flash) * post_settle;
			final_alpha = clamp(max(tile_fill * fill_op, line_mask * line_op) + echo_ring * 0.48, 0.0, 0.84) * vis_env;
			vec3 trim_col = mix(outer_brass, inner_slate, clamp(inner_frame * 0.85 + center_lozenge * 0.90, 0.0, 1.0));
			out_col = mix(dial_ivory, trim_col, clamp(line_mask * 0.94 + echo_ring * 0.85, 0.0, 1.0));
		}
	} else {
		// AsymmetricSlabs (P2 / P4 / P7) & Ch.07A: ultra-minimalist tiny solid diamond + fine L-corner engrave
		// Zero outer circle, zero nested boxes; quiet idle opacity (0.30-0.42), gently illuminates on beat approach
		vec2 lp = vec2(p.x * (-v_turn_sign), p.y);
		float d_diamond = abs(p.x) + abs(p.y);
		float tiny_diamond = 1.0 - smoothstep(0.20, 0.27, d_diamond);
		// Fine L-shaped engraved corner bracket hugging the outer turn elbow (+lp.x, -lp.y)
		float l_leg_v = (1.0 - smoothstep(0.024, 0.058, abs(lp.x - 0.56))) * smoothstep(-0.60, -0.57, lp.y) * (1.0 - smoothstep(0.20, 0.28, lp.y));
		float l_leg_h = (1.0 - smoothstep(0.024, 0.058, abs(lp.y + 0.56))) * smoothstep(-0.28, -0.20, lp.x) * (1.0 - smoothstep(0.57, 0.60, lp.x));
		float l_bracket = max(l_leg_v, l_leg_h);
		float beat_echo = (1.0 - smoothstep(0.024, 0.060, abs(d_diamond - mix(0.28, 0.72, hit_age)))) * hit_echo_env;

		float shape = max(tiny_diamond, l_bracket * 0.86);
		float idle_op = (v_bright > 0.5) ? 0.38 : 0.36;
		float active_op = clamp(idle_op + approach_u * 0.34 + hit_flash * 0.32, 0.0, 0.82);
		final_alpha = clamp(shape * active_op * post_settle + beat_echo * 0.42, 0.0, 0.82) * vis_env;

		if (is_void_br) {
			vec3 void_crimson = vec3(0.76, 0.08, 0.14);
			out_col = mix(base_col, void_crimson, approach_u * 0.55 + hit_flash * 0.78);
		} else if (v_bright > 0.5) {
			// P4 carved antique bronze mark on pale limestone
			out_col = mix(base_col, vec3(0.78, 0.58, 0.26), approach_u * 0.28 + hit_flash * 0.45);
		} else {
			// P2 / P7 dark stages: stay richly chromatic at idle (zero blinding white ACES blowout!)
			float chroma_gain = 0.92 + approach_u * 0.36 + hit_flash * 0.52 + u_beat_pulse * 0.10;
			out_col = mix(base_col, vec3(0.95, 0.92, 0.88), hit_flash * 0.28) * chroma_gain;
		}
	}

	if (final_alpha < 0.015) {
		discard;
	}
	ALBEDO = out_col;
	ALPHA = final_alpha;
}
"""
	routeTurnAnchorsMaterial = ShaderMaterial.new()
	routeTurnAnchorsMaterial.shader = anchorShader
	var quadMesh: PlaneMesh = PlaneMesh.new()
	quadMesh.size = Vector2(2.0, 2.0)
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quadMesh
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])
		mm.set_instance_custom_data(i, customs[i])
	routeTurnAnchorsMM = MultiMeshInstance3D.new()
	routeTurnAnchorsMM.name = "MVRouteTurnAnchors"
	routeTurnAnchorsMM.multimesh = mm
	routeTurnAnchorsMM.material_override = routeTurnAnchorsMaterial
	routeTurnAnchorsMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	routeTurnAnchorsMM.custom_aabb = AABB(Vector3(-4000.0, -200.0, -4000.0), Vector3(8000.0, 400.0, 8000.0))
	routeTurnAnchorsMM.visible = false
	add_child(routeTurnAnchorsMM)
	turnAnchorCount = transforms.size()
	drawBatchCount += 1

func createCrystalShardMesh() -> ArrayMesh:
	# Sleek oblique beveled crystal shard (8 flat-shaded facets, 24 vertices)
	var topTip: Vector3 = Vector3(0.08, 0.52, 0.24)
	var botTip: Vector3 = Vector3(-0.08, -0.52, -0.24)
	var ring: Array[Vector3] = [
		Vector3(0.46, 0.06, -0.14),
		Vector3(0.14, 0.14, 0.52),
		Vector3(-0.46, -0.06, 0.14),
		Vector3(-0.14, -0.14, -0.52),
	]
	var builder: SurfaceTool = SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(4):
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		var nTop: Vector3 = (b - topTip).cross(a - topTip).normalized()
		for vTop: Vector3 in [topTip, a, b]:
			builder.set_normal(nTop)
			builder.add_vertex(vTop)
		var nBot: Vector3 = (a - botTip).cross(b - botTip).normalized()
		for vBot: Vector3 in [botTip, b, a]:
			builder.set_normal(nBot)
			builder.add_vertex(vBot)
	return builder.commit()

func buildExecStage3ShardsMM() -> void:
	if execStage3ShardsMM != null and is_instance_valid(execStage3ShardsMM):
		execStage3ShardsMM.queue_free()
	execStage3ShardCount = 0
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var customs: Array[Color] = []
	var sampleT: float = 155.28
	var idxSeed: int = 0
	var spineAcross: Vector3 = Vector3(-0.70710678, 0.0, 0.70710678)
	var spineAlong: Vector3 = Vector3(0.70710678, 0.0, 0.70710678)
	while sampleT <= 158.92:
		if hasGap(sampleT) or hasGap(sampleT - 0.04) or hasGap(sampleT + 0.04):
			sampleT += 0.145
			continue
		var center: Vector3 = pointAt(sampleT)
		var frame: Basis = orthogonalFrameAt(sampleT)
		var deckY: float = deckTopAtTime(sampleT)
		for side: float in [-1.0, 1.0]:
			for tier: int in range(2):
				idxSeed += 1
				var h1: float = fposmod(float(idxSeed) * 0.6180339 + 0.17, 1.0)
				var h2: float = fposmod(float(idxSeed) * 0.3819660 + 0.43, 1.0)
				var h3: float = fposmod(float(idxSeed) * 0.7548776 + 0.29, 1.0)
				var latDist: float = lerpf(2.22, 2.88, h1) if tier == 0 else lerpf(2.90, 3.58, h1)
				var longJitter: float = lerpf(-0.48, 0.48, h2)
				# Keep shards flanking slightly below-to-flush with island deck so 360deg sightline stays unobstructed
				var yOff: float = lerpf(-0.62, 0.14, h3)
				var shardPos: Vector3 = Vector3(center.x, deckY + yOff, center.z) + spineAcross * (side * latDist) + spineAlong * longJitter
				if routeClearanceNear(shardPos, sampleT, 3.6) < 2.12:
					# Push outward along spineAcross to stay strictly outside safe corridor while remaining <= 3.60m
					shardPos = Vector3(center.x, deckY + yOff, center.z) + spineAcross * (side * 3.45) + spineAlong * longJitter
					if routeClearanceNear(shardPos, sampleT, 3.6) < 2.12:
						continue
				var sx: float = lerpf(0.18, 0.44, h1)
				var sy: float = lerpf(0.24, 0.64, h2)
				var sz: float = lerpf(0.22, 0.56, h3)
				var bobPhase: float = h2 * TAU
				var spinRate: float = lerpf(0.45, 1.35, h1) * side
				var toneSeed: float = h3
				var initTilt: Basis = frame * Basis(Vector3.UP, h1 * TAU) * Basis(Vector3.RIGHT, lerpf(-0.65, 0.65, h2))
				transforms.append(Transform3D(initTilt, shardPos))
				colors.append(Color(sx, sy, sz, toneSeed))
				customs.append(Color(sampleT, bobPhase, spinRate, side))
		sampleT += 0.145

	if transforms.is_empty():
		return
	var shardShader: Shader = Shader.new()
	shardShader.code = """
shader_type spatial;
render_mode cull_disabled;

uniform highp float u_song_time = 0.0;
uniform float u_beat_pulse = 0.0;
uniform float u_half_bar_pulse = 0.0;

varying float v_tone;
varying float v_env;
varying float v_near;

void vertex() {
	float sample_t = INSTANCE_CUSTOM.r;
	float bob_phase = INSTANCE_CUSTOM.g;
	float spin_rate = INSTANCE_CUSTOM.b;
	float appear = smoothstep(153.85, 155.10, u_song_time) * (1.0 - smoothstep(158.88, 159.14, u_song_time));
	v_tone = COLOR.a;
	v_env = appear;
	v_near = exp(-abs(sample_t - u_song_time) * 0.48);
	if (appear <= 0.002) {
		VERTEX = vec3(0.0);
	} else {
		float beat_lift = u_beat_pulse * 0.18 + u_half_bar_pulse * 0.12;
		vec3 dims = COLOR.rgb * appear * (0.94 + u_beat_pulse * 0.14);
		vec3 p = VERTEX * dims;
		float ang = u_song_time * spin_rate + bob_phase;
		float ca = cos(ang);
		float sa = sin(ang);
		vec3 rot_p = vec3(p.x * ca - p.z * sa, p.y, p.x * sa + p.z * ca);
		vec3 rot_n = vec3(NORMAL.x * ca - NORMAL.z * sa, NORMAL.y, NORMAL.x * sa + NORMAL.z * ca);
		float bob_y = sin(u_song_time * 2.55 + bob_phase) * 0.22 + beat_lift;
		VERTEX = rot_p + vec3(0.0, bob_y, 0.0);
		NORMAL = normalize(rot_n);
	}
}

void fragment() {
	if (v_env <= 0.002) {
		discard;
	}
	vec3 obsidian = vec3(0.032, 0.036, 0.058);
	vec3 crimson  = vec3(0.98, 0.10, 0.24);
	vec3 elec_cyan = vec3(0.10, 0.90, 1.00);
	float pulse = 0.72 + 0.58 * u_beat_pulse + 0.35 * u_half_bar_pulse;
	float edge_fresnel = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	if (v_tone < 0.46) {
		// Dark beveled obsidian crystal with razor crimson/cyan edge sheen
		ALBEDO = obsidian;
		ROUGHNESS = 0.22;
		METALLIC = 0.65;
		EMISSION = mix(crimson, elec_cyan, 0.32) * (0.14 + edge_fresnel * 1.10) * pulse * v_env;
	} else if (v_tone < 0.84) {
		// Luminous neon-crimson floating shard
		ALBEDO = mix(obsidian, crimson, 0.72);
		ROUGHNESS = 0.18;
		METALLIC = 0.45;
		EMISSION = crimson * (0.85 + edge_fresnel * 0.95 + v_near * 0.55) * pulse * v_env;
	} else {
		// Electric-cyan crystalline accent splinter
		ALBEDO = mix(obsidian, elec_cyan, 0.65);
		ROUGHNESS = 0.16;
		METALLIC = 0.50;
		EMISSION = elec_cyan * (0.78 + edge_fresnel * 0.85 + v_near * 0.45) * pulse * v_env;
	}
}
"""
	execStage3ShardsMaterial = ShaderMaterial.new()
	execStage3ShardsMaterial.shader = shardShader
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = createCrystalShardMesh()
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])
		mm.set_instance_custom_data(i, customs[i])
	execStage3ShardsMM = MultiMeshInstance3D.new()
	execStage3ShardsMM.name = "MVExecStage3Shards"
	execStage3ShardsMM.multimesh = mm
	execStage3ShardsMM.material_override = execStage3ShardsMaterial
	execStage3ShardsMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	execStage3ShardsMM.custom_aabb = AABB(Vector3(-4000.0, -200.0, -4000.0), Vector3(8000.0, 400.0, 8000.0))
	execStage3ShardsMM.visible = false
	add_child(execStage3ShardsMM)
	execStage3ShardCount = transforms.size()
	drawBatchCount += 1

func isTurnAnchorsActiveWindow(songTime: float) -> bool:
	return (
		(songTime >= 24.50 and songTime <= 44.00)
		or (songTime >= 70.50 and songTime <= 101.40)
		or (songTime >= 105.50 and songTime <= 121.00)
		or (songTime >= 162.50 and songTime <= 178.20)
		or (songTime >= 181.20 and songTime <= 196.40)
	)

func buildRoadPerformMultiMeshes() -> void:
	buildProtectionGuardRailMM()
	buildPieceImpactRippleMM()
	buildEraseDebrisMM()

func updateRoadPerformMultiMeshes(songTime: float, beatPulse: float = 0.0, halfBarPulse: float = 0.0) -> void:
	# Strictly mutually-exclusive visibility windows -> peak concurrent DC stays minimal
	var showGuard: bool = songTime >= 0.0 and songTime <= 3.90
	var showRipple: bool = songTime > 3.90 and songTime <= 8.20
	var showDebris: bool = songTime >= 118.0 and songTime <= 126.8
	if protectionGuardRailMM != null and is_instance_valid(protectionGuardRailMM):
		if protectionGuardRailMM.visible != showGuard:
			protectionGuardRailMM.visible = showGuard
		if protectionGuardRailMaterial != null:
			protectionGuardRailMaterial.set_shader_parameter(&"u_song_time", songTime)
			protectionGuardRailMaterial.set_shader_parameter(&"u_beat_pulse", beatPulse)
	if pieceImpactRippleMM != null and is_instance_valid(pieceImpactRippleMM):
		if pieceImpactRippleMM.visible != showRipple:
			pieceImpactRippleMM.visible = showRipple
		if pieceImpactRippleMaterial != null:
			pieceImpactRippleMaterial.set_shader_parameter(&"u_song_time", songTime)
	if eraseDebrisMM != null and is_instance_valid(eraseDebrisMM):
		if eraseDebrisMM.visible != showDebris:
			eraseDebrisMM.visible = showDebris
		if eraseDebrisMaterial != null:
			eraseDebrisMaterial.set_shader_parameter(&"u_song_time", songTime)
	var _unusedHalfBar: float = halfBarPulse

func dropChutePalette(evId: String) -> Dictionary:
	match evId:
		"E01":
			return {"rail": Color("2d5266"), "flow": Color("58f2e4"), "bright": 0.0}
		"E03":
			return {"rail": Color("3a5e88"), "flow": Color("ffcf68"), "bright": 0.0}
		"E04A":
			return {"rail": Color("6b5c78"), "flow": Color("f4bd62"), "bright": 0.25}
		"E04B", "E04C":
			return {"rail": Color("e9dfd0"), "flow": Color("2a9d8f"), "bright": 1.0}
		"E05":
			return {"rail": Color("1f2240"), "flow": Color("b6a8ff"), "bright": 0.0}
		"E13":
			return {"rail": Color("3d2c54"), "flow": Color("e67346"), "bright": 0.25}
		_:
			return {"rail": Color("34546b"), "flow": Color("58f2e4"), "bright": 0.0}

func pointClearsGameplayBarriers(pos: Vector3, margin: float = 0.26) -> bool:
	var parentNode: Node = get_parent()
	if parentNode == null:
		return true
	var gameplay: Variant = parentNode.get("mvGameplay")
	if gameplay == null or not is_instance_valid(gameplay):
		return true
	var barriersVar: Variant = gameplay.get("barriers")
	if not (barriersVar is Array):
		return true
	for bVar: Variant in barriersVar as Array:
		if not (bVar is StaticBody3D):
			continue
		var body: StaticBody3D = bVar as StaticBody3D
		if not is_instance_valid(body):
			continue
		var inv: Transform3D = body.global_transform.affine_inverse()
		var localP: Vector3 = inv * pos
		for child: Node in body.get_children():
			if child is CollisionShape3D:
				var col: CollisionShape3D = child as CollisionShape3D
				if col.shape is BoxShape3D:
					var half: Vector3 = (col.shape as BoxShape3D).size * 0.5 + Vector3(margin, margin, margin)
					var rel: Vector3 = localP - col.position
					if absf(rel.x) <= half.x and absf(rel.y) <= half.y and absf(rel.z) <= half.z:
						return false
	return true

func buildDropChuteGuides() -> void:
	for existingNode: MultiMeshInstance3D in [dropChuteRailsMM, dropChuteFlowMM, dropForwardGuidesMM]:
		if existingNode != null and is_instance_valid(existingNode):
			existingNode.queue_free()
	dropChuteRailsMM = null
	dropChuteFlowMM = null
	dropForwardGuidesMM = null
	dropGuideWindows.clear()
	dropChuteCount = 0

	var parentNode: Node = get_parent()
	if parentNode == null or not parentNode.has_method("getAirborneEvents"):
		return
	var rawEvents: Variant = parentNode.call("getAirborneEvents")
	if not (rawEvents is Array):
		return

	var railTransforms: Array[Transform3D] = []
	var railColors: Array[Color] = []
	var railCustoms: Array[Color] = []

	var flowTransforms: Array[Transform3D] = []
	var flowColors: Array[Color] = []
	var flowCustoms: Array[Color] = []

	var chevronTransforms: Array[Transform3D] = []
	var chevronColors: Array[Color] = []
	var chevronCustoms: Array[Color] = []

	var alongDir: Vector3 = Vector3(0.70710678, 0.0, 0.70710678)
	var minSafeClearance: float = 1.36
	var railLatOffset: float = 1.48

	for evVar: Variant in rawEvents as Array:
		if not (evVar is Dictionary):
			continue
		var ev: Dictionary = evVar as Dictionary
		if str(ev.get("kind", "")) != "drop":
			continue
		var evId: String = str(ev.get("id", ""))
		var evStart: float = float(ev.get("start", 0.0))
		var gapStart: float = float(ev.get("gapStart", evStart + 0.02))
		var evEnd: float = float(ev.get("end", evStart + 0.8))
		dropGuideWindows.append(Vector2(evStart - 3.6, evEnd + 2.4))

		var segIdx: int = clampi(routeTimes.bsearch(gapStart, false) - 1, 0, route.size() - 2)
		var prevTurnT: float = routeTimes[segIdx]
		var approachSec: float = maxf(0.05, gapStart - prevTurnT)
		var approachLenM: float = approachSec * 14.0
		var lipPos: Vector3 = pointAt(gapStart)
		var deckY: float = deckTopAtTime(maxf(0.0, gapStart - 0.04))
		var fwd: Vector3 = route[segIdx + 1] - route[segIdx]
		fwd.y = 0.0
		if fwd.length_squared() < 0.0001:
			fwd = Vector3.RIGHT if segIdx % 2 == 0 else Vector3.BACK
		fwd = fwd.normalized()
		var segBasis: Basis = Basis(Vector3.UP, atan2(fwd.x, fwd.z))
		var pal: Dictionary = dropChutePalette(evId)
		var railCol: Color = pal["rail"] as Color
		var flowCol: Color = pal["flow"] as Color
		var brightFlag: float = float(pal["bright"])
		var dropFlag: float = 1.0 if evId == "E03" else 0.0

		# 1. Bilateral architectural chute guardrails strictly outside +-1.25m player channel (inner face >= 1.39m)
		# Skip protruding chute rails on E05 and on compressed drop lips (<= 4.2m wide) so only crisp flush forward chevrons guide the narrow chute.
		var maxBackM: float = minf(approachLenM + 0.35, 0.42 * 14.0)
		var lipWidthM: float = 999.0
		var gameplayObj: Variant = parentNode.get("mvGameplay")
		if gameplayObj != null and is_instance_valid(gameplayObj) and gameplayObj.has_method("valueAt"):
			var roadSpans: Variant = gameplayObj.get("spans")
			if roadSpans is PackedFloat64Array and not (roadSpans as PackedFloat64Array).is_empty():
				lipWidthM = float(gameplayObj.call("valueAt", roadSpans, maxf(0.0, gapStart - 0.01))) * 2.0
		var railSides: Array[float] = []
		if evId != "E05" and lipWidthM > 4.2:
			railSides.append(-1.0)
			railSides.append(1.0)
		for sideSign: float in railSides:
			var sEnd: float = (-0.14 - sideSign * railLatOffset * segBasis.x.dot(alongDir)) / maxf(fwd.dot(alongDir), 0.1)
			var sStart: float = maxf(-maxBackM, sEnd - minf(5.0, maxf(1.85, approachLenM)))
			if sEnd - sStart < 0.45:
				continue
			var validPoints: Array[Vector3] = []
			var validS: Array[float] = []
			var sampleCount: int = maxi(4, ceili((sEnd - sStart) / 0.24))
			for k: int in range(sampleCount + 1):
				var frac: float = float(k) / float(sampleCount)
				var sDist: float = lerpf(sStart, sEnd, frac)
				var samplePos: Vector3 = Vector3(lipPos.x, deckY, lipPos.z) + fwd * sDist + segBasis.x * (sideSign * railLatOffset)
				if (samplePos - lipPos).dot(alongDir) > -0.10:
					continue
				var approxT: float = clampf(gapStart + sDist / 14.0, 0.0, songDuration)
				if routeClearanceNear(samplePos, approxT, 3.2) < minSafeClearance:
					continue
				var surf: Dictionary = surfaceAt(samplePos)
				if surf.is_empty() or absf(float(surf["position"].y) - deckY) > 0.25:
					continue
				if not pointClearsGameplayBarriers(Vector3(samplePos.x, deckY + 0.18, samplePos.z), 0.32):
					continue
				validPoints.append(samplePos)
				validS.append(sDist)

			# Pick longest contiguous run nearest the cliff lip
			var runStartIdx: int = -1
			var runEndIdx: int = -1
			var curStart: int = 0
			for vi: int in range(validPoints.size()):
				var broken: bool = vi > 0 and (validS[vi] - validS[vi - 1]) > 0.55
				if broken:
					curStart = vi
				if vi - curStart >= 1:
					if runStartIdx < 0 or validS[vi] >= validS[runEndIdx]:
						runStartIdx = curStart
						runEndIdx = vi
			if runStartIdx >= 0 and runEndIdx > runStartIdx:
				var pA: Vector3 = validPoints[runStartIdx]
				var pB: Vector3 = validPoints[runEndIdx]
				var runLen: float = Vector2(pB.x - pA.x, pB.z - pA.z).length()
				if runLen >= 0.55:
					var midPos: Vector3 = (pA + pB) * 0.5
					var railH: float = 0.25
					var railW: float = 0.165
					railTransforms.append(Transform3D(segBasis * Basis.from_scale(Vector3(railW, railH, runLen)), Vector3(midPos.x, deckY + railH * 0.5, midPos.z)))
					railColors.append(railCol)
					railCustoms.append(Color(evStart, 0.0, brightFlag, dropFlag))

					# Luminous top forward-flow rail cap
					flowTransforms.append(Transform3D(segBasis * Basis.from_scale(Vector3(0.125, 0.052, runLen + 0.02)), Vector3(midPos.x, deckY + railH + 0.024, midPos.z)))
					flowColors.append(flowCol)
					flowCustoms.append(Color(evStart, runLen, brightFlag, dropFlag))

					# Forward-raked (+22 deg toward +fwd) architectural directional ribs
					var finCount: int = maxi(2, mini(6, int(floor(runLen / 0.85)) + 1))
					var finBasis: Basis = segBasis * Basis(Vector3.RIGHT, deg_to_rad(22.0))
					for fi: int in range(finCount):
						var fu: float = float(fi) / float(maxi(1, finCount - 1))
						var finPos: Vector3 = pA.lerp(pB, fu)
						var finH: float = lerpf(0.27, 0.33, fu)
						railTransforms.append(Transform3D(finBasis * Basis.from_scale(Vector3(0.20, finH, 0.072)), Vector3(finPos.x, deckY + finH * 0.48, finPos.z)))
						railColors.append(railCol.lightened(0.06))
						railCustoms.append(Color(evStart, fu, brightFlag, dropFlag))
					dropChuteCount += 1

		# 2. Crisp flush forward runway chevrons pointing cleanly off the cliff lip (+fwd)
		var chevLiftY: float = 0.009
		var chevMaxBack: float = minf(maxf(0.85, approachLenM - 0.52), 4.60)
		var chevMinBack: float = 0.48
		var chevCount: int = 2 if approachLenM < 2.8 else (3 if approachLenM < 4.6 else 4)
		for ci: int in range(chevCount):
			var cu: float = float(ci) / float(maxi(1, chevCount - 1)) if chevCount > 1 else 1.0
			var distBack: float = lerpf(chevMaxBack, chevMinBack, cu)
			var chevPos: Vector3 = Vector3(lipPos.x, deckY + chevLiftY, lipPos.z) - fwd * distBack
			if (chevPos - lipPos).dot(alongDir) > -0.22:
				continue
			var chevSurf: Dictionary = surfaceAt(chevPos)
			if chevSurf.is_empty() or absf(float(chevSurf["position"].y) - deckY) > 0.25:
				continue
			var chevW: float = lerpf(1.24, 1.04, cu)
			var chevL: float = 0.94
			chevronTransforms.append(Transform3D(segBasis * Basis.from_scale(Vector3(chevW, 1.0, chevL)), chevPos))
			chevronColors.append(flowCol)
			chevronCustoms.append(Color(evStart, cu, brightFlag, dropFlag))

		# Downward-pitched cliff exit flow chevron gently bridging upper chute to lower landing platform
		var exitPitchBasis: Basis = segBasis * Basis(Vector3.RIGHT, deg_to_rad(28.0))
		var exitPos: Vector3 = Vector3(lipPos.x, deckY - 0.163, lipPos.z) + fwd * 0.28
		chevronTransforms.append(Transform3D(exitPitchBasis * Basis.from_scale(Vector3(0.96, 1.0, 0.72)), exitPos))
		chevronColors.append(flowCol)
		chevronCustoms.append(Color(evStart, 1.15, brightFlag, dropFlag))

	if not railTransforms.is_empty():
		var railShader: Shader = Shader.new()
		railShader.code = """
shader_type spatial;
render_mode cull_back;

uniform float u_e03_drop_offset = 0.0;

varying vec3 v_col;
varying float v_bright;

void vertex() {
	if (INSTANCE_CUSTOM.a > 0.5 && abs(u_e03_drop_offset) > 0.0001) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		wp.y += u_e03_drop_offset;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	}
	v_col = COLOR.rgb;
	v_bright = INSTANCE_CUSTOM.b;
}

void fragment() {
	float top_sheen = smoothstep(0.45, 0.95, NORMAL.y);
	ALBEDO = v_col * (0.94 + 0.14 * top_sheen);
	ROUGHNESS = mix(0.42, 0.56, v_bright);
	METALLIC = mix(0.20, 0.06, v_bright);
	EMISSION = v_col * mix(0.18, 0.04, v_bright);
}
"""
		dropChuteRailsMaterial = ShaderMaterial.new()
		dropChuteRailsMaterial.shader = railShader
		var mmRails: MultiMesh = MultiMesh.new()
		mmRails.transform_format = MultiMesh.TRANSFORM_3D
		mmRails.use_colors = true
		mmRails.use_custom_data = true
		mmRails.mesh = meshLibrary["box"] as Mesh
		mmRails.instance_count = railTransforms.size()
		for i: int in range(railTransforms.size()):
			mmRails.set_instance_transform(i, railTransforms[i])
			mmRails.set_instance_color(i, railColors[i])
			mmRails.set_instance_custom_data(i, railCustoms[i])
		dropChuteRailsMM = MultiMeshInstance3D.new()
		dropChuteRailsMM.name = "MVDropChuteRailsMM"
		dropChuteRailsMM.multimesh = mmRails
		dropChuteRailsMM.material_override = dropChuteRailsMaterial
		dropChuteRailsMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dropChuteRailsMM.custom_aabb = AABB(Vector3(-4000.0, -200.0, -4000.0), Vector3(8000.0, 400.0, 8000.0))
		dropChuteRailsMM.visible = false
		add_child(dropChuteRailsMM)
		drawBatchCount += 1

	if not flowTransforms.is_empty():
		var flowShader: Shader = Shader.new()
		flowShader.code = """
shader_type spatial;
render_mode unshaded, cull_back;

uniform highp float u_song_time = 0.0;
uniform float u_beat_pulse = 0.0;
uniform float u_e03_drop_offset = 0.0;

varying vec3 v_col;
varying float v_along;
varying float v_bright;
varying float v_ev_start;

void vertex() {
	v_along = (VERTEX.z + 0.5) * max(INSTANCE_CUSTOM.g, 0.5);
	if (INSTANCE_CUSTOM.a > 0.5 && abs(u_e03_drop_offset) > 0.0001) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		wp.y += u_e03_drop_offset;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	}
	v_col = COLOR.rgb;
	v_ev_start = INSTANCE_CUSTOM.r;
	v_bright = INSTANCE_CUSTOM.b;
}

void fragment() {
	float dt = v_ev_start - u_song_time;
	float approach = smoothstep(2.6, 0.25, dt) * (1.0 - smoothstep(0.15, 0.95, -dt));
	float pulse_pos = fract(v_along * 0.65 - u_song_time * 2.85);
	float streak = smoothstep(0.45, 0.92, pulse_pos) * (1.0 - smoothstep(0.92, 1.0, pulse_pos));
	vec3 dark_col = mix(v_col, vec3(0.96, 0.99, 1.0), streak * 0.42) * (0.85 + 0.35 * approach + u_beat_pulse * 0.12);
	vec3 paper_col = mix(v_col * 0.82, mix(v_col, vec3(0.92, 0.98, 0.96), 0.35), streak * 0.55 + approach * 0.30);
	ALBEDO = mix(dark_col, paper_col, v_bright);
}
"""
		dropChuteFlowMaterial = ShaderMaterial.new()
		dropChuteFlowMaterial.shader = flowShader
		var mmFlow: MultiMesh = MultiMesh.new()
		mmFlow.transform_format = MultiMesh.TRANSFORM_3D
		mmFlow.use_colors = true
		mmFlow.use_custom_data = true
		mmFlow.mesh = meshLibrary["box"] as Mesh
		mmFlow.instance_count = flowTransforms.size()
		for i: int in range(flowTransforms.size()):
			mmFlow.set_instance_transform(i, flowTransforms[i])
			mmFlow.set_instance_color(i, flowColors[i])
			mmFlow.set_instance_custom_data(i, flowCustoms[i])
		dropChuteFlowMM = MultiMeshInstance3D.new()
		dropChuteFlowMM.name = "MVDropChuteFlowMM"
		dropChuteFlowMM.multimesh = mmFlow
		dropChuteFlowMM.material_override = dropChuteFlowMaterial
		dropChuteFlowMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dropChuteFlowMM.custom_aabb = AABB(Vector3(-4000.0, -200.0, -4000.0), Vector3(8000.0, 400.0, 8000.0))
		dropChuteFlowMM.visible = false
		add_child(dropChuteFlowMM)
		drawBatchCount += 1

	if not chevronTransforms.is_empty():
		var chevShader: Shader = Shader.new()
		chevShader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform highp float u_song_time = 0.0;
uniform float u_beat_pulse = 0.0;
uniform float u_e03_drop_offset = 0.0;

varying vec3 v_col;
varying float v_ev_start;
varying float v_prog;
varying float v_bright;

void vertex() {
	if (INSTANCE_CUSTOM.a > 0.5 && abs(u_e03_drop_offset) > 0.0001) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		wp.y += u_e03_drop_offset;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	}
	v_col = COLOR.rgb;
	v_ev_start = INSTANCE_CUSTOM.r;
	v_prog = INSTANCE_CUSTOM.g;
	v_bright = INSTANCE_CUSTOM.b;
}

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float dt = v_ev_start - u_song_time;
	float vis_ahead = smoothstep(3.1, 1.6, dt);
	float vis_after = 1.0 - smoothstep(0.08, 0.55, -dt);
	float vis_env = vis_ahead * vis_after;
	if (vis_env < 0.01) {
		discard;
	}
	// Acute ~60-deg forward arrow chevrons (tip toward +p.y == +fwd, unmistakable under 45-deg isometric camera)
	float ax = abs(p.x);
	float main_y = 0.70 - ax * 1.52;
	float sub_y = 0.14 - ax * 1.52;
	float main_mask = (1.0 - smoothstep(0.68, 0.82, ax)) * smoothstep(-0.75, -0.58, p.y);
	float sub_mask = (1.0 - smoothstep(0.52, 0.66, ax)) * smoothstep(-0.92, -0.75, p.y);
	float main_bar = (1.0 - smoothstep(0.085, 0.165, abs(p.y - main_y))) * main_mask;
	float sub_bar = (1.0 - smoothstep(0.068, 0.140, abs(p.y - sub_y))) * sub_mask * 0.68;
	float stem = (1.0 - smoothstep(0.055, 0.110, ax)) * smoothstep(-0.72, -0.52, p.y) * (1.0 - smoothstep(0.45, 0.66, p.y)) * 0.45;
	float shape = max(main_bar, max(sub_bar, stem));
	if (shape < 0.02) {
		discard;
	}
	float wave = 0.5 + 0.5 * sin(v_prog * 4.2 - u_song_time * 9.5);
	float urgency = smoothstep(1.35, 0.10, dt);
	float alpha_base = mix(0.48, 0.82, urgency * 0.65 + wave * 0.35);
	float alpha_val = clamp(shape * alpha_base * vis_env, 0.0, 0.86);
	vec3 dark_col = mix(v_col, vec3(0.95, 0.98, 1.0), wave * 0.25) * (1.04 + urgency * 0.28 + u_beat_pulse * 0.10);
	vec3 paper_col = mix(v_col * 0.68, v_col * 0.96, wave * 0.55 + urgency * 0.35);
	ALBEDO = mix(dark_col, paper_col, v_bright);
	ALPHA = alpha_val;
}
"""
		dropForwardGuidesMaterial = ShaderMaterial.new()
		dropForwardGuidesMaterial.shader = chevShader
		var planeMesh: PlaneMesh = PlaneMesh.new()
		planeMesh.size = Vector2(1.0, 1.0)
		var mmChev: MultiMesh = MultiMesh.new()
		mmChev.transform_format = MultiMesh.TRANSFORM_3D
		mmChev.use_colors = true
		mmChev.use_custom_data = true
		mmChev.mesh = planeMesh
		mmChev.instance_count = chevronTransforms.size()
		for i: int in range(chevronTransforms.size()):
			mmChev.set_instance_transform(i, chevronTransforms[i])
			mmChev.set_instance_color(i, chevronColors[i])
			mmChev.set_instance_custom_data(i, chevronCustoms[i])
		dropForwardGuidesMM = MultiMeshInstance3D.new()
		dropForwardGuidesMM.name = "MVDropForwardGuidesMM"
		dropForwardGuidesMM.multimesh = mmChev
		dropForwardGuidesMM.material_override = dropForwardGuidesMaterial
		dropForwardGuidesMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dropForwardGuidesMM.custom_aabb = AABB(Vector3(-4000.0, -200.0, -4000.0), Vector3(8000.0, 400.0, 8000.0))
		dropForwardGuidesMM.visible = false
		add_child(dropForwardGuidesMM)
		drawBatchCount += 1

func updateDropChuteGuides(time: float, beatPulse: float) -> void:
	var anyVisible: bool = false
	for win: Vector2 in dropGuideWindows:
		if time >= win.x and time <= win.y:
			anyVisible = true
			break
	if dropChuteRailsMM != null and is_instance_valid(dropChuteRailsMM):
		if dropChuteRailsMM.visible != anyVisible:
			dropChuteRailsMM.visible = anyVisible
		if anyVisible and dropChuteRailsMaterial != null:
			dropChuteRailsMaterial.set_shader_parameter(&"u_e03_drop_offset", dropDeckOffsetY)
	if dropChuteFlowMM != null and is_instance_valid(dropChuteFlowMM):
		if dropChuteFlowMM.visible != anyVisible:
			dropChuteFlowMM.visible = anyVisible
		if anyVisible and dropChuteFlowMaterial != null:
			dropChuteFlowMaterial.set_shader_parameter(&"u_song_time", time)
			dropChuteFlowMaterial.set_shader_parameter(&"u_beat_pulse", beatPulse)
			dropChuteFlowMaterial.set_shader_parameter(&"u_e03_drop_offset", dropDeckOffsetY)
	if dropForwardGuidesMM != null and is_instance_valid(dropForwardGuidesMM):
		if dropForwardGuidesMM.visible != anyVisible:
			dropForwardGuidesMM.visible = anyVisible
		if anyVisible and dropForwardGuidesMaterial != null:
			dropForwardGuidesMaterial.set_shader_parameter(&"u_song_time", time)
			dropForwardGuidesMaterial.set_shader_parameter(&"u_beat_pulse", beatPulse)
			dropForwardGuidesMaterial.set_shader_parameter(&"u_e03_drop_offset", dropDeckOffsetY)

func updateWorld(time: float, playerPosition: Vector3, delta: float, vocalStrength: float, rhythm: Dictionary = {}) -> void:
	cullAccumulator += delta
	if cullAccumulator > 0.16 or delta >= 0.5:
		cullAccumulator = 0.0
		for index: int in range(chunkNodes.size()):
			chunkNodes[index].visible = chunkCenters[index].distance_squared_to(playerPosition) < 215.0 * 215.0
	var theme: Dictionary = visualThemeAt(time)
	var floorCol: Color = theme.get("floor", Color("222c36"))
	var accentCol: Color = theme.get("accent", CYAN)
	var inkCol: Color = theme.get("ink", INK)
	var driveEnergy: float = maxf(vocalStrength, float(rhythm.get("avEnergy", 0.0)))
	var beatPulseVal: float = float(rhythm.get("beatPulse", 0.0))
	syncViaductColors(floorCol, accentCol, inkCol, driveEnergy)
	updateBootPowerIgnition(time, accentCol)
	updateChapterEnergyRails(time, accentCol, rhythm)
	updateRoadPerformMultiMeshes(time, beatPulseVal, float(rhythm.get("halfBarPulse", 0.0)))
	updateDropChuteGuides(time, beatPulseVal)
	updateCloudCruiseDecor(time, beatPulseVal)
	updateAtmosphere(time, playerPosition, accentCol, inkCol, driveEnergy)

func buildCloudCruiseRingMesh() -> ArrayMesh:
	# Slender airy 12-sided sky halo (0 textures, thin profile so it never obscures the horizon or Card 01-04)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 12
	var rIn: float = 4.28
	var rOut: float = 4.40
	var halfZ: float = 0.08
	for i: int in range(segs):
		var a0: float = TAU * float(i) / float(segs)
		var a1: float = TAU * float(i + 1) / float(segs)
		var c0: float = cos(a0)
		var s0: float = sin(a0)
		var c1: float = cos(a1)
		var s1: float = sin(a1)
		var pIn0: Vector3 = Vector3(c0 * rIn, s0 * rIn, 0.0)
		var pOut0: Vector3 = Vector3(c0 * rOut, s0 * rOut, 0.0)
		var pIn1: Vector3 = Vector3(c1 * rIn, s1 * rIn, 0.0)
		var pOut1: Vector3 = Vector3(c1 * rOut, s1 * rOut, 0.0)
		var fZ: Vector3 = Vector3(0.0, 0.0, halfZ)
		var bZ: Vector3 = Vector3(0.0, 0.0, -halfZ)
		var colFace: Color = Color(1.0, 0.94, 0.88, 1.0)
		var colSide: Color = Color(0.84, 0.64, 0.68, 1.0)
		for tri: Array in [
			[pIn0 + fZ, pOut0 + fZ, pOut1 + fZ, colFace], [pIn0 + fZ, pOut1 + fZ, pIn1 + fZ, colFace],
			[pIn0 + bZ, pOut1 + bZ, pOut0 + bZ, colFace], [pIn0 + bZ, pIn1 + bZ, pOut1 + bZ, colFace],
			[pOut0 + bZ, pOut1 + bZ, pOut1 + fZ, colSide], [pOut0 + bZ, pOut1 + fZ, pOut0 + fZ, colSide],
			[pIn0 + fZ, pIn1 + fZ, pIn1 + bZ, colSide], [pIn0 + fZ, pIn1 + bZ, pIn0 + bZ, colSide],
		]:
			st.set_color(tri[3] as Color)
			st.add_vertex(tri[0] as Vector3)
			st.set_color(tri[3] as Color)
			st.add_vertex(tri[1] as Vector3)
			st.set_color(tri[3] as Color)
			st.add_vertex(tri[2] as Vector3)
	st.generate_normals()
	return st.commit()

func buildCloudCruiseRibbonMesh() -> ArrayMesh:
	# Pure flat quad with UVs in [0..1] for seamless analytical Gaussian mist falloff in fragment shader (0 textures, 0 polygon seams)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v0: Vector3 = Vector3(-0.5, 0.0, -0.5)
	var v1: Vector3 = Vector3(0.5, 0.0, -0.5)
	var v2: Vector3 = Vector3(0.5, 0.0, 0.5)
	var v3: Vector3 = Vector3(-0.5, 0.0, 0.5)
	var verts: Array[Vector3] = [v0, v1, v2, v0, v2, v3]
	var uvs: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]
	for i: int in range(6):
		st.set_normal(Vector3.UP)
		st.set_uv(uvs[i])
		st.set_color(Color.WHITE)
		st.add_vertex(verts[i])
	return st.commit()

func buildCloudCruiseDecor() -> void:
	cloudCruiseRingData.clear()
	cloudCruiseRaftData.clear()
	cloudCruiseStreakData.clear()
	var parentNode: Node = get_parent()
	if parentNode == null or not parentNode.has_method("getAirborneEvents"):
		return
	var e11: Dictionary = {}
	for evVar: Variant in parentNode.call("getAirborneEvents") as Array:
		var ev: Dictionary = evVar as Dictionary
		if str(ev.get("id", "")) == "E11":
			e11 = ev
			break
	if e11.is_empty():
		return
	var tStart: float = float(e11["start"])
	var tEnd: float = float(e11["end"])
	var spanT: float = maxf(0.25, tEnd - tStart)
	var startY: float = float(e11["startY"])
	var v0: float = float(e11["launchVelocity"])
	var gEff: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.81)) * float(e11["gravityScale"])
	var pStart: Vector3 = pointAt(tStart)
	var pEnd: Vector3 = pointAt(tEnd)
	var horizDir: Vector3 = pEnd - pStart
	horizDir.y = 0.0
	if horizDir.length_squared() < 0.0001:
		horizDir = Vector3.RIGHT
	horizDir = horizDir.normalized()
	var horizSpeed: float = Vector2(pEnd.x - pStart.x, pEnd.z - pStart.z).length() / spanT
	var sideDir: Vector3 = Vector3.UP.cross(horizDir).normalized()

	# 1. 3 Slender Soft-Glow Sky Halos strictly on ascent & apex (u = 0.14, 0.34, 0.54; t <= 145.63s; 0 sightline overlap with runway/Card 01-04)
	var ringShader: Shader = Shader.new()
	ringShader.code = """
shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never;
uniform float u_song_time = 0.0;
uniform float u_beat_pulse = 0.0;
varying vec4 v_col;
void vertex() {
	v_col = COLOR;
}
void fragment() {
	float fres = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	ALBEDO = v_col.rgb * (0.84 + 0.28 * fres + 0.12 * u_beat_pulse);
	ALPHA = v_col.a;
}
"""
	cloudCruiseRingsMaterial = ShaderMaterial.new()
	cloudCruiseRingsMaterial.shader = ringShader
	var ringFracs: Array[float] = [0.14, 0.34, 0.54]
	var ringColors: Array[Color] = [
		Color("f0b464"), Color("f28290"), Color("f8d688"),
	]
	for idx: int in range(ringFracs.size()):
		var u: float = ringFracs[idx]
		var dt: float = u * spanT
		var tRing: float = tStart + dt
		var xzPos: Vector3 = pStart.lerp(pEnd, u)
		var yPos: float = startY + v0 * dt - 0.5 * gEff * dt * dt
		var vy: float = v0 - gEff * dt
		var tangent: Vector3 = (horizDir * horizSpeed + Vector3.UP * vy).normalized()
		var ringBasis: Basis = Basis.looking_at(tangent, Vector3.UP)
		cloudCruiseRingData.append({
			"time": tRing,
			"pos": Vector3(xzPos.x, yPos, xzPos.z),
			"basis": ringBasis,
			"color": ringColors[idx],
			"spinDir": 1.0 if idx % 2 == 0 else -1.0,
		})
	var mmRings: MultiMesh = MultiMesh.new()
	mmRings.transform_format = MultiMesh.TRANSFORM_3D
	mmRings.use_colors = true
	mmRings.mesh = buildCloudCruiseRingMesh()
	mmRings.instance_count = cloudCruiseRingData.size()
	for i: int in range(cloudCruiseRingData.size()):
		var rd: Dictionary = cloudCruiseRingData[i]
		mmRings.set_instance_transform(i, Transform3D(rd["basis"] as Basis, rd["pos"] as Vector3))
		mmRings.set_instance_color(i, rd["color"] as Color)
	cloudCruiseRingsMM = MultiMeshInstance3D.new()
	cloudCruiseRingsMM.name = "MVCloudCruiseRingsMM"
	cloudCruiseRingsMM.multimesh = mmRings
	cloudCruiseRingsMM.material_override = cloudCruiseRingsMaterial
	cloudCruiseRingsMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloudCruiseRingsMM.custom_aabb = AABB(Vector3(-4000.0, -200.0, -4000.0), Vector3(8000.0, 400.0, 8000.0))
	cloudCruiseRingsMM.visible = false
	add_child(cloudCruiseRingsMM)
	drawBatchCount += 1

	# 2. Sleek Low-Opacity Feathered Atmospheric Cloud Ribbons (pushed far out latOff=9.5..21m, low yDrop=4.8..9.2m, ends by u<=0.66)
	var raftShader: Shader = Shader.new()
	raftShader.code = """
shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never;
uniform float u_song_time = 0.0;
varying vec4 v_col;
void vertex() {
	v_col = COLOR;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r2 = dot(q, q);
	float feather = exp(-r2 * 3.6) * smoothstep(1.0, 0.20, sqrt(r2));
	ALBEDO = v_col.rgb;
	ALPHA = v_col.a * feather;
}
"""
	cloudCruiseRaftsMaterial = ShaderMaterial.new()
	cloudCruiseRaftsMaterial.shader = raftShader
	var ribbonMesh: ArrayMesh = buildCloudCruiseRibbonMesh()
	var raftBasisBase: Basis = Basis.looking_at(horizDir, Vector3.UP)
	for i: int in range(22):
		var u: float = lerpf(0.06, 0.66, float(i) / 21.0)
		var dt: float = u * spanT
		var xzPos: Vector3 = pStart.lerp(pEnd, u)
		var arcY: float = startY + v0 * dt - 0.5 * gEff * dt * dt
		var sideSign: float = 1.0 if (i % 2 == 0) else -1.0
		var tier: int = i % 3
		var latOff: float = (9.6 + float(tier) * 4.2 + fposmod(float(i) * 2.13, 3.4)) * sideSign
		var yDrop: float = 5.0 + float(tier) * 1.9 + fposmod(float(i) * 1.17, 1.8)
		var bankY: float = clampf(arcY - yDrop, startY - 5.8, startY + 1.0)
		var sx: float = 4.2 + float(tier) * 1.6 + fposmod(float(i) * 1.37, 1.8)
		var sy: float = 1.0
		var sz: float = 12.5 + float(tier) * 3.8 + fposmod(float(i) * 2.41, 5.2)
		var yawJitter: float = sin(float(i) * 1.37) * 0.14
		var baseAlpha: float = [0.28, 0.24, 0.19][tier]
		var bandCol: Color = [
			Color(0.56, 0.22, 0.34, baseAlpha),
			Color(0.76, 0.38, 0.46, baseAlpha),
			Color(0.94, 0.72, 0.64, baseAlpha),
		][tier]
		cloudCruiseRaftData.append({
			"basePos": Vector3(xzPos.x, bankY, xzPos.z) + sideDir * latOff,
			"sideDir": sideDir,
			"scale": Vector3(sx, sy, sz),
			"basis": raftBasisBase * Basis(Vector3.UP, yawJitter),
			"phase": float(i) * 0.83,
			"color": bandCol,
		})
	var mmRafts: MultiMesh = MultiMesh.new()
	mmRafts.transform_format = MultiMesh.TRANSFORM_3D
	mmRafts.use_colors = true
	mmRafts.mesh = ribbonMesh
	mmRafts.instance_count = cloudCruiseRaftData.size()
	for i: int in range(cloudCruiseRaftData.size()):
		var fd: Dictionary = cloudCruiseRaftData[i]
		mmRafts.set_instance_transform(i, Transform3D((fd["basis"] as Basis) * Basis.from_scale(fd["scale"] as Vector3), fd["basePos"] as Vector3))
		mmRafts.set_instance_color(i, fd["color"] as Color)
	cloudCruiseRaftsMM = MultiMeshInstance3D.new()
	cloudCruiseRaftsMM.name = "MVCloudCruiseRaftsMM"
	cloudCruiseRaftsMM.multimesh = mmRafts
	cloudCruiseRaftsMM.material_override = cloudCruiseRaftsMaterial
	cloudCruiseRaftsMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloudCruiseRaftsMM.custom_aabb = AABB(Vector3(-4000.0, -200.0, -4000.0), Vector3(8000.0, 400.0, 8000.0))
	cloudCruiseRaftsMM.visible = false
	add_child(cloudCruiseRaftsMM)
	drawBatchCount += 1

	# 3. 16 Ultra-Slender Slipstream Wind Streaks flanking ascent & apex (fades completely before landing runway)
	var streakShader: Shader = Shader.new()
	streakShader.code = """
shader_type spatial;
render_mode cull_disabled, unshaded, blend_add, depth_draw_never, fog_disabled;
varying vec4 v_col;
void vertex() {
	v_col = COLOR;
}
void fragment() {
	float fogAtten = 1.0 - smoothstep(54.0, 96.0, length(VERTEX));
	ALBEDO = v_col.rgb * fogAtten;
	ALPHA = v_col.a * fogAtten;
}
"""
	cloudCruiseStreaksMaterial = ShaderMaterial.new()
	cloudCruiseStreaksMaterial.shader = streakShader
	var streakBox: BoxMesh = BoxMesh.new()
	streakBox.size = Vector3.ONE
	for i: int in range(16):
		var u: float = lerpf(0.08, 0.62, float(i) / 15.0)
		var dt: float = u * spanT
		var xzPos: Vector3 = pStart.lerp(pEnd, u)
		var arcY: float = startY + v0 * dt - 0.5 * gEff * dt * dt
		var vy: float = v0 - gEff * dt
		var tangent: Vector3 = (horizDir * horizSpeed + Vector3.UP * vy).normalized()
		var sideSign: float = 1.0 if (i % 2 == 0) else -1.0
		var latOff: float = (6.8 + fposmod(float(i) * 2.17, 7.8)) * sideSign
		var yOff: float = -2.0 + fposmod(float(i) * 1.31, 3.6)
		var sLen: float = 4.2 + fposmod(float(i) * 1.73, 3.4)
		var sCol: Color = Color(1.0, 0.80, 0.52, 0.24) if (i % 3 != 0) else Color(0.96, 0.46, 0.58, 0.20)
		cloudCruiseStreakData.append({
			"basePos": Vector3(xzPos.x, arcY + yOff, xzPos.z) + sideDir * latOff,
			"tangent": tangent,
			"basis": Basis.looking_at(tangent, Vector3.UP),
			"len": sLen,
			"phase": float(i) * 0.53,
			"color": sCol,
		})
	var mmStreaks: MultiMesh = MultiMesh.new()
	mmStreaks.transform_format = MultiMesh.TRANSFORM_3D
	mmStreaks.use_colors = true
	mmStreaks.mesh = streakBox
	mmStreaks.instance_count = cloudCruiseStreakData.size()
	for i: int in range(cloudCruiseStreakData.size()):
		var sd: Dictionary = cloudCruiseStreakData[i]
		var sc0: Vector3 = Vector3(0.055, 0.055, float(sd["len"]))
		mmStreaks.set_instance_transform(i, Transform3D((sd["basis"] as Basis) * Basis.from_scale(sc0), sd["basePos"] as Vector3))
		mmStreaks.set_instance_color(i, sd["color"] as Color)
	cloudCruiseStreaksMM = MultiMeshInstance3D.new()
	cloudCruiseStreaksMM.name = "MVCloudCruiseStreaksMM"
	cloudCruiseStreaksMM.multimesh = mmStreaks
	cloudCruiseStreaksMM.material_override = cloudCruiseStreaksMaterial
	cloudCruiseStreaksMM.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloudCruiseStreaksMM.custom_aabb = AABB(Vector3(-4000.0, -200.0, -4000.0), Vector3(8000.0, 400.0, 8000.0))
	cloudCruiseStreaksMM.visible = false
	add_child(cloudCruiseStreaksMM)
	drawBatchCount += 1

func updateCloudCruiseDecor(time: float, beatPulse: float) -> void:
	if cloudCruiseRingsMM != null and is_instance_valid(cloudCruiseRingsMM):
		var showRings: bool = time >= 142.4 and time <= 145.95
		if cloudCruiseRingsMM.visible != showRings:
			cloudCruiseRingsMM.visible = showRings
		if showRings:
			cloudCruiseRingsMaterial.set_shader_parameter(&"u_song_time", time)
			cloudCruiseRingsMaterial.set_shader_parameter(&"u_beat_pulse", beatPulse)
			var mmR: MultiMesh = cloudCruiseRingsMM.multimesh
			for i: int in range(cloudCruiseRingData.size()):
				var rd: Dictionary = cloudCruiseRingData[i]
				var tRing: float = float(rd["time"])
				var passPulse: float = exp(-pow((time - tRing) / 0.16, 2.0))
				var appear: float = smoothstep(tRing - 1.9, tRing - 0.65, time)
				var passed: float = smoothstep(tRing + 0.02, tRing + 0.24, time)
				var alpha: float = appear * (1.0 - passed) * lerpf(0.54, 0.84, passPulse)
				var s: float = 0.001 if alpha < 0.01 else ((0.86 + 0.14 * appear + 0.12 * passPulse) * (1.0 + 0.30 * passed))
				var spinAngle: float = (time - 144.0) * 0.38 * float(rd["spinDir"]) + float(i) * 0.42
				var b: Basis = (rd["basis"] as Basis) * Basis(Vector3.BACK, spinAngle) * Basis.from_scale(Vector3(s, s, s))
				mmR.set_instance_transform(i, Transform3D(b, rd["pos"] as Vector3))
				var baseCol: Color = rd["color"] as Color
				var c: Color = baseCol.lerp(Color("fff4d6"), passPulse * 0.55)
				c.a = alpha
				mmR.set_instance_color(i, c)
	if cloudCruiseRaftsMM != null and is_instance_valid(cloudCruiseRaftsMM):
		var showClouds: bool = time >= 142.4 and time <= 146.90
		if cloudCruiseRaftsMM.visible != showClouds:
			cloudCruiseRaftsMM.visible = showClouds
		if showClouds:
			cloudCruiseRaftsMaterial.set_shader_parameter(&"u_song_time", time)
			var mmF: MultiMesh = cloudCruiseRaftsMM.multimesh
			var env: float = smoothstep(142.6, 144.15, time) * (1.0 - smoothstep(145.95, 146.82, time))
			for i: int in range(cloudCruiseRaftData.size()):
				var fd: Dictionary = cloudCruiseRaftData[i]
				var ph: float = float(fd["phase"])
				var drift: Vector3 = (fd["sideDir"] as Vector3) * (sin(time * 0.42 + ph) * 1.15) + Vector3.UP * (cos(time * 0.55 + ph) * 0.25)
				var sc: Vector3 = (fd["scale"] as Vector3) * (1.0 if env > 0.01 else 0.001)
				var b: Basis = (fd["basis"] as Basis) * Basis.from_scale(sc)
				mmF.set_instance_transform(i, Transform3D(b, (fd["basePos"] as Vector3) + drift))
				var col: Color = fd["color"] as Color
				col.a *= env
				mmF.set_instance_color(i, col)
	if cloudCruiseStreaksMM != null and is_instance_valid(cloudCruiseStreaksMM):
		var showStreaks: bool = time >= 143.8 and time <= 146.50
		if cloudCruiseStreaksMM.visible != showStreaks:
			cloudCruiseStreaksMM.visible = showStreaks
		if showStreaks:
			var mmS: MultiMesh = cloudCruiseStreaksMM.multimesh
			var sEnv: float = smoothstep(143.9, 144.35, time) * (1.0 - smoothstep(145.90, 146.45, time))
			for i: int in range(cloudCruiseStreakData.size()):
				var sd: Dictionary = cloudCruiseStreakData[i]
				var ph: float = float(sd["phase"])
				var flowCycle: float = fposmod(time * 1.35 + ph, 1.0)
				var slide: float = (0.5 - flowCycle) * 6.5
				var pulseA: float = sin(flowCycle * PI) * sEnv
				var sLen: float = float(sd["len"]) * (0.78 + 0.28 * beatPulse)
				var sc: Vector3 = Vector3(0.055, 0.055, sLen) * (1.0 if pulseA > 0.01 else 0.001)
				var b: Basis = (sd["basis"] as Basis) * Basis.from_scale(sc)
				mmS.set_instance_transform(i, Transform3D(b, (sd["basePos"] as Vector3) + (sd["tangent"] as Vector3) * slide))
				var col: Color = sd["color"] as Color
				col.a *= pulseA
				mmS.set_instance_color(i, col)
