extends RefCounted
# Decorative geometry shares the existing head, torso and arm joints. These
# nodes never participate in targeting, hit tests, movement or battle stats.
const S=preload("res://shapes.gd")
const W=preload("res://wardrobe.gd")
const O=W.Outfit
const WHITE:=Color("fff6dc")
const DARK:=Color("272139")
var style:int
var base:Color
var shade:Color
var trim:Color
var gem:Color
var wings:=[]
var orbit:Node3D

func _init(id:int) -> void:
	style=id
	var palette:Array=W.COLORS[id]
	base=palette[0]
	shade=palette[1]
	trim=palette[2]
	gem=palette[3]

func mount(head:Node3D,body:Node3D,weapon:Node3D) -> void:
	match style:
		O.BLOSSOM: _petals(head)
		O.BAMBOO: _panda(head,body)
		O.MOON: _moon(head,body)
		O.FROST: _ice(head)
		O.HONEY: _bee(head,body)
		O.LAUREL: _laurel(head)
		O.DAWN: _royal(head,body)
	if style in [O.BLOSSOM,O.FROST,O.HONEY,O.LAUREL]:
		for side in [-1,1]:
			var wing:=S.node(body,Vector3(side*0.155,0.375,-0.195))
			wings.append(wing)
			_wing(wing,side)
	# Contrasting tassel beneath the hand.
	S.ring(weapon,Vector3(0,-0.112,0),0.046,0.013,trim)
	for i in 2:
		S.ball(weapon,Vector3(0.047+i*0.04,-0.171,-0.02),Vector3(0.046,0.166,0.053),shade if i else base).rotation.z=0.36+i*0.37

func animate(t:float,swing:float) -> void:
	for i in wings.size():
		var k:=2*i-1
		var pace:=14.0 if style==O.HONEY else 4.7
		wings[i].rotation.y=k*(0.27+sin(t*pace)*0.23+swing*0.41)
		wings[i].rotation.z=k*(cos(t*pace)*0.055+swing*0.11)
	if orbit:
		orbit.rotation.z=t*(0.48 if style==O.MOON else -0.25)

func _wing(wing:Node3D,k:int) -> void:
	if style==O.FROST:
		for j in 4:
			var a:float=0.62+j*0.46
			var d:=Vector3(k*sin(a),cos(a),0)
			var icicle:=S.node(wing,d*(0.245-0.025*j))
			icicle.rotation.z=-k*a
			S.cyl(icicle,Vector3.ZERO,0.088,0.28-0.031*j,base if j%2==0 else gem,0.01,5)
			S.cyl(icicle,Vector3(0,-0.15,0),0.087,0.101,shade,0.13,5).rotation.x=PI
			S.ball(icicle,Vector3(0,-0.047,0.065),Vector3.ONE*0.045,WHITE)
	elif style==O.LAUREL:
		for j in 5:
			var a:float=0.82+j*0.38
			var feather:=Vector3(k*sin(a),cos(a),0)
			S.ball(wing,feather*(0.251-0.025*j),Vector3(0.125,0.38-0.036*j,0.065),trim if j%2==0 else gem).rotation.z=-k*a
			S.ball(wing,feather*0.16+Vector3(0,0,0.026),Vector3(0.083,0.19,0.047),base).rotation.z=-k*a
	else:
		for j in 2:
			var a:float=0.82+1.25*j
			var center:=Vector3(k*sin(a),cos(a),0)*(0.305-0.045*j)
			var size:=Vector3(0.251,0.488,0.098)*(1.0-0.23*j)
			S.ball(wing,center,size,trim if style==O.BLOSSOM else WHITE).rotation.z=-k*a
			S.ball(wing,center+Vector3(0,0,0.009),size*0.87,base if style==O.BLOSSOM else Color("8ee8ee")).rotation.z=-k*a
			S.ball(wing,center*1.29+Vector3(0,0,0.048),Vector3(0.064,0.125,0.029),WHITE).rotation.z=-k*a

func _flower(parent:Node3D,at:Vector3,r:float,petal:Color) -> void:
	for i in 5:
		var a:=TAU*i/5.0
		S.ball(parent,at+Vector3(sin(a),cos(a),0)*r*0.61,Vector3(0.91,1.12,0.54)*r,petal).rotation.z=-a
	S.ball(parent,at+Vector3(0,0,r*0.27),Vector3.ONE*r*0.78,Color("ffd557"),0.17)

func _petals(head:Node3D) -> void:
	for k in [-1,1]:
		S.ball(head,Vector3(0.108*k,0.421,0.055),Vector3(0.287,0.166,0.14),shade).rotation.z=k*0.42
		S.ball(head,Vector3(0.132*k,0.427,0.091),Vector3(0.217,0.108,0.103),base).rotation.z=k*0.42
		S.ball(head,Vector3(0.116*k,0.315,0.15),Vector3(0.113,0.25,0.068),shade).rotation.z=k*0.83
	_flower(head,Vector3(0,0.422,0.173),0.108,gem)
	_flower(head,Vector3(-0.254,0.211,0.25),0.125,Color("fff2f1"))
	_flower(head,Vector3(-0.354,0.104,0.219),0.072,Color("ffa2bc"))
	for j in 2:
		S.ball(head,Vector3(-0.359-j*0.04,0.023-j*0.057,0.224),Vector3.ONE*0.059,trim)

func _panda(head:Node3D,body:Node3D) -> void:
	# Small passenger nestled between the bamboo shoots.
	var cub:=S.node(head,Vector3(0,0.4,0.109))
	S.ball(cub,Vector3.ZERO,Vector3(0.42,0.314,0.326),WHITE)
	for k in [-1,1]:
		S.ball(cub,Vector3(0.161*k,0.11,0),Vector3.ONE*0.15,DARK)
		S.ball(cub,Vector3(0.08*k,0.003,0.14),Vector3(0.114,0.082,0.041),DARK).rotation.z=-0.68*k
		S.ball(cub,Vector3(0.068*k,0.016,0.164),Vector3.ONE*0.026,WHITE)
		S.ball(cub,Vector3(0.128*k,-0.111,0.111),Vector3.ONE*0.099,DARK)
	S.ball(cub,Vector3(0,-0.038,0.164),Vector3(0.06,0.04,0.039),DARK)
	for j in 3:
		var stalk:=S.node(body,Vector3(0.18+j*0.066,0.425,-0.266))
		stalk.rotation.z=-0.13-j*0.23
		var h:=0.61-0.08*j
		S.cyl(stalk,Vector3.ZERO,0.06,h,Color("64a441"),1.0,10)
		for y in [-0.24,0.09,0.48]:
			S.cyl(stalk,Vector3(0,y*h,0),0.066,0.02,trim,1.0,10)
		for k in [-1,1]:
			S.ball(stalk,Vector3(k*0.049,h*0.55,0),Vector3(0.082,0.19,0.053),Color("b4e75e")).rotation.z=-k*0.89
	S.cyl(body,Vector3(0,0.278,-0.256),0.138,0.305,Color("ae6a39"),1.28,12)
	for y in [0.17,0.38]: S.ring(body,Vector3(0,y,-0.256),0.157,0.022,trim)

func _moon(head:Node3D,body:Node3D) -> void:
	for i in 13:
		var a:=lerpf(0.38,4.39,i/12.0)
		var size:=0.024+0.082*sin(PI*i/12.0)
		S.ball(head,Vector3(cos(a)*0.138+0.038,sin(a)*0.14+0.456,0.091),Vector3.ONE*size,trim)
	S.star(head,Vector3(0.078,0.42,0.131),0.085,gem,0.55,4)
	for k in [-1,1]:
		S.ball(head,Vector3(0.348*k,0.033,0.097),Vector3(0.117,0.154,0.183),trim)
		S.cyl(head,Vector3(0.352*k,-0.071,0.113),0.011,0.176,trim)
		S.star(head,Vector3(0.352*k,-0.159,0.123),0.081,gem,0.25,4)
	orbit=S.node(body,Vector3(0,0.61,-0.263))
	S.ring(orbit,Vector3.ZERO,0.512,0.012,trim).rotation.x=PI/2
	for i in 6:
		var a:=TAU*i/6
		S.star(orbit,Vector3(sin(a),cos(a),0)*0.51,0.073 if i%2 else 0.042,gem if i%2 else trim,0.42,4)

func _ice(head:Node3D) -> void:
	for k in range(-2,3):
		var crystal:=S.node(head,Vector3(k*0.112,0.369-abs(k)*0.049,0.143))
		crystal.rotation.z=-k*0.4
		S.cyl(crystal,Vector3.ZERO,0.093,0.414-abs(k)*0.068,base,0,5)
		S.cyl(crystal,Vector3(0,0.072,0),0.057,0.283-abs(k)*0.046,WHITE,0,5)
		S.ball(crystal,Vector3(0,-0.049,0.056),Vector3(0.095,0.148,0.067),gem,0.33)
	S.star(head,Vector3(0,0.259,0.324),0.105,gem,0.41,6)

func _bee(head:Node3D,body:Node3D) -> void:
	for k in [-1,1]:
		var stalk:=S.node(head,Vector3(0.13*k,0.307,0))
		stalk.rotation.z=-0.54*k
		S.cyl(stalk,Vector3(0,0.111,0),0.021,0.246,shade,1.0,8)
		S.ball(stalk,Vector3(0,0.242,0),Vector3.ONE*0.135,shade)
		S.ball(stalk,Vector3(0,0.25,0.021),Vector3.ONE*0.104,base)
		S.cyl(head,Vector3(k*0.277,0.142,0.234),0.085,0.066,trim,1,6).rotation.x=PI/2
		S.cyl(head,Vector3(k*0.277,0.142,0.271),0.059,0.02,shade,1,6).rotation.x=PI/2
	S.ball(body,Vector3(0,0.316,-0.331),Vector3(0.432,0.464,0.354),base)
	for y in [0.236,0.365]: S.ring(body,Vector3(0,y,-0.33),0.183,0.037,shade)
	S.ring(body,Vector3(0,0.521,-0.331),0.137,0.032,trim)

func _laurel(head:Node3D) -> void:
	for k in [-1,1]:
		for j in 5:
			var a:=0.28+j*0.33
			var p:=Vector3(k*sin(a)*0.316,0.232+j*0.031,cos(a)*0.283)
			S.ball(head,p,Vector3(0.12,0.224,0.086),trim if j%2==0 else gem).rotation.z=-k*(0.97-0.12*j)
			S.ball(head,p+Vector3(0,-0.062,0.03),Vector3.ONE*0.059,Color("ffc654"))
	S.star(head,Vector3(0,0.231,0.342),0.088,gem,0.31)
	for k in [-1,1]:
		S.ball(head,Vector3(0.066*k,0.43,0),Vector3(0.117,0.26,0.11),trim).rotation.z=-0.81*k

func _royal(head:Node3D,body:Node3D) -> void:
	var crown:=S.node(head,Vector3(0,0.325,0.074))
	S.cyl(crown,Vector3.ZERO,0.212,0.132,trim,1.2,12)
	S.cyl(crown,Vector3(0,0.032,0),0.242,0.054,shade,1.0,12)
	for j in 7:
		var a:=j*TAU/7.0
		var p:=Vector3(sin(a)*0.217,0.132,cos(a)*0.217)
		S.cyl(crown,p,0.104,0.175,trim,0.05,5)
		S.ball(crown,p+Vector3.UP*0.098,Vector3.ONE*0.076,gem,0.19)
	S.star(crown,Vector3(0,0.019,0.254),0.092,gem,0.25,4)
	orbit=S.node(body,Vector3(0,0.658,-0.247))
	S.ring(orbit,Vector3.ZERO,0.476,0.025,trim).rotation.x=PI/2
	for j in 16:
		var a:=TAU*j/16
		var pos:=Vector3(sin(a),cos(a),0)*0.518
		S.cyl(orbit,pos,0.053,0.184 if j%2==0 else 0.11,trim,0.0,5).rotation.z=-a
	for k in [-1,1]:
		S.ball(body,Vector3(k*0.165,0.274,-0.181),Vector3(0.321,0.467,0.221),shade).rotation.z=-0.38*k
