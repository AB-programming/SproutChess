extends "res://replay_view.gd"
const Look=preload("res://board_style.gd")
const LOOK_BUTTON:=Rect2(960,810,167,61)
const WEATHER:=Rect2(1290,602,249,65)
const RANDOMIZE:=Rect2(45,809,251,59)
const DEFAULT_LOOK:=Rect2(1290,692,249,57)
const APPLY_LOOK:=Rect2(1283,809,263,59)
const REVERT_LOOK:=Rect2(1117,809,149,59)
const CLEAN_VIEW:=Rect2(363,809,212,59)
const PHOTO:=Rect2(591,809,235,59)
const ALBUM:=Rect2(842,809,179,59)
const SWATCHES:=[Color("55d2bd"),Color("bce765"),Color("bebaff"),Color("ffacbc"),Color("ffcb53"),Color("89e5ff")]

func scene_row(i:int) -> Rect2:
	return Rect2(39,121+109*i,264,98)

func swatch_row(i:int) -> Rect2:
	return Rect2(1289,119+78*i,253,68)

func action(p:Vector2) -> String:
	if host.clean or host.taking_photo: return ""
	if host.popup=="style":
		for i in Look.NAMES.size():
			if scene_row(i).has_point(p): return "style_scene_"+str(i)
			if swatch_row(i).has_point(p): return "style_tiles_"+str(i)
		if APPLY_LOOK.has_point(p): return "style_apply"
		if REVERT_LOOK.has_point(p): return "style_cancel"
		if DEFAULT_LOOK.has_point(p): return "style_reset"
		if WEATHER.has_point(p): return "style_weather"
		if RANDOMIZE.has_point(p): return "style_random"
		if PHOTO.has_point(p): return "photo"
		if CLEAN_VIEW.has_point(p): return "clean"
		if ALBUM.has_point(p): return "album"
		return ""
	if host.phase==0 and host.popup=="" and LOOK_BUTTON.has_point(p): return "style"
	return super.action(p)

func _brush(p:Vector2,size:float) -> void:
	draw_set_transform(p,0.35,Vector2.ONE*size)
	draw_circle(Vector2.ZERO,17,GOLD)
	draw_circle(Vector2(13,7),7,Color("154151"))
	for i in 4:
		var a:float=2.6+i*1.0
		var tint:Color=[TEAL,PAPER,RED,LILAC][i]
		draw_circle(Vector2(cos(a),sin(a))*11,3.7,tint)
	draw_circle(Vector2(4,3),3.6,Color("6d451e"))
	draw_set_transform(Vector2.ZERO)

func _presets() -> void:
	super._presets()
	var hot:=LOOK_BUTTON.has_point(host.pointer)
	_panel(Rect2(LOOK_BUTTON.position+Vector2(0,4),LOOK_BUTTON.size),DEEP,19)
	_panel(LOOK_BUTTON,Color("286773") if hot else Color("154151"),19,GOLD if hot else TEAL,2)
	_brush(Vector2(987,840),0.93)
	_txt("棋盘外观",Vector2(1060,829),20,PAPER)
	_txt("切换场景   F3",Vector2(1060,853),15,TEAL)

func _little_scene(p:Vector2,i:int) -> void:
	var sky:Color=[Color("3b6684"),Color("5ac6d0"),Color("343568"),Color("ffb1be"),Color("ffc45b"),Color("77b9ec")][i]
	_panel(Rect2(p-Vector2(36,35),Vector2(72,70)),sky,16)
	if i==Look.AUTO:
		draw_arc(p,20,0,TAU,42,PAPER,3,true)
		for n in 4:
			var v:=Vector2.UP.rotated(n*TAU/4)
			draw_line(p+v*15,p+v*22,PAPER,3,true)
		var d:=Vector2.UP.rotated(0.66+sin(host.clock)*0.25)
		_poly(p,[d*16,d.orthogonal()*6,-d.orthogonal()*6],GOLD)
		_poly(p,[-d*16,d.orthogonal()*6,-d.orthogonal()*6],TEAL)
		return
	if i==Look.NIGHT:
		draw_circle(p+Vector2(8,-11),13,CREAM_LOOK)
		draw_circle(p+Vector2(13,-16),11,sky)
		_star(p+Vector2(-19,-13),5,GOLD,4)
		_star(p+Vector2(23,-3),3,TEAL,4)
	else:
		draw_circle(p+Vector2(16,-16),10,CREAM_LOOK)
	var hill:=Color("7eae58")
	if i==Look.NIGHT: hill=Color("525292")
	elif i==Look.WINTER: hill=Color("e1faff")
	elif i==Look.BLOSSOM: hill=Color("d95c82")
	elif i==Look.HARVEST: hill=Color("e39432")
	_panel(Rect2(p+Vector2(-36,11),Vector2(72,24)),hill,13)
	if i==Look.HARVEST:
		_poly(p,[Vector2(-14,21),Vector2(-8,-6),Vector2(5,-6),Vector2(10,21)],CREAM_LOOK)
		for k in 4:
			var v:=Vector2.UP.rotated(k*PI/2-host.clock*0.42)
			var hub:=p-Vector2(2,5)
			draw_line(hub,hub+v*21,Color("803c2d"),3,true)
			draw_line(hub+v*9,hub+v*22,Color("ba4f2b"),7,true)
		draw_circle(p-Vector2(2,5),4,GOLD)
	elif i==Look.BLOSSOM:
		draw_line(p+Vector2(-5,21),p+Vector2(-5,-4),Color("863947"),6,true)
		for j in 5:
			draw_circle(p+Vector2(-5,-6)+Vector2.UP.rotated(j*TAU/5)*11,10,Color("fff2f1"))
		draw_circle(p+Vector2(-5,-6),7,GOLD)
	else:
		for j in 3:
			var center:=p+Vector2(j*17-17,18+(j%2)*4)
			var tall:=37-j*7
			var tint:=Color("176859") if i==1 else Color("174269")
			_poly(center,[Vector2(-13,0),Vector2(0,-tall),Vector2(13,0)],tint)
			if i==Look.WINTER:
				_poly(center,[Vector2(-9,-tall*0.4),Vector2(0,-tall-2),Vector2(9,-tall*0.4)],PAPER)

const CREAM_LOOK:=Color("fff6bd")

func _editor() -> void:
	var d=host.draft
	_frame(Rect2(22,24,298,762),29)
	_brush(Vector2(73,67),1.16)
	_txt("棋盘外观",Vector2(183,65),29,GOLD)
	_txt("选择场景，实时预览",Vector2(170,98),17,SAGE,false)
	for i in Look.NAMES.size():
		var row:=scene_row(i)
		var y:=row.get_center().y
		var c:Color=SWATCHES[i]
		var selected:bool=d.landscape==i
		var hover:=row.has_point(host.pointer)
		var base:=DEEP.lerp(c,0.2 if selected else (0.12 if hover else 0.0))
		_panel(row,base,18,c if selected or hover else Color("315668"),3 if selected else 1)
		_little_scene(Vector2(88,y),i)
		_txt(Look.NAMES[i],Vector2(208,y-13),22,c if selected else PAPER)
		_txt(Look.DETAILS[i],Vector2(209,y+17),15,SAGE,false)
		if selected: _star(Vector2(282,y-28),9,GOLD,5)
	_frame(Rect2(1270,24,291,762),29)
	_txt("棋格配色",Vector2(1416,65),28,GOLD)
	_txt("上排为敌方，下排为我方",Vector2(1416,98),16,SAGE,false)
	for i in Look.TILES.size():
		var row:=swatch_row(i)
		var y:=row.get_center().y
		var selected:bool=d.tiles==i
		var border:=TEAL if selected else (PAPER if row.has_point(host.pointer) else Color("315668"))
		_panel(row,Color("1c555b") if selected else DEEP,18,border,3 if selected else 1)
		var palette:Array=Look.PALETTES[host.garden.scene_id if i==0 else i]
		for j in 4:
			for k in 2:
				_panel(Rect2(1305+j*19,y-18+k*19,17,17),Color(palette[k*2+j%2]),4)
		_txt(Look.TILES[i],Vector2(1450,y),20,TEAL if selected else PAPER)
		if selected: _star(Vector2(1517,y),9,GOLD,5)
	_panel(WEATHER,DEEP,16,TEAL if WEATHER.has_point(host.pointer) else Color("315668"),2)
	_txt("飘落与萤火",Vector2(1369,634),19,PAPER)
	_panel(Rect2(1453,619,66,30),TEAL if d.weather else Color("557385"),15)
	draw_circle(Vector2(1502 if d.weather else 1470,634),12,PAPER)
	_button(DEFAULT_LOOK,"恢复默认")
	_button(RANDOMIZE,"随机搭配")
	_button(CLEAN_VIEW,"纯净预览   F4")
	_button(PHOTO,"保存照片   F8")
	_button(ALBUM,"打开相册")
	_button(REVERT_LOOK,"取消")
	_button(APPLY_LOOK,"保存外观",true,true,24)
	_frame(Rect2(496,17,608,60),26)
	var scene_name:String=Look.NAMES[host.garden.scene_id]+"  ·  "+Look.TILES[host.garden.palette_id]
	_txt(scene_name,Vector2(661,47),23,GOLD)
	_txt("外观不影响战斗和奖励",Vector2(954,48),18,SAGE,false)
	_panel(Rect2(517,743,566,47),Color("112842f7"),20)
	var text:="预览时点击返回    ·    Esc 取消    ·    自动记住已保存的外观"
	if host.style_error: text="外观保存失败，请检查本机存储权限"
	_txt(text,Vector2(800,766),17,RED if host.style_error else PAPER,false)

func _draw() -> void:
	if not is_instance_valid(host): return
	if host.clean or host.taking_photo:
		_snowfall()
		if host.phase in [1,2]: _effects()
		return
	if host.popup=="style":
		_snowfall()
		_editor()
	else: super._draw()
	if host.clock<host.photo_until:
		_panel(Rect2(582,109,436,51),DEEP,21,GOLD,2)
		_txt(host.photo_note,Vector2(800,134),20,GOLD)
