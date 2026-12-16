extends SceneTree
const DB=preload("res://scripts/catalog.gd")
var folder=ProjectSettings.globalize_path("res://../preview/hd/")
var small=ProjectSettings.globalize_path("res://../.work/hd/")
var sample=false
var failures=0
func _initialize():run.call_deferred()
func shot(name,n=4):
	for j in n:await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	var file=folder+name+".png"
	if img.save_png(file)!=OK: failures+=1
	var original=img.get_size()
	img.resize(768,432,Image.INTERPOLATE_LANCZOS)
	img.save_jpg(small+name+".jpg",.93)
	# Reject empty or almost entirely uniform renders, including failed imports.
	var tally={}
	for x in range(95,670,12):
		for y in range(70,356,10):
			var c=img.get_pixel(x,y)
			tally[c.to_html(false)]=true
	if tally.size()<75:
		failures+=1
		print("FAIL EMPTY ",name)
	print("CAPTURE ",name," ",original," shades ",tally.size())
func run():
	DirAccess.make_dir_recursive_absolute(folder)
	DirAccess.make_dir_recursive_absolute(small)
	sample=OS.get_cmdline_user_args().has("sample")
	var room=load("res://hd_showroom.tscn").instantiate()
	root.add_child(room)
	room.auto=false
	await shot("studio",12)
	room.ui.hide()
	for i in (1 if sample else 4):
		room.choose(i)
		print("MODEL ",i," ",room.metrics.text)
		room.zoom=.85
		for v in 3:
			room.face(v*PI*.5)
			await shot("hero%d-%d"%[i,v])
		room.center=Vector3(0,1.46,-.06)
		room.zoom=.375
		room.yaw=-.53
		room.tilt=.08
		room.frame()
		await shot("portrait%d"%i)
	for j in (1 if sample else 2):
		room.choose(4+j)
		room.zoom=.978
		room.center.y+=.019
		room.frame()
		await shot("hands%d"%j)
		room.center=Vector3(-.054,-.129,-.271)
		room.yaw=-1.08
		room.tilt=.45
		room.zoom=.40
		room.frame()
		await shot("glove%d"%j)
	for i in (1 if sample else 15):
		room.choose(6+i)
		print("MODEL ",i," ",room.metrics.text)
		room.zoom=.882
		room.frame()
		await shot("model%02d"%i)
	room.queue_free()
	await process_frame
	for legacy in [true,false]:
		DB.Spec.legacy=legacy
		var comp=load("res://main.tscn").instantiate()
		root.add_child(comp)
		await shot("menu_before" if legacy else "menu_after",6)
		comp.start_host(true)
		comp.ui.ttl=0
		comp.ui.open("play")
		comp.mouse_grace=1000
		await shot("old" if legacy else "new",45)
		comp.leave()
		comp.queue_free()
		await create_timer(.26).timeout
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await shot("menu",6)
	if (game.ui.get_global_rect().get_center()-root.get_visible_rect().get_center()).length()>1.:
		print("FAIL UI CENTER ",game.ui.get_global_rect())
		failures+=1
	game.start_host(true)
	game.ui.ttl=0
	game.options.hold=0
	game.ui.open("play")
	game.mouse_grace=1000
	for i in (1 if sample else 15):
		game.me.set_tool(i)
		game.me.draw_time=0
		game.me.breath=0
		await shot("play%02d"%i,6)
		if i==0:
			game.me.cycle_aim()
			await shot("sight",32)
			game.me.cancel_aim()
			for j in 4:
				game.me.inspect=1.58-j*.37
				await shot("inspect%d"%j,3)
			game.me.inspect=0
		if i==2:
			for j in 2:
				game.me.cycle_aim()
				await shot("zoom%d"%j,32)
	game.me.set_tool(0)
	game.me.draw_time=0.
	game.me.inspect=0.
	game.ui.open("play")
	game.ui.ttl=0.
	for j in 15:await process_frame
	game.me.inspect=1.6
	var sequence="inspect_frames/"
	DirAccess.make_dir_recursive_absolute(folder+sequence)
	for f in 48:
		await process_frame
		await RenderingServer.frame_post_draw
		var frame=root.get_texture().get_image()
		frame.resize(960,540,Image.INTERPOLATE_LANCZOS)
		frame.save_jpg(folder+sequence+"%02d.jpg"%f,.92)
		await process_frame
	game.ui.open("shop")
	game.ui.selection=0
	await shot("shop22")
	game.leave()
	game.queue_free()
	await create_timer(.21).timeout
	print("CAPTURE ERRORS ",failures)
	quit(failures)
