extends SceneTree
const R = preload("res://rules.gd")
const B = preload("res://battle.gd")

var failures := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		printerr("FAIL ", msg)
		failures += 1

func run(b, cells: Array) -> Array:
	b.reset(cells)
	check(b.bolts.is_empty() and b.events.is_empty() and b.units.size() == 6 and b.tick == 0, "reset")
	var ends := 0
	while b.result == B.Outcome.LIVE and b.tick <= R.LIMIT:
		b.advance()
		var taken := {}
		for u in b.units:
			if u.hp > 0:
				check(not taken.has(u.cell) and not taken.has(u.dest), "collision")
				taken[u.cell] = true
				taken[u.dest] = true
		for e in b.events:
			if e.type == "end":
				ends += 1
	b.advance()
	check(ends == 1 and b.events.is_empty() and b.bolts.is_empty(), "end once")
	check(b.tick<R.LIMIT, "no movement deadlock")
	return [b.result,b.first_hit,b.units[2].attempts,b.units[2].dealt,b.tick]

func _init() -> void:
	var b := B.new()
	check(R.legal(R.DEFAULT, 0, Vector2i(0,5)), "empty")
	for cell in [Vector2i(0,2), Vector2i(-1,4), Vector2i(6,3), Vector2i(1,6), R.DEFAULT[1]]:
		check(not R.legal(R.DEFAULT,0,cell), "illegal")
	check(not R.legal(R.DEFAULT,3,Vector2i(3,3)), "foe")
	var front := run(b, R.EXPOSED)
	var safe := run(b, R.DEFAULT)
	print("result, first, shots, damage, ticks: exposed ",front," protected ",safe)
	check(front[1] == 2 and safe[1] != 2 and safe[2] > front[2], "position impact")
	check(front == run(b,R.EXPOSED) and safe == run(b,R.DEFAULT), "repeatability")
	for outcome in [B.Outcome.WIN,B.Outcome.LOSS,B.Outcome.DRAW]:
		b.reset(R.DEFAULT)
		for u in b.units:
			if u.id in [0,3]:
				u.hp = 1
				u.cell = Vector2i(2, 3-u.side)
				u.dest = u.cell
				u.target = 3-u.id
				u.charge = 1 if (outcome == B.Outcome.DRAW or outcome == u.side+1) else 2
			else:
				u.hp = 0
		b.advance()
		check(b.result == outcome,"simultaneous resolution")
	b.reset(R.DEFAULT)
	b.tick = R.LIMIT-1
	b.advance()
	check(b.result == B.Outcome.DRAW, "timeout")
	b.reset(R.DEFAULT)
	b.units[0].target = 3
	b.units[0].charge = 1
	b.units[3].hp = 0
	b.bolts.append({"from":2,"to":3})
	b.advance()
	check(b.bolts.is_empty() and b.units[0].attempts == 0 and b.units[3].steps == 0,"dead target")
	b.reset(R.DEFAULT)
	b.units[2].target = 3
	b.units[2].charge = 1
	b.advance()
	check(b.bolts.size()==1 and b.units[3].hp==R.CLASSES[0].hp, "no damage before impact")
	while not b.bolts.is_empty() and b.tick<40:
		b.advance()
	check(b.bolts.is_empty() and b.units[3].hp==R.CLASSES[0].hp-R.CLASSES[1].damage,"hit on contact")
	var cells := R.DEFAULT.duplicate()
	var outcomes := [0,0,0,0]
	var rng := RandomNumberGenerator.new()
	rng.seed = 712
	for i in 120:
		var p := Vector2i(rng.randi_range(0,5), rng.randi_range(3,5))
		if R.legal(cells,i%3,p):
			cells[i%3] = p
		outcomes[run(b,cells)[0]] += 1
	print("120 formations (live / win / loss / draw) ",outcomes," failures=",failures)
	quit(int(failures > 0))
