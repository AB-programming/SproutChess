extends Node
# Only runs when the test launcher explicitly supplies -- --verify.
const R = preload("res://rules.gd")
const G = preload("res://garden.gd")
var host
var failures := 0
var times := {}
var last_frame := 0
var category := ""
var folder := ""
var capture := false
var snapshots := {}

func check(condition: bool, info: String) -> void:
	if not condition:
		failures += 1
		printerr("FAILED ",info)

func mouse(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = p
	e.pressed = down
	host._input(e)

func motion(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	host._input(e)

func center(c: Vector2i) -> Vector2:
	return host.garden.camera.unproject_position(G.spot(c))

func drag(i: int, p: Vector2, cancel:=false) -> void:
	mouse(center(host.cells[i])-Vector2(0,28),true)
	check(host.held==i,"pick")
	motion(p)
	if cancel:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.pressed = true
		host._input(e)
	mouse(p,false)
	check(host.held==-1,"release")

func click(p: Vector2) -> void:
	mouse(p,true)
	mouse(p,false)

func snap(tag: String) -> void:
	if not capture:
		return
	await RenderingServer.frame_post_draw
	snapshots[tag] = get_viewport().get_texture().get_image()

func save_captures() -> void:
	for tag in snapshots:
		print("CAPTURE ",tag," ",snapshots[tag].get_size())
		check(snapshots[tag].save_png(folder+"/"+tag+".png")==OK,"write capture")

func _process(_delta: float) -> void:
	if category.is_empty():
		last_frame = 0
		return
	var now := Time.get_ticks_usec()
	if last_frame>0:
		var ms := (now-last_frame)*0.001
		var tag := category
		if host.phase==1 and host.game.first_tick>0 and host.game.tick-host.game.first_tick<=15:
			tag = "first impact"
		elif host.fx.size()>=3:
			tag = "group hits"
		for group in ["all",tag]:
			if not times.has(group):
				times[group] = []
			times[group].append(ms)
	last_frame = now

func start(scene: Node) -> void:
	host = scene
	# Live pointer movements should not displace synthetic drags during capture.
	host.set_process_input(false)
	host.sounds.muted = true
	if OS.get_cmdline_user_args().has("--fast")!=host.fast:
		click(Vector2(1360,62))
		check(host.fast==OS.get_cmdline_user_args().has("--fast"),"performance mode")
	capture = OS.get_cmdline_user_args().has("--capture")
	folder = OS.get_executable_path().get_base_dir()+"/checks" if OS.has_feature("template") else ProjectSettings.globalize_path("res://../artifacts")
	if capture:
		DirAccess.make_dir_recursive_absolute(folder)
	for i in 18:
		await get_tree().process_frame
	print("DEVICE ",RenderingServer.get_video_adapter_name()," ",RenderingServer.get_current_rendering_method()," ",OS.get_processor_name()," window=",get_window().size, " screen=", DisplayServer.screen_get_size(), " msaa=",get_viewport().msaa_3d," 3d scale=",get_viewport().scaling_3d_scale)
	print("DRAWS ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	motion(Vector2(5,600))
	await get_tree().process_frame
	if OS.get_cmdline_user_args().has("--tour"):
		if OS.get_cmdline_user_args().has("--arena"):
			await arena_tour()
			save_and_quit()
			return
		if OS.get_cmdline_user_args().has("--wardrobe"):
			await wardrobe_tour()
			save_and_quit()
			return
		if OS.get_cmdline_user_args().has("--puzzles"):
			await puzzle_tour()
			save_and_quit()
			return
		if OS.get_cmdline_user_args().has("--squads"):
			await squad_tour()
			save_and_quit()
			return
		if OS.get_cmdline_user_args().has("--style"):
			await style_tour()
			save_and_quit()
			return
		if OS.get_cmdline_user_args().has("--replay"):
			await replay()
			save_and_quit()
			return
		if OS.get_cmdline_user_args().has("--spirits"):
			await spirits()
			save_and_quit()
			return
		if OS.get_cmdline_user_args().has("--snow"):
			await snow()
			save_and_quit()
			return
		if OS.get_cmdline_user_args().has("--workshop"):
			await trial()
			if failures>0:
				save_and_quit()
				return
			await workshop()
			if failures>0:
				save_and_quit()
				return
		await tour()
		return
	await snap("setup")
	mouse(center(R.OPPONENT[0]),true)
	check(host.held<0,"enemy not selectable")
	click(center(host.cells[2])-Vector2(0,95))
	check(host.cells==R.DEFAULT,"click on hat does not move piece")
	drag(0,center(Vector2i(0,2)))
	drag(0,center(host.cells[1]))
	drag(0,Vector2(293,701))
	drag(0,center(Vector2i(3,3)),true)
	check(host.cells==R.DEFAULT,"illegal drop/cancel")
	for y in range(3,6):
		for x in 6:
			var cell := Vector2i(x,y)
			check(host.garden.cell_at(center(cell))==cell,"camera cell roundtrip")
			if cell not in host.cells:
				drag(0,center(cell))
				check(host.cells[0]==cell,"legal cell placement")
	host.arrange(R.DEFAULT)
	for i in 32:
		drag(0,center(Vector2i(i%2,3)))
		check(host.cells[0]==Vector2i(i%2,3),"rapid placement")
	mouse(center(host.cells[0]),true)
	motion(center(Vector2i(2,4)))
	for i in 6:
		await get_tree().process_frame
	check(host.preview_cell==Vector2i(2,4) and host.garden.marker.visible,"preview stays on destination")
	await snap("drag")
	mouse(center(Vector2i(2,4)),false)
	click(Vector2(150,530))
	check(host.cells==R.DEFAULT,"restore formation")
	if OS.get_cmdline_user_args().has("--peek"):
		save_captures()
		get_tree().quit(failures)
		return
	for i in 3:
		click(Vector2(148,401 if i==0 else 473))
		var expected := R.EXPOSED if i==0 else R.DEFAULT
		check(host.cells==expected,"preset")
		category = "combat"
		click(Vector2(800,836))
		mouse(center(host.cells[0]),true)
		check(host.held==-1 and host.phase==1,"fight locks formation")
		var deadline := Time.get_ticks_msec()+68000
		var snapped := false
		while host.phase!=3 and Time.get_ticks_msec()<deadline:
			await get_tree().process_frame
			if i==1 and host.game.tick>=125 and not snapped:
				snapped = true
				await snap("fight")
		print("ROUND ",i+1," ",host.stats(), " ticks=",host.game.tick)
		check(host.phase==3 and host.round_id==i+1,"single finish")
		check(host.stats().shots==(3 if i==0 else 9),"expected shots")
		check(host.game.result==(2 if i==0 else 1),"expected outcome")
		if i==1:
			await snap("result")
		category = "return to setup"
		click(Vector2(800,837))
		check(host.phase==0 and host.cells==expected,"restore formation after result")
		check(host.game.bolts.is_empty() and host.fx.is_empty() and host.game.events.is_empty() and host.game.tick==0,"reset effects and time")
		check(host.game.units.size()==6 and host.pawns.size()==6,"unit count")
		for u in host.game.units:
			check(u.hp==u.spec.hp and host.pawns[u.id].visible and u.charge==0,"restore hp/visual")
		for k in 20:
			await get_tree().process_frame
	category = ""
	report_frames()
	save_captures()
	print("VERIFY failures=",failures)
	get_tree().quit(failures)

func report_frames() -> void:
	for tag in times:
		var t: Array = times[tag]
		t.sort()
		print("FRAMES ",tag," count=",t.size()," avg_fps=%.2f p95_ms=%.2f p99_ms=%.2f max_ms=%.2f"%[1000*t.size()/t.reduce(func(a,b):return a+b,0.0),t[int(t.size()*0.95)],t[int(t.size()*0.99)],t.back()])

func save_and_quit() -> void:
	save_captures()
	print("TOUR failures=",failures)
	get_tree().quit(int(failures>0))

func keypress(code:Key) -> void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	host._input(e)

func scrub(tick:int) -> void:
	var bar:Rect2=host.hud.SCRUB
	var dest:=Vector2(bar.position.x+bar.size.x*tick/host.review.track.ticks,bar.get_center().y)
	mouse(bar.get_center(),true)
	motion(dest)
	mouse(dest,false)
	motion(Vector2(8,420))

func arena_photo(tag:String) -> void:
	if not capture: return
	motion(Vector2(5,600))
	for i in 5: await get_tree().process_frame
	await snap("arena-"+tag)

func arena_fight(index:int,local:bool) -> void:
	var a=host.arena
	var hud=host.hud
	var b=host.game
	check(host.phase==1 and host.popup=="" and b.casts==0 and b.pet.kind<0 and not b.night,"independent combat")
	check(host.garden.scene_id==a.scene() and b.units[3].cell==a.opposite(a.plans[1].cells[0]),"scene and opposing lanes")
	if failures: return
	keypress(KEY_F9)
	keypress(KEY_F5)
	keypress(KEY_F7)
	keypress(KEY_E)
	keypress(KEY_SPACE)
	check(host.paused and host.popup=="" and b.orders.is_empty(),"pause, no menu or spells")
	keypress(KEY_SPACE)
	click(hud.SPEED.get_center())
	check(host.speed==2,"speed up")
	var deadline:=Time.get_ticks_msec()+27000
	category="local match" if local else "challenger"
	var shot:=false
	while host.phase!=3 and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
		if capture and not shot and b.tick>=118 and index==0:
			shot=true
			await snap("arena-local-battle" if local else "arena-battle")
	category=""
	check(host.phase==3 and a.results.size()==index+1 and b.orders.is_empty(),"one settlement")
	if local and index==0: check(b.result==3 and a.scores==[0,0],"same starting teams draw")
	if not local: check(b.result==1,"winning challenge")
	print("ARENA local=",local," round=",index+1," badges=",a.results.back().badges," ticks=",b.tick," winner=",b.result," scores=",a.scores)
	if failures: return
	if index==0:
		var results:Array=a.results.duplicate(true)
		click(hud.REVIEW.get_center())
		check(host.review!=null and host.review.original.ticks==b.tick,"actual replay")
		if failures: return
		scrub(132)
		keypress(KEY_Q)
		check(not host.review.preview and not host.can_bring_plan(),"no arena spells in replay")
		if not local: await arena_photo("replay")
		scrub(b.tick)
		keypress(KEY_ESCAPE)
		check(host.game==b and host.phase==3 and a.results==results,"review does not resettle")
	if index==2: await arena_photo("local-final" if local else "final")

func arena_tour() -> void:
	var hud=host.hud
	var a=host.arena
	var t=host.trip
	await arena_photo("entry")
	t.pair(1,1)
	t.night=true
	host.enter_mode()
	host.planned={120:"thunder"}
	var saved:Dictionary=t.snapshot()
	click(hud.ARENA.get_center())
	check(host.popup=="arena_lobby" and not a.active(),"button entry")
	keypress(KEY_SPACE)
	keypress(KEY_F6)
	check(host.popup=="arena_lobby" and host.phase==0,"lobby modal")
	keypress(KEY_ESCAPE)
	check(host.popup=="" and t.snapshot()==saved and host.planned.size()==1,"cancel lobby")
	keypress(KEY_F9)
	await arena_photo("lobby")
	if failures: return
	click(hud.rival_card(0).get_center())
	check(host.popup=="arena_board" and a.opponent==0 and not host.on_trip and host.planned.is_empty(),"park campaign")
	if failures: return
	await arena_photo("draft")
	click(hud.arena_tile(Vector2i(4,3)).get_center())
	click(hud.arena_tile(Vector2i(4,4)).get_center())
	click(hud.arena_hero(3).get_center())
	click(hud.arena_badge(2).get_center())
	check(a.plans[0].cells[1]==Vector2i(4,4) and a.plans[0].team==[0,3,1] and a.plans[0].bearer==1,"edit, move, equip")
	keypress(KEY_ESCAPE)
	check(host.popup=="arena_exit","ask before abandoning")
	click(hud.RESUME.get_center())
	check(host.popup=="arena_board" and a.plans[0].badge==2,"resume draft intact")
	click(hud.arena_hero(2).get_center())
	click(hud.arena_preset(0).get_center())
	for index in 3:
		var badge:int=[0,2,1][index]
		var plan:Dictionary=a.plans[0]
		check(a.round_index==index and host.popup=="arena_board","next draft")
		if failures: return
		if index>0:
			check(hud.action(hud.arena_badge(0).get_center())=="","badge disabled after use")
		click(hud.arena_tile(plan.cells[index]).get_center())
		click(hud.arena_badge(badge).get_center())
		check(plan.badge==badge and plan.bearer==index,"correct badge")
		if index==2: await arena_photo("last-draft")
		click(hud.SIGN.get_center())
		await arena_fight(index,false)
		if failures: return
		click(hud.MAIN.get_center())
	check(host.popup=="arena_lobby" and a.wins==[1,0,0] and a.sweeps[0] and host.on_trip,"3-0 and return to lobby")
	await arena_photo("record")
	click(hud.rival_card(a.LOCAL).get_center())
	for index in 3:
		for side in 2:
			check(host.popup=="arena_wait" and a.turn==side,"private handoff")
			keypress(KEY_SPACE)
			keypress(KEY_F4)
			check(host.popup=="arena_wait" and not host.clean,"cover needs a click")
			if failures: return
			if index==0 and side==1: await arena_photo("handoff")
			click(hud.PASS.get_center())
			check(host.popup=="arena_board" and a.turn==side,"start private draft")
			var other:Dictionary=a.plans[1-side].duplicate(true)
			if side==1 and index==1: click(hud.arena_hero(4).get_center())
			if side==0 and index==2: click(hud.arena_preset(1).get_center())
			var badge:int=index if side==0 else [0,2,1][index]
			click(hud.arena_badge(badge).get_center())
			check(a.plans[side].badge==badge and a.plans[1-side]==other,"private changes")
			if index==1 and side==1: await arena_photo("hidden")
			click(hud.SIGN.get_center())
		check(host.popup=="arena_ready","both locked")
		click(hud.PASS.get_center())
		await arena_fight(index,true)
		if failures: return
		if index<2: keypress(KEY_SPACE)
	check(a.complete() and a.wins==[1,0,0],"local match isolated")
	click(hud.REMATCH.get_center())
	check(host.popup=="arena_wait" and a.scores==[0,0] and a.results.is_empty(),"rematch reset")
	keypress(KEY_ESCAPE)
	click(hud.RETIRE.get_center())
	check(host.on_trip and host.popup=="" and host.trip==t and host.trip.snapshot()==saved and host.planned=={120:"thunder"},"restore trip and scheduled spells")
	check(host.cells==t.cells and host.game.pet.kind==1 and host.garden.nocturnal and not a.active(),"restore scene, pet and formation")
	for opponent in [1,2]:
		keypress(KEY_F9)
		click(hud.rival_card(opponent).get_center())
		check(a.opponent==opponent and host.popup=="arena_board","choose rival")
		keypress(KEY_ESCAPE)
		click(hud.RETIRE.get_center())
		check(not a.active() and host.on_trip and host.planned=={120:"thunder"},"abandon from first round")
	print("ARENA stored=",a.wins," sweeps=",a.sweeps," restored=",t.snapshot()==saved)
	if not capture and DisplayServer.get_name()!="headless": report_frames()

func wardrobe_photo(tag:String) -> void:
	motion(Vector2(5,600))
	for frame in 14: await get_tree().process_frame
	await snap("wardrobe-"+tag)

func wardrobe_tour() -> void:
	var hud=host.hud
	var w=host.wardrobe
	var t=host.trip
	var saved:Dictionary=t.snapshot()
	var formation:Array=host.cells.duplicate()
	var encounter:Dictionary=t.encounter()
	await snap("wardrobe-entry")
	click(hud.CLOSET.get_center())
	check(host.popup=="wardrobe" and w.hero==0 and w.choice==0,"open closet from board")
	if failures>0: return
	click(hud.outfit_card(7).get_center())
	click(hud.MATCH_ALL.get_center())
	click(hud.SAVE_LOOKS.get_center())
	keypress(KEY_F7)
	keypress(KEY_SPACE)
	check(host.popup=="wardrobe" and host.model.figure.outfit==7 and w.draft==[0,0,0,0,0],"locked preview only")
	await wardrobe_photo("locked")
	keypress(KEY_ESCAPE)
	keypress(KEY_F5)
	click(hud.outfit_card(1).get_center())
	click(hud.MATCH_ALL.get_center())
	await wardrobe_photo("pink")
	click(hud.hanger(1).get_center())
	click(hud.outfit_card(2).get_center())
	await wardrobe_photo("panda")
	var pos:Vector2=hud.PLAYER.get_center()
	var turn:=InputEventMouseMotion.new()
	mouse(pos,true)
	turn.relative=Vector2(174,0)
	turn.position=pos+turn.relative
	host._input(turn)
	mouse(turn.position,false)
	check(host.model.angle>2.3 and host.model.wind==0,"drag to rotate")
	await wardrobe_photo("back")
	click(hud.FACE_FRONT.get_center())
	click(pos)
	check(host.model.angle==0 and host.model.wind>0,"click to attack")
	click(hud.hanger(2).get_center())
	click(hud.outfit_card(0).get_center())
	click(hud.SAVE_LOOKS.get_center())
	check(host.popup=="" and w.worn==[1,2,0,1,1],"save mixed outfits")
	check(host.pawns[0].outfit==1 and host.pawns[1].outfit==0 and host.pawns[2].outfit==2 and host.pawns[3].outfit==0,"friendly identities and enemy colors")
	keypress(KEY_F5)
	click(hud.RESET_ALL.get_center())
	check(w.draft==[0,0,0,0,0],"draft reset")
	keypress(KEY_F5)
	check(host.popup=="" and w.worn==[1,2,0,1,1],"cancel protects outfits")
	check(t.snapshot()==saved and t.encounter()==encounter and host.cells==formation,"stats and progress unchanged")
	if failures>0: return
	await wardrobe_photo("team")
	click(hud.FORGE.get_center())
	check(host.popup=="workshop" and host.model.figure.outfit==1,"matching workshop model")
	keypress(KEY_ESCAPE)
	keypress(KEY_F7)
	click(hud.puzzle_card(0).get_center())
	for i in 3:
		check(host.puzzle.index==i,"reach next puzzle")
		if failures>0: return
		var data:Dictionary=host.puzzle.stage()
		drag(data.slot,center(data.target))
		keypress(KEY_F5)
		check(host.popup=="wardrobe" and w.choice==1,"access closet in puzzle")
		keypress(KEY_ESCAPE)
		await puzzle_fight()
		check(host.game.tick==[366,425,418][i] and host.puzzle.last.get("gold",false),"gold with unchanged battle ticks")
		check(host.new_outfits==([6] if i==2 else []),"unlock on third gold only")
		if failures>0: return
		if i<2: click(hud.MAIN.get_center())
	await wardrobe_photo("unlock")
	click(hud.LEAVE_BOOK.get_center())
	check(host.on_trip and t.snapshot()==saved and host.cells==formation,"return from puzzle")
	keypress(KEY_F5)
	click(hud.outfit_card(6).get_center())
	check(w.draft[0]==6,"new reward wearable")
	await wardrobe_photo("laurel")
	keypress(KEY_ESCAPE)
	# Simulate other previously earned milestones in the isolated test profile.
	t.book.night_wins=1
	t.book.medals[0]=7
	t.book.best=3
	t.clears=1
	keypress(KEY_F5)
	var looks:=[7,3,4,6,5]
	for hero in [4,3,2,1,0]:
		click(hud.hanger(hero).get_center())
		click(hud.outfit_card(looks[hero]).get_center())
		check(host.model.figure.role==hero and host.model.figure.outfit==looks[hero],"show unlocked model")
		await wardrobe_photo(["crown","moon","frost","leaves","bee"][hero])
	click(hud.SAVE_LOOKS.get_center())
	check(w.worn==looks and host.popup=="","equip all milestone outfits")
	if failures>0: return
	await wardrobe_photo("roster")
	click(hud.MAIN.get_center())
	keypress(KEY_F5)
	check(host.popup=="" and host.phase==1,"no closet during combat")
	if failures>0: return
	click(hud.SPEED.get_center())
	category="dressed expedition"
	var deadline:=Time.get_ticks_msec()+25000
	while host.phase!=3 and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	category=""
	check(host.phase==3 and host.game.tick==378 and host.game.result==1,"campaign timing unchanged")
	check(host.new_outfits.is_empty(),"no duplicate unlocks")
	print("WARDROBE looks=",w.worn," gold=",host.puzzle.cleared(true)," expedition_ticks=",host.game.tick," result=",host.game.result)
	if not capture and DisplayServer.get_name()!="headless": report_frames()

func puzzle_fight() -> void:
	var hud=host.hud
	click(hud.MAIN.get_center())
	check(host.phase==1 and host.game.casts==0,"start fixed puzzle")
	if host.phase!=1: return
	keypress(KEY_F7)
	keypress(KEY_E)
	check(host.popup=="" and host.game.orders.is_empty(),"menu and spells locked during battle")
	keypress(KEY_SPACE)
	check(host.paused,"pause puzzle")
	keypress(KEY_SPACE)
	click(hud.SPEED.get_center())
	check(host.speed==2,"accelerate puzzle")
	category="puzzle battle"
	var deadline:=Time.get_ticks_msec()+25000
	while host.phase!=3 and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	category=""
	check(host.phase==3 and host.game.orders.is_empty(),"settled without commands")
	print("PUZZLE id=",host.puzzle.index+1," result=",host.game.result," ticks=",host.game.tick," alive=",host.game.count(0)," gold=",host.puzzle.last.get("gold",false))
	for i in 4: await get_tree().process_frame

func puzzle_tour() -> void:
	var hud=host.hud
	var p=host.puzzle
	var t=host.trip
	await snap("puzzle-entry")
	t.pair(1,1)
	t.night=true
	host.enter_mode()
	host.planned={120:"thunder"}
	var saved:Dictionary=t.snapshot()
	click(hud.RIDDLES.get_center())
	check(host.popup=="puzzles" and not p.active(),"open from campaign")
	keypress(KEY_SPACE)
	keypress(KEY_F6)
	check(host.popup=="puzzles" and host.phase==0,"modal protection")
	keypress(KEY_ESCAPE)
	check(host.popup=="" and t.snapshot()==saved and not p.active(),"cancel book")
	keypress(KEY_F7)
	await snap("puzzle-book")
	if failures>0: return
	click(hud.puzzle_card(0).get_center())
	check(p.index==0 and host.cells==p.stage().start and not host.on_trip and host.planned.is_empty(),"fixed setup")
	check(not host.game.night and host.game.pet.kind<0 and not host.garden.nocturnal,"no campaign bonuses")
	keypress(KEY_F6)
	keypress(KEY_SPACE)
	check(host.phase==0 and host.popup=="" and hud.action(hud.MAIN.get_center())=="","must make one move")
	drag(0,center(Vector2i(1,3)))
	drag(0,center(Vector2i(0,2)))
	drag(0,center(Vector2i(0,4)),true)
	check(host.cells==p.stage().start,"invalid moves and cancellation")
	drag(0,center(Vector2i(4,3)))
	mouse(center(host.cells[1])-Vector2(0,28),true)
	check(host.held<0,"second piece blocked")
	mouse(center(Vector2i(3,4)),false)
	check(p.moved(host.cells)==0,"first move preserved")
	var attempt:Array=host.cells.duplicate()
	click(hud.DEMO.get_center())
	check(host.puzzle_demo and host.review!=null and host.puzzle_base.result==2,"watch original losing board")
	if failures>0: return
	scrub(host.review.original.ticks)
	check(host.game.result==2 and host.review.cells==p.stage().start,"scrub to original defeat")
	click(hud.EXIT_REVIEW.get_center())
	check(not host.puzzle_demo and host.phase==0 and host.cells==attempt and p.tried.is_empty() and p.cleared()==0,"demo preserves draft and attempts")
	drag(0,center(Vector2i(5,5)))
	check(host.cells[0]==Vector2i(5,5),"revise same piece")
	click(hud.REWIND_MOVE.get_center())
	check(host.cells==p.stage().start,"undo")
	var bad:=Vector2i(-1,-1)
	for i in 15:
		var cell:=Vector2i(i%6,3+i/6)
		if cell in host.cells: continue
		var sample=host.Battle.new()
		sample.reset(p.placed(0,cell),p.encounter())
		while not sample.result: sample.advance()
		if sample.result==2:
			bad=cell
			break
	check(bad.x>=0,"losing move found")
	if failures>0: return
	drag(0,center(bad))
	await puzzle_fight()
	check(host.game.result==2 and p.cleared()==0 and p.tried.size()==1,"loss leaves notebook unchanged")
	click(hud.MAIN.get_center())
	check(host.phase==0 and host.cells==p.stage().start,"retry restores puzzle")
	drag(0,center(Vector2i(4,3)))
	await puzzle_fight()
	check(host.game.result==1 and not p.last.gold and p.cleared()==1 and p.cleared(true)==0,"green leaf only")
	if failures>0: return
	click(hud.REPEAT.get_center())
	click(hud.BEST_MOVE.get_center())
	check(host.cells[0]==Vector2i(4,3),"load best move")
	click(hud.REWIND_MOVE.get_center())
	click(hud.SHOW_CLUE.get_center())
	check(p.hint==1,"hint step one")
	click(hud.SHOW_CLUE.get_center())
	motion(Vector2(4,800))
	for i in 12: await get_tree().process_frame
	await snap("puzzle-hint")
	check(p.hint==2 and host.cells==p.stage().start,"clue cannot move piece")
	drag(0,center(p.stage().target))
	await puzzle_fight()
	check(p.last.gold and p.cleared(true)==1 and p.records[0].ticks==366,"gold replaces green")
	if failures>0: return
	await snap("puzzle-gold")
	var records:Array=p.records.duplicate(true)
	click(hud.REVIEW.get_center())
	check(host.review!=null and host.review.original.ticks==366 and host.puzzle_base.result==2,"puzzle replay and original defeat")
	if failures>0: return
	scrub(245)
	keypress(KEY_E)
	check(not host.review.preview and not host.can_bring_plan(),"no replay orders")
	await snap("puzzle-replay")
	keypress(KEY_ESCAPE)
	check(host.phase==3 and p.records==records,"replay does not resettle")
	click(hud.MAIN.get_center())
	check(p.index==1 and p.hint==0 and p.tried.is_empty(),"next puzzle")
	keypress(KEY_F3)
	click(hud.scene_row(2).get_center())
	check(not host.game.night and host.garden.scene_id==2,"cosmetic only")
	keypress(KEY_ESCAPE)
	check(host.garden.scene_id==4,"stage scene restored")
	for id in range(1,9):
		if id!=p.index:
			keypress(KEY_F7)
			click(hud.puzzle_card(id).get_center())
		check(p.index==id and host.game.night==p.stage().night and host.garden.scene_id==p.stage().scene,"choose stage and weather")
		if failures>0: return
		var data:Dictionary=p.stage()
		drag(data.slot,center(data.target))
		check(p.moved(host.cells)==data.slot,"drag hint solution")
		if failures>0: return
		if id==8:
			for frame in 10: await get_tree().process_frame
			await snap("puzzle-kings")
		if id==8 or DisplayServer.get_name()=="headless":
			await puzzle_fight()
			check(p.last.gold and host.game.result==1,"gold solution works in real game")
			if failures>0: return
	click(hud.MAIN.get_center())
	check(host.popup=="puzzles","final stage returns to book")
	await snap("puzzle-progress")
	keypress(KEY_ESCAPE)
	click(hud.LEAVE_BOOK.get_center())
	check(host.on_trip and not p.active() and host.trip==t and host.trip.snapshot()==saved and host.cells==t.cells,"campaign restored")
	check(host.planned=={120:"thunder"} and host.game.night and host.game.pet.kind==1,"restore spells and pet")
	click(hud.ENTRY.get_center())
	click(hud.MAP_PLAY.get_center())
	keypress(KEY_F7)
	check(host.trip.snow_stage==0 and host.popup=="" and not p.active(),"no nested puzzle")
	print("PUZZLES visited=9 cleared=",p.cleared()," gold=",p.cleared(true)," campaign_unchanged=",saved==t.snapshot())
	if not capture and DisplayServer.get_name()!="headless": report_frames()

func squad_tour() -> void:
	var hud=host.hud
	var s=host.squads
	var source=host.trip
	var saved:Dictionary=source.snapshot()
	await snap("squads-entry")
	click(hud.SQUAD_BUTTON.get_center())
	check(host.popup=="squads" and s.baseline==s.result,"open from setup")
	if failures>0: return
	keypress(KEY_SPACE)
	keypress(KEY_F3)
	check(host.popup=="squads" and host.phase==0,"modal blocks game commands")
	click(hud.slot_write(0).get_center())
	click(hud.sample_button(1).get_center())
	click(hud.slot_write(1).get_center())
	click(hud.sample_button(2).get_center())
	click(hud.slot_write(2).get_center())
	click(hud.DEPLOY_SQUAD.get_center())
	check(host.popup=="squads" and s.result.is_empty() and source.snapshot()==saved,"locked roles")
	await snap("squads-locked")
	click(hud.POSITIONS.get_center())
	check(s.draft.team==source.team and s.draft.pet==source.pet and s.draft.cells==s.slots[2].cells and not s.result.is_empty(),"positions only")
	click(hud.square(s.draft.cells[0]).get_center())
	click(hud.square(Vector2i(0,2)).get_center())
	check(s.selected==0,"enemy not editable")
	click(hud.square(Vector2i(5,4)).get_center())
	click(hud.square(s.draft.cells[2]).get_center())
	click(hud.square(s.draft.cells[0]).get_center())
	check(s.draft.cells[2]==Vector2i(5,4) and s.selected<0,"move and swap")
	click(hud.PET_CHANGE.get_center())
	click(hud.OWNER_CHANGE.get_center())
	check(s.draft.pet==0 and s.draft.buddy==0,"cycle pet and buddy")
	click(hud.slot_write(0).get_center())
	check(s.pending!="" and s.slots[0]==s.original,"no silent overwrite")
	keypress(KEY_ESCAPE)
	check(s.pending=="" and s.slots[0]==s.original,"cancel overwrite")
	click(hud.slot_write(0).get_center())
	click(hud.CONFIRM_SLOT.get_center())
	check(s.slots[0]==s.draft,"confirm overwrite")
	click(hud.slot_delete(0).get_center())
	click(hud.KEEP_SLOT.get_center())
	check(s.slots[0]==s.draft,"cancel deletion")
	click(hud.slot_delete(0).get_center())
	click(hud.CONFIRM_SLOT.get_center())
	check(s.slots[0].is_empty() and not s.slots[1].is_empty(),"delete only selected")
	click(hud.CURRENT.get_center())
	click(hud.square(s.draft.cells[0]).get_center())
	click(hud.PET_CHANGE.get_center())
	check(s.draft.team[0]==3 and s.result.is_empty() and s.selected<0,"plan unrecruited healer")
	click(hud.square(s.draft.cells[0]).get_center())
	click(hud.PET_CHANGE.get_center())
	check(s.draft==s.original and s.result==s.baseline,"swap guard back")
	click(hud.slot_write(0).get_center())
	click(hud.SEEK.get_center())
	check(s.search!=null,"start search")
	click(hud.SEEK.get_center())
	check(not s.search and s.result==s.baseline,"stop preserves draft")
	keypress(KEY_ESCAPE)
	check(host.popup=="" and source.snapshot()==saved and host.cells==source.cells,"cancel without changes")
	click(hud.MODE.get_center())
	keypress(KEY_F6)
	check(not host.on_trip and host.popup=="","drill unchanged")
	click(hud.MODE.get_center())
	if failures>0: return
	click(hud.TRIAL.get_center())
	click(hud.AGAIN.get_center())
	keypress(KEY_F6)
	click(hud.squad_slot(2).get_center())
	click(hud.square(s.draft.cells[2]).get_center())
	await snap("squads-swap")
	click(hud.PET_CHANGE.get_center())
	check(s.draft.team==[0,3,1] and not s.result.is_empty(),"preview free replacement in trial")
	click(hud.squad_slot(2).get_center())
	click(hud.DEPLOY_SQUAD.get_center())
	check(host.trip.team==[0,3,4] and host.trip.pet==2 and host.game.units[1].role==3,"borrow team in trial")
	click(hud.MODE.get_center())
	click(hud.NORMAL.get_center())
	check(host.trip==source and source.snapshot()==saved,"trial exit restores party")
	click(hud.ENTRY.get_center())
	click(hud.MAP_PLAY.get_center())
	keypress(KEY_F6)
	click(hud.sample_button(0).get_center())
	click(hud.square(s.draft.cells[2]).get_center())
	click(hud.square(Vector2i(3,5)).get_center())
	await snap("squads-snow")
	click(hud.DEPLOY_SQUAD.get_center())
	check(host.trip.snow_stage==0 and host.game.units[0].spec.rune==1 and host.game.units[2].spec.rune==0,"runes after apply")
	click(hud.MODE.get_center())
	check(host.trip==source and source.snapshot()==saved,"snow exit restores party")
	if failures>0: return
	host.planned={120:"thunder"}
	keypress(KEY_F6)
	check(s.baseline.casts==1 and host.planned==s.orders,"automatic orders included")
	click(hud.DEPLOY_SQUAD.get_center())
	check(host.planned=={120:"thunder"},"save preserves auto-casts")
	click(hud.PLAN_SETUP.get_center())
	check(host.planned.is_empty(),"cancel auto-casts")
	source.stage=1
	source.gifts=[6]
	source.night=true
	source.pair(2,2)
	host.enter_mode()
	saved=source.snapshot()
	check(source.valid(saved),"night sample matches campaign save format")
	keypress(KEY_F6)
	click(hud.SEEK.get_center())
	var job=s.search
	if not job:
		check(false,"night search starts")
		return
	category="formation search"
	var deadline:=Time.get_ticks_msec()+20000
	var started:=Time.get_ticks_msec()
	while s.search and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	category=""
	print("SQUADS search elapsed_ms=",Time.get_ticks_msec()-started)
	check(not hud.progress.visible,"counter hidden on completion")
	check(not s.search and s.result.rank>=s.baseline.rank and saved==source.snapshot(),"complete isolated search")
	print("SQUADS night candidates=",job.tested+1," original=",s.baseline.result," tick=",s.baseline.ticks," preview=",s.result.result," tick=",s.result.ticks," hp=",s.result.hp," cells=",s.draft.cells)
	check(s.baseline.result==2 and s.result.result==1 and s.result.friends==2,"formation reverses night defeat")
	motion(Vector2(16,700))
	for frame in 9: await get_tree().process_frame
	await snap("squads")
	click(hud.DEPLOY_SQUAD.get_center())
	check(host.cells==s.draft.cells and host.trip.cells==host.cells and host.popup=="","apply draft")
	for frame in 10: await get_tree().process_frame
	await snap("squads-applied")
	click(hud.MAIN.get_center())
	keypress(KEY_F6)
	check(host.popup=="" and host.phase==1,"block in battle")
	category="squad battle"
	deadline=Time.get_ticks_msec()+30000
	while host.phase!=3 and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	category=""
	check(host.phase==3 and host.game.result==s.result.result and host.game.tick==s.result.ticks,"preview and actual outcome match")
	print("SQUADS real result=",host.game.result," tick=",host.game.tick," survivors=",host.game.count(0))
	await snap("squads-result")
	if not capture and DisplayServer.get_name()!="headless": report_frames()

func style_tour() -> void:
	var hud=host.hud
	var g=host.garden
	var source=host.trip
	var saved:Dictionary=source.snapshot()
	var setup:Dictionary=source.encounter()
	await snap("look-entry")
	click(hud.LOOK_BUTTON.get_center())
	check(host.popup=="style" and g.scene_id==1,"open board styles")
	if failures>0: return
	for scene in [2,3,4,5,1]:
		click(hud.scene_row(scene).get_center())
		check(g.scene_id==scene and g.palette_id==scene and host.appearance.landscape==0,"preview only")
		check(source.snapshot()==saved and not host.game.night and source.encounter()==setup,"no rule changes")
		for frame in 10: await get_tree().process_frame
		if scene==3 or scene==2: await snap("look-menu"+str(scene))
		click(hud.CLEAN_VIEW.get_center())
		check(host.clean and hud.action(hud.MAIN.get_center())=="","clean preview")
		for frame in 4: await get_tree().process_frame
		await snap("look-scene"+str(scene))
		click(Vector2(800,450))
		check(not host.clean and host.popup=="style","return from clean preview")
	click(hud.RANDOMIZE.get_center())
	check(g.scene_id!=1,"shuffle chooses a different scene")
	click(hud.WEATHER.get_center())
	check(not g.style.weather,"disable drifting particles")
	click(hud.swatch_row(2).get_center())
	check(g.palette_id==2 and g.tiles[Vector2i(0,0)].material_override.albedo_color==Color("ac8dba"),"independent tile material")
	keypress(KEY_ESCAPE)
	check(g.scene_id==1 and g.palette_id==1 and g.style.weather and host.popup=="","discard preview")
	keypress(KEY_F3)
	click(hud.scene_row(2).get_center())
	click(hud.APPLY_LOOK.get_center())
	check(g.scene_id==2 and g.lamps.visible and not host.trip.night and not host.game.night and host.appearance.landscape==2,"night look without difficulty")
	for i in 8: await get_tree().process_frame
	await snap("look-night")
	click(hud.NIGHT.get_center())
	check(host.game.night and host.trip.night,"toggle real night")
	keypress(KEY_F3)
	click(hud.scene_row(3).get_center())
	click(hud.swatch_row(2).get_center())
	keypress(KEY_F2)
	for i in 6: await get_tree().process_frame
	check(not g.board_art.visible and g.palette_id==2 and g.scene_id==3 and host.game.night,"mixed style in quality mode")
	await snap("look-mix")
	keypress(KEY_F2)
	click(hud.DEFAULT_LOOK.get_center())
	check(g.scene_id==2 and g.palette_id==2 and g.style.weather,"reset follows real night")
	click(hud.APPLY_LOOK.get_center())
	click(hud.NIGHT.get_center())
	check(g.scene_id==1 and not host.game.night,"automatic daylight")
	click(hud.ENTRY.get_center())
	click(hud.MAP_PLAY.get_center())
	check(g.scene_id==5 and g.snow.visible and g.snow.decor.visible,"auto snow")
	keypress(KEY_F3)
	click(hud.scene_row(4).get_center())
	click(hud.APPLY_LOOK.get_center())
	check(g.scene_id==4 and g.mills.visible and g.snow.runes.is_visible_in_tree() and not g.snow.decor.visible,"snow runes survive theme override")
	drag(0,center(Vector2i(2,3)))
	check(host.game.units[0].spec.rune>=0,"rune effect after reskin")
	click(hud.MODE.get_center())
	check(source==host.trip and saved==source.snapshot() and g.scene_id==4 and not g.snow.visible,"return to campaign")
	click(hud.MODE.get_center())
	keypress(KEY_F3)
	click(hud.scene_row(3).get_center())
	keypress(KEY_F3)
	check(not host.on_trip and host.popup=="" and g.scene_id==4,"cancel in drill")
	click(hud.MODE.get_center())
	for i in 12: await get_tree().process_frame
	await snap("look-farm")
	if capture:
		keypress(KEY_F8)
		for frame in 4: await get_tree().process_frame
		check(not host.taking_photo and FileAccess.file_exists(host.photo_file),"photo written")
		if FileAccess.file_exists(host.photo_file):
			var shot:=Image.load_from_file(host.photo_file)
			check(shot!=null and shot.get_size()==get_window().size,"photo size")
			print("PHOTO ",shot.get_size())
	print("LOOK backgrounds=5 cached landscapes=",g.landscapes.size()," rotors=",g.rotors.size()," rules unchanged=",saved==source.snapshot())
	if failures>0: return
	var baseline:=0
	for scene in [4,3]:
		host.trip=host.Trek.new()
		host.trip.token=0
		host.enter_mode()
		keypress(KEY_F3)
		click(hud.scene_row(scene).get_center())
		click(hud.APPLY_LOOK.get_center())
		keypress(KEY_F4)
		keypress(KEY_ESCAPE)
		click(hud.MAIN.get_center())
		category="scene "+str(scene)
		var deadline:=Time.get_ticks_msec()+30000
		while host.phase!=3 and Time.get_ticks_msec()<deadline:
			await get_tree().process_frame
		category=""
		if baseline==0: baseline=host.game.tick
		check(host.game.result==1 and host.game.tick==baseline and host.phase==3,"identical outcomes")
		print("LOOK scene=",scene," result=",host.game.result," tick=",host.game.tick)
	if not capture and DisplayServer.get_name()!="headless": report_frames()

func replay() -> void:
	var hud=host.hud
	var t=host.trip
	t.stage=1
	t.night=true
	t.pair(2,2)
	host.enter_mode()
	click(hud.MAIN.get_center())
	var deadline:=Time.get_ticks_msec()+40000
	while host.phase!=3 and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	var real=host.game
	var saved:Dictionary=t.snapshot()
	var reward:Dictionary=t.reward.duplicate(true)
	check(host.phase==3 and real.result==2 and real.tick==450,"original night defeat")
	await snap("replay-entry")
	click(hud.REVIEW.get_center())
	check(host.review!=null and host.game!=real,"separate replay board")
	if failures>0: return
	var r=host.review
	check(r.original.result==real.result and r.original.ticks==real.tick,"pre-loss stats retained")
	click(hud.PLAY.get_center())
	check(not r.playing,"pause replay")
	click(hud.NEXT.get_center())
	check(host.game.tick==r.track.marks[0].tick,"next highlight")
	click(hud.PREV.get_center())
	check(host.game.tick==0,"previous highlight")
	click(hud.moment(0).get_center())
	check(host.game.tick==r.track.marks[0].tick,"jump from list")
	scrub(174)
	check(host.game.tick==174 and host.game.impact_at>0 and not r.playing,"scrub to meteor warning")
	keypress(KEY_RIGHT)
	check(host.game.tick==204,"half second step")
	keypress(KEY_LEFT)
	for frame in 4: await get_tree().process_frame
	await snap("replay-night")
	scrub(450)
	check(host.game.result==2 and host.game.count(0)==0,"seek to original defeat")
	click(hud.REPLAN.get_center())
	check(host.game.tick==120 and host.game.casts==1 and r.preview,"reset to first spell")
	check(host.pawns[2].visible and host.spirit.visible,"restore fallen units")
	click(hud.spell(1).get_center())
	check(r.playing and r.track.result==1 and r.track.ticks==418,"winning branch")
	if failures>0: return
	click(hud.RATE.get_center())
	click(hud.RATE.get_center())
	check(r.rate==0,"half speed")
	category="alternate"
	while host.game.tick<138 and Time.get_ticks_msec()<deadline: await get_tree().process_frame
	await snap("replay-thunder")
	click(hud.RATE.get_center())
	while r.playing and Time.get_ticks_msec()<deadline: await get_tree().process_frame
	category=""
	check(host.game.result==1 and not r.playing and host.phase==1,"preview completes without settlement")
	while host.elapsed-host.game.tick/60.0<0.6 and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	check(not host.pawns[5].visible,"last enemy fades out")
	await snap("replay-win")
	print("REPLAY original=",real.result," tick=",real.tick," alternate=",host.game.result," tick=",host.game.tick," orders=",r.track.orders)
	click(hud.PLAY.get_center())
	check(host.game.tick==0 and r.playing,"play again")
	keypress(KEY_SPACE)
	scrub(120)
	keypress(KEY_Q)
	check(r.track.orders=={120:"rain"},"replace thunder with rain")
	click(hud.ORIGINAL.get_center())
	check(not r.preview and r.track.orders.is_empty() and not r.playing,"restore timeline")
	click(hud.RATE.get_center())
	check(r.rate==2,"double speed")
	click(hud.PLAY.get_center())
	category="original"
	while r.playing and Time.get_ticks_msec()<deadline: await get_tree().process_frame
	category=""
	check(host.game.result==2 and host.game.tick==450,"reproduce original")
	keypress(KEY_ESCAPE)
	check(host.game==real and host.phase==3 and host.review==null and saved==t.snapshot() and t.reward==reward,"loss unchanged")
	if failures>0: return
	click(hud.REVIEW.get_center())
	click(hud.FIND.get_center())
	click(hud.FIND.get_center())
	check(not host.review.searching() and host.review.planner==null,"cancel plan search")
	click(hud.FIND.get_center())
	deadline=Time.get_ticks_msec()+12000
	while host.review.searching() and Time.get_ticks_msec()<deadline: await get_tree().process_frame
	check(host.review.preview and host.review.track.result==1 and host.can_bring_plan(),"discover alternative win")
	if failures>0: return
	print("REPLAY searched=",host.review.planner.tested," recommended=",host.review.track.orders," hp=",host.review.track.hp)
	click(hud.PLAY.get_center())
	await snap("replay-search")
	click(hud.ORIGINAL.get_center())
	click(hud.FIND.get_center())
	check(host.review.preview and host.review.playing,"replay best plan")
	click(hud.REPLAN.get_center())
	keypress(KEY_E)
	check(host.can_bring_plan(),"offer automatic retry on loss")
	click(hud.BRING.get_center())
	check(host.review==null and host.phase==0 and t.losses==1 and t.snapshot()==saved and host.planned=={120:"thunder"},"return to retry setup with plan")
	if failures>0: return
	for i in 14: await get_tree().process_frame
	await snap("replay-plan")
	click(hud.MAIN.get_center())
	click(hud.SPEED.get_center())
	deadline=Time.get_ticks_msec()+30000
	while host.game.tick<55 and Time.get_ticks_msec()<deadline: await get_tree().process_frame
	await snap("replay-auto")
	while host.phase!=3 and Time.get_ticks_msec()<deadline: await get_tree().process_frame
	check(host.game.orders=={120:"thunder"} and host.planned.is_empty() and t.attempts==2 and host.game.result==1,"auto execution once, even at 2x")
	print("REPLAY retry at 2x orders=",host.game.orders," tick=",host.game.tick," result=",host.game.result," attempts=",t.attempts)
	if failures>0: return
	# Force a promotion in the real battle. Playback must still use the old level.
	host.trip=host.Trek.new()
	t=host.trip
	t.pair(1,2)
	t.book.affinity[1]=2
	t.book.medals=[7,7,7,0,0,0]
	t.gifts=[7]
	host.enter_mode()
	click(hud.MAIN.get_center())
	click(hud.SPEED.get_center())
	deadline=Time.get_ticks_msec()+30000
	while host.phase!=3 and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
		if host.phase==1 and host.game.tick>=host.game.ready_at and host.game.casts>0 and host.game.order=="":
			keypress(KEY_R if host.game.casts==2 else KEY_E)
	real=host.game
	saved=t.snapshot()
	reward=t.reward.duplicate(true)
	check(real.result==1 and real.orders.size()==2 and t.book.affinity[1]==3,"win with two tactics")
	click(hud.REVIEW.get_center())
	if not host.review:
		check(false,"open winning replay")
		return
	r=host.review
	scrub(real.tick)
	check(host.game.pet.power==18 and host.game.orders==real.orders and host.game.tick==real.tick,"replay before upgrade")
	scrub(120)
	keypress(KEY_R)
	check(r.preview and r.track.orders=={120:"ice"},"drop later commands")
	check(not host.can_bring_plan(),"no retries after a real victory")
	scrub(123)
	check(host.game.units[3].frozen>0,"freeze replay")
	await snap("replay-ice")
	click(hud.EXIT_REVIEW.get_center())
	check(host.game==real and saved==t.snapshot() and reward==t.reward and host.phase==3,"no duplicate reward")
	print("REPLAY reward retained=",saved==t.snapshot()," ability rank up=",t.book.affinity[1]," commands=",real.orders)
	click(hud.MAIN.get_center())
	check(host.popup=="gifts","original win keeps blessings")
	host.trip=host.Trek.new()
	host.enter_mode()
	host.planned={210:"rain"}
	click(hud.PLAN_SETUP.get_center())
	check(host.planned.is_empty(),"cancel before the fight")
	host.planned={210:"rain"}
	click(hud.MAIN.get_center())
	click(hud.PLAN_FIGHT.get_center())
	check(host.planned.is_empty(),"cancel in combat")
	host.planned={210:"rain"}
	host.game.tick=120
	keypress(KEY_E)
	check(host.planned.is_empty() and host.game.order=="thunder","manual cast takes over")
	host.planned={210:"rain"}
	host.enter_mode()
	check(host.planned.is_empty(),"clear plan on mode switch")
	click(hud.ENTRY.get_center())
	click(hud.MAP_PLAY.get_center())
	click(hud.MAIN.get_center())
	click(hud.SPEED.get_center())
	deadline=Time.get_ticks_msec()+30000
	while host.phase!=3 and Time.get_ticks_msec()<deadline: await get_tree().process_frame
	saved=host.stored_trip.snapshot()
	reward=host.trip.reward.duplicate(true)
	click(hud.REVIEW.get_center())
	check(host.review!=null and host.trip.snow_stage==0,"snow review")
	if failures>0: return
	click(hud.REPLAN.get_center())
	keypress(KEY_E)
	scrub(180)
	click(hud.EXIT_REVIEW.get_center())
	check(host.phase==3 and saved==host.stored_trip.snapshot() and host.trip.reward==reward,"snow star reward not duplicated")
	print("REPLAY snow reward unchanged=",host.trip.reward==reward," stars=",host.trip.book.stars())
	host.leave_side_mode()
	click(hud.MODE.get_center())
	click(hud.MAIN.get_center())
	click(hud.SPEED.get_center())
	deadline=Time.get_ticks_msec()+30000
	while host.phase!=3 and Time.get_ticks_msec()<deadline: await get_tree().process_frame
	click(hud.REVIEW.get_center())
	check(host.review!=null and not host.on_trip,"drill replay")
	if failures>0: return
	scrub(180)
	keypress(KEY_E)
	check(not host.review.preview and hud.action(hud.FIND.get_center())=="","drill playback only")
	keypress(KEY_ESCAPE)
	check(host.phase==3 and saved==host.trip.snapshot(),"drill restoration")
	if not capture and DisplayServer.get_name()!="headless": report_frames()

func spirits() -> void:
	var hud=host.hud
	await snap("spirit-entry")
	click(hud.DEN.get_center())
	check(host.popup=="companions","open spirit garden")
	category="gallery"
	for i in 18: await get_tree().process_frame
	category=""
	await snap("spirits")
	click(hud.pet_card(2).get_center())
	click(hud.bond_card(1).get_center())
	click(hud.DEN_CLOSE.get_center())
	check(host.trip.pet==-1 and host.trip.buddy==2 and host.popup=="","cancel pairing")
	for id in 3:
		host.trip=host.Trek.new()
		host.trip.token=0
		host.enter_mode()
		click(hud.DEN.get_center())
		click(hud.pet_card(id).get_center())
		click(hud.bond_card(0).get_center())
		click(hud.DEN_SEND.get_center())
		check(host.spirit.visible and host.game.pet.kind==id and host.game.pet.slot==0,"bring spirit")
		if failures>0: return
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_RIGHT
		e.pressed=true
		e.position=center(host.cells[2])-Vector2(0,31)
		host._input(e)
		check(host.trip.buddy==2 and host.game.pet.slot==2,"right click changes partner")
		drag(2,center(Vector2i(2,4)))
		drag(1,center(Vector2i(3,3)))
		motion(center(host.cells[2])-Vector2(0,35))
		for i in 20: await get_tree().process_frame
		await snap("spirit-board"+str(id))
		click(hud.MAIN.get_center())
		category="spirit "+str(id)
		var deadline:=Time.get_ticks_msec()+38000
		var shown:=false
		var blocked:=false
		while host.phase!=3 and Time.get_ticks_msec()<deadline:
			await get_tree().process_frame
			if id==1 and not blocked:
				for effect in host.support_effects:
					if effect.type=="absorb" and effect.value>0: blocked=true
			if host.game.pet.uses>0 and not shown:
				shown=true
				for frame in 8: await get_tree().process_frame
				await snap("spirit-cast"+str(id))
		category=""
		if id==1: check(blocked,"shield feedback shows absorbed damage")
		var pet=host.game.pet
		print("SPIRIT id=",id," ticks=",host.game.tick," casts=",pet.uses," effective=",pet.value," affinity=",host.trip.book.affinity)
		check(host.phase==3 and shown and pet.value>0 and host.trip.book.affinity[id]==1,"battle and reward "+str(id))
		await snap("spirit-result"+str(id))
		if failures>0: return
	host.trip=host.Trek.new()
	host.trip.pair(1,1)
	host.trip.book.affinity=[8,8,8]
	host.enter_mode()
	click(hud.DEN.get_center())
	for frame in 12: await get_tree().process_frame
	check(host.spirit.tier==2 and host.game.pet.power==30,"highest rank model and skill")
	await snap("spirit-max")
	click(hud.DEN_CLOSE.get_center())
	click(hud.ENTRY.get_center())
	click(hud.MAP_PLAY.get_center())
	check(host.trip.snow_stage==0 and host.game.pet.kind==1,"enter snow with whale")
	mouse(center(host.cells[1])-Vector2(0,28),true)
	motion(center(Vector2i(2,3)))
	for frame in 10: await get_tree().process_frame
	await snap("spirit-rune")
	mouse(center(Vector2i(2,3)),false)
	click(hud.DEN.get_center())
	click(hud.pet_card(2).get_center())
	click(hud.DEN_SEND.get_center())
	check(host.game.pet.kind==2 and host.game.pet.power==28,"temporary snow choice")
	click(hud.MODE.get_center())
	check(host.game.pet.kind==1 and host.trip.cells==host.Trek.START,"restore after snow")
	click(hud.TRIAL.get_center())
	click(hud.AGAIN.get_center())
	click(hud.DEN.get_center())
	click(hud.DEN_REST.get_center())
	check(host.trip.trial_wave==1 and host.game.pet.kind==-1,"temporary trial choice")
	click(hud.MODE.get_center())
	click(hud.NORMAL.get_center())
	check(host.game.pet.kind==1 and host.trip.trial_wave==0,"restore after trial")
	click(hud.MODE.get_center())
	check(not host.on_trip and not host.spirit.visible and host.game.pet.kind<0,"drill without spirits")
	click(hud.MODE.get_center())
	check(host.spirit.visible and host.game.pet.kind==1,"restore party")
	click(hud.DEN.get_center())
	click(hud.DEN_REST.get_center())
	check(host.game.pet.kind==-1 and not host.spirit.visible and host.popup=="","rest spirit")
	if not capture and DisplayServer.get_name()!="headless": report_frames()

func snow() -> void:
	var hud=host.hud
	var source=host.trip
	var saved:Dictionary=source.snapshot()
	await snap("winter-entry")
	click(hud.ENTRY.get_center())
	check(host.popup=="snow_map" and host.snow_pick==0,"open chapter")
	await snap("snow-map")
	click(hud.PINS[5])
	click(hud.MAP_PLAY.get_center())
	check(host.popup=="snow_map" and host.snow_pick==5 and source==host.trip,"locked stage")
	click(hud.PINS[0])
	for i in 6:
		click(hud.MAP_PLAY.get_center())
		check(host.popup=="" and host.trip.snow_stage==i and host.garden.snow.visible,"enter snow")
		if failures>0: return
		if i==2 or i==3:
			click(hud.row(3 if i==2 else 2).get_center())
			click(hud.SWAP.get_center())
			click(hud.slot(1).get_center())
			check(host.trip.team[1]==(3 if i==2 else 2),"snow swap")
		# Temporarily park the team on three free squares to allow arbitrary swaps.
		var target:Array=host.trip.wave_data().tiles.keys()
		if target.size()==2: target.append(Vector2i(5,3))
		var spare:=[]
		for y in range(3,6):
			for x in 6:
				var p:=Vector2i(x,y)
				if p not in target and p not in host.cells: spare.append(p)
		if i==0:
			for frame in 12: await get_tree().process_frame
			await snap("snow-board")
			# Play without runes first, then retry directly without reloading the map.
			click(hud.MAIN.get_center())
			click(hud.SPEED.get_center())
			var retry_deadline:=Time.get_ticks_msec()+38000
			while host.phase!=3 and Time.get_ticks_msec()<retry_deadline:
				await get_tree().process_frame
			check(host.phase==3 and source.book.stars()<3,"first try misses rune star")
			print("SNOW first try stars=",source.book.stars())
			click(hud.MAIN.get_center())
			if host.popup=="snow_map": click(hud.MAP_CLOSE.get_center())
			check(host.phase==0 and host.trip.snow_stage==0 and host.garden.snow.runes.visible,"direct retry")
		for j in 3: drag(j,center(spare[j]))
		for j in 3: drag(j,center(target[j]))
		check(host.cells==target and host.trip.cells==target,"rune placement")
		check(host.game.units[0].spec.rune>=0 and host.game.units[1].spec.rune>=0,"bonuses before battle")
		check(host.game.ice==(i>=3),"unlock at 9 stars")
		for frame in 13: await get_tree().process_frame
		if i==5: await snap("snow-stag")
		click(hud.MAIN.get_center())
		check(host.phase==1 and host.trip.reward.is_empty() and not host.garden.snow.runes.visible,"start fresh snow battle")
		click(hud.SPEED.get_center())
		var deadline:=Time.get_ticks_msec()+38000
		while host.phase!=3 and Time.get_ticks_msec()<deadline:
			await get_tree().process_frame
			if host.phase==1 and host.game.tick>=120 and host.game.casts==1 and host.game.order=="" and i!=3:
				click((hud.ICE if i==4 else hud.THUNDER).get_center())
				if i==4:
					for frame in 6: await get_tree().process_frame
					check(host.game.units[3].frozen>0 and host.game.casts==0,"ice consumed")
					await snap("snow-ice")
		if i==2 or i==5: await snap("snow-complete"+str(i))
		check(host.phase==3 and host.game.result==1 and source.book.medals[i]==7,"three stars stage "+str(i+1))
		check(host.new_outfits==([4] if i==0 else []),"frost wings at three stars only")
		print("SNOW level=",i+1," ticks=",host.game.tick," mask=",source.book.medals[i]," total=",source.book.stars()," dust=",source.book.dust)
		if failures>0: return
		click(hud.MAIN.get_center())
		check(host.popup=="snow_map" and host.snow_pick==mini(5,i+1),"new stage available")
	await snap("snow-full")
	click(hud.MAP_CLOSE.get_center())
	click(hud.MODE.get_center())
	saved.book.medals=[7,7,7,7,7,7]
	saved.book.dust+=18
	check(source.snapshot()==saved and host.trip==source and not host.garden.snow.visible,"rejoin campaign")
	check(host.game.ice and not host.garden.nocturnal,"new spell active in campaign")
	keypress(KEY_F5)
	click(hud.outfit_card(4).get_center())
	check(host.wardrobe.draft[0]==4,"snow milestone in campaign")
	keypress(KEY_ESCAPE)
	click(hud.ENTRY.get_center())
	click(hud.PINS[0])
	click(hud.MAP_PLAY.get_center())
	check(host.trip.snow_stage==0 and host.garden.snow.visible,"replay")

func trial() -> void:
	var hud=host.hud
	var source=host.trip
	var saved:Dictionary=source.snapshot()
	click(hud.TRIAL.get_center())
	check(host.popup=="trial_help" and host.trip.trial_wave==1,"enter trial")
	await snap("trial-help")
	click(hud.AGAIN.get_center())
	click(hud.row(3).get_center())
	check(hud.action(hud.BUY.get_center())=="","trial shop disabled")
	click(hud.SWAP.get_center())
	click(hud.slot(1).get_center())
	check(host.trip.team[1]==3 and host.trip.levels==[2,2,2,2,2],"free trial swap")
	drag(1,center(Vector2i(4,5)))
	check(source.snapshot()==saved,"separate formation")
	click(hud.row(2).get_center())
	click(hud.SWAP.get_center())
	click(hud.slot(1).get_center())
	click(hud.RESET.get_center())
	click(hud.JOURNAL.get_center())
	check(host.popup=="trial_help","trial journal")
	click(hud.CLOSE.get_center())
	check(hud.action(hud.NIGHT.get_center())=="" and hud.action(hud.FORGE.get_center())=="","trial rules locked")
	for frame in 12: await get_tree().process_frame
	await snap("trial")
	click(hud.MAIN.get_center())
	click(hud.SPEED.get_center())
	var deadline:=Time.get_ticks_msec()+38000
	while host.phase!=3 and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
		if host.game.tick>=120 and host.game.casts>0: host.command("thunder")
	check(host.phase==3 and host.game.result==1 and source.book.best==1,"record wave 1")
	await snap("trial-win")
	if failures>0: return
	click(hud.MAIN.get_center())
	check(host.trip.trial_wave==2 and host.phase==0,"wave 2")
	click(hud.MODE.get_center())
	check(host.popup=="leave_trial","exit confirmation")
	click(hud.HARD.get_center())
	check(host.trip.trial_wave==2 and host.popup=="","cancel exit")
	if DisplayServer.get_name()=="headless":
		for wave in [2,3]:
			click(hud.MAIN.get_center())
			click(hud.SPEED.get_center())
			deadline=Time.get_ticks_msec()+38000
			while host.phase!=3 and Time.get_ticks_msec()<deadline:
				await get_tree().process_frame
				if host.game.tick>=120 and host.game.casts>0: host.command("thunder")
			check(host.phase==3 and host.game.result==1 and source.book.best==wave,"trial record "+str(wave))
			check(host.new_outfits==([5] if wave==3 else []),"honey at wave three")
			if failures>0: return
			click(hud.MAIN.get_center())
		keypress(KEY_F5)
		click(hud.outfit_card(5).get_center())
		check(host.wardrobe.draft[0]==5,"trial unlock usable next wave")
		keypress(KEY_ESCAPE)
	click(hud.MODE.get_center())
	click(hud.NORMAL.get_center())
	saved.book.dust+=source.book.best
	saved.book.best=source.book.best
	check(host.trip==source and source.snapshot()==saved and host.cells==source.cells,"return to original campaign")
	print("TRIAL cleared=",source.book.best," dust=",source.book.dust," restored=",host.trip==source)
	# Jump to an overwhelming night boss to exercise automatic defeat and return.
	click(hud.TRIAL.get_center())
	click(hud.AGAIN.get_center())
	for i in 19: host.trip.next_wave()
	host.arrange(host.cells)
	check(host.garden.nocturnal and host.pawns[3].role==R.KING,"combined night boss")
	for frame in 12: await get_tree().process_frame
	await snap("trial-boss")
	click(hud.MAIN.get_center())
	click(hud.SPEED.get_center())
	deadline=Time.get_ticks_msec()+38000
	while host.phase!=3 and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	check(host.phase==3 and host.game.result==2,"defeat in trial")
	click(hud.MAIN.get_center())
	check(host.trip==source and source.snapshot()==saved and not host.garden.nocturnal,"defeat restores original campaign")
	host.trip=host.Trek.new()
	host.trip.token=0
	host.enter_mode()

func workshop() -> void:
	var hud=host.hud
	var book=host.trip.book
	click(hud.FORGE.get_center())
	check(host.popup=="workshop" and host.model.figure.role==0,"open 3D preview")
	for frame in 15: await get_tree().process_frame
	await snap("workshop")
	click(hud.relic(5).get_center())
	click(hud.EQUIP.get_center())
	check(book.dust==6 and book.owned.is_empty(),"locked recipe")
	click(hud.relic(1).get_center())
	click(hud.EQUIP.get_center())
	check(book.slots[0]==1 and book.dust==1,"craft and equip")
	click(hud.profile(4).get_center())
	click(hud.relic(1).get_center())
	click(hud.EQUIP.get_center())
	check(book.slots[4]==1 and book.slots[0]==-1 and book.dust==1,"transfer gear")
	var p:Vector2=hud.MODEL.get_center()
	mouse(p,true)
	var turn:=InputEventMouseMotion.new()
	turn.position=p+Vector2(44,0)
	turn.relative=Vector2(44,0)
	host._input(turn)
	mouse(turn.position,false)
	check(host.model.angle>0.30,"rotate hero")
	for frame in 10: await get_tree().process_frame
	await snap("profile")
	click(hud.profile(1).get_center())
	click(hud.relic(1).get_center())
	click(hud.EQUIP.get_center())
	click(hud.RETURN.get_center())
	check(host.pawns[2].charm_id==1 and host.game.units[2].spec.period==50,"gear on board")
	click(hud.NIGHT.get_center())
	check(host.game.night and host.garden.nocturnal,"night ready")
	var fast:bool=host.fast
	for mode in [not fast,fast]:
		click(hud.QUALITY.get_center())
		check(host.fast==mode and host.garden.board_art.visible==mode,"change board renderer")
		for frame in 4: await get_tree().process_frame
		if not mode: await snap("night-quality")
	for frame in 14: await get_tree().process_frame
	await snap("night")
	click(hud.MAIN.get_center())
	var meteor:=false
	while host.phase!=3 and host.game.tick<=3600:
		await get_tree().process_frame
		if not meteor and host.game.tick>=175:
			meteor=true
			check(host.game.impact_at==210,"forecast")
			await snap("forecast")
		if host.game.tick>=218 and host.game.casts>0:
			host.command("thunder")
	check(meteor,"night event")
	if host.game.result==1:
		check(book.dust==4 and book.xp[0]==2 and book.night_wins==1,"night bonus")
		check(host.new_outfits==[3],"night outfit")
	else:
		check(book.dust==1 and book.xp[0]==0,"loss without reward")
	print("NIGHT result=",host.game.result," stars=",book.dust)
	await snap("night-end")
	host.trip.restart(false)
	host.enter_mode()
	check(host.trip.book.slots[1]==1 and not host.game.night,"kept gear in new run")
	host.trip=host.Trek.new()
	host.trip.token=0
	host.enter_mode()

func tour() -> void:
	var t=host.trip
	var hud=host.hud
	check(host.on_trip and t.coins==6,"expedition opens")
	await snap("adventure")
	click(hud.BONDS.get_center())
	check(host.popup=="bonds" and t.bonds(t.team).size()==2,"show bonds")
	await snap("bonds")
	click(hud.CLOSE.get_center())
	click(hud.row(3).get_center())
	check(host.popup=="camp" and host.selected==3,"open camp")
	await snap("camp")
	click(hud.BUY.get_center())
	check(t.coins==2 and t.levels[3]==1,"buy healer")
	click(hud.BUY.get_center())
	check(t.coins==2 and t.levels[3]==1,"no overspend")
	click(hud.SWAP.get_center())
	click(hud.slot(1).get_center())
	check(t.team[1]==3 and host.pawns[1].role==3,"bench swap")
	await snap("healer")
	drag(1,center(Vector2i(3,5)))
	click(hud.MODE.get_center())
	check(not host.on_trip and host.pawns[1].role==0,"practice")
	click(hud.MODE.get_center())
	check(host.on_trip and host.pawns[1].role==3 and host.cells[1]==Vector2i(3,5),"resume trip")
	click(hud.JOURNAL.get_center())
	await snap("journal")
	click(hud.RESTART.get_center())
	click(hud.HARD.get_center())
	check(host.popup=="restart" and not t.hard,"hard mode locked")
	click(hud.NORMAL.get_center())
	t.token=0
	check(t.coins==6 and t.levels[3]==0 and host.popup=="","new expedition")
	if OS.get_cmdline_user_args().has("--peek"):
		save_and_quit()
		return
	var rounds:=0
	while not t.completed and rounds<14:
		var prev:int=t.stage
		for i in 4:
			var low=min(t.levels[0],t.levels[1],t.levels[2])
			for h in [1,0,2]:
				if t.levels[h]==low and t.levels[h]<4 and t.coins>=host.Trek.PRICE[low]:
					click(hud.row(h).get_center())
					click(hud.BUY.get_center())
					click(hud.CLOSE.get_center())
					check(t.levels[h]==low+1,"train")
					break
		if prev==5:
			for frame in 9: await get_tree().process_frame
			await snap("boss")
		click(hud.MAIN.get_center())
		check(host.phase==1,"begin round")
		if host.phase!=1: break
		click(hud.PAUSE.get_center())
		var before:int=host.game.tick
		await get_tree().physics_frame
		check(host.paused and host.game.tick==before,"pause")
		click(hud.PAUSE.get_center())
		click(hud.SPEED.get_center())
		check(host.speed==2 and not host.paused,"resume at double speed")
		var deadline := Time.get_ticks_msec()+38000
		var initial_casts:int=host.game.casts
		while host.phase!=3 and Time.get_ticks_msec()<deadline:
			await get_tree().process_frame
			if host.phase==1 and host.game.casts>0 and host.game.order.is_empty() and host.game.tick>=host.game.ready_at:
				click(hud.THUNDER.get_center())
				check(host.game.order=="thunder","order queued")
				if rounds==0 and capture:
					for frame in 2: await get_tree().process_frame
					await snap("lightning")
		var cast_count:int=initial_casts-host.game.casts
		check(cast_count>0 and cast_count<=initial_casts and host.phase==3,"thunder and finish")
		rounds+=1
		var win:bool=host.game.result==1
		print("STAGE ",prev+1," win=",win," casts=",cast_count," ticks=",host.game.tick," levels=",t.levels)
		check(host.new_outfits==([7] if win and prev==5 else []),"crown only for campaign completion")
		if rounds==1: await snap("summary")
		click(hud.MAIN.get_center())
		if win and prev<5:
			check(host.popup=="gifts" and t.offers.size()==3,"rewards")
			if rounds==1: await snap("blessings")
			click(hud.card(0).get_center())
			check(t.stage==prev+1 and host.popup=="","advance")
		elif not win:
			check(host.popup=="" and t.stage==prev and t.losses>0,"retry")
	check(t.completed and t.clears==1 and host.popup=="victory","campaign finished")
	if t.completed:
		await snap("victory")
		click(hud.WIN_SNOW.get_center())
		check(host.popup=="snow_map","map via victory")
		click(hud.MAP_CLOSE.get_center())
		check(host.popup=="victory","cancel map after victory")
		click(hud.WIN_SNOW.get_center())
		click(hud.MAP_PLAY.get_center())
		check(host.trip.snow_stage==0,"snow after victory")
		click(hud.MODE.get_center())
		check(host.trip==t and host.popup=="victory","victory preserved")
		click(hud.AGAIN.get_center())
		click(hud.HARD.get_center())
		check(t.hard and t.clears==1 and not t.completed and t.stage==0,"new challenge")
	save_and_quit()

