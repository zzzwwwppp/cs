extends "res://scripts/modes/mode_base.gd"
var credit=0.
const RADIUS=2.65
func start():
	s.zones=[]
	for pos in ctx.sites.zones:
		s.zones.append({"pos":pos,"owner":-1,"by":-1,"progress":0.,"blocked":false})
func tick(dt):
	for i in 3:
		var zone=s.zones[i]
		var mask=0
		for p in game.players.values():
			if p.hp>0 and p.position.distance_squared_to(zone.pos)<RADIUS*RADIUS and absf(p.position.y-zone.pos.y)<1.6:
				mask|=1<<p.team
		zone.blocked=mask==3
		if zone.blocked:continue
		var side=mask-1
		if side<0 or side==zone.owner or (side!=zone.by and zone.progress>0.):
			zone.progress=maxf(0,zone.progress-dt*.5)
			if not zone.progress:zone.by=-1
			continue
		zone.by=side
		zone.progress+=dt/3.
		if zone.progress>=1.:
			zone.owner=side
			zone.progress=0.
			zone.by=-1
			ctx.announce(["红队","蓝队"][side]+"占领了 "+"ABC"[i]+" 点")
			for p in game.players.values():
				if p.hp>0 and p.team==side and p.position.distance_to(zone.pos)<RADIUS:
					ctx.objective(p)
			ctx.share()
	credit+=dt
	if credit>=1.:
		credit-=1.
		for z in s.zones:
			if z.owner>=0:game.score[z.owner]+=1
		if game.score.max()>=cfg.control and game.score[0]!=game.score[1]:
			var winner=game.score.find(game.score.max())
			game.score[winner]=maxi(cfg.control,game.score.min()+1)
			finish(winner)
func goal(p):
	var index=posmod(abs(p.uid)/2,3)
	for n in 3:
		var z=s.zones[(index+n)%3]
		if z.owner!=p.team or z.by>=0:return z.pos
	return s.zones[index].pos
