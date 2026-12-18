extends RefCounted
const Z=preload("res://scripts/combat/zones.gd")
var moving=false
var vest=false
var elapsed=0.
func reset(g):
	moving=false
	vest=false
	elapsed=0.
	g.hitboxes.clear()
	for t in g.arena.targets:
		t.armored=false
		t.reset_target()
		t.get_child(0).play("idle")
func tick(g,dt):
	elapsed+=dt
	for t in g.arena.targets:
		if not moving:
			t.position=t.origin
			continue
		var phase=elapsed*1.65+t.uid
		var offset=Vector3.RIGHT*(sin(phase)*1.6)
		var a=t.origin+Vector3.UP
		var hit=g.field.trace(a,a+offset+offset.normalized()*.42)
		if hit:offset=offset.limit_length(maxf(0.,a.distance_to(hit.position)-.42))
		t.position=t.origin+offset
		t.get_child(0).play("right" if cos(phase)>0 else "left",.96)
func key(g,code):
	if not g.solo or g.squad.offline:return false
	match code:
		KEY_F5:
			g.contest.stats.begin()
			g.me.kills=0
			g.score=[0,0]
			g.ui.feedback.clear()
			g.ui.overlay.reset()
			g.ui.logbook.clear()
			g.me.ammo=g.DB.filled()
			g.me.reload_left=0.
			g.ui.notice("训练数据已重置")
		KEY_F6:
			moving=not moving
			elapsed=0.
			if not moving:
				for t in g.arena.targets:t.get_child(0).play("idle")
			return true
		KEY_F7:vest=not vest
		KEY_F8:
			if OS.has_feature("editor"):
				if g.hitboxes.show_regions:g.hitboxes.clear()
				else:g.hitboxes.show_regions=true
			return true
		_:return false
	for t in g.arena.targets:
		t.armored=vest
		t.reset_target()
		t.show()
		t.collision_layer=4
	return true
func draw(u):
	var g=u.game
	if not g.solo or g.squad.offline or g.me.aim or u.state.minimal:return
	var row=g.contest.stats.row(g.me)
	var last=u.feedback.last
	u.combat.anchor(u,Vector2(26,325),u.state.hud_scale*.01)
	u.combat.block(u,26,318,239,161,Color("0a1421e8"))
	u.rect(26,318,4,28,u.MINT)
	u.label(40,342,"训练场    /    "+("移动" if moving else "静止")+"    "+("带甲" if vest else "无甲"),16,u.MINT,u.bold)
	u.label(40,368,"命中   %d / %d      %s"%[row.hits,row.shots,g.contest.stats.percent(row.hits,row.shots)],15,u.MILK,u.bold)
	if last:
		u.label(40,394,Z.name_of(last.zone)+"     基础 %d  ×  %.2f"%[last.base,last.factor],15,u.GOLD,u.bold)
		u.label(40,419,"吸收   %d        生命损失   %d"%[last.absorbed,last.loss],15,u.MILK,u.bold)
	else:u.label(40,402,"射击模拟角色查看命中详情",15,u.MILK,u.font)
	u.label(40,446,"F5 重置     F6 移动     F7 护甲",14,u.MILK,u.font)
	u.label(40,467,"F8 显示分区" if OS.has_feature("editor") else "B   选择训练装备",13,u.MINT,u.font)
	u.combat.reset(u)
