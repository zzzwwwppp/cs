extends SceneTree
const SEEDS=[[-14,0,0,0,14,0],[-13.5,-5.5,.5,0,13.2,6.5],[-10,8,0,0,10,-8],[-16,0,0,0,15,.5],[-11.5,6.5,1,-1,12.5,-5.5]]
var nav
var bad=0
func _initialize():run.call_deferred()
func paths(p):
	var distances=[]
	for dir in [1,-1]:
		var path=NavigationServer3D.map_get_path(nav,Vector3(0,0,24*dir),p,true)
		if path.is_empty() or path[-1].distance_to(p)>.5:return []
		var dist=0.
		for i in range(1,path.size()):dist+=path[i].distance_to(path[i-1])
		distances.append(snappedf(dist,.01))
	return distances
func on_mesh(p):
	var delta=NavigationServer3D.map_get_closest_point(nav,p)-p
	return absf(delta.y)<.48 and Vector2(delta.x,delta.z).length()<.04
func samples(p,n,radius=2.65):
	var count=0
	for i in n:
		var t=i*2.39996323
		if on_mesh(p+Vector3(cos(t),0,sin(t))*radius*sqrt((i+.5)/n)):count+=1
	return count
func choose(seed,mid=false,radius=2.65):
	var best=seed
	var score=-1.
	for i in range(-6,7):
		for j in range(-6,7):
			var p=seed+Vector3(i,0,j)*.5
			var cost=seed.distance_to(p)*.012
			if score>=1.-cost or not on_mesh(p):continue
			var value=samples(p,73,radius)/73.-cost
			if value<=score:continue
			var d=paths(p)
			if d.size()!=2:continue
			if mid:value-=.026*absf(d[0]-d[1])
			if value>score:
				best=p
				score=value
	return best
func write_sites(id,sites):
	var data=FileAccess.get_file_as_string("res://rules/zone%d.tres"%id).split("zones =")[0]
	for key in ["zones","bases"]:
		var v=[]
		for p in sites[key]:v.append("%.1f,0,%.1f"%[p.x,p.z])
		data+=key+" = PackedVector3Array("+", ".join(v)+")\n"
	var f=FileAccess.open("res://rules/zone%d.tres"%id,FileAccess.WRITE)
	f.store_string(data)
	f.close()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	nav=g.get_world_3d().navigation_map
	for id in 5:
		var last=NavigationServer3D.map_get_iteration_id(nav) if id else 0
		g.arena.load_level(id)
		var region=g.arena.district.get_node("Routes").get_rid()
		var ready=false
		for frame in 600:
			await physics_frame
			var gen=NavigationServer3D.map_get_iteration_id(nav)
			if gen==0 or gen==last:continue
			if NavigationServer3D.map_get_closest_point_owner(nav,Vector3(0,0,24))==region:
				ready=true
				break
		if not ready:
			print("FAIL navigation sync ",id)
			bad+=1
			continue
		var sites=load("res://rules/zone%d.tres"%id)
		if "tune" in OS.get_cmdline_user_args():
			for i in 3:sites.zones[i]=choose(Vector3(SEEDS[id][i*2],0,SEEDS[id][i*2+1]),i==1)
			for i in 2:sites.bases[i]=choose(Vector3(0,0,21*(1-2*i)),false,2.)
			write_sites(id,sites)
		for i in 5:
			var p=sites.zones[i] if i<3 else sites.bases[i-3]
			var count=samples(p,401,2.65 if i<3 else 2.)
			var d=paths(p)
			print("SITE %d %s %s %d/401 %.2f%% routes %s"%[id,"ABC红蓝"[i],p,count,count*100./401,d])
			if d.is_empty() or not on_mesh(p) or count<361:bad+=1
		for side in 2:
			for i in 8:
				var p=g.spawn_point(side,i) if i<7 else Vector3(0,.08,26*(1-2*side))
				if not on_mesh(p) or paths(p).size()!=2:
					print("FAIL spawn ",id," ",p)
					bad+=1
		# Check playable rooms at the correct elevation, including both underground passages.
		var interiors=[
			[Vector3(-19.8,2.4,0),Vector3(19.5,2.4,1)],
			[Vector3(-18,0,12),Vector3(-11,-3.5,2)],
			[Vector3(13,0,10),Vector3(-13,0,-10),Vector3(0,3.24,0)],
			[Vector3(-10,2.7,0),Vector3(15,0,11.5),Vector3(15,0,-11.5)],
			[Vector3(-15,0,0),Vector3(18,0,6),Vector3(12,-3.5,2)]
		]
		for p in interiors[id]:
			if not on_mesh(p) or paths(p).size()!=2:
				print("FAIL interior ",id," ",p," routes ",paths(p)," nearest ",NavigationServer3D.map_get_closest_point(nav,p))
				bad+=1
		# Compare navigation bitmap coordinates to the HUD's world-to-map transform.
		var bitmap=g.ui.overlay.maps[id].get_image()
		for p in sites.zones+sites.bases:
			var px=Vector2i(g.ui.overlay.pos2(p)*10.+Vector2(240,300))
			var v=bitmap.get_pixelv(px)
			if v.to_html(false) not in ["426078","7191a6","294658"]:
				print("FAIL radar ",id," ",p," ",px," ",v.to_html(false))
				bad+=1
		print("PATHS ",id," interiors ",interiors[id].size()," spawn slots 16, radar 5")
		print("SITES ",id," iteration ",NavigationServer3D.map_get_iteration_id(nav)," cumulative errors ",bad)
	g.queue_free()
	await process_frame
	quit(bad)
