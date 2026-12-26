extends Node

# Small procedural bell, wood and swish sounds, with no external audio files.
const RATE := 22050
var sounds := {}
var players := []
var muted := false
var cursor := 0

func _ready() -> void:
	for i in 10:
		var player := AudioStreamPlayer.new()
		add_child(player)
		players.append(player)
	_make("pick",[660,990],0.043,0.095)
	_make("drop",[440,659],0.036,0.125)
	_make("back",[440,330],0.066,0.112)
	_make("cast",[880,1320],0.055,0.136)
	_make("ice",[1760,1568,1175,880],0.054,0.43)
	_make("snow",[659,988,1318],0.105,0.44)
	_make("flare",[262,392,523],0.038,0.14)
	_make("bubble",[494,740,988],0.042,0.19)
	_make("honey",[784,988,1175],0.069,0.23)
	_make("ping",[1318,1046],0.035,0.119)
	_make("clack",[193,288],0.014,0.127)
	_make("go",[392,523,784],0.092,0.245)
	_make("win",[523,659,784,1046],0.118,0.46)
	_make("loss",[493,392,330],0.142,0.35)
	_make("draw",[523,392,523],0.14,0.31)

func _make(key: String, notes: Array, spacing: float, duration: float) -> void:
	var count := int((duration+spacing*(notes.size()-1))*RATE)
	var data := PackedByteArray()
	data.resize(count*2)
	for i in count:
		var y := 0.0
		for j in notes.size():
			var t := i/float(RATE)-j*spacing
			if t<0 or t>=duration:
				continue
			var a: float = TAU*notes[j]*t
			var env := minf(1.0,t*410)*pow(1.0-t/duration,3)
			if key=="clack":
				y += env*(sin(a+sin(2.71*a)*2.6)+0.32*sin(7.2*a))
			else:
				y += env*(sin(a)+0.22*sin(a*2.005)+0.14*sin(a*3.01))
		data.encode_s16(2*i,int(y*3440))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	sounds[key] = wav

func play(key: String) -> void:
	if not muted:
		var player := players[cursor] as AudioStreamPlayer
		cursor = (cursor+1)%players.size()
		player.stream = sounds[key]
		player.play()

func stop_all() -> void:
	for player in players:
		player.stop()
