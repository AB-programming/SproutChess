extends RefCounted

# Cells start at (0,0) in the far left corner. All durations are in 60 Hz ticks.
const SIZE := 6
const HZ := 60
const LIMIT := 60 * HZ
const STEP := 23
const SHOT_SPEED := 6.5
const GUARD := 0
const RANGER := 1
const AXE := 2
const BLOOM := 3
const EMBER := 4
const KING := 5
const HARE := 6
const STAG := 7
const CLASSES := [
	{ "name":"近卫", "hp":158, "damage":19, "reach":1.43, "charge":21, "period":66 },
	{ "name":"射手", "hp":88, "damage":28, "reach":3.85, "charge":20, "period":57 },
	{ "name":"斧卫", "hp":132, "damage":22, "reach":1.43, "charge":18, "period":54 },
	{ "name":"花医", "hp":101, "damage":15, "reach":3.65, "charge":19, "period":62 },
	{ "name":"焰术师", "hp":84, "damage":27, "reach":3.55, "charge":25, "period":74 },
	{ "name":"赤冠菇王", "hp":245, "damage":24, "reach":1.45, "charge":24, "period":67 },
	{ "name":"雪兔", "hp":92, "damage":19, "reach":3.95, "charge":18, "period":56 },
	{ "name":"霜角鹿王", "hp":278, "damage":29, "reach":1.5, "charge":22, "period":61 }
]
const TALENTS := [
	["橡木盾","每次受击减免 4 点伤害","站在前排吸收火力"],
	["逐星箭","每三发星弹有一发伤害翻倍","留出射程，避开近战"],
	["裂风斩","生命低于一半时伤害提高 50%","侧翼突进，收割残血"],
	["花露","出手时为血量比例最低的友军","回复自身攻击力 120% 的生命"],
	["焰爆","命中时，对目标身旁的敌人","额外造成 65% 的溅射伤害"],
	["震地","每三锤触发一次全场冲击","留好治疗时机"]
]
const ROLES := [GUARD, GUARD, RANGER, GUARD, GUARD, RANGER]
const MASTERED := [
	["橡木盾","每次受击减免 7 点伤害","与装备、祝福和羁绊叠加"],
	["逐星箭","每三发星弹有一发伤害翻倍","远望使射程延长 1 格"],
	["裂风斩","生命低于 70% 时伤害提高 50%","侧翼突进，收割残血"],
	["花露","出手时为血量比例最低的友军","回复自身攻击力 155% 的生命"],
	["焰爆","命中时，对目标身旁的敌人","额外造成 90% 的溅射伤害"]
]
const DEFAULT := [Vector2i(1,3), Vector2i(4,4), Vector2i(2,5)]
const EXPOSED := [Vector2i(2,5), Vector2i(4,4), Vector2i(1,3)]
const OPPONENT := [Vector2i(2,1), Vector2i(4,1), Vector2i(1,0)]
const SIDES := 3
const FOE := 1
const FRIEND := 0

static func legal(cells: Array, id: int, cell: Vector2i) -> bool:
	return id >= 0 and id < SIDES and cell.x >= 0 and cell.x < SIZE and cell.y >= SIZE / 2 and cell.y < SIZE and cells.find(cell) in [-1, id]
