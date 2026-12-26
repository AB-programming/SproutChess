extends "res://puzzle_view.gd"
const Looks=preload("res://wardrobe.gd")
const Costume=Looks.Outfit
const CLOSET:=Rect2(1455,124,112,60)
const PLAYER:=Rect2(460,193,464,464)
const RESET_ALL:=Rect2(94,779,266,56)
const FACE_FRONT:=Rect2(392,779,151,56)
const TRY_ATTACK:=Rect2(557,779,168,56)
const MATCH_ALL:=Rect2(739,779,240,56)
const DISCARD:=Rect2(1017,779,151,56)
const SAVE_LOOKS:=Rect2(1184,775,320,64)
const DYE:=[Color("77c2ff"),Color("ff9dc0"),Color("76edbb"),Color("c5a3ff"),Color("91eaff"),Color("ffbd58"),Color("d9ed73"),Color("ffe298")]
var closet_state:=[]

func hanger(i:int) -> Rect2:
	return Rect2(105,208+107*i,245,94)

func outfit_card(i:int) -> Rect2:
	return Rect2(1028+(i%2)*235,208+(i/2)*134,222,120)

func _has_closet() -> bool:
	return host.on_trip and host.phase==0 and host.popup=="" and not host.trip.side_mode()

func action(p:Vector2) -> String:
	if host.clean or host.taking_photo: return ""
	if host.popup!="wardrobe":
		if _has_closet() and CLOSET.has_point(p): return "wear_open"
		return super.action(p)
	var w=host.wardrobe
	if DISCARD.has_point(p): return "wear_close"
	if PLAYER.has_point(p): return "turn"
	if TRY_ATTACK.has_point(p): return "wear_attack"
	if FACE_FRONT.has_point(p): return "wear_front"
	if RESET_ALL.has_point(p): return "wear_reset"
	if Looks.available(w.choice,w.progress):
		if MATCH_ALL.has_point(p): return "wear_all"
		if SAVE_LOOKS.has_point(p): return "wear_save"
	for i in 5:
		if hanger(i).has_point(p): return "wear_hero_"+str(i)
	for i in Looks.NAMES.size():
		if outfit_card(i).has_point(p): return "wear_look_"+str(i)
	return ""

func refresh_frame() -> void:
	if host.popup!="wardrobe":
		closet_state=[]
		super.refresh_frame()
		return
	# The live 3D viewport updates independently of the surrounding artwork.
	var w=host.wardrobe
	var state:=[action(host.pointer),host.pressed,w.hero,w.choice,w.draft.duplicate(),w.error]
	if state!=closet_state:
		closet_state=state
		queue_redraw()

func _coat(p:Vector2,s:float,c:Color) -> void:
	draw_set_transform(p,0,Vector2.ONE*s)
	_poly(Vector2.ZERO,[Vector2(-7,-15),Vector2(-20,-7),Vector2(-15,3),Vector2(-10,0),Vector2(-11,15),Vector2(11,15),Vector2(10,0),Vector2(15,3),Vector2(20,-7),Vector2(7,-15),Vector2(0,-9)],c)
	draw_line(Vector2(-6,-13),Vector2(0,-7),PAPER,3,true)
	draw_line(Vector2(6,-13),Vector2(0,-7),PAPER,3,true)
	draw_line(Vector2(-10,10),Vector2(10,10),PAPER,2,true)
	_star(Vector2(0,1),5,DEEP,4)
	draw_set_transform(Vector2.ZERO)

func _presets() -> void:
	super._presets()
	if not _has_closet(): return
	var hot:=CLOSET.has_point(host.pointer)
	_panel(Rect2(CLOSET.position+Vector2(0,4),CLOSET.size),DEEP,17)
	_panel(CLOSET,Color("985579") if hot else Color("72385f"),17,GOLD if hot else DYE[1],2)
	_coat(Vector2(1480,154),0.74,DYE[1])
	_txt("衣橱",Vector2(1530,144),20,PAPER)
	_txt("F5",Vector2(1530,168),16,GOLD)

func _brooch(at:Vector2,id:int,scale_factor:float) -> void:
	var c:Color=DYE[id]
	draw_set_transform(at,0,Vector2.ONE*scale_factor)
	match id:
		Costume.ORIGINAL:
			_shield(Vector2.ZERO,c,1.6)
			_star(Vector2(0,-2),11,GOLD,5)
		Costume.BLOSSOM:
			for i in 5:
				var d:=Vector2.UP.rotated(TAU*i/5)
				draw_circle(d*15,12,c)
				draw_circle(d*10,7,Color("ffe0ec"))
			draw_circle(Vector2.ZERO,8,GOLD)
			_star(Vector2(-1,-1),5,PAPER)
		Costume.BAMBOO:
			for k in [-1,1]: draw_circle(Vector2(17*k,-13),10,Color("16162c"))
			draw_circle(Vector2.ZERO,22,PAPER)
			for k in [-1,1]:
				draw_circle(Vector2(k*10,-1),7,Color("241e33"))
				draw_circle(Vector2(k*9,-3),2.5,PAPER)
				draw_circle(Vector2(k*13,7),3,Color("ffa0a1"))
			draw_circle(Vector2(0,6),3.3,INK)
			draw_line(Vector2(5,12),Vector2(25,5),c,4,true)
			draw_circle(Vector2(20,3),5,c)
		Costume.MOON:
			draw_circle(Vector2(-1,0),23,c)
			draw_circle(Vector2(8,-8),21,DEEP)
			_star(Vector2(6,-5),13,GOLD,4)
			_star(Vector2(23,5),5,PAPER,4)
		Costume.FROST:
			_flake(Vector2.ZERO,26,c)
			_star(Vector2.ZERO,12,PAPER,6)
		Costume.HONEY:
			for k in [-1,1]:
				draw_circle(Vector2(k*10,-13),10,Color("affbff"))
				draw_circle(Vector2(k*10,-13),6,Color("6bd0df"))
			draw_circle(Vector2(0,5),17,GOLD)
			draw_line(Vector2(-9,-7),Vector2(-9,17),BROWNS,6,true)
			draw_line(Vector2(1,-9),Vector2(1,20),BROWNS,6,true)
			draw_circle(Vector2(10,3),2.6,INK)
			draw_circle(Vector2(12,9),2.7,Color("f7844a"))
		Costume.LAUREL:
			for k in [-1,1]:
				draw_arc(Vector2(0,-5),21,0 if k>0 else PI/2,PI/2 if k>0 else PI,20,GOLD,3,true)
				for i in 4:
					var v:=Vector2.DOWN.rotated(-k*(i*0.45+0.46))
					draw_line(v*18-Vector2(0,5),v*26-Vector2(k*4,11),c if i%2 else GOLD,6,true)
			_star(Vector2(0,-6),13,GOLD,5)
		Costume.DAWN:
			_poly(Vector2.ZERO,[Vector2(-23,-11),Vector2(-9,-2),Vector2(0,-21),Vector2(9,-2),Vector2(23,-11),Vector2(17,14),Vector2(-17,14)],GOLD)
			for gem in [Vector2(-23,-11),Vector2(0,-21),Vector2(23,-11)]: draw_circle(gem,4,PAPER)
			draw_line(Vector2(-17,17),Vector2(17,17),PAPER,5,true)
			_diamond(Vector2(0,3),Color("36aeae"),0.7)
	draw_set_transform(Vector2.ZERO)

func _selection() -> void:
	var w=host.wardrobe
	_frame(Rect2(86,137,282,618),25)
	_txt("选择伙伴",Vector2(227,175),23,GOLD)
	for i in 5:
		var r:=hanger(i)
		var y:=r.get_center().y
		var id:int=w.draft[i]
		var c:Color=DYE[id]
		var selected:bool=i==w.hero
		var edge:=c if selected or r.has_point(host.pointer) else Color("375566")
		_panel(r,DEEP.lerp(c,0.14 if selected else 0.0),17,edge,3 if selected else 1)
		_portrait(Vector2(147,y),i,1.24)
		_txt(Book.NAMES[i]+"  ·  "+R.CLASSES[i].name,Vector2(251,y-14),18,PAPER)
		_txt(Looks.NAMES[id],Vector2(250,y+17),17,c)
		if id!=w.worn[i]: draw_circle(r.position+Vector2(229,13),5,GOLD)

func _collection() -> void:
	var w=host.wardrobe
	_frame(Rect2(1007,137,503,618),25)
	var total:=0
	for i in Looks.NAMES.size():
		var r:=outfit_card(i)
		var center:=r.get_center()
		var c:Color=DYE[i]
		var active:bool=i==w.choice
		var available:=Looks.available(i,w.progress)
		total+=int(available)
		var edge:=c if active or r.has_point(host.pointer) else Color("3c5a70")
		_panel(r,DEEP.lerp(c,0.13 if active else 0.0),18,edge,3 if active else 1)
		var pos:=center-Vector2(66,13)
		draw_circle(pos,32,DEEP)
		draw_arc(pos,31,0,TAU,44,Color(c,0.46),2,true)
		_brooch(pos,i,0.92)
		_txt(Looks.NAMES[i],center+Vector2(34,-25),20,c)
		var status:="初始拥有" if i<3 else ("已解锁" if available else "可试穿")
		if i==w.draft[w.hero]: status="已选用"
		_txt(status,center+Vector2(34,3),16,TEAL if available else SAGE,false)
		if not available:
			draw_arc(center+Vector2(-6,1),5,PI,TAU,12,SAGE,2,true)
			_panel(Rect2(center+Vector2(-13,1),Vector2(14,10)),SAGE,3)
		var desc:String=Looks.GOALS[i] if i>=3 else ["经典蓝金","花簪与蝶翼","竹篓与熊猫"][i]
		if not available: desc+="   %d/%d"%[w.progress[i],Looks.TARGET[i]]
		_txt(desc,center+Vector2(0,37),16,PAPER if available else SAGE,false)
		if active: _star(r.end-Vector2(16,103),7,c,5)
	_txt("装扮收藏",Vector2(1108,175),23,GOLD)
	_txt("已拥有   %d / %d"%[total,Looks.NAMES.size()],Vector2(1411,176),18,TEAL)

func _stage() -> void:
	var w=host.wardrobe
	var c:Color=DYE[w.choice]
	var active:=Looks.available(w.choice,w.progress)
	var center:=Vector2(692,429)
	var sky:=Color("112139").lerp(c,0.08)
	_panel(Rect2(387,137,600,618),sky,31,c.darkened(0.46),2)
	for j in 11:
		draw_circle(center,239-j*17,sky.lerp(c,0.02+j*0.025))
	for radius in [224,231]:
		draw_arc(center,radius,-PI/2+0.58,PI*1.5-0.58,128,Color(c,0.36),2,true)
	for j in 28:
		var a:=j*TAU/28
		var dir:=Vector2.UP.rotated(a)
		if absf(dir.y)>0.84: continue
		_star(center+dir*(228 if j%2 else 253),4+j%3,Color(c,0.83),4,a)
	for k in [-1,1]:
		var x:int=692+264*k
		draw_line(Vector2(x,142),Vector2(x,235),c,2,true)
		_diamond(Vector2(x,237),c,0.74)
		_star(Vector2(x-k*32,203),9,GOLD,4)
		_star(Vector2(x-k*9,584),7,PAPER)
		_star(Vector2(x-k*23,600),4,c)
	draw_set_transform(Vector2(692,612),0,Vector2(1,0.19))
	draw_circle(Vector2.ZERO,196,Color("0e2037"))
	draw_circle(Vector2(0,-27),196,c.darkened(0.42))
	draw_circle(Vector2(0,-40),187,Color("203453"))
	draw_arc(Vector2(0,-42),169,0,TAU,96,c,4,true)
	draw_set_transform(Vector2.ZERO)
	_txt(Looks.NAMES[w.choice],Vector2(692,175),32,c)
	_txt(Looks.DETAIL[w.choice],Vector2(692,210),18,SAGE,false)
	draw_texture_rect(host.model.get_texture(),PLAYER,false)
	_txt("左右拖动旋转   ·   点击伙伴展示攻击",Vector2(692,675),17,SAGE,false)
	var status:String="已选给"+Book.NAMES[w.hero]+"，保存后生效"
	if not active: status="仅试穿   ·   "+Looks.GOALS[w.choice]+" 后解锁"
	elif w.error: status="保存失败，请检查本机存储权限"
	elif w.draft==w.worn: status="当前装扮   ·   "+Book.NAMES[w.hero]
	_panel(Rect2(470,698,444,40),DEEP,18)
	_txt(status,Vector2(692,717),18,TEAL if active and not w.error else GOLD)

func _closet() -> void:
	var w=host.wardrobe
	var unlocked:=Looks.available(w.choice,w.progress)
	draw_rect(Rect2(0,0,1600,900),Color("061629c7"))
	_frame(Rect2(62,35,1476,830),33)
	_coat(Vector2(130,89),1.37,DYE[1])
	_txt("星光衣橱",Vector2(254,87),35,GOLD)
	_txt("为五名伙伴分别搭配装扮，也可以全员穿同一款",Vector2(770,87),21,PAPER)
	_txt("不改变战斗属性   ·   Esc 取消",Vector2(1338,87),18,SAGE,false)
	_selection()
	_stage()
	_collection()
	_button(RESET_ALL,"全员恢复原装")
	_button(FACE_FRONT,"转回正面",false,true,19)
	_button(TRY_ATTACK,"展示攻击",false,true,19)
	_button(MATCH_ALL,"全员同款",false,unlocked)
	_button(DISCARD,"取消")
	_button(SAVE_LOOKS,"保存搭配" if unlocked else "尚未解锁",true,unlocked,24)

func _draw() -> void:
	if not is_instance_valid(host): return
	if host.popup=="wardrobe":
		_closet()
		return
	super._draw()
	if host.phase!=3 or host.popup!="" or host.clean or host.taking_photo or host.new_outfits.is_empty(): return
	var names:=PackedStringArray()
	for i in host.new_outfits: names.append(Looks.NAMES[i])
	_panel(Rect2(494,117,612,56),DEEP,22,GOLD,2)
	_coat(Vector2(533,145),0.91,DYE[host.new_outfits[0]])
	_txt("新装扮   ·   "+"、".join(names)+"   ·   布阵时按 F5",Vector2(827,145),20,GOLD)
