extends Control
# Coordinates in a 160 x 240 front view. Anatomical left appears at viewer right.
const Z=preload("res://scripts/combat/zones.gd")
const PIECES=[
	[80,19,80,22,33],[80,56,80,67,57],[80,96,80,113,47],
	[119,52,129,83,19],[41,52,31,83,19],
	[130,95,135,120,16],[30,95,25,120,16],
	[136,133,136,140,14],[24,133,24,140,14],
	[96,135,99,169,26],[64,135,61,169,26],
	[99,186,101,217,19],[61,186,59,217,19],
	[101,231,114,231,14],[59,231,46,231,14]]
var values=[]
static func paint(canvas,origin,k,amounts):
	var top=1
	for n in amounts:top=maxi(n,top)
	for i in 15:
		var part=PIECES[i]
		var a=origin+Vector2(part[0],part[1])*k
		var b=origin+Vector2(part[2],part[3])*k
		var w=part[4]*k
		var c=Color("364c60")
		if amounts[i]:
			c=Color("40cee8").lerp(Color("ffad51") if i!=0 else Color("ff6551"),sqrt(float(amounts[i])/top))
		canvas.draw_line(a,b,c,w,true)
		canvas.draw_circle(a,w*.5,c,true,-1.,true)
		canvas.draw_circle(b,w*.5,c,true,-1.,true)
func _draw():
	if values.size()==15:paint(self,Vector2.ZERO,size.y/240.,values)
