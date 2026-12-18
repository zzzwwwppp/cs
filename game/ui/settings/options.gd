extends "res://ui/components/screen.gd"
const TABS=["游戏设置","视频设置","音频设置","鼠标设置","键盘绑定","准星设置","HUD 设置","网络设置","辅助功能","命中反馈","战斗表现"]
const ICONS=["settings","camera","mic","mouse","gear","scope","equipment","lan","hero","scope","equipment"]
const SIZES=[Vector2i(1280,720),Vector2i(1366,768),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(1920,1200),Vector2i(2560,1440),Vector2i(2560,1080),Vector2i(3440,1440),Vector2i(3840,2160)]
const GUIDE=["更大的视野可看到更多侧面区域。镜头晃动影响走动与呼吸时的摇摆。","画质影响阴影、粒子和模型细节。分辨率仅影响窗口模式，调整后有 12 秒确认时间。","切换各音量时会播放试听声。队伍语音默认关闭，开启后按住说话键发送。","各倍率系数与开镜灵敏度相乘。提高过渡速度可加快开镜和回到正常视野。","选择一项后按物理键。已使用的键将与原键互换。按 Esc 可以取消录入。","在下方查看线长、线宽、中心间距和扩散。动态准星会随移动扩大。","可独立调整雷达和整个界面的大小。低干扰模式会隐藏雷达等次要信息。","显示延迟与丢包。语音只在本地网络内传送给队友。房间连接需要放行局域网 UDP。","使用橙蓝高对比阵营色。减弱闪光可以降低瞬时亮度。减少动态效果会关闭自动旋转和切页动画。","命中只在房主确认后显示。金色为头部命中，蓝色为防护吸收。命中音色可在切换时试听。","伤害数字的位置在 HUD 设置中选择。经典竞技中由房主决定是否允许显示。减少动态效果可进一步减轻晃动。"]
var tab=0
var body
var cfg={}
var original={}
var mapping={}
var was={}
var groups=[]
var prefs
var labels={}
var description
var pop
var title
var ask
var countdown=0.
var windowed
var size_before
var moving=false
var dots=[]
var applied=false
func build():
	prefs=g.prefs
	var s=prefs.SCHEMA
	var r=["resolution","窗口分辨率",-1,SIZES.size()-1,1,-1,"不指定"]
	for v in SIZES:r.append("%d × %d"%[v.x,v.y])
	groups=[[s[0][1],s[0][2],s[1][1],s[1][2],s[1][3]],
		[s[0][4],s[0][5],["full","显示模式",0,1,1,0,"窗口","无边框全屏"],r],
		[["vol","主音量 %",0,100,5,65]]+s[3].slice(1),
		[["sens","鼠标灵敏度 %",30,250,5,100],s[1][0]]+s[1].slice(4),[],s[2],
		[["hud_scale","HUD 缩放 %",75,115,5,100],["opacity","不透明度 %",35,100,5,100],["radar","雷达缩放 %",70,120,5,100],flag("rotate","旋转雷达"),flag("feed","击败提示",1),["numbers","伤害数字",0,2,1,1,"关闭","准星旁","角色旁"],flag("fps","显示帧率",1),flag("minimal","低干扰模式")],
		[flag("network","网络信息",1),s[3][4],s[3][5]],[s[0][3],flag("accessible","色盲辅助配色"),flag("reduce","减少动态效果")]]
	groups.append([flag("mark_normal","普通标记",1),flag("mark_head","头部标记",1),flag("head_text","头部文字",1),flag("mark_guard","防护标记",1),flag("mark_kill","击败徽章",1),flag("chain","连击播报",1),["hit_style","确认音色",0,3,1,0,"经典竞技","现代电子","简洁清脆","关闭"]])
	groups.append([["number_size","数字大小 %",70,140,10,100],["number_ms","显示时间 ms",300,1500,50,650],["camera_fx","镜头反馈 %",0,120,5,100],["weapon_sway","手臂摆动 %",0,120,5,100],["shake","屏幕震动 %",0,100,5,65],["hurt","受伤效果 %",0,100,5,100],flag("alert","低生命警告",1),flag("impacts","表面特效",1)])
	for rows in groups:
		for row in rows:
			var k=row[0]
			cfg[k]=g.options.get(k,data.values.get(k,row[5]))
	cfg.sens=roundi(100*g.sensitivity)
	cfg.vol=roundi(100*g.volume)
	cfg.full=int(DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN)
	windowed=not cfg.full
	size_before=DisplayServer.window_get_size()
	original=cfg.duplicate()
	was=prefs.binds.duplicate()
	mapping=was.duplicate()
	shade()
	heading("游戏设置","本地首选项    /    修改后点击应用")
	for i in TABS.size():btn("tab"+str(i),TABS[i],48,142+i*48,219,42,switch.bind(i),0,ICONS[i],17)
	btn("defaults","恢复默认",298,622,165,55,defaults,0,"refresh")
	btn("cancel","取消",877,622,140,55,back)
	btn("apply","应用",1034,622,198,55,apply,1,"check",18)
	ask=txt("",472,623,396,51,15,C.orange,1)
	switch(0)
	pop=panel(0,0,1280,720,Color("0c131cdf"))
	pop.mouse_filter=MOUSE_FILTER_STOP
	layer=pop
	panel(326,215,628,290,C.panel,C.line)
	title=txt("",337,238,606,121,22,C.white,1,true)
	btn("decline","",371,394,255,58,reject)
	btn("accept","",650,394,255,58,accept,1)
	layer=self
	pop.hide()
func flag(k,n,d=0):return [k,n,0,1,1,d,"关闭","开启"]
func switch(index):
	tab=index
	prefs.assigning=0
	labels.clear()
	dots.clear()
	if body:
		remove_child(body)
		body.queue_free()
	for i in TABS.size():controls["tab"+str(i)].modulate=C.orange if i==index else Color.WHITE
	body=panel(298,142,934,454,C.panel,C.line)
	layer=body
	var x=622
	if tab==4:
		var i=0
		for k in prefs.ACTIONS:
			var d=16+int(i/8)*203
			var y=20+(i%8)*52
			txt(prefs.ACTIONS[k],d,y,75,38,14,C.muted)
			labels[k]=btn("key"+str(k),"",d+78,y,112,38,assign.bind(k),0,"",14)
			i+=1
	else:
		var i=0
		for row in groups[tab]:
			var y=22+i*52
			txt(row[1],27,y,236,42,17,C.white,0,true)
			btn("minus"+row[0],"−",289,y,44,40,adjust.bind(row,-1),0,"",20)
			labels[row[0]]=txt("",338,y,211,40,17,C.cyan,1,true)
			btn("plus"+row[0],"+",552,y,44,40,adjust.bind(row,1),0,"",20)
			line(27,y+46,569)
			i+=1
	line(x,23,1,407)
	ico(ICONS[tab],650,26,29,C.orange)
	txt(TABS[tab],697,23,209,37,21,C.white,0,true)
	description=txt(GUIDE[tab],650,79,253,180,16,C.muted)
	description.autowrap_mode=TextServer.AUTOWRAP_ARBITRARY
	description.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	if tab==5:
		image(preload("res://ui/menus/photos/0-wide.jpg"),650,220,256,198,true,Color("999999"))
		for i in 4:dots.append(line(0,0,0,0))
		line(776,317,4,4,C.white)
	elif tab==8:
		for i in 2:dots.append(panel(650+i*131,283,119,41))
	elif tab==7:
		txt("本机 IP\n"+g.local_ip.replace(" / ","\n")+"\n"+g.room.PROTOCOL,650,236,265,171,15,C.cyan)
	elif tab==2:
		btn("listen","试听主音量",652,337,245,51,sample.bind("vol"),0,"mic")
	elif tab==6:
		dots.append(panel(652,266,255,133,C.ink))
		layer=dots[0]
		ico("team",18,16,28,C.cyan)
		txt("100    /    100",18,59,200,47,24,C.white,0,true)
	layer=self
	if pop:pop.move_to_front()
	update_values()
func adjust(row,sign_):
	var k=row[0]
	cfg[k]=wrapi(cfg[k]+sign_*row[4],row[2],row[3]+1) if row.size()>6 else clampi(cfg[k]+sign_*row[4],row[2],row[3])
	if k=="hit_style":g.sound.combat.play(g.sound,"head",cfg[k])
	if k in ["vol","ambient","effects","talk","speech"]:sample(k)
	update_values()
func sample(k):
	g.sound.preview(k,cfg.vol*.01*(1. if k=="vol" else cfg[k]*.01))
func assign(k):
	prefs.assigning=k
	update_values()
func bind_key(code):
	var k=prefs.assigning
	if code and code!=KEY_ESCAPE:
		var other=mapping.find_key(code)
		if other and other!=k:
			mapping[other]=mapping[k]
			u.notice("已交换按键    /    "+prefs.ACTIONS[other]+" 与 "+prefs.ACTIONS[k])
		mapping[k]=code
	prefs.assigning=0
	update_values()
func update_values():
	if tab==4:
		for key in labels:labels[key].text="请按键…" if prefs.assigning==key else OS.get_keycode_string(mapping[key])
	else:
		for row in groups[tab]:
			var v=cfg[row[0]]
			labels[row[0]].text=row[6+v-row[2]] if row.size()>6 else str(v)
	if tab==6:
		dots[0].scale=Vector2.ONE*(cfg.hud_scale/115.)
		dots[0].modulate.a=cfg.opacity*.01
	if tab==8:
		for i in 2:dots[i].add_theme_stylebox_override("panel",C.box(data.colors(cfg.accessible)[i]))
	ask.text="有未保存的修改" if dirty() else ""
func dirty():return original!=cfg or mapping!=was
func defaults():
	for rows in groups:
		for row in rows:cfg[row[0]]=row[5]
	for k in mapping:mapping[k]=k
	prefs.assigning=0
	update_values()
func tick(dt):
	if tab==5:
		var gap=cfg.gap+((sin(Time.get_ticks_msec()*.004)+1.)*3. if cfg.dynamic and not cfg.reduce else 0.)
		var mid=Vector2(778,319)
		for i in 4:
			var dir=[Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT][i]
			var n=dots[i]
			n.color=Color(prefs.COLORS[cfg.tint],cfg.alpha*.01)
			n.size=Vector2(cfg.width,cfg.length) if i<2 else Vector2(cfg.length,cfg.width)
			n.position=mid+dir*(gap+cfg.length*.5)-n.size*.5
	if moving:
		countdown-=dt
		title.text="保留新的显示设置？\n%d 秒后恢复原来的显示设置"%ceili(countdown)
		if countdown<=0:reject()
func apply():
	if (cfg.full!=original.full or cfg.resolution!=original.resolution) and DisplayServer.get_name()!="headless":
		moving=true
		countdown=12.
		if not cfg.full:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			if cfg.resolution>=0:DisplayServer.window_set_size(SIZES[cfg.resolution])
		else:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		controls.decline.text="还原"
		controls.accept.text="保留并应用"
		pop.show()
		return
	commit()
func commit():
	applied=true
	moving=false
	for k in cfg:
		if g.options.has(k):g.options[k]=cfg[k]
		if data.values.has(k):data.values[k]=cfg[k]
	prefs.binds=mapping.duplicate()
	g.sensitivity=cfg.sens*.01
	g.volume=cfg.vol*.01
	g.sound.volume=g.volume
	u.TEAM=data.colors(cfg.accessible)
	g.save_options()
	data.save()
	g.speak_status()
	g.sound.play("confirm")
	u.previous()
	u.notice("设置已保存")
func rollback():
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if windowed else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if windowed:DisplayServer.window_set_size(size_before)
	moving=false
func reject():
	if moving:
		rollback()
		cfg.full=original.full
		cfg.resolution=original.resolution
		pop.hide()
		update_values()
	else:pop.hide()
func accept():
	if moving:commit()
	else:u.previous()
func on_back():
	if pop.visible:reject()
	elif dirty():
		title.text="有未保存的修改，放弃这些修改？"
		controls.decline.text="继续编辑"
		controls.accept.text="放弃并返回"
		pop.show()
		if not cfg.reduce:Motion.appear(pop)
	else:u.previous()
	return true
func _exit_tree():
	if moving and not applied:rollback()
