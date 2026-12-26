extends SceneTree
const Trek=preload("res://expedition.gd")
const Snow=preload("res://snow.gd")
const Battle=preload("res://battle.gd")
const R=preload("res://rules.gd")
var failures:=0

func check(condition:bool, message:String) -> void:
	if not condition:
		failures+=1
		printerr("FAIL ",message)

func _init() -> void:
	test_migration()
	test_rules()
	test_solutions()
	print("Snow migration, medals, spell, bosses and 360 formations. Failures=",failures)
	quit(int(failures>0))

func test_migration() -> void:
	var base:=ProjectSettings.globalize_path("res://../artifacts/winter-%d"%OS.get_process_id())
	var old:=base+"-v3"
	var t:=Trek.new()
	t.buy(3)
	t.substitute(3,1)
	t.night=true
	t.book.best=8
	t.book.xp[3]=14
	t.book.equip(1,1,0)
	t.settle(true)
	var expected:=t.snapshot()
	var original:=t.snapshot()
	original.erase("pet")
	original.erase("buddy")
	original.book.erase("affinity")
	original.book.erase("medals")
	var file:=FileAccess.open(old,FileAccess.WRITE)
	file.store_var(original)
	file.close()
	var hash_before:=FileAccess.get_sha256(old)
	var imported:=Trek.new()
	check(imported.restore(base,"",old) and imported.migrated and imported.snapshot()==expected,"v3 migration including pending gifts")
	imported.book.earn(0,3)
	imported.book.earn(1,7)
	imported.book.earn(2,7)
	check(imported.book.stars()==8 and not imported.encounter().ice,"ice locked at eight")
	var prize:=imported.book.earn(0,5)
	check(prize.unlock and prize.dust==1 and imported.encounter().ice,"one missing star unlocks ice")
	check(imported.book.earn(0,7).dust==0 and imported.book.medals[0]==7,"no extra payout")
	check(imported.persist(base) and FileAccess.get_sha256(old)==hash_before,"preserve v3")
	var copy:=Trek.new()
	check(copy.restore(base,"",old) and not copy.migrated and copy.snapshot()==imported.snapshot(),"v4 takes priority")
	copy.restart(false)
	check(copy.book.stars()==9 and copy.encounter().ice and not copy.night,"permanent rewards")
	for invalid in [[0,1,0,0,0,0],[4,0,0,0,0,0],[8,0,0,0,0,0],[1,1]]:
		expected.book.medals=invalid
		check(not t.valid(expected),"invalid badges")
	DirAccess.remove_absolute(old)
	DirAccess.remove_absolute(base)

func test_rules() -> void:
	var source:=Trek.new()
	var t:=Trek.new()
	check(not t.start_snow(source,1) and not t.start_snow(source,-1),"level lock")
	check(t.start_snow(source,0) and not t.buy(0) and not t.persist("res://../artifacts/temporary-side-mode"),"temporary team")
	var hp:int=t.ally(0).hp
	var damage:int=t.ally(1).damage
	t.cells[0]=Vector2i(2,3)
	t.cells[2]=Vector2i(3,5)
	check(t.ally(0).hp==roundi(hp*1.55) and t.ally(1).damage==roundi(damage*1.45),"defense and attack tiles")
	var b:=Battle.new()
	b.reset(t.cells,t.encounter())
	b.tick=120
	check(not b.cast("ice"),"early unlock refused")
	var hare=b.units[4]
	var target=b.units[0]
	b._impact(hare,target,20,[])
	check(target.frozen==0,"first snowball")
	b._impact(hare,target,20,[])
	check(target.frozen==36,"second snowball freezes")
	b.result=Battle.Outcome.LOSS
	t.settle_snow(b)
	check(t.book.stars()==0 and t.book.dust==6,"no medal on loss")
	for i in 5: source.book.earn(i,7)
	t=Trek.new()
	t.start_snow(source,5)
	t.cells[2]=Vector2i(1,4)
	check(t.ally(1).period==40,"wind haste")
	b.reset(t.cells,t.encounter())
	var stag=b.units[4]
	stag.contacts=2
	b._impact(stag,b.units[2],20,[])
	for i in 3: check(b.units[i].frozen==48,"stag freezes all allies")
	b.tick=120
	check(b.cast("ice") and not b.cast("rain"),"queue ice")
	b.advance()
	for i in range(3,6): check(b.units[i].frozen==107,"freeze all enemies")
	check(b.casts==0 and not b.cast("thunder"),"shared charges")
	b.reset(t.cells)
	check(not b.ice,"drill isolated")
	check(Snow.score(1,t.team,t.cells,3,360,false)==7 and Snow.score(1,t.team,t.cells,2,361,false)==1,"time boundary")
	check(Snow.score(3,t.team,t.cells,2,390,true)==5 and Snow.score(3,t.team,t.cells,2,390,false)==1,"no tactics goal")

func test_solutions() -> void:
	var saved:=Trek.new()
	var b:=Battle.new()
	for stage in Snow.STAGES.size():
		var t:=Trek.new()
		t.start_snow(saved,stage)
		t.cells=Snow.STAGES[stage].tiles.keys()
		if t.cells.size()==2: t.cells.append(Vector2i(5,3))
		var perfect:=0
		var victories:=0
		for x in 5:
			for y in 5:
				for z in 5:
					if x==y or y==z or z==x: continue
					t.team=[x,y,z]
					b.reset(t.cells,t.encounter())
					while b.result==0:
						if b.tick==120 and stage!=3: b.cast("thunder")
						b.advance()
					if b.result==Battle.Outcome.WIN:
						victories+=1
						if Snow.score(stage,t.team,t.cells,b.count(0),b.tick,b.casts==1)==7: perfect+=1
		print("Snow stage ",stage+1," victories=",victories," three stars=",perfect," of 60")
		check(perfect>0,"three stars possible without gear")
		saved.book.earn(stage,7)
