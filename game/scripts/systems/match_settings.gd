extends Resource
const NAMES=["团队竞赛","回合竞技","个人竞技","据点争夺","夺旗","装备轮换"]
const ABOUT=["先获 30 分，阵亡 3 秒后复活","每回合一条生命，存活人数优先，其次比较生命总和","独立排名，率先达标或限时结束时领先者获胜","进入 A、B、C 据点，占领后持续得分","夺取对方旗帜，带回己方基地得分","全员按同一顺序升级，完成最后一级获胜"]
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
const KEYS=["match_numbers","kind","cap","join","watch","seconds","buy","need","swap","overtime","friendly","limit","personal","control","flags","per_level","randomize","each_life","start","ceiling","win","loss","extra","performance","objective","warmup"]
func pack():
	var out={}
	for k in KEYS:out[k]=get(k)
	return out
func apply(values):
	for k in KEYS:
		if values.has(k):set(k,values[k])
func goal():
	return [30,need,personal,control,flags,15*per_level][kind]
func summary():
	match kind:
		1:return "%d 胜  ·  每局 %d 秒  ·  购买 %d 秒"%[need,seconds,buy]
		2:return "%d 分  ·  "%personal+("%d 分钟"%(limit/60) if limit else "不限时")
		3:return "%d 分  ·  三处据点"%control
		4:return "%d 面旗  ·  掉落 15 秒归位"%flags
		5:return "15 级  ·  每级 %d 分"%per_level
	return "30 分  ·  3 秒复活"
