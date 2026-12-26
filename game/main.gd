extends Node3D
const R = preload("res://rules.gd")
const Battle = preload("res://battle.gd")
const Garden = preload("res://garden.gd")
const Piece = preload("res://piece.gd")
const HUD = preload("res://arena_view.gd")
const Arena=preload("res://arena.gd")
var arena:=Arena.new()
var arena_previous:=""
const Wardrobe=preload("res://wardrobe.gd")
var wardrobe:=Wardrobe.new()
var new_outfits:=[]
const Puzzles=preload("res://puzzles.gd")
var puzzle:=Puzzles.new()
var puzzle_demo:=false
var puzzle_base:Dictionary
var expedition_orders:={}
const Squads=preload("res://squads.gd")
var squads:=Squads.new()
const Style=preload("res://board_style.gd")
const ALBUM:="user://相册"
var appearance:=Style.new()
var draft:Style
var clean:=false
var taking_photo:=false
var photo_note:=""
var photo_until:=0.0
var photo_file:=""
var style_error:=false
var style_rng:=RandomNumberGenerator.new()
const Replay=preload("res://replay.gd")
const Familiar=preload("res://familiar.gd")
const Snow=preload("res://snow.gd")
const Showcase = preload("res://showcase.gd")
const Chimes = preload("res://chimes.gd")
const Trek = preload("res://expedition.gd")
enum Phase {SETUP, FIGHT, FINISH, RESULT}

var phase := Phase.SETUP
var garden := Garden.new()
var game := Battle.new()
var round_setup:Dictionary
var review:Replay
var finished_game:Battle
var finished_time:=0.0
var planned:Dictionary={}
var hud := HUD.new()
var sounds := Chimes.new()
var pawns := []
var cells := R.DEFAULT.duplicate()
var held := -1
var over := -1
var pointer := Vector2(-100,-100)
var grab_at := Vector2.ZERO
var moving := false
var preview_cell := Vector2i(-1,-1)
var elapsed := 0.0
var finish_time := 0.0
var speed := 1
var last_round := {}
var fx := []
var pressed := ""
var message := ""
var message_until := 0.0
var round_id := 0
var fast := true
var trip := Trek.new()
var stored_trip: Trek
var snow_pick:=0
var on_trip := true
var popup := ""
var selected := 0
var swapping := false
var paused := false
var sandbox_test := false
var training := R.DEFAULT.duplicate()
var save_error := false
var support_effects := []
var clock := 0.0
var model:=Showcase.new()
var gallery:=preload("res://spirit_gallery.gd").new()
var spirit:=preload("res://spirit_model.gd").new()
var bond_slot:=2
var inspected:=0
var item:=0
var was_moved:=false

func _ready() -> void:
	var args:=OS.get_cmdline_user_args()
	sandbox_test=args.has("--verify") or args.has("--tour")
	on_trip=not args.has("--verify")
	if not sandbox_test:
		trip.restore()
		appearance.restore()
		squads.restore()
		puzzle.restore()
		arena.restore()
		wardrobe.restore(outfit_progress())
	elif args.has("--tour"):
		trip.token=0
	add_child(garden)
	add_child(model)
	add_child(gallery)
	add_child(spirit)
	garden.performance_mode(fast)
	pawns.resize(6)
	add_child(sounds)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.host = self
	layer.add_child(hud)
	enter_mode()
	if trip.migrated:
		save_trip()
		toast("已将旧进度另存为新版存档")
	if sandbox_test:
		var verifier = load("res://tests/verify.gd").new()
		add_child(verifier)
		verifier.start.call_deferred(self)

func save_trip() -> void:
	if on_trip and not sandbox_test:
		var state:=stored_trip if stored_trip!=null else trip
		save_error = not state.persist()

func open_map(index:int=-1) -> void:
	snow_pick=index
	if index<0:
		snow_pick=0
		while Snow.available(trip.book.medals,snow_pick+1): snow_pick+=1
	popup="snow_map"

func start_snow() -> void:
	if not trip.offers.is_empty() or trip.trial_wave>0: return
	var next:=Trek.new()
	if not next.start_snow(trip,snow_pick): return
	if stored_trip==null: stored_trip=trip
	trip=next
	enter_mode()
	sounds.play("snow")

func leave_side_mode() -> void:
	if stored_trip==null: return
	trip=stored_trip
	stored_trip=null
	enter_mode()
	save_trip()
	toast("已返回远征，原阵容已恢复")

func enter_mode() -> void:
	planned.clear()
	popup=""
	swapping=false
	last_round={}
	arrange(trip.cells if on_trip else training)
	if on_trip:
		if trip.completed:
			popup="victory"
		elif not trip.offers.is_empty():
			popup="gifts"

func _display_board(look:Style) -> void:
	if arena.active():
		var theme=look.copy()
		if theme.landscape==Style.AUTO: theme.landscape=arena.scene()
		garden.display(theme,false,-1)
	elif puzzle.active():
		var theme=look.copy()
		if theme.landscape==Style.AUTO: theme.landscape=puzzle.stage().scene
		garden.display(theme,puzzle.stage().night,-1)
	else:
		garden.display(look,on_trip and trip.night,trip.snow_stage)

func rebuild() -> void:
	_display_board(appearance)
	if trip.snow_stage>=0: trip.cells=cells.duplicate()
	round_setup=trip.encounter() if on_trip else {}
	if puzzle.active(): round_setup=puzzle.encounter()
	if arena.active(): round_setup=arena.encounter()
	game.reset(cells,round_setup)
	spirit.visible=game.pet.kind>=0
	if spirit.visible:
		spirit.display(trip.pet,Familiar.level(trip.book.affinity[trip.pet]))
		spirit.burst=0.0
		spirit.scale=Vector3.ONE*0.44
		spirit.position=Garden.spot(cells[trip.buddy],1.0)
	for u in game.units:
		var existing=pawns[u.id]
		var look:int=wardrobe.worn[u.role] if u.side==0 else 0
		if existing and (existing.role!=u.role or existing.outfit!=look):
			existing.free()
		if not is_instance_valid(existing):
			var piece:=Piece.new()
			add_child(piece)
			piece.build(u.id,u.role,look)
			pawns[u.id]=piece
		pawns[u.id].dress(u.spec.get("gear",-1),on_trip and u.side==0 and trip.book.rank(u.role)==3)

func arrange(formation: Array) -> void:
	cells = formation.duplicate()
	rebuild()
	phase = Phase.SETUP
	speed = 1
	paused=false
	held = -1
	over = -1
	pressed = ""
	finish_time = 0
	fx.clear()
	support_effects.clear()
	message = ""
	sounds.stop_all()
	for u in game.units:
		var p = pawns[u.id]
		p.reset()
		p.position = Garden.spot(u.pos())
		p.landing = 1.0
	garden.preview(-1,Vector2i(-1,-1),cells)

func start_round() -> void:
	if phase != Phase.SETUP or held>=0 or popup!="" or (on_trip and not trip.can_manage()):
		return
	if puzzle.active() and puzzle.moved(cells)<0:
		toast("先挪动一名伙伴")
		return
	new_outfits.clear()
	rebuild()
	if on_trip:
		trip.cells=cells.duplicate()
		save_trip()
	garden.show_runes(false)
	# A retry from the board keeps the encounter but starts a new settlement.
	if trip.snow_stage>=0: trip.reward={}
	pressed = ""
	phase = Phase.FIGHT
	speed = 1
	round_id += 1
	over = -1
	message = ""
	for u in game.units:
		var p = pawns[u.id]
		p.highlight(false)
		p.position = Garden.spot(u.pos())
		p.facing = PI if u.side==0 else 0
		p.landing = 0
	sounds.play("go")

func stats() -> Dictionary:
	var first := "—"
	if game.first_hit >= 0:
		first = game.units[game.first_hit].spec.name
	return {"first":first, "shots":game.units[2].attempts, "damage":game.units[2].dealt, "result":game.result}

func _present_events(age:=0.0,quiet:=false) -> void:
	for e in game.events:
		match e.type:
			"fire":
				pawns[e.from].swing = maxf(0,1-age*3.6)
				if game.units[e.from].spec.reach >= 2:
					if not quiet: sounds.play("cast")
			"spirit":
				spirit.burst=maxf(0,1-age*1.8)
				if not quiet: sounds.play(["flare","bubble","honey"][e.kind])
				support_effects.append({"type":"spirit","kind":e.kind,"world":Garden.spot(e.pos,0.22),"time":elapsed})
			"heal","revive","freeze","ward","absorb":
				var u:=game.units[e.to]
				support_effects.append({"type":e.type,"world":Garden.spot(u.pos(),0.66),"value":e.get("amount",0),"time":elapsed})
			"ice","blizzard":
				if not quiet: sounds.play("ice")
				for target in game.units:
					if target.hp>0 and target.side==int(e.type=="ice"):
						support_effects.append({"type":"ice","world":Garden.spot(target.pos(),0.45),"time":elapsed})
			"warn":
				if not quiet: sounds.play("back")
			"meteor":
				if not quiet: sounds.play("clack")
				support_effects.append({"type":"meteor","world":Garden.spot(e.pos,0.08),"time":elapsed})
			"rain","thunder":
				if not quiet: sounds.play("go")
				for u in game.units:
					if u.hp>0 and u.side==int(e.type=="thunder"):
						support_effects.append({"type":e.type,"world":Garden.spot(u.pos(),0.15),"time":elapsed})
			"wave":
				support_effects.append({"type":"wave","world":Garden.spot(game.units[e.to].pos(),0.2),"time":elapsed,"boss":e.boss})
			"hit":
				var victim := game.units[e.to]
				pawns[e.to].hurt = maxf(0,1-age*4.7)
				var magic:bool=e.from<0 or game.units[e.from].spec.reach>=2
				if not quiet: sounds.play("ping" if magic else "clack")
				var recent:=false
				for hit in fx:
					if hit.to==e.to and elapsed-hit.time<0.22:
						hit.amount+=e.damage
						hit.magic=hit.magic or magic
						hit.world=Garden.spot(victim.pos(),0.61)
						recent=true
						break
				if not recent:
					fx.append({"world":Garden.spot(victim.pos(),0.61), "time":elapsed,"amount":e.damage,"to":e.to,"magic":magic,"jitter":(e.from%3-1)*17})

func _physics_process(_delta: float) -> void:
	if review:
		if review.searching():
			review.planner.work(review.cells,review.setup)
			if review.planner.done():
				_seek(review.use_best())
				review.playing=true
			return
		if not review.playing: return
		review.fraction+=review.RATES[review.rate]
		while review.fraction>=1.0 and review.playing:
			review.fraction-=1.0
			review.advance()
			elapsed=game.tick/float(R.HZ)
			_present_events()
		return
	if phase == Phase.FIGHT and not paused:
		for _step in speed:
			if planned.has(game.tick):
				game.cast(planned[game.tick])
				planned.erase(game.tick)
			game.advance()
			_present_events()
			if game.result!=Battle.Outcome.LIVE:
				planned.clear()
				phase = Phase.FINISH
				finish_time = elapsed
				var prior:=outfit_progress()
				if arena.active():
					var earned:=arena.finish(game.result,game.tick)
					if (earned or arena.save_error) and not sandbox_test: arena.save()
				elif puzzle.active():
					if puzzle.finish(cells,game) or puzzle.save_error:
						puzzle.save_error=not sandbox_test and not puzzle.persist()
				elif on_trip:
					if trip.snow_stage>=0: trip.settle_snow(game)
					else: trip.settle(game.result==Battle.Outcome.WIN,game.units)
					save_trip()
				new_outfits=Wardrobe.additions(prior,outfit_progress())
				break

func _review_event(age:float) -> void:
	elapsed=game.tick/float(R.HZ)
	_present_events(age,true)

func _show_positions() -> void:
	for u in game.units:
		var p=pawns[u.id]
		p.position=Garden.spot(u.pos())
		p.scale=Vector3.ONE*0.84
		p.visible=u.hp>0
		p.facing=PI if u.side==0 and review else 0.0
		if review and u.target>=0:
			var d:Vector2=game.units[u.target].pos()-u.pos()
			if u.steps>0: d=Vector2(u.dest-u.cell)
			if d.length_squared()>0.001: p.facing=atan2(d.x,d.y)
		p.body.rotation.y=p.facing
		p.animate(u,0,elapsed,false,false)
	if game.pet.kind>=0:
		var burst:float=spirit.burst
		_follow_spirit(1.0)
		spirit.burst=burst
		spirit.animate(elapsed,0)

func _seek(tick:int) -> void:
	sounds.stop_all()
	fx.clear()
	support_effects.clear()
	for p in pawns: p.reset()
	spirit.burst=0.0
	review.seek(tick,_review_event)
	elapsed=game.tick/float(R.HZ)
	_show_positions()

func _open_review(demo:=false) -> void:
	if review: return
	if demo:
		if not puzzle.active() or phase!=Phase.SETUP or held>=0 or popup!="": return
	elif phase!=Phase.RESULT: return
	puzzle_demo=demo
	finished_game=game
	finished_time=elapsed
	review=Replay.new(puzzle.stage().start if demo else cells,round_setup,game.orders)
	if puzzle.active():
		puzzle_base=review.original if demo else Replay.new(puzzle.stage().start,round_setup,{}).original
	game=review.cursor
	phase=Phase.FIGHT
	_seek(0)
	review.playing=true

func _close_review() -> void:
	review=null
	game=finished_game
	finished_game=null
	puzzle_base={}
	if puzzle_demo:
		puzzle_demo=false
		arrange(cells)
		return
	phase=Phase.RESULT
	elapsed=finished_time
	pressed=""
	fx.clear()
	support_effects.clear()
	sounds.stop_all()
	for p in pawns: p.reset()
	spirit.burst=0.0
	_show_positions()

func can_bring_plan() -> bool:
	if not review or review.searching() or not review.preview or review.track.orders.is_empty(): return false
	return on_trip and trip.trial_wave==0 and finished_game.result in [Battle.Outcome.LOSS,Battle.Outcome.DRAW]

func _review_action(key:String) -> void:
	if review.searching():
		review.planner=null
		if key=="find": return
	match key:
		"exit_review": _close_review()
		"find":
			if review.planner:
				_seek(review.use_best())
				review.playing=true
			else: review.find_plan()
		"bring":
			if not can_bring_plan(): return
			var plan:Dictionary=review.track.orders.duplicate()
			_close_review()
			command("main")
			planned=plan
			toast("已带入试演战术")
		"play":
			if game.result!=Battle.Outcome.LIVE: _seek(0)
			review.playing=not review.playing
		"rate": review.rate=(review.rate+1)%review.RATES.size()
		"earlier": _seek(game.tick-R.HZ/2)
		"later": _seek(game.tick+R.HZ/2)
		"prev","next": _seek(review.adjacent(1 if key=="next" else -1))
		"original":
			review.restore_original()
			_seek(game.tick)
		"replan":
			if not on_trip: return
			review.clear_spells()
			_seek(2*R.HZ)
		"rain","thunder","ice":
			if review.branch(key):
				_seek(game.tick)
				review.playing=true
		_:
			if key.begins_with("jump_"): _seek(key.trim_prefix("jump_").to_int())

func _process(dt: float) -> void:
	clock+=dt
	# Spend one search slice per rendered frame, even after a slow frame.
	if popup=="squads" and squads.search: squads.advance(trip)
	if paused:
		dt=0
	if review:
		if game.result!=Battle.Outcome.LIVE:
			# Allow the last impact to fade without advancing the simulation.
			dt=minf(dt,maxf(0,game.tick/float(R.HZ)+0.95-elapsed))
			elapsed+=dt
		else:
			dt=dt*review.RATES[review.rate] if review.playing else 0.0
	else:
		elapsed += dt
	if phase==Phase.FINISH and elapsed-finish_time > 0.98:
		clean=false
		phase = Phase.RESULT
		sounds.play(["go","win","loss","draw"][game.result])
	if phase==Phase.SETUP and held<0:
		over = pick(pointer)
	var cursor := Input.CURSOR_ARROW
	if held>=0:
		cursor = Input.CURSOR_DRAG
	elif not clean and (over>=0 or hud.action(pointer)!=""):
		cursor = Input.CURSOR_POINTING_HAND
	if Input.get_current_cursor_shape()!=cursor:
		Input.set_default_cursor_shape(cursor)
	for u in game.units:
		var p = pawns[u.id]
		if phase==Phase.SETUP:
			p.highlight(held==u.id or (held<0 and u.id==over))
			if u.id==held:
				var pos := garden.floor_point(pointer) if moving else Garden.spot(cells[held])
				p.lift = lerpf(p.lift,0.38,1-exp(-dt*29))
				p.position = Vector3(clampf(pos.x,-3.5,3.5),p.lift,clampf(pos.z,-3.5,3.5))
			else:
				p.position = p.position.lerp(Garden.spot(u.pos()),1.0-exp(-dt*34))
		else:
			p.position = Garden.spot(u.pos())
			if u.hp>0:
				p.scale = p.scale.lerp(Vector3.ONE*0.84,1-exp(-dt*8))
			if u.hp>0 and phase==Phase.FIGHT:
				var d := Vector2.ZERO
				if u.steps>0:
					d = Vector2(u.dest-u.cell)
				elif u.target>=0:
					d = game.units[u.target].pos()-u.pos()
				if d.length_squared()>0.001:
					p.facing = atan2(d.x,d.y)
			elif u.hp>0:
				p.facing = 0.0
		if u.frozen==0 or u.hp==0 or phase!=Phase.FIGHT:
			p.animate(u,dt if review else dt*speed,elapsed,u.id==held,phase==Phase.RESULT and game.result!=Battle.Outcome.DRAW and u.hp>0)
	if game.pet.kind>=0: _follow_spirit(dt)
	while not fx.is_empty() and elapsed-fx[0].time>0.83:
		fx.pop_front()
	while not support_effects.is_empty() and elapsed-support_effects[0].time>0.87:
		support_effects.pop_front()
	hud.refresh_frame()

func _follow_spirit(dt:float) -> void:
	var slot:int=game.pet.slot
	spirit.visible=game.units[slot].hp>0
	if not spirit.visible or paused: return
	var anchor:Vector3=pawns[slot].position
	var side:=1 if anchor.x>0 else -1
	# Hover on the outside shoulder, moving away from adjacent models.
	var clearance:=[0.0,0.0]
	for other in game.units:
		if other.id==slot or other.hp<=0: continue
		var offset:Vector3=pawns[other.id].position-anchor
		if absf(offset.z)<0.8 and absf(offset.x)<1.3:
			clearance[int(offset.x>0)]+=1.3-absf(offset.x)
	if absf(clearance[0]-clearance[1])>0.05:
		side=1 if clearance[0]>clearance[1] else -1
	var height:=1.25 if phase==Phase.SETUP else 1.02
	var goal:=anchor+Vector3(0.54*side,height+0.036*sin(elapsed*3),0.17)
	spirit.position=spirit.position.lerp(goal,1-exp(-dt*19))
	spirit.rotation.y=lerp_angle(spirit.rotation.y,-side*0.48,1-exp(-dt*9))
	spirit.rotation.x=-0.46
	spirit.animate(elapsed,dt)

func pick(pos: Vector2) -> int:
	if clean or taking_photo or phase!=Phase.SETUP or popup!="" or hud.action(pos)!="":
		return -1
	var selected := -1
	var best := 1.0
	for i in R.SIDES:
		var base := garden.camera.unproject_position(Garden.spot(cells[i]))
		var offset := (pos-base+Vector2(0,45))/Vector2(58,87)
		var dist := offset.length_squared()
		if dist<best:
			selected = i
			best = dist
	return selected

func drag_to(pos: Vector2) -> void:
	if pos.distance_to(grab_at)>7.0:
		moving = true
	preview_cell = garden.cell_at(pos) if moving else cells[held]
	garden.preview(held,preview_cell,cells)

func release_piece(cancel: bool) -> void:
	if held<0:
		return
	var legal := not cancel and R.legal(cells,held,preview_cell)
	if legal:
		cells[held] = preview_cell
		rebuild()
		if on_trip:
			trip.cells=cells.duplicate()
			save_trip()
	elif not cancel:
		toast("请放在我方半场的空格")
	var p = pawns[held]
	p.landing = 1
	p.lift = 0
	p.highlight(false)
	sounds.play("drop" if legal else "back")
	held = -1
	garden.preview(held,preview_cell,cells)

func toast(line: String) -> void:
	message = line
	message_until = clock+1.85

func inspect(hero: int) -> void:
	inspected=hero
	item=maxi(0,trip.book.slots[hero])
	popup="workshop"
	message=""
	model.display(hero,trip.book.slots[hero],trip.book.rank(hero)==3,wardrobe.worn[hero])

func _camp_action(key: String) -> void:
	if key=="companions":
		bond_slot=trip.buddy
		gallery.present(trip.book.affinity,maxi(0,trip.pet))
		popup="companions"
	elif key.begins_with("pet_pick"):
		gallery.choose(key.trim_prefix("pet_pick").to_int())
	elif key.begins_with("pair_slot"):
		bond_slot=key.trim_prefix("pair_slot").to_int()
		gallery.choose(gallery.focus)
	elif key=="pair" or key=="rest":
		var pet_id:=gallery.focus if key=="pair" else -1
		if trip.pair(pet_id,bond_slot):
			gallery.render_target_update_mode=SubViewport.UPDATE_DISABLED
			popup=""
			arrange(cells)
			save_trip()
			toast(Familiar.NAMES[pet_id]+" 已同行" if pet_id>=0 else "灵兽已休息")
			sounds.play("honey")
			return
	elif key.begins_with("hero"):
		selected=key.trim_prefix("hero").to_int()
		swapping=false
		popup="camp"
	elif key=="buy":
		if trip.buy(selected):
			arrange(cells)
			save_trip()
			sounds.play("go")
			return
		else:
			toast("金币不足，过关可获得 5 金币")
	elif key=="swap":
		swapping=not swapping
	elif key.begins_with("slot"):
		if trip.substitute(selected,key.trim_prefix("slot").to_int()):
			swapping=false
			popup=""
			arrange(cells)
			save_trip()
			toast(R.CLASSES[selected].name+" 已上阵")
	elif key.begins_with("gift"):
		if trip.choose(key.trim_prefix("gift").to_int()):
			popup=""
			arrange(cells)
			save_trip()
			toast("获得祝福 · "+Trek.GIFTS[trip.gifts.back()][0])
	elif key in ["normal","hard"]:
		trip.restart(key=="hard")
		enter_mode()
		save_trip()
	elif key=="reset_trip":
		popup="restart"
	elif key=="journal":
		if trip.snow_stage>=0: open_map(trip.snow_stage)
		else: popup="trial_help" if trip.trial_wave>0 else "journal"
	elif key=="snow_map":
		open_map()
	elif key.begins_with("snow_pick"):
		snow_pick=key.trim_prefix("snow_pick").to_int()
	elif key=="snow_enter":
		start_snow()
		return
	elif key=="trial":
		if stored_trip==null and trip.can_manage():
			stored_trip=trip
			trip=Trek.new()
			trip.start_trial(stored_trip)
			enter_mode()
			popup="trial_help"
	elif key=="leave":
		leave_side_mode()
	elif key=="workshop":
		inspect(trip.team[0])
	elif key.begins_with("profile"):
		inspect(key.trim_prefix("profile").to_int())
	elif key.begins_with("item"):
		item=key.trim_prefix("item").to_int()
		message=""
	elif key=="equip":
		if trip.can_manage() and trip.book.equip(inspected,item,trip.clears):
			model.display(inspected,trip.book.slots[inspected],trip.book.rank(inspected)==3,wardrobe.worn[inspected])
			arrange(cells)
			save_trip()
			toast("已装备" if trip.book.slots[inspected]==item else "已卸下")
			sounds.play("go")
			return
	elif key=="night" and trip.can_manage():
		trip.night=not trip.night
		arrange(cells)
		save_trip()
		toast("夜巡开启   ·   注意陨星" if trip.night else "夜巡已关闭")
	elif key=="turn":
		if not was_moved: model.play()
	elif key=="bonds":
		popup="bonds"
	elif key=="back":
		if popup=="companions": gallery.render_target_update_mode=SubViewport.UPDATE_DISABLED
		if popup=="workshop":
			model.render_target_update_mode=SubViewport.UPDATE_DISABLED
			message=""
		if popup in ["restart","snow_map"] and trip.completed:
			popup="victory"
		elif popup!="gifts":
			popup=""
		swapping=false
	sounds.play("pick")

func _style_action(key:String) -> void:
	if phase!=Phase.SETUP or held>=0: return
	if key=="style" and popup=="":
		draft=appearance.copy()
		style_error=false
		popup="style"
		over=-1
		sounds.play("pick")
		return
	if popup!="style": return
	if key=="style_cancel" or key=="style_apply":
		if key=="style_apply":
			if not sandbox_test and not draft.save():
				style_error=true
				return
			appearance=draft
			toast("已保存棋盘外观")
		draft=null
		popup=""
		_display_board(appearance)
		sounds.play("honey" if key=="style_apply" else "back")
		return
	if key.begins_with("style_scene_"): draft.landscape=key.trim_prefix("style_scene_").to_int()
	elif key.begins_with("style_tiles_"): draft.tiles=key.trim_prefix("style_tiles_").to_int()
	elif key=="style_weather": draft.weather=not draft.weather
	elif key=="style_reset": draft=Style.new()
	elif key=="style_random":
		var index:=style_rng.randi_range(1,Style.NAMES.size()-2)
		if index>=garden.scene_id: index+=1
		draft.landscape=index
		draft.tiles=style_rng.randi_range(0,Style.TILES.size()-1)
	else: return
	_display_board(draft)
	sounds.play("pick")

func _take_photo() -> void:
	if taking_photo or held>=0 or popup not in ["","style"]: return
	if sandbox_test and not OS.get_cmdline_user_args().has("--capture"): return
	if DisplayServer.get_name()=="headless": return
	var directory:=ProjectSettings.globalize_path(ALBUM)
	if sandbox_test:
		directory=OS.get_executable_path().get_base_dir()+"/checks" if OS.has_feature("template") else ProjectSettings.globalize_path("res://../artifacts")
	taking_photo=true
	pressed=""
	over=-1
	for p in pawns: p.highlight(false)
	hud.queue_redraw()
	await RenderingServer.frame_post_draw
	var shot:=get_viewport().get_texture().get_image()
	var name:="芽芽棋境-"+Time.get_datetime_string_from_system().replace(":","-")+"-"+str(Time.get_ticks_msec())+".png"
	photo_file=directory.path_join(name)
	var ok:=DirAccess.make_dir_recursive_absolute(directory)==OK and shot.save_png(photo_file)==OK
	photo_note="照片已保存到相册" if ok else "照片保存失败，请检查写入权限"
	photo_until=clock+2.0
	taking_photo=false
	hud.queue_redraw()
	if ok: sounds.play("bubble")

func _squad_action(key:String) -> void:
	if phase!=Phase.SETUP or not on_trip or held>=0 or not trip.can_manage(): return
	if key=="open" and popup=="":
		squads.open(trip,planned)
		popup="squads"
		over=-1
		sounds.play("pick")
		return
	if popup!="squads": return
	if key=="close":
		squads.search=null
		squads.pending=""
		popup=""
		sounds.play("back")
		return
	if key=="stop":
		squads.search=null
		squads.note="已停止比较，保留沙盘站位"
		return
	if squads.search: return
	if squads.pending!="":
		if key=="confirm": key=squads.pending
		else:
			squads.pending=""
			return
	elif key.begins_with("delete_") or key.begins_with("save_"):
		if not squads.slots[key.get_slice("_",1).to_int()].is_empty():
			squads.pending=key
			return
	squads.pending=""
	var index:=key.get_slice("_",1).to_int()
	match key.get_slice("_",0):
		"save","delete":
			var erase:=key.begins_with("delete")
			if squads.store(index,erase,"" if sandbox_test else Squads.PATH):
				squads.note=("已清空阵容 %d" if erase else "已存入阵容 %d")%(index+1)
			else: squads.note="保存失败，请检查本机存储权限"
		"example":
			var plan:Dictionary=Squads.EXAMPLES[index]
			squads.choose(trip,plan,plan.title)
		"load":
			if not squads.slots[index].is_empty():
				squads.choose(trip,squads.slots[index],"阵容 %d"%(index+1))
		"cell": squads.click_cell(trip,Vector2i(index%R.SIZE,index/R.SIZE))
		"replace": squads.replace_member(trip,index)
		"pet":
			squads.draft.pet=wrapi(squads.draft.pet+1,-1,Familiar.NAMES.size())
			squads.choose(trip,squads.draft,"自选阵容")
		"buddy":
			squads.draft.buddy=(squads.draft.buddy+1)%R.SIDES
			squads.choose(trip,squads.draft,"自选阵容")
		"current": squads.choose(trip,squads.original,"当前阵容")
		"positions": squads.positions_only(trip)
		"search": squads.start_search(trip)
		"apply":
			if squads.apply(trip):
				popup=""
				arrange(trip.cells)
				save_trip()
				toast("已应用沙盘阵容")
				sounds.play("drop")
				return
	sounds.play("pick")

func _play_puzzle(id:int) -> void:
	if id<0 or id>=Puzzles.STAGES.size(): return
	if not puzzle.active():
		expedition_orders=planned.duplicate()
		planned.clear()
		on_trip=false
	puzzle.enter(id)
	popup=""
	arrange(puzzle.stage().start)
	sounds.play("pick")

func _puzzle_action(key:String) -> void:
	if held>=0 or review or phase not in [Phase.SETUP,Phase.RESULT]: return
	if key=="book" and popup=="":
		if not puzzle.active() and (not on_trip or phase!=Phase.SETUP or trip.side_mode() or not trip.can_manage()): return
		popup="puzzles"
		over=-1
		sounds.play("pick")
		return
	if popup=="puzzles":
		if key=="close":
			popup=""
			sounds.play("back")
			return
		if key.begins_with("play_"):
			_play_puzzle(key.trim_prefix("play_").to_int())
			return
	if not puzzle.active() or popup not in ["","puzzles"]: return
	if key=="exit":
		puzzle.enter(-1)
		popup=""
		on_trip=true
		planned=expedition_orders
		expedition_orders={}
		arrange(trip.cells)
		toast("已返回原远征")
		sounds.play("back")
	elif key=="reset":
		arrange(puzzle.stage().start)
		sounds.play("back")
	elif key=="demo":
		_open_review(true)
	elif key=="hint" and phase==Phase.SETUP:
		puzzle.hint=(puzzle.hint+1)%3
		sounds.play("pick")
	elif key=="best" and phase==Phase.SETUP:
		var best:Dictionary=puzzle.records[puzzle.index]
		if best.is_empty(): return
		puzzle.hint=0
		arrange(puzzle.placed(best.slot,best.cell))
		toast("已摆好我的最佳走法")
		sounds.play("drop")

func outfit_progress() -> Array:
	return Wardrobe.milestones(stored_trip if stored_trip!=null else trip,puzzle)

func _show_outfit() -> void:
	var hero:=wardrobe.hero
	model.display(hero,trip.book.slots[hero] if on_trip else -1,on_trip and trip.book.rank(hero)==3,wardrobe.choice)

func _wardrobe_action(key:String) -> void:
	if phase!=Phase.SETUP or held>=0 or clean or review: return
	if key=="open" and popup=="":
		wardrobe.open(game.units[0].role,outfit_progress())
		popup="wardrobe"
		over=-1
		model.angle=-0.17
	elif popup!="wardrobe": return
	elif key in ["close","save"]:
		if key=="save" and not wardrobe.save("" if sandbox_test else Wardrobe.PATH): return
		model.render_target_update_mode=SubViewport.UPDATE_DISABLED
		popup=""
		if key=="save":
			arrange(cells)
			toast("已保存伙伴装扮")
			sounds.play("honey")
		else: sounds.play("back")
		return
	elif key.begins_with("hero_"): wardrobe.focus(key.trim_prefix("hero_").to_int())
	elif key.begins_with("look_"): wardrobe.preview(key.trim_prefix("look_").to_int())
	elif key=="all": wardrobe.match_all()
	elif key=="reset": wardrobe.reset()
	elif key=="attack":
		model.play()
		return
	elif key=="front":
		model.angle=0.0
		return
	else: return
	_show_outfit()
	sounds.play("pick")

func _leave_arena(lobby:=false) -> void:
	if arena.active():
		arena.opponent=-1
		on_trip=true
		planned=expedition_orders
		expedition_orders={}
		arrange(trip.cells)
	popup="arena_lobby" if lobby else ""
	if not lobby: toast("已返回原远征")
	sounds.play("back")

func _arena_action(key:String) -> void:
	if held>=0 or review or clean or taking_photo: return
	if key=="open":
		if phase!=Phase.SETUP or not on_trip or popup!="" or trip.side_mode() or not trip.can_manage(): return
		popup="arena_lobby"
		over=-1
	elif key=="back":
		if popup=="arena_lobby":
			popup=""
		elif popup=="arena_exit":
			popup=arena_previous
		elif arena.active() and (popup!="" or phase==Phase.RESULT):
			if arena.complete():
				_leave_arena()
				return
			arena_previous=popup
			popup="arena_exit"
		else: return
	elif popup=="arena_exit" and key=="quit":
		_leave_arena()
		return
	elif popup=="arena_lobby" and key.begins_with("start_"):
		var rival:=key.get_slice("_",1).to_int()
		if rival<0 or rival>Arena.LOCAL: return
		expedition_orders=planned.duplicate()
		planned.clear()
		on_trip=false
		arena.begin(rival)
		popup="arena_wait" if arena.local() else "arena_board"
	elif popup=="arena_wait" and key=="ready":
		popup="arena_board"
	elif popup=="arena_board" and key!="lock":
		var index:=key.get_slice("_",1).to_int()
		match key.get_slice("_",0):
			"cell": arena.edit_cell(Vector2i(index%6,index/6))
			"hero": arena.recruit(index)
			"preset": arena.apply_preset(index)
			"badge": arena.equip(index)
			_: return
	elif (popup=="arena_board" and key=="lock") or (popup=="arena_ready" and key=="fight"):
		if arena.local() and popup=="arena_board":
			if arena.turn==0:
				arena.turn=1
				arena.selected=0
				popup="arena_wait"
			else:
				popup="arena_ready"
		else:
			popup=""
			arrange(arena.plans[0].cells)
			start_round()
			return
	elif arena.active() and phase==Phase.RESULT and popup=="":
		if key=="next":
			if arena.complete():
				_leave_arena(true)
				return
			if not arena.next_round(): return
			popup="arena_wait" if arena.local() else "arena_board"
		elif key=="again" and arena.complete():
			arena.begin(arena.opponent)
			popup="arena_wait" if arena.local() else "arena_board"
		else: return
	else: return
	sounds.play("pick")
	hud.queue_redraw()

func command(key: String) -> void:
	if key.begins_with("arena_"):
		_arena_action(key.trim_prefix("arena_"))
		return
	if popup.begins_with("arena_") and key not in ["quality","screen","sound"]: return
	if arena.active() and key=="main" and not review:
		_arena_action("next")
		return
	if key.begins_with("wear_"):
		_wardrobe_action(key.trim_prefix("wear_"))
		return
	if popup=="wardrobe" and key=="turn":
		if not was_moved: model.play()
		return
	if key.begins_with("puzzle_"):
		_puzzle_action(key.trim_prefix("puzzle_"))
		return
	if puzzle.active() and key in ["mode","front","safe","reset","deploy"]: return
	if key.begins_with("squad_"):
		_squad_action(key.trim_prefix("squad_"))
		hud.queue_redraw()
		return
	if key.begins_with("style"):
		_style_action(key)
		return
	if key=="photo":
		_take_photo()
		return
	if key=="album" and popup=="style" and not sandbox_test:
		var folder:=ProjectSettings.globalize_path(ALBUM)
		if DirAccess.make_dir_recursive_absolute(folder)!=OK or OS.shell_open(folder)!=OK:
			photo_note="无法打开本机相册"
			photo_until=clock+2.0
		return
	if key=="clean":
		if held<0 and popup in ["","style"] and (not review or not review.scrubbing):
			clean=not clean
			over=-1
			pressed=""
		return
	if review and key not in ["screen","sound","quality"]:
		_review_action(key)
		return
	if key=="review":
		_open_review()
		return
	if key=="main" and popup!="":
		return
	match key:
		"cancel_plan":
			planned.clear()
			sounds.play("back")
			toast("已取消自动施法")
		"mode":
			if phase!=Phase.SETUP or held>=0:
				return
			if trip.snow_stage>=0:
				leave_side_mode()
				return
			if trip.trial_wave>0:
				popup="leave_trial"
				return
			if not on_trip:
				training=cells.duplicate()
			on_trip=not on_trip
			enter_mode()
			sounds.play("pick")
		"pause":
			if phase==Phase.FIGHT:
				paused=not paused
		"rain","thunder","ice":
			if phase==Phase.FIGHT and on_trip and not paused:
				if key=="ice" and not game.ice: return
				if game.cast(key):
					planned.clear()
				elif game.casts>0:
					toast("战术正在蓄力")
		"deploy":
			trip.cells=Trek.START.duplicate()
			arrange(trip.cells)
			save_trip()
			toast("已恢复初始站位")
		"quality":
			fast = not fast
			garden.performance_mode(fast)
			sounds.play("pick")
		"sound":
			sounds.muted = not sounds.muted
			sounds.stop_all()
			sounds.play("pick")
		"screen":
			var w := get_window()
			w.mode = Window.MODE_WINDOWED if w.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		"front","safe","reset":
			if phase==Phase.SETUP and held<0:
				arrange(R.EXPOSED if key=="front" else R.DEFAULT)
				sounds.play("drop")
				if key=="reset":
					toast("已恢复默认站位")
		"main":
			if phase==Phase.SETUP:
				start_round()
			elif phase==Phase.RESULT:
				if puzzle.active():
					if game.result!=Battle.Outcome.WIN: _puzzle_action("reset")
					elif puzzle.index+1<Puzzles.STAGES.size(): _play_puzzle(puzzle.index+1)
					else: _puzzle_action("book")
					return
				if trip.snow_stage>=0:
					var won:bool=game.result==Battle.Outcome.WIN
					arrange(cells)
					if won: open_map(mini(trip.snow_stage+1,Snow.STAGES.size()-1))
				elif trip.trial_wave>0:
					if game.result==Battle.Outcome.WIN:
						trip.next_wave()
						arrange(cells)
					else:
						leave_side_mode()
				elif on_trip and game.result==Battle.Outcome.WIN:
					popup="victory" if trip.completed else "gifts"
					arrange(cells)
				else:
					last_round = stats()
					arrange(cells)
				sounds.play("pick")
		"speed":
			speed = 3-speed
			sounds.play("pick")
		_:
			if phase==Phase.SETUP and on_trip:
				_camp_action(key)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if review: review.scrubbing=false
		pressed = ""
		release_piece(true)

func _input(e: InputEvent) -> void:
	if taking_photo: return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F8:
		command("photo")
		return
	if clean:
		if (e is InputEventKey and e.pressed and e.keycode in [KEY_ESCAPE,KEY_F4]) or (e is InputEventMouseButton and e.pressed):
			command("clean")
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if not review and (e.keycode==KEY_F9 or (e.keycode==KEY_ESCAPE and (popup.begins_with("arena_") or (arena.active() and phase==Phase.RESULT)))):
			pressed=""
			command("arena_back" if arena.active() or popup=="arena_lobby" else "arena_open")
			return
		if e.keycode==KEY_F5 or (e.keycode==KEY_ESCAPE and popup=="wardrobe"):
			pressed=""
			command("wear_close" if popup=="wardrobe" else "wear_open")
			return
		if e.keycode==KEY_F7 or (e.keycode==KEY_ESCAPE and (popup=="puzzles" or (puzzle.active() and popup=="" and held<0 and phase in [Phase.SETUP,Phase.RESULT]))):
			pressed=""
			command("puzzle_close" if popup=="puzzles" else "puzzle_book")
			return
		if e.keycode==KEY_F6 or (e.keycode==KEY_ESCAPE and popup=="squads"):
			pressed=""
			if popup!="squads": command("squad_open")
			elif squads.pending!="": command("squad_cancel")
			elif squads.search: command("squad_stop")
			else: command("squad_close")
			return
		if e.keycode==KEY_F4 and not e.alt_pressed:
			command("clean")
			return
		if e.keycode==KEY_F3 or (e.keycode==KEY_ESCAPE and popup=="style"):
			command("style_cancel" if popup=="style" else "style")
			return
	if review:
		if e is InputEventKey and e.pressed and not e.echo:
			var shortcuts:={KEY_ESCAPE:"exit_review",KEY_P:"play",KEY_SPACE:"play",KEY_ENTER:"play",KEY_LEFT:"earlier",KEY_RIGHT:"later",KEY_Q:"rain",KEY_E:"thunder",KEY_R:"ice",KEY_F2:"quality",KEY_F11:"screen"}
			if shortcuts.has(e.keycode): command(shortcuts[e.keycode])
			return
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed and hud.SCRUB.has_point(e.position):
				pressed=""
				review.scrubbing=true
			if review.scrubbing:
				pointer=e.position
				_seek(hud.tick_at(pointer))
				if not e.pressed: review.scrubbing=false
				return
		if e is InputEventMouseMotion and review.scrubbing:
			pointer=e.position
			var position_tick:int=hud.tick_at(pointer)
			if position_tick!=game.tick: _seek(position_tick)
			return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			pressed = ""
			if held>=0:
				release_piece(true)
			elif popup in ["camp","restart","journal","bonds","workshop","trial_help","leave_trial","snow_map","companions"]:
				if swapping: swapping=false
				else: command("back")
			elif phase==Phase.FIGHT:
				command("pause")
		elif e.keycode==KEY_F11:
			command("screen")
		elif e.keycode==KEY_F2:
			command("quality")
		elif e.keycode==KEY_Q:
			command("rain")
		elif e.keycode==KEY_R:
			command("ice")
		elif e.keycode==KEY_E:
			command("thunder")
		elif e.keycode in [KEY_P,KEY_SPACE] and phase==Phase.FIGHT:
			command("pause")
		elif e.keycode in [KEY_SPACE,KEY_ENTER] and held<0:
			command("main")
	if e is InputEventMouseMotion:
		pointer = e.position
		if pressed=="turn":
			model.angle+=e.relative.x*0.015
			if pointer.distance_to(grab_at)>4: was_moved=true
		if held>=0 and (not moving or garden.cell_at(pointer)!=preview_cell):
			drag_to(pointer)
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
		if on_trip and trip.pet>=0 and held<0 and popup=="" and phase==Phase.SETUP:
			var slot:=pick(e.position)
			if slot>=0 and trip.pair(trip.pet,slot):
				rebuild()
				save_trip()
				sounds.play("honey")
				toast("跟随"+R.CLASSES[trip.team[slot]].name+"同行")
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		pointer = e.position
		if e.pressed and held<0:
			pressed = hud.action(pointer)
			if pressed=="turn":
				was_moved=false
				grab_at=pointer
			if pressed.is_empty() and phase==Phase.SETUP:
				held = pick(pointer)
				if held>=0 and puzzle.active() and puzzle.moved(cells) not in [-1,held]:
					held=-1
					toast("换人前请先撤回这一步")
					return
				if held>=0:
					grab_at = pointer
					moving = false
					message = ""
					drag_to(pointer)
					sounds.play("pick")
		elif not e.pressed:
			if held>=0:
				drag_to(pointer)
				release_piece(false)
			elif pressed!="" and pressed==hud.action(pointer):
				command(pressed)
			pressed = ""

