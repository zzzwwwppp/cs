extends "res://ui/components/screen.gd"
const HISTORY=["港区引航员出身，熟悉每一段潮汐。\n回到货场后，负责为海防组带路。","曾在极地的观测站值守三个冬季。\n她习惯先找掩护，再确认同伴的位置。","穿过古城集市的每一条小巷，\n他总能为机动组找到新的入口。","夜间巡逻队的前领队。\n习惯从招牌的倒影里观察身后的街区。"]
var number
func build():
	number=data.session.get("agent",data.actor)
	shade()
	heading("角色选择","外观档案    /    04")
	for i in 4:
		layer=btn("hero"+str(i),"",48,151+i*130,276,116,select.bind(i),3 if i==number else 0)
		image(g.contest.stats.portraits[i],6,5,104,106,true)
		txt(Actor.LABELS[i],133,17,128,45,23,C.white,0,true)
		txt("海防组" if i<2 else "机动组",133,61,98,32,15,C.cyan if i<2 else Color("ff9690"))
		if i==data.actor:ico("check",237,15,21,C.green)
		layer=self
	stage(Rect2(339,54,502,648))
	view.person(number,data.session.get("blade",data.knife))
	btn("zoom","局部放大",544,642,132,41,zoom,0,"camera")
	panel(840,196,386,391,C.panel,C.line)
	txt(("蓝队    /    海防组" if number<2 else "红队    /    机动组"),868,221,310,37,17,C.cyan if number<2 else Color("ff9090"))
	txt(Actor.LABELS[number],867,261,308,73,43,C.white,0,true)
	line(868,349,42,3,C.orange)
	txt(HISTORY[number],868,370,346,89,17,C.white)
	txt("近战外观    /    全部免费",867,466,330,25,14,C.cyan)
	for i in Gear.KNIVES.size():
		var id=Gear.KNIVES[i]
		btn("blade"+str(i),Gear.item(id).title,855+119*i,507,113,47,pick_blade.bind(id),3 if id==data.session.get("blade",data.knife) else 0,"",14)
	btn("confirm","确认选择",840,611,386,66,confirm,1,"check",20)
func pick_blade(id):
	data.session.blade=id
	redraw()
func zoom():
	view.target=.5 if view.target>.7 else 1.
	controls.zoom.text="全身展示" if view.target<1 else "局部放大"
func select(i):
	data.session.agent=i
	redraw()
func confirm():
	data.actor=number
	data.knife=data.session.get("blade",data.knife)
	data.save()
	data.session.erase("agent")
	data.session.erase("blade")
	u.previous()
	u.notice("已选择  "+Actor.LABELS[number])
func on_back():
	data.session.erase("agent")
	data.session.erase("blade")
	return false
