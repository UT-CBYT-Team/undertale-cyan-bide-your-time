# ============================================================================
# 文件：AutoLoad/OverworldUIManager/stat_panel.gd
# 作用：探索菜单中的玩家状态面板。
# 读码提示：AT / DF 显示“基础值 + 装备加成”，括号内为装备提供的数值；金币标签沿用原代码拼写 GLOD。
# ============================================================================
#
extends OverworldUIPanel


@export var name_label: Label
@export var lv_label: Label
@export var hp_label: Label
@export var at_label: Label
@export var df_label: Label
@export var exp_label: Label
@export var next_label: Label
@export var weapon_label: Label
@export var armor_label: Label
@export var gold_label: Label


# 显示面板，并用 GameData 刷新名字、等级、HP、AT、DF、EXP、NEXT、武器、防具和金币标签。
func ui_show() -> void:
	visible = true
	
	name_label.text = "\"" + GameData.player_name + "\""
	lv_label.text = "LV  " + str(int(GameData.player_lv))
	hp_label.text = "HP  " + str(int(GameData.player_hp)) + " / " + str(int(GameData.player_maxhp))
	at_label.text = "AT  " + str(int(GameData.player_at + GameData.get_weapon_atk())) + " (" + str(int(GameData.get_weapon_atk())) + ")"
	df_label.text = "DF  " + str(int(GameData.player_df + GameData.get_armor_def())) + " (" + str(int(GameData.get_armor_def())) + ")"
	exp_label.text = "EXP: " + str(int(GameData.player_exp))
	next_label.text = "NEXT: " + str(int(GameData.player_next))
	if is_instance_valid(GameData.player_weapon) :
		weapon_label.text = "WEAPON: " + GameData.get_weapon_name()
	else:
		weapon_label.text = "WEAPON: NONE"
	if is_instance_valid(GameData.player_armor) :
		armor_label.text = "ARMOR: " + GameData.get_armor_name()
	else:
		armor_label.text = "ARMOR: NONE"
	gold_label.text = "GLOD: " + str(int(GameData.player_gold))
	

# 隐藏面板并发出 ui_hided 信号。
func ui_hide() -> void:
	visible = false
	ui_hided.emit()


# 面板可见时，cancel 关闭面板。
func _process(delta: float) -> void:
	if visible :
		if Input.is_action_just_pressed("cancel"):
			ui_hide()
