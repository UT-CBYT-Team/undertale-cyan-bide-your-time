# Bamboo 遭遇战：从空壳写到能通关

这份手册接着你现在的 `EncounterBamboo` 空壳写。按顺序改完，你会得到一个能实际打完的 Bamboo 遭遇战，包括：

- FIGHT：斩击、命中/MISS、原版字图伤害数字、击杀。
- ACT：“查看”“交流”两个行动，行动有台词和效果。
- ITEM：读取 `GameData.player_inventory`，用当前物品的 `_used()` 等钩子执行操作。普通回血通过资料中的 `effects` 复用基类逻辑，效果不按物品名分支（见第 4 步）。
- MERCY：交流两次后 Spare 变黄，可以饶恕；FLEE 可以逃跑。
- 敌人回合：Bamboo 说一句台词，然后从上方落下竹叶弹幕；玩家 HP 归零会进入死亡对话。
- 打完回到大地图，经验、金币、HP、消耗掉的物品保留在 `GameData` 中。

> 这份手册不新增“宽数据”Resource，也不靠检查器里的一排 `@export` 数值来定义战斗。场景只负责节点和位置；本场的数值、台词、条件和弹幕都写在 `encounter_bamboo.gd`、`bamboo_turn.gd`、`bamboo_bullet.gd` 里。
>
> 这不是“只能改数”的模板：以后要加第二套弹幕、第三个行动、特殊饶恕条件，直接在这些脚本里加分支、加变量或新建一个回合脚本即可。
>
> 物品部分另见第 4 步：资料和规则分开登记，已有的共享 `_used()` 可以处理数据中列出的回复量。但世界面板与各遭遇战当前的扣槽流程不同，接入新物品时要核对实际入口；本步不要求另建一个 `ItemData.gd`。

---

## 先看要写哪些文件

现有文件，直接在里面填：

```text
Scenes/Battle/Battles/EncounterBamboo/
├── encounter_bamboo.gd
└── encounter_bamboo.tscn
```

本手册还会让你新建这四个文件，全部放在同一个文件夹：

```text
Scenes/Battle/Battles/EncounterBamboo/
├── bamboo_bullet.gd      # 竹叶弹幕：移动、旋转、寿命、伤害
├── bamboo_bullet.tscn    # 弹幕场景（Sprite2D + HurtBox）
├── bamboo_turn.gd        # 敌人回合：气泡台词 + 定时生成弹幕
└── bamboo_turn.tscn      # 回合场景，只挂 bamboo_turn.gd
```

美术方面**不需要现在生成占位图**。除了 Bamboo 敌人图你已经有之外，背景和子弹图没有也能先把逻辑跑通；需要的路径见最后一节。

---

## 写之前需要知道的四个流程点

1. **战斗流程由 `Battle` 基类的钩子驱动。** `FIGHT`、`ACT`、`ITEM`、`MERCY` 选完后，菜单脚本会调用 `encounter_bamboo.gd` 里对应的 `func`。你只改这些函数，不改菜单。
2. **敌人与回合在场景里注册。** `Battle` 基类已有 `enemies` 和 `turns` 导出数组；在检查器里把 `Bamboo` 子节点拖进 `enemies`，把 `BambooTurn` 子节点拖进 `turns`。不要在 `_ready()` 里用 `assign()` 重新注册，否则场景里改了列表会被脚本覆盖。
3. **所有玩家数值来自 `GameData`。** HP、等级、AT、武器、物品都是 Autoload 的同一份数据，没有“从大地图传进战斗”的参数。战斗里修改 `GameData`，回到大地图后自然保留。
4. **敌人回合是“气泡 → 弹幕”两段。** 玩家侧对话结束后进入 `EnemyDialog`，菜单调用当前回合的 `turn_dialog()` 显示敌人气泡；气泡结束后菜单进入 `EnemyTurn`，调用 `turn_start()` 和每帧 `turn_process()`。

---

## 第 1 步：在场景里配置本场数据

`EncounterBamboo` 场景里已经建好了 `Bamboo`、`BambooTurn`、`BattleDamage` 等子节点。打开 `Scenes/Battle/Battles/EncounterBamboo/encounter_bamboo.tscn`，在检查器里配置，不要把这些 `@export` 值再抄进代码。

### 1-1. 根节点 EncounterBamboo

选中场景根节点，设置以下已有导出属性：

- **`display_name`**：开场白。可以先用默认的 `Bamboo 挡住了去路！`。
- **`turn_index`**：改成 `0`。当前场景里是 `1`；你现在只有一个回合节点时，列表索引 `1` 会越界，不改的话进入敌人阶段会直接报错。
- **`can_flee`**：勾上。MERCY 里才会显示 FLEE。
- **`enemies`**：展开数组，size 设为 `1`，把子节点 `Bamboo` 拖进去。
- **`turns`**：展开数组，size 设为 `1`，把子节点 `BambooTurn` 拖进去。
- **`button`、`player`、`ui`、`arena`、`menu`、`dialog`、`enemy_dialog`**：空壳场景已经指好，保持不动。

### 1-2. 敌人子节点 Bamboo

选中 `EncounterBamboo` 下面的子节点 `Bamboo`（它是 `battle_enemy.tscn` 的实例，本地节点名被改成了 `Bamboo`），在检查器里设置：

- **`enemy_name`**：`Bamboo`
- **`enemy_maxhp`**：`100`
- **`enemy_hp`**：`100`
- **`can_spare`**：取消勾选，开始时不能饶恕
- **`enemy_action`**：展开数组，size 设为 `2`，两项分别填 `查看`、`交流`

子节点 `Bamboo/Sprite2D` 已经有 `bamboo_idle.png` 贴图，不用再挂。`Sprite2D` 不是数据节点；敌人的名字、HP、行动和饶恕开关都在父节点 `Bamboo` 上。

> 注意：`Bamboo` 是子节点，不是场景根节点。脚本里的 `$Bamboo` 取的就是这个子节点，所以根节点 `EncounterBamboo` 不需要再写一份敌人属性。

### 1-3. 保留的 `_ready()`

场景已经通过根节点导出值设置了敌人、回合、逃跑和开场白，`_ready()` 不再写这些字段，只需要保留空壳里已有的 `_ready()`，但删掉其中的 `enemies.assign(...)` 和 `turns.assign(...)` 两行，最后保留：

```gdscript
func _ready() -> void:
	# 从大地图切进来时，BattleData 可能仍保留上一场的状态。
	BattleData.set_state("Player")
	BattleData.set_button_state("Button")
```

### 1-4. encounter_bamboo.gd 顶部声明

保留原有 `extends Battle`。在现有 `@onready` 和空壳函数之前补上这些常量、节点引用和运行时变量。不要重复声明基类已有的 `enemies`、`turns`、`can_flee`、`enemy_dialog` 等 `@export`。

```gdscript
const RETURN_SCENE_PATH : String = "res://Scenes/Rooms/RoomTest1/room_test_1.tscn"
const TITLE_SCENE_PATH : String = "res://Scenes/Menu/menu.tscn"

# 伤害数字和 MISS 文字显示在敌人上方的位置。
const DAMAGE_POPUP_OFFSET : Vector2 = Vector2(0.0, -18.0)
# MISS 显示后停一下再进入敌人回合，避免敌人气泡压住文字。
const MISS_ROUND_DELAY : float = 0.55

# 本场胜利奖励。只在这里改，不要散落在函数里。
const VICTORY_EXP : float = 30.0
const VICTORY_GOLD : int = 15

@onready var enemy : BattleEnemy = $Bamboo
@onready var turn : BattleTurn = $BambooTurn
@onready var battle_damage : BattleDamage = $BattleDamage
@onready var enemy_sprite : Sprite2D = $Bamboo/Sprite2D

# 玩家侧对话框关闭后要执行的回调。
var _after_player_dialog : Callable = Callable()
# FIGHT：damage_popup() 算好伤害，after_dealing_damage() 再扣血。
var _pending_damage : int = 0
# ACT：“交流”的次数，用来开启 Spare。
var _talk_count : int = 0
# 防止战斗结束后再被输入或回合脚本重复触发结局。
var _battle_over : bool = false
# 防止胜利奖励重复发放。
var _reward_given : bool = false
```

> `enemy_sprite` 是后面命中时闪红用的；你场景里 `Bamboo/Sprite2D` 已有贴图，路径正好是 `$Bamboo/Sprite2D`。`enemy` 指向的就是上面在场景里配置属性的 `Bamboo` 子节点；`turn` 指向 `BambooTurn` 子节点。

注意三点：

- `Bamboo` 子节点上的 `can_spare` 必须在检查器里取消勾选。通用 `BattleEnemy` 的默认值是 `true`；不关掉的话，战斗一开始 Spare 就会变黄。
- `Bamboo` 子节点上的 `enemy_maxhp` 和 `enemy_hp` 都要填。底部 HP 条和 Check 里的 `/ 最大值` 都读它们；只要一个，HP 条或 Check 就会显示 0。
- 当前 `Scenes/Battle/Enemy/battle_enemy.gd` 的脚本默认值填的是 Bamboo。场景实例的检查器值会覆盖脚本默认值；全部写完时建议把基类脚本默认值改回中性值（名字留空、HP 0、`can_spare = false`、`enemy_action = []`），否则以后新建的敌人不配置也会自称 Bamboo。LUMI 使用自己的 `LumiEnemy` 场景，不受影响。

现在先不要点 ACT 或 FIGHT。`BambooTurn` 还是空壳，进入敌人回合会卡住。把后面的回合脚本也写完再统一试玩。

---

## 第 2 步：接上 FIGHT

`FIGHT` 的调用顺序是：

```text
按 Z 瞄准 → is_about_to_attack()
→ 0.8 秒 → damage_popup()
→ 1.5 秒（或 MISS）→ after_dealing_damage(mode)
→ 敌人没死：进入敌人回合；敌人死亡：胜利对话
```

把原来的 `is_about_to_attack`、`is_attacking`、`damage_popup`、`after_dealing_damage` 四个空壳函数替换成下面这些。`_wait_then_win()` 和 `_flash_enemy()` 是新加的小函数，也一起放进去。

```gdscript
func is_about_to_attack() -> void:
	if _battle_over:
		return
	new_slice_animation(enemy.position)


func is_attacking() -> void:
	pass


func damage_popup() -> void:
	if _battle_over:
		return

	# get_attack_accuracy() 是菜单根据判定条算出的倍率；原版伤害显示使用像素字图集。
	var accuracy : float = clampf(get_attack_accuracy(), 0.0, 2.0)
	var base_damage : float = GameData.player_at + GameData.get_weapon_atk()
	_pending_damage = maxi(1, int(round(base_damage * accuracy)))

	# 让 Bamboo 的贴图闪红；伤害数字盖在 Bamboo 上方。
	_flash_enemy()
	battle_damage.show_number(_pending_damage, enemy.position + DAMAGE_POPUP_OFFSET)


func after_dealing_damage(mode) -> void:
	if _battle_over:
		return

	if mode != 1:
		# 判定条走空：显示原版 MISS 字图，停一下再让敌人行动。
		battle_damage.show_miss(enemy.position + DAMAGE_POPUP_OFFSET)
		await get_tree().create_timer(MISS_ROUND_DELAY).timeout
		if _battle_over or !is_inside_tree():
			return
		battle_damage.hide_now()
		_begin_enemy_phase()
		return

	# 命中：这里才是真正扣敌人 HP 的地方。
	var damage : int = _pending_damage
	_pending_damage = 0
	enemy.enemy_hp = maxf(0.0, enemy.enemy_hp - float(damage))

	if enemy.enemy_hp <= 0.0:
		_wait_then_win()
	else:
		_begin_enemy_phase()


func _wait_then_win() -> void:
	# 让最后一刀的伤害数字停留一下，再出胜利对话。
	await get_tree().create_timer(0.6).timeout
	if _battle_over or !is_inside_tree():
		return
	_finish_battle("victory")


func _flash_enemy() -> void:
	if !is_instance_valid(enemy_sprite):
		return
	enemy_sprite.modulate = Color(1.0, 0.45, 0.45)
	var tween := create_tween()
	tween.tween_property(enemy_sprite, "modulate", Color.WHITE, 0.2)
```

说明：

- 伤害公式是 `(GameData.player_at + 武器攻击) × 判定倍率`。`GameData.get_weapon_atk()` 在武器为空时返回 0；防具和 `player_df` 不参与玩家攻击敌人。想改为别的公式（例如固定伤害、按敌人 DEF 递减），改这一段即可。
- `mode == 1` 是命中，其他值是 MISS。MISS 不扣血。
- `enemy.enemy_hp` 会被菜单底部的敌人 HP 条自动读取，不需要手动刷新 UI。
- 这里用了原版字图：`battle_damage.show_number()` 显示 `damagetext.png` 的像素数字，MISS 用 `miss.png`。不要再放一个普通 `Label`。
- `_finish_battle()` 在第 6 步才写；现在先放着，等它存在才能完整编译全部函数。手册里的代码应全部完成后一起运行。

---

## 第 3 步：写 ACT

`ACT` 菜单里的行动名就是第 1 步 `enemy.enemy_action` 的数组内容。菜单确认后会把选中的行动名传给 `enemy_action_dialog(_slot)`。

把原来的 `enemy_action_dialog` 替换成：

```gdscript
func enemy_action_dialog(_slot) -> void:
	if _battle_over:
		return

	var action : String = str(_slot)
	var lines : Array[String] = []

	match action:
		"查看":
			lines = [
				"[*]Bamboo  HP %d/%d  ATK 0  DEF 0" % [
					int(enemy.enemy_hp), int(enemy.enemy_maxhp)
				],
				"[*]一株会自己摇叶子的竹子。\n[align]它好像想听你说话。",
				"[*]在 ACT 里选择“交流”，\n[align]也许能让它放下戒心。",
			]

		"交流":
			_talk_count += 1

			if enemy.can_spare:
				lines = [
					"[*]你又和 Bamboo 说了几句话。",
					"[*]它安静地听着。\n[align]Spare 仍然是黄色。",
				]
			elif _talk_count >= 2:
				# 【可饶恕条件】交流两次后打开 Spare，并立刻刷新 MERCY 标签颜色。
				enemy.can_spare = true
				_refresh_mercy_label()
				lines = [
					"[*]你轻声和 Bamboo 说话。",
					"[*]竹叶慢慢舒展开来。\n[align]它不再戒备了。",
					"[*]MERCY 里的 Spare\n[align]现在变成了黄色。",
				]
			else:
				lines = [
					"[*]你轻声和 Bamboo 说话。",
					"[*]它的叶子晃了晃，\n[align]好像在认真听。",
				]

		_:
			lines = ["[*]什么也没有发生。"]

	# 玩家侧对话结束后，交给敌人回合。
	_show_player_dialog(lines, Callable(self, "_begin_enemy_phase"))
```

并在文件里加上刷新 Spare 颜色的函数：

```gdscript
func _refresh_mercy_label() -> void:
	var battle_menu = menu
	if is_instance_valid(battle_menu):
		battle_menu.load_mercy()
```

这里的逻辑：

- 菜单会先给每个行动名加 `* ` 显示在 ACT 面板上；回传给你的 `_slot` 不带 `* `。
- `_slot` 必须和 `enemy.enemy_action` 里的字符串**完全一致**。如果你把数组改成 `"Talk"`，`match` 里也要改成 `"Talk"`。
- 每个行动都可以直接改 `GameData`、`enemy`、本脚本的变量。例如想加“安抚”行动：在数组里加名字，在 `match` 里加分支，行动结束后仍然走 `_show_player_dialog(..., _begin_enemy_phase)`。
- 只要把 `enemy.can_spare = true` 写在任何行动效果里，并调用 `_refresh_mercy_label()`，MERCY 中的 Spare 就会变黄。
- 对话用 `\n` 换行；战斗对话框里的行宽有限，中文长句建议在 15～17 个字左右就手动换行。敌人气泡更窄，见第 7 步。

---

## 第 4 步：写 ITEM

菜单会把选中的物品显示名传给 `item_dialog(_slot)`。

**物品登记自己的数值和文案，效果逻辑交给公共方法。** 当前[怪物糖果](</D:/Desktop/game/undertale-cyan-bide-your-time/Scripts/Items/ItemMonsterCandy.gd#L5-L24>)就是一例：物品资料声明 `"effects": [5.0]`，`_used()` 沿用[基类](</D:/Desktop/game/undertale-cyan-bide-your-time/Scripts/Items/ItemBase.gd#L38-L63>)的通用回血逻辑，没有另写“给玩家加 5 HP、封顶”的函数。不同的回血量只需不同的数值，不因物品名或回血量新增效果分支。原理见 [Item：把物品资料和效果逻辑分开](ITEM_DATA_GUIDE.md)。

### 4-1. 当前已有：数据加通用回血

[物品基类](</D:/Desktop/game/undertale-cyan-bide-your-time/Scripts/Items/ItemBase.gd#L38-L63>)通过 `get_item_data()` 取得当前物品的资料；`_used(slot)` 读取其中的 `effects`，逐个把数值加到 `GameData.player_hp`，并把结果限制在 `0.0` 至 `GameData.player_maxhp`。只遍历 `INT` / `FLOAT`，非数字条目跳过。**这个字段目前只表达 HP 回复，不会施加负面数值，也不会发放物品或触发跨回合效果。** `effects` 缺失或为 `null` 时直接返回；有数组但全为非数字条目时，也不会回血。

[怪物糖果](</D:/Desktop/game/undertale-cyan-bide-your-time/Scripts/Items/ItemMonsterCandy.gd#L5-L24>)的 `DATA` 是给使用、查看、丢弃分角色的资料示例。`heal` 是物品资料里的回复量，**共享 `_used()` 实际读的是 `effects`**；用它新增同机制回血物品时，按下面的结构登记，别只填 `heal`：

```gdscript
# 资料示意：新建一个“小型回复药”时需要的登记结构。
var DATA := {
	"name": "小型回复药",
	"heal": 15.0,
	"used_text": ["[*]你喝下了小型回复药。"],
	"info_text": ["[*]回复 15 HP。"],
	"drop_text": ["[*]你倒掉了小型回复药。"],
	"effects": [15.0],
}
```

这些键在 `DATA` 中说明单位和文案，来自同一个物品的使用资料。要让一份新物品能在当前工程中被创建和读档，它仍需在基类体系下提供稳定的 `_get_id()` 等资料入口，并在 [ItemDB 的注册位置](</D:/Desktop/game/undertale-cyan-bide-your-time/AutoLoad/ItemDataBase/item_db.gd#L15-L49>)接入；当前已有的注册原型和 `new_instance()` 都要保留。这不是只往一张现成表加一行就能生成物品：工程里没有统管的 `ItemData.gd` 数据表。仅有一个不同回复量的普通回血物品，不必增加回血函数，也不该把它的处理复制到 ITEM 分支里。

### 4-2. 使用由谁结算：不要让同一个效果接两次

**`_used()` 只处理物品的使用效果，不负责扣除物品。** 当前入口的差别必须看准：

| 入口 | 实际做法 |
| --- | --- |
| [世界物品面板](</D:/Desktop/game/undertale-cyan-bide-your-time/AutoLoad/OverworldUIManager/item_panel.gd#L103-L114>) | 选中槽里的对象，调用 `item._used(item_select)` 后读取文本。通用回血执行了，但此面板本身不扣物品。 |
| [Bamboo 的 ITEM](</D:/Desktop/game/undertale-cyan-bide-your-time/Scenes/Battle/Battles/EncounterBamboo/encounter_bamboo.gd#L181-L209>) | 调用 `_used(item_index)` 后，在 `item_dialog` 中**无条件**扣一次；是否回满、行动是否允许在这里都不是扣之前的条件。 |
| [LUMI 的 ITEM](</D:/Desktop/game/undertale-cyan-bide-your-time/Scenes/Battle/Battles/EncounterLumi/encounter_lumi.gd#L185-L207>) | 找到物品、调用 `_used(item_index)` 并读取文案，不在这里扣物品。 |

因此，把存量食物统一交给 `_used()` 会增加实际回血，但不会自动让所有菜单都扣物品。不要把扣物品加到公共回血中，也不要在调用 `_used()` 的战斗分支里再减一次 HP。新回血条目在不同入口的行为差异，应单独确认并测试。基类的 `_info()`、`_drop()` 仍是空钩子，自行处理查看和丢弃的旧物品保留各自已有的行为。

### 4-3. 接入前要核对的范围

- **扣物品会移动槽位。** [背包移除](</D:/Desktop/game/undertale-cyan-bide-your-time/AutoLoad/GameData/game_data.gd#L254-L258>)用 `remove_at()` 后补回空槽，后续物品左移，容量计数也变化。[Bamboo](</D:/Desktop/game/undertale-cyan-bide-your-time/Scenes/Battle/Battles/EncounterBamboo/encounter_bamboo.gd#L201-L207>)会更新自己的试用物品槽，别漏掉这种后续引用，也不要把显示名当槽位编号。
- **显示名只用于当前选物的匹配。** [战斗菜单](</D:/Desktop/game/undertale-cyan-bide-your-time/Scenes/Battle/Menu/battle_menu_info.gd#L271-L320>)目前根据背包里的物品对象填充选项；[存档](</D:/Desktop/game/undertale-cyan-bide-your-time/AutoLoad/GameData/game_data.gd#L64-L136>)按槽保存 `_get_id()` 的字符串，读档用 [ItemDB](</D:/Desktop/game/undertale-cyan-bide-your-time/AutoLoad/ItemDataBase/item_db.gd#L25-L49>)重建对象。ID 用来识别和恢复物品，不能拿它当新效果的选择条件。
- **已有回血入口不等于全体迁移。** [星光糖](</D:/Desktop/game/undertale-cyan-bide-your-time/Scripts/Items/ItemStarCandy.gd#L27-L49>)自己回血 8、写文案并扣槽；[派](</D:/Desktop/game/undertale-cyan-bide-your-time/Scripts/Items/ItemPie.gd#L25-L45>)的使用只改文案和扣槽，说明文字写回复 99 并不表示已回血；[XR](</D:/Desktop/game/undertale-cyan-bide-your-time/Scripts/Items/ItemXR.gd#L24-L44>)的使用、丢弃各自扣槽，没有回血。不要仅凭这些旧物品的名字或文案改写它们的实际行为。
- **共享的只有能共享的规则。** 回血以外的消耗、内容物奖励、状态能力、次数限制或取消消耗，目前没有统一的声明式结算系统；不要把 `effects` 写成另一套“任意效果表”。以后确实需要新的机制，再另做有明确参数和边界的公共逻辑；不必因为有了新物品就复制旧函数，也不必为了消除一个分支提前引入整套框架。

**新回血物品的最少验证：** 已受伤时确切的回复量、不超过最大 HP、满血使用后的背包结果、没有 `effects` 或 `effects` 为 `null` 时不套用回血；在新物品所在的菜单里确认扣数、槽位移动和对话。本节的例子描述扩展位置，不是已经接入的测试物品。

---

## 第 5 步：写 MERCY

MERCY 的确认流程是：菜单先把 `Spare` 的颜色/状态算好，然后调用：

- Spare → `after_choosing_spare(can_spare)`
- Flee → `after_choosing_flee()`

把这两个空壳函数替换成：

```gdscript
func after_choosing_spare(can_spare) -> void:
	if _battle_over:
		return

	# 菜单里的 can_spare 表示“是否有任意敌人可饶恕”；本场只有一个敌人，
	# 所以还要检查本场 Bamboo 自己的开关。
	if can_spare and enemy.can_spare:
		_finish_battle("spare")
	else:
		_show_player_dialog(
			[
				"[*]你试着饶恕 Bamboo……",
				"[*]但它还没有准备好。\n[align]先让它放下戒心吧。",
			],
			Callable(self, "_begin_enemy_phase")
		)


func after_choosing_flee() -> void:
	if _battle_over:
		return
	# 根节点已勾选 can_flee，所以 FLEE 必定成功。
	_finish_battle("flee")
```

补充说明：

- 本手册的饶恕条件是“交流两次”。条件只在 ACT 里设置 `enemy.can_spare = true`；MERCY 只负责检查。你也可以改成“HP 降到一半以下时交流才成功”（例如在 `after_dealing_damage` 里或 “交流” 分支里加 `enemy.enemy_hp <= enemy.enemy_maxhp * 0.5`）。
- `BattleMenu.load_mercy()` 会遍历所有敌人的 `can_spare`；只要有一个为 true，Spare 就变黄。因此单敌人场景直接看 `enemy.can_spare` 即可。
- 如果 `can_flee` 为 false，MERCY 面板不会显示 FLEE；此时 `after_choosing_flee()` 不会被调用。本场第 1 步已设为 true。
- 饶恕失败会正常进入敌人回合，不是空操作。

---

## 第 6 步：收尾与返回大地图

现在补上第 2～5 步已经引用、但还没定义的 `_finish_battle()`、`on_player_defeated()`，以及清理弹幕和切回场景的函数。把这些函数加在 `encounter_bamboo.gd` 末尾：

```gdscript
func _finish_battle(ending : String) -> void:
	if _battle_over:
		return
	_battle_over = true
	_clear_all_bullets()
	if is_instance_valid(battle_damage):
		battle_damage.hide_now()

	var lines : Array[String] = []
	var leave_callback : Callable = Callable(self, "_return_to_overworld")

	match ending:
		"spare":
			lines = [
				"[*]你饶恕了 Bamboo。",
				"[*]竹叶轻轻晃了晃，\n[align]它慢慢退回了竹林。",
			]
		"flee":
			lines = [
				"[*]你趁 Bamboo 没注意，\n[align]快步跑开了。",
			]
		"victory":
			lines = [
				"[*]Bamboo 的叶子垂了下来。",
				"[*]你打败了 Bamboo！",
				"[*]获得 %d EXP 和 %d G。" % [int(VICTORY_EXP), VICTORY_GOLD],
			]
			if !_reward_given:
				_reward_given = true
				GameData.player_exp += VICTORY_EXP
				GameData.player_gold += VICTORY_GOLD
		"death":
			lines = [
				"[*]你的灵魂碎裂了……",
				"[*]（演示）确认后恢复满 HP，\n[align]并返回标题画面。",
			]
			leave_callback = Callable(self, "_leave_after_death")
		_:
			lines = ["[*]战斗结束了。"]

	_show_player_dialog(lines, leave_callback)


func on_player_defeated() -> void:
	# 由 bamboo_turn.gd 在检测到 GameData.player_hp <= 0 时调用。
	if _battle_over:
		return
	_clear_all_bullets()
	_finish_battle("death")


func _clear_all_bullets() -> void:
	for current_turn in turns:
		if is_instance_valid(current_turn) and current_turn.has_method("clear_bullets"):
			current_turn.clear_bullets()


func _return_to_overworld() -> void:
	# 如果你把战斗放到别的房间，记得改 RETURN_SCENE_PATH。
	SceneManager.goto_scene_path(RETURN_SCENE_PATH)


func _leave_after_death() -> void:
	# 这是演示用死亡处理：恢复满 HP 回标题。
	# 正式项目里可以在这里换成读档、Game Over 场景或回到最近存档点。
	GameData.player_hp = GameData.player_maxhp
	SceneManager.goto_scene_path(TITLE_SCENE_PATH)
```

另外，把空壳里的这两个通用回调加固一下，加上战斗结束保护（替换原来的同名函数）：

```gdscript
func _on_battle_enemy_dialog_dialog_finished() -> void:
	if _battle_over:
		return
	BattleData.set_button_state("EnemyTurn")


func _begin_enemy_phase() -> void:
	if _battle_over:
		return
	BattleData.set_button_state("EnemyDialog")
```

> 收尾只需要 `_battle_over` 和 `_show_player_dialog(lines, leave_callback)`；不要把临时变量或调试输出留在最终代码里。

补充说明：

- 你在第 2 步看到的 `_finish_battle("victory")`、第 5 步的 `"spare"`/`"flee"`，以及第 7 步回合脚本会调用的 `on_player_defeated()`，现在都有定义了。
- 战斗结束后会把 `GameData.player_exp`、`player_gold`、`player_hp` 和背包物品的变化实实在在写回全局数据；没有额外的“传回大地图”步骤。
- 自动存档不是本手册的一部分。要让结果进存档，回大地图后让玩家在存档点调用 `GameData.save_file()`。
- 如果你想修改奖励或用固定伤害，改 `VICTORY_EXP`、`VICTORY_GOLD` 和 `damage_popup()` 即可。
- 返回的目标由 `RETURN_SCENE_PATH` 决定，目前是 `RoomTest1`。换成你自己的房间时，同时修改第 8 步的触发器。

---

## 第 7 步：写敌人回合和竹叶弹幕

这是 `BambooTurn` 目前为空壳的部分。先做弹幕场景，再做回合场景。

### 7-1. 新建 bamboo_bullet.gd

在 `Scenes/Battle/Battles/EncounterBamboo/` 新建脚本 `bamboo_bullet.gd`：

```gdscript
# ============================================================================
# 文件：Scenes/Battle/Battles/EncounterBamboo/bamboo_bullet.gd
# 作用：Bamboo 的竹叶弹幕。继承 BattleBullet，直线下落、旋转、过期自毁。
# 伤害通过父类 BattleBullet 的 hb.color 传给玩家灵魂的 on_hit。
# ============================================================================
class_name BambooBullet
extends BattleBullet

var velocity : Vector2 = Vector2.ZERO
var age : float = 0.0
var max_lifetime : float = 8.0
var spin_speed : float = 70.0


func _ready() -> void:
	# 防止忘记调用 setup() 时出现 0 伤害。
	if is_instance_valid(hb):
		hb.color = 4


# 回合脚本调用：设置速度、伤害、寿命、颜色。
func setup(new_velocity : Vector2, damage : int = 4, lifetime : float = 8.0, \
		tint : Color = Color(0.72, 1.0, 0.62)) -> void:
	velocity = new_velocity
	max_lifetime = lifetime
	if is_instance_valid(hb):
		hb.color = damage
	if is_instance_valid(sprite):
		sprite.modulate = tint


func _process(delta : float) -> void:
	global_position += velocity * delta
	rotation += deg_to_rad(spin_speed) * delta
	age += delta
	if age >= max_lifetime or global_position.x < -80.0 or global_position.x > 720.0 \
			or global_position.y < -80.0 or global_position.y > 560.0:
		queue_free()
```

### 7-2. 新建 bamboo_bullet.tscn

最快且不容易漏导出引用的做法是复制现有的 LUMI 弹幕场景：

1. 在文件系统面板找到 `Scenes/Battle/Bullets/LumiBullet/lumi_bullet.tscn`。
2. 右键 → Duplicate（复制），把新场景保存为 `Scenes/Battle/Battles/EncounterBamboo/bamboo_bullet.tscn`。
3. 打开新场景，选中根节点 `BambooBullet`。如果根节点还叫 `LumiBullet`，改名。
4. 在检查器的 Script 属性中，把脚本换成刚建好的 `bamboo_bullet.gd`。
5. 保存。

场景结构应保持这样（从 LUMI 复制后本来就有）：

```text
BambooBullet (Node2D，脚本 bamboo_bullet.gd，sprite=NodePath("Sprite2D")，hb=NodePath("HurtBox"))
├── Sprite2D（子弹贴图）
└── HurtBox (Area2D，collision_layer=4，collision_mask=4，脚本 hurt_box.gd)
    └── CollisionShape2D（CircleShape2D，radius=5）
```

两个关键点：

- 不要把根节点的 `sprite`、`hb` 导出 NodePath 清掉；`BambooBullet` 的父类 `BattleBullet` 会用它们。
- **不要改 `HurtBox` 的碰撞层/遮罩和 `hurt_box.gd`。** 玩家灵魂用它判断接触；子弹的 `hb.color` 会作为伤害值传给红魂的 `on_hit()`。复制来的 `lumi_star.png` 可以先不换；`setup()` 会把贴图染成竹绿色。以后拿到竹叶图，再把 `Sprite2D` 的 Texture 换掉。

### 7-3. 新建 bamboo_turn.gd

在同一个文件夹新建 `bamboo_turn.gd`：

```gdscript
# ============================================================================
# 文件：Scenes/Battle/Battles/EncounterBamboo/bamboo_turn.gd
# 作用：Bamboo 的敌人回合。先显示气泡台词，再定时从上方落下竹叶弹幕。
# 本场只有一个回合，因此自己重写 end_turn()：循环 turn_index，不 queue_free。
# ============================================================================
class_name BambooTurn
extends BattleTurn

const BULLET_SCENE : PackedScene = preload(\
	"res://Scenes/Battle/Battles/EncounterBamboo/bamboo_bullet.tscn")
const FIRST_WAVE_DELAY : float = 0.2
const WAVE_INTERVAL : float = 0.45
const WAVE_COUNT : int = 6
const DURATION : float = 4.2
const BULLET_SPEED : float = 145.0
const BULLET_DAMAGE : int = 4
const BULLET_LIFETIME : float = 8.0
const BULLET_TINT : Color = Color(0.72, 1.0, 0.62)

var _battle = null
var _soul : BattlePlayerSoul = null
var _arena : BattleArena = null
var _elapsed : float = 0.0
var _next_wave_time : float = 0.0
var _waves_fired : int = 0
var _ending : bool = false


func _get_battle():
	var battles : Array = get_tree().get_nodes_in_group("Battle")
	if battles.is_empty():
		return null
	return battles[0]


# 敌人气泡阶段：由 BattleMenu 调一次。
func turn_dialog() -> void:
	var battle = _get_battle()
	if battle == null:
		return
	var enemy_dialog = battle.enemy_dialog
	enemy_dialog.wide_dir = 0
	enemy_dialog.dialog_add("[speed=0.015]* Bamboo 晃了晃，\n沙沙声落了下来。")
	enemy_dialog.dialog_start()


# EnemyTurn 开始时调一次。
func turn_start() -> void:
	_battle = _get_battle()
	_elapsed = 0.0
	_next_wave_time = FIRST_WAVE_DELAY
	_waves_fired = 0
	_ending = false

	var souls : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
	if !souls.is_empty():
		_soul = souls[0]
	var arenas : Array = get_tree().get_nodes_in_group("BattleArena")
	if !arenas.is_empty():
		_arena = arenas[0]

	_clear_bullets()


# EnemyTurn 期间每帧调用。
func turn_process(delta : float) -> void:
	if _ending or _battle == null or _soul == null or _arena == null:
		return

	# HP 归零时由本回合负责通知遭遇战，避免战斗脚本每帧自己检查。
	if GameData.player_hp <= 0.0:
		_ending = true
		_clear_bullets()
		_battle.on_player_defeated()
		return

	_elapsed += delta

	while _waves_fired < WAVE_COUNT and _elapsed >= _next_wave_time:
		_spawn_wave()
		_waves_fired += 1
		_next_wave_time += WAVE_INTERVAL

	if _elapsed >= DURATION:
		_ending = true
		_clear_bullets()
		end_turn()


# 重写继承自 BattleTurnBase 的 end_turn()：只切换回下一个回合和按钮状态，不释放自己。
func end_turn(state : String = "Button") -> void:
	_ending = true
	_clear_bullets()
	var battle = _get_battle()
	if battle == null or battle.turns.is_empty():
		return
	battle.turn_index = (battle.turn_index + 1) % battle.turns.size()
	BattleData.set_button_state(state)


func _spawn_wave() -> void:
	var center : Vector2 = _arena.global_position
	var spacing : float = (_arena.left + _arena.right) / 5.0
	# 五列里随机留一列空位，玩家可以从缺口穿过去。
	var gap_slot : int = randi_range(0, 4)

	for i : int in 5:
		if i == gap_slot:
			continue
		var x : float = center.x - _arena.left + spacing * (float(i) + 0.5) \
			+ randf_range(-8.0, 8.0)
		var start := Vector2(x, center.y - _arena.up - 18.0 - randf_range(0.0, 8.0))
		var velocity := Vector2(randf_range(-10.0, 10.0), \
			BULLET_SPEED + randf_range(0.0, 20.0))
		_spawn_bullet(start, velocity)


func _spawn_bullet(pos : Vector2, velocity : Vector2) -> void:
	var bullet = BULLET_SCENE.instantiate()
	if bullet == null:
		return
	add_child(bullet)
	bullet.global_position = pos
	bullet.setup(velocity, BULLET_DAMAGE, BULLET_LIFETIME, BULLET_TINT)


func _clear_bullets() -> void:
	for child in get_children():
		if child is BattleBullet:
			child.queue_free()


# 供 encounter_bamboo.gd 的 _clear_all_bullets() 调用。
func clear_bullets() -> void:
	_clear_bullets()
```

这一回合的节奏：

- 气泡台词显示完后进入弹幕。
- 每 0.45 秒生成一波，每波在五列中随机留一列空位，其余四列落竹叶。
- 持续 4.2 秒后清掉所有子弹，回到 `Button`，回合索引循环到 0。
- 玩家在每个弹幕接触时由 `hurtbox` 判定；`BULLET_DAMAGE = 4` 会通过 `hb.color` 传给红魂的 `on_hit()`，再由红魂扣 `GameData.player_hp`。不需要在回合脚本里每帧自己查重叠。

**为什么 `end_turn` 不能调用 `super.end_turn()`：** 基类 `BattleTurnBase.end_turn()` 会 `turn_index += 1` 并 `queue_free()` 当前回合。本场只有一个回合场景，释放后再轮到它就会不存在。这里重写后只做循环和切状态，节点会一直保留到战斗结束。

**想加第二套弹幕时**：不要把它塞进一个带十几个导出参数的大回合里。另写一个 `bamboo_turn_2.gd` 和 `.tscn`，把新的回合节点加到遭遇战场景，展开根节点的 `turns` 数组，把两个回合节点都拖进去（不要再回到 `_ready()` 里用 `assign()` 写）。每个回合脚本各自实现 `turn_dialog`、`turn_start`、`turn_process`、`end_turn`；`turn_index = (turn_index + 1) % turns.size()` 会帮你循环。

### 7-4. 新建 bamboo_turn.tscn 并替换空壳节点

1. 复制 `Scenes/Battle/Turns/battle_turn.tscn`，保存为 `Scenes/Battle/Battles/EncounterBamboo/bamboo_turn.tscn`。
2. 打开新场景，选中根节点，把 Script 换成 `bamboo_turn.gd`，根节点名改成 `BambooTurn`，保存。
3. 打开 `encounter_bamboo.tscn`。
4. 选中旧的 `BambooTurn` 子节点（它目前实例化的是基础 `battle_turn.tscn`），右键删除。
5. 从文件系统把新的 `bamboo_turn.tscn` 拖到 `EncounterBamboo` 根节点下，节点名保持为 `BambooTurn`。
6. 保存场景。

只需要确认新节点**仍叫 `BambooTurn`**，因为脚本里是 `@onready var turn : BattleTurn = $BambooTurn`。然后在根节点 `EncounterBamboo` 的 `turns` 数组里确认拖入的是这个新节点（不是已被删除的旧空壳）。

---

## 第 8 步：接场景、接触发、补背景

### 8-1. 背景和敌人图

场景里现在已经有：

```text
Backdrop         Sprite2D，位置 (320, 240)，Texture 目前为空
Bamboo           BattleEnemy，位置 (320, 150)
└── Sprite2D     scale = (2, 2)，已使用 bamboo_idle.png
```

你需要补的只有背景（如果打算做）：

- 把背景图放到 `Assets/Sprites/Battle/Backgrounds/bamboo_bg.png`（建议 640×480）。
- 打开 `encounter_bamboo.tscn`，选中 `Backdrop`，把 Texture 设为这张图。
- 没有背景图时也可以先跑逻辑；画面会保持当前背景/黑底，等素材到了再补。

敌人图已有路径：`Assets/Sprites/Battle/Enemies/bamboo/bamboo_idle.png`。如果你改画了新图，覆盖同路径或在 `Bamboo/Sprite2D` 的 Texture 里重新指定即可。

### 8-2. 让触发器进入 Bamboo 战斗

当前 `RoomTest1` 里的触发器的 `encounter_scene` 还指着 LUMI。要让玩家在房间中撞到触发器时进入 Bamboo：

1. 打开 `Scenes/Rooms/RoomTest1/room_test_1.tscn`。
2. 选中你用于测试的 `EncounterTrigger` 节点。
3. 在检查器里把 `encounter_scene` 改成 `res://Scenes/Battle/Battles/EncounterBamboo/encounter_bamboo.tscn`。
4. 保存。

如果你使用自己的房间，就把上述路径填到那个房间的触发器里，同时把脚本顶部的 `RETURN_SCENE_PATH` 改成该房间场景路径。两个路径不一致时，打完会回到另一个房间。

**关于返回后的重复触发：** 如果触发器就在房间出生点附近，战斗结束切回房间时可能立刻再次触发。测试时可以先把触发器往远处移，或者把它做成一次性/带冷却；这不影响战斗脚本本身。最简单的验证方式是先直接打开 `encounter_bamboo.tscn` 按 F6（Run Current Scene），不经过触发器。

### 8-3. 子弹图（可选）

`bamboo_bullet.tscn` 从 LUMI 复制后先用的是 LUMI 星星图，代码会给它染上绿色，所以逻辑不受影响。想换竹叶图时，把图片放到：

```text
Assets/Sprites/Battle/Bullets/bamboo/bamboo_leaf.png
```

建议 16×16（透明 PNG，像素风），然后打开 `bamboo_bullet.tscn`，在 `Sprite2D` 的 Texture 里指定它。不要修改 HurtBox 的碰撞层或 `CircleShape2D` 半径 5 的判定范围，除非你想让判定和画面一起变大。

---

## 第 9 步：试玩检查表

全部写完后，按顺序检查：

1. **直接运行战斗场景**：用 F6 打开 `encounter_bamboo.tscn`。应能看到开场白、底部 `Bamboo` 血条 100/100、`FIGHT / ACT / ITEM / MERCY` 四个按钮。
2. **ACT → 查看**：玩家对话框显示 Bamboo 的信息；确认完后出现 Bamboo 的敌人气泡，再进入弹幕。
3. **ACT → 交流两次**：第二次交流后，对话框提示 Spare 变黄，底部 MERCY 的 Spare 应为黄色；第三次选择 MERCY → Spare 应进入饶恕对话并返回房间。
4. **MERCY → Flee**：`can_flee=true`，应直接进入逃跑对话并返回。
5. **FIGHT**：命中时显示像素伤害数字并扣血，抽空判定条显示 MISS 且不扣血；HP 打到 0 后出现胜利对话，奖励 30 EXP 和 15 G。若敌人剩 1 HP 还活着，之后应进入敌人回合。
6. **ITEM**：不是只检查回血函数，而是进入 Bamboo 的战斗物品菜单。确认选中的槽位、显示的名字、执行 `_used()` 后的 HP、文案，以及随后按场规则处理的扣槽。现有试用怪物糖果的 `effects: [5.0]` 走共享恢复逻辑，且仍由 Bamboo 入口移除；把它的回复量换到全满时，已满 HP 不越界，但物品移除不能被写成“只有没满血才扣”。旧派仅写恢复文案和移除；旧 XR 的使用无回血。别把一个入口的回血或扣除结果套到其他菜单上。
7. **死亡**：在弹幕回合站着不动，直到 HP 归零。应清掉子弹并显示死亡对话；确认后 HP 回满并回标题。
8. **触发器**：把 `Scenes/Battle/Enemy/battle_enemy.gd` 的中性默认值恢复后，再从房间走到触发器，确认进入的是 Bamboo 而不是 LUMI。战斗结束后确认回到 `RETURN_SCENE_PATH`。

如果第 3 项里 ACT → 交流后没有出现敌人气泡，先检查 `BambooTurn` 是否已经换成 `bamboo_turn.tscn`；如果连弹幕都没有，检查 `bamboo_turn.gd` 的 `BULLET_SCENE` 路径和 `bamboo_bullet.tscn` 的根脚本。

---

## 常见坑

- **不要用 `Battle.get_enemy_maxhp()` / `get_enemy_hp()`。** 这两个辅助方法目前读错字段，直接用 `enemy.enemy_maxhp` / `enemy.enemy_hp`。
- **不要调用基类的 `end_turn()`。** 它会 `queue_free()` 自己；Bamboo 的单回合循环必须重写（第 7 步已经重写）。
- **ACT 行动名和数组必须一致。** 菜单显示的是 `enemy.enemy_action`；`_slot` 不带 `* ` 前缀；大小写、中文版本都要匹配。
- **对话换行。** 战斗对话框和敌人气泡都不会自动折行得很好；中文长句手动加 `\n`，并用 `[align]` 居中第二行（和 LUMI 的写法一致）。
- **共用效果，不等于共用扣槽。** 当前 `effects` 只表达 HP 修复量，`heal` 不是它的入口；Bamboo 的 `item_dialog` 在 `_used()` 后无条件扣槽，世界面板和 LUMI 当前不这样扣。保留槽号和物品身份，不要在战斗脚本按物品名添加效果分支。第 4 步说明现有接口与边界，不要求改造成新的物品表。
- **基类默认值。** 完成本手册后把 `Scenes/Battle/Enemy/battle_enemy.gd` 里的 Bamboo 默认值清理掉，避免其他遭遇战“凭空变成 Bamboo”。本场数据以场景根节点和 `Bamboo` 子节点的检查器值为准，脚本里的 `_ready()` 只重置 `BattleData` 状态。
- **返回与存档。** `_finish_battle` 之后不会自动存档；玩家在大地图存档点保存后才会写入 `user://save.ini`。
- **`_battle_over` 保护。** 结束战斗后还可能有输入/计时器回调进来，所以第 6 步的两个通用回调要加保护，FIGHT/ACT/ITEM/MERCY 钩子也要保留开头的 `if _battle_over: return`。

---

## 需要你准备的美术文件

不生成任何占位图，只列出路径和用途：

| 路径 | 尺寸建议 | 用在哪里 | 现在是否已有 |
| --- | --- | --- | --- |
| `Assets/Sprites/Battle/Enemies/bamboo/bamboo_idle.png` | 37×72 左右 | `encounter_bamboo.tscn` 的 `Bamboo/Sprite2D`（scale 2） | 已有 |
| `Assets/Sprites/Battle/Backgrounds/bamboo_bg.png` | 640×480 | `encounter_bamboo.tscn` 的 `Backdrop` | 缺，可稍后补 |
| `Assets/Sprites/Battle/Bullets/bamboo/bamboo_leaf.png` | 16×16 透明 PNG（建议） | `bamboo_bullet.tscn` 的 `Sprite2D` | 缺，暂时沿用 LUMI 星星图也能跑 |

其余 UI、战斗框、对话框、伤害数字、MISS、按钮均使用项目现有资源，不需要新增。

---

## 完成后的结构

```text
Scenes/Battle/Battles/EncounterBamboo/
├── encounter_bamboo.gd
├── encounter_bamboo.tscn
├── bamboo_turn.gd
├── bamboo_turn.tscn
├── bamboo_bullet.gd
└── bamboo_bullet.tscn
```

`encounter_bamboo.gd` 中应实现/保留：

- `_ready`
- FIGHT：`is_about_to_attack`、`is_attacking`、`damage_popup`、`after_dealing_damage`、`_wait_then_win`、`_flash_enemy`
- ACT：`enemy_action_dialog`、`_refresh_mercy_label`
- ITEM：`item_dialog`（调用物品共有的回血方式；数据、入口和扣除规则见第 4 步）
- MERCY：`after_choosing_spare`、`after_choosing_flee`
- 收尾：`_finish_battle`、`on_player_defeated`、`_clear_all_bullets`、`_return_to_overworld`、`_leave_after_death`
- 通用对话：`_show_player_dialog`、`_on_battle_dialog_dialog_finished`、`_on_battle_enemy_dialog_dialog_finished`、`_begin_enemy_phase`

物品效果示例沿用现有 `Scripts/Items/ItemBase.gd` 的共享逻辑，不另外添加 `Scripts/Items/ItemData.gd`。

完成后可以删掉文件里的 `[占位符]` 注释。`_finish_battle()` 只应通过 `_show_player_dialog(lines, leave_callback)` 进入结束对话。
