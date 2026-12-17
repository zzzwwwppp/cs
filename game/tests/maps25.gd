extends SceneTree
var g
var out=ProjectSettings.globalize_path("res://../preview/v25/")
var small=ProjectSettings.globalize_path("res://../.work/thumb25/")
var args=OS.get_cmdline_user_args()
const INTERIOR=[
	[[14,1.65,9,19,2,0],[-18.6,4.05,1.5,-19.91,3.9,-1.35]],
	[[-11,-1.84,7,-11,-1.7,-6],[-18,1.65,14,-17,1.6,9]],
	[[13,1.6,14,16,1.9,7],[6,4.9,0,-7,4.8,0]],
	[[14,1.6,14,18,2,7],[-10,4.3,6,-10,4.25,-1]],
	[[-11,1.64,1,-19,2,-3],[12,-1.86,3,12,-2,-8]]]
const DETAIL=[
	[[-5.65,1.53,19.4,-6,1.28,17],[4.3,1.6,17.73,6,1.4,15],[2,1.45,18,2,0,16.7]],
	[[7.1,1.5,13.2,8,1.25,15],[-1.6,2,10.5,-3.4,3,9],[1,1.5,7,0,0,6]],
	[[11,1.44,13,9,1.5,14],[-4,1.6,17,-5.3,1,15],[5,1.45,14,4,0,13]],
	[[2,1.5,3,4.7,1.5,5],[-16,1.35,17,-15.4,1.12,15],[-16,1.52,11,-17,0,10]],
	[[-17.1,1.4,1,-19,1.6,0],[.5,1.29,16,-3,.8,13],[-7.8,1.45,-12,-9.4,0,-10.4]]]
const FPS=[
	[[0,1.6,23,2,2,8],[-15,1.6,21,-19.5,2,15],[15,1.6,16,16,2.7,5],[1,1.6,-9,-7,2,1],[-13,1.6,-14,-17,2,0]],
	[[0,1.6,22,0,3,7],[4,1.6,12,9,2.2,16],[-15,1.6,6,-16,2,1],[8,4.5,2,-5,3.1,-4],[3,1.6,-21,7,2,-7]],
	[[0,1.6,22,5,2.4,5],[10,1.6,22,12,2.8,8],[-12,1.6,17,-16,2.6,7],[4,4.9,2,-4,5,-1],[-6,1.6,-20,-1,2,2]],
	[[0,1.6,24,-4,2,9],[-17,1.6,8,-27,4,-4],[18,1.6,21,10,3,8],[-10,4.3,-7,-3,4,3],[0,1.6,-23,3,2,-10]],
	[[0,1.6,23,-4,3.5,5],[-5,1.6,7,-15,3,1],[14.9,1.6,13,18,3,6],[5,5.3,0,-10,5,-5],[0,1.6,-21,1,3,2]]]
func _initialize():run.call_deferred()
func wait(n):
	for j in n:await process_frame
func shot(name_,eye,fp=false,card=-1):
	var p=g.me
	var lens=g.arena.lens
	var pos=Vector3(eye[0],eye[1],eye[2])
	var to=Vector3(eye[3],eye[4],eye[5])
	g.ui.visible=fp
	if fp:
		p.position=pos-Vector3.UP*1.56
		var dir=pos.direction_to(to)
		p.rotation.y=atan2(-dir.x,-dir.z)
		p.pitch=asin(dir.y)
		p.camera.current=true
		p.animate(.016)
	else:
		lens.current=true
		lens.position=pos
		if name_.ends_with("top"):
			lens.projection=Camera3D.PROJECTION_ORTHOGONAL
			lens.size=64.
			lens.look_at(to,Vector3.FORWARD)
		else:
			lens.projection=Camera3D.PROJECTION_PERSPECTIVE
			lens.fov=51 if "detail" in name_ else 64
			lens.look_at(to)
	g.ui.ttl=0
	await wait(9)
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	if img.save_jpg(out+name_+".jpg",.97)!=OK:push_error("capture")
	var thumb=img.duplicate()
	thumb.resize(832,468,Image.INTERPOLATE_LANCZOS)
	thumb.save_jpg(small+name_+".jpg",.94)
	if card>=0:
		thumb.resize(640,360,Image.INTERPOLATE_LANCZOS)
		thumb.save_jpg(ProjectSettings.globalize_path("res://cards/%d.jpg"%card),.94)
	return img
func run():
	DirAccess.make_dir_recursive_absolute(out)
	DirAccess.make_dir_recursive_absolute(small)
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.options.speech=0
	g.options.voice=0
	g.options.fov=76
	g.options.quality=2
	g.start_host(true)
	g.set_physics_process(false)
	g.arena.configure(2)
	g.mouse_grace=1000
	Engine.max_fps=0
	for i in 5:
		if not "all" in args and not str(i) in args:continue
		g.switch_level(i)
		g.arena.mode(false,false)
		g.arena.configure(2)
		g.me.protection=0
		await wait(28)
		var pre=str(i)+"-"
		var view=[7.5,6.8,21,0,2,0]
		if "before" in args:
			if FileAccess.file_exists(out+pre+"before.jpg"):push_error("Preserving baseline");quit(1);return
			await shot(pre+"before",view)
			await shot(pre+"old",FPS[i][0],true)
			continue
		await shot(pre+"wide",view,false,i if "cards" in args else -1)
		await shot(pre+"vista",[-7,7.2,-21,0,2,1])
		for n in (1 if "sample" in args else 5):
			await shot(pre+"fps"+str(n),FPS[i][n],true)
		for n in 3:await shot(pre+"detail"+str(n),DETAIL[i][n])
		for n in 2:await shot(pre+"inside"+str(n),INTERIOR[i][n])
		if "sample" not in args:
			await shot(pre+"top",[0,75,0,0,0,0])
			g.arena.configure(0)
			var low=await shot(pre+"low",view)
			var high=Image.load_from_file(out+pre+"wide.jpg")
			low.convert(high.get_format())
			low.blit_rect(high,Rect2i(960,0,960,1080),Vector2i(960,0))
			low.save_jpg(out+pre+"quality.jpg",.96)
		print("SAVED ",i)
	g.leave()
	g.queue_free()
	await wait(12)
	quit()
