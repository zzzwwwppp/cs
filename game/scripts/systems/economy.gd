extends RefCounted
# Server keeps receipts and reconstructs inventory on refunds.
var ctx
var game
var receipts={}
var losses=[0,0]
var latest=[]
const Armor=preload("res://scripts/equipment/armor_manager.gd")
const DB=preload("res://scripts/catalog.gd")
func setup(c):
	ctx=c
	game=c.game
	latest=DB.restore(game.cfg.get_value("gear28","last",game.cfg.get_value("market","favorite",[])))
func reset():
	receipts.clear()
	losses=[0,0]
func left(p):
	if ctx.cfg.kind==1:return ctx.state.time if ctx.state.phase=="buy" else 0.
	if p.buy_window>=0 and ctx.cfg.each_life:return p.buy_window
	return game.buy_left
func grant(p,n):
	p.cash=clampi(p.cash+n,0,ctx.cfg.ceiling)
func payout(winner):
	if winner<0:return
	losses[winner]=0
	var c=ctx.cfg
	for p in game.players.values():
		if not ctx.participant(p):continue
		grant(p,c.win+c.objective if p.team==winner else c.loss+mini(4,losses[p.team])*c.extra)
		game.supply(p)
	losses[1-winner]+=1
func price(p,id):
	if not game.economy or ctx.cfg.infinite_cash:return 0
	return Armor.cost(p,id) if id in DB.GUARDS else DB.item(id).price
func allowed(p,id):
	if not DB.valid(id) or id in DB.KNIVES or ctx.cfg.kind==5:return false
	var e=DB.item(id)
	var c=ctx.cfg
	if e.passive():return not c.no_guard
	if c.loadout==1:return false
	if c.loadout==2 and e.pocket!=1:return false
	if c.loadout in [3,4]:return false
	return not c.restrict_team or e.team in [-1,p.team]
func deny(p,message):
	game.supply(p,message)
	return false
func buy(p,id):
	if not game.server or not allowed(p,id):return deny(p,"当前规则不可购买")
	var item=DB.item(id)
	var passive=item.passive()
	if (game.economy or ctx.cfg.kind==1) and left(p)<=0:return deny(p,"购买时间已结束")
	if passive:
		if Armor.cost(p,id)==0:return deny(p,"防护耐久已满")
	elif id in DB.THROWS:
		if DB.count(p)>=DB.BAG_LIMIT or p.ammo[id]>=item.capacity:return deny(p,"投掷道具已满")
	elif id in p.pack:return deny(p,"已持有该装备")
	var bill=price(p,id)
	if p.cash<bill:return deny(p,"余额不足")
	if ctx.cfg.kind==1:
		if not receipts.has(p.uid):receipts[p.uid]=[]
		var stack=receipts[p.uid]
		if stack.size()>=32:return deny(p,"本轮交易次数已满")
		stack.append([p.life,p.pack.duplicate(),p.ammo.duplicate(),p.cash,p.preferred,p.slot,p.spares.duplicate(),p.armor,p.helmet])
	p.cash-=bill
	if passive:Armor.wear(p,id)
	elif id in DB.THROWS:
		p.ammo[id]+=1
		if p.pack[3]<0:p.pack[3]=id
	else:
		var old=p.pack[item.pocket]
		# During a refund window the old weapon stays in the receipt, never on the ground.
		if old>=0 and ctx.cfg.kind!=1:game.field.drop(p,old)
		p.pack[item.pocket]=id
		p.ammo[id]=item.capacity
		p.spares[id]=item.reserve
		p.preferred=id
	return true
func refund(p):
	var stack=receipts.get(p.uid,[])
	if ctx.cfg.kind!=1 or left(p)<=0 or stack.is_empty() or stack.back()[0]!=p.life:
		game.supply(p,"购买阶段内可撤销最近一笔交易")
		return
	var old=stack.pop_back()
	p.pack=old[1]
	p.ammo=old[2]
	p.cash=old[3]
	p.preferred=old[4]
	p.spares=old[6]
	p.armor=old[7]
	p.helmet=old[8]
	p.set_tool(old[5])
	game.supply(p,"已退款","refund")
func local_event(cue,_pack):
	if cue not in ["buy","refund"] or not game.me:return
	var p=game.me
	var saved=[]
	latest.clear()
	for id in DB.selectables(p):
		if id not in DB.KNIVES:latest.append(id)
	if p.armor:latest.append(DB.VEST)
	if p.helmet:latest.append(DB.HELMET)
	for id in latest:saved.append(DB.item(id).code)
	game.cfg.set_value("gear28","last",saved)
	game.cfg.save("user://settings.cfg")
func recommend(p):
	var left_cash=p.cash
	var group=[]
	var want=DB.AR47 if p.team==0 else DB.MX4
	for id in [DB.VEST,want,DB.V9,DB.HELMET,DB.SMOKE,DB.FLASH]:
		if not allowed(p,id) or DB.held(p,id):continue
		if id in DB.GUARDS and not Armor.cost(p,id):continue
		if DB.item(id).pocket==0 and (p.pack[0]>=0 or want in group):continue
		var amount=price(p,id)
		if left_cash>=amount:
			group.append(id)
			left_cash-=amount
	return group
func quick(action):
	if action=="undo":game.action(40);return
	var group=latest.duplicate() if action=="repeat" else recommend(game.me)
	if group.is_empty():game.ui.notice("没有需要补购的装备")
	for id in group:
		if not DB.held(game.me,id):game.action(100+id)
