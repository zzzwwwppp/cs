extends RefCounted
var origin="host"
var tab=0
var bots=9
const ROWS=[
	[["cap","房间人数",2,10,1],["bots","机器人",0,9,1],["grade","难度",0,2,1],["watch","允许观战"],["join","允许中途加入"],["each_life","复活后可购买"],["friendly","友军伤害"],["warmup","回合热身 / 秒",0,60,5],["match_numbers","竞技伤害数字"],["party","分队规则",0,2,1],["auto_fill","机器人自动补位"],["restrict_team","限制阵营装备"]],
	[["seconds","回合时间 / 秒",30,300,15],["buy","购买时间 / 秒",5,60,5],["need","获胜回合数",1,25,1],["swap","半场换边"],["overtime","平分加时"],["personal","个人目标",1,100,1],["limit","对局限时 / 分",0,3600,60],["control","据点目标",10,500,10],["flags","夺旗目标",1,12,1],["per_level","每级击败数",1,10,1],["randomize","随机轮换"],["target","团队目标",1,150,1]],
	[["start","初始金币",0,30000,100],["ceiling","金币上限",1000,30000,1000],["win","胜方奖励",0,8000,100],["loss","败方奖励",0,8000,100],["extra","连败补偿",0,2000,100],["performance","个人击败",0,2000,100],["objective","团队目标",0,3000,100],["free","完全免费"]],
	[["loadout","装备规则",0,4,1],["fixed","统一装备型号",0,8,1],["infinite_ammo","无限备用弹药"],["infinite_cash","无限金币"],["low_gravity","低重力"],["quick_spawn","快速复活"],["no_guard","无护甲"],["full_guard","默认满防护"],["health","初始生命值",25,250,5],["delay","复活等待 / 秒",1,15,1],["friendly","友军伤害"]]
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
		if origin in ["room","pause"]:
			bots=g.squad.brains.size()
			ui.grade=g.squad.level
		ui.open("setup")
	elif id=="applyrules":
		cfg.normalize()
		if origin=="room":
			if not cfg.watch:
				g.contest.observers.clear()
				g.room.balance()
			g.squad.level=ui.grade
			g.squad.resize(bots)
			g.room.balance()
			g.room.publish()
			g.contest.announce("房主已更新规则")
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
		else:
			if key=="party":
				if v==1 and g.squad.human_count()>2:return
				cfg.cap=2 if v==1 else 10
			cfg.set(key,v)
			if key=="full_guard" and v:cfg.no_guard=false
			if key=="no_guard" and v:cfg.full_guard=false
			if key=="fixed":cfg.loadout=4
			cfg.normalize()
		var humans=g.squad.human_count() if g.active else 1
		cfg.cap=maxi(cfg.cap,humans)
		bots=mini(bots,cfg.cap-humans)
		ui.bot_count=mini(ui.bot_count,cfg.cap-1)
		cfg.start=mini(cfg.start,cfg.ceiling)
