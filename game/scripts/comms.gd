extends Node
const QUICK=["这里集合","收到","需要支援","发现路线","稍等一下","漂亮！"]
const RATE=12000
var game
var box=LineEdit.new()
var team_only=false
var history=[]
var muted={}
var pins={}
var last={}
var last_audio={}
var mic:AudioStreamPlayer
var capture:AudioEffectCapture
var outputs={}
var silence_time=0.
var sending=false
var pending=PackedByteArray()
var cursor=0.

func setup(parent):
	game=parent
	name="Comms"
	game.add_child(self)
	game.ui.add_child(box)
	box.hide()
	box.max_length=80
	box.placeholder_text="输入消息，回车发送，Esc 取消"
	box.position=Vector2(120,470)
	box.size=Vector2(505,42)
	box.add_theme_font_override("font",game.ui.font)
	box.add_theme_font_size_override("font_size",18)
	box.text_submitted.connect(func(s):send(s,team_only);game.ui.open("play"))

func begin(team):
	team_only=team
	game.ui.open("chat")
	game.jump=false
	game.tap=false
	box.clear()
	box.show()
	box.grab_focus.call_deferred()

func mute(id):
	if muted.has(id):muted.erase(id)
	else:
		muted[id]=true
		if outputs.has(id):outputs[id].stop()

func forget(id):
	if outputs.has(id):
		outputs[id].queue_free()
		outputs.erase(id)
	muted.erase(id)
	last.erase(id)
	last_audio.erase(id)
	pins.erase(id)

func clear():
	stop_mic()
	for id in outputs.keys():forget(id)
	last.clear()
	last_audio.clear()
	muted.clear()
	history.clear()
	pins.clear()

func send(message:String,team=false,pin=false):
	if not game.me or not message.strip_edges():return
	if game.server:relay(1,message,team,pin)
	else:post.rpc_id(1,message,team,pin)

@rpc("any_peer","call_remote","reliable")
func post(message:String,team:bool,pin:bool):
	if game.server:relay(multiplayer.get_remote_sender_id(),message,team,pin)

func relay(id,message,team,pin):
	var p=game.players.get(id)
	var now=Time.get_ticks_msec()
	if not p or now-last.get(id,-800)<750:return
	var clean=message.left(80).replace("\n"," ").replace("\t"," ").replace("\r"," ").strip_edges()
	if not clean:return
	last[id]=now
	if pin:team=true
	if team and game.contest.personal():return
	for peer in game.players.values():
		if peer.uid<0 or (team and p.team!=peer.team):continue
		if peer.mine:receive(id,clean,team,pin,p.position)
		else:receive.rpc_id(peer.uid,id,clean,team,pin,p.position)

@rpc("authority","call_remote","reliable")
func receive(id:int,message:String,team:bool,pin:bool,pos:Vector3):
	var p=game.players.get(id)
	if not p or id in muted:return
	append(("队伍" if team else "全体")+"   "+p.nick+"   "+message,p.team)
	if pin:pins[id]=[pos,5.]

func append(message,side=-1):
	history.push_front([message,side,8.])
	if history.size()>5:history.pop_back()

func draw(ui):
	for i in (history.size() if ui.page=="chat" else mini(3,history.size())):
		var row=history[i]
		var fade=clampf(row[2],0.,1.) if ui.page!="chat" else 1.
		if not fade:continue
		var y=(435 if ui.page=="chat" else 475)-i*33
		ui.rect(36,y,592 if ui.page=="chat" else 401,31,Color(ui.INK,.81*fade))
		var color=ui.MUTED if row[1]<0 else ui.TEAM[row[1]].lightened(.48)
		var s=row[0]
		var width=ui.font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		if width>565 and ui.page=="chat":
			ui.draw_set_transform(Vector2(48,y+9),0,Vector2.ONE)
			ui.draw_multiline_string(ui.font,Vector2(0,5),s,HORIZONTAL_ALIGNMENT_LEFT,565,12,Color(color,fade),TextServer.BREAK_MANDATORY|TextServer.BREAK_GRAPHEME_BOUND,2)
			ui.draw_set_transform(Vector2.ZERO)
		else:ui.label(48,y+22,s.left(47) if s.length()>47 else s,16,Color(color,fade),ui.font,false,565 if ui.page=="chat" else 376)
	if ui.page=="chat":
		ui.rect(35,470,85,42,ui.INK)
		ui.label(77,498,"队伍" if team_only else "全体",18,ui.MINT,ui.bold,true)
	if ui.page=="wheel":
		var center=Vector2(640,360)
		ui.draw_circle(center,193,Color(ui.INK,.91))
		ui.draw_arc(center,193,0,TAU,96,ui.MINT,2,true)
		ui.label(640,366,"标记位置",17,ui.GOLD,ui.bold,true)
		for i in 6:
			var pt=center+Vector2.UP.rotated(TAU*i/6.)*126.
			ui.button("say_"+str(i),QUICK[i],pt.x-68,pt.y-23,136,46)
	if sending:ui.label(640,549,"●   队伍语音",15,ui.MINT,ui.bold,true)

func _process(dt):
	for row in history:row[2]-=dt
	for key in pins.keys():
		pins[key][1]-=dt
		if pins[key][1]<=0:pins.erase(key)
	var held=game.active and not game.contest.personal() and not game.contest.paused and not game.solo and game.options.voice and game.ui.page=="play" and game.prefs.held(KEY_V)
	if not held:
		if sending:stop_mic()
		return
	if not sending:start_mic()
	if not capture:return
	var n=mini(4096,capture.get_frames_available())
	if n<120:
		silence_time+=dt
		if silence_time>2.:
			game.ui.notice("未收到麦克风数据，请检查输入设备和系统权限")
			silence_time=0.
		return
	silence_time=0.
	var pcm=capture.get_buffer(n)
	var stride=maxf(.1,AudioServer.get_mix_rate()/float(RATE))
	while cursor<pcm.size():
		var frame=pcm[int(cursor)]
		var val=clampf((frame.x+frame.y)*.6,-1.,1.)
		pending.append(clampi(roundi(128.+127.*signf(val)*sqrt(absf(val))),0,255))
		cursor+=stride
	cursor-=pcm.size()
	while pending.size()>=480:
		var packet=pending.slice(0,480)
		pending=pending.slice(480)
		if game.server:route_audio(1,packet)
		else:talk.rpc_id(1,packet)

func start_mic():
	if not mic:
		ProjectSettings.set_setting("audio/driver/enable_input",true)
		capture=AudioEffectCapture.new()
		game.sound.bus("PushToTalk",capture)
		var idx=AudioServer.get_bus_index("PushToTalk")
		AudioServer.set_bus_mute(idx,true)
		capture=AudioServer.get_bus_effect(idx,0)
		mic=AudioStreamPlayer.new()
		add_child(mic)
		mic.bus="PushToTalk"
		mic.stream=AudioStreamMicrophone.new()
	capture.clear_buffer()
	mic.play()
	sending=true

func stop_mic():
	if mic:
		mic.stop()
		capture.clear_buffer()
	sending=false
	silence_time=0.
	cursor=0.
	pending.clear()

@rpc("any_peer","call_remote","unreliable_ordered",4)
func talk(packet:PackedByteArray):
	if game.server:route_audio(multiplayer.get_remote_sender_id(),packet)

func route_audio(id,packet):
	var speaker=game.players.get(id)
	if game.contest.personal() or not speaker or packet.size()!=480 or game.room.phase!="play":return
	var now=Time.get_ticks_msec()
	if now-last_audio.get(id,-100)<21:return
	last_audio[id]=now
	for p in game.players.values():
		if p.uid<0 or p.uid==id or p.team!=speaker.team:continue
		if p.mine:listen(id,packet)
		else:listen.rpc_id(p.uid,id,packet)

@rpc("authority","call_remote","unreliable",4)
func listen(id:int,packet:PackedByteArray):
	if id in muted or not game.options.voice or not game.players.has(id) or packet.size()!=480:return
	if not outputs.has(id):
		var out=AudioStreamPlayer.new()
		add_child(out)
		var stream=AudioStreamGenerator.new()
		stream.mix_rate=RATE
		stream.buffer_length=.24
		out.stream=stream
		outputs[id]=out
	var player=outputs[id]
	player.volume_db=linear_to_db(maxf(.0001,game.options.talk*.01*game.volume))
	if not player.playing:player.play()
	var playback=player.get_stream_playback()
	if not playback:return
	var samples=PackedVector2Array()
	samples.resize(packet.size())
	for i in packet.size():
		var value=(packet[i]-128)/127.
		samples[i]=Vector2.ONE*value*absf(value)
	playback.push_buffer(samples)
