extends "res://hud.gd"
const Trek = preload("res://expedition.gd")
const BROWNS := Color("693c23")
const LIME := Color("a5ed7b")
const LILAC := Color("c8b6ff")
const COLORS := [Color("348fe9"),Color("945fee"),Color("537296"),Color("48bd7e"),Color("fc7745"),Color("d44352"),Color("75c7e8"),Color("496bb3")]
const MODE := Rect2(26,126,98,49)
const TRIAL := Rect2(131,126,106,49)
const RESET := Rect2(54,642,216,49)
const BONDS := Rect2(34,730,256,52)
const JOURNAL := Rect2(1323,551,226,51)
const PAUSE := Rect2(605,810,58,58)
const RAIN := Rect2(352,810,221,58)
const THUNDER := Rect2(969,810,221,58)
const ICE := Rect2(1210,810,207,58)
const CLOSE := Rect2(1138,177,120,46)
const BUY := Rect2(683,590,252,64)
const SWAP := Rect2(953,590,246,64)
const RESTART := Rect2(913,627,300,57)
const NORMAL := Rect2(495,514,285,65)
const HARD := Rect2(820,514,285,65)
const AGAIN := Rect2(653,549,294,63)
const LEAVE := Rect2(673,631,254,48)
const WIN_DRILL:=Rect2(526,631,253,48)
const WIN_SNOW:=Rect2(821,631,253,48)

func row(i:int, inside:=false) -> Rect2:
	return Rect2(360,251+i*79,278,70) if inside else Rect2(42,266+i*71,240,64)

func card(i:int) -> Rect2:
	return Rect2(338+i*315,319,294,314)

func slot(i:int) -> Rect2:
	return Rect2(683+i*177,586,166,70)

func action(p: Vector2) -> String:
	var trip=host.trip
	if host.popup!="":
		match host.popup:
			"camp":
				for i in 5:
					if row(i,true).has_point(p): return "hero"+str(i)
				if host.swapping:
					for i in 3:
						if slot(i).has_point(p): return "slot"+str(i)
				else:
					if not trip.side_mode() and BUY.has_point(p) and trip.levels[host.selected]<4: return "buy"
					if SWAP.has_point(p) and host.selected not in trip.team and trip.levels[host.selected]>0: return "swap"
				if CLOSE.has_point(p): return "back"
			"gifts":
				for i in 3:
					if card(i).has_point(p): return "gift"+str(i)
			"bonds":
				if CLOSE.has_point(p): return "back"
			"journal":
				if RESTART.has_point(p): return "reset_trip"
				if CLOSE.has_point(p): return "back"
			"trial_help":
				if AGAIN.has_point(p) or CLOSE.has_point(p): return "back"
			"leave_trial":
				if NORMAL.has_point(p): return "leave"
				if HARD.has_point(p): return "back"
			"restart":
				if NORMAL.has_point(p): return "normal"
				if HARD.has_point(p) and trip.clears>0: return "hard"
				if LEAVE.has_point(p): return "back"
			"victory":
				if AGAIN.has_point(p): return "reset_trip"
				if WIN_DRILL.has_point(p): return "mode"
				if WIN_SNOW.has_point(p): return "snow_map"
		if host.popup=="gifts" and LEAVE.has_point(p):
			return "mode"
		return ""
	if host.phase==0:
		if MODE.has_point(p): return "mode"
		if host.on_trip:
			if not trip.side_mode() and TRIAL.has_point(p): return "trial"
			for i in 5:
				if row(i).has_point(p): return "hero"+str(i)
			if RESET.has_point(p): return "deploy"
			if BONDS.has_point(p): return "bonds"
			if JOURNAL.has_point(p): return "journal"
			if p.x<315: return ""
	if host.phase==1:
		if PAUSE.has_point(p): return "pause"
		if host.on_trip and not host.paused and host.game.casts>0:
			if RAIN.has_point(p): return "rain"
			if THUNDER.has_point(p): return "thunder"
			if host.game.ice and ICE.has_point(p): return "ice"
	return super.action(p)

func _button(r: Rect2, line: String, gold:=false, enabled:=true, sz:=21) -> void:
	var hot:bool=enabled and r.has_point(host.pointer) and host.held<0
	var pressed:bool=hot and host.pressed!=""
	var base:=Color("ffc352") if gold else Color("27586a")
	if not enabled: base=Color("274151")
	_panel(Rect2(r.position+Vector2(0,4),r.size),Color("653b28") if gold and enabled else DEEP,16)
	if pressed: r.position.y+=3
	_panel(r,base.lightened(0.12) if hot else base,16,Color("fff2b6") if gold and enabled else (TEAL if hot else Color("477085")),2)
	var ink:=BROWNS if gold else PAPER
	_txt(line,r.get_center(),sz,ink if enabled else Color("8eacb5"))

func _money(p: Vector2) -> void:
	draw_circle(p,14,Color("a95923"))
	draw_circle(p-Vector2(0,2),12,GOLD)
	draw_circle(p-Vector2(0,2),9,Color("e68a28"))
	_star(p-Vector2(0,2),8,Color("fff192"),5)
	_txt(str(host.trip.coins),p+Vector2(33,-2),25,GOLD)

# Mini portraits mirror the head shapes of the six board pieces.
func _portrait(p: Vector2, role: int, s:=1.0) -> void:
	draw_set_transform(p,0,Vector2.ONE*s)
	var color:Color=COLORS[role]
	draw_circle(Vector2.ZERO,22,DEEP)
	draw_circle(Vector2(0,-1),20,color)
	draw_circle(Vector2(0,3),15,Color("ffdbac"))
	for k in [-1,1]:
		draw_circle(Vector2(k*6,5),2.1,INK)
		draw_circle(Vector2(9*k,9),1.9,Color("fc946c"))
	draw_arc(Vector2(0,8),2.4,0,PI,10,BROWNS,1.4,true)
	match role:
		R.GUARD:
			_panel(Rect2(-20,-17,40,15),color,7)
			draw_line(Vector2(-19,-3),Vector2(19,-3),GOLD,3)
			_star(Vector2(0,-7),7,PAPER,5)
			for k in [-1,1]:
				draw_line(Vector2(0,-17),Vector2(k*6,-24),LIME,5,true)
		R.RANGER:
			_poly(Vector2.ZERO,[Vector2(-18,-4),Vector2(5,-26),Vector2(16,-4)],color)
			draw_line(Vector2(-23,-5),Vector2(23,-5),LILAC,6,true)
			_star(Vector2(0,-8),8,GOLD,5)
		R.AXE:
			_panel(Rect2(-20,-18,40,16),color,7)
			for k in [-1,1]:
				_poly(Vector2.ZERO,[Vector2(k*12,-10),Vector2(k*23,-22),Vector2(k*20,-5)],PAPER)
			_star(Vector2(0,-7),8,GOLD)
		R.BLOOM:
			for j in 5:
				var dot:=Vector2(-16+j*8,abs(j-2)*3-14)
				draw_circle(dot,6,Color("ffa8cd") if j%2==0 else PAPER)
				draw_circle(dot,2.4,GOLD)
		R.EMBER:
			for k in [-1,1]:
				_poly(Vector2.ZERO,[Vector2(k*19,-25),Vector2(k*4,-10),Vector2(k*20,-2)],color)
			_star(Vector2(0,-8),9,GOLD)
		R.HARE:
			for k in [-1,1]:
				draw_line(Vector2(6*k,-13),Vector2(10*k,-27),PAPER,10,true)
				draw_line(Vector2(7*k,-16),Vector2(10*k,-25),Color("ffadb9"),4,true)
			draw_line(Vector2(-17,-7),Vector2(17,-7),color,7)
			_star(Vector2(0,-8),7,PAPER)
		R.STAG:
			for k in [-1,1]:
				draw_polyline(PackedVector2Array([Vector2(6*k,-10),Vector2(15*k,-18),Vector2(15*k,-27)]),GOLD,5,true)
				draw_line(Vector2(14*k,-18),Vector2(23*k,-23),GOLD,5,true)
			_star(Vector2(0,-8),9,TEAL)
		R.KING:
			_panel(Rect2(-24,-19,48,17),color,8)
			for j in 3: draw_circle(Vector2(-14+14*j,-10),4,PAPER)
			_star(Vector2(0,-19),10,GOLD,5)
	draw_set_transform(Vector2.ZERO)

func _roster(inside: bool) -> void:
	var trip=host.trip
	for hero in 5:
		var r:=row(hero,inside)
		var lv:int=trip.levels[hero]
		var active:bool=hero in trip.team
		var hot:bool=(r.has_point(host.pointer) and host.held<0 and (inside or host.popup=="")) or (inside and hero==host.selected)
		var c:=Color("215463") if active else Color("193743")
		_panel(r,c.lightened(0.12) if hot else c,14,GOLD if hot else Color("47707b"),2)
		var center:=r.position+Vector2(35,r.size.y*0.5)
		_portrait(center,hero,0.93)
		var badge:="出战" if active else ("候补" if lv>0 else "招募")
		var label: String=R.CLASSES[hero].name
		_txt(label,center+Vector2(61,-10),19,PAPER)
		_txt("等级 %d"%lv if lv else "4 金币",center+Vector2(61,13),16,SAGE,false)
		var btn:=r.end-Vector2(47,r.size.y*0.5)
		_panel(Rect2(btn-Vector2(34,16),Vector2(68,32)),Color("122e3e"),13)
		_txt(badge,btn,17,TEAL if active else (GOLD if lv==0 else SAGE))

func _presets() -> void:
	if not host.on_trip:
		_button(MODE,"返回远征",false,true,20)
		super._presets()
		return
	var trial:bool=host.trip.trial_wave>0
	var snow:bool=host.trip.snow_stage>=0
	_button(MODE,"返回远征" if snow else ("退出试炼" if trial else "演练场"),false,true,20)
	if snow:
		_frame(TRIAL,16)
		_txt("雪星 %d / 18"%host.trip.book.stars(),TRIAL.get_center(),18,GOLD)
	elif trial:
		_frame(TRIAL,16)
		_txt("最高 %d 波"%host.trip.book.best,TRIAL.get_center(),18,GOLD)
	else:
		_button(TRIAL,"无尽试炼",true,true,20)
	_frame(Rect2(26,194,272,518))
	_txt("伙伴营地",Vector2(105,229),24)
	if trial or snow: _txt("自由换人",Vector2(235,230),18,TEAL)
	else: _money(Vector2(217,230))
	_roster(false)
	_button(RESET,"恢复初始站位",false,true,19)
	_button(BONDS,"已激活羁绊   ·   %d"%host.trip.bonds(host.trip.team).size(),true,true,20)

func _report() -> void:
	if not host.on_trip:
		super._report()
		return
	var trip=host.trip
	var wave:Dictionary=trip.wave_data()
	if host.phase==0:
		_frame(Rect2(1305,212,262,415))
		_txt(wave.name,Vector2(1436,254),28,GOLD)
		if trip.snow_stage>=0:
			var count:int=Trek.Snow.active(trip.snow_stage,host.cells)
			_txt("已激活符文   %d / %d"%[count,wave.tiles.size()],Vector2(1436,299),19,TEAL)
		elif trip.trial_wave>0:
			var tag:="菇王来袭" if trip.trial_wave%5==0 else "遭遇战"
			_txt(("夜巡  ·  " if trip.night else "白昼  ·  ")+tag,Vector2(1436,299),20,LILAC if trip.night else TEAL)
		else:
			draw_line(Vector2(1344,300),Vector2(1528,300),Color("698c8e"),4,true)
			for i in 6:
				var dot:=Vector2(1344+i*36.8,300)
				var current:bool=i==trip.stage
				draw_circle(dot,16 if current else 12,DEEP)
				draw_circle(dot,13 if current else 9,GOLD if current else (TEAL if i<trip.stage else Color("446880")))
				if current: _txt(str(i+1),dot,16,INK)
		_txt("敌方阵容",Vector2(1436,341),18,SAGE)
		for i in 3:
			var role:int=wave.foes[i]
			var p:=Vector2(1357+i*79,389)
			_portrait(p,role)
			_txt(R.CLASSES[role].name,p+Vector2(0,40),17,PAPER)
		_panel(Rect2(1325,458,222,72),Color("112f3c"),14)
		for j in 2:
			_txt(wave.tip[j],Vector2(1436,479+j*29),18,PAPER,false)
		var journal:="试炼规则" if trip.trial_wave>0 else "远征手册   ·   祝福 %d"%trip.gifts.size()
		_button(JOURNAL,"雪境地图" if trip.snow_stage>=0 else journal,false,true,19)
		if trip.losses>0:
			_frame(Rect2(1314,754,244,44))
			_txt("重试加成   +%d%%"%mini(32,trip.losses*8),Vector2(1436,776),19,LIME)
		return
	_battle_report()

func _battle_report() -> void:
	for side in 2:
		var x:=34 if side==0 else 1304
		_frame(Rect2(x,295,262,304))
		var team_label:="我方战报" if side==0 else "敌方战报"
		if host.arena.active(): team_label="蓝方战报" if side==0 else "红方战报"
		_txt(team_label,Vector2(x+131,332),24,TEAL if side==0 else RED)
		_txt("伙伴",Vector2(x+60,374),16,SAGE)
		_txt("伤害",Vector2(x+155,374),16,SAGE)
		_txt("治疗",Vector2(x+217,374),16,SAGE)
		for i in 3:
			var u=host.game.units[side*3+i]
			var y:=417+i*64
			_panel(Rect2(x+14,y-26,234,52),DEEP,12)
			_portrait(Vector2(x+42,y),u.role,0.73)
			var label:String="鹿王" if u.role==R.STAG else ("菇王" if u.role==R.KING else u.spec.name)
			_txt(label,Vector2(x+92,y),17,PAPER if u.hp>0 else SAGE)
			_txt(str(u.dealt),Vector2(x+155,y),20,GOLD)
			_txt(str(u.healed),Vector2(x+217,y),19,LIME if u.healed>0 else SAGE)

func _camp() -> void:
	var trip=host.trip
	var i:int=host.selected
	var hero:=R.CLASSES[i] as Dictionary
	var info:Dictionary=trip.ally(i)
	var lv:int=trip.levels[i]
	var cost:int=Trek.PRICE[lv]
	var active:bool=i in trip.team
	_frame(Rect2(320,146,960,581),36)
	_txt("伙伴营地",Vector2(445,201),30)
	if trip.side_mode(): _txt("固定等级  ·  自由换人",Vector2(661,203),20,TEAL)
	else: _money(Vector2(570,203))
	_button(CLOSE,"返回",false,true,20)
	_roster(true)
	_panel(Rect2(666,251,556,405),DEEP,24)
	_portrait(Vector2(746,329),i,2.32)
	_txt(hero.name,Vector2(914,305),33,GOLD)
	_txt(("等级 %d / 4"%lv if lv else "尚未招募")+"   ·   "+("近战" if hero.reach<2 else "远程"),Vector2(925,351),20,SAGE)
	for j in 3:
		var p:=Vector2(762+j*178,422)
		_panel(Rect2(p-Vector2(78,36),Vector2(156,72)),INK,14)
		_txt(["生命","攻击","射程"][j],p-Vector2(0,15),16,SAGE,false)
		_txt(str([info.hp,info.damage,info.reach][j]),p+Vector2(0,13),23)
	var talent:Array=R.MASTERED[i] if info.trained else R.TALENTS[i]
	_txt(talent[0],Vector2(754,509),23,TEAL)
	for j in 2:
		_txt(talent[j+1],Vector2(1005,493+j*31),20,PAPER,false)
	if not host.swapping and info.gear>=0:
		_txt("已装备   "+Trek.Collection.ITEMS[info.gear][0],Vector2(941,558),18,GOLD)
	if host.swapping:
		_txt("选择换下的伙伴，预览新阵容羁绊",Vector2(941,557),18,GOLD)
		for j in 3:
			_button(slot(j),"换下"+R.CLASSES[trip.team[j]].name,false,true,19)
	else:
		var line:=("招募" if lv==0 else "升级")+"   ·   %d 金币"%cost
		if trip.side_mode(): _button(BUY,"固定等级 2",false,false)
		else: _button(BUY,line if cost>0 else "已满级",true,cost>0 and trip.coins>=cost,22)
		_button(SWAP,"正在出战" if active else ("先招募" if lv==0 else "换上阵"),false,lv>0 and not active)
	var note:="升级增加基础生命和攻击的 18%，候补伙伴保留等级"
	if trip.side_mode(): note="可以免费换人，返回远征后恢复原阵容"
	if info.get("rune",-1)>=0: note="当前站位   ·   "+Trek.Snow.LABELS[info.rune]+"   "+Trek.Snow.BUFFS[info.rune]
	if host.swapping:
		note="将鼠标悬停在下方按钮上，可预览换人效果"
		for j in 3:
			if slot(j).has_point(host.pointer):
				var preview:Array=trip.team.duplicate()
				preview[j]=i
				var names:PackedStringArray=[]
				for b in trip.bonds(preview): names.append(Trek.BONDS[b][2])
				note="换人后激活    "+"  ·  ".join(names)
	if host.message!="" and host.clock<host.message_until: note=host.message
	_txt(note,Vector2(800,689),18,SAGE,false)

func _gift_icon(p: Vector2, gift: int, s:=1.0) -> void:
	var c:Color=[LIME,RED,LILAC,GOLD,TEAL,GOLD,GOLD,LIME,RED,LILAC][gift]
	draw_circle(p,s*44,Color("122d3b"))
	draw_arc(p,41*s,0,TAU,64,Color(c,0.6),2,true)
	match gift:
		0,7:
			for j in 6:
				draw_circle(p+Vector2.UP.rotated(j*PI/3)*17*s,10*s,c)
			draw_circle(p,10*s,GOLD)
		1,8:
			_swords(p,c,s*1.35)
		3: _shield(p,c,s*1.8)
		4: _diamond(p,c,s*1.7)
		6:
			draw_circle(p,25*s,Color("f39435"))
			draw_arc(p,25*s,0,TAU,40,GOLD,s*4,true)
			_star(p,17*s,GOLD,5)
		_:
			_star(p,30*s,c,4)
			_star(p+Vector2(17,-17)*s,9*s,PAPER)
			_star(p-Vector2(19,-16)*s,6*s,PAPER)

func _choose_gift() -> void:
	_frame(Rect2(298,185,1004,546),36)
	_txt("选择远征祝福",Vector2(800,241),38,GOLD)
	_txt("已获得 5 金币   ·   选一项带往下一关",Vector2(800,288),21,SAGE)
	for i in 3:
		var r:=card(i)
		var id:int=host.trip.offers[i]
		var g:Array=Trek.GIFTS[id]
		var hot:=r.has_point(host.pointer)
		var c:Color=[TEAL,GOLD,LILAC][i]
		_panel(r,Color("2a5863") if hot else DEEP,22,c if hot else Color("477581"),3)
		var p:=r.get_center()
		_gift_icon(p-Vector2(0,84),id,1.13 if hot else 1.0)
		_txt(g[0],p-Vector2(0,6),27,c)
		_txt(g[1],p+Vector2(0,39),20,PAPER)
		_txt(g[2],p+Vector2(0,70),18,SAGE,false)
		_txt("选  择",p+Vector2(0,118),19,GOLD if hot else c)
	_txt("先去演练场",LEAVE.get_center()+Vector2(0,8),17,TEAL if LEAVE.has_point(host.pointer) else SAGE)
	_txt("选择会自动保存，本次远征内有效",Vector2(800,700),16,SAGE,false)

func _bonds() -> void:
	_frame(Rect2(320,146,960,581),36)
	_txt("伙伴羁绊",Vector2(447,199),30,GOLD)
	_button(CLOSE,"返回")
	_txt("两名伙伴同时出战，效果自动生效",Vector2(818,199),20,SAGE)
	var current:Array=host.trip.bonds(host.trip.team)
	for i in Trek.BONDS.size():
		var bond:Array=Trek.BONDS[i]
		var y:=289+i*84
		var active:=i in current
		_panel(Rect2(355,y-35,890,71),Color("205459") if active else DEEP,18,TEAL if active else INK,2)
		for j in 2:
			var role:int=bond[j]
			_portrait(Vector2(393+j*128,y),role,0.88)
			_txt(R.CLASSES[role].name,Vector2(448+j*128,y),18,PAPER if role in host.trip.team else SAGE)
		_txt(bond[2],Vector2(690,y),22,GOLD if active else PAPER)
		_txt(bond[3],Vector2(943,y),18,PAPER,false)
		_txt("已激活" if active else "未激活",Vector2(1185,y),18,TEAL if active else SAGE)
	_txt("羁绊只强化对应的两位伙伴。换人时可在营地预览效果。",Vector2(800,683),18,SAGE,false)

func _journal() -> void:
	_frame(Rect2(320,146,960,581),36)
	_txt("远征手册",Vector2(447,199),30,GOLD)
	_button(CLOSE,"返回")
	_txt("已通关 %d 次      本轮战斗 %d 场"%[host.trip.clears,host.trip.attempts],Vector2(828,199),20,SAGE)
	_panel(Rect2(363,246,421,417),DEEP,22)
	_txt("作战指南",Vector2(574,287),25,TEAL)
	var tips:=["左键拖动蓝方棋子，Esc 取消","点击营地伙伴可招募、升级或换人","过关得 5 金币，三选一祝福","失利可重试，每次增加 8% 攻击","与生命，最多 32%，过关后清除","战斗 2 秒后可以使用一次战术","Q 春雨回血 32%  ·  E 落雷削血 20%","空格暂停，点击倍速加快战斗","远征进度自动保存在本机"]
	for i in tips.size():
		_txt(tips[i],Vector2(574,335+i*36),18,GOLD if i in [5,6] else PAPER,false)
	_txt("已获祝福",Vector2(1016,273),24)
	if host.trip.gifts.is_empty():
		_txt("第一关获胜后可选一项祝福",Vector2(1022,430),20,SAGE)
	for i in host.trip.gifts.size():
		var id:int=host.trip.gifts[i]
		var y:int=333+56*i
		_gift_icon(Vector2(849,y),id,0.52)
		_txt(Trek.GIFTS[id][0],Vector2(939,y),18,GOLD)
		_txt(Trek.GIFTS[id][1],Vector2(1124,y),17,PAPER,false)
	_button(RESTART,"开始新远征",false,true,20)

func _trial_dialog() -> void:
	if host.popup=="leave_trial":
		_frame(Rect2(421,244,758,401),36)
		_txt("结束本次试炼？",Vector2(800,319),38,GOLD)
		_txt("已通过 %d 波    ·    最高纪录 %d 波"%[host.trip.trial_wave-1,host.trip.book.best],Vector2(800,396),24)
		_txt("保留星砂与纪录，下次从第 1 波开始",Vector2(800,444),21,SAGE)
		_button(NORMAL,"返回远征")
		_button(HARD,"继续试炼",true)
		return
	_frame(Rect2(320,146,960,528),36)
	_txt("无尽试炼",Vector2(453,201),32,GOLD)
	_button(CLOSE,"关闭")
	_txt("最高通过 %d 波"%host.trip.book.best,Vector2(804,201),22,TEAL)
	var rules:=[
		["布阵","五名伙伴全部开放，固定 2 级。每波开战前可免费换人。"],
		["成长","沿用装备和熟练度。试炼不发放金币、祝福或熟练度。"],
		["敌情","敌人逐波增强，每 4 波进入夜巡，每 5 波迎战菇王。"],
		["奖励","每突破一波最高纪录，立即获得 1 星砂。"],
		["退出","失败、平局或退出后结束。下次从第 1 波开始。"]
	]
	for i in rules.size():
		var y:=274+55*i
		_panel(Rect2(360,y-23,880,47),DEEP,14)
		_txt(rules[i][0],Vector2(433,y),20,GOLD if i==3 else TEAL)
		_txt(rules[i][1],Vector2(852,y),20,PAPER,false)
	_button(AGAIN,"返回布阵",true)

func _finish_panel() -> void:
	_frame(Rect2(425,233,750,490),40)
	if host.popup=="victory":
		_star(Vector2(800,308),48,GOLD,5)
		for k in [-1,1]: _star(Vector2(800+k*78,316),22,TEAL)
		_txt("远征通关！",Vector2(800,397),46,GOLD)
		_txt("打过 6 关   ·   共战斗 %d 场   ·   累计通关 %d 次"%[host.trip.attempts,host.trip.clears],Vector2(800,467),23)
		_txt("已解锁荆棘难度，敌方生命和攻击提高 20%",Vector2(800,509),20,SAGE)
		_button(AGAIN,"再来一轮",true)
		_button(WIN_DRILL,"去演练场")
		_button(WIN_SNOW,"雪铃山径")
	else:
		_txt("开始新远征？",Vector2(800,322),37,GOLD)
		_txt("将重置本轮关卡、金币、伙伴等级和祝福",Vector2(800,399),22)
		_txt("保留熟练度、装备、星砂、战绩与通关次数",Vector2(800,445),20,SAGE)
		_button(NORMAL,"萤火  ·  普通",true)
		_button(HARD,"荆棘  ·  困难" if host.trip.clears else "通关后解锁荆棘",false,host.trip.clears>0)
		_button(LEAVE,"取消")


func _effects() -> void:
	super._effects()
	for e in host.support_effects:
		var t:float=host.elapsed-e.time
		var p:Vector2=host.garden.camera.unproject_position(e.world)
		var a:=clampf(1-t*1.6,0,1)
		if a<0.02 and e.type!="heal": continue
		match e.type:
			"heal":
				if t<0.76:
					_txt("+%d"%e.value,p+Vector2(43,-13-92*t),23,LIME,true,5)
					for j in 3: _star(p+Vector2(sin(2*j)*33,18-67*t-10*j),7*a,LIME)
			"rain","wave":
				var c:=TEAL if e.type=="rain" else Color("ff9c41")
				var radius:float=40+t*(645 if e.get("boss",false) else 251)
				draw_set_transform(p,0,Vector2(1,0.71))
				draw_arc(Vector2.ZERO,radius,0,TAU,70,Color(c,a),5*a,true)
				draw_arc(Vector2.ZERO,radius*0.76,0,TAU,70,Color(c,a*0.5),10*a,true)
				draw_set_transform(Vector2.ZERO)
			"thunder":
				var path:=PackedVector2Array([p+Vector2(42,-440),p+Vector2(-9,-206),p+Vector2(34,-218),p+Vector2(-4,-93),p+Vector2(14,-94),p])
				draw_polyline(path,Color(GOLD,a),11*a,true)
				draw_polyline(path,Color(PAPER,a),6*a,true)
				_star(p,43*a,GOLD)

func _bottom() -> void:
	super._bottom()
	if host.phase==1:
		_button(PAUSE,"▶" if host.paused else "Ⅱ",false,true,24)
		if host.paused:
			_frame(Rect2(632,380,336,115))
			_txt("已暂停",Vector2(800,421),31,GOLD)
			_txt("按空格继续",Vector2(800,462),19)
		if host.on_trip:
			var n:int=host.game.casts
			var wait:=maxi(0,ceili((host.game.ready_at-host.game.tick)/60.0))
			var ready:bool=wait==0 and n>0 and not host.paused
			_button(RAIN,"Q   春雨  +32%",false,ready)
			_button(THUNDER,"E   落雷  −20%",true,ready)
			var status:="战术剩余 %d 次"%n if n else "本场战术已用完"
			if n>0 and wait>0: status="蓄力中  %d 秒"%wait
			if host.game.ice:
				_button(ICE,"R   冰封  1.8 秒",false,ready,20)
				_txt("剩余 %d 次"%n if wait==0 or n==0 else "蓄力 %d 秒"%wait,Vector2(1497,841),19,PAPER,true,5)
			else: _txt(status,Vector2(1353,841),21,PAPER,true,5)
	if host.phase==0 and host.on_trip:
		var line:="点左侧伙伴招募或升级"
		if host.trip.side_mode(): line="点击左侧候补伙伴可免费换人"
		if host.trip.snow_stage>=0: line="将棋子拖到发光的符文格上"
		if host.over>=0:
			var role:int=host.game.units[host.over].role
			var skill:Array=R.MASTERED[role] if host.game.units[host.over].spec.trained else R.TALENTS[role]
			line=skill[0]+"   ·   "+skill[2 if role in [3,4] else 1]
			var rune:int=host.game.units[host.over].spec.get("rune",-1)
			if rune>=0: line="已激活   "+Trek.Snow.LABELS[rune]+"   ·   "+Trek.Snow.BUFFS[rune]
		_frame(Rect2(1141,817,422,52),25)
		_txt(line,Vector2(1352,843),18,GOLD if host.over>=0 else PAPER)

func _draw() -> void:
	super._draw()
	if not is_instance_valid(host): return
	if host.popup!="":
		draw_rect(Rect2(0,0,1600,900),Color("071a2ea9"))
		match host.popup:
			"camp": _camp()
			"bonds": _bonds()
			"gifts": _choose_gift()
			"journal": _journal()
			"trial_help","leave_trial": _trial_dialog()
			"victory","restart": _finish_panel()
	if host.save_error:
		_txt("本机存档写入失败，请检查存储权限",Vector2(800,114),21,RED,true,6)

