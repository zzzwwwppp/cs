extends Node3D
var ctx
var marks=[]
var fabric=[]
var previous=""
const SIDES=[Color("ff535b"),Color("379cff")]
const NEUTRAL=Color("dbe8ec")
func tint(n):return NEUTRAL if n<0 else SIDES[n]
func dispose():
	for n in get_children():
		remove_child(n)
		n.queue_free()
	marks.clear()
	fabric.clear()
	previous=""
func mesh(root,shape,pos,material):
	var part=MeshInstance3D.new()
	part.mesh=shape
	part.position=pos
	part.material_override=material
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(part)
	return part
func matte(color):
	var material=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color=color
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	return material
func ring(pos,r,caption,color):
	var root=Node3D.new()
	add_child(root)
	root.position=pos
	var surface=matte(color)
	for size in [r-.17,r]:
		var torus=TorusMesh.new()
		torus.rings=56
		torus.ring_segments=6
		torus.inner_radius=size-.033
		torus.outer_radius=size+.033
		mesh(root,torus,Vector3.UP*.06,surface)
	var label=Label3D.new()
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.text=caption
	label.font=ctx.game.ui.bold
	label.font_size=74
	label.outline_size=12
	label.pixel_size=.006 if caption.length()==1 else .0048
	label.position.y=2.18 if caption.length()==1 else 2.54
	root.add_child(label)
	marks.append([surface,label])
func build():
	dispose()
	previous=str(ctx.cfg.kind)+"-"+str(ctx.game.map_id)
	if ctx.cfg.kind==3:
		for i in 3:ring(ctx.state.zones[i].pos if ctx.state.has("zones") else ctx.sites.zones[i],2.65,"ABC"[i],NEUTRAL)
	elif ctx.cfg.kind==4:
		for i in 2:
			ring(ctx.sites.bases[i],2.,["红方基地","蓝方基地"][i],SIDES[i])
			add_flag(i)
func add_flag(side):
	var root=Node3D.new()
	add_child(root)
	var pole=CylinderMesh.new()
	pole.top_radius=.025
	pole.bottom_radius=.035
	pole.height=2.05
	pole.radial_segments=8
	mesh(root,pole,Vector3.UP*1.025,matte(Color("273746")))
	var gem=PrismMesh.new()
	gem.size=Vector3(.16,.24,.16)
	mesh(root,gem,Vector3.UP*2.16,matte(Color("ffe08b")))
	var banner=ImmediateMesh.new()
	var material=matte(SIDES[side])
	var trim=matte(NEUTRAL)
	mesh(root,banner,Vector3.UP*2.,material)
	var stripe=ImmediateMesh.new()
	mesh(root,stripe,Vector3.UP*2.,trim)
	fabric.append([root,banner,stripe])
func wave(shape,time,trim):
	shape.clear_surfaces()
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 11:
		var u=i*.1
		var bend=cos(5.*u-time*4.)*u*.085
		var x=.98*u
		var top=-.09*u+.03*sin(7*u-time*3.)*u
		var hem=.66-.18*maxf(0,(u-.72)*3.5)
		if trim:
			top-=.12+absf(u-.56)*.43
			hem=.073
			bend+=.004
		shape.surface_add_vertex(Vector3(x,top,bend))
		shape.surface_add_vertex(Vector3(x,top-hem,bend))
	shape.surface_end()
func _process(_dt):
	if not ctx:return
	var g=ctx.game
	var s=ctx.state
	visible=g.active and g.room.phase=="play" and ctx.cfg.kind in [3,4]
	if not visible or DisplayServer.get_name()=="headless":return
	if previous!=str(ctx.cfg.kind)+"-"+str(g.map_id):build()
	if ctx.cfg.kind==3 and s.has("zones"):
		for i in 3:
			var z=s.zones[i]
			marks[i][1].get_parent().position=z.pos
			marks[i][0].albedo_color=tint(z.owner)
			marks[i][1].modulate=tint(z.owner)
	if ctx.cfg.kind==4 and s.has("flags"):
		for i in 2:
			var f=s.flags[i]
			var root=fabric[i][0]
			var carrier=g.players.get(f.carrier)
			root.visible=carrier!=g.me
			root.scale=Vector3.ONE*(.62 if carrier else 1.)
			root.position=f.pos if not carrier else carrier.position+Vector3.UP*1.22
			root.rotation.y=carrier.rotation.y if carrier else .35
			for j in 2:wave(fabric[i][j+1],Time.get_ticks_msec()*.001,j==1)
func hud(ui):
	var s=ctx.state
	if s.has("zones"):
		for i in 3:
			var z=s.zones[i]
			var pt=Vector2(574+66*i,120)
			ui.draw_circle(pt,26,ui.INK)
			ui.draw_arc(pt,21,0,TAU,40,tint(z.owner),3,true)
			if z.progress>0:ui.draw_arc(pt,21,-PI/2,TAU*z.progress-PI/2,40,tint(z.by),5,true)
			ui.label(pt.x,127,"ABC"[i],20,tint(z.owner),ui.bold,true)
			if z.blocked:ui.label(pt.x,166,"争夺中",14,ui.GOLD,ui.bold,true)
	elif s.has("flags"):
		for i in 2:
			var f=s.flags[i]
			var p=ctx.game.players.get(f.carrier)
			var note="基地" if f.home else "%ds 归位"%ceili(f.left)
			if p:note="你正在携带" if p.mine else p.nick+" 携带"
			var x=425+i*218
			ui.rect(x,95,211,36,Color(ui.INK,.95))
			ui.rect(x,95,5,36,SIDES[i])
			ui.label(x+108,119,["红旗   ","蓝旗   "][i]+note,16,ui.MILK,ui.bold,true,184)
func radar(ui,mid,zoom,full):
	var s=ctx.state
	var zones=s.get("zones",s.get("flags",[]))
	for i in zones.size():
		var z=zones[i]
		var pos=z.pos
		var side=z.get("owner",i)
		var c=tint(side)
		var obj="ABC"[i] if s.has("zones") else "旗"
		if s.has("flags"):
			var carrier=ctx.game.players.get(z.carrier)
			if carrier:
				# Do not track a concealed opponent. Show the empty home instead.
				pos=carrier.position if carrier.team==ctx.game.me.team else ctx.sites.bases[i]
				if carrier.team!=ctx.game.me.team:obj="失"
		var delta=Vector2(pos.x,pos.z)*zoom
		if not full and ui.state.rotate:delta=delta.rotated(ctx.game.me.rotation.y)
		var pt=mid+(delta if full else delta.limit_length(80))
		ui.draw_circle(pt,15 if full else 10,ui.INK)
		ui.label(pt.x,pt.y+(7 if full else 5),obj,20 if full else 13,c,ui.bold,true)
