extends RefCounted
const CUES=["body","head","guard","shatter","visor","finish","chain","low","empty"]
var next={}
var bursts=[]
func install(bank):
	for cue in CUES:
		for style in 3:
			var key=cue+str(style)
			bank[key]=load("res://audio/combat/"+key+".wav")
	for i in 11:
		var key="surface"+str(i)
		bank[key]=load("res://audio/combat/"+key+".wav")
func play(sound,key,style=-1,at=null):
	if style<0:style=sound.game.ui.state.hit_style
	if style>=3 and at==null:return
	var now=Time.get_ticks_msec()
	if now<next.get(key,0):return
	next[key]=now+int({"low":2100,"empty":550,"body":78,"guard":85}.get(key,47))
	while bursts and now-bursts[0]>130:bursts.pop_front()
	if bursts.size()>=6 and (at!=null or key in ["body","guard"]):return
	var db=sound.rng.randf_range(-3.2,-1.6)-minf(10.,bursts.size()*1.65)
	bursts.append(now)
	if at==null:sound.play(key+str(style),db)
	else:sound.emit_at(key,at,db-4.)
func confirm(sound,e):
	if e.kill:play(sound,"finish")
	elif e.zone==0:play(sound,"head")
	elif e.absorbed:play(sound,"guard")
	else:play(sound,"body")
	if e.helmet_break:play(sound,"visor")
	if e.armor_break:play(sound,"shatter")
