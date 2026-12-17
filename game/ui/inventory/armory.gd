extends "res://ui/components/screen.gd"
const GROUPS=["全部装备","手枪","冲锋枪","步枪","狙击枪","重型装备","道具","防护装备"]
const IC=["equipment","sidearm","smg","equipment","scope","heavy","grenade","armor"]
const NOTES=["均衡的中距离火力，适合控制通道。","紧凑机身，适合狭窄拐角。","双倍率光学镜，守住长距离视野。","便携的基础副装备。","大口径单发，注意射击节奏。","双持副装备，适合近身交锋。","高速连射，适合突入室内。","充足的弹量能延长压制时间。","重视单发伤害的突击步枪。","精确瞄准，控制中远距离。","低调的外形，适合侧翼行动。","长距离精密射击平台。","短距离散射，适合把守入口。","连续散射，在近处建立优势。","大容量支援平台，提前找好掩体。","以冲击波打击范围内的目标。","阻挡视线，掩护转移或救援。","强光干扰视野，使用前注意队友。","持续加热地面，封锁狭窄区域。","模拟交火声，扰乱对方判断。","使用后增加护甲防护。","为头部提供额外防护。","近身行动使用的轻型短刃。","在安全处使用，恢复生命值。"]
var shop=false
var bank
var spec
var cat
var price
var timer
var cells={}
var inventory
var status
var last_receipt=[]
var stamp=""
var history
var base
var spin
var fav
var group=""
var light
func build():
	shop=u.page=="shop"
	bank=g.contest.bank
	if not shop:u.selection=data.gun
	spec=Gear.item(u.selection)
	group="buytab" if shop else "storetab"
	cat=data.session.get(group,0)
	if cat>0 and cat!=spec.category+1:cat=0
	shade()
	heading("装备补给" if shop else "装备仓库",MODES[g.contest.cfg.kind] if shop else "装备研究室     /     24 件藏品")
	if shop:
		timer=txt("",496,33,420,52,20,C.cyan,2,true)
		price=txt("",931,33,300,52,23,C.green,2,true)
	else:
		btn("gallery","独立展厅",1092,44,140,43,null,0,"camera")
		btn("liked","我的收藏",927,44,150,43,category.bind(-1),3 if cat<0 else 0,"star")
	for i in 8:btn("cat"+str(i),GROUPS[i],48+i*149,136,140,44,category.bind(i),3 if i==cat else 0,IC[i])
	var j=0
	for item in Gear.KIT:
		if cat>0 and item.category+1!=cat or cat<0 and not item.id in data.favorites:continue
		var id=item.id
		var w=130 if shop else 108
		var h=66 if shop else 76
		layer=btn("item"+str(id),"",48+(j%4)*(w+6),197+floori(j/4.)*(h+5),w,h,select.bind(id),3 if id==spec.id else 0)
		image(u.icons[id],3,1,w-6,h-24,false,Color(1.42,1.42,1.42))
		txt(item.title,6,h-25,w-10 if not shop else w-48,23,11 if shop and item.title.length()>3 else 13,C.white,1 if not shop else 0,true)
		if shop:cells[id]=txt("",w-65,h-24,60,22,12,C.orange,2,true)
		elif id in data.favorites:ico("star",w-22,6,16,C.orange)
		layer=self
		j+=1
	if j==0:txt("点击装备上的星标，加入收藏",54,239,384,61,20,C.muted,1)
	if shop:
		panel(605,197,627,421,C.panel,C.line)
		image(u.icons[spec.id],618,235,309,216,false,Color(1.3,1.3,1.3))
		txt("已装备",620,461,287,34,15,C.cyan,1,true)
		inventory=txt("",617,496,302,87,14,C.white,1)
		details(939,213)
		btn("buy","",936,542,274,55,null,1)
		for i in 6:
			var id=["recommend","repeat","savekit","preset","undo","ledger"][i]
			btn(id,["快速购买","重复上次","收藏配置","购买预设","退款","购买记录"][i],48+i*199,636,189,48,toggle_log if i==5 else null,3 if i==0 else 0)
		history=panel(604,194,628,425,C.ink,C.line)
		layer=history
		txt("交易记录     /     最近 8 笔",33,25,507,45,23,C.white,0,true)
		status=txt("",35,75,555,317,17,C.muted)
		icon_button("close",562,20,"cross",toggle_log)
		layer=self
		history.hide()
		tick(0)
	else:
		base=panel(518,197,407,481,Color("192430"),C.line)
		stage(Rect2(519,238,405,333))
		view.gear(spec.id)
		view.spinning=bool(data.auto)
		txt("拖动旋转    /    滚轮缩放",533,203,255,35,14,C.muted)
		spin=btn("spin","",532,580,152,38,toggle_spin,0,"rotate",14)
		spin.text="自动旋转   开" if data.auto else "自动旋转   关"
		light=btn("light","自然光",696,580,93,38,relight,0,"",14)
		btn("base","切换背景",800,580,111,38,background,0,"",14)
		btn("pov","第一人称",532,627,152,38,pov,0,"camera",14)
		btn("inspect","检视",696,627,93,38,inspect,0,"",14)
		btn("pose","复位",800,627,111,38,view.reset_pose,0,"refresh",14)
		panel(939,197,293,481,C.panel,C.line)
		details(954,213)
		fav=icon_button("favorite",1171,244,"star",favorite)
		fav.modulate=C.orange if spec.id in data.favorites else Color.WHITE
		fav.tooltip_text="切换收藏"
		btn("save","存入购买预设",954,545,263,52,save,1,"save")
		btn("reset","恢复默认配置",954,611,263,44,defaults)
func select(id):
	u.selection=id
	if not shop:
		data.gun=id
		data.save()
	redraw()
func category(i):
	data.session[group]=i
	for item in Gear.KIT:
		if i==0 or item.category+1==i or i<0 and item.id in data.favorites:
			select(item.id)
			return
	redraw()
func details(x,y):
	txt(GROUPS[spec.category+1]+"     /     "+(spec.sight_text() if spec.id<15 else "无光学镜"),x,y,263,28,15,C.cyan)
	txt(spec.title,x,y+26,216,55,29,C.white,0,true)
	var desc=txt(NOTES[spec.id],x,y+82,259,52,15,C.muted)
	desc.autowrap_mode=TextServer.AUTOWRAP_ARBITRARY
	var stats=[["单次强度",spec.power,100],["容量",spec.capacity,80],["每秒射速",snappedf(1./maxf(.001,spec.interval),.1),16]]
	if spec.id>=15:stats=[["强度",spec.power,100],["携带量",spec.capacity,2],["持续时间（秒）",spec.duration,9]]
	for i in 3:
		var row=stats[i]
		var v=y+144+i*53
		txt(row[0],x,v,192,26,15,C.muted)
		txt(str(row[1]),x+185,v,76,26,16,C.white,2,true)
		line(x,v+31,260,5,C.line)
		line(x,v+31,260*clampf(float(row[1])/row[2],0.,1.),5,C.orange)
func toggle_log():
	history.visible=not history.visible
	status.text="\n\n".join(bank.history) if bank.history else "本场尚无交易"
func favorite():
	if spec.id in data.favorites:data.favorites.erase(spec.id)
	else:data.favorites.append(spec.id)
	data.save()
	redraw()
func save():
	if bank.favorite.size()!=5:bank.favorite=[-1,-1,22,-1,-1]
	bank.favorite[spec.pocket]=spec.id
	g.cfg.set_value("market","favorite",bank.favorite)
	data.save()
	u.notice("已更新购买预设    /    "+spec.title)
func defaults():
	bank.favorite=[]
	g.cfg.set_value("market","favorite",[])
	data.auto=1
	category(0)
	u.notice("已恢复默认展示和购买配置，保留个人收藏")
func toggle_spin():
	data.auto=1-data.auto
	data.save()
	view.spinning=bool(data.auto)
	spin.text="自动旋转   开" if data.auto else "自动旋转   关"
func background():
	var white=not base.has_meta("white")
	if white:base.set_meta("white",true)
	else:base.remove_meta("white")
	base.add_theme_stylebox_override("panel",C.box(Color("bdcad5") if white else C.ink))
func pov():
	view.gear(spec.id,not view.first)
	controls.pov.text="模型展示" if view.first else "第一人称"
func inspect():view.inspect=1.35
func relight():
	view.lighting((view.light+1)%3)
	light.text=["自然光","冷光","暖光"][view.light]
func tick(_dt):
	if not shop or not g.me:return
	var p=g.me
	var left=ceili(bank.left(p)) if g.economy else 1
	var token=str([left,p.cash,p.pack,p.ammo,bank.latest,bank.favorite])
	if token==stamp:return
	if stamp and last_receipt!=bank.latest and bank.latest and not data.reduce:
		controls.buy.modulate=C.green
		controls.buy.create_tween().tween_property(controls.buy,"modulate",Color.WHITE,.22)
	last_receipt=bank.latest.duplicate()
	stamp=token
	timer.text="购买剩余    %d 秒"%maxi(0,left) if g.economy else "免费补给     /     复活保留"
	price.text="余额     $ %d"%p.cash if g.economy else "无限制"
	for id in cells:
		var held=id in p.pack
		cells[id].text=("×%d"%p.ammo[id] if id>=15 else "持有") if held else "$%d"%Gear.item(id).price if g.economy else "免费"
		cells[id].add_theme_color_override("font_color",C.green if held else C.orange)
	var names=[]
	for i in p.pack:
		if i>=0:names.append(Gear.item(i).title+" ×"+str(p.ammo[i]))
	inventory.text="    ".join(names.slice(0,2))+"\n"+"    ".join(names.slice(2))
	var issue="购买已结束" if left<=0 else "已满额持有" if g.economy and spec.id in p.pack and p.ammo[spec.id]>=spec.capacity else "余额不足" if g.economy and p.cash<spec.price else ""
	controls.buy.text=issue if issue else ("购买    $ %d"%spec.price if g.economy else "免费装备")
	controls.buy.disabled=issue!=""
	controls.undo.disabled=g.contest.cfg.kind!=1 or left<=0
	controls.preset.disabled=left<=0 or bank.favorite.is_empty()
	controls.repeat.disabled=left<=0 or bank.latest.is_empty()
	controls.recommend.disabled=left<=0
