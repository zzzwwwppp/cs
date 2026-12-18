extends SceneTree
var host=false
var g
var phase=0
var old=0
var then=0
var history=false
func _initialize():run.call_deferred()
func run():
	host=OS.get_cmdline_user_args()[0]=="host"
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.nickname="守望者" if host else "航海员"
	g.ui.nick_box.text=g.nickname
	g.options.speech=0
	g.room.password="初雪"
	if host:
		g.contest.cfg.party=2
		g.contest.cfg.cap=4
		g.contest.cfg.full_guard=true
		g.start_host(false)
		g.squad.resize(3)
		g.squad.quiet=true
		print("HOST_READY")
	else:g.join_room("127.0.0.1",27829)
func go(n):
	phase=n
	then=Time.get_ticks_msec()
	print("STEP ",phase," team=",g.me.team if g.me else -1," t=",then)
func stop(ok):
	print("FINISHED " if ok else "FAIL ",phase," roster=",g.players.keys()," msg=",g.ui.message," page=",g.ui.page)
	quit(0 if ok else 1)
func _physics_process(dt):
	if not g:return false
	var now=Time.get_ticks_msec()
	if now>30000:stop(false);return false
	var db=g.DB
	if host:
		var ids=g.players.keys().filter(func(k):return k>1)
		if phase==0 and ids:
			old=ids[0]
			var p=g.players[old]
			if p.slot==db.S56 and p.ammo[db.SMOKE] and p.last_click>0:
				if p.team or g.squad.brains.size()!=2 or p.ammo[db.S56]!=19:stop(false);return false
				p.cash=917
				p.armor=27
				p.hp=72
				p.kills=4
				g.contest.stats.row(p).damage=437
				g.supply(p)
				go(1)
		elif phase==1 and now-then>1000:
			g.multiplayer.multiplayer_peer.get_peer(old).set_timeout(2,800,1900)
			go(2)
		elif phase==2 and not ids and g.squad.brains.size()==3 and g.link.parked.size()==1:go(3)
		elif phase==3 and ids:
			var p=g.players[ids[0]]
			if p.uid==old or p.nick!="航海员" or p.kills!=4 or p.hp!=72 or g.squad.brains.size()!=2 or g.link.parked.size() or g.contest.stats.row(p).damage!=437:stop(false);return false
			go(4)
		elif phase==4 and not ids:stop(true)
	else:
		if not g.active:
			if phase==2 and g.ui.page=="connecting" and g.link.deadline:history=true
			return false
		var p=g.me
		if not phase and g.players.size()==4:
			old=p.uid
			g.multiplayer.multiplayer_peer.get_peer(1).set_timeout(2,800,1900)
			g.action(100+db.S56)
			g.action(100+db.SMOKE)
			go(1)
		elif phase==1 and p.slot==db.S56 and now-then>1200:
			g.tap=true
			go(2)
		elif phase==2 and p.uid!=old and p.cash==917 and p.kills==4 and p.hp==72 and p.armor==27 and p.helmet==25 and p.ammo[db.SMOKE]==1 and p.ammo[db.S56]==19 and g.players.size()==4:
			print("RESTORED ",old," -> ",p.uid," ammo=",p.ammo[db.S56]," stats=",g.contest.stats.row(p).damage," reconnect_screen=",history)
			go(3)
		elif phase==3 and now-then>650:
			g.leave()
			stop(history)
	return false
