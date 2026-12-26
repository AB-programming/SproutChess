extends "res://spirit_view.gd"
const REVIEW:=Rect2(364,805,251,62)
const SCRUB:=Rect2(60,750,1480,50)
const PLAY:=Rect2(48,811,129,51)
const RATE:=Rect2(191,811,100,51)
const PREV:=Rect2(305,811,132,51)
const NEXT:=Rect2(451,811,132,51)
const ORIGINAL:=Rect2(895,811,189,51)
const REPLAN:=Rect2(1098,811,189,51)
const EXIT_REVIEW:=Rect2(1302,811,243,51)
const BRING:=Rect2(1007,25,251,66)
const FIND:=Rect2(43,659,248,46)
const PLAN_SETUP:=Rect2(346,807,294,63)
const PLAN_FIGHT:=Rect2(33,807,294,63)
const LILAC_DARK:=Color("433564")
const MARK_COLORS:={"ally":RED,"enemy":TEAL,"first":PAPER,"spell":GOLD,"spirit":Color("d3aaff"),"danger":Color("ff9160")}
const COMMANDS:=["rain","thunder","ice"]

func tick_at(p:Vector2) -> int:
	return roundi(clampf((p.x-SCRUB.position.x)/SCRUB.size.x,0,1)*host.review.track.ticks)

func moment(i:int) -> Rect2:
	return Rect2(42,202+i*62,250,53)

func spell(i:int) -> Rect2:
	return Rect2(1310,487+58*i,240,48)

func _current() -> int:
	var list:Array=host.review.track.marks
	var index:=-1
	for i in list.size():
		if list[i].tick>host.game.tick: break
		index=i
	return index

func _start_index() -> int:
	return clampi(_current()-3,0,maxi(0,host.review.track.marks.size()-7))

func action(p:Vector2) -> String:
	var r=host.review
	if not r:
		if host.popup=="" and not host.planned.is_empty() and plan_box().has_point(p): return "cancel_plan"
		if host.phase==3 and host.popup=="" and REVIEW.has_point(p): return "review"
		return super.action(p)
	if host.can_bring_plan() and BRING.has_point(p): return "bring"
	if host.on_trip and r.original.ticks>120 and FIND.has_point(p): return "find"
	if SCRUB.has_point(p): return "scrub"
	if PLAY.has_point(p): return "play"
	if RATE.has_point(p): return "rate"
	if PREV.has_point(p): return "prev"
	if NEXT.has_point(p): return "next"
	if r.preview and ORIGINAL.has_point(p): return "original"
	if host.on_trip and REPLAN.has_point(p): return "replan"
	if EXIT_REVIEW.has_point(p): return "exit_review"
	if SOUND.has_point(p): return "sound"
	if SCREEN.has_point(p): return "screen"
	if QUALITY.has_point(p): return "quality"
	for i in 3:
		if spell(i).has_point(p) and r.available(COMMANDS[i]): return COMMANDS[i]
	var start:=_start_index()
	for i in mini(7,r.track.marks.size()):
		if moment(i).has_point(p): return "jump_"+str(r.track.marks[start+i].tick)
	return ""

func _glass(p:Vector2,s:float) -> void:
	draw_set_transform(p,0,Vector2.ONE*s)
	for side in [-1,1]:
		draw_line(Vector2(-14,18*side),Vector2(14,18*side),GOLD,4,true)
		var pts:=PackedVector2Array([Vector2(-11,15*side),Vector2(-10,10*side),Vector2(0,0),Vector2(10,10*side),Vector2(11,15*side)])
		draw_colored_polygon(pts,Color("245477"))
		draw_polyline(pts,PAPER,2.5,true)
	_poly(Vector2.ZERO,[Vector2(-8,-11),Vector2(8,-11),Vector2(0,-2)],GOLD)
	_poly(Vector2.ZERO,[Vector2(-10,15),Vector2(10,15),Vector2(0,9)],GOLD)
	draw_circle(Vector2(0,1+fmod(host.clock*12,7)),1.5,GOLD)
	draw_set_transform(Vector2.ZERO)

func plan_box() -> Rect2:
	return PLAN_SETUP if host.phase==0 else PLAN_FIGHT

func _plan_status() -> void:
	var rect:=plan_box()
	var p:=rect.get_center()
	var times:Array=host.planned.keys()
	times.sort()
	var text:=""
	for tick in times:
		if text!="": text+="   "
		text+=host.Replay.SPELLS[host.planned[tick]]+" %.2f 秒"%((tick-host.game.tick)/60.0)
	_panel(rect,LILAC_DARK,18,GOLD if rect.has_point(host.pointer) else LILAC,2)
	_txt(text,p-Vector2(0,11),18,PAPER)
	_txt("下场自动施放   ·   点击取消" if host.phase==0 else "自动施放倒计时   ·   点击取消",p+Vector2(0,14),16,LILAC)

func _bottom() -> void:
	super._bottom()
	if not host.planned.is_empty(): _plan_status()
	if host.phase!=3: return
	var hot:=REVIEW.has_point(host.pointer)
	_panel(Rect2(REVIEW.position+Vector2(0,5),REVIEW.size),DEEP,20)
	_panel(REVIEW,Color("654e91") if hot else LILAC_DARK,20,GOLD if hot else LILAC,2)
	_glass(Vector2(401,836),0.94)
	_txt("时光沙漏",Vector2(502,826),22,PAPER)
	_txt("回放与战术试演" if host.on_trip else "查看本局回放",Vector2(502,851),16,LILAC)

func _mark_color(kind:String) -> Color:
	if host.arena.active() and kind in ["ally","enemy"]:
		return TEAL if kind=="ally" else RED
	return MARK_COLORS[kind]

func _moments() -> void:
	var marks:Array=host.review.track.marks
	var start:=_start_index()
	var selected:=_current()
	_frame(Rect2(26,124,282,599),25)
	_txt("关键时刻",Vector2(168,158),26,GOLD)
	_txt("点击事件跳转",Vector2(168,185),16,SAGE,false)
	for i in mini(7,marks.size()):
		var mark:Dictionary=marks[start+i]
		var row:=moment(i)
		var current:bool=start+i==selected
		var color:=_mark_color(mark.kind)
		var y:=row.get_center().y
		_panel(row,Color("285569") if current or row.has_point(host.pointer) else DEEP,12,color if current else Color.TRANSPARENT,2)
		draw_circle(Vector2(58,y),5,color)
		_txt("%.2f"%(mark.tick/60.0),Vector2(95,y),17,SAGE)
		_txt(mark.label,Vector2(202,y),17,color)
	var r=host.review
	if host.on_trip and r.original.ticks>120:
		var line:="寻找胜机"
		var hint:="比较不同的施法时机"
		if r.searching():
			line="停止推演"
			hint="正在比较   %d / %d"%[r.planner.index,r.planner.plans.size()]
		elif r.planner:
			line="重看推荐"
			var outcome:="有胜局" if r.planner.victory else "未找到胜局"
			if r.planner.best.is_empty():
				line="重看不施法方案"
			else:
				var first:int=r.planner.best.keys().min()
				line="重看  %.2f 秒%s"%[first/60.0,host.Replay.SPELLS[r.planner.best[first]]]
				if r.planner.best.size()==2: line+="等两招"
			hint="已比较 %d 种   ·   %s"%[r.planner.tested,outcome]
		_txt(hint,Vector2(167,641),16,SAGE,false)
		_button(FIND,line,not r.planner,true,20)
	else:
		_txt("←  →   前后移动半秒",Vector2(167,687),18,LILAC)

func _compare() -> void:
	var r=host.review
	_frame(Rect2(1291,124,278,268),25)
	_txt("结局对比",Vector2(1430,158),26,GOLD)
	_panel(Rect2(1304,186,252,37),DEEP,11)
	var puzzle:bool=host.puzzle.active()
	_txt("题面" if puzzle else "原局",Vector2(1429,205),18,PAPER)
	_txt("本局" if puzzle else "试演",Vector2(1511,205),18,LILAC)
	for j in 4:
		var y:=246+39*j
		_txt(["胜负","我方存活","我方余血","战斗用时"][j],Vector2(1349,y),17,SAGE,false)
		for i in 2:
			var t:Dictionary=r.original if i==0 else r.track
			if puzzle and i==0: t=host.puzzle_base
			var c:Color=[PAPER,TEAL,RED,GOLD][t.result] if j==0 else (PAPER if i==0 else LILAC)
			var line:String=[TAGS[t.result],str(t.alive)+" 人",str(t.hp[0]),"%.2f 秒"%(t.ticks/60.0)][j]
			if i==1 and (host.puzzle_demo if puzzle else not r.preview):
				c=SAGE
				line="—"
			_txt(line,Vector2(1429+82*i,y),17,c)
	_frame(Rect2(1291,410,278,313),25)
	if host.puzzle.active():
		var data:Dictionary=host.puzzle.last
		_txt("题面演示" if host.puzzle_demo else "棋谜复盘",Vector2(1430,450),24,GOLD)
		_txt(host.puzzle.stage().name,Vector2(1430,492),22,PAPER)
		_txt("金叶目标",Vector2(1430,550),18,GOLD)
		_txt(host.Puzzles.objective(host.puzzle.index),Vector2(1430,587),21,PAPER)
		if host.puzzle_demo:
			_txt("观察谁最先倒下",Vector2(1430,647),19,TEAL)
			_txt("返回后保留刚才的摆法",Vector2(1430,681),17,SAGE,false)
		else: _txt("已拿到金叶" if data.gold else "本局未获金叶",Vector2(1430,665),19,TEAL if data.gold else SAGE)
		return
	if not host.on_trip:
		_txt("演练复盘",Vector2(1430,450),24,GOLD)
		var data:Dictionary=host.stats()
		for j in 3:
			_txt(["先受击","射手出手","射手伤害"][j],Vector2(1365,505+49*j),18,SAGE)
			_txt(str(data[["first","shots","damage"][j]]),Vector2(1494,505+49*j),20,PAPER)
		_txt("演练场不使用战术",Vector2(1430,679),17,LILAC)
		return
	var b=host.game
	_txt("战术试演",Vector2(1430,440),24,LILAC)
	var line:="剩余 %d 次  ·  点击试放"%b.casts
	if b.result!=0: line="已结束，可拖回战斗中"
	elif b.casts==0: line="次数用完，可重新选招"
	elif b.tick<b.ready_at: line="%.2f 秒后可用"%((b.ready_at-b.tick)/60.0)
	_txt(line,Vector2(1430,469),16,SAGE,false)
	for j in 3:
		var label:String=["Q    春雨    +32%","E    落雷    −20%","R    冰封    1.8 秒"][j]
		if j==2 and not b.ice: label="冰封   ·   本局未解锁"
		_button(spell(j),label,false,r.available(COMMANDS[j]),18)
	_txt("试放会替换此刻及之后的战术",Vector2(1430,673),16,SAGE,false)
	_txt("原局奖励保持不变",Vector2(1430,698),17,GOLD)

func _timeline() -> void:
	var r=host.review
	var t:Dictionary=r.track
	var fraction:float=host.game.tick/float(t.ticks)
	var y:=SCRUB.get_center().y
	var pos:=Vector2(SCRUB.position.x+fraction*SCRUB.size.x,y)
	var accent:Color=LILAC if r.preview else TEAL
	_frame(Rect2(26,742,1543,140),28)
	_panel(Rect2(58,y-6,1484,12),Color("081f34"),6)
	if fraction>0: draw_line(Vector2(60,y),pos,accent,7,true)
	for second in range(1,ceili(t.ticks/60.0)):
		var x:float=60+second*60.0/t.ticks*1480
		draw_line(Vector2(x,y-8),Vector2(x,y+8),Color("e2fcff77"),2,true)
	for mark in t.marks:
		var x:float=60+mark.tick/float(t.ticks)*1480
		var col:=_mark_color(mark.kind)
		draw_circle(Vector2(x,y),9,DEEP)
		if mark.kind=="spell": _star(Vector2(x,y),12,GOLD,5)
		else: draw_circle(Vector2(x,y),6,col)
	draw_circle(pos,15,DEEP)
	draw_circle(pos,12,PAPER)
	draw_circle(pos,7,accent)
	if SCRUB.has_point(host.pointer) or r.scrubbing:
		var x:=clampf(host.pointer.x,100,1492)
		_panel(Rect2(x-58,723,116,31),DEEP,12,accent,1)
		_txt("%.2f 秒"%(tick_at(host.pointer)/60.0),Vector2(x,738),17,PAPER)
	var label:="重播" if host.game.result!=0 else ("暂停" if r.playing else "播放")
	_button(PLAY,label,true)
	_button(RATE,["0.5×","1×","2×"][r.rate])
	_button(PREV,"上一事件",false,true,19)
	_button(NEXT,"下一事件",false,true,19)
	_txt("%.2f  /  %.2f 秒"%[host.game.tick/60.0,t.ticks/60.0],Vector2(738,824),23,PAPER)
	_txt("拖动回看   ·   ←  →  移动半秒",Vector2(738,854),16,SAGE,false)
	if host.arena.active():
		_txt("擂台回放   ·   保留本局比分",Vector2(1090,836),18,SAGE)
	elif host.puzzle.active():
		_txt("题面演示   ·   不记录走法" if host.puzzle_demo else "棋谜仅回看   ·   保留本局战果",Vector2(1090,836),18,SAGE)
	else:
		_button(ORIGINAL,"恢复原局",false,r.preview,19)
		_button(REPLAN,"重新选招",false,host.on_trip,19)
	_button(EXIT_REVIEW,"返回布阵    Esc" if host.puzzle_demo else "返回结算    Esc",false,true,20)

func _draw() -> void:
	if not is_instance_valid(host): return
	var r=host.review
	if not r:
		super._draw()
		return
	_pawn_bars()
	_effects()
	_top()
	_panel(Rect2(347,27,236,65),LILAC_DARK,21,LILAC,2)
	_glass(Vector2(384,60),1.03)
	_txt("时光沙漏",Vector2(486,48),23,GOLD)
	_txt("题面败局" if host.puzzle_demo else ("战术试演" if r.preview else "原局回放"),Vector2(486,75),17,PAPER)
	var key:="试演" if r.preview else "原局"
	if host.puzzle.active(): key="题面" if host.puzzle_demo else "本局"
	var color:Color=LILAC if r.preview else TEAL
	var state:="播放中" if r.playing else "已暂停"
	if host.game.result!=0: state=TAGS[host.game.result]
	if host.arena.active() and host.game.result!=0: state=["","蓝方胜","红方胜","平局"][host.game.result]
	if host.can_bring_plan():
		_panel(BRING,Color("ffc352") if not BRING.has_point(host.pointer) else GOLD,19,PAPER,2)
		_txt("带入重试",Vector2(1133,46),23,BROWNS)
		_txt("返回布阵   ·   下场自动施放",Vector2(1133,74),16,BROWNS)
	else:
		_panel(Rect2(1018,31,230,56),DEEP,20,color,2)
		_txt(key+"   ·   "+state,Vector2(1133,59),21,color)
	_moments()
	_compare()
	_timeline()
