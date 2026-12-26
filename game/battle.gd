extends RefCounted
const R = preload("res://rules.gd")

enum Outcome {LIVE, WIN, LOSS, DRAW}
const DIRS := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
class Unit:
	var id: int
	var side: int
	var role: int
	var spec: Dictionary
	var hp: int
	var cell: Vector2i
	var dest: Vector2i
	var steps := 0
	var ready := 0
	var charge := 0
	var target := -1
	var attempts := 0
	var dealt := 0
	var healed := 0

	func _init(i: int, p: Vector2i) -> void:
		id = i
		side = int(i >= R.SIDES)
		role = R.ROLES[i]
		spec = R.CLASSES[role]
		hp = spec.hp
		cell = p
		dest = p

	func pos() -> Vector2:
		return Vector2(cell).lerp(Vector2(dest), 1.0 - float(steps)/R.STEP)

var units: Array[Unit] = []
var bolts: Array[Dictionary] = []
var events: Array[Dictionary] = []
var tick := 0
var result := Outcome.LIVE
var first_hit := -1
var first_tick := -1
var expedition := false
var casts := 0
var order := ""
var ready_at := 120

func reset(cells: Array, encounter: Dictionary = {}) -> void:
	expedition = not encounter.is_empty()
	casts = encounter.get("casts",0)
	order = ""
	ready_at = 120
	units.clear()
	bolts.clear()
	events.clear()
	first_hit = -1
	first_tick = -1
	result = Outcome.LIVE
	tick = 0
	for p in cells + encounter.get("enemies",R.OPPONENT):
		var u := Unit.new(units.size(), p)
		if expedition:
			u.role=encounter.roles[u.id]
			u.spec=encounter.specs[u.id]
			u.hp=u.spec.hp
		units.append(u)

func cast(key: String) -> bool:
	if result!=Outcome.LIVE or casts==0 or tick<ready_at or not order.is_empty() or key not in ["rain","thunder"]:
		return false
	order=key
	return true

func _heal(from: Unit, recipient: Unit, value: int) -> void:
	if recipient.hp<=0:
		return
	var amount := mini(value,recipient.spec.hp-recipient.hp)
	if amount<=0:
		return
	recipient.hp+=amount
	if from:
		from.healed+=amount
	events.append({"type":"heal","to":recipient.id,"amount":amount})

func _bloom(u: Unit) -> void:
	var weakest := u
	for friend in units:
		if friend.side==u.side and friend.hp>0 and friend.hp*weakest.spec.hp<weakest.hp*friend.spec.hp:
			weakest=friend
	_heal(u,weakest,roundi(u.spec.damage*1.2))

func _orders(hits: Array) -> void:
	if order.is_empty():
		return
	casts-=1
	ready_at=tick+120
	events.append({"type":order})
	for u in units:
		if u.hp<=0: continue
		if order=="rain" and u.side==0:
			_heal(null,u,roundi(u.spec.hp*0.32))
		if order=="thunder" and u.side==1:
			hits.append([-1,u.id,roundi(u.spec.hp*0.20)])
	order=""

func _impact(a: Unit, target: Unit, power: int, hits: Array) -> void:
	hits.append([a.id,target.id,power])
	if a.role==R.EMBER or (a.role==R.KING and a.attempts%3==0):
		for foe in units:
			if foe.hp<=0 or foe.side==a.side or foe==target: continue
			if a.role==R.KING or foe.pos().distance_to(target.pos())<=1.55:
				hits.append([a.id,foe.id,roundi(power*0.65)])
		events.append({"type":"wave","to":target.id,"boss":a.role==R.KING})

func count(side: int) -> int:
	var n := 0
	for u in units:
		if u.hp > 0 and u.side == side:
			n += 1
	return n

# Search free cells breadth-first. Tie-break by geometric distance, then unit ID.
# A moving piece reserves both endpoints so two pieces cannot pass through each other.
func plan(u: Unit) -> Array:
	var seen := {u.cell:true}
	var foes: Array[Unit] = []
	for other in units:
		if other.hp <= 0:
			continue
		seen[other.cell] = true
		seen[other.dest] = true
		if other.side != u.side:
			foes.append(other)
	var queue := [[u.cell, u.cell, 0]]
	var best_depth := 999
	var best_dist := INF
	var choice := []
	for item in queue:
		var p: Vector2i = item[0]
		var depth: int = item[2]
		if depth > best_depth:
			break
		for foe in foes:
			var aim := foe.pos() if depth == 0 else Vector2(foe.dest)
			if Vector2(p).distance_to(aim) > u.spec.reach:
				continue
			var weight := u.pos().distance_to(aim) + 0.05*Vector2(p).distance_to(aim) + 0.0001*foe.id
			if weight < best_dist:
				choice = [foe.id, item[1]]
				best_dist = weight
				best_depth = depth
		if depth == best_depth:
			continue
		for dir: Vector2i in DIRS:
			var q := p + dir
			if q.x >= 0 and q.x < R.SIZE and q.y >= 0 and q.y < R.SIZE and not seen.has(q):
				seen[q] = true
				queue.append([q, q if depth == 0 else item[1], depth + 1])
	return choice

func _act(u: Unit, hits: Array) -> void:
	if u.hp <= 0 or u.steps > 0:
		return
	if u.ready > 0:
		u.ready -= 1
	if u.charge > 0:
		var target := units[u.target]
		if target.hp <= 0:
			u.charge = 0
			u.target = -1
			return
		u.charge -= 1
		if u.charge == 0:
			if u.spec.reach<2 and u.pos().distance_to(target.pos()) > u.spec.reach + 0.13:
				return
			u.ready = u.spec.period - u.spec.charge
			u.attempts += 1
			var power: int = u.spec.damage
			if expedition:
				if u.role==R.BLOOM:
					_bloom(u)
				if u.role==R.AXE and u.hp*2<u.spec.hp:
					power=roundi(power*1.5)
				if (u.role==R.RANGER and u.attempts%3==0) or (u.spec.get("burst",false) and u.attempts==1):
					power*=2
			if u.spec.reach<2:
				_impact(u,target,power,hits)
			else:
				bolts.append({"from":u.id, "to":target.id, "pos":u.pos(), "start":u.pos(), "age":0,"power":power})
			events.append({"type":"fire", "from":u.id, "to":target.id})
		return
	if u.ready > 0 and u.target >= 0 and units[u.target].hp > 0 and u.pos().distance_to(units[u.target].pos()) <= u.spec.reach:
		return
	if u.ready > u.spec.period - u.spec.charge - 12:
		return
	var route := plan(u)
	if route.is_empty():
		u.target = -1
		return
	u.target = route[0]
	if route[1] != u.cell:
		u.dest = route[1]
		u.steps = R.STEP
	elif u.ready <= 0:
		u.charge = u.spec.charge

func _advance_bolts(hits: Array) -> void:
	for i in range(bolts.size()-1, -1, -1):
		var b := bolts[i]
		var target := units[b.to]
		if target.hp <= 0:
			bolts.remove_at(i)
			continue
		b.age += 1
		b.pos = b.pos.move_toward(target.pos(), R.SHOT_SPEED/R.HZ)
		if b.pos == target.pos():
			_impact(units[b.from],target,b.power,hits)
			bolts.remove_at(i)

# Gather the whole tick's hits before deciding the outcome. A released shot
# remains in flight if its caster falls while allies continue the round.
func _resolve(hits: Array) -> void:
	var recover := {}
	for h in hits:
		var a: Unit = units[h[0]] if h[0]>=0 else null
		var d := units[h[1]]
		var armor: int = d.spec.get("armor",0)
		if expedition and d.role==R.GUARD:
			armor+=4
		if not a:
			armor=0
		var damage := mini(d.hp, maxi(1,h[2]-armor))
		if damage <= 0:
			continue
		if a:
			a.dealt += damage
			if a.spec.get("drain",false):
				recover[a]=recover.get(a,0)+roundi(damage*0.16)
		d.hp -= damage
		if d.side == R.FRIEND and first_hit < 0:
			first_hit = d.id
			first_tick = tick
		events.append({"type":"hit","from":h[0],"to":d.id,"damage":damage,"dead":d.hp == 0})
		if d.hp == 0:
			d.charge = 0
			d.target = -1
	for u in recover:
		_heal(u,u,recover[u])
	var blue := count(R.FRIEND)
	var red := count(R.FOE)
	if blue == 0 and red == 0:
		result = Outcome.DRAW
	elif red == 0:
		result = Outcome.WIN
	elif blue == 0:
		result = Outcome.LOSS
	elif tick >= R.LIMIT:
		result = Outcome.DRAW
	if result != Outcome.LIVE:
		bolts.clear()
		events.append({"type":"end"})

func advance() -> void:
	events.clear()
	if result != Outcome.LIVE:
		return
	tick += 1
	var hits := []
	_orders(hits)
	for u in units:
		if u.hp > 0 and u.steps > 0:
			u.steps -= 1
			if u.steps == 0:
				u.cell = u.dest
	for u in units:
		_act(u, hits)
	_advance_bolts(hits)
	_resolve(hits)
