extends SceneTree
const DB=preload("res://scripts/catalog.gd")
var bad=0
func _initialize():run.call_deferred()
func check(ok,n):
	if not ok:bad+=1;print("FAIL ",n)
func frames(n):
	for i in n:await process_frame
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	var u=g.ui
	var sounds=g.sound
	print("Chinese voices ",sounds.voices.size())
	if sounds.voices:sounds.speak("跃港行动")
	await frames(20)
	check(not ProjectSettings.get_setting("audio/driver/enable_input"),"input")
	for id in DB.GUNS+DB.KNIVES:
		var item=DB.item(id)
		for view in ["first","third","preview","drop"]:
			var m=item.make_model(view)
			var mat=m.find_children("*","MeshInstance3D",true,false)[0].get_active_material(0)
			check(mat.albedo_texture.get_width()==2048 and mat.normal_enabled and mat.ao_enabled and mat.metallic_texture and mat.roughness_texture,[id,view])
			m.free()
		for cue in (["fire","heavy","inspect","impact","switch"] if item.melee() else ["fire","empty","reload","switch","inspect"]):
			check(sounds.samples[item.code+"_"+cue] is AudioStreamWAV,[id,cue])
	print("PBR 48 instantiations / audio 60")
	for page in ["home","modes","maps","robots","host","heroes","settings","join","home"]:
		u.open(page)
		await frames(4)
		check(u.page==page,page)
	u.nick_box.text="蓝色河岸"
	u.do_action("start_page")
	check(g.nickname=="蓝色河岸","nickname")
	u.screen.route(2)
	check(u.page=="host" and g.contest.cfg.cap==2,"duel route")
	u.do_action("configure")
	u.do_action("rulepage3")
	u.open("setup")
	u.do_action("tune1+")
	u.do_action("applyrules")
	check(g.contest.cfg.loadout==4,"fixed type")
	g.skirmish(1,1)
	g.squad.quiet=true
	await frames(10)
	for key in [KEY_Y,KEY_U,KEY_V]:
		var e=InputEventKey.new()
		e.physical_keycode=key
		e.keycode=key
		e.pressed=true
		g._unhandled_input(e)
		check(u.page=="play" and not g.prefs.binds.has(key),key)
	u.open("pause")
	u.do_action("timeout")
	check(g.contest.paused,"pause")
	u.do_action("timeout")
	u.screen.adjust_goal()
	check(g.contest.cfg.target==20,"goal")
	u.do_action("botgrade")
	u.do_action("restart_now")
	check(g.stage==1 and g.players.size()==2 and u.page=="play","restart")
	g.leave()
	g.contest.cfg.kind=1
	g.contest.cfg.start=4500
	g.skirmish(1,1)
	g.squad.quiet=true
	var p=g.me
	g.action(100+DB.BUNDLE)
	g.action(100+DB.BUNDLE)
	check(p.cash==3500 and p.armor==50 and p.helmet==25,"no duplicate bundle")
	g.action(40)
	g.action(40)
	check(p.cash==4500 and not p.armor and not p.helmet,"no duplicate refund")
	g.contest.cfg.infinite_cash=true
	g.action(100+DB.AX90)
	check(p.slot==DB.AX90 and p.cash==4500,"free override")
	g.contest.mode.tick(16.)
	g.aim_input(true)
	g.action(100+DB.HELMET)
	check(not p.helmet and p.aim,"late buy blocked")
	g.leave()
	g.start_host(true)
	p=g.me
	g.action(100+DB.S56)
	g.aim_input(true)
	u.selection=DB.BUNDLE
	u.open("shop")
	u.screen.purchase()
	await frames(10)
	u.open("play")
	check(p.armor==50 and p.helmet==25 and p.slot==DB.S56 and p.aim==1,"armor doesn't break scope")
	g.jump=true
	await frames(5)
	check(not p.aim and not u.lens.visible,"jump cancel")
	p.ammo[p.slot]-=2
	g.action(30)
	g.action(DB.P9)
	check(p.reload_left==0 and p.ammo[DB.S56]==DB.item(DB.S56).capacity-2,"switch interrupts reload")
	g.point(p.uid,"测试靶",DB.FOLD,"head",[100],-22)
	check(u.logbook[0][5]=="head" and u.logbook[0][4]==DB.FOLD and u.logbook[0][6]==[100],"feed tags")
	await frames(18)
	g.leave()
	g.queue_free()
	await frames(14)
	print("REVIEW ERRORS ",bad)
	quit(int(bad>0))
