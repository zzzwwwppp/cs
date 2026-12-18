extends SceneTree

var game
var role := ""
var deadline := 0
var mode := 0
var revive_at := 0
var at := 0
var complete := false
var big := false
var resent=0

func _initialize() -> void:
	role = OS.get_cmdline_user_args()[0]
	deadline = Time.get_ticks_msec()+35000
	boot.call_deferred()

func boot() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.nickname = role
	game.ui.nick_box.text=role
	if role=="host":
		game.start_host(false)
		check(game.active,"room creation")
		print("HOST_READY")
	else:
		game.join_room("127.0.0.1")

func check(cond: bool, step: String) -> void:
	if not cond:
		stop("FAILED "+step)
	else:
		print("PASS ",role," ",step)

func stop(reason := "") -> void:
	if complete: return
	complete = true
	if reason:
		print("FAILED ",role," ",reason)
		quit(1)
	else:
		print("FINISHED ",role)
		quit(0)

func _physics_process(_dt: float) -> bool:
	if not game or complete: return false
	var now := Time.get_ticks_msec()
	if now>deadline:
		stop("timeout %d %s %s %d"%[mode,game.ui.page,str(game.score),game.players.size()])
		return false
	if not game.active:
		if role=="host" and mode==9:stop()
		if role=="client" and mode==5:
			check(game.ui.page=="home","host left")
			stop()
		return false
	if role.begins_with("extra"):
		if game.players.size()==10:
			big = true
			if at==0: at = now
		if big and now-at>=1200:
			check(game.score==[0,1],"late join score")
			game.leave()
			stop()
	elif role=="host":
		host(now)
	else:
		client(now)
	return false

func host(now: int) -> void:
	match mode:
		0:
			if game.players.size()==2:
				check(game.me.team==0 and game.me.hp==100,"initial host")
				mode = 1
		1:
			if game.me.hp==0:
				check(game.score==[0,1] and game.me.deaths==1,"client pulse defeated host")
				revive_at = now
				mode = 2
		2:
			if resent<3 and now-revive_at>[180,450,820][resent]:
				var replay=game.damage_rules.last.duplicate()
				replay.erase("report")
				for i in 8:game.combat_event.rpc_id(replay.attacker,replay)
				resent+=1
			if game.me.hp==100:
				check(resent==3,"24 delayed ENet duplicates injected")
				check(abs(now-revive_at-3000)<280,"3s respawn "+str(now-revive_at))
				check(game.me.position.x>10,"new spawn")
				print("ADD_EIGHT")
				mode = 3
		3:
			if game.players.size()==10:
				var red := 0
				for p in game.players.values():
					if p.team==0: red+=1
				check(red==5,"ten peers balanced")
				mode = 4
		4:
			if game.players.size()==2:
				check(game.players.values()[1].nick=="client","disconnect removal")
				game.me.position = Vector3(0,0.01,24)
				game.score[0] = 29
				mode = 5
		5:
			var other = game.players.values()[1]
			if other.duck and other.slot==2 and absf(other.position.x-1.0)<0.1:
				check(absf(other.pitch-0.08)<0.01,"equipment, crouch, position, pitch")
				mode=6
		6:
			if game.victor>=0:
				check(game.ui.page=="end" and game.score==[30,1],"end at 30")
				mode=7
				at=now
			else:
				var other = game.players.values()[1]
				var vec: Vector3 = other.eye()-game.me.eye()
				game.me.rotation.y = atan2(-vec.x,-vec.z)
				game.me.pitch = asin(vec.normalized().y)
				game.tap = true
		7:
			if now-at>900:
				game.rematch()
				at=now
				mode=8
		8:
			if now-at>1200:
				mode=9
				game.close_room()
		9:
			if not game.active:stop()

func client(now: int) -> void:
	match mode:
		0:
			check(game.me.team==1 and game.players.size()==2,"client team and roster")
			mode=1
		1:
			if game.score[1]==0:
				game.tap=true
			else:
				check(game.me.kills==1 and game.me.ammo[game.DB.MX4]<game.DB.item(game.DB.MX4).capacity,"authoritative KO and ammo")
				game.action(30)
				mode=2
		2:
			if game.score[0]==29:
				check(game.me.ammo[game.DB.MX4]==game.DB.item(game.DB.MX4).capacity and game.players.size()==2,"reload and roster")
				check(game.ui.feedback.confirmations==game.contest.stats.row(game.me).hits and game.ui.feedback.confirmations>0 and not game.ui.feedback.numbers,"dedup delayed feedback")
				game.action(102)
				game.me.position.x=1.0
				game.me.pitch=0.08
				var key := InputEventKey.new()
				key.keycode=KEY_CTRL
				key.pressed=true
				Input.parse_input_event(key)
				mode=3
		3:
			if game.victor>=0:
				check(game.ui.page=="end" and game.victor==0 and game.me.hp==0 and game.score==[30,1],"result synced")
				mode=4
		4:
			if game.stage==1:
				check(game.ui.page=="play" and game.me.hp==100 and game.score==[0,0],"rematch synced")
				mode=5
				at=now
