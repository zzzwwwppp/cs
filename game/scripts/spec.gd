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
@export var motion: float
@export var accent: Color
enum Type {PISTOL,SMG,RIFLE,SNIPER,SHOTGUN,MELEE,THROWABLE,ARMOR,HELMET,OBJECTIVE}
@export var code:String
@export var kind:Type
@export var asset:String
@export var reserve:int
@export var speed:=1.
@export var recovery:=.35
@export var spread:=.004
@export var switch_time:=.28
@export var automatic:=false
@export var team:=-1
@export var heavy_damage:=78
@export var heavy_delay:=.91
func firearm():return kind in [Type.PISTOL,Type.SMG,Type.RIFLE,Type.SNIPER,Type.SHOTGUN]
func melee():return kind==Type.MELEE
func passive():return kind in [Type.ARMOR,Type.HELMET]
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

# Hold common packed scenes while the short-lived instances are being switched.
static var scenes={}
static func cached(path:String)->PackedScene:
	if not scenes.has(path):
		if scenes.size()>=42:scenes.erase(scenes.keys()[0])
		scenes[path]=load(path)
	return scenes[path]

func make_model(view: String,side:=1) -> Node3D:
	var suffix="_lite" if view in ["third","drop"] else ""
	if passive():return Node3D.new()
	var path=asset+suffix+".glb"
	if firearm() or melee():
		var hd=cached(path).instantiate()
		hd.set_meta("hd",true)
		Surface.finish(hd,view=="first")
		if melee() and view in ["first","third","held"]:
			for child in hd.get_children():
				child.transform=Transform3D(Basis(Vector3.RIGHT,1.08),Vector3(0,-.057,.033))*child.transform
		if view=="first":
			var gloves="res://assets/hd/arms/"+("black" if side==1 else "umber")+".glb"
			if not ResourceLoader.exists(gloves):gloves="res://assets/hd/arms/black.glb"
			var arms=cached(gloves).instantiate()
			hd.add_child(arms)
			Surface.finish(arms,true)
			var sk: Skeleton3D=arms.find_child("Skeleton3D",true,false)
			if kind==Type.PISTOL or melee():
				var fore=sk.find_bone("ForearmL")
				sk.set_bone_pose_position(fore,sk.get_bone_pose_position(fore)+(Vector3(-.185,-.065,.135) if melee() else Vector3(-.021,-.063,.223)))
			hd.set_meta("wrist",hd.get_path_to(sk))
		return hd
	if not enamel:
		enamel=ShaderMaterial.new()
		enamel.shader=preload("res://scripts/enamel.gdshader")
	var node := cached(asset).instantiate() as Node3D
	for piece in node.get_children():
		if piece is MeshInstance3D: piece.material_override=enamel
		if piece.name=="Gloves" or piece.name=="Fine":
			piece.visible = view=="first"
		if piece.name=="Beacon":
			piece.visible = view=="drop"
		if view=="first" and piece is MeshInstance3D:
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
