extends RefCounted
const LABELS=["深蓝","寒锋","赤沙","暗影"]
var game
var ctx
var held_seconds={}
var clock_token=""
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
	last_token=saved.get_value("profile","last_token","")
	if saved.get_value("profile","schema",0)<26:
		for d in profiles.values():
			if not d.has("usage"):d.usage={}
		saved.set_value("profile","schema",26)
		saved.set_value("profile","modes",profiles)
		saved.save("user://career24.cfg")
	for i in 4:
		var path="res://portraits/p%d.png"%i
		portraits.append(load(path) if ResourceLoader.exists(path) else null)
func track(p,dt):
	var token=ctx.state.get("token","")
	if token!=clock_token:
		held_seconds.clear()
		clock_token=token
	if p.slot>=0 and p.hp>0:held_seconds[p.slot]=held_seconds.get(p.slot,0.)+dt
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
		table[p.uid]={"assists":0,"damage":0,"mvps":0,"chain":0,"record":0,"points":0,"ping":0,"shots":0,"hits":0,"heads":0,"head_kos":0,"absorbed":0,"regions":PackedInt32Array([0,0,0,0,0,0,0,0,0,0,0,0,0,0,0])}
	return table[p.uid]
func strike(p,q,e):
	var r=row(p)
	if e.zone>=0:
		r.hits+=1
		r.heads+=int(e.zone==0)
		r.head_kos+=int(e.zone==0 and e.kill)
		r.regions[e.zone]+=1
	r.absorbed+=e.absorbed
	if q is StaticBody3D:r.damage+=e.loss
	else:record_hit(p,q,e.loss)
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
	return p.variant+(0 if p.team else 2)
const EXTRA=["shots","hits","heads","head_kos","absorbed","damage"]
func merge_combat(data,r):
	for key in EXTRA:data[key]=data.get(key,0)+r.get(key,0)
	data.peak=maxi(data.get("peak",0),r.get("peak",r.get("damage",0)))
	data.record=maxi(data.get("record",0),r.get("record",0))
	if not data.has("regions"):
		data.regions=PackedInt32Array()
		data.regions.resize(15)
	if r.has("regions"):
		for i in 15:data.regions[i]+=r.regions[i]
func combat_totals(filter):
	var data={}
	merge_combat(data,{})
	for key in profiles:
		if filter<0 or key==filter:merge_combat(data,profiles[key].get("combat",{}))
	return data
static func percent(num,den):
	return "%.1f%%"%(100.*num/den) if den else "—"
func record():
	if OS.get_cmdline_user_args().has("--offline-check"):return false
	var p=game.me
	var key=ctx.state.get("token","")
	if not key or key==last_token or not ctx.participant(p) or game.victor<0:return false
	last_token=key
	var id=6 if game.solo and not game.squad.offline else ctx.cfg.kind
	var data=profiles.get(id,{"plays":0,"seconds":0,"wins":0,"kills":0,"deaths":0,"assists":0,"best":0,"mvps":0,"chars":[0,0,0,0],"maps":[0,0,0,0,0],"recent":[]})
	var r=row(p)
	if not data.has("combat"):data.combat={}
	merge_combat(data.combat,r)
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
	data.recent.push_front([Time.get_datetime_string_from_system(false,true).substr(5,11),game.map_id,ctx.won(p),p.kills,p.deaths,r.assists,r.damage,Time.get_datetime_string_from_system(),character(p),r.record,r.mvps,maxi(0,int(ctx.elapsed-float(ctx.members[p.uid]))),r.shots,r.hits,r.heads,r.head_kos,r.absorbed])
	if data.recent.size()>20:data.recent.pop_back()
	if not data.has("usage"):data.usage={}
	if clock_token==key:
		for k in held_seconds:data.usage[k]=data.usage.get(k,0.)+held_seconds[k]
	saved.set_value("profile","last_token",key)
	profiles[id]=data
	saved.set_value("profile","modes",profiles)
	saved.save("user://career24.cfg")
	return true
