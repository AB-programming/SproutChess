extends Node3D
const S=preload("res://shapes.gd")
const F=preload("res://familiar.gd")
const INK:=Color("321e3b")
const MILK:=Color("fff4d9")
const GOLD:=Color("ffb23b")
const RUBY:=Color("f04a35")
const ICE:=Color("a2eaff")

var kind:=-1
var tier:=-1
var eyes:=[]
var wings:=[]
var body:Node3D
var tail:Node3D
var burst:=0.0

func display(id:int,level:int) -> void:
	if id==kind and tier==level: return
	if body: body.free()
	kind=id
	tier=level
	burst=0
	eyes.clear()
	wings.clear()
	body=S.node(self)
	tail=S.node(body)
	match id:
		F.DRAGON: _drake()
		F.WHALE: _whale()
		F.BEE: _bee()
	if tier==2:
		var ring:=S.node(body,Vector3(0,0.66,0))
		S.ring(ring,Vector3.ZERO,0.175,0.024,GOLD,0.6)
		for i in 5:
			S.star(ring,Vector3(0.175*sin(i*TAU/5),0.04,0.175*cos(i*TAU/5)),0.052,GOLD,0.6,4)
	S.fuse(body)

func _face(parent:Node3D,z:float,y:float,span:float) -> void:
	for side in [-1,1]:
		var eye:=S.node(parent,Vector3(side*span,y,z))
		eye.rotation.y=side*0.36
		eyes.append(eye)
		S.ball(eye,Vector3.ZERO,Vector3(0.088,0.125,0.062),INK)
		S.ball(eye,Vector3(-0.012,0.028,0.029),Vector3.ONE*0.032,Color.WHITE,0.3,10)
		S.ball(parent,Vector3(side*(span+0.086),y-0.062,z-0.052),Vector3(0.115,0.062,0.038),Color("ff90a2")).rotation.y=side*0.65

func _smile(parent:Node3D,at:Vector3) -> void:
	for side in [-1,1]:
		S.ball(parent,at+Vector3(0.022*side,0,0),Vector3(0.061,0.021,0.023),INK).rotation.z=0.43*side

func _drake() -> void:
	var peach:=Color("ff693c")
	S.ball(body,Vector3(0,-0.117,-0.097),Vector3(0.59,0.56,0.64),RUBY)
	S.ball(body,Vector3(0,-0.167,0.073),Vector3(0.437,0.45,0.385),Color("ffcf72"))
	tail.position=Vector3(0,-0.194,-0.25)
	S.ball(tail,Vector3(0.185,0,-0.055),Vector3(0.53,0.193,0.194),RUBY)
	S.ball(tail,Vector3(0.385,0.093,-0.059),Vector3(0.163,0.369,0.168),peach).rotation.z=-0.51
	S.ball(tail,Vector3(0.474,0.233,-0.059),Vector3(0.203,0.303,0.191),GOLD,0.31).rotation.z=-0.27
	S.ball(tail,Vector3(0.483,0.225,0.023),Vector3(0.107,0.211,0.091),MILK,0.48)
	var head:=S.node(body,Vector3(0,0.13,0.103))
	S.ball(head,Vector3.ZERO,Vector3(0.775,0.599,0.662),peach)
	for side in [-1,1]:
		S.ball(head,Vector3(0.246*side,0.196,-0.052),Vector3(0.184,0.215,0.195),RUBY)
		S.cyl(head,Vector3(0.271*side,0.299,-0.05),0.079,0.26,MILK,0.046,9).rotation.z=-side*0.38
		S.ball(head,Vector3(0.367*side,0.067,-0.01),Vector3(0.16,0.248,0.124),RUBY).rotation.z=-1.08*side
		var wing:=S.node(body,Vector3(side*0.216,0.01,-0.18))
		wings.append(wing)
		for i in 3:
			S.ball(wing,Vector3(side*(0.156+0.068*i),0.065+0.074*i,-0.016*i),Vector3(0.166,0.353,0.088),GOLD if i<2 else RUBY).rotation.z=-side*0.91
		S.ball(body,Vector3(side*0.26,-0.118,0.109),Vector3(0.176,0.242,0.159),peach).rotation.z=side*0.53
		S.ball(body,Vector3(side*0.169,-0.343,0.012),Vector3(0.217,0.173,0.267),RUBY)
	_face(head,0.308,0.014,0.16)
	S.ball(head,Vector3(0,-0.091,0.267),Vector3(0.418,0.228,0.274),Color("ffd48f"))
	for side in [-1,1]:
		S.ball(head,Vector3(side*0.076,-0.042,0.386),Vector3.ONE*0.033,Color("963b28"))
	_smile(head,Vector3(0,-0.111,0.403))
	S.star(head,Vector3(0,0.17,0.271),0.081,MILK,0.13,4)

func _whale() -> void:
	var sea:=Color("3296de")
	S.ball(body,Vector3(0,0,0.017),Vector3(0.93,0.74,1.052),sea)
	S.ball(body,Vector3(0,-0.136,0.066),Vector3(0.903,0.514,1.011),Color("e2fbff"))
	S.ball(body,Vector3(0,0.051,0.072),Vector3(0.941,0.647,0.996),Color("51bafa"))
	tail.position=Vector3(0,0,-0.293)
	S.ball(tail,Vector3(0,0.094,-0.151),Vector3(0.476,0.406,0.604),sea).rotation.x=0.42
	for side in [-1,1]:
		var fin:=S.node(body,Vector3(side*0.383,-0.061,0.022))
		wings.append(fin)
		S.ball(fin,Vector3(side*0.171,0,0),Vector3(0.44,0.127,0.245),sea).rotation.z=side*0.27
		S.ball(tail,Vector3(0.135*side,0.241,-0.39),Vector3(0.388,0.15,0.274),sea).rotation.z=side*0.51
		for i in 3:
			S.ball(body,Vector3(side*(0.373+0.018*i),0.175,-0.03+0.092*i),Vector3.ONE*(0.059+0.014*i),ICE)
		var q:=Vector3(side*0.064,0.454,-0.05)
		S.ball(body,q,Vector3(0.087,0.242,0.093),ICE,0.16).rotation.z=-side*0.77
		S.ball(body,Vector3(side*0.153,0.504,-0.05),Vector3(0.119,0.134,0.121),ICE,0.21)
	_face(body,0.533,0.032,0.186)
	_smile(body,Vector3(0,-0.093,0.566))
	S.star(body,Vector3(0,0.212,0.503),0.075,MILK,0.29,4)
	S.ball(body,Vector3(0,0.397,-0.048),Vector3(0.114,0.198,0.118),ICE,0.22)

func _bee() -> void:
	var honey:=Color("ffc23d")
	var brown:=Color("703044")
	S.ball(body,Vector3(0,-0.071,-0.168),Vector3(0.626,0.575,0.818),honey)
	for i in 2:
		S.ball(body,Vector3(0,-0.071,-0.17-i*0.212),Vector3(0.642-0.08*i,0.587-0.069*i,0.18),brown)
	S.cyl(body,Vector3(0,-0.067,-0.59),0.101,0.23,brown,0.02,8).rotation.x=-PI/2
	var head:=S.node(body,Vector3(0,0.044,0.206))
	S.ball(head,Vector3.ZERO,Vector3(0.752,0.698,0.665),honey)
	S.ball(head,Vector3(0,-0.058,0.1),Vector3(0.666,0.522,0.526),MILK)
	for side in [-1,1]:
		S.cyl(head,Vector3(side*0.163,0.334,-0.031),0.022,0.272,brown,1.0,9).rotation.z=-side*0.513
		S.ball(head,Vector3(side*0.231,0.451,-0.031),Vector3.ONE*0.121,brown)
		var wing:=S.node(body,Vector3(side*0.176,0.081,-0.213))
		wings.append(wing)
		S.ball(wing,Vector3(side*0.223,0.187,0),Vector3(0.337,0.592,0.096),Color("c2f5ff"),0.13).rotation.z=-side*0.766
		S.ball(wing,Vector3(side*0.228,0.015,0),Vector3(0.415,0.193,0.089),ICE,0.06).rotation.z=side*0.14
		S.ball(body,Vector3(side*0.184,-0.297,0.081),Vector3(0.14,0.159,0.134),brown)
	_face(head,0.339,-0.025,0.157)
	_smile(head,Vector3(0,-0.108,0.361))
	for j in 5:
		S.ball(head,Vector3(0.226+0.083*sin(j*TAU/5),0.21+0.083*cos(j*TAU/5),0.16),Vector3.ONE*0.133,Color("ff8dac"))
	S.ball(head,Vector3(0.226,0.21,0.218),Vector3.ONE*0.106,MILK)

func animate(t:float,delta:float) -> void:
	if not body: return
	burst=maxf(0,burst-delta*1.8)
	var jump:=sin(burst*PI)
	body.position.y=0.042*sin(t*3.3+kind)+jump*0.075
	body.rotation.z=0.07*sin(t*2.8+kind)+0.22*jump
	body.rotation.x=-0.11+0.034*sin(t*3.6)-jump*0.20
	body.scale=Vector3.ONE*(1.0+jump*0.085)
	for i in wings.size():
		var rate:float=[13.0,4.0,31.0][kind]
		wings[i].rotation.z=(2*i-1)*sin(t*rate)*(0.29+jump*0.25)
	tail.rotation.x=sin(t*4.5)*0.22
	for eye in eyes: eye.scale.y=0.06 if fmod(t+kind,4.33)<0.115 else 1.0
