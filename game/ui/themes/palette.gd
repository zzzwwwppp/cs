extends RefCounted
const ink=Color("10151c")
const white=Color("f2f5f8")
const muted=Color("a5b5c5")
const orange=Color("ff942e")
const cyan=Color("45c8f5")
const green=Color("43d19e")
const red=Color("e95454")
const panel=Color("182330ed")
const raised=Color("253343ea")
const selected=Color("1b3c50")
const line=Color("405265a3")
const TYPE=preload("res://ui/fonts/NotoSansSC.ttf")
static var fonts={}
static var icons={}
static var cached
static func font(weight):
	if not fonts.has(weight):
		var f=FontVariation.new()
		f.base_font=TYPE
		f.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):weight}
		fonts[weight]=f
	return fonts[weight]
static func theme():
	if not cached:
		cached=Theme.new()
		cached.default_font=font(500)
		cached.default_font_size=16
	return cached
static func icon(k):
	if not icons.has(k):icons[k]=load("res://ui/icons/"+k+".svg")
	return icons[k]
static func box(bg,edge=Color.TRANSPARENT,radius=6):
	var style=StyleBoxFlat.new()
	style.bg_color=bg
	style.set_corner_radius_all(radius)
	if edge.a>0:
		style.set_border_width_all(1)
		style.border_color=edge
	return style
