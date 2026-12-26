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
	for tag in times:
		var t: Array = times[tag]
		t.sort()
		print("FRAMES ",tag," count=",t.size()," avg_fps=%.2f p95_ms=%.2f p99_ms=%.2f max_ms=%.2f"%[1000*t.size()/t.reduce(func(a,b):return a+b,0.0),t[int(t.size()*0.95)],t[int(t.size()*0.99)],t.back()])
	save_captures()
	print("VERIFY failures=",failures)
	get_tree().quit(failures)

func save_and_quit() -> void:
	save_captures()
	print("TOUR failures=",failures)
	get_tree().quit(int(failures>0))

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
		var cast_count:=0
		while host.phase!=3 and Time.get_ticks_msec()<deadline:
			await get_tree().process_frame
			if host.phase==1 and host.game.casts>0 and host.game.tick>=host.game.ready_at:
				click(hud.THUNDER.get_center())
				cast_count+=1
				if rounds==0 and capture:
					for frame in 2: await get_tree().process_frame
					await snap("lightning")
		check(cast_count>0 and host.phase==3,"thunder and finish")
		rounds+=1
		var win:bool=host.game.result==1
		print("STAGE ",prev+1," win=",win," casts=",cast_count," ticks=",host.game.tick," levels=",t.levels)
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
		click(hud.AGAIN.get_center())
		click(hud.HARD.get_center())
		check(t.hard and t.clears==1 and not t.completed and t.stage==0,"new challenge")
	save_and_quit()

