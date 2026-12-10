# 利姆鲁·特恩佩斯特 · Rimuru Tempest

《饥荒联机版》（Don't Starve Together）角色模组，灵感来自《关于我转生变成史莱姆这档事》。玩家在人形和史莱姆形态之间切换，把永恒领域里的生物与物品变成解析样本，从中获得新能力。随着捕食、拟态和誓约解锁，同一只生物可能是成长样本、可借用的形态，也可能成为一起战斗或经营生产场的伙伴。

**源码版本 `0.18.92`** · 游戏内支持简体中文与英文 · [Steam 创意工坊](https://steamcommunity.com/sharedfiles/filedetails/?id=3801425683)

## 开始游玩

1. 在 Steam 创意工坊订阅本模组，启动《饥荒联机版》，在创建或配置世界时启用它。
2. 联机时由房主或专用服务器启用。所有加入的客户端也需要加载此模组。
3. 选择利姆鲁后，右键物品栏里的**大贤者的锦囊**，查看样本来源、能力和解锁条件。英文玩家可在模组配置中将语言切换为 **English**，重启世界生效。

| 默认按键 | 操作 |
| --- | --- |
| 短按 `V` / 长按 `V` | 切换史莱姆形态 / 打开大贤者面板 |
| `R` / `M` / `C` | 切换飞行 / 打开拟态轮盘 / 打开魔法轮盘 |
| `B` | 打开 Boss 拟态技能轮盘 |
| `F1` | 打开或关闭魔物名册 |

按键可在模组配置中修改，对应能力需要先解锁。局内左下角的 **UI** 按钮可分别调整窗口和轮盘、快捷区和魔素显示的大小，设置保存在本机。

## 核心玩法

- **捕食与解析**。史莱姆形态能吞噬符合条件的生物及物品。样本用于解锁飞行、夜视、再生和元素耐性等能力。大贤者面板记录当前数值与解析进度，锦囊说明从哪里取得样本。部分关系到世界流程的目标会保留原版死亡事件，例如大触手的洞口转换。
- **拟态与战斗**。解析后可以拟态为已记录的生物，借用它们的移动方式或部分原版动作。部分普通生物形态具备同族伪装，主动攻击同族会破坏伪装。Boss 拟态消耗魔素维持，并有独立的招式轮盘。
- **技能树与魔法**。捕食者强化吞噬，大贤者强化解析与施法，胃袋强化储物和养护，誓约开启魔物命名与召唤。样本解析和技能点各有用途。觉醒后还能推进高阶节点，解锁暴食之王、智慧之王与虚数空间。魔法包含黑雷、黑焱、水冰大魔枪与神之怒。
- **胃袋与龙魔刀**。随身胃袋可从 9 格扩到 50 格，逐步获得保鲜、返鲜与耐久修复。龙魔刀是一把无限耐久的专属武器，镶嵌可更换的宝石可切换元素效果，龙魔核可开启剑气。
- **誓约与生产**。利姆鲁消耗部分魔素上限给生物命名，再通过名册管理、召唤或收回它们。伙伴可以跟随、驻守或护主。独立生产需要入驻伐木场、采矿场、采集场、蜂场或狩猎场。附近有玩家时可以看见魔物实际工作，场地卸载后按较慢的节奏结算产物。
- **个人空间与地图传送**。虚数空间可用于摆放物品并恢复理智，后续解析可解锁前往同一分片内已探索地点的地图传送。魔王寝宫使用可收放的入口，地表和洞穴各有独立房间。

## 源码与测试

GitHub 提供 Lua 源码。完整可玩的版本包含角色美术、动画、贴图和音效，请从 Steam 创意工坊订阅。要测试代码修改，可将同版本的完整模组复制到游戏的 `mods` 目录作为本地测试副本，再覆盖对应的 Lua 文件。测试世界只启用一个利姆鲁模组副本。

| 入口 | 内容 |
| --- | --- |
| [`modinfo.lua`](rimuru_playable_test/rimuru_playtest/modinfo.lua) | 版本、联机要求、快捷键和玩法参数 |
| [`modmain.lua`](rimuru_playable_test/rimuru_playtest/modmain.lua) | 角色注册、动作、网络消息与界面接入 |
| [`scripts/components/`](rimuru_playable_test/rimuru_playtest/scripts/components/) | 吞噬成长、能力、誓约、生产及存档组件 |
| [`scripts/prefabs/`](rimuru_playable_test/rimuru_playtest/scripts/prefabs/) | 角色、物品、建筑与特效实体 |
| [`scripts/widgets/`](rimuru_playable_test/rimuru_playtest/scripts/widgets/) | 大贤者面板、锦囊、轮盘和魔物管理界面 |

改动玩法时，先在新世界验证，再检查保存重进。涉及多人同步、容器或房间的改动，建议用另一客户端加入，并在地表和洞穴分别验证。界面改动用游戏客户端检查缩放、文字与操作。

## 反馈

欢迎反馈玩法建议和缺陷。报告问题时请附上模组版本、复现步骤、发生在地表还是洞穴，以及相关日志片段。涉及联机或兼容问题时，也请注明房主或客户端视角，以及其他启用的模组。[GitHub Issues](https://github.com/miowodeshen/Rimuru/issues) · [工坊页面](https://steamcommunity.com/sharedfiles/filedetails/?id=3801425683)

这是基于原作角色制作的同人模组。模组制作名单及完整发布记录见工坊页面。仓库公开供查阅，代码再分发许可请与维护者确认。

## English quick start

Rimuru Tempest is a character mod for **Don't Starve Together**. Switch between human and slime forms, devour targets to analyze new abilities, and use mimicry to borrow creature forms and attacks. Expand your Stomach Space, improve your spells and Dragon Demon Blade, or name companions and assign them to production sites.

Subscribe on Steam and enable the mod for your world. The host and all joining players need the mod. Choose **English** in the mod configuration and restart the world to apply it. The in-game Great Sage guide lists sample sources and unlock conditions. This repository contains the Lua source. Steam distributes the playable mod with its assets. [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3801425683)
