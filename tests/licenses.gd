extends SceneTree

func _init() -> void:
	var file := FileAccess.open("res://../dist/SproutChess/Godot-LICENSES.txt",FileAccess.WRITE)
	file.store_line("Godot Engine " + Engine.get_version_info().string)
	file.store_line(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		file.store_line("\n"+component.name)
		for part in component.parts:
			file.store_line("License: "+part.license)
			for notice in part.copyright:
				file.store_line("Copyright "+notice)
	for name in Engine.get_license_info():
		file.store_line("\n"+name+"\n"+Engine.get_license_info()[name])
	file.close()
	quit()
