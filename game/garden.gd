extends Node3D
const S = preload("res://shapes.gd")
const R = preload("res://rules.gd")

const GOLD := Color("ffc15b")
const TEAL := Color("26d3c4")
const CORAL := Color("ff725a")
var camera: Camera3D
var tiles := {}
var colors := {}
var rng := RandomNumberGenerator.new()
var deco: Node3D
var marker: Node3D
var pad: MeshInstance3D
var petals := []
var key_light: DirectionalLight3D

static func spot(cell: Vector2, height := 0.0) -> Vector3:
	return Vector3(cell.x-2.5,height,cell.y-2.5)

func floor_point(screen: Vector2) -> Vector3:
	return Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(screen),camera.project_ray_normal(screen))

func cell_at(screen: Vector2) -> Vector2i:
	var p := floor_point(screen)
	return Vector2i(floori(p.x+3.0),floori(p.z+3.0))

func _ready() -> void:
	rng.seed = 489
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0,14,13)
	camera.fov = 21.65
	camera.look_at(Vector3(0,0,0.16))
	camera.current = true
	var world := WorldEnvironment.new()
	add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("79d6d0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dee7ff")
	env.ambient_light_energy = 0.58
	world.environment = env
	var sun := DirectionalLight3D.new()
	key_light = sun
	add_child(sun)
	sun.rotation_degrees = Vector3(-54,-33,0)
	sun.light_color = Color("fff0d6")
	sun.light_energy = 0.88
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 26
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.035
	var rim := DirectionalLight3D.new()
	add_child(rim)
	rim.rotation_degrees = Vector3(-28,153,0)
	rim.light_energy = 0.25
	rim.light_color = Color("ffe6b4")
	deco = S.node(self)
	_meadow()
	S.batch(deco)
	_cache_forest(sun,rim,env)
	deco = S.node(self)
	_board()
	S.batch(deco)
	marker = S.node(self)
	pad = S.box(marker,Vector3(0,0.025,0),Vector3(0.87,0.038,0.87),TEAL,0.018)
	S.cyl(marker,Vector3(0,0.048,0),0.33,0.008,Color("1f304477"))
	S.ring(marker,Vector3(0,0.054,0),0.345,0.018,Color("fffbdc"),0.5)
	marker.hide()
	for i in 40:
		var bit := S.ball(self,Vector3.ZERO,Vector3(0.035,0.052,0.035),Color("fff899"),1.35,8)
		petals.append([bit,rng.randf_range(3.45,6.5)*(1 if i%2 == 0 else -1),rng.randf_range(-4,4),rng.randf()*TAU])

# Render the fixed forest once per window size. The board, units, particles
# and their shadows remain live 3D geometry at the window's full resolution.
func _cache_forest(sun: DirectionalLight3D, rim: DirectionalLight3D, env: Environment) -> void:
	var forest := SubViewport.new()
	forest.world_3d = World3D.new()
	forest.msaa_3d = Viewport.MSAA_2X
	add_child(forest)
	forest.world_3d.environment = env.duplicate()
	forest.add_child(sun.duplicate())
	forest.add_child(rim.duplicate())
	forest.add_child(camera.duplicate())
	deco.reparent(forest,false)
	var resize := func():
		forest.size = Vector2i(1600,900) if get_window().size.x<1800 else Vector2i(1920,1080)
		forest.render_target_update_mode = SubViewport.UPDATE_ONCE
	resize.call()
	get_viewport().size_changed.connect(resize)
	var canvas := CanvasLayer.new()
	canvas.layer = -1
	add_child(canvas)
	var image := TextureRect.new()
	canvas.add_child(image)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.texture = forest.get_texture()
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -1

func performance_mode(fast: bool) -> void:
	key_light.shadow_enabled = not fast
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if fast else Viewport.MSAA_2X

func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec()*0.001
	for item in petals:
		var phase: float = t*0.62 + item[3]
		item[0].position = Vector3(item[1]+0.3*sin(phase),0.46+0.59*sin(phase*1.5),item[2]+0.17*cos(phase))
		item[0].visible = cos(phase)>-0.55

func _board() -> void:
	S.box(deco,Vector3(0,-0.37,0),Vector3(6.62,0.58,6.62),Color("523442"),0.19)
	S.box(deco,Vector3(0,-0.31,0),Vector3(6.68,0.095,6.68),Color("e89647"),0.045)
	S.box(deco,Vector3(0,-0.18,0),Vector3(6.61,0.24,6.61),Color("af593a"),0.11)
	S.box(deco,Vector3(0,-0.09,0),Vector3(6.52,0.14,6.52),Color("e9984c"),0.066)
	S.box(deco,Vector3(0,-0.078,0),Vector3(6.25,0.12,6.25),Color("ffda79"),0.05)
	S.box(deco,Vector3(0,-0.086,0),Vector3(6.12,0.13,6.12),Color("7d5b49"),0.045)
	for y in R.SIZE:
		for x in R.SIZE:
			var cell := Vector2i(x,y)
			var tint := (x+y)%2
			var c := Color((["f4dfb8","dbb48a"] if y < 3 else ["c8e5c6","96c9b4"])[tint])
			colors[cell] = c
			tiles[cell] = S.box(self,spot(cell,-0.058),Vector3(0.988,0.116,0.988),c,0.047)
	for side in [-1,1]:
		for z in [-1,1]:
			var p := Vector3(side*3.13,0.0,z*3.13)
			S.cyl(deco,p,0.18,0.085,Color("874736"),1.0,8)
			S.cyl(deco,p+Vector3.UP*0.054,0.155,0.064,GOLD,0.79,8)
			S.ball(deco,p+Vector3.UP*0.095,Vector3(0.18,0.09,0.18),TEAL if z>0 else CORAL)
		for j in 6:
			var p := Vector3(side*3.16,0.0,j-2.5)
			S.cyl(deco,p,0.08,0.05,Color("aa5731"),1,6)
			S.cyl(deco,p+Vector3.UP*0.03,0.058,0.024,GOLD,1,6)
			S.box(deco,Vector3(j-2.5,0.0,side*3.16),Vector3(0.7,0.03,0.045),Color("ffcf6b"),0.012)
		var anchor := Vector3(3.14*side,0.038,0)
		S.box(deco,anchor,Vector3(0.36,0.115,0.36),Color("7d4233"),0.05).rotation.y = PI/4
		S.box(deco,anchor+Vector3.UP*0.045,Vector3(0.296,0.11,0.296),GOLD,0.04).rotation.y = PI/4
		S.star(deco,anchor+Vector3.UP*0.104,0.137,Color("aa5b35"),0,4).rotation.x = -PI/2
	for i in 18:
		S.box(deco,Vector3((i-8.5)/3,0.012,0),Vector3(0.19,0.03,0.044),Color("fff7d2"),0.013,0.15)

func preview(held: int, cell: Vector2i, cells: Array) -> void:
	for p: Vector2i in tiles:
		var c: Color = colors[p]
		if held >= 0:
			if p.y < 3:
				c = c.darkened(0.21)
			elif R.legal(cells,held,p):
				c = c.lerp(TEAL,0.23)
		tiles[p].material_override = S.paint(c)
	marker.visible = held >= 0 and tiles.has(cell)
	if marker.visible:
		marker.position = spot(cell)
		pad.material_override = S.paint(TEAL if R.legal(cells,held,cell) else CORAL,0.3)

func _meadow() -> void:
	# A little forest clearing with a brook on either side of the board.
	S.box(deco,Vector3(0,-1.13,0),Vector3(22,0.3,21),Color("3eb9ba"))
	S.box(deco,Vector3(0,-0.90,0),Vector3(8.1,0.68,8.35),Color("589956"),0.32)
	for side in [-1,1]:
		S.box(deco,Vector3(side*7.1,-0.96,0),Vector3(4.35,0.75,18),Color("408e63"),0.33)
		for z in range(-12,13):
			var p := Vector3(side*rng.randf_range(3.48,3.75),-0.72,z*0.38)
			S.ball(deco,p,Vector3(1.35,0.51,rng.randf_range(0.86,1.24)),Color("86c956"),0,10)
			S.ball(deco,Vector3(side*5.2,-0.75,z*0.42),Vector3(1.08,0.54,1.12),Color("5fb860"),0,10)
			for j in 2:
				S.ball(deco,Vector3(side*rng.randf_range(4.2,4.9),-0.977,p.z+rng.randf()),Vector3(rng.randf_range(0.06,0.41),0.014,0.043),Color("91f3d7"),0.1,8)
			if z%3 == 0:
				_pebble(Vector3(side*4.09,-0.84,p.z),rng.randf_range(0.35,0.73))
			if z%4 == 0:
				_shrub(p+Vector3(0,0.3,0),0.56)
			else:
				_flowers(p+Vector3(-side*0.05,0.227,0))
		for j in 14:
			var pos := Vector3(side*rng.randf_range(5.05,6.1),-0.64,-6.6+j*0.92)
			_tree(pos,rng.randf_range(1.25,2.35),j)
			_shrub(pos+Vector3(-side*0.22,0.23,-0.34),0.9)
		for j in 9:
			_tree(Vector3(side*rng.randf_range(6.0,7.1),-0.45,-5.8+j*1.45),2.65,j+2)
		for j in 5:
			var z := -2.5+j*1.29
			var p := Vector3(3.68*side,-0.15,z)
			S.cyl(deco,p,0.092,0.68,Color("975237"),0.93,9)
			S.cyl(deco,p+Vector3.UP*0.33,0.097,0.049,Color("ffcd75"),1.0,9)
			if j != 4:
				S.box(deco,p+Vector3(-side*0.04,0.14,0.64),Vector3(0.105,0.13,1.3),Color("cc8239"),0.026)
		for z in [-3.39,3.56]:
			_shrub(Vector3(3.39*side,-0.36,z),0.87)
			_mushroom(Vector3(3.57*side,-0.15,z-0.18),0.56)
			_mushroom(Vector3(3.27*side,-0.18,z+0.13),0.33)
	for j in 18:
		_tree(Vector3(-7.8+0.92*j,-0.84,rng.randf_range(-6.1,-5.1)),rng.randf_range(1.2,2.85),j)
	for j in 20:
		var x := (j-9.5)*0.42
		_shrub(Vector3(x,-0.53,-3.91),rng.randf_range(0.54,1.22))
		_flowers(Vector3(x,-0.34,-3.53))
		S.ball(deco,Vector3(x,-0.68,3.84),Vector3(1.18,0.49,1.06),Color("78bd55"),0,10)
		if absf(x)>1.0:
			_flowers(Vector3(x,-0.42,3.63))
			_shrub(Vector3(x,-0.39,4.24),rng.randf_range(0.60,0.98))

func _tree(p: Vector3, h: float, i: int) -> void:
	S.cyl(deco,p+Vector3.UP*h*0.29,h*0.097,h*0.62,Color("7b453a"),0.72,9)
	var palette := [["196c5a","289263","67ba53"],["21816b","32a775","89ce58"],["1e635b","20876c","55af63"]]
	var colorset: Array = palette[i%3]
	for j in 3:
		var center := p + Vector3.UP*h*(0.36+0.22*j)
		var radius := h*(0.44-0.076*j)
		var c := Color(colorset[j])
		S.cyl(deco,center+Vector3.UP*h*0.095,radius,h*0.36,c,0.14,11)
		S.ball(deco,center-Vector3.UP*h*0.073,Vector3(radius*2.01,h*0.155,radius*2.01),c,0,12)
		S.ball(deco,center+Vector3.UP*h*0.25,Vector3(radius*0.37,h*0.10,radius*0.37),c,0,10)

func _shrub(p: Vector3, size: float) -> void:
	for j in 5:
		var q := p+Vector3(sin(4*j)*0.31,0.09*j,cos(4*j)*0.25)*size
		var c := Color(["318a53","459f56","55b651","7cc547","a8d951"][j])
		S.ball(deco,q,Vector3(0.74,0.63,0.76)*size,c,0,12)

func _flowers(p: Vector3) -> void:
	for j in 4:
		var t := j*2.6
		S.ball(deco,p+Vector3(0.07*sin(t),0.061,0.065*cos(t)),Vector3(0.07,0.31,0.09),Color("419c45"),0,8).rotation.z = sin(t)*0.9
	var c := Color(["fff4e3","ffad31","ff896f"][rng.randi_range(0,2)])
	for j in 5:
		S.ball(deco,p+Vector3(0.071*sin(j*TAU/5),0.19,0.071*cos(j*TAU/5)),Vector3(0.109,0.09,0.112),c,0,8)
	S.ball(deco,p+Vector3.UP*0.226,Vector3(0.107,0.085,0.107),GOLD,0,8)

func _pebble(p: Vector3, size: float) -> void:
	S.ball(deco,p,Vector3(0.93,0.65,1.05)*size,Color("789c93"),0,8)
	S.ball(deco,p+Vector3(0.13,0.04,0.33),Vector3(0.53,0.42,0.52)*size,Color("abc2a6"),0,8)

func _mushroom(p: Vector3, size: float) -> void:
	S.cyl(deco,p+Vector3.UP*0.27*size,size*0.16,size*0.62,Color("ffe1aa"),0.75,12)
	S.ball(deco,p+Vector3.UP*0.6*size,Vector3(0.97,0.62,0.97)*size,Color("fc5940"))
	for j in 4:
		S.ball(deco,p+Vector3(0.27*sin(j*1.57),0.824,0.27*cos(j*1.57))*size,Vector3(0.175,0.086,0.172)*size,Color("fff6cb"),0,10)

