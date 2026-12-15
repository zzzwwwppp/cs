extends SceneTree

var game
var folder := ProjectSettings.globalize_path("res://../.work/")
func _initialize() -> void:
	call_deferred("run")

func shot(label: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(folder+label+".png")

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.sound.volume=0
	await shot("menu")
	game.ui.open("host")
	await shot("create")
	game.start_host(true)
	game.ui.open("play")
	await shot("practice")
	game.me.position = Vector3(2,0.03,9)
	game.me.rotation.y = -0.64
	await shot("yard")
	game.ui.open("pause")
	await shot("pause")
	game.victor = 0
	game.score = [30,0]
	game.finish()
	await shot("result")
	game.leave()
	quit()
