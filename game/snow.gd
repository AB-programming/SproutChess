extends RefCounted
const R=preload("res://rules.gd")

const SUN:=0
const SHIELD:=1
const WIND:=2
const UNLOCK:=9
const COLORS:=[Color("ff9f38"),Color("26ddbd"),Color("b989ff")]
const LABELS:=["烈阳","坚冰","风铃"]
const BUFFS:=["攻击 +45%","生命 +55%","间隔 −30%"]
const STAGES:=[
	{"name":"初雪坡","power":0.91,"foes":[R.GUARD,R.HARE,R.RANGER],
	 "cells":[Vector2i(2,2),Vector2i(0,1),Vector2i(4,0)],
	 "tiles":{Vector2i(2,3):SHIELD,Vector2i(3,5):SUN},
	 "tip":["近卫站上青色坚冰","射手站上橙色烈阳"],"goal":"激活两枚符文"},
	{"name":"风铃桥","power":1.21,"foes":[R.HARE,R.AXE,R.HARE],
	 "cells":[Vector2i(0,0),Vector2i(3,2),Vector2i(5,0)],
	 "tiles":{Vector2i(4,3):SUN,Vector2i(1,5):WIND},
	 "tip":["雪兔每两击冻结一次","让射手试试风铃"],"goal":"6 秒内胜利"},
	{"name":"松针林","power":1.30,"foes":[R.EMBER,R.GUARD,R.BLOOM],
	 "cells":[Vector2i(1,1),Vector2i(3,2),Vector2i(4,0)],
	 "tiles":{Vector2i(0,3):SHIELD,Vector2i(5,4):WIND,Vector2i(2,5):SUN},
	 "tip":["花医治疗也受攻击加成","把她放在烈阳上"],"goal":"带花医上阵"},
	{"name":"镜冰湖","power":1.33,"foes":[R.HARE,R.HARE,R.AXE],
	 "cells":[Vector2i(1,0),Vector2i(2,0),Vector2i(1,2)],
	 "tiles":{Vector2i(1,3):SHIELD,Vector2i(2,4):SUN,Vector2i(3,5):WIND},
	 "tip":["双兔聚集在左侧","试试焰术师的溅射"],"goal":"不使用战术"},
	{"name":"雪蘑堡","power":1.34,"foes":[R.HARE,R.KING,R.EMBER],
	 "cells":[Vector2i(0,1),Vector2i(2,2),Vector2i(4,1)],
	 "tiles":{Vector2i(3,3):SHIELD,Vector2i(0,4):SUN,Vector2i(4,5):WIND},
	 "tip":["菇王震地前使用冰封","或用春雨全队回血"],"goal":"激活三枚符文"},
	{"name":"霜角王庭","power":1.28,"foes":[R.BLOOM,R.STAG,R.HARE],
	 "cells":[Vector2i(1,1),Vector2i(3,2),Vector2i(5,0)],
	 "tiles":{Vector2i(3,3):SHIELD,Vector2i(1,4):WIND,Vector2i(4,5):SUN},
	 "tip":["鹿王每三击冰封全队","先解决左侧花医"],"goal":"10 秒内胜利"}
]

static func count(mask:int) -> int:
	return (mask&1)+((mask>>1)&1)+((mask>>2)&1)

static func total(medals:Array) -> int:
	var stars:=0
	for mask in medals: stars+=count(mask)
	return stars

static func available(medals:Array, stage:int) -> bool:
	return stage>=0 and stage<STAGES.size() and (stage==0 or (medals[stage-1]&1)!=0)

static func active(stage:int, cells:Array) -> int:
	var n:=0
	for cell in cells:
		if STAGES[stage].tiles.has(cell): n+=1
	return n

static func time_limit(stage:int) -> int:
	if stage==1: return 6*R.HZ
	if stage==5: return 10*R.HZ
	return 0

static func apply_tile(stage:int, cell:Vector2i, spec:Dictionary) -> void:
	var tile:int=STAGES[stage].tiles.get(cell,-1)
	spec.rune=tile
	match tile:
		SUN: spec.damage=roundi(spec.damage*1.45)
		SHIELD: spec.hp=roundi(spec.hp*1.55)
		WIND: spec.period=roundi(spec.period*0.70)

# A bit per objective lets players finish the last two goals on separate attempts.
static func score(stage:int, team:Array, cells:Array, survivors:int, ticks:int, unused:bool) -> int:
	var special:=false
	match stage:
		0,4: special=active(stage,cells)==STAGES[stage].tiles.size()
		1,5: special=ticks<=time_limit(stage)
		2: special=R.BLOOM in team
		3: special=unused
	return 1 | (2 if survivors==3 else 0) | (4 if special else 0)
