extends SceneTree
var game
var errors := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool,title: String) -> void:
	if not ok: errors+=1
	print("PASS " if ok else "FAIL ",title)
func frames(n: int) -> void:
	for i in n: await physics_frame
func run() -> void:
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start_host(true)
	await frames(3)
	var p=game.me
	for i in 24:
		game.action(100+i)
		check(p.slot==i and i in p.pack,"equip "+str(i))
	for i in [20,21,23]:
		game.action(100+i)
		p.hp=60
		await frames(65)
		game.tap=true
		await frames(4)
	check(p.armor==50 and p.helmet==25 and p.hp==100,"armor helmet heal")
	for i in range(15,20):
		game.action(100+i)
		await frames(65)
		p.pitch=-.62
		game.tap=true
		await frames(3)
		check(game.field.entries.size()==1 and game.field.entries.values()[0].phase==0,"flying "+str(i))
		await frames(22)
		check(game.field.entries.size()==1 and game.field.entries.values()[0].phase==1,"impact "+str(i))
		if i==17: check(game.ui.glare>0,"flash")
		await frames(600)
		check(game.field.entries.is_empty(),"expired "+str(i))
	game.action(102)
	game.action(31)
	var obj: int=game.field.nearest(p)
	check(obj>0 and p.slot!=2,"drop")
	game.action(32,obj)
	check(p.slot==2 and not game.field.entries.has(obj),"take")
	game.action(32,obj)
	check(p.pack.count(2)==1,"no duplicate")
	game.economy=true
	game.buy_left=30
	var cash: int=p.cash
	game.action(108)
	check(p.cash==cash-2650 and p.slot==8,"paid")
	game.action(109)
	check(p.slot==8,"insufficient")
	game.buy_left=0
	game.action(103)
	check(p.slot==8,"shop timeout")
	print("FIELD ERRORS ",errors)
	quit(errors)
