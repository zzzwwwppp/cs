extends RefCounted
const Z=preload("res://scripts/combat/zones.gd")
const GOLD=Color("ffce55")
const BLUE=Color("50d6ff")
const RED=Color("ff6448")
const INK=Color("0a121e")
var confirmations=0
var last={}
var numbers={}
var timer=0.
var badge=0.
var broken=0.
var own_break=""
var report={}
var spectating=false
var life=-1
var low=false
func clear():
	timer=0.
	badge=0.
	broken=0.
	low=false
	numbers.clear()
	last={}
	report={}
	spectating=false
	life=-1
func sync(p):
	if p.life!=life:
		clear()
		life=p.life
func allowed(g):
	return g.ui.state.numbers>0 and (g.contest.cfg.kind!=1 or g.contest.cfg.match_numbers)
func confirm(g,e):
	sync(g.me)
	confirmations+=1
	last=e
	timer=.52
	if e.kill:badge=.86
	g.sound.combat.confirm(g.sound,e)
	if not allowed(g):return
	var key=e.victim
	var row=numbers.get(key)
	if not row or row.life!=e.life or row.age>.36:
		row={"life":e.life,"hp":0,"shield":0}
		numbers[key]=row
	row.age=0.
	row.hp+=e.loss
	row.shield+=e.absorbed
	row.at=e.position
	row.tint=RED if e.kill else GOLD if e.zone==0 else Color.WHITE
func injury(g,e):
	sync(g.me)
	g.ui.overlay.hurt(g.me,g.me.position+g.me.basis*e.direction)
	if e.helmet_break or e.armor_break:
		broken=1.2
		own_break="头盔破碎" if e.helmet_break else "护甲破碎"
		g.sound.combat.play(g.sound,"visor" if e.helmet_break else "shatter")
	if e.kill and e.has("report"):report=e.report
func tick(u,dt):
	var p=u.game.me
	if not p:return
	sync(p)
	timer=maxf(0,timer-dt)
	badge=maxf(0,badge-dt)
	broken=maxf(0,broken-dt)
	if numbers:
		for key in numbers.keys():
			numbers[key].age+=dt
			if numbers[key].age>u.state.number_ms*.001:numbers.erase(key)
	var warning=u.state.alert and p.hp>0 and p.hp<=30
	if warning and not low:u.game.sound.combat.play(u.game.sound,"low")
	low=warning
func caption(u,x,y,s,size,col):
	u.label(x+1,y+2,s,size,Color(INK,col.a*.88),u.bold,true)
	u.label(x,y,s,size,col,u.bold,true)
func marker(u,cfg):
	var age=.52-timer
	var head=last.zone==0
	var kill=last.kill and cfg.mark_kill
	var shield=last.absorbed>0 and cfg.mark_guard
	var life_time=.42 if kill else .34 if head else .26
	var a=1.-smoothstep(life_time*.36,life_time,age)
	var open=0. if cfg.reduce else 5.*smoothstep(0.,life_time,age)
	var tint=RED if kill else GOLD if head else Color.WHITE
	if a>0 and (kill or (cfg.mark_head if head else cfg.mark_normal) and (last.loss or head)):
		for i in 4:
			var v=Vector2.RIGHT.rotated(PI*.25+i*PI*.5)
			var start=v*(9+open)
			var end=v*((26 if kill else 19)+open)
			u.draw_line(start,end,Color(INK,a*.75),5.,true)
			u.draw_line(start,end,Color(tint,a),3.7 if kill else 2.3,true)
			if head and cfg.mark_head:u.draw_line(end+v*3,end+v*9,Color(GOLD,a),2.7,true)
	var fade=smoothstep(0.,.22,timer)
	if head and cfg.head_text:caption(u,0,-42,"头部命中",15,Color(GOLD,fade))
	if shield:
		var v=Vector2(-42,0)
		var split=last.armor_break or last.helmet_break
		for side in [-1,1]:
			var h=v+Vector2(side*open*.72 if split else 0,0)
			u.draw_polyline(PackedVector2Array([h+Vector2(0,-10),h+Vector2(side*10,-7),h+Vector2(side*8,5),h+Vector2(0,12)]),Color(BLUE,fade),2.7,true)
		if split:
			for j in 7:
				var dir=Vector2.UP.rotated(j*TAU/7.)
				u.draw_line(v+dir*(14+open*1.6),v+dir*(17+open*2.),Color(BLUE,fade),2.,true)
			caption(u,-49,40,"头盔破碎" if last.helmet_break else "护甲破碎",14,Color(BLUE,fade))
func visible_at(g,at):
	var p=g.me
	if p.camera.is_position_behind(at) or g.field.trace(p.eye(),at):return false
	for key in g.field.entries:
		var cloud=g.field.entries[key]
		if cloud.phase==1 and cloud.id==g.DB.SMOKE and Geometry3D.get_closest_point_to_segment(cloud.pos,p.eye(),at).distance_to(cloud.pos)<g.DB.item(g.DB.SMOKE).radius:return false
	return true
func floats(u,k):
	var cfg=u.state
	var g=u.game
	if not numbers or not allowed(g):return
	var p=g.me
	var i=0
	for row in numbers.values():
		var t=clampf(row.age*1000./cfg.number_ms,0,1)
		var a=1.-smoothstep(.53,1.,t)
		var at=Vector2(64,-7+i*43)
		if cfg.numbers==2:
			if not visible_at(g,row.at):continue
			at=(p.camera.unproject_position(row.at)-u.get_viewport_rect().size*.5)/k+Vector2(60,-16)
			if absf(at.x)<42 and absf(at.y)<55:at.x=58
		at.y-=0. if cfg.reduce else 26*t
		var size=roundi(23*cfg.number_size*.01)
		if row.hp:caption(u,at.x,at.y,str(row.hp),size,Color(row.tint,a))
		if row.shield:caption(u,at.x,at.y+(size if row.hp else 0),str(row.shield),size,Color(BLUE,a))
		i+=1
		if cfg.numbers==1 and i>=4:break
func draw(u):
	var cfg=u.state
	var o=u.overlay
	var k=cfg.hud_scale*.01
	u.draw_set_transform(Vector2(640,360),0,Vector2.ONE*k)
	if timer>0:marker(u,cfg)
	floats(u,k)
	if badge>0 and cfg.mark_kill:
		var a=minf(1.,badge*4.)
		var h=119 if cfg.reduce else 119+10*smoothstep(.58,.86,badge)
		u.rect(-66,h-25,132,34,Color(INK,.86*a))
		for sign_ in [-1,1]:
			for j in 2:
				var x=sign_*(44+8*j)
				u.draw_line(Vector2(x,h-16),Vector2(x-sign_*6,h),Color(RED,a),4,true)
		caption(u,0,h,"击 败",19,Color(RED,a))
	if o.combo>=2 and o.chain>0 and cfg.chain:
		var y=-167+(0 if cfg.reduce else smoothstep(4.1,4.5,o.chain)*12)
		u.rect(-86,y-25,172,38,Color(INK,.88))
		u.rect(-86,y+10,172*o.chain/4.5,3,GOLD)
		caption(u,0,y,"%s    %.1f s"%[o.combo_text(),o.chain],18,GOLD)
	if broken>0 and cfg.mark_guard:caption(u,0,178,own_break,20,Color(BLUE,minf(1.,broken*4.)))
	if o.warning>0 and cfg.hurt:
		var d=o.damage_dir
		var c=Color(RED,minf(1.,o.warning*2.)*cfg.hurt*.01)
		u.draw_arc(Vector2.ZERO,118,d-.43,d+.43,36,c,5.,true)
		var v=Vector2.RIGHT.rotated(d)
		u.draw_colored_polygon(PackedVector2Array([v*140,v*122+v.orthogonal()*10,v*122-v.orthogonal()*10]),c)
	u.combat.reset(u)
	if low:
		var pulse=.7 if cfg.reduce else .67+.22*sin(Time.get_ticks_msec()*.006)
		u.rect(0,712,1280,8,Color(RED,pulse))
		caption(u,640,683,"生命危急",17,Color(RED,pulse))
