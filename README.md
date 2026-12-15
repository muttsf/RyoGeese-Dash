# RyoGeese-Dash

[English](#english)

RyoGeese-Dash 在魔兽世界正式服里显示技能、资源和增益状态，RyoGeese 桌面软件负责技能推荐。技能和饰品由玩家手动使用。

## 当前版本

**RyoGeese-Dash 1.52-DHT-dev.28 公开测试版**，配套 **RyoGeese 0.1.0-beta.8**。支持接口 `120105`、`120107`。暗牧、恶魔术、痛苦术、毁灭术、浩劫、复仇、增辉和湮灭共用一个插件。

[下载 RyoGeese-Dash-dev28.zip](https://github.com/muttsf/RyoGeese/releases/download/v0.1.0-beta.8/RyoGeese-Dash-dev28.zip) · [RyoGeese 主项目发布页](https://github.com/muttsf/RyoGeese/releases/tag/v0.1.0-beta.8)

## 新增单体面板

| 专精 | 测试进度 | 面板重点 |
|---|---|---|
| 复仇恶魔猎手 | **单体木桩测试通过** | 恶魔之怒、灵魂残片、幽魂炸弹冷却、烈火烙印、恶魔变形和引导状态 |
| 痛苦术士 | **待实测** | 灵魂碎片、痛楚、腐蚀术和痛苦无常的剩余时间 |
| 毁灭术士 | **待实测** | 灵魂碎片、混乱之箭可用性、献祭和枯萎的剩余时间 |

复仇面板还会区分脱战、战斗中、死亡或鬼魂，状态不明时显示问号。木桩测试只验证单体输出提示。团本接怪、换坦和关键减伤时机由玩家掌握。

**主动饰品提醒**适用于全部八个专精。把主动饰品放在上方饰品栏（13 号位）。战斗中有可攻击的目标，且确认饰品可用、冷却结束时，面板上方会单独显示“主动 13”。被动饰品、冷却中或读数不明时不显示。14 号位不参与提醒。

## 安装与使用

1. 退出游戏，把压缩包里的 **MindBlastBox01** 文件夹完整解压到正式服的 `_retail_/Interface/AddOns/`。更新时请一起替换同一版本的全部文件。
2. 确认路径是 `_retail_/Interface/AddOns/MindBlastBox01/MindBlastBox01.toc`。如果多套了一层文件夹，游戏可能找不到插件。
3. 在角色选择界面的插件列表里启用 **MindBlastBox01**。进入游戏后，把面板放在画面内，避开动作条、提示框和其他插件窗口。
4. 脱战后切换专精，确认对应面板出现。术士在恶魔、痛苦和毁灭之间切换时，面板自动切换。复仇、痛苦和毁灭面板可用鼠标左键拖动。移动后请在 RyoGeese 桌面端重新定位。

在游戏中用 [SimulationCraft 插件](https://github.com/simulationcraft/simc-addon) 输入 `/simc`，复制一名 90 级角色的完整导出。在 RyoGeese 桌面端选对应专精，点击“导入 SIMC”并粘贴确认。更换天赋或装备后请重新导入。复仇、痛苦和毁灭点“定位并开始推荐”，先在单人木桩检查资源、冷却和提示是否同步。

## 唤魔师（正式服 12.1.7）

脱战后切换增辉或湮灭，RyoGeese-Dash 会自动显示对应面板。用鼠标左键拖动，位置按角色和专精分别保存。移动后请在桌面端重新定位。RyoGeese 导入角色后会识别英雄天赋。

- **增辉**面板显示自身黑檀之力、先知先觉充能和剩余时间、精华、精华迸发以及蓄力技能冷却。
- **湮灭**面板显示狂龙之怒、扭转天平、火焰吐息充能、掠空扫射、裂解引导等状态。问号表示当前读数无法确认。

- 增辉点“开始提醒”，观察黑檀、火焰吐息和地壳激变三个格子。紫字预告时继续施法，亮框后读完手里这招再接。用“木桩”查看自己的先知先觉时间。
- 湮灭点“定位并开始推荐”。“下一招”是预告，当前裂解读完再接。鳞长的“回飞”亮起后，下一招用深呼吸，**不要再起一发裂解**。

首次使用建议先打单人木桩，确认专精、计时和提示能跟着画面变化。RyoGeese-Dash 只提供画面信息。短测无法确认按键、命中或团队增益覆盖，队友选择和团本分工由玩家决定。

## 面板内容

切换到**浩劫**专精时会显示单体面板，切换到其他专精后隐藏。脱战后用鼠标左键拖动面板，位置按角色保存。面板显示恶魔之怒、技能可用性和冷却、献祭光环充能、眼棱引导、恶魔变形及收割者战刃等状态。

**暗牧和恶魔术**沿用原有布局。右侧显示近战急速、法术急速，以及暗牧的暗言术：癫剩余时间或恶魔术的恶魔暴君剩余冷却，计时显示到小数点后两位。

| 区域 | 暗牧 | 恶魔术 |
|---|---|---|
| A | 震爆、触须充能与回充、洪流、灭、灌注、形态冷却、齐射次数与状态 | 恐惧猎犬、恶魔暴君、小鬼领主、邪能蹂躏者、末日守卫、能量虹吸、内爆 |
| B | 目标身上的痛、触、癫 | 留空 |
| C | 目标血量、狂乱值与上限 | 目标血量、灵魂碎片与上限 |
| D1～D5 | 裂隙、形态、灌注、碾压虚空、虚空齐射 | 恶魔之核、阿古斯、野生小鬼、狱火箭、陨灭 |

游戏原生组件负责显示增益图标、时长、层数和冷却。RyoGeese-Dash 在面板上用以下标记说明读数。

- `OK` 表示技能自身冷却已结束，施放仍需满足资源、距离等条件。
- 冷却栏里的数字表示剩余时间。
- `NA` 表示未学会该技能。
- `RPL` 表示魔典小鬼领主已被替换，原技能当前不可用。
- `?`、待绑、待显表示读数或绑定尚未确认。

## 暗牧和恶魔术常用命令

- `/dashconfig` 调整位置、缩放和字体。`/dash` 查看面板状态。
- `/dashtemplate auto` 按当前专精选模板。也可脱战后用 `/dashtemplate shadow` 或 `/dashtemplate demonology` 选择本职业的模板并重载界面。
- `/dashdemo setup` 用于恶魔术野生小鬼一栏显示“待绑”时的脱战绑定。`/dashdemo reset` 只清除这项绑定。
- `/dashsources on` 或 `/dashsources off` 在脱战时显示或隐藏技能信息行。这几行显示当前技能 ID、是否已学、是否可用和资源是否不足。重载界面后默认开启。

## 许可

作者手电加鞭。自有源码采用 [GPL-3.0-only](LICENSE)。游戏图标通过纹理引用显示，仓库不附提取的游戏图片。

## English

RyoGeese-Dash displays spells, resources and auras in World of Warcraft Retail. The RyoGeese desktop app recommends abilities. You cast spells and use trinkets manually.

**RyoGeese-Dash 1.52-DHT-dev.28 public beta** pairs with **RyoGeese 0.1.0-beta.8** and supports interface versions `120105` and `120107`. One installation covers Shadow Priest, Demonology, Affliction and Destruction Warlock, Havoc and Vengeance Demon Hunter, and Augmentation and Devastation Evoker.

[Download RyoGeese-Dash-dev28.zip](https://github.com/muttsf/RyoGeese/releases/download/v0.1.0-beta.8/RyoGeese-Dash-dev28.zip) · [RyoGeese release page](https://github.com/muttsf/RyoGeese/releases/tag/v0.1.0-beta.8)

### New single-target panels

| Specialization | Test status | What to watch |
|---|---|---|
| Vengeance Demon Hunter | **Passed a single-target training dummy test** | Fury, Soul Fragments, Spirit Bomb cooldown, Fiery Brand, Metamorphosis and channeling |
| Affliction Warlock | **In-game testing pending** | Soul Shards and remaining durations of Agony, Corruption and Unstable Affliction |
| Destruction Warlock | **In-game testing pending** | Soul Shards, Chaos Bolt availability and remaining durations of Immolate and Wither |

Vengeance also shows whether you are out of combat, in combat, dead or a ghost. A question mark means the state is unknown. The dummy test covered single-target damage recommendations only. You decide when to pull, swap tanks and use defensives in raids.

**On-use trinket reminder** works across all eight specializations. Equip the trinket in the upper slot (13). During combat, “主动 13” appears at the top of the panel when you have an attackable target and the trinket is ready to use. The reminder stays hidden for passive items, active cooldowns and uncertain readings. Slot 14 is excluded.

### Installation

1. Exit the game and extract the complete **MindBlastBox01** folder into `_retail_/Interface/AddOns/`. Keep all files from the same version together.
2. Check that the file is at `_retail_/Interface/AddOns/MindBlastBox01/MindBlastBox01.toc`.
3. Enable **MindBlastBox01** on the character selection screen. Keep the panel fully visible and clear of action bars, tooltips and other windows.
4. Switch specializations out of combat and check that the matching panel appears. The panel switches automatically between all three Warlock specializations. For Vengeance, Affliction and Destruction, left-drag the panel to move it, then locate it again in RyoGeese.

Use the [SimulationCraft addon](https://github.com/simulationcraft/simc-addon) to copy one level 90 character's full `/simc` export. In RyoGeese, select your specialization, click “导入 SIMC”, paste the export and confirm. Import a new export after changing talents or gear. For Vengeance, Affliction and Destruction, click “定位并开始推荐” and check resources, cooldowns and recommendations on a training dummy first.

### Evoker (Retail 12.1.7)

Switch to Augmentation or Devastation out of combat. RyoGeese-Dash shows the matching panel automatically. Left-drag it out of combat to save the position for that character and specialization, then locate it again in the desktop app. RyoGeese detects hero talents on import.

- **Augmentation** shows your Ebon Might duration, Prescience charges and duration, Essence, Essence Burst, and empower cooldowns.
- **Devastation** shows Dragonrage, Tip the Scales, Fire Breath charges, Strafing Run and Disintegrate channel information. A question mark means the reading is unconfirmed.

- For Augmentation, click “开始提醒”. Watch Ebon Might, Fire Breath and Upheaval. Keep casting during a purple preview. Finish your cast and use the highlighted ability next. Select “木桩” for your own Prescience timer.
- For Devastation, click “定位并开始推荐”. “下一招” is a preview. Finish Disintegrate before switching spells. When Scalecommander's “回飞” lights up, use Deep Breath next. **Do not start another Disintegrate.**

Start with a short solo dummy test to check the panel, timers and reminders. RyoGeese-Dash supplies on-screen information only. The test cannot confirm keypresses, hits or group buff coverage. Choose your own allies and follow your raid assignments.

### Panels and commands

**Havoc** shows a dedicated single-target panel while that specialization is active. It displays Fury, ability availability, cooldowns, Immolation Aura charges, channeling, Metamorphosis and Reaver’s Glaive. Left-drag it out of combat to save its position for the current character.

**Shadow and Demonology** show cooldowns, target health, resources and auras. The timing area shows melee and spell haste, plus the remaining duration of Shadow Word: Madness or the remaining cooldown of Demonic Tyrant.

- Use `/dashconfig` for position, scale and font settings, and `/dash` for status.
- Use `/dashtemplate auto` to follow your specialization. Use `/dashtemplate shadow` or `/dashtemplate demonology` out of combat to apply a matching class template and reload the UI.
- Use `/dashdemo setup` out of combat if Wild Imps needs binding. `/dashdemo reset` clears that binding only.
- Use `/dashsources on` or `/dashsources off` out of combat to show or hide spell information rows. They return after a UI reload.

`OK` means the ability’s own cooldown has ended. Resource and range requirements still apply. `NA` means unlearned, `RPL` indicates a replaced Grimoire ability, and `?` means the reading is unconfirmed.

By 手电加鞭. Source code is licensed under [GPL-3.0-only](LICENSE). The addon uses in-game textures for icons.
