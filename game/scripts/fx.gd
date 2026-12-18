extends Node3D

# Reuse bounded banks of streaks, chips and surface marks.
const Impact=preload("res://scripts/combat/impact_effects.gd")
var banks := [[],[],[],[],[]]
var cursors := [0,0,0,0,0]
var quality := 2
const LIMITS=[12,48,24,5,16]
var shapes=[BoxMesh.new(),BoxMesh.new(),CylinderMesh.new(),TorusMesh.new(),SphereMesh.new()]
func _ready():
	shapes[2].radial_segments=8
	shapes[2].rings=1
	shapes[3].rings=24
	shapes[3].ring_segments=5
	shapes[3].inner_radius=.46
	shapes[3].outer_radius=.5
	shapes[4].radial_segments=8
	shapes[4].rings=4
	if DisplayServer.get_name()!="headless":
		# Prepare common impact bursts before gameplay. Per-instance colors share primitive geometry.
		for bank in 5:
			for j in [10,36,16,1,10][bank]:borrow(bank,Vector3.ZERO,Color.WHITE,0.)
		reset()

func borrow(bank: int, pos: Vector3, tint: Color, life: float) -> MeshInstance3D:
	var set_: Array = banks[bank]
	var limit: int = LIMITS[bank]*(quality+1)
	var idx: int = cursors[bank]%limit
	if idx>=set_.size() and set_ and not set_.front().visible:idx=0
	cursors[bank] = idx+1
	if idx>=set_.size():
		var node := MeshInstance3D.new()
		node.mesh=shapes[bank]
		var mat := StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		if bank in [0,4]:mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		node.material_override=mat
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		set_.append(node)
	var piece: MeshInstance3D = set_[idx]
	piece.transform=Transform3D(Basis.IDENTITY,pos)
	piece.material_override.albedo_color=tint
	piece.set_meta("ttl",life)
	if bank==1:piece.set_meta("fade",false);piece.set_meta("case",false)
	piece.show()
	return piece

func trace(a:Vector3,b:Vector3,c:Color):
	var d=a.distance_to(b)
	if d<.05:return
	var forward=a.direction_to(b)
	var right=forward.cross(Vector3.UP).normalized()
	var streak=borrow(0,a+forward*minf(d*.48,2.8),Color(c,.36),.028)
	streak.look_at(b,Vector3.RIGHT if absf(forward.y)>.99 else Vector3.UP)
	streak.scale=Vector3(.006,.006,minf(d*.66,.76))
	var spark=borrow(0,a,Color(1.,.81,.49,.86),.033)
	spark.quaternion=Quaternion(Vector3.FORWARD,forward)
	spark.scale=Vector3(.039,.037,.12)
	if quality:
		var smoke=borrow(4,a,Color(.71,.67,.61,.12),.23)
		smoke.scale=Vector3(.052,.032,.052)
		var shell=borrow(1,a-forward*.2,Color("b28a50"),.49)
		shell.scale=Vector3(.011,.026,.011)
		shell.set_meta("case",true)
		shell.set_meta("v",right*1.7+Vector3.UP*randf_range(1.1,1.6))
func burst(pos: Vector3,c: Color,normal: Vector3=Vector3.ZERO) -> void:
	if normal.length_squared()>.9:
		var mark:=borrow(2,pos+normal*.012,Color("283241"),3.75)
		mark.quaternion=Quaternion(Vector3.UP,normal)
		mark.scale=Vector3(.12,.004,.12)
	for i in 3+quality*2:
		var chip := borrow(1,pos,c.lerp(Color.WHITE,randf()*.6),randf_range(.09,.29))
		chip.scale=Vector3(.034,.059,.034)
		chip.set_meta("v",Vector3(randf_range(-1.7,1.7),randf_range(.6,2.4),randf_range(-1.7,1.7))+normal*1.6)

func reset() -> void:
	for child in get_children(): child.hide()

func _process(dt: float) -> void:
	for bank in banks.size():
		for node in banks[bank]:
			if not node.visible: continue
			var ttl: float=node.get_meta("ttl")-dt
			node.set_meta("ttl",ttl)
			if ttl<=0: node.hide()
			elif bank==4:
				node.position.y+=dt*.33
				node.scale+=Vector3.ONE*dt*.25
				node.material_override.albedo_color.a=minf(.12,ttl*.55)
			elif bank==1 and node.get_meta("case",false):
				node.rotate_x(dt*11.)
				var velocity=node.get_meta("v")+Vector3.DOWN*dt*10
				node.position+=velocity*dt
				node.set_meta("v",velocity)
			elif bank==3:
				var span=.09+(.47-ttl)*2.3
				node.scale=Vector3(span,.14,span)
			elif bank==1:
				if node.get_meta("fade"):node.scale*=exp(-4.*dt)
				var v: Vector3=node.get_meta("v")+Vector3.DOWN*dt*10
				node.position+=v*dt
				node.set_meta("v",v)
