extends Node

var volume := 0.65
var samples := {}
var pool: Array[AudioStreamPlayer] = []
var cursor := 0

func _ready() -> void:
	# Small original effects, generated once in memory.
	var recipes := {
		"pulse0":[0.19,810,84,0.18], "pulse1":[0.14,1260,153,0.13],
		"pulse2":[0.33,530,48,0.29], "step":[0.115,103,52,0.76],
		"hit":[0.105,1600,820,0.2], "point":[0.36,588,1244,0.02],
		"reload":[0.62,190,720,0.24], "switch":[0.19,410,180,0.41],
		"ui":[0.105,520,815,0.01], "win":[1.25,260,1050,0.02]
	}
	for key in recipes:
		var spec: Array = recipes[key]
		samples[key] = tone(spec[0],spec[1],spec[2],spec[3])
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
