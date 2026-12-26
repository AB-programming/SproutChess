extends RefCounted
# The grove and farm share the board camera but live behind the playable area.
# Cache the static landscape once. Only the sails and drifting leaves animate.
const S=preload("res://shapes.gd")
const Style=preload("res://board_style.gd")
const WOOD:=Color("773b38")
const CREAM:=Color("fff0bd")
const ROOF:=Color("b94430")
const PINK:=Color("ffafce")
var rng:=RandomNumberGenerator.new()
var root:Node3D
var spring:=false

func build(parent:Node,style:int) -> Node3D:
	root=S.node(parent)
	spring=style==Style.BLOSSOM
	rng.seed=4773+style
	if spring: _pond()
	else: _farm()
	for side in [-1,1]:
		for i in 11:
			_tree(Vector3(side*rng.randf_range(4.94,5.69),-0.79,i-5.5),rng.randf_range(0.77,1.28))
		for j in 6:
			_tree(Vector3((0.69+j)*side,-0.85,rng.randf_range(-5.74,-5.22)),rng.randf_range(0.7,1.0))
		for z in [-3.85,3.70]:
			_tree(Vector3(3.65*side,-0.79,z),0.82)
		for j in 13:
			var p:=Vector3(side*rng.randf_range(3.43,3.66),-0.48,-3.26+j*0.53)
			S.ball(root,p,Vector3(0.78,0.62,0.84),Color("92b980" if spring else "e8a842"),0,10)
			if j%2==1 and spring: _lantern(p+Vector3.UP*0.28)
			elif not spring and j%3!=1: _pumpkin(p+Vector3.UP*0.32,0.68 if j%2 else 1.0)
			else: _bloom(p+Vector3.UP*0.38,0.23)
	S.batch(root)
	return root

func _tree(p:Vector3,scale:float) -> void:
	var n:=S.node(root,p)
	n.scale=Vector3.ONE*scale
	var bank:=Color("609f77") if spring else Color("b7562b")
	S.ball(n,Vector3(0,-0.07,0),Vector3(1.57,0.43,1.28),bank,0,12)
	for i in 3:
		var a:=i*2.3
		S.ball(n,Vector3(0.41*sin(a),0.08,0.38*cos(a)),Vector3(0.46,0.33,0.39),bank.lightened(0.13),0,9)
	S.cyl(n,Vector3.UP*0.63,0.165,1.5,WOOD,0.65,8)
	var colors:=["c64f83","f282ac","ffa6bf","ffd6dd"] if spring else ["a53426","e75b29","fe912b","ffcb39"]
	for side in [-1,1]:
		S.cyl(n,Vector3(side*0.23,0.91,0),0.086,0.84,WOOD,0.53,8).rotation.z=-side*0.79
	for j in 10:
		var a:=j*2.4
		var pos:=Vector3(cos(a)*0.58,1.25+j*0.068,sin(a)*0.58)
		var c:=Color(colors[mini(3,(j+1)/3)])
		S.ball(n,pos,Vector3(1.16,0.98,1.08),c,0,10)
		if j%2==0:
			S.ball(n,pos+Vector3(0,0.36,0.21),Vector3(0.35,0.31,0.27),Color("ffe8e8") if spring else CREAM,0.12,8)
	S.ball(n,Vector3.UP*1.95,Vector3(1.39,0.94,1.35),Color(colors[3]),0,12)
	_bloom(p+Vector3(0,2.39,0.16)*scale,0.19*scale)

func _bloom(p:Vector3,size:float) -> void:
	var n:=S.node(root,p)
	n.rotation.x=0.58
	n.rotation.y=rng.randf_range(-0.32,0.32)
	var count:=5 if spring else 8
	for j in count:
		var a:=TAU*j/count
		var pos:=Vector3(sin(a)*0.55,0,cos(a)*0.55)*size
		var fill:=Color("fff1fa") if spring else Color("ffde32")
		S.ball(n,pos,Vector3(0.73 if spring else 0.43,0.37,0.98)*size,fill,0,8).rotation.y=a
	S.ball(n,Vector3.UP*size*0.25,Vector3(0.8,0.55,0.8)*size,Color("ffb432") if spring else WOOD,0,10)

func _lantern(p:Vector3) -> void:
	S.cyl(root,p+Vector3.UP*0.22,0.053,0.5,WOOD,1,8)
	S.cyl(root,p+Vector3.UP*0.49,0.19,0.26,Color("ff9164"),0.90,8,0.45)
	for j in 3:
		S.cyl(root,p+Vector3.UP*(0.34+0.14*j),0.207,0.025,ROOF,1,8)
	S.cyl(root,p+Vector3.UP*0.72,0.296,0.19,Color("702f56"),0.12,6)
	S.ball(root,p+Vector3.UP*0.85,Vector3.ONE*0.107,CREAM,0.43,8)

func _pond() -> void:
	S.box(root,Vector3(0,-1.04,0),Vector3(22,0.3,21),Color("38aeba"))
	for side in [-1,1]:
		for z in [-3.5,3.6]:
			for i in 4:
				var p:=Vector3(side*(1.55+i*0.47),-0.82,z+rng.randf_range(-0.28,0.28))
				S.cyl(root,p,0.31,0.043,Color("61b899"),1,10)
				if i%2==0: _bloom(p+Vector3.UP*0.10,0.21)
		for i in 7:
			var p:=Vector3(4.11*side,-0.82,i-3.25)
			if i%2==1:
				var fish:=S.node(root,p)
				fish.rotation.y=rng.randf_range(-0.6,0.6)+PI*int(side==1)
				S.ball(fish,Vector3.ZERO,Vector3(0.19,0.11,0.51),Color("fff2da"))
				S.ball(fish,Vector3(0,0.034,0.081),Vector3(0.196,0.091,0.17),Color("ec542d"))
				for k in [-1,1]:
					S.ball(fish,Vector3(k*0.055,0,-0.26),Vector3(0.10,0.052,0.21),Color("fc8746"),0,8).rotation.y=-k*0.54
			else:
				S.cyl(root,p,0.25,0.035,Color("4ea37c"),1,9)
				_bloom(p+Vector3.UP*0.087,0.21)
		for i in 48:
			var p:=Vector3(rng.randf_range(-5,5),-0.873,side*rng.randf_range(3.3,5.7))
			S.ball(root,p,Vector3(0.27,0.023,0.041),Color("a2e8ec"),0.10,8)
	# Two arched bridges span the koi pond.
	for side in [-1,1]:
		for i in range(-8,9):
			var height:=0.22*(1.0-pow(i/8.0,2))
			var p:=Vector3(i*0.17,-0.53+height,side*3.89)
			S.box(root,p,Vector3(0.164,0.12,0.73),Color("b45a54"),0.018)
			for k in [-1,1]:
				var post:=p+Vector3(0,0.16,k*0.32)
				S.box(root,post,Vector3(0.193,0.07,0.068),Color("ea493d"),0.014)
				if i%4==0:
					S.cyl(root,post,0.066,0.4,ROOF,1,8)
					S.ball(root,post+Vector3.UP*0.23,Vector3.ONE*0.115,Color("ffcf4e"),0.16,8)
		for k in [-1,1]: _lantern(Vector3(k*1.45,-0.46,side*3.89))

func _pumpkin(p:Vector3,scale:float) -> void:
	for k in 7:
		var a:=k*TAU/7
		var part:=Vector3(0.127*cos(a),0.14,0.127*sin(a))
		S.ball(root,p+scale*part,scale*Vector3(0.29,0.39,0.29),Color("f57320" if k%2 else "ff922b"),0,10)
	S.cyl(root,p+Vector3.UP*0.35*scale,0.061*scale,0.16*scale,Color("527344"),0.64,8).rotation.z=-0.36

func _farm() -> void:
	S.box(root,Vector3(0,-1.04,0),Vector3(22,0.32,21),Color("c9853e"))
	for side in [-1,1]:
		for i in 28:
			var x:=i*0.37-5
			var p:=Vector3(x,-0.67,side*rng.randf_range(3.52,3.9))
			S.ball(root,p,Vector3(1.05,0.55,0.94),Color("e8b33f"),0,8)
			if i%3==0: _pumpkin(p+Vector3.UP*0.32,1.12)
			else: _bloom(p+Vector3.UP*0.38,0.28)
		for j in 50:
			var p:=Vector3(side*rng.randf_range(3.89,4.7),-0.71,rng.randf_range(-4,4))
			S.cyl(root,p,0.019,0.57,Color("ae6f34"),1,6)
			S.ball(root,p+Vector3.UP*0.32,Vector3(0.117,0.33,0.123),Color("ffd565"),0,8).rotation.z=rng.randf_range(-0.3,0.3)

func mills(parent:Node,rotors:Array) -> Node3D:
	var group:=S.node(parent)
	for side in [-1,1]:
		var tower:=S.node(group,Vector3(3.97*side,-0.69,-1.36))
		S.cyl(tower,Vector3.UP*0.654,0.44,1.38,CREAM,0.65,12)
		S.cyl(tower,Vector3.UP*1.53,0.51,0.55,ROOF,0.09,12)
		S.ball(tower,Vector3.UP*1.855,Vector3.ONE*0.15,Color("ffcf49"),0.1,8)
		S.box(tower,Vector3(0,0.462,0.362),Vector3(0.21,0.40,0.10),WOOD,0.043)
		var axis:=S.node(tower,Vector3(0,1.23,0.46))
		axis.rotation.x=-0.53
		var rotor:=S.node(axis)
		rotors.append(rotor)
		for k in 4:
			var arm:=S.node(rotor)
			arm.rotation.z=k*PI/2
			S.box(arm,Vector3(0,0.352,0),Vector3(0.056,0.73,0.048),WOOD,0.012)
			S.box(arm,Vector3(0.088,0.475,0.007),Vector3(0.164,0.45,0.044),CREAM,0.015)
			S.box(arm,Vector3(0.088,0.635,0.032),Vector3(0.162,0.057,0.022),ROOF)
		S.ball(rotor,Vector3(0,0,0.06),Vector3.ONE*0.23,Color("e8a22e"))
		S.fuse(tower)
	return group
