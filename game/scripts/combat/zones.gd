extends RefCounted
enum Part {HEAD,CHEST,ABDOMEN,LEFT_UPPER_ARM,RIGHT_UPPER_ARM,LEFT_FOREARM,RIGHT_FOREARM,LEFT_HAND,RIGHT_HAND,LEFT_THIGH,RIGHT_THIGH,LEFT_SHIN,RIGHT_SHIN,LEFT_FOOT,RIGHT_FOOT}
const NAMES=["头部","胸部","腹部","左上臂","右上臂","左前臂","右前臂","左手","右手","左大腿","右大腿","左小腿","右小腿","左脚","右脚"]
const COLORS=["ffc55a","5ddcfa","5db5ff","ff8445","ff8445","fb6989","fb6989","ffdfab","ffdfab","62dd9b","62dd9b","30c8c1","30c8c1","bea1ff","bea1ff"]
static func name_of(zone):return NAMES[zone] if zone>=0 and zone<15 else "范围"
