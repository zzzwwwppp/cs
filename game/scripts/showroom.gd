extends Node3D
const Actor=preload("res://scripts/hd_actor.gd")
const DB=preload("res://scripts/catalog.gd")
const SURFACE=preload("res://assets/hd/materials/surface.gd")
const ANIMS=["待机呼吸","行走","奔跑","向左横移","向右横移","后退","起跳","空中","落地","下蹲","蹲姿移动","转身","受伤","倒地","切换","检视"]
const ORDER=[0,1,2,3,9,10,11,7,12,13,6,14,15,16,8,17,18,19,20,4,5]
var env=Environment.new()
var camera=Camera3D.new()
var item: Node3D
var center=Vector3.ZERO
var view_size=2.
var zoom=1.
var yaw=-.36
var tilt=.08
var selection=0
var dragging=false
var light_mode=0
var lights=[]
var bright=false
var ui=CanvasLayer.new()
var metrics=Label.new()
var pick=OptionButton.new()
var motion=OptionButton.new()
var sequence=0
var font=SystemFont.new()
var replay=0.
var auto=true

func _ready():
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var world=WorldEnvironment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("182636")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d6e4ff")
	env.ambient_light_energy=.72
	env.sky=Sky.new()
	env.sky.sky_material=ProceduralSkyMaterial.new()
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	world.environment=env
	add_child(world)
	for j in 3:
		var spot=DirectionalLight3D.new()
		add_child(spot)
		lights.append(spot)
	lighting(0)
	add_child(camera)
	camera.current=true
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	add_child(ui)
	get_viewport().size_changed.connect(center_ui)
	center_ui()
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Arial"])
	var bar=ColorRect.new()
	bar.size=Vector2(1280,67)
	bar.color=Color("0b1827")
	ui.add_child(bar)
	var foot=bar.duplicate()
	foot.position.y=662
	ui.add_child(foot)
	var title=Label.new()
	title.text="跃港行动    /    模型展厅"
	title.modulate=Color("ffd363")
	widget(title,22,13,228)
	for i in ORDER:
		pick.add_item(label(i))
	widget(pick,258,12,220)
	pick.item_selected.connect(func(i): choose(ORDER[i]))
	for anim in ANIMS: motion.add_item(anim)
	motion.item_selected.connect(play_clip)
	widget(motion,492,12,156)
	button("正面",683,82,func(): face(0.))
	button("侧面",771,82,func(): face(PI/2))
	button("背面",859,82,func(): face(PI))
	button("背景",958,83,func():
		bright=not bright
		env.background_color=Color("c3ced6") if bright else Color("182636"))
	button("布光",1047,83,func():lighting((light_mode+1)%3))
	button("返回",1150,108,leave)
	widget(metrics,21,671,810)
	var help=Label.new()
	help.text="左键拖动旋转    /    滚轮缩放    /    Esc 返回"
	help.modulate=Color("abc3d9")
	widget(help,856,671,420)
	choose(0)

func center_ui():
	ui.offset=(get_viewport().get_visible_rect().size-Vector2(1280,720))*.5

func lighting(k):
	light_mode=k
	if item:measure()
	for j in 3:
		var light=lights[j]
		light.rotation_degrees=[Vector3(-42,143,0),Vector3(-18,-115,0),Vector3(-32,15,0)][j]+Vector3(0,k*81,0)
		light.light_color=[Color("ffefe3"),Color("a6cffa"),Color("def6ff")][j]
		light.light_energy=[[1.36,.54,1.8],[1.68,.64,1.27],[1.25,.47,2.3]][k][j]

func label(i):
	if i<4:return ["蓝队","蓝队","红队","红队"][i]+"   /   "+Actor.LABELS[i]
	if i<6:return ["双手   /   黑色皮革","双手   /   棕色织物"][i-4]
	return "装备   /   "+DB.item(i-6).title

func widget(w,x,y,width):
	w.position=Vector2(x,y)
	w.size=Vector2(width,42)
	w.add_theme_font_override("font",font)
	w.add_theme_font_size_override("font_size",18)
	if w is OptionButton:w.get_popup().add_theme_font_override("font",font)
	ui.add_child(w)

func button(s,x,width,task):
	var b=Button.new()
	b.text=s
	b.pressed.connect(task)
	widget(b,x,12,width)

func choose(i):
	selection=i
	pick.select(ORDER.find(i))
	if item:
		remove_child(item)
		item.queue_free()
	motion.disabled=i>=4
	if i<4:
		item=Actor.new()
		add_child(item)
		item.rest_arms=true
		item.prepare(i)
		motion.select(0)
		sequence=0
		center=Vector3(0,.919,0)
		view_size=2.38
		yaw=-.35
		tilt=.038
	elif i<6:
		item=load("res://assets/hd/arms/"+("black" if i==4 else "umber")+".glb").instantiate()
		add_child(item)
		SURFACE.finish(item,true)
		center=Vector3(0,-.169,.064)
		view_size=.77
		yaw=-.44
		tilt=.82
	else:
		item=DB.item(i-6).make_model("preview")
		add_child(item)
		var box=item.get_child(0).get_aabb()
		center=box.get_center()
		view_size=maxf(box.size.z*.75,box.size.y*1.59)
		yaw=1.94
		tilt=.19
	zoom=1.
	measure()
	frame()

func measure():
	var count=0
	var images={}
	for part in item.find_children("*","MeshInstance3D",true,false):
		for j in part.mesh.get_surface_count():
			var arrays=part.mesh.surface_get_arrays(j)
			var elements=arrays[Mesh.ARRAY_INDEX]
			count+=(elements.size() if elements!=null else arrays[Mesh.ARRAY_VERTEX].size())/3
			var mat=part.get_active_material(j)
			if mat is BaseMaterial3D:
				for tex in [mat.albedo_texture,mat.normal_texture,mat.ao_texture]:
					if tex:images[tex.resource_path]=str(tex.get_width())+" × "+str(tex.get_height())
	metrics.text="LOD 0    %d 三角面      /      %d 张贴图    %s      /      灯光 %02d"%[count,images.size(),images.values()[0] if images else "—",light_mode+1]

func face(angle):
	yaw=angle
	tilt=0.
	frame()

func frame():
	camera.size=view_size*zoom
	camera.position=center+Vector3(sin(yaw)*cos(tilt),sin(tilt),-cos(yaw)*cos(tilt))*3.
	camera.look_at(center)

func play_clip(i):
	if selection>=4:return
	sequence=i
	replay=0
	item.play(Actor.MOVES[i])

func _process(dt):
	if selection<4 and auto:
		item.advance(dt)
		replay+=dt
		if sequence in [6,8,12,13,14,15] and replay>2.25:
			item.play("idle")
			if replay>2.7:play_clip(sequence)

func leave():
	get_tree().change_scene_to_file("res://main.tscn")

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:leave()
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:dragging=event.pressed
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom=clampf(zoom*(.87 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.15),.18,2.6)
			frame()
	if dragging and event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		yaw+=event.relative.x*.011
		tilt=clampf(tilt+event.relative.y*.009,-1.48,1.48)
		frame()
