# 泵房圣母 · 半血融合样板 v1

[离线试战](index.html) · [30.5 秒有声演示](preview.mp4) · [抓取](assembly.png) · [肩颚](shoulder.png) · [四帧对照](sequence.png) · [群战与掉落提案](../14-群战预警优先级与器官掉落规则.md)

## 先看两条路线

1. 选择「完整融合」。4.35 秒自动削颚 30，5.00 秒开始抓取。对照右下角的锁定目标，7.00 秒猎犬消失并提交转移，兽颚仍剩 70 / 100。8.23 秒完成肩环装配，9.50 秒泵臂命中。10.00、10.46 和 10.92 秒依次点亮喉缝，11.60 秒追咬。
2. 选择「拆肩借招」。10.85 秒自动拆肩颚，取消追咬。圣母倾倒，炉心破绽持续两秒。11.70 秒用借来的颚反咬，首领生命从 50% 降到 32%。错过破绽再借招只扣 9 个百分点。

另外四个预设分别演示破韧救下、抓取拆颚、断臂融合、提前击杀。视频依次展示完整融合、破韧、抓取拆颚和拆肩借招。视频为 1600 × 900，40 fps，音效由 [sound.js](sound.js) 合成。

### 自由操作

拖动进度条会暂停。空格继续，按钮切换 1、0.5 和 0.25 倍速。手动操作保留当前时刻及以前的指令，清除之后的预设操作。「重放」重播这次干预，重新点预设可恢复初始脚本。默认静音。

| 键 | 操作 | 观察点 |
| --- | --- | --- |
| 1 | 削颚 30 | 可累积，锁定、来源编号和残余耐久跨宿主延续 |
| 2 | 直接拆颚 | 抓取中切断融合，肩颚阶段阻止待发追咬 |
| 3 | 破韧 | 抓取时有效。猎犬落回地面，12.50 秒可再爪击 |
| 4 | 拆泵臂 | 独立于抓取爪，断口保留，9.50 秒改为本体普攻 |
| 5 | 击杀猎犬 | 融合提交前移除供体 |
| 6 | 借颚反咬 | 每个拆下的来源只可用一次 |
| 7 | 击杀圣母 | 冻结战况并停止后续事件 |

## 资源与支点

- 原始设计见 [泵房圣母](../art-furnace-v1/05-pump-matron.png)。内置图像生成工具参考原画生成一张 [透明图集](matron.png)。[extract.cjs](extract.cjs) 在安装 sharp 的 Node 环境中按原图像素导出五张独立 PNG。页面运行无需 Node。
- 躯干以 (170, 1230) 为裙摆支点，炉心 (155, 430)，近肩 (294, 396)，远肩 (144, 408)，嫁接环 (394, 489)。上臂局部支点 (47, 146)，前臂泵口 (38, 150)，张爪和握爪腕轴分别为 (550, 140)、(449, 136)。[scene.js](scene.js) 用双骨反解跟随腕部目标，在提起时切换爪形。
- 复用 [猎犬骨架](../hound-rig-v1/engine.js) 的上下颚、断颈、肩环、三道喉缝、潜水员与场景。新增的可选绘制参数允许移除供体兽颚、读出颈部姿态和单独绘制同一套颚关节。接缝来自 [修会图集](../shared-kit-v1/atlas.png)，抓取节拍来自 [发条调律钟芯](../shared-kit-v1/organ-parts/tuning_bell.png)。
- 离线打开时保留相邻的 `hound-rig-v1` 与 `shared-kit-v1` 目录。仅拷贝本目录会缺少共享资源。

## 规则与验证

在本目录执行 `node tests.cjs`。20 项断言通过。浏览器按预设抽帧，并实际检查了暂停、进度条、变速、声音开关、手动接管及重放。视频完整解码共 1220 帧。

| 情况 | 样板结果 |
| --- | --- |
| 完整融合 | 5 爪击 + 10 扑咬 + 8 泵臂 + 12 追咬，共 35 |
| 7.00 秒同帧破韧、击杀供体、拆颚或击杀圣母 | 对应指令优先，融合不提交 |
| 破韧救下猎犬 | 15 + 8 + 5，共 28。猎犬独立行动，不重试抓取 |
| 断臂后融合 | 15 + 5 + 12，共 32。泵臂保持缺失 |
| 11.60 秒拆肩颚 | 已结算 23，追咬取消，破绽开启 |
| 11.61 秒拆肩颚 | 保留 35 点承伤，仍可借招 |

[battle.js](battle.js) 用百分之一秒为判定单位。按时间重算指令和预定攻击，破拆与死亡先于同刻命中或转移。来源 `H01/neck` 在肩环仍沿用召唤物的无永久奖励资格。这里验证了来源不变、供体停止行动、无击杀事件和一次借招。未调用正式背包或掉落结算。

样板从半血开始，仅覆盖一次抓取和后续攻击。击杀、直接拆件和破韧是测试指令，伤害是对照值。未制作地池循环、第三阶段、完整战斗资源消耗或 Godot 接入。

## 原画生成提示词

```text
Transparent layered 2D game character sprite sheet, square. Use provided original game character as exact visual design reference. Recreate the same Pump Matron monster as SEPARATE animation parts on genuine transparent alpha. Dark fantasy gothic industrial horror, detailed painterly realism, strong dark ink edges, wet specular red muscle fibers, aged gold, midnight blue enamel plates. Cold upper left cyan rim, warm orange light below. NO surroundings, text, grid, floor, reflections or exterior shadows. Sharp clean isolated silhouettes with generous transparent margins. Exactly FIVE fully separate pieces, no overlap.
LEFT HALF of canvas: one very tall full body of this same slender armless biomechanical cathedral queen from crown to floor-length torn blood red and black royal gown, now MIRRORED to face LEFT in 3/4 side view. Tall bronze organ pipe crown, ivory pointed eyeless mask with vertical red light slit, long cable neck, glowing fiery red glass furnace core at chest, spiked gilded navy gorget, long tattered trailing skirt flowing toward RIGHT. NO ARMS, no hands, only circular brass shoulder joint socket on right upper side of torso. Full silhouette completely inside left 49 percent of image, use almost full height.
RIGHT HALF of canvas, four isolated pieces stacked vertically, separated by broad horizontal transparent gutters. Each lies HORIZONTALLY.
Top quarter: single upper arm segment, long armored dark steel with gold filigree and exposed crimson cables; two round mechanical ball joints left and right.
Second quarter: single heavy hydraulic forearm cylinder pump, thick brass piston with red glowing slotted gauge and dark looped hoses, wrist coupling on LEFT, round elbow joint RIGHT.
Third quarter: a single open skeletal gilded brass mechanical claw HAND as in reference seen from side, round wrist on right, three elongated articulated hooked knife fingers pointing LEFT curled slightly downward like eagle talons reaching to grasp. No forearm.
Bottom quarter: second pose of that same claw HAND closed tightly grasping an invisible ball, talons pointing down curled in toward each other, same wrist on right. No forearm.
Maintain clear separation, no fragments crossing the center line. All parts isolated for animation.
```
