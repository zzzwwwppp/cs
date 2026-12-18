extends "res://ui/components/screen.gd"
var stats
var tab=-1
var items=[]
var analytics
var report
var sheet=0
var edit
var pop
var pic
var dialog
const LIST=["总览","团队死竞","回合竞技","个人竞技","据点争夺","夺旗模式","装备轮换","训练"]
func build():
	shade()
	heading("个人资料","本机档案     /     仅记录已结束的比赛")
	stats=g.contest.stats
	tab=data.session.get("profile_mode",-1)
	sheet=data.session.get("sheet",0)
	for i in LIST.size():
		btn("filter"+str(i),LIST[i],48+149*i,138,141,39,choose.bind(i-1),3 if tab==i-1 else 0)
	panel(48,197,314,482,C.panel,C.line)
	pic=image(data.portrait(stats),67,220,91,91,true)
	for i in 4:
		layer=btn("pic"+str(i),"",175+i*43,223,39,39,avatar.bind(i))
		image(stats.portraits[i],2,2,35,35,true)
		layer=self
	btn("file","本地图片",175,272,166,39,select_picture,0,"profile")
	edit=LineEdit.new()
	edit.text=g.nickname
	edit.placeholder_text="行动员昵称"
	edit.max_length=10
	edit.text_submitted.connect(change)
	place(edit,68,331,192,44)
	edit.mouse_filter=MOUSE_FILTER_STOP
	btn("rename","保存",268,331,74,44,change.bind(""))
	var d={"plays":0,"wins":0,"seconds":0,"kills":0,"deaths":0,"assists":0,"mvps":0}
	var chars=[0,0,0,0]
	var maps=[0,0,0,0,0]
	var weapons=[]
	weapons.resize(24)
	weapons.fill(0.)
	for mode in stats.profiles:
		if tab>=0 and mode!=tab:continue
		var stat=stats.profiles[mode]
		for k in d:d[k]+=stat.get(k,0)
		for i in 4:chars[i]+=stat.chars[i]
		for i in 5:maps[i]+=stat.maps[i]
		for id in stat.get("usage",{}):weapons[id]+=stat.usage[id]
		for a in stat.recent:items.append([mode,a])
	items.sort_custom(func(a,b):return (a[1][7] if a[1].size()>7 else "0000"+a[1][0])>(b[1][7] if b[1].size()>7 else "0000"+b[1][0]))
	if items.size()>20:items.resize(20)
	var usual=[stats.LABELS[chars.find(chars.max())] if chars.max()>0 else "—",Gear.item(weapons.find(weapons.max())).title if weapons.max()>0 else "—",TITLES[maps.find(maps.max())] if maps.max()>0 else "—"]
	for i in 3:
		txt(["常用角色","常用装备","常用地图"][i],69,399+i*45,113,32,16,C.muted)
		txt(usual[i],168,399+i*45,172,32,17,C.white,2,true)
	txt("击败趋势    /    最近 20 场",69,553,270,34,15,C.cyan)
	line(70,655,267)
	var top=1
	for t in items:top=maxi(top,t[1][3])
	for i in items.size():
		var n=items[items.size()-i-1][1]
		var h=maxf(3.,57.*n[3]/top)
		line(72+i*13,654-h,9,h,C.green if n[2] else C.orange)
	var values=["%d:%02d:%02d"%[int(d.seconds/3600),int(d.seconds/60)%60,d.seconds%60],d.plays,d.wins,"%.1f%%"%(100.*d.wins/maxi(1,d.plays)),"%d / %d"%[d.kills,d.deaths],"%.2f"%(float(d.kills)/maxi(1,d.deaths)),d.assists,d.mvps]
	for i in 8:
		var x=382+(i%4)*215
		var y=197+floori(i/4.)*92
		panel(x,y,205,82,C.panel)
		txt(["游戏时间","比赛场次","胜利场次","胜率","击败 / 阵亡","K/D","总助攻","MVP"][i],x+18,y+8,164,26,15,C.muted)
		txt(values[i],x+18,y+33,171,43,23,C.white,0,true)
	panel(382,391,850,288,C.panel,C.line)
	txt("比赛历史   /   最近 20 场",402,397,399,43,18,C.white,0,true)
	txt("%d / %d"%[sheet+1,maxi(1,ceili(items.size()/5.))],1035,400,75,36,15,C.muted,1)
	icon_button("prev",1124,398,"prev",turn.bind(-1),37).disabled=sheet<=0
	icon_button("next",1178,398,"next",turn.bind(1),37).disabled=items.size()<=(sheet+1)*5
	if not items:txt("完成一场对战后，可在这里查看详情",397,473,808,117,18,C.muted,1)
	for i in mini(5,items.size()-sheet*5):
		var index=i+sheet*5
		var n=items[index][1]
		layer=btn("history"+str(i),"",397,448+44*i,819,39,details.bind(index))
		txt("胜利" if n[2] else "失利",14,2,59,36,15,C.green if n[2] else C.orange,0,true)
		txt(n[0],91,2,176,36,15,C.muted)
		txt(LIST[items[index][0]+1],246,2,129,36,15)
		txt(TITLES[n[1]],393,2,147,36,15)
		txt("%d 击败     %d 阵亡     %d 助攻"%[n[3],n[4],n[5]],536,2,223,36,15,C.muted,2)
		ico("next",783,9,21,C.cyan)
		layer=self
	btn("analytics","战斗统计",1017,38,214,56,show_combat,1,"scope",18)
	pop=panel(0,0,1280,720,Color("0c131cd9"))
	pop.mouse_filter=MOUSE_FILTER_STOP
	layer=pop
	panel(320,155,640,401,C.panel,C.line)
	report=txt("",351,177,579,309,21,C.white,1,true)
	btn("dismiss","关闭",520,477,240,50,pop.hide,1)
	layer=self
	pop.hide()
func show_combat():
	if analytics:
		analytics.show()
		return
	var a=stats.combat_totals(tab)
	analytics=panel(0,0,1280,720,Color("060d16ea"))
	analytics.mouse_filter=MOUSE_FILTER_STOP
	layer=analytics
	panel(140,74,1000,572,C.panel,C.line)
	line(140,74,79,4,C.orange)
	txt("战斗统计    /    "+LIST[tab+1],180,101,645,41,24,C.white,0,true)
	txt("统计范围从 V2.7 开始",181,145,342,26,14,C.muted)
	btn("close_stats","关闭",984,105,112,46,analytics.hide)
	var anatomy=preload("res://ui/hud/anatomy.gd").new()
	anatomy.values=a.regions
	place(anatomy,173,231,188,288)
	for i in 15:
		var y=187+28*i
		txt(anatomy.Z.NAMES[i],383,y,83,26,14,C.muted)
		line(459,y+11,75,5,C.line)
		if a.hits:line(459,y+11,75.*a.regions[i]/a.hits,5,C.orange)
		txt(stats.percent(a.regions[i],a.hits),539,y,68,26,14,C.white,2)
	var values=[a.hits,stats.percent(a.hits,a.shots),a.heads,stats.percent(a.heads,a.hits),a.head_kos,a.absorbed,a.damage,a.peak,a.record]
	for i in values.size():
		var x=656+i%3*153
		var y=192+i/3*92
		txt(["命中次数","命中率","头部命中","头部占比","头部击败","防护吸收","生命伤害","单场伤害峰值","最高连击"][i],x,y,145,27,15,C.muted)
		txt(values[i],x,y+31,142,37,24,C.white,0,true)
	txt("近 20 场命中率    /    从旧到新",656,473,431,30,15,C.cyan)
	line(658,602,425)
	for i in items.size():
		var n=items[items.size()-i-1][1]
		if n.size()<17 or not n[12]:continue
		var h=maxf(2.,85.*n[13]/n[12])
		line(658+i*21,602-h,14,h,C.cyan)
	layer=self
func details(i):
	var n=items[i][1]
	report.text=LIST[items[i][0]+1]+"    /    "+TITLES[n[1]]+"\n\n"+n[0]+"      "+("胜利" if n[2] else "失利")+"\n\n击败 %d    阵亡 %d    助攻 %d    伤害 %d"%[n[3],n[4],n[5],n[6]]
	if n.size()>=12:report.text+="\n\n"+stats.LABELS[n[8]]+"    /    连击 %d    MVP %d    用时 %d 秒"%[n[9],n[10],n[11]]
	if n.size()>=17:report.text+="\n\n命中率 %s     头部 %d     防护吸收 %d"%[stats.percent(n[13],n[12]),n[14],n[16]]
	pop.show()
	if not data.reduce:Motion.appear(pop)
func on_back():
	if analytics and analytics.visible:
		analytics.hide()
		return true
	if pop.visible:
		pop.hide()
		return true
	return false
func turn(j):
	data.session.sheet=sheet+j
	redraw()
func choose(k):
	data.session.profile_mode=k
	data.session.sheet=0
	redraw()
func avatar(k):
	data.avatar=k
	data.custom=false
	data.save()
	pic.texture=data.portrait(stats)
func change(_value):
	var title=edit.text.strip_edges()
	if title.is_empty():return
	g.nickname=title
	u.title_box.text=title
	g.save_options()
	u.notice("已保存昵称")
func select_picture():
	if not dialog:
		dialog=FileDialog.new()
		dialog.access=FileDialog.ACCESS_FILESYSTEM
		dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
		dialog.filters=PackedStringArray(["*.jpg,*.jpeg,*.png ; PNG / JPEG"])
		dialog.file_selected.connect(import_face)
		add_child(dialog)
	dialog.popup_centered(Vector2i(770,510))
func import_face(path):
	if path.get_extension().to_lower() not in ["png","jpg","jpeg"] or FileAccess.get_size(path)>8388608:
		u.notice("请使用 8 MB 内的 PNG 或 JPEG")
		return
	var im=Image.load_from_file(path)
	if not im or im.is_empty():
		u.notice("图片读取失败")
		return
	var w=mini(im.get_width(),im.get_height())
	im=im.get_region(Rect2i((im.get_width()-w)>>1,(im.get_height()-w)>>1,w,w))
	im.resize(160,160,Image.INTERPOLATE_LANCZOS)
	if im.save_png("user://face.png")==OK:
		data.custom=true
		data.save()
		pic.texture=data.portrait(stats)
