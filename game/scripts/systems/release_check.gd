extends Node
# Opt-in smoke test for the exported pack. No network peer, no score overrides.
func run(game):
	game.options.speech=0
	game.options.voice=0
	game.contest.cfg.kind=0
	game.squad.rng.seed=230
	Engine.max_fps=0
	game.skirmish(9,1)
	print("V24_START players=",game.players.size()," map=",game.map_id," page=",game.ui.page)
	for i in 13000:
		await get_tree().physics_frame
		if game.victor>=0:break
	for frame in 30:await get_tree().process_frame
	var ok=game.players.size()==10 and game.score.max()==30 and game.victor>=0 and game.ui.page=="end"
	print("V24_RESULT score=",game.score," winner=",game.victor," page=",game.ui.page," seconds=",game.contest.elapsed)
	if ok:
		game.rematch()
		for frame in 8:await get_tree().physics_frame
		ok=game.ui.page=="play" and game.stage==1 and game.score==[0,0] and game.players.size()==10
	print("V24_RESTART ok=",ok," players=",game.players.size()," score=",game.score)
	game.leave()
	for frame in 10:await get_tree().process_frame
	get_tree().quit(0 if ok else 1)
