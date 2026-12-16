extends SceneTree
func _initialize():run.call_deferred()
func wait_scene():
	for j in range(8):await process_frame
func run():
	change_scene_to_file("res://main.tscn")
	await wait_scene()
	current_scene.ui.do_action("gallery")
	await wait_scene()
	var studio=current_scene
	assert(studio.name=="Showroom")
	var seen={}
	for j in range(21):
		studio.pick.item_selected.emit(j)
		seen[studio.selection]=true
		assert(studio.metrics.text.contains("2048"))
		if studio.selection<4:
			for k in range(16):
				studio.motion.item_selected.emit(k)
				studio.item.advance(.24)
				assert(studio.item.action==studio.item.MOVES[k])
		studio.face(PI*.5)
		studio.lighting(j%3)
	for i in range(21):assert(seen.has(i))
	for i in studio.ui.get_children():
		if i is Button and i.text=="背景": i.pressed.emit()
	assert(studio.bright)
	var press=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.pressed=true
	studio._unhandled_input(press)
	var drag=InputEventMouseMotion.new()
	drag.button_mask=MOUSE_BUTTON_MASK_LEFT
	drag.relative=Vector2(680,7)
	studio._unhandled_input(drag)
	assert(studio.yaw>TAU)
	press.button_index=MOUSE_BUTTON_WHEEL_UP
	studio._unhandled_input(press)
	assert(studio.zoom<1.)
	studio.leave()
	await wait_scene()
	assert(current_scene.name=="PortShift")
	print("PASS gallery entry, 21 choices, 64 animation selections, drag, zoom, lights, background and return")
	quit()
