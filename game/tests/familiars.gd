extends SceneTree
const Trek=preload("res://expedition.gd")
const Battle=preload("res://battle.gd")
const F=preload("res://familiar.gd")
const R=preload("res://rules.gd")
var failures:=0

func check(condition:bool, message:String) -> void:
	if not condition:
		failures+=1
		printerr("FAIL ",message)

func _init() -> void:
	test_save()
	test_party()
	test_skills()
	test_encounters()
	print("Spirits migration, rewards, skills and 540 battles. Failures=",failures)
	quit(int(failures>0))

func test_save() -> void:
	var base:=ProjectSettings.globalize_path("res://../artifacts/spirit-%d"%OS.get_process_id())
	var old:=base+"-v4"
	var t:=Trek.new()
	t.book.earn(0,7)
	t.book.best=5
	t.buy(3)
	t.substitute(3,1)
	t.night=true
	t.settle(true)
	var original:=t.snapshot()
	original.erase("pet")
	original.erase("buddy")
	original.book.erase("affinity")
	var file:=FileAccess.open(old,FileAccess.WRITE)
	file.store_var(original)
	file.close()
	var hash_before:=FileAccess.get_sha256(old)
	var imported:=Trek.new()
	check(imported.restore(base,"","",old) and imported.migrated and imported.snapshot()==t.snapshot(),"v4 import including pending blessings and snow medals")
	check(not imported.pair(2,0) and imported.choose(0),"no pairing while choosing rewards")
	imported.pair(2,0)
	imported.book.affinity=[2,3,8]
	var expected:=imported.snapshot()
	check(imported.persist(base),"save current")
	var loaded:=Trek.new()
	check(loaded.restore(base,"","",old) and not loaded.migrated and loaded.snapshot()==expected,"v5 takes priority")
	check(loaded.pair(0,1) and loaded.persist(base),"rotate backup")
	for field in ["pet","buddy"]:
		var data:=expected.duplicate(true)
		data[field]=3
		check(not loaded.valid(data),"reject invalid "+field)
	for invalid in [[1,2],[0,1,-1],[0,"a",0]]:
		var data:=expected.duplicate(true)
		data.book.affinity=invalid
		check(not loaded.valid(data),"reject invalid affinity")
	file=FileAccess.open(base,FileAccess.WRITE)
	file.store_8(0)
	file.close()
	check(loaded.restore(base,"","",old) and loaded.snapshot()==expected,"v5 backup recovery")
	check(FileAccess.get_sha256(old)==hash_before,"v4 untouched")
	for path in [old,base,base+".bak"]: DirAccess.remove_absolute(path)

func test_party() -> void:
	var t:=Trek.new()
	check(not t.pair(3,2) and not t.pair(0,-1) and t.pair(F.DRAGON,1),"pair bounds")
	t.buy(3)
	t.substitute(3,1)
	check(t.encounter().roles[t.buddy]==3,"follow replacement")
	t.settle(false)
	check(t.book.affinity==[0,0,0],"no gain on loss")
	t.settle(true)
	t.settle(true)
	check(t.book.affinity==[1,0,0] and t.reward.affinity==1,"reward once")
	t.choose(0)
	t.night=true
	t.settle(true)
	check(t.book.affinity==[3,0,0] and t.reward.affinity==2,"night bonus")
	t.restart(false)
	check(t.pet==0 and t.buddy==1 and t.book.affinity==[3,0,0],"restart keeps spirit")
	var b:=Battle.new()
	b.reset(t.cells,t.encounter())
	check(b.pet.power==24 and F.level(2)==0 and F.level(7)==1 and F.level(8)==2,"rank thresholds")
	var side:=Trek.new()
	side.start_trial(t)
	check(side.pet==0 and side.buddy==1 and side.pair(1,2),"trial selection")
	side.settle(true)
	side.next_wave()
	check(side.pet==1 and side.buddy==2,"trial keeps temporary selection")
	side=Trek.new()
	check(side.start_snow(t,0) and side.pet==0 and side.buddy==1 and side.pair(2,2),"snow selection")
	b.reset(side.cells,side.encounter())
	b.result=Battle.Outcome.WIN
	side.settle_snow(b)
	check(t.pet==0 and t.buddy==1 and t.book.affinity==[3,0,0],"side modes cannot change original choice or points")
	check(t.pair(-1,1) and t.encounter().pet==-1,"rest")

func test_skills() -> void:
	var t:=Trek.new()
	var b:=Battle.new()
	t.pair(F.DRAGON,2)
	b.reset(t.cells,t.encounter())
	var hits:=[]
	b._impact(b.units[0],b.units[3],1,hits)
	for i in 2: b._impact(b.units[2],b.units[3],1,hits)
	check(b.pet.charge==2 and b.pet.uses==0,"only partner charges")
	hits.clear()
	b._impact(b.units[2],b.units[3],1,hits)
	check(hits==[[2,3,1],[F.FLAME,3,18],[F.FLAME,5,18]],"dragon hits diagonal but not distant enemy")
	b.units[5].hp=4
	b._resolve(hits)
	check(b.pet.value==22 and b.units[2].dealt==1,"no overkill or double attribution")
	t.cells[2]=Vector2i(2,4)
	t.pair(F.WHALE,2)
	b.reset(t.cells,t.encounter())
	b.advance()
	check(b.units[0].shield==18 and b.units[2].shield==18 and b.units[1].shield==0,"opening radius")
	var hp:int=b.units[0].hp
	b._resolve([[-1,0,9]])
	check(b.units[0].hp==hp and b.units[0].shield==9 and b.pet.value==9,"absorb first")
	check(b.events.back().type=="absorb" and b.events.back().amount==9,"floating shield number")
	for i in 3: b._impact(b.units[2],b.units[3],1,[])
	check(b.pet.uses==2 and b.units[0].shield==18 and b.units[2].shield==18,"refresh without stacking")
	b._resolve([[-1,0,25]])
	check(b.units[0].hp==hp-7 and b.pet.value==27,"partial shield")
	t.pair(F.BEE,2)
	b.reset(t.cells,t.encounter())
	b.units[0].hp=30
	b.units[2].hp=31
	for i in 2: b._impact(b.units[2],b.units[3],1,[])
	check(b.units[0].hp==54 and b.pet.value==24,"nearby bonus")
	b.units[0].hp=0
	b.units[1].hp=1
	for i in 2: b._impact(b.units[2],b.units[3],1,[])
	check(b.units[0].hp==0 and b.units[1].hp==17 and b.pet.value==40,"distant heal without revival")
	b.units[1].hp=b.units[1].spec.hp
	b.units[2].hp=b.units[2].spec.hp-3
	for i in 2: b._impact(b.units[2],b.units[3],1,[])
	check(b.pet.value==43 and b.units[2].hp==b.units[2].spec.hp,"effective healing only")
	b.units[2].hp=0
	b._impact(b.units[2],b.units[3],1,[])
	check(b.pet.charge==0,"no charge from late projectile")
	b.reset(t.cells)
	check(b.pet.kind==-1 and b.pet.value==0 and b.units[2].shield==0,"drill clean reset")

func test_encounters() -> void:
	var t:=Trek.new()
	var b:=Battle.new()
	for id in 3:
		var activations:=0
		for slot in 3:
			t.pair(id,slot)
			for x in 5:
				for y in 5:
					for z in 5:
						if x==y or x==z or y==z: continue
						t.team=[x,y,z]
						t.levels=[2,2,2,2,2]
						t.stage=(x+y+z+slot)%Trek.STAGES.size()
						t.book.affinity[id]=F.LEVELS[(x+y+slot)%3]
						b.reset(t.cells,t.encounter())
						while b.result==0 and b.tick<R.LIMIT: b.advance()
						check(b.result!=0 and b.pet.charge<F.NEED[id] and b.pet.value>=0,"bounded battle")
						activations+=b.pet.uses
		print("Spirit ",id," activations=",activations," in 180 battles")
		check(activations>0,"triggered in simulation")
