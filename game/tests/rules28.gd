extends SceneTree
const DB=preload("res://scripts/catalog.gd")
var g
var bad=0
func _initialize():run.call_deferred()
func check(v,t):
	print("PASS " if v else "FAIL ",t)
	if not v:bad+=1
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	var c=g.contest.cfg
	c.party=1
	c.target=2
	c.full_guard=true
	c.loadout=4
	c.fixed=DB.GUNS.find(DB.S56)
	g.skirmish(9,1)
	g.squad.quiet=true
	var p=g.me
	var enemy=g.players.values()[1]
	check(g.players.size()==2 and p.slot==DB.S56 and enemy.slot==p.slot and p.helmet and enemy.armor,"1v1 fixed gear")
	g.action(100+DB.H50)
	g.action(31)
	check(p.slot==DB.S56,"fixed constraints")
	c.quick_spawn=true
	c.no_guard=true
	c.health=145
	c.low_gravity=true
	c.loadout=1
	g.rematch(true)
	check(p.spec.melee() and enemy.spec.melee() and not p.armor and not p.helmet and p.hp==145 and c.wait_time()==1.,"rules")
	for i in 8:await physics_frame
	p.pose(Vector3(0,.01,22),0.,-.18,false,0.)
	enemy.pose(Vector3(0,.01,20.7),PI,0.,false,0.)
	enemy.protection=0.
	for i in 4:await physics_frame
	g._fire(p)
	var hp=enemy.hp
	g._fire(p)
	check(hp<145 and enemy.hp==hp,"arc hit once")
	p.cooldown=0.
	g._fire(p,true)
	check(enemy.hp<hp and p.heavy,"heavy")
	p.cooldown=0.
	var wall=StaticBody3D.new()
	g.add_child(wall)
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(2,3,.1)
	wall.add_child(shape)
	wall.position=Vector3(0,1,21.55)
	for i in 3:await physics_frame
	hp=enemy.hp
	g._fire(p,true)
	check(enemy.hp==hp,"wall blocks arc")
	wall.queue_free()
	c.loadout=2
	g.rematch(true)
	check(p.spec.kind==DB.Spec.Type.PISTOL and p.pack[0]<0,"pistol")
	c.loadout=3
	g.rematch(true)
	check(p.slot in DB.GUNS and enemy.slot in DB.GUNS,"random")
	c.loadout=0
	c.infinite_ammo=true
	g.rematch(true)
	p.ammo[p.slot]=0
	p.spares[p.slot]=0
	g.action(30)
	g._tick_status(p,6.)
	check(p.ammo[p.slot]==p.spec.capacity and p.spares[p.slot]==0,"infinite backup")
	g.leave()
	check(not g.contest.cfg.low_gravity and not g.contest.cfg.party,"defaults reset")
	g.room.host("轮换","")
	g.squad.resize(9)
	g.room.shuffle_teams()
	check(g.players.values().filter(func(q):return q.team==0).size()==5,"shuffle")
	g.contest.cfg.party=2
	g.room.balance()
	check(g.players.values().all(func(q):return q.team==int(q.uid<0)),"humans team")
	g.room.shuffle_teams(true)
	check(not g.contest.cfg.party,"human shuffle")
	g.leave()
	g.queue_free()
	for n in 18:await process_frame
	print("RULES ERRORS ",bad)
	quit(int(bad>0))
