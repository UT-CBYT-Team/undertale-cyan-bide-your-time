class_name ItemMonsterCandy
extends BaseItem


var DATA := {
	"name": "怪物糖果",
	"heal": 5.0,
	"used_text": ["[*]你食用了怪物糖果"],
	"info_text": [],
	"drop_text": [],
	"effects": [5.0],
}


func _get_display_name() -> StringName:
	return DATA["name"]


func _get_id() -> StringName:
	return "item:monster_candy"


# 基础资料（ID、类别、装备数值）来自 BaseItem，文本与 effects 由 DATA 覆盖。
func get_item_data() -> Dictionary:
	var data : Dictionary = super.get_item_data()
	data.merge(DATA, true)
	return data
