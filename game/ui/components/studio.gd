extends TextureRect
const Actor=preload("res://scripts/hd_actor.gd")
const Gear=preload("res://scripts/catalog.gd")
var world=SubViewport.new()
var camera=Camera3D.new()
var lights=[]
var item
var center=Vector3.ZERO
var base_size=2.
var yaw=-.35
var tilt=.03
var zoom=1.
var target=1.
var spinning=false
var moving=false
var light=0
var inspect=0.
var first=false
var screen
var entry=.0
var initial=0.
var pos=Vector2.ZERO
var hero=false
func setup(owner_screen):
	screen=owner_screen
	mouse_filter=MOUSE_FILTER_STOP
	mouse_default_cursor_shape=CURSOR_DRAG
	expand_mode=EXPAND_IGNORE_SIZE
	world.own_world_3d=true
	world.transparent_bg=true
	world.msaa_3d=Viewport.MSAA_2X if screen.g.options.quality>0 else Viewport.MSAA_DISABLED
	world.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	add_child(world)
	texture=world.get_texture()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.environment=Environment.new()
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color("d6e4ff")
	camera.environment.ambient_light_energy=.67
	world.add_child(camera)
	camera.current=true
	for r in [Vector3(-36,153,0),Vector3(-9,-107,0),Vector3(-31,15,0)]:
		var lamp=DirectionalLight3D.new()
		lamp.rotation_degrees=r
		world.add_child(lamp)
		lights.append(lamp)
	lighting(0)
	fit()
func fit():
	var factor=clampf(get_window().size.y/720.*(1. if screen.g.options.quality else .75),1.,2.)
	world.size=Vector2i(size*factor)
func lighting(k):
	light=k
	for i in 3:
		lights[i].light_energy=[[1.03,.4,1.61],[.86,.33,1.2],[.54,.66,1.9]][k][i]
		lights[i].light_color=Color([["ffe9d4","90cbff","ffd3aa"],["eaf2ff","feeac9","8dbbff"],["ffa763","86c5ff","a0d7ff"]][k][i])
func replace(next):
	if item:
		world.remove_child(item)
		item.queue_free()
	item=next
	world.add_child(item)
	entry=0. if screen.data.reduce else .2
	inspect=0.
	first=false
func person(k,weapon,portrait=false):
	hero=portrait
	replace(Actor.new())
	item.prepare(k)
	item.prop=Gear.item(weapon).make_model("held")
	item.add_child(item.prop)
	item.play("idle")
	item.advance(.04)
	center=Vector3(0,1.26 if hero else .955,0)
	base_size=1.39 if hero else 2.16
	initial=.46
	reset_pose()
func gear(k,pov=false):
	hero=false
	replace(Gear.item(k).make_model("first" if pov else "preview"))
	first=pov
	var box=AABB()
	for m in item.get_children():
		if m is MeshInstance3D and m.visible:
			var b=m.transform*m.get_aabb()
			box=b if box.size==Vector3.ZERO else box.merge(b)
	center=box.get_center()
	base_size=maxf(box.size.z*size.y/size.x*1.26,maxf(box.size.y*1.51,box.size.x*1.65))
	initial=1.89 if Gear.item(k).firearm() or Gear.item(k).melee() else 2.6
	reset_pose()
func reset_pose():
	yaw=initial
	tilt=.04 if item is Actor else .21
	zoom=1.
	target=1.
	pos=Vector2.ZERO
func _gui_input(e):
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:moving=e.pressed
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			target=clampf(target*(.88 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.136),.34,1.38)
	if moving and e is InputEventMouseMotion:
		if not e.button_mask&MOUSE_BUTTON_MASK_LEFT:moving=false;return
		yaw+=e.relative.x*.011
		tilt=clampf(tilt+e.relative.y*.007,-1.33,1.33)
func _process(dt):
	if not item or not is_visible_in_tree():return
	if item is Actor:item.advance(dt)
	if spinning and not moving and not first and not screen.data.reduce:yaw+=.36*dt
	zoom=lerpf(zoom,target,1.-exp(-15.*dt))
	entry=maxf(0.,entry-dt)
	inspect=maxf(0.,inspect-dt)
	var parallax=screen.get_local_mouse_position()/Vector2(1280,720)-Vector2(.5,.5)
	pos=pos.lerp(parallax if hero and not screen.data.reduce else Vector2.ZERO,1.-exp(-6.*dt))
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE if first else Camera3D.PROJECTION_ORTHOGONAL
	var wave=sin(inspect*PI/1.35)
	if first:
		camera.fov=clampf(68.*zoom,34.,98.)
		camera.transform=Transform3D.IDENTITY
		item.position=Vector3(.125,-.176,-.49)
		item.rotation=Vector3(-.09-.26*wave+tilt-.21,.03+wave*.92+yaw-initial,wave*.32)
		return
	var angle=yaw+pos.x*.14+wave*1.4+entry*.58
	var pivot=center+Vector3.UP*((1.-minf(zoom,1.))*.81 if item is Actor and not hero else 0.)
	camera.size=base_size*(zoom+entry*.47)
	camera.position=pivot+Vector3(sin(angle)*cos(tilt),sin(tilt)+pos.y*.079,-cos(angle)*cos(tilt))*3.
	camera.look_at(pivot)
