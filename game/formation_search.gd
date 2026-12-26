extends RefCounted
# One candidate is a permutation of three cells. Only the formation varies
# during the search. All candidates use the same opponent and spell schedule.
const R=preload("res://rules.gd")
const Battle=preload("res://battle.gd")
const Tactics=preload("res://tactic_search.gd")
const SHAPES:=[
	[Vector2i(2,3),Vector2i(3,3),Vector2i(2,5)],
	[Vector2i(0,3),Vector2i(5,3),Vector2i(3,5)],
	[Vector2i(1,3),Vector2i(0,4),Vector2i(1,5)],
	[Vector2i(4,3),Vector2i(5,4),Vector2i(4,5)],
	[Vector2i(2,4),Vector2i(4,5),Vector2i(0,5)]]
var board:=Battle.new()
var options:Array=[]
var tested:=0
var best:Dictionary={}

static func _start(b:Battle,trip,plan:Dictionary,positions:Array) -> void:
	b.reset(positions,trip.encounter_for(plan.team,positions,plan.pet,plan.buddy))

static func _advance(b:Battle,orders:Dictionary) -> void:
	if orders.has(b.tick): b.cast(orders[b.tick])
	b.advance()

static func _report(b:Battle,positions:Array) -> Dictionary:
	var hp:=[0,0]
	for u in b.units: hp[u.side]+=u.hp
	return {"cells":positions.duplicate(),"result":b.result,"ticks":b.tick,"friends":b.count(0),
		"foes":b.count(1),"hp":hp,"rank":Tactics.score(b),"casts":b.orders.size()}

static func simulate(trip,plan:Dictionary,orders:Dictionary) -> Dictionary:
	var b:=Battle.new()
	_start(b,trip,plan,plan.cells)
	while b.result==Battle.Outcome.LIVE: _advance(b,orders)
	return _report(b,plan.cells)

func _init(baseline:Dictionary,wave:Dictionary) -> void:
	best=baseline
	var mirror:=[]
	for p in baseline.cells: mirror.append(Vector2i(R.SIZE-1-p.x,p.y))
	var shapes:=[baseline.cells,mirror]+SHAPES
	if wave.has("tiles"):
		var runes:Array=wave.tiles.keys()
		# Two-rune stages also need a third, distinct cell.
		for cell in SHAPES[0]:
			if runes.size()<3 and cell not in runes: runes.append(cell)
		shapes.append(runes)
	for shape in shapes:
		for i in 3:
			for offset in [1,2]:
				var cells:=[shape[i],shape[(i+offset)%3],shape[(i+2*offset)%3]]
				if cells!=baseline.cells and cells not in options: options.append(cells)

func done() -> bool:
	return tested>=options.size()

func work(trip,plan:Dictionary,orders:Dictionary) -> void:
	var until:=Time.get_ticks_usec()+2500
	while not done():
		var cells:Array=options[tested]
		if board.units.is_empty() or board.result!=Battle.Outcome.LIVE:
			_start(board,trip,plan,cells)
		for i in 24:
			_advance(board,orders)
			if board.result!=Battle.Outcome.LIVE:
				var report:=_report(board,cells)
				if report.rank>best.rank: best=report
				tested+=1
				break
		if Time.get_ticks_usec()>=until: break
