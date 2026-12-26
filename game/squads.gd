extends RefCounted
const R=preload("res://rules.gd")
const F=preload("res://familiar.gd")
const Search=preload("res://formation_search.gd")
const PATH:="user://squads.save"
const EXAMPLES:=[
	{"title":"铁壁护射","team":[0,2,1],"cells":[Vector2i(2,3),Vector2i(3,3),Vector2i(2,5)],"pet":1,"buddy":0},
	{"title":"侧翼追击","team":[0,2,1],"cells":[Vector2i(4,3),Vector2i(0,3),Vector2i(1,4)],"pet":0,"buddy":2},
	{"title":"花火相生","team":[0,3,4],"cells":[Vector2i(2,3),Vector2i(1,5),Vector2i(3,5)],"pet":2,"buddy":1}]
var slots:=[{},{},{}]
var original:Dictionary
var draft:Dictionary
var baseline:Dictionary
var result:Dictionary
var orders:Dictionary
var title:=""
var selected:=-1
var pending:=""
var note:=""
var search:Search

static func valid(plan:Variant) -> bool:
	if not plan is Dictionary or not plan.has_all(["cells","team","pet","buddy"]): return false
	if not plan.cells is Array or not plan.team is Array or plan.cells.size()!=3 or plan.team.size()!=3: return false
	if not plan.pet is int or plan.pet< -1 or plan.pet>=F.NAMES.size(): return false
	if not plan.buddy is int or plan.buddy<0 or plan.buddy>=3: return false
	for i in 3:
		var role=plan.team[i]
		if not role is int or role<0 or role>R.EMBER or plan.team.find(role)!=i: return false
		if not plan.cells[i] is Vector2i or not R.legal(plan.cells,i,plan.cells[i]): return false
	return true

static func copy(plan) -> Dictionary:
	return {"team":plan.team.duplicate(),"cells":plan.cells.duplicate(),"pet":plan.pet,"buddy":plan.buddy}

func restore(path:=PATH) -> bool:
	if not FileAccess.file_exists(path): return false
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()<4 or file.get_length()>65536: return false
	var data=file.get_var(false)
	if not data is Array or data.size()!=slots.size(): return false
	for i in slots.size():
		slots[i]=copy(data[i]) if valid(data[i]) else {}
	return true

func store(index:int,erase:bool,path:=PATH) -> bool:
	if index<0 or index>=slots.size() or (not erase and not valid(draft)): return false
	var updated:=slots.duplicate()
	updated[index]={} if erase else copy(draft)
	# The tour uses an in-memory notebook. Rule tests use a separate temp file.
	if not path.is_empty():
		var file:=FileAccess.open(path+".tmp",FileAccess.WRITE)
		if not file: return false
		file.store_var(updated,false)
		file.flush()
		var ok:=file.get_error()==OK
		file.close()
		var dest:=ProjectSettings.globalize_path(path)
		if not ok or DirAccess.rename_absolute(dest+".tmp",dest)!=OK: return false
	slots=updated
	return true

func open(trip,planned:Dictionary) -> void:
	original=copy(trip)
	orders=planned.duplicate()
	baseline=Search.simulate(trip,original,orders)
	choose(trip,original,"当前阵容")

func missing(trip) -> String:
	var names:=PackedStringArray()
	for role in draft.team:
		if trip.levels[role]==0: names.append(R.CLASSES[role].name)
	return "、".join(names)

func choose(trip,plan:Dictionary,label:String) -> void:
	draft=copy(plan)
	title=label
	pending=""
	note=""
	selected=-1
	search=null
	if draft==original: result=baseline
	elif missing(trip).is_empty(): result=Search.simulate(trip,draft,orders)
	else: result={}

func click_cell(trip,cell:Vector2i) -> void:
	if not search and cell.y>=3 and cell.y<R.SIZE and cell.x>=0 and cell.x<R.SIZE:
		var other:int=draft.cells.find(cell)
		if selected<0 or selected==other:
			selected=other if selected<0 else -1
			note=""
			return
		if other>=0: draft.cells[other]=draft.cells[selected]
		draft.cells[selected]=cell
		choose(trip,draft,"自选阵容")

func reserves() -> Array:
	var roles:=[]
	for role in R.EMBER+1:
		if role not in draft.team: roles.append(role)
	return roles

func replace_member(trip,role:int) -> void:
	if search or selected<0 or role not in reserves(): return
	draft.team[selected]=role
	choose(trip,draft,"自选阵容")

func positions_only(trip) -> void:
	var plan:=copy(original)
	plan.cells=draft.cells.duplicate()
	choose(trip,plan,"仅换站位")

func start_search(trip) -> void:
	if search or result.is_empty(): return
	note=""
	selected=-1
	search=Search.new(result,trip.wave_data())

func advance(trip) -> void:
	search.work(trip,draft,orders)
	if not search.done(): return
	var better:bool=search.best.rank>result.rank
	note="共比较 %d 种站位，"%[search.tested+1]+("已选出更优解" if better else "保留原站位")
	if better:
		result=search.best
		draft.cells=result.cells.duplicate()
		title="推荐站位"
	search=null

func apply(trip) -> bool:
	if search or not trip.can_manage() or not valid(draft) or not missing(trip).is_empty(): return false
	trip.team=draft.team.duplicate()
	trip.cells=draft.cells.duplicate()
	trip.pet=draft.pet
	trip.buddy=draft.buddy
	return true
