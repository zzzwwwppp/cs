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

func make_model(view: String) -> Node3D:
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
