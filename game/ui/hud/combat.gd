extends RefCounted
const C=preload("res://ui/themes/palette.gd")
var old_slot=-1
var ease=0.
var amount=0
var boxes={}
func step(u,dt):
	ease=maxf(0.,ease-dt)
	if u.game.me and old_slot!=u.game.me.slot:
		old_slot=u.game.me.slot
		ease=0. if u.state.reduce else .19
func block(u,x,y,w,h,tint=Color("0c141ee4")):
	if not boxes.has(tint):boxes[tint]=C.box(tint,Color("ffffff14"),6)
	u.draw_style_box(boxes[tint],Rect2(x,y,w,h))
func icon(u,k,x,y,s,c):
	u.draw_texture_rect(C.icon(k),Rect2(x,y,s,s),false,c)
func anchor(u,at,k,pad=Vector2.ZERO):
	u.draw_set_transform(at*(1.-k)+pad,0.,Vector2.ONE*k)
func reset(u):
	u.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
func draw(u):
	var g=u.game
	var p=g.me
	var cfg=u.state
	var c=g.contest
	var phase=c.state
	var o=u.overlay
	var pad=(u.get_viewport_rect().size-Vector2(1280,720))*.5
	var k=cfg.hud_scale*.01
	var small=cfg.minimal or p.aim
	u.self_modulate.a=cfg.opacity*.01
	if not small:
		anchor(u,Vector2(18,18),k*.83*cfg.radar*.01,-pad*.78)
		o.radar(u,false)
		var loc=p.position
		var name_=5 if loc.y< -1.1 else 3 if loc.z>18 else 4 if loc.z< -18 else 0 if loc.x< -8 else 2 if loc.x>8 else 1
		block(u,26,229,200,35)
		u.label(126,253,g.arena.climate.meta.areas[name_],18,C.white,u.bold,true)
		var net=(str(Engine.get_frames_per_second())+" FPS    " if cfg.fps else "")+(o.net if cfg.network else "")
		if net:
			block(u,26,268,200,26)
			u.label(126,287,net,14,C.white,u.bold,true,190)
	anchor(u,Vector2(640,10),k,Vector2(0,-pad.y*.8))
	if c.personal():c.individual_hud(u)
	else:
		block(u,469,15,342,60)
		var live=[0,0]
		for q in g.players.values():
			if q.hp>0 and not c.observers.has(q.uid):live[q.team]+=1
		for side in 2:
			var x=471+side*221
			var color=u.TEAM[side]
			u.rect(x,15,117,3,color)
			u.rect(x,18,117,55,Color(color,.21))
			u.label(x+33,58,"%02d"%g.score[side],31,C.white,u.display,true)
			u.label(x+87,40,u.SIDE[side],13,color.lightened(.41),u.bold,true)
			u.label(x+87,61,"%d 存活"%live[side],13,C.white,u.bold,true)
		var secs=ceili(phase.time) if c.cfg.kind==1 else maxi(0,c.cfg.limit-int(c.elapsed))
		u.label(640,39,"第 %d 回合"%phase.round if c.cfg.kind==1 else "目标  "+str(c.cfg.goal()),13,C.muted,u.bold,true)
		u.label(640,65,"%02d:%02d"%[secs/60,secs%60] if secs else "加时" if c.cfg.limit else "不限时",22,C.white,u.display,true)
		if c.cfg.kind==1 and phase.phase!="live":
			var msg={"buy":"购买阶段","warmup":"热身","half":"中场换边","break":"回合结束"}.get(phase.phase,"加时赛")
			if phase.phase=="break":msg+=("    "+u.SIDE[phase.last]+"获胜" if phase.last>=0 else "    平局")+"    MVP   "+phase.badge
			block(u,450,85,380,37)
			u.label(640,110,msg,17,C.orange,u.bold,true,368)
	if not small:g.contest.targets.hud(u)
	if cfg.feed and not small:
		anchor(u,Vector2(1260,14),k,pad*Vector2(.78,-.8))
		for i in u.logbook.size():
			var r=u.logbook[i]
			var a=clampf(minf(4.2-r[3],r[3])*6.,0.,1.)
			var y=22+i*38
			var mine=p.uid in [r[7],r[8]] or p.uid in r[6]
			u.rect(862,y,397,34,Color(Color("493522") if mine else C.ink,a*.92))
			if mine:u.rect(862,y,3,34,Color(C.orange,a))
			var tag="刀" if r[4] in g.DB.KNIVES else "头" if r[5]=="head" else "投" if r[4] in g.DB.THROWS else ""
			if r[6]:tag+=" +助"
			u.label(902,y+23,tag,14,Color(C.orange,a),u.bold,true)
			u.label(945,y+23,r[0],15,Color(u.TEAM[r[2]].lightened(.28),a),u.bold,false,115)
			u.draw_texture_rect(u.icons[r[4]],Rect2(1064,y+1,60,32),false,Color(2.45,2.45,2.45,a))
			u.label(1137,y+23,r[1],15,Color(C.white,a),u.bold,false,116)
	if p.hp>0:
		anchor(u,Vector2(24,696),k,pad*Vector2(-.78,.78))
		var low=cfg.alert and p.hp<=c.cfg.health*.3
		block(u,26,620,288,75,Color("6a1a21e6") if low else Color("0c141ee4"))
		u.draw_texture_rect(c.stats.portraits[c.stats.character(p)],Rect2(32,627,60,60),false)
		u.rect(26,620,4,75,u.TEAM[p.team])
		icon(u,"plus",102,638,23,C.red if low else C.green)
		u.label(129,662,str(p.hp),33,C.white,u.display)
		for i in 2:
			var value=p.armor if i==0 else p.helmet
			var x=192+58*i
			var col=C.cyan if value else C.red if u.feedback.broken>0 and (i==1)==("头盔" in u.feedback.own_break) else C.muted
			icon(u,"armor" if i==0 else "hero",x,641,19,col)
			if not value:u.draw_line(Vector2(x,660),Vector2(x+20,640),col,2.,true)
			u.label(x+22,659,str(value),18,col,u.display)
		for i in 10:
			u.rect(103+i*19.5,676,17,5,C.line)
			u.rect(103+i*19.5,676,17*clampf((p.hp*10./c.cfg.health-i),0,1),5,C.red if low else C.green)
		if not small and c.cfg.kind!=5:
			block(u,26,578,200,35)
			u.label(40,602,OS.get_keycode_string(g.prefs.binds[KEY_B])+"    补给    /    "+("$ %d"%p.cash if g.economy else "免费"),16,C.orange,u.bold)
		anchor(u,Vector2(1254,695),k,pad*.78+Vector2(ease*80.,0))
		block(u,915,620,339,75)
		u.draw_texture_rect(u.icons[p.slot],Rect2(925,625,123,66),false,Color(1.6,1.6,1.6))
		u.label(1054,653,p.spec.title,17,C.white,u.bold,false,79)
		u.label(1054,677,p.spec.sight_text() if p.spec.firearm() else "右键重击" if p.spec.melee() else "左键投掷",13,C.muted,u.font,false,82)
		u.label(1173,671,"%02d"%p.ammo[p.slot] if not p.spec.melee() else "∞",36,C.red if p.spec.firearm() and p.ammo[p.slot]<=p.spec.capacity*.2 else C.orange,u.bold,true)
		if not p.spec.melee():u.label(1205,669," / ∞" if c.cfg.infinite_ammo and p.spec.firearm() else " / %d"%p.spares[p.slot] if p.spec.firearm() else " / %d"%p.spec.capacity,17,C.white,u.display)
		if not small:
			if g.DB.count(p)>0:
				for j in g.DB.THROWS.size():
					var tool=g.DB.THROWS[j]
					var x0=915+69*j
					block(u,x0,535,63,35)
					u.draw_texture_rect(u.icons[tool],Rect2(x0,541,43,23),false,Color(1.8,1.8,1.8,1. if p.ammo[tool] else .35))
					u.label(x0+45,558,str(p.ammo[tool]),14,C.orange if p.slot==tool else C.white,u.bold)
			for i in p.pack.size():
				var id=p.pack[i]
				if i==4 and not g.carrying_flag(p):continue
				var x=915+69*i
				block(u,x,578,63,35)
				if p.spec.pocket==i:u.rect(x,610,63,3,C.orange)
				u.label(x+5,600,str(i+1),12,C.white,u.bold)
				if i==4:icon(u,"flag",x+25,585,21,C.orange)
				if id>=0:
					u.draw_texture_rect(u.icons[id],Rect2(x+14,581,47,25),false,Color(1.8,1.8,1.8))
					if i>2:u.label(x+48,608,str(p.ammo[id]),12,C.white,u.bold)
	reset(u)
	if not small and p.hp>0:
		var target=g.interaction.pick(g,p)
		if target:
			block(u,497,448,286,43)
			u.label(640,477,OS.get_keycode_string(g.prefs.binds[KEY_E])+"     "+target[2],18,C.white,u.bold,true,263)
