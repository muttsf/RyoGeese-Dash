RyoGeese-Dash 1.52-DHT-dev.28 公开测试版
配套 RyoGeese 0.1.0-beta.8，支持接口 120105、120107。

暗牧、恶魔术、痛苦术、毁灭术、浩劫、复仇、增辉和湮灭共用一个插件。
RyoGeese-Dash 在游戏里显示技能、资源和增益状态，RyoGeese 桌面软件负责技能推荐。技能和饰品由玩家手动使用。

RyoGeese 主项目发布页 / RyoGeese release page
https://github.com/muttsf/RyoGeese/releases/tag/v0.1.0-beta.8
下载 / Download RyoGeese-Dash-dev28.zip
https://github.com/muttsf/RyoGeese/releases/download/v0.1.0-beta.8/RyoGeese-Dash-dev28.zip

新增单体面板
复仇恶魔猎手已通过单体木桩测试。重点看恶魔之怒、灵魂残片和幽魂炸弹冷却。团本换坦和关键减伤由玩家掌握。
痛苦术士和毁灭术士均待实测。建议先在单人木桩核对灵魂碎片、持续伤害剩余时间和技能提示。
八个专精都支持主动饰品提醒。把主动饰品放在上方饰品栏（13 号位）。战斗中有可攻击的目标，且确认饰品可用、冷却结束时，面板上方会显示“主动 13”。被动饰品、冷却中或读数不明时不显示。14 号位不参与提醒。

安装与使用
退出游戏后，把完整的 MindBlastBox01 文件夹解压到正式服 _retail_/Interface/AddOns/。
确认文件路径为 _retail_/Interface/AddOns/MindBlastBox01/MindBlastBox01.toc。
在角色选择界面启用 MindBlastBox01。进游戏后保持面板完整可见。
脱战后切换专精。浩劫、复仇、痛苦、毁灭和唤魔师面板可用鼠标左键拖动。暗牧和恶魔术用 /dashconfig 调整面板。移动后请在桌面端重新定位。
在 RyoGeese 桌面端选择对应专精，导入当前角色完整的 /simc 导出。更换天赋或装备后请重新导入。复仇、痛苦和毁灭点“定位并开始推荐”。
OK 表示自身冷却已结束。NA 表示未学会。RPL 表示原技能被替换。问号表示读数无法确认。

唤魔师（正式服 12.1.7，90 级）
增辉点“开始提醒”，看黑檀、火焰吐息和地壳激变的亮框。湮灭点“定位并开始推荐”，看到“回飞”时读完当前裂解就接深呼吸，别再起一发裂解。
先用单人木桩短测检查提示，团队增益覆盖仍需组队验证。更多说明和常用命令见 README.md。

English

RyoGeese-Dash 1.52-DHT-dev.28 pairs with RyoGeese 0.1.0-beta.8 and supports WoW Retail interfaces 120105 and 120107.
One installation covers Shadow Priest, Demonology, Affliction and Destruction Warlock, Havoc and Vengeance Demon Hunter, and Augmentation and Devastation Evoker.
RyoGeese-Dash displays spells, resources and auras. RyoGeese recommends abilities. You cast spells and use trinkets manually.

New single-target panels
Vengeance Demon Hunter passed a single-target training dummy test. Watch Fury, Soul Fragments and the Spirit Bomb cooldown. You decide when to swap tanks and use defensives in raids.
Affliction and Destruction Warlock are both pending in-game testing. Check Soul Shards, damage-over-time effects and recommendations on a dummy first.
All eight specializations support on-use trinket reminders. Equip the trinket in the upper slot (13). During combat, “主动 13” appears when you have an attackable target and the trinket is ready. The reminder stays hidden for passive items, active cooldowns and uncertain readings. Slot 14 is excluded.

Installation and use
Download RyoGeese-Dash-dev28.zip from the link above. Exit the game and extract the complete MindBlastBox01 folder into _retail_/Interface/AddOns/.
Enable MindBlastBox01 on the character selection screen. Keep the panel fully visible.
Switch specializations out of combat. For Havoc, Vengeance, Affliction, Destruction and Evoker, left-drag the panel. For Shadow and Demonology, use /dashconfig. Locate the panel again in RyoGeese after moving it.
Select your specialization in RyoGeese and import the full /simc export. Repeat after changing gear or talents. For Vengeance, Affliction and Destruction, click “定位并开始推荐”.

Evoker (retail 12.1.7, level 90)
For Augmentation, click “开始提醒” and watch the highlights for Ebon Might, Fire Breath and Upheaval. For Devastation, click “定位并开始推荐”. When “回飞” appears, finish your current Disintegrate and use Deep Breath next. Do not start another Disintegrate.
Check reminders on a solo dummy first. Group buff coverage requires separate testing. See README.md for commands and status labels.

作者 / Author  手电加鞭
License  GPL-3.0-only
