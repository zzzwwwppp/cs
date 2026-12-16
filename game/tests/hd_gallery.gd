extends SceneTree

func _initialize():
	var path=ProjectSettings.globalize_path("res://../preview/hd/")
	var secondary=ProjectSettings.globalize_path("res://../.work/hd/")
	DirAccess.make_dir_recursive_absolute(path+"textures")
	DirAccess.make_dir_recursive_absolute(secondary)
	for s in ["blender_mesh","blender_uv"]:
		var img=Image.load_from_file(path+s+".png")
		img.resize(800,roundi(800.*img.get_height()/img.get_width()),Image.INTERPOLATE_LANCZOS)
		img.save_jpg(secondary+s+".jpg",.95)
	var keys=["deep","frost","sand","shade","black","umber"]
	for i in 15:keys.append("p%02d"%i)
	for key in keys:
		var thumb=Image.create(4*300,300,false,Image.FORMAT_RGB8)
		var j=0
		for kind in ["base","normal","orm","bake"]:
			var src="res://assets/hd/textures/" if kind!="bake" else "res://../art/hd/textures/"
			var map=Image.load_from_file(ProjectSettings.globalize_path(src+key+"_"+kind+".png"))
			assert(map.get_width()==2048)
			map.convert(Image.FORMAT_RGB8)
			map.resize(300,300,Image.INTERPOLATE_LANCZOS)
			thumb.blit_rect(map,Rect2i(0,0,300,300),Vector2i(j*300,0))
			j+=1
		thumb.save_png(path+"textures/"+key+".png")
	print("SAVED ",keys.size()," PBR sheets")
	quit()
