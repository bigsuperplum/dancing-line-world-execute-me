extends RefCounted

const STEP_SECONDS: float = 1.35
const CONNECTION_SECONDS: float = STEP_SECONDS / 4.0
const GLYPH_PATH: String = "res://Levels/WorldExecuteMe/lyric_glyphs.json"

var glyphs: Dictionary = {}
var kerning: Dictionary = {}
var numberPlacements: Array[Dictionary] = []
var numberFootprints: Array[PackedVector2Array] = []
var keywordPlacements: Array[Dictionary] = []

func build(level: Node3D) -> Array[Dictionary]:
	numberPlacements.clear()
	numberFootprints.clear()
	keywordPlacements.clear()
	var result: Array[Dictionary] = []
	var duration: float = float(level.get("duration"))
	var along: Vector2 = Vector2.ONE.normalized()
	var across: Vector2 = Vector2(-along.y, along.x)
	for sample: int in range(ceili(duration / CONNECTION_SECONDS)):
		var index: int = sample / 4
		var time: float = minf(0.15 + float(sample) * CONNECTION_SECONDS, duration - 0.1)
		var point: Vector3 = level.call("routePosition", time)
		var center: Vector2 = Vector2(point.x, point.z)
		var theme: Dictionary = level.call("artDirectionAt", time)
		var halfWidth: float = float(level.call("corridorHalfWidthAt", time))
		var kind: String = kindAt(time, index)
		var nextPoint: Vector3 = level.call("routePosition", minf(duration, time + 0.001))
		var courseAlong: Vector2 = Vector2(nextPoint.x - point.x, nextPoint.z - point.z).normalized()
		var courseAcross: Vector2 = Vector2(-courseAlong.y, courseAlong.x)
		for side: int in [-1, 1]:
			var origin: Vector2 = center + courseAcross * float(side) * (halfWidth + 3.7)
			var id: String = "link-%s-%03d-%s" % [kind, index, "left" if side < 0 else "right"]
			var revealTime: float = maxf(0.0, 0.15 + float(index) * STEP_SECONDS)
			appendWorld(result, id, kind + "-connection", revealTime, minf(duration, revealTime + STEP_SECONDS * 2.0), connectionShape(kind, index), origin, courseAcross, courseAlong, Vector2.ONE, theme["obstacle"], revealFor(kind))
		if sample % 4 != 0:
			continue
		if kind == "brackets":
			for polygon: PackedVector2Array in shapesFor(kind, time, index):
				appendWorld(result, "%s-%03d-course" % [kind, index], kind, time, minf(duration, time + 2.0), polygon, center, courseAcross, courseAlong, Vector2((halfWidth + 1.0) / 3.8, 1.6), theme["obstacle"], "digital")
			continue
		if kind == "heart":
			appendWorld(result, "heart-%03d-course" % index, kind, time, minf(duration, time + 2.0), heart(), center, courseAcross, courseAlong, Vector2(1.25, 1.6), theme["obstacle"], "arc")
			continue
		if kind in ["current", "unite-wave"]:
			for polygon: PackedVector2Array in shapesFor(kind, time, index):
				appendWorld(result, "%s-%03d-course" % [kind, index], kind, time, minf(duration, time + 2.0), polygon, center, courseAcross, courseAlong, Vector2(1.15, 1.6), theme["obstacle"], "split")
			for side: int in [-1, 1]:
				var node: PackedVector2Array = ellipse(Vector2(float(side) * (halfWidth + 1.1), 0), Vector2(2.25, 5.4), 32)
				appendWorld(result, "%s-%03d-course" % [kind, index], kind, time, minf(duration, time + 2.0), node, center, courseAcross, courseAlong, Vector2.ONE, theme["obstacle"], "split")
			continue
		for side: int in [-1, 1]:
			var origin: Vector2 = center + across * float(side) * (halfWidth + (3.15 if kind == "cat" else 2.15))
			var shapes: Array[PackedVector2Array] = shapesFor(kind, time, index + (0 if side < 0 else 3))
			var scale: Vector2 = Vector2(1.0, 1.28)
			var id: String = "%s-%03d-%s" % [kind, index, "left" if side < 0 else "right"]
			var color: Color = theme["obstacle"]
			if index % 4 == 1:
				color = (theme["obstacle"] as Color).lerp(theme["accent"], 0.33)
			for shape: PackedVector2Array in shapes:
				appendWorld(result, id, kind, time, minf(duration, time + STEP_SECONDS * 1.5), shape, origin, across, along, scale, color, revealFor(kind))
	return result

func placeNumber(level: Node3D, time: float, side: int, across: Vector2, along: Vector2) -> Dictionary:
	return placeOutline(level, time, side, across, along, PackedVector2Array([Vector2(-3.2, -6.4), Vector2(3.2, -6.4), Vector2(3.2, 6.4), Vector2(-3.2, 6.4)]), [0.62, 0.54, 0.46], [0.0, -0.25, 0.25, -0.5, 0.5, -0.8, 0.8, -1.1, 1.1])

func placeOutline(level: Node3D, time: float, side: int, across: Vector2, along: Vector2, outline: PackedVector2Array, scales: Array[float], shifts: Array[float]) -> Dictionary:
	for scale: float in scales:
		for shift: float in shifts:
			var point: Vector3 = level.call("routePosition", clampf(time + shift, 0.0, float(level.get("duration"))))
			for step: int in range(14):
				var offset: float = 4.8 + float(step) * 0.4
				var origin: Vector2 = Vector2(point.x, point.z) + across * float(side) * offset
				var hull: PackedVector2Array = []
				for vertex: Vector2 in outline:
					hull.append(origin + across * vertex.x * scale + along * vertex.y * scale)
				if intactPlacement(level, hull):
					return {"origin": origin, "scale": scale, "shift": shift, "offset": offset, "hull": hull}
	return {}

func intactPlacement(level: Node3D, hull: PackedVector2Array) -> bool:
	var table: Node3D = level.get("routeTable")
	var bounds: Rect2 = table.call("polygonBounds", hull)
	var corridors: Array[Rect2] = table.get("corridorRectangles")
	var halfWidths: PackedFloat64Array = table.get("corridorHalfWidths")
	for index: int in range(corridors.size()):
		var rectangle: Rect2 = corridors[index].grow(halfWidths[index] + 0.08)
		if bounds.intersects(rectangle) and not Geometry2D.intersect_polygons(hull, table.call("rectanglePolygon", rectangle)).is_empty():
			return false
	for exclusion: Dictionary in table.get("exclusions"):
		if bounds.intersects(exclusion["bounds"]) and not Geometry2D.intersect_polygons(hull, exclusion["polygon"]).is_empty():
			return false
	for other: PackedVector2Array in numberFootprints:
		if not Geometry2D.intersect_polygons(hull, other).is_empty():
			return false
	var remaining: Array[PackedVector2Array] = [hull]
	for chunk: Dictionary in level.get("floorSurfaceChunks"):
		for face: PackedVector3Array in chunk["faces"]:
			var outline: PackedVector2Array = PackedVector2Array([Vector2(face[0].x, face[0].z), Vector2(face[1].x, face[1].z), Vector2(face[2].x, face[2].z)])
			if not bounds.intersects(table.call("polygonBounds", outline)):
				continue
			var next: Array[PackedVector2Array] = []
			for piece: PackedVector2Array in remaining:
				next.append_array(table.call("subtractConvex", piece, outline))
			remaining = next
			if remaining.is_empty():
				return true
	var unsupportedArea: float = 0.0
	for piece: PackedVector2Array in remaining:
		unsupportedArea += absf(float(table.call("polygonArea", piece)))
	return unsupportedArea < 0.001

func connectionShape(kind: String, seed: int) -> PackedVector2Array:
	match kind:
		"power", "circuit", "binary":
			return PackedVector2Array([Vector2(-3.9, -5.5), Vector2(2.1, -5.5), Vector2(4.4, -3.2), Vector2(4.4, 3.0), Vector2(2.0, 5.5), Vector2(-3.9, 5.5), Vector2(-4.5, 3.0), Vector2(-4.5, -3.0)])
		"axes", "circle", "infinity":
			return ellipse(Vector2.ZERO, Vector2(4.7, 7.8), 24)
		"sine", "current", "unite-wave", "resonance", "piano", "love-bundle":
			var points: PackedVector2Array = []
			for index: int in range(17):
				var y: float = lerpf(-6.5, 6.5, float(index) / 16.0)
				points.append(Vector2(sin(y * 0.55 + float(seed % 3)) * 0.6, y))
			return stroke(points, 8.8)
		"eggplant":
			return shapesFor(kind, 0.0, seed)[0]
		"cup":
			return PackedVector2Array([Vector2(-4.7, 5.5), Vector2(4.7, 5.5), Vector2(4.0, 1.0), Vector2(3.6, -3.7), Vector2(2.4, -5.5), Vector2(0, -6.0), Vector2(-2.4, -5.5), Vector2(-3.6, -3.7), Vector2(-4.0, 1.0)])
		"cat":
			return PackedVector2Array([Vector2(-4.4, -4.0), Vector2(-3.6, -6.0), Vector2(3.6, -6.0), Vector2(4.4, -4.0), Vector2(4.1, 2.0), Vector2(3.6, 5.6), Vector2(1.6, 4.4), Vector2(0, 4.8), Vector2(-1.6, 4.4), Vector2(-3.6, 5.6), Vector2(-4.1, 2.0)])
		"gear":
			var points: PackedVector2Array = []
			for index: int in range(24):
				var angle: float = TAU * float(index) / 24.0
				var radius: float = 5.5 if index % 4 in [1, 2] else 4.7
				points.append(Vector2(cos(angle) * radius, sin(angle) * radius * 1.2))
			return points
		"isolation", "fragments":
			return PackedVector2Array([Vector2(-4.7, -5.4), Vector2(2.8, -6.3), Vector2(4.8, -2.6), Vector2(3.7, 5.8), Vector2(-2.8, 6.4), Vector2(-4.8, 2.0)])
		"wire-cube", "execution-grid":
			return PackedVector2Array([Vector2(0, 6.4), Vector2(4.8, 3.2), Vector2(4.8, -3.2), Vector2(0, -6.4), Vector2(-4.8, -3.2), Vector2(-4.8, 3.2)])
		"brackets":
			return stroke(PackedVector2Array([Vector2(0.9, -6.4), Vector2(-0.6, -4.8), Vector2(-0.6, -1.4), Vector2(-1.3, 0), Vector2(-0.6, 1.4), Vector2(-0.6, 4.8), Vector2(0.9, 6.4)]), 8.8)
		"heart", "broken-heart":
			var source: PackedVector2Array = heart()
			var result: PackedVector2Array = []
			for point: Vector2 in source:
				result.append(point * Vector2(0.92, 1.25))
			return result
	return PackedVector2Array()

func appendWorld(result: Array[Dictionary], id: String, kind: String, time: float, end: float, polygon: PackedVector2Array, origin: Vector2, across: Vector2, along: Vector2, scale: Vector2, color: Color, revealMode: String) -> void:
	if polygon.size() < 3:
		return
	var world: PackedVector2Array = []
	for point: Vector2 in polygon:
		world.append(origin + across * point.x * scale.x + along * point.y * scale.y)
	result.append({"id": id, "kind": kind, "time": time, "end": end, "polygon": world, "color": color, "revealMode": revealMode})

func kindAt(time: float, index: int) -> String:
	if time < 7.8:
		return "power" if index % 2 == 0 else "circuit"
	if time < 24.213:
		return "binary" if index % 3 != 0 else "circuit"
	if time < 33.7:
		return "axes"
	if time < 38.3:
		return "circle"
	if time < 41.8:
		return "sine"
	if time < 48.213:
		return "infinity"
	if time < 75.1:
		return "unite-wave" if time >= 55.0 else "current"
	if time < 79.7:
		return "eggplant"
	if time < 82.0:
		return "cup"
	if time < 88.5:
		return "cat"
	if time < 103.6:
		return "gear"
	if time < 113.8:
		return "resonance" if index % 2 == 0 else "piano"
	if time < 121.2:
		return "isolation"
	if time < 131.29:
		return "fragments"
	if time < 148.2:
		return "wire-cube"
	if time < 159.0:
		return "brackets"
	if time < 177.0:
		return "execution-grid" if index % 2 == 0 else "brackets"
	if time < 191.2:
		return "heart" if index % 3 != 0 else "love-bundle"
	if time < 205.8:
		return "broken-heart" if index % 2 == 0 else "love-bundle"
	return "heart"

func revealFor(kind: String) -> String:
	if kind in ["power", "circle", "infinity", "gear", "heart", "broken-heart"]:
		return "arc"
	if kind in ["binary", "countdown", "execution-grid", "brackets", "fragments"]:
		return "digital"
	if kind in ["unite-wave", "current", "love-bundle", "isolation"]:
		return "split"
	return "scan"

func ellipse(center: Vector2, radius: Vector2, samples: int = 32) -> PackedVector2Array:
	var result: PackedVector2Array = []
	for index: int in range(samples):
		var angle: float = TAU * float(index) / float(samples)
		result.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	return result

func stroke(points: PackedVector2Array, width: float) -> PackedVector2Array:
	var left: PackedVector2Array = []
	var right: PackedVector2Array = []
	for index: int in range(points.size()):
		var previous: Vector2 = points[maxi(0, index - 1)]
		var next: Vector2 = points[mini(points.size() - 1, index + 1)]
		var tangent: Vector2 = (next - previous).normalized()
		var normal: Vector2 = Vector2(-tangent.y, tangent.x) * width * 0.5
		left.append(points[index] + normal)
		right.append(points[index] - normal)
	for index: int in range(right.size() - 1, -1, -1):
		left.append(right[index])
	return left

func closedStroke(points: PackedVector2Array, width: float) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	for index: int in range(points.size() - 1):
		result.append(stroke(PackedVector2Array([points[index], points[index + 1]]), width))
		result.append(ellipse(points[index], Vector2.ONE * width * 0.5, 8))
	return result

func arc(center: Vector2, radius: Vector2, width: float, start: float, end: float, samples: int = 32) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for index: int in range(samples + 1):
		var angle: float = lerpf(start, end, float(index) / float(samples))
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	return stroke(points, width)

func ring(center: Vector2, outer: Vector2, inner: Vector2, samples: int = 32) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	for index: int in range(samples):
		var first: float = TAU * float(index) / float(samples)
		var next: float = TAU * float(index + 1) / float(samples)
		var a: Vector2 = Vector2(cos(first), sin(first))
		var b: Vector2 = Vector2(cos(next), sin(next))
		result.append(PackedVector2Array([center + a * outer, center + b * outer, center + b * inner, center + a * inner]))
	return result

func rotatePolygon(polygon: PackedVector2Array, angle: float, offset: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var result: PackedVector2Array = []
	for point: Vector2 in polygon:
		result.append(point.rotated(angle) + offset)
	return result

func wave(phase: float, xOffset: float, amplitude: float = 3.0, width: float = 1.15) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for index: int in range(33):
		var progress: float = float(index) / 32.0
		points.append(Vector2(xOffset + sin(progress * TAU + phase) * amplitude, lerpf(-7.8, 7.8, progress)))
	return stroke(points, width)

func heart(from: float = 0.0, to: float = TAU, offset: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var result: PackedVector2Array = []
	for index: int in range(65):
		var angle: float = lerpf(from, to, float(index) / 64.0)
		var x: float = 16.0 * pow(sin(angle), 3.0)
		var y: float = 13.0 * cos(angle) - 5.0 * cos(2.0 * angle) - 2.0 * cos(3.0 * angle) - cos(4.0 * angle)
		result.append(Vector2(x * 0.35, y * 0.35) + offset)
	return result

func shapesFor(kind: String, time: float, seed: int) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	match kind:
		"power":
			result.append(arc(Vector2.ZERO, Vector2(5.5, 5.5), 1.4, PI * 0.68, PI * 2.32))
			result.append(stroke(PackedVector2Array([Vector2(0, 6.5), Vector2(0, 0.7)]), 1.45))
		"circuit":
			for lane: int in range(3):
				var x: float = float(lane - 1) * 3.1
				var bend: float = -2.0 if (seed + lane) % 2 == 0 else 2.0
				result.append(stroke(PackedVector2Array([Vector2(x, -7.5), Vector2(x, -2.5), Vector2(x + bend, 0), Vector2(x + bend, 7.5)]), 1.05))
				result.append(ellipse(Vector2(x + bend, 5.5), Vector2.ONE * 1.25, 12))
		"binary":
			if seed % 2 == 0:
				result.append_array(ring(Vector2.ZERO, Vector2(4.9, 6.1), Vector2(3.1, 4.3), 24))
			else:
				result.append(stroke(PackedVector2Array([Vector2(-3.5, 3), Vector2(0, 6)]), 1.8))
				result.append(stroke(PackedVector2Array([Vector2(0, 6), Vector2(0, -6)]), 1.8))
				result.append(stroke(PackedVector2Array([Vector2(-3, -6), Vector2(3, -6)]), 1.5))
		"axes":
			var arrow: PackedVector2Array = PackedVector2Array([Vector2(-0.55, -6), Vector2(0.55, -6), Vector2(0.55, 3.7), Vector2(2.0, 3.7), Vector2(0, 6.2), Vector2(-2.0, 3.7), Vector2(-0.55, 3.7)])
			for angle: float in [0.0, PI * 0.5, -PI * 0.28]:
				result.append(rotatePolygon(arrow, angle))
			result.append(ellipse(Vector2.ZERO, Vector2.ONE * 1.3, 12))
		"circle":
			result.append_array(ring(Vector2.ZERO, Vector2.ONE * 5.8, Vector2.ONE * 4.3, 32))
			var sector: PackedVector2Array = [Vector2.ZERO]
			for index: int in range(13):
				var angle: float = float(index) * PI / 18.0 + float(seed % 4) * PI * 0.5
				sector.append(Vector2(cos(angle), sin(angle)) * 4.1)
			result.append(sector)
		"sine":
			result.append(wave(0.0, 0.0, 4.2, 1.4))
			result.append(wave(PI, 0.0, 4.2, 0.75))
		"infinity":
			for index: int in range(40):
				var a: float = TAU * float(index) / 40.0
				var b: float = TAU * float(index + 1) / 40.0
				var first: Vector2 = Vector2(5.8 * sin(a), 5.2 * sin(a) * cos(a))
				var next: Vector2 = Vector2(5.8 * sin(b), 5.2 * sin(b) * cos(b))
				result.append(stroke(PackedVector2Array([first, next]), 1.55))
		"current", "unite-wave":
			result.append(wave(float(seed % 3) * 0.4, -1.8, 2.9, 1.45))
			result.append(wave(PI + float(seed % 3) * 0.4, 1.8, 2.9, 1.45))
			result.append(ellipse(Vector2(0, 0), Vector2(1.1, 1.1), 12))
		"eggplant":
			var bulb: PackedVector2Array = []
			for index: int in range(40):
				var angle: float = TAU * float(index) / 40.0
				bulb.append(Vector2(sin(angle) * (4.2 - cos(angle)), cos(angle) * 5.5 + sin(angle) * 1.1))
			result.append(bulb)
			result.append(PackedVector2Array([Vector2(-3, 4.7), Vector2(-0.4, 6.3), Vector2(0.7, 7.6), Vector2(1.8, 7.1), Vector2(1.1, 5.4), Vector2(3, 4.7), Vector2(0, 4)]))
		"cup":
			result.append_array(closedStroke(PackedVector2Array([Vector2(-4.6, 5.1), Vector2(-2.9, -5.8), Vector2(2.9, -5.8), Vector2(4.6, 5.1), Vector2(-4.6, 5.1)]), 1.5))
			result.append(arc(Vector2(4.4, 1.5), Vector2(2.4, 3.0), 1.1, -PI * 0.5, PI * 0.5, 18))
			for point: Vector2 in [Vector2(-1.4, 2.8), Vector2(1.4, 0.4), Vector2(-0.6, -2.5)]:
				result.append(ellipse(point, Vector2.ONE * 0.7, 10))
		"cat":
			result.append(PackedVector2Array([Vector2(-3.8, -5.8), Vector2(-4.2, -3), Vector2(-3.2, 0), Vector2(-3.0, 2.0), Vector2(-3.7, 6.1), Vector2(-1.5, 4.8), Vector2(0, 5.1), Vector2(1.5, 4.8), Vector2(3.7, 6.1), Vector2(3.0, 2), Vector2(3.2, 0), Vector2(4.2, -3), Vector2(3.8, -5.8)]))
			result.append(arc(Vector2(3.1, -3.1), Vector2(3.1, 2.7), 1.4, -PI * 0.75, PI * 0.75, 24))
		"gear":
			for index: int in range(48):
				var a: float = TAU * float(index) / 48.0
				var b: float = TAU * float(index + 1) / 48.0
				var ra: float = 6.0 if index % 4 in [1, 2] else 4.9
				var rb: float = 6.0 if (index + 1) % 4 in [1, 2] else 4.9
				result.append(PackedVector2Array([Vector2(cos(a), sin(a)) * 2.8, Vector2(cos(a), sin(a)) * ra, Vector2(cos(b), sin(b)) * rb, Vector2(cos(b), sin(b)) * 2.8]))
		"resonance":
			result.append(wave(0.0, 0.0, 4.5, 1.35))
			result.append(arc(Vector2(-4, 0), Vector2(3.3, 5.7), 1.1, -PI * 0.5, PI * 0.5, 24))
			result.append(arc(Vector2(4, 0), Vector2(3.3, 5.7), 1.1, PI * 0.5, PI * 1.5, 24))
		"piano":
			for key: int in range(7):
				var y: float = float(key - 3) * 2.05
				var length: float = 7.5 if key % 3 != 1 else 4.6
				result.append(PackedVector2Array([Vector2(-5.5, y - 0.8), Vector2(length - 5.5, y - 0.8), Vector2(length - 5.2, y), Vector2(length - 5.5, y + 0.8), Vector2(-5.5, y + 0.8)]))
		"isolation":
			result.append(stroke(PackedVector2Array([Vector2(-0.8, -6), Vector2(-5.7, -6), Vector2(-5.7, 6), Vector2(-0.8, 6)]), 1.65))
			result.append(stroke(PackedVector2Array([Vector2(1.0, -6), Vector2(5.7, -6), Vector2(5.7, 6), Vector2(1.0, 6)]), 1.65))
			result.append(rotatePolygon(stroke(PackedVector2Array([Vector2(-4, 0), Vector2(4, 0)]), 0.9), PI * 0.25))
		"fragments":
			for shard: int in range(8):
				var angle: float = float(shard) * TAU / 8.0 + float(seed % 3) * 0.12
				var offset: Vector2 = Vector2(cos(angle) * 3.3, sin(angle) * 4.5)
				result.append(rotatePolygon(PackedVector2Array([Vector2(-2.3, -2.4), Vector2(2.8, -1.1), Vector2(1.2, 2.9), Vector2(-1.4, 1.6)]), angle, offset))
		"wire-cube":
			var hex: PackedVector2Array = PackedVector2Array([Vector2(0, 6), Vector2(5.5, 3), Vector2(5.5, -3), Vector2(0, -6), Vector2(-5.5, -3), Vector2(-5.5, 3), Vector2(0, 6)])
			result.append_array(closedStroke(hex, 1.25))
			for point: Vector2 in [Vector2(0, -6), Vector2(-5.5, 3), Vector2(5.5, 3)]:
				result.append(stroke(PackedVector2Array([Vector2.ZERO, point]), 1.1))
		"execution-grid":
			for row: int in range(-1, 2):
				for column: int in range(-1, 2):
					var center: Vector2 = Vector2(float(column) * 4.8, float(row) * 4.8)
					for edge: PackedVector2Array in closedStroke(PackedVector2Array([Vector2(-1.75, -1.75), Vector2(1.75, -1.75), Vector2(1.75, 1.75), Vector2(-1.75, 1.75), Vector2(-1.75, -1.75)]), 0.85):
						result.append(rotatePolygon(edge, PI * 0.25, center))
		"brackets":
			for side: int in [-1, 1]:
				result.append(stroke(PackedVector2Array([Vector2(float(side) * 5.4, -6), Vector2(float(side) * 3.8, -5), Vector2(float(side) * 3.8, -1.2), Vector2(float(side) * 2.5, 0), Vector2(float(side) * 3.8, 1.2), Vector2(float(side) * 3.8, 5), Vector2(float(side) * 5.4, 6)]), 1.5))
		"heart":
			result.append(heart())
		"broken-heart":
			result.append(heart(0.0, PI, Vector2(0.5, 0.4)))
			result.append(heart(PI, TAU, Vector2(-0.5, -0.4)))
		"love-bundle":
			for lane: int in range(3):
				result.append(wave(float(lane) * 0.65, float(lane - 1) * 2.6, 2.5, 1.05))
	return result

func polygonArea(polygon: PackedVector2Array) -> float:
	var area: float = 0.0
	for index: int in range(polygon.size()):
		area += polygon[index].cross(polygon[(index + 1) % polygon.size()])
	return absf(area) * 0.5

func mergeGlyphTriangles(source: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = source.duplicate()
	for passIndex: int in range(8):
		var changed: bool = false
		for first: int in range(result.size()):
			if result[first].is_empty():
				continue
			for second: int in range(first + 1, result.size()):
				if result[second].is_empty():
					continue
				var shared: int = 0
				for a: Vector2 in result[first]:
					for b: Vector2 in result[second]:
						if a.distance_squared_to(b) < 0.0000000001:
							shared += 1
				if shared < 2:
					continue
				var points: PackedVector2Array = result[first].duplicate()
				points.append_array(result[second])
				var hull: PackedVector2Array = Geometry2D.convex_hull(points)
				if hull.size() > 3 and hull[0].distance_squared_to(hull[-1]) < 0.0000000001:
					hull.remove_at(hull.size() - 1)
				var expected: float = polygonArea(result[first]) + polygonArea(result[second])
				if absf(polygonArea(hull) - expected) > maxf(0.00000001, expected * 0.00001):
					continue
				result[first] = hull
				result[second] = PackedVector2Array()
				changed = true
		if not changed:
			break
	var compact: Array[PackedVector2Array] = []
	for polygon: PackedVector2Array in result:
		if polygon.size() >= 3 and polygonArea(polygon) > 0.00000001:
			compact.append(polygon)
	return compact

func digitalNumber(number: int) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	var digits: String = str(number)
	var active: Array[String] = ["abcdef", "bc", "abdeg", "abcdg", "bcfg", "acdfg", "acdefg", "abc", "abcdefg", "abcdfg"]
	var segments: Dictionary = {
		"a": [Vector2(-2.1, 5.6), Vector2(2.1, 5.6)],
		"b": [Vector2(2.4, 5.1), Vector2(2.4, 0.5)],
		"c": [Vector2(2.4, -0.5), Vector2(2.4, -5.1)],
		"d": [Vector2(-2.1, -5.6), Vector2(2.1, -5.6)],
		"e": [Vector2(-2.4, -0.5), Vector2(-2.4, -5.1)],
		"f": [Vector2(-2.4, 5.1), Vector2(-2.4, 0.5)],
		"g": [Vector2(-2.1, 0), Vector2(2.1, 0)]}
	for digit: int in range(digits.length()):
		var offset: Vector2 = Vector2((float(digit) - float(digits.length() - 1) * 0.5) * 6.5, 0)
		for segment: String in active[int(digits.substr(digit, 1))]:
			var ends: Array = segments[segment]
			result.append(rotatePolygon(stroke(PackedVector2Array([ends[0], ends[1]]), 1.3), 0.0, offset))
	return result

func wordPolygons(text: String, height: float, maximumWidth: float) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	var positions: PackedFloat64Array = []
	var minimum: Vector2 = Vector2(INF, INF)
	var maximum: Vector2 = Vector2(-INF, -INF)
	var cursor: float = 0.0
	for index: int in range(text.length()):
		var glyph: Dictionary = glyphs[text.substr(index, 1)]
		var bounds: Array = glyph["bounds"]
		positions.append(cursor)
		minimum = minimum.min(Vector2(cursor + float(bounds[0]), float(bounds[1])))
		maximum = maximum.max(Vector2(cursor + float(bounds[2]), float(bounds[3])))
		cursor += float(glyph["advance"]) + float(kerning.get(text.substr(index, 2), 0.0))
	var factor: float = minf(height / (maximum.y - minimum.y), maximumWidth / (maximum.x - minimum.x))
	var center: Vector2 = (minimum + maximum) * 0.5
	for index: int in range(text.length()):
		var triangles: Array = glyphs[text.substr(index, 1)]["triangles"]
		for triangle: int in range(0, triangles.size(), 6):
			var polygon: PackedVector2Array = []
			for vertex: int in range(3):
				polygon.append((Vector2(float(triangles[triangle + vertex * 2]) + positions[index], float(triangles[triangle + vertex * 2 + 1])) - center) * factor)
			result.append(polygon)
	return mergeGlyphTriangles(result)
