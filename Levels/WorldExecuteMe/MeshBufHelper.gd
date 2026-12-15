extends Object

class MeshBuf:
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()
	var count: int = 0
	var cap: int = 0
	var maxRadiusSq: float = 0.0

	func ensure(extra: int) -> void:
		var needed: int = count + extra
		if needed <= cap:
			return
		var newCap: int = maxi(needed, maxi(cap * 2, 192))
		verts.resize(newCap)
		norms.resize(newCap)
		cols.resize(newCap)
		cap = newCap

	func finalize() -> ArrayMesh:
		verts.resize(count)
		norms.resize(count)
		cols.resize(count)
		cap = count
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_COLOR] = cols
		var mesh: ArrayMesh = ArrayMesh.new()
		if count > 0:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh

var triangleCount: int = 0

func polygonAreaFast(polygon: PackedVector2Array) -> float:
	var n: int = polygon.size()
	if n < 3:
		return 0.0
	var o: Vector2 = polygon[0]
	var ox: float = o.x
	var oy: float = o.y
	var area: float = 0.0
	for i: int in range(1, n - 1):
		var a: Vector2 = polygon[i]
		var b: Vector2 = polygon[i + 1]
		area += (a.x - ox) * (b.y - oy) - (a.y - oy) * (b.x - ox)
	return area * 0.5

func triangulateFast(polygon: PackedVector2Array) -> PackedInt32Array:
	var n: int = polygon.size()
	if n < 3:
		return PackedInt32Array()
	if n == 3:
		return PackedInt32Array([0, 1, 2])
	var signVal: float = 0.0
	var convex: bool = true
	for i: int in range(n):
		var p0: Vector2 = polygon[i]
		var p1: Vector2 = polygon[(i + 1) % n]
		var p2: Vector2 = polygon[(i + 2) % n]
		var crossVal: float = (p1.x - p0.x) * (p2.y - p1.y) - (p1.y - p0.y) * (p2.x - p1.x)
		if absf(crossVal) > 0.000001:
			if signVal == 0.0:
				signVal = 1.0 if crossVal > 0.0 else -1.0
			elif (crossVal > 0.0 and signVal < 0.0) or (crossVal < 0.0 and signVal > 0.0):
				convex = false
				break
	if convex and signVal != 0.0:
		var tris: PackedInt32Array = PackedInt32Array()
		tris.resize((n - 2) * 3)
		var w: int = 0
		for i: int in range(1, n - 1):
			tris[w] = 0
			tris[w + 1] = i
			tris[w + 2] = i + 1
			w += 3
		return tris
	var local: PackedVector2Array = PackedVector2Array()
	local.resize(n)
	var origin: Vector2 = polygon[0]
	for i: int in range(n):
		local[i] = polygon[i] - origin
	return Geometry2D.triangulate_polygon(local)

func bufQuad(buf: MeshBuf, v0: Vector3, v1: Vector3, v2: Vector3, v3: Vector3, nrm: Vector3, c0: Color, c1: Color) -> void:
	buf.ensure(6)
	var verts: PackedVector3Array = buf.verts
	var norms: PackedVector3Array = buf.norms
	var cols: PackedColorArray = buf.cols
	var w: int = buf.count
	verts[w] = v0; norms[w] = nrm; cols[w] = c0
	verts[w + 1] = v1; norms[w + 1] = nrm; cols[w + 1] = c0
	verts[w + 2] = v2; norms[w + 2] = nrm; cols[w + 2] = c1
	verts[w + 3] = v0; norms[w + 3] = nrm; cols[w + 3] = c0
	verts[w + 4] = v2; norms[w + 4] = nrm; cols[w + 4] = c1
	verts[w + 5] = v3; norms[w + 5] = nrm; cols[w + 5] = c1
	buf.verts = verts
	buf.norms = norms
	buf.cols = cols
	buf.count = w + 6
	triangleCount += 2

func bufBox(buf: MeshBuf, center: Vector3, size: Vector3, color: Color, basis: Basis = Basis.IDENTITY) -> void:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var p000: Vector3 = center + basis * Vector3(-hx, -hy, -hz)
	var p100: Vector3 = center + basis * Vector3(hx, -hy, -hz)
	var p110: Vector3 = center + basis * Vector3(hx, hy, -hz)
	var p010: Vector3 = center + basis * Vector3(-hx, hy, -hz)
	var p001: Vector3 = center + basis * Vector3(-hx, -hy, hz)
	var p101: Vector3 = center + basis * Vector3(hx, -hy, hz)
	var p111: Vector3 = center + basis * Vector3(hx, hy, hz)
	var p011: Vector3 = center + basis * Vector3(-hx, hy, hz)
	var dark: Color = color.darkened(0.15)
	var bot: Color = color.darkened(0.45)
	var nx: Vector3 = basis.x.normalized()
	var ny: Vector3 = basis.y.normalized()
	var nz: Vector3 = basis.z.normalized()
	bufQuad(buf, p010, p110, p111, p011, ny, color, color)
	bufQuad(buf, p001, p101, p100, p000, -ny, bot, bot)
	bufQuad(buf, p101, p001, p011, p111, nz, dark, color)
	bufQuad(buf, p000, p100, p110, p010, -nz, dark, color)
	bufQuad(buf, p100, p101, p111, p110, nx, dark, color)
	bufQuad(buf, p001, p000, p010, p011, -nx, dark, color)

func bufBeam(buf: MeshBuf, from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var delta: Vector3 = to - from
	var length: float = delta.length()
	if length < 0.002:
		return
	var dir: Vector3 = delta / length
	var upVec: Vector3 = Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.96 else Vector3.UP
	var b: Basis = Basis.looking_at(dir, upVec)
	bufBox(buf, (from + to) * 0.5, Vector3(width, width, length), color, b)

func bufPrism3D(buf: MeshBuf, baseCenter: Vector3, rBot: float, rTop: float, height: float, sides: int, color: Color, basis: Basis = Basis.IDENTITY) -> void:
	var n: int = maxi(3, sides)
	var dark: Color = color.darkened(0.12)
	var capBot: Color = color.darkened(0.42)
	var upN: Vector3 = basis.y.normalized()
	var botPts: Array[Vector3] = []
	var topPts: Array[Vector3] = []
	for i: int in range(n):
		var a: float = float(i) * TAU / float(n)
		var ca: float = cos(a)
		var sa: float = sin(a)
		botPts.append(baseCenter + basis * Vector3(ca * rBot, 0.0, sa * rBot))
		topPts.append(baseCenter + basis * Vector3(ca * rTop, height, sa * rTop))
	for i: int in range(n):
		var j: int = (i + 1) % n
		var b0: Vector3 = botPts[i]
		var b1: Vector3 = botPts[j]
		var t1: Vector3 = topPts[j]
		var t0: Vector3 = topPts[i]
		var nrm: Vector3 = (t0 - b0).cross(b1 - b0)
		nrm = nrm.normalized() if nrm.length_squared() > 1e-6 else upN
		bufQuad(buf, b0, b1, t1, t0, nrm, dark, color)
	buf.ensure((n - 2) * 6)
	var verts: PackedVector3Array = buf.verts
	var norms: PackedVector3Array = buf.norms
	var cols: PackedColorArray = buf.cols
	var w: int = buf.count
	if rTop > 0.002:
		for i: int in range(1, n - 1):
			verts[w] = topPts[0]; norms[w] = upN; cols[w] = color
			verts[w + 1] = topPts[i]; norms[w + 1] = upN; cols[w + 1] = color
			verts[w + 2] = topPts[i + 1]; norms[w + 2] = upN; cols[w + 2] = color
			w += 3
			triangleCount += 1
	if rBot > 0.002:
		for i: int in range(1, n - 1):
			verts[w] = botPts[0]; norms[w] = -upN; cols[w] = capBot
			verts[w + 1] = botPts[i + 1]; norms[w + 1] = -upN; cols[w + 1] = capBot
			verts[w + 2] = botPts[i]; norms[w + 2] = -upN; cols[w + 2] = capBot
			w += 3
			triangleCount += 1
	buf.verts = verts
	buf.norms = norms
	buf.cols = cols
	buf.count = w

func bufRing3D(buf: MeshBuf, center: Vector3, radius: float, tube: float, segs: int, color: Color, vertical: bool = false, startAng: float = 0.0, endAng: float = TAU, basis: Basis = Basis.IDENTITY) -> void:
	var n: int = maxi(6, segs)
	for i: int in range(n):
		var a0: float = lerpf(startAng, endAng, float(i) / float(n))
		var a1: float = lerpf(startAng, endAng, float(i + 1) / float(n))
		var p0: Vector3 = Vector3(cos(a0) * radius, sin(a0) * radius, 0.0) if vertical else Vector3(cos(a0) * radius, 0.0, sin(a0) * radius)
		var p1: Vector3 = Vector3(cos(a1) * radius, sin(a1) * radius, 0.0) if vertical else Vector3(cos(a1) * radius, 0.0, sin(a1) * radius)
		bufBeam(buf, center + basis * p0, center + basis * p1, tube, color)

func bufFlatPoly(buf: MeshBuf, poly2D: PackedVector2Array, thickness: float, color: Color, basis: Basis = Basis.IDENTITY, offset: Vector3 = Vector3.ZERO) -> void:
	var n: int = poly2D.size()
	if n < 3:
		return
	var tris: PackedInt32Array = triangulateFast(poly2D)
	var ccw: bool = polygonAreaFast(poly2D) > 0.0
	var hz: float = thickness * 0.5
	var fN: Vector3 = basis.z.normalized()
	var dark: Color = color.darkened(0.28)
	buf.ensure(tris.size() * 2 + n * 6)
	var verts: PackedVector3Array = buf.verts
	var norms: PackedVector3Array = buf.norms
	var cols: PackedColorArray = buf.cols
	var w: int = buf.count
	for ti: int in range(0, tris.size(), 3):
		var a2: Vector2 = poly2D[tris[ti]]
		var b2: Vector2 = poly2D[tris[ti + 1]]
		var c2: Vector2 = poly2D[tris[ti + 2]]
		if (b2 - a2).cross(c2 - a2) > 0.0:
			var swap: Vector2 = a2
			a2 = c2
			c2 = swap
		var fa: Vector3 = offset + basis * Vector3(a2.x, a2.y, hz)
		var fb: Vector3 = offset + basis * Vector3(b2.x, b2.y, hz)
		var fc: Vector3 = offset + basis * Vector3(c2.x, c2.y, hz)
		verts[w] = fa; norms[w] = fN; cols[w] = color
		verts[w + 1] = fb; norms[w + 1] = fN; cols[w + 1] = color
		verts[w + 2] = fc; norms[w + 2] = fN; cols[w + 2] = color
		w += 3
		var ba: Vector3 = offset + basis * Vector3(c2.x, c2.y, -hz)
		var bb: Vector3 = offset + basis * Vector3(b2.x, b2.y, -hz)
		var bc: Vector3 = offset + basis * Vector3(a2.x, a2.y, -hz)
		verts[w] = ba; norms[w] = -fN; cols[w] = dark
		verts[w + 1] = bb; norms[w + 1] = -fN; cols[w + 1] = dark
		verts[w + 2] = bc; norms[w + 2] = -fN; cols[w + 2] = dark
		w += 3
		triangleCount += 2
	buf.verts = verts
	buf.norms = norms
	buf.cols = cols
	buf.count = w
	for i: int in range(n):
		var j: int = (i + 1) % n
		var p0: Vector2 = poly2D[i if ccw else j]
		var p1: Vector2 = poly2D[j if ccw else i]
		var vf0: Vector3 = offset + basis * Vector3(p0.x, p0.y, hz)
		var vf1: Vector3 = offset + basis * Vector3(p1.x, p1.y, hz)
		var vb1: Vector3 = offset + basis * Vector3(p1.x, p1.y, -hz)
		var vb0: Vector3 = offset + basis * Vector3(p0.x, p0.y, -hz)
		var en: Vector3 = (vb0 - vf0).cross(vf1 - vf0)
		en = en.normalized() if en.length_squared() > 1e-6 else fN
		bufQuad(buf, vf0, vf1, vb1, vb0, en, color, dark)

func attachMacroBuf(parent: Node3D, nodeName: String, buf: MeshBuf, mat: Material, visEnd: float = 168.0) -> MeshInstance3D:
	if buf.count <= 0:
		return null
	var view: MeshInstance3D = MeshInstance3D.new()
	view.name = nodeName
	view.mesh = buf.finalize()
	view.material_override = mat
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.visibility_range_end = visEnd
	view.visibility_range_end_margin = 18.0
	parent.add_child(view)
	return view
