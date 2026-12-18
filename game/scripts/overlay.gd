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
var light=PackedColorArray([Color.WHITE])

func setup():
	for i in 5:maps.append(load("res://navigation/zone%d.png"%i))
	for i in 64:
		var unit=Vector2.RIGHT.rotated(i*TAU/64.)
		ring.append(Vector2(126,123)+unit*93.)
		uv.append(Vector2(.5,.5)+unit*Vector2(.5,.4))
	saved.load("user://record.cfg")

func reset():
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
	if combo>=2 and game.ui.state.chain:
		game.sound.combat.play(game.sound,"chain")
		game.sound.speak(combo_text())

func combo_text():
	return ["","","双杀","三杀","四连击","五连击"][combo] if combo<=5 else str(combo)+" 连击"

func finish(game):
	var best=game.contest.stats.best()
	if best:
		mvp="MVP    "+best.nick+"     /     %d 次击败"%best.kills
	if not game.contest.participant(game.me) or OS.get_cmdline_user_args().has("--offline-check"):return
	var fields={"局数":1,"胜场":int(game.contest.won(game.me)),"击败":game.me.kills,"阵亡":game.me.deaths}
	var mode="练习" if game.solo and not game.squad.offline else "人机" if game.solo else "局域网"
	for k in fields:saved.set_value(mode,k,saved.get_value(mode,k,0)+fields[k])
	saved.save("user://record.cfg")

func update(game,dt):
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


func pos2(v):
	return Vector2(v.x,v.z)

func radar(ui,full):
	var game=ui.game
	var me=game.me
	var spin=me.rotation.y if not full and ui.state.rotate else 0.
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
		var coords=uv
		if spin:
			coords=PackedVector2Array()
			for v in ring:coords.append(Vector2(.5,.5)+(v-mid).rotated(-spin)/Vector2(186.,232.5))
		ui.draw_polygon(ring,light,coords,maps[game.map_id])
		ui.draw_arc(mid,94,0,TAU,96,ui.LINE,2,true)
		ui.draw_arc(mid,97,-1.86,-1.28,24,ui.MINT,3,true)
		var north=mid+Vector2.UP.rotated(spin)*82
		ui.label(north.x,north.y+5,"N",12,ui.MILK,ui.display,true)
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
		var d=pos2(p.position).rotated(spin)*zoom
		if not full:d=d.limit_length(85)
		var pt=mid+d
		var forward=Vector2.UP.rotated(spin-p.rotation.y)
		var side=forward.orthogonal()
		var size=9 if p.mine else 7
		ui.draw_circle(pt,size,Color(ui.INK,.85))
		ui.poly([pt+forward*size,pt-forward*size*.7+side*size*.77,pt-forward*size*.35,pt-forward*size*.7-side*size*.77],ui.GOLD if p.mine else ui.MINT)
	for pin in game.comms.pins.values():
		var pt=mid+(pos2(pin[0]).rotated(spin)*zoom).limit_length(300. if full else 85.)
		ui.draw_arc(pt,10+fposmod(pin[1],1.)*8.,0,TAU,32,ui.GOLD,2,true)
