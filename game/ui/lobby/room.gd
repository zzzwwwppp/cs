extends "res://ui/components/screen.gd"
var slots=[]
var room
var ip
var picture
var caption
var names=[]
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
		for i in 5:
			var y=188+i*56
			var bg=panel(x+9,y,356,51,Color("121d28"))
			var avatar=image(null,x+15,y+4,43,43,true)
			var title=txt("",x+68,y+1,172,26,15,C.white,0,true)
			var status=txt("",x+68,y+25,193,23,12,C.muted)
			var mic=ico("mic",x+238,y+16,17,C.muted)
			var slot={"bg":bg,"avatar":avatar,"title":title,"status":status,"mic":mic,"uid":0}
			var idx=slots.size()
			slot.mute=icon_button("mute"+str(idx),x+265,y+8,"mute",mute.bind(idx),34)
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
	panel(48,534,767,148,C.panel,C.line)
	for i in 3:names.append(txt("",65,594-25*i,720,23,14,C.muted))
	field(u.lobby_box,62,627,346,41)
	btn("dispatch","发送",416,627,91,41)
	field(u.nick_box,522,627,168,41)
	u.nick_box.text=g.me.nick
	btn("rename","改名",699,627,102,41)
	ico("mic" if g.options.voice else "mute",858,547,19,C.muted)
	txt("队内语音   "+("已开启" if g.options.voice else "已关闭"),890,541,306,30,15,C.muted)
	txt(g.contest.cfg.summary(),858,577,374,27,14,C.cyan)
	btn("leave","关闭房间" if host else "离开房间",858,621,132,59)
	btn("start" if host else "ready","开始对战" if host else "准备",1001,621,230,59,null,1,"play",19)
	sync()
func copy_ip():
	DisplayServer.clipboard_set(ip)
	u.notice("已复制房主地址")
func cycle():
	g.map_id=(g.map_id+1)%5
	room.votes.clear()
	room.publish()
	sync()
func mute(i):
	g.comms.mute(slots[i].uid)
	sync()
func kick(i):
	if slots[i].uid>1:room.kick(slots[i].uid)
func sync():
	if not g.me:return
	var counts=[0,0]
	var observers=[]
	var stats=g.contest.stats
	summary.text="%s     /     %s     /     %d / %d 人"%[TITLES[g.map_id],MODES[g.contest.cfg.kind],g.players.size(),g.contest.cfg.cap]
	for slot in slots:slot.uid=0
	for p in g.players.values():
		if g.contest.observers.has(p.uid):
			observers.append(p.nick)
			continue
		if counts[p.team]>=5:continue
		var s=slots[5*p.team+counts[p.team]]
		counts[p.team]+=1
		s.uid=p.uid
		s.avatar.texture=stats.portraits[stats.character(p)]
		s.title.text=p.nick+("   ·   你" if p.mine else "")
		s.title.add_theme_color_override("font_color",C.orange if p.mine else C.white)
		var ready=p.uid<=1 or room.ready_list.get(p.uid,false)
		s.status.text=("BOT" if p.uid<0 else "房主" if p.uid==1 else "%d ms"%room.latencies.get(p.uid,0))+("    ·    已准备" if ready else "    ·    等待准备")
		s.status.add_theme_color_override("font_color",C.green if ready else C.muted)
		var muted=g.comms.muted.has(p.uid)
		s.mic.visible=p.uid>0
		s.mic.texture=C.icon("mute" if muted or not p.voice_enabled else "mic")
		s.mic.modulate=C.green if g.comms.sending and p.mine or Time.get_ticks_msec()-g.comms.last_audio.get(p.uid,-1000)<450 else C.muted
		s.mute.visible=p.uid>0 and not p.mine
		s.mute.tooltip_text="取消静音" if muted else "静音"
		s.mute.modulate=C.orange if muted else Color.WHITE
		s.kick.visible=host and p.uid>1
	for s in slots:
		if not s.uid:
			s.title.text="等待加入"
			s.title.add_theme_color_override("font_color",C.muted)
			s.status.text=""
			for n in [s.mic,s.mute,s.kick]:n.hide()
		s.avatar.visible=s.uid!=0
	audience.text="观战   /   "+("、".join(observers) if observers else "暂无观众")
	if host:controls.botgrade.text="BOT   %d    /    %s    ›"%[g.squad.brains.size(),g.squad.LEVELS[g.squad.level]]
	else:controls.ready.text="取消准备" if room.ready_list.get(g.me.uid,false) else "准备"
	for side in 2:controls["blue" if side else "red"].text="当前阵营" if g.me.team==side and not g.contest.observers.has(g.me.uid) else "加入"
	if map_!=g.map_id:
		map_=g.map_id
		picture.texture=load("res://ui/menus/photos/%d-wide.jpg"%map_)
		caption.text=TITLES[map_]
	for i in 5:
		var b=controls["vote_"+str(i)]
		b.text="%s      /      %d 票"%[TITLES[i],room.votes.values().count(i)]
		b.modulate=C.orange if room.votes.get(g.me.uid)==i else Color.WHITE
	for i in 3:names[i].text=g.comms.history[i][0] if i<g.comms.history.size() else ""
func tick(dt):
	timer-=dt
	if timer<=0:
		timer=.22
		sync()
