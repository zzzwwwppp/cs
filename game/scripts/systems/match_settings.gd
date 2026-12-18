extends Resource
const NAMES=["团队竞赛","回合竞技","个人竞技","据点争夺","夺旗","装备轮换"]
const ABOUT=["率先达到目标分数的一方获胜","每回合一条生命，存活人数优先，其次比较生命总和","独立排名，率先达标或限时结束时领先者获胜","进入 A、B、C 据点，占领后持续得分","夺取对方旗帜，带回己方基地得分","全员按同一顺序升级，完成最后一级获胜"]
@export var kind=0
@export var cap=10
@export var join=true
@export var watch=true
@export var seconds=120
@export var buy=15
@export var need=13
@export var swap=true
@export var overtime=true
@export var friendly=false
@export var match_numbers=false
@export var limit=0
@export var personal=30
@export var control=200
@export var flags=3
@export var per_level=1
@export var randomize=false
@export var each_life=true
@export var start=800
@export var ceiling=16000
@export var win=3000
@export var loss=1500
@export var extra=500
@export var performance=300
@export var objective=500
@export var warmup=0
@export var target=30
@export var free=false
@export var restrict_team=false
@export var infinite_ammo=false
@export var infinite_cash=false
@export var low_gravity=false
@export var quick_spawn=false
@export var no_guard=false
@export var full_guard=false
@export var health=100
@export var delay=3
@export var loadout=0
@export var fixed=0
@export var party=0
@export var auto_fill=true
const LOADOUT=["标准","仅近战","仅手枪","随机装备","统一装备"]
const PARTY=["均衡对战","快速单挑","真人组队"]
const DB=preload("res://scripts/catalog.gd")
func normalize():
	if party==1:
		cap=2
		kind=0
	if party==2 and kind in [2,5]:kind=0
	if kind==5:loadout=0
	if no_guard:full_guard=false
	if loadout in [3,4]:restrict_team=false
	fixed=clampi(fixed,0,DB.GUNS.size()-1)
	start=mini(start,ceiling)
func wait_time():return 1.0 if quick_spawn else float(delay)
func apply_kit(p):
	p.hp=health
	if no_guard or kind==1:p.armor=0;p.helmet=0
	elif full_guard or kind==2:p.armor=DB.item(DB.VEST).power;p.helmet=DB.item(DB.HELMET).power
	if kind==5:return
	if loadout:
		p.basic_kit()
		if loadout==1:
			p.pack[1]=-1
			p.preferred=p.knife
		elif loadout in [3,4]:
			var id=DB.GUNS.pick_random() if loadout==3 else DB.GUNS[fixed]
			p.pack[1]=-1
			p.pack[DB.item(id).pocket]=id
			p.preferred=id
		p.set_tool(p.preferred)
	elif restrict_team and p.pack[0]>=0 and DB.item(p.pack[0]).team not in [-1,p.team]:
		p.pack[0]=DB.AR47 if p.team==0 else DB.MX4
		p.preferred=p.pack[0]
		p.set_tool(p.preferred)
const KEYS=["target","free","restrict_team","infinite_ammo","infinite_cash","low_gravity","quick_spawn","no_guard","full_guard","health","delay","loadout","fixed","party","auto_fill","match_numbers","kind","cap","join","watch","seconds","buy","need","swap","overtime","friendly","limit","personal","control","flags","per_level","randomize","each_life","start","ceiling","win","loss","extra","performance","objective","warmup"]
func pack():
	var out={}
	for k in KEYS:out[k]=get(k)
	return out
func apply(values):
	for k in KEYS:
		if values.has(k):set(k,values[k])
func goal():
	return [target,need,personal,control,flags,DB.GUNS.size()*per_level][kind]
func summary():
	match kind:
		1:return "%d 胜  ·  每局 %d 秒  ·  购买 %d 秒"%[need,seconds,buy]
		2:return "%d 分  ·  "%personal+("%d 分钟"%(limit/60) if limit else "不限时")
		3:return "%d 分  ·  三处据点"%control
		4:return "%d 面旗  ·  掉落 15 秒归位"%flags
		5:return "%d 级  ·  每级 %d 分"%[DB.GUNS.size(),per_level]
	return "%d 分  ·  %d 秒复活"%[target,wait_time()]
