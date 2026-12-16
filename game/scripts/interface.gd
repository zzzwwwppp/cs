extends Control

const Pilot = preload("res://scripts/pilot.gd")
const INK := Color("0c1d31")
const PANEL := Color("132b43")
const LINE := Color("34516a")
const MILK := Color("f5fbff")
const MUTED := Color("a6bed1")
const GOLD := Color("ffca32")
const MINT := Color("6af3d2")
const TEAM := [Color("fa5256"),Color("3185f9")]
const SIDE := ["红队","蓝队"]
const LOGO := preload("res://mark.svg")
var overlay=preload("res://scripts/overlay.gd").new()
var lens := ColorRect.new()
const DB = preload("res://scripts/catalog.gd")
var bot_count=9
var grade=1
var map_pick := 0
var cards := {}
var selection := 0
var icons := []
var game
var page := ""
var font := SystemFont.new()
var bold := SystemFont.new()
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
var hit := 0.0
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
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC"])
	bold.font_names = font.font_names
	bold.font_weight = 700
	display.font_names = PackedStringArray(["Bahnschrift","Arial"])
	display.font_weight = 800
	for field in [title_box,address_box,pass_box,name_box]:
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
		field.text_submitted.connect(_submit)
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
	hit = 0
	damage = 0
	last_hp = 100
	ttl = 0

func open(name_: String) -> void:
	if game.me and name_!="play":
		game.me.cancel_aim()
		lens.hide()
	if name_=="pause": map_pick=game.map_id
	game.prefs.assigning=0
	page = name_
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
	queue_redraw()

func notice(msg: String) -> void:
	message = msg
	ttl = 3.0

func feed(attacker: String, victim: String, team: int) -> void:
	logbook.push_front([attacker,victim,team,4.2])
	if logbook.size()>4:
		logbook.pop_back()

func _submit(_line: String) -> void:
	if page=="join":
		do_action("enter")
	elif page=="host":
		do_action("create")

func escape() -> void:
	match page:
		"home","end","loading": return
		"room":game.leave()
		"play": open("pause")
		"pause","shop","chat","wheel": open("play")
		"people":open("pause")
		"settings": do_action("save")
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
	game.prefs.click(id)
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
			open(id)
		"settings": open("settings")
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
			else:
				game.room.password=pass_box.text
				game.join_room(address_box.text)
		"robots":open("robots")
		"fewer":bot_count=maxi(1,bot_count-1)
		"more":bot_count=mini(9,bot_count+1)
		"grade":grade=(grade+1)%4
		"begin_bots":game.skirmish(bot_count,grade)
		"solo":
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
	if page=="chat":
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			open("play")
			get_viewport().set_input_as_handled()
		return
	if page=="settings" and game.prefs.assigning and event is InputEventKey and event.pressed:
		game.prefs.capture(event.physical_keycode)
		get_viewport().set_input_as_handled()
		return
	if page=="play":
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
	glare = maxf(0,glare-dt)
	hit = maxf(0,hit-dt)
	damage = maxf(0,damage-dt)
	ttl -= dt
	if game.me:
		if last_hp>game.me.hp:
			damage = 0.35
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
	var pad=(get_viewport_rect().size-Vector2(1280,720))*.5
	if page in ["home","host","join","connecting"]:
		rect(-pad.x,-pad.y,pad.x,720+pad.y*2,Color(INK,.98))
		rect(0,-pad.y,594,pad.y,Color(INK,.98))
		rect(0,720,477,pad.y,Color(INK,.98))
	lens.visible = page=="play" and game.me and game.me.hp>0 and game.me.magnification>1.25
	if lens.visible:
		lens.position=-pad
		lens.size=get_viewport_rect().size
		lens.material.set_shader_parameter("screen",lens.size)
		lens.material.set_shader_parameter("opacity",clampf((game.me.magnification-1.25)*3,0,1))
	buttons.clear()
	match page:
		"home","host","join","connecting": lobby()
		"robots":
			modal("人机对战")
			label(385,242,"机器人数量",22,MILK,bold)
			button("fewer","−",633,205,55,50)
			button("more","+",838,205,55,50)
			label(762,239,str(bot_count),24,GOLD,bold,true)
			label(385,306,"难度",22,MILK,bold)
			button("grade",game.squad.LEVELS[grade]+"    ›",633,270,260,49)
			label(385,374,"地图",22,MILK,bold)
			button("map",game.arena.TITLES[game.map_id]+"   ›",633,339,260,49)
			label(385,435,"自动分队    /    率先获得 30 分    /    3 秒复活",18,MUTED)
			button("back","返回",385,470,150,56)
			button("begin_bots","开始对战",551,470,342,56,true)
		"room":room_page()
		"loading":loading_page()
		"people":people()
		"play","chat","wheel":
			hud()
			game.comms.draw(self)
			if page=="play" and game.prefs.held(KEY_M):overlay.radar(self,true)
			if page=="play" and game.prefs.held(KEY_TAB):board()
		"shop": shop()
		"settings": settings()
		"pause": paused()
		"end": result()
	if ttl>0 and not (page=="play" and (game.prefs.held(KEY_M) or game.prefs.held(KEY_TAB))) and page in ["host","join","home","play","shop","room"]:
		var y := 106 if page=="play" else 663
		var width := bold.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+54
		rect(640-width/2,y-25,width,39,Color(INK,0.92))
		rect(640-width/2,y-25,4,39,GOLD)
		label(640,y+1,message,17,MILK,bold,true)

func lobby() -> void:
	poly([Vector2.ZERO,Vector2(594,0),Vector2(477,720),Vector2(0,720)],Color(INK,0.98))
	poly([Vector2(594,0),Vector2(601,0),Vector2(484,720),Vector2(477,720)],GOLD)
	poly([Vector2(610,0),Vector2(612,0),Vector2(495,720),Vector2(493,720)],Color(MILK,0.59))
	for i in 11:
		stripe(80+i*14,659,8,11,LINE)
	label(368,670,"v 2.3",16,MUTED,display)
	if page=="home" or page=="host":
		map_card(game.map_id,956,530,"map")
	if page=="home":
		draw_texture_rect(LOGO, Rect2(71,62,64,64),false)
		label(147,105,"P O R T    S H I F T",24,GOLD,display)
		label(74,206,"跃港行动",83,MILK,bold,false,390)
		rect(80,246,24,4,GOLD)
		label(119,254,"局域网联机     /     2 – 10 人     /     30 分制",17,MUTED,bold)
		button("host","创建房间",80,311,360,65,true,"plus")
		button("join","加入房间",80,388,360,65,false,"link")
		button("solo","单人练习",80,465,174,65)
		button("robots","人机对战",266,465,174,65)
		button("settings","设置",80,551,174,48)
		button("quit","退出游戏",266,551,174,48)
		button("gallery","3D 模型展厅",80,610,360,36)
	else:
		var heading := "创建房间" if page=="host" else ("加入房间" if page=="join" else "正在连接")
		label(80,108,"跃港行动    /    局域网",18,GOLD,bold)
		label(78,173,heading,49,MILK,bold)
		if page=="connecting":
			label(80,270,"等待房主响应 …",22,MILK,bold)
			button("back","取消连接",80,380,360,55)
			return
		label(80,234 if page=="host" else 221,"玩家昵称",18,MUTED,bold)
		if page=="host":
			rect(625,125,458,331,Color(INK,.96))
			label(671,199,"房间名称",19,MUTED,bold)
			label(671,312,"访问密码",19,MUTED,bold)
			label(671,422,"进入大厅后可添加机器人与投票选图",16,MINT)
			label(80,359,"本机局域网 IP",18,MUTED,bold)
			label(80,403,game.local_ip,27,MINT,display,false,383)
			button("mode","经济模式" if game.economy else "免费竞赛",80,421,128,48,true)
			if game.economy:
				button("timer",str(game.buy_seconds)+" 秒",214,421,108,48)
				button("bonus","+"+str(game.reward),328,421,112,48)
				label(218,486,"购买时限          击败奖励",13,MUTED)
			else: label(224,452,"点击左侧切换模式",16,MUTED)
			button("create","开启房间",80,489,360,60,true,"plus")
		else:
			discover_page()
			label(80,330,"房主的局域网 IP",18,MUTED,bold)
			button("enter","连接房间",80,489,360,60,true,"link")
		button("back","返回主菜单",80,561,360,49)

func modal(title: String) -> void:
	rect(0,0,1280,720,Color(INK,0.69))
	rect(365,92,550,536,Color(INK,0.99))
	rect(365,92,9,61,GOLD)
	label(408,148,title,32,MILK,bold)
	rect(408,174,464,1,LINE)

func settings() -> void:
	game.prefs.draw(self)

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

func people():
	rect(0,0,1280,720,Color(INK,.9))
	label(342,110,"玩家管理",32,MILK,bold)
	var y=142
	for p in game.players.values():
		if p.mine or p.uid<0:continue
		rect(338,y,606,45,PANEL)
		label(362,y+30,p.nick,18,TEAM[p.team].lightened(.4),bold)
		button("mute_"+str(p.uid),"取消静音" if p.uid in game.comms.muted else "静音",650,y+2,134,41)
		if game.server:button("kick_"+str(p.uid),"移出",797,y+2,134,41)
		y+=51
	if y==142:label(360,232,"当前没有其他真人玩家",20,MUTED)
	button("back","返回",659,621,279,49,true)

func paused() -> void:
	modal("对局菜单")
	if not game.solo:button("people","玩家管理",716,111,152,45)
	if game.server:
		map_card(map_pick,938,209,"level")
		button("change","切图并重开",938,380,292,52,true)
		label(1084,470,"更换地图会重置本局比分",15,MILK,bold,true)
	if game.server and (not game.solo or game.squad.offline):
		bot_options(938,493)
		if game.room.enabled:button("waiting","返回大厅",938,554,292,48)
	var room: String = "人机对战" if game.squad.offline else "单人练习" if game.solo else ("房主 IP   "+game.local_ip if game.server else "已连接局域网房间")
	label(408,214,room,20,MINT,bold,false,464)
	label(408,260,"WASD 移动      空格 跳跃      Shift 加速      Ctrl 下蹲",17,MILK,font,false,465)
	label(408,296,"左键 射击        R 换弹        1 – 5 / 滚轮 切换装备",17,MILK)
	label(408,332,"B 购买   G 丢弃   E 拾取   Q 上次   F 检视   Tab 计分",17,MUTED)
	button("resume","继续对局",408,376,464,59,true)
	button("settings","设置",408,451,464,55)
	button("leave","关闭房间" if game.server and not game.solo else "返回主菜单",408,522,464,55)

func result() -> void:
	var win: int = game.victor
	modal("练习完成" if game.solo and not game.squad.offline else SIDE[win]+"获胜")
	overlay.draw_podium(self)
	label(640,274,"%02d   /   %02d"%game.score,68,GOLD,display,true)
	label(640,373,overlay.mvp,20,MINT,bold,true,436)
	label(640,331,"个人击败   %d         阵亡   %d"%[game.me.kills,game.me.deaths],21,MILK,bold,true)
	if game.server:
		button("again","再来一局",408,401,464,59,true)
	else:
		label(640,442,"等待房主开启下一局",21,MUTED,bold,true)
	button("leave","返回主菜单",408,479,464,55)
	if game.room.enabled:
		if game.server:button("waiting","返回大厅",408,547,464,50)
		else:label(640,579,"本局结束后自动返回大厅",16,MUTED,bold,true)

func hud() -> void:
	var p: Pilot = game.me
	var mid := Vector2(640,360)
	if damage>0:
		for i in 7:
			draw_rect(Rect2(5*i,5*i,1280-10*i,720-10*i),Color(TEAM[0],damage*(1.2-0.16*i)),false,6)
	rect(478,20,324,60,Color(INK,0.92))
	for i in 2:
		var x := 478+i*213
		rect(x,20,111,60,TEAM[i])
		label(x+54,63,"%02d"%game.score[i],39,MILK,display,true)
		if p.team==i:
			rect(x,82,111,4,GOLD)
	overlay.feedback(self)
	for i in logbook.size():
		var row: Array = logbook[i]
		rect(939,25+39*i,317,34,Color(INK,.87))
		label(950,48+i*39,row[0],16,TEAM[row[2]].lightened(0.26),bold,false,120)
		label(1098,48+i*39,"击败",15,MUTED,bold,true)
		label(1130,48+i*39,row[1],16,MILK,bold,false,120)
	if p.hp>0:
		if p.aim:
			scope(p)
			if hit>0: draw_circle(mid,10,GOLD,false,2.3)
		else:
			game.prefs.cross(self,mid,p.recoil*6+p.speed*.6)
			if hit>0:
				for v in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
					var d:Vector2=v.rotated(PI/4)
					draw_line(mid+d*(8+hit*25),mid+d*(16+hit*25),GOLD,3,true)
		if p.reload_left>0:
			label(640,423,"换弹中",17,MILK,bold,true)
			rect(578,435,124,5,INK)
			rect(578,435,124*(1-p.reload_left/p.spec.load_time),5,GOLD)
		elif p.ammo[p.slot]==0:
			label(640,420,"按 R 换弹" if p.slot<15 else "已用完   /   B 补给",18,GOLD,bold,true)
		if p.protection>0:
			label(640,503,"复活保护",19,MINT,bold,true)
		rect(34,609,259,78,Color(INK,0.91))
		rect(34,609,6,78,TEAM[p.team])
		rect(61,642,27,8,MINT)
		rect(70,633,9,27,MINT)
		label(103,659,str(p.hp),41,MILK,display)
		label(182,652,"生命值",16,MUTED,bold)
		rect(60,669,208,6,LINE)
		rect(60,669,2.08*p.hp,6,TEAM[0] if p.hp<31 else MINT)
		rect(34,570,259,34,Color(INK,.86))
		label(51,593,"护甲  %d     头盔  %d"%[p.armor,p.helmet],16,MUTED,bold)
		rect(915,609,331,78,Color(INK,0.92))
		for i in 5:
			var on := i==p.spec.pocket
			var gear: int = p.pack[i]
			rect(916+67*i,570,62,34,GOLD if on else INK)
			label(922+67*i,592,str(i+1),16,INK if on else MILK,display)
			if gear>=0: draw_texture_rect(icons[gear],Rect2(936+67*i,575,40,23),false)
		label(934,646,p.spec.title,22,MILK,bold,false,138)
		label(935,671,p.spec.sight_text() if p.slot<15 else "左键使用",15,MUTED,bold)
		label(1103,661,"%02d"%p.ammo[p.slot] if p.slot!=22 else "∞",39,GOLD,bold)
		label(1163,658,"/ %02d"%p.spec.capacity if p.slot!=22 else "",24,MUTED,display)
		if not p.aim:
			rect(34,530,259,34,Color(INK,.8))
			label(51,553,"B    装备补给    /    "+("₵ %d"%p.cash if game.economy else "免费"),16,GOLD,bold)
			var key: int=game.field.nearest(p)
			if key>=0:
				rect(506,451,268,44,INK)
				label(640,480,"E    拾取   "+DB.item(game.field.entries[key].id).title,19,GOLD,bold,true)
	else:
		rect(0,300,1280,120,Color(INK,0.86))
		label(640,351,"已被击败",31,MILK,bold,true)
		rect(525,403,230,5,LINE)
		rect(525,403,230*(1.-p.respawn/3.),5,GOLD)
		label(640,391,"%d 秒后复活"%ceili(p.respawn),22,GOLD,bold,true)
	if glare>0:
		var tint := Color("6c849d") if game.options.dim else Color("fff6df")
		rect(0,0,1280,720,Color(tint,minf(.96,glare*1.4)))


func board() -> void:
	rect(210,115,860,488,Color(INK,0.96))
	label(247,164,"对局计分板    /    %d 人在线"%game.players.size(),24,MILK,bold)
	var mode="练习" if game.solo and not game.squad.offline else "人机" if game.solo else "局域网"
	var record=overlay.saved
	label(247,556,mode+"累计    %d 胜 / %d 局       击败 %d    阵亡 %d"%[record.get_value(mode,"胜场",0),record.get_value(mode,"局数",0),record.get_value(mode,"击败",0),record.get_value(mode,"阵亡",0)],17,MUTED)
	label(247,582,"Y 全体    U 队伍    C 快捷标记    M 地图    Esc 玩家管理",15,MINT)
	for team in 2:
		var x := 244+team*411
		rect(x,187,379,44,TEAM[team])
		label(x+16,216,SIDE[team],19,MILK,bold)
		label(x+160,216,"生命",16,MILK,bold)
		label(x+233,216,"击败       阵亡",17,MILK,bold)
		var y := 271
		for p in game.players.values():
			if p.team!=team:
				continue
			label(x+16,y,("[BOT] " if p.uid<0 else "")+p.nick+("  ·  我" if p.mine else ""),18,GOLD if p.mine else MILK,bold,false,141)
			label(x+251,y,str(p.kills),20,MILK,display,true)
			label(x+326,y,str(p.deaths),20,MUTED,display,true)
			rect(x,y+13,379,1,LINE)
			label(x+178,y,str(p.hp) if p.hp>0 else "×",14,MINT if p.hp>0 else MUTED,bold,true)
			y+=46

func shop() -> void:
	var p: Pilot = game.me
	var spec := DB.item(selection)
	rect(0,0,1280,720,Color(INK,.75))
	rect(46,44,1188,632,INK)
	rect(46,44,9,70,GOLD)
	label(79,95,"装备补给",33,MILK,bold)
	label(267,91,"经济模式    /    剩余 %d 秒"%ceili(game.buy_left) if game.economy else "团队死亡竞赛    /    免费选择",18,MUTED,bold)
	label(843,91,"余额   ₵ %d"%p.cash if game.economy else "复活保留选择",20,MINT,bold)
	button("resume","返回  B",1080,62,120,45)
	rect(80,125,1120,1,LINE)
	for category in 7:
		button("group"+str(category),DB.GROUPS[category],80,149+61*category,169,52,category==spec.category)
	var row:=0
	for entry in DB.KIT:
		if entry.category!=spec.category: continue
		var id: int=entry.id
		var key := "gear"+str(id)
		var y := 149+85*row
		var picked := selection==id
		buttons[key]=Rect2(270,y,394,77)
		rect(270,y,394,77,LINE if picked or over==key else PANEL)
		if picked: rect(270,y,4,77,GOLD)
		draw_texture_rect(icons[id],Rect2(285,y+4,128,68),false)
		label(429,y+33,entry.title,20,MILK,bold)
		label(429,y+60,entry.sight_text(),15,MUTED,bold)
		label(601,y+45,"持有" if id in p.pack else ("₵ %d"%entry.price if game.economy else "免费"),17,MINT if id in p.pack else GOLD,bold,true)
		row+=1
	rect(684,149,516,419,PANEL)
	for i in 7: stripe(704+11*i,168,6,12,LINE)
	label(708,222,spec.title,31,MILK,bold)
	label(1098,207,spec.sight_text(),20,GOLD,bold,true)
	draw_texture_rect(icons[selection],Rect2(760,212,360,192),false)
	var stats := [["强度",spec.power,100],["容量",spec.capacity,80],["频率",roundi(1/spec.interval),15]]
	if selection>=15:
		stats=[["强度",spec.power,100],["数量",spec.capacity,2],["持续",spec.duration,9]]
	for i in 3:
		var stat: Array=stats[i]
		label(712,434+i*30,stat[0],16,MUTED,bold)
		rect(775,421+i*30,313,10,LINE)
		rect(775,421+i*30,313*float(stat[1])/stat[2],10,MINT)
		label(1131,434+i*30,str(stat[1]),17,MILK,display,true)
	button("buy","购买并装备    ₵ %d"%spec.price if game.economy else "免费装备",706,508,470,46,true)
	rect(80,587,1120,1,LINE)
	for i in 5:
		var id: int=p.pack[i]
		label(89+i*222,636,str(i+1)+"    "+(DB.item(id).title if id>=0 else "空栏位"),18,GOLD if p.slot==id else MUTED,bold)
func map_card(id: int,x: float,y: float,key: String) -> void:
	var path := "res://cards/%d.jpg"%id
	if not cards.has(id) and ResourceLoader.exists(path): cards[id]=load(path)
	rect(x,y,292,160,INK)
	if cards.has(id): draw_texture_rect(cards[id],Rect2(x,y,292,111),false)
	rect(x,y,5,160,GOLD)
	label(x+18,y+143,game.arena.TITLES[id],19,MILK,bold)
	label(x+235,y+142,"切换  ›",15,GOLD,bold,true)
	buttons[key]=Rect2(x,y,292,160)
	if over==key: draw_rect(buttons[key],GOLD,false,2)

func bot_options(x,y):
	button("bot-","−",x,y,43,43)
	button("botgrade","BOT   %d   ·   %s  ›"%[game.squad.brains.size(),game.squad.LEVELS[game.squad.level]],x+49,y,194,43)
	button("bot+","+",x+249,y,43,43)

func discover_page():
	var rooms=game.room.rooms.values()
	rect(531,82,707,534,Color(INK,.96))
	label(562,134,"局域网房间",28,MILK,bold)
	label(1010,133,"自动刷新    /    双击加入",16,MINT,font,false,250)
	label(560,178,"房间  /  房主                          地图与模式             人数        延迟          状态",16,MUTED,bold)
	if offset_rooms>=rooms.size():offset_rooms=0
	if rooms.is_empty():
		label(888,320,"正在搜索局域网 …",24,MILK,bold,true)
		label(888,365,"也可以直接输入房主 IP",17,MUTED,font,true)
	for i in mini(5,rooms.size()-offset_rooms):
		var r=rooms[i+offset_rooms]
		var y=194+i*69
		var key="ip_"+r.ip
		buttons[key]=Rect2(554,y,660,64)
		rect(554,y,660,64,LINE if key==over else PANEL)
		if address_box.text==r.ip:rect(554,y,4,64,GOLD)
		label(570,y+25,r.name,18,MILK,bold,false,208)
		label(570,y+50,r.owner,15,MUTED,font,false,208)
		label(792,y+25,game.arena.TITLES[r.map],17,MILK)
		label(792,y+50,"经济模式" if r.paid else "免费竞赛",15,MUTED)
		label(941,y+38,str(r.total)+"/10",17,MILK)
		label(1014,y+38,str(r.ping)+" ms",15,MINT)
		label(1115,y+25,"有密码" if r.locked else "公开",15,GOLD)
		label(1115,y+50,"大厅" if r.state=="room" else "对局中",15,MUTED)
	if offset_rooms:button("prev_rooms","上页",560,552,105,43)
	if rooms.size()>5+offset_rooms:button("more_rooms","下页",1090,552,105,43)

func room_page():
	var room=game.room
	rect(0,0,1280,720,Color(INK,.87))
	rect(70,54,9,44,GOLD)
	label(100,90,room.title,34,MILK,bold,false,427)
	label(550,88,("经济模式" if game.economy else "团队竞赛")+"   ·   %d / 10"%game.players.size(),20,MINT,bold)
	if game.server:label(815,88,game.local_ip,17,MUTED,display,false,390)
	var counts=[0,0]
	for side in 2:
		var x=70+381*side
		rect(x,132,361,372,Color(INK,.93))
		rect(x,132,361,4,TEAM[side])
		label(x+18,171,SIDE[side],24,MILK,bold)
		button("red" if side==0 else "blue","已加入" if game.me.team==side else "加入",x+248,144,90,37,game.me.team==side)
	for p in game.players.values():
		var x=70+381*p.team
		var y=193+61*counts[p.team]
		counts[p.team]+=1
		rect(x+11,y,338,54,PANEL)
		label(x+25,y+35,("◆ " if p.mine else "")+p.nick,19,GOLD if p.mine else MILK,bold,false,166)
		var note="BOT" if p.uid<0 else ("房主" if p.uid==1 else ("已准备" if room.ready_list.get(p.uid,false) else "未准备"))
		label(x+205,y+34,note,16,MINT if note!="未准备" else MUTED)
		if game.server and p.uid>1:button("kick_"+str(p.uid),"移除",x+278,y+9,64,36)
	rect(832,132,375,372,INK)
	label(854,174,"地图投票",24,MILK,bold)
	label(1045,173,"平票优先当前图",15,MUTED)
	for i in 5:
		var y=193+i*61
		var own=room.votes.get(game.me.uid)==i
		button("vote_"+str(i),("●  " if game.map_id==i else "")+game.arena.TITLES[i],852,y,249,53,own)
		label(1147,y+34,str(room.votes.values().count(i))+" 票",17,GOLD,bold,true)
	if game.server:bot_options(70,532)
	label(420,562,"开局自动平衡队伍    /    真人优先入场",17,MUTED)
	button("leave","关闭房间" if game.server else "离开大厅",70,612,247,57)
	if game.server:button("start","开始对局",832,593,375,70,true)
	else:button("ready","取消准备" if room.ready_list.get(game.me.uid,false) else "准备",832,593,375,70,true)

func loading_page():
	var room=game.room
	rect(0,0,1280,720,Color(INK,.93))
	label(640,250,game.arena.TITLES[room.target],41,MILK,bold,true)
	label(640,343,("%d 秒后出发"%ceili(room.countdown)) if room.countdown>0 else ("等待其他玩家" if room.loading>=1 else "加载中   %d%%"%roundi(room.loading*100)),29,MINT,bold,true)
	rect(350,405,580,7,LINE)
	rect(350,405,580*room.loading,7,GOLD)
	button("leave","退出房间",560,520,160,48)
