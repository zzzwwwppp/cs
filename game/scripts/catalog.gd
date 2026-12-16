extends RefCounted

const Spec = preload("res://scripts/spec.gd")
const GROUPS = ["手枪","冲锋枪","步枪","狙击枪","重型装备","投掷道具","防护装备"]
const KIT = [
	preload("res://gear/00.tres"),
	preload("res://gear/01.tres"),
	preload("res://gear/02.tres"),
	preload("res://gear/03.tres"),
	preload("res://gear/04.tres"),
	preload("res://gear/05.tres"),
	preload("res://gear/06.tres"),
	preload("res://gear/07.tres"),
	preload("res://gear/08.tres"),
	preload("res://gear/09.tres"),
	preload("res://gear/10.tres"),
	preload("res://gear/11.tres"),
	preload("res://gear/12.tres"),
	preload("res://gear/13.tres"),
	preload("res://gear/14.tres"),
	preload("res://gear/15.tres"),
	preload("res://gear/16.tres"),
	preload("res://gear/17.tres"),
	preload("res://gear/18.tres"),
	preload("res://gear/19.tres"),
	preload("res://gear/20.tres"),
	preload("res://gear/21.tres"),
	preload("res://gear/22.tres"),
	preload("res://gear/23.tres"),
]

static func item(id: int) -> Spec:
	return KIT[id]

static func filled() -> Array:
	var stock := []
	for entry in KIT:
		stock.append(entry.capacity)
	return stock
