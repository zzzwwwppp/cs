extends "res://ui/components/screen.gd"
var progress
var status
var people
var count
var last=-1
func build():
	var i=g.room.target
	fill(image(load("res://ui/menus/photos/%d-wide.jpg"%i),0,0,1280,720,true))
	fill(line(0,0,1280,720,Color("08111b60")))
	panel(53,49,444,471,Color("101a25eb"))
	txt(MODES[g.contest.cfg.kind]+"    /    "+WEATHER[i],80,72,379,33,16,C.cyan)
	txt(TITLES[i],80,107,390,63,36,C.white,0,true)
	txt(BIOS[i],80,180,408,34,16,C.muted)
	image(load("res://ui/menus/photos/%d-top.jpg"%i),79,231,390,263)
	people=txt("",835,55,395,46,18,C.white,1,true)
	people.add_theme_stylebox_override("normal",C.box(C.ink))
	count=txt("",774,202,250,208,132,C.orange,1,true)
	count.pivot_offset=count.size*.5
	count.add_theme_constant_override("outline_size",6)
	count.add_theme_color_override("font_outline_color",C.ink)
	panel(53,565,1174,108,Color("101a25ed"))
	txt("技巧    /    "+["通过设置中的辅助功能降低闪光亮度","注意脚步声，蹲行可以减小声音","检查雷达上的友方朝向，避免独自深入","可在设置中自定义准星和按键"].pick_random(),79,582,728,42,17,C.muted)
	status=txt("",820,581,378,44,20,C.white,2,true)
	line(80,641,1120,6,C.line)
	progress=line(80,641,0,6,C.orange)
func tick(_dt):
	var r=g.room
	var ready=r.loaded.size() if g.server else r.loaded_count
	people.text="局域网已连接     /     已就绪  %d / %d"%[ready,g.squad.human_count()]
	progress.size.x=1120*clampf(r.loading,0.,1.)
	status.text="正在载入地图    %d%%"%floori(r.loading*100) if r.loading<1 else "正在等待其他玩家" if r.countdown<=0 else "同步完成     /     即将开始"
	var sec=ceili(r.countdown)
	if sec!=last:
		last=sec
		count.text=str(sec) if sec>0 else ""
		if sec>0:
			g.sound.play("ui")
			if not data.reduce:
				count.scale=Vector2.ONE*1.3
				count.create_tween().tween_property(count,"scale",Vector2.ONE,.22)
