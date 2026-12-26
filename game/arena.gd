extends RefCounted

# A match owns its formations, badges and score. It never mutates a Trek.
const R=preload("res://rules.gd")
const Look=preload("res://board_style.gd")
const SAVE:="user://arena-v1.cfg"
const LOCAL:=3
const ROUNDS:=3
const NAMES:=["麦田小将","樱谷药师","月影术士","同机双人"]
const SCENES:=[Look.HARVEST,Look.BLOSSOM,Look.NIGHT]
const BADGES:=["磐石","疾风","炽焰"]
const EFFECTS:=["生命 +45，减伤 2","攻击间隔缩短 20%","攻击力 +8"]
const PRESETS:=["双锋","飞雁","分路"]
const SPOTS:=[
	[Vector2i(1,3),Vector2i(4,3),Vector2i(2,5)],
	[Vector2i(2,3),Vector2i(1,4),Vector2i(3,4)],
	[Vector2i(4,3),Vector2i(0,4),Vector2i(5,5)]]
const DECKS:=[
	# Team, positions in the player's half, badge, bearer. No player input or stats.
	[[[0,2,4],1,1,2],[[2,1,4],2,2,0],[[0,2,1],0,0,0]],
	[[[0,3,4],1,2,1],[[2,1,3],2,0,0],[[0,1,3],1,1,1]],
	[[[2,4,1],2,1,2],[[0,1,4],2,2,1],[[0,3,1],1,0,2]]]
var opponent:=-1
var round_index:=0
var turn:=0
var selected:=0
var plans:=[]
var scores:=[0,0]
var results:=[]
var wins:=[0,0,0]
var sweeps:=[false,false,false]
var save_error:=false

func active() -> bool:
	return opponent>=0

func local() -> bool:
	return opponent==LOCAL

func complete() -> bool:
	return results.size()==ROUNDS

func scene() -> int:
	return SCENES[round_index if local() else opponent]

func begin(id:int) -> void:
	if id<0 or id>LOCAL: return
	opponent=id
	scores=[0,0]
	results.clear()
	plans.clear()
	for side in 2:
		plans.append({"team":[0,2,1],"cells":SPOTS[0].duplicate(),"badge":0,"bearer":0})
	_prepare()

func used(side:int,badge:int) -> bool:
	for item in results:
		if item.badges[side]==badge: return true
	return false

func _prepare() -> void:
	round_index=results.size()
	turn=0
	selected=0
	for side in 2:
		for i in BADGES.size():
			if not used(side,i):
				plans[side].badge=i
				break
	if not local():
		var data:Array=DECKS[opponent][round_index]
		plans[1]={"team":data[0].duplicate(),"cells":SPOTS[data[1]].duplicate(),"badge":data[2],"bearer":data[3]}

func next_round() -> bool:
	if not active() or complete() or results.size()!=round_index+1: return false
	_prepare()
	return true

func edit_cell(pos:Vector2i) -> void:
	var plan:Dictionary=plans[turn]
	var index:int=plan.cells.find(pos)
	if index>=0:
		selected=index
	elif R.legal(plan.cells,selected,pos):
		plan.cells[selected]=pos

func recruit(role:int) -> void:
	if role<0 or role>=5: return
	var team:Array=plans[turn].team
	var other:=team.find(role)
	if other>=0:
		team[other]=team[selected]
	team[selected]=role

func apply_preset(index:int) -> void:
	if index>=0 and index<SPOTS.size():
		plans[turn].cells=SPOTS[index].duplicate()

func equip(badge:int) -> void:
	if badge<0 or badge>=BADGES.size() or used(turn,badge): return
	plans[turn].badge=badge
	plans[turn].bearer=selected

# Red edits from the bottom as well. Only rows reflect, so lanes stay aligned.
static func opposite(pos:Vector2i) -> Vector2i:
	return Vector2i(pos.x,R.SIZE-1-pos.y)

static func spec_for(role:int,badge:int) -> Dictionary:
	var spec:Dictionary=R.CLASSES[role].duplicate()
	match badge:
		0:
			spec.hp+=45
			spec.armor=2
		1: spec.period=roundi(spec.period*0.8)
		2: spec.damage+=8
	return spec

func encounter() -> Dictionary:
	var specs:=[]
	var enemies:=[]
	for pos in plans[1].cells: enemies.append(opposite(pos))
	for plan in plans:
		for i in R.SIDES:
			specs.append(spec_for(plan.team[i],plan.badge if i==plan.bearer else -1))
	return {"roles":plans[0].team+plans[1].team,"specs":specs,"enemies":enemies,"arena":true}

func finish(result:int,ticks:int) -> bool:
	if not active() or complete() or results.size()!=round_index or result not in [1,2,3]: return false
	if result<3: scores[result-1]+=1
	var badges:=[plans[0].badge,plans[1].badge]
	results.append({"winner":result,"ticks":ticks,"badges":badges})
	if complete() and not local() and scores[0]>scores[1]:
		wins[opponent]+=1
		if scores[0]==ROUNDS: sweeps[opponent]=true
		return true
	return false

func save(path:=SAVE) -> bool:
	var file:=ProjectSettings.globalize_path(path)
	var config:=ConfigFile.new()
	config.set_value("arena","wins",wins)
	config.set_value("arena","sweeps",sweeps)
	save_error=config.save(file+".tmp")!=OK or DirAccess.rename_absolute(file+".tmp",file)!=OK
	return not save_error

func restore(path:=SAVE) -> bool:
	var config:=ConfigFile.new()
	if not FileAccess.file_exists(path) or config.load(path)!=OK: return false
	var counts=config.get_value("arena","wins",[])
	var crowns=config.get_value("arena","sweeps",[])
	if not counts is Array or not crowns is Array or counts.size()!=LOCAL or crowns.size()!=LOCAL: return false
	for i in LOCAL:
		if counts[i] is int and counts[i]>=0 and counts[i]<1000000000:
			wins[i]=counts[i]
			sweeps[i]=wins[i]>0 and crowns[i] is bool and crowns[i]
	return true
