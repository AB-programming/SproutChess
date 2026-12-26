extends SceneTree
const R=preload("res://rules.gd")
const Trek=preload("res://expedition.gd")
const Battle=preload("res://battle.gd")
const Replay=preload("res://replay.gd")
var failures:=0
var samples:=0
var cases:=0

func check(ok:bool, info:String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL ",info)

func state(b) -> Array:
	var result:=[b.tick,b.result,b.order,b.orders.duplicate(),b.casts,b.ready_at,b.first_tick,b.first_hit,b.impact_at,b.warning,b.bolts.duplicate(true),b.events.duplicate(true),b.pet.uses,b.pet.charge,b.pet.value]
	for u in b.units:
		result.append([u.pos(),u.hp,u.shield,u.steps,u.cell,u.dest,u.attempts,u.target,u.charge,u.contacts,u.frozen,u.reborn,u.ready,u.dealt,u.healed])
	return result

func compare(cells:Array,data:Dictionary,spells:Array) -> void:
	var b:=Battle.new()
	b.reset(cells,data)
	var checkpoints:={0:state(b)}
	while b.result==0:
		if b.tick==120 and spells.size()>0: b.cast(spells[0])
		if b.tick==241 and spells.size()>1: b.cast(spells[1])
		b.advance()
		if b.tick%47==0 or b.tick in [1,59,60,61,119,120,121,180,241,242] or b.result!=0:
			checkpoints[b.tick]=state(b)
	var orders:Dictionary=b.orders.duplicate()
	var review:=Replay.new(cells,data,orders)
	check(review.original.ticks==b.tick and review.original.result==b.result,"same result")
	var targets:=checkpoints.keys()
	targets.reverse()
	targets.append_array([b.tick,0,1,b.tick])
	for tick in targets:
		review.seek(tick)
		check(state(review.cursor)==checkpoints[tick],"state at tick "+str(tick)+" in case "+str(cases))
		samples+=1
	review.seek(0)
	while review.cursor.result==0: review.advance()
	check(state(review.cursor)==state(b),"full playback")
	review.seek(99999)
	check(review.cursor.tick==b.tick,"clamp end")
	review.seek(-30)
	check(review.cursor.tick==0,"clamp start")
	check(not review.branch("rain"),"reject spell before charge")
	var next:int=review.adjacent(1)
	review.seek(next)
	check(next>0 and review.adjacent(-1)==0,"event navigation")
	review.seek(120)
	check(not review.branch("invalid"),"reject nonexistent spell")
	if data.is_empty():
		check(not review.branch("rain") and not review.branch("ice"),"drill playback only")
	elif b.tick>120:
		if not b.ice: check(not review.branch("ice"),"respect ice unlock")
		check(review.branch("thunder") and review.track.orders=={120:"thunder"},"replace remaining commands")
		review.seek(121)
		check(not review.available("rain"),"cooldown")
		if data.casts==2 and review.track.ticks>241:
			review.seek(240)
			check(not review.available("rain"),"last cooldown tick")
			review.seek(241)
			check(review.branch("rain") and review.track.orders=={120:"thunder",241:"rain"},"second spell retains first")
		review.clear_spells()
		review.seek(120)
		check(review.preview and review.track.orders.is_empty() and review.cursor.casts==data.casts,"clear all")
		review.restore_original()
		review.seek(review.track.ticks)
		check(not review.preview and state(review.cursor)==state(b) and orders==b.orders,"restore original")
	cases+=1

func check_search() -> void:
	var t:=Trek.new()
	t.stage=1
	t.night=true
	t.pair(2,2)
	var saved:=t.snapshot()
	var r:=Replay.new(t.cells,t.encounter(),{})
	r.find_plan()
	check(r.searching(),"search starts")
	r.seek(35)
	check(not r.searching() and not r.preview and r.cursor.tick==35,"seek cancels search")
	r.find_plan()
	while r.searching(): r.planner.work(r.cells,r.setup)
	r.seek(r.use_best())
	check(r.original.result==2 and r.track.result==1 and r.planner.victory and r.planner.tested>5,"win found")
	print("Search night plans=",r.planner.tested," choice=",r.track.orders," ticks=",r.track.ticks)
	check(t.snapshot()==saved,"search isolated")
	t.gifts=[7]
	t.book.medals=[7,7,7,0,0,0]
	r=Replay.new(t.cells,t.encounter(),{120:"ice",241:"thunder"})
	r.find_plan()
	while r.searching(): r.planner.work(r.cells,r.setup)
	r.seek(r.use_best())
	check(r.planner.tested>20 and r.track.result==1 and r.track.orders.size()<=2,"two casts search with ice")
	print("Search double plans=",r.planner.tested," choice=",r.track.orders," ticks=",r.track.ticks)
	r=Replay.new(R.DEFAULT,{}, {})
	r.find_plan()
	check(not r.searching(),"drill has no spell search")

func _init() -> void:
	check_search()
	compare(R.DEFAULT,{},[])
	compare(R.EXPOSED,{},[])
	var saved:=Trek.new()
	for i in 6: saved.book.earn(i,7)
	for stage in 6:
		var winter:=Trek.new()
		winter.start_snow(saved,stage)
		winter.pair(stage%3,(stage+1)%3)
		winter.cells=winter.wave_data().tiles.keys()
		if winter.cells.size()==2: winter.cells.append(Vector2i(5,3))
		compare(winter.cells,winter.encounter(),["ice"])
		var t:=Trek.new()
		t.stage=stage
		t.levels=[3,3,3,3,3]
		t.team=[0,3,4] if stage%2 else [0,2,1]
		t.gifts=[7]
		t.night=true
		t.book.slots[0]=5
		t.book.slots[t.team[1]]=4
		t.book.affinity=[8,3,0]
		t.pair(stage%3,2)
		compare(t.cells,t.encounter(),["rain","thunder"])
	var trial:=Trek.new()
	trial.start_trial(saved)
	for wave in 10:
		compare(trial.cells,trial.encounter(),["thunder"])
		trial.next_wave()
	var long_game:=Trek.new().encounter()
	for spec in long_game.specs:
		spec.hp=50000
		spec.damage=1
	compare(R.DEFAULT,long_game,[])
	print("Replay modes, checkpoints, skills and branches. Cases=",cases," seek comparisons=",samples," failures=",failures)
	quit(int(failures>0))
