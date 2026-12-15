extends Node3D

const Arena = preload("res://scripts/arena.gd")
const Pilot = preload("res://scripts/pilot.gd")
const Interface = preload("res://scripts/interface.gd")
const Sound = preload("res://scripts/sound.gd")
const PORT := 27816
const LIMIT := 10
const GOAL := 30
const RESPAWN := 3.0
var arena := Arena.new()
var ui := Interface.new()
var sound := Sound.new()
var players := {}
var me: Pilot
var server := false
var solo := false
var active := false
var waiting := 0.0
var score := [0, 0]
var victor := -1
var nickname := ""
var local_ip := ""
var stage := 0
var sequence := 0
var last_seen := -1
var next_life := 0
var jump := false
var tap := false
var input_time := 0.0
var net_time := 0.0
var sensitivity := 1.0
var volume := 0.65
var cfg := ConfigFile.new()

func _ready() -> void:
	add_child(arena)
	add_child(sound)
	# No client-to-client RPCs. This also prevents peer relay traffic on disconnect.
	multiplayer.server_relay = false
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_failed)
	multiplayer.server_disconnected.connect(_lost)
	multiplayer.peer_disconnected.connect(_left)
	cfg.load("user://settings.cfg")
	sensitivity = clampf(cfg.get_value("prefs","look",1.0),0.3,2.5)
	volume = clampf(cfg.get_value("prefs","audio",0.65),0,1)
	sound.volume = volume
	nickname = cfg.get_value("prefs","nick","")
	if cfg.get_value("prefs","full",false):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	local_ip = addresses()
	ui.game = self
	add_child(ui)
	ui.open("home")

func save_options() -> void:
	cfg.set_value("prefs","look",sensitivity)
	cfg.set_value("prefs","audio",volume)
	cfg.set_value("prefs","nick",nickname)
	cfg.set_value("prefs","full",DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN)
	cfg.save("user://settings.cfg")

func addresses() -> String:
	var normal := PackedStringArray()
	var others := PackedStringArray()
	for ip in IP.get_local_addresses():
		if ip.contains(":") or ip.begins_with("127.") or ip.begins_with("169.254."):
			continue
		if ip.begins_with("192.168."):
			normal.insert(0,ip)
		elif ip.begins_with("10.") or (ip.begins_with("172.") and int(ip.get_slice(".",1)) in range(16,32)):
			normal.append(ip)
		else:
			others.append(ip)
	if normal.is_empty():
		normal = others
	return "  /  ".join(normal) if not normal.is_empty() else "未检测到局域网地址"

func start_host(practice: bool) -> void:
	if not practice:
		var peer := ENetMultiplayerPeer.new()
		var err := peer.create_server(PORT, LIMIT - 1)
		if err != OK:
			ui.notice("创建失败，请检查 UDP 端口 %d 是否已占用" % PORT)
			return
		multiplayer.multiplayer_peer = peer
	server = true
	solo = practice
	active = true
	arena.mode(false,solo)
	_register_player(1, nickname)
	_ui_play()

func join_room(address: String) -> void:
	var ip := address.strip_edges()
	if not ip.is_valid_ip_address() or ip.contains(":"):
		ui.notice("请输入房主的 IPv4 地址")
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip,PORT) != OK:
		ui.notice("无法建立连接，请检查地址和网络")
		return
	multiplayer.multiplayer_peer = peer
	cfg.set_value("prefs","ip",ip)
	save_options()
	waiting = 8.0
	ui.open("connecting")

func _connected() -> void:
	introduce.rpc_id(1,nickname)

func _lost() -> void:
	leave("房主已关闭房间或网络连接中断")

func _failed() -> void:
	leave("连接失败，请检查 IP、房间人数和防火墙")

func leave(message := "") -> void:
	if active or waiting > 0:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	active = false
	server = false
	solo = false
	waiting = 0.0
	stage = 0
	last_seen = -1
	victor = -1
	score = [0,0]
	me = null
	for p in players.values():
		p.queue_free()
	players.clear()
	arena.mode(true,false)
	ui.reset()
	ui.open("home")
	if not message.is_empty():
		ui.notice(message)

func _left(id: int) -> void:
	if server and players.has(id):
		disappear(id)
		_announce_left.call_deferred(id)

func _announce_left(id: int) -> void:
	if server and not solo and players.size()>1 and not players.has(id):
		disappear.rpc(id)

@rpc("authority","call_remote","reliable")
func disappear(id: int) -> void:
	if players.has(id):
		var p: Pilot = players[id]
		ui.notice(p.nick+" 已离开")
		players.erase(id)
		p.queue_free()

@rpc("any_peer","call_remote","reliable")
func introduce(title: String) -> void:
	if not server:
		return
	var id := multiplayer.get_remote_sender_id()
	if players.size() < LIMIT and not players.has(id):
		_register_player(id,title)

func _register_player(id: int, title: String) -> void:
	var counts := [0,0]
	var names := []
	for p in players.values():
		counts[p.team] += 1
		names.append(p.nick)
		if id != 1:
			appear.rpc_id(id,p.uid,p.nick,p.team,p.position,p.life)
	var side := 0 if counts[0] <= counts[1] else 1
	var label := title.strip_edges().replace("\n","").replace("\r","").replace("\t","").left(10)
	if label.is_empty():
		label = "领航员" if id == 1 else "队员"
	var base := label
	var n := 2
	while names.has(label):
		label = base.left(8) + str(n)
		n += 1
	var pos := spawn_point(side,counts[side])
	next_life += 1
	appear(id,label,side,pos,next_life)
	if not solo and id != 1:
		appear.rpc(id,label,side,pos,next_life)
		_publish(true)

func spawn_point(side: int, order: int) -> Vector3:
	var signum := 1.0 if side == 0 else -1.0
	var spots := [0.0,13.9,-13.9,4.2,-4.2,9.2,-9.2]
	for i in spots.size():
		var pos := Vector3(spots[(order+i)%spots.size()] * signum,0.08,24*signum)
		var clear := true
		for p in players.values():
			if p.hp > 0 and p.position.distance_to(pos)<1.1:
				clear = false
		if clear:
			return pos
	return Vector3(0,0.08,26*signum)

@rpc("authority","call_remote","reliable")
func appear(id: int, title: String, side: int, pos: Vector3, life: int) -> void:
	if players.has(id):
		return
	var p := Pilot.new()
	add_child(p)
	players[id] = p
	p.init(id,title,side,id==multiplayer.get_unique_id())
	p.spawn(pos,life,0.0)
	if p.mine:
		me = p
		if not server:
			waiting = 0
			active = true
			arena.mode(false,false)
			_ui_play()
	elif active:
		ui.notice(title+" 加入了"+["红队","蓝队"][side])

func _ui_play() -> void:
	ui.reset()
	ui.open("play")
	ui.notice("练习模式   /   击中蓝色训练靶" if solo else "已加入"+["红队","蓝队"][me.team]+"   /   率先达到 30 分")
	jump = false
	tap = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and active and ui.page == "play" and DisplayServer.get_name()!="headless":
		ui.open("pause")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		ui.escape()
		return
	if not active or ui.page!="play" or me.hp<=0:
		return
	if event is InputEventMouseMotion:
		me.rotation.y = wrapf(me.rotation.y-event.screen_relative.x*0.0022*sensitivity,-PI,PI)
		me.pitch = clampf(me.pitch-event.screen_relative.y*0.0022*sensitivity,-1.46,1.46)
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		tap = true
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE: jump = true
			KEY_R: action(3)
			KEY_1,KEY_2,KEY_3: action(event.physical_keycode-KEY_1)

func action(command: int) -> void:
	if server:
		_equip(me,command)
	else:
		equip.rpc_id(1,me.life,command)

@rpc("any_peer","call_remote","reliable")
func equip(life: int, command: int) -> void:
	var p: Pilot = players.get(multiplayer.get_remote_sender_id())
	if server and p and p.life==life:
		_equip(p,command)

func _equip(p: Pilot, command: int) -> void:
	if p.hp<=0 or victor>=0:
		return
	if command==3 and p.reload_left<=0 and p.ammo[p.slot]<Pilot.CAP[p.slot]:
		p.reload_left = Pilot.CHARGE[p.slot]
		if p.mine:
			sound.play("reload")
	elif command>=0 and command<3 and p.slot!=command:
		p.reload_left = 0
		p.set_tool(command)
		p.cooldown = maxf(p.cooldown,0.23)
		if p.mine:
			sound.play("switch")

func _physics_process(dt: float) -> void:
	if waiting>0:
		if waiting<=dt:
			_failed()
		else:
			waiting -= dt
	if not active or victor>=0:
		return
	if solo:
		arena.tick_targets(dt)
	if server:
		for p in players.values():
			_tick_status(p,dt)
	var controls: bool = ui.page == "play"
	if me.hp>0:
		if me.walk(dt,controls,jump):
			sound.play("step")
		var pressed := controls and (tap or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
		if server:
			if pressed:
				_fire(me)
		else:
			input_time -= dt
			if input_time<=0.0 or tap:
				input_time = 1.0/30
				motion.rpc_id(1,me.life,me.position,me.rotation.y,me.pitch,me.duck,me.speed,pressed)
	jump = false
	tap = false
	if server and not solo and players.size()>1 and victor<0:
		net_time -= dt
		if net_time<=0.0:
			net_time = 0.05
			_publish(false)

func _tick_status(p: Pilot, dt: float) -> void:
	if p.hp<=0:
		p.respawn = maxf(p.respawn-dt,0)
		if p.respawn<=0.001:
			next_life += 1
			p.spawn(spawn_point(p.team,p.deaths),next_life,1.2)
		return
	p.protection = maxf(0,p.protection-dt)
	p.cooldown = maxf(0,p.cooldown-dt)
	if p.reload_left>0:
		p.reload_left = maxf(0,p.reload_left-dt)
		if p.reload_left==0:
			p.ammo[p.slot] = Pilot.CAP[p.slot]

func _process(dt: float) -> void:
	if active:
		for p in players.values():
			p.animate(dt)

@rpc("any_peer","call_remote","unreliable_ordered",1)
func motion(life: int, pos: Vector3, yaw: float, tilt: float, low: bool, pace: float, pressed: bool) -> void:
	var p: Pilot = players.get(multiplayer.get_remote_sender_id())
	if not server or not p or p.life!=life or victor>=0 or p.hp<=0:
		return
	if not pos.is_finite() or not is_finite(yaw+tilt+pace) or absf(pos.x)>22 or absf(pos.z)>28 or pos.y< -0.2 or pos.y>6:
		return
	p.pose(pos,yaw,clampf(tilt,-1.46,1.46),low,clampf(pace,0,9))
	if pressed:
		_fire(p)

func _fire(p: Pilot) -> void:
	if p.hp<=0 or p.cooldown>0 or p.reload_left>0 or victor>=0:
		return
	var i := p.slot
	if p.ammo[i]<=0:
		_equip(p,3)
		return
	p.ammo[i] -= 1
	p.cooldown = Pilot.DELAY[i]
	p.protection = 0
	var start := p.eye()
	var end := start + p.look_direction()*85.0
	var query := PhysicsRayQueryParameters3D.create(start,end,7,[p.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var confirmed := false
	var down := false
	var defeated := ""
	if hit:
		end = hit.position
		var other = hit.collider
		if other is Pilot and other.team!=p.team and other.hp>0 and other.protection<=0:
			confirmed = true
			other.hp = maxi(0,other.hp-Pilot.POWER[i])
			if other.hp<=0:
				other.deaths += 1
				other.respawn = RESPAWN
				other.reload_left = 0.0
				other.alive(false)
				down = true
				defeated = other.nick
		elif solo and other in arena.targets:
			confirmed = true
			var health: int = other.get_meta("hp")-Pilot.POWER[i]
			other.set_meta("hp",health)
			if health<=0:
				down = true
				defeated = "训练靶"
				other.hide()
				other.collision_layer = 0
				other.set_meta("wake",RESPAWN)
	flash(p.uid,i,end,confirmed)
	if not solo:
		flash.rpc(p.uid,i,end,confirmed)
	if down:
		p.kills += 1
		score[p.team] += 1
		point(p.uid,defeated)
		if not solo:
			point.rpc(p.uid,defeated)
		if score[p.team]>=GOAL:
			victor = p.team
			finish()
		if not solo:
			_publish(true)

@rpc("authority","call_remote","reliable")
func point(id: int, defeated: String) -> void:
	var p: Pilot = players.get(id)
	if not p:
		return
	ui.feed(p.nick,defeated,p.team)
	if p.mine:
		ui.notice("击败  "+defeated)
		sound.play("point")

@rpc("authority","call_remote","unreliable",2)
func flash(id: int, index: int, end: Vector3, confirmed: bool) -> void:
	var p: Pilot = players.get(id)
	if not p or not me:
		return
	p.recoil = 1
	if p.mine and confirmed:
		ui.hit = 0.17
		sound.play("hit")
	sound.play("pulse"+str(index),0.0 if p.mine else -9.0-me.position.distance_to(p.position)*0.6)
	if DisplayServer.get_name()=="headless":
		return
	var start := p.hands.to_global(Vector3(0,0.01,-Pilot.REACH[index]))
	var beam := MeshInstance3D.new()
	var tube := BoxMesh.new()
	var dist := start.distance_to(end)
	tube.size = Vector3(0.022,0.022,maxf(dist,0.02))
	beam.mesh = tube
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = [Color("ffec79"),Color("58ffff"),Color("ff8fff")][index]
	beam.material_override = paint
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	beam.position = (start+end)*0.5
	if dist>0.01:
		beam.look_at(end)
	get_tree().create_timer(0.055).timeout.connect(beam.queue_free)

# Periodic snapshots heal dropped updates. Reliable snapshots mark round changes.
func _publish(reliable: bool) -> void:
	sequence += 1
	var rows := []
	for p in players.values():
		# One 68-byte row per player. Fixed-point positions in mm, time in ms.
		rows.append(PackedInt32Array([p.uid,p.life,roundi(p.position.x*1000),roundi(p.position.y*1000),
			roundi(p.position.z*1000),roundi(p.rotation.y*10000),roundi(p.pitch*10000),int(p.duck),
			roundi(p.speed*100),p.hp,p.kills,p.deaths,p.slot,p.ammo[p.slot],roundi(p.reload_left*1000),
			roundi(p.respawn*1000),roundi(p.protection*1000)]))
	if reliable:
		checkpoint.rpc(sequence,stage,score,victor,rows)
	else:
		state.rpc(sequence,stage,score,victor,rows)

@rpc("authority","call_remote","reliable")
func checkpoint(seq: int, round_id: int, points: Array, winner: int, rows: Array) -> void:
	state(seq,round_id,points,winner,rows)

@rpc("authority","call_remote","unreliable_ordered",1)
func state(seq: int, round_id: int, points: Array, winner: int, rows: Array) -> void:
	if not active or seq<=last_seen:
		return
	last_seen = seq
	score = points
	if stage!=round_id:
		stage = round_id
		if victor>=0:
			_ui_play()
	for row in rows:
		var p: Pilot = players.get(row[0])
		if not p:
			continue
		var pos := Vector3(row[2],row[3],row[4])/1000.0
		if p.life != row[1]:
			p.spawn(pos,row[1],row[16]*0.001)
		if not p.mine:
			p.pose(pos,row[5]*0.0001,row[6]*0.0001,bool(row[7]),row[8]*0.01)
		if p.mine and p.reload_left<=0 and row[14]>0:
			sound.play("reload")
		if p.mine and p.slot!=row[12]:
			sound.play("switch")
		p.hp = row[9]
		p.kills = row[10]
		p.deaths = row[11]
		p.set_tool(row[12])
		p.ammo[p.slot] = row[13]
		p.reload_left = row[14]*0.001
		p.respawn = row[15]*0.001
		p.protection = row[16]*0.001
		p.alive(p.hp>0)
	if winner>=0 and victor<0:
		finish()
	victor = winner

func finish() -> void:
	ui.open("end")
	sound.play("win")

func rematch() -> void:
	if not server or victor<0:
		return
	stage += 1
	score = [0,0]
	victor = -1
	arena.mode(false,solo)
	var counts := [0,0]
	for p in players.values():
		p.kills = 0
		p.deaths = 0
		next_life += 1
		p.spawn(spawn_point(p.team,counts[p.team]),next_life,0)
		counts[p.team] += 1
	_ui_play()
	if not solo:
		_publish(true)
