extends "res://ui/components/screen.gd"
var rows=[]
var detail
var stats
var c
var timer=0.
var chosen=0
var tip
var rank_title
var tallies=[]
var duration=0.
var final=false
var detail_face
func build():
	c=g.contest
	stats=c.stats
	final=u.page=="end"
	shade()
	if final:
		results()
		return
	heading("对局计分板",MODES[c.cfg.kind]+"     /     "+TITLES[g.map_id],false)
	rank_title=txt("",556,36,675,55,24,C.white,2,true)
	var columns=["排名","行动员","身份","状态","击败","阵亡","助攻","K/D","伤害","MVP","积分","延迟","甲/盔"]
	var xs=[0,59,322,399,480,552,624,696,772,863,938,1010,1110,1184]
	for i in columns.size():
		txt(columns[i],48+xs[i],127,xs[i+1]-xs[i],33,14,C.muted,1,true)
	for i in 10:
		var b=btn("player"+str(i),"",48,167+46*i,1184,43,inspect.bind(i))
		layer=b
		var entry={"button":b,"mark":line(0,3,4,37,C.red),"avatar":image(null,62,3,37,37,true),"fields":[],"id":0}
		for k in columns.size():
			var inset=55 if k==1 else 0
			entry.fields.append(txt("",xs[k]+inset,2,xs[k+1]-xs[k]-inset,39,16,C.white,0 if k==1 else 1,k==1 or k==4))
		layer=self
		rows.append(entry)
	tip=txt("点击行动员查看本局资料     /     松开计分板键返回",48,643,1178,39,16,C.muted,1)
	detail=panel(215,634,850,64,C.ink,C.line)
	layer=detail
	detail_face=image(null,8,6,52,52,true)
	txt("",75,5,707,52,16,C.white,0,true).name="Info"
	icon_button("close",798,11,"cross",hide_info)
	layer=self
	hide_info()
	refresh()
func hide_info():
	chosen=0
	detail.hide()
	tip.show()
func inspect(i):
	chosen=rows[i].id
	refresh()
func refresh():
	var ranked=stats.rank()
	var list=ranked.duplicate()
	if not c.personal():
		list=ranked.filter(func(p):return p.team==0)+ranked.filter(func(p):return p.team==1)
	rank_title.text="个人排名     /     %d 人"%ranked.size() if c.personal() else "红队    %02d       /       %02d    蓝队"%g.score
	for i in rows.size():
		var slot=rows[i]
		slot.button.visible=i<list.size()
		if i>=list.size():continue
		var p=list[i]
		var r=stats.row(p)
		slot.id=p.uid
		var color=u.TEAM[p.team] if not c.personal() else C.cyan
		slot.mark.color=color
		slot.avatar.texture=stats.portraits[stats.character(p)]
		var base=Color("523923") if p.mine else C.ink.lerp(color,.17)
		slot.button.add_theme_stylebox_override("normal",C.box(Color(base,.89),C.orange if p.mine else Color.TRANSPARENT))
		var cols=[ranked.find(p)+1,p.nick+("   ·   你" if p.mine else ""),"BOT" if p.uid<0 else "房主" if p.uid==1 else "队员","存活" if p.hp>0 else "阵亡",p.kills,p.deaths,r.assists,"%.2f"%(float(p.kills)/maxi(1,p.deaths)),r.damage,r.mvps,r.points,"%d ms"%r.ping if p.uid>0 else "—","%d/%d"%[p.armor,p.helmet] if p.team==g.me.team and not c.personal() or p.mine else "—"]
		for k in cols.size():
			var label=slot.fields[k]
			label.text=str(cols[k])
			label.add_theme_color_override("font_color",(C.green if p.hp>0 else C.muted) if k==3 else C.orange if p.mine else C.white)
		if chosen==p.uid:
			tip.hide()
			detail.show()
			detail_face.texture=slot.avatar.texture
			detail.get_node("Info").text="%s    连击 %d    伤害 %d    命中 %d / %s    头部 %d    头部击败 %d    吸收 %d"%[p.nick,r.record,r.damage,r.hits,stats.percent(r.hits,r.shots),r.heads,r.head_kos,r.absorbed]
	if not g.players.has(chosen):hide_info()
func results():
	var best=stats.best()
	var ranked=stats.rank()
	var me=g.me
	var mine=stats.row(me)
	var winner=c.won(me)
	var title="胜利" if winner else "失利"
	if not c.participant(me):title="对局结束"
	if g.solo and not g.squad.offline:title="练习完成"
	txt(title,49,29,256,77,49,C.orange if winner else C.white,0,true)
	txt(MODES[c.cfg.kind]+"    /    "+TITLES[g.map_id]+"    /    %02d:%02d"%[int(c.elapsed/60),int(c.elapsed)%60],283,45,500,51,18,C.muted)
	var scores="个人排名    /    %d 人"%ranked.size() if c.personal() else "红队    %02d     /     %02d    蓝队"%g.score
	txt(scores,855,35,375,68,27,C.white,2,true)
	line(48,117,1184)
	panel(48,139,361,537,C.panel,C.line)
	ico("medal",76,161,36,C.orange)
	txt("M V P",126,153,108,50,26,C.orange,0,true)
	if best:
		txt(stats.LABELS[stats.character(best)],230,160,149,41,19,C.cyan,2,true)
		stage(Rect2(52,211,354,346))
		view.person(stats.character(best),best.slot if best.slot>=0 else 0,true)
		txt(best.nick,56,564,343,55,27,C.white,1,true)
		txt("%d 次击败    /    %d 总伤害"%[best.kills,stats.row(best).damage],59,615,340,37,17,C.muted,1)
	else:txt("本场无最佳队员",57,305,340,60,19,C.muted,1)
	var nums=[me.kills,me.deaths,mine.assists,mine.record,mine.damage]
	for i in 5:
		var x=431+i*163
		panel(x,139,150,99,C.panel)
		txt(["个人击败","阵亡","助攻","最高连击","总伤害"][i],x,148,150,29,15,C.muted,1)
		tallies.append([txt("",x,179,150,48,29,C.white,1,true),nums[i]])
	panel(431,256,461,332,C.panel)
	txt("排名      行动员",449,270,228,30,15,C.cyan,0,true)
	txt("击败  /  阵亡  /  助攻",678,270,195,30,15,C.cyan,2,true)
	for i in ranked.size():
		var p=ranked[i]
		var y=305+27*i
		var col=C.orange if p.mine else C.white
		line(449,y+5,3,16,u.TEAM[p.team] if not c.personal() else C.cyan)
		txt("%02d"%[i+1],461,y,46,25,15,col)
		txt(p.nick+("   BOT" if p.uid<0 else ""),500,y,212,25,15,col)
		txt("%d     /     %d     /     %d"%[p.kills,p.deaths,stats.row(p).assists],695,y,178,25,15,col,2,true)
	panel(908,256,324,332,C.panel)
	txt("本局表现",932,276,268,35,21,C.white,0,true)
	for i in 5:
		var y=335+i*47
		txt(["命中率","头部命中","头部击败","防护吸收","比赛时长"][i],933,y,142,33,16,C.muted)
		txt([stats.percent(mine.hits,mine.shots),mine.heads,mine.head_kos,mine.absorbed,"%02d:%02d"%[int(c.elapsed)/60,int(c.elapsed)%60]][i],1082,y,118,33,19,C.cyan,2,true)
	btn("skip","跳过动画",423,617,150,56,skip,2,"next")
	btn("leave","返回主菜单",596,616,195,57)
	if g.server:
		if g.room.enabled:btn("waiting","返回房间",807,616,188,57)
		btn("again","再来一局",1013,616,219,57,null,1,"play",19)
	else:txt("等待房主开始或自动返回房间",813,616,416,57,17,C.cyan,2)
	if data.reduce:skip()
func skip():
	duration=2.
	for n in tallies:n[0].text=str(n[1])
	controls.skip.hide()
func tick(dt):
	if final:
		if view and not data.reduce:view.item.celebrate=smoothstep(.08,.61,duration)
		if duration<1.25:
			duration+=dt
			for n in tallies:n[0].text=str(roundi(n[1]*(1.-pow(maxf(0.,1.-duration/1.25),3))))
			if duration>=1.25:skip()
		return
	timer-=dt
	if timer<=0:
		refresh()
		timer=.32
func on_back():
	if final:skip()
	else:u.open("play")
	return true
