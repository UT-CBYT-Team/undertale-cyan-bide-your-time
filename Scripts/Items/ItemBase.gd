# ============================================================================
# 文件：Scripts/Items/ItemBase.gd
# 作用：物品基类（class_name：BaseItem，@abstract，RefCounted）。
# 读码提示：子类实现显示名和 ID，并按需重写 _get_type / _get_value 以及 _used / _info / _drop 来填充对应文本。
# 读码提示：_used / _info / _drop 只负责结算效果与文本，不直接改动背包；是否消耗由各使用入口根据文本/规则统一判断。
# 读码提示：物品是 RefCounted 对象，不保存在节点树中。
# ============================================================================
#
@abstract
class_name BaseItem extends RefCounted


# 物品类型：NORMAL 普通物品，ARMOR 防具，WEAPON 武器。
enum ITEMTYPE {
	NORMAL,
	ARMOR,
	WEAPON,
}


# 三类操作产生的对话文本：使用、查看、丢弃；由 UI 面板在调用对应方法后读取。
var used_text : Array[String] = []
var info_text : Array[String] = []
var drop_text : Array[String] = []


# 抽象方法：返回物品显示名（StringName）。
@abstract
func _get_display_name() -> StringName


# 抽象方法：返回物品在数据库中的唯一 ID（如 item:pie）。
@abstract
func _get_id() -> StringName


# 物品资料默认只由名称、ID、类别和基类文本组成。
# 子类可覆盖为常量表来补充数值或复用其它物品的字段，不按 ID 读取硬编码资料。
func get_item_data() -> Dictionary:
	return {
		"id": _get_id(),
		"name": _get_display_name(),
		"type": _get_type(),
		"value": _get_value(),
		"used_text": used_text,
		"info_text": info_text,
		"drop_text": drop_text,
	}


# effects 填恢复 HP 的数值，例如 [5.0]；不填或为 null 时沿用旧物品实现。
# 结算效果后保留当前物品的 used_text；扣除物品由使用入口负责。
func _used(_slot: int) -> void:
	var data : Dictionary = get_item_data()
	var effects = data.get("effects")
	if effects == null:
		return
	var lines : Array[String] = _text_lines(used_text)
	if lines.is_empty():
		lines = _text_lines(data.get("used_text"))
	for effect in effects:
		if typeof(effect) not in [TYPE_INT, TYPE_FLOAT]:
			continue
		GameData.player_hp = clampf(
			GameData.player_hp + maxf(0.0, float(effect)), 0.0, GameData.player_maxhp
		)
	if lines.is_empty():
		lines = ["[*]你使用了" + str(_get_display_name()) + "。"]
	used_text = lines


# 把数组或 PackedStringArray 形式的文本转换成 Array[String]，忽略无效值。
func _text_lines(value: Variant) -> Array[String]:
	var lines : Array[String] = []
	if value is Array or value is PackedStringArray:
		for line in value:
			lines.append(str(line))
	return lines


# 使用物品的默认实现：空操作；子类可记录 used_text 并修改物品栏。
# （已由上面的效果或旧钩子实现）


# 查看物品的默认实现：从资料中读取 info_text；没有资料文本时保持为空。
func _info(_slot : int) -> void:
	if not info_text.is_empty():
		return
	info_text = _text_lines(get_item_data().get("info_text"))


# 丢弃物品的默认实现：从资料中读取 drop_text，没有时生成通用文本。
# 背包扣除由使用入口负责。
func _drop(_slot : int) -> void:
	if not drop_text.is_empty():
		return
	drop_text = _text_lines(get_item_data().get("drop_text"))
	if drop_text.is_empty():
		drop_text = ["[*]你丢掉了" + str(_get_display_name()) + "。"]


# 返回物品类型，默认 NORMAL；武器/防具子类重写为 WEAPON/ARMOR。
func _get_type() -> ITEMTYPE:
	return ITEMTYPE.NORMAL


# 返回装备数值，默认 0.0；供武器/防具加成使用。
func _get_value() -> float:
	return 0.0
