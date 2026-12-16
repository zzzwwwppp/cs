extends "res://scripts/modes/mode_base.gd"
func start():
	s.flags=[]
	for i in 2:s.flags.append({"home":true,"carrier":0,"left":0.,"pos":ctx.sites.bases[i]})
func home(i):
	var f=s.flags[i]
	f.home=true
	f.carrier=0
	f.left=0.
	f.pos=ctx.sites.bases[i]
func drop(p):
	for i in 2:
		var f=s.flags[i]
		if f.carrier!=p.uid:continue
		f.carrier=0
		f.pos=p.position
		f.left=15.
		ctx.announce(["红旗","蓝旗"][i]+"掉落")
		ctx.share()
func point(_p,victim):drop(victim)
func departed(p):
	if s.has("flags"):drop(p)
func tick(dt):
	for i in 2:
		var f=s.flags[i]
		var runner=game.players.get(f.carrier)
		if runner:
			if runner.hp<=0:drop(runner);continue
			if runner.position.distance_to(ctx.sites.bases[runner.team])<2.:
				var side=runner.team
				home(i)
				game.score[side]+=1
				ctx.objective(runner)
				ctx.announce(runner.nick+"  夺旗得分")
				ctx.share()
				if game.score[side]>=cfg.flags:
					finish(side)
					return
			continue
		if not f.home:
			f.left-=dt
			if f.left<=0:
				home(i)
				ctx.announce(["红旗","蓝旗"][i]+"自动归位")
				ctx.share()
				continue
		for p in game.players.values():
			if p.hp<=0 or p.position.distance_to(f.pos)>1.58:continue
			if p.team==i:
				if f.home:continue
				home(i)
				ctx.announce(p.nick+"  归还己方旗帜")
			else:
				f.home=false
				f.carrier=p.uid
				f.left=0.
				p.protection=0.
				ctx.announce(p.nick+"  取得"+["红旗","蓝旗"][i])
			ctx.share()
			break
# Commit to a lane until it has been crossed. Re-evaluating by Z alone
# makes agents turn around at the edge of the junction.
var legs={}
func via(p,returning,target):
	var key=p.life*2+int(returning)
	var leg=legs.get(p.uid)
	if not leg or leg.key!=key:
		var flank=posmod(p.deaths+abs(p.uid)/2,4)
		var lane=p.team*2 if flank<3 else 1
		if returning:lane=2*p.team
		leg={"key":key,"point":ctx.sites.zones[lane],"past":false}
		legs[p.uid]=leg
	var sign_=1 if p.team==0 else -1
	if returning:sign_=-sign_
	if (p.position.z-leg.point.z)*sign_<-1. or p.position.distance_to(leg.point)<3.:leg.past=true
	return target if leg.past else leg.point
func goal(p):
	var own=s.flags[p.team]
	var enemy=s.flags[1-p.team]
	if enemy.carrier==p.uid:return via(p,true,ctx.sites.bases[p.team])
	if not own.home and own.carrier==0 and posmod(p.uid,3)!=0:return own.pos
	if enemy.carrier:
		var runner=game.players.get(enemy.carrier)
		if runner and posmod(abs(p.uid)/2,2)==0:return runner.position
		return ctx.sites.bases[p.team]
	return via(p,false,enemy.pos) if enemy.home else enemy.pos
