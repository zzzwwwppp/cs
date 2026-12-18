extends "res://scripts/modes/free_for_all.gd"
func start():
	s.order=game.DB.GUNS.duplicate()
	if cfg.randomize:s.order.shuffle()
	s.time=0.
	for p in game.players.values():
		if ctx.participant(p):spawn(p)
func tick(_dt):pass
func assign(p):
	var id=s.order[mini(s.order.size()-1,p.kills/cfg.per_level)]
	var item=game.DB.item(id)
	p.pack=[-1,-1,p.knife,-1,-1]
	p.spares[id]=item.reserve
	p.pack[item.pocket]=id
	p.ammo[id]=item.capacity
	p.preferred=id
	p.reload_left=0.
	p.set_tool(id)
	game.supply(p)
func spawn(p):
	ctx.respawn(p,1.2)
	assign(p)
func point(p,_victim):
	if p.kills>=cfg.goal():finish(p.team,p.uid)
	elif p.kills%cfg.per_level==0:assign(p)
