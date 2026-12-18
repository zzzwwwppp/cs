extends RefCounted
# Session material lives only in RAM. Rejoining proves knowledge of the original nonce.
const FIELDS=["life","position","pitch","duck","cash","hp","kills","deaths","armor","helmet","pack","ammo","spares","preferred","respawn","buy_window","cooldown","reload_left"]
var sessions={}
var parked={}
var proofs={}
var token=""
var ip=""
var port=27816
var password=""
var deadline=0
var retry_at=0
func clear():
	sessions.clear()
	parked.clear()
	proofs.clear()
	token=""
	password=""
	deadline=0
	retry_at=0
func start(address,number,secret):
	token=Crypto.new().generate_random_bytes(16).hex_encode()
	password=secret
	ip=address
	port=number
func proof(challenge):
	return (challenge+token).sha256_text() if deadline else ""
func recognize(id,challenge,digest):
	if not digest:return false
	expire()
	for key in parked:
		if digest==(challenge+key).sha256_text():
			proofs[id]=key
			return true
	return false
func expire():
	for key in parked.keys():
		if parked[key].until<Time.get_ticks_msec():parked.erase(key)
func park(g,id):
	proofs.erase(id)
	var key=sessions.get(id,"")
	sessions.erase(id)
	if not key or id in g.room.blocked:return
	var p=g.players[id]
	var c=g.contest
	var saved={"uid":id,"nick":p.nick,"team":p.team,"actor":p.variant,"blade":p.knife,"slot":p.slot,"yaw":p.rotation.y,
		"until":Time.get_ticks_msec()+25000,"stage":g.stage,"round":c.state.get("round",0),"epoch":c.epoch,"phase":g.room.phase,
		"watch":id in c.observers,"ready":g.room.ready_list.get(id,false),"values":{}}
	for name in FIELDS:saved.values[name]=p.get(name)
	parked[key]=saved
	expire()
func claim(id,key):
	var found={}
	if proofs.get(id,"")==key and parked.has(key):
		found=parked[key]
		parked.erase(key)
	proofs.erase(id)
	sessions[id]=key
	return found
func move_key(table,a,b):
	if table.has(a):
		table[b]=table[a]
		table.erase(a)
func restore(g,p,saved):
	var c=g.contest
	var id=p.uid
	if saved.watch and c.cfg.watch:c.observers[id]=true
	if saved.stage!=g.stage or saved.epoch!=c.epoch or saved.phase!=g.room.phase or g.room.phase!="play":return false
	var old=saved.uid
	move_key(c.members,old,id)
	move_key(c.state.get("stats",{}),old,id)
	move_key(c.stats.hits,old,id)
	for table in c.stats.hits.values():move_key(table,old,id)
	move_key(g.damage_rules.trades,old,id)
	for row in g.damage_rules.trades.values():move_key(row.duels,old,id)
	p.kills=saved.values.kills
	p.deaths=saved.values.deaths
	if c.state.round!=saved.round:
		c.join(p)
		p.cash=clampi(saved.values.cash,0,c.cfg.ceiling)
		return true
	if c.cfg.kind==1:
		move_key(c.mode.initial,old,id)
		if c.state.phase=="buy":move_key(c.bank.receipts,old,id)
	p.set_tool(saved.slot)
	for k in FIELDS:p.set(k,saved.values[k])
	p.pose(p.position,saved.yaw,p.pitch,p.duck,0.)
	p.protection=0
	p.alive(p.hp>0)
	if not p.mine:p.render_model.global_transform=p.global_transform
	return true
func retry(g):
	if not deadline:deadline=Time.get_ticks_msec()+20000
	g.leave("",true)
	g.room.password=password
	retry_at=Time.get_ticks_msec()+1500
	g.ui.open("connecting")
func attempt(g):
	if not deadline or g.waiting>0:return
	retry_at=Time.get_ticks_msec()+3200
	g.join_room(ip,port)
func tick(g):
	if not deadline:return
	if Time.get_ticks_msec()>deadline:
		g.leave("未能重连，房主可能已关闭房间")
	elif Time.get_ticks_msec()>=retry_at:attempt(g)
