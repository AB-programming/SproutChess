extends SceneTree
const Look=preload("res://board_style.gd")
var failures:=0

func check(ok:bool,info:String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL ",info)

func _init() -> void:
	var path:=ProjectSettings.globalize_path("res://../artifacts/appearance-%d.cfg"%OS.get_process_id())
	var look:=Look.new()
	check(not look.restore(path) and look.landscape==0,"defaults")
	var pairs:=0
	for id in Look.NAMES.size():
		look.landscape=id
		for shade in Look.TILES.size():
			look.tiles=shade
			for enabled in [true,false]:
				look.weather=enabled
				check(look.save(path),"write preferences")
				var restored:=Look.new()
				check(restored.restore(path) and restored.landscape==id and restored.tiles==shade and restored.weather==enabled,"read preferences")
				for n in [false,true]:
					for stage in [-1,0,5]:
						var scene:=restored.scene_for(n,stage)
						var expected:int=id if id!=0 else (5 if stage>=0 else (2 if n else 1))
						check(scene==expected and restored.palette_for(scene)==(shade if shade else scene),"autoselect")
						pairs+=1
	var draft=look.copy()
	draft.landscape=0
	check(look.landscape==5,"cancel isolation")
	for values in [[-1,0,true],[99,2,false],[1,6,true],[1,3,1],["red",4,true]]:
		var cfg:=ConfigFile.new()
		for j in 3: cfg.set_value("board",["landscape","tiles","weather"][j],values[j])
		cfg.save(path)
		check(not look.restore(path) and look.landscape==5 and look.tiles==5 and not look.weather,"invalid file retains prior values")
	DirAccess.remove_absolute(path)
	print("Board settings round trips=72 combinations=",pairs," failures=",failures)
	quit(int(failures>0))
