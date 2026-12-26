extends SubViewport
const Piece = preload("res://piece.gd")
const Battle = preload("res://battle.gd")
var figure: Piece
var unit: Battle.Unit
var angle:=0.0
var t:=0.0
var wind:=0.0

func _ready() -> void:
	size=Vector2i(480,480)
	transparent_bg=true
	msaa_3d=Viewport.MSAA_2X
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	world_3d=World3D.new()
	var env:=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e0e6ff")
	env.ambient_light_energy=0.67
	world_3d.environment=env
	var key:=DirectionalLight3D.new()
	add_child(key)
	key.rotation_degrees=Vector3(-34,-31,0)
	key.light_energy=0.91
	key.light_color=Color("ffebd4")
	var rim:=DirectionalLight3D.new()
	add_child(rim)
	rim.rotation_degrees=Vector3(-30,142,0)
	rim.light_color=Color("afedff")
	rim.light_energy=0.92
	var camera:=Camera3D.new()
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=1.64
	camera.position=Vector3(0,2.9,6.1)
	camera.look_at(Vector3(0,0.727,0))
	camera.current=true

func display(hero: int, gear: int, veteran: bool, look:=0) -> void:
	if not figure or figure.role!=hero or figure.outfit!=look:
		var changed:=not figure or figure.role!=hero
		if figure: figure.free()
		figure=Piece.new()
		add_child(figure)
		figure.build(0,hero,look)
		figure.showcase=true
		unit=Battle.Unit.new(0,Vector2i.ZERO)
		unit.role=hero
		unit.spec=preload("res://rules.gd").CLASSES[hero]
		if changed: angle=-0.17
		wind=0
	figure.dress(gear,veteran)
	render_target_update_mode=SubViewport.UPDATE_ALWAYS

func play() -> void:
	wind=0.35

func _process(delta: float) -> void:
	if render_target_update_mode==SubViewport.UPDATE_DISABLED or not figure: return
	t+=delta
	if wind>0:
		wind=maxf(0.0,wind-delta)
		unit.charge=ceili(unit.spec.charge*wind/0.35)
		if wind==0: figure.swing=1
	figure.facing=0
	figure.rotation.y=angle+sin(t*0.94)*0.064
	figure.animate(unit,delta,t,false,false)
