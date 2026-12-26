extends "res://wardrobe_view.gd"

const Duel=preload("res://arena.gd")
const ARENA:=Rect2(341,126,100,49)
const ARENA_BACK:=Rect2(1322,65,159,51)
const SIGN:=Rect2(1097,731,358,65)
const PASS:=Rect2(630,570,340,66)
const RETIRE:=Rect2(813,554,233,58)
const RESUME:=Rect2(554,554,233,58)
const LEAVE_ARENA:=Rect2(36,809,256,60)
const REMATCH:=Rect2(1000,809,244,60)
const INKS:=[Color("ffd069"),Color("ffaccc"),Color("bcafff"),Color("7ce6da")]
const JEWELS:=[Color("7cdafa"),Color("85edb6"),Color("ff976d")]
const TEAM_INK:=[Color("64dcff"),Color("ff9487")]
const ROUND_WORDS:=["","蓝方胜","红方胜","平局"]
var arena_state:=[]

func rival_card(i:int) -> Rect2:
	return Rect2(106+351*i,195,334,505)

func arena_tile(pos:Vector2i) -> Rect2:
	return Rect2(541+87*pos.x,205+83*pos.y,82,78)

func arena_hero(i:int) -> Rect2:
	return Rect2(134,228+i*105,342,92)

func arena_badge(i:int) -> Rect2:
	return Rect2(1104,231+i*108,344,94)

func arena_preset(i:int) -> Rect2:
	return Rect2(541+176*i,740,164,48)

func action(p:Vector2) -> String:
	if host.clean or host.taking_photo: return ""
	var a=host.arena
	match host.popup:
		"arena_lobby":
			if ARENA_BACK.has_point(p): return "arena_back"
			for i in 4:
				if rival_card(i).has_point(p): return "arena_start_"+str(i)
			return ""
		"arena_wait","arena_ready":
			if ARENA_BACK.has_point(p): return "arena_back"
			if PASS.has_point(p): return "arena_ready" if host.popup=="arena_wait" else "arena_fight"
			return ""
		"arena_exit":
			if RETIRE.has_point(p): return "arena_quit"
			if RESUME.has_point(p): return "arena_back"
			return ""
		"arena_board":
			if SIGN.has_point(p): return "arena_lock"
			if ARENA_BACK.has_point(p): return "arena_back"
			for i in 5:
				if arena_hero(i).has_point(p): return "arena_hero_"+str(i)
			for i in 3:
				if arena_badge(i).has_point(p) and not a.used(a.turn,i): return "arena_badge_"+str(i)
				if arena_preset(i).has_point(p): return "arena_preset_"+str(i)
			for i in range(18,36):
				if arena_tile(Vector2i(i%6,i/6)).has_point(p): return "arena_cell_"+str(i)
			return ""
	if _has_puzzles() and ARENA.has_point(p): return "arena_open"
	if a.active() and host.phase==3 and not host.review:
		if MAIN.has_point(p): return "arena_next"
		if LEAVE_ARENA.has_point(p): return "arena_back"
		if a.complete() and REMATCH.has_point(p): return "arena_again"
	return super.action(p)

func refresh_frame() -> void:
	if not host.popup.begins_with("arena_"):
		arena_state=[]
		super.refresh_frame()
		return
	var state:=[host.popup,action(host.pointer),host.pressed,host.arena.turn]
	if arena_state!=state:
		arena_state=state
		queue_redraw()

func _presets() -> void:
	super._presets()
	if not _has_puzzles(): return
	_panel(Rect2(ARENA.position+Vector2(0,4),ARENA.size),DEEP,16)
	_panel(ARENA,Color("b45258") if ARENA.has_point(host.pointer) else Color("883e55"),16,GOLD,2)
	_txt("擂台 F9",ARENA.get_center(),19,PAPER)

func _cup(p:Vector2,s:float) -> void:
	draw_set_transform(p,0,Vector2.ONE*s)
	for k in [-1,1]:
		draw_arc(Vector2(k*14,-7),11,0,TAU,24,GOLD,5,true)
		_star(Vector2(k*32,-19),5,PAPER)
	_panel(Rect2(-4,4,8,16),GOLD,3)
	_panel(Rect2(-16,17,32,7),Color("ed9335"),3)
	_poly(Vector2.ZERO,[Vector2(-19,-20),Vector2(19,-20),Vector2(14,1),Vector2(0,12),Vector2(-14,1)],GOLD)
	_panel(Rect2(-21,-23,42,6),PAPER,3)
	_star(Vector2(0,-6),11,Color("bb5d2b"),5)
	draw_set_transform(Vector2.ZERO)

func _insignia(p:Vector2,id:int,s:=1.0) -> void:
	var c:Color=JEWELS[id]
	draw_set_transform(p,0,Vector2.ONE*s)
	for k in [-1,1]:
		_poly(Vector2.ZERO,[Vector2(k*16,9),Vector2(k*24,32),Vector2(k*13,29),Vector2(k*7,38),Vector2(0,14)],c.darkened(0.27))
	draw_circle(Vector2.ZERO,27,DEEP)
	draw_circle(Vector2.ZERO,24,c)
	draw_circle(Vector2.ZERO,20,INK)
	if id==0:
		_shield(Vector2.ZERO,c,1.04)
	elif id==1:
		for i in 3:
			var v:=Vector2(15-4*i,-13+9*i)
			_poly(v,[Vector2.ZERO,Vector2(-29+4*i,3),Vector2(-24+4*i,9),Vector2(-6,6)],c)
	else:
		_poly(Vector2.ZERO,[Vector2(-14,5),Vector2(-10,-10),Vector2(-5,-5),Vector2(1,-17),Vector2(13,0),Vector2(10,11),Vector2(0,16),Vector2(-11,11)],c)
		_star(Vector2(0,6),9,PAPER)
	draw_set_transform(Vector2.ZERO)

func _arena_art(center:Vector2,i:int) -> void:
	var sky:Color=[Color("e79a59"),Color("e889a2"),Color("474690"),Color("337987")][i]
	var ink:Color=INKS[i]
	_panel(Rect2(center-Vector2(148,104),Vector2(296,208)),sky,20)
	var sun:=center+Vector2(-98,-59)
	if i!=Duel.LOCAL: draw_circle(sun,27,Color("fff0b7"))
	if i==2: draw_circle(sun+Vector2(10,-9),25,sky)
	for j in 19:
		var dot:=center+Vector2((j*j*31+j*97+i*73)%260-130,(j*43)%84-89)
		if i==Duel.LOCAL or dot.distance_to(sun)>35:
			_star(dot,3+j%4,Color(PAPER,0.83),4)
	for k in [-1,1]:
		var point:=center+Vector2(82*k,0)
		_poly(point,[Vector2(-65,72),Vector2(0,-14),Vector2(65,72)],sky.darkened(0.24))
		_poly(point,[Vector2(-21,13),Vector2(0,-14),Vector2(21,13),Vector2(5,6),Vector2(0,12)],ink)
	if i==0:
		var hub:=center+Vector2(103,-14)
		_poly(hub,[Vector2(-16,70),Vector2(-8,-6),Vector2(8,-6),Vector2(16,70)],PAPER)
		_panel(Rect2(hub+Vector2(-5,33),Vector2(10,23)),BROWNS,5)
		for blade in 4:
			var v:=Vector2.UP.rotated(blade*PI/2+0.56)
			draw_line(hub,hub+v*41,BROWNS,4,true)
			_poly(hub,[v*8,v*40,v*40+v.orthogonal()*12,v*18+v.orthogonal()*9],Color("bf5141"))
		draw_circle(hub,7,GOLD)
	elif i==1:
		draw_line(center+Vector2(139,-89),center+Vector2(78,-48),BROWNS,6,true)
		for j in 5:
			var bud:=center+Vector2(130-j*13,-79+j*8+(j%2)*15)
			for n in 5: draw_circle(bud+Vector2.UP.rotated(n*TAU/5)*8,8,Color("ffe1e9"))
			draw_circle(bud,5,GOLD)
	elif i==2:
		for j in 2:
			var lamp:=center+Vector2(88+j*38,-57+j*31)
			draw_line(Vector2(lamp.x,center.y-104),lamp+Vector2(0,36),GOLD,2,true)
			draw_circle(lamp,21,Color("ffda7e2a"))
			_panel(Rect2(lamp-Vector2(12,17),Vector2(24,34)),Color("ff9367"),10,GOLD,2)
			_star(lamp,9,PAPER)
			_diamond(lamp+Vector2(0,35),GOLD,0.4)
	_panel(Rect2(center+Vector2(-148,46),Vector2(296,58)),sky.darkened(0.39),20)
	for k in [-1,1]:
		for j in 3:
			var dot:=center+Vector2(k*(64+j*29),67-j*8)
			draw_circle(dot,23,sky.darkened(0.39))
			if i==1:
				for n in 5: draw_circle(dot+Vector2.UP.rotated(n*TAU/5)*9,7,PAPER)
				draw_circle(dot,5,GOLD)
			else: _star(dot,7+3*j,ink,4)
	if i==Duel.LOCAL:
		for team in 2:
			var p:=center+Vector2(-60+120*team,1)
			draw_circle(p,46,TEAM_INK[team])
			_portrait(p,[0,4][team],1.88)
		_swords(center+Vector2(0,53),GOLD,1.2)
	else:
		draw_circle(center,68,Color(DEEP,0.25))
		draw_circle(center,63,ink)
		_portrait(center,[2,3,4][i],2.62)
		_cup(center+Vector2(0,68),0.91)

func _arena_lobby() -> void:
	var a=host.arena
	_frame(Rect2(64,37,1472,825),33)
	_cup(Vector2(145,90),1.04)
	_txt("双星擂台",Vector2(284,89),36,GOLD)
	_txt("单人挑战擂主，或与身边的朋友同机对战",Vector2(842,92),23,PAPER)
	_button(ARENA_BACK,"返回   Esc",false,true,19)
	_txt("每场打满三局   ·   胜一局得一分   ·   平局双方不得分",Vector2(800,151),20,SAGE,false)
	var tags:=["双锋突进","治疗续航","远程集火","轮流布阵"]
	var tips:=["斧卫抢占前线","花医持续为队友回血","远程伙伴逐个击破","交接时自动遮住阵容"]
	for i in 4:
		var r:=rival_card(i)
		var x:=r.get_center().x
		var tint:Color=INKS[i]
		var hot:=r.has_point(host.pointer)
		_panel(r,DEEP.lerp(tint,0.14 if hot else 0.04),24,tint if hot else Color("4e7181"),3 if hot else 2)
		_arena_art(Vector2(x,317),i)
		_txt(Duel.NAMES[i],Vector2(x,462),29,tint)
		_txt(tags[i],Vector2(x,505),21,PAPER)
		_txt(tips[i],Vector2(x,541),18,SAGE,false)
		var line:="两人共用鼠标   ·   无需联网"
		if i!=Duel.LOCAL:
			line="尚未获胜" if not a.wins[i] else "已胜 %d 场"%a.wins[i]+("   ·   三局全胜" if a.sweeps[i] else "")
		_txt(line,Vector2(x,586),18,GOLD if i!=Duel.LOCAL and a.wins[i] else SAGE)
		_panel(Rect2(x-140,621,280,56),GOLD if hot else tint,16)
		_txt("开始双人对战" if i==Duel.LOCAL else "挑战擂主",Vector2(x,649),22,DEEP)
	for i in 3: _insignia(Vector2(208+i*70,768),i,0.86)
	_txt("双方各有三枚徽章，每局给一名伙伴佩戴一枚，用过的徽章本场不能再用。",Vector2(935,757),21,PAPER)
	var note:="五名伙伴自由出战，保留装扮。远征养成、灵兽和战术不生效。"
	if a.save_error: note="擂台战绩保存失败，请检查存储权限"
	_txt(note,Vector2(935,801),18,RED if a.save_error else SAGE,false)

func _draft_grid() -> void:
	var a=host.arena
	var turn:int=a.turn
	var ally_plan:Dictionary=a.plans[turn]
	var tint:Color=TEAM_INK[turn]
	_panel(Rect2(528,192,544,522),DEEP,21)
	for y in 6:
		for x in 6:
			var pos:=Vector2i(x,y)
			var square_box:=arena_tile(pos)
			var p:=square_box.get_center()
			var lower:=y>=3
			var side:=turn if lower else 1-turn
			if not lower and a.local():
				_panel(square_box,Color("264959") if (x+y)%2 else Color("203f52"),12)
				_star(p,6,Color("4a7285"))
				continue
			var plan:Dictionary=ally_plan if lower else a.plans[1]
			var index:int=plan.cells.find(pos if lower else Duel.opposite(pos))
			var selected:bool=lower and index==a.selected
			var hot:bool=lower and square_box.has_point(host.pointer)
			var fill:Color=[Color("bae9ea"),Color("91d2df"),Color("ffdfb9"),Color("f4bc9b")][2*side+(x+y)%2]
			_panel(square_box,GOLD if selected else (fill.lightened(0.18) if hot else fill),12,PAPER if hot or selected else Color.TRANSPARENT,3)
			if index<0:
				if hot:
					_portrait(p,ally_plan.team[a.selected],0.87)
				else: draw_circle(p,5 if lower else 3,Color(INK,0.27))
				continue
			var role:int=plan.team[index]
			_portrait(p-Vector2(0,10),role,1.03)
			_txt(R.CLASSES[role].name,p+Vector2(0,22),16,INK)
			if index==plan.bearer: _insignia(p+Vector2(24,-20),plan.badge,0.48)
	if a.local():
		_panel(Rect2(589,287,422,76),DEEP,21)
		_txt("对方阵容保密   ·   开战时揭晓",Vector2(800,325),22,SAGE)
	var enemy:Dictionary=a.plans[1]
	var caption:="双方独立布阵，左右位置保持不变"
	if not a.local():
		caption=Duel.NAMES[a.opponent]+"   ·   "+R.CLASSES[enemy.team[enemy.bearer]].name+"佩戴"+Duel.BADGES[enemy.badge]
	_txt(caption,Vector2(800,166),20,SAGE)
	for i in 3:
		_button(arena_preset(i),Duel.PRESETS[i]+"阵",false,true,19)
	_txt("点下半场伙伴，再点空格移动或点左侧伙伴换人",Vector2(800,826),17,tint)

func _arena_draft() -> void:
	var a=host.arena
	var plan:Dictionary=a.plans[a.turn]
	var role:int=plan.team[a.selected]
	var tint:Color=TEAM_INK[a.turn]
	var bearer:int=plan.team[plan.bearer]
	_frame(Rect2(63,36,1474,827),34)
	_cup(Vector2(141,92),0.9)
	_txt("双星擂台",Vector2(274,89),33,GOLD)
	_txt("第 %d / 3 局"%(a.round_index+1),Vector2(503,92),23,PAPER)
	_panel(Rect2(631,61,338,60),DEEP,23)
	_txt("蓝方   %d"%a.scores[0],Vector2(713,91),23,TEAM_INK[0])
	_swords(Vector2(800,91),GOLD,0.9)
	_txt("%d   红方"%a.scores[1],Vector2(887,91),23,TEAM_INK[1])
	_txt(("蓝方" if not a.turn else "红方")+"正在布阵",Vector2(1157,91),23,tint)
	_button(ARENA_BACK,"退出   Esc",false,true,19)
	_frame(Rect2(106,145,397,668),25)
	_txt("选择伙伴",Vector2(215,186),24,GOLD)
	_txt("当前  ·  "+R.CLASSES[role].name,Vector2(399,186),19,tint)
	for i in 5:
		var r:=arena_hero(i)
		var y:=r.get_center().y
		var slot_index:int=plan.team.find(i)
		var chosen:bool=i==role
		var edge:Color=tint if chosen or r.has_point(host.pointer) else Color("325965")
		var label:="已选" if chosen else ("换位" if slot_index>=0 else "换上")
		_panel(r,DEEP.lerp(tint,0.14 if chosen else 0.03),17,edge,3 if chosen else 1)
		_portrait(Vector2(175,y),i,1.23)
		_txt(R.CLASSES[i].name+"   ·   "+R.TALENTS[i][0],Vector2(292,y-16),18,PAPER)
		_txt(["每次减伤 4","第三箭伤害翻倍","残血时伤害提高","攻击时治疗队友","伤害溅射到邻格"][i],Vector2(291,y+15),16,SAGE,false)
		_txt(label,Vector2(434,y),18,GOLD if chosen else (tint if slot_index>=0 else SAGE))
	_txt("「换位」让两名场上伙伴交换位置",Vector2(305,772),17,SAGE,false)
	_draft_grid()
	_frame(Rect2(1083,145,387,430),25)
	_txt("选择徽章",Vector2(1198,187),24,GOLD)
	_txt("每枚限用一局",Vector2(1369,187),17,SAGE)
	for i in 3:
		var r:=arena_badge(i)
		var y:=r.get_center().y
		var used:bool=a.used(a.turn,i)
		var active:bool=plan.badge==i
		var c:Color=SAGE if used else JEWELS[i]
		var hot:bool=not used and r.has_point(host.pointer)
		_panel(r,DEEP.lerp(c,0.13 if active or hot else 0.0),17,c if active or hot else Color("385668"),3 if active else 1)
		_insignia(Vector2(1150,y-4),i,0.98)
		_txt(Duel.BADGES[i],Vector2(1232,y-15),21,c)
		_txt(Duel.EFFECTS[i],Vector2(1282,y+16),17,PAPER if not used else SAGE,false)
		var line:String="已用" if used else ("给"+R.CLASSES[bearer].name if active else "可用")
		_txt(line,Vector2(1387,y-14),17,c)
	_frame(Rect2(1083,589,387,119),21)
	var spec:=Duel.spec_for(role,plan.badge if plan.bearer==a.selected else -1)
	_txt("点徽章交给"+R.CLASSES[role].name,Vector2(1276,625),21,tint)
	_txt("生命 %d   ·   攻击 %d   ·   间隔 %.2f 秒"%[spec.hp,spec.damage,spec.period/60.0],Vector2(1276,669),17,PAPER)
	_button(SIGN,"锁定布阵" if a.local() else "开始挑战",true,true,24)
	_txt("本局   ·   "+R.CLASSES[bearer].name+"佩戴"+Duel.BADGES[plan.badge],Vector2(1276,826),18,JEWELS[plan.badge])

func _arena_cover() -> void:
	var a=host.arena
	draw_rect(Rect2(0,0,1600,900),Color("10293d"))
	for j in 85:
		var p:=Vector2(50+j*123%1500,55+(j*j*61)%790)
		_star(p,2+j%5,Color(INKS[j%4],0.39),4)
	_frame(Rect2(368,185,864,530),39)
	if host.popup=="arena_exit":
		_cup(Vector2(800,287),1.56)
		_txt("退出这场擂台赛？",Vector2(800,383),38,GOLD)
		_txt("本场比分和布阵将清空，原远征会恢复。",Vector2(800,465),23,PAPER)
		_button(RESUME,"继续比赛",true)
		_button(RETIRE,"退出擂台")
		return
	var ready:bool=host.popup=="arena_ready"
	var tint:Color=GOLD if ready else TEAM_INK[a.turn]
	var name_tag:="蓝方" if a.turn==0 else "红方"
	_button(ARENA_BACK,"退出   Esc",false,true,19)
	_cup(Vector2(800,279),1.59)
	_txt("同机双人    ·    第 %d 局"%(a.round_index+1),Vector2(800,354),22,SAGE)
	_txt("双方已锁定" if ready else "请将鼠标交给"+name_tag,Vector2(800,421),39,tint)
	_txt("请两位玩家一起观看战斗" if ready else "请另一位玩家暂时移开视线，布阵完成后再交接",Vector2(800,496),22,PAPER)
	_button(PASS,"揭晓阵容并开战" if ready else name_tag+"准备好了",true,true,24)

func _report() -> void:
	var a=host.arena
	if not a.active():
		super._report()
		return
	_battle_report()
	for side in 2:
		var plan:Dictionary=a.plans[side]
		var x:=34+1270*side
		var y:=212
		_frame(Rect2(x,y-58,262,116),22)
		_insignia(Vector2(x+50,y-4),plan.badge,1.06)
		_txt(R.CLASSES[plan.team[plan.bearer]].name+"   ·   "+Duel.BADGES[plan.badge],Vector2(x+164,y-17),20,JEWELS[plan.badge])
		_txt(Duel.EFFECTS[plan.badge],Vector2(x+165,y+21),16,PAPER)
	if host.phase!=3:
		_frame(Rect2(338,30,226,64))
		_txt("比分    %d    ·    %d"%a.scores,Vector2(451,62),22,GOLD)
		_frame(Rect2(1022,30,226,64))
		_txt(Duel.NAMES[a.opponent],Vector2(1135,62),22,INKS[a.opponent])

func _bottom() -> void:
	var a=host.arena
	if not a.active() or host.phase!=3:
		super._bottom()
		return
	_button(LEAVE_ARENA,"返回远征" if a.complete() else "退出本场",false,true,21)
	_button(REVIEW,"时光沙漏   ·   回放",false,true,20)
	_button(MAIN,"选择对手" if a.complete() else "下一局",true,true,25)
	if a.complete(): _button(REMATCH,"再赛一场",false,true,21)

func _score_lines(at:Vector2,gap:float) -> void:
	var a=host.arena
	for i in Duel.ROUNDS:
		var y:=at.y+i*gap
		_panel(Rect2(at.x-239,y-24,478,48),DEEP,14)
		_txt("第 %d 局"%(i+1),Vector2(at.x-185,y),17,SAGE)
		if i>=a.results.size():
			_txt("等待开战",Vector2(at.x,y),17,SAGE,false)
			continue
		var item:Dictionary=a.results[i]
		var hue:Color=[PAPER,TEAM_INK[0],TEAM_INK[1],GOLD][item.winner]
		for side in 2:
			var badge:int=item.badges[side]
			var x:=at.x-125+192*side
			_insignia(Vector2(x,y-2),badge,0.54)
			_txt(Duel.BADGES[badge],Vector2(x+39,y),16,JEWELS[badge])
		_txt(ROUND_WORDS[item.winner],Vector2(at.x,y),20,hue)
		_txt("%.2f 秒"%(item.ticks/60.0),Vector2(at.x+191,y),16,SAGE,false)

func _outcome() -> void:
	var a=host.arena
	if not a.active():
		super._outcome()
		return
	draw_rect(Rect2(0,0,1600,900),Color("09193366"))
	_frame(Rect2(496,128,608,619),36)
	_txt(Duel.NAMES[a.opponent]+"   ·   第 %d 局"%a.results.size(),Vector2(800,177),23,SAGE)
	_cup(Vector2(800,253),1.42)
	var title:String=ROUND_WORDS[host.game.result]
	if a.complete():
		title="整场平局" if a.scores[0]==a.scores[1] else ("蓝方夺冠" if a.scores[0]>a.scores[1] else "红方夺冠")
	_txt(title,Vector2(800,334),42,GOLD)
	_txt("蓝方    %d"%a.scores[0],Vector2(688,403),30,TEAM_INK[0])
	_swords(Vector2(800,403),GOLD,1.14)
	_txt("%d    红方"%a.scores[1],Vector2(912,403),30,TEAM_INK[1])
	_score_lines(Vector2(800,483),58)
	var note:="还剩 %d 局   ·   已用过的徽章不能再选"%(3-a.results.size())
	if a.complete():
		note="三局结束   ·   选择对手或再赛一场"
		if not a.local() and a.scores[0]>a.scores[1]:
			note=("三局全胜" if a.scores[0]==3 else "挑战成功")+"   ·   累计获胜 %d 场"%a.wins[a.opponent]
	if a.save_error: note="本机擂台战绩保存失败"
	_txt(note,Vector2(800,681),20,RED if a.save_error else GOLD)

func _compare() -> void:
	var a=host.arena
	if not a.active():
		super._compare()
		return
	_frame(Rect2(1290,125,280,597),23)
	_txt("双星擂台",Vector2(1430,175),26,GOLD)
	_txt("第 %d 局   ·   "%(a.round_index+1)+ROUND_WORDS[host.review.original.result],Vector2(1430,225),22,PAPER)
	for i in 2:
		var plan:Dictionary=a.plans[i]
		var y:=293+i*181
		var role:int=plan.team[plan.bearer]
		_txt(("蓝方" if i==0 else "红方")+"   ·   "+R.CLASSES[role].name,Vector2(1430,y),20,TEAM_INK[i])
		_insignia(Vector2(1370,y+60),plan.badge,0.88)
		_txt(Duel.BADGES[plan.badge],Vector2(1464,y+60),22,JEWELS[plan.badge])
		_txt(Duel.EFFECTS[plan.badge],Vector2(1430,y+116),17,PAPER,false)
	_txt("比分   %d    ·    %d"%a.scores,Vector2(1430,668),25,GOLD)

func _draw() -> void:
	if not is_instance_valid(host): return
	if not host.popup.begins_with("arena_"):
		super._draw()
		return
	draw_rect(Rect2(0,0,1600,900),Color("091933d9"))
	match host.popup:
		"arena_lobby": _arena_lobby()
		"arena_board": _arena_draft()
		_: _arena_cover()
