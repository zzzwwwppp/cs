extends "res://ui/components/screen.gd"
var bank
var spec
var balance
var current
var cells={}
var previous=""
var next=0.
func select_item(id):
	u.selection=id
	redraw()
func filter_by(cat):
	for e in Gear.KIT:
		if e.category==cat:
			select_item(e.id)
			break
func build():
	shade()
	bank=g.contest.bank
	if u.selection in Gear.KNIVES or not Gear.valid(u.selection):u.selection=Gear.P9
	spec=Gear.item(u.selection)
	heading("装备补给",MODES[g.contest.cfg.kind]+"    /    选择装备查看参数")
	balance=txt("",581,29,650,55,23,C.orange,2,true)
	for i in Gear.GROUPS.size():
		btn("category"+str(i),Gear.GROUPS[i],48+170*i,137,162,46,filter_by.bind(i),3 if spec.category==i else 0)
	var j=0
	for e in Gear.KIT:
		if e.category!=spec.category:continue
		var x=48
		var y=201+76*j
		layer=btn("item"+str(e.id),"",x,y,371,70,select_item.bind(e.id),3 if spec==e else 0)
		image(u.icons[e.id],6,4,114,62,false,Color(1.7,1.7,1.7))
		txt(e.title,131,2,224,37,18,C.white,0,true)
		cells[e.id]=txt("",131,35,226,29,14,C.cyan)
		layer=self
		j+=1
	panel(433,201,493,375,C.panel,C.line)
	if not spec.passive():
		stage(Rect2(441,206,477,318))
		view.gear(spec.id)
	elif spec.id==Gear.BUNDLE:
		image(u.icons[Gear.VEST],450,238,302,198,false,Color(1.6,1.6,1.6))
		image(u.icons[Gear.HELMET],657,245,268,171,false,Color(1.6,1.6,1.6))
	else:image(u.icons[spec.id],493,236,375,208,false,Color(1.4,1.4,1.4))
	txt("拖动旋转    /    滚轮缩放" if not spec.passive() else "购买即穿戴    /    按缺失耐久计费",448,521,463,40,16,C.cyan,1)
	panel(941,201,291,375,C.panel,C.line)
	txt(spec.title,961,221,251,48,26,C.white,0,true)
	txt(spec.sight_text() if spec.firearm() and spec.optics else "不带瞄准镜" if spec.firearm() else Gear.GROUPS[spec.category],962,272,246,34,16,C.cyan)
	var rows=[["基础伤害",spec.power,100],["弹匣容量",spec.capacity,35],["备弹",spec.reserve,110],["机动性 %",int(spec.speed*100),120]]
	previous=str([g.me.armor,g.me.helmet,g.me.ammo])
	if spec.passive():rows=[["防弹衣",g.me.armor,50],["头盔",g.me.helmet,25]]
	elif spec.id in Gear.THROWS:rows=[["已携带",g.me.ammo[spec.id],spec.capacity],["总容量",Gear.count(g.me),Gear.BAG_LIMIT]]
	for i in rows.size():
		var y=311+i*45
		var row=rows[i]
		txt(row[0],963,y,161,26,14,C.muted)
		txt(str(row[1]),1128,y,76,26,15,C.white,2,true)
		line(963,y+30,241,4)
		if row[1]:line(963,y+30,241*minf(1.,float(row[1])/row[2]),4,C.orange)
	btn("buy","",961,506,250,52,purchase,1,"check",17)
	current=txt("",50,576,1174,38,15,C.cyan)
	btn("recommend","快速购买",48,622,225,53)
	btn("repeat","重复上次",283,622,225,53)
	if g.contest.cfg.kind==1:btn("undo","撤销购买",518,622,225,53)
	btn("resume","返回对战    B",954,622,278,53,null,1,"next")
	update_info()
func purchase():
	g.action(100+spec.id)
	if spec.firearm():
		data.gun=spec.id
		data.save()
	update_info()
func update_info():
	var p=g.me
	var paid=g.economy and not g.contest.cfg.infinite_cash
	var left=bank.left(p)
	balance.text=("余额   $ %d"%p.cash if paid else "免费选择")+("     /     购买剩余  %d 秒"%ceili(left) if g.contest.cfg.kind==1 else "")
	for id in cells:
		var held=Gear.held(p,id)
		var text="$ %d"%bank.price(p,id) if paid else "免费"
		if id in Gear.THROWS:text+="    × %d / %d"%[p.ammo[id],Gear.item(id).capacity]
		elif held or id in Gear.GUARDS and not bank.Armor.cost(p,id):text="已持有"
		cells[id].text=text if bank.allowed(p,id) else "规则限制"
	var n=spec.id
	var denied=not bank.allowed(p,n) or g.contest.cfg.kind==1 and left<=0
	var owned=not bank.Armor.cost(p,n) if spec.passive() else p.ammo[n]>=spec.capacity or Gear.count(p)>=Gear.BAG_LIMIT if n in Gear.THROWS else Gear.held(p,n)
	var price=bank.price(p,n)
	controls.buy.disabled=denied or owned or p.cash<price
	controls.buy.text="不可购买" if denied else "已持有 / 已满" if owned else "余额不足" if p.cash<price else ("穿戴" if spec.passive() else "装备")+("    $ %d"%price if paid else "    免费")
	var names=PackedStringArray()
	for id in Gear.selectables(p):names.append(Gear.item(id).title+("×"+str(p.ammo[id]) if id in Gear.THROWS else ""))
	current.text="携带    "+ "   ".join(names)+"       /       防弹衣  %d     头盔  %d"%[p.armor,p.helmet]
func tick(dt):
	next-=dt
	if next<=0 and g.me:
		if (spec.passive() or spec.id in Gear.THROWS) and previous!=str([g.me.armor,g.me.helmet,g.me.ammo]):
			redraw()
			return
		update_info()
		next=.1
