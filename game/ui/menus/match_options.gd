extends "res://ui/components/screen.gd"
var status
var shot
var selection
var bots
var pause
var revision=""
var elapsed=0.
func build():
	shade()
	match u.page:
		"setup":rules()
		"pause":pause_menu()
		"people":players()
		"ballot":poll()
func toggle(id):
	u.do_action(id)
	if u.screen==self:redraw()
func rules():
	var cfg=g.contest.cfg
	var s=u.setup
	heading("模式与规则","由房主统一结算    /    "+cfg.summary())
	for i in 6:
		btn("type"+str(i),MODES[i],48+199*i,139,189,52,toggle.bind("choose_"+str(i)),3 if cfg.kind==i else 0,SYMBOLS[i])
	for i in 4:btn("group"+str(i),["房间参数","模式参数","回合经济","娱乐规则"][i],48,213+65*i,223,52,toggle.bind("rulepage"+str(i)),1 if s.tab==i else 0)
	panel(290,213,942,376,C.panel,C.line)
	for i in s.ROWS[s.tab].size():
		var row=s.ROWS[s.tab][i]
		var x=307+467*floori(i/6.)
		var y=228+59*(i%6)
		var v=s.value(u,row[0])
		txt(row[1],x+9,y,200,42,16,C.white,0,true)
		var k="tune"+str(i)
		if row.size()==2:btn(k+"+","开启" if v else "关闭",x+223,y,196,43,toggle.bind(k+"+"),3 if v else 0)
		else:
			var label=str(v)
			if row[0]=="limit":label=str(int(v/60)) if v else "不限"
			elif row[0]=="grade":label=g.squad.LEVELS[v]
			elif row[0]=="loadout":label=cfg.LOADOUT[v]
			elif row[0]=="party":label=cfg.PARTY[v]
			elif row[0]=="fixed":label=Gear.item(Gear.GUNS[v]).title
			btn(k+"-","−",x+223,y,43,43,toggle.bind(k+"-"))
			txt(label,x+269,y,103,43,17,C.cyan,1,true)
			btn(k+"+","+",x+376,y,43,43,toggle.bind(k+"+"))
	txt(cfg.ABOUT[cfg.kind],49,626,843,40,16,C.muted)
	btn("applyrules","确认并返回",924,615,308,59,null,1,"check",18)
func pause_menu():
	heading("对局菜单",MODES[g.contest.cfg.kind]+"     /     "+TITLES[g.map_id])
	var i=0
	for cmd in ["resume","settings","people","ballot","timeout","waiting","leave"]:
		if cmd=="people" and g.solo or cmd in ["timeout","waiting"] and not g.server or cmd in ["ballot","waiting"] and not g.room.enabled:continue
		var b=btn(cmd,{"resume":"继续对局","settings":"游戏设置","people":"玩家管理","ballot":"对局投票","timeout":"暂停比赛","waiting":"返回等待室","leave":"关闭房间" if g.server and not g.solo else "返回主菜单"}[cmd],48,152+i*74,325,61,null,1 if not i else 0,{"resume":"play","settings":"settings","people":"team","ballot":"flag","timeout":"clock","waiting":"lan","leave":"quit"}[cmd],19)
		if cmd=="timeout":pause=b
		i+=1
	panel(403,152,827,501,C.panel,C.line)
	shot=image(null,417,166,799,262,true)
	line(417,357,799,71,Color("10151cdb"))
	selection=txt("",443,368,438,47,24,C.white,0,true)
	if g.server:
		btn("level","选择地图",1017,369,176,45,null,0,"map")
		btn("change","切图并重开",946,454,248,50,null,0,"refresh")
		btn("restart_now","重新开始",443,454,184,50,null,0,"refresh")
		btn("next_mode","切换为"+MODES[(g.contest.cfg.kind+1)%6]+" ›",639,454,289,50,next_mode)
		if not g.solo or g.squad.offline:
			btn("goal","目标    "+str(g.contest.cfg.goal())+"    ›",443,518,184,48,adjust_goal)
			txt("机器人配置",668,518,166,48,17,C.cyan)
			btn("bot-","−",839,519,50,48)
			bots=btn("botgrade","",900,519,233,48)
			btn("bot+","+",1144,519,50,48)
	else:txt("地图和比赛进度由房主控制",447,458,660,70,18,C.muted)
	status=txt("",445,590,735,44,16,C.muted)
	tick(0)
func next_mode():
	var c=g.contest.cfg
	c.kind=(c.kind+1)%6
	if c.party==1 or c.kind in [2,5]:c.party=0
	u.do_action("restart_now")
func adjust_goal():
	var c=g.contest.cfg
	var key=["target","need","personal","control","flags","per_level"][c.kind]
	var choices=[[5,10,20,30,50,100],[1,3,5,7,13],[5,10,20,30,50],[50,100,150,200,300],[1,2,3,5,7],[1,2,3]][c.kind]
	c.set(key,choices[(choices.find(c.get(key))+1)%choices.size()])
	controls.goal.text="目标    "+str(c.goal())+"    ›"
	g.contest.share()
	g.contest.announce("目标变更为 "+str(c.goal()))
func players():
	heading("玩家管理","房主可以移除其他玩家")
	var i=0
	for p in g.players.values():
		if p.mine or p.uid<0:continue
		var y=141+59*i
		panel(182,y,916,54,C.panel,C.line)
		image(g.contest.stats.portraits[g.contest.stats.character(p)],196,y+5,44,44,true)
		txt(p.nick,263,y,383,54,17,u.TEAM[p.team].lightened(.36),0,true)
		if g.server:btn("remove"+str(i),"移出",912,y+5,158,44,toggle.bind("kick_"+str(p.uid)),4)
		i+=1
	if not i:txt("暂无其他真人玩家",300,213,680,141,21,C.muted,1)
	revision=str(g.players.keys())
func poll():
	heading("对局投票","30 秒内过半数真人参赛者同意即生效")
	panel(299,179,682,376,C.panel,C.line)
	btn("res","",335,219,610,60)
	btn("pick_map","",335,298,300,60)
	btn("map_vote","",645,298,300,60)
	btn("pick_mode","",335,377,300,60)
	btn("mode_vote","",645,377,300,60)
	btn("dismiss","返回",335,458,610,57,back,1)
	tick(0)
func tick(dt):
	elapsed-=dt
	if elapsed>0:return
	elapsed=.15
	if u.page=="people" and revision!=str(g.players.keys()):redraw()
	elif u.page=="ballot":
		var d=u.desk
		var rows=g.room.poll.values()
		controls.res.text="重新开始    ·    %d 票"%rows.count("restart0")
		controls.pick_map.text=TITLES[d.map_id]+"   ›"
		controls.pick_mode.text=MODES[d.kind]+"   ›"
		controls.map_vote.text="投票换图    ·    %d 票"%rows.count("map"+str(d.map_id))
		controls.mode_vote.text="投票换模式    ·    %d 票"%rows.count("mode"+str(d.kind))
	elif u.page=="pause":
		if revision!=str(u.map_pick):
			revision=str(u.map_pick)
			shot.texture=load("res://ui/menus/photos/%d-wide.jpg"%u.map_pick)
			selection.text=TITLES[u.map_pick]
		if bots:bots.text="%d 人     /     %s     ›"%[g.squad.brains.size(),g.squad.LEVELS[g.squad.level]]
		if pause:pause.text="恢复比赛" if g.contest.paused else "暂停比赛"
		status.text="比赛已暂停" if g.contest.paused else ("房主 IP    "+g.local_ip if g.server and not g.solo else "比赛进行中    /    可在游戏设置中查看按键")
