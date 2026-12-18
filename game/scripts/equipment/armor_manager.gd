extends RefCounted
const DB=preload("res://scripts/catalog.gd")
static func cost(p,id):
	var total=0
	for part in [DB.VEST,DB.HELMET]:
		if id not in [DB.BUNDLE,part]:continue
		var piece=DB.item(part)
		var missing=maxi(0,piece.power-(p.armor if part==DB.VEST else p.helmet))
		total+=ceili(float(piece.price)*missing/piece.power)
	return total
static func wear(p,id):
	if id in [DB.VEST,DB.BUNDLE]:p.armor=DB.item(DB.VEST).power
	if id in [DB.HELMET,DB.BUNDLE]:p.helmet=DB.item(DB.HELMET).power
