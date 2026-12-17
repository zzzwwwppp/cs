extends SceneTree
func _initialize():
	var folder=ProjectSettings.globalize_path("res://../preview/v25/")
	for i in 5:
		var page=Image.create(960,900,false,Image.FORMAT_RGB8)
		var j=0
		for key in ["wide","vista","top","fps0","fps1","fps2","fps3","fps4","inside0","inside1","detail0","detail1","detail2","old","quality"]:
			var img=Image.load_from_file(folder+str(i)+"-"+key+".jpg")
			assert(img.get_size()==Vector2i(1920,1080))
			img.resize(320,180,Image.INTERPOLATE_LANCZOS)
			page.blit_rect(img,Rect2i(0,0,320,180),Vector2i(320*(j%3),180*int(j/3)))
			j+=1
		page.save_jpg(folder+"../../.work/thumb25/"+str(i)+"-proof.jpg",.91)
	quit()
