extends Node3D
const S=preload("res://shapes.gd")
const Snow=preload("res://snow.gd")
var winter:=ShaderMaterial.new()
var runes:Node3D
var stage:=-1

func _ready() -> void:
	# Reuse the rendered forest's shapes and lighting. Cool the river and snow-cap the foliage.
	var shader:=Shader.new()
	shader.code="""shader_type canvas_item;
void fragment(){
	vec3 forest = texture(TEXTURE, UV).rgb;
	float light = dot(forest,vec3(0.23,0.67,0.10));
	vec3 pine = mix(vec3(0.09,0.18,0.38), vec3(0.32,0.58,0.74), light);
	vec3 snow = mix(vec3(0.50,0.71,0.94),vec3(0.96,1.0,1.0),smoothstep(0.50,0.83,light));
	vec3 river = mix(vec3(0.11,0.35,0.64),vec3(0.38,0.81,0.94),light);
	vec3 land = mix(pine,snow,smoothstep(0.45,0.61,light));
	COLOR=vec4(mix(land,river,smoothstep(0.04,0.23,forest.b-forest.r)*step(forest.g-0.10,forest.b)),1.0);
}"""
	winter.shader=shader
	var decor:=S.node(self)
	var white:=Color("effdff")
	for side in [-1,1]:
		for i in 5:
			var p:=Vector3(3.67*side,0.22,-2.5+i*1.29)
			S.ball(decor,p,Vector3(0.34,0.19,0.35),white)
			if i%2==0:
				for n in [-1,0,1]:
					var q:=S.node(decor,p+Vector3(0.12*n,0.04,0))
					q.rotation.z=-0.44*n
					S.cyl(q,Vector3(0,0.14,0),0.088,0.34-0.09*abs(n),Color("59cfff"),1,5,0.33)
					S.cyl(q,Vector3(0,0.36-0.045*abs(n),0),0.088,0.13,Color("befaff"),0,5,0.29)
		for i in 3:
			var p:=Vector3(side*(2.3+i*0.38),-0.08,-3.57)
			S.ball(decor,p,Vector3(0.85,0.43+i*0.08,0.72),white)
			var pine:=S.node(decor,p)
			pine.scale=Vector3.ONE*(0.65+0.20*i)
			for n in 3:
				S.cyl(pine,Vector3(0,0.32+0.27*n,0),0.40-0.075*n,0.48,Color("207392"),0.08,9)
				S.cyl(pine,Vector3(0,0.405+0.27*n,0),0.38-0.075*n,0.43,white,0.05,9)
	S.batch(decor)
	runes=S.node(self)

func configure(index:int) -> void:
	if stage==index: return
	stage=index
	visible=index>=0
	for old in runes.get_children(): old.free()
	if not visible: return
	var tiles:Dictionary=Snow.STAGES[stage].tiles
	for cell:Vector2i in tiles:
		var color:Color=Snow.COLORS[tiles[cell]]
		var pad:=S.node(runes,Vector3(cell.x-2.5,0.012,cell.y-2.5))
		S.box(pad,Vector3.ZERO,Vector3(0.94,0.028,0.94),color.darkened(0.26),0.013,0.18)
		S.ring(pad,Vector3(0,0.026,0),0.398,0.038,color,0.89)
		for x in [-1,1]:
			for z in [-1,1]:
				S.cyl(pad,Vector3(0.37*x,0.026,0.37*z),0.076,0.03,Color("fffac4"),0.68,4,0.75)
