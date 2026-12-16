extends RefCounted
const ACTIONS={KEY_W:"前进",KEY_S:"后退",KEY_A:"左移",KEY_D:"右移",KEY_SPACE:"跳跃",KEY_CTRL:"下蹲",KEY_SHIFT:"加速",KEY_R:"换弹",KEY_F:"检视",KEY_E:"拾取",KEY_B:"购买",KEY_Q:"上次装备",KEY_G:"丢弃",KEY_1:"主装备",KEY_2:"副装备",KEY_3:"近战",KEY_4:"投掷",KEY_5:"特殊",KEY_TAB:"计分板",KEY_M:"地图",KEY_Y:"全体聊天",KEY_U:"队伍聊天",KEY_C:"快捷轮盘",KEY_V:"按住说话"}
const CAPS=[0,60,90,120,144,165,240]
const COLORS=[Color("fbfcff"),Color("7bffd8"),Color("ffcb32"),Color("fa6788"),Color("1acbff"),Color("adff2f")]
const PAGES=["操作与显示","开镜","准星","音频","按键"]
const SCHEMA=[
	[["sens","鼠标灵敏度"],["fov","默认视野",60,110,1,79],["sway","镜头晃动 %",0,150,5,70],["dim","降低闪光",0,1,1,1,"关闭","开启"],["quality","画质",0,3,1,2,"低","中","高","极高"],["limit","帧率上限",0,6,1,0,"不限","60","90","120","144","165","240"],["full","显示模式"]],
	[["zoom_sens","开镜灵敏度 %",15,150,5,55],["transition","过渡速度",5,30,1,14],["hold","右键模式",0,1,1,0,"点击","按住"],["reticle","镜线样式",0,2,1,0,"分划","光环","简约"],["z1","红点系数 %",10,200,5,100],["z2","2× 系数 %",10,200,5,100],["z4","4× 系数 %",10,200,5,100],["z8","8× 系数 %",10,200,5,100]],
	[["tint","颜色",0,5,1,0,"雪白","薄荷","亮黄","珊瑚","天蓝","青柠"],["length","线长",2,24,1,9],["width","粗细",1,6,1,2],["gap","间距",0,18,1,5],["alpha","不透明度 %",5,100,5,100],["dynamic","扩散",0,1,1,1,"静态","动态"]],
	[["vol","主音量"],["ambient","环境音量 %",0,100,5,65],["effects","效果音量 %",0,100,5,80],["speech","播报音量 %",0,100,5,65],["voice","局域网语音",0,1,1,0,"关闭","开启"],["talk","队友音量 %",0,100,5,75]]
]
var binds={}
var options={}
var tab=0
var assigning=0
func init(cfg):
	for code in ACTIONS:binds[code]=int(cfg.get_value("keys",str(code),code))
	for group in SCHEMA:
		for row in group:
			if row.size()>2:options[row[0]]=clampi(int(cfg.get_value("prefs",row[0],row[5])),row[2],row[3])
func save(cfg):
	for code in binds:cfg.set_value("keys",str(code),binds[code])
func held(code):
	var bound=binds.get(code,code)
	return Input.is_key_pressed(bound) if bound in [KEY_CTRL,KEY_SHIFT,KEY_ALT] else Input.is_physical_key_pressed(bound)
func translate(code):
	return binds.find_key(code)
func capture(code):
	if code and code!=KEY_ESCAPE:
		var other=translate(code)
		if other:binds[other]=binds[assigning]
		binds[assigning]=code
	assigning=0
func click(id):
	if id.begins_with("tab_"):
		tab=int(id.substr(4))
		assigning=0
	if id.begins_with("key_"):assigning=int(id.substr(4))
	if id=="restore":
		for key in ACTIONS:binds[key]=key
		assigning=0
	if id.begins_with("opt"):
		var r=SCHEMA[tab][int(id.substr(3,1))]
		var value=options[r[0]]+(1 if id.ends_with("+") else -1)*r[4]
		options[r[0]]=wrapi(value,r[2],r[3]+1) if r.size()>6 else clampi(value,r[2],r[3])
func cross(ui,mid,motion):
	var shade=Color(COLORS[options.tint],options.alpha*.01)
	var d=options.gap+(motion if options.dynamic else 0.)
	for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var a=mid+axis*d
		var b=a+axis*options.length
		ui.draw_line(a,b,Color(ui.INK,shade.a),options.width+2,true)
		ui.draw_line(a,b,shade,options.width,true)
	ui.draw_circle(mid,1.6,shade)
func draw(ui):
	var game=ui.game
	ui.rect(0,0,1280,720,Color(ui.INK,.75))
	ui.rect(110,48,1060,624,ui.INK)
	ui.label(164,113,"游戏设置",34,ui.MILK,ui.bold)
	for n in PAGES.size():ui.button("tab_"+str(n),PAGES[n],164+n*193,146,180,46,tab==n)
	var tip=["降低闪光可减轻强光效果","按住模式下可滚动滚轮切换双倍率","预览","中文播报使用本机已安装的系统语音","按新键完成绑定，冲突按键自动互换。Esc 取消"][tab]
	if tab==4:
		for i in ACTIONS.size():
			var k=ACTIONS.keys()[i]
			var x=164+242*(i/6)
			var y=219+55*(i%6)
			ui.label(x,y+27,ACTIONS[k],16,ui.MILK)
			ui.button("key_"+str(k),"请按键" if k==assigning else OS.get_keycode_string(binds[k]),x+92,y,130,40,k==assigning)
		ui.button("restore","重置按键",700,574,142,52)
	else:
		for i in SCHEMA[tab].size():
			var row=SCHEMA[tab][i]
			var x=164+494*(i/4)
			var y=234+78*(i%4)
			ui.label(x,y+32,row[1],19,ui.MILK,ui.bold)
			var key=row[0]
			var value=""
			if key=="full":
				ui.button(key,"无边框全屏" if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else "窗口",x+183,y,246,47)
				continue
			if key=="vol":value="%d%%"%roundi(game.volume*100)
			elif key=="sens":value="%.1f"%game.sensitivity
			else:
				var v=options[key]
				value=str(row[6+v]) if row.size()>6 else str(v)
				key="opt"+str(i)
			ui.button(key+"-","−",x+183,y,52,47)
			ui.button(key+"+","+",x+377,y,52,47)
			ui.label(x+306,y+32,value,19,ui.GOLD,ui.bold,true)
	ui.rect(164,554,950,1,ui.LINE)
	ui.label(164,606,tip,16,ui.MUTED)
	if tab==2:cross(ui,Vector2(293,600),0)
	ui.button("save","保存并返回",860,574,251,52,true)
