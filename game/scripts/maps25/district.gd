extends Node3D
# Each original glTF slot is resolved independently. PNG and JPEG resources are shared across maps.
const FILES=["asphalt_02","cracked_concrete","concrete_wall_007","wood_planks","rusty_metal_02","metal_plate","box_profile_metal_sheet","painted_metal_shutter","large_sandstone_blocks","clay_plaster","cobblestone_floor_03","snow_02","dirty_tiles","brick_wall_001"]
const SLOT={"Road":0,"Slab":1,"Cement":2,"Wood":3,"Wear":4,"Tread":5,"Clad":6,"Blind":7,"Stone":8,"Plaster":9,"Paver":10,"Snow":11,"Tile":12,"Brick":13,"Paint":2,"Rubber":0,"Pane":2,"Lamp":2,"Leaf":9,"Ice":11,"Cloth":9,"Glass":11,"Mark":2,"Steel":4}
const GAIN=[1.,1.06,1.37,1.34,1.25,3.35,3.32,1.6,2.1,1.72,.95,.85,2.9,1.32]
const LIT=preload("res://scripts/district.gdshader")
var arena
var zone:int
var meta:Dictionary
var materials={}
var close_parts=[]
var lamps=[]
var rotors=[]
var clock=0.
var gates=[]
var commercials=[]
var weather
var sea
var birds=[]
func resolve(k:String):
	if materials.has(k):return materials[k]
	if k=="Glass":
		var pane=StandardMaterial3D.new()
		pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		pane.albedo_color=Color(.51,.76,.84,.29 if zone==2 else .19)
		pane.roughness=.24
		pane.metallic=.16
		if zone==2:
			pane.normal_enabled=true
			pane.normal_texture=load("res://terrain/snow_02_normal.jpg")
			pane.normal_scale=.32
		materials[k]=pane
		return pane
	if k=="Ocean":
		sea=ShaderMaterial.new()
		sea.shader=preload("res://scripts/maps25/water.gdshader")
		materials[k]=sea
		return sea
	if not SLOT.has(k):
		push_error("Unknown district material "+k)
		k="Paint"
	var mat=ShaderMaterial.new()
	mat.shader=LIT
	var id=SLOT[k]
	var stem="res://terrain/"+FILES[id]
	var gain=GAIN[id]
	if k=="Paint":gain=1.78
	if k=="Steel":gain=1.5
	if k=="Rubber":gain=.85
	if k=="Cement":gain=1.27
	var family=1 if k in ["Road","Paver","Slab","Snow","Ice"] else 2 if k=="Pane" else 3 if k in ["Leaf","Cloth"] else 4 if k=="Mark" else 0
	var metal=.34 if k in ["Steel","Clad","Tread","Blind"] else (.13 if k=="Paint" else 0.)
	var lamp=(1.17 if zone==4 else .48) if k=="Lamp" else 0.
	mat.set_shader_parameter("tuning",Vector4(gain,.92 if k in ["Steel","Clad","Tread","Paint","Rubber","Plaster","Tile"] else .18,metal,lamp))
	mat.set_shader_parameter("family",family)
	mat.set_shader_parameter("zone",zone)
	mat.set_shader_parameter("quality",arena.quality)
	mat.set_shader_parameter("pigment",load(stem+"_base.jpg"))
	mat.set_shader_parameter("normals",load(stem+"_normal.jpg"))
	mat.set_shader_parameter("packed_orm",load(stem+"_orm.png"))
	mat.set_shader_parameter("irradiance",load("res://terrain/"+arena.LEVELS[zone]+"_light.png"))
	mat.set_shader_parameter("aggregate",load("res://terrain/"+("asphalt_02" if zone==3 else "cracked_concrete")+"_base.jpg"))
	mat.set_shader_parameter("wear",load("res://terrain/rusty_metal_02_base.jpg"))
	materials[k]=mat
	return mat
func prepare(owner_node,layout):
	arena=owner_node
	zone=arena.level
	name="DistrictSystems"
	var path="res://assets/"+arena.LEVELS[zone]+"_world.json"
	if not FileAccess.file_exists(path):return
	meta=JSON.parse_string(FileAccess.get_file_as_string(path))
	gate_setup()
	if DisplayServer.get_name()=="headless":return
	for child in arena.district.get_children():
		if not child is MeshInstance3D:continue
		child.lod_bias=.82
		if "Horizon" in child.name or "Fittings" in child.name:child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mesh=child.mesh
		for i in mesh.get_surface_count():
			var source=mesh.surface_get_material(i)
			var key=source.resource_name.trim_prefix("PS25_") if source else "Unknown"
			child.set_surface_override_material(i,resolve(key))
		if "Fittings" in child.name:close_parts.append(child)
	for b in layout:
		if b[3]*b[4]*b[5]<7 or b[6]!=0 or b[1]>8 or b[4]<1.3:continue
		var o=OccluderInstance3D.new()
		o.occluder=BoxOccluder3D.new()
		o.occluder.size=Vector3(b[3],b[4],b[5])*.92
		o.position=Vector3(b[0],b[1],b[2])
		add_child(o)
	for spec in meta.lamps:
		var lamp=OmniLight3D.new()
		lamp.position=Vector3(spec[0],spec[1],spec[2])
		lamp.light_color=Color(spec[3])
		lamp.light_energy=spec[4]
		lamp.omni_range=spec[5]
		lamp.distance_fade_enabled=true
		# Pottery and tunnel lamps have no outdoor line of sight from spawn.
		# Use their baked contribution outside the approach, fade in before the entrance.
		lamp.distance_fade_begin=10. if zone==1 else 23.
		lamp.distance_fade_length=6. if zone==1 else 7.
		lamps.append(lamp)
		add_child(lamp)
	for spec in meta.labels:
		var sign_=arena.shop_sign(spec[3],Vector3(spec[0],spec[1],spec[2]),1,Color(spec[6]),spec[4])
		sign_.rotation.y=deg_to_rad(spec[5])
		sign_.outline_size=3 if spec[7] else 0
		sign_.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_.visibility_range_end=47.
		if spec[7]:commercials.append(sign_)
	fittings()
	outdoors()
	print("SURFACES ",zone," ",materials.keys())
func environment():
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=arena.shared_sky
	var sky=arena.panorama
	var night=zone==4
	sky.panorama=load("res://terrain/"+("qwantani_dusk_2_puresky" if night else "kloofendal_48d_partly_cloudy_puresky")+".hdr")
	sky.energy_multiplier=[1.73,1.52,1.32,1.65,.11][zone]
	env.sky.sky_material=sky
	env.sky.radiance_size=Sky.RADIANCE_SIZE_256
	env.sky_rotation.y=[.65,2.74,1.7,4.1,.5][zone]
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color(["dae4f2","ffe7cd","c9e1ff","d2e4ee","bdcaff"][zone])
	env.ambient_light_energy=[.54,.54,.53,.55,.48][zone]
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1. if zone==2 else 1.09
	env.tonemap_white=4.55
	env.fog_enabled=true
	env.fog_light_color=Color(["b9cbd8","efd8b0","c7d9e6","b8ccd9","353565"][zone])
	env.fog_sky_affect=.08
	env.fog_density=[.0023,.005,.006,.003,.011][zone]
	arena.light.light_energy=[1.14,.94,.91,1.07,.46][zone]
	arena.light.shadow_blur=1.35
	arena.light.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	return env
func quality(q):
	if not arena:return
	for mat in materials.values():
		if mat is ShaderMaterial and mat.shader==LIT:mat.set_shader_parameter("quality",q)
	for obj in close_parts:obj.visibility_range_end=[24.,34.,53.,72.][q]
	for lamp in lamps:lamp.visible=q>0
	if weather:weather.visible=q>0
	get_viewport().use_occlusion_culling=true
	get_viewport().mesh_lod_threshold=[3.5,2.2,1.3,.85][q]
func fittings():
	if not meta.bolts.is_empty():
		var batch=MultiMeshInstance3D.new()
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		var nut=CylinderMesh.new()
		nut.top_radius=.029
		nut.bottom_radius=.032
		nut.height=.037
		nut.radial_segments=6
		nut.material=metal("899695")
		m.mesh=nut
		m.instance_count=meta.bolts.size()
		for i in m.instance_count:
			var v=meta.bolts[i]
			m.set_instance_transform(i,Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(v[0],v[1],v[2])))
		batch.multimesh=m
		batch.visibility_range_end=26
		add_child(batch)
	for spec in meta.fans:
		var hub=Node3D.new()
		hub.position=Vector3(spec[0],spec[1],spec[2])
		add_child(hub)
		rotors.append(hub)
		var m=metal("8d9eaa")
		for i in 5:
			var angle=i*TAU/5.
			var blade=block(hub,Vector3(spec[4]*.74,spec[4]*.22,.053),Vector3(cos(angle),sin(angle),0)*spec[4]*.49,m)
			blade.rotation.z=angle+.31
			blade.visibility_range_end=27.
			blade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func metal(color):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.metallic=.22
	return m
func block(parent,size,pos,material):
	var part=MeshInstance3D.new()
	part.mesh=BoxMesh.new()
	part.mesh.size=size
	part.material_override=material
	parent.add_child(part)
	part.position=pos
	return part
func gate_setup():
	for spec in meta.doors:
		var pos=Vector3(spec[0],spec[1]+spec[4]*.5,spec[2])
		var body=StaticBody3D.new()
		body.position=pos
		body.set_meta("portal",gates.size())
		var col=CollisionShape3D.new()
		col.shape=BoxShape3D.new()
		col.shape.size=Vector3(spec[3],spec[4],.12)
		body.add_child(col)
		add_child(body)
		var panel=Node3D.new()
		body.add_child(panel)
		var is_glass=spec[5]
		gates.append({"body":body,"panel":panel,"glass":is_glass,"open":false,"width":spec[3],"delay":0.})
		if DisplayServer.get_name()=="headless":continue
		if is_glass:
			block(panel,col.shape.size,Vector3.ZERO,resolve("Glass"))
			for i in [-1,1]:
				block(panel,Vector3(spec[3],.035,.134),Vector3(0,i*.19,0),metal("d2e2e7"))
		else:
			var tint=metal(["496a79","794333","78909d","8c4036","3a4b71"][zone])
			block(panel,col.shape.size,Vector3.ZERO,tint)
			for d in [-1,1]:
				for y in range(-4,5):
					block(panel,Vector3(spec[3]-.06,.028,.034),Vector3(0,y*.27,.061*d),metal("243749"))
				block(panel,Vector3(.28,.14,.09),Vector3(.63,-.21,.11*d),metal("e39d31"))
				block(panel,Vector3(1.21,.38,.032),Vector3(0,.39,.1*d),metal("152532"))
func restore(mask:int):
	for i in gates.size():
		var e=gates[i]
		e.open=bool(mask & (1<<i))
		e.body.collision_layer=0 if e.open else 1
		e.panel.visible=not e.open
		if not mask:e.delay=0.
func mask():
	var result=0
	for i in gates.size():
		if gates[i].open:result|=1<<i
	return result
func nearby(p):
	for i in gates.size():
		var e=gates[i]
		if e.glass:continue
		var delta=e.body.position-p.eye()
		if absf(delta.y)>.96 or absf(delta.x)>e.width*.5+.16 or absf(delta.z)>2.2:continue
		if absf(delta.z)<.41 or p.look_direction().dot(delta.normalized())>.28:return i
	return -1
func operate(game,p,index,impact=false):
	if not game.server or not game.contest.fighting() or index<0 or index>=gates.size():return false
	var e=gates[index]
	if e.glass!=impact or e.delay>0:return false
	if impact:
		if e.open:return false
	else:
		if nearby(p)!=index:return false
		if e.open:
			for q in game.players.values():
				var a=q.eye()-e.body.position
				if q.hp>0 and absf(a.y)<1.8 and absf(a.x)<e.width*.5+.48 and absf(a.z)<.61:return false
	var bits=mask()^(1<<index)
	restore(bits)
	e.delay=.42
	game.contest.state.portal=bits
	game.contest.share()
	return true
func host_step(dt,game):
	for e in gates:e.delay=maxf(0,e.delay-dt)
	for id in game.squad.brains:
		var p=game.players[id]
		if p.hp<=0:continue
		var i=nearby(p)
		if i>=0 and not gates[i].open:operate(game,p,i)
func hud(ui,p):
	if meta.is_empty():return
	var loc=p.position
	var index=5 if loc.y< -1.1 else 3 if loc.z>18 else 4 if loc.z< -18 else 0 if loc.x< -8 else 2 if loc.x>8 else 1
	ui.rect(29,267,172,28,Color(ui.INK,.84))
	ui.label(115,287,meta.areas[index],15,ui.MILK,ui.bold,true)
	var idx=nearby(p)
	if idx>=0 and p.hp>0 and not p.aim:
		ui.rect(556,408,168,38,Color(ui.INK,.94))
		ui.label(640,434,"E    "+("关闭" if gates[idx].open else "开启")+"通道门",17,ui.GOLD,ui.bold,true)

func _process(dt):
	if not arena or not meta:return
	clock+=dt
	for rotor in rotors:rotor.rotation.z=clock*2.71
	if DisplayServer.get_name()=="headless":return
	arena.env.sky_rotation.y+=dt*.0014
	for i in birds.size():
		var bird=birds[i]
		var t=clock*.165+i*.69
		bird.position=Vector3(32*cos(t),12+1.8*i+sin(t*2),37*sin(t))
		bird.rotation.y=-t
		for j in 2:bird.get_child(j).rotation.z=(1-2*j)*(.26+.36*sin(clock*4+i))
	if not commercials.is_empty():
		var pulse=.87+.09*sin(clock*1.85)
		for ad in commercials:
			ad.modulate.a=pulse
			if ad.has_meta("alternating"):
				var current="湾 岸    /    24H" if fmod(clock,8.)>4 else "跃 港    /    LIVE"
				if ad.text!=current:ad.text=current
		if lamps:lamps[0].light_energy=2.5+pulse

# One animated mesh for all bent cable runs and pennants. Vertices pin both cable ends.
func strip(builder,a,b,side,sag,tint):
	for i in 16:
		for corner in [0,1,2,2,1,3]:
			var u=(i+int(corner/2))*.0625
			var v=float(corner%2)
			builder.set_color(tint)
			builder.set_uv(Vector2(u,v))
			builder.add_vertex(a.lerp(b,u)+side*v+Vector3.DOWN*4.*sag*u*(1.-u))
func outdoors():
	var fabric=SurfaceTool.new()
	fabric.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w in meta.wires:
		var a=Vector3(w[0],w[1],w[2])
		var b=Vector3(w[3],w[4],w[5])
		for side in [Vector3.UP,a.direction_to(b).cross(Vector3.UP)]:
			strip(fabric,a,b,side*.038,w[6],Color(.083,.091,.102,0.))
	for f in meta.flags:
		var a=Vector3(f[0],f[1],f[2])
		strip(fabric,a,a+Vector3(1.56,-.07,0),Vector3.DOWN*.84,.063,Color("ec5528" if f[0]<0 else "117fb5"))
	if meta.wires or meta.flags:
		fabric.generate_normals()
		var ropes=MeshInstance3D.new()
		ropes.mesh=fabric.commit()
		ropes.material_override=ShaderMaterial.new()
		ropes.material_override.shader=preload("res://scripts/maps25/breeze.gdshader")
		ropes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ropes)
	for sign_ in commercials:
		if "LIVE" in sign_.text:sign_.set_meta("alternating",true)
	if zone==3:
		var feather=metal("e7e5d8")
		for i in 5:
			var bird=Node3D.new()
			add_child(bird)
			for d in [-1,1]:
				var pivot=Node3D.new()
				bird.add_child(pivot)
				var wing=block(pivot,Vector3(.59,.057,.19),Vector3(.32*d,0,0),feather)
				wing.rotation.y=.29*d
				wing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			block(bird,Vector3(.124,.124,.54),Vector3.ZERO,feather)
			birds.append(bird)
	if zone not in [1,2,4]:return
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	var flake=BoxMesh.new()
	flake.size=Vector3(.009,.172,.009) if zone==4 else Vector3.ONE*(.044 if zone==2 else .026)
	flake.material=ShaderMaterial.new()
	flake.material.shader=preload("res://scripts/maps25/weather.gdshader")
	flake.material.set_shader_parameter("zone",zone)
	m.mesh=flake
	m.instance_count=3400 if zone==4 else (1750 if zone==2 else 670)
	var rng=RandomNumberGenerator.new()
	rng.seed=2325
	for i in m.instance_count:
		m.set_instance_transform(i,Transform3D.IDENTITY)
		m.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),1.))
	m.custom_aabb=AABB(Vector3(-25,-2,-30),Vector3(50,18,60))
	weather=MultiMeshInstance3D.new()
	weather.multimesh=m
	weather.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(weather)
