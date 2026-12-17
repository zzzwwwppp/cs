extends Node
# Opt-in smoke test for the exported pack. No network peer, no score overrides.
func run(game):
	game.options.speech=0
	game.options.voice=0
	game.contest.cfg.kind=0
	game.squad.rng.seed=230
	Engine.max_fps=0
	for page in ["home","modes","maps","robots","host","join","inventory","heroes","profile","settings","home"]:
		game.ui.open(page)
		for frame in 6:await get_tree().process_frame
		if not game.ui.screen or not game.ui.screen.is_visible_in_tree():
			get_tree().quit(2)
			return
	print("V26_UI screens=11 icons=",game.ui.icons.size())
	game.skirmish(9,1)
	print("V26_START players=",game.players.size()," map=",game.map_id," page=",game.ui.page)
	for i in 13000:
		await get_tree().physics_frame
		if game.victor>=0:break
	for frame in 30:await get_tree().process_frame
	var ok=game.players.size()==10 and game.score.max()==30 and game.victor>=0 and game.ui.page=="end"
	print("V26_RESULT score=",game.score," winner=",game.victor," page=",game.ui.page," seconds=",game.contest.elapsed)
	if ok:
		game.rematch()
		for frame in 8:await get_tree().physics_frame
		ok=game.ui.page=="play" and game.stage==1 and game.score==[0,0] and game.players.size()==10
	print("V26_RESTART ok=",ok," players=",game.players.size()," score=",game.score)
	for id in 5:
		game.switch_level(id)
		for frame in 12:await get_tree().process_frame
		var district=game.arena.climate
		var checks=0
		var valid=game.arena.level==id and district.materials.size()>8 and not district.gates.is_empty()
		valid=valid and game.arena.panorama.panorama!=null and game.arena.panorama.panorama.get_width()>=1024
		for slot in district.materials:
			var mat=district.materials[slot]
			if slot in ["Glass","Ocean"]:continue
			for key in ["pigment","normals","packed_orm","aggregate","irradiance","wear"]:
				var bitmap=mat.get_shader_parameter(key)
				valid=valid and bitmap is Texture2D and bitmap.get_width()>=1024 and bitmap.get_rid().is_valid()
				checks+=1
		print("V26_MAP ",id," slots=",district.materials.size()," textures=",checks," ok=",valid)
		ok=ok and valid
	game.leave()
	for frame in 10:await get_tree().process_frame
	get_tree().quit(0 if ok else 1)
