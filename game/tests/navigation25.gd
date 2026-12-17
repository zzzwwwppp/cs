extends SceneTree
const LEVELS=["arena","dunes","polar","pier","neon"]
# Bake only permanent solids. Dynamic doors are traversable links opened by host AI.
func _initialize():
	for id in 5:
		var blocks=JSON.parse_string(FileAccess.get_file_as_string("res://assets/"+LEVELS[id]+".json"))
		var source=NavigationMeshSourceGeometryData3D.new()
		var mesh=NavigationMesh.new()
		mesh.cell_size=.15
		mesh.cell_height=.10
		mesh.agent_height=1.9
		mesh.agent_radius=.45
		mesh.agent_max_climb=.3
		mesh.agent_max_slope=44.
		mesh.region_min_size=2
		mesh.edge_max_error=.78
		mesh.vertices_per_polygon=6
		mesh.filter_low_hanging_obstacles=true
		mesh.filter_ledge_spans=true
		mesh.filter_walkable_low_height_spans=true
		mesh.filter_baking_aabb=AABB(Vector3(-22,-4.2,-28),Vector3(44,11,56))
		for b in blocks:
			var cube=BoxMesh.new()
			cube.size=Vector3(b[3],b[4],b[5])
			source.add_mesh(cube,Transform3D(Basis(Vector3.RIGHT,b[6]),Vector3(b[0],b[1],b[2])))
		NavigationServer3D.bake_from_source_geometry_data(mesh,source)
		var name_="res://navigation/zone%d"%id
		assert(mesh.get_polygon_count()>0)
		var result=ResourceSaver.save(mesh,name_+".res")
		if result!=OK:quit(1);return
		var image=Image.create(480,600,false,Image.FORMAT_RGB8)
		image.fill(Color("111f30"))
		var vertices=mesh.vertices
		for j in mesh.get_polygon_count():
			var poly=PackedVector2Array()
			var altitude=0.
			for idx in mesh.get_polygon(j):
				var p=vertices[idx]
				poly.append(Vector2(p.x*10+240,p.z*10+300))
				altitude+=p.y
			altitude/=poly.size()
			var box=Rect2(poly[0],Vector2.ZERO)
			for pt in poly:box=box.expand(pt)
			for x in range(floori(box.position.x),ceili(box.end.x)):
				for y in range(floori(box.position.y),ceili(box.end.y)):
					if Geometry2D.is_point_in_polygon(Vector2(x+.5,y+.5),poly):
						var c=Color("426078")
						if altitude>.55:c=Color("7191a6")
						elif altitude<-.35:c=Color("294658")
						if image.get_pixel(x,y).r<c.r:image.set_pixel(x,y,c)
		for b in blocks:
			if b[6]!=0:continue
			if b[1]<.16 or b[1]-b[4]*.5>1.95:continue
			var size=Vector2i(ceil(b[3]*10),ceil(b[5]*10))
			var rect=Rect2i(Vector2i(b[0]*10+240,b[2]*10+300)-size/2,size)
			image.fill_rect(rect,Color("587689"))
			if size.x>3 and size.y>3:image.fill_rect(rect.grow(-1),Color("20374a"))
		image.save_png(ProjectSettings.globalize_path(name_+".png"))
		print("BAKED ",LEVELS[id]," polygons ",mesh.get_polygon_count())
	quit()
