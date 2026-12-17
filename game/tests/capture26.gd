extends SceneTree
var g
var folder=ProjectSettings.globalize_path("res://../preview/v26/")
var thumb=ProjectSettings.globalize_path("res://../.work/v26/")
var opts=OS.get_cmdline_user_args()
func _initialize():run.call_deferred()
func shot(label):
	for f in 23:await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	var full_name=label if not "sizes" in opts else label+"_"+str(img.get_width())+"x"+str(img.get_height())
	if img.save_jpg(folder+full_name+".jpg",.95)!=OK:quit(2)
	img.resize(840,int(840*img.get_height()/img.get_width()),Image.INTERPOLATE_LANCZOS)
	img.save_jpg(thumb+label+".jpg",.94)
	print("SAVED ",full_name)
func key(code,pressed):
	var event=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func run():
	DirAccess.make_dir_recursive_absolute(folder)
	DirAccess.make_dir_recursive_absolute(thumb)
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.nickname="领航员"
	g.ui.title_box.text=g.nickname
	g.options.speech=0
	g.options.voice=0
	var ui=g.ui
	Engine.max_fps=0
	ui.open("home")
	await shot("home")
	if "menus" in opts or "all" in opts:
		for n in ["modes","maps","robots","host","join","settings","profile","askquit"]:
			ui.open(n)
			await shot(n)
	if "core" in opts:
		ui.open("join")
		await shot("join")
		g.skirmish(9,1)
		for n in 93:await physics_frame
		ui.ttl=0
		await shot("team")
		g.leave()
	if "lobby" in opts or "all" in opts:
		g.room.host("港区联合演练","")
		g.squad.resize(9)
		g.room.event("vote",3)
		await shot("lobby")
		g.room.begin(3)
		for i in 36:await physics_frame
		await shot("loading")
		g.leave()
	if "gear" in opts or "all" in opts:
		ui.open("heroes")
		await shot("heroes")
		ui.state.gun=0
		ui.open("inventory")
		await shot("inventory")
		ui.screen.pov()
		await shot("first")
		g.contest.cfg.kind=1
		g.skirmish(9,1)
		for i in 45:await physics_frame
		ui.selection=4
		ui.open("shop")
		await shot("buy")
		g.leave()
	if "battle" in opts or "all" in opts:
		var c=g.contest
		for kind in [0,1,2,3,4,5]:
			c.cfg.kind=kind
			g.map_id=[0,1,2,3,4,0][kind]
			g.squad.rng.seed=903
			g.skirmish(9,1)
			ui.open("play")
			g.me.pitch=-.04
			g.me.rotation.y=0.
			if kind==3:
				g.me.position=Vector3(.1,.1,6.)
				g.me.pitch=-.22
			if kind==4:
				g.me.position=Vector3(2.,.08,26.)
				g.me.pitch=-.08
				g.me.rotation.y=.27
			for i in 85:await physics_frame
			ui.ttl=0
			await shot(["team","classic","personal","domination","flags","rotation"][kind])
			if kind==1:
				g.action(103)
				ui.selection=4
				ui.open("shop")
				ui.ttl=0
				await shot("buy")
				ui.open("play")
				c.mode.tick(16.)
				var rival=g.players.values().filter(func(p):return p.team==1)[0]
				g.damage(rival,g.me,104)
				for f in 22:await process_frame
				await shot("spectate")
				c.watch.third=true
				for f in 32:await process_frame
				await shot("chase")
				for q in g.players.values():
					if q.team==0 and q.hp>0:g.damage(rival,q,101)
				key(KEY_TAB,true)
				await shot("score")
				key(KEY_TAB,false)
				await shot("round")
			if kind==2:
				g.contest.cfg.personal=2
				for n in 4000:
					await physics_frame
					if g.victor>=0:break
				for n in 89:await process_frame
				if g.victor>=0:await shot("result")
			g.leave()
			for j in 7:await process_frame
		c.stats.page=2
		if ui.PAGES.has("profile"):
			ui.open("profile")
			await shot("profile")

	if "prefs" in opts or "all" in opts:
		ui.open("settings")
		ui.screen.switch(5)
		await shot("settings")
		ui.screen.switch(4)
		await shot("keys")
		ui.screen.switch(6)
		await shot("hudsettings")
		ui.open("profile")
		await shot("profile")
		if ui.screen.items:
			ui.screen.details(0)
			await shot("history")
	if "lan" in opts:
		ui.open("join")
		for i in 1800:
			if g.room.rooms:break
			await process_frame
		if not g.room.rooms:quit(3);return
		ui.screen.sync_rows()
		print("ROWS ",g.room.rooms.size()," visible=",ui.screen.count.text)
		if not ui.screen.controls.has("row0"):quit(5);return
		ui.title_box.text="领航员"
		await shot("servers")
		ui.pass_box.text="星港"
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=true
		e.double_click=true
		if not is_instance_valid(ui.screen.controls.row0):quit(6);return
		ui.screen.controls.row0.gui_input.emit(e)
		for i in 1400:
			if ui.page=="room":break
			await process_frame
		if ui.page!="room":quit(4);return
		ui.screen.controls.ready.pressed.emit()
		ui.lobby_box.text="准备就绪"
		ui.screen.controls.dispatch.pressed.emit()
		for i in 50:await process_frame
		await shot("client")
		print("PASS discovered + double click + password + ready + chat")
		g.leave()
	if "rules" in opts or "all" in opts:
		ui.open("host")
		ui.do_action("configure")
		ui.screen.controls.group1.pressed.emit()
		await shot("rules")
		ui.escape()
		g.contest.cfg.kind=0
		g.skirmish(9,1)
		ui.open("pause")
		ui.ttl=0
		await shot("pause")
		g.leave()
	g.queue_free()
	for n in 60:await process_frame
	quit()
