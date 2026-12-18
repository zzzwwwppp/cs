extends Resource
@export_range(0.,5.,.01) var head=2.5
@export_range(0.,5.,.01) var chest=1.
@export_range(0.,5.,.01) var abdomen=1.1
@export_range(0.,5.,.01) var upper_arm=.8
@export_range(0.,5.,.01) var forearm=.75
@export_range(0.,5.,.01) var hand=.65
@export_range(0.,5.,.01) var thigh=.85
@export_range(0.,5.,.01) var shin=.7
@export_range(0.,5.,.01) var foot=.6
@export_range(0.,1.,.01) var helmet_ratio=.8
@export_range(0.,1.,.01) var armor_ratio=1.
@export var mode_percent=PackedInt32Array([100,100,100,100,100,100])
func multiplier(zone:int)->float:
	match zone:
		0:return head
		1:return chest
		2:return abdomen
		3,4:return upper_arm
		5,6:return forearm
		7,8:return hand
		9,10:return thigh
		11,12:return shin
		13,14:return foot
	return 1.
