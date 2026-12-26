extends Node3D
const S = preload("res://shapes.gd")
const R = preload("res://rules.gd")
const Finery=preload("res://finery.gd")
var outfit:=0
var costume:Finery
const GOLD := Color("ffba36")
const IVORY := Color("fff3d2")
const INK := Color("392339")
const LEATHER := Color("623243")
var body: Node3D
var head: Node3D
var arm: Node3D
var weapon: Node3D
var feet := []
var eyes := []
var outlines := []
var outline: ShaderMaterial
var halo: MeshInstance3D
var hovered := false
var id: int
var role: int
var side: int
var suit: Color
var shade: Color
var accent: Color
var swing := 0.0
var hurt := 0.0
var landing := 0.0
var death := 0.0
var lift := 0.0
var facing := 0.0
var shadow: Node3D
var accessory: Node3D
var charm_id:=-1
var crowned:=false
var showcase:=false

func dress(item:int, veteran:bool) -> void:
	if item==charm_id and crowned==veteran: return
	if accessory: accessory.free()
	charm_id=item
	crowned=veteran
	accessory=S.node(self)
	if veteran:
		S.ring(accessory,Vector3(0,0.111,0),0.34,0.018,GOLD,0.45)
	if item<0: return
	var hue:Color=preload("res://collection.gd").ITEMS[item][3]
	var gem:=S.node(accessory,Vector3(0,0.107,0.338))
	gem.rotation.x=-0.72
	S.cyl(gem,Vector3.ZERO,0.081,0.038,GOLD,1,8).rotation.x=PI/2
	S.star(gem,Vector3(0,0,0.022),0.089,hue,0.53,4)
	S.ring(accessory,Vector3(0,0.044,0),0.401,0.015,hue,0.73)

func build(i: int, kind: int = -1, look:=0) -> void:
	id = i
	role = R.ROLES[i] if kind<0 else kind
	side = int(id>=3)
	suit = Color("187cd8" if side==0 else "ed4436")
	shade = Color("253b7a" if side==0 else "8f2943")
	accent = Color("24ead9" if side==0 else "ff7254")
	shadow = S.node(self)
	for j in 4:
		S.cyl(shadow,Vector3(0,0.006+j*0.001,0),0.437-j*0.037,0.001,Color("30314922"))
	halo = S.ring(self,Vector3(0,0.04,0),0.415,0.025,Color("fff684"),0.94)
	halo.hide()
	S.cyl(self,Vector3(0,0.04,0),0.396,0.058,shade,0.98,36)
	S.ring(self,Vector3(0,0.072,0),0.355,0.038,accent,0.37)
	S.cyl(self,Vector3(0,0.075,0),0.349,0.044,suit,1.0,32)
	S.cyl(self,Vector3(0,0.1,0),0.31,0.013,shade,1.0,32)
	# Keep the friendly base blue even when clothing uses another palette.
	if side==0 and role<=R.EMBER and look>0 and look<Finery.W.NAMES.size():
		outfit=look
		costume=Finery.new(outfit)
		suit=costume.base
		shade=costume.shade
		accent=costume.gem
	body = S.node(self,Vector3(0,0.105,0))
	for k in [-1,1]:
		var foot := S.node(body,Vector3(0.118*k,0,0))
		feet.append(foot)
		S.ball(foot,Vector3(0,0.085,0.038),Vector3(0.188,0.154,0.226),LEATHER)
		S.cyl(foot,Vector3(0,0.143,0),0.081,0.067,GOLD)
	S.ball(body,Vector3(0,0.293,0),Vector3(0.48,0.449,0.389),suit)
	S.cyl(body,Vector3(0,0.231,0),0.224,0.087,shade,0.95)
	S.box(body,Vector3(0,0.238,0.215),Vector3(0.117,0.091,0.05),GOLD,0.018)
	S.ball(body,Vector3(0,0.365,-0.14),Vector3(0.56,0.358,0.257),shade).rotation.x = 0.47
	S.ring(body,Vector3(0,0.414,0),0.188,0.064,costume.trim if costume else Color("ff9c34" if side==0 else "ffce5a"))
	S.star(body,Vector3(0,0.387,0.208),0.063,GOLD)
	head = S.node(body,Vector3(0,0.677,0))
	_face()
	arm = S.node(body,Vector3(-0.246,0.357,0.04))
	S.ball(arm,Vector3(-0.031,-0.025,0.031),Vector3(0.198,0.223,0.201),shade)
	S.ball(arm,Vector3(-0.068,-0.057,0.139),Vector3(0.156,0.157,0.167),IVORY)
	weapon = S.node(arm,Vector3(-0.085,-0.051,0.156))
	match role:
		R.GUARD: _knight()
		R.RANGER: _wizard()
		R.AXE: _viking()
		R.BLOOM: _florist()
		R.EMBER: _firefox()
		R.KING: _monarch()
		R.HARE: _hare()
		R.STAG: _stag()
	if costume: costume.mount(head,body,weapon)
	S.fuse(body)
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, cull_front, skip_vertex_transform;
void vertex(){
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX,1.0)).xyz + normalize(MODELVIEW_NORMAL_MATRIX*NORMAL)*0.018;
}
void fragment(){ ALBEDO = vec3(1.0,0.94,0.35); }
"""
	outline = ShaderMaterial.new()
	outline.shader = shader
	outlines = body.find_children("*","MeshInstance3D",true,false)
	reset()

func _face() -> void:
	S.ball(head,Vector3(0,0,-0.05),Vector3(0.704,0.644,0.62),shade)
	S.ball(head,Vector3(0,-0.03,0.076),Vector3(0.641,0.518,0.523),Color("ffe2b5") if role == R.GUARD else IVORY)
	for k in [-1,1]:
		var eye := S.node(head,Vector3(0.115*k,-0.032,0.311))
		eye.rotation.y = k*0.29
		eyes.append(eye)
		S.ball(eye,Vector3.ZERO,Vector3(0.066,0.104,0.037),INK)
		S.ball(eye,Vector3(-0.009,0.021,0.019),Vector3(0.022,0.024,0.009),Color.WHITE,0.36,10)
		S.ball(head,Vector3(0.187*k,-0.091,0.274),Vector3(0.099,0.055,0.02),Color("ff957e")).rotation.y = 0.59*k
		S.ball(head,Vector3(0.019*k,-0.104,0.324),Vector3(0.052,0.021,0.018),INK).rotation.z = 0.39*k

func _knight() -> void:
	# A pair of wings on the helmet, an acorn sprout and a brass-rimmed shield.
	S.ball(head,Vector3(0,0.122,-0.018),Vector3(0.744,0.574,0.68),suit)
	S.ball(head,Vector3(0,0.143,0.019),Vector3(0.143,0.552,0.639),GOLD)
	S.ball(head,Vector3(0,0.126,0.087),Vector3(0.731,0.104,0.586),GOLD)
	S.star(head,Vector3(0,0.16,0.382),0.085,IVORY)
	for k in [-1,1]:
		S.ball(head,Vector3(k*0.303,-0.016,0.042),Vector3(0.148,0.341,0.33),suit)
		S.ball(head,Vector3(k*0.328,-0.069,0.174),Vector3(0.071,0.075,0.07),GOLD)
		for j in 2:
			S.ball(head,Vector3(k*(0.331+0.025*j),0.116+0.074*j,0.078),Vector3(0.095,0.207+0.045*j,0.117),IVORY).rotation.z = -k*0.83
	if not costume:
		S.ball(head,Vector3(0,0.409,0),Vector3(0.176,0.107,0.166),GOLD)
		for k in [-1,1]:
			S.ball(head,Vector3(0.083*k,0.498+0.018*k,0),Vector3(0.105,0.226,0.096),Color("a5e83d" if k==1 else "66c638")).rotation.z = -0.97*k
	var shield := S.node(body,Vector3(0.272,0.31,0.199))
	shield.rotation = Vector3(-0.42,0.36,0)
	S.ball(shield,Vector3.ZERO,Vector3(0.462,0.462,0.176),GOLD)
	S.ball(shield,Vector3(0,0,0.031),Vector3(0.387,0.387,0.153),shade)
	S.ball(shield,Vector3(0,0,0.055),Vector3(0.329,0.329,0.128),suit)
	S.star(shield,Vector3(0,0,0.124),0.133,GOLD,0.25)
	if costume: S.star(shield,Vector3(0,0,0.157),0.077,accent,0.36,4)
	for i in 8:
		S.ball(shield,Vector3(0.207*sin(i*PI/4),0.207*cos(i*PI/4),0.043),Vector3.ONE*0.026,IVORY,0,8)
	weapon.rotation.z = 0.32
	S.cyl(weapon,Vector3.ZERO,0.034,0.302,LEATHER)
	S.ball(weapon,Vector3(0,-0.148,0),Vector3.ONE*0.086,GOLD)
	S.box(weapon,Vector3(0,0.119,0),Vector3(0.245,0.062,0.08),GOLD,0.026)
	S.ball(weapon,Vector3(0,0.122,0.04),Vector3.ONE*0.076,accent,0.19)
	S.box(weapon,Vector3(0,0.305,0),Vector3(0.128,0.331,0.073),Color("d3f4ff"),0.027)
	S.cyl(weapon,Vector3(0,0.506,0),0.084,0.125,Color("d3f4ff"),0.05,4)
	S.box(weapon,Vector3(0,0.317,0.034),Vector3(0.035,0.36,0.021),Color.WHITE,0.01)

func _wizard() -> void:
	var hat:=suit if costume else Color("7354c9" if side==0 else "be3864")
	S.cyl(body,Vector3(0,0.262,0),0.28,0.257,hat,0.59)
	S.ring(body,Vector3(0,0.151,0),0.265,0.025,GOLD)
	S.ball(body,Vector3(0.254,0.311,0.066),Vector3(0.165,0.248,0.201),hat)
	S.ball(body,Vector3(0.265,0.234,0.134),Vector3(0.154,0.159,0.153),IVORY)
	for k in [-1,1]:
		S.ball(head,Vector3(k*0.309,-0.08,-0.01),Vector3(0.16,0.392,0.226),IVORY).rotation.z = k*0.36
		S.ball(head,Vector3(k*0.343,-0.114,0.076),Vector3(0.079,0.194,0.057),Color("ffb0a7")).rotation.z = k*0.36
	var cap := S.node(head,Vector3(0,0.157,0))
	cap.rotation.z = -0.09
	S.ball(cap,Vector3.ZERO,Vector3(0.954,0.107,0.782),GOLD)
	S.ball(cap,Vector3(0,0.033,0),Vector3(0.972,0.13,0.798),hat)
	if costume:
		S.ball(cap,Vector3(0,0.082,0),Vector3(0.682,0.322,0.641),hat)
		S.cyl(cap,Vector3(0,0.11,0),0.34,0.093,shade,0.95)
		S.ring(cap,Vector3(0,0.156,0),0.309,0.016,costume.trim)
	else:
		S.cyl(cap,Vector3(0,0.197,0),0.34,0.355,hat,0.51)
		S.cyl(cap,Vector3(0,0.132,0),0.319,0.095,suit,0.86)
		S.cyl(cap,Vector3(0,0.182,0),0.277,0.026,GOLD,0.94)
		S.cyl(cap,Vector3(0.064,0.433,0),0.193,0.249,hat,0.34).rotation.z = -0.58
		S.ball(cap,Vector3(0.172,0.538,0),Vector3.ONE*0.144,GOLD)
		S.star(cap,Vector3(0.118,0.263,0.196),0.047,IVORY,0.14,4)
	S.star(cap,Vector3(-0.031,0.138,0.319),0.108,GOLD,0.28)
	weapon.rotation.z = 0.22
	S.cyl(weapon,Vector3(0,0.082,0),0.033,0.704,Color("783939"))
	S.ball(weapon,Vector3(0,-0.27,0),Vector3.ONE*0.096,GOLD)
	S.cyl(weapon,Vector3(0,0.358,0),0.047,0.124,GOLD,1.46)
	S.ring(weapon,Vector3(0,0.539,0),0.145,0.027,GOLD,0.15).rotation.x = PI/2
	S.star(weapon,Vector3(0,0.541,0.012),0.137,accent,0.81,4)
	S.ball(weapon,Vector3(0,0.539,0.045),Vector3.ONE*0.085,Color("fffaaa"),0.9)

func highlight(enable: bool) -> void:
	if hovered == enable:
		return
	hovered = enable
	halo.visible = enable
	for n in outlines:
		n.material_overlay = outline if enable else null

func reset() -> void:
	highlight(false)
	facing = [0.36,-0.34,0.20,0.23,-0.28,0.22][id]
	body.rotation.y = facing
	lift = 0
	landing = 0
	hurt = 0
	swing = 0
	death = 0
	scale = Vector3.ONE
	show()

func animate(u, dt: float, t: float, dragging: bool, won: bool) -> void:
	if not visible:
		return
	swing = maxf(0.0,swing-dt*3.6)
	hurt = maxf(0.0,hurt-dt*4.7)
	landing = maxf(0.0,landing-dt*3.6)
	var walk := sin(t*16.2+id) if u.steps>0 else 0.0
	var breath := sin(t*3.4+id*1.75)
	var cheer := maxf(0.0,sin(t*9+id))*0.155 if won else 0.0
	var release := smoothstep(0.0,6.0,float(u.charge))
	var wind := smoothstep(0,0.65,float(u.spec.charge-u.charge)/u.spec.charge)*release
	var recoil := sin(PI*hurt)
	var strike := 1.0-release if u.charge>0 else smoothstep(0,1,swing)
	if costume: costume.animate(t+id*0.43,strike)
	var squash := sin(landing*TAU)*landing*0.14
	body.rotation.y = lerp_angle(body.rotation.y,facing,1.0-exp(-dt*17.0))
	var pitch := -0.11*wind+0.28*strike-0.24*recoil
	body.rotation.x = pitch+absf(walk)*0.1
	body.rotation.z = 0.041*walk+0.08*wind+0.12*recoil
	var forward := Vector3(sin(body.rotation.y),0,cos(body.rotation.y))
	body.position = Vector3(0,0.107+cheer+absf(walk)*0.065+0.009*breath,0)+forward*(strike*0.166-wind*0.062-recoil*0.099)
	body.scale = Vector3(1.0-squash*0.5,1.0+squash+breath*0.017,1.0-squash*0.5)
	head.rotation.x = (-0.13 if showcase else -0.49*maxf(0.1,cos(body.rotation.y)))+0.038*breath-0.18*recoil
	head.rotation.z = sin(t*1.64+id)*0.039
	var blink := fmod(t+id*1.14,3.87)<0.114
	for eye in eyes:
		eye.scale.y = 0.085 if blink else 1.0
	for k in 2:
		feet[k].position.z = walk*0.132*(1 if k==1 else -1)
		feet[k].position.y = maxf(0.0,feet[k].position.z)*0.56
	arm.rotation.x = 0.12+0.07*breath-1.16*wind + strike*(1.44 if u.spec.reach<2 else 0.96)-cheer*5+walk*0.27
	arm.rotation.z = (0.39*wind-0.46*strike) if u.spec.reach<2 else -0.09
	if role in [R.KING,R.STAG]:
		body.scale *= 1.13
		body.rotation.z+=wind*0.25-strike*0.18
	shadow.visible = not dragging
	if u.hp <= 0:
		death = minf(1,death+dt*2.45)
		body.rotation.x -= death*1.12
		scale = Vector3.ONE*maxf(0.001,0.84*(1.0-smoothstep(0.23,1.0,death)))
		if death >= 1:
			hide()

func _cloak(color: Color) -> void:
	S.cyl(body,Vector3(0,0.289,0),0.27,0.3,color,0.67)
	S.ring(body,Vector3(0,0.157,0),0.251,0.024,GOLD)
	S.ball(body,Vector3(0.245,0.316,0.08),Vector3(0.17,0.21,0.18),suit)
	S.ball(body,Vector3(0.254,0.24,0.125),Vector3(0.166,0.159,0.167),IVORY)
	weapon.rotation.z=0.26
	S.cyl(weapon,Vector3(0,0.066,0),0.035,0.675,LEATHER)
	S.ball(weapon,Vector3(0,-0.24,0),Vector3.ONE*0.079,GOLD)
	S.cyl(weapon,Vector3(0,0.32,0),0.048,0.089,GOLD)

func _viking() -> void:
	var iron:=suit if costume else Color("435584")
	_cloak(iron)
	S.ball(head,Vector3(0,0.107,-0.021),Vector3(0.724,0.574,0.719),iron)
	S.ball(head,Vector3(0,0.122,0.051),Vector3(0.744,0.12,0.638),GOLD)
	S.ball(head,Vector3(0,0.114,-0.045),Vector3(0.144,0.574,0.71),shade if costume else suit)
	for k in [-1,1]:
		S.ball(head,Vector3(k*0.30,-0.014,0.039),Vector3(0.174,0.36,0.243),iron)
		S.ball(head,Vector3(k*0.296,0.18,0),Vector3(0.154,0.19,0.197),GOLD)
		S.cyl(head,Vector3(k*0.382,0.241,0),0.087,0.223,IVORY,0.62,12).rotation.z = -k*0.97
		S.cyl(head,Vector3(k*0.453,0.373,0),0.058,0.171,IVORY,0.02,12).rotation.z = k*0.24
		S.ball(body,Vector3(k*0.183,0.436,0.07),Vector3(0.277,0.157,0.204),Color("ffcf92"))
	S.star(head,Vector3(0,0.147,0.373),0.095,suit,0.15,4)
	S.cyl(weapon,Vector3(0,0.42,0),0.064,0.232,iron)
	S.cyl(weapon,Vector3(0,0.553,0),0.071,0.099,GOLD,0.04,6)
	for k in [-1,1]:
		S.box(weapon,Vector3(k*0.109,0.41,0),Vector3(0.166,0.159,0.083),iron,0.03)
		var edge:=S.cyl(weapon,Vector3(k*0.18,0.41,0),0.164,0.111,Color("ceeffc"),0.48,8)
		edge.rotation.z=k*PI/2
		edge.scale.z *= 0.3
	S.star(weapon,Vector3(0,0.398,0.063),0.062,GOLD)

func _flower(parent: Node3D, at: Vector3, size: float, hue: Color) -> void:
	var center:=S.node(parent,at)
	for k in 6:
		var t:=k*PI/3
		S.ball(center,Vector3(sin(t),cos(t),0)*size*0.61,Vector3(0.69,1.04,0.59)*size,hue).rotation.z=-t
	S.ball(center,Vector3(0,0,size*0.203),Vector3.ONE*size*0.92,GOLD,0.13)

func _florist() -> void:
	_cloak(suit if costume else Color("268d7d"))
	S.ball(head,Vector3(0,0.055,-0.116),Vector3(0.802,0.651,0.691),suit if costume else Color("237867"))
	for k in [-1,1]:
		for j in 2:
			S.ball(head,Vector3(k*(0.259+0.054*j),0.292-0.14*j,0.027),Vector3(0.171,0.379,0.188),Color("76c94d")).rotation.z=-k*0.93
		S.ball(head,Vector3(0.327*k,-0.026,0.09),Vector3(0.146,0.269,0.186),shade if costume else Color("43b985"))
	for i in 5:
		var x:=(i-2)*0.131
		_flower(head,Vector3(x,0.249-absf(x)*0.23,0.24-absf(x)*0.28),0.097 if costume else 0.109,(accent if costume else Color("ff89ad")) if i%2==0 else IVORY)
	_flower(weapon,Vector3(0,0.471,0),0.167,suit if costume else Color("ffa4cc"))
	S.ball(weapon,Vector3(-0.071,0.25,0),Vector3(0.082,0.198,0.101),Color("8fd442")).rotation.z=0.961

func _firefox() -> void:
	var rust:=suit if costume else Color("e5522b")
	_cloak(shade if costume else Color("a23046"))
	S.ball(head,Vector3(0,0.055,-0.091),Vector3(0.784,0.627,0.723),rust)
	for k in [-1,1]:
		var ear:=S.node(head,Vector3(0.246*k,0.323,-0.054))
		ear.rotation.z=-0.284*k
		S.cyl(ear,Vector3.ZERO,0.182,0.423,rust,0.065,4).rotation.y=PI/4
		S.cyl(ear,Vector3(0,0.006,0.069),0.11,0.275,Color("ffe9a3"),0.06,4).rotation.y=PI/4
		S.ball(head,Vector3(k*0.297,-0.087,0.132),Vector3(0.226,0.155,0.165),IVORY).rotation.z=k*0.43
		S.ball(head,Vector3(k*0.213,0.156,0.225),Vector3(0.32,0.15,0.129),rust).rotation.z=k*0.37
	S.star(head,Vector3(0,0.211,0.252),0.114,GOLD,0.47,4)
	S.ball(body,Vector3(0.205,0.337,-0.244),Vector3(0.278,0.562,0.295),rust).rotation.z=-0.61
	S.ball(body,Vector3(0.333,0.511,-0.258),Vector3(0.185,0.259,0.207),IVORY).rotation.z=-0.61
	S.cyl(weapon,Vector3(0,0.355,0),0.064,0.083,GOLD,1.97,10)
	for k in [-1,0,1]:
		S.ball(weapon,Vector3(k*0.081,0.502,0),Vector3(0.153,0.38-abs(k)*0.175,0.19),suit if costume else Color("ff641d"),0.45).rotation.z=-k*0.41
	S.ball(weapon,Vector3(0,0.481,0.081),Vector3(0.127,0.216,0.12),Color("ffdf55"),0.6)

func _hare() -> void:
	var ice:=Color("89d5fb")
	var white:=Color("f2ffff")
	_cloak(Color("3476ad"))
	S.ball(head,Vector3(0,0.074,-0.065),Vector3(0.775,0.655,0.68),white)
	for k in [-1,1]:
		var ear:=S.node(head,Vector3(0.139*k,0.25,-0.03))
		ear.rotation.z=-k*(0.26 if k==1 else 0.47)
		S.ball(ear,Vector3(0,0.195,0),Vector3(0.195,0.494,0.169),white)
		S.ball(ear,Vector3(0,0.21,0.049),Vector3(0.117,0.349,0.093),Color("ff96b2"))
		S.ball(head,Vector3(k*0.318,-0.014,0.063),Vector3(0.157,0.255,0.235),ice)
	S.ball(head,Vector3(0,0.139,0.031),Vector3(0.769,0.135,0.615),ice)
	S.star(head,Vector3(0,0.146,0.336),0.1,white,0.25,6)
	S.ring(body,Vector3(0,0.406,0),0.227,0.062,Color("ef4868"))
	S.ball(body,Vector3(0,0.224,-0.314),Vector3.ONE*0.225,white)
	S.cyl(weapon,Vector3(0,0.456,0),0.116,0.242,ice,0.02,6,0.42)
	for k in [-1,1]:
		S.cyl(weapon,Vector3(0.096*k,0.414,0),0.077,0.192,white,0.01,5).rotation.z=-0.66*k

func _stag() -> void:
	var navy:=Color("3453a4")
	var crystal:=Color("57daff")
	var ivory:=Color("f2fdff")
	_cloak(navy)
	S.ball(head,Vector3(0,0.10,-0.053),Vector3(0.748,0.625,0.703),navy)
	for k in [-1,1]:
		S.ball(head,Vector3(0.352*k,0.048,0.035),Vector3(0.152,0.362,0.2),ivory).rotation.z=-1.11*k
		var horn:=S.node(head,Vector3(k*0.228,0.256,-0.045))
		horn.rotation.z=-0.26*k
		S.cyl(horn,Vector3(0,0.163,0),0.071,0.384,GOLD,0.64,8)
		S.cyl(horn,Vector3(0,0.389,0),0.064,0.212,crystal,0.02,6,0.55)
		for j in [-1,1]:
			var antler:=S.node(horn,Vector3(0,0.167-0.052*j,0))
			antler.rotation.z=-k*j*0.92
			S.cyl(antler,Vector3(0,0.083,0),0.052,0.179,GOLD,0.66,7)
			S.cyl(antler,Vector3(0,0.212,0),0.052,0.14,crystal,0,5,0.6)
		S.ball(head,Vector3(k*0.157,0.13,0.229),Vector3(0.38,0.096,0.097),GOLD).rotation.z=0.28*k
		S.ball(body,Vector3(k*0.20,0.409,0.107),Vector3(0.31,0.216,0.211),ivory)
	S.star(head,Vector3(0,0.188,0.317),0.13,crystal,0.55,4)
	S.ring(body,Vector3(0,0.361,0),0.22,0.058,ivory)
	S.cyl(body,Vector3(0,0.298,0.26),0.075,0.115,GOLD,0.58,12)
	S.ring(weapon,Vector3(0,0.498,0),0.169,0.032,GOLD,0.24).rotation.x=PI/2
	S.star(weapon,Vector3(0,0.496,0.015),0.193,crystal,0.51,6)
	S.ball(weapon,Vector3(0,0.494,0.072),Vector3.ONE*0.124,ivory,0.7)

func _monarch() -> void:
	_cloak(Color("792c5c"))
	S.ball(head,Vector3(0,0.116,-0.016),Vector3(0.886,0.192,0.772),IVORY)
	S.ball(head,Vector3(0,0.216,-0.025),Vector3(0.904,0.438,0.794),Color("c4293d"))
	for i in 8:
		var x:=sin(i*PI/4)
		var z:=cos(i*PI/4)
		S.ball(head,Vector3(x*0.35,0.346,z*0.321),Vector3.ONE*0.125,IVORY)
	S.cyl(head,Vector3(0,0.428,0),0.158,0.146,GOLD,1.15,8)
	for j in 5:
		var q:=Vector3(sin(j*TAU/5)*0.146,0.539,cos(j*TAU/5)*0.146)
		S.cyl(head,q,0.068,0.139,GOLD,0.11,5)
		S.ball(head,q+Vector3.UP*0.079,Vector3.ONE*0.057,GOLD)
	S.box(weapon,Vector3(0,0.427,0),Vector3(0.341,0.264,0.23),Color("623652"),0.046)
	for k in [-1,1]:
		S.box(weapon,Vector3(k*0.144,0.427,0),Vector3(0.073,0.286,0.248),GOLD,0.028)
	S.star(weapon,Vector3(0,0.427,0.126),0.105,Color("ff783c"),0.44)

