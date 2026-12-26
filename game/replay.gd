extends RefCounted
# Only accepted orders and the pre-battle setup are inputs. Never touch a Trek,
# write a save or settle an outcome here, including on the last tick.
const R=preload("res://rules.gd")
const Battle=preload("res://battle.gd")
const F=preload("res://familiar.gd")
const Search=preload("res://tactic_search.gd")
const SPELLS:={"rain":"春雨","thunder":"落雷","ice":"冰封"}
const RATES:=[0.5,1.0,2.0]
const UNIT_STATE:=["hp","cell","dest","steps","ready","charge","target","attempts","dealt","healed","frozen","contacts","reborn","shield"]
const CLOCK_STATE:=["tick","first_hit","first_tick","casts","ready_at","impact_at","warning"]
const PET_STATE:=["charge","uses","value"]
var cells:Array
var setup:Dictionary
var original:Dictionary
var track:Dictionary
var preview:=false
var cursor:=Battle.new()
var playing:=false
var rate:=1
var fraction:=0.0
var scrubbing:=false
var planner:Search

func _init(start:Array, encounter:Dictionary, orders:Dictionary) -> void:
	cells=start.duplicate()
	setup=encounter.duplicate(true)
	original=_simulate(orders.duplicate())
	track=original
	cursor.reset(cells,setup)

# Store one checkpoint per second. Keep the data that changes, with independent
# copies of moving projectiles. Static specs and starting positions come from setup.
func _read(obj, fields:Array) -> Array:
	var values:=[]
	for key in fields: values.append(obj.get(key))
	return values

func _write(obj, fields:Array, values:Array) -> void:
	for i in fields.size(): obj.set(fields[i],values[i])

func _capture(b) -> Array:
	var data:=[_read(b,CLOCK_STATE),_read(b.pet,PET_STATE),b.bolts.duplicate(true)]
	for u in b.units: data.append(_read(u,UNIT_STATE))
	return data

func _restore(data:Array) -> void:
	cursor.reset(cells,setup)
	_write(cursor,CLOCK_STATE,data[0])
	for tick in track.orders:
		if tick<cursor.tick: cursor.orders[tick]=track.orders[tick]
	_write(cursor.pet,PET_STATE,data[1])
	cursor.bolts.assign(data[2].duplicate(true))
	for u in cursor.units: _write(u,UNIT_STATE,data[u.id+3])

func _step(b, orders:Dictionary) -> void:
	if orders.has(b.tick): b.cast(orders[b.tick])
	b.advance()

func _simulate(orders:Dictionary) -> Dictionary:
	var b:=Battle.new()
	b.reset(cells,setup)
	var marks:=[]
	var checkpoints:=[]
	var first:=false
	while b.result==Battle.Outcome.LIVE:
		if b.tick%R.HZ==0: checkpoints.append(_capture(b))
		_step(b,orders)
		for e in b.events:
			var label:=""
			var kind:="spell"
			var moment:=b.tick
			match e.type:
				"rain","thunder","ice":
					# Jump to the instant BEFORE consumption so the spell can be changed.
					moment-=1
					label="施放"+SPELLS[e.type]
				"spirit":
					kind="spirit"
					label=F.SKILLS[e.kind]
				"meteor","blizzard","revive":
					kind="danger"
					label={"meteor":"陨星落地","blizzard":"鹿王冰封","revive":"回生羽复活"}[e.type]
				"hit":
					var u=b.units[e.to]
					if e.dead:
						kind="ally" if u.side==0 else "enemy"
						label=("我方" if u.side==0 else "敌方")+u.spec.name+"倒下"
						if setup.get("arena",false): label=("蓝方" if u.side==0 else "红方")+u.spec.name+"倒下"
					elif not first:
						label="首次命中"
						kind="first"
					first=true
			if label!="": marks.append({"tick":moment,"kind":kind,"label":label})
	marks.sort_custom(func(a,c):return a.tick<c.tick)
	var hp:=[0,0]
	for u in b.units: hp[u.side]+=u.hp
	return {"orders":orders,"marks":marks,"checkpoints":checkpoints,"ticks":b.tick,
		"result":b.result,"hp":hp,"alive":b.count(0),"foes":b.count(1)}

func seek(target:int, effects:=Callable()) -> void:
	if searching(): planner=null
	playing=false
	fraction=0.0
	var goal:=clampi(target,0,track.ticks)
	# Pre-roll a short interval to put projectiles, numbers and skill effects
	# back in the correct positions when scrubbing in either direction.
	var start:=maxi(0,goal-52)
	_restore(track.checkpoints[start/R.HZ])
	while cursor.tick<goal:
		_step(cursor,track.orders)
		if effects.is_valid() and cursor.tick>start and not cursor.events.is_empty():
			effects.call(float(goal-cursor.tick)/R.HZ)

func advance() -> void:
	if cursor.result!=Battle.Outcome.LIVE: return
	_step(cursor,track.orders)
	if cursor.result!=Battle.Outcome.LIVE: playing=false

func available(spell:String) -> bool:
	return spell in SPELLS and (spell!="ice" or cursor.ice) and cursor.result==0 and cursor.casts>0 and cursor.tick>=cursor.ready_at

func branch(spell:String) -> bool:
	if not available(spell): return false
	var plan:={}
	for tick in track.orders:
		if tick<cursor.tick: plan[tick]=track.orders[tick]
	plan[cursor.tick]=spell
	track=_simulate(plan)
	preview=true
	return true

func clear_spells() -> void:
	track=_simulate({})
	preview=true

func restore_original() -> void:
	track=original
	preview=false

func searching() -> bool:
	return planner!=null and not planner.done()

func find_plan() -> void:
	if setup.get("casts",0)==0 or original.ticks<=2*R.HZ: return
	playing=false
	planner=Search.new(setup,original)

func use_best() -> int:
	track=_simulate(planner.best)
	preview=true
	if planner.best.is_empty(): return 0
	return maxi(0,planner.best.keys().min()-R.HZ/2)

func adjacent(direction:int) -> int:
	if direction>0:
		for mark in track.marks:
			if mark.tick>cursor.tick: return mark.tick
		return track.ticks
	for i in range(track.marks.size()-1,-1,-1):
		if track.marks[i].tick<cursor.tick: return track.marks[i].tick
	return 0
