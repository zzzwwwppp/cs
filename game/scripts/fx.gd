extends Node3D

# Reuse bounded banks of streaks, chips and surface marks.
const Impact=preload("res://scripts/combat/impact_effects.gd")
var banks := [[],[],[],[]]
var cursors := [0,0,0,0]
var quality := 2

func borrow(bank: int, pos: Vector3, tint: Color, life: float) -> MeshInstance3D:
	var set_: Array = banks[bank]
	var limit: int = [12,48,24,5][bank]*(quality+1)
	var idx: int = cursors[bank]%limit
	cursors[bank] = idx+1
	if idx>=set_.size():
		var node := MeshInstance3D.new()
		node.mesh = TorusMesh.new() if bank==3 else BoxMesh.new() if bank!=2 else CylinderMesh.new()
		if bank==3:
			node.mesh.rings=24
			node.mesh.ring_segments=5
			node.mesh.inner_radius=.46
			node.mesh.outer_radius=.5
		if bank==2:
			node.mesh.radial_segments=8
			node.mesh.rings=1
		var mat := StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		node.material_override=mat
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		set_.append(node)
	var piece: MeshInstance3D = set_[idx]
	piece.transform=Transform3D(Basis.IDENTITY,pos)
	piece.material_override.albedo_color=tint
	piece.set_meta("ttl",life)
	if bank==1:piece.set_meta("fade",false)
	piece.show()
	return piece

func trace(a: Vector3,b: Vector3,c: Color) -> void:
	if a.distance_to(b)<.05: return
	var node:=borrow(0,(a+b)*.5,c,.048)
	node.look_at(b,Vector3.RIGHT if absf(a.direction_to(b).y)>.99 else Vector3.UP)
	node.scale=Vector3(.014,.014,a.distance_to(b))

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
	for bank in 4:
		for node in banks[bank]:
			if not node.visible: continue
			var ttl: float=node.get_meta("ttl")-dt
			node.set_meta("ttl",ttl)
			if ttl<=0: node.hide()
			elif bank==3:
				var span=.09+(.47-ttl)*2.3
				node.scale=Vector3(span,.14,span)
			elif bank==1:
				if node.get_meta("fade"):node.scale*=exp(-4.*dt)
				var v: Vector3=node.get_meta("v")+Vector3.DOWN*dt*10
				node.position+=v*dt
				node.set_meta("v",v)
