extends SceneTree
const DB=preload("res://scripts/catalog.gd")
const Armor=preload("res://scripts/equipment/armor_manager.gd")
func _initialize():
	var bad=0
	var ids=[]
	for i in DB.KIT.size():
		var e=DB.item(i)
		if i!=e.id or DB.lookup(e.code)!=i or e.code in ids:bad+=1
		ids.append(e.code)
		if e.firearm()!=(i in DB.GUNS) or e.passive()!=(i in DB.GUARDS):bad+=1
	var p={"armor":0,"helmet":0,"ammo":DB.filled()}
	if Armor.cost(p,DB.BUNDLE)!=1000:bad+=1
	Armor.wear(p,DB.VEST)
	if Armor.cost(p,DB.BUNDLE)!=350:bad+=1
	Armor.wear(p,DB.BUNDLE)
	if Armor.cost(p,DB.BUNDLE)!=0:bad+=1
	if DB.restore([0,3,22,16,23,55555])!=[DB.AR47,DB.P9,DB.SMOKE]:bad+=1
	print("REGISTRY ",ids," ERRORS ",bad)
	quit(bad)
