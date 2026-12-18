extends "res://ui/components/screen.gd"
const DESCRIPTIONS=["与队友并肩作战，率先取得 30 次击败。","单命回合，管理经济并消灭对手。","全员为敌，抢先达成个人目标。","争夺三处据点，持续为团队得分。","夺回敌方旗帜，护送它返回己方基地。","每次击败推进装备等级，抢先通关。"]
const RECOMMEND=["4–10 人    ·    5–10 分钟","6–10 人    ·    20–40 分钟","3–10 人    ·    5–10 分钟","6–10 人    ·    6–10 分钟","6–10 人    ·    5–12 分钟","3–10 人    ·    5–10 分钟"]
var cfg
var art
var plan
var big
var intro
var climate
var last
var random_map=false
func photo(id,scene="wide"):
	return load("res://ui/menus/photos/%d-%s.jpg"%[id,scene])
func build():
	cfg=g.contest.cfg
	shade()
	match u.page:
		"modes":modes()
		"maps":maps()
		"host","robots":configure()
		"askquit","connecting":dialog()
func dialog():
	var exiting=u.page=="askquit"
	panel(390,220,500,271,C.panel,C.line)
	ico("quit" if exiting else "signal",616,248,48,C.orange)
	txt("退出跃港行动？" if exiting else "连接中断，正在重连" if g.link.deadline else "正在连接房主",410,304,460,56,25,C.white,1,true)
	if exiting:
		btn("back","取消",434,396,192,53)
		btn("quit","退出",644,396,192,53,null,1)
	else:
		txt(g.cfg.get_value("prefs","ip",""),407,356,466,29,16,C.muted,1)
		if g.link.deadline:
			btn("leave","返回主菜单",426,407,201,48)
			btn("retry","立即重试",640,407,201,48,g.link.attempt.bind(g),1)
		else:btn("leave","取消连接",516,407,248,48)
func modes():
	heading("开始游戏","选择对战方式    /    房主可在模式与规则中继续调整")
	var titles=["创建房间","人机对战","快速单挑","娱乐模式"]
	var desc=["局域网房间  ·  默认团队死亡竞赛","离线练习  ·  最多 9 名机器人","1V1  ·  与朋友或机器人一决高下","据点争夺  ·  夺旗  ·  装备轮换"]
	for i in 4:
		var x=48+i%2*600
		var y=139+int(i/2)*256
		layer=btn("route"+str(i),"",x,y,584,237,route.bind(i))
		image(photo([0,2,1,4][i]),1,1,582,145,true)
		line(1,145,582,2,C.orange if i==0 else C.cyan)
		txt(titles[i],21,152,407,42,22,C.white,0,true)
		txt(desc[i],23,193,505,29,15,C.muted)
		ico("next",525,170,28,C.orange)
		layer=self
func route(i):
	cfg.kind=0
	cfg.party=1 if i==2 else 0
	cfg.cap=2 if i==2 else 10
	cfg.target=10 if i==2 else 30
	cfg.loadout=0
	u.setup.bots=[9,9,0,9][i]
	u.bot_count=1 if i==2 else 9
	if i==3:
		for j in 4:controls["route"+str(j)].disabled=true
		panel(243,269,794,179,C.ink,C.line)
		txt("选择娱乐模式",269,280,662,50,22,C.white,0,true)
		for j in 3:btn("extra"+str(j),MODES[3+j],270+j*249,348,236,66,choose.bind(3+j),3,SYMBOLS[j+3],18)
	else:u.visit("robots" if i==1 else "host")
func choose(i):
	cfg.kind=i
	u.visit("maps")
func maps():
	heading("选择地图","02    /    02     "+MODES[cfg.kind])
	for i in 6:
		var y=138+i*81
		btn("area"+str(i),"",48,y,350,73,select_map.bind(i))
		if i<5:image(photo(i),56,y+6,119,61,true)
		else:ico("random",99,y+20,32,C.orange)
		txt(TITLES[i] if i<5 else "随机地图",195,y+15,179,43,18,C.white,0,true)
	art=image(null,420,138,812,337,true)
	line(420,404,812,71,Color("0c151ee0"))
	big=txt("",446,412,539,50,26,C.white,0,true)
	climate=txt("",792,423,410,30,15,C.cyan,2)
	panel(420,483,812,130)
	intro=txt("",447,501,600,38,18,C.white)
	txt("支持全部六种模式   ·   2–10 人",448,556,536,32,15,C.muted)
	plan=image(null,1040,490,175,115)
	btn("create_room","创建房间",421,633,205,55,func():u.visit("host"),0,"plus")
	btn("offline","人机对战",640,633,221,55,func():u.visit("robots"),0,"bots")
	btn("quick","快速开始   /   离线",875,633,357,55,quick,1,"play",18)
	select_map(g.map_id)
func select_map(i):
	random_map=i==5
	g.map_id=i if i<5 else randi_range(0,4)
	for j in 6:
		controls["area"+str(j)].add_theme_stylebox_override("normal",C.box(C.selected if j==i else C.panel,C.cyan if j==i else C.line))
	i=g.map_id
	art.texture=photo(i)
	plan.texture=photo(i,"top")
	big.text=("随机选中    /    " if random_map else "")+TITLES[i]
	intro.text=BIOS[i]
	climate.text=WEATHER[i]
func quick():
	g.skirmish(mini(9,cfg.cap-1),u.grade)
func configure():
	var host=u.page=="host"
	heading("创建房间" if host else "人机对战","局域网    /    "+g.local_ip if host else "离线游戏    /    不占用网络端口")
	art=image(photo(g.map_id),48,139,627,354,true)
	btn("cycle","",48,507,627,65,cycle,0,"map",20)
	btn("configure","模式与规则",48,584,627,61,null,0,"settings",18)
	panel(695,139,537,506,C.panel,C.line)
	if host:
		for i in 3:
			txt(["行动员昵称","房间名称","入场密码"][i],724,173+i*78,115,44,16,C.muted)
			field([u.title_box,u.name_box,u.pass_box][i],849,173+i*78,346)
		btn("grade","",726,408,468,47,grade)
		btn("mode","",726,466,226,41,party)
		btn("timer","− BOT",962,466,109,41,adjust.bind(-1))
		btn("bonus","+ BOT",1080,466,115,41,adjust.bind(1))
		btn("create","开启房间",726,555,468,59,null,1,"lan",20)
	else:
		txt("机器人数量",731,193,260,36,18,C.muted)
		btn("fewer","−",729,242,83,55,change_bots.bind(-1),0,"",24)
		last=txt("",831,219,255,90,45,C.white,1,true)
		btn("more","+",1111,242,83,55,change_bots.bind(1),0,"",24)
		txt("机器人难度",730,347,260,35,18,C.muted)
		btn("grade","",729,397,466,57,grade)
		btn("begin_bots","开始对战",729,552,466,61,null,1,"play",20)
	sync()
func change_bots(n):
	u.bot_count=clampi(u.bot_count+n,1,cfg.cap-1)
	sync()
func grade():
	u.grade=(u.grade+1)%3
	sync()
func cycle():
	g.map_id=(g.map_id+1)%5
	art.texture=photo(g.map_id)
	sync()



func sync():
	controls.cycle.text=TITLES[g.map_id]+"     ›"
	controls.configure.text=MODES[cfg.kind]+"    /    模式与规则    ›"
	controls.grade.text=("机器人 %d 人    /    "%u.setup.bots if not last else "")+g.squad.LEVELS[u.grade]+"    ›"
	if last:last.text=str(u.bot_count)
	else:
		controls.mode.text=cfg.PARTY[cfg.party]+"    ›"
		controls.timer.disabled=u.setup.bots<=0
		controls.bonus.disabled=u.setup.bots>=cfg.cap-1
func adjust(delta):
	u.setup.bots=clampi(u.setup.bots+delta,0,cfg.cap-1)
	sync()
func party():
	cfg.party=(cfg.party+1)%3
	cfg.cap=2 if cfg.party==1 else 10
	cfg.normalize()
	u.setup.bots=mini(u.setup.bots,cfg.cap-1)
	sync()
