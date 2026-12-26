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
	click(hud.MODE.get_center())
	click(hud.NORMAL.get_center())
	saved.book.dust+=1
	saved.book.best=1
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

