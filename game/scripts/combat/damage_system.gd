extends RefCounted
var profile=preload("res://rules/damage27.tres").duplicate()
var serial=0
var last={}
var trades={}
var received=0
func reset():
	last={}
	trades.clear()
	received=0
func accept(e,stage):
	if e.stage!=stage or e.seq<=received:return false
	received=e.seq
	return true
func account(p,other,e,incoming):
	if not trades.has(p.uid) or trades[p.uid].life!=p.life:
		trades[p.uid]={"life":p.life,"duels":{}}
	var table=trades[p.uid].duels
	if not table.has(other.uid):
		var spread=PackedInt32Array()
		spread.resize(15)
		table[other.uid]={"taken":0,"given":0,"received":0,"sent":0,"armor":0,"helmet":0,"regions":spread,"area":0}
	var record=table[other.uid]
	if incoming:
		record.taken+=e.loss
		record.received+=1
		record.armor+=e.armor
		record.helmet+=e.helmet
		if e.zone>=0:record.regions[e.zone]+=e.loss+e.absorbed
		else:record.area+=e.loss
	else:
		record.given+=e.loss
		record.sent+=1
	return record
func resolve(g,p,q,base:int,zone:int,at:Vector3,item:int):
	if not g.server or not g.contest.fighting() or q==p or base<=0 or zone< -1 or zone>=15 or p.uid in g.contest.observers:return {}
	var practice=q is StaticBody3D
	if practice:
		if not g.solo or q not in g.arena.targets or not q.visible:return {}
	elif not q is CharacterBody3D or q.protection>0 or q.uid in g.contest.observers or not (g.contest.opponent(p,q) or g.contest.cfg.friendly):return {}
	if q.hp<=0:return {}
	# Integer hundredths, one half-up rounding after both multipliers.
	var factor=profile.multiplier(zone)
	var mode=g.contest.cfg.kind
	var percent=profile.mode_percent[mode] if mode<profile.mode_percent.size() else 100
	var scaled=maxi(0,(base*roundi(factor*100)*percent+5000)/10000) if zone>=0 else base
	var helmet=mini(q.helmet,(scaled*roundi(profile.helmet_ratio*100)+50)/100) if zone==0 else 0
	var armor=mini(q.armor,(scaled*roundi(profile.armor_ratio*100)+50)/100) if zone in [1,2] else 0
	var loss=mini(q.hp,scaled-helmet-armor)
	q.armor-=armor
	q.helmet-=helmet
	q.hp-=loss
	serial+=1
	var local_source=q.basis.inverse()*(p.position-q.position)
	var e={"seq":serial,"stage":g.stage,"attacker":p.uid,"victim":q.uid,"life":q.life,"shooter_life":p.life,
		"item":item,"zone":zone,"base":base,"factor":factor,"scaled":scaled,"armor":armor,"helmet":helmet,
		"absorbed":armor+helmet,"loss":loss,"armor_break":armor>0 and q.armor==0,"helmet_break":helmet>0 and q.helmet==0,
		"kill":q.hp==0,"position":at,"offset":at-q.position,"side":signf(local_source.x),"direction":local_source.normalized(),
		"kind":"area" if zone<0 else "head" if zone==0 else "body"}
	if not practice:
		account(p,q,e,false)
		var row=account(q,p,e,true)
		if e.kill:
			e.report=row.duplicate(true)
			e.report.killer=p.nick
			e.report.remaining=-1 if mode==1 else p.hp
			e.report.item=item
			e.report.zone=zone
	last=e
	return e
