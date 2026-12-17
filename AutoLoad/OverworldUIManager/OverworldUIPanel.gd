# ============================================================================
# 文件：AutoLoad/OverworldUIManager/OverworldUIPanel.gd
# 作用：大地图 UI 面板的抽象基类。
# 读码提示：各面板继承它并实现 ui_show() / ui_hide()，隐藏时发出 ui_hided 信号供菜单恢复选择状态。
# ============================================================================
#
@abstract
class_name OverworldUIPanel extends Control


signal ui_hided()


# 抽象方法：子类在这里刷新内容并显示面板。
@abstract
func ui_show()
	

# 抽象方法：子类在这里隐藏面板并发出 ui_hided。
@abstract
func ui_hide()
