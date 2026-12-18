extends SceneTree
var g
var role
var r
var mode=0
var mark=0
var finished=false
var ip=""
func _initialize():run.call_deferred()
func run():
	role=OS.get_cmdline_user_args()[0]
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.nickname=role
	g.ui.state.actor=3 if role=="host" else 0
	r=g.room
	if role=="host":
		r.host("潮汐试验场","航线")
		g.squad.resize(9)
		print("HOST_READY")
	else:
		g.ui.open("join")

func go(next,title):
	print("PASS ",role," ",title)
	mode=next
	mark=Time.get_ticks_msec()
func done(ok=true):
	if finished:return
	finished=true
	print("FINISHED " if ok else "FAILED ",role," ",mode," ",g.ui.page," ",r.phase," ",g.players.size())
	close_test.call_deferred(ok)

func close_test(ok):
	if g.active:g.leave()
	g.queue_free()
	await create_timer(.36).timeout
	quit(0 if ok else 1)
func _physics_process(dt):
	if finished or not is_instance_valid(g):return false
	if Time.get_ticks_msec()>32000:
		done(false)
		return false
	var elapsed=Time.get_ticks_msec()-mark
	if role=="host":
		match mode:
			0:
				if r.votes.size() and r.ready_list.values().count(true)>1 and g.squad.brains.size()==8:
					if not g.players.values().any(func(p):return p.uid>1 and p.variant==0):done(false);return false
					go(1,"ready and bot vacated + client appearance")
					r.begin()
			1:
				if g.map_id==2 and r.phase=="play":
					go(2,"loaded countdown")
			2:
				if g.squad.brains.size()==9:
					if not g.arena.climate.operate(g,g.me,2,true):done(false);return false
					go(3,"bot refill + glass")
			3:
				if g.squad.brains.size()==8 and elapsed>400:go(4,"midgame join")
			4:
				if elapsed>1700:
					r.kick(g.players.keys().filter(func(k):return k>1)[0])
					go(5,"kick")
			5:
				if g.players.size()==10 and g.squad.brains.size()==9 and elapsed>600:done()
	else:
		match mode:
			0:
				if r.rooms.size():
					var entry=r.rooms.values()[0]
					if not entry.locked or entry.total!=10 or entry.name!="潮汐试验场":done(false);return false
					var page=g.ui.screen
					page.sync_rows()
					if not page.controls.has("row0"):done(false);return false
					page.controls.row0.pressed.emit()
					if g.ui.address_box.text!=entry.ip:done(false);return false
					print("PASS visible room and manual address")
					ip=entry.ip
					go(1,"UDP "+ip)
					r.password="错误"
					g.join_room(ip)
			1:
				if "密码" in r.last_error and elapsed>500:
					go(2,"bad password rejected")
					r.protocol="old"
					r.password="航线"
					g.join_room(ip)
			2:
				if "版本" in r.last_error and elapsed>500:
					go(3,"bad version rejected")
					r.protocol=r.PROTOCOL
					r.password="航线"
					g.join_room(ip)
			3:
				if g.active and r.phase=="room" and g.players.size()==10:
					if g.players[1].variant!=1 or g.me.variant!=0:done(false);return false
					go(4,"authenticated mixed lobby + host appearance")
					r.event("side",0)
					r.event("vote",2)
			4:
				if g.me.team==0 and r.votes.size()==1:
					go(10,"same team")
			10:
				if elapsed>350:
					r.event("side",1)
					r.event("ready")
					go(5,"team and vote")
			5:
				if r.phase=="play" and g.map_id==2 and g.ui.page=="play":go(6,"map ack")
			6:
				if elapsed>1400 and g.me:
					g.leave()
					go(7,"left")
			7:
				if elapsed>800:
					r.password="航线"
					g.join_room(ip)
					go(8,"reconnect")
			8:
				if g.active and g.map_id==2 and g.players.size()==10 and g.stage==1 and g.arena.climate.mask()&4:go(9,"late state + broken pane")
			9:
				if not g.active and "移出" in g.ui.message:done()
	return false
