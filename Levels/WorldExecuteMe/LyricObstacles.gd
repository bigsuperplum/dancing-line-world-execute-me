extends RefCounted

const Relief = preload("res://Levels/WorldExecuteMe/MemoryStage.gd").Relief
const X: Vector3 = Vector3.RIGHT
const Y: Vector3 = Vector3.UP
const Z: Vector3 = Vector3.BACK
const INK: Color = Color("192942")
const STEEL: Color = Color("53708c")
const ENAMEL: Color = Color("236075")
const JADE: Color = Color("52cfc1")
const GLASS: Color = Color("acf4ed")
const BRASS: Color = Color("d59555")
const IVORY: Color = Color("fff0ce")
const WINE: Color = Color("50283f")
const RED: Color = Color("cd4153")
const BLUSH: Color = Color("ff9a88")
const GRAPHITE: Color = Color("332939")

static func motif(t: float, crossing: bool) -> String:
	if t < 1.89: return "PowerRelay"
	if t < 3.93: return "Shield"
	if t < 7.56: return "Chip"
	if t < 11.22: return "Register"
	if t < 29.81: return "City"
	if t < 33.52: return "Pyramid"
	if t < 37.28: return "Compass"
	if t < 40.83: return "Sine"
	if t < 44.55: return "Infinity"
	if t < 49.78: return "Coil"
	if t < 51.72: return "Rotor"
	if t < 57.18: return "Column"
	if t < 66.76: return "Piano"
	if t < 70.09: return "Terminal"
	if t < 74.39: return "Cage"
	if t < 96.14: return "Sun"
	if t < 122.05: return "Fragments"
	if t < 125.75: return "BrokenHeart"
	if t < 134.0: return "Fault"
	if t < 147.8: return "Processor"
	if t < 158.95:
		if crossing: return "CardClamp"
		if t < 151.59: return "Card"
		if t < 155.28: return "TornCard"
		return "Die"
	if t < 164.5: return "Counter"
	if t < 170.12: return "Reel"
	if t < 173.47: return "Rewind"
	if t < 182.02: return "Book"
	if t < 185.54: return "OpenBook"
	if t < 189.97: return "Letter"
	if t < 192.02: return "HeartLock"
	return "Enter"

# Local unit footprint, with the long edge along X. The collision box supplies the scale.
static func sculpt(kind: String) -> ArrayMesh:
	var m: Relief = Relief.new()
	# Grounded dark contact-shadow plinth on all non-card lethal route obstacles so they read unmistakably as solid hazards.
	if kind not in ["Card", "TornCard", "CardClamp", "Die", "Enter"]:
		m.block(Y * 0.014, Vector3(1.10, 0.028, 1.10), Color("0a0f1c"))
	match kind:
		"PowerRelay":
			m.block(Y*0.27,Vector3(1,0.54,1),ENAMEL)
			for side: int in [-1,1]:
				m.block(X*side*0.42+Y*0.64,Vector3(0.16,0.3,0.8),BRASS)
			m.drum(Y*0.54,0.335,0.2,INK,8)
			m.drum(Y*0.74,0.3,0.26,GLASS,8,0.52)
		"Shield":
			m.block(Y*0.31,Vector3(1,0.62,1),INK)
			var rim: Array[Vector3] = [Vector3(-0.46,0.68,-0.4),Vector3(0.46,0.68,-0.4),Vector3(0.42,0.72,0.08),Vector3(0,0.74,0.48),Vector3(-0.42,0.72,0.08)]
			for k: int in range(5):
				var a: Vector3 = rim[k]
				var b: Vector3 = rim[(k+1)%5]
				m.facet(a,b,Y*1.0,[ENAMEL,JADE,ENAMEL,JADE,STEEL][k])
				m.panel(a,b,b-Y*0.14,a-Y*0.14,BRASS)
		"Chip","Processor":
			var warm: bool = kind == "Processor"
			m.block(Y*0.24,Vector3(1,0.48,1),WINE if warm else ENAMEL)
			m.block(Y*0.62,Vector3(0.72,0.44,0.88),GRAPHITE if warm else INK)
			for side: int in [-1,1]:
				for pin: int in [-1,0,1]:
					m.block(Vector3(side*0.42,0.586,pin*0.29),Vector3(0.16,0.21,0.135),BRASS)
			m.block(Y*0.91,Vector3(0.46,0.14,0.5),RED if warm else JADE)
			m.block(Y*0.99,Vector3(0.31,0.02,0.34),WINE if warm else ENAMEL)
		"Register","Terminal","Counter":
			var cell: Color = JADE if kind == "Register" else (Color("84d695") if kind == "Terminal" else BLUSH)
			m.block(Y*0.285,Vector3(1,0.57,1),WINE if kind == "Counter" else INK)
			for i: int in range(3):
				var h: float = 0.2+0.115*i
				m.block(Vector3((i-1)*0.31,0.57+h*0.5,0),Vector3(0.255,h,0.75),cell.darkened(0.18*(2-i)))
		"City","Fragments":
			var erased: bool = kind == "Fragments"
			m.block(Y*0.235,Vector3(1,0.47,1),WINE if erased else INK)
			for i: int in range(4):
				var height: float = [0.74,0.58,1.0,0.84][i]
				if erased and i == 1: continue
				var p: Vector3 = X*(-0.24 if i%2 else 0.24)+Z*(-0.24 if i<2 else 0.24)
				m.block(p+Y*(height+0.41)*0.5,Vector3(0.423,height-0.53,0.423),RED if erased else ENAMEL)
				m.block(p+Y*(height-0.03),Vector3(0.423,0.06,0.423),BLUSH if erased else (IVORY if i==2 else JADE))
		"Pyramid":
			m.block(Y*0.27,Vector3(1,0.54,1),INK)
			var first: Vector3 = Vector3(0.42,0.54,0.42)
			for i: int in range(4):
				var next: Vector3 = Vector3(-first.z,0.54,first.x)
				m.facet(first,next,Y,ENAMEL if i%2 else STEEL)
				m.beam(first,Y*0.96,0.055,GLASS)
				m.drum(first,0.074,0.1,BRASS,6)
				first = next
		"Compass","Rotor","Sun":
			m.block(Y*0.31,Vector3.ONE-Y*0.38,ENAMEL if kind=="Compass" else INK)
			m.drum(Y*0.62,0.465,0.16,BRASS if kind=="Sun" else STEEL,16)
			m.drum(Y*0.78,0.38,0.06,IVORY if kind!="Rotor" else INK,16)
			if kind == "Rotor":
				for i: int in range(3):
					var dir: Vector3 = X.rotated(Y,i*TAU/3.0)
					m.facet(Y*0.85,Y*0.87+dir*0.36,Y*0.97+dir.rotated(Y,1.15)*0.33,JADE)
			else:
				m.facet(Y*0.85-Z*0.34,Y*0.86+X*0.14,Y*0.86-X*0.14,RED)
				m.facet(Y*0.85+Z*0.34,Y*0.86+X*0.14,Y*0.86-X*0.14,ENAMEL)
			m.drum(Y*0.85,0.092,0.15,BRASS,8)
		"Sine","Infinity":
			m.block(Y*0.32,Vector3(1,0.64,1),INK)
			var prev: Vector3
			for i: int in range(21):
				var u: float = i/20.0
				var x: float = 0.87*(u-0.5) if kind=="Sine" else 0.43*cos(TAU*u)
				var z: float = 0.275*sin(TAU*u*(1 if kind=="Sine" else 2))
				var point: Vector3 = Vector3(x,0.8224+0.124*sin(TAU*u),z)
				if i>0: m.beam(prev,point,0.107,GLASS if i<=10 else JADE)
				prev = point
		"Coil","Cage":
			m.block(Y*0.26,Vector3(1,0.52,1),INK)
			m.block(Y*0.68,Vector3(0.98,0.32,0.56),ENAMEL)
			for i: int in range(4):
				m.block(Vector3((i-1.5)*0.24,0.76,0),Vector3(0.117,0.48,0.8),BRASS if kind=="Coil" else JADE)
		"Column":
			m.block(Y*0.18,Vector3(1,0.36,1),Color("ab8470"))
			m.block(Y*0.43,Vector3(0.86,0.14,0.86),IVORY)
			m.drum(Y*0.5,0.33,0.4,Color("c89a74"),12,0.86)
			m.block(Y*0.95,Vector3(0.73,0.1,0.73),IVORY)
		"Piano":
			m.block(Y*0.315,Vector3(1,0.63,1),WINE)
			for i: int in [-1,0,1]:
				m.block(Vector3(i*0.32,0.71,0),Vector3(0.29,0.16,0.94),IVORY)
			for side: int in [-1,1]:
				m.block(Vector3(side*0.16,0.895,0.204),Vector3(0.16,0.21,0.54),INK)
		"BrokenHeart","HeartLock","Letter":
			m.block(Y*0.325,Vector3(1,0.65,1),WINE)
			if kind == "Letter":
				m.block(Y*0.69,Vector3(0.942,0.08,0.94),IVORY)
				m.facet(Vector3(-0.47,0.74,0.47),Vector3(0.47,0.74,0.47),Vector3(0,0.775,-0.17),BLUSH)
			for side: int in [-1,1]:
				var r: float = 0.095 if kind=="Letter" else 0.186
				var gap: float = 0.09 if kind=="BrokenHeart" else 0.0
				var lobe: Vector3 = X*side*(gap+r)+Z*r*0.74
				var tip: Vector3 = X*side*gap-Z*r*2.24
				m.drum(lobe+Y*0.68,r,0.25,RED,10)
				var peak: Vector3 = lobe+Y
				var outer: Vector3 = lobe+X*side*r+Y*0.93
				var inner: Vector3 = X*side*gap+Y*0.93
				m.facet(peak,outer,tip+Y*0.93,RED)
				m.facet(peak,inner,tip+Y*0.93,BLUSH)
				m.panel(outer,tip+Y*0.93,tip+Y*0.77,outer-Y*0.16,RED.darkened(0.25))
			if kind == "HeartLock":
				for side: int in [-1,1]:
					m.block(Vector3(0.437*side,0.787,0),Vector3(0.125,0.274,0.89),BRASS)
		"Fault","CardClamp","Die":
			m.block(Y*0.27,Vector3(1,0.54,1),GRAPHITE)
			for side: int in [-1,1]:
				var x: Vector3 = X*side
				m.block(x*0.367+Y*0.679,Vector3(0.266,0.278,0.976),WINE)
				m.block(x*0.32+Y*0.909,Vector3(0.36,0.182,0.91),RED if kind!="Die" else STEEL)
				if kind=="Fault":
					m.block(x*0.155+Y*0.745,Vector3(0.139,0.41,0.21),BRASS)
				else:
					for j: int in [-1,1]:
						m.block(x*0.139+Z*j*0.24+Y*0.839,Vector3(0.168,0.16,0.23),BLUSH if kind=="CardClamp" else IVORY)
		"Card","TornCard":
			m.block(Y*0.285,Vector3(1,0.57,1),WINE)
			m.block(Y*0.66,Vector3(0.98,0.18,0.94),RED)
			m.block(Y*0.866-Z*0.103,Vector3(0.91,0.232,0.654),IVORY)
			for i: int in [-1,0,1]:
				if kind=="Card" or i==-1:
					m.block(X*i*0.303+Z*0.328+Y*0.866,Vector3(0.303,0.232,0.208),IVORY)
				for row: int in [-1,1]:
					m.block(X*i*0.276+Z*(row*0.147-0.084)+Y*0.991,Vector3(0.146,0.018,0.156),WINE)
		"Reel":
			m.block(Y*0.26,Vector3(1,0.52,1),ENAMEL)
			m.drum(Y*0.52,0.468,0.245,GRAPHITE,16)
			m.drum(Y*0.765,0.48,0.21,Color("ca99a5"),16)
			for i: int in range(5):
				m.drum(X.rotated(Y,i*TAU/5.0)*0.291+Y*0.975,0.104,0.025,GRAPHITE,8)
			m.drum(Y*0.975,0.078,0.025,IVORY,8)
		"Rewind":
			m.block(Y*0.341,Vector3(1,0.682,1),ENAMEL)
			for i: int in [-1,1]:
				var offset: Vector3 = X*i*0.22
				var p: Vector3 = offset+Vector3(-0.205,0.855,0)
				var q: Vector3 = offset+Vector3(0.177,1.0,0.371)
				var s: Vector3 = offset+Vector3(0.177,1.0,-0.371)
				m.facet(p,q,s,GLASS)
				m.panel(q,s,s-Y*0.312,q-Y*0.312,JADE)
				m.facet(p,q,q-Y*0.312,STEEL)
				m.facet(p,s,s-Y*0.312,STEEL)
		"Book","OpenBook":
			var cover: Color = WINE if kind=="Book" else ENAMEL
			m.block(Y*0.26,Vector3(1,0.52,1),cover)
			m.block(Y*0.64,Vector3(0.942,0.24,0.916),IVORY)
			if kind=="Book":
				m.block(Y*0.87,Vector3(1,0.22,1),RED)
				m.block(X*0.351+Y*0.749,Vector3(0.286,0.497,1),WINE)
				m.facet(Vector3(-0.35,0.99,0.47),Vector3(-0.16,0.99,0.47),Vector3(-0.255,0.99,0.146),IVORY)
			else:
				for i: int in [-1,1]:
					var lip: Vector3 = X*i*0.455+Y
					m.panel(Y*0.771-Z*0.45,lip-Z*0.45,lip+Z*0.45,Y*0.771+Z*0.45,IVORY if i<0 else Color("f4d0ab"))
					m.panel(lip-Z*0.45,lip+Z*0.45,lip+Z*0.45-Y*0.24,lip-Z*0.45-Y*0.24,BRASS)
					for side: int in [-1,1]:
						var edge: Vector3 = lip+Z*0.45*side
						m.facet(Y*0.76+Z*0.45*side,edge,edge-Y*0.23,Color("d6af87"))
		"Enter":
			m.block(Y*0.31,Vector3(1,0.62,1),WINE)
			m.block(Y*0.79,Vector3(0.91,0.34,0.92),IVORY)
			m.block(Vector3(0.21,0.98,0.14),Vector3(0.133,0.04,0.463),RED)
			m.block(Vector3(0.04,0.98,-0.031),Vector3(0.46,0.04,0.121),RED)
			m.facet(Vector3(-0.355,0.991,-0.031),Vector3(-0.115,0.991,0.178),Vector3(-0.115,0.991,-0.24),RED)
		"FeedRoller","Socket","Escapement","KeySwitch":
			m.block(Y*0.256,Vector3(1,0.512,1),Color("193647") if kind=="FeedRoller" else INK)
			var rubber: Color = JADE if kind=="FeedRoller" else STEEL
			for side: int in [-1,1]:
				m.block(X*side*0.418+Y*0.68,Vector3(0.164,0.336,0.914),rubber)
			if kind=="FeedRoller" or kind=="Escapement":
				for i: int in range(6):
					var a: float = PI*i/6
					var b: float = PI*(i+1)/6
					var p: Vector3 = Y*(0.51+sin(a)*0.49)+Z*cos(a)*0.426
					var q: Vector3 = Y*(0.51+sin(b)*0.49)+Z*cos(b)*0.426
					var rollerCol: Color = GLASS.darkened(absf(i-2.5)*0.12) if kind=="FeedRoller" else Color("b89583").darkened(absf(i-2.5)*0.175)
					m.panel(p-X*0.336,p+X*0.336,q+X*0.336,q-X*0.336,rollerCol)
			else:
				for i: int in [-1,1]:
					m.block(X*i*0.152+Y*0.756,Vector3(0.237,0.488,0.692),RED if kind=="KeySwitch" else ENAMEL)
	return m.finish()
