extends RefCounted
# Unlocks come from permanent achievements. This file only stores style choices.
const PATH:="user://wardrobe.cfg"
enum Outfit { ORIGINAL, BLOSSOM, BAMBOO, MOON, FROST, HONEY, LAUREL, DAWN }
const NAMES:=["旅行原装","樱羽花信","翠竹团团","星月巡游","霜晶幻翼","蜂蜜信使","金叶精灵","晨曦王冠"]
const DETAIL:=["保留伙伴的初始装束","花簪、缎带与樱色蝶翼","熊猫发饰与竹筒背篓","星轨、弯月与流星耳坠","冰晶冠与六棱冰翼","蜜蜂触角、蜜罐与薄翅","月桂花环与金色羽翼","宝石王冠与日轮披风"]
const GOALS:=["初始拥有","初始拥有","初始拥有","夜巡胜利 1 场","累计 3 颗雪星","试炼通过第 3 波","棋谜获得 3 枚金叶","通关远征 1 次"]
const TARGET:=[0,0,0,1,3,3,3,1]
# Suit, shadows, trim, highlight. The blue team pedestal remains unchanged.
const COLORS:=[
	[Color("187cd8"),Color("253b7a"),Color("ffba36"),Color("24ead9")],
	[Color("ee78a8"),Color("873f75"),Color("ffcd83"),Color("fff2d8")],
	[Color("37b99a"),Color("173f50"),Color("d9ed8b"),Color("fff8e2")],
	[Color("7252c6"),Color("2f2664"),Color("ffda7b"),Color("9aefff")],
	[Color("6ad3f5"),Color("3157a8"),Color("edfcff"),Color("bcf9ff")],
	[Color("f5aa20"),Color("643445"),Color("ffe785"),Color("fffbda")],
	[Color("679140"),Color("1c5050"),Color("ffcf43"),Color("ffefac")],
	[Color("fff3db"),Color("3b337a"),Color("efaa25"),Color("42e9de")]]
var worn:=[0,0,0,0,0]
var draft:=[]
var hero:=0
var choice:=0
var progress:=[]
var error:=false

static func milestones(trek,puzzles) -> Array:
	return [0,0,0,trek.book.night_wins,trek.book.stars(),trek.book.best,puzzles.cleared(true),trek.clears]

static func available(id:int,values:Array) -> bool:
	return id>=0 and id<NAMES.size() and values[id]>=TARGET[id]

static func additions(before:Array,after:Array) -> Array:
	var unlocked:=[]
	for i in NAMES.size():
		if not available(i,before) and available(i,after): unlocked.append(i)
	return unlocked

func open(first:int,values:Array) -> void:
	progress=values.duplicate()
	draft=worn.duplicate()
	error=false
	focus(first)

func focus(id:int) -> void:
	hero=id
	choice=draft[id]

func preview(id:int) -> void:
	if id<0 or id>=NAMES.size(): return
	choice=id
	if available(id,progress): draft[hero]=id

func match_all() -> void:
	if available(choice,progress): draft.fill(choice)

func reset() -> void:
	choice=Outfit.ORIGINAL
	match_all()

func restore(values:Array,path:=PATH) -> bool:
	var config:=ConfigFile.new()
	if not FileAccess.file_exists(path) or config.load(path)!=OK: return false
	var choices=config.get_value("looks","heroes",[])
	if not choices is Array or choices.size()!=worn.size(): return false
	for i in worn.size():
		var id=choices[i]
		worn[i]=id if id is int and available(id,values) else 0
	return true

func save(path:=PATH) -> bool:
	if not available(choice,progress) or draft.size()!=worn.size(): return false
	for id in draft:
		if not id is int or not available(id,progress): return false
	if not path.is_empty():
		var config:=ConfigFile.new()
		config.set_value("looks","heroes",draft)
		var file:=ProjectSettings.globalize_path(path)
		if config.save(file+".tmp")!=OK or DirAccess.rename_absolute(file+".tmp",file)!=OK:
			error=true
			return false
	worn=draft.duplicate()
	error=false
	return true
