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
var game
var page := ""
var font := SystemFont.new()
var bold := SystemFont.new()
var display := SystemFont.new()
var buttons := {}
var pointer := Vector2.ZERO
var title_box := LineEdit.new()
var address_box := LineEdit.new()
var message := ""
var ttl := 0.0
var hit := 0.0
var damage := 0.0
var last_hp := 100
var logbook := []
var over := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC"])
	bold.font_names = font.font_names
	bold.font_weight = 700
	display.font_names = PackedStringArray(["Bahnschrift","Arial"])
	display.font_weight = 800
	for field in [title_box,address_box]:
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
	title_box.max_length = 10
	title_box.text = game.nickname
	title_box.placeholder_text = "留空自动分配昵称"
	address_box.text = game.cfg.get_value("prefs","ip","")
	address_box.placeholder_text = "例如 192.168.1.20"
	address_box.max_length = 15
	address_box.position = Vector2(80,376)

func reset() -> void:
	logbook.clear()
	hit = 0
	damage = 0
	last_hp = 100
	ttl = 0

func open(name_: String) -> void:
	page = name_
	over = ""
	buttons.clear()
	title_box.visible = page in ["host","join"]
	title_box.position = Vector2(80,251)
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
		"home","end": return
		"play": open("pause")
		"pause": open("play")
		"settings": do_action("save")
		"connecting": game.leave()
		_: open("home")

func do_action(id: String) -> void:
	if id!="quit":
		game.sound.play("ui")
	match id:
		"host","join":
			game.local_ip = game.addresses()
			open(id)
		"settings": open("settings")
		"back": escape()
		"create","enter":
			game.nickname = title_box.text.strip_edges()
			game.save_options()
			if id=="create":
				game.start_host(false)
			else:
				game.join_room(address_box.text)
		"solo": game.start_host(true)
		"leave": game.leave()
		"resume": open("play")
		"again": game.rematch()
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
			do_action(over)

func _process(dt: float) -> void:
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
	buttons.clear()
	match page:
		"home","host","join","connecting": lobby()
		"play": hud()
		"settings": settings()
		"pause": paused()
		"end": result()
	if ttl>0 and page in ["host","join","home","play"]:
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
	label(368,670,"v 1.0",16,MUTED,display)
	rect(1012,599,268,77,Color(INK,0.94))
	rect(1012,599,5,77,GOLD)
	label(1040,628,"07    /    工业货场",18,GOLD,bold)
	label(1040,657,"跃港仓库   ·   团队死亡竞赛",16,MILK,bold)
	if page=="home":
		draw_texture_rect(LOGO, Rect2(71,62,64,64),false)
		label(147,105,"P O R T    S H I F T",24,GOLD,display)
		label(74,206,"跃港行动",83,MILK,bold,false,390)
		rect(80,246,24,4,GOLD)
		label(119,254,"局域网联机     /     2 – 10 人     /     30 分制",17,MUTED,bold)
		button("host","创建房间",80,311,360,65,true,"plus")
		button("join","加入房间",80,388,360,65,false,"link")
		button("solo","单人练习",80,465,360,65,false,"aim")
		button("settings","设置",80,551,174,48)
		button("quit","退出游戏",266,551,174,48)
	else:
		var heading := "创建房间" if page=="host" else ("加入房间" if page=="join" else "正在连接")
		label(80,108,"跃港行动    /    局域网",18,GOLD,bold)
		label(78,173,heading,49,MILK,bold)
		if page=="connecting":
			label(80,270,"等待房主响应 …",22,MILK,bold)
			button("back","取消连接",80,380,360,55)
			return
		label(80,234,"玩家昵称",18,MUTED,bold)
		if page=="host":
			label(80,359,"本机局域网 IP",18,MUTED,bold)
			label(80,403,game.local_ip,27,MINT,display,false,383)
			label(80,449,"同一网络的玩家输入此地址即可加入",16,MUTED)
			button("create","开启房间",80,489,360,60,true,"plus")
		else:
			label(80,359,"房主的局域网 IP",18,MUTED,bold)
			button("enter","连接房间",80,489,360,60,true,"link")
		button("back","返回主菜单",80,561,360,49)

func modal(title: String) -> void:
	rect(0,0,1280,720,Color(INK,0.69))
	rect(365,92,550,536,Color(INK,0.99))
	rect(365,92,9,61,GOLD)
	label(408,148,title,32,MILK,bold)
	rect(408,174,464,1,LINE)

func settings() -> void:
	modal("游戏设置")
	for i in 2:
		var key := "sens" if i==0 else "vol"
		var y := 211+i*80
		label(408,y+31,"鼠标灵敏度" if i==0 else "音效音量",20,MILK,bold)
		button(key+"-","−",661,y,50,46)
		button(key+"+","+",822,y,50,46)
		label(766,y+31,"%.1f"%game.sensitivity if i==0 else "%d%%"%roundi(game.volume*100),23,GOLD,display,true)
	label(408,404,"显示模式",20,MILK,bold)
	button("full","全屏" if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else "窗口",661,372,211,46)
	label(408,478,"设置自动保存在这台电脑上",16,MUTED)
	button("save","保存并返回",408,530,464,57,true)

func paused() -> void:
	modal("对局菜单")
	var room: String = "单人练习" if game.solo else ("房主 IP   "+game.local_ip if game.server else "已连接局域网房间")
	label(408,214,room,20,MINT,bold,false,464)
	label(408,260,"WASD 移动      空格 跳跃      Shift 加速      Ctrl 下蹲",17,MILK,font,false,465)
	label(408,296,"左键 射击        R 换弹        1 / 2 / 3 切换装备",17,MILK)
	label(408,332,"按住 Tab 查看计分板，Esc 返回对局",17,MUTED)
	button("resume","继续对局",408,376,464,59,true)
	button("settings","设置",408,451,464,55)
	button("leave","关闭房间" if game.server and not game.solo else "返回主菜单",408,522,464,55)

func result() -> void:
	var win: int = game.victor
	modal("练习完成" if game.solo else SIDE[win]+"获胜")
	label(640,274,"%02d   /   %02d"%game.score,68,GOLD,display,true)
	label(640,331,"个人击败   %d         阵亡   %d"%[game.me.kills,game.me.deaths],21,MILK,bold,true)
	if game.server:
		button("again","再来一局",408,401,464,59,true)
	else:
		label(640,442,"等待房主开启下一局",21,MUTED,bold,true)
	button("leave","返回主菜单",408,479,464,55)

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
	label(640,45,"目标",15,MUTED,bold,true)
	label(640,69,"30",23,MILK,display,true)
	var info: String = "单人练习" if game.solo else ("房主  /  "+game.local_ip if game.server else "局域网对局")
	rect(22,24,417 if game.server and not game.solo else 235,36,Color(INK,0.82))
	rect(22,24,5,36,TEAM[p.team])
	label(38,48,SIDE[p.team]+"    "+info,16,MILK,bold,false,388 if game.server and not game.solo else 200)
	for i in logbook.size():
		var row: Array = logbook[i]
		rect(939,25+39*i,317,34,Color(INK,.87))
		label(950,48+i*39,row[0],16,TEAM[row[2]].lightened(0.26),bold,false,120)
		label(1098,48+i*39,"击败",15,MUTED,bold,true)
		label(1130,48+i*39,row[1],16,MILK,bold,false,120)
	if p.hp>0:
		for v in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			var a: Vector2 = mid+v*(5+p.recoil*4)
			draw_line(a,a+v*9,INK,4)
			draw_line(a,a+v*9,MILK,2)
			if hit>0:
				var d: Vector2 = v.rotated(PI/4)
				draw_line(mid+9*d,mid+18*d,GOLD,3,true)
		draw_circle(mid,2,MINT)
		if p.reload_left>0:
			label(640,423,"换弹中",17,MILK,bold,true)
			rect(578,435,124,5,INK)
			rect(578,435,124*(1-p.reload_left/Pilot.CHARGE[p.slot]),5,GOLD)
		elif p.ammo[p.slot]==0:
			label(640,420,"按 R 换弹",18,GOLD,bold,true)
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
		rect(997,609,249,78,Color(INK,0.91))
		for i in 3:
			rect(1115+45*i,570,41,34,GOLD if i==p.slot else INK)
			label(1135+45*i,595,str(i+1),21,INK if i==p.slot else MILK,display,true)
		label(1020,658,Pilot.NAMES[p.slot],23,MILK,bold)
		label(1103,661,"%02d"%p.ammo[p.slot],43,GOLD,display)
		label(1163,658,"/ %02d"%Pilot.CAP[p.slot],24,MUTED,display)
	else:
		rect(0,300,1280,120,Color(INK,0.86))
		label(640,351,"已被击败",31,MILK,bold,true)
		label(640,391,"%d 秒后复活"%ceili(p.respawn),22,GOLD,bold,true)
	if Input.is_key_pressed(KEY_TAB):
		board()

func board() -> void:
	rect(210,115,860,488,Color(INK,0.96))
	label(247,164,"对局计分板    /    %d 人在线"%game.players.size(),24,MILK,bold)
	for team in 2:
		var x := 244+team*411
		rect(x,187,379,44,TEAM[team])
		label(x+16,216,SIDE[team],19,MILK,bold)
		label(x+233,216,"击败       阵亡",17,MILK,bold)
		var y := 271
		for p in game.players.values():
			if p.team!=team:
				continue
			label(x+16,y,p.nick+("  ·  我" if p.mine else ""),18,GOLD if p.mine else MILK,bold,false,206)
			label(x+251,y,str(p.kills),20,MILK,display,true)
			label(x+326,y,str(p.deaths),20,MUTED,display,true)
			rect(x,y+13,379,1,LINE)
			y+=36
