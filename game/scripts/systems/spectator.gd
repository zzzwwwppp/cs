extends RefCounted
var target=0
var third=false
var camera:Camera3D
var hidden
var game
func reset():
	if is_instance_valid(hidden):hidden.show()
	hidden=null
	if is_instance_valid(camera):
		camera.queue_free()
		if game.me:game.me.camera.current=true
	camera=null
	target=0
	third=false
func enabled():
	return game.me and game.active and game.me.hp<=0 and game.victor<0 and game.room.phase=="play" and game.contest.cfg.watch and (game.ui.feedback.spectating or game.contest.cfg.kind==1 or game.contest.observers.has(game.me.uid))
func choices():
	var ids=[]
	for p in game.players.values():
		if not p.mine and p.hp>0 and (game.contest.personal() or p.team==game.me.team):ids.append(p.uid)
	return ids
func cycle(step):
	var ids=choices()
	var idx=ids.find(target)
	target=0 if ids.is_empty() else ids[posmod(idx+step,ids.size()) if idx>=0 else 0]
func handle(event,key):
	if not enabled() or game.ui.page!="play":return false
	if event is InputEventKey and event.pressed and not event.echo and key==KEY_SPACE:
		third=not third
		return true
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		cycle(1 if event.button_index==MOUSE_BUTTON_LEFT else -1)
		return true
	return false
func update(dt):
	if not enabled():
		if camera:reset()
		return
	if is_instance_valid(hidden):hidden.show()
	hidden=null
	var p=game.players.get(target)
	if not p or p.hp<=0 or (p.team!=game.me.team and not game.contest.personal()):
		cycle(1)
		p=game.players.get(target)
	if not p:
		reset()
		return
	if not camera:
		camera=Camera3D.new()
		game.add_child(camera)
		camera.near=.035
		camera.global_transform=game.me.camera.global_transform
		camera.current=true
	var eye=p.render_model.global_position+Vector3.UP*p.eye_y
	var look=p.look_direction()
	var dest=eye
	if third:
		var chase=eye-look*3.+Vector3.UP*.63
		var ray=PhysicsRayQueryParameters3D.create(eye,chase,1)
		var hit=game.get_world_3d().direct_space_state.intersect_ray(ray)
		dest=hit.position.lerp(eye,.12) if hit else chase
	else:
		hidden=p.render_model
		hidden.hide()
	var basis=Basis.looking_at((eye+look*12.-dest).normalized(),Vector3.UP)
	var alpha=1.-exp(-19.*dt)
	camera.global_position=camera.global_position.lerp(dest,alpha)
	camera.quaternion=camera.quaternion.slerp(basis.get_rotation_quaternion(),alpha)
	camera.fov=lerpf(camera.fov,game.me.base_fov,alpha)
func draw(ui):
	var p=game.players.get(target)
	ui.rect(308,548,664,114,Color(ui.INK,.95))
	if not p:
		ui.label(640,611,"等待下一回合",23,ui.MILK,ui.bold,true)
		return
	ui.rect(308,548,6,114,ui.TEAM[p.team])
	ui.label(335,583,"第三人称" if third else "第一人称",17,ui.MINT,ui.bold)
	ui.label(472,583,p.nick,22,ui.GOLD,ui.bold,false,243)
	ui.label(762,583,"%s   ·   %d 人存活"%[ui.SIDE[p.team],choices().size()],17,ui.MILK,ui.bold)
	ui.label(335,617,"生命 %d     护甲 %d     %s     %d / %d"%[p.hp,p.armor,p.spec.title,p.ammo[p.slot],p.spec.capacity],18,ui.MILK)
	ui.label(335,644,"左键下一位     右键上一位     空格切换视角",15,ui.MUTED)
