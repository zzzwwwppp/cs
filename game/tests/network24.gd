extends SceneTree
var g
var host=false
var mode=0
var at=0
var peer=0
var sent=false
var finished=false
var c
func _initialize():run.call_deferred()
func run():
	host=OS.get_cmdline_user_args()[0]=="host"
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	c=g.contest
	if host:
		c.cfg.kind=1
		c.cfg.buy=3
		g.room.host("多模式测试","")
		g.squad.resize(5)
		print("HOST_READY")
	else:g.join_room("127.0.0.1")
func go(n):
	print("PASS step ",n," stage ",g.stage," kind ",c.cfg.kind," phase ",c.state.phase," map ",g.map_id)
	mode=n
	at=Time.get_ticks_msec()
func done(ok):
	if finished:return
	finished=true
	print("FINISHED " if ok else "FAILED ",mode," phase ",c.state.phase)
	quit(0 if ok else 1)
func _physics_process(dt):
	if not g or finished:return false
	var now=Time.get_ticks_msec()
	if now>35000:done(false);return false
	if not g.active:return false
	var r=g.room
	var elapsed=now-at
	if host:
		match mode:
			0:
				if g.squad.human_count()==2 and r.ready_list.values().count(true)==2:
					peer=g.players.keys().filter(func(k):return k>1)[0]
					r.begin(1)
					go(1)
			1:
				if c.fighting() and g.stage==1 and g.players[peer].cash==50:
					g.me.position=Vector3(-18,.05,16.64)
					g.me.rotation.y=0.
					g.me.pitch=0.
					g.action(41,0)
					if not g.arena.climate.mask()&1:done(false);return false
					r.pause_match()
					go(2)
			2:
				if elapsed>850:
					r.pause_match()
					var q=g.players[peer]
					for p in g.players.values():
						if p.team!=q.team:
							g.damage(p,q,500)
							break
					go(3)
			3:
				if elapsed>1600:
					r.event("mode",3)
					go(4)
			4:
				if g.stage==2 and c.cfg.kind==3 and c.fighting():
					go(5)
			5:
				if elapsed>1300:
					r.event("mode",4)
					go(6)
			6:
				if g.stage==3 and c.cfg.kind==4 and c.fighting():
					go(7)
			7:
				if elapsed>1000:r.begin(4);go(8)
			8:
				if g.stage==4 and g.map_id==4 and c.fighting():go(9)
			9:
				if elapsed>1800:done(true)
	else:
		match mode:
			0:
				if r.phase=="room" and c.cfg.kind==1:
					r.rename_me("航海员")
					r.event("ready")
					go(1)
			1:
				if g.stage==1 and g.map_id==1 and c.state.phase=="buy":
					g.action(104)
					go(2)
			2:
				if c.paused and g.me.cash==50 and g.arena.climate.mask()&1:
					print("PASS synchronized door")
					go(3)
			3:
				if not c.paused and g.me.hp<=0 and c.watch.target and g.players[c.watch.target].team==g.me.team:
					r.event("mode",3)
					go(4)
			4:
				if g.stage==2 and c.cfg.kind==3 and c.fighting() and c.state.has("zones") and g.me.hp>0:
					for i in 3:
						if not c.state.zones[i].pos.is_equal_approx(c.sites.zones[i]):done(false);return false
					print("PASS synchronized ABC")
					r.event("mode",4)
					go(5)
			5:
				if g.stage==3 and c.cfg.kind==4 and c.state.has("flags") and not c.state.has("zones"):
					for i in 2:
						if c.state.flags[i].home and not c.state.flags[i].pos.is_equal_approx(c.sites.bases[i]):done(false);return false
					print("PASS synchronized flags")
					go(6)
			6:
				if g.stage==4 and g.map_id==4 and g.arena.level==4 and c.state.has("flags") and c.watch.camera==null:done(true)
	return false
