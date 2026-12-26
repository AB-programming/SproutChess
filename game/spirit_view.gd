extends "res://snow_view.gd"
const F=preload("res://familiar.gd")
const DEN:=Rect2(1023,29,222,64)
const DEN_CLOSE:=Rect2(1290,101,115,47)
const DEN_REST:=Rect2(866,713,175,63)
const DEN_SEND:=Rect2(1065,713,331,63)

func pet_card(i:int) -> Rect2:
	return Rect2(203+i*405,175,384,388)

func bond_card(i:int) -> Rect2:
	return Rect2(389+i*307,591,288,73)

func action(p:Vector2) -> String:
	if host.popup=="companions":
		if DEN_CLOSE.has_point(p): return "back"
		for i in 3:
			if pet_card(i).has_point(p): return "pet_pick"+str(i)
			if bond_card(i).has_point(p): return "pair_slot"+str(i)
		if DEN_REST.has_point(p) and host.trip.pet>=0: return "rest"
		if DEN_SEND.has_point(p): return "pair"
		return ""
	if host.on_trip and host.phase==0 and host.popup=="" and DEN.has_point(p):
		return "companions"
	return super.action(p)

func _paw(p:Vector2, scale_factor:float, color:Color) -> void:
	draw_set_transform(p,-0.24,Vector2.ONE*scale_factor)
	for side in [-1,1]:
		draw_circle(Vector2(5*side,7),7,color)
		draw_circle(Vector2(5*side,-11),4.6,color)
		draw_circle(Vector2(14*side,-4),4.1,color)
	draw_circle(Vector2(0,3),8,color)
	draw_set_transform(Vector2.ZERO)

func _presets() -> void:
	super._presets()
	if not host.on_trip: return
	var id:int=host.trip.pet
	var tint:Color=F.TINT[id] if id>=0 else Color("ffe390")
	var hot:=DEN.has_point(host.pointer)
	_panel(Rect2(DEN.position+Vector2(0,5),DEN.size),DEEP,20)
	_panel(DEN,Color("87496b") if hot else Color("653a5d"),20,GOLD if hot else tint,2)
	_paw(Vector2(1057,62),1.06,tint)
	var title:String="灵兽园" if id<0 else F.NAMES[id]+"  ·  "+R.CLASSES[host.trip.team[host.trip.buddy]].name
	_txt(title,Vector2(1154,49),21 if id<0 else 19,PAPER)
	_txt("选择同行灵兽" if id<0 else "右键更换跟随对象",Vector2(1153,76),16,tint)
	if id<0 or host.popup!="": return
	var owner:int=host.trip.buddy
	if host.held<0 and not hot and host.over!=owner: return
	var cells:Array=host.cells.duplicate()
	if host.held>=0 and R.legal(cells,host.held,host.preview_cell): cells[host.held]=host.preview_cell
	var line:="每 3 次命中引爆目标与邻近敌人"
	if id!=F.DRAGON:
		var count:=0
		var pivot:Vector2i=cells[owner]
		for cell:Vector2i in cells:
			if Vector2(pivot).distance_to(Vector2(cell))>F.REACH: continue
			count+=1
			var p:Vector2=host.garden.camera.unproject_position(Garden.spot(cell,0.065))
			draw_set_transform(p,0,Vector2(1,0.72))
			var radius:=54+2*sin(4*host.clock)
			draw_arc(Vector2.ZERO,radius,-0.26,PI+0.26,32,Color(DEEP,0.7),6,true)
			draw_arc(Vector2.ZERO,radius,-0.26,PI+0.26,32,tint,3,true)
			draw_set_transform(Vector2.ZERO)
		line="开场护盾覆盖 %d 人"%count if id==F.WHALE else "开场有 %d 人可获得加强治疗"%count
	if host.save_error: return
	if host.held>=0 and host.trip.snow_stage>=0 and host.preview_cell in host.trip.wave_data().tiles: return
	_panel(Rect2(635,80,330,38),Color("122c41f4"),18,tint,1)
	_txt(line,Vector2(800,99),18,tint)

func _report() -> void:
	super._report()
	var pet=host.game.pet
	if host.phase==0 or pet.kind<0: return
	var id:int=pet.kind
	var tint:Color=F.TINT[id]
	var owner=host.game.units[pet.slot]
	_frame(Rect2(34,117,262,150),22)
	_paw(Vector2(69,152),0.85,tint)
	_txt(F.NAMES[id]+"  ·  "+owner.spec.name,Vector2(183,152),21,tint)
	var width:float=201.0/F.NEED[id]
	for i in F.NEED[id]:
		_panel(Rect2(65+width*i,181,width-5,10),tint if i<pet.charge else Color("3e6275"),5)
	var text:="命中 %d / %d     触发 %d 次"%[pet.charge,F.NEED[id],pet.uses]
	if owner.hp==0: text="伙伴已倒下   ·   触发 %d 次"%pet.uses
	_txt(text,Vector2(165,212),17,SAGE,false)
	_txt("累计"+F.LABELS[id]+"  %d"%pet.value,Vector2(165,242),20,PAPER)
	if host.phase==3 and host.trip.reward.has("affinity"):
		var points:int=host.trip.book.affinity[id]
		var inc:int=host.trip.reward.affinity
		var up:=F.level(points)>F.level(points-inc)
		var status:="技能升级" if up else "累计 %d"%points
		_frame(Rect2(35,619,260,56),19)
		_txt("亲密度 +%d  ·  %s"%[inc,status],Vector2(165,647),18,GOLD if up else tint)

func _effects() -> void:
	super._effects()
	for e in host.support_effects:
		var t:float=host.elapsed-e.time
		if t>=0.6: continue
		var p:Vector2=host.garden.camera.unproject_position(e.world)
		var a:=clampf(1.0-t/0.6,0,1)
		if e.type=="absorb":
			_txt("盾 −%d"%e.value,p+Vector2(-56,-33-90*t),19,Color(SKY,a),true,4)
		elif e.type=="ward":
			draw_arc(p,49+26*t,0,TAU,48,Color(SKY,a),4*a,true)
			_shield(p+Vector2(34,-34-34*t),SKY,0.84*a)
		elif e.type=="spirit":
			var color:Color=F.TINT[e.kind]
			var radius:=34.0+t*(252 if e.kind==F.DRAGON else 115)
			draw_set_transform(p,0,Vector2(1,0.74))
			draw_arc(Vector2.ZERO,radius,0,TAU,56,Color(color,a),8*a,true)
			for j in 9:
				var turn:=TAU*j/9.0+t*1.5
				_star(Vector2.UP.rotated(turn)*radius,16*a,color,4,turn)
			draw_set_transform(Vector2.ZERO)
			if e.kind==F.DRAGON: draw_circle(p,radius*0.75,Color(1,0.34,0.08,0.24*a))
			_txt(F.SKILLS[e.kind],p-Vector2(0,116+66*t),20,Color(color,a),true,5)

func _spirit_card(id:int) -> void:
	var r:=pet_card(id)
	var x:=r.get_center().x
	var tint:Color=F.TINT[id]
	var points:int=host.trip.book.affinity[id]
	var rank:=F.level(points)
	var chosen:bool=host.gallery.focus==id
	var hot:=r.has_point(host.pointer)
	var base:Color=[Color("593945"),Color("214b67"),Color("4a4a39")][id]
	_panel(r,base.lightened(0.07) if chosen or hot else base,25,GOLD if chosen else (tint if hot else Color("4d7081")),4 if chosen else 2)
	var center:=Vector2(x,306)
	for i in 9:
		draw_circle(center,101-i*9,Color(tint,0.042))
	for i in 13:
		var angle:=i*2.4+id
		var q:=center+Vector2(cos(angle)*1.32,sin(angle)*0.66)*(101+(i*19)%22)
		_star(q,3.6+2.5*sin(host.clock*2.34+i),Color(tint,0.8))
	draw_set_transform(Vector2(x,390),0,Vector2(1,0.16))
	draw_circle(Vector2.ZERO,86,Color("0a243e60"))
	draw_arc(Vector2.ZERO,86,0,TAU,52,Color(tint,0.76),3,true)
	draw_set_transform(Vector2.ZERO)
	var gallery=host.gallery
	var source:=Rect2(id*gallery.WIDTH,0,gallery.WIDTH,gallery.HEIGHT)
	draw_texture_rect_region(gallery.get_texture(),Rect2(x-135,193,270,214),source)
	_panel(Rect2(x-170,193,94,33),DEEP,13)
	_txt(["范围攻击","群体护盾","单体治疗"][id],Vector2(x-123,209),16,tint)
	for j in 3:
		_star(Vector2(x+96+j*27,209),12,GOLD if rank>=j else Color("132f47bb"),5)
	_panel(Rect2(x-182,408,364,146),DEEP,18)
	_txt(F.NAMES[id]+"    ·    "+F.SKILLS[id],Vector2(x,435),23,tint)
	var details:=F.description(id,F.POWER[id][rank])
	for j in 2: _txt(details[j],Vector2(x,471+27*j),17,PAPER,false)
	_txt("亲密度 %d"%points,Vector2(x-108,531),16,SAGE)
	for j in 8: _panel(Rect2(x-46+j*23,525,19,11),tint if j<points else Color("375267"),4)
	if chosen:
		draw_circle(Vector2(x+155,376),17,GOLD)
		draw_polyline(PackedVector2Array([Vector2(x+146,376),Vector2(x+153,383),Vector2(x+164,369)]),BROWNS,4,true)

func _den() -> void:
	var t=host.trip
	var focus:int=host.gallery.focus
	_frame(Rect2(161,69,1278,756),38)
	_paw(Vector2(228,126),1.36,GOLD)
	_txt("灵兽园",Vector2(337,123),36,GOLD)
	_txt("选一只灵兽和一名伙伴同行    ·    不占棋格，自动施放技能",Vector2(813,126),20,SAGE,false)
	_button(DEN_CLOSE,"返回")
	for i in 3: _spirit_card(i)
	_txt("跟随伙伴",Vector2(279,627),22,PAPER)
	for i in 3:
		var role:int=t.team[i]
		var r:=bond_card(i)
		var p:=r.get_center()
		var on:bool=i==host.bond_slot
		_panel(r,Color("226361") if on else DEEP,18,TEAL if on else (PAPER if r.has_point(host.pointer) else Color("375769")),2)
		_portrait(p-Vector2(99,0),role)
		_txt(Book.NAMES[role]+"   ·   "+R.CLASSES[role].name,p+Vector2(8,0),20)
		if on: _paw(p+Vector2(112,0),0.73,TEAL)
	_txt("远征每胜一关亲密度 +1，夜巡 +2。达到 3 点和 8 点时强化技能。",Vector2(513,719),17,PAPER,false)
	var note:="换人时灵兽跟随新上阵的伙伴。右键点击棋子可更换跟随对象。"
	if t.side_mode(): note="本次选择仅在当前模式生效，返回远征时恢复原来的搭配。"
	_txt(note,Vector2(513,760),17,SAGE,false)
	_button(DEN_REST,"休息",false,t.pet>=0)
	_button(DEN_SEND,"带"+F.NAMES[focus]+"同行",true,true,23)

func _draw() -> void:
	super._draw()
	if is_instance_valid(host) and host.popup=="companions": _den()
