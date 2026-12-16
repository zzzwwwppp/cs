extends SceneTree
# Silent loopback fixture. Never creates a microphone or presses push-to-talk.
var g
var host=false
var at=0
var sent=false
var speaker=0
var finished=false
func _initialize():run.call_deferred()
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.options.voice=0
	host=OS.get_cmdline_user_args()[0]=="host"
	if host:
		g.start_host(false)
		print("HOST_READY")
	else:g.join_room("127.0.0.1")
func stop(ok):
	finished=true
	print("FINISHED " if ok else "FAILED ","host" if host else "client")
	if g.active:g.leave()
	g.queue_free()
	await create_timer(.25).timeout
	quit(0 if ok else 1)
func _physics_process(dt):
	if finished or not is_instance_valid(g):return false
	var now=Time.get_ticks_msec()
	if now>14000:stop(false);return false
	if not g.active or g.players.size()<2:
		if sent and not host:stop(true)
		return false
	if not at:
		at=now
		if host:
			speaker=g.players.values()[1].uid
			g.players[speaker].change_side(g.me.team)
	if host:
		if now-at>500 and not sent:
			if g.comms.outputs.size():stop(false);return false
			print("PASS disabled receiver")
			g.options.voice=1
			sent=true
		if g.comms.outputs.has(speaker):
			var out=g.comms.outputs[speaker]
			if not g.comms.muted.has(speaker):
				if not out.playing:stop(false);return false
				print("PASS synthetic packet 480 samples")
				g.comms.mute(speaker)
			elif now-at>1450:
				print("PASS mute")
				stop(not out.playing and g.comms.mic==null)
	elif Engine.get_physics_frames()%4==0:
		var packet=PackedByteArray()
		packet.resize(480)
		packet.fill(128)
		g.comms.talk.rpc_id(1,packet)
		sent=true
	return false
