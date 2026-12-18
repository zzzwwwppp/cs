extends SceneTree
var g
var p
var movie="movie" in OS.get_cmdline_user_args()
var folder=ProjectSettings.globalize_path("res://../preview/v28/")
var thumb=ProjectSettings.globalize_path("res://../.work/v28/")
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func photo(label):
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	if img.save_jpg(folder+label+".jpg",.95)!=OK:quit(2)
	img.resize(800,450,Image.INTERPOLATE_LANCZOS)
	img.save_jpg(thumb+label+".jpg",.94)
	print("SAVED ",label)
func aim(dest,steps):
	var d=p.eye().direction_to(dest)
	var yaw=atan2(-d.x,-d.z)
	var tilt=asin(d.y)
	var from=p.rotation.y
	var pitch=p.pitch
	for i in steps:
		var a=smoothstep(0.,1.,float(i+1)/steps)
		p.rotation.y=lerp_angle(from,yaw,a)
		p.pitch=lerpf(pitch,tilt,a)
		await process_frame
const DB=preload("res://scripts/catalog.gd")
var args=OS.get_cmdline_user_args()
func shot(label,n=21):
	await frames(n)
	await photo(label)
func _process(dt):
	if is_instance_valid(g) and g.active and g.ui.page=="pause":g.ui.open("play")
	return false
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.options.speech=0
	var u=g.ui
	if "host" in args:
		g.nickname="栖港"
		u.nick_box.text=g.nickname
		g.contest.cfg.target=2
		g.contest.cfg.party=1
		g.room.host("港区双人训练","")
		print("HOST_READY")
		var seen=false
		var started=false
		while Time.get_ticks_msec()<115000:
			await physics_frame
			if g.players.size()==2:seen=true
			elif seen:break
			if not started and seen and g.room.ready_list.values().count(true)==2:
				started=true
				g.room.begin()
			if started and g.stage==1 and g.room.phase=="play":
				g.me.position.x=0
				g.me.position.z=-16.8
		print("DEMO HOST ",g.score," winner=",g.victor)
		var won=g.score[1]==2
		g.leave()
		quit(0 if won else 1)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	DirAccess.make_dir_recursive_absolute(thumb)
	Engine.max_fps=30
	g.nickname="领航员"
	u.nick_box.text=g.nickname
	u.state.network=0
	u.state.fps=0
	u.state.knife=DB.FOLD
	await frames(39)
	u.do_action("join")
	for i in 230:
		if g.room.rooms.values().any(func(a):return a.name=="港区双人训练"):break
		await process_frame
	for room in g.room.rooms.values():
		if room.name=="港区双人训练":
			u.address_box.text=room.ip
			break
	if not u.address_box.text:u.address_box.text="127.0.0.1"
	await shot("join",39)
	u.do_action("enter")
	for i in 320:
		if g.active and g.room.phase=="room":break
		await process_frame
	if not g.active:quit(2);return
	await shot("duel-live",42)
	g.room.event("ready")
	for i in 700:
		if g.stage==1 and g.room.phase=="play":break
		await process_frame
	if g.stage!=1:quit(3);return
	p=g.me
	await frames(30)
	u.selection=DB.BUNDLE
	u.open("shop")
	await frames(30)
	u.screen.purchase()
	await shot("auto-armor",32)
	u.screen.select_item(DB.AX90)
	await frames(26)
	u.screen.purchase()
	await frames(27)
	u.open("play")
	await frames(37)
	p.inspect=1.6
	await frames(50)
	g.action(p.knife)
	await frames(28)
	g.tap=true
	await frames(23)
	g.tap=true
	g.heavy_tap=true
	await frames(27)
	p.inspect=1.6
	await frames(46)
	g.action(DB.P9)
	await frames(29)
	g.action(DB.AX90)
	await frames(35)
	g.options.hold=0
	g.aim_input(true)
	await frames(26)
	g.aim_input(true)
	await frames(24)
	for i in 840:
		if g.victor>=0:break
		var target=g.players[1]
		if target.hp>0 and target.protection<=0 and i%10==0:
			var d=p.eye().direction_to(target.position+Vector3.UP*1.59)
			p.rotation.y=atan2(-d.x,-d.z)
			p.pitch=asin(d.y)
			g.tap=true
		if target.hp<=0 and p.aim:g.aim_input(true)
		await process_frame
	if g.victor<0:print("DEMO TIMEOUT ",g.score,u.page,p.slot,p.ammo[p.slot],g.players[1].hp);quit(4);return
	await shot("end",62)
	print("DEMO CLIENT ",g.score," winner=",g.victor," peers=",g.players.size())
	await frames(31)
	g.leave()
	g.queue_free()
	await frames(9)
	quit()
