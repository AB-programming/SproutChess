extends RefCounted
const Snow=preload("res://snow.gd")

# Kept between expeditions. Equipment is unique, a slot stores the item ID.
const NAMES := ["栗盾","星芒","岩角","铃兰","小烬"]
const DESCR := [
	"第一颗橡果做成了盾，第二颗种在了营地。",
	"每晚数一遍星星，就知道哪一颗又迷路了。",
	"两只角能听见山谷里最轻的脚步声。",
	"随身带着一瓶清晨采来的露水。",
	"尾巴像一束篝火，总能烤出最甜的栗子。"
]
const RANKS := ["初识","熟悉","默契","挚友"]
const XP := [0,3,8,16]
const SIGNATURE := [
	"坚守   ·   每次受击额外减伤 3 点",
	"远望   ·   射程延长 1 格",
	"热血   ·   低于 70% 生命即可狂暴",
	"丰收   ·   花露治疗提升至攻击的 155%",
	"野火   ·   溅射伤害提升至 90%"
]
const ITEMS := [
	["橡果盾",4,"最大生命 +30",Color("ffb95f")],
	["风羽铃",5,"攻击间隔缩短 12%",Color("57edd0")],
	["萤火刃",5,"攻击 +6，花医的治疗也会增强",Color("ff8563")],
	["露水瓶",7,"每两次出手为自己回复 22 点生命",Color("91db70")],
	["寒星石",8,"每第三次命中使目标冻结 0.6 秒",Color("77cfff")],
	["回生羽",9,"每场首次濒死时，恢复 30% 生命",Color("dcafff")]
]
var dust := 6
var owned := []
var slots := [-1,-1,-1,-1,-1]
var xp := [0,0,0,0,0]
var wins := [0,0,0,0,0]
var damage := [0,0,0,0,0]
var healed := [0,0,0,0,0]
var night_wins := 0
var best := 0
var medals := [0,0,0,0,0,0]
var affinity:=[0,0,0]

func state() -> Dictionary:
	return {"dust":dust,"owned":owned,"slots":slots,"xp":xp,"wins":wins,"damage":damage,"healed":healed,"night_wins":night_wins,"best":best,"medals":medals,"affinity":affinity}.duplicate(true)

func valid(data: Dictionary) -> bool:
	if not data.get("affinity") is Array or data.affinity.size()!=3: return false
	for points in data.affinity:
		if typeof(points)!=TYPE_INT or points<0: return false
	if not data.get("medals") is Array or data.medals.size()!=Snow.STAGES.size(): return false
	for i in data.medals.size():
		if typeof(data.medals[i])!=TYPE_INT or data.medals[i] not in [0,1,3,5,7]: return false
		if data.medals[i]!=0 and not Snow.available(data.medals,i): return false
	for key in ["dust","night_wins","best"]:
		if typeof(data.get(key))!=TYPE_INT or data[key]<0: return false
	if not data.get("owned") is Array or data.owned.size()>ITEMS.size(): return false
	for id in data.owned:
		if typeof(id)!=TYPE_INT or id<0 or id>=ITEMS.size() or data.owned.count(id)!=1: return false
	for key in ["slots","xp","wins","damage","healed"]:
		if not data.get(key) is Array or data[key].size()!=5: return false
		for value in data[key]:
			if typeof(value)!=TYPE_INT: return false
			if key=="slots":
				if value!=-1 and (value not in data.owned or data.slots.count(value)!=1): return false
			elif value<0: return false
	return true

func load_state(data: Dictionary) -> void:
	for k in data:
		if k in ["dust","owned","slots","xp","wins","damage","healed","night_wins","best","medals","affinity"]:
			set(k,data[k].duplicate() if data[k] is Array else data[k])

func stars() -> int:
	return Snow.total(medals)

func earn(stage:int, mask:int) -> Dictionary:
	var before:=stars()
	medals[stage]|=mask
	var after:=stars()
	dust+=after-before
	return {"mask":mask,"dust":after-before,"unlock":before<Snow.UNLOCK and after>=Snow.UNLOCK}

func rank(hero: int) -> int:
	for level in range(XP.size()-1,0,-1):
		if xp[hero]>=XP[level]: return level
	return 0

func can_make(id: int, clears: int) -> bool:
	return id>=0 and id<ITEMS.size() and id not in owned and dust>=ITEMS[id][1] and (id!=5 or clears>0)

func equip(hero: int, id: int, clears: int) -> bool:
	if hero<0 or hero>=5 or id<0 or id>=ITEMS.size(): return false
	if id not in owned:
		if not can_make(id,clears): return false
		dust-=ITEMS[id][1]
		owned.append(id)
	var wearer:=slots.find(id)
	if wearer>=0:
		slots[wearer]=-1
	if wearer!=hero:
		slots[hero]=id
	return true

func modify(hero: int, spec: Dictionary) -> void:
	var level := rank(hero)
	spec.gear=slots[hero]
	spec.trained=level>=2
	if level>=1: spec.damage=roundi(spec.damage*1.05)
	if level>=3: spec.hp=roundi(spec.hp*1.10)
	if spec.trained:
		if hero==0: spec.armor+=3
		if hero==1: spec.reach+=1.0
	match slots[hero]:
		0: spec.hp+=30
		1: spec.period=roundi(spec.period*0.88)
		2: spec.damage+=6

func record(team: Array, fighters: Array, boss: bool, hard: bool, night: bool) -> Dictionary:
	var coins := 1+int(hard)+2*int(night)+3*int(boss)
	var points := 1+int(night)+int(boss)
	dust+=coins
	night_wins+=int(night)
	var promotions := []
	for i in team.size():
		var hero:int=team[i]
		var prior:=rank(hero)
		wins[hero]+=1
		xp[hero]+=points
		if rank(hero)>prior: promotions.append(hero)
		if fighters.size()>=3:
			damage[hero]+=fighters[i].dealt
			healed[hero]+=fighters[i].healed
	return {"dust":coins,"xp":points,"promoted":promotions}
