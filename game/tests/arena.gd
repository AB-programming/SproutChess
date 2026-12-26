extends SceneTree
const Arena=preload("res://arena.gd")
const R=preload("res://rules.gd")
const Battle=preload("res://battle.gd")
const Replay=preload("res://replay.gd")
var failures:=0
var battles:=0

func check(ok:bool,info:String) -> void:
	if not ok:
		printerr("FAILED ",info)
		failures+=1

func plans_and_score() -> void:
	var a:=Arena.new()
	check(not a.active() and not a.next_round() and not a.finish(1,300),"no inactive scoring")
	a.begin(Arena.LOCAL)
	var other:Dictionary=a.plans[1].duplicate(true)
	a.edit_cell(Vector2i(4,3))
	a.edit_cell(Vector2i(1,1))
	check(a.selected==1 and a.plans[0].cells==Arena.SPOTS[0],"lower half only")
	a.edit_cell(Vector2i(0,4))
	a.recruit(3)
	a.recruit(1)
	check(a.plans[0].team==[0,1,3] and a.plans[0].cells[1]==Vector2i(0,4),"replace then swap")
	a.equip(2)
	check(a.plans[0].bearer==1 and a.plans[1]==other,"isolated drafts")
	var setup:=a.encounter()
	check(setup.specs[1].damage==R.CLASSES[1].damage+8 and setup.specs[3].armor==2,"badge applied to one per team")
	check(setup.enemies==[Vector2i(1,2),Vector2i(4,2),Vector2i(2,0)],"matching lanes")
	check(not a.next_round() and not a.finish(0,120),"no early advance")
	a.finish(3,3600)
	check(a.scores==[0,0] and not a.finish(1,333) and a.results.size()==1,"draw and duplicate")
	check(a.next_round() and not a.next_round(),"one advance")
	a.equip(2)
	check(a.plans[0].badge!=2 and a.plans[1].badge!=0,"cannot reuse")
	a.finish(1,323)
	a.next_round()
	a.finish(2,307)
	check(a.complete() and a.scores==[1,1] and not a.next_round() and a.wins==[0,0,0],"tied match")
	for role in 5:
		var base:Dictionary=R.CLASSES[role]
		var fast:=Arena.spec_for(role,1)
		var tank:=Arena.spec_for(role,0)
		check(fast.period==roundi(base.period*0.8) and fast.period>fast.charge,"attack timing")
		check(tank.hp==base.hp+45 and tank.armor==2,"stone")
		check(Arena.spec_for(role,-1)==base,"base stats")

func storage() -> void:
	var path:=ProjectSettings.globalize_path("res://../artifacts/arena-%d.cfg"%OS.get_process_id())
	var a:=Arena.new()
	check(not a.restore(path),"clean save")
	for rival in 3:
		for result in [[2,2,2],[1,2,3],[1,1,2],[1,1,1]]:
			a.begin(rival)
			for i in 3:
				var earned:=a.finish(result[i],330)
				check(earned==(i==2 and result.count(1)>result.count(2)),"only score a whole series")
				if i<2: a.next_round()
			check(not a.finish(1,330),"final score once")
		check(a.wins[rival]==2 and a.sweeps[rival] and a.save(path),"win and sweep stored")
	check(not a.save(path+"/fail") and a.save_error,"failed write")
	var read:=Arena.new()
	check(read.restore(path) and read.wins==[2,2,2] and read.sweeps==[true,true,true],"previous record retained")
	var config:=ConfigFile.new()
	config.set_value("arena","wins",[-1,5,"2"])
	config.set_value("arena","sweeps",[true,1,true])
	config.save(path)
	var fixed:=Arena.new()
	check(fixed.restore(path) and fixed.wins==[0,5,0] and fixed.sweeps==[false,false,false],"corrupt fields isolated")
	DirAccess.remove_absolute(path)

func matchups() -> void:
	var teams:=[[0,2,1],[0,3,1],[0,4,1],[2,3,1],[0,2,4],[0,4,3]]
	var bearing:=[0,2,1]
	var baseline:=R.CLASSES.duplicate(true)
	for rival in 3:
		var a:=Arena.new()
		a.begin(rival)
		var bag:=[]
		var possible:=[[]]
		for index in 3:
			var foe:Dictionary=a.plans[1].duplicate(true)
			check(foe.badge not in bag,"rival badge consumed once")
			bag.append(foe.badge)
			var found:={}
			var winners:=0
			var losses:=0
			for team in teams:
				for shape in 3:
					for badge in 3:
						var test:=Arena.new()
						test.begin(rival)
						test.plans[1]=foe
						test.plans[0].team=team.duplicate()
						test.apply_preset(shape)
						test.selected=bearing[badge]
						test.equip(badge)
						var b:=Battle.new()
						var setup:=test.encounter()
						b.reset(test.plans[0].cells,setup)
						while not b.result: b.advance()
						battles+=1
						if b.result==2: losses+=1
						check(b.tick<=R.LIMIT and b.pet.kind==-1 and b.casts==0 and not b.night,"independent battle")
						if b.result!=1: continue
						winners+=1
						if found.has(badge): continue
						found[badge]=[teams.find(team),shape]
						var replay:=Replay.new(test.plans[0].cells,setup,{})
						check(replay.original.result==b.result and replay.original.ticks==b.tick,"replay reproduces winner")
			var expanded:=[]
			for sequence in possible:
				for key in found:
					if key not in sequence: expanded.append(sequence+[key])
			possible=expanded
			print("ARENA rival=",rival," round=",index+1," wins=",winners,"/54 losses=",losses," draws=",54-winners-losses," badge_order_options=",found.size())
			check(winners>0 and losses>0,"both teams can win points")
			a.finish(2,300)
			if index<2: a.next_round()
		check(not possible.is_empty(),"possible 3-0 with distinct badges")
		print("SWEEPS rival=",rival," orders=",possible.size())
	check(baseline==R.CLASSES,"shared rules unchanged")

func _init() -> void:
	plans_and_score()
	storage()
	matchups()
	print("ARENA matchups=",battles," rivals=3 failures=",failures)
	quit(int(failures>0))
