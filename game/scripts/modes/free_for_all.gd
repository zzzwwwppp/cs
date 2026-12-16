extends "res://scripts/modes/mode_base.gd"

func start():
	s.time=float(cfg.limit)
	for p in game.players.values():
		if ctx.participant(p):spawn(p)
func spawn(p):
	ctx.respawn(p,1.2)
func tick(dt):
	if cfg.limit<=0:return
	s.time=maxf(0,s.time-dt)
	if s.time<=0:
		var top=ctx.ranked()
		if top:finish(top[0].team,top[0].uid)
func point(p,_victim):
	if p.kills>=cfg.personal:finish(p.team,p.uid)

func choose_spawn(p):
	# Sample known spawn rows on both sides and prefer space away from occupied spots.
	var positions=[]
	for z in [-24.,24.]:
		for x in [0.,13.9,-13.9,4.2,-4.2,9.2,-9.2]:
			var pos=Vector3(x,.08,z)
			var nearest=1e4
			for other in game.players.values():
				if other!=p and other.hp>0:nearest=minf(nearest,other.position.distance_squared_to(pos))
			positions.append([sqrt(nearest)+randf_range(0.,2.),pos])
	positions.sort_custom(func(a,b):return a[0]>b[0])
	return positions.front()[1]
