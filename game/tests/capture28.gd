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
	if movie:return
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
func equip(id):
	if id in DB.KNIVES:
		p.knife=id
		p.pack[2]=id
	if not DB.held(p,id):g.action(100+id)
	else:g.action(id)
func run():
	DirAccess.make_dir_recursive_absolute(folder)
	DirAccess.make_dir_recursive_absolute(thumb)
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	Engine.max_fps=0
	g.nickname="领航员"
	g.options.speech=0
	var u=g.ui
	u.title_box.text=g.nickname
	u.nick_box.text=g.nickname
	u.state.network=0
	u.state.fps=0
	if "menu" in args:
		for page in ["home","modes","heroes","host","settings"]:
			u.open(page)
			await shot(page)
		u.open("host")
		u.do_action("configure")
		u.setup.tab=3
		u.open("setup")
		await shot("fun")
		g.contest.cfg.party=1
		g.contest.cfg.loadout=4
		g.contest.cfg.fixed=4
		g.contest.cfg.target=10
		g.contest.cfg.normalize()
		g.room.host("港区擂台","")
		g.squad.resize(1)
		await shot("duel")
		g.contest.cfg.cap=10
		g.contest.cfg.party=0
		g.contest.cfg.loadout=0
		g.squad.resize(9)
		g.room.balance()
		await shot("room")
		g.contest.cfg.party=2
		g.room.balance()
		await shot("coop")
		g.leave()
		await frames(15)
	if "gear" in args or "probe" in args:
		g.skirmish(1,1)
		g.squad.quiet=true
		g.ui.state.minimal=0
		p=g.me
		var other=g.players[g.squad.brains.keys().front()]
		p.pose(Vector3(0,.01,22),0.,-.09,false,0.)
		other.pose(Vector3(-2.,.01,17),PI,0.,false,0.)
		await frames(30)
		for id in DB.GUNS+DB.KNIVES:
			if "probe" in args and id not in [DB.AR47,DB.FOLD,DB.AX90]:continue
			var e=DB.item(id)
			equip(id)
			g.field.reset()
			u.ttl=0.
			await shot(e.code+"-first",33)
			var mesh=p.gear.find_children("*","MeshInstance3D",true,false)[0]
			var m=mesh.get_active_material(0)
			print("PBR ",e.code," ",m.albedo_texture.get_width()," ",m.normal_enabled," ",m.ao_enabled," ",m.metallic_texture!=null," ",m.roughness_texture!=null)
			p.inspect=1.6
			await shot(e.code+"-inspect",45)
			p.inspect=0.
			if id in DB.GUNS:
				u.selection=id
				u.open("shop")
				await shot(e.code+"-display",27)
				u.open("play")
			if id==DB.AX90:
				g.aim_input(true)
				await shot("scope",35)
				p.cancel_aim()
		g.action(100+DB.BUNDLE)
		await shot("armor")
		for t in DB.THROWS:g.action(100+t)
		g.action(DB.SMOKE)
		await shot("throw",34)
		u.open("score")
		await shot("tab")
		u.open("play")
		p.hands.hide()
		u.hide()
		var cam=Camera3D.new()
		g.add_child(cam)
		cam.current=true
		cam.fov=49
		other.pose(Vector3(0,.01,20),PI,0.,false,0.)
		cam.position=Vector3(1.32,1.50,21.05)
		cam.look_at(Vector3(-.04,1.28,20.33))
		for id in DB.GUNS+DB.KNIVES:
			if "probe" in args and id not in [DB.AR47,DB.FOLD,DB.AX90]:continue
			other.set_tool(id)
			await shot(DB.item(id).code+"-third",38)
		cam.queue_free()
		u.show()
		g.leave()
		await frames(16)
	g.queue_free()
	await frames(12)
	quit()
