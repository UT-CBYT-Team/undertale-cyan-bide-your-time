# ============================================================================
# 文件：AutoLoad/OverworldUIManager/menu_ui.gd
# 作用：探索场景主菜单面板（ITEM / STAT / CALL）。
# 读码提示：菜单项根据物品栏和电话的有无来变灰或拦截进入；子面板通过 ui_hided 信号把 selected 复位。
# ============================================================================
#
extends OverworldUIPanel


@export var player_ui_soul : Sprite2D
@export var info_panel: OverworldUIPanel
@export var select_panel : Panel
@export var item_panel : OverworldUIPanel
@export var stat_panel : OverworldUIPanel
@export var call_panel : OverworldUIPanel
@export var select_panel_item_label : Label
@export var select_panel_call_label : Label


const CHOOSE : AudioStream = preload("uid://suyat3ua5s23")
const CONFIRM : AudioStream = preload("uid://bxw3hsmxibamf")



var selected : bool = false #是否进入子菜单
var menu_select : int = -1 #进入菜单的索引


# 显示主菜单，隐藏子面板并重置状态，选中第 1 项（物品），同时刷新常驻信息面板。
func ui_show() -> void:
	visible = true
	item_panel.visible = false
	stat_panel.visible = false
	call_panel.visible = false
	selected = false
	menu_select = 1
	info_panel.ui_show()


# 隐藏主菜单与所有子面板，并把 menu_select 置为 -1。
func ui_hide() -> void:
	visible = false
	item_panel.visible = false
	stat_panel.visible = false
	call_panel.visible = false
	menu_select = -1


# 可见时处理上下选择、confirm 进入子面板、cancel 关闭；并根据物品/电话容量把对应菜单文字设成白色或灰色，把灵魂光标放到三个菜单项位置。
func _process(delta: float) -> void:
	if visible :
		if !selected :
			player_ui_soul.visible = true
			if GameData.player_inventory_capacity > 0 :
				select_panel_item_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
			else:
				select_panel_item_label.modulate = Color(0.49, 0.49, 0.49, 1.0)
			if GameData.player_telephone_capacity > 0 :
				select_panel_call_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
			else:
				select_panel_call_label.modulate = Color(0.49, 0.49, 0.49, 1.0)
			if Input.is_action_just_pressed("up"):
				menu_select -= 1
				if menu_select <= 0 :
					menu_select = 1
				else:
					GlobalSoundPlayer.play_sound(CHOOSE)
			elif Input.is_action_just_pressed("down"):
				menu_select += 1
				if menu_select >= 4:
					menu_select = 3
				else:
					GlobalSoundPlayer.play_sound(CHOOSE)
			elif Input.is_action_just_pressed("confirm"):
				select_ui_item()
			elif Input.is_action_just_pressed("cancel"):
				ui_hide()
			
			match menu_select:
				1:
					player_ui_soul.global_position = Vector2(63.0, 205.0)
				2:
					player_ui_soul.global_position = Vector2(63.0, 241.0)
				3:
					player_ui_soul.global_position = Vector2(63.0, 277.0)
		else:
			player_ui_soul.visible = false


# 根据 menu_select 打开物品/状态/电话子面板；物品栏或电话为空时直接返回；成功打开后播放确认音效并把 selected 设为 true。
func select_ui_item() -> void:
	match menu_select:
		1:
			if GameData.player_inventory_capacity > 0 :
				item_panel.ui_show()
			else:
				return
		2:
			stat_panel.ui_show()
		3:
			if GameData.player_telephone_capacity > 0 :
				call_panel.ui_show()
			else:
				return
	
	GlobalSoundPlayer.play_sound(CONFIRM)
	selected = true


# 物品子面板隐藏后，把主菜单的 selected 复位，恢复主菜单选择。
func _on_item_panel_ui_hided() -> void:
	selected = false


# 状态子面板隐藏后，把主菜单的 selected 复位。
func _on_stat_panel_ui_hided() -> void:
	selected = false


# 电话子面板隐藏后，把主菜单的 selected 复位。
func _on_call_panel_ui_hided() -> void:
	selected = false
