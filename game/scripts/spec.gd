extends Resource

@export var id: int
@export var title: String
@export var category: int
@export var pocket: int
@export var capacity: int
@export var power: int
@export var interval: float
@export var load_time: float
@export var price: int
@export var optics: PackedInt32Array
@export var reach: float
@export var distance: float
@export var radius: float
@export var duration: float
@export var frequency: float
@export var motion: float
@export var accent: Color
@export var model: PackedScene
@export_file("*.png") var icon: String

func sight_text() -> String:
	if optics.is_empty():
		return "普通准星"
	var parts := PackedStringArray()
	for zoom in optics:
		parts.append("红点" if zoom==1 else str(zoom)+"×")
	return " / ".join(parts)

static var enamel: ShaderMaterial

const Surface=preload("res://assets/hd/materials/surface.gd")
static var legacy=false
# Hold common packed scenes while the short-lived instances are being switched.
static var scenes={}
static func cached(path:String)->PackedScene:
	if not scenes.has(path):
		if scenes.size()>=24:scenes.erase(scenes.keys()[0])
		scenes[path]=load(path)
	return scenes[path]

func make_model(view: String,side:=1) -> Node3D:
	var suffix="_lite" if view in ["third","drop"] else ""
	var path="res://assets/hd/equipment/p%02d%s.glb"%[id,suffix]
	if id<15 and not legacy and ResourceLoader.exists(path):
		var hd=cached(path).instantiate()
		hd.set_meta("hd",true)
		Surface.finish(hd,view=="first")
		if view=="first":
			var gloves="res://assets/hd/arms/"+("black" if side==1 else "umber")+".glb"
			if not ResourceLoader.exists(gloves):gloves="res://assets/hd/arms/black.glb"
			var arms=cached(gloves).instantiate()
			hd.add_child(arms)
			Surface.finish(arms,true)
			var sk: Skeleton3D=arms.find_child("Skeleton3D",true,false)
			if id in [3,4,5]:
				var fore=sk.find_bone("ForearmL")
				sk.set_bone_pose_position(fore,sk.get_bone_pose_position(fore)+Vector3(-.021,-.063,.223))
			hd.set_meta("wrist",hd.get_path_to(sk))
		return hd
	if not enamel:
		enamel=ShaderMaterial.new()
		enamel.shader=preload("res://scripts/enamel.gdshader")
	var node := model.instantiate() as Node3D
	for piece in node.get_children():
		if piece is MeshInstance3D: piece.material_override=enamel
		if piece.name=="Gloves" or piece.name=="Fine":
			piece.visible = view=="first"
		if piece.name=="Beacon":
			piece.visible = view=="drop"
		if view=="first" and piece is MeshInstance3D:
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
