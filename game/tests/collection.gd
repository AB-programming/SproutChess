extends SceneTree
const Trek=preload("res://expedition.gd")
const Battle=preload("res://battle.gd")
const Rules=preload("res://rules.gd")
var failures:=0

func check(ok: bool, text: String) -> void:
	if not ok:
		printerr("FAIL ",text)
		failures+=1

func _init() -> void:
	var legacy:=ProjectSettings.globalize_path("res://../artifacts/migration-%d"%OS.get_process_id())
	var path:=legacy+"-new"
	var d:={"stage":2,"coins":4,"team":[0,4,3],"levels":[2,1,1,1,1],
		"cells":[Vector2i(3,3),Vector2i(2,5),Vector2i(1,5)],"gifts":[1,6],"offers":[3,5,2],
		"losses":0,"attempts":4,"clears":2,"hard":true,"completed":false,"token":786}
	var f:=FileAccess.open(legacy,FileAccess.WRITE)
	f.store_var(d)
	f.close()
	var old:=FileAccess.get_sha256(legacy)
	var t:=Trek.new()
	check(t.restore(path,legacy) and t.migrated,"v2 import")
	for key in d: check(t.get(key)==d[key],"preserve "+key)
	check(t.book.dust==12 and t.book.owned.is_empty(),"legacy clear bonus")
	check(t.choose(0) and t.book.equip(3,5,t.clears),"reward and equip")
	t.night=true
	check(t.persist(path) and FileAccess.get_sha256(legacy)==old,"v2 remains untouched")
	var loaded:=Trek.new()
	check(loaded.restore(path,legacy) and not loaded.migrated and loaded.snapshot()==t.snapshot(),"v3 precedence")
	var bad:=loaded.snapshot()
	bad.book.slots[1]=5
	check(not t.valid(bad),"duplicate item rejected")
	bad=loaded.snapshot()
	bad.book.owned=[6]
	check(not t.valid(bad),"unknown item rejected")
	DirAccess.remove_absolute(legacy)
	DirAccess.remove_absolute(path)
	t.restart(false)
	check(not t.night and t.book.slots[3]==5 and t.book.dust==3,"restart keeps inventory")
	var b:=Battle.new()
	t=Trek.new()
	var book=t.book
	book.dust=100
	check(not book.equip(0,5,0),"boss lock")
	check(book.equip(0,0,0) and t.ally(0).hp==188,"health")
	check(book.equip(0,0,0) and t.ally(0).hp==158 and book.dust==96,"remove")
	check(book.equip(2,0,0) and book.equip(0,0,0) and book.slots[2]==-1 and book.dust==96,"transfer")
	check(book.equip(1,1,0) and t.ally(1).period==50,"haste")
	check(book.equip(1,2,0) and t.ally(1).damage==36,"power")
	book.equip(0,3,0)
	b.reset(t.cells,t.encounter())
	var guard=b.units[0]
	guard.target=3
	guard.charge=1
	guard.attempts=1
	guard.hp=35
	b.units[3].cell=Vector2i(1,2)
	b.units[3].dest=b.units[3].cell
	b.advance()
	check(guard.hp==57,"second attack restores hp")
	book.equip(1,4,0)
	b.reset(t.cells,t.encounter())
	var target=b.units[3]
	b.units[2].contacts=2
	b._impact(b.units[2],target,20,[])
	check(target.frozen==36,"freeze triggered")
	for i in 36: b.advance()
	check(target.steps==0 and target.charge==0 and target.frozen==0,"freeze duration")
	book.equip(0,5,1)
	b.reset(t.cells,t.encounter())
	guard=b.units[0]
	b._resolve([[3,0,999],[4,0,999]])
	check(guard.hp==47 and guard.reborn,"revival after simultaneous hits")
	b._resolve([[3,0,999]])
	check(guard.hp==0,"only one revival")
	t=Trek.new()
	t.night=true
	b.reset(t.cells,t.encounter())
	var meteor_hits: Array=[]
	b.tick=150
	b._meteor(meteor_hits)
	check(meteor_hits.is_empty() and b.impact_at==210,"warning before impact")
	b.tick=210
	b._meteor(meteor_hits)
	check(meteor_hits.size()==1 and b.impact_at==0,"spread avoids extra hits")
	b.units[0].dealt=74
	t.settle(true,b.units)
	var paid:=t.book.state()
	t.settle(true,b.units)
	check(t.book.state()==paid and t.book.xp[0]==2 and t.book.damage[0]==74 and t.book.dust==9,"single payout")
	t.restart(false)
	t.settle(false)
	check(t.book.state()==paid,"no loss rewards")
	t.restart(false)
	t.book.xp=[16,8,8,8,8]
	check(t.ally(0).armor==5 and t.ally(0).hp==174 and t.ally(1).reach>4.8,"permanent unlocks")
	b.reset(t.cells)
	check(not b.night and not b.units[0].spec.has("trained") and b.units[0].spec.hp==158,"practice isolated")
	test_trial(path)
	test_wave_balance()
	print("Legacy migration, mastery, item effects, night, trial and reward tests. Failures=",failures)
	quit(int(failures>0))

func test_trial(path:String) -> void:
	var t:=Trek.new()
	t.night=true
	t.buy(1)
	t.book.equip(0,0,0)
	var saved:=t.snapshot()
	var trial:=Trek.new()
	trial.start_trial(t)
	check(trial.ally(0).gear==0 and not trial.buy(0),"trial loadout")
	check(trial.substitute(4,2) and t.team[2]==1,"isolated team")
	check(not trial.persist(path) and not FileAccess.file_exists(path),"cannot save temporary party")
	var b:=Battle.new()
	for n in range(1,21):
		if n>1: trial.next_wave()
		var wave:=trial.wave_data()
		check(trial.night==(n%4==0) and (Rules.KING in wave.foes)==(n%5==0),"night and boss schedule")
		check(wave.cells.size()==3 and wave.foes.size()==3,"full lineup")
		b.reset(trial.cells,trial.encounter())
		while b.result==0: b.advance()
		check(b.tick<Rules.LIMIT,"wave finishes")
		# Force a clear even on high waves to exercise the whole reward cycle.
		trial.settle(true)
		trial.settle(true)
		check(t.book.best==n and t.book.dust==saved.book.dust+n,"one reward per record")
	saved.book.dust+=20
	saved.book.best=20
	check(t.snapshot()==saved and t.persist(path),"original expedition can save record")
	var loaded:=Trek.new()
	check(loaded.restore(path) and loaded.snapshot()==saved,"trial rewards restored")
	DirAccess.remove_absolute(path)
	trial=Trek.new()
	trial.start_trial(loaded)
	trial.settle(true)
	check(trial.reward.is_empty() and loaded.snapshot()==saved,"replay no duplicate reward")
	trial.next_wave()
	trial.settle(false)
	check(loaded.snapshot()==saved,"loss ends trial without reward")

func test_wave_balance() -> void:
	var b:=Battle.new()
	for veteran in [false,true]:
		var t:=Trek.new()
		var trial:=Trek.new()
		if veteran:
			t.book.xp=[16,16,16,16,16]
			t.book.dust=40
			t.book.equip(0,5,1)
			t.book.equip(1,4,1)
			t.book.equip(2,3,1)
		trial.start_trial(t)
		for i in 30:
			b.reset(trial.cells,trial.encounter())
			while b.result==0:
				if b.tick==b.ready_at: b.cast("thunder")
				b.advance()
			trial.settle(b.result==1)
			if b.result!=1: break
			trial.next_wave()
		print("Trial with default formation, veteran=",veteran," cleared=",t.book.best)
		check(t.book.best>=5 and t.book.best<30,"first boss beatable and later difficulty increases")
