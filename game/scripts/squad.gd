extends Node
# Only the host owns agents. Negative roster ids never address ENet peers.
const NAMES=["风铃","栖木","潮声","海棠","松子","灯塔","夏至","薄荷","千帆","云杉","南风","雪狐","蓝鲸","星轨","飞鱼","远山"]
const LEVELS=["简单","普通","困难","专家"]
const HIGH=[Vector3(19.5,2.4,1),Vector3(8.3,2.9,1),Vector3(3.65,3.35,1),Vector3(-10,2.74,5),Vector3(4.1,3.7,1)]
var game
var brains={}
var desired=0
var level=1
var serial=0
var offline=false
var quiet=false
var route_test=false
var measure_us=0
var steps=0
var recoveries=0
var rng=RandomNumberGenerator.new()
func clear():
	brains.clear()
	desired=0
	offline=false
	route_test=false
	quiet=false

func human_count()->int:
	return game.players.size()-brains.size()

func balance()->int:
	if game.contest.cfg.party==2:return 1
	var count=[0,0]
	for p in game.players.values():
		if not game.contest.observers.has(p.uid):count[p.team]+=1
	return 0 if count[0]<=count[1] else 1

func remove_one(team: int=-1):
	if brains.is_empty():return
	var which=brains.keys().back()
	for key in brains:
		if game.players[key].team==team:which=key
	brains.erase(which)
	game.disappear(which)
	if not game.solo:game.disappear.rpc(which)

func vacancy():
	if game.players.size()>=game.contest.cfg.cap and brains.size():remove_one(1-balance())

func resize(count:int):
	if not game.server:return
	desired=clampi(human_count()+count,human_count(),game.contest.cfg.cap) if count>0 else 0
	fill()

func fill():
	if not game.server:return
	var need=mini(game.contest.cfg.cap,maxi(human_count(),desired))
	while game.players.size()>need and brains.size():remove_one(1-balance())
	while game.players.size()<need:
		var team=balance()
		serial+=1
		var key=-serial
		var choices=NAMES.duplicate()
		for other in game.players.values():choices.erase(other.nick)
		var label=choices[rng.randi_range(0,choices.size()-1)]
		var pos=game.spawn_point(team,game.players.size()/2)
		game.next_life+=1
		game.appear(key,label,team,pos,game.next_life)
		var p=game.players[key]
		var agent=NavigationAgent3D.new()
		p.add_child(agent)
		agent.path_desired_distance=.58
		agent.target_desired_distance=.72
		agent.path_max_distance=2.1
		agent.radius=.39
		agent.height=1.84
		agent.path_height_offset=.08
		brains[key]={"agent":agent,"scan":.019*posmod(serial,8),"seen":0,"fire_in":0.,"blind":0.,"stuck":0.,"life":-1,"error":Vector2.ZERO,"last":pos,"goal":pos,"memory":0.,"check":.7,"route":0,"turn":0.}
		if not game.solo:
			game.appear.rpc(key,label,team,pos,game.next_life)
		game.contest.join(p)
	if not game.solo and human_count()>1:game._publish(true)

func walk_to(p,b,point:Vector3):
	b.goal=point
	b.agent.target_position=point
	b.route+=1

func patrol(p,b):
	var sign_=1 if p.team==0 else -1
	if game.contest.state.swapped:sign_=-sign_
	var dest=Vector3(rng.randf_range(-10,10),0,sign_*rng.randf_range(-14.,3.))
	if b.route==0 and posmod(-p.uid,4)==0:
		dest=HIGH[game.map_id]
	elif b.route>0:
		dest=Vector3(rng.randf_range(-16.,16.),0,rng.randf_range(-20.,20.))
	var map=b.agent.get_navigation_map()
	walk_to(p,b,NavigationServer3D.map_get_closest_point(map,dest))

func visible_enemy(p,q)->bool:
	if q.hp<=0 or not game.contest.opponent(p,q):return false
	var a=p.eye()
	var target=q.position+Vector3.UP*(.91 if q.duck else 1.28)
	var d=target-a
	if d.length_squared()>1764. or p.look_direction().dot(d.normalized())<.43:return false
	for key in game.field.entries:
		var cloud=game.field.entries[key]
		if cloud.phase==1 and cloud.id==game.DB.SMOKE:
			if Geometry3D.get_closest_point_to_segment(cloud.pos,a,target).distance_to(cloud.pos)<game.DB.item(game.DB.SMOKE).radius:return false
	var query=PhysicsRayQueryParameters3D.create(a,target,3,[p.get_rid()])
	return game.get_world_3d().direct_space_state.intersect_ray(query).get("collider")==q

func observe(p,b):
	var nearest=1e8
	var choice=null
	for id in game.players:
		var q=game.players[id]
		if not visible_enemy(p,q):continue
		var r=p.position.distance_squared_to(q.position)
		if r<nearest:
			nearest=r
			choice=q
	if choice==null:
		b.seen=0
		return
	if b.seen!=choice.uid:
		b.fire_in=[.58,.38,.245,.17][level]+rng.randf_range(.02,.18)
	b.seen=choice.uid
	b.focus=choice.position+Vector3.UP*(.91 if choice.duck else 1.28)
	b.memory=1.4
	b.error=Vector2(rng.randfn(),rng.randfn())*[.064,.038,.023,.013][level]
	if (p.spec.melee() or game.contest.cfg.kind not in [3,4] and nearest>65.) and b.goal.distance_squared_to(choice.position)>7.:
		walk_to(p,b,choice.position)

func tick(dt):
	if quiet or brains.is_empty():return
	var start=Time.get_ticks_usec()
	for key in brains:
		if not game.contest.fighting():break
		var p=game.players.get(key)
		if p==null or p.hp<=0:continue
		var b=brains[key]
		var agent:NavigationAgent3D=b.agent
		if NavigationServer3D.map_get_iteration_id(agent.get_navigation_map())==0:continue
		if b.life!=p.life:
			b.fire_in=0.
			b.error=Vector2.ZERO
			b.life=p.life
			b.seen=0
			b.route=0
			b.memory=0.
			b.blind=0.
			b.last=p.position
			b.stuck=0.
			b.check=.75
			if not route_test:
				patrol(p,b)
				var cfg=game.contest.cfg
				if not cfg.kind in [1,5] and not cfg.loadout:
					var id=game.DB.GUNS[posmod(-p.uid+p.deaths,game.DB.GUNS.size())]
					if game.contest.bank.allowed(p,id):
						p.pack[game.DB.item(id).pocket]=id
						p.preferred=id
						p.set_tool(id)
					if posmod(key,3)==0 and not game.DB.count(p):game._equip(p,100+game.DB.THROWS[posmod(-key+p.deaths,game.DB.THROWS.size())])
				b.toss=0.
		b.scan-=dt
		b.fire_in-=dt
		b.blind-=dt
		b.memory-=dt
		if b.blind>0:
			b.seen=0
			b.memory=0.
		elif b.scan<=0 and not route_test:
			b.scan=.135+rng.randf_range(0,.034)
			observe(p,b)
		var goal=game.contest.bot_goal(p) if not route_test else null
		if goal!=null and b.goal.distance_squared_to(goal)>.8:walk_to(p,b,goal)
		var waypoint=agent.get_next_path_position()
		if agent.is_navigation_finished() and not route_test and not b.seen and goal==null:
			patrol(p,b)
		var move=waypoint-p.position
		move.y=0.
		move=move.normalized()
		if (route_test or goal!=null) and agent.is_navigation_finished():move=Vector3.ZERO
		var look=move
		if b.memory>0 and not route_test:
			look=p.eye().direction_to(b.focus)
			if p.spec.melee() and b.seen:move=Vector3(look.x,0,look.z).normalized()
			if (goal==null or p.spec.melee()) and b.seen and p.eye().distance_to(b.focus)<(1.5 if p.spec.melee() else 8.):
				move=Vector3.ZERO
		var turn=[2.65,3.6,4.9,6.2][level]*dt
		var angle=atan2(-look.x,-look.z)+b.error.x if look.length_squared()>.01 else p.rotation.y
		p.rotation.y=rotate_toward(p.rotation.y,angle,turn)
		p.pitch=move_toward(p.pitch,clampf(asin(clampf(look.y,-1.,1.))+b.error.y,-1.4,1.4),turn)
		if b.seen and b.fire_in<=0 and b.blind<=0 and p.look_direction().dot(look)>.986:
			var distance=p.eye().distance_to(b.focus)
			if game.victor<0 and (not p.spec.melee() or distance<p.spec.distance):
				if not b.toss and p.spec.firearm() and game.DB.count(p) and distance>7. and distance<14.:
					game._equip(p,game.DB.next_throw(p))
					b.toss=1.
				else:game._fire(p,p.spec.melee() and rng.randf()<.3)
		b.check-=dt
		if b.check<=0:
			b.check=.65
			if move.length_squared()>.5 and b.last.distance_to(p.position)<.32:
				b.stuck+=1.
				agent.target_position=b.goal
				if b.stuck>=2 and not route_test:
					patrol(p,b)
					b.stuck=0.
					recoveries+=1
			else:b.stuck=0.
			b.last=p.position
		if b.stuck>0:
			move=move.rotated(Vector3.UP,1.1 if posmod(key,2)==0 else -1.1)
		var pace=5.45 if not b.seen else 3.85
		if game.contest.cfg.kind==4:
			var carrying=game.contest.state.flags[1-p.team].carrier==p.uid
			if carrying or not b.seen or posmod(key,3)!=0:pace=8.5
		pace*=p.spec.speed
		if b.blind>0:pace=1.3
		var prev=p.position
		p.velocity.x=move_toward(p.velocity.x,move.x*pace,48.*dt)
		p.velocity.z=move_toward(p.velocity.z,move.z*pace,48.*dt)
		p.velocity.y=-.5 if p.is_on_floor() else p.velocity.y-(12 if game.contest.cfg.low_gravity else 22)*dt
		p.move_and_slide()
		p.speed=Vector2(p.position.x-prev.x,p.position.z-prev.z).length()/dt if p.is_on_floor() else 0.
		if p.position.y< -4.2:
			p.position=game.spawn_point(p.team,0)
			p.velocity=Vector3.ZERO
			recoveries+=1
	measure_us+=Time.get_ticks_usec()-start
	steps+=1
