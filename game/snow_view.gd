extends "res://workshop_view.gd"
const Snow=preload("res://snow.gd")
const ENTRY:=Rect2(349,29,214,64)
const MAP_CLOSE:=Rect2(1280,107,119,47)
const MAP_PLAY:=Rect2(1031,595,334,62)
const PINS:=[Vector2(295,539),Vector2(450,409),Vector2(618,541),Vector2(818,473),Vector2(857,282),Vector2(621,277)]

func action(p:Vector2) -> String:
	if host.popup=="snow_map":
		if MAP_CLOSE.has_point(p): return "back"
		for i in PINS.size():
			if p.distance_to(PINS[i])<53: return "snow_pick"+str(i)
		if MAP_PLAY.has_point(p) and Snow.available(host.trip.book.medals,host.snow_pick): return "snow_enter"
		return ""
	if host.popup=="" and host.phase==0 and host.on_trip and not host.trip.side_mode() and ENTRY.has_point(p):
		return "snow_map"
	return super.action(p)

func _flake(p:Vector2,r:float,c:Color,spin:=0.0) -> void:
	for i in 6:
		var v:=Vector2.UP.rotated(spin+i*PI/3)
		draw_line(p,p+v*r,c,2.4,true)
		for s in [-1,1]:
			draw_line(p+v*r*0.54,p+(v*0.8+v.orthogonal()*0.22*s)*r,c,1.9,true)

func _goals(stage:int,mask:int,p:Vector2,space:float,size:int) -> void:
	var names:=["赢得战斗","全员存活",Snow.STAGES[stage].goal]
	for i in 3:
		var at:=p+Vector2(0,i*space)
		var completed:bool=(mask&(1<<i))!=0
		_star(at,14 if space>36 else 11,GOLD if completed else Color("56758c"),5)
		_txt(names[i],at+Vector2(117 if space>36 else 103,0),size,GOLD if completed else PAPER,false)

func _presets() -> void:
	super._presets()
	var trip=host.trip
	if not host.on_trip or trip.trial_wave>0: return
	if trip.snow_stage<0:
		var hot:=ENTRY.has_point(host.pointer)
		_panel(Rect2(ENTRY.position+Vector2(0,5),ENTRY.size),DEEP,20)
		_panel(ENTRY,Color("427eaa") if hot else Color("294e80"),20,GOLD if hot else SKY,2)
		_flake(Vector2(383,61),19,Color("a8faff"),host.clock*0.16)
		_txt("雪铃山径",Vector2(472,49),22,PAPER)
		_txt("雪星  %d / 18"%trip.book.stars(),Vector2(472,76),16,GOLD)
		return
	var stage:int=trip.snow_stage
	var tiles:Dictionary=Snow.STAGES[stage].tiles
	_frame(SIDE_BADGE)
	_flake(Vector2(1340,154),16,SKY)
	_txt("冰封已解锁" if host.game.ice else "9 星解锁冰封",Vector2(1454,154),21,SKY)
	_frame(Rect2(1305,641,262,144))
	_txt("关卡目标",Vector2(1436,665),19,TEAL)
	_goals(stage,trip.book.medals[stage],Vector2(1345,700),30,18)
	var types:Array=tiles.values()
	types.sort()
	var width:=types.size()*211
	_panel(Rect2(800-width*0.5,748,width,43),Color("102842f5"),16,SKY,1)
	for i in types.size():
		var rune:int=types[i]
		_txt(Snow.LABELS[rune]+"   "+Snow.BUFFS[rune],Vector2(800-width*0.5+105+i*211,770),18,Snow.COLORS[rune].lightened(0.23))
	for cell:Vector2i in tiles:
		var pos:=Garden.spot(cell,0.051)
		var frame:=PackedVector2Array()
		for delta in [Vector3(-1,0,-1),Vector3(1,0,-1),Vector3(1,0,1),Vector3(-1,0,1),Vector3(-1,0,-1)]:
			frame.append(host.garden.camera.unproject_position(pos+delta*0.451))
		var kind:int=tiles[cell]
		var color:Color=Snow.COLORS[kind]
		var standing:int=host.cells.find(cell)
		var filled:bool=standing>=0 and standing!=host.held
		var selected:bool=host.held>=0 and host.preview_cell==cell
		if not filled and not selected:
			draw_polyline(frame,Color(color,0.90),2.5,true)
			var p:Vector2=host.garden.camera.unproject_position(pos)
			var pulse:float=1.0+0.08*sin(host.clock*4)
			draw_circle(p,25*pulse,Color("13314ce5"))
			if kind==Snow.SHIELD: _shield(p,color,1.15*pulse)
			elif kind==Snow.SUN: _swords(p,color,1.05*pulse)
			else: _star(p,21*pulse,color,4)
		if selected and not filled:
			_txt(Snow.LABELS[kind]+"  "+Snow.BUFFS[kind],Vector2(800,128),22,color.lightened(0.28),true,6)

func _report() -> void:
	super._report()
	var index:int=host.trip.snow_stage
	if index<0 or host.phase!=1: return
	var label:String=Snow.STAGES[index].goal
	var value:="已满足"
	var left:=Snow.time_limit(index)
	if left>0:
		var ticks:int=left-host.game.tick
		value="剩余 %.1f 秒"%(ceilf(ticks/6.0)*0.1) if ticks>0 else "已超时"
	else:
		var mask:=Snow.score(index,host.trip.team,host.cells,host.game.count(0),host.game.tick,host.game.casts==1)
		if (mask&4)==0: value="未满足"
	var color:=RED if value in ["未满足","已超时"] else TEAL
	_frame(Rect2(34,620,262,103),22)
	_star(Vector2(74,654),12,GOLD,5)
	_txt(label,Vector2(179,654),18)
	_txt(value,Vector2(165,692),22,color)

func _snowfall() -> void:
	if host.garden.scene_id==Garden.Style.WINTER and host.garden.style.weather:
		for i in 88:
			var p:=Vector2(fposmod(i*203.24+host.elapsed*11+sin(host.elapsed*1.2+i)*18,1600),fposmod(i*151.88+host.elapsed*(27+i%4*9),905))
			draw_circle(p,1.2+0.51*(i%4),Color(0.95,0.99,1,0.64))

func _pawn_bars() -> void:
	_snowfall()
	super._pawn_bars()

func _effects() -> void:
	super._effects()
	for e in host.support_effects:
		if e.type!="ice": continue
		var t:float=host.elapsed-e.time
		if t>=0.62: continue
		var p:Vector2=host.garden.camera.unproject_position(e.world)
		var a:=clampf(1-t/0.62,0,1)
		draw_arc(p,25+105*t,0,TAU,40,Color(SKY,a),6*a,true)
		_flake(p,20+80*t,Color("eeffff",a),t*1.5)

func _outcome() -> void:
	super._outcome()
	if host.trip.snow_stage<0: return
	var reward:Dictionary=host.trip.reward
	_frame(Rect2(578,523,444,148),25)
	_goals(host.trip.snow_stage,reward.mask,Vector2(686,555),42,20)
	if reward.unlock: _txt("新战术  ·  R 冰封敌方全队 1.8 秒",Vector2(800,711),24,SKY,true,6)
	elif host.trip.snow_stage==5 and host.game.result==1:
		_txt("雪铃山径通关    ·    雪星 %d / 18"%host.trip.book.stars(),Vector2(800,711),24,GOLD,true,6)

func _mountain(p:Vector2,w:float,h:float,hue:Color) -> void:
	_poly(p,[Vector2(-w,h),Vector2.ZERO,Vector2(w,h)],hue)
	_poly(p,[Vector2(0,h),Vector2.ZERO,Vector2(w,h)],hue.darkened(0.21))
	_poly(p,[Vector2(-w*0.33,h*0.33),Vector2.ZERO,Vector2(w*0.34,h*0.34),Vector2(w*0.13,h*0.23),Vector2(0,h*0.38),Vector2(-w*0.17,h*0.21)],Color("d8f6ff"))

func _map_art() -> void:
	_panel(Rect2(196,185,780,504),Color("183552"),26)
	for i in 55:
		var p:=Vector2(221+fmod(i*103.7,730),209+fmod(i*47.29,245))
		_star(p,2.6+sin(host.clock*1.6+i),Color("a5dbfc"))
	draw_circle(Vector2(312,278),66,Color("c0f8ff12"))
	draw_circle(Vector2(312,278),49,Color("fff0c9"))
	draw_circle(Vector2(333,256),43,Color("183552"))
	_mountain(Vector2(352,366),155,301,Color("496994"))
	_mountain(Vector2(528,293),200,374,Color("4c76ab"))
	_mountain(Vector2(762,320),212,347,Color("385e91"))
	_poly(Vector2.ZERO,[Vector2(198,539),Vector2(322,442),Vector2(592,476),Vector2(764,399),Vector2(974,433),Vector2(974,660),Vector2(198,660)],Color("629bc0"))
	_panel(Rect2(197,579,778,110),Color("6fa9cd"),24)
	for i in 56:
		var p:=Vector2(222+fposmod(sin(i*27.416)*720,720),477+fposmod(cos(i*6.71)*175,175))
		if p.distance_to(Vector2(422,614))<52: continue
		var h:=float(15+(i*13)%25)
		for j in 2:
			var base:=p-Vector2(0,h*0.47*j)
			_poly(base,[Vector2(-h*0.49,0),Vector2(0,-h),Vector2(h*0.49,0)],Color("265673"))
			_poly(base,[Vector2(-h*0.45,-h*0.2),Vector2(0,-h*1.07),Vector2(h*0.45,-h*0.2)],Color("b4e6f7"))
	# A lantern-lit cabin beside the first bend in the path.
	var hut:=Vector2(421,617)
	draw_circle(hut,51,Color("ffe9b727"))
	_panel(Rect2(392,601,58,36),Color("783e3a"),4)
	_panel(Rect2(433,575,9,30),Color("512d39"),2)
	_poly(hut,[Vector2(-42,-13),Vector2(0,-46),Vector2(42,-13)],Color("532e47"))
	draw_polyline(PackedVector2Array([hut+Vector2(-43,-17),hut+Vector2(0,-49),hut+Vector2(43,-17)]),Color("ebfaff"),7,true)
	for x in [-16,16]:
		_panel(Rect2(415+x,611,12,14),Color("ffdb79"),2)
		draw_line(Vector2(421+x,610),Vector2(421+x,626),Color("a75839"),2)
	_panel(Rect2(414,612,14,25),Color("4d3040"),3)
	for i in 4:
		var t:=fmod(host.clock*0.3+i*0.25,1.0)
		draw_circle(Vector2(437+20*t,573-t*37),4+7*t,Color(0.82,0.96,1,0.55*(1-t)))
	for i in range(1,PINS.size()):
		var a:Vector2=PINS[i-1]
		var b:Vector2=PINS[i]
		draw_line(a,b,Color("26476f"),9,true)
		draw_dashed_line(a,b,GOLD if host.trip.book.medals[i-1]!=0 else Color("a4c5db"),4,9,true,true)
	for i in PINS.size():
		var at:Vector2=PINS[i]
		var opened:=Snow.available(host.trip.book.medals,i)
		var chosen:bool=i==host.snow_pick
		var color:=GOLD if chosen else (TEAL if opened else SAGE)
		if chosen or at.distance_to(host.pointer)<53: draw_circle(at,46+sin(host.clock*4)*2,Color(color,0.32))
		draw_circle(at,37,DEEP)
		draw_circle(at,33,color)
		draw_circle(at,29,Color("2e5382") if opened else Color("344960"))
		if opened: _txt(str(i+1),at,28,color)
		else:
			draw_arc(at-Vector2(0,4),8,PI,TAU,14,SAGE,4,true)
			_panel(Rect2(at-Vector2(12,5),Vector2(24,18)),SAGE,5)
			draw_circle(at+Vector2(0,3),3,DEEP)
		for j in 3:
			_star(at+Vector2(-22+j*22,-40+abs(j-1)*5),11,DEEP,5)
			_star(at+Vector2(-22+j*22,-40+abs(j-1)*5),8,GOLD if host.trip.book.medals[i]&(1<<j) else Color("547a99"),5)
		_txt(Snow.STAGES[i].name,at+Vector2(0,56),19,GOLD if chosen else PAPER,true,5)

func _map() -> void:
	var book=host.trip.book
	var i:int=host.snow_pick
	var wave:Dictionary=Snow.STAGES[i]
	var opened:=Snow.available(book.medals,i)
	_frame(Rect2(160,73,1280,752),38)
	_flake(Vector2(217,131),23,SKY,host.clock*0.16)
	_txt("雪铃山径",Vector2(350,129),36,GOLD)
	_txt("五名伙伴自由搭配   ·   固定 2 级   ·   沿用熟练度与装备",Vector2(792,131),19,SAGE,false)
	_button(MAP_CLOSE,"返回")
	_map_art()
	_panel(Rect2(993,185,408,504),DEEP,26)
	_txt("第 %d 关   ·   %s"%[i+1,wave.name],Vector2(1197,227),27,GOLD)
	for j in 3:
		var role:int=wave.foes[j]
		var p:=Vector2(1087+110*j,303)
		_portrait(p,role,1.16)
		_txt(R.CLASSES[role].name,p+Vector2(0,47),18)
	draw_line(Vector2(1031,386),Vector2(1363,386),Color("375b74"),2)
	_txt("获胜时结算，可分次摘星",Vector2(1197,417),19,SKY)
	_goals(i,book.medals[i],Vector2(1078,465),44,21)
	_button(MAP_PLAY,("前往布阵" if book.medals[i]==0 else "再次挑战") if opened else "先通过上一关",true,opened,22)
	_star(Vector2(222,745),22,GOLD,5)
	_txt("%d / 18"%book.stars(),Vector2(306,745),25,GOLD)
	for j in 18:
		var r:=Rect2(398+j*22,736,17,18)
		_panel(r,GOLD if j<book.stars() else Color("375b74"),5)
	_txt("每颗新星奖励 1 星砂   ·   进度自动保存",Vector2(498,789),17,SAGE,false)
	_flake(Vector2(891,748),20,SKY)
	_txt("已解锁  R 冰封" if book.stars()>=Snow.UNLOCK else "收集 9 星解锁战术  R 冰封",Vector2(1150,738),22,SKY)
	_txt("冻结敌方全队 1.8 秒，与春雨、落雷共用次数",Vector2(1150,778),17,PAPER,false)

func _draw() -> void:
	super._draw()
	if is_instance_valid(host) and host.popup=="snow_map": _map()
