extends "res://style_view.gd"
const SQUAD_BUTTON:=Rect2(361,810,277,61)
const SQUAD_CLOSE:=Rect2(1329,66,156,50)
const CURRENT:=Rect2(915,165,142,42)
const PET_CHANGE:=Rect2(535,754,246,53)
const OWNER_CHANGE:=Rect2(798,754,267,53)
const SEEK:=Rect2(1140,585,336,60)
const POSITIONS:=Rect2(1140,681,336,53)
const DEPLOY_SQUAD:=Rect2(1140,750,336,60)
const KEEP_SLOT:=Rect2(590,496,187,54)
const CONFIRM_SLOT:=Rect2(811,496,201,54)
const SLOT_COLORS:=[Color("76eaca"),Color("ffd171"),Color("d2b8ff")]
const QUARTZ:=Color("244956")
var progress:=Label.new()
var last_hover:=""
var last_press:=""

func _ready() -> void:
	super._ready()
	progress.position=Vector2(1130,512)
	progress.size=Vector2(356,42)
	progress.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	progress.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	progress.add_theme_font_override("font",bold)
	progress.add_theme_font_size_override("font_size",19)
	progress.add_theme_color_override("font_color",TEAL)
	progress.mouse_filter=MOUSE_FILTER_IGNORE
	progress.hide()
	add_child(progress)

# Cache the static notebook between inputs. During a search only the small
# counter changes, so keep it separate from the portraits and board.
func refresh_frame() -> void:
	if host.popup!="squads":
		progress.hide()
		queue_redraw()
		return
	var job=host.squads.search
	var hot:=action(host.pointer)
	if hot!=last_hover or host.pressed!=last_press or progress.visible!=(job!=null):
		last_hover=hot
		last_press=host.pressed
		queue_redraw()
	progress.visible=job!=null
	if job: progress.text="正在比较   %d / %d"%[job.tested+1,job.options.size()+1]

func squad_slot(i:int) -> Rect2:
	return Rect2(117,213+148*i,236,134)

func slot_write(i:int) -> Rect2:
	return Rect2(359,squad_slot(i).position.y+14,101,47)

func slot_delete(i:int) -> Rect2:
	return Rect2(359,squad_slot(i).position.y+72,101,46)

func sample_button(i:int) -> Rect2:
	return Rect2(115+121*i,720,113,87)

func square(c:Vector2i) -> Rect2:
	return Rect2(555+c.x*82,224+c.y*77+(8 if c.y>=3 else 0),80,75)

func _book_active() -> bool:
	return host.on_trip and host.phase==0 and host.popup=="" and host.planned.is_empty()

func action(p:Vector2) -> String:
	if host.clean or host.taking_photo: return ""
	if host.popup!="squads":
		if _book_active() and SQUAD_BUTTON.has_point(p): return "squad_open"
		return super.action(p)
	var s=host.squads
	if s.pending!="":
		if KEEP_SLOT.has_point(p): return "squad_cancel"
		if CONFIRM_SLOT.has_point(p): return "squad_confirm"
		return ""
	if SQUAD_CLOSE.has_point(p): return "squad_close"
	if s.search: return "squad_stop" if SEEK.has_point(p) else ""
	if CURRENT.has_point(p): return "squad_current"
	if s.selected>=0:
		if PET_CHANGE.has_point(p): return "squad_replace_"+str(s.reserves()[0])
		if OWNER_CHANGE.has_point(p): return "squad_replace_"+str(s.reserves()[1])
	if PET_CHANGE.has_point(p): return "squad_pet"
	if OWNER_CHANGE.has_point(p) and s.draft.pet>=0: return "squad_buddy"
	if POSITIONS.has_point(p): return "squad_positions"
	if not s.result.is_empty():
		if SEEK.has_point(p): return "squad_search"
		if DEPLOY_SQUAD.has_point(p): return "squad_apply"
	for i in 3:
		if sample_button(i).has_point(p): return "squad_example_"+str(i)
		if slot_write(i).has_point(p): return "squad_save_"+str(i)
		if s.slots[i].is_empty(): continue
		if slot_delete(i).has_point(p): return "squad_delete_"+str(i)
		if squad_slot(i).has_point(p): return "squad_load_"+str(i)
	for y in range(3,6):
		for x in 6:
			var cell:=Vector2i(x,y)
			if square(cell).has_point(p) and (s.selected>=0 or cell in s.draft.cells):
				return "squad_cell_"+str(y*6+x)
	return ""

func _notebook(p:Vector2,scale_factor:float) -> void:
	draw_set_transform(p,-0.15,Vector2.ONE*scale_factor)
	_panel(Rect2(-19,-21,38,47),DEEP,5)
	_panel(Rect2(-18,-21,36,45),Color("874633"),5)
	_panel(Rect2(-15,-19,32,41),PAPER,4)
	_panel(Rect2(-18,-23,36,40),Color("e89a45"),5,GOLD,2)
	draw_line(Vector2(-11,-22),Vector2(-11,16),BROWNS,3)
	_star(Vector2(3,-4),10,PAPER,4)
	_poly(Vector2(5,14),[Vector2(-4,0),Vector2(-4,14),Vector2(0,10),Vector2(4,14),Vector2(4,0)],TEAL)
	draw_set_transform(Vector2.ZERO)

func _presets() -> void:
	super._presets()
	if not _book_active(): return
	var hot:=SQUAD_BUTTON.has_point(host.pointer)
	_panel(Rect2(SQUAD_BUTTON.position+Vector2(0,4),SQUAD_BUTTON.size),DEEP,19)
	_panel(SQUAD_BUTTON,Color("395986") if hot else Color("273f67"),19,GOLD if hot else LILAC,2)
	_notebook(Vector2(404,841),0.86)
	_txt("阵容手册   F6",Vector2(518,829),21,PAPER)
	_txt("存阵容  ·  推演站位",Vector2(518,853),16,LILAC)

func _slot_row(i:int) -> void:
	var s=host.squads
	var plan:Dictionary=s.slots[i]
	var rect:=squad_slot(i)
	var y:=rect.position.y
	var accent:Color=SLOT_COLORS[i]
	var hover:=not plan.is_empty() and rect.has_point(host.pointer)
	var active:bool=plan==s.draft
	_panel(Rect2(112,y,360,134),DEEP.lerp(accent,0.12 if active or hover else 0.0),19,accent if hover or active else Color("396171"),2)
	_panel(Rect2(127,y+13,43,29),accent,10)
	_txt("0%d"%(i+1),Vector2(149,y+27),18,DEEP)
	if plan.is_empty():
		_txt("空白阵容",Vector2(245,y+27),19,SAGE)
		for j in 3:
			var dot:=Vector2(161+j*64,y+76)
			draw_circle(dot,22,QUARTZ)
			draw_line(dot-Vector2(7,0),dot+Vector2(7,0),SAGE,2)
			draw_line(dot-Vector2(0,7),dot+Vector2(0,7),SAGE,2)
		_txt("保存右侧沙盘",Vector2(226,y+113),16,SAGE,false)
	else:
		_txt("已选中" if active else "点击预览",Vector2(220,y+27),17,accent)
		for row_id in 3:
			for col_id in 6:
				var index:int=plan.cells.find(Vector2i(col_id,row_id+3))
				var pos:=Vector2(272+11*col_id,y+13+row_id*10)
				_panel(Rect2(pos,Vector2(9,8)),QUARTZ if index<0 else COLORS[plan.team[index]],2)
				if index>=0: draw_circle(pos+Vector2(4.5,4),2.1,PAPER)
		for j in 3: _portrait(Vector2(161+j*64,y+74),plan.team[j],1.06)
		var name_tag:String="未带灵兽" if plan.pet<0 else F.NAMES[plan.pet]+"  ·  "+R.CLASSES[plan.team[plan.buddy]].name
		_txt(name_tag,Vector2(227,y+112),17,PAPER)
	_button(slot_write(i),"存入" if plan.is_empty() else "覆盖",false,not s.search,18)
	_button(slot_delete(i),"清空",false,not plan.is_empty() and not s.search,17)

func _shelf() -> void:
	_frame(Rect2(94,144,396,686))
	_txt("我的阵容",Vector2(187,179),25,GOLD)
	_txt("本机保存  ·  共三组",Vector2(385,181),16,SAGE,false)
	for i in 3: _slot_row(i)
	_txt("参考阵容",Vector2(185,688),23,PAPER)
	_txt("点击放到沙盘",Vector2(402,689),16,SAGE,false)
	for i in 3:
		var plan:Dictionary=host.Squads.EXAMPLES[i]
		var rect:=sample_button(i)
		var p:=rect.get_center()
		var c:Color=F.TINT[plan.pet]
		var active:bool=host.squads.title==plan.title or rect.has_point(host.pointer)
		_panel(rect,DEEP.lerp(c,0.19 if active else 0.06),16,c if active else QUARTZ,2)
		for j in 3: _portrait(p+Vector2((j-1)*29,-14),plan.team[j],0.72)
		_txt(plan.title,p+Vector2(0,20),19,c)

func _sand_table() -> void:
	var s=host.squads
	var plan:Dictionary=s.draft
	var wave:Dictionary=host.trip.wave_data()
	_frame(Rect2(507,144,586,686))
	_txt("沙盘",Vector2(580,184),25,GOLD)
	_txt(s.title,Vector2(795,185),23,PAPER)
	_button(CURRENT,"恢复当前",false,not s.search,17)
	_panel(Rect2(545,215,510,495),Color("0c2532"),19)
	for y in 6:
		for x in 6:
			var cell:=Vector2i(x,y)
			var rect:=square(cell)
			var p:=rect.get_center()
			var ally:=y>=3
			var index:int=plan.cells.find(cell) if ally else wave.cells.find(cell)
			var tint:Color=[Color("ffd7b5"),Color("f1bc9f"),Color("b6edda"),Color("91d5c9")][(x+y)%2+int(ally)*2]
			var rune:int=wave.get("tiles",{}).get(cell,-1)
			var active:bool=ally and s.selected>=0 and s.selected==index
			var hover:bool=ally and rect.has_point(host.pointer) and (s.selected>=0 or index>=0)
			var edge:Color=Trek.Snow.COLORS[rune] if rune>=0 else Color.TRANSPARENT
			if hover or active: edge=GOLD
			_panel(rect,tint.lightened(0.23) if hover or active else tint,10,edge,4)
			if index<0:
				if rune>=0:
					_star(p-Vector2(0,9),15,DEEP,6)
					_star(p-Vector2(0,9),10,edge,6)
					_txt(Trek.Snow.LABELS[rune],p+Vector2(0,17),16,INK)
				elif ally and s.selected>=0: draw_circle(p,6,Color("357376"))
				else: draw_circle(p,3,Color("282f4928"))
				continue
			var role:int=plan.team[index] if ally else wave.foes[index]
			var locked:bool=ally and host.trip.levels[role]==0
			_portrait(p-Vector2(0,9),role,1.05 if active else 0.98)
			_txt(R.CLASSES[role].name,p+Vector2(0,22),16 if role in [5,7] else 17,Color("a5212c") if locked else INK)
			if ally and plan.pet>=0 and index==plan.buddy:
				draw_circle(p+Vector2(24,-21),13,DEEP)
				_paw(p+Vector2(24,-21),0.49,F.TINT[plan.pet])
			if rune>=0: _star(p-Vector2(25,21),10,Trek.Snow.COLORS[rune],6)
	draw_line(Vector2(565,458),Vector2(1034,458),Color("719495"),2)
	var instruction:="点下半场伙伴，可移动、交换站位或换人"
	if s.selected>=0: instruction="已选"+R.CLASSES[plan.team[s.selected]].name+"   ·   点棋格换位，点下方换人，再点自己取消"
	if s.search: instruction="正在逐一比较站位，结束后可继续调整"
	_txt(instruction,Vector2(800,731),18,TEAL if s.selected>=0 else SAGE,false)
	if s.selected>=0:
		var bench:Array=s.reserves()
		for i in 2:
			var rect:Rect2=[PET_CHANGE,OWNER_CHANGE][i]
			var role:int=bench[i]
			var level:int=host.trip.levels[role]
			var text:String="换上"+R.CLASSES[role].name+("   ·   %d 级"%level if level else "   ·   未招募")
			_button(rect,"       "+text,false,true,18)
			_portrait(rect.position+Vector2(36,27),role,0.82)
		return
	var id:int=plan.pet
	_button(PET_CHANGE,"换灵兽   ·   "+(F.NAMES[id] if id>=0 else "休息"),false,not s.search,19)
	_button(OWNER_CHANGE,"跟随   ·   "+R.CLASSES[plan.team[plan.buddy]].name if id>=0 else "未带灵兽",false,id>=0 and not s.search,19)

func _score_column(p:Vector2,report:Dictionary) -> void:
	if report.is_empty():
		for i in 5: _txt("—",p+Vector2(0,i*47),21,SAGE)
		return
	var color:Color=[PAPER,TEAL,RED,GOLD][report.result]
	_panel(Rect2(p-Vector2(46,18),Vector2(92,36)),DEEP.lerp(color,0.15),13)
	_txt(TAGS[report.result],p,21,color)
	var stats:=["%d / 3"%report.friends,str(report.hp[0]),str(report.hp[1]),"%.2f 秒"%(report.ticks/float(R.HZ))]
	for i in stats.size():
		_txt(stats[i],p+Vector2(0,(i+1)*47),20,PAPER)

func _forecast() -> void:
	var s=host.squads
	var ready:bool=not s.result.is_empty()
	_frame(Rect2(1110,144,396,686))
	_swords(Vector2(1217,181),GOLD,0.87)
	_txt("战局推演",Vector2(1316,180),25,GOLD)
	_panel(Rect2(1130,212,356,293),DEEP,19)
	_txt("当前",Vector2(1305,242),20,SAGE)
	_txt("沙盘",Vector2(1422,242),20,TEAL)
	for i in 5:
		var y:=287+i*47
		draw_line(Vector2(1145,y-24),Vector2(1470,y-24),Color("2b4e5d"),1)
		_txt(["胜负","我方存活","我方余血","敌方余血","用时"][i],Vector2(1194,y),17,SAGE,false)
	_score_column(Vector2(1305,287),s.baseline)
	_score_column(Vector2(1422,287),s.result)
	var hint:="按当前对手试算，不发放奖励"
	if not ready: hint="需招募"+s.missing(host.trip)
	elif s.result.rank>s.baseline.rank: hint="沙盘阵容表现更好"
	elif s.result.rank<s.baseline.rank: hint="当前阵容表现更好"
	elif s.draft!=s.original: hint="两套阵容表现相当"
	if not s.search: _txt(hint,Vector2(1308,533),19,TEAL if ready else RED)
	var note:String="优先胜利，其次比较存活和余血"
	if not ready: note="也可保留现有队员，只取站位"
	if s.note!="": note=s.note
	_txt(note,Vector2(1308,562),16,GOLD if s.note!="" else SAGE,false)
	_button(SEEK,"停止比较" if s.search else "寻找更好站位",false,ready,21)
	_button(POSITIONS,"只取站位，保留当前队员和灵兽",false,not s.search,18)
	_button(DEPLOY_SQUAD,"应用阵容" if ready else "伙伴尚未招募",true,ready and not s.search,24)

func _confirm_slot() -> void:
	var key:String=host.squads.pending
	var i:=key.get_slice("_",1).to_int()
	var erase:=key.begins_with("delete")
	draw_rect(Rect2(0,0,1600,900),Color("081928bc"))
	_frame(Rect2(494,300,612,300),28)
	_txt(("清空阵容 %d？" if erase else "覆盖阵容 %d？")%(i+1),Vector2(800,361),32,GOLD)
	_txt("原阵容将从手册中移除" if erase else "用沙盘里的阵容替换这条记录",Vector2(800,423),22,PAPER)
	_txt("当前棋盘和远征进度保持不变",Vector2(800,460),18,SAGE,false)
	_button(KEEP_SLOT,"取消")
	_button(CONFIRM_SLOT,"确认清空" if erase else "确认覆盖",true)

func _draw() -> void:
	if not is_instance_valid(host): return
	if host.popup!="squads" or host.clean or host.taking_photo:
		super._draw()
		return
	draw_rect(Rect2(0,0,1600,900),Color("071a2ea9"))
	_frame(Rect2(69,37,1462,821),35)
	_notebook(Vector2(146,93),1.21)
	_txt("阵容手册",Vector2(263,91),34,GOLD)
	var mode:="雪境" if host.trip.snow_stage>=0 else ("试炼" if host.trip.trial_wave>0 else "远征")
	if host.trip.night: mode+=" · 夜巡"
	_txt(mode+"   /   "+host.trip.wave_data().name,Vector2(800,79),25,PAPER)
	_txt("沿用自动施法计划，手动施法会改变结果" if not host.planned.is_empty() else "不使用手动战术   ·   推演不消耗资源",Vector2(800,113),17,SAGE,false)
	_button(SQUAD_CLOSE,"关闭   Esc",false,true,19)
	_shelf()
	_sand_table()
	_forecast()
	if host.squads.pending!="": _confirm_slot()
