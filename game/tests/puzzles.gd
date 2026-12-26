extends SceneTree
const Puzzle=preload("res://puzzles.gd")
const Battle=preload("res://battle.gd")
const R=preload("res://rules.gd")
const Replay=preload("res://replay.gd")
var failures:=0
var total:=0
var winning:=0
var gold_moves:=0

func check(ok:bool,info:String) -> void:
	if not ok:
		failures+=1
		printerr("FAILED ",info)

func simulate(cells:Array,setup:Dictionary) -> Battle:
	var battle:=Battle.new()
	battle.reset(cells,setup)
	while not battle.result: battle.advance()
	return battle

func _init() -> void:
	var path:=ProjectSettings.globalize_path("res://../artifacts/puzzles-%d.save"%OS.get_process_id())
	var puzzle:=Puzzle.new()
	check(not puzzle.active() and not puzzle.restore(path),"empty journal")
	for id in Puzzle.STAGES.size():
		puzzle.enter(id)
		var data:=puzzle.stage()
		var setup:=puzzle.encounter()
		var initial:=simulate(data.start,setup)
		check(initial.result==Battle.Outcome.LOSS and initial.casts==0 and initial.orders.is_empty(),"starts with a defeat")
		check(puzzle.moved(data.start)==-1 and not puzzle.finish(data.start,initial),"unchanged puzzle ignored")
		check(puzzle.moved([data.start[1],data.start[0],data.start[2]])==-2,"two changes")
		check(puzzle.moved([data.start[2],data.start[1],data.start[2]])==-2,"stacking")
		check(puzzle.moved(puzzle.placed(1,Vector2i(3,2)))==-2,"enemy side")
		var wins:=0
		var gold:=0
		var best:=R.LIMIT+1
		for slot in 3:
			for k in 18:
				var cell:=Vector2i(k%6,k/6+3)
				if cell in data.start: continue
				var cells:=puzzle.placed(slot,cell)
				check(puzzle.moved(cells)==slot,"exactly one friend")
				var battle:=simulate(cells,setup)
				var changed:=puzzle.finish(cells,battle)
				if battle.result==1:
					wins+=1
					if puzzle.last.gold:
						gold+=1
						best=mini(best,battle.tick)
				else: check(not changed and not puzzle.last.gold,"loss cannot award")
				total+=1
		check(puzzle.tried.size()==45 and wins>gold and gold>0,"both ordinary and gold solutions")
		if puzzle.records[id].is_empty(): continue
		var record:Dictionary=puzzle.records[id]
		check(record.gold and record.ticks==best,"best gold retained")
		var answer:=puzzle.placed(data.slot,data.target)
		var replay:=Replay.new(answer,setup,{})
		var solved:=simulate(answer,setup)
		check(not puzzle.finish(answer,solved) and puzzle.last.gold and solved.result==1,"hint is a valid gold solution")
		check(replay.original.ticks==solved.tick and replay.original.result==1,"deterministic replay")
		check(puzzle.persist(path),"save and replace")
		print("PUZZLE ",id+1," start=",initial.result," legal=45 wins=",wins," gold=",gold," hint_tick=",solved.tick," best_gold_tick=",best)
		winning+=wins
		gold_moves+=gold
	var restored:=Puzzle.new()
	check(restored.restore(path) and restored.records==puzzle.records and restored.cleared()==9 and restored.cleared(true)==9,"round trip")
	check(not restored.persist(path+"/missing"),"write failure")
	for bad in [0,{},null,{"slot":-1},[],{"slot":3,"cell":Vector2i(0,5),"ticks":22,"alive":1,"gold":true,"hp":20}]:
		var corrupt:=puzzle.records.duplicate(true)
		corrupt[1]=bad
		var file:=FileAccess.open(path,FileAccess.WRITE)
		file.store_var(corrupt,false)
		file.close()
		check(restored.restore(path) and restored.records[1].is_empty() and restored.cleared()==8,"malformed slot isolated")
	DirAccess.remove_absolute(path)
	print("PUZZLES starts=9 moves=",total," wins=",winning," gold=",gold_moves," failures=",failures)
	quit(int(failures>0))
