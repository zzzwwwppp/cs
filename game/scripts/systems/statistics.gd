extends RefCounted
const LABELS=["深蓝","寒锋","赤沙","暗影"]
var game
var ctx
var hits={}
var refresh=0.
var portraits=[]
func setup(manager):
	ctx=manager
	game=ctx.game
	for i in 4:
		var path="res://portraits/p%d.png"%i
		portraits.append(load(path) if ResourceLoader.exists(path) else null)
func begin():
	hits.clear()
	refresh=0.
	ctx.state.stats={}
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

func tick(dt):
	refresh-=dt
	if refresh>0:return
	refresh=1.
	if game.solo:return
	for p in game.players.values():
		if p.uid<=1 or not game.multiplayer.get_peers().has(p.uid):continue
		var peer=game.multiplayer.multiplayer_peer.get_peer(p.uid)
		if peer:row(p).ping=peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
func award():
	var mvp=best()
	if mvp and ctx.cfg.kind!=1:row(mvp).mvps+=1
func character(p):
	return p.variant+(0 if p.team else 2)
static func percent(num,den):
	return "%.1f%%"%(100.*num/den) if den else "—"
