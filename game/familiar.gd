extends RefCounted
# One spirit watches a party slot. Combat counters only live for one battle.
const DRAGON:=0
const WHALE:=1
const BEE:=2
const NAMES:=["炭火龙","云朵鲸","花蜜蜂"]
const SKILLS:=["火花喷吐","潮汐护盾","蜂蜜急救"]
const LABELS:=["伤害","吸收","治疗"]
const TINT:=[Color("ff9a69"),Color("73e3ff"),Color("ffda67")]
const NEED:=[3,3,2]
const POWER:=[[18,24,30],[18,24,30],[16,22,28]]
const REACH:=1.55
const FLAME:=-2
const LEVELS:=[0,3,8]

var kind:=-1
var slot:=2
var power:=0
var charge:=0
var uses:=0
var value:=0

static func level(xp:int) -> int:
	return 2 if xp>=LEVELS[2] else (1 if xp>=LEVELS[1] else 0)

static func description(id:int, amount:int) -> Array:
	match id:
		DRAGON: return ["伙伴每命中 3 次","对目标和邻近敌人各造成 %d 伤害"%amount]
		WHALE: return ["开场及伙伴每命中 3 次","为伙伴和邻近友军刷新 %d 点护盾"%amount]
		_: return ["伙伴每命中 2 次，治疗最低血量比例者","回复 %d 生命，靠近伙伴时回复 %d"%[amount,amount*3/2]]

func _init(encounter:Dictionary={}) -> void:
	kind=encounter.get("pet",-1)
	slot=encounter.get("buddy",2)
	if kind>=0: power=POWER[kind][level(encounter.get("affinity",0))]

func _emit(battle, center:Vector2) -> void:
	uses+=1
	battle.events.append({"type":"spirit","kind":kind,"pos":center})

func guard(battle) -> void:
	var owner=battle.units[slot]
	_emit(battle,owner.pos())
	for friend in battle.units:
		if friend.side!=0 or friend.hp<=0 or owner.pos().distance_to(friend.pos())>REACH: continue
		friend.shield=maxi(friend.shield,power)
		battle.events.append({"type":"ward","to":friend.id})

func contact(battle, attacker, target, hits:Array) -> void:
	if kind<0 or attacker.id!=slot or attacker.hp<=0: return
	charge+=1
	if charge<NEED[kind]: return
	charge=0
	match kind:
		DRAGON:
			_emit(battle,target.pos())
			for foe in battle.units:
				if foe.side==1 and foe.hp>0 and target.pos().distance_to(foe.pos())<=REACH:
					hits.append([FLAME,foe.id,power])
		WHALE: guard(battle)
		BEE:
			var lowest=attacker
			for friend in battle.units:
				if friend.side!=0 or friend.hp<=0: continue
				if friend.hp*lowest.spec.hp<lowest.hp*friend.spec.hp: lowest=friend
			_emit(battle,lowest.pos())
			var amount:=power
			if lowest.pos().distance_to(attacker.pos())<=REACH: amount=power*3/2
			var before:int=lowest.hp
			battle._heal(null,lowest,amount)
			value+=lowest.hp-before
