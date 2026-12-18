extends SceneTree
var game
var role := ""
var phase := 0
var at := 0
var done := false
var seen := {}
func _initialize() -> void:
	role = OS.get_cmdline_user_args()[0]
	boot.call_deferred()

func boot() -> void:
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.nickname=role
	if role=="host":
		game.map_id=3
		game.start_host(false)
		print("HOST_READY")
	else:
		game.join_room("127.0.0.1")
func check(ok: bool,msg: String) -> void:
	print("PASS " if ok else "FAILED ",role," ",msg)
	if not ok:
		done=true
		quit(1)
func finish() -> void:
	done=true
	print("FINISHED ",role)
	quit()
func _physics_process(_dt: float) -> bool:
	var now := Time.get_ticks_msec()
	if done or not game: return false
	if now>26000:
		check(false,"timeout phase %d"%phase)
		return false
	if not game.active: return false
	var p=game.me
	var f=game.field
	if role=="host":
		match phase:
			0:
				if game.players.size()==2:
					game.action(100+game.DB.VEST)
					game.action(100+game.DB.VEST)
					phase=1
					at=now
			1:
				if now-at>400:
					game.tap=true
					phase=2
			2:
				if p.armor==50:
					game.action(100+game.DB.SMOKE)
					game.action(game.DB.SMOKE)
					p.pitch=-.78
					phase=3
					at=now
			3:
				if now-at>1100:
					game.tap=true
					phase=4
			4:
				if f.entries.size()==2 and f.entries.values().any(func(e):return e.phase==1):
					for k in f.entries.keys():
						if f.entries[k].phase==2:f.remove(k)
					game.action(100+game.DB.FLASH)
					game.action(game.DB.FLASH)
					game.action(31)
					check(f.entries.size()==2,"zone plus drop")
					var remote=game.players.values()[1]
					check(remote.slot==game.DB.S56 and remote.aim==1 and remote.cash==3200,"remote optic + cost")
					print("ADD_EIGHT")
					phase=5
			5:
				if game.players.size()==3 and f.entries.size()==1:
					var holders:=0
					for peer in game.players.values():
						if peer.ammo[game.DB.FLASH]==1: holders+=1
					check(holders==1,"two requests one owner")
					phase=6
					at=now
			6:
				if now-at>850:
					game.switch_level(4)
					phase=7
					at=now
			7:
				if now-at>1200:
					check(f.entries.is_empty(),"map cleared")
					game.switch_level(1)
					phase=8
					at=now
			8:
				if now-at>1400:
					finish()
	else:
		match phase:
			0:
				check(game.map_id==3 and game.arena.level==3 and not game.economy,"initial map and economy")
				if role=="client":
					game.action(100+game.DB.S56)
					phase=1
				else: phase=2
			1:
				if p.slot==game.DB.S56:
					check(p.cash==3200,"client balance")
					game.aim_input(true)
					phase=2
			2:
				if f.entries.size()==2 and game.players.size()==3 and game.players[1].armor==50:
					var drop=-1
					var zone=false
					for k in f.entries:
						var entry=f.entries[k]
						if entry.phase==2: drop=k
						if entry.phase==1 and entry.id==game.DB.SMOKE and entry.life>0: zone=true
					check(zone and drop!=-1,"replicated smoke, armor and pickup")
					p.position=f.entries[drop].pos
					p.position.y=.04
					at=now
					phase=3
			3:
				if now-at>350:
					game.action(32,f.nearest(p))
					phase=4
			4:
				if game.stage==1:
					check(game.map_id==4 and game.arena.level==4 and f.entries.is_empty() and p.aim==0,"switch neon and reset")
					phase=5
			5:
				if game.stage==2 :
					check(game.map_id==1 and game.arena.level==1 and p.cash==3200 and p.hp==100,"second switch and basic kit")
					finish()
	return false
