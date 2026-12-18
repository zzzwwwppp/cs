extends Node3D

const Arena = preload("res://scripts/arena.gd")
const Pilot = preload("res://scripts/pilot.gd")
const Interface = preload("res://scripts/interface.gd")
const Sound = preload("res://scripts/sound.gd")
const DB = preload("res://scripts/catalog.gd")
var damage_rules=preload("res://scripts/combat/damage_system.gd").new()
var training=preload("res://scripts/combat/training.gd").new()
var hitboxes=preload("res://scripts/combat/hitbox_manager.gd").new()
var interaction=preload("res://ui/hud/interaction.gd").new()
const PORT := 27816
const LIMIT := 10
const GOAL := 30
const RESPAWN := 3.0
var link=preload("res://scripts/systems/reconnect.gd").new()
var contest=preload("res://scripts/systems/round_manager.gd").new()
var room=preload("res://scripts/room.gd").new()
var squad=preload("res://scripts/squad.gd").new()
var arena := Arena.new()
var ui := Interface.new()
var sound := Sound.new()
var effects := preload("res://scripts/fx.gd").new()
var field := preload("res://scripts/field.gd").new()
var map_id := 0
var economy := false
var buy_seconds := 40
var reward := 400
var buy_left := 0.0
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
const Weapon=preload("res://scripts/equipment/weapon_controller.gd")
var heavy_tap=false
var tap := false
var mouse_grace := 0.0
var input_time := 0.0
var serial:=0
var net_time := 0.0
var sensitivity := 1.0
var volume := 0.65
var prefs=preload("res://scripts/preferences.gd").new()
var options:Dictionary=prefs.options
var cfg := ConfigFile.new()

func _ready() -> void:
	contest.setup(self)
	room.setup(self)
	squad.game=self
	add_child(squad)
	add_child(arena)
	add_child(sound)
	add_child(effects)
	if DisplayServer.get_name()!="headless":
		for id in DB.THROWS:DB.Spec.cached(DB.item(id).asset)
	field.name = "Field"
	field.game = self
	add_child(field)
	# No client-to-client RPCs. This also prevents peer relay traffic on disconnect.
	multiplayer.server_relay = false
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_failed)
	multiplayer.server_disconnected.connect(_lost)
	multiplayer.peer_disconnected.connect(_left)
	cfg.load("user://settings.cfg")
	prefs.init(cfg)
	Input.use_accumulated_input=false
	if DisplayServer.get_name()!="headless":Engine.max_fps=prefs.CAPS[options.limit]
	sensitivity = clampf(cfg.get_value("prefs","look",1.0),0.3,2.5)
	volume = clampf(cfg.get_value("prefs","audio",0.65),0,1)
	sound.volume = volume
	arena.configure(options.quality)
	effects.quality=arena.quality
	nickname = cfg.get_value("prefs","nick","")
	if cfg.get_value("prefs","full",false):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	local_ip = addresses()
	contest.bank.setup(contest)
	ui.game = self
	add_child(ui)
	if not cfg.get_value("prefs","full",false) and DisplayServer.get_name()!="headless" and ui.state.resolution in range(9) and not "--resolution" in OS.get_cmdline_args():
		DisplayServer.window_set_size(preload("res://ui/settings/options.gd").SIZES[ui.state.resolution])
	ui.open("home")
	if OS.get_cmdline_user_args().has("--offline-check"):
		var check=preload("res://scripts/systems/release_check.gd").new()
		add_child(check)
		check.run.call_deferred(self)

func save_options() -> void:
	prefs.save(cfg)
	if DisplayServer.get_name()!="headless":Engine.max_fps=prefs.CAPS[options.limit]
	cfg.set_value("prefs","look",sensitivity)
	cfg.set_value("prefs","audio",volume)
	cfg.set_value("prefs","nick",nickname)
	cfg.set_value("prefs","full",DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN)
	for key in options:
		cfg.set_value("prefs",key,options[key])
	cfg.save("user://settings.cfg")
	arena.configure(options.quality)
	effects.quality=arena.quality
	if me:
		apply_camera()

func apply_camera() -> void:
	me.base_fov = clampf(options.fov,60,110)
	me.sway=options.sway*.01
	me.prefs=prefs
	me.zoom_rate = clampf(options.transition,5,30)
	me.cancel_aim()

func aim_input(pressed: bool) -> void:
	if not me.allow_aim(): return
	var before := me.aim
	if options.hold:
		if pressed:
			me.aim = 1
			me.inspect = 0
		else:
			me.aim = 0
	elif pressed:
		me.cycle_aim()
	if before!=me.aim:
		sound.play("zoom" if me.aim else "unzoom")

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

func skirmish(number:int,difficulty:int):
	economy=false
	squad.offline=true
	squad.level=clampi(difficulty,0,3)
	start_host(true)
	squad.resize(clampi(number,1,9))
	room.balance()
	contest.begin()
	ui.notice("人机对战   /   "+squad.LEVELS[squad.level]+"   /   "+contest.cfg.NAMES[contest.cfg.kind])

func start_host(practice: bool) -> void:
	contest.cfg.normalize()
	economy=contest.cfg.kind==1 and not contest.cfg.free
	if not practice:
		var peer := ENetMultiplayerPeer.new()
		var err := peer.create_server(PORT, LIMIT - 1)
		if err != OK:
			ui.notice("创建失败，请检查 UDP 端口 %d 是否已占用" % PORT)
			return
		multiplayer.multiplayer_peer = peer
	server = true
	buy_left = buy_seconds
	solo = practice
	active = true
	arena.load_level(map_id)
	arena.mode(false,solo and not squad.offline)
	if solo and not squad.offline:training.reset(self)
	_register_player(1, nickname)
	if not room.enabled and not squad.offline:contest.begin()
	_ui_play()

func join_room(address: String,port:int=PORT) -> void:
	var ip := address.strip_edges()
	if not ip.is_valid_ip_address() or ip.contains(":"):
		ui.notice("请输入房主的 IPv4 地址")
		return
	var peer := ENetMultiplayerPeer.new()
	if not link.deadline:link.start(ip,port,room.password)
	if peer.create_client(ip,port) != OK:
		ui.notice("无法建立连接，请检查地址和网络")
		return
	multiplayer.multiplayer_peer = peer
	cfg.set_value("prefs","ip",ip)
	save_options()
	waiting = 8.0
	ui.open("connecting")

func _connected() -> void:
	introduce.rpc_id(1,nickname,ui.state.actor%2,ui.state.knife,link.token)

func _lost() -> void:
	if server or not (active or waiting>0):return
	if link.token and (active or link.deadline):link.retry(self)
	else:leave("房主已关闭房间或网络连接中断")

func _failed() -> void:
	if link.deadline:link.retry(self)
	elif waiting>0:leave("连接失败，请检查 IP、房间人数和防火墙")

@rpc("authority","call_remote","reliable")
func closed():
	link.clear()
	leave.call_deferred("房主已关闭房间")
@rpc("any_peer","call_remote","reliable")
func depart():
	if server:link.sessions.erase(multiplayer.get_remote_sender_id())
func close_room():
	if not server and active:
		depart.rpc_id(1)
		multiplayer.multiplayer_peer.host.flush()
	if not server or solo or not active or not multiplayer.get_peers().size():
		leave()
		return
	# Let the explicit shutdown reach clients before tearing down ENet.
	var transport=multiplayer.multiplayer_peer
	closed.rpc()
	transport.host.flush()
	await get_tree().create_timer(.2).timeout
	if server and multiplayer.multiplayer_peer==transport:leave()
func leave(message := "",keep_link:=false) -> void:
	if not keep_link:link.clear()
	if active or waiting > 0:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	damage_rules.reset()
	hitboxes.clear()
	contest.reset()
	room.reset()
	ui.pass_box.clear()
	squad.clear()
	field.reset()
	effects.reset()
	active = false
	server = false
	solo = false
	waiting = 0.0
	stage = 0
	last_seen = -1
	victor = -1
	score = [0,0]
	if me: me.cancel_aim()
	me = null
	for p in players.values():
		p.queue_free()
	players.clear()
	sound.ambience(-1)
	arena.load_level(0)
	arena.mode(true,false)
	ui.reset()
	ui.open("home")
	if not message.is_empty():
		ui.notice(message)

func _left(id: int) -> void:
	if server and players.has(id):
		link.park(self,id)
		disappear(id)
		room.departed(id)
		_announce_left.call_deferred(id)
		if contest.cfg.auto_fill:squad.fill.call_deferred()
		else:squad.desired=players.size()
		room.publish.call_deferred()

func _announce_left(id: int) -> void:
	if server and not solo and players.size()>1 and not players.has(id):
		disappear.rpc(id)

@rpc("authority","call_remote","reliable")
func disappear(id: int) -> void:
	if players.has(id):
		var p: Pilot = players[id]
		contest.drop(p)
		ui.notice(p.nick+" 已离开")
		players.erase(id)
		p.queue_free()

@rpc("any_peer","call_remote","reliable")
func introduce(title: String,appearance:int=0,blade:int=DB.TANTO,key:String="") -> void:
	if not server:
		return
	var id := multiplayer.get_remote_sender_id()
	if id<=1 or room.blocked.has(id) or key.length()!=32 or not key.is_valid_hex_number() or key in link.sessions.values():return
	if room.enabled and room.phase!="room" and (victor>=0 or not contest.cfg.join and not link.proofs.has(id)):
		room.expel.rpc_id(id)
		return
	if not players.has(id):squad.vacancy()
	if players.size() < contest.cfg.cap and not players.has(id):
		var saved=link.claim(id,key)
		_register_player(id,saved.get("nick",title),saved.get("actor",appearance),saved.get("blade",blade),saved)
		if contest.cfg.auto_fill:squad.fill()
		room.joined(id,saved.get("ready",false))
		if saved:contest.announce(players[id].nick+" 已重新连接")

@rpc("authority","call_remote","reliable")
func rules(paid: bool, seconds: int, bonus: int, level: int, round_id: int) -> void:
	map_id=level
	stage=round_id
	field.reset()
	effects.reset()
	arena.load_level(level)
	if active:
		room.phase="play"
		room.loaded_scene=null
		arena.mode(false,false)
		victor=-1
		_ui_play()
	economy=paid
	buy_seconds=seconds
	reward=bonus

func _register_player(id: int, title: String,appearance:int=0,blade:int=DB.TANTO,saved:Dictionary={}) -> void:
	if id==1:
		appearance=ui.state.actor%2
		blade=ui.state.knife
	if id!=1: rules.rpc_id(id,economy,buy_seconds,reward,map_id,stage)
	var counts := [0,0]
	var names := []
	for p in players.values():
		if not contest.observers.has(p.uid):counts[p.team] += 1
		names.append(p.nick)
		if id != 1:
			appear.rpc_id(id,p.uid,p.nick,p.team,p.position,p.life,p.variant,p.knife)
	var side := 0 if contest.cfg.party==2 or counts[0] <= counts[1] else 1
	var label := title.strip_edges().replace("\n","").replace("\r","").replace("\t","").left(10)
	if label.is_empty():
		label = "领航员" if id == 1 else "队员"
	var base := label
	var n := 2
	while names.has(label):
		label = base.left(8) + str(n)
		n += 1
	if saved and contest.cfg.party!=2:side=saved.team
	var pos := spawn_point(side,counts[side])
	next_life += 1
	if saved and saved.stage==stage and saved.epoch==contest.epoch and room.phase=="play" and saved.round==contest.state.round:pos=saved.values.position
	appear(id,label,side,pos,next_life,appearance,blade)
	if not solo and id != 1:
		appear.rpc(id,label,side,pos,next_life,appearance,blade)
		if not saved or not link.restore(self,players[id],saved):
			contest.join(players[id])
			if players[id].hp>0:contest.cfg.apply_kit(players[id])
		contest.share()
		field.share(id)
		supply(players[id])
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
func appear(id: int, title: String, side: int, pos: Vector3, life: int,appearance:int=-1,blade:int=DB.TANTO) -> void:
	if players.has(id):
		return
	var p := Pilot.new()
	add_child(p)
	players[id] = p
	p.variant=posmod(id,2) if appearance<0 else clampi(appearance,0,1)
	p.knife=blade if blade in DB.KNIVES else DB.TANTO
	p.visual=ui.state
	p.init(id,title,side,id==multiplayer.get_unique_id())
	p.spawn(pos,life,0.0)
	if economy: p.basic_kit()
	if p.mine:
		me = p
		apply_camera()
		if not server:
			waiting = 0
			link.deadline=0
			active = true
			arena.mode(false,false)
			_ui_play()
	elif active:
		ui.notice(title+" 加入了"+["红队","蓝队"][side])

func _ui_play() -> void:
	if room.phase=="room":return
	sound.ambience(map_id)
	sound.play("start")
	sound.speak("对局开始")
	ui.reset()
	ui.open("play")
	ui.notice("练习模式   /   击中蓝色训练靶" if solo and not squad.offline else contest.cfg.NAMES[contest.cfg.kind]+"    /    "+contest.cfg.summary())
	jump = false
	tap = false
	heavy_tap=false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and active and ui.page == "play" and DisplayServer.get_name()!="headless":
		ui.open("pause")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		ui.escape()
		return
	var key=prefs.translate(event.physical_keycode) if event is InputEventKey else null
	if active and contest.watch.handle(event,key):return
	if active and contest.paused:return
	if event is InputEventKey and get_viewport().gui_get_focus_owner() is LineEdit:return
	if event is InputEventKey and event.pressed and not event.echo and key==KEY_B and active and me.hp>0 and ui.page in ["play","shop"]:
		if contest.cfg.kind==5:
			ui.notice("本模式按个人得分自动轮换装备")
			return
		ui.selection=me.slot
		ui.open("play" if ui.page=="shop" else "shop")
		return
	if active and ui.page=="play" and event is InputEventKey and event.pressed and not event.echo:
		if training.key(self,key):return
	if not active or ui.page!="play" or me.hp<=0 or not contest.fighting():
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
		if me.spec.melee() and event.pressed:heavy_tap=true;tap=true
		else:aim_input(event.pressed)
	if event is InputEventMouseMotion:
		if mouse_grace>0: return
		var factor := sensitivity
		if me.aim:
			factor *= float(options.zoom_sens)*.0001*options.get("z"+str(me.zoom()),100) / me.magnification
		me.rotation.y = wrapf(me.rotation.y-event.screen_relative.x*0.0022*factor,-PI,PI)
		me.pitch = clampf(me.pitch-event.screen_relative.y*0.0022*factor,-1.46,1.46)
		me.camera.rotation.x=me.pitch
		me.inertia=(me.inertia+event.screen_relative*.00011).limit_length(.019)
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		tap = true
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if options.hold and me.aim and me.spec.optics.size()>1:
			me.aim = 3-me.aim
		else:
			var stride := 1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			action(DB.wheel(me,stride))
	if event is InputEventKey and event.pressed and not event.echo:
		match key:
			KEY_SPACE: jump = true
			KEY_R: action(30)
			KEY_F:
				if me.reload_left<=0:
					me.cancel_aim()
					me.inspect_style=randi()%2
					me.inspect = 1.6
			KEY_Q: action(me.previous if DB.held(me,me.previous) else me.fallback())
			KEY_G: action(31)
			KEY_E:
				var action_target=interaction.pick(self,me)
				if action_target:action(action_target[0],action_target[1])
			KEY_5:
				if carrying_flag(me):
					var home=contest.sites.bases[me.team]
					ui.notice("携带旗帜   /   返回己方基地   %d 米"%roundi(me.position.distance_to(home)))
			KEY_1,KEY_2,KEY_3,KEY_4:
				var index: int = DB.next_throw(me) if key==KEY_4 else me.pack[key-KEY_1]
				if index>=0: action(index)
				else: ui.notice("空栏位   /   按 B 选择装备")

func carrying_flag(p):
	return contest.cfg.kind==4 and contest.state.has("flags") and contest.state.flags.size()==2 and contest.state.flags[1-p.team].carrier==p.uid
func action(command: int, object_id: int=-1) -> void:
	if command-100 not in DB.GUARDS:
		if me.aim: sound.play("unzoom")
		me.cancel_aim()
		me.inspect = 0
	if server:
		_equip(me,command,object_id)
	else:
		serial+=1
		equip.rpc_id(1,me.life,command,object_id,serial)

@rpc("any_peer","call_remote","reliable")
func equip(life: int, command: int, object_id: int, seq: int) -> void:
	var p: Pilot = players.get(multiplayer.get_remote_sender_id())
	if server and room.phase=="play" and p and p.life==life and seq>p.last_order:
		p.last_order=seq
		_equip(p,command,object_id)

func supply(p: Pilot, message: String="", cue: String="") -> void:
	if p.uid<0:return
	if p.mine:
		contest.bank.local_event(cue,p.pack)
		if message:ui.notice(message)
		if cue:sound.play("buy" if cue=="refund" else cue)
	elif multiplayer.get_peers().has(p.uid):
		stock.rpc_id(p.uid,p.pack,p.ammo,p.spares,p.cash,p.preferred,p.armor,p.helmet,p.slot,message,cue)

@rpc("authority","call_remote","reliable")
func stock(pack:Array,ammo:Array,spares:Array,balance:int,chosen:int,vest:int,head:int,current:int,message:String,cue:String):
	if not me:return
	me.pack=pack
	me.knife=pack[2]
	me.ammo=ammo
	me.spares=spares
	me.cash=balance
	me.preferred=chosen
	me.armor=vest
	me.helmet=head
	me.set_tool(current)
	contest.bank.local_event(cue,pack)
	if message:ui.notice(message)
	if cue:sound.play("buy" if cue=="refund" else cue)

func _equip(p: Pilot, command: int, object_id: int=-1) -> void:
	if not server or p.hp<=0 or victor>=0 or contest.paused or contest.observers.has(p.uid):return
	if not contest.fighting() and (contest.state.phase!="buy" or command in [30,31,32]):return
	if command==41:
		arena.climate.operate(self,p,object_id)
		return
	if command==40:
		contest.bank.refund(p)
		return
	if command==30:
		if p.spec.firearm() and p.reload_left<=0 and p.ammo[p.slot]<p.spec.capacity:
			if not p.spares[p.slot] and not contest.cfg.infinite_ammo:return
			p.cancel_aim()
			p.inspect=0.
			p.reload_left=p.spec.load_time
			if p.mine:sound.weapon(p.spec,"reload")
		return
	if (contest.cfg.kind==5 or contest.cfg.loadout!=0) and command in [31,32]:return
	var note=""
	var cue=""
	if command==31:
		if p.spec.melee() or not field.drop(p):return
		p.ammo[p.slot]=0
		p.spares[p.slot]=0
		p.pack[p.spec.pocket]=DB.next_throw(p) if p.slot in DB.THROWS else -1
		p.preferred=p.fallback()
		command=p.preferred
		note="装备已丢弃"
	elif command==32:
		if object_id<0 or object_id!=field.nearest(p) or not field.entries.has(object_id):
			supply(p,"附近没有可拾取的装备")
			return
		var e: Dictionary=field.entries[object_id]
		command=e.id
		var item=DB.item(command)
		if not contest.bank.allowed(p,command) or item.passive():return
		if command in DB.THROWS:
			if p.ammo[command]+e.count>item.capacity or DB.count(p)+e.count>DB.BAG_LIMIT:
				supply(p,"投掷道具已满")
				return
			p.ammo[command]+=e.count
		else:
			if p.pack[item.pocket]>=0 and not field.drop(p,p.pack[item.pocket]):return
			p.ammo[command]=e.count
			p.spares[command]=e.spares
		field.remove(object_id)
		p.pack[item.pocket]=command
		note="已拾取  "+item.title
		cue="pickup"
	elif command>=100:
		command-=100
		if not DB.valid(command):return
		var item=DB.item(command)
		var old=p.pack[item.pocket] if item.pocket>=0 else -1
		if not contest.bank.buy(p,command):return
		if item.passive():
			supply(p,"已穿戴  "+item.title,"buy")
			return
		if command in DB.THROWS:
			supply(p,"已入包  "+item.title,"buy")
			return
		note="已装备  "+item.title
		if old>=0:note+="  ·  已替换 "+DB.item(old).title
		cue="buy"
	if not DB.held(p,command):return
	if command in DB.THROWS:p.pack[3]=command
	elif DB.item(command).firearm():p.preferred=command
	if command!=p.slot:
		p.set_tool(command)
		p.cooldown=maxf(p.cooldown,p.spec.switch_time)
		if p.mine:sound.weapon(p.spec,"switch")
	if note or command in DB.THROWS:supply(p,note,cue)

func use_item(p: Pilot) -> void:
	if p.slot not in DB.THROWS or p.ammo[p.slot]<=0:return
	field.toss(p)
	p.ammo[p.slot]-=1
	p.cooldown=p.spec.interval
	p.protection=0
	p.use_time=.48
	p.inspect=0
	var label=p.spec.title
	if not p.ammo[p.slot]:
		p.pack[3]=DB.next_throw(p)
		p.set_tool(p.return_slot if DB.held(p,p.return_slot) else p.fallback())
		p.use_time=.38
	supply(p,"投出  "+label,"switch")

func predict_input(p,heavy=false):
	if p.predict_left>0 or p.hp<=0 or p.reload_left>0:return
	if p.slot in DB.THROWS:
		p.use_time=.48
		p.predict_left=p.spec.interval
		return
	if p.spec.firearm() and p.ammo[p.slot]<=0:
		sound.weapon(p.spec,"empty")
		p.predict_left=.38
		ui.notice("弹匣已空" if p.spares[p.slot] else "备用弹药不足")
		return
	heavy=heavy and p.spec.melee()
	p.predict_left=p.spec.heavy_delay if heavy else p.spec.interval
	Weapon.animate(p,heavy)
	sound.weapon(p.spec,"heavy" if heavy else "fire")
func _physics_process(dt: float) -> void:
	link.tick(self)
	if waiting>0:
		if waiting<=dt:
			_failed()
		else:
			waiting -= dt
	if not active or victor>=0 or room.phase!="play":
		return
	contest.tick(dt)
	if contest.paused or victor>=0:
		jump=false
		heavy_tap=false
		tap=false
		return
	if not contest.fighting():
		tap=false
		heavy_tap=false
		if server and not solo and squad.human_count()>1:
			net_time-=dt
			if net_time<=0:
				net_time=.1
				_publish(false)
		return
	if solo and not squad.offline:
		training.tick(self,dt)
		arena.tick_targets(dt)
	if server:
		buy_left=maxf(buy_left-dt,0)
		field.tick(dt)
		arena.climate.host_step(dt,self)
		for id in players:
			_tick_status(players[id],dt)
		squad.tick(dt)
		if victor>=0:return
	if me.hp<=0 and ui.page=="shop": ui.open("play")
	var controls: bool = ui.page == "play"
	if me.hp>0:
		if me.position.y < -4.2: me.position=spawn_point(me.team,0)
		me.gravity=12. if contest.cfg.low_gravity else 22.
		me.walk(dt,controls,jump)
		var pressed := controls and (tap or me.spec.automatic and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
		if server:
			if pressed:
				_fire(me,heavy_tap)
		else:
			me.predict_left=maxf(0.,me.predict_left-dt)
			input_time -= dt
			if input_time<=0.0 or tap:
				input_time = 1.0/30
				serial+=1
				if pressed:predict_input(me,heavy_tap)
				motion.rpc_id(1,me.life,me.position,me.rotation.y,me.pitch,me.duck,me.speed,pressed and not tap,me.aim,serial,me.inspect)
				if tap and controls:single.rpc_id(1,me.life,serial,me.slot,me.position,me.rotation.y,me.pitch,me.duck,me.speed,me.aim,heavy_tap)
	jump = false
	tap = false
	heavy_tap=false
	if server and not solo and squad.human_count()>1 and victor<0:
		net_time -= dt
		if net_time<=0.0:
			net_time = 0.05
			_publish(false)

func _tick_status(p: Pilot, dt: float) -> void:
	if p.uid in contest.observers:return
	if p.buy_window>=0:p.buy_window=maxf(0.,p.buy_window-dt)
	if p.hp<=0:
		if contest.cfg.kind==1:return
		p.respawn = maxf(p.respawn-dt,0)
		if p.respawn<=0.001:
			if economy:
				p.basic_kit()
				if contest.cfg.each_life:p.buy_window=buy_seconds
			contest.respawn(p)
		return
	p.protection = maxf(0,p.protection-dt)
	p.cooldown = maxf(0,p.cooldown-dt)
	if p.reload_left>0:
		p.reload_left = maxf(0,p.reload_left-dt)
		if p.reload_left==0:
			var missing=p.spec.capacity-p.ammo[p.slot]
			var take=missing if contest.cfg.infinite_ammo else mini(missing,p.spares[p.slot])
			p.ammo[p.slot]+=take
			if not contest.cfg.infinite_ammo:p.spares[p.slot]-=take
			supply(p)

func _process(dt: float) -> void:
	mouse_grace=maxf(0,mouse_grace-dt)
	if active:
		for id in players:
			players[id].animate(dt)
		contest.watch.update(dt)
		hitboxes.debug(self)

@rpc("any_peer","call_remote","unreliable_ordered",1)
func motion(life: int, pos: Vector3, yaw: float, tilt: float, low: bool, pace: float, pressed: bool, sight: int, seq:int, examine:float) -> void:
	var p: Pilot = players.get(multiplayer.get_remote_sender_id())
	if not server or not contest.fighting() or not p or p.life!=life or victor>=0 or p.hp<=0:
		return
	if seq<=p.last_input or not is_finite(examine):return
	p.last_input=seq
	p.inspect=clampf(examine,0,1.6)
	if not pos.is_finite() or not is_finite(yaw+tilt+pace) or absf(pos.x)>22 or absf(pos.z)>28 or pos.y< -3.8 or pos.y>9:
		return
	p.pose(pos,yaw,clampf(tilt,-1.46,1.46),low,clampf(pace,0,9))
	p.aim = clampi(sight,0,p.spec.optics.size()) if p.allow_aim() else 0
	if pressed and p.spec.automatic:
		_fire(p)

# One-off clicks use a reliable ordered stream. Movement never waits for retransmits.
@rpc("any_peer","call_remote","reliable",5)
func single(life:int,seq:int,slot:int,pos:Vector3,yaw:float,tilt:float,low:bool,pace:float,sight:int,heavy:bool):
	if not server or not contest.fighting():return
	var p=players.get(multiplayer.get_remote_sender_id())
	if not p or p.life!=life or seq<=p.last_click or seq<=p.last_order or p.slot!=slot:return
	if not pos.is_finite() or not is_finite(yaw+tilt+pace) or p.position.distance_squared_to(pos)>4.:return
	p.last_click=seq
	var eye=p.eye()
	if not sound.blocked(eye,pos+Vector3.UP*p.eye_y):eye=pos+Vector3.UP*p.eye_y
	var direction=-Basis.from_euler(Vector3(clampf(tilt,-1.46,1.46),yaw,0.)).z
	_fire(p,heavy,[eye,direction,clampf(pace,0,10.),low,clampi(sight,0,p.spec.optics.size())])
func _fire(p: Pilot,heavy=false,view=null) -> void:
	if not server or not contest.fighting() or p.hp<=0 or p.cooldown>0 or p.reload_left>0 or victor>=0:
		return
	var i := p.slot
	p.inspect=0
	if i in DB.THROWS:
		use_item(p)
		return
	if p.spec.firearm() and p.ammo[i]<=0:
		if p.mine:
			sound.weapon(p.spec,"empty")
			ui.notice("备用弹药不足" if not p.spares[i] and not contest.cfg.infinite_ammo else "弹匣已空")
		p.cooldown=.38
		_equip(p,30)
		return
	if p.spec.firearm(): p.ammo[i] -= 1
	heavy=heavy and p.spec.melee()
	contest.stats.row(p).shots+=1
	p.cooldown = p.spec.heavy_delay if heavy else p.spec.interval
	p.protection = 0
	var start:Vector3=p.eye() if not view else view[0]
	var forward:Vector3=p.look_direction() if not view else view[1]
	var hit={}
	if p.spec.melee():hit=Weapon.sweep(self,p,start,forward)
	else:
		forward=Weapon.direction(p,forward,p.speed if not view else view[2],p.duck if not view else view[3],p.aim if not view else view[4])
		hit=hitboxes.trace(self,p,start,forward,p.spec.distance)
	Weapon.animate(p,heavy)
	var end=start+forward*p.spec.distance
	var confirmed := false
	var material=-1
	var broken=false
	if hit:
		if not hit.has("zone"):material=effects.Impact.resolve(self,hit,forward)
		end = hit.position
		if hit.collider.has_meta("portal"):
			broken=arena.climate.operate(self,p,hit.collider.get_meta("portal"),true)
		elif hit.has("zone"):confirmed=damage(p,hit.collider,p.spec.heavy_damage if heavy else p.spec.power,hit.zone,end,i)
	flash(p.uid,i,end,confirmed,hit.get("normal",Vector3.ZERO),material,broken,heavy)
	if not solo: flash.rpc(p.uid,i,end,confirmed,hit.get("normal",Vector3.ZERO),material,broken,heavy)

func damage(p: Pilot, other, amount:int, zone:int=-1, where:=Vector3.ZERO, tool:int=-1)->bool:
	var weapon=p.slot if tool<0 else tool
	var e=damage_rules.resolve(self,p,other,amount,zone,where,weapon)
	if not e:return false
	var actor=other is Pilot
	var counts=not actor or contest.opponent(p,other)
	if counts:contest.stats.strike(p,other,e)
	if e.kill:
		if actor:
			other.deaths+=1
			other.respawn=contest.cfg.wait_time()
			other.reload_left=0
			other.alive(false)
		else:
			other.hide()
			other.collision_layer=0
			other.set_meta("wake",RESPAWN)
	combat_event(e)
	if not solo:
		# A report goes only to its owner. Spectators receive posture tags without attacker coordinates.
		var public_event={"stage":stage,"seq":e.seq,"victim":e.victim,"life":e.life,"zone":zone,"loss":e.loss,
			"absorbed":e.absorbed,"helmet_break":e.helmet_break,"armor_break":e.armor_break,"kill":e.kill,"side":e.side}
		for peer in multiplayer.get_peers():
			if peer==other.uid:
				combat_event.rpc_id(peer,e)
			elif peer==p.uid:
				var own=e.duplicate()
				own.erase("report")
				combat_event.rpc_id(peer,own)
			elif players.has(peer):combat_event.rpc_id(peer,public_event)
	if e.kill and counts:
		p.kills+=1
		var helpers=[]
		for uid in contest.stats.hits.get(other.uid,{}):
			if uid!=p.uid and players.has(uid) and contest.elapsed-contest.stats.hits[other.uid][uid]<=12.:helpers.append(uid)
		point(p.uid,other.nick,weapon,e.kind,helpers,other.uid)
		if not solo:point.rpc(p.uid,other.nick,weapon,e.kind,helpers,other.uid)
		contest.point(p,other)
		if not solo and victor<0:_publish(true)
	return true

@rpc("authority","call_remote","reliable")
func combat_event(e:Dictionary):
	if not active or not me or not damage_rules.accept(e,stage):return
	var target=players.get(e.victim)
	if e.victim<=-100 and solo:target=arena.targets[-100-e.victim]
	if not target or target.life!=e.life:return
	var actor=target.rig if target is Pilot else target.get_child(0)
	if actor and actor.has_method("react") and not e.kill:actor.react(e)
	var mine=e.get("attacker",0)==me.uid and e.get("shooter_life",-1)==me.life
	if mine:
		ui.combat.amount=e.loss if e.loss else e.absorbed
		ui.feedback.confirm(self,e)
	if target==me:ui.feedback.injury(self,e)

@rpc("authority","call_remote","reliable")
func point(id: int, defeated: String,weapon:int=-1,kind:String="body",helpers:Array=[],victim_id:int=0) -> void:
	var p: Pilot = players.get(id)
	if not p:
		return
	ui.feed(p.nick,defeated,p.team,p.slot if weapon<0 else weapon,kind,helpers,id,victim_id)
	if p.mine:
		ui.overlay.point(self)
		ui.notice("击败  "+defeated)

@rpc("authority","call_remote","unreliable",2)
func flash(id: int, index: int, end: Vector3, confirmed: bool, normal: Vector3, material:int=-1,broken:bool=false,heavy:bool=false) -> void:
	var p: Pilot = players.get(id)
	if not p or not me:
		return
	if not p.mine or server:
		if not server and p.slot==index:Weapon.animate(p,heavy)
		sound.weapon(DB.item(index),"heavy" if heavy else "fire",null if p.mine else p.eye(),0. if p.mine else -3.)
	if confirmed and index in DB.KNIVES:sound.weapon(DB.item(index),"impact",end)
	if DisplayServer.get_name()=="headless":
		return
	var start := p.hands.to_global(Vector3(0,0.01,-DB.item(index).reach))
	var tint := DB.item(index).accent
	if DB.item(index).firearm(): effects.trace(start,end,tint)
	if material>=0 and normal.length_squared()>.9:
		if ui.state.impacts:effects.Impact.emit(effects,end,normal,material,broken)
		sound.combat.play(sound,"surface"+str(material),-1,end)
	elif confirmed:effects.burst(end,Color("846954"),Vector3.ZERO)

func impact(pos: Vector3,c: Color) -> void:
	if DisplayServer.get_name()!="headless": effects.burst(pos,c,Vector3.UP)

# Periodic snapshots heal dropped updates. Reliable snapshots mark round changes.
func _publish(reliable: bool) -> void:
	sequence += 1
	var rows := []
	for p in players.values():
		# One fixed-width row per player. Fixed-point positions in mm, time in ms.
		rows.append(PackedInt32Array([p.uid,p.life,roundi(p.position.x*1000),roundi(p.position.y*1000),
			roundi(p.position.z*1000),roundi(p.rotation.y*10000),roundi(p.pitch*10000),int(p.duck),
			roundi(p.speed*100),p.hp,p.kills,p.deaths,p.slot,p.ammo[p.slot],roundi(p.reload_left*1000),
			roundi(p.respawn*1000),roundi(p.protection*1000),p.aim,p.armor,p.helmet,p.cash,roundi(p.use_time*1000),roundi(p.inspect*1000),roundi(p.buy_window*1000),p.spares[p.slot],p.last_input,p.last_click,p.last_order,int(p.heavy)]))
	if reliable:
		checkpoint.rpc(sequence,stage,score,victor,rows,buy_left)
	else:
		state.rpc(sequence,stage,score,victor,rows,buy_left)

@rpc("authority","call_remote","reliable")
func checkpoint(seq: int, round_id: int, points: Array, winner: int, rows: Array, remaining: float) -> void:
	state(seq,round_id,points,winner,rows,remaining)

@rpc("authority","call_remote","unreliable_ordered",1)
func state(seq: int, round_id: int, points: Array, winner: int, rows: Array, remaining: float) -> void:
	if not active or seq<=last_seen or round_id!=stage:
		return
	last_seen = seq
	buy_left = remaining
	score = points
	for row in rows:
		var p: Pilot = players.get(row[0])
		if not p:
			continue
		var pos := Vector3(row[2],row[3],row[4])/1000.0
		if p.life != row[1]:
			p.spawn(pos,row[1],row[16]*0.001)
			p.rotation.y=row[5]*.0001
			p.pitch=row[6]*.0001
		if not p.mine:
			p.pose(pos,row[5]*0.0001,row[6]*0.0001,bool(row[7]),row[8]*0.01)
		if p.mine and p.reload_left<=0 and row[14]>0:
			sound.weapon(DB.item(row[12]),"reload")
		if p.mine and p.slot!=row[12]:
			sound.weapon(DB.item(row[12]),"switch")
		p.buy_window=row[23]*.001
		p.hp = row[9]
		p.kills = row[10]
		p.deaths = row[11]
		p.set_tool(row[12])
		p.ammo[p.slot] = row[13]
		p.spares[p.slot]=row[24]
		p.last_ack=maxi(row[25],maxi(row[26],row[27]))
		p.heavy=bool(row[28])
		p.reload_left = row[14]*0.001
		p.respawn = row[15]*0.001
		p.protection = row[16]*0.001
		if not p.mine:
			p.aim = row[17]
			p.inspect=row[22]*.001
		p.armor = row[18]
		p.helmet = row[19]
		p.cash = row[20]
		p.use_time = row[21]*.001
		if p.reload_left>0: p.cancel_aim()
		p.alive(p.hp>0)
	var ended=winner>=0 and victor<0
	victor = winner
	if ended:finish()

func finish() -> void:
	if ui.page=="end":return

	if room.enabled:room.auto_back=12.
	for p in players.values():p.victory=contest.won(p)
	ui.overlay.finish(self)
	ui.open("end")
	sound.play("win")
	sound.speak("比赛结束" if contest.personal() else ["红队","蓝队"][victor]+"获胜")

func switch_level(level: int) -> void:
	if not server or not active or level not in range(5): return
	map_id=level
	arena.load_level(level)
	rematch(true)

func rematch(changing:=false) -> void:
	if not server or (victor<0 and not changing):
		return
	room.round_time=0.
	contest.cfg.normalize()
	economy=contest.cfg.kind==1 and not contest.cfg.free
	stage += 1
	if not solo:
		rules.rpc(economy,buy_seconds,reward,map_id,stage)
	field.reset()
	effects.reset()
	buy_left=buy_seconds
	score = [0,0]
	victor = -1
	arena.mode(false,solo and not squad.offline)
	var counts := [0,0]
	for p in players.values():
		if contest.last_kind in [1,5] or not DB.held(p,p.preferred) or p.pack[0]<0 or contest.cfg.loadout:
			p.pack=DB.ready_kit(p.team,p.knife)
			p.preferred=p.pack[0]
		p.kills = 0
		p.deaths = 0
		next_life += 1
		p.spawn(spawn_point(p.team,counts[p.team]),next_life,0)
		if economy:
			p.cash=3200
			p.basic_kit()
		supply(p)
		counts[p.team] += 1
	contest.begin()
	_ui_play()
	if not solo:
		_publish(true)
