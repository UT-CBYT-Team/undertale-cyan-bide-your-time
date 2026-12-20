# ============================================================================
# 文件：AutoLoad/OverworldUIManager/overworld_ui_manager.gd
# 作用：探索场景 UI 的统一入口（Autoload：OverworldUIManager）。
# 读码提示：持有菜单、箱子、存档点三个面板引用，对外提供 show/hide 和可见性查询。
# ============================================================================
#
extends CanvasLayer


@export var menu_ui : OverworldUIPanel
@export var box_ui : OverworldUIPanel
@export var save_ui : OverworldUIPanel


# 启动时隐藏三个面板。
func _ready() -> void:
	hide_menu_ui()
	hide_box_ui()
	hide_save_ui()


# 显示主菜单面板。
func show_menu_ui() -> void:
	menu_ui.ui_show()


# 隐藏主菜单面板（同时会通过 menu_ui.ui_hide 隐藏子面板）。
func hide_menu_ui() -> void:
	menu_ui.ui_hide()


# 返回主菜单是否可见，Frisk 用它决定是否冻结移动。
func menu_visible() -> bool:
	return menu_ui.visible


# 显示箱子面板。
func show_box_ui() -> void:
	box_ui.ui_show()
	

# 隐藏箱子面板。
func hide_box_ui() -> void:
	box_ui.ui_hide()


# 返回箱子面板是否可见。
func box_visible() -> bool:
	return box_ui.visible


# 显示存档点面板；ui_show 中会恢复满 HP。
func show_save_ui() -> void:
	save_ui.ui_show()
	

# 隐藏存档点面板。
func hide_save_ui() -> void:
	save_ui.ui_hide()


# 返回存档点面板是否可见。
func save_visible() -> bool:
	return save_ui.visible


# 切场景前复位所有探索 UI：隐藏菜单/箱子/存档面板并清除菜单选择状态，避免旧场景的面板状态残留到新场景。
func reset_for_scene_change() -> void:
	if is_instance_valid(menu_ui) :
		menu_ui.ui_hide()
		menu_ui.selected = false
	if is_instance_valid(box_ui) :
		box_ui.ui_hide()
	if is_instance_valid(save_ui) :
		save_ui.ui_hide()
