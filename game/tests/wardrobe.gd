extends SceneTree
const Wardrobe=preload("res://wardrobe.gd")
const Trek=preload("res://expedition.gd")
const Puzzles=preload("res://puzzles.gd")
const Piece=preload("res://piece.gd")
const Battle=preload("res://battle.gd")
const R=preload("res://rules.gd")
var failures:=0
var combinations:=0

func check(ok:bool,info:String) -> void:
	if not ok:
		failures+=1
		printerr("FAILED ",info)

func achievements() -> void:
	var source:=Trek.new()
	var puzzle:=Puzzles.new()
	var locked:=Wardrobe.milestones(source,puzzle)
	for id in 8: check(Wardrobe.available(id,locked)==(id<3),"initial styles")
	source.book.night_wins=1
	source.book.medals[0]=3
	source.book.best=2
	puzzle.records[0]={"gold":true}
	puzzle.records[1]={"gold":false}
	puzzle.records[2]={"gold":true}
	var partial:=Wardrobe.milestones(source,puzzle)
	check(Wardrobe.additions(locked,partial)==[3],"first night, incomplete milestones")
	source.book.medals[0]=7
	source.book.best=3
	puzzle.records[1].gold=true
	source.clears=1
	var full:=Wardrobe.milestones(source,puzzle)
	check(Wardrobe.additions(partial,full)==[4,5,6,7],"stars, trial, gold leaves and campaign")
	check(Wardrobe.additions(full,full).is_empty(),"no repeat unlocks")
	source.restart(false)
	check(full==Wardrobe.milestones(source,puzzle),"achievements survive new expedition")
	check(not Wardrobe.available(-1,full) and not Wardrobe.available(8,full),"unknown style")

func storage() -> void:
	var path:=ProjectSettings.globalize_path("res://../artifacts/looks-%d.cfg"%OS.get_process_id())
	var w:=Wardrobe.new()
	var full:=Wardrobe.TARGET.duplicate()
	var locked:=[0,0,0,0,0,0,0,0]
	check(not w.restore(full,path),"clean install")
	w.open(0,locked)
	w.preview(1)
	w.focus(1)
	w.preview(7)
	w.match_all()
	check(w.choice==7 and w.draft==[1,0,0,0,0] and not w.save(path),"locked preview cannot equip")
	w.open(0,full)
	check(w.draft==w.worn and w.choice==0,"discard preview")
	for look in 8:
		w.preview(look)
		w.match_all()
		check(w.save(path),"write or replace file")
		var loaded:=Wardrobe.new()
		check(loaded.restore(full,path) and loaded.worn==[look,look,look,look,look],"reload all")
	for i in 5:
		w.focus(i)
		w.preview(i+2)
	check(w.worn==[7,7,7,7,7] and w.save(path),"save mixed looks")
	var prior:=w.worn.duplicate()
	w.reset()
	check(w.draft==[0,0,0,0,0] and w.worn==prior,"reset is staged")
	check(not w.save(path+"/missing") and w.error and w.worn==prior,"write failure isolated")
	var recovered:=Wardrobe.new()
	check(recovered.restore(full,path) and recovered.worn==[2,3,4,5,6],"recovered after error")
	check(recovered.restore(locked,path) and recovered.worn==[2,0,0,0,0],"locked on different save")
	var config:=ConfigFile.new()
	config.set_value("looks","heroes",[-1,"2",false,42,1])
	config.save(path)
	check(recovered.restore(full,path) and recovered.worn==[0,0,0,0,1],"bad slots isolated")
	config.set_value("looks","heroes",[1,2])
	config.save(path)
	check(not recovered.restore(full,path),"reject short array")
	DirAccess.remove_absolute(path)

func models() -> void:
	var t:=Trek.new()
	var setup:=t.encounter()
	var b:=Battle.new()
	b.reset(t.cells,setup)
	for hero in 5:
		var unit:=Battle.Unit.new(0,Vector2i.ZERO)
		unit.role=hero
		unit.spec=R.CLASSES[hero]
		for look in 8:
			var piece:=Piece.new()
			piece.build(0,hero,look)
			piece.dress(hero,true)
			check(piece.outfit==look and piece.charm_id==hero and piece.crowned,"outfit alongside equipment")
			check((piece.costume!=null)==(look!=0) and not piece.outlines.is_empty(),"attachments and outlines")
			piece.highlight(true)
			unit.charge=unit.spec.charge
			piece.animate(unit,0.016,0.12,true,false)
			piece.swing=1
			unit.charge=0
			piece.animate(unit,0.016,1.75,false,true)
			piece.reset()
			check(piece.head.transform.is_finite() and not piece.hovered,"animation and highlight reset")
			piece.free()
			combinations+=1
	for role in 8:
		var enemy:=Piece.new()
		enemy.build(3,role,7)
		check(enemy.outfit==0 and enemy.costume==null,"enemies unchanged")
		enemy.free()
	check(t.encounter()==setup,"no writes to rules")
	while not b.result: b.advance()
	check(b.tick==378 and b.result==1,"original battle")

func _init() -> void:
	achievements()
	storage()
	models()
	print("WARDROBE combinations=",combinations," enemies=8 unlocks=5 file_roundtrips=8 failures=",failures)
	quit(int(failures>0))
