extends "res://showcase.gd"
const F=preload("res://familiar.gd")
const Spirit=preload("res://spirit_model.gd")
const WIDTH:=384
const HEIGHT:=304
const SPACE:=1.64*WIDTH/HEIGHT
var pets:=[]
var focus:=0

func _ready() -> void:
	super._ready()
	size=Vector2i(3*WIDTH,HEIGHT)

func present(points:Array, index:int) -> void:
	if pets.is_empty():
		for i in 3:
			var pet:=Spirit.new()
			add_child(pet)
			pet.position=Vector3((i-1)*SPACE,0.69,0)
			pets.append(pet)
	for i in 3:
		pets[i].display(i,F.level(points[i]))
		pets[i].burst=0
	focus=index
	render_target_update_mode=SubViewport.UPDATE_ALWAYS

func choose(index:int) -> void:
	focus=index
	pets[index].burst=1

func _process(delta:float) -> void:
	if render_target_update_mode==SubViewport.UPDATE_DISABLED: return
	t+=delta
	for i in pets.size():
		var pet=pets[i]
		pet.rotation.y=sin(t*1.13+i*2.13)*0.37-0.39
		pet.scale=pet.scale.lerp(Vector3.ONE*(1.02 if i==focus else 0.90),1-exp(-delta*11))
		pet.animate(t,delta)
