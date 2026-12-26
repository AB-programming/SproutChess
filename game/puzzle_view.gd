extends "res://squad_view.gd"
const Puzzle=preload("res://puzzles.gd")
const RIDDLES:=Rect2(309,126,132,49)
const CLOSE_BOOK:=Rect2(1302,78,145,50)
const LIST_BOOK:=Rect2(34,130,262,54)
const DEMO:=Rect2(1025,29,222,64)
const LEAVE_BOOK:=Rect2(36,810,262,58)
const REWIND_MOVE:=Rect2(353,809,261,60)
const SHOW_CLUE:=Rect2(1327,571,218,56)
const BEST_MOVE:=Rect2(1327,690,218,54)
const REPEAT:=Rect2(991,809,245,59)
const RESULT_LIST:=Rect2(1272,809,280,59)
const CHAPTER_COLORS:=[Color("80efbf"),Color("87d6ff"),Color("ffd37e")]
const STAMP:=[Color("577785"),Color("73efa7"),Color("ffc957")]
var menu_state:=[]

func puzzle_card(i:int) -> Rect2:
	return Rect2(146+(i/3)*444,259+(i%3)*155,420,139)

func _has_puzzles() -> bool:
	return host.on_trip and host.phase==0 and host.popup=="" and not host.trip.side_mode() and host.trip.can_manage()

func action(p:Vector2) -> String:
	if host.clean or host.taking_photo: return ""
	if host.popup=="puzzles":
		if CLOSE_BOOK.has_point(p): return "puzzle_close"
		for i in Puzzle.STAGES.size():
			if puzzle_card(i).has_point(p): return "puzzle_play_"+str(i)
		return ""
	if _has_puzzles() and RIDDLES.has_point(p): return "puzzle_book"
	if not host.puzzle.active() or host.popup!="" or host.review or host.phase in [1,2]:
		return super.action(p)
	if SOUND.has_point(p): return "sound"
	if SCREEN.has_point(p): return "screen"
	if QUALITY.has_point(p): return "quality"
	if LEAVE_BOOK.has_point(p): return "puzzle_exit"
	if host.phase==3:
		if MAIN.has_point(p): return "main"
		if REVIEW.has_point(p): return "review"
		if RESULT_LIST.has_point(p): return "puzzle_book"
		if REPEAT.has_point(p) and host.game.result==1: return "puzzle_reset"
		return ""
	if LIST_BOOK.has_point(p): return "puzzle_book"
	if DEMO.has_point(p): return "puzzle_demo"
	if SHOW_CLUE.has_point(p): return "puzzle_hint"
	if BEST_MOVE.has_point(p) and not host.puzzle.records[host.puzzle.index].is_empty(): return "puzzle_best"
	if host.puzzle.moved(host.cells)>=0:
		if MAIN.has_point(p): return "main"
		if REWIND_MOVE.has_point(p): return "puzzle_reset"
	return ""

func refresh_frame() -> void:
	if host.popup!="puzzles":
		menu_state=[]
		super.refresh_frame()
		return
	var state:=[action(host.pointer),host.pressed]
	if state!=menu_state:
		menu_state=state
		queue_redraw()

func _leaf(p:Vector2,scale_factor:float,c:Color,angle:=0.0) -> void:
	draw_set_transform(p,angle,Vector2.ONE*scale_factor)
	_poly(Vector2(0,2),[Vector2(-13,10),Vector2(-16,0),Vector2(-12,-11),Vector2(-2,-16),Vector2(19,-20),Vector2(16,-3),Vector2(9,8),Vector2(0,13)],c.darkened(0.38))
	_poly(Vector2.ZERO,[Vector2(-13,10),Vector2(-16,0),Vector2(-12,-11),Vector2(-2,-16),Vector2(19,-20),Vector2(16,-3),Vector2(9,8),Vector2(0,13)],c)
	_poly(Vector2.ZERO,[Vector2(-13,10),Vector2(-16,0),Vector2(-12,-11),Vector2(-2,-16),Vector2(19,-20)],c.lightened(0.28))
	var vein:=c.darkened(0.5)
	draw_line(Vector2(-18,17),Vector2(11,-11),vein,3,true)
	draw_line(Vector2(-6,5),Vector2(-7,-7),vein,2.5,true)
	draw_line(Vector2(-1,0),Vector2(10,0),vein,2.5,true)
	draw_set_transform(Vector2.ZERO)

func _presets() -> void:
	if host.puzzle.active():
		_puzzle_setup()
		return
	super._presets()
	if not _has_puzzles(): return
	var hot:=RIDDLES.has_point(host.pointer)
	_panel(Rect2(RIDDLES.position+Vector2(0,4),RIDDLES.size),DEEP,16)
	_panel(RIDDLES,Color("267965") if hot else Color("145849"),16,GOLD if hot else LIME,2)
	_leaf(Vector2(335,151),0.66,GOLD)
	_txt("棋谜  F7",Vector2(387,150),19,PAPER)

func _puzzle_card(i:int) -> void:
	var p=host.puzzle
	var data:Dictionary=Puzzle.STAGES[i]
	var r:=puzzle_card(i)
	var y:=r.position.y
	var x:=r.position.x
	var hot:=r.has_point(host.pointer)
	var c:Color=CHAPTER_COLORS[i/3]
	var record:Dictionary=p.records[i]
	var level:=0 if record.is_empty() else (2 if record.gold else 1)
	_panel(Rect2(r.position+Vector2(0,5),r.size),Color("0b202f"),21)
	_panel(r,DEEP.lerp(c,0.18 if hot else 0.055),21,c if hot or i==p.index else Color("3e6370"),3 if hot else 2)
	_little_scene(Vector2(x+60,y+57),data.scene)
	_panel(Rect2(x+26,y+93,68,31),c,12)
	_txt("第 %d 题"%(i+1),Vector2(x+60,y+108),16,DEEP)
	_txt(data.name,Vector2(x+180,y+34),25,PAPER)
	for j in 3: _portrait(Vector2(x+142+j*39,y+76),data.foes[j],0.78)
	_txt(Puzzle.objective(i),Vector2(x+184,y+112),16,GOLD,false)
	draw_circle(Vector2(x+341,y+51),30,Color("112939"))
	draw_arc(Vector2(x+341,y+51),28,0,TAU,36,STAMP[level],2,true)
	_leaf(Vector2(x+341,y+52),0.94,STAMP[level])
	if level==2: _star(Vector2(x+364,y+33),9,PAPER)
	var status:="挑战" if level==0 else "%.2f 秒"%(record.ticks/60.0)
	if i==p.index: status="当前题"
	_txt(status,Vector2(x+341,y+104),18,STAMP[level] if level>0 else SAGE)

func _puzzle_book() -> void:
	var p=host.puzzle
	draw_rect(Rect2(0,0,1600,900),Color("081e31cb"))
	_frame(Rect2(105,44,1390,812),35)
	_leaf(Vector2(186,109),1.24,GOLD,-0.28)
	_star(Vector2(215,81),9,TEAL)
	_txt("一步棋谜",Vector2(315,105),39,GOLD)
	_txt("只挪动一枚棋子，把败局变成胜局",Vector2(794,91),26,PAPER)
	_txt("九题自由挑战   ·   固定阵容   ·   无装备、灵兽和手动战术",Vector2(794,132),18,SAGE,false)
	_button(CLOSE_BOOK,"关闭   Esc",false,true,19)
	draw_line(Vector2(148,169),Vector2(1450,169),Color("416875"),2)
	for i in 3:
		var x:=356+i*444
		var c:Color=CHAPTER_COLORS[i]
		_panel(Rect2(x-210,193,420,50),DEEP.lerp(c,0.13),15)
		_txt(["初阶","进阶","高手"][i],Vector2(x-152,218),18,c)
		_txt(Puzzle.CHAPTERS[i],Vector2(x,217),25,c)
		for j in 3:
			var record:Dictionary=p.records[3*i+j]
			_leaf(Vector2(x+122+j*26,219),0.5,STAMP[0 if record.is_empty() else (2 if record.gold else 1)])
	for i in Puzzle.STAGES.size(): _puzzle_card(i)
	draw_line(Vector2(148,739),Vector2(1450,739),Color("416875"),2)
	_leaf(Vector2(199,789),0.78,STAMP[1])
	_txt("解开   %d / 9"%p.cleared(),Vector2(300,789),23,STAMP[1])
	_leaf(Vector2(481,789),0.78,GOLD)
	_txt("金叶   %d / 9"%p.cleared(true),Vector2(581,789),23,GOLD)
	_txt("获胜得绿叶，兼顾额外目标得金叶   ·   每题自动记录最佳走法",Vector2(1114,790),19,SAGE,false)

func _draw() -> void:
	if not is_instance_valid(host): return
	if host.popup=="puzzles": _puzzle_book()
	else: super._draw()

func _hint_on_board() -> void:
	var p=host.puzzle
	var data:Dictionary=p.stage()
	var slot:int=data.slot
	var pulse:float=sin(host.clock*4.0)
	var cam:Camera3D=host.garden.camera
	var moved:int=p.moved(host.cells)
	var available:bool=moved in [-1,slot]
	if p.hint and available and host.held!=slot and host.cells[slot]!=data.target:
		var center:Vector2=cam.unproject_position(host.pawns[slot].position)
		var tip:=center-Vector2(0,148+pulse*6)
		_panel(Rect2(tip-Vector2(57,17),Vector2(114,34)),GOLD,14,BROWNS,2)
		_txt("移动"+R.CLASSES[data.team[slot]].name,tip,17,BROWNS)
		_poly(tip,[Vector2(-10,16),Vector2(10,16),Vector2(0,27)],GOLD)
	if p.hint==2 and available and host.cells[slot]!=data.target:
		var corners:=PackedVector2Array()
		var point:=Garden.spot(data.target,0.085)
		for corner in [Vector3(-1,0,-1),Vector3(1,0,-1),Vector3(1,0,1),Vector3(-1,0,1),Vector3(-1,0,-1)]:
			corners.append(cam.unproject_position(point+corner*0.44))
		draw_colored_polygon(corners,Color("ffe78977"))
		draw_polyline(corners,DEEP,8,true)
		draw_polyline(corners,GOLD,5,true)
		var there:=cam.unproject_position(point)
		_leaf(there,1.13+pulse*0.12,GOLD)
	if host.held>=0:
		for key:Vector3i in p.tried:
			if key.x!=host.held: continue
			var cell:=Vector2i(key.y,key.z)
			if cell in host.cells or cell==host.preview_cell: continue
			var pos:=cam.unproject_position(Garden.spot(cell,0.08))
			draw_circle(pos,13,DEEP)
			if p.tried[key]==0:
				for side in [-1,1]: draw_line(pos+Vector2(-5,side*5),pos+Vector2(5,-side*5),RED,3,true)
			else: _leaf(pos,0.48,STAMP[p.tried[key]])

func _puzzle_setup() -> void:
	var p=host.puzzle
	var data:Dictionary=p.stage()
	var used:int=p.moved(host.cells)
	var record:Dictionary=p.records[p.index]
	_button(LIST_BOOK,"棋谜题册    F7",false,true,21)
	_panel(DEMO,Color("564582") if DEMO.has_point(host.pointer) else LILAC_DARK,18,LILAC,2)
	_glass(Vector2(1061,61),0.9)
	_txt("观看败局",Vector2(1152,49),21,PAPER)
	_txt("回看未移动的题面",Vector2(1152,75),15,LILAC)
	_frame(Rect2(34,204,262,356))
	_little_scene(Vector2(165,266),data.scene)
	_txt(data.name,Vector2(165,335),28,GOLD)
	_txt(Puzzle.CHAPTERS[p.index/3]+"   ·   第 %d 题"%(p.index+1),Vector2(165,377),18,SAGE)
	draw_line(Vector2(55,407),Vector2(272,407),QUARTZ,2)
	_leaf(Vector2(75,443),0.61,STAMP[1])
	_txt("挪动一枚后获胜",Vector2(184,443),20,STAMP[1])
	_leaf(Vector2(75,496),0.61,GOLD)
	_txt(Puzzle.objective(p.index),Vector2(181,496),19,GOLD)
	_txt("需同时获胜",Vector2(181,530),16,SAGE,false)
	_frame(Rect2(34,583,262,170))
	_txt("这次挑战",Vector2(165,615),20,SAGE)
	var label:="选择一名伙伴"
	if used>=0: label=R.CLASSES[data.team[used]].name+" 已移动"
	_txt(label,Vector2(165,661),25,TEAL if used<0 else GOLD)
	_txt("已试过 %d 种走法"%p.tried.size(),Vector2(165,716),18,SAGE,false)
	_frame(Rect2(1305,132,262,190))
	_txt("敌方阵容",Vector2(1436,169),23,PAPER)
	for i in 3:
		var role:int=data.foes[i]
		var pos:=Vector2(1355+i*81,225)
		_portrait(pos,role)
		_txt(R.CLASSES[role].name,pos+Vector2(0,43),17,PAPER)
	_txt("夜巡   ·   注意陨星" if data.night else "固定对手",Vector2(1436,300),16,LILAC if data.night else SAGE)
	_frame(Rect2(1305,339,262,304))
	_txt("解题提示",Vector2(1436,378),22,GOLD)
	var lines:Array=data.hint if p.hint else ["拖动蓝方的一名伙伴","只能移到我方空格"]
	for j in 2: _txt(lines[j],Vector2(1436,421+31*j),18,PAPER,false)
	if p.hint:
		_portrait(Vector2(1436,508),data.team[data.slot],1.13)
		var clue:String="金叶标出落点" if p.hint==2 else "试试移动"+R.CLASSES[data.team[data.slot]].name
		if used not in [-1,data.slot]: clue="请先撤回这一步"
		elif host.cells[data.slot]==data.target: clue="已摆到提示位置"
		_txt(clue,Vector2(1436,549),16,TEAL)
	else:
		_txt("提示不影响金叶",Vector2(1436,514),17,TEAL)
	_button(SHOW_CLUE,["提示伙伴","标出落点","收起提示"][p.hint],false,true,20)
	_frame(Rect2(1305,653,262,113))
	var status:="还没有解开"
	if not record.is_empty(): status=("金叶" if record.gold else "绿叶")+"   ·   最佳 %.2f 秒"%(record.ticks/60.0)
	_txt(status,Vector2(1436,675),17,GOLD if record.get("gold",false) else SAGE)
	_button(BEST_MOVE,"摆出最佳走法",false,not record.is_empty(),19)
	_hint_on_board()

func _report() -> void:
	if not host.puzzle.active():
		super._report()
		return
	if host.phase==0: return
	_battle_report()
	if host.phase!=1: return
	var p=host.puzzle
	var hp:=0
	for i in 3: hp+=host.game.units[i].hp
	var met:bool=p.gold(host.game.count(0),host.game.tick,hp)
	var text:="存活 %d 人"%host.game.count(0)
	match p.stage().goal:
		Puzzle.TIME: text="已用 %.2f 秒"%(host.game.tick/60.0)
		Puzzle.HEALTH: text="剩余 %d 生命"%hp
	_frame(Rect2(34,621,262,123))
	_txt("金叶   ·   "+Puzzle.objective(p.index),Vector2(165,655),19,GOLD)
	_txt(text,Vector2(165,707),22,TEAL if met else RED)

func _bottom() -> void:
	if not host.puzzle.active() or host.phase in [1,2]:
		super._bottom()
		return
	_button(LEAVE_BOOK,"返回远征",false,true,21)
	if host.phase==0:
		var moved:bool=host.puzzle.moved(host.cells)>=0
		_button(REWIND_MOVE,"撤回这一步",false,moved)
		_button(MAIN,"开始验证" if moved else "请先挪动一枚",true,moved,26)
		var info:="拖动一名伙伴   ·   空格开战   ·   Esc 打开题册"
		if moved: info="可继续移动这枚棋子，或撤回后改动另一枚"
		if host.held>=0: info="红叉是这枚棋子试过的败局，松开放置"
		elif host.message!="" and host.clock<host.message_until: info=host.message
		elif host.over>=0:
			var role:int=host.game.units[host.over].role
			var skill:Array=R.TALENTS[role]
			info=R.CLASSES[role].name+"   ·   "+skill[0]+"   ·   "+skill[2 if role in [3,4] else 1]
		_frame(Rect2(979,812,578,54))
		_txt(info,Vector2(1268,839),18,PAPER)
		return
	var won:bool=host.game.result==1
	var label:="再试一次"
	if won: label="下一题" if host.puzzle.index+1<Puzzle.STAGES.size() else "回到题册"
	_button(MAIN,label,true,true,27)
	_button(REVIEW,"时光沙漏   ·   回放",false,true,20)
	if won: _button(REPEAT,"再试本题")
	_button(RESULT_LIST,"选择题目    F7")

func _outcome() -> void:
	if not host.puzzle.active():
		super._outcome()
		return
	var p=host.puzzle
	var last:Dictionary=p.last
	var won:bool=host.game.result==1
	var tint:=GOLD if last.gold else (STAMP[1] if won else RED)
	draw_rect(Rect2(0,0,1600,900),Color("0b1c372e"))
	_frame(Rect2(510,193,580,488),35)
	_txt("第 %d 题   ·   "%(p.index+1)+p.stage().name,Vector2(800,236),23,SAGE)
	draw_circle(Vector2(800,321),54,DEEP)
	draw_arc(Vector2(800,321),52,0,TAU,64,tint,3,true)
	if won:
		_leaf(Vector2(800,321),1.78,tint)
		for j in 8:
			var point:=Vector2(800,321)+Vector2.UP.rotated(j*PI/4+host.clock*0.27)*78
			_star(point,4+2*sin(host.clock*3+j),tint)
	else: _swords(Vector2(800,321),tint,1.66)
	_txt("金叶达成" if last.gold else ("成功破局" if won else "还差一步"),Vector2(800,419),42,tint)
	_txt("金叶目标   ·   "+Puzzle.objective(p.index),Vector2(800,477),21,GOLD)
	_panel(Rect2(549,509,502,63),DEEP,19)
	_txt("%.2f 秒      存活 %d 人      全队余血 %d"%[last.ticks/60.0,last.alive,last.hp],Vector2(800,540),22,PAPER)
	var note:="撤回后再试，拖动时能看到失败的落点"
	if won: note="刷新最佳走法" if p.improved else "已保留原有最佳走法"
	if won and not last.gold: note+="   ·   再试本题争取金叶"
	if p.save_error: note="记录保存失败，请检查本机存储权限"
	_txt(note,Vector2(800,612),19,SAGE if not p.save_error else RED,false)
	_txt("已解开 %d / 9    ·    金叶 %d / 9"%[p.cleared(),p.cleared(true)],Vector2(800,648),17,TEAL)
