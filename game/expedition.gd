extends RefCounted
const R = preload("res://rules.gd")
const Collection = preload("res://collection.gd")
const Snow=preload("res://snow.gd")
const SAVE := "user://firefly-v5.save"
const WINTER := "user://firefly-v4.save"
const PREVIOUS := "user://firefly-v3.save"
const LEGACY := "user://firefly-v2.save"
const PRICE := [4,3,5,7,0]
const START := [Vector2i(1,3),Vector2i(4,3),Vector2i(2,5)]
const BONDS := [
	[0,2,"并肩铁壁","两人每次受击减伤 2 点"],
	[0,3,"春日誓约","两人生命上限 +12%"],
	[3,4,"绽火","两人攻击 +12%，花医治疗同步提升"],
	[1,4,"流星雨","两人攻击间隔缩短 10%"],
	[1,2,"追猎","两人攻击 +8%"]
]
const STAGES := [
	{"name":"晨露小径","foes":[0,0,1],"cells":[Vector2i(2,1),Vector2i(4,1),Vector2i(1,0)],"power":0.78,
	"tip":["把近卫摆在前排","给射手留出空间"]},
	{"name":"双斧渡口","foes":[2,2,1],"cells":[Vector2i(0,2),Vector2i(2,2),Vector2i(4,0)],"power":1.01,
	"tip":["双斧从左侧冲锋","别让射手落单"]},
	{"name":"花铃溪谷","foes":[0,3,1],"cells":[Vector2i(3,2),Vector2i(4,0),Vector2i(1,1)],"power":1.24,
	"tip":["花医能持续治疗","试着绕到右翼"]},
	{"name":"燃叶营地","foes":[4,0,4],"cells":[Vector2i(1,1),Vector2i(3,2),Vector2i(5,0)],"power":1.45,
	"tip":["敌方火球会溅射","尽量分开站位"]},
	{"name":"星落隘口","foes":[1,2,1],"cells":[Vector2i(0,0),Vector2i(2,2),Vector2i(4,1)],"power":1.61,
	"tip":["双射手蓄势待发","用落雷提前压血"]},
	{"name":"赤冠王庭","foes":[4,5,3],"cells":[Vector2i(0,0),Vector2i(2,2),Vector2i(4,1)],"power":1.83,
	"tip":["菇王每三锤震地","春雨能挽救全队"]}
]
const GIFTS := [
	["古树之心","全队生命 +18%","上限提高，满血开战"],
	["锋锐之牙","全队攻击 +13%","也会提升花医的治疗"],
	["风行羽","攻击间隔缩短 12%","更快触发出手技能"],
	["琥珀甲","每次受击减伤 4 点","可与近卫的盾叠加"],
	["月泉石","命中回复伤害的 16%","每次命中都能吸血"],
	["流星坠","首次攻击伤害翻倍","每位出战伙伴都生效"],
	["行商钱袋","立即获得 8 金币","招募或升级由你决定"],
	["双生花","战术可再用一次","两次释放相隔 2 秒"],
	["猛虎印","近战伙伴攻击 +26%","近卫和斧卫都能获益"],
	["长弓星","远程伙伴射程 +1 格","远程攻击再提高 10%"]
]
var stage := 0
var coins := 6
var team := [R.GUARD,R.AXE,R.RANGER]
var levels := [1,1,1,0,0]
var cells := START.duplicate()
var gifts := []
var offers := []
var losses := 0
var attempts := 0
var clears := 0
var hard := false
var completed := false
var token := 0
var book := Collection.new()
var night := false
var reward := {}
var migrated := false
var trial_wave := 0
var trial_finished := false
var trial_lineup := {}
var snow_stage := -1
var pet:=-1
var buddy:=2

func pair(pet_id:int,slot:int) -> bool:
	if pet_id not in [-1,0,1,2] or slot<0 or slot>=team.size() or not can_manage(): return false
	pet=pet_id
	buddy=slot
	return true

func _borrow_party(source) -> void:
	book=source.book
	team=source.team.duplicate()
	cells=source.cells.duplicate()
	levels=[2,2,2,2,2]
	coins=0
	pet=source.pet
	buddy=source.buddy

func side_mode() -> bool:
	return trial_wave>0 or snow_stage>=0

func start_snow(source, index:int) -> bool:
	if not Snow.available(source.book.medals,index): return false
	_borrow_party(source)
	snow_stage=index
	return true

# A trial borrows only the permanent collection. Never serialize the temporary team.
func start_trial(source) -> void:
	_borrow_party(source)
	next_wave()

func next_wave() -> void:
	trial_wave+=1
	trial_finished=false
	night=trial_wave%4==0
	var boss:=trial_wave%5==0
	var rng:=RandomNumberGenerator.new()
	rng.seed=trial_wave*349+257
	var pool:=[R.GUARD,R.AXE,R.RANGER,R.BLOOM,R.EMBER]
	var roles:=[R.KING if boss else pool.pop_at(rng.randi_range(0,1))]
	for j in 2:
		roles.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	var left:=rng.randi_range(0,1)
	var middle:=rng.randi_range(2,3)
	var right:=rng.randi_range(4,5)
	var pos:=[Vector2i(middle,2),Vector2i(left,1 if roles[1] in [0,2] else 0),Vector2i(right,1 if roles[2] in [0,2] else 0)]
	var tip:=["可免费更换阵容","失败或平局即结束"]
	if night: tip=["夜巡波次，分散站位","小心陨星"]
	elif boss: tip=["菇王每三锤震地","预留春雨治疗"]
	elif R.EMBER in roles: tip=["当心焰术师的溅射","别扎堆进攻"]
	elif R.BLOOM in roles: tip=["花医在后方治疗","从侧翼绕过去"]
	trial_lineup={"name":"第 %d 波"%trial_wave,"foes":roles,"cells":pos,"power":0.89+0.082*(trial_wave-1),"tip":tip}

func wave_data() -> Dictionary:
	if snow_stage>=0: return Snow.STAGES[snow_stage]
	return trial_lineup if trial_wave>0 else STAGES[stage]

func _init() -> void:
	token = randi()

func restart(challenge: bool) -> void:
	if challenge and clears==0:
		return
	var wins := clears
	var keep := book.state()
	var fresh = get_script().new()
	fresh.pair(pet,buddy)
	_import(fresh.snapshot())
	book.load_state(keep)
	clears = wins
	hard = challenge

func snapshot() -> Dictionary:
	return {"stage":stage,"coins":coins,"team":team.duplicate(),"levels":levels.duplicate(),
		"cells":cells.duplicate(),"gifts":gifts.duplicate(),"offers":offers.duplicate(),
		"losses":losses,"attempts":attempts,"clears":clears,"hard":hard,"completed":completed,"token":token,
		"night":night,"book":book.state(),"pet":pet,"buddy":buddy}

func _import(d: Dictionary) -> void:
	for key in snapshot():
		if key=="book":
			book.load_state(d.book)
		else:
			set(key,d[key])
	reward={}

func valid(d: Dictionary) -> bool:
	var schema := snapshot()
	for key in schema:
		if not d.has(key) or typeof(schema[key])!=typeof(d[key]):
			return false
	if not book.valid(d.book): return false
	if d.pet not in [-1,0,1,2] or d.buddy not in [0,1,2]: return false
	if d.stage<0 or d.stage>=STAGES.size() or d.coins<0 or d.coins>200 or d.losses<0 or d.attempts<0 or d.clears<0:
		return false
	if d.levels.size()!=5 or d.team.size()!=3 or d.cells.size()!=3 or d.offers.size() not in [0,3]:
		return false
	if d.gifts.size()!=d.stage or (d.completed and (d.stage!=5 or not d.offers.is_empty())) or (d.stage==5 and not d.offers.is_empty()):
		return false
	for lv in d.levels:
		if typeof(lv)!=TYPE_INT or lv<0 or lv>4:
			return false
	for i in 3:
		var hero = d.team[i]
		if typeof(hero)!=TYPE_INT or hero<0 or hero>=5 or d.team.count(hero)!=1 or d.levels[hero]<1:
			return false
		if typeof(d.cells[i])!=TYPE_VECTOR2I or not R.legal(d.cells,i,d.cells[i]):
			return false
	var all: Array = d.gifts+d.offers
	for g in all:
		if typeof(g)!=TYPE_INT or g<0 or g>=GIFTS.size() or all.count(g)!=1:
			return false
	return true

func restore(path:=SAVE, legacy: String="", previous: String="", winter: String="") -> bool:
	var sources: Array=[path,path+".bak"]
	if path==SAVE:
		legacy=LEGACY
		previous=PREVIOUS
		winter=WINTER
	if not winter.is_empty(): sources.append_array([winter,winter+".bak"])
	if not previous.is_empty(): sources.append_array([previous,previous+".bak"])
	if not legacy.is_empty(): sources.append_array([legacy,legacy+".bak"])
	for candidate in sources:
		if not FileAccess.file_exists(candidate):
			continue
		var file := FileAccess.open(candidate,FileAccess.READ)
		if file and file.get_length()>=4 and file.get_length()<32768:
			var data = file.get_var(false)
			if not data is Dictionary: continue
			if candidate==previous or candidate==previous+".bak":
				if not data.get("book") is Dictionary: continue
				data.book.medals=Collection.new().medals
			if candidate==legacy or candidate==legacy+".bak":
				if typeof(data.get("clears"))!=TYPE_INT or data.clears<0: continue
				var imported:=Collection.new()
				imported.dust+=3*mini(100,data.clears)
				data.book=imported.state()
				data.night=false
			if candidate not in [path,path+".bak"]:
				if not data.get("book") is Dictionary: continue
				data.pet=-1
				data.buddy=2
				data.book.affinity=[0,0,0]
			if valid(data):
				_import(data)
				migrated=candidate not in [path,path+".bak"]
				return true
	return false

func persist(path:=SAVE) -> bool:
	if side_mode(): return false
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file==null:
		return false
	file.store_var(snapshot(),false)
	file.flush()
	var ok := file.get_error()==OK
	file.close()
	if not ok:
		return false
	var base := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		if DirAccess.rename_absolute(base,base+".bak")!=OK:
			return false
	return DirAccess.rename_absolute(base+".tmp",base)==OK

func can_manage() -> bool:
	return offers.is_empty() and not completed

func buy(role: int) -> bool:
	if side_mode() or not can_manage() or role<0 or role>=levels.size() or levels[role]>=4:
		return false
	var cost: int = PRICE[levels[role]]
	if coins<cost:
		return false
	levels[role]+=1
	coins-=cost
	return true

func substitute(role: int, slot: int) -> bool:
	if not can_manage() or role<0 or role>=levels.size() or role in team or levels[role]==0 or slot<0 or slot>=3:
		return false
	team[slot]=role
	return true

func bonds(lineup: Array) -> Array:
	var active := []
	for j in BONDS.size():
		if BONDS[j][0] in lineup and BONDS[j][1] in lineup:
			active.append(j)
	return active

func ally(role: int) -> Dictionary:
	return _ally_for(role,team,cells)

func _ally_for(role:int,lineup:Array,positions:Array) -> Dictionary:
	var spec: Dictionary = R.CLASSES[role].duplicate()
	var level := maxi(1,levels[role])
	var aid := minf(0.32,losses*0.08)
	var power := 1.0+(level-1)*0.18+aid
	var melee: bool = spec.reach<2.0
	spec.hp = roundi(spec.hp*(power+(0.18 if 0 in gifts else 0.0)))
	if 1 in gifts: power+=0.13
	if 2 in gifts: spec.period=roundi(spec.period*0.88)
	if 8 in gifts and melee: power+=0.26
	if 9 in gifts and not melee:
		spec.reach+=1.0
		power+=0.10
	spec.damage=roundi(spec.damage*power)
	spec.armor=4 if 3 in gifts else 0
	spec.drain=4 in gifts
	spec.burst=5 in gifts
	for index in bonds(lineup):
		var pair: Array=BONDS[index]
		if role!=pair[0] and role!=pair[1]: continue
		match index:
			0: spec.armor+=2
			1: spec.hp=roundi(spec.hp*1.12)
			2: spec.damage=roundi(spec.damage*1.12)
			3: spec.period=roundi(spec.period*0.90)
			4: spec.damage=roundi(spec.damage*1.08)
	book.modify(role,spec)
	if snow_stage>=0 and role in lineup:
		Snow.apply_tile(snow_stage,positions[lineup.find(role)],spec)
	return spec

func encounter() -> Dictionary:
	return encounter_for(team,cells,pet,buddy)

# The sandbox uses the same bonuses as the live encounter, without borrowing
# mutable campaign fields or changing the expedition's active party.
func encounter_for(lineup:Array,positions:Array,pet_id:int,owner:int) -> Dictionary:
	var wave:=wave_data()
	var specs := []
	for role in lineup:
		specs.append(_ally_for(role,lineup,positions))
	var power: float = wave.power*(1.20 if hard else 1.0)
	for role in wave.foes:
		var data: Dictionary = R.CLASSES[role].duplicate()
		data.hp = roundi(data.hp*power*(1.25 if night else 1.0))
		data.damage = roundi(data.damage*power)
		specs.append(data)
	return {"roles":lineup+wave.foes,"specs":specs,"enemies":wave.cells,"casts":2 if 7 in gifts else 1,"night":night,"ice":book.stars()>=Snow.UNLOCK,
		"pet":pet_id,"buddy":owner,"affinity":book.affinity[pet_id] if pet_id>=0 else 0}

func settle_snow(battle) -> void:
	if snow_stage<0 or battle.result==0 or not reward.is_empty(): return
	var mask:=0
	if battle.result==1:
		mask=Snow.score(snow_stage,team,cells,battle.count(0),battle.tick,battle.casts==1)
	reward=book.earn(snow_stage,mask)

func settle(win: bool, fighters: Array=[]) -> void:
	if snow_stage>=0 or not can_manage() or trial_finished:
		return
	attempts+=1
	reward={}
	if trial_wave>0:
		trial_finished=true
		if win and book.best<trial_wave:
			book.best=trial_wave
			book.dust+=1
			reward={"dust":1}
		return
	if not win:
		losses+=1
		return
	losses=0
	reward=book.record(team,fighters,stage==STAGES.size()-1,hard,night)
	if pet>=0:
		reward.affinity=2 if night else 1
		book.affinity[pet]+=reward.affinity
	if stage==STAGES.size()-1:
		completed=true
		clears+=1
		return
	coins+=5
	var rng := RandomNumberGenerator.new()
	rng.seed=token+stage*809
	var pool := []
	for i in GIFTS.size():
		if i not in gifts:
			pool.append(i)
	for i in 3:
		offers.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))

func choose(index: int) -> bool:
	if index<0 or index>=offers.size():
		return false
	var blessing: int = offers[index]
	if blessing==6:
		coins+=8
	gifts.append(blessing)
	offers.clear()
	stage+=1
	return true
