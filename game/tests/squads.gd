extends SceneTree
const Trek=preload("res://expedition.gd")
const Squads=preload("res://squads.gd")
const Battle=preload("res://battle.gd")
var failures:=0
var matches:=0
var candidates:=0
var rejected:=0

func check(ok:bool,info:String) -> void:
	if not ok:
		failures+=1
		printerr("FAILED ",info)

func storage() -> void:
	var path:=ProjectSettings.globalize_path("res://../artifacts/squads-%d.save"%OS.get_process_id())
	var s:=Squads.new()
	var t:=Trek.new()
	s.open(t,{})
	check(not s.restore(path),"new notebook")
	for i in 3:
		s.choose(t,Squads.EXAMPLES[i],"")
		check(s.store(i,false,path),"save or replace")
	s.draft.cells[0]=Vector2i(0,5)
	var loaded:=Squads.new()
	check(loaded.restore(path) and loaded.slots==s.slots,"reload")
	for i in 3: check(loaded.slots[i]==Squads.copy(Squads.EXAMPLES[i]),"deep copy")
	var old:=s.slots.duplicate(true)
	check(not s.store(0,true,path+"/missing") and s.slots==old,"failed save retains in-memory plans")
	check(s.store(0,true,path) and loaded.restore(path) and loaded.slots[0]=={},"delete")
	var bad:=[null,[],0,{"cells":[]}]
	for pair in [["team",[0,0,1]],["team",[0,2,5]],["team",[0,2]],["team",["0",1,2]],
		["pet",3],["pet",-2],["pet","1"],["buddy",3],["buddy",-1],["buddy",false],
		["cells",[Vector2i(1,3),Vector2i(1,3),Vector2i(0,4)]],["cells",[null,0,1]],
		["cells",[Vector2i(1,2),Vector2i(2,3),Vector2i(1,4)]],["cells",[]]]:
		var corrupt:=Squads.copy(t)
		corrupt[pair[0]]=pair[1]
		bad.append(corrupt)
	for plan in bad:
		var out:=FileAccess.open(path,FileAccess.WRITE)
		out.store_var([old[0],plan,old[2]],false)
		out.close()
		check(loaded.restore(path) and loaded.slots==[old[0],{},old[2]],"invalid slot isolated")
		rejected+=1
	DirAccess.remove_absolute(path)

func editing() -> void:
	var t:=Trek.new()
	var s:=Squads.new()
	var saved:=t.snapshot()
	s.open(t,{})
	s.click_cell(t,t.cells[0])
	s.click_cell(t,Vector2i(0,2))
	check(s.selected==0 and s.draft.cells==t.cells,"deny enemy row")
	s.click_cell(t,t.cells[1])
	check(s.draft.cells==[t.cells[1],t.cells[0],t.cells[2]],"swap")
	s.click_cell(t,t.cells[2])
	s.click_cell(t,Vector2i(0,5))
	check(s.draft.cells[2]==Vector2i(0,5) and s.selected<0,"move")
	s.choose(t,Squads.EXAMPLES[2],"")
	s.start_search(t)
	check(s.missing(t)=="花医、焰术师" and not s.search and s.result.is_empty() and not s.apply(t),"no free recruits")
	s.positions_only(t)
	check(t.snapshot()==saved and s.apply(t) and t.cells==Squads.EXAMPLES[2].cells,"apply cells only")
	saved.cells=t.cells.duplicate()
	check(saved==t.snapshot(),"other fields preserved")
	s.draft.cells[0]=Vector2i(2,2)
	check(not s.apply(t) and t.snapshot()==saved,"bad draft rejected")
	s.open(t,{})
	t.completed=true
	check(not s.apply(t),"cannot alter finished campaign")

func compare(t,orders:Dictionary,example:int,search:bool) -> void:
	var snapshot:Dictionary=t.snapshot()
	var s:=Squads.new()
	s.open(t,orders)
	s.choose(t,Squads.EXAMPLES[example],"")
	if search:
		var initial:Dictionary=s.result
		s.start_search(t)
		check(not s.apply(t),"no partial result")
		var run=s.search
		for cells in run.options:
			var sample:=Squads.copy(s.draft)
			sample.cells=cells
			check(Squads.valid(sample) and run.options.count(cells)==1,"unique legal permutations")
		while s.search: s.advance(t)
		check(s.result.rank>=initial.rank and run.tested==run.options.size(),"search never worsens result")
		candidates+=run.tested+1
	check(t.snapshot()==snapshot and t.reward=={} and not t.trial_finished,"preview cannot settle")
	check(s.apply(t),"available draft")
	var b:=Battle.new()
	b.reset(t.cells,t.encounter())
	while not b.result:
		if orders.has(b.tick): b.cast(orders[b.tick])
		b.advance()
	var hp:=[0,0]
	for u in b.units: hp[u.side]+=u.hp
	check(b.tick==s.result.ticks and b.result==s.result.result and hp==s.result.hp and b.orders.size()==s.result.casts,"preview vs real battle")
	check(b.count(0)==s.result.friends and b.count(1)==s.result.foes,"survivors")
	for key in ["cells","team","pet","buddy"]: snapshot[key]=s.draft[key]
	check(t.snapshot()==snapshot,"apply changes formation only")
	matches+=1

func _init() -> void:
	storage()
	editing()
	var t:=Trek.new()
	t.levels=[3,2,3,2,2]
	t.book.medals.fill(7)
	t.book.affinity=[3,8,0]
	t.book.owned=[4,0,3]
	t.book.slots=[0,-1,4,3,-1]
	t.book.xp=[16,8,0,16,2]
	t.gifts=[1,7,8]
	for i in 6:
		t.stage=i
		t.night=i%2==1
		t.hard=i>=3
		t.losses=i%3
		for j in 3: compare(t,{120:"ice",241:"thunder"},j,i==5 and j==2)
	var shared:=t.snapshot()
	for i in 6:
		var snow:=Trek.new()
		check(snow.start_snow(t,i),"side mode")
		for j in 3: compare(snow,{},j,j==0)
	var trial:=Trek.new()
	trial.start_trial(t)
	for i in 5:
		for j in 3: compare(trial,{120:"rain"},j,i==3 and j==1)
		trial.next_wave()
	check(t.snapshot()==shared,"temporary teams and collection isolated")
	print("Squads previews=",matches," search candidates=",candidates," invalid slots=",rejected," failures=",failures)
	quit(int(failures>0))
