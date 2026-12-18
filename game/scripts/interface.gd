extends Control

const UI=preload("res://ui/themes/palette.gd")
var after_action=preload("res://ui/hud/after_action.gd").new()
var combat=preload("res://ui/hud/combat.gd").new()
const PAGES={"setup":preload("res://ui/menus/match_options.gd"),"people":preload("res://ui/menus/match_options.gd"),"ballot":preload("res://ui/menus/match_options.gd"),"pause":preload("res://ui/menus/match_options.gd"),"settings":preload("res://ui/settings/options.gd"),"profile":preload("res://ui/results/profile.gd"),"score":preload("res://ui/results/score.gd"),"end":preload("res://ui/results/score.gd"),"inventory":preload("res://ui/inventory/armory.gd"),"shop":preload("res://ui/inventory/armory.gd"),"heroes":preload("res://ui/inventory/agents.gd"),"room":preload("res://ui/lobby/room.gd"),"loading":preload("res://ui/lobby/loading.gd"),"modes":preload("res://ui/menus/launch.gd"),"maps":preload("res://ui/menus/launch.gd"),"robots":preload("res://ui/menus/launch.gd"),"host":preload("res://ui/menus/launch.gd"),"askquit":preload("res://ui/menus/launch.gd"),"connecting":preload("res://ui/menus/launch.gd"),"join":preload("res://ui/lobby/browser.gd"),"home":preload("res://ui/menus/home.gd")}
var screen
var state=preload("res://ui/components/state.gd").new()
var trail=[]
func visit(where):
	game.sound.play("page")
	trail.append(page)
	open(where)
func previous():
	open(trail.pop_back() if trail else ("pause" if game.active else "home"))

const Pilot = preload("res://scripts/pilot.gd")
const INK := Color("10151c")
const PANEL := Color("202b38")
const LINE := Color("405265")
const MILK := Color("f2f5f8")
const MUTED := Color("a6bed1")
const GOLD := Color("ff942e")
const MINT := Color("43d19e")
var TEAM := [Color("e95454"),Color("429cf0")]
const SIDE := ["红队","蓝队"]
const LOGO := preload("res://mark.svg")
var overlay=preload("res://scripts/overlay.gd").new()
var lens := ColorRect.new()
const DB = preload("res://scripts/catalog.gd")
var bot_count=9
var grade=1
var map_pick := 0
var cards := {}
var setup=preload("res://scripts/systems/setup_panel.gd").new()
var desk=preload("res://scripts/systems/lobby_panel.gd").new()
var lobby_box=LineEdit.new()
var nick_box=LineEdit.new()
var ledger=false
var selection := 0
var icons := []
var game
var page := ""
var font:Font=UI.font(480)
var bold:Font=UI.font(735)
var display := SystemFont.new()
var buttons := {}
var pointer := Vector2.ZERO
var title_box := LineEdit.new()
var pass_box:=LineEdit.new()
var name_box:=LineEdit.new()
var offset_rooms=0
var address_box := LineEdit.new()
var message := ""
var ttl := 0.0
var glare := 0.0
var feedback=preload("res://scripts/combat/hit_feedback.gd").new()
var damage := 0.0
var last_hp := 100
var logbook := []
var over := ""

func _ready() -> void:
	overlay.setup()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens.size = Vector2(1280,720)
	lens.material = ShaderMaterial.new()
	lens.material.shader = preload("res://scripts/lens.gdshader")
	lens.show_behind_parent = true
	lens.hide()
	add_child(lens)
	custom_minimum_size=Vector2(1280,720)
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left=-640.
	offset_right=640.
	offset_top=-360.
	offset_bottom=360.
	for spec in DB.KIT: icons.append(load(spec.icon))
	state.load_config(game.cfg)
	TEAM=state.colors(state.accessible)
	display.font_names = PackedStringArray(["Bahnschrift","Arial"])
	display.font_weight = 800
	for field in [title_box,address_box,pass_box,name_box,lobby_box,nick_box]:
		add_child(field)
		field.context_menu_enabled = false
		field.add_theme_font_override("font",font)
		field.add_theme_font_size_override("font_size",21)
		field.add_theme_color_override("font_color",MILK)
		field.add_theme_color_override("font_placeholder_color",MUTED)
		field.add_theme_color_override("caret_color",GOLD)
		var style := StyleBoxFlat.new()
		style.bg_color = PANEL
		style.content_margin_left = 17
		style.content_margin_right = 17
		style.border_color = LINE
		style.border_width_bottom = 2
		field.add_theme_stylebox_override("normal",style)
		var focus := StyleBoxFlat.new()
		focus.draw_center = false
		focus.border_color = GOLD
		focus.border_width_bottom = 2
		field.add_theme_stylebox_override("focus",focus)
		field.size = Vector2(360,54)
		if field==lobby_box:field.text_submitted.connect(func(_t):do_action("dispatch"))
		elif field==nick_box:field.text_submitted.connect(func(_t):do_action("rename"))
		else:field.text_submitted.connect(_submit)
	lobby_box.position=Vector2(54,613)
	lobby_box.size=Vector2(302,44)
	lobby_box.placeholder_text="大厅聊天"
	lobby_box.max_length=80
	nick_box.position=Vector2(479,613)
	nick_box.size=Vector2(201,44)
	nick_box.max_length=10
	pass_box.secret=true
	pass_box.max_length=32
	pass_box.placeholder_text="房间密码（可留空）"
	name_box.max_length=18
	name_box.placeholder_text="房间名称"
	name_box.text="跃港行动"
	title_box.max_length = 10
	title_box.text = game.nickname
	title_box.placeholder_text = "留空自动分配昵称"
	address_box.text = game.cfg.get_value("prefs","ip","")
	address_box.placeholder_text = "例如 192.168.1.20"
	address_box.max_length = 15
	address_box.position = Vector2(80,347)

func reset() -> void:
	overlay.reset()
	glare=0
	logbook.clear()
	feedback.clear()
	damage = 0
	last_hp = 100
	ttl = 0

func open(name_: String) -> void:
	if game.me and name_!="play":
		game.me.cancel_aim()
		lens.hide()
	if name_=="pause": map_pick=game.map_id
	ledger=false
	game.prefs.assigning=0
	if is_instance_valid(screen):
		remove_child(screen)
		screen.queue_free()
		screen=null
	if name_=="room":ttl=0.
	page = name_
	self_modulate=Color.WHITE
	if page in ["room","play"] and game.active and not game.server:
		var ip=game.cfg.get_value("prefs","ip","")
		if ip and (not state.recent or state.recent[0]!=ip):
			state.recent.erase(ip)
			state.recent.push_front(ip)
			if state.recent.size()>12:state.recent.pop_back()
			state.save()
	if page in ["home","room","play","end"]:trail.clear()
	if page=="play" and game.active and game.room.phase=="play" and state.mode!=game.contest.cfg.kind:
		state.mode=game.contest.cfg.kind
		state.save()
	game.arena.preview.visible=false
	lobby_box.visible=page=="room"
	nick_box.visible=page=="room"
	if page=="room" and game.me:nick_box.text=game.me.nick
	if page!="chat":game.comms.box.hide()
	game.mouse_grace = .07
	over = ""
	buttons.clear()
	name_box.visible=page=="host"
	name_box.position=Vector2(671,222)
	pass_box.visible=page in ["host","join"]
	pass_box.position=Vector2(671,333) if page=="host" else Vector2(80,414)
	title_box.visible = page in ["host","join"]
	title_box.position = Vector2(80,251 if page=="host" else 236)
	address_box.visible = page=="join"
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if page=="play" else Input.MOUSE_MODE_VISIBLE
	if page=="join":
		address_box.grab_focus()
		address_box.select_all()
	elif page=="host":
		title_box.grab_focus()
	if PAGES.has(page):
		for edit in [lobby_box,nick_box,title_box,address_box,pass_box,name_box]:edit.hide()
		screen=PAGES[page].new()
		screen.setup(self)
	queue_redraw()

func notice(msg: String) -> void:
	if game and ("失败" in msg or "不足" in msg or "错误" in msg):game.sound.play("error")
	message = msg
	ttl = 3.0

func feed(attacker: String, victim: String, team: int, item=0) -> void:
	logbook.push_front([attacker,victim,team,4.2,item])
	if logbook.size()>4:
		logbook.pop_back()

func _submit(_line: String) -> void:
	if page=="join":
		do_action("enter")
	elif page=="host":
		do_action("create")

func escape() -> void:
	if screen and screen.on_back():return
	if trail and page not in ["setup","play","room","chat","wheel","shop","pause","connecting","end","loading"]:
		previous()
		return
	match page:
		"home","end","loading": return
		"room":game.leave()
		"play": open("pause")
		"pause","shop","chat","wheel": open("play")
		"people","ballot":open("pause")
		"setup":do_action("applyrules")
		"connecting": game.leave()
		_: open("home")

func do_action(id: String) -> void:
	if id!="quit":
		game.sound.play("ui")
	if id.begins_with("group"):
		for entry in DB.KIT:
			if entry.category==int(id.substr(5)):
				selection = entry.id
				break
	if id.begins_with("gear"): selection=int(id.substr(4))
	if id.begins_with("profile_"):game.contest.stats.page=int(id.substr(8))
	if id.begins_with("key_") or id.begins_with("tab_") or id=="restore":game.prefs.click(id)
	setup.click(self,id)
	desk.click(self,id)
	if id.begins_with("mute_"):game.comms.mute(int(id.substr(5)))
	if id.begins_with("say_"):
		game.comms.send(game.comms.QUICK[int(id.substr(4))],true,true)
		open("play")
	if id.begins_with("ip_"):
		address_box.text=id.substr(3)
		if game.room.rooms.get(address_box.text,{}).get("locked",false):pass_box.grab_focus()
	if id.begins_with("vote_"):game.room.event("vote",int(id.substr(5)))
	if id.begins_with("kick_"):game.room.kick(int(id.substr(5)))
	match id:
		"profile_page":visit("profile")
		"settings","options":visit("settings")
		"start_page":visit("modes")
		"inventory","heroes","askquit":visit(id)
		"people":open("people")
		"gallery": get_tree().change_scene_to_file("res://hd_showroom.tscn")
		"map": game.map_id=(game.map_id+1)%5
		"level": map_pick=(map_pick+1)%5
		"change":
			if game.room.enabled:game.room.begin(map_pick)
			else:game.switch_level(map_pick)
		"more_rooms":offset_rooms+=5
		"prev_rooms":offset_rooms=maxi(0,offset_rooms-5)
		"red","blue":game.room.event("side",int(id=="blue"))
		"ready":game.room.event("ready")
		"start":game.room.begin()
		"waiting":game.room.wait_room()
		"botgrade":
			game.squad.level=(game.squad.level+1)%4
			game.room.publish()
		"bot+","bot-":
			game.squad.resize(game.squad.brains.size()+(1 if id=="bot+" else -1))
			game.room.publish()
		"host","join":
			game.local_ip = game.addresses()
			visit(id)
		"recommend","repeat","preset","undo","savekit":game.contest.bank.quick(id)
		"ledger":ledger=not ledger
		"buy": game.action(100+selection)
		"mode": game.economy=not game.economy
		"timer": game.buy_seconds={20:40,40:60,60:120,120:20}[game.buy_seconds]
		"bonus": game.reward={200:400,400:800,800:200}[game.reward]
		"back": escape()
		"create","enter":
			game.nickname = title_box.text.strip_edges()
			game.save_options()
			if id=="create":
				game.room.host(name_box.text,pass_box.text)
				if game.active:
					game.squad.level=grade
					game.squad.resize(setup.bots)
					game.room.publish()
			else:
				game.room.password=pass_box.text
				game.join_room(address_box.text)
		"robots":visit("robots")
		"fewer":bot_count=maxi(1,bot_count-1)
		"more":bot_count=mini(game.contest.cfg.cap-1,bot_count+1)
		"grade":grade=(grade+1)%4
		"begin_bots":game.skirmish(bot_count,grade)
		"solo":
			game.contest.cfg.kind=0
			game.economy=false
			game.start_host(true)
		"leave": game.leave()
		"resume": open("play")
		"again":
			if game.room.enabled:game.room.begin(game.map_id)
			else:game.rematch()
		"save":
			game.save_options()
			open("pause" if game.active else "home")
		"sens-","sens+":
			game.sensitivity = clampf(game.sensitivity+(-0.1 if id=="sens-" else 0.1),0.3,2.5)
		"vol-","vol+":
			game.volume = clampf(game.volume+(-0.05 if id=="vol-" else 0.05),0,1)
			game.sound.volume = game.volume
		"full":
			var window := DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if window else DisplayServer.WINDOW_MODE_FULLSCREEN)
		"quit": get_tree().quit()

func _input(event: InputEvent) -> void:
	if after_action.handle(self,event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and not event.echo and game.active and page in ["play","score"] and game.prefs.translate(event.physical_keycode)==KEY_TAB:
		if event.pressed and page=="play":open("score")
		elif not event.pressed and page=="score":open("play")
		get_viewport().set_input_as_handled()
		return
	if page=="room" and event is InputEventKey and event.keycode==KEY_ESCAPE and event.pressed:
		if lobby_box.has_focus() or nick_box.has_focus():
			lobby_box.release_focus()
			nick_box.release_focus()
			get_viewport().set_input_as_handled()
			return
	if page=="chat":
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			open("play")
			get_viewport().set_input_as_handled()
		return
	if page=="settings" and game.prefs.assigning and event is InputEventKey and event.pressed:
		screen.bind_key(event.physical_keycode)
		get_viewport().set_input_as_handled()
		return
	if page=="play" or screen:
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		pointer = get_local_mouse_position()
		over = ""
		for key in buttons:
			if buttons[key].has_point(pointer):
				over = key
				break
		if over!="" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			var twice=event.double_click and over.begins_with("ip_")
			do_action(over)
			if twice and (pass_box.text or not game.room.rooms.get(address_box.text,{}).get("locked")):do_action("enter")

func _process(dt: float) -> void:
	overlay.update(game,dt)
	combat.step(self,dt)
	glare = maxf(0,glare-dt)
	feedback.tick(self,dt)
	after_action.tick(self)
	damage = maxf(0,damage-dt)
	ttl -= dt
	if game.me:
		if last_hp>game.me.hp:
			damage = 0.35*state.hurt*.01
		last_hp = game.me.hp
	for entry in logbook:
		entry[3] -= dt
	if logbook and logbook.back()[3]<=0:
		logbook.pop_back()
	queue_redraw()

func rect(x: float,y: float,w: float,h: float,c: Color) -> void:
	if x==0 and y==0 and w==1280 and h==720:
		var size_=get_viewport_rect().size
		draw_rect(Rect2((Vector2(1280,720)-size_)*.5,size_),c)
	else:
		draw_rect(Rect2(x,y,w,h),c)

func poly(points: Array,c: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points),c)

func label(x: float,y: float,s: String,sz: int,c:=MILK,f: Font=null,center:=false,limit:=-1.0) -> void:
	if not f:
		f = font
	var w := f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	if limit>0 and w>limit:
		sz = maxi(11,int(sz*limit/w))
		w = f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	draw_string(f,Vector2(roundf(x-w*0.5 if center else x),y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func stripe(x: float,y: float,w: float,h: float,c: Color) -> void:
	var skew := h*0.34
	poly([Vector2(x+skew,y),Vector2(x+w+skew,y),Vector2(x+w,y+h),Vector2(x,y+h)],c)

func button(id: String,txt: String,x: float,y: float,w: float,h: float,primary:=false,icon:="") -> void:
	var focus := over==id
	var fill := (Color("ffdf78") if focus else GOLD) if primary else (Color("254769") if focus else PANEL)
	var color := INK if primary else MILK
	buttons[id] = Rect2(x,y,w,h)
	var cut := minf(h*0.22,12)
	poly([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h-cut),Vector2(x+w-cut,y+h),Vector2(x,y+h)], fill)
	if icon=="":
		label(x+w/2,y+h/2+7,txt,19,color,bold,true,w-14)
		return
	var pt := Vector2(x+34,y+h/2)
	match icon:
		"plus":
			draw_circle(pt,11,color,false,2.4,true)
			draw_line(pt-Vector2(6,0),pt+Vector2(6,0),color,2.4)
			draw_line(pt-Vector2(0,6),pt+Vector2(0,6),color,2.4)
		"link":
			for i in [-1,1]:
				draw_circle(pt+Vector2(6,-4)*i,7,color,false,2.4,true)
			draw_line(pt-Vector2(5,-3),pt+Vector2(5,-3),color,2.4)
		"aim":
			draw_circle(pt,9,color,false,2.2,true)
			draw_circle(pt,2.6,color)
			for d in [Vector2.UP,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]:
				draw_line(pt+7*d,pt+14*d,color,2.2)
	label(x+65,pt.y+8,txt,22,color,bold)
	var end := Vector2(x+w-34+(4 if focus else 0),pt.y)
	draw_polyline(PackedVector2Array([end-Vector2(6,7),end,end-Vector2(6,-7)]),color,2.3,true)

func _draw() -> void:
	if screen:return
	var pad=(get_viewport_rect().size-Vector2(1280,720))*.5
	lens.visible = page=="play" and game.me and game.me.hp>0 and game.me.magnification>1.25
	if lens.visible:
		lens.position=-pad
		lens.size=get_viewport_rect().size
		lens.material.set_shader_parameter("screen",lens.size)
		lens.material.set_shader_parameter("opacity",clampf((game.me.magnification-1.25)*3,0,1))
	buttons.clear()
	match page:
		"play","chat","wheel":
			hud()
			game.comms.draw(self)
			if game.contest.paused:
				rect(435,276,410,77,Color(INK,.95))
				label(640,326,"房主已暂停比赛",27,GOLD,bold,true)
			if game.room.poll:label(640,524,"投票进行中    /    Esc 查看",17,GOLD,bold,true)
			if page=="play" and game.prefs.held(KEY_M):overlay.radar(self,true)
	if ttl>0 and not (page=="play" and (game.prefs.held(KEY_M) or game.prefs.held(KEY_TAB))) and page in ["host","join","home","play","shop","room"]:
		var y := (181 if game.contest.cfg.kind else 106) if page=="play" else (137 if page=="shop" else 663)
		var width := bold.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+54
		rect(640-width/2,y-25,width,39,Color(INK,0.92))
		rect(640-width/2,y-25,4,39,GOLD)
		label(640,y+1,message,17,MILK,bold,true)

func scope(p: Pilot) -> void:
	var mid := Vector2(640,360)
	var z := p.zoom()
	var tint := Color("ff6444") if game.options.reticle!=1 else MINT
	if z>1:
		var ink := Color("091320")
		for v in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			draw_line(mid+v*5,mid+v*257,ink,1.6,true)
			if game.options.reticle==0:
				for k in range(1,11):
					var a: Vector2 = mid+v*k*21
					var t: Vector2 = v.orthogonal()*(8 if k%2==0 else 4)
					draw_line(a-t,a+t,ink,1.4,true)
			draw_line(mid+v*218,mid+v*258,ink,5)
		draw_arc(mid,260,0,TAU,160,Color("639aa9"),1.5,true)
		for i in 72:
			var v := Vector2.RIGHT.rotated(i*TAU/72)
			draw_line(mid+v*266,mid+v*(276 if i%9==0 else 270),Color("547487"),1)
	if game.options.reticle==1:
		draw_arc(mid,16,0,TAU,48,tint,2,true)
	draw_circle(mid,4,Color(INK,.72))
	draw_circle(mid,2.5,tint)
	rect(704,508,99,32,Color(INK,.88))
	label(753,531,"红点" if z==1 else str(z)+"×",18,MILK,bold,true)

func hud() -> void:
	var p: Pilot = game.me
	var mid := Vector2(640,360)
	if damage>0:
		for i in 7:
			draw_rect(Rect2(5*i,5*i,1280-10*i,720-10*i),Color(TEAM[0],damage*(1.2-0.16*i)),false,6)
	combat.draw(self)
	if p.hp>0:
		if p.aim:
			scope(p)
		else:
			game.prefs.cross(self,mid,p.recoil*6+p.speed*.6)
		feedback.draw(self)
		game.training.draw(self)
		if p.reload_left>0:
			label(640,423,"换弹中",17,MILK,bold,true)
			rect(578,435,124,5,INK)
			rect(578,435,124*(1-p.reload_left/p.spec.load_time),5,GOLD)
		elif p.ammo[p.slot]==0:
			label(640,420,"按 R 换弹" if p.slot<15 else "已用完   /   B 补给",18,GOLD,bold,true)
		elif p.slot<15 and p.ammo[p.slot]<=ceil(p.spec.capacity*.2):
			label(640,423,"弹药不足",16,GOLD,bold,true)
		if p.protection>0:
			label(640,503,"复活保护",19,MINT,bold,true)
	elif after_action.shown(self):
		after_action.draw(self)
	elif game.contest.cfg.kind==1 or game.contest.observers.has(p.uid) or feedback.spectating:
		game.contest.watch.draw(self)
	else:
		rect(0,300,1280,120,Color(INK,0.86))
		label(640,351,"已被击败",31,MILK,bold,true)
		rect(525,403,230,5,LINE)
		rect(525,403,230*(1.-p.respawn/3.),5,GOLD)
		label(640,391,"%d 秒后复活"%ceili(p.respawn),22,GOLD,bold,true)
	if glare>0:
		var tint := Color("6c849d") if game.options.dim else Color("fff6df")
		rect(0,0,1280,720,Color(tint,minf(.96,glare*1.4)))
