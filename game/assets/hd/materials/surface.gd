extends RefCounted

# Keep the glTF PBR bindings, including shared linear ORM data.
static func finish(model: Node3D, first:=false) -> void:
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		var mat=mesh.get_active_material(0)
		if mat is BaseMaterial3D:
			mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			mat.normal_scale=.64
		if first:
			mesh.layers=1<<17
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.lod_bias=1.65 if first else .85
