extends RefCounted
const Anatomy=preload("res://ui/hud/anatomy.gd")
const C=preload("res://ui/themes/palette.gd")
const BUTTON=Rect2(774,494,201,44)
var cursor=false
func shown(u):
	return u.game.me and u.game.me.hp<=0 and u.feedback.report and not u.feedback.spectating and u.page=="play"
func can_watch(u):
	var c=u.game.contest
	return c.cfg.watch and not c.watch.choices().is_empty()
func tick(u):
	var next=shown(u) and can_watch(u)
	if next==cursor:return
	cursor=next
	if u.page=="play":Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if cursor else Input.MOUSE_MODE_CAPTURED
func handle(u,e):
	if not cursor or not shown(u):return false
	if e is InputEventKey and e.pressed and e.keycode==KEY_ENTER or e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and BUTTON.has_point(u.get_local_mouse_position()):
		u.feedback.spectating=true
		tick(u)
		return true
	return false
func draw(u):
	var g=u.game
	var r=u.feedback.report
	var pad=(u.get_viewport_rect().size-Vector2(1280,720))*.5
	u.draw_rect(Rect2(-pad,u.get_viewport_rect().size),Color("07111d7e"))
	u.combat.block(u,269,149,742,416,Color("0b1522f6"))
	u.rect(269,149,64,4,C.orange)
	u.label(304,197,"交战报告",24,C.white,u.bold)
	u.label(465,195,"对手    "+r.killer,17,C.orange,u.bold,false,245)
	u.label(840,195,g.DB.item(r.item).title+"   /   "+Anatomy.Z.name_of(r.zone),16,C.white,u.bold,true)
	u.rect(304,215,671,1,C.line)
	u.label(308,249,"受击分布",17,C.muted,u.bold)
	Anatomy.paint(u,Vector2(285,270),.97,r.regions)
	var lines=[]
	for i in 15:
		if r.regions[i]:lines.append([Anatomy.Z.NAMES[i],r.regions[i]])
	if r.area:lines.append(["范围",r.area])
	lines.sort_custom(func(a,b):return a[1]>b[1])
	u.label(448,249,"含防护",14,C.muted,u.font)
	for i in lines.size():
		var x=443+89*(i/8)
		var y=281+29*(i%8)
		u.label(x,y,lines[i][0],13,C.muted,u.bold)
		u.label(x+49,y,str(lines[i][1]),15,C.orange,u.bold)
	u.rect(626,234,1,230,C.line)
	for i in 2:
		var x=657+168*i
		u.label(x,252,["受到伤害","造成伤害"][i],16,C.muted,u.bold)
		u.label(x,302,str([r.taken,r.given][i]),39,[C.red,C.white][i],u.display)
		u.label(x+75,300,"%d 次"%[r.received,r.sent][i],15,C.muted,u.bold)
		u.label(x,353,["护甲吸收","头盔吸收"][i],15,C.muted,u.bold)
		u.label(x,387,str([r.armor,r.helmet][i]),25,C.cyan,u.display)
	u.label(657,433,"对方剩余生命    "+(str(r.remaining) if r.remaining>=0 else "竞技保密"),16,C.white,u.bold)
	u.rect(657,462,318,1,C.line)
	var timer="等待回合" if g.contest.cfg.kind==1 else "%.1f 秒复活"%g.me.respawn
	u.label(657,521,timer,16,C.orange,u.bold)
	if can_watch(u):
		u.draw_rect(BUTTON,C.orange if BUTTON.has_point(u.get_local_mouse_position()) else C.cyan)
		u.label(874,522,"进入观战    Enter",16,C.ink,u.bold,true)
	else:u.label(864,521,"暂无可观战队员",15,C.muted,u.font,true)
