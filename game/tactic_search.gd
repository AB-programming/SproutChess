extends RefCounted
# Compare a bounded set of legal schedules. Run in slices to keep controls
# responsive, with no access to the player's expedition or live battle.
const Battle=preload("res://battle.gd")
const R=preload("res://rules.gd")
var board:=Battle.new()
var plans:Array=[]
var tested:=0
var index:=0
var best:Dictionary={}
var rank:Array=[]
var victory:=false

func _init(setup:Dictionary, original:Dictionary) -> void:
	plans.append({})
	if not original.orders.is_empty(): plans.append(original.orders.duplicate())
	var spells:=["rain","thunder"]
	if setup.ice: spells.append("ice")
	var start:=2*R.HZ
	var spacing:=maxi(R.HZ/2,ceili((original.ticks-start)/14.0))
	for tick in range(start,original.ticks,spacing):
		for spell in spells:
			var first:={tick:spell}
			if first!=original.orders: plans.append(first)
			if setup.casts<2: continue
			# A spell is consumed on the NEXT tick. The cooldown starts then.
			var next:int=tick+1+2*R.HZ
			for follow in spells:
				var both:={tick:spell,next:follow}
				if both!=original.orders: plans.append(both)

func done() -> bool:
	return index>=plans.size()

static func score(battle:Battle) -> Array:
	var hp:=[0,0]
	for u in battle.units: hp[u.side]+=u.hp
	var win:bool=battle.result==Battle.Outcome.WIN
	var points:=[2 if win else int(battle.result==Battle.Outcome.DRAW)]
	if win: points.append_array([battle.count(0),hp[0],-battle.tick])
	else: points.append_array([-battle.count(1),-hp[1],hp[0],battle.tick])
	points.append(-battle.orders.size())
	return points

func _score() -> void:
	# Skip candidates whose battle ended before their final command.
	if board.orders.size()!=plans[index].size(): return
	tested+=1
	var points:=score(board)
	if not rank.is_empty() and points<=rank: return
	rank=points
	victory=board.result==Battle.Outcome.WIN
	best=board.orders.duplicate()

func work(cells:Array,setup:Dictionary) -> void:
	var until:=Time.get_ticks_usec()+2500
	while not done():
		if board.units.is_empty() or board.result!=Battle.Outcome.LIVE:
			board.reset(cells,setup)
		var plan:Dictionary=plans[index]
		for i in 24:
			if plan.has(board.tick): board.cast(plan[board.tick])
			board.advance()
			if board.result!=Battle.Outcome.LIVE:
				_score()
				index+=1
				break
		if Time.get_ticks_usec()>=until: break
