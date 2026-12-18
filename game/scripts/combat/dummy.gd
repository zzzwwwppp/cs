extends StaticBody3D
var uid=-100
var nick="训练靶"
var life=0
var armor=0
var helmet=0
var hp=100:
	set(value):
		hp=value
		set_meta("hp",value)
var origin=Vector3.ZERO
var armored=false
func reset_target():
	hp=100
	life+=1
	armor=50 if armored else 0
	helmet=25 if armored else 0
	set_meta("wake",0.)
