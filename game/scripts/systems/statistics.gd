extends RefCounted
const LABELS=["深蓝","寒锋","赤沙","暗影"]
var game
var ctx
var hits={}
var saved=ConfigFile.new()
var profiles={}
var last_token=""
var refresh=0.
var last_score=[]
var page=0
var recent=false
var portraits=[]
func setup(manager):
	ctx=manager
	game=ctx.game
	saved.load("user://career24.cfg")
	profiles=saved.get_value("profile","modes",{})
	for i in 4:
		var path="res://portraits/p%d.png"%i
		portraits.append(load(path) if ResourceLoader.exists(path) else null)
func begin():
	hits.clear()
	refresh=0.
	last_score=[]
	ctx.state.stats={}
	ctx.state.series=[[0,0]]
	ctx.state.token=Crypto.new().generate_random_bytes(12).hex_encode()
func clear_life(p):
	hits.erase(p.uid)
func row(p):
	var table=ctx.state.get("stats",{})
	if not table.has(p.uid):
		table[p.uid]={"assists":0,"damage":0,"mvps":0,"chain":0,"record":0,"points":0,"ping":0}
	return table[p.uid]
func record_hit(p,q,amount):
	if amount<=0:return
	if not hits.has(q.uid):hits[q.uid]={}
	hits[q.uid][p.uid]=ctx.elapsed
	row(p).damage+=amount
func point(p,victim):
	var r=row(p)
	r.chain+=1
	r.record=maxi(r.record,r.chain)
	if victim is CharacterBody3D:
		row(victim).chain=0
		var contributors=hits.get(victim.uid,{})
		for id in contributors:
			var helper=game.players.get(id)
			if helper and helper!=p and ctx.elapsed-contributors[id]<=12.:
				row(helper).assists+=1
		clear_life(victim)
	curve()
func order_score(p):
	var r=row(p)
	return p.kills*10000+r.points*6000+r.assists*3500+r.damage-p.deaths*150
func rank():
	var rows=ctx.ranked()
	if not ctx.personal():rows.sort_custom(func(a,b):return order_score(a)>order_score(b))
	return rows
func best():
	for p in rank():
		if ctx.participant(p) and ctx.won(p):return p
	return null
func curve():
	if not ctx.state.has("series"):return
	var scores=game.score.duplicate()
	if ctx.personal():
		var rows=ctx.ranked()
		for i in mini(2,rows.size()):scores[i]=rows[i].kills
	if last_score==scores:return
	last_score=scores
	ctx.state.series.append(scores)
	if ctx.state.series.size()>120:ctx.state.series.remove_at(1)
func tick(dt):
	refresh-=dt
	if refresh>0:return
	refresh=1.
	curve()
	if game.solo:return
	for p in game.players.values():
		if p.uid<=1 or not game.multiplayer.get_peers().has(p.uid):continue
		var peer=game.multiplayer.multiplayer_peer.get_peer(p.uid)
		if peer:row(p).ping=peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
func award():
	curve()
	var mvp=best()
	if mvp and ctx.cfg.kind!=1:row(mvp).mvps+=1
func character(p):
	return posmod(p.uid,2)+(0 if p.team else 2)
func record():
	if OS.get_cmdline_user_args().has("--offline-check"):return false
	var p=game.me
	var key=ctx.state.get("token","")
	if not key or key==last_token or not ctx.participant(p) or game.victor<0:return false
	last_token=key
	var id=6 if game.solo and not game.squad.offline else ctx.cfg.kind
	var data=profiles.get(id,{"plays":0,"seconds":0,"wins":0,"kills":0,"deaths":0,"assists":0,"best":0,"mvps":0,"chars":[0,0,0,0],"maps":[0,0,0,0,0],"recent":[]})
	var r=row(p)
	data.plays+=1
	data.seconds+=maxi(0,int(ctx.elapsed-float(ctx.members[p.uid])))
	data.wins+=int(ctx.won(p))
	data.kills+=p.kills
	data.deaths+=p.deaths
	data.assists+=r.assists
	data.best=maxi(data.best,r.record)
	data.mvps+=r.mvps
	data.chars[character(p)]+=1
	data.maps[game.map_id]+=1
	data.recent.push_front([Time.get_datetime_string_from_system(false,true).substr(5,11),game.map_id,ctx.won(p),p.kills,p.deaths,r.assists,r.damage])
	if data.recent.size()>20:data.recent.pop_back()
	profiles[id]=data
	saved.set_value("profile","modes",profiles)
	saved.save("user://career24.cfg")
	return true
func draw_board(u):
	u.rect(0,0,1280,720,Color(u.INK,.74))
	u.rect(48,56,1184,608,Color(u.INK,.96))
	u.rect(48,56,8,50,u.GOLD)
	u.label(84,99,ctx.cfg.NAMES[ctx.cfg.kind]+"    /    对局数据",27,u.MILK,u.bold)
	if ctx.cfg.kind in [3,4]:u.label(1085,97,"个人目标贡献   %d"%row(game.me).points,17,u.MINT,u.bold,true)
	elif ctx.cfg.kind==1:u.label(1104,97,"第 %d 回合"%ctx.state.round,18,u.MINT,u.bold,true)
	var cols=[86,394,468,541,618,697,780,870,956,1051,1155]
	var headers=["参赛者","状态","击败","阵亡","助攻","K/D","伤害","均伤","MVP","金币","延迟"]
	for i in cols.size():u.label(cols[i],145,headers[i],16,u.MUTED,u.bold,i!=0)
	var rows=rank()
	for i in rows.size():
		var p=rows[i]
		var r=row(p)
		var y=157+i*43
		var color=u.MINT if ctx.personal() else u.TEAM[p.team]
		u.rect(76,y,1125,40,u.LINE if p.mine else u.PANEL)
		u.rect(76,y,4,40,color)
		var img=portraits[character(p)]
		if img:u.draw_texture_rect(img,Rect2(90,y+3,34,34),false)
		var title=("#1  " if i==0 else "")+("[BOT] " if p.uid<0 else "")+p.nick
		u.label(137,y+27,title,17,u.GOLD if p.mine or i==0 else u.MILK,u.bold,false,203)
		var values=["存活" if p.hp>0 else "阵亡",p.kills,p.deaths,r.assists,"%.2f"%(float(p.kills)/maxi(1,p.deaths)),r.damage,roundi(float(r.damage)/maxi(1,ctx.state.round)),r.mvps,p.cash,"%d ms"%r.ping if p.uid>0 else "—"]
		for j in values.size():u.label(cols[j+1],y+27,str(values[j]),16,color.lightened(.35) if j==0 else u.MILK,u.bold,true,78)
	u.label(84,629,"红蓝色条标识阵营     /     均伤按已开始的回合计算" if not ctx.personal() else "个人赛按击败数、阵亡数排序",16,u.MUTED)
	u.label(965,629,("双方比分   %d  /  %d"%game.score) if not ctx.personal() else "目标   %d"%ctx.cfg.goal(),19,u.GOLD,u.bold)
func result(u):
	u.rect(936,92,324,536,Color(u.INK,.96))
	u.label(957,135,"本局排名",22,u.MILK,u.bold)
	var rows=rank()
	for i in rows.size():
		var p=rows[i]
		var y=170+i*29
		u.label(956,y,"%02d"%[i+1],16,u.GOLD if i<3 else u.MUTED,u.display)
		u.label(990,y,p.nick,16,u.MINT if p.mine else u.MILK,u.bold,false,163)
		u.label(1175,y,"%d / %d"%[p.kills,p.deaths],15,u.MUTED,u.bold)
	var series=ctx.state.get("series",[])
	var high=1
	for v in series:high=maxi(high,v.max())
	u.label(955,473,"前两名分数" if ctx.personal() else "双方比分",15,u.MUTED)
	for side in 2:
		var line=PackedVector2Array()
		for i in series.size():line.append(Vector2(957+275.*i/maxi(1,series.size()-1),542-57.*series[i][side]/high))
		if line.size()>1:u.draw_polyline(line,u.TEAM[side],2.5,true)
	var r=row(game.me)
	var title="目标先锋" if r.points else ("连胜先锋" if r.record>=3 else "团队协作" if r.assists>0 else "完成比赛")
	u.label(953,577,("观战席" if not ctx.participant(game.me) else title+"   ·   最高连击 %d"%r.record),16,u.GOLD,u.bold)
	var rounds=ctx.state.history
	for i in mini(rounds.size(),32):
		var side=rounds[maxi(0,rounds.size()-32)+i]
		u.rect(953+9*i,597,7,12,u.TEAM[side] if side>=0 else u.MUTED)
func profile(u):
	u.rect(0,0,1280,720,Color(u.INK,.97))
	u.label(68,85,"个人资料",34,u.MILK,u.bold)
	u.label(276,82,"仅保存在本机   /   按模式统计",16,u.MUTED)
	u.button("back","返回",1026,44,185,52)
	for i in 7:u.button("profile_"+str(i),ctx.cfg.NAMES[i] if i<6 else "训练",68+i*165,118,155,48,page==i)
	var d=profiles.get(page)
	if not d:
		u.label(640,388,"此模式还没有已完成的比赛",23,u.MUTED,u.bold,true)
		return
	var info=["%d 分钟"%(d.seconds/60),"%d 场"%d.plays,"%d 场"%d.wins,"%.1f%%"%(100.*d.wins/d.plays),str(d.kills),str(d.deaths),str(d.assists),str(d.best),str(d.mvps),LABELS[d.chars.find(d.chars.max())],game.arena.TITLES[d.maps.find(d.maps.max())]]
	var labels=["游戏时长","比赛","胜利","胜率","击败","阵亡","助攻","最高连击","MVP","常用角色","常玩地图"]
	for i in labels.size():
		var x=68+i%6*192
		var y=185+i/6*86
		u.rect(x,y,181,78,u.PANEL)
		u.label(x+15,y+26,labels[i],15,u.MUTED)
		u.label(x+15,y+60,info[i],22,u.GOLD if i==3 else u.MILK,u.bold,false,149)
	u.label(68,385,"最近 20 场     /     击败 · 阵亡 · 助攻",18,u.MINT,u.bold)
	for i in d.recent.size():
		var e=d.recent[i]
		var x=68+(i/10)*581
		var y=421+i%10*27
		u.label(x,y,e[0],15,u.MUTED)
		u.label(x+129,y,game.arena.TITLES[e[1]],15,u.MILK)
		u.label(x+283,y,"胜利" if e[2] else "失利",15,u.MINT if e[2] else u.TEAM[0])
		u.label(x+362,y,"%d / %d / %d    %d 伤害"%[e[3],e[4],e[5],e[6]],15,u.MILK)
