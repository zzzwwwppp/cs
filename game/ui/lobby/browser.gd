extends "res://ui/components/screen.gd"
var filter=0
var map_filter=-1
var mode_filter=-1
var hide_full=false
var hide_locked=false
var by_count=false
var search=LineEdit.new()
var list
var signature=""
var timer=0.
var offset=0
var count
var rowbuttons=[]
var next
var prev
func build():
	shade()
	heading("局域网大厅","LOCAL NETWORK     /     自动搜索同一局域网内的房间")
	btn("refresh","刷新",936,47,117,44,refresh,0,"refresh")
	btn("host","创建房间",1066,47,166,44,func():u.visit("host"),1,"plus")
	panel(48,139,846,503,C.panel,C.line)
	for i in 3:btn("filter"+str(i),["全部房间","最近加入","我的收藏"][i],64+i*122,151,117,38,choose.bind(i),3 if not i else 2)
	search.placeholder_text="搜索房间或房主"
	search.clear_button_enabled=true
	search.max_length=24
	search.add_theme_stylebox_override("normal",C.box(C.ink,C.line))
	place(search,639,152,239,36)
	search.mouse_filter=MOUSE_FILTER_STOP
	search.text_changed.connect(func(_s):offset=0;sync_rows())
	for pair in [["mp",64,151],["md",222,159],["full",388,137],["lock",532,155],["sort",695,182]]:
		btn(pair[0],"",pair[1],203,pair[2],35,filter_change.bind(pair[0]),0,"",14)
	for row in [[79,"房间 / 房主"],[314,"地图 · 模式"],[509,"真人 + BOT"],[636,"延迟"],[711,"状态"],[803,"收藏"]]:
		txt(row[1],row[0],249,124,31,13,C.muted)
	line(65,283,810)
	list=place(Control.new(),65,284,812,300)
	line(65,585,810)
	count=txt("",76,595,454,30,14,C.muted)
	prev=icon_button("prev",785,595,"prev",step.bind(-1),33)
	next=icon_button("next",832,595,"next",step.bind(1),33)
	panel(913,139,319,503,C.panel,C.line)
	ico("lan",937,162,24,C.cyan)
	txt("直连房间",976,153,215,40,21,C.white,0,true)
	for i in 3:
		txt(["行动员昵称","房主 IPv4 地址","房间密码"][i],939,214+89*i,221,27,14,C.muted)
		field([u.title_box,u.address_box,u.pass_box][i],938,245+89*i,268,44)
	btn("enter","加入房间",938,492,268,52,null,1,"next",18)
	txt("本机局域网 IP",939,566,240,22,13,C.muted)
	txt(g.local_ip.get_slice(" ",0),939,586,251,32,18,C.white,0,true)
	txt("双击房间快速加入    /    收藏和历史仅保存在本机",49,660,886,30,14,C.muted)
	sync_rows()
func refresh():
	g.room.refresh=0.
	u.notice("已发送局域网搜索请求")
	sync_rows()
func step(n):
	offset+=n*5
	sync_rows()
func choose(i):
	filter=i
	offset=0
	for j in 3:
		var button=controls["filter"+str(j)]
		button.add_theme_stylebox_override("normal",C.box(C.selected if j==i else Color.TRANSPARENT,C.cyan if j==i else Color.TRANSPARENT))
		button.add_theme_color_override("font_color",C.cyan if j==i else C.muted)
	sync_rows()
func filter_change(key):
	match key:
		"mp":map_filter=posmod(map_filter+2,6)-1
		"md":mode_filter=posmod(mode_filter+2,7)-1
		"lock":hide_locked=not hide_locked
		"full":hide_full=not hide_full
		"sort":by_count=not by_count
	offset=0
	sync_rows()
func star(ip):
	if ip in data.liked:data.liked.erase(ip)
	else:data.liked.push_front(ip)
	data.save()
	sync_rows()
func pick(ip):
	u.address_box.text=ip
	if g.room.rooms.get(ip,{}).get("locked",false):u.pass_box.grab_focus()
	else:u.address_box.grab_focus()
func dbl(e,ip):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.double_click and e.pressed:
		pick(ip)
		if u.pass_box.text or not g.room.rooms.get(ip,{}).get("locked"):u.do_action("enter")
func sync_rows():
	controls.mp.text=(TITLES[map_filter] if map_filter>=0 else "全部地图")+"   ›"
	controls.md.text=(MODES[mode_filter] if mode_filter>=0 else "全部模式")+"   ›"
	controls.full.text=("已" if hide_full else "")+"隐藏满员"
	controls.lock.text=("已" if hide_locked else "")+"隐藏加密房间"
	controls.sort.text="人数从多到少" if by_count else "延迟从低到高"
	var rows=[]
	var keys=g.room.rooms.keys() if not filter else (data.recent if filter==1 else data.liked)
	for ip in keys:
		var r=g.room.rooms.get(ip,{"ip":ip,"name":ip,"owner":"离线记录","map":-1,"kind":-1,"total":0,"cap":10,"locked":false,"ping":9999,"bots":0,"state":"offline"})
		if (map_filter>=0 and map_filter!=r.map) or (mode_filter>=0 and mode_filter!=r.kind):continue
		if (hide_locked and r.locked) or (hide_full and r.total>=r.cap):continue
		if not search.text.strip_edges().is_empty() and search.text.strip_edges().to_lower() not in (r.name+r.owner+ip).to_lower():continue
		rows.append(r)
	rows.sort_custom(func(a,b):return a.total>b.total if by_count else a.ping<b.ping)
	offset=clampi(offset,0,5*maxi(0,int((rows.size()-1)/5)))
	next.disabled=offset+5>=rows.size()
	prev.disabled=offset==0
	count.text="找到 %d 个房间    ·    第 %d 页    ·    版本 2.6"%[rows.size(),offset/5+1]
	for n in list.get_children():
		list.remove_child(n)
		n.queue_free()
	layer=list
	if not rows:
		ico("lan",381,54,50,C.cyan)
		txt(["未找到匹配的局域网房间","暂无最近加入的房间","暂无收藏的房间"][filter],22,117,768,43,21,C.white,1,true)
		txt("请确认设备在同一局域网，且防火墙允许 UDP 27816、27817。",16,172,780,29,15,C.muted,1)
		txt("也可在右侧输入房主的 IPv4 地址直接加入。",16,203,780,29,15,C.muted,1)
	for j in mini(5,rows.size()-offset):
		var r=rows[j+offset]
		var y=j*60+2
		var n=btn("row"+str(j),"",0,y,742,55,pick.bind(r.ip))
		n.gui_input.connect(dbl.bind(r.ip))
		var live=r.map>=0
		if live:image(load("res://cards/%d.jpg"%r.map),6,y+6,77,43,true)
		txt(r.name,93,y+1,146,28,15,C.white,0,true)
		txt(r.owner+"   ·   "+("2.6" if live else "未发现"),93,y+27,151,24,12,C.muted)
		if live:
			txt(TITLES[r.map],248,y+1,180,27,15)
			txt(MODES[r.kind],248,y+26,160,24,13,C.muted)
			txt("%d + %d / %d"%[r.total-r.bots,r.bots,r.cap],445,y,116,54,15)
			txt("%d ms"%r.ping,568,y,76,54,14,C.green if r.ping<70 else C.orange)
			txt({"room":"等待中","loading":"读图中","play":"对战中"}.get(r.state,"在线"),646,y,74,54,14)
			if r.locked:ico("lock",716,y+18,19,C.orange)
		btn("like"+str(j),"",755,y+7,42,41,star.bind(r.ip),1 if r.ip in data.liked else 0,"star")
	layer=self
func tick(dt):
	timer-=dt
	if timer>0:return
	timer=.45
	var v=str(g.room.rooms)
	if v!=signature:
		signature=v
		sync_rows()
