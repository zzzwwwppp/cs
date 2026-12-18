extends RefCounted
const Spec=preload("res://scripts/spec.gd")
enum {AR47, V9, AX90, P9, H50, K45, MX4, S56, SG12, TANTO, FOLD, CURVE, BLAST, SMOKE, FLASH, HEAT, DECOY, VEST, HELMET, BUNDLE}
const GROUPS=["手枪","冲锋枪","步枪","狙击枪","霰弹枪","投掷道具","防护装备"]
const KIT=[
	preload("res://gear/ar47.tres"),
	preload("res://gear/v9.tres"),
	preload("res://gear/ax90.tres"),
	preload("res://gear/p9.tres"),
	preload("res://gear/h50.tres"),
	preload("res://gear/k45.tres"),
	preload("res://gear/mx4.tres"),
	preload("res://gear/s56.tres"),
	preload("res://gear/sg12.tres"),
	preload("res://gear/tanto.tres"),
	preload("res://gear/fold.tres"),
	preload("res://gear/curve.tres"),
	preload("res://gear/blast.tres"),
	preload("res://gear/smoke.tres"),
	preload("res://gear/flash.tres"),
	preload("res://gear/heat.tres"),
	preload("res://gear/decoy.tres"),
	preload("res://gear/vest.tres"),
	preload("res://gear/helmet.tres"),
	preload("res://gear/bundle.tres"),
]
const GUNS=[P9,H50,V9,K45,AR47,MX4,S56,SG12,AX90]
const KNIVES=[TANTO,FOLD,CURVE]
const THROWS=[SMOKE,FLASH,BLAST,HEAT,DECOY]
const GUARDS=[VEST,HELMET,BUNDLE]
const LEGACY=[AR47,V9,AX90,P9,H50,P9,K45,V9,AR47,MX4,S56,AX90,SG12,SG12,MX4,BLAST,SMOKE,FLASH,HEAT,DECOY,VEST,HELMET,TANTO,-1]
const BAG_LIMIT=5
static func valid(id):return typeof(id)==TYPE_INT and id>=0 and id<KIT.size()
static func item(id:int)->Spec:return KIT[id] if valid(id) else KIT[P9]
static func lookup(code,otherwise=P9):
	if code is String:
		for entry in KIT:
			if entry.code==code:return entry.id
	if code is int and code>=0 and code<LEGACY.size() and LEGACY[code]>=0:return LEGACY[code]
	return otherwise
static func filled(spares=false)->Array:
	var stock=[]
	for e in KIT:stock.append(e.reserve if spares else e.capacity if e.firearm() else 0)
	return stock
static func ready_kit(team,knife):
	return [AR47 if team==0 else MX4,P9,knife,-1,-1]
static func restore(values):
	var ids=[]
	if values is Array:
		for v in values:
			var id=lookup(v,-1)
			if valid(id) and id not in ids and id not in KNIVES:ids.append(id)
	return ids
static func count(p):
	var n=0
	for id in THROWS:n+=p.ammo[id]
	return n
static func held(p,id):
	return valid(id) and (p.ammo[id]>0 if id in THROWS else id in p.pack)
static func selectables(p):
	var ids=[]
	for id in p.pack:
		if valid(id) and id not in THROWS:ids.append(id)
	for id in THROWS:
		if p.ammo[id]>0:ids.append(id)
	return ids
static func next_throw(p):
	for i in range(1,THROWS.size()+1):
		var id=THROWS[posmod(THROWS.find(p.slot)+i,THROWS.size())]
		if p.ammo[id]>0:return id
	return -1
static func wheel(p,step):
	var ids=selectables(p)
	return ids[posmod(ids.find(p.slot)+step,ids.size())] if ids else -1
