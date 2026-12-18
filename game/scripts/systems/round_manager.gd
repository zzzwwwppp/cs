extends Node
const DEFAULTS=preload("res://rules/defaults.tres")
const TDM=preload("res://scripts/modes/team_deathmatch.gd")
const MODES=[TDM,preload("res://scripts/modes/elimination.gd"),preload("res://scripts/modes/free_for_all.gd"),preload("res://scripts/modes/domination.gd"),preload("res://scripts/modes/capture_flag.gd"),preload("res://scripts/modes/rotation.gd")]
var stats=preload('res://scripts/systems/statistics.gd').new()
var sites
var targets=preload("res://scripts/systems/targets.gd").new()
var bank=preload("res://scripts/systems/economy.gd").new()
var watch=preload("res://scripts/systems/spectator.gd").new()
var members={}
var game
var cfg=DEFAULTS.duplicate()
var mode
var state={}
var observers={}
var paused=false
var elapsed=0.
var sync_left=0.
var acting=false
var epoch=0
var last_kind=-1
func setup(owner_game):
	name="Competition"
	game=owner_game
	game.add_child(self)
	targets.ctx=self
	add_child(targets)
	watch.game=game
	stats.setup(self)
	clear()
func clear():
	targets.dispose()
	bank.reset()
	watch.reset()
	members.clear()
	mode=null
	paused=false
	elapsed=0.
	acting=false
	state={"phase":"waiting","time":0.,"round":1,"swapped":false,"overtime":false,"winner":0,"last":-1,"badge":"","history":[]}
func reset():
	clear()
	last_kind=-1
	observers.clear()
	cfg=DEFAULTS.duplicate()
func personal():return cfg.kind in [2,5]
func opponent(p,q):
	return p!=q and (personal() or p.team!=q.team)
func fighting():return not paused and state.phase=="live" and game.victor<0 and game.room.phase=="play"
func begin():
	cfg.normalize()
	game.economy=cfg.kind==1 and not cfg.free
	clear()
	game.arena.climate.restore(0)
	state.portal=0
	last_kind=cfg.kind
	epoch+=1
	sites=load("res://rules/zone%d.tres"%game.map_id)
	state.phase="live"
	mode=MODES[cfg.kind].new()
	mode.init(self)
	stats.begin()
	for p in game.players.values():
		p.buy_window=-1.
		if observers.has(p.uid):wait_next(p)
		else:
			admit(p)
			cfg.apply_kit(p)
	mode.start()
	for p in game.players.values():game.supply(p)
	acting=true
	sync_left=0
	share()
func drop(p):
	if mode and game.server:mode.departed(p)
	observers.erase(p.uid)
func join(p):
	if not mode or not game.server or game.room.phase!="play" or game.victor>=0:return
	if cfg.kind!=1 or state.phase=="buy":admit(p)
	mode.spawn(p)
func tick(dt):
	if paused:return
	if game.server and mode:
		elapsed+=dt
		mode.tick(dt)
		stats.tick(dt)
		sync_left-=dt
		if sync_left<=0:
			sync_left=.5
			share()
	elif not game.server:
		state.time=maxf(0,state.time-dt)
func point(p,victim):
	if game.economy:
		if cfg.kind==1:bank.grant(p,cfg.performance)
		else:p.cash+=game.reward
	stats.point(p,victim)
	if mode:mode.point(p,victim)
func finish(team,who=0):
	if game.victor>=0:return
	game.victor=team
	state.winner=who
	state.phase="end"
	stats.award()
	share()
	game.finish()
	if not game.solo:game._publish(true)
func share():
	if not game.server or game.solo or game.squad.human_count()<2:return
	replicate.rpc(game.stage,epoch,cfg.pack(),state,paused,elapsed,observers,members)
@rpc("authority","call_remote","reliable")
func replicate(stage:int,token:int,settings:Dictionary,data:Dictionary,stop:bool,clock:float,watchers:Dictionary,played:Dictionary):
	if stage!=game.stage:return
	if epoch!=token or sites==null:
		targets.dispose()
		sites=load("res://rules/zone%d.tres"%game.map_id)
	epoch=token
	var prev=state.phase
	cfg.apply(settings)
	if data.has("portal"):game.arena.climate.restore(data.portal)
	state=data
	paused=stop
	elapsed=clock
	observers=watchers
	members=played
	if prev!=state.phase:transition()
	acting=state.phase not in ["waiting","end"]
func participant(p):return p.uid in members and p.uid not in observers
func admit(p):
	if not observers.has(p.uid) and not members.has(p.uid):members[p.uid]=elapsed
func wait_next(p):
	p.hp=0
	p.respawn=0
	p.alive(false)
func respawn(p,shield=1.2,order=-1):
	stats.clear_life(p)
	game.next_life+=1
	var side=1-p.team if state.swapped else p.team
	var pos=game.spawn_point(side,order if order>=0 else p.deaths)
	if personal():
		pos=mode.choose_spawn(p)
		side=int(pos.z<0)
	p.spawn(pos,game.next_life,shield)
	cfg.apply_kit(p)
	p.rotation.y=PI if side==1 else 0.
	game.supply(p)
func notify_phase():
	transition()
	share()
	if not game.solo:game._publish(true)
func transition():
	if not game.me:return
	game.tap=false
	game.jump=false
	game.me.cancel_aim()
	if state.phase in ["buy","live","half","break"]:
		watch.reset()
		if game.ui.page in ["shop"]:game.ui.open("play")
func hud(ui):
	var t=ceili(state.time)
	var count=[0,0]
	for p in game.players.values():
		if p.hp>0:count[p.team]+=1
	ui.label(640,43,"第 %d 回合"%state.round,14,ui.MUTED,ui.bold,true)
	ui.label(640,69,"%02d:%02d"%[t/60,t%60],21,ui.MILK,ui.display,true)
	var title={"buy":"购买阶段    B 补给","warmup":"热身","half":"中场换边","break":"回合结束"}.get(state.phase,"加时赛" if state.overtime else ("赛点" if game.score.max()>=cfg.need-1 else "存活人数"))
	ui.rect(478,92,324,32,Color(ui.INK,.91))
	ui.label(640,114,title,16,ui.GOLD,ui.bold,true)
	for side in 2:ui.label(507+side*266,114,str(count[side]),17,ui.TEAM[side].lightened(.35),ui.bold,true)
	if state.phase in ["break","half"]:
		ui.rect(384,209,512,118,Color(ui.INK,.94))
		var headline="半场换边    /    经济重置" if state.phase=="half" else ("本回合平局" if state.last<0 else ui.SIDE[state.last]+"赢得回合")
		ui.label(640,259,headline,29,ui.GOLD,ui.bold,true)
		ui.label(640,301,("MVP   "+state.badge+"     " if state.badge and state.phase=="break" else "")+"倒计时 %d"%t,18,ui.MILK,ui.bold,true)
func ranked():
	var rows=game.players.values().filter(func(p):return p.uid not in observers)
	rows.sort_custom(func(a,b):
		if a.kills!=b.kills:return a.kills>b.kills
		if a.deaths!=b.deaths:return a.deaths<b.deaths
		return a.uid>b.uid)
	return rows
func individual_hud(ui):
	var rows=ranked()
	if not rows:return
	var p=game.me
	ui.rect(464,18,352,68,Color(ui.INK,.98))
	ui.rect(464,18,5,68,ui.GOLD)
	ui.label(483,47,"#%d    %s"%[rows.find(p)+1,cfg.NAMES[cfg.kind]],17,ui.MILK,ui.bold)
	ui.label(482,73,"领先   "+rows.front().nick,15,ui.GOLD,ui.bold,false,200)
	if cfg.kind==5 and state.has("order"):
		var level=mini(state.order.size()-1,p.kills/cfg.per_level)
		var note="最后一级" if level==state.order.size()-1 else "下一级   "+game.DB.item(state.order[level+1]).title
		ui.rect(464,91,352,35,Color(ui.INK,.92))
		ui.label(640,115,"等级 %d / %d     "%[level+1,state.order.size()]+note,17,ui.GOLD,ui.bold,true)
	var t=ceili(state.time)
	ui.label(748,49,"%d / %d"%[p.kills,cfg.goal()],21,ui.MINT,ui.display,true)
	ui.label(748,73,"%02d:%02d"%[t/60,t%60] if t else "首位 %d"%rows.front().kills,15,ui.MUTED,ui.bold,true)
func won(p):
	return p.uid==state.winner if personal() else p.team==game.victor
func announce(message):
	notice(message)
	if not game.solo:notice.rpc(message)
@rpc("authority","call_remote","reliable")
func notice(message:String):
	game.ui.notice(message)
	game.sound.speak(message)
func objective(p):
	stats.row(p).points+=1
	if game.economy:bank.grant(p,cfg.objective)
func bot_goal(p):
	if mode:return mode.goal(p)
	return null
