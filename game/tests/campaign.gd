extends SceneTree
const R = preload("res://rules.gd")
const B = preload("res://battle.gd")
const T = preload("res://expedition.gd")
var failures:=0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _init() -> void:
	var t=T.new()
	var b=B.new()
	var loc:=ProjectSettings.globalize_path("res://../artifacts/campaign-"+str(OS.get_process_id())+".test")
	var old=t.snapshot()
	check(t.ally(0).armor==2 and t.ally(1).damage==30,"initial pair buffs")
	check(t.buy(4) and not t.buy(1) and not t.buy(5),"currency and availability")
	check(t.substitute(4,1) and not t.substitute(1,1) and not t.substitute(3,2),"valid swap")
	check(t.ally(0).armor==0 and t.ally(1).period==51,"swap changes bonds")
	t.cells[1]=Vector2i(5,5)
	check(t.persist(loc),"first save")
	var formation=t.snapshot()
	t.settle(true)
	check(t.persist(loc),"second save")
	var pending=t.snapshot()
	t.settle(true)
	check(t.snapshot()==pending and not t.buy(3),"no duplicate claim")
	t=T.new()
	check(t.restore(loc) and t.snapshot()==pending,"restore pending choice and lineup")
	check(not t.choose(5) and t.choose(2) and not t.choose(0),"one of three")
	check(t.persist(loc),"rotate backup")
	var loaded:=T.new()
	check(loaded.restore(loc) and loaded.snapshot()==t.snapshot(),"stage committed")
	var broken=FileAccess.open(loc,FileAccess.WRITE)
	broken.store_var({"level":-1})
	broken.close()
	check(loaded.restore(loc) and loaded.snapshot()==pending,"recover from backup")
	DirAccess.remove_absolute(loc)
	DirAccess.remove_absolute(loc+".bak")
	check(formation.team!=old.team and formation.cells!=old.cells,"copied state")
	t=T.new()
	t.team=[0,3,4]
	t.levels=[1,1,1,1,1]
	b.reset(t.cells,t.encounter())
	b.units[0].hp=25
	b.units[2].hp=0
	b._bloom(b.units[1])
	check(b.units[0].hp==45 and b.units[2].hp==0 and b.units[1].healed==20,"bloom heals with ember synergy and never revives")
	b.reset(t.cells,t.encounter())
	b.units[4].cell=Vector2i(2,0)
	b.units[4].dest=b.units[4].cell
	var hits: Array=[]
	b._impact(b.units[2],b.units[3],27,hits)
	check(hits.size()==3 and hits[1][2]==18,"splash")
	b._resolve(hits)
	check(b.units[3].spec.hp-b.units[3].hp==23,"guard armor")
	b.reset(t.cells,t.encounter())
	check(not b.cast("rain"),"not ready")
	b.tick=120
	b.units[0].hp=1
	check(b.cast("rain") and not b.cast("thunder"),"one order per tick")
	b.advance()
	check(b.units[0].hp==1+roundi(b.units[0].spec.hp*0.32) and b.casts==0 and not b.cast("rain"),"rain")
	t.gifts=[7]
	b.reset(t.cells,t.encounter())
	b.tick=120
	check(b.cast("thunder"),"queued strike")
	b.advance()
	check(b.units[3].hp<b.units[3].spec.hp and not b.cast("rain"),"cooldown")
	b.tick+=120
	check(b.cast("rain"),"extra order")
	b.advance()
	check(b.casts==0,"no extra use")
	t.stage=5
	b.reset(t.cells,t.encounter())
	var king=b.units[4]
	king.attempts=3
	hits=[]
	b._impact(king,b.units[1],30,hits)
	check(hits.size()==3 and hits[2][2]==20,"third hammer hits whole team")
	t=T.new()
	t.settle(false)
	check(t.ally(1).damage>28 and t.stage==0 and t.coins==6,"retry")
	t.restart(false)
	t.token=0
	var longest:=0
	var wins:=0
	for seed_id in 24:
		t=T.new()
		t.token=seed_id*7
		t.hard=seed_id%2==1
		while t.attempts<25 and not t.completed:
			for j in 4:
				var low=mini(t.levels[0],mini(t.levels[1],t.levels[2]))
				for h in [1,0,2]:
					if t.levels[h]==low and t.buy(h): break
			b.reset(t.cells,t.encounter())
			while b.result==0:
				if b.tick>=b.ready_at and b.casts>0: b.cast("thunder")
				b.advance()
			check(b.tick<R.LIMIT,"no deadlock")
			t.settle(b.result==1)
			if not t.offers.is_empty():
				check(t.valid(t.snapshot()),"valid rewards")
				t.choose(0)
		if t.completed:
			wins+=1
			check(t.clears==1 and t.valid(t.snapshot()),"valid finish")
		longest=maxi(t.attempts,longest)
	print("Seeded expeditions completed with fixed strategy: ",wins,"/24, longest ",longest," rounds. Failures=",failures)
	quit(int(failures>0))
