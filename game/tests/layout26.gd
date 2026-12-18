extends SceneTree
var g
var u
var bad=0
var press_count=0
var root_path="res://../.work/v26/"
var graph
func _initialize():run.call_deferred()
func check(ok,msg):
	if not ok:
		bad+=1
		print("FAIL ",msg)
func boot():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	u=g.ui
	g.options.voice=0
	g.options.speech=0
	Engine.max_fps=0
	for i in 13:await process_frame
func press(k):
	var b=u.screen.controls.get(k) if u.screen else null
	if not is_instance_valid(b) or b.disabled or not b.is_visible_in_tree():
		check(false,"button "+str(k)+" page "+u.page)
		return
	press_count+=1
	b.pressed.emit()
func tap(node):
	var pos=node.get_global_transform_with_canvas()*(node.size*.5)
	var move=InputEventMouseMotion.new()
	move.position=pos
	root.push_input(move,true)
	for i in [true,false]:
		var ev=InputEventMouseButton.new()
		ev.position=pos
		ev.button_index=MOUSE_BUTTON_LEFT
		ev.pressed=i
		root.push_input(ev,true)
func inspect_page():
	var bounds=root.get_visible_rect()
	var n=0
	for b in u.screen.controls.values():
		if not is_instance_valid(b) or not b.is_visible_in_tree():continue
		n+=1
		var r=b.get_global_rect()
		check(bounds.grow(1).encloses(r) and r.size.x>=28 and r.size.y>=27,[u.page,b.name,r,bounds])
		check(b.pressed.get_connections().size()>=1,b.name+" missing callback")
	return n
func key(k,down=true):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	root.push_input(e,true)
func run():
	graph=DisplayServer.get_name()!="headless"
	await boot()
	if graph:
		await sizes()
	else:
		await navigation()
		await exercise()
		await stress()
	g.queue_free()
	for f in 14:await process_frame
	print("INTERFACE TEST pressed=",press_count," errors=",bad)
	quit(1 if bad else 0)
func navigation():
	for row in [["start_page","modes"],["join","join"],["robots","robots"],["inventory","inventory"],["heroes","heroes"],["profile_page","profile"],["options","settings"],["askquit","askquit"]]:
		press(row[0])
		check(u.page==row[1],row[0])
		key(KEY_ESCAPE)
		check(u.page=="home","Esc "+row[0])
		if u.page!="home":u.open("home")
		await process_frame
	press("start_page")
	for i in 6:
		press("mode"+str(i))
		check(g.contest.cfg.kind==i and u.page=="maps","choose mode")
		press("area"+str(i))
		if i<5:check(g.map_id==i,"choose map")
		press("create_room")
		press("cycle")
		press("configure")
		key(KEY_ESCAPE)
		check(u.page=="host","rules return")
		if u.page!="host":u.open("host")
		press("back")
		press("offline")
		for k in ["fewer","more","grade","cycle","back"]:press(k)
		press("back")
		await process_frame
	u.open("join")
	for k in ["mp","md","full","lock","sort","refresh","filter1","filter2","filter0","host","back"]:press(k)
	u.open("profile")
	u.screen.edit.clear()
	u.screen.edit.insert_text_at_caret("蓝港测试")
	press("rename")
	check(g.nickname=="蓝港测试","unicode")
	press("pic2")
	for i in 8:press("filter"+str(i))
	u.open("home")
	press("heroes")
	for i in 4:
		press("hero"+str(i))
		press("zoom")
		await process_frame
	press("confirm")
	press("inventory")
	for i in 8:press("cat"+str(i))
	press("cat0")
	for i in 24:
		press("item"+str(i))
		press("pov")
		press("inspect")
		check(u.screen.view.item!=null and u.screen.view.first,"gear "+str(i))
		await process_frame
	for k in ["spin","light","base","base","pose","favorite","save","liked","reset"]:press(k)
	u.open("home")
	press("options")
	press("defaults")
	for i in 11:
		press("tab"+str(i))
		for r in u.screen.groups[i]:
			press("plus"+r[0])
			press("minus"+r[0])
		await process_frame
	press("defaults")
	press("tab4")
	press("key"+str(KEY_W))
	key(KEY_S)
	check(u.screen.mapping[KEY_S]==KEY_W and u.screen.mapping[KEY_W]==KEY_S,"key swap")
	press("tab6")
	press("plusnumbers")
	press("tab8")
	press("plusaccessible")
	press("apply")
	g.queue_free()
	for i in 7:await process_frame
	await boot()
	check(u.state.actor==3 and u.state.avatar==2 and u.state.numbers and u.state.accessible and g.prefs.binds[KEY_W]==KEY_S and g.nickname=="蓝港测试","restart preferences")
	press("options")
	press("defaults")
	press("cancel")
	check(u.screen.pop.visible,"discard warning")
	press("decline")
	press("cancel")
	press("accept")
	check(u.page=="home" and g.prefs.binds[KEY_W]==KEY_S,"discard")
	press("options")
	press("defaults")
	press("apply")
	print("PASS page flow, controls, Unicode, 24 models, 11 tabs, swap, cancel and restart checked")
func exercise():
	g.contest.cfg.kind=1
	g.contest.cfg.need=1
	g.skirmish(3,1)
	u.open("shop")
	press("item4")
	var before=g.me.cash
	press("buy")
	check(g.me.cash<before and 4 in g.me.pack,"paid")
	for k in ["savekit","ledger","close","undo"]:press(k)
	check(g.me.cash==before and 4 not in g.me.pack,"undo")
	await process_frame
	press("preset")
	check(4 in g.me.pack,"preset")
	key(KEY_ESCAPE)
	key(KEY_TAB)
	check(u.page=="score","board")
	press("player0")
	press("close")
	key(KEY_TAB,false)
	check(u.page=="play","board release")
	g.contest.finish(0)
	check(u.page=="end","end")
	press("skip")
	press("again")
	check(u.page=="play","again")
	g.leave()
	u.open("profile")
	press("filter0")
	press("history0")
	press("dismiss")
	u.open("home")
	press("solo")
	check(g.active and u.page=="play","training")
	key(KEY_ESCAPE)
	u.do_action("settings")
	key(KEY_ESCAPE)
	check(u.page=="pause","return pause")
	g.leave()
	print("PASS shop, receipt, score, rematch, history, pause checked")
func stress():
	var n=0
	var initial=0.
	var peak=0.
	for i in 111:
		u.open(["home","modes","maps","join","host","inventory","heroes","settings","profile","robots"][i%10])
		for j in 4:await process_frame
		var count=u.find_children("*","SubViewport",true,false).size()
		check(count<=1 and count==int(u.page in ["home","inventory","heroes"]),["viewports",u.page,count])
		n+=inspect_page()
		var mb=OS.get_static_memory_usage()/1048576.
		if i==10:initial=mb
		if i>=10:peak=maxf(peak,mb)
	print("STRESS 100 changes widgets=",n," start=",initial," end=",OS.get_static_memory_usage()/1048576.," peak=",peak)
func sizes():
	var start=DisplayServer.window_get_size()
	var n=0
	for size in preload("res://ui/settings/options.gd").SIZES:
		DisplayServer.window_set_size(size)
		for i in 11:await process_frame
		var count=0
		for page in ["home","modes","maps","join","host","inventory","heroes","settings","profile","robots"]:
			u.open(page)
			for i in (17 if page in ["home","settings"] else 4):await process_frame
			count+=inspect_page()
			if page=="home":
				await RenderingServer.frame_post_draw
				var photo=root.get_texture().get_image()
				check(photo.get_size()==size,["resolution",size,photo.get_size()])
				photo.resize(960,int(960.*size.y/size.x),Image.INTERPOLATE_LANCZOS)
				photo.save_jpg(ProjectSettings.globalize_path(root_path)+"home"+str(size.x)+"x"+str(size.y)+".jpg",.91)
				tap(u.screen.controls.start_page)
				check(u.page=="modes",["mouse",size,u.page])
			if page=="settings":
				tap(u.screen.controls.tab5)
				check(u.screen.tab==5,["tab mouse",size])
		n+=count
		print("SIZE ",size," window=",DisplayServer.window_get_size()," hitboxes=",count," errors=",bad)
	DisplayServer.window_set_size(start)
	u.open("settings")
	var s=u.screen
	s.cfg.resolution=0 if start.x!=1280 else 3
	s.apply()
	for i in 9:await process_frame
	check(s.moving and DisplayServer.window_get_size()!=start,"new resolution")
	s.tick(13.)
	for i in 9:await process_frame
	check(not s.moving and DisplayServer.window_get_size()==start,"rollback")
	print("SIZES controls=",n," rollback=",DisplayServer.window_get_size())
