extends RefCounted
var values={"custom":false,"actor":0,"gun":0,"avatar":0,"mode":0,"favorites":[],"recent":[],"liked":[],"hud_scale":100,"opacity":100,"radar":100,"rotate":0,"feed":1,"numbers":1,"mark_normal":1,"mark_head":1,"mark_guard":1,"mark_kill":1,"head_text":1,"chain":1,"hit_style":0,"alert":1,"camera_fx":100,"weapon_sway":100,"shake":65,"hurt":100,"number_size":100,"number_ms":650,"impacts":1,"network":1,"fps":1,"minimal":0,"reduce":0,"accessible":0,"resolution":-1,"auto":1}
var cfg
var session={}
func _get(k):return values.get(k)
func _set(k,v):
	if not values.has(k):return false
	values[k]=v
	return true
func load_config(source):
	cfg=source
	for k in values:
		var v=cfg.get_value("ui26",k,values[k])
		if typeof(v)==typeof(values[k]):values[k]=v
	values.actor=clampi(values.actor,0,3)
	values.avatar=clampi(values.avatar,0,3)
	values.gun=clampi(values.gun,0,23)
	values.mode=clampi(values.mode,0,5)
	var limits={"hit_style":[0,3],"numbers":[0,2],"number_size":[70,140],"number_ms":[300,1500],"hud_scale":[75,115],"opacity":[35,100],"radar":[70,120]}
	for k in limits:
		var span=limits[k]
		values[k]=clampi(values[k],span[0],span[1])
func save():
	for k in values:cfg.set_value("ui26",k,values[k])
	cfg.save("user://settings.cfg")
func portrait(stats):
	if values.custom and FileAccess.file_exists("user://face.png"):
		var im=Image.load_from_file("user://face.png")
		if im and not im.is_empty():return ImageTexture.create_from_image(im)
	return stats.portraits[values.avatar]
func colors(high):
	return [Color("ffad32"),Color("35ccff")] if high else [Color("e95454"),Color("429cf0")]
