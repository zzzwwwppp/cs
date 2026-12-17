extends "res://scripts/modes/mode_base.gd"
var initial={}
var last_half=false
func start():
	game.economy=true
	if cfg.warmup>0:
		s.phase="warmup"
		s.time=float(cfg.warmup)
	else:new_round(true)
func spawn(p):
	p.cash=mini(cfg.start,cfg.ceiling)
	p.basic_kit()
	if s.phase not in ["buy","warmup"]:
		ctx.wait_next(p)
	else:
		ctx.respawn(p,0.)
func new_round(reset=false):
	game.field.reset()
	game.arena.climate.restore(0)
	s.portal=0
	game.effects.reset()
	ctx.bank.receipts.clear()
	if reset:ctx.bank.losses=[0,0]
	s.phase="buy"
	s.time=float(cfg.buy)
	game.buy_left=s.time
	initial.clear()
	var counts=[0,0]
	for p in game.players.values():
		if ctx.observers.has(p.uid):ctx.wait_next(p);continue
		if reset or p.hp<=0:p.basic_kit()
		if reset:p.cash=mini(cfg.start,cfg.ceiling)
		initial[p.uid]=p.kills
		ctx.respawn(p,0.,counts[p.team])
		counts[p.team]+=1
		ctx.admit(p)
		if p.uid<0:
			for id in ctx.bank.recommend(p):
				if id not in p.pack:game._equip(p,100+id)
			game._equip(p,p.preferred)
		game.supply(p)
	ctx.notify_phase()
func survivors():
	var count=[0,0]
	var health=[0,0]
	for p in game.players.values():
		if p.hp>0 and not ctx.observers.has(p.uid):
			count[p.team]+=1
			health[p.team]+=p.hp
	return [count,health]
func decide():
	var result=survivors()
	for values in result:
		if values[0]!=values[1]:return int(values[1]>values[0])
	return -1
func point(_p,_victim):
	check_elimination()
func check_elimination():
	if s.phase=="live" and survivors()[0].min()==0:resolve(decide())
func resolve(side):
	if s.phase!="live":return
	s.phase="break"
	s.time=5.
	s.last=side
	if side>=0:game.score[side]+=1
	var best=null
	var value=-1
	for p in game.players.values():
		if not initial.has(p.uid) or p.team!=side:continue
		var rank=(p.kills-initial[p.uid])*1000+p.hp
		if rank>value:
			value=rank
			best=p
	if best:ctx.stats.row(best).mvps+=1
	s.badge=best.nick if best else ""
	s.history.append(side)
	ctx.stats.curve()
	ctx.bank.payout(side)
	if cfg.need>1 and cfg.overtime and game.score==[cfg.need-1,cfg.need-1]:s.overtime=true
	ctx.notify_phase()
func tick(dt):
	s.time=maxf(0.,s.time-dt)
	match s.phase:
		"warmup":
			if s.time<=0:new_round(true)
		"buy":
			game.buy_left=s.time
			if s.time<=0:
				s.phase="live"
				s.time=float(cfg.seconds)
				ctx.bank.receipts.clear()
				ctx.notify_phase()
		"live":
			check_elimination()
			if s.time<=0:resolve(decide())
		"break":
			if s.time>0:return
			if game.score.max()>=cfg.need and (not s.overtime or abs(game.score[0]-game.score[1])>=2):
				finish(game.score.find(game.score.max()))
				return
			if cfg.swap and not last_half and s.round==cfg.need-1:
				s.swapped=true
				last_half=true
				s.phase="half"
				s.time=3.
				ctx.notify_phase()
			else:
				s.round+=1
				new_round()
		"half":
			if s.time<=0:
				s.round+=1
				new_round(true)
