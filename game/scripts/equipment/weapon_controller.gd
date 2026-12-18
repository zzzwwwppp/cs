extends RefCounted
enum {IDLE,MOVING,FIRING,RECOVERING,RELOADING,SWITCHING,SCOPED,INSPECTING,EMPTY}
static func update(p,dt):
	p.heat=maxf(0.,p.heat-dt/p.spec.recovery)
	p.attack_timer=maxf(0.,p.attack_timer-dt)
	if p.reload_left>0:return RELOADING
	if p.draw_time>0:return SWITCHING
	if p.inspect>0:return INSPECTING
	if p.attack_timer>0:return FIRING
	if p.spec.firearm() and not p.ammo[p.slot]:return EMPTY
	if p.heat>.01:return RECOVERING
	if p.aim:return SCOPED
	return MOVING if p.speed>.15 else IDLE
static func animate(p,heavy):
	p.heavy=heavy
	p.inspect=0
	p.recoil=1.
	if p.spec.melee():
		p.attack_timer=.67 if heavy else .36
		p.use_time=p.attack_timer
	else:
		p.heat=minf(2.,p.heat+.64)
		p.attack_timer=minf(.095,p.spec.interval*.72)
static func direction(p,forward,pace,duck,aim):
	var width=p.spec.spread*(p.heat+minf(1.8,pace*.175))
	if duck:width*=.63
	if aim:width*=.34
	var offset=Vector2.from_angle(randf()*TAU)*sqrt(randf())*width
	var axes=Basis.looking_at(forward)
	return (forward+axes.x*offset.x+axes.y*offset.y).normalized()
static func sweep(g,p,start,forward):
	# A short arc clipped against scenery on every sample. Resolve one contact per swing.
	var best={}
	for offset in [0.,-.12,.12,-.235,.235]:
		var ray=forward.rotated(Vector3.UP,offset)
		var h=g.hitboxes.trace(g,p,start,ray,p.spec.distance)
		if not offset:best=h
		if h.has("zone") and (not best.has("zone") or h.distance<best.distance):best=h
	return best
