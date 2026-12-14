class_name WorldStageScenery
extends RefCounted

var host: Node3D
var sceneCounts: Dictionary = {}

func build(art: Node3D) -> void:
	host = art
	for time: float in [3.0, 12.0, 21.0, 29.0, 35.6, 44.0, 54.0, 64.0, 73.0, 78.0, 83.5, 94.0, 108.8, 115.0, 123.5, 138.5, 149.0, 153.8, 160.0, 169.8, 179.0, 185.5, 199.0, 208.5]:
		if time >= host.songDuration:
			continue
		var side: float = -1.0 if int(time / 8.0) % 2 == 0 else 1.0
		var frame: Basis = host.frameAt(time)
		var chunk: int = mini(int(time / 6.0), host.chunkData.size() - 1)
		var theme: Dictionary = host.visualThemeAt(time)
		var stage: String = str(theme.get("id", ["boot", "geometry", "unite", "objects", "isolation", "countdown", "execute", "love"][host.stageAt(time)]))
		var radius: float = 4.5 if stage in ["boot", "geometry", "unite", "objects", "resonance", "collapse", "final"] else 9.5
		var center: Vector3 = safeAnchor(time, side, radius)
		var ink: Color = theme["ink"]
		var accent: Color = theme["accent"]
		sceneCounts[stage] = int(sceneCounts.get(stage, 0)) + 1
		match stage:
			"boot":
				buildTerminal(chunk, center, frame, ink, accent, time)
			"geometry":
				buildGeometry(chunk, center, frame, ink, accent)
			"unite":
				buildSignals(chunk, center, frame, ink, accent)
			"objects", "resonance":
				buildStillLife(chunk, center, frame, ink, accent, time)
			"isolation":
				buildIsolation(chunk, center, frame, ink, accent)
			"machine", "countdown":
				buildExecution(chunk, center, frame, ink, accent)
			"execute", "love":
				buildStrings(chunk, center, frame, ink, accent, time)
			"collapse":
				buildCollapse(chunk, center, frame, ink, accent)
			"final":
				buildHeartGarden(chunk, center, frame, ink, accent)

func safeAnchor(time: float, side: float, radius: float) -> Vector3:
	var center: Vector3 = host.pointAt(time)
	var frame: Basis = host.frameAt(time)
	var candidate: Vector3 = center
	for distance: float in [9.0, 12.0, 15.0, 19.0, 24.0, 30.0]:
		candidate = center + frame.x * side * distance - Vector3.UP * 1.8
		if host.routeClearance(candidate) > radius + 1.2:
			return candidate
	return candidate

func block(chunk: int, anchor: Vector3, frame: Basis, local: Vector3, size: Vector3, color: Color, glow: bool = false) -> void:
	host.piece(chunk, "box", anchor + frame * local, size, color, frame, glow)

func beam(chunk: int, anchor: Vector3, frame: Basis, from: Vector3, to: Vector3, width: float, color: Color, glow: bool = false) -> void:
	var a: Vector3 = anchor + frame * from
	var b: Vector3 = anchor + frame * to
	var delta: Vector3 = b - a
	var up: Vector3 = Vector3.RIGHT if absf(delta.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP
	var orientation: Basis = Basis.looking_at(delta.normalized(), up)
	host.piece(chunk, "box", (a + b) * 0.5, Vector3(width, width, delta.length()), color, orientation, glow)

func ring(chunk: int, anchor: Vector3, frame: Basis, radius: float, color: Color, width: float = 0.09, height: float = 0.05, fraction: float = 1.0) -> void:
	for index: int in range(48):
		var first: float = float(index) * TAU * fraction / 48.0
		var last: float = float(index + 1) * TAU * fraction / 48.0
		beam(chunk, anchor, frame, Vector3(cos(first) * radius, height, sin(first) * radius), Vector3(cos(last) * radius, height, sin(last) * radius), width, color)

func board(chunk: int, anchor: Vector3, frame: Basis, size: Vector2, color: Color) -> void:
	block(chunk, anchor, frame, Vector3(0, -0.25, 0), Vector3(size.x, 0.35, size.y), color)

func buildTerminal(chunk: int, anchor: Vector3, frame: Basis, ink: Color, accent: Color, time: float) -> void:
	board(chunk, anchor, frame, Vector2(12, 17), Color("173b46"))
	for line: int in range(7):
		var z: float = float(line) * 2.1 - 6.1
		beam(chunk, anchor, frame, Vector3(-5.5, 0, z), Vector3(2.6, 0, z), 0.10, accent)
		beam(chunk, anchor, frame, Vector3(2.6, 0, z), Vector3(4.8, 0, z + 0.9), 0.10, accent)
		block(chunk, anchor, frame, Vector3(4.8, 0.08, z + 0.9), Vector3(0.65, 0.18, 0.65), ink, true)
	for index: int in range(5):
		var height: float = 0.45 + float((index + int(time)) % 4) * 0.25
		block(chunk, anchor, frame, Vector3(-3.6 + float(index) * 1.5, height * 0.5, 0), Vector3(0.8, height, 2.6), Color("258a98"))
		block(chunk, anchor, frame, Vector3(-3.6 + float(index) * 1.5, height + 0.05, 0), Vector3(0.45, 0.05, 1.9), ink)

func buildGeometry(chunk: int, anchor: Vector3, frame: Basis, ink: Color, accent: Color) -> void:
	board(chunk, anchor, frame, Vector2(18, 18), Color("d4e4dc"))
	for line: int in range(-4, 5):
		var shade: Color = Color("95b7b6")
		beam(chunk, anchor, frame, Vector3(float(line) * 2, 0, -8), Vector3(float(line) * 2, 0, 8), 0.035, shade)
		beam(chunk, anchor, frame, Vector3(-8, 0, float(line) * 2), Vector3(8, 0, float(line) * 2), 0.035, shade)
	ring(chunk, anchor, frame, 6.3, Color("257e93"), 0.16)
	ring(chunk, anchor, frame, 3.1, Color("257e93"), 0.09)
	beam(chunk, anchor, frame, Vector3(-8, 0.02, 0), Vector3(8, 0.02, 0), 0.12, Color("25404e"))
	beam(chunk, anchor, frame, Vector3(0, 0.02, -8), Vector3(0, 0.02, 8), 0.12, Color("25404e"))
	for index: int in range(4):
		var x: float = float(index) * 3.2 - 4.8
		block(chunk, anchor, frame, Vector3(x, 0.35, sin(float(index) * 1.7) * 5), Vector3(0.55, 0.7, 0.55), accent)

func buildSignals(chunk: int, anchor: Vector3, frame: Basis, ink: Color, accent: Color) -> void:
	board(chunk, anchor, frame, Vector2(15, 18), Color("173b67"))
	for band: int in range(2):
		var last: Vector3
		for index: int in range(49):
			var progress: float = float(index) / 48.0
			var point: Vector3 = Vector3(sin(progress * TAU * 1.5 + float(band) * PI) * 4.5 * (1.0 - progress * 0.6), 0.05, progress * 16.0 - 8.0)
			if index > 0:
				beam(chunk, anchor, frame, last, point, 0.22, ink if band == 0 else accent, true)
			last = point
	for side: float in [-1.0, 1.0]:
		block(chunk, anchor, frame, Vector3(side * 5.6, 0.8, -6), Vector3(1.4, 1.6, 2.4), Color("3e74ac"))
	block(chunk, anchor, frame, Vector3(0, 0.5, 7.5), Vector3(3.2, 1, 1.4), accent)

func buildStillLife(chunk: int, anchor: Vector3, frame: Basis, ink: Color, accent: Color, time: float) -> void:
	board(chunk, anchor, frame, Vector2(14, 15), Color("718d80"))
	for side: float in [-1.0, 1.0]:
		for leaf: int in range(5):
			var z: float = float(leaf) * 2.0 - 4.0
			var turn: Basis = frame * Basis(Vector3.UP, side * 0.7)
			host.piece(chunk, "box", anchor + frame * Vector3(side * 5.3, 0.12, z), Vector3(1.0, 0.15, 2.5), Color("afd3ac"), turn)
	for object: int in range(3):
		var local: Vector3 = Vector3(float(object) * 3.7 - 3.7, 0, sin(float(object) * 1.8) * 2.4)
		var objectColor: Color = Color("d7c5a5") if object == 1 else Color("7359a2")
		block(chunk, anchor, frame, local + Vector3.UP * 0.2, Vector3(2.4, 0.4, 3.0), objectColor)
		for rim: int in range(4):
			block(chunk, anchor, frame, local + Vector3(float(rim) * 0.55 - 0.8, 0.47, 0), Vector3(0.25, 0.06, 2.3), ink)
	if time > 88.0:
		ring(chunk, anchor, frame, 5.5, Color("352c57"), 0.25)
		for tooth: int in range(12):
			var angle: float = float(tooth) * TAU / 12.0
			block(chunk, anchor, frame, Vector3(cos(angle) * 5.7, 0.4, sin(angle) * 5.7), Vector3(0.7, 0.8, 0.7), accent)

func buildIsolation(chunk: int, anchor: Vector3, frame: Basis, ink: Color, accent: Color) -> void:
	for island: int in range(3):
		var local: Vector3 = Vector3(float(island) * 4.5 - 4.5, -float(island % 2) * 0.8, 0)
		block(chunk, anchor, frame, local, Vector3(3.3, 0.28, 12.0), Color("514d68"))
		for end: float in [-1.0, 1.0]:
			block(chunk, anchor, frame, local + Vector3(0, 1.8, end * 4.8), Vector3(2.7, 3.6, 0.16), Color("27273e"))
			block(chunk, anchor, frame, local + Vector3(0, 3.65, end * 4.8), Vector3(2.7, 0.10, 0.20), accent)
		for notch: int in range(5):
			block(chunk, anchor, frame, local + Vector3(0, 0.18, float(notch) * 2 - 4), Vector3(1.7, 0.06, 0.12), ink)

func buildExecution(chunk: int, anchor: Vector3, frame: Basis, ink: Color, accent: Color) -> void:
	board(chunk, anchor, frame, Vector2(16, 18), Color("611b2b"))
	for file: int in range(7):
		var z: float = float(file) * 2.2 - 6.8
		var height: float = 0.5 + float(file % 3) * 0.7
		block(chunk, anchor, frame, Vector3(0, height * 0.5, z), Vector3(13.0, height, 0.75), Color("b33442"))
		for code: int in range(4):
			var length: float = 1.0 + float((code + file) % 4) * 0.55
			block(chunk, anchor, frame, Vector3(float(code) * 3.0 - 4.8, height + 0.025, z), Vector3(length, 0.04, 0.13), ink)
	for side: float in [-1.0, 1.0]:
		block(chunk, anchor, frame, Vector3(side * 7.4, 2.8, 0), Vector3(0.45, 5.6, 16.0), accent)
		block(chunk, anchor, frame, Vector3(side * 7.4, 5.65, 0), Vector3(0.50, 0.1, 16.0), ink)

func buildStrings(chunk: int, anchor: Vector3, frame: Basis, ink: Color, accent: Color, time: float) -> void:
	board(chunk, anchor, frame, Vector2(16, 18), Color("d9d9d5") if time < 176.0 else Color("373b52"))
	var lineColor: Color = Color("888b92") if time < 176.0 else Color("8c91af")
	for line: int in range(-4, 5):
		beam(chunk, anchor, frame, Vector3(float(line) * 1.8, 0, -8), Vector3(float(line) * 1.8, 0, 8), 0.055, lineColor)
		beam(chunk, anchor, frame, Vector3(-7.2, 0, float(line) * 1.8), Vector3(7.2, 0, float(line) * 1.8), 0.055, lineColor)
	for string: int in range(7):
		var x: float = float(string) * 1.8 - 5.4
		beam(chunk, anchor, frame, Vector3(x, 5.5, -6), Vector3(x * 0.3, 0.25, 5), 0.055, accent)
		block(chunk, anchor, frame, Vector3(x * 0.3, 0.25, 5), Vector3(0.65, 0.4, 0.65), accent)
	block(chunk, anchor, frame, Vector3(0, 5.5, -6), Vector3(13.8, 0.22, 0.22), lineColor)

func buildHeartGarden(chunk: int, anchor: Vector3, frame: Basis, ink: Color, accent: Color) -> void:
	board(chunk, anchor, frame, Vector2(16, 17), Color("c89fa5"))
	for side: float in [-1.0, 1.0]:
		for index: int in range(4):
			var z: float = float(index) * 3.5 - 5.5
			var base: Vector3 = Vector3(side * 5.9, 0.05, z)
			beam(chunk, anchor, frame, base, base + Vector3(-side * 1.5, 0, 1.8), 0.10, Color("665269"))
			block(chunk, anchor, frame, base + Vector3(-side * 1.1, 0.15, 0.8), Vector3(1.2, 0.16, 0.45), Color("edccd0"))
	var last: Vector3
	for index: int in range(65):
		var angle: float = float(index) * TAU / 64.0
		var point: Vector3 = Vector3(pow(sin(angle), 3) * 4.7, 0.08, -(13*cos(angle)-5*cos(2*angle)-2*cos(3*angle)-cos(4*angle)) * 0.30)
		if index > 0:
			beam(chunk, anchor, frame, last, point, 0.25, Color("fff0d7"), true)
		last = point

func buildCollapse(chunk: int, anchor: Vector3, frame: Basis, ink: Color, accent: Color) -> void:
	for tile: int in range(15):
		var x: float = float(tile % 3) * 4.4 - 4.4
		var z: float = float(tile / 3) * 3.7 - 7.4
		var level: float = -float((tile * 7) % 5) * 0.48
		var local: Vector3 = Vector3(x, level, z)
		var tilt: Basis = frame * Basis(Vector3.UP, sin(float(tile) * 4.7) * 0.15)
		host.piece(chunk, "box", anchor + frame * local, Vector3(3.8, 0.22, 3.2), Color("9e6c7d") if tile % 3 else Color("dbc1bf"), tilt)
		block(chunk, anchor, frame, local + Vector3(0, 0.15, 0), Vector3(2.5, 0.06, 0.12), accent)
		block(chunk, anchor, frame, local + Vector3(-0.7, 0.15, 0.6), Vector3(1.1, 0.06, 0.12), ink)


