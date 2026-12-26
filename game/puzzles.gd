extends RefCounted
# The nine puzzles have fixed, independent stats. Each answer below is a
# verified gold move, not a restriction on what the player may try.
const R=preload("res://rules.gd")
const Battle=preload("res://battle.gd")
const Look=preload("res://board_style.gd")
const SAVE:="user://puzzles-v1.save"
const CHAPTERS:=["林间初试","冰火交锋","双王之战"]
const SURVIVE:=0
const TIME:=1
const HEALTH:=2
const STAGES:=[
	{"name":"护住星芒","scene":Look.DAY,"night":false,"power":100,"team":[0,2,1],"foes":[0,0,1],
	"start":[Vector2i(1,5),Vector2i(4,4),Vector2i(1,3)],"enemies":[Vector2i(2,1),Vector2i(4,1),Vector2i(1,0)],
	"goal":SURVIVE,"value":2,"slot":0,"target":Vector2i(0,4),"hint":["近卫从左侧接应","别让射手孤军奋战"]},
	{"name":"焰火绕林","scene":Look.HARVEST,"night":false,"power":96,"team":[0,4,2],"foes":[4,0,1],
	"start":[Vector2i(1,3),Vector2i(2,3),Vector2i(3,4)],"enemies":[Vector2i(1,1),Vector2i(3,2),Vector2i(5,0)],
	"goal":TIME,"value":450,"slot":1,"target":Vector2i(4,4),"hint":["让焰术师避开左侧","从右路往回打"]},
	{"name":"春风过桥","scene":Look.BLOSSOM,"night":false,"power":101,"team":[0,3,1],"foes":[4,0,1],
	"start":[Vector2i(1,3),Vector2i(4,3),Vector2i(2,3)],"enemies":[Vector2i(1,1),Vector2i(3,2),Vector2i(5,0)],
	"goal":SURVIVE,"value":2,"slot":0,"target":Vector2i(5,3),"hint":["把近卫调往右翼","照应前排的花医"]},
	{"name":"星落双斧","scene":Look.NIGHT,"night":true,"power":102,"team":[0,2,1],"foes":[2,2,1],
	"start":[Vector2i(1,3),Vector2i(4,3),Vector2i(2,5)],"enemies":[Vector2i(0,2),Vector2i(2,2),Vector2i(4,0)],
	"goal":TIME,"value":360,"slot":1,"target":Vector2i(5,4),"hint":["斧卫沿最右侧行动","远离落下的陨星"]},
	{"name":"雪兔伏击","scene":Look.WINTER,"night":false,"power":98,"team":[1,2,4],"foes":[0,6,1],
	"start":[Vector2i(1,4),Vector2i(3,5),Vector2i(2,3)],"enemies":[Vector2i(0,2),Vector2i(2,2),Vector2i(4,0)],
	"goal":TIME,"value":330,"slot":0,"target":Vector2i(4,3),"hint":["射手贴近右侧前线","抢先压低敌方生命"]},
	{"name":"月下花铃","scene":Look.NIGHT,"night":true,"power":103,"team":[4,3,1],"foes":[2,6,1],
	"start":[Vector2i(1,3),Vector2i(4,4),Vector2i(2,4)],"enemies":[Vector2i(0,2),Vector2i(3,1),Vector2i(5,0)],
	"goal":SURVIVE,"value":2,"slot":1,"target":Vector2i(2,3),"hint":["花医也能在前排","试试守住中路"]},
	{"name":"霜角围城","scene":Look.WINTER,"night":false,"power":77,"team":[0,2,4],"foes":[7,6,2],
	"start":[Vector2i(1,4),Vector2i(5,5),Vector2i(3,3)],"enemies":[Vector2i(2,2),Vector2i(4,0),Vector2i(1,2)],
	"goal":HEALTH,"value":43,"slot":0,"target":Vector2i(1,3),"hint":["近卫别退得太远","向前一步接住斧卫"]},
	{"name":"赤冠花阵","scene":Look.BLOSSOM,"night":false,"power":95,"team":[0,2,4],"foes":[2,5,3],
	"start":[Vector2i(0,4),Vector2i(4,4),Vector2i(1,3)],"enemies":[Vector2i(0,2),Vector2i(1,2),Vector2i(5,0)],
	"goal":SURVIVE,"value":2,"slot":2,"target":Vector2i(3,4),"hint":["前排留给近卫","焰术师与斧卫并肩"]},
	{"name":"双王终夜","scene":Look.NIGHT,"night":true,"power":73,"team":[2,1,4],"foes":[7,5,2],
	"start":[Vector2i(4,5),Vector2i(1,4),Vector2i(2,3)],"enemies":[Vector2i(4,2),Vector2i(2,2),Vector2i(1,1)],
	"goal":TIME,"value":390,"slot":0,"target":Vector2i(1,3),"hint":["把斧卫从后排调回","守住射手前方"]}]
var index:=-1
var hint:=0
var records:=[]
var tried:={}
var last:={}
var improved:=false
var save_error:=false

func _init() -> void:
	for i in STAGES.size(): records.append({})

func active() -> bool:
	return index>=0

func stage() -> Dictionary:
	return STAGES[index]

func enter(id:int) -> void:
	if id!=index: tried.clear()
	index=id
	hint=0
	last={}
	improved=false

func encounter() -> Dictionary:
	var puzzle:=stage()
	var roles:Array=puzzle.team+puzzle.foes
	var specs:=[]
	for i in roles.size():
		var spec:Dictionary=R.CLASSES[roles[i]].duplicate()
		if i>=3:
			spec.hp=roundi(spec.hp*puzzle.power/100.0)
			spec.damage=roundi(spec.damage*puzzle.power/100.0)
		specs.append(spec)
	return {"roles":roles,"enemies":puzzle.enemies,"specs":specs,"night":puzzle.night,"casts":0,"ice":false}

static func objective(id:int) -> String:
	var data:Dictionary=STAGES[id]
	match data.goal:
		TIME: return "%.1f 秒内获胜"%(data.value/float(R.HZ))
		HEALTH: return "全队余血至少 %d"%data.value
		_: return "至少 %d 人存活"%data.value

func gold(alive:int,ticks:int,hp:int) -> bool:
	match stage().goal:
		TIME: return ticks<=stage().value
		HEALTH: return hp>=stage().value
		_: return alive>=stage().value

func cleared(golden:=false) -> int:
	var total:=0
	for record in records:
		if not record.is_empty() and (not golden or record.gold): total+=1
	return total

# -1 is the untouched board, -2 is an illegal attempt.
func moved(cells:Array) -> int:
	if cells.size()!=3: return -2
	var slot:=-1
	for i in 3:
		if not cells[i] is Vector2i or not R.legal(cells,i,cells[i]): return -2
		if cells[i]==stage().start[i]: continue
		if slot>=0: return -2
		slot=i
	return slot

func placed(slot:int,cell:Vector2i) -> Array:
	var cells:Array=stage().start.duplicate()
	cells[slot]=cell
	return cells

func finish(cells:Array,b:Battle) -> bool:
	var slot:=moved(cells)
	if slot<0 or b.result==Battle.Outcome.LIVE: return false
	var hp:=0
	for i in 3: hp+=b.units[i].hp
	var wins:bool=b.result==Battle.Outcome.WIN
	var leaf:=wins and gold(b.count(0),b.tick,hp)
	last={"slot":slot,"cell":cells[slot],"ticks":b.tick,"alive":b.count(0),"hp":hp,"gold":leaf}
	tried[Vector3i(slot,cells[slot].x,cells[slot].y)]=2 if leaf else int(wins)
	var best:Dictionary=records[index]
	improved=wins and (best.is_empty() or (leaf and not best.gold) or (leaf==best.gold and b.tick<best.ticks))
	if improved: records[index]=last.duplicate()
	return improved

func _valid(i:int,data:Variant) -> bool:
	if not data is Dictionary or not data.has_all(["slot","cell","ticks","alive","hp","gold"]): return false
	if not data.slot is int or data.slot<0 or data.slot>=3: return false
	if not data.cell is Vector2i or not R.legal(STAGES[i].start,data.slot,data.cell) or data.cell in STAGES[i].start: return false
	if not data.ticks is int or data.ticks<1 or data.ticks>R.LIMIT: return false
	if not data.alive is int or data.alive<1 or data.alive>3 or not data.hp is int or data.hp<1 or data.hp>500: return false
	return data.gold is bool

func restore(path:=SAVE) -> bool:
	if not FileAccess.file_exists(path): return false
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()<4 or file.get_length()>65536: return false
	var list=file.get_var(false)
	if not list is Array or list.size()!=STAGES.size(): return false
	for i in records.size(): records[i]=list[i] if _valid(i,list[i]) else {}
	return true

func persist(path:=SAVE) -> bool:
	var file:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file: return false
	file.store_var(records,false)
	file.flush()
	var ok:=file.get_error()==OK
	file.close()
	var dest:=ProjectSettings.globalize_path(path)
	return ok and DirAccess.rename_absolute(dest+".tmp",dest)==OK
