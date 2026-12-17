# ============================================================================
# 文件：AutoLoad/OverworldUIManager/BoxItem/box_item.gd
# 作用：箱子 UI 的单个条目控件（class_name：BoxMenuItem）。
# 读码提示：@tool 让它在编辑器里也能更新显示。
# 读码提示：display_name 为空时隐藏文字、显示 Panel 占位；非空时显示 Label 文本。
# ============================================================================
#
@tool
class_name BoxMenuItem extends Control


@onready var label: Label = $Label
@onready var panel: Panel = $Panel


# 显示名属性：setter 根据字符串是否为空切换占位 Panel 和文字 Label，并在 Label 可用时写入文本。
@export var display_name : String = "" :
	set(value):
		display_name = value
		if value.is_empty() :
			panel.visible = true
			label.visible = false
		else:
			panel.visible = false
			label.visible = true
			if is_instance_valid(label) :
				label.text = display_name


# 把当前 display_name 再赋值一次，触发 setter 刷新 Panel / Label 的可见性。
func _ready() -> void:
	display_name = display_name
