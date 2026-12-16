extends RefCounted
# Server keeps receipts and reconstructs inventory on refunds.
var ctx
var game
var receipts={}
var losses=[0,0]
var history=[]
var latest=[]
var favorite=[]
func setup(c):
	ctx=c
	game=c.game
	favorite=game.cfg.get_value("market","favorite",[])
func reset():
	receipts.clear()
	losses=[0,0]
	history.clear()
	latest.clear()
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
func buy(p,id):
	var item=game.DB.item(id)
	if game.economy:
		if left(p)<=0:
			game.supply(p,"购买时间已结束")
			return false
		if p.pack[item.pocket]==id and p.ammo[id]>=item.capacity:
			game.supply(p,"已持有，数量已满")
			return false
		if p.cash<item.price:
			game.supply(p,"余额不足")
			return false
		if ctx.cfg.kind==1:
			if not receipts.has(p.uid):receipts[p.uid]=[]
			var stack=receipts[p.uid]
			if stack.size()>=32:return false
			stack.append([p.life,p.pack.duplicate(),p.ammo.duplicate(),p.cash,p.preferred,p.slot])
		p.cash-=item.price
	p.pack[item.pocket]=id
	p.ammo[id]=item.capacity
	if item.pocket==0:p.preferred=id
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
	p.set_tool(old[5])
	game.supply(p,"已退款","refund")
func local_event(cue,pack):
	if cue not in ["buy","refund"]:return
	latest=pack.duplicate()
	var names=PackedStringArray()
	for id in latest:
		if id>=0 and id!=22:names.append(game.DB.item(id).title)
	history.push_front(("撤销  " if cue=="refund" else "购入  ")+" / ".join(names))
	if history.size()>8:history.pop_back()
func recommend(p):
	if not game.economy:return [0,3,16,20]
	for group in [[9,16,20],[0,20],[1,16],[4],[5],[20],[16],[19]]:
		var cost=0
		for id in group:
			if id not in p.pack:cost+=game.DB.item(id).price
		if cost>0 and cost<=p.cash:return group
	return []
func quick(action):
	var p=game.me
	if action=="savekit":
		favorite=p.pack.duplicate()
		game.cfg.set_value("market","favorite",favorite)
		game.cfg.save("user://settings.cfg")
		game.ui.notice("已保存个人预设")
		return
	if action=="undo":
		game.action(40)
		return
	var group=latest if action=="repeat" else favorite if action=="preset" else recommend(p)
	var count=0
	for id in group.duplicate():
		if id>=0 and id<24 and id!=22 and id not in p.pack:
			count+=1
			game.action(100+id)
	if not count:game.ui.notice("没有需要补购的装备")
func draw(ui):
	var p=game.me
	var span=ctx.cfg.buy if ctx.cfg.kind==1 else game.buy_seconds
	ui.rect(79,575,1121,5,ui.LINE)
	ui.rect(79,575,1121*clampf(left(p)/maxf(1.,span),0,1) if game.economy else 1121,5,ui.MINT)
	var rec=recommend(p)
	var tips=PackedStringArray()
	for id in rec:tips.append(game.DB.item(id).title)
	ui.label(82,608,"推荐   "+(" / ".join(tips) if tips else "暂无可补购项"),15,ui.MINT,ui.bold,false,438)
	if history:ui.label(592,608,history[0],15,ui.MUTED,ui.font,false,592)
	for i in 6:
		var cmd=["recommend","repeat","savekit","preset","undo","ledger"][i]
		ui.button(cmd,["快速购买","重复上次","收藏配置","购买预设","撤销购买","购买历史"][i],78+i*188,649,176,39,i==0)
	if ui.ledger:
		ui.rect(682,149,518,416,ui.INK)
		ui.label(706,192,"购买记录   /   最近 8 次",21,ui.GOLD,ui.bold)
		for i in history.size():ui.label(706,238+38*i,history[i],17,ui.MILK,ui.font,false,465)
