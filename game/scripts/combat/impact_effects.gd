extends RefCounted
enum Surface {CONCRETE,BRICK,STONE,METAL,WOOD,GLASS,SAND,SNOW,ICE,WATER,PLASTIC}
const PALETTE=["b5b0a5","c46b49","d1bfa3","ffbb49","dc9450","92ebfc","e9bd75","f4fbff","79cdff","5dc7ec","7d91a9"]
# width, length, speed, lifespan
const FX=[[.03,.044,2.,.29],[.032,.055,2.3,.33],[.042,.04,1.8,.31],[.011,.14,5.7,.14],[.019,.092,3.,.39],[.012,.091,3.7,.44],[.063,.062,1.6,.25],[.052,.043,1.7,.4],[.032,.067,3.3,.36],[.026,.092,2.9,.39],[.024,.034,2.5,.26]]
static func resolve(g,hit,dir):
	var body=hit.collider
	if body.has_meta("portal"):
		var gate=g.arena.climate.gates[body.get_meta("portal")]
		return Surface.GLASS if gate.glass else Surface.METAL
	if not body.has_meta("materials27"):return 0
	var kind=body.get_meta("materials27")[hit.shape]
	if kind==-1:
		# Optical continuation over the pier's invisible perimeter. Never a second damage ray.
		if dir.y<-.02:
			var distance=(-1.33-hit.position.y)/dir.y
			if distance>0 and distance<100:
				hit.position+=dir*distance
				hit.normal=Vector3.UP
				return Surface.WATER
		hit.normal=Vector3.ZERO
	return kind
static func emit(pool,at,n,kind,broken=false):
	var c=Color(PALETTE[kind])
	var cfg=FX[kind]
	var basis=Basis(Quaternion(Vector3.UP,n.normalized()))
	if kind==Surface.WATER:
		var ring=pool.borrow(3,at+n*.016,c,.47)
		ring.basis=basis.scaled_local(Vector3(.09,.16,.09))
	elif not broken:
		var mark=pool.borrow(2,at+n*.003,c.darkened(.69),3.4)
		mark.basis=basis.scaled_local(Vector3(.088,.001,.088))
		if kind in [5,8]:
			for j in 4:
				var frame=basis*Basis(Vector3.UP,j*1.59+randf_range(-.3,.3))
				var crack=pool.borrow(2,at+n*.004+frame.x*.076,c,1.25)
				crack.basis=frame.scaled_local(Vector3(.118,.0007,.006))
	for i in 4+pool.quality*2:
		var v=(basis*Vector3(randf_range(-1.,1.),randf_range(.34,1.),randf_range(-1.,1.))).normalized()*cfg[2]*randf_range(.6,1.33)
		var chip=pool.borrow(1,at+n*.015,c.lerp(Color.WHITE,randf()*.5),cfg[3]*randf_range(.62,1.2))
		chip.basis=Basis(Quaternion(Vector3.UP,v.normalized())).scaled_local(Vector3(cfg[0],cfg[1],cfg[0]))
		chip.set_meta("v",v)
		chip.set_meta("fade",kind in [0,6,7,9])
