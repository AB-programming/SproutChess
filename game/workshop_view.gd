extends "res://journey_view.gd"

const Book=preload("res://collection.gd")
const FORGE:=Rect2(1305,124,140,60)
const SIDE_BADGE:=Rect2(1309,124,251,60)
const NIGHT:=Rect2(1305,645,262,98)
const RETURN:=Rect2(1282,102,117,47)
const MODEL:=Rect2(427,245,330,330)
const EQUIP:=Rect2(875,616,456,60)
const VIOLET:=Color("bea7fc")
const SKY:=Color("92dbff")

func profile(i:int) -> Rect2:
	return Rect2(196,217+i*106,186,94)

func relic(i:int) -> Rect2:
	return Rect2(831+(i%3)*187,235+(i/3)*129,172,118)

func action(p:Vector2) -> String:
	if host.popup=="workshop":
		if RETURN.has_point(p): return "back"
		for i in 5:
			if profile(i).has_point(p): return "profile"+str(i)
		for i in Book.ITEMS.size():
			if relic(i).has_point(p): return "item"+str(i)
		if MODEL.has_point(p): return "turn"
		if EQUIP.has_point(p):
			if host.item in host.trip.book.owned or host.trip.book.can_make(host.item,host.trip.clears):
				return "equip"
		return ""
	if host.on_trip and not host.trip.side_mode() and host.phase==0 and host.popup=="":
		if FORGE.has_point(p): return "workshop"
		if NIGHT.has_point(p): return "night"
	return super.action(p)

func _dust(p:Vector2, amount:int) -> void:
	_star(p,16,Color("daa6ff"),4)
	_star(p,9,Color("fff7c9"),4)
	_star(p+Vector2(-13,-11),5,Color("fff7c9"))
	_txt(str(amount),p+Vector2(36,0),22,PAPER)

func _presets() -> void:
	super._presets()
	if not host.on_trip or host.trip.snow_stage>=0: return
	var wave:int=host.trip.trial_wave
	if wave>0:
		_frame(SIDE_BADGE)
		_txt("星砂",Vector2(1388,154),22,VIOLET)
		_dust(Vector2(1460,155),host.trip.book.dust)
		_frame(NIGHT)
		_txt("接下来 5 波",Vector2(1436,670),18,SAGE)
		for i in 5:
			var n:=wave+i+1
			var p:=Vector2(1344+46*i,711)
			draw_circle(p,19,Color("654b95") if n%4==0 else DEEP)
			if n%5==0: draw_arc(p,19,0,TAU,32,RED,3,true)
			_txt(str(n),p,17,GOLD if n%5==0 else PAPER)
		_txt("紫底  夜巡     红圈  菇王",Vector2(1436,768),17,PAPER,true,5)
		return
	var hot:bool=FORGE.has_point(host.pointer)
	_panel(Rect2(FORGE.position+Vector2(0,5),FORGE.size),DEEP,19)
	_panel(FORGE,Color("735293" if hot else "503b76"),19,GOLD if hot else VIOLET,2)
	_txt("星辉工坊",Vector2(1375,143),20)
	_star(Vector2(1354,168),10,VIOLET)
	_txt(str(host.trip.book.dust),Vector2(1386,168),17,GOLD)
	var active:bool=host.trip.night
	hot=NIGHT.has_point(host.pointer)
	_frame(NIGHT)
	_panel(NIGHT.grow(-5),Color("443269" if active else "213d54"),17,GOLD if hot else VIOLET,2)
	var p:=NIGHT.position+Vector2(34,30)
	draw_circle(p,12,GOLD)
	if active:
		draw_circle(p+Vector2(6,-4),10,Color("443269"))
		_star(p+Vector2(8,-3),5,PAPER)
	else:
		for i in 8:
			var n:=Vector2.UP.rotated(i*TAU/8)
			draw_line(p+n*14,p+n*17,GOLD,2,true)
	_txt("夜巡中  ·  点击关闭" if active else "开启夜巡   +2 星砂",Vector2(1451,675),20,GOLD)
	_txt("敌方生命 +25%  ·  陨星来袭",Vector2(1436,713),17,PAPER,false)
	if active or hot:
		_panel(Rect2(488,745,624,44),Color("241f45ef"),18,VIOLET,1)
		_txt("分散站位减少陨星伤害    ·    获胜额外获得 2 星砂和 1 熟练度",Vector2(800,767),18,PAPER)

func _item_icon(p:Vector2, i:int, scale_factor:=1.0) -> void:
	var c:Color=Book.ITEMS[i][3]
	draw_set_transform(p,0,Vector2.ONE*scale_factor)
	draw_circle(Vector2.ZERO,27,Color("102b39"))
	draw_arc(Vector2.ZERO,26,0,TAU,36,Color(c,0.42),2,true)
	match i:
		0:
			_shield(Vector2.ZERO,c,1.25)
		1:
			_poly(Vector2.ZERO,[Vector2(-16,10),Vector2(-11,3),Vector2(-9,-10),Vector2(0,-15),Vector2(9,-10),Vector2(11,3),Vector2(16,10)],c)
			draw_circle(Vector2(0,14),3.6,GOLD)
			draw_arc(Vector2(0,-15),4,PI,TAU,12,GOLD,2,true)
			draw_line(Vector2(-12,6),Vector2(12,6),PAPER,2,true)
		2:
			_poly(Vector2.ZERO,[Vector2(-10,4),Vector2(9,-15),Vector2(19,-18),Vector2(16,-8),Vector2(-4,10)],c)
			draw_line(Vector2(-15,15),Vector2(-6,6),GOLD,6,true)
			draw_line(Vector2(-15,0),Vector2(0,15),PAPER,4,true)
			_star(Vector2(6,-6),6,PAPER)
		3:
			draw_circle(Vector2(0,4),14,c)
			_panel(Rect2(-6,-15,12,10),c,2)
			_panel(Rect2(-9,-18,18,6),GOLD,3)
			draw_line(Vector2(-6,4),Vector2(6,4),INK,4,true)
			draw_line(Vector2(0,-2),Vector2(0,10),INK,4,true)
		4:
			for k in 6:
				var d:=Vector2.UP.rotated(k*PI/3)
				draw_line(Vector2.ZERO,d*20,c,3,true)
				for s in [-1,1]:
					draw_line(d*10,d*15+d.orthogonal()*s*5,c,2,true)
			_star(Vector2.ZERO,9,PAPER)
		5:
			for k in 3:
				var y:=float(k*8)
				draw_line(Vector2(-7,7-y*0.5),Vector2(17-y,-14-y*0.26),c,6,true)
			draw_line(Vector2(-15,16),Vector2(12,-11),PAPER,3,true)
			_star(Vector2(10,9),8,GOLD)
	draw_set_transform(Vector2.ZERO)

func _book() -> void:
	var t=host.trip
	var book=t.book
	var h:int=host.inspected
	var rank:int=book.rank(h)
	_frame(Rect2(164,74,1272,756),40)
	_star(Vector2(219,125),17,VIOLET)
	_txt("星辉工坊",Vector2(336,124),35,GOLD)
	_txt("伙伴档案、熟练度与装备跨远征保留",Vector2(672,126),20,SAGE,false)
	_txt("星砂",Vector2(1099,125),20,VIOLET)
	_dust(Vector2(1160,124),book.dust)
	_button(RETURN,"返回")
	draw_line(Vector2(203,171),Vector2(1395,171),Color("517580"),2)
	for i in 5:
		var r:=profile(i)
		var on:=i==h
		var hot:=r.has_point(host.pointer)
		_panel(r,Color("255e64" if on else "132f40"),17,TEAL if on else (GOLD if hot else Color("3b6574")),2)
		var p:=r.position+Vector2(41,46)
		_portrait(p,i,1.23)
		_txt(Book.NAMES[i],p+Vector2(77,-15),21,PAPER)
		_txt(R.CLASSES[i].name+" · "+Book.RANKS[book.rank(i)],p+Vector2(77,15),15,SAGE,false)
		if book.slots[i]>=0: _star(p+Vector2(129,-31),8,Book.ITEMS[book.slots[i]][3])
	_panel(Rect2(402,190,380,560),DEEP,26)
	var middle:=Vector2(592,397)
	for i in 12:
		draw_circle(middle,173-12*i,Color("354f7255"))
	for j in 22:
		var star:=middle+Vector2(cos(j*2.4),sin(j*2.4))*(116+(j*29)%62)
		_star(star,3+2*sin(host.clock*2+j),VIOLET)
	_txt(Book.NAMES[h]+"   ·   "+R.CLASSES[h].name,Vector2(592,228),27,GOLD)
	draw_texture_rect(host.model.get_texture(),MODEL,false)
	_txt("左右拖动旋转   ·   点击展示攻击",Vector2(592,594),16,SAGE,false)
	_txt(Book.DESCR[h],Vector2(592,628),16,PAPER,false)
	draw_line(Vector2(431,656),Vector2(753,656),Color("41707a"),1)
	for j in 3:
		var p:=Vector2(475+117*j,700)
		_txt(["胜场","胜场伤害","胜场治疗"][j],p-Vector2(0,14),16,SAGE,false)
		_txt(str([book.wins[h],book.damage[h],book.healed[h]][j]),p+Vector2(0,13),21)
	_txt("装备收藏    %d / 6"%book.owned.size(),Vector2(931,202),23,GOLD)
	_txt("一人一件   ·   可免费转交",Vector2(1240,202),17,SAGE,false)
	for i in Book.ITEMS.size():
		var r:=relic(i)
		var p:=r.get_center()
		var selected:bool=host.item==i
		var hot:=r.has_point(host.pointer)
		var owner:int=book.slots.find(i)
		_panel(r,Color("2b5368" if selected else "122d3c"),16,GOLD if selected else (TEAL if hot else Color("457083")),2)
		_item_icon(p-Vector2(0,24),i,0.97)
		_txt(Book.ITEMS[i][0],p+Vector2(0,18),19)
		var label:="%d 星砂"%Book.ITEMS[i][1]
		if i==5 and t.clears==0: label="通关解锁"
		if i in book.owned: label="库存" if owner<0 else Book.NAMES[owner]+"佩戴中"
		_txt(label,p+Vector2(0,41),15,TEAL if owner>=0 else SAGE,false)
	var chosen:int=host.item
	var owner:int=book.slots.find(chosen)
	var current:int=book.slots[h]
	var gear:Array=Book.ITEMS[chosen]
	_txt(gear[0]+"   ·   "+gear[2],Vector2(1103,516),20,gear[3])
	var caption:String="当前装备    "+("无" if current<0 else Book.ITEMS[current][0])
	var can:bool=chosen in book.owned or book.can_make(chosen,t.clears)
	var verb:="打造并装备    ·    %d 星砂"%gear[1]
	if owner==h: verb="卸下装备"
	elif owner>=0: verb="从"+Book.NAMES[owner]+"转给"+Book.NAMES[h]
	elif chosen in book.owned: verb="装备给"+Book.NAMES[h]
	elif not can: verb="击败菇王后解锁" if chosen==5 and t.clears==0 else "星砂不足，远征获胜可获得"
	if host.message!="" and host.clock<host.message_until: caption=host.message
	_txt(caption,Vector2(1103,571),19,SAGE)
	_button(EQUIP,verb,true,can,22)
	_txt("每胜一关获得 1 星砂，夜巡额外 +2，击败菇王额外 +3",Vector2(1103,704),17,SAGE,false)
	_txt("熟悉  ·  攻击 +5%      默契  ·  专长      挚友  ·  生命 +10%",Vector2(1103,737),16,SAGE,false)
	var next:="已满阶" if rank==3 else "距下一阶还需 %d 点"%[Book.XP[rank+1]-book.xp[h]]
	_txt("%s   ·   熟练度 %d   ·   %s"%[Book.RANKS[rank],book.xp[h],next],Vector2(470,787),20,TEAL)
	_txt(("专长已激活   " if rank>=2 else "熟练度 8 解锁   ")+Book.SIGNATURE[h],Vector2(1072,787),18,GOLD if rank>=2 else SAGE)

func _effects() -> void:
	super._effects()
	var cam:Camera3D=host.garden.camera
	if host.game.impact_at>0 and host.phase==1 and host.game.result==0:
		var center:=Garden.spot(host.game.warning,0.062)
		var boundary:=PackedVector2Array()
		var remaining:float=(host.game.impact_at-host.game.tick)/60.0
		for j in 48:
			var offset:Vector3=Vector3(sin(j*TAU/48),0,cos(j*TAU/48))*host.game.RADIUS
			boundary.append(cam.unproject_position(center+offset))
		draw_colored_polygon(boundary,Color(1.0,0.23,0.12,0.09+0.08*(1-remaining)))
		boundary.append(boundary[0])
		draw_polyline(boundary,Color("ff805d"),4,true)
		var p:=cam.unproject_position(center)
		var rock:=p+Vector2(120,-460)*remaining
		draw_line(rock,rock+Vector2(34,-133),Color("ff7041aa"),22,true)
		draw_circle(rock,21,RED)
		_star(rock,25,GOLD,5,remaining*6)
		_txt("陨星将至",Vector2(800,106),21,GOLD,true,6)
	for u in host.game.units:
		if u.frozen>0 and u.hp>0 and host.phase==1:
			_item_icon(cam.unproject_position(Garden.spot(u.pos(),1.08)),4,0.78)
	for e in host.support_effects:
		var t:float=host.elapsed-e.time
		if t>=0.65: continue
		var p:=cam.unproject_position(e.world)
		if e.type=="revive":
			_txt("回生  +%d"%e.value,p-Vector2(0,40+t*68),24,VIOLET,true,6)
		elif e.type=="meteor":
			draw_arc(p,42+t*240,0,TAU,48,Color(1,0.65,0.25,1.0-t/0.65),12-16*t,true)
			for j in 9:
				_star(p+Vector2.UP.rotated(j*TAU/9)*(12+t*270),14-20*t,GOLD)

func _outcome() -> void:
	super._outcome()
	if host.on_trip and not host.trip.side_mode() and host.game.result==1 and not host.trip.reward.is_empty():
		var reward:Dictionary=host.trip.reward
		_frame(Rect2(570,527,460,61),24)
		_txt("星砂 +%d     ·     出战伙伴熟练度 +%d"%[reward.dust,reward.xp],Vector2(800,557),21,GOLD)
		var names:=PackedStringArray()
		for h in reward.promoted: names.append(Book.NAMES[h]+"达到"+Book.RANKS[host.trip.book.rank(h)])
		if not names.is_empty():
			_txt("   ".join(names),Vector2(800,621),21,TEAL,true,6)

func _draw() -> void:
	super._draw()
	if not is_instance_valid(host): return
	if host.popup=="workshop":
		_book()
		if host.save_error: _txt("本机存档写入失败",Vector2(800,850),20,RED,true,5)
