extends Control
const C=preload("res://ui/themes/palette.gd")
const Motion=preload("res://ui/animations/motion.gd")
const Gear=preload("res://scripts/catalog.gd")
const Actor=preload("res://scripts/hd_actor.gd")
const MODES=["团队死亡竞赛","经典回合竞技","个人竞技","据点争夺","夺旗模式","装备轮换"]
const SYMBOLS=["team","armor","solo","point","flag","refresh"]
const TITLES=["07 号工业货场","黄沙古城","极地基地","深海码头","霓虹街区"]
const BIOS=["在集装箱和双层仓库间穿行，控制中路货运线。","穿过集市与陶坊，从地下廊道切入侧翼。","占据玻璃连廊，用实验室的侧门改变进攻方向。","穿过木栈桥，从驾驶舱观察港口转运区。","在雨夜穿过店铺，利用天桥和车库上下包抄。"]
const WEATHER=["晴间多云  /  物流园区","晴朗  /  沙漠古镇","小雪  /  科研基地","海风  /  集装箱港","夜雨  /  商业街区"]
var u
var g
var data
var controls={}
var view
var layer
var pad=Vector2.ZERO
var toast
func setup(owner_ui):
	u=owner_ui
	g=u.game
	data=u.state
	mouse_filter=MOUSE_FILTER_IGNORE
	u.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme=C.theme()
	name="Screen_"+u.page
	get_viewport().size_changed.connect(adapt)
	pad=(get_viewport_rect().size-Vector2(1280,720))*.5
	layer=self
	build()
	toast=txt("",361,10,558,40,17,C.white,1,true)
	toast.add_theme_stylebox_override("normal",C.box(Color("10151cf7"),C.orange))
	toast.z_index=8
	toast.hide()
	adapt()
	if not data.reduce:Motion.appear(self)
func adapt():
	if not is_inside_tree():return
	pad=(get_viewport_rect().size-Vector2(1280,720))*.5
	for n in get_children():
		if n.has_meta("bleed"):
			n.position=-pad
			n.size=get_viewport_rect().size
	if view:view.fit()
func back():
	u.escape()
func build():pass
func tick(_dt):pass
func on_back():return false
func place(n,x,y,w,h,parent=null):
	n.mouse_filter=MOUSE_FILTER_IGNORE
	(parent if parent else layer).add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)
	return n
func panel(x,y,w,h,col=C.panel,edge=Color.TRANSPARENT,r=6):
	var n=Panel.new()
	n.add_theme_stylebox_override("panel",C.box(col,edge,r))
	return place(n,x,y,w,h)
func line(x,y,w,h=1,col=C.line):
	var n=ColorRect.new()
	n.color=col
	return place(n,x,y,w,h)
func txt(s,x,y,w,h,sz=16,col=C.white,align=0,strong=false):
	var n=Label.new()
	n.text=str(s)
	n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	n.horizontal_alignment=align
	n.clip_text=true
	n.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	n.add_theme_font_override("font",u.bold if strong else u.font)
	n.add_theme_font_size_override("font_size",sz)
	n.add_theme_color_override("font_color",col)
	return place(n,x,y,w,h)
func image(tex,x,y,w,h,cover=false,tint=Color.WHITE):
	var n=TextureRect.new()
	n.texture=tex
	n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	n.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	n.modulate=tint
	return place(n,x,y,w,h)
func ico(k,x,y,s,col=C.white):
	return image(C.icon(k),x,y,s,s,false,col)
func fill(n):
	n.set_meta("bleed",true)
	return n
func shade(kind=1):
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://ui/themes/scrim.gdshader")
	mat.set_shader_parameter("mode",kind)
	mat.set_shader_parameter("blur",0. if g.options.quality==0 else 2.35)
	fill(line(0,0,1280,720,Color.WHITE)).material=mat
func heading(title,tag,has_back=true):
	if has_back:btn("back","",46,34,44,44,back,0,"back")
	var x=109 if has_back else 48
	txt(title,x,26,460,56,30,C.white,0,true)
	txt(tag,x,81,660,24,13,C.cyan,0,true)
	line(48,118,1184)
	line(48,117,44,3,C.orange)
func icon_button(id,x,y,icon,cb,size_=42):
	return btn(id,"",x,y,size_,size_,cb,0,icon)
func btn(id,s,x,y,w,h,cb=null,style=0,icon="",sz=16):
	var n=Button.new()
	n.name=str(id).replace(".","_").replace("/","_")
	n.text=s
	n.focus_mode=FOCUS_NONE
	n.clip_text=true
	n.add_theme_font_size_override("font_size",sz)
	n.add_theme_font_override("font",u.bold)
	n.add_theme_constant_override("h_separation",10)
	if icon:
		n.icon=C.icon(icon)
		n.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER if s=="" else HORIZONTAL_ALIGNMENT_LEFT
		n.add_theme_constant_override("icon_max_width",mini(22,int(h*.55)))
		n.expand_icon=true
	var base=[C.raised,C.orange,Color.TRANSPARENT,C.selected,Color("983939"),Color.TRANSPARENT][style]
	var color=[C.white,C.ink,C.muted,C.cyan,C.white,C.white][style]
	var over=Color("ffb960") if style==1 else Color("344556")
	var edge=C.line if style==0 else C.cyan if style==3 else Color.TRANSPARENT
	for state in ["normal","hover","pressed","disabled"]:
		var dim=state=="disabled"
		var c=color if state=="normal" or style==1 else C.white
		var bg=base if state=="normal" else C.ink if dim else over if state=="hover" else C.orange
		if dim:c=C.muted
		if state=="pressed":c=C.ink
		var sb=C.box(bg,edge,5)
		sb.content_margin_left=12 if icon and s else 0
		sb.content_margin_right=8 if icon and s else 0
		n.add_theme_stylebox_override(state,sb)
		n.add_theme_color_override("font_"+("" if state=="normal" else state+"_")+"color",c)
		n.add_theme_color_override("icon_"+state+"_color",c)
	place(n,x,y,w,h)
	n.mouse_filter=MOUSE_FILTER_STOP
	n.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	controls[id]=n
	n.pivot_offset=n.size*.5
	n.mouse_entered.connect(func():
		if not n.disabled and not data.reduce:Motion.scale_to(n,1.018))
	n.mouse_exited.connect(func():Motion.scale_to(n,1.))
	n.button_down.connect(func():
		if not data.reduce:Motion.scale_to(n,.975))
	n.pressed.connect(func():
		if not is_inside_tree():return
		if not data.reduce:Motion.scale_to(n,1.)
		if cb!=null:
			g.sound.play("ui")
			cb.call()
		else:u.do_action(id))
	return n
func field(n,x,y,w,h=44):
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)
	n.add_theme_font_size_override("font_size",16)
	n.z_index=4
	n.show()
	n.move_to_front()
	return n
func redraw():
	u.open(u.page)
func stage(rect):
	view=preload("res://ui/components/studio.gd").new()
	place(view,rect.position.x,rect.position.y,rect.size.x,rect.size.y)
	view.setup(self)
	return view
func _process(dt):
	if not is_instance_valid(u) or u.screen!=self:return
	tick(dt)
	if toast and is_inside_tree():
		toast.visible=u.ttl>0
		if u.ttl>0:
			toast.text=u.message
			toast.modulate.a=clampf(u.ttl*5.,0.,1.)
