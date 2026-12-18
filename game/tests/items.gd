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
	var DB=game.DB
	for i in DB.GUNS:
		game.action(i if DB.held(p,i) else 100+i)
		check(p.slot==i and i in p.pack,"equip "+str(i))
	for i in DB.KNIVES:
		p.pack[2]=i
		p.knife=i
		game.action(i)
		game.action(31)
		check(p.slot==i and p.spec.melee(),"blade "+str(i))
	game.field.reset()
	game.action(p.pack[0])
	var chosen=p.slot
	game.economy=true
	game.buy_left=60.
	p.cash=1000
	game.action(100+DB.VEST)
	check(p.armor==50 and p.cash==350 and p.slot==chosen,"worn")
	game.action(100+DB.BUNDLE)
	game.action(100+DB.BUNDLE)
	check(p.helmet==25 and p.cash==0 and p.slot==chosen,"bundle")
	p.helmet=0
	game.action(100+DB.HELMET)
	check(not p.helmet,"credit")
	p.cash=350
	game.action(100+DB.HELMET)
	check(p.helmet==25 and not p.cash and p.slot==chosen,"helmet")
	game.economy=false
	for i in DB.THROWS:game.action(100+i)
	game.action(100+DB.SMOKE)
	check(DB.count(p)==5,"bag limit")
	for i in DB.THROWS:
		game.action(i)
		await frames(65)
		p.pitch=-.62
		game.tap=true
		await frames(3)
		check(game.field.entries.size()==1 and game.field.entries.values()[0].phase==0,"flying "+str(i))
		await frames(22)
		check(game.field.entries.size()==1 and game.field.entries.values()[0].phase==1,"impact "+str(i))
		if i==DB.FLASH: check(game.ui.glare>0,"flash")
		await frames(600)
		check(game.field.entries.is_empty(),"expired "+str(i))
	game.action(100+DB.AX90)
	game.field.reset()
	game.action(31)
	var obj: int=game.field.nearest(p)
	check(obj>0 and p.slot!=2,"drop")
	game.action(32,obj)
	check(p.slot==2 and not game.field.entries.has(obj),"take")
	game.action(32,obj)
	check(p.pack.count(2)==1,"no duplicate")
	check(DB.count(p)==0 and p.slot in DB.GUNS,"empty throw return")
	print("FIELD ERRORS ",errors)
	quit(errors)
