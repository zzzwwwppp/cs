extends SceneTree
var game
var folder := ProjectSettings.globalize_path("res://../preview/")
func _initialize() -> void: run.call_deferred()
func shot(title: String,n:=32) -> void:
	for i in n: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder+title+".png")
func run() -> void:
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start_host(true)
	game.ui.ttl=0
	game.options.hold=0
	game.ui.open("play")
	game.mouse_grace=1000
	await shot("practice",55)
	game.aim_input(true)
	await shot("dot")
	game.action(109)
	game.ui.ttl=0
	await shot("aurora")
	game.aim_input(true)
	await shot("zoom2")
	game.aim_input(true)
	await shot("zoom4")
	game.action(102)
	game.ui.ttl=0
	game.aim_input(true)
	game.aim_input(true)
	await shot("zoom8",55)
	game.ui.open("shop")
	game.ui.selection=9
	await shot("shop",6)
	game.ui.open("settings")
	await shot("settings",6)
	game.leave()
	await shot("menu",5)
	quit()
