extends Control

const R = preload("res://rules.gd")
const Garden = preload("res://garden.gd")
const INK := Color("193746")
const DEEP := Color("132e39")
const TEAL := Color("36efcf")
const RED := Color("ff7762")
const GOLD := Color("ffcf65")
const PAPER := Color("fff4d6")
const SAGE := Color("b8d9d5")
const TAGS := ["","胜利","失败","平局"]
const MAIN := Rect2(656,800,288,74)
const SPEED := Rect2(825,818,82,44)
const BUTTONS := {
	"front":Rect2(53,375,202,55), "safe":Rect2(53,442,202,55),
	"reset":Rect2(53,511,202,41)
}
const SOUND := Rect2(1431,33,58,58)
const SCREEN := Rect2(1502,33,58,58)
const QUALITY := Rect2(1306,33,112,58)
var host
var normal: Font
var bold: Font
var styles := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var family := ["Microsoft YaHei UI","Microsoft YaHei","DengXian","SimHei","Noto Sans CJK SC","Arial"]
	normal = SystemFont.new()
	normal.font_names = family
	bold = SystemFont.new()
	bold.font_names = family
	bold.font_weight = 700
	var tint := ColorRect.new()
	add_child(tint)
	tint.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	tint.mouse_filter = MOUSE_FILTER_IGNORE
	tint.show_behind_parent = true
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
void fragment(){
	vec2 edge = abs(UV-vec2(0.5))*2.0;
	float y4 = edge.y*edge.y*edge.y*edge.y;
	float shade = edge.x*edge.x*edge.x*0.44 + y4*y4*0.31;
	COLOR=vec4(0.018,0.105,0.148,shade);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	tint.material = mat

func action(p: Vector2) -> String:
	if SOUND.has_point(p): return "sound"
	if SCREEN.has_point(p): return "screen"
	if QUALITY.has_point(p): return "quality"
	if host.phase==0:
		for name in BUTTONS:
			if BUTTONS[name].has_point(p): return name
	if host.phase in [0,3] and MAIN.has_point(p): return "main"
	if host.phase==1 and SPEED.has_point(p): return "speed"
	return ""

func _panel(r: Rect2,c: Color,radius:=18,border:=Color.TRANSPARENT,width:=0) -> void:
	var key := [c,radius,border,width]
	if not styles.has(key):
		var b := StyleBoxFlat.new()
		b.bg_color = c
		b.set_corner_radius_all(radius)
		b.set_border_width_all(width)
		b.border_color = border
		b.corner_detail = 12
		styles[key] = b
	draw_style_box(styles[key],r)

func _frame(r: Rect2, radius:=22) -> void:
	_panel(Rect2(r.position+Vector2(0,6),r.size),Color("10293083"),radius)
	_panel(r,Color("163747f5"),radius,Color("102938"),3)
	_panel(r.grow(-4),Color.TRANSPARENT,radius-4,Color("719495"),1)

func _txt(t: String,p: Vector2,sz:=22,c:=PAPER,strong:=true,stroke:=0) -> void:
	var font := bold if strong else normal
	var dim := font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz)
	var at := (p + Vector2(-dim.x*0.5,(font.get_ascent(sz)-font.get_descent(sz))*0.5)).round()
	if stroke>0:
		draw_string_outline(font,at,t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,stroke,Color(Color("122f3b"),c.a))
	draw_string(font,at,t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func _star(p: Vector2,r: float,c: Color, n:=4, rot:=0.0) -> void:
	if r<0.8:
		return
	var poly := PackedVector2Array()
	for i in 2*n:
		poly.append(p+Vector2.UP.rotated(PI*i/n+rot)*r*(0.47 if i%2 else 1.0))
	draw_colored_polygon(poly,c)

func _poly(p: Vector2,pts: Array,c: Color, s:=1.0) -> void:
	var poly := PackedVector2Array()
	for pt in pts:
		poly.append(p+pt*s)
	draw_colored_polygon(poly,c)

func _shield(p: Vector2, c: Color, s := 1.0) -> void:
	var shape := [Vector2(-14,-11),Vector2(0,-15),Vector2(14,-11),Vector2(12,5),Vector2(0,16),Vector2(-12,5)]
	_poly(p,shape,c,s)
	_poly(p,shape,INK,0.74*s)
	_star(p,7.4*s,c)

func _diamond(p: Vector2, c: Color, s:=1.0) -> void:
	_poly(p,[Vector2(0,-17),Vector2(14,0),Vector2(0,17),Vector2(-14,0)],c,s)
	_poly(p,[Vector2(0,-10),Vector2(8,0),Vector2(0,10),Vector2(-8,0)],INK,s)

func _swords(p: Vector2,c: Color,s:=1.0) -> void:
	for d in [-1,1]:
		var axis := Vector2(0.69*d,-0.72)
		var mid := p-axis*10*s
		var ortho := axis.orthogonal()
		draw_line(mid,p+axis*16*s,c,7*s,true)
		_poly(p,[axis*22,axis*14-ortho*3.6,axis*14+ortho*3.6],c,s)
		draw_line(mid-ortho*8*s,mid+ortho*8*s,c,3.5*s,true)
		draw_line(mid,mid-axis*9*s,c,4*s,true)
		draw_circle(mid-axis*9*s,2.8*s,c)

func _top() -> void:
	# Sprouting seed emblem.
	var p := Vector2(73,64)
	draw_circle(p,33,DEEP)
	draw_circle(p,29,GOLD)
	draw_circle(p,25,INK)
	draw_line(p+Vector2(0,4),p+Vector2(0,-6),Color("beed63"),4,true)
	for d in [-1,1]:
		draw_set_transform(p+Vector2(d*9,-8-d*3),-d*0.64,Vector2(1,0.55))
		draw_circle(Vector2.ZERO,11,Color("b5ec61" if d>0 else "69d587"))
	draw_set_transform(Vector2.ZERO)
	_star(p+Vector2(0,8),12,GOLD,5)
	_txt("芽芽棋境",Vector2(202,54),40,PAPER,true,9)
	var mode := "林间演练场   ·   3 对 3"
	if host.arena.active(): mode="双星擂台   ·   第 %d 局"%(host.arena.round_index+1)
	if host.puzzle.active(): mode="一步棋谜   ·   第 %d 题"%(host.puzzle.index+1)+("   ·   夜巡" if host.game.night else "")
	if host.on_trip:
		mode = ("荆棘" if host.trip.hard else "萤火")+"远征    ·    第 %d 关"%(host.trip.stage+1)
		if host.trip.trial_wave>0: mode="无尽试炼    ·    第 %d 波"%host.trip.trial_wave
		if host.trip.snow_stage>=0: mode="雪铃山径    ·    第 %d 关"%(host.trip.snow_stage+1)
		if host.game.night: mode=mode.replace("    ·    "," · ")+" · 夜巡"
	_txt(mode,Vector2(197,92),17,Color("ffea9e"),true,5)
	var blue: int = host.game.count(0)
	var red: int = host.game.count(1)
	draw_set_transform(Vector2(80,-8),0,Vector2(0.9,0.9))
	_frame(Rect2(630,23,340,66),32)
	_shield(Vector2(665,56),TEAL,1.08)
	_txt("存活" if host.arena.active() else "我方",Vector2(713,56),19,TEAL)
	_txt(str(blue),Vector2(757,55),30)
	_swords(Vector2(800,56),GOLD,0.91)
	_txt(str(red),Vector2(843,55),30)
	_txt("存活" if host.arena.active() else "对手",Vector2(887,56),19,RED)
	_diamond(Vector2(935,56),RED)
	draw_set_transform(Vector2.ZERO)
	for r in [SOUND,SCREEN,QUALITY]:
		_frame(r,28)
		if r.has_point(host.pointer):
			_panel(r.grow(-4),Color("ffffff24"),24)
	var c := TEAL if host.fast else GOLD
	for i in 3:
		var x := 1329+6*i
		draw_line(Vector2(x,71),Vector2(x,64-6*i),c,4,true)
	_txt("流畅" if host.fast else "精致",Vector2(1380,62),20,PAPER)
	p = SOUND.get_center()
	_poly(p,[Vector2(-14,-5),Vector2(-8,-5),Vector2(0,-12),Vector2(0,12),Vector2(-8,5),Vector2(-14,5)],PAPER)
	if host.sounds.muted:
		for k in [-1,1]:
			draw_line(p+Vector2(4,-5*k),p+Vector2(14,5*k),RED,3,true)
	else:
		for r in [8,14]:
			draw_arc(p,r,-0.84,0.84,18,PAPER,2.8,true)
	p = SCREEN.get_center()
	for x in [-1,1]:
		for y in [-1,1]:
			draw_polyline(PackedVector2Array([p+Vector2(x*4,y*11),p+Vector2(x*11,y*11),p+Vector2(x*11,y*4)]),PAPER,3,true)

func _presets() -> void:
	_frame(Rect2(36,302,236,265))
	_star(Vector2(77,341),8,GOLD)
	_star(Vector2(231,341),8,GOLD)
	_txt("快捷布阵",Vector2(154,340),25)
	for key in BUTTONS:
		var r: Rect2 = BUTTONS[key]
		var p := r.get_center()
		var hot: bool = r.has_point(host.pointer) and host.held<0
		if key=="reset":
			_txt("恢复默认站位",p+Vector2(11,0),19,GOLD if hot else SAGE,false)
			var center := p-Vector2(64,0)
			draw_arc(center,8.5,-PI*0.74,PI*0.99,28,SAGE,2,true)
			_poly(center,[Vector2(-9,-10),Vector2(-10,-2),Vector2(-2,-3)],SAGE)
			continue
		var active: bool = host.held<0 and (host.cells==R.DEFAULT if key=="safe" else host.cells==R.EXPOSED)
		_panel(r,Color("296055" if active else "254756"),13,TEAL if active else Color("53737a"),2)
		if hot:
			_panel(r,Color("ffffff18"),13)
		if key=="safe":
			_shield(p-Vector2(70,0),TEAL,0.81)
		else:
			draw_line(p-Vector2(77,-11),p-Vector2(66,1),GOLD,3,true)
			_star(p-Vector2(66,5),12,GOLD,5)
		_txt("射手在前" if key=="front" else "近卫在前",p,21,PAPER)
		if active:
			draw_polyline(PackedVector2Array([p+Vector2(63,0),p+Vector2(69,6),p+Vector2(81,-7)]),TEAL,3.4,true)

func _report() -> void:
	_frame(Rect2(1328,302,236,265))
	var now: Dictionary = host.stats()
	var past: Dictionary = host.last_round
	var plan: bool = host.phase==0
	_txt("对战记录",Vector2(1446,340),25)
	_star(Vector2(1369,341),8,GOLD)
	_star(Vector2(1523,341),8,GOLD)
	_panel(Rect2(1345,371,202,32),Color("112f3a"),10)
	_txt("我方",Vector2(1384,387),16,SAGE)
	_txt("上局",Vector2(1457,387),16,SAGE)
	_txt("本局",Vector2(1517,387),16,TEAL)
	var labels := ["先受击","射手出手","射手伤害"]
	var keys := ["first","shots","damage"]
	for i in 3:
		var y := 428+43*i
		var key: String = keys[i]
		if i!=0:
			draw_line(Vector2(1350,y-21),Vector2(1540,y-21),Color("ffffff26"),1)
		_txt(labels[i],Vector2(1385,y),17,PAPER,false)
		_txt(str(past.get(key,"—")),Vector2(1457,y),18,SAGE)
		_txt("—" if plan else str(now[key]),Vector2(1517,y),19,TEAL)

func _pawn_bars() -> void:
	var placed:Array[Vector2]=[]
	for u in host.game.units:
		if u.hp<=0 or u.id==host.held:
			continue
		var p: Vector2 = host.garden.camera.unproject_position(host.pawns[u.id].position)
		var above := false
		for other in host.game.units:
			if other.hp>0 and other.id!=u.id and other.id!=host.held:
				var gap: Vector2 = other.pos()-u.pos()
				if gap.y>0.2 and gap.y<1.77 and absf(gap.x)<0.65:
					above = true
		if above:
			var clearance:=155 if u.role in [R.RANGER,R.HARE] else 127
			if u.role==R.STAG: clearance=201
			p.y -= clearance * (1.0 if host.phase==0 else 0.84)
		else:
			p.y += (41 if u.pos().y<3 else 46) * (1.0 if host.phase==0 else 0.85)
		if host.phase==0:
			for previous in placed:
				if absf(p.x-previous.x)<90 and absf(p.y-previous.y)<23:
					p.y=previous.y-24
			placed.append(p)
		var c := TEAL if u.side==0 else RED
		if u.shield>0:
			_panel(Rect2(p.x-36,p.y-17,78,10),DEEP,4)
			draw_line(p+Vector2(-33,-12),p+Vector2(-33+72*u.shield/float(host.game.pet.power),-12),Color("7bdeff"),5,true)
		_panel(Rect2(p.x-36,p.y-7,78,14),DEEP,7)
		var w: float = 72.0*u.hp/float(u.spec.hp)
		draw_line(p+Vector2(-33,0),p+Vector2(-33+w,0),c,8,true)
		draw_line(p+Vector2(-33,-2.5),p+Vector2(-33+w,-2.5),Color("ffffff77"),2,true)
		for i in range(1,4):
			var x := p.x-33+18*i
			draw_line(Vector2(x,p.y-4),Vector2(x,p.y+4),Color("12263888"),1.3)
		var mark := p-Vector2(39,0)
		draw_circle(mark,12,DEEP)
		if u.side==0:
			_shield(mark,c,0.58)
		else:
			_diamond(mark,c,0.54)

func _effects() -> void:
	for b in host.game.bolts:
		var target = host.game.units[b.to]
		var fraction := clampf(b.start.distance_to(b.pos)/maxf(0.01,b.start.distance_to(target.pos())),0,1)
		var c := Color("8c6fff") if target.side==1 else Color("ff6741")
		match host.game.units[b.from].role:
			R.BLOOM: c=Color("38d68c")
			R.EMBER: c=Color("ff691e")
			R.HARE: c=Color("61deff")
		for j in range(7,-1,-1):
			var q: Vector2 = b.pos.lerp(b.start,j*0.043)
			var point: Vector2 = host.garden.camera.unproject_position(Garden.spot(q,0.61+0.35*sin(fraction*(1-j*0.043)*PI)))
			draw_circle(point,16-j*1.68,Color(c,0.40))
			draw_circle(point,10-j*1.18,Color(c,0.84))
			if j==0:
				_star(point,19,Color("fff8aa"),4,host.elapsed*6)
				draw_circle(point,6,Color.WHITE)
	for hit in host.fx:
		var dt: float = host.elapsed-hit.time
		var p: Vector2 = host.garden.camera.unproject_position(hit.world)
		var alpha := clampf(1.0-dt/0.43,0,1)
		var color := Color("fff878" if hit.magic else "fff7d1")
		if dt<0.40:
			draw_arc(p,9+dt*136,0,TAU,34,Color(color,alpha),alpha*5,true)
			for i in 7:
				var dir := Vector2.UP.rotated(i*TAU/7+dt*0.95)
				var from := p+dir*(26+dt*83)
				draw_line(from,from+dir*(7+alpha*19),Color(color,alpha),alpha*6,true)
				_star(from+dir*18,alpha*9,Color(color,alpha))
		if dt<0.61:
			var q := p+Vector2(hit.jitter,-24-sqrt(dt)*76)
			if absf(p.x-800)>145:
				q.x += signf(p.x-800)*61
				q.y += 35
			_txt("−"+str(hit.amount),q,28 if dt<0.18 else 24,GOLD if hit.magic else Color.WHITE,true,6)

func _landing() -> void:
	if host.held<0 or not host.garden.tiles.has(host.preview_cell):
		return
	var valid := R.legal(host.cells,host.held,host.preview_cell)
	var c := Color("fffed0") if valid else RED
	var pos := Garden.spot(host.preview_cell,0.06)
	var cam: Camera3D = host.garden.camera
	for x in [-1,1]:
		for z in [-1,1]:
			var corner := pos+Vector3(0.44*x,0,0.44*z)
			var lines := PackedVector2Array([cam.unproject_position(corner-Vector3(0.16*x,0,0)),cam.unproject_position(corner),cam.unproject_position(corner-Vector3(0,0,0.16*z))])
			draw_polyline(lines,INK,7,true)
			draw_polyline(lines,c,4,true)
	if not valid:
		var point := cam.unproject_position(pos)
		for x in [-1,1]:
			draw_line(point-Vector2(11*x,11),point+Vector2(11*x,11),RED,6,true)

func _bottom() -> void:
	if host.phase in [1,2]:
		var time := maxi(0,ceili((R.LIMIT-host.game.tick)/float(R.HZ)))
		_frame(Rect2(676,807,248,66),31)
		_txt("%02d:%02d"%[time/60,time%60],Vector2(765,840),28)
		if host.phase==1:
			_panel(Rect2(825,818,82,44),Color("376270"),22,TEAL if SPEED.has_point(host.pointer) else SAGE,2)
			_txt(str(host.speed)+"×",Vector2(866,840),23,GOLD)
		return
	var p := MAIN.get_center()
	var pressed: bool = host.pressed=="main"
	var rect := Rect2(MAIN.position+Vector2(0,4 if pressed else 0),MAIN.size)
	var hot: bool = MAIN.has_point(host.pointer) and host.held<0
	_panel(Rect2(MAIN.position+Vector2(0,7),MAIN.size),Color("68351e"),36,Color("3e302a"),3)
	_panel(rect,Color("ffd76b" if hot else "ffba3f"),36,Color("753b29"),3)
	_panel(rect.grow(-5),Color.TRANSPARENT,32,Color("ffe995"),2)
	_panel(Rect2(rect.position+Vector2(12,7),Vector2(264,31)),Color("fff2bf48"),25)
	var ink := Color("5b321e")
	p = rect.get_center()
	if host.phase==3:
		var label := "调整阵容"
		if host.trip.snow_stage>=0:
			label="雪境地图" if host.game.result==1 else "重新布阵"
		elif host.trip.trial_wave>0:
			label = "下一波" if host.game.result==1 else "返回远征"
		elif host.on_trip and host.game.result==1:
			label = "远征结算" if host.trip.completed else "选择祝福"
		_txt(label,p,32,ink)
	else:
		_swords(p-Vector2(79,0),ink,1.05)
		_txt("开始战斗",p+Vector2(25,0),32,ink)
	for d in [-1,1]:
		_star(p+Vector2(d*117,0),6,Color("fff6bb"))
	if host.phase==0:
		var hint := "按住左键拖动蓝方棋子"
		if host.held>=0:
			hint = "松开放置    Esc 取消"
		elif host.message!="" and host.clock<host.message_until:
			hint = host.message
		elif host.over>=0:
			var data: Dictionary = host.game.units[host.over].spec
			hint = "%s   生命 %d   攻击 %d"%[data.name,data.hp,data.damage]
		_frame(Rect2(39,817,296,52),25)
		_txt(hint,Vector2(187,843),19,PAPER)

func _outcome() -> void:
	var result: int = host.game.result
	var p := Vector2(800,422)
	var c: Color = [PAPER,GOLD,RED,PAPER][result]
	_panel(Rect2(0,0,1600,900),Color("0c213a3c"),0)
	_frame(Rect2(577,337,446,170),36)
	_txt(TAGS[result],p-Vector2(0,24),55,c,true,4)
	for d in [-1,1]:
		_star(p+Vector2(d*102,-25),20,c,5,d*0.21)
		_star(p+Vector2(d*138,-34),10,c)
	var stats: Dictionary = host.stats()
	var line := "%s先受击    ·    射手出手 %d 次"%[stats.first,stats.shots]
	if host.trip.snow_stage>=0:
		line="换人或调整符文站位再试一次"
		if result==1:
			var added:int=host.trip.reward.dust
			line="新星 +%d   ·   星砂 +%d"%[added,added] if added>0 else "本次未获得新星"
	elif host.trip.trial_wave>0:
		var cleared:int=host.trip.trial_wave if result==1 else host.trip.trial_wave-1
		line="已通过 %d 波  ·  最高 %d 波"%[cleared,host.trip.book.best]
		if not host.trip.reward.is_empty():
			line="新纪录  ·  通过第 %d 波  ·  星砂 +1"%cleared
	elif host.on_trip:
		if result==1:
			line = "赤冠菇王已被击败！" if host.trip.completed else "获得 5 金币  ·  可选一项祝福"
		else:
			line = "重试时全队生命和攻击 +%d%%"%mini(32,8*host.trip.losses)
	if host.game.tick>=R.LIMIT and result==3 and not host.on_trip:
		line = "时间到    ·    双方均有棋子存活"
	_txt(line,p+Vector2(0,40),21,PAPER)
	if result==1:
		for i in 56:
			var t: float = host.elapsed-host.finish_time+i*3.61
			var x := fposmod(i*453.2+42*sin(2*t),1600)
			var y := fposmod(t*146,1000)-70
			var col: Color = [TEAL,GOLD,PAPER,RED][i%4]
			draw_line(Vector2(x,y),Vector2(x+7*cos(6*t),y+11*sin(3*t)),col,5,true)

func _draw() -> void:
	if not is_instance_valid(host):
		return
	_pawn_bars()
	_landing()
	_effects()
	if host.phase==3:
		_outcome()
	_top()
	if host.phase==0:
		_presets()
	_report()
	_bottom()


