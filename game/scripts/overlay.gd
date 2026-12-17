extends RefCounted
const CENTER=Vector2(640,360)
var maps=[]
var ring=PackedVector2Array()
var uv=PackedVector2Array()
var damage_dir=0.
var warning=0.
var combo=0
var chain=0.
var refresh=0.
var net="本机"
var saved=ConfigFile.new()
var mvp=""
var podium:SubViewport
var champ
var podium_time=0.
var best_team=0
var best_nick=""
var light=PackedColorArray([Color.WHITE])

func setup():
	for i in 5:maps.append(load("res://navigation/zone%d.png"%i))
	for i in 64:
		var unit=Vector2.RIGHT.rotated(i*TAU/64.)
		ring.append(Vector2(126,123)+unit*93.)
		uv.append(Vector2(.5,.5)+unit*Vector2(.5,.4))
	saved.load("user://record.cfg")

func reset():
	close_podium()
	chain=0.
	combo=0
	mvp=""
	warning=0
	net="本机"
	refresh=0

func hurt(me,source):
	var d=source-me.position
	damage_dir=atan2(d.z,d.x)+me.rotation.y
	warning=.72

func point(game):
	combo=combo+1 if chain>0 else 1
	chain=4.5
	if combo>=2:
		game.sound.play("combo")
		game.sound.speak(combo_text())

func combo_text():
	return ["","","双杀","三杀","四连击","五连击"][combo] if combo<=5 else str(combo)+" 连击"

func finish(game):
	var best=game.contest.stats.best()
	if best:
		mvp="MVP    "+best.nick+"     /     %d 次击败"%best.kills
		if DisplayServer.get_name()!="headless":show_champion(game,best)
	if not game.contest.participant(game.me) or OS.get_cmdline_user_args().has("--offline-check"):return
	var fields={"局数":1,"胜场":int(game.contest.won(game.me)),"击败":game.me.kills,"阵亡":game.me.deaths}
	var mode="练习" if game.solo and not game.squad.offline else "人机" if game.solo else "局域网"
	for k in fields:saved.set_value(mode,k,saved.get_value(mode,k,0)+fields[k])
	saved.save("user://record.cfg")

func close_podium():
	if is_instance_valid(podium):podium.queue_free()
	podium=null
	champ=null

func show_champion(game,best):
	close_podium()
	podium_time=0.
	best_team=best.team
	best_nick=best.nick
	podium=SubViewport.new()
	podium.size=Vector2i(540,804)
	podium.transparent_bg=true
	podium.own_world_3d=true
	game.ui.add_child(podium)
	var camera=Camera3D.new()
	podium.add_child(camera)
	camera.position=Vector3(0,1.11,3.35)
	camera.look_at(Vector3(0,1.025,0))
	camera.fov=37.
	camera.current=true
	for i in 2:
		var lamp=DirectionalLight3D.new()
		podium.add_child(lamp)
		lamp.rotation_degrees=Vector3(-33,35 if i==0 else -114,0)
		lamp.light_energy=1.85
		if i==1:lamp.light_color=Color("9bdffe")
	champ=game.arena.character(best_team,posmod(best.uid,2))
	podium.add_child(champ)
	champ.rotation.y=PI-.32

func draw_podium(ui):
	if not is_instance_valid(podium):return
	ui.rect(19,92,324,536,Color(ui.INK,.91))
	ui.rect(19,92,324,5,ui.TEAM[best_team])
	ui.label(51,141,"M V P",28,ui.GOLD,ui.display)
	ui.label(301,140,ui.SIDE[best_team],17,ui.MILK,ui.bold,true)
	ui.draw_texture_rect(podium.get_texture(),Rect2(44,154,274,408),false)
	ui.label(181,595,best_nick,23,ui.MINT,ui.bold,true,270)

func update(game,dt):
	if is_instance_valid(podium):
		if game.ui.page!="end":close_podium()
		elif champ.has_method("advance"):
			podium_time+=dt
			champ.celebrate=smoothstep(.08,.61,podium_time)
			champ.rotation.y=PI-.30+.15*sin(podium_time)
			champ.advance(dt)
	warning=maxf(0,warning-dt)
	chain=maxf(0,chain-dt)
	if not game.me:return
	if game.me.hp<=0:chain=0.
	refresh-=dt
	if refresh>0:return
	refresh=.5
	net="本机" if game.solo else "房主"
	if not game.server and game.multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		var peer=game.multiplayer.multiplayer_peer.get_peer(1)
		if peer:
			var ping=peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
			var lost=peer.get_statistic(ENetPacketPeer.PEER_PACKET_LOSS)*100./65536.
			net="%d ms   丢包 %.1f%%"%[ping,lost]
	net="%d FPS   ·   "%Engine.get_frames_per_second()+net

func pos2(v):
	return Vector2(v.x,v.z)

func radar(ui,full):
	var game=ui.game
	var me=game.me
	var mid=CENTER if full else Vector2(126,123)
	var zoom=10. if full else 93./24.

	if full:
		ui.rect(0,0,1280,720,Color(ui.INK,.85))
		ui.rect(395,55,490,610,ui.LINE)
		ui.draw_texture_rect(maps[game.map_id],Rect2(400,60,480,600),false)
		ui.label(86,126,game.arena.TITLES[game.map_id],27,ui.MILK,ui.bold)
		ui.label(86,176,"北  ↑     /     高处为浅色",17,ui.MUTED)
		ui.label(86,215,"黄色  我     青色  队友",17,ui.MUTED)
		ui.label(86,254,"C   快捷消息与位置标记",17,ui.MINT)
		ui.label(86,618,"松开地图键返回",18,ui.GOLD)
	else:
		ui.draw_circle(mid,100,Color(ui.INK,.94))
		ui.draw_polygon(ring,light,uv,maps[game.map_id])
		ui.draw_arc(mid,94,0,TAU,96,ui.LINE,2,true)
		ui.draw_arc(mid,97,-1.86,-1.28,24,ui.MINT,3,true)
		ui.label(126,45,"N",12,ui.MILK,ui.display,true)
	game.contest.targets.radar(ui,mid,zoom,full)
	var row=0
	var alive=0
	for p in game.players.values():
		if game.contest.personal() and not p.mine:continue
		if p.team!=me.team:continue
		if full:
			var color=ui.MINT if p.hp>0 else ui.MUTED
			ui.label(937,159+62*row,p.nick,18,color,ui.bold)
			ui.label(937,183+62*row,"%d HP"%p.hp if p.hp>0 else "等待复活",15,ui.MUTED)
			row+=1
		if p.hp<=0:continue
		alive+=1
		var d=pos2(p.position)*zoom
		if not full:d=d.limit_length(85)
		var pt=mid+d
		var forward=Vector2.UP.rotated(-p.rotation.y)
		var side=forward.orthogonal()
		var size=9 if p.mine else 7
		ui.draw_circle(pt,size,Color(ui.INK,.85))
		ui.poly([pt+forward*size,pt-forward*size*.7+side*size*.77,pt-forward*size*.35,pt-forward*size*.7-side*size*.77],ui.GOLD if p.mine else ui.MINT)
	for pin in game.comms.pins.values():
		var pt=mid+(pos2(pin[0])*zoom).limit_length(300. if full else 85.)
		ui.draw_arc(pt,10+fposmod(pin[1],1.)*8.,0,TAU,32,ui.GOLD,2,true)
	if not full:
		ui.rect(27,231,231,30,Color(ui.INK,.9))
		ui.label(39,252,net,14,ui.MUTED,ui.bold,false,211)
		ui.rect(236,32,143,34,Color(ui.INK,.9))
		ui.rect(236,32,4,34,ui.TEAM[me.team])
		ui.label(251,55,"个人排名    #%d"%(game.contest.ranked().find(me)+1) if game.contest.personal() else ui.SIDE[me.team]+"   %d 人存活"%alive,15,ui.MILK,ui.bold)

func feedback(ui):
	var game=ui.game
	var clock=maxi(0,600-int(game.room.round_time))
	if game.contest.personal():game.contest.individual_hud(ui)
	elif game.contest.cfg.kind==1:game.contest.hud(ui)
	else:
		ui.label(640,43,"目标 "+str(game.contest.cfg.goal()),14,ui.MUTED,ui.bold,true)
		ui.label(640,69,"%02d:%02d"%[clock/60,clock%60] if clock else "加时",21,ui.MILK,ui.display if clock else ui.bold,true)
	if warning>0 and game.me.hp>0:
		ui.draw_arc(CENTER,119.,damage_dir-.43,damage_dir+.43,36,Color(ui.TEAM[0],minf(1,warning*2.)),6.,true)
	if combo>=2 and chain>2.:
		ui.rect(548,127,184,43,Color(ui.INK,.85))
		ui.label(640,157,combo_text(),22,ui.GOLD,ui.bold,true)
	radar(ui,false)
	game.contest.targets.hud(ui)
	if not game.me.aim:game.arena.climate.hud(ui,game.me)
