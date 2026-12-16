extends Node

var atmosphere := AudioStreamPlayer.new()
var volume := 0.65
var samples := {}
var pool: Array[AudioStreamPlayer] = []
var cursor := 0

func _ready() -> void:
	# Small original effects, generated once in memory.
	add_child(atmosphere)
	var recipes := {
		"metal":[.144,265,77,.39],"sand":[.16,70,45,.93],
		"wood":[.18,160,78,.48],"snow":[.214,230,64,.96],
		"buy":[.25,589,1230,.04],"pickup":[.21,380,710,.1],
		"zoom":[.17,320,920,.07], "unzoom":[.18,860,305,.1],
		"pulse0":[0.19,810,84,0.18], "pulse1":[0.14,1260,153,0.13],
		"pulse2":[0.33,530,48,0.29], "step":[0.115,103,52,0.76],
		"hit":[0.105,1600,820,0.2], "point":[0.36,588,1244,0.02],
		"reload":[0.62,190,720,0.24], "switch":[0.19,410,180,0.41],
		"ui":[0.105,520,815,0.01], "win":[1.25,260,1050,0.02]
	}
	for key in recipes:
		var spec: Array = recipes[key]
		samples[key] = tone(spec[0],spec[1],spec[2],spec[3])
	for item in preload("res://scripts/catalog.gd").KIT:
		samples["pulse"+str(item.id)] = tone(clampf(item.interval*1.4,0.11,0.48),item.frequency,90+item.id*7,0.12+item.id*0.007)
	for i in 14:
		var player := AudioStreamPlayer.new()
		add_child(player)
		pool.append(player)

func tone(duration: float, f0: float, f1: float, noise: float) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.mix_rate = 22050
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	var count := int(duration*wave.mix_rate)
	data.resize(count*2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 453
	var hiss := 0.0
	for i in count:
		var x := float(i)/count
		phase += TAU*lerpf(f0,f1,1-pow(1-x,3))/wave.mix_rate
		hiss = lerpf(hiss,rng.randf_range(-1,1),0.64)
		var env := minf(1,x*55)*pow(1-x,2.5)
		var sample := lerpf(0.68*sin(phase)+0.19*sin(phase*2.01),hiss,noise)
		data.encode_s16(i*2,int(sample*env*23700))
	wave.data = data
	return wave

func play(key: String, db := 0.0) -> void:
	if volume<=0 or DisplayServer.get_name()=="headless":
		return
	var voice := pool[cursor]
	cursor = (cursor+1)%pool.size()
	voice.stream = samples[key]
	voice.volume_db = linear_to_db(volume)+db+(-9 if key in ["step","ui"] else 0)
	voice.play()

func footstep(level: int, at: Vector3) -> void:
	var style: String=["step","sand","snow","metal","step"][level]
	if at.y>.4 or at.y<-.4: style="metal" if level!=1 else "step"
	if level==3 and at.x< -14 and at.x> -20: style="wood"
	play(style,-7)

func ambience(level: int) -> void:
	atmosphere.stop()
	if level<0 or DisplayServer.get_name()=="headless": return
	var audio := AudioStreamWAV.new()
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate=12000
	audio.loop_mode=AudioStreamWAV.LOOP_FORWARD
	audio.loop_end=72000
	var data:=PackedByteArray()
	data.resize(144000)
	var rng:=RandomNumberGenerator.new()
	rng.seed=level+918
	var wind:=0.0
	for i in 72000:
		var t:=float(i)/12000
		wind=lerpf(wind,rng.randf_range(-1,1),.034)
		var wave:=sin(t*TAU*[91,145,164,77,110][level])
		var layers:=wind*(.52+.31*sin(t*TAU/3))+.033*wave+.021*sin(t*TAU*220)
		data.encode_s16(i*2,int(layers*13100))
	audio.data=data
	atmosphere.stream=audio
	atmosphere.play()

func _process(_dt: float) -> void:
	atmosphere.volume_db=linear_to_db(maxf(.00001,volume))-7
