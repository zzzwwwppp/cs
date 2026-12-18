extends "res://ui/components/screen.gd"
var slots=[]
var room
var ip
var picture
var caption
var rules
var audience
var summary
var host
var timer=0.
var map_=-1
func build():
	room=g.room
	host=g.server
	shade()
	ip=g.local_ip.get_slice(" ",0) if host else g.cfg.get_value("prefs","ip","")
	heading(room.title,"")
	summary=txt("",110,79,758,30,15,C.cyan)
	txt("房间 IP    "+ip,840,42,320,37,17,C.white,2,true)
	icon_button("copy",1187,40,"copy",copy_ip)
	for side in 2:
		var x=858 if not side else 48
		var color=u.TEAM[side]
		panel(x,133,374,340,C.panel,C.line)
		line(x+4,133,366,3,color)
		ico("team",x+15,149,25,color)
		txt(u.SIDE[side],x+53,142,130,38,20,C.white,0,true)
		btn("blue" if side else "red","加入",x+256,145,104,33)
		for i in 10:
			var y=188+(i%5)*56
			var bg=panel(x+9,y,356,51,Color("121d28"))
			var avatar=image(null,x+15,y+4,43,43,true)
			var title=txt("",x+68,y+1,172,26,15,C.white,0,true)
			var status=txt("",x+68,y+25,193,23,12,C.muted)
			var slot={"bg":bg,"avatar":avatar,"title":title,"status":status,"uid":0}
			var idx=slots.size()
			slot.kick=icon_button("kick"+str(idx),x+315,y+8,"cross",kick.bind(idx),34)
			slot.kick.tooltip_text="移出房间"
			slots.append(slot)
	panel(437,133,406,340,C.panel,C.line)
	picture=image(null,444,140,392,119,true)
	line(444,218,392,42,Color("0b151edc"))
	caption=txt("",458,220,268,36,17,C.white,0,true)
	if host:btn("cycle","切图",743,222,82,32,cycle,0,"map",13)
	txt("地图投票",454,265,115,25,14,C.muted)
	txt("最高票优先",650,265,172,25,13,C.muted,2)
	for i in 5:
		btn("vote_"+str(i),"",449,292+34*i,382,31,null,0,"",14)
	audience=txt("",56,484,344,33,14,C.muted)
	if g.contest.cfg.watch:btn("watch","观战席",411,484,88,34)
	if host:
		btn("bot-","−",523,484,37,34)
		btn("botgrade","",567,484,188,34)
		btn("bot+","+",762,484,37,34)
		btn("balance","平衡分队",857,482,161,37)
		btn("configure","模式与规则",1032,482,198,37,null,0,"settings")
	panel(48,536,1184,66,C.panel,C.line)
	rules=txt("",72,546,1134,44,16,C.cyan,0,true)
	field(u.nick_box,48,625,174,50)
	u.nick_box.text=g.me.nick
	btn("rename","改名",231,625,90,50)
	if host:
		btn("shuffle","随机分队",350,625,153,50)
		btn("humans","仅随机真人",516,625,159,50)
	btn("leave","关闭房间" if host else "离开房间",858,621,132,59)
	btn("start" if host else "ready","开始对战" if host else "准备",1001,621,230,59,null,1,"play",19)
	sync()
func copy_ip():
	DisplayServer.clipboard_set(ip)
	u.notice("已复制房主地址")
func cycle():
	g.map_id=(g.map_id+1)%5
	room.votes.clear()
	g.contest.announce("房主选择了"+TITLES[g.map_id])
	room.publish()
	sync()
func kick(i):
	if slots[i].uid>1:room.kick(slots[i].uid)
func sync():
	if not g.me:return
	rules.text=MODES[g.contest.cfg.kind]+"     /     "+g.contest.cfg.summary()+"     /     "+g.contest.cfg.PARTY[g.contest.cfg.party]+"     /     "+g.contest.cfg.LOADOUT[g.contest.cfg.loadout]
	var counts=[0,0]
	var observers=[]
	var stats=g.contest.stats
	summary.text="%s     /     %s     /     %d / %d 人"%[TITLES[g.map_id],MODES[g.contest.cfg.kind],g.players.size(),g.contest.cfg.cap]
	for slot in slots:slot.uid=0
	for p in g.players.values():
		if g.contest.observers.has(p.uid):
			observers.append(p.nick)
			continue
		var s=slots[10*p.team+counts[p.team]]
		counts[p.team]+=1
		s.uid=p.uid
		s.avatar.texture=stats.portraits[stats.character(p)]
		s.title.text=p.nick+("   ·   你" if p.mine else "")
		s.title.add_theme_color_override("font_color",C.orange if p.mine else C.white)
		var ready=p.uid<=1 or room.ready_list.get(p.uid,false)
		s.status.text=("BOT" if p.uid<0 else "房主" if p.uid==1 else "%d ms"%room.latencies.get(p.uid,0))+("    ·    已准备" if ready else "    ·    等待准备")
		s.status.add_theme_color_override("font_color",C.green if ready else C.muted)
		s.kick.visible=host and p.uid>1
	for i in slots.size():
		var s=slots[i]
		var compact=counts[int(i/10)]>5
		var active=compact or i%10<5
		var y=188+(i%10)*(28 if compact else 56)
		s.bg.visible=active
		s.bg.position.y=y
		s.bg.size.y=26 if compact else 51
		s.title.visible=active
		s.title.position.y=y
		s.status.visible=active
		s.status.position.y=y if compact else y+25
		s.status.position.x=s.title.position.x+(137 if compact else 0)
		s.kick.position.y=y if compact else y+8
		s.kick.size=Vector2.ONE*(26 if compact else 34)
		if not s.uid:
			s.title.text="等待加入"
			s.title.add_theme_color_override("font_color",C.muted)
			s.status.text=""
			s.kick.hide()
		s.avatar.visible=s.uid!=0 and not compact
	audience.text="观战   /   "+("、".join(observers) if observers else "暂无观众")
	if host:controls.botgrade.text="BOT   %d    /    %s    ›"%[g.squad.brains.size(),g.squad.LEVELS[g.squad.level]]
	else:controls.ready.text="取消准备" if room.ready_list.get(g.me.uid,false) else "准备"
	controls.blue.disabled=g.contest.cfg.party==2
	for side in 2:controls["blue" if side else "red"].text="当前阵营" if g.me.team==side and not g.contest.observers.has(g.me.uid) else "加入"
	if map_!=g.map_id:
		map_=g.map_id
		picture.texture=load("res://ui/menus/photos/%d-wide.jpg"%map_)
		caption.text=TITLES[map_]
	for i in 5:
		var b=controls["vote_"+str(i)]
		b.text="%s      /      %d 票"%[TITLES[i],room.votes.values().count(i)]
		b.modulate=C.orange if room.votes.get(g.me.uid)==i else Color.WHITE
func tick(dt):
	timer-=dt
	if timer<=0:
		timer=.22
		sync()
