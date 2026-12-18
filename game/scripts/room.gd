extends Node
const PORT=27817
const PROTOCOL="PS28.1"
var game
var title="跃港行动"
var password=""
var enabled=false
var phase="play"
var rooms={}
var socket:PacketPeerUDP
var refresh=0.
var token=""
var challenges={}
var ready_list={}
var votes={}
var countdown=0.
var loading=0.
var pending=""
var target=0
var loaded_count=0
var loaded={}
var round_time=0.
var period=0.
var auto_back=0.
var last_error=""
var loaded_scene
var nonce=0
var blocked={}
var protocol=PROTOCOL
var poll={}
var poll_time=0.
var lobby_tick=0.
var latencies={}

func setup(parent):
	game=parent
	name="Room"
	game.add_child(self)
	multiplayer.auth_callback=auth
	multiplayer.auth_timeout=6.
	multiplayer.peer_authenticating.connect(challenge)
	multiplayer.peer_authentication_failed.connect(auth_failed)

func challenge(id):
	if game.server:
		challenges[id]=Crypto.new().generate_random_bytes(16).hex_encode()
		multiplayer.send_auth(id,("C"+challenges[id]).to_utf8_buffer())

func auth_failed(id):
	challenges.erase(id)
	if not game.server and game.waiting>0:
		reject.call_deferred("身份验证超时，请检查版本和局域网")

func auth(id:int,data:PackedByteArray):
	if data.size()>160:return
	var s=data.get_string_from_utf8()
	if game.server:
		if not challenges.has(id):return
		var reply="OK"
		var resume=game.link.recognize(id,challenges[id],s.get_slice("|",2))
		if s.get_slice("|",0)!=PROTOCOL:reply="网络版本不一致，请使用 V2.8"
		elif enabled and (game.victor>=0 and phase!="room" or (phase!="room" and not game.contest.cfg.join and not resume) or game.squad.human_count()>=game.contest.cfg.cap):reply="房间已满或当前阶段禁止加入"
		elif s.get_slice("|",2) and not resume:reply="重连已过期或原连接尚未断开"
		elif s.get_slice("|",1)!=(challenges[id]+password).sha256_text():reply="房间密码错误"
		challenges.erase(id)
		multiplayer.send_auth(id,reply.to_utf8_buffer())
		if reply=="OK":multiplayer.complete_auth(id)
	elif id==1:
		if s.begins_with("C"):
			multiplayer.send_auth(1,(protocol+"|"+(s.substr(1)+password).sha256_text()+"|"+game.link.proof(s.substr(1))).to_utf8_buffer())
		elif s=="OK":
			multiplayer.complete_auth(1)
		else:reject.call_deferred(s.left(30))

func reject(message):
	if game.waiting>0:
		last_error=message
		if game.link.deadline:game.link.retry(game)
		else:game.leave(message)

func close_socket():
	if socket:socket.close()
	socket=null

func reset():
	close_socket()
	password=""
	enabled=false
	phase="play"
	ready_list.clear()
	votes.clear()
	rooms.clear()
	challenges.clear()
	loaded.clear()
	blocked.clear()
	poll.clear()
	latencies.clear()
	pending=""
	loaded_scene=null
	auto_back=0
	countdown=0
	round_time=0.

func host(label,secret):
	close_socket()
	password=secret
	title=label.strip_edges().left(18) if label.strip_edges() else "跃港行动"
	enabled=true
	phase="room"
	game.start_host(false)
	if not game.active:
		reset()
		return
	socket=PacketPeerUDP.new()
	if socket.bind(PORT,"0.0.0.0")!=OK:
		close_socket()
		game.ui.notice("自动发现不可用，可通过 IP 连接")
	wait_room()

func discover():
	if socket or game.active:return
	socket=PacketPeerUDP.new()
	if socket.bind(0,"0.0.0.0")!=OK:
		close_socket()
		return
	socket.set_broadcast_enabled(true)
	refresh=0

func network(dt):
	if game.ui.page=="join" and not game.active:discover()
	elif not game.server and socket:close_socket()
	if not socket:return
	var now=Time.get_ticks_msec()
	refresh-=dt
	if not game.server and refresh<=0:
		refresh=1.75
		for k in rooms.keys():
			if now-rooms[k].stamp>5100:rooms.erase(k)
		token=str(now)
		for addr in ["255.255.255.255","127.0.0.1"]:
			socket.set_dest_address(addr,PORT)
			socket.put_packet(("PortShift?"+token).to_utf8_buffer())
	for n in mini(socket.get_available_packet_count(),32):
		var raw=socket.get_packet()
		var ip=socket.get_packet_ip()
		if raw.size()>768:continue
		var data=raw.get_string_from_utf8()
		if game.server:
			if not data.begins_with("PortShift?") or not data.substr(10).is_valid_int():continue
			var info=[PROTOCOL,data.substr(10),title,game.me.nick,game.map_id,game.economy,game.players.size(),not password.is_empty(),phase,game.squad.brains.size(),game.contest.cfg.kind,game.contest.cfg.cap]
			socket.set_dest_address(ip,socket.get_packet_port())
			socket.put_packet(JSON.stringify(info).to_utf8_buffer())
		elif data.begins_with("["):
			var r=JSON.parse_string(data)
			if not r is Array or r.size()!=12 or r[0]!=PROTOCOL or r[1]!=token:continue
			if typeof(r[4])!=TYPE_FLOAT or typeof(r[6])!=TYPE_FLOAT or typeof(r[9])!=TYPE_FLOAT or typeof(r[10])!=TYPE_FLOAT or typeof(r[11])!=TYPE_FLOAT:continue
			var label=str(r[2]).left(18)
			if ip=="127.0.0.1" and rooms.values().any(func(v):return v.name==label and game.local_ip.contains(v.ip)):continue
			if game.local_ip.contains(ip):rooms.erase("127.0.0.1")
			if rooms.size()<48 or rooms.has(ip):
				rooms[ip]={"ip":ip,"name":label,"owner":str(r[3]).left(10),"map":clampi(int(r[4]),0,4),"paid":bool(r[5]),"total":int(r[6]),"locked":bool(r[7]),"state":str(r[8]),"bots":int(r[9]),"kind":clampi(int(r[10]),0,5),"cap":clampi(int(r[11]),2,10),"ping":maxi(1,now-int(token)),"stamp":now}

func wait_room():
	if not game.server:return
	phase="room"
	game.contest.clear()
	game.victor=-1
	game.field.reset()
	game.effects.reset()
	poll.clear()
	auto_back=0
	pending=""
	loaded_scene=null
	game.sound.ambience(-1)
	ready_list={1:true}
	votes.clear()
	game.ui.open("room")
	publish()

func publish():
	if not game.server or game.solo or not enabled:return
	game.contest.share()
	var sides={}
	for p in game.players.values():
		sides[p.uid]=[p.team,p.nick]
		if p.uid>1 and multiplayer.get_peers().has(p.uid):
			var peer=multiplayer.multiplayer_peer.get_peer(p.uid)
			if peer:latencies[p.uid]=peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
	status.rpc(title,phase,ready_list,votes,sides,game.squad.level,game.squad.desired,round_time,countdown,poll,latencies,game.map_id,loaded.size())

@rpc("authority","call_remote","reliable")
func status(label:String,state:String,flags:Dictionary,ballot:Dictionary,sides:Dictionary,grade:int,total:int,clock:float,left:float,proposals:Dictionary,ping:Dictionary,map:int,done:int):
	loaded_count=done
	if state=="room":game.map_id=map
	enabled=true
	title=label
	phase=state
	ready_list=flags
	votes=ballot
	poll=proposals
	latencies=ping
	game.squad.level=grade
	game.squad.desired=total
	round_time=clock
	countdown=left
	for id in sides:
		if game.players.has(id):
			game.players[id].change_side(sides[id][0])
			game.players[id].nick=sides[id][1]
	if phase=="room" and game.ui.page!="room":
		game.map_id=map
		game.victor=-1
		game.field.reset()
		game.sound.ambience(-1)
		game.ui.open("room")


func joined(id,ready=false):
	if not enabled:return
	ready_list[id]=ready
	publish()
	if phase=="loading":prepare.rpc_id(id,target,nonce)

func departed(id):
	ready_list.erase(id)
	votes.erase(id)
	loaded.erase(id)
	poll.erase(id)
	latencies.erase(id)
	blocked.erase(id)
	if enabled:publish.call_deferred()

func event(cmd:String,value:=0):
	if game.server:accept_event(1,cmd,value)
	else:request.rpc_id(1,cmd,value)

@rpc("any_peer","call_remote","reliable")
func request(cmd:String,value:int):
	if not game.server or phase not in ["room","play"]:return
	var id=multiplayer.get_remote_sender_id()
	if id>1 and game.players.has(id):accept_event(id,cmd,value)

func accept_event(id,cmd,value):
	if not enabled:return
	if phase=="play":
		if game.victor>=0 or cmd not in ["restart","map","mode"] or id in game.contest.observers:return
		if cmd=="map" and value not in range(5):return
		if cmd=="mode" and value not in range(6):return
		if poll.is_empty():poll_time=30.
		var option=cmd+str(value)
		poll[id]=option
		var voters=0
		for p in game.players.values():
			if p.uid>0 and not game.contest.observers.has(p.uid):voters+=1
		if poll.values().count(option)>voters/2:
			if cmd=="mode":game.contest.cfg.kind=value
			begin(value if cmd=="map" else game.map_id)
		else:publish()
		return
	if phase!="room":return
	match cmd:
		"watch":
			if game.contest.cfg.watch:game.contest.observers[id]=true
			if id>1:ready_list[id]=false
		"ready":ready_list[id]=not ready_list.get(id,false)
		"vote":
			if value in range(5):votes[id]=value
		"side":
			if game.contest.cfg.party==2:value=0
			if value not in [0,1]:return
			var player=game.players[id]
			if player.team==value and not game.contest.observers.has(id):return
			var count=0
			var replacement=null
			for p in game.players.values():
				if p.team==value and not game.contest.observers.has(p.uid):
					count+=1
					if p.uid<0:replacement=p
			if count>=5 and not replacement and game.contest.cfg.party!=2:return
			game.contest.observers.erase(id)
			if replacement and (player.team!=value or count>=5):replacement.change_side(1-value)
			player.change_side(value)
	publish()

func balance():
	if game.contest.cfg.party==2:
		for p in game.players.values():p.change_side(int(p.uid<0))
		return
	var roster=[[],[]]
	for p in game.players.values():
		if not game.contest.observers.has(p.uid):roster[p.team].append(p)
	var side=0 if roster[0].size()>roster[1].size() else 1
	while roster[side].size()-roster[1-side].size()>1:
		var p=roster[side].back()
		for member in roster[side]:
			if member.uid<0:p=member
		roster[side].erase(p)
		p.change_side(1-side)
		roster[1-side].append(p)

func kick(id:int):
	if game.server and id>1 and game.players.has(id):
		blocked[id]=true
		expel.rpc_id(id)
		get_tree().create_timer(.35).timeout.connect(func():
			if game.server and blocked.has(id) and multiplayer.get_peers().has(id):multiplayer.multiplayer_peer.disconnect_peer(id))

@rpc("authority","call_remote","reliable")
func expel():
	game.leave.call_deferred("你已被房主移出房间")

func begin(level:=-1):
	if not game.server or phase=="loading":return
	if phase=="room":
		if game.contest.cfg.party!=0 and game.players.size()-game.contest.observers.size()<2:
			game.ui.notice("等待对手或添加机器人")
			return
		if game.players.size()-game.contest.observers.size()<1 or (game.contest.cfg.kind and game.players.size()-game.contest.observers.size()<2):
			game.ui.notice("至少需要两名参赛者，可加入机器人")
			return
		for id in game.players:
			if id>1 and not game.contest.observers.has(id) and not ready_list.get(id,false):
				game.ui.notice("请等待所有队员准备")
				return
	poll.clear()
	game.contest.paused=false
	balance()
	target=level if level>=0 else game.map_id
	if level<0:
		for n in 5:
			if votes.values().count(n)>votes.values().count(target):target=n
	phase="loading"
	auto_back=0.
	nonce+=1
	loaded.clear()
	countdown=0.
	period=0.
	publish()
	prepare(target,nonce)
	prepare.rpc(target,nonce)

@rpc("authority","call_remote","reliable")
func prepare(level:int,number:int):
	nonce=number
	target=level
	game.ui.open("loading")
	loading=0.
	pending="res://assets/%s.glb"%game.arena.LEVELS[level]
	ResourceLoader.load_threaded_request(pending)

@rpc("any_peer","call_remote","reliable")
func confirm(number:int):
	if game.server and phase=="loading" and number==nonce:
		var id=multiplayer.get_remote_sender_id()
		if game.players.has(id) and not loaded.has(id):
			loaded[id]=true
			publish()

func load_tick(dt):
	if pending:
		var progress=[]
		var state=ResourceLoader.load_threaded_get_status(pending,progress)
		loading=progress[0] if progress else 0.
		if state==ResourceLoader.THREAD_LOAD_LOADED:
			loaded_scene=ResourceLoader.load_threaded_get(pending)
			pending=""
			game.arena.load_level(target)
			loading=1.
			if game.server:
				loaded[1]=true
				publish()
			else:confirm.rpc_id(1,nonce)
		elif state!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			game.leave("加载地图资源失败")
			return
	if not game.server:return
	period+=dt
	for id in game.players:
		if id>0 and not loaded.has(id):
			if period>25. and id>1 and not blocked.has(id):kick(id)
			return
	if countdown<=0:
		countdown=3.
		publish()
	else:
		countdown-=dt
		if countdown<=0:
			phase="play"
			game.map_id=target
			round_time=0.
			game.rematch(true)
			loaded_scene=null
			publish()

func _process(dt):
	network(dt)
	if not game.active:return
	if phase=="room" and game.server:
		lobby_tick-=dt
		if lobby_tick<=0:
			lobby_tick=2.
			game.link.expire()
			publish()
	if not poll.is_empty() and game.server:
		poll_time-=dt
		if poll_time<=0:
			poll.clear()
			publish()
	if phase=="loading":
		if not game.server:countdown=maxf(0,countdown-dt)
		load_tick(dt)
	elif phase=="play" and game.victor<0 and not game.contest.paused:
		round_time+=dt
	elif phase=="play" and enabled and game.server and auto_back>0:
		auto_back-=dt
		if auto_back<=0:wait_room()
func rename_me(text:String):
	if not text.strip_edges():return
	if game.server:set_label(1,text)
	else:rename_request.rpc_id(1,text)
@rpc("any_peer","call_remote","reliable")
func rename_request(text:String):
	if game.server:set_label(multiplayer.get_remote_sender_id(),text)
func set_label(id,text):
	if phase!="room" or not game.players.has(id):return
	var clean=text.strip_edges().replace("\n","").replace("\r","").replace("\t","").left(10)
	if not clean:return
	for p in game.players.values():
		if p.uid!=id and p.nick==clean:return
	game.players[id].nick=clean
	publish()
func pause_match():
	if not game.server or phase!="play" or game.victor>=0:return
	game.contest.paused=not game.contest.paused
	game.tap=false
	game.jump=false
	game.contest.share()
func shuffle_teams(humans_only=false):
	if not game.server or phase!="room":return
	var people=[]
	for p in game.players.values():
		if game.contest.observers.has(p.uid) or humans_only and p.uid<0:continue
		people.append(p)
	if game.contest.cfg.party==2:game.contest.cfg.party=0
	people.shuffle()
	var counts=[0,0]
	for p in game.players.values():
		if p not in people:counts[p.team]+=1
	for p in people:
		var side=randi()%2 if counts[0]==counts[1] else int(counts[0]>counts[1])
		p.change_side(side)
		counts[side]+=1
	publish()
	game.ui.notice("已随机分队")
