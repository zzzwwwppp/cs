extends RefCounted
var map_id=0
var kind=0
func click(u,cmd):
	var g=u.game
	match cmd:
		"watch":g.room.event("watch")
		"rename":
			g.room.rename_me(u.nick_box.text)
			u.nick_box.release_focus()
		"dispatch":
			g.comms.send(u.lobby_box.text)
			u.lobby_box.clear()
			u.lobby_box.grab_focus()
		"balance":
			g.room.balance()
			g.room.publish()
		"timeout":g.room.pause_match()
		"ballot":
			map_id=g.map_id
			kind=g.contest.cfg.kind
			u.open("ballot")
		"pick_mode":kind=(kind+1)%6
		"pick_map":map_id=(map_id+1)%5
		"res","map_vote","mode_vote":
			g.room.event({"res":"restart","map_vote":"map","mode_vote":"mode"}[cmd],map_id if cmd=="map_vote" else (kind if cmd=="mode_vote" else 0))
func voting(u):
	var g=u.game
	var r=g.room
	u.modal("对局投票")
	u.label(407,219,"30 秒内过半数真人参赛者同意即生效",17,u.MUTED)
	u.button("res","重新开始    ·    %d 票"%r.poll.values().count("restart0"),407,251,465,52)
	u.button("pick_map",g.arena.TITLES[map_id]+"   ›",407,320,226,53)
	u.button("map_vote","投票换图  ·  %d"%r.poll.values().count("map"+str(map_id)),645,320,227,53)
	u.button("pick_mode",g.contest.cfg.NAMES[kind]+"   ›",407,391,226,53)
	u.button("mode_vote","投票换模式  ·  %d"%r.poll.values().count("mode"+str(kind)),645,391,227,53)
	u.button("back","返回",407,514,465,56,true)
func draw(u):
	var g=u.game
	var cfg=g.contest.cfg
	var r=g.room
	var obs=g.contest.observers
	u.rect(0,0,1280,720,Color(u.INK,.94))
	u.rect(54,37,7,41,u.GOLD)
	u.label(77,71,r.title,31,u.MILK,u.bold,false,333)
	u.label(439,69,cfg.NAMES[cfg.kind]+"    ·    %d / %d"%[g.players.size(),cfg.cap],21,u.MINT,u.bold)
	u.label(55,107,cfg.ABOUT[cfg.kind],17,u.MUTED,u.font,false,744)
	if g.server:u.label(827,66,g.local_ip,18,u.MUTED,u.display,false,388)
	var counts=[0,0]
	for side in 2:
		var x=54+380*side
		u.rect(x,130,364,305,u.PANEL)
		u.rect(x,130,364,4,u.TEAM[side])
		u.label(x+14,168,u.SIDE[side],21,u.MILK,u.bold)
		var own=g.me.team==side and not obs.has(g.me.uid)
		u.button("red" if not side else "blue","已加入" if own else "加入",x+254,141,95,37,own)
	var viewers=PackedStringArray()
	for p in g.players.values():
		if obs.has(p.uid):
			viewers.append(p.nick)
			continue
		var x=54+380*p.team
		var y=185+counts[p.team]*49
		counts[p.team]+=1
		if counts[p.team]>5:continue
		u.rect(x+10,y,344,44,u.INK)
		var img=g.contest.stats.portraits[g.contest.stats.character(p)]
		if img:u.draw_texture_rect(img,Rect2(x+15,y+5,34,34),false)
		u.label(x+56,y+28,p.nick,17,u.GOLD if p.mine else u.MILK,u.bold,false,119)
		var note="BOT" if p.uid<0 else ("房主" if p.uid==1 else ("已准备" if r.ready_list.get(p.uid,false) else "未准备"))
		u.label(x+182,y+28,note,14,u.MINT if note!="未准备" else u.MUTED)
		if p.uid>1:
			u.label(x+232,y+28,"%d ms"%r.latencies.get(p.uid,0),13,u.MUTED,u.font,false,50)
			if g.server:u.button("kick_"+str(p.uid),"移除",x+286,y+4,61,35)
	u.rect(825,95,400,443,u.PANEL)
	var path="res://cards/%d.jpg"%g.map_id
	if not u.cards.has(g.map_id):u.cards[g.map_id]=load(path)
	u.draw_texture_rect(u.cards[g.map_id],Rect2(837,107,376,157),false)
	u.rect(837,222,376,42,Color(u.INK,.88))
	u.label(854,250,"地图投票    /    "+g.arena.TITLES[g.map_id],17,u.MILK,u.bold)
	for i in 5:
		var y=274+i*51
		u.button("vote_"+str(i),g.arena.TITLES[i],838,y,279,44,r.votes.get(g.me.uid)==i)
		u.label(1160,y+29,"%d 票"%r.votes.values().count(i),17,u.GOLD,u.bold,true)
	u.label(56,463,"观战席    "+("、".join(viewers) if viewers else "空"),15,u.MUTED,u.font,false,578)
	if cfg.watch:u.button("watch","观战",676,440,122,36,obs.has(g.me.uid))
	if g.server:
		u.bot_options(54,489)
		u.button("configure","模式与规则",362,489,173,43)
		u.button("balance","平衡分队",550,489,147,43)
	u.label(838,566,cfg.summary(),16,u.MINT,u.bold,false,374)
	for i in mini(2,g.comms.history.size()):
		var h=g.comms.history[i]
		u.label(56,593-i*25,h[0],15,u.MILK if h[1]<0 else u.TEAM[h[1]].lightened(.5),u.font,false,708)
	u.button("dispatch","发送",363,613,88,44)
	u.button("rename","改名",691,613,102,44)
	u.button("leave","关闭房间" if g.server else "离开",826,604,139,58)
	if g.server:u.button("start","开始比赛",975,604,249,58,true)
	else:u.button("ready","取消准备" if r.ready_list.get(g.me.uid,false) else "准备",975,604,249,58,true)
