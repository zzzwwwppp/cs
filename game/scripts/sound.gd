extends Node

var atmosphere := AudioStreamPlayer.new()
var volume := 0.65
var combat=preload("res://scripts/combat/combat_audio.gd").new()
var samples := {}
var pool: Array[AudioStreamPlayer] = []
var cursor := 0
var spatial=[]
var index=0
var game
var indoor=false
var sense=0.
var ambient_cache={}
var voices=[]
var grounded={}
var headless=false
var rng=RandomNumberGenerator.new()

func bus(label:String,effect:AudioEffect):
	if AudioServer.get_bus_index(label)>=0:return
	var slot=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(slot,label)
	AudioServer.add_bus_effect(slot,effect)


func _ready() -> void:
	# Small original effects, generated once in memory.
	combat.install(samples)
	add_child(atmosphere)
	game=get_parent()
	headless=DisplayServer.get_name()=="headless"
	if not headless:voices=DisplayServer.tts_get_voices_for_language("zh")
	var reverb=AudioEffectReverb.new()
	reverb.wet=.19
	reverb.room_size=.47
	bus("Interior",reverb)
	var low=AudioEffectLowPassFilter.new()
	low.cutoff_hz=1550
	bus("Muffled",low)
	for i in 24:
		var emitter=AudioStreamPlayer3D.new()
		emitter.max_distance=48.
		emitter.unit_size=4.
		emitter.max_db=0.
		emitter.panning_strength=1.25
		add_child(emitter)
		spatial.append(emitter)
	var recipes := {
		"cloth":[.24,66,33,.98],"land":[.22,254,41,.64],"jump":[.17,79,164,.81],
		"inspect":[.42,750,227,.32],"combo":[.58,580,1760,.04],"start":[.4,325,830,.04],
		"metal":[.144,265,77,.39],"sand":[.16,70,45,.93],
		"wood":[.18,160,78,.48],"snow":[.214,230,64,.96],
		"buy":[.25,589,1230,.04],"pickup":[.21,380,710,.1],
		"zoom":[.17,320,920,.07], "unzoom":[.18,860,305,.1],
		"step":[0.115,103,52,0.76],
		"hit":[0.105,1600,820,0.2], "point":[0.36,588,1244,0.02],
		"reload":[0.62,190,720,0.24], "switch":[0.19,410,180,0.41],
		"page":[.145,220,540,.03],"confirm":[.23,490,1200,.02],"error":[.24,370,127,.05],
		"ui":[0.105,520,815,0.01], "win":[1.25,260,1050,0.02]
	}
	for key in recipes:
		var spec: Array = recipes[key]
		samples[key] = tone(spec[0],spec[1],spec[2],spec[3])
	for item in preload("res://scripts/catalog.gd").KIT:
		if item.passive():continue
		if item.firearm() or item.melee():
			var cues=["fire","switch","inspect","heavy","impact"] if item.melee() else ["fire","switch","inspect","reload","empty"]
			for cue in cues:samples[item.code+"_"+cue]=load("res://audio/armory/"+item.code+"_"+cue+".wav")
		else:samples["pulse"+str(item.id)]=tone(.44,126,41,.81)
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

func weapon(item,cue,at=null,gain=0.):
	var key=item.code+"_"+cue
	if not samples.has(key):key=cue
	if at==null:play(key,gain)
	else:emit_at(key,at,gain)
func channel(key):
	if key in ["step","metal","sand","wood","snow","jump","land","cloth"]:return game.options.steps
	if key in ["ui","page","error","buy","confirm","pickup"]:return game.options.menu
	if key in ["point","combo","hit"] or key.left(-1) in combat.CUES:return game.options.confirm
	return game.options.effects
func play(key: String, db := 0.0) -> void:
	if volume<=0 or headless or not channel(key):
		return
	var voice := pool[cursor]
	cursor = (cursor+1)%pool.size()
	voice.stream = samples[key]
	voice.volume_db = linear_to_db(volume*channel(key)*.01)+db+(-9 if key in ["step","ui"] else 0)
	voice.pitch_scale=rng.randf_range(.96,1.045)
	voice.play()

func blocked(a:Vector3,b:Vector3):
	return not game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1)).is_empty()

func emit_at(key:String,pos:Vector3,db:=0.):
	if headless or not game.me or not volume or not channel(key):return
	var ear=game.me.eye()
	if ear.distance_squared_to(pos)>2304:return
	var wall=ear.distance_squared_to(pos)>4. and blocked(ear,pos)
	var source=spatial[index]
	index=(index+1)%spatial.size()
	source.stop()
	source.position=pos
	source.bus="Muffled" if wall else ("Interior" if indoor else "Master")
	source.stream=samples[key]
	source.volume_db=linear_to_db(volume*channel(key)*.01)+db-(8 if wall else 0)
	source.pitch_scale=rng.randf_range(.92,1.08)
	source.play()

func speak(words):
	if not headless and volume and game.options.speech and voices.size():
		DisplayServer.tts_speak(words,voices[0],roundi(game.options.speech*volume),1.,1.09,0,true)

func surface(level:int,at:Vector3)->String:
	if level==3 and at.x< -14 and at.x> -20:return "wood"
	if absf(at.y)>.4:return "metal" if level!=1 else "step"
	return ["step","sand","snow","metal","step"][level]

func movement(p,dt):
	var prev=grounded.get(p.uid)
	var now=p.position
	if prev==null or prev.life!=p.life or p.hp<=0:
		grounded[p.uid]={"life":p.life,"pos":now,"air":false,"dist":0.,"gear":p.slot,"see":false,"reload":false,"fall":0.}
		return
	var d=now-prev.pos
	prev.pos=now
	var at=now+Vector3.UP*.18
	if not p.mine and prev.gear!=p.slot:weapon(p.spec,"switch",p.eye(),-8)
	if not p.mine and not prev.reload and p.reload_left>0:weapon(p.spec,"reload",p.eye(),-9)
	if not prev.see and p.inspect>0:weapon(p.spec,"inspect",p.eye(),-8)
	prev.gear=p.slot
	prev.see=p.inspect>0
	prev.reload=p.reload_left>0
	if d.y>.053 and not prev.air and p.speed<.1:
		emit_at("jump",at,-7)
		prev.air=true
	if d.y<-.032:prev.fall+=absf(d.y)
	if absf(d.y)<.012 and (p.mine and p.is_on_floor() or not p.mine and (p.speed>.1 or prev.fall>.12)):
		if prev.fall>.53:emit_at("land",at,-4)
		prev.air=false
		prev.fall=0.
	if p.speed<.1:return
	prev.dist+=p.speed*dt
	if prev.dist>(1.46 if p.duck else 2.34 if p.speed>7 else 1.96):
		prev.dist=0.
		var db=-22. if p.duck else (-7. if p.speed>7 else -12.)
		emit_at(surface(game.map_id,now),at,db)
		emit_at("cloth",p.eye(),db-11.)

func _physics_process(dt):
	if headless or not game.me or game.victor>=0:return
	sense-=dt
	if sense<=0:
		sense=.32
		indoor=blocked(game.me.eye(),game.me.eye()+Vector3.UP*7.)
		for k in grounded.keys():
			if not game.players.has(k):grounded.erase(k)
	for id in game.players:movement(game.players[id],dt)

func ambience(level: int) -> void:
	atmosphere.stop()
	if level<0:
		for voice in spatial:voice.stop()
		for voice in pool:voice.stop()
		grounded.clear()
		if not headless and voices.size():DisplayServer.tts_stop()
	if level<0 or DisplayServer.get_name()=="headless": return
	if ambient_cache.has(level):
		atmosphere.stream=ambient_cache[level]
		atmosphere.play()
		return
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
		if level==3:layers+=wind*pow(.5+.5*sin(t*TAU/6.),3)*1.7
		if level in [0,2,3]:layers+=.026*sin(t*TAU*57)*sin(t*PI)
		data.encode_s16(i*2,clampi(int(layers*13100),-32767,32767))
	audio.data=data
	ambient_cache[level]=audio
	atmosphere.stream=audio
	atmosphere.play()

func _process(_dt: float) -> void:
	atmosphere.volume_db=linear_to_db(maxf(.00001,volume*game.options.get("ambient",65)*.01))-7
func preview(key,gain):
	if headless or gain<=0:return
	if key=="speech" and voices:
		DisplayServer.tts_speak("跃港行动，语音试听",voices[0],roundi(gain*100),1.,1.,0,true)
		return
	var player=pool[cursor]
	cursor=(cursor+1)%pool.size()
	player.stream=samples[{"ambient":"cloth","effects":"switch","confirm":"point","steps":"wood","menu":"ui","speech":"start"}.get(key,"confirm")]
	player.volume_db=linear_to_db(gain)-4
	player.play()
