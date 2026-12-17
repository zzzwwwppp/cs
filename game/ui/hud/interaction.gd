extends RefCounted
# The prompt and the input event consult the same ordered list. The server validates again.
func pick(g,p):
	if not p or p.hp<=0 or p.aim or not g.contest.fighting():return []
	var district=g.arena.climate
	var i=district.nearby(p)
	if i>=0:return [41,i,("关闭" if district.gates[i].open else "开启")+"通道门"]
	if g.contest.cfg.kind==5:return []
	var key=g.field.nearest(p)
	if key>=0:return [32,key,"拾取   "+g.DB.item(g.field.entries[key].id).title]
	return []
