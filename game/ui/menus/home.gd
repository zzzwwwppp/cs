extends "res://ui/components/screen.gd"
var character
var team
var weapon
func build():
	shade(0)
	# Geometric brand and menu selection share the port signal orange.
	ico("mark",48,30,57)
	txt("跃港行动",118,22,240,46,31,C.white,0,true)
	txt("P O R T   S H I F T",120,65,222,22,13,C.orange,0,true)
	ico("signal",912,44,19,C.green)
	txt("局域网",940,38,87,29,14,C.green)
	line(1017,39,1,30)
	field(u.nick_box,1014,31,148,45)
	u.nick_box.text=g.nickname
	u.nick_box.placeholder_text="行动员昵称"
	icon_button("heroes",1180,31,"hero",func():u.do_action("heroes"),45)
	var list=VBoxContainer.new()
	list.add_theme_constant_override("separation",12)
	place(list,58,160,315,440)
	var names=["开始游戏","局域网大厅","单人训练","游戏设置","退出游戏"]
	var ids=["start_page","join","solo","options","askquit"]
	var icons=["play","lan","solo","settings","quit"]
	for i in ids.size():
		var h=74 if i==0 else 58
		if i==3:
			var sep=HSeparator.new()
			sep.add_theme_stylebox_override("separator",C.box(C.line))
			sep.custom_minimum_size.y=8
			list.add_child(sep)
		var n=btn(ids[i],names[i],0,0,0,h,null,1 if not i else 5,icons[i],23 if not i else 19)
		n.alignment=HORIZONTAL_ALIGNMENT_LEFT
		n.add_theme_constant_override("h_separation",21)
		n.reparent(list,false)
		n.custom_minimum_size.y=h
		var arrow=ico("next",264,h*.5-9,18,C.ink if not i else C.muted)
		arrow.reparent(n,false)
		n.mouse_entered.connect(func():arrow.modulate=C.ink if not i else C.orange)
		n.mouse_exited.connect(func():arrow.modulate=C.ink if not i else C.muted)
	for j in 14:line(57+8*j,113,4,3,C.orange if j<4 else C.line)
	stage(Rect2(430,65,760,608))
	var foot=panel(484,563,723,87,Color("101a24e3"),C.line)
	line(485,583,3,46,C.orange)
	icon_button("left",508,585,"prev",func():turn(-1))
	icon_button("right",1141,585,"next",func():turn(1))
	character=txt("",574,572,182,39,25,C.white,0,true)
	team=txt("",575,611,240,26,14,C.cyan,0,true)
	line(810,582,1,46)
	weapon=image(null,840,568,142,76)
	txt(Gear.item(data.gun).title,995,574,120,33,18,C.white,0,true)
	txt("当前展示装备",995,607,137,25,13,C.muted)
	turn(0)
	line(48,672,1184)
	btn("style","角色与近战",58,559,200,48,func():u.do_action("heroes"),0,"hero")
	txt("V 2.8",52,677,95,34,14,C.orange,0,true)
	txt("本机  /  "+g.local_ip,150,677,380,34,14,C.muted)
	ico("mouse",563,685,17,C.muted)
	txt("拖动旋转    ·    滚轮缩放",591,677,310,34,14,C.muted)
	txt("最近模式    /    "+MODES[data.mode],925,677,300,34,14,C.muted,2)
func turn(dir):
	data.actor=posmod(data.actor+dir,4)
	if dir:data.save()
	view.person(data.actor,data.gun,true)
	character.text=Actor.LABELS[data.actor]
	team.text=("蓝队    /    海防组" if data.actor<2 else "红队    /    机动组")
	team.add_theme_color_override("font_color",C.cyan if data.actor<2 else Color("ff8580"))
	weapon.texture=u.icons[data.gun]
