extends RefCounted
# Cosmetic preferences are independent of campaign saves and combat rules.
const AUTO:=0
const DAY:=1
const NIGHT:=2
const BLOSSOM:=3
const HARVEST:=4
const WINTER:=5
const PATH:="user://board-style.cfg"
const NAMES:=["跟随关卡","晴日溪谷","星灯月夜","樱雨花庭","金穗风车","雪松山谷"]
const DETAILS:=["随夜巡和雪境切换","林间小溪与萤火","蓝紫月光与暖灯","花瓣、锦鲤与红桥","风车、南瓜与秋叶","飘雪松林与冰晶"]
const TILES:=["跟随场景","薄荷","暮蓝","桃花","蜂蜜","冰湖"]
const PALETTES:=[
	[],["f4dfb8","dbb48a","c8e5c6","96c9b4"],["ac8dba","8473ab","65acbc","5083a7"],
	["ffd3cb","ec9fb3","c4eddf","86cfcf"],["ffe092","eeab5b","c8d983","80b77d"],
	["f4e5ed","dbbcda","afdcf6","7abbe2"]]
var landscape:=AUTO
var tiles:=AUTO
var weather:=true

func scene_for(night:bool,stage:int) -> int:
	if landscape!=AUTO: return landscape
	if stage>=0: return WINTER
	return NIGHT if night else DAY

func palette_for(scene:int) -> int:
	return scene if tiles==AUTO else tiles

func copy():
	var item=get_script().new()
	item.landscape=landscape
	item.tiles=tiles
	item.weather=weather
	return item

func restore(path:=PATH) -> bool:
	var file:=ConfigFile.new()
	if not FileAccess.file_exists(path) or file.load(path)!=OK: return false
	var scene=file.get_value("board","landscape",AUTO)
	var color=file.get_value("board","tiles",AUTO)
	var particles=file.get_value("board","weather",true)
	if typeof(scene)!=TYPE_INT or scene<0 or scene>=NAMES.size(): return false
	if typeof(color)!=TYPE_INT or color<0 or color>=TILES.size() or typeof(particles)!=TYPE_BOOL: return false
	landscape=scene
	tiles=color
	weather=particles
	return true

func save(path:=PATH) -> bool:
	var file:=ConfigFile.new()
	file.set_value("board","landscape",landscape)
	file.set_value("board","tiles",tiles)
	file.set_value("board","weather",weather)
	return file.save(path)==OK
