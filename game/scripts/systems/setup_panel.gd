extends RefCounted
var origin="host"
var tab=0
var bots=0
const ROWS=[
	[["cap","房间人数",2,10,1],["bots","机器人",0,9,1],["grade","难度",0,3,1],["watch","允许观战"],["join","允许中途加入"],["each_life","复活后可购买"],["friendly","友军伤害"],["warmup","回合热身 / 秒",0,60,5]],
	[["seconds","回合时间 / 秒",30,300,15],["buy","购买时间 / 秒",5,60,5],["need","获胜回合数",1,25,1],["swap","半场换边"],["overtime","平分加时"],["personal","个人目标",1,100,1],["limit","个人限时 / 分",0,3600,60],["control","据点目标",10,500,10],["flags","夺旗目标",1,12,1],["per_level","每级击败数",1,10,1],["randomize","随机轮换"]],
	[["start","初始金币",0,30000,100],["ceiling","金币上限",1000,30000,1000],["win","胜方奖励",0,8000,100],["loss","败方奖励",0,8000,100],["extra","连败补偿",0,2000,100],["performance","个人击败",0,2000,100],["objective","团队目标",0,3000,100]]
]
func value(ui,key):
	if key=="grade":return ui.grade
	if key=="bots":return ui.bot_count if origin=="robots" else bots
	return ui.game.contest.cfg.get(key)
func click(ui,id):
	var g=ui.game
	var cfg=g.contest.cfg
	if id=="configure":
		origin=ui.page
		tab=0
		if origin=="room":
			bots=g.squad.brains.size()
			ui.grade=g.squad.level
		ui.open("setup")
	elif id=="applyrules":
		if origin=="room":
			if not cfg.watch:
				g.contest.observers.clear()
				g.room.balance()
			g.squad.level=ui.grade
			g.squad.resize(bots)
			g.room.publish()
		ui.open(origin)
	elif id.begins_with("choose_"):
		cfg.kind=int(id.substr(7))
	elif id.begins_with("rulepage"):
		tab=int(id.right(1))
	elif id.begins_with("tune"):
		var row=ROWS[tab][int(id.substr(4,id.length()-5))]
		var key=row[0]
		var v=value(ui,key)
		if row.size()==2:v=not v
		else:
			var step=row[4] if id.ends_with("+") else -row[4]
			v=clampi(v+step,row[2],row[3])
		if key=="grade":ui.grade=v
		elif key=="bots":
			if origin=="robots":ui.bot_count=maxi(1,v)
			else:bots=v
		else:cfg.set(key,v)
		var humans=g.squad.human_count() if g.active else 1
		cfg.cap=maxi(cfg.cap,humans)
		bots=mini(bots,cfg.cap-humans)
		ui.bot_count=mini(ui.bot_count,cfg.cap-1)
		cfg.start=mini(cfg.start,cfg.ceiling)
func draw(u):
	var cfg=u.game.contest.cfg
	u.rect(0,0,1280,720,Color(u.INK,.96))
	u.rect(62,46,7,40,u.GOLD)
	u.label(86,79,"比赛规则",32,u.MILK,u.bold)
	u.label(304,77,cfg.ABOUT[cfg.kind],19,u.MINT,u.font,false,870)
	for i in u.game.contest.MODES.size():
		u.button("choose_"+str(i),cfg.NAMES[i],62+i*194,111,184,52,cfg.kind==i)
	for i in 3:u.button("rulepage"+str(i),["房间","模式参数","回合经济"][i],62,201+i*69,218,55,i==tab)
	u.label(65,460,"已选模式",16,u.MUTED)
	u.label(65,503,cfg.NAMES[cfg.kind],26,u.GOLD,u.bold)
	u.label(65,538,cfg.summary(),16,u.MILK,u.font,false,220)
	for i in ROWS[tab].size():
		var row=ROWS[tab][i]
		var x=317+455*(i/6)
		var y=201+63*(i%6)
		var v=value(u,row[0])
		var txt=str(v)
		if row[0]=="limit":txt=str(int(v/60)) if v else "不限"
		if row[0]=="grade":txt=u.game.squad.LEVELS[v]
		u.label(x,y+31,row[1],18,u.MILK,u.bold)
		var key="tune"+str(i)
		if row.size()==2:
			u.button(key+"+","开启" if v else "关闭",x+181,y,227,46,v)
		else:
			u.button(key+"-","−",x+181,y,48,46)
			u.label(x+295,y+32,txt,20,u.GOLD,u.bold,true)
			u.button(key+"+","+",x+360,y,48,46)
	u.rect(62,592,1156,1,u.LINE)
	u.label(65,648,"计分与奖励由房主结算   /   回合竞技默认先胜 13 局，平分加时需领先两局",17,u.MUTED)
	u.button("applyrules","确认并返回",906,610,306,58,true)
