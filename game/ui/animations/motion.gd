extends RefCounted
static func appear(n):
	n.modulate.a=.24
	var t=n.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(n,"modulate:a",1.,.16)
	t.tween_property(n,"position:y",n.position.y,.19).from(n.position.y+7.)
static func scale_to(n,k):
	var old=n.get_meta("hover_tween",false)
	if old and old.is_valid():old.kill()
	var t=n.create_tween()
	n.set_meta("hover_tween",t)
	t.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(n,"scale",Vector2.ONE*k,.13)
