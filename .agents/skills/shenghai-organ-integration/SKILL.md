---
name: shenghai-organ-integration
description: 在《圣骸深潜》Godot 项目中审查或分批实现器官培养、混沌缝合、禁忌畸变、终局异化与手臂武器接驳的兼容性，验证副动作触发和局部演出。用于跨系统接入、组合评审和回归验收。
---

# 圣骸深潜器官接驳

从项目根目录工作。先区分请求是评审、样片、正式接入还是数值改造。评审时报告实装差异，设计表里的候选条目不自动成为开发任务。现状依据运行时代码与本次测试。

## 定位本批组合

- 用 docs/22-* 的第九节核对机制与归属，用 docs/23-* 的第十三节核对局部组织、功能端口与验收。查培养生成时再读 05，局内卡读 10，身体腐化读 18。若有备份，使用用户指定版本。
- 对照 organ_gen.gd 的 RECIPES、organ_registry.gd 的槽位与 CHAOS_LABELS、arm_weapons.gd 的 LIST、arm_mount_catalog.gd 的 WEAPONS 与 RECIPES。先比较实际 ID 集合。战斗可装备、旧版绘制回退、统一挂点、专属演出、联动数值分别记录。
- 用一行写清每个案例的 UID、母体、实际槽、体架、配方副动作、混沌键、武器 ID、主姿态、局部端口、正反触发和可观察结果。纯表型对照保持脐带、档位、品质、词缀、装备、分支、战斗种子一致。

## 从战斗事件追到画面

1. 从 lab_data.gd 的培养入库、chaos_stitch、organ_effects 和 combat_effects 追到实际快照。grade 是培养档位，rarity 属于实物，tier 取实际槽，裂变背臂取槽 4。+15 资格沿母体有效 +8 分支，资格、启用与本次发动分别检查。
2. 旧 sub_action 同时承载单个培养副动作或逗号分隔的混沌键。核对固定配方与白名单，去重、隔离未知项。若要支持并存，分存 behavior_action_id 与 chaos_mechanisms，回测旧档和六席。普通缝合新建 UID，原 UID 注入另属候选。寻神钻读取 appearance.umbilical 决定真实效果，替换外形时保留它。
3. 核对 reef_fight.gd 的 _perform_reef、_trigger_saw_counter 和 circuit.gd 的 _queue_chaos、_resolve_chaos。章节与基础靶场分开验证。构造模拟器时传 loadout，事后只赋 effects 会漏掉初始化的混沌索引。检查主动、被动、反击及背槽实际入口。依据真实目标和成功结果发局部事件，不能将通用提示、满层、无收益或飞行物出发当成命中。
4. 对照 engine_room.gd、diver.gd、arm_fusion.gd、arm_actions.gd、arm_weapons.gd 与 vfx_draw.gd。每槽一个主姿态，副动作走局部锚点，保留器官和武器各自合法出手。事件保存母动作根、来源、目标、逻辑刻、起点与有效结果。压缩重叠饰面时优先保留命中、格挡、预警和真实枪口。检查专属替换路径是否漏掉培养外观、是否连副动作一起过滤。
5. 表型、腐化罩层和演出开关只改显示。局内畸变卡、心脏和基因按实际选择与触发结算。避免从帧、粒子、额外眼睛或第二次回收产生伤害、重复计根或重复乘品质。

## 连接件的近景验收

- 通用挂点在 arm_fusion.gd。机械用带铰链的高清缸体、承托和夹片，仅中段随距离伸缩。血肉组织从已有腕点分叉，在柄后生长、沿柄边翻到前层，颜色跟随母体与低刺激设置。先看现有图集和包清单。悬浮、脱手及专属动作保留各自的绘制路径。
- 修改前用 Godot 控制台运行 `--resolution 1600x900 --disable-vsync --audio-driver Dummy --script tools/socket_capture.gd -- before`，修改后把 before 换成 after。对照 build/socket_before 与 build/socket_after 下的近景与 anchors.txt。纯接点换皮要核对同一姿势的根、握点、有效端和分槽伤害。连续帧另加 movie 参数，单独留存输出。两次对照的采样节奏要相同，渲染插值会影响腕部位置。

- 遮挡检查覆盖待机、蓄力、挥击极值、回收和三槽同屏。握柄可以被夹片或细须包裹，枪口、钳口、刃尖和盾心需要单独可辨。调整位置时在挂点解算阶段处理，同步武器本体、连接件、发射端和投射物起点。固定采样节奏比较腕部根与分槽伤害，允许被调整的握点与端口随武器移动。用 `-- clear` 输出到 build/socket_clear，保留原样片。

## 三个优先验证的冲突

- 00 噬岩螺旋颚配 cleaver 用 F01。钻击后检查当前合法目标存活且血量不高于 40%，才表现颚口骨炮。双刃须给颚口留空间。并测高血、击杀与转靶。
- 03 追猎导弹藤配 lance 共享贯枪，F03 归 14。微弹从侧荚出发，枪尖独立。检查第一段击杀后第二段、蓄锋一次消费与跨房清理。以 ReefFight.culture_effect 的已出手段数驱动侧荚，另测母体击杀零发、第一段击杀一发和存活两发。避免旧 rocket 路径再从背部发射。
- 02 换壳闸盾配 aegis 保留普通夹持，F10 归 21。分别验证真实格挡、成功获得蜕壳、替伤和武器护膜，避免重复护盾。对照单击当刻消费、连击保留后下一击消费、已满两层无新增三种结果。add_molt 返回成功时仍要检查层数差。

## 验收与交付

使用本机 Godot 4 控制台，从根目录运行 `godot --headless --script culture_mount_tests.gd`，按安装位置替换可执行文件。该测试检查配方入库、配装、纯表型对照、混沌规范化和派发，不能代替画面验收。按涉及范围追加 culture_tests.gd、doc10_p1_mutation_tests.gd、arm_mount_tests.gd。检查退出码、脚本错误和结尾统计。

改画面时用带渲染的 Godot 运行 `--audio-driver Dummy --disable-vsync --script arm_fusion_tests.gd`。用隔离存档和真实配方分别拍正例与未触发例，覆盖蓄力、主击、副动作和回收。对比开启与关闭演出的同种子事件、伤害、冷却和目标。按本批风险扩展多臂、体架、断臂、低刺激和多倍速。交付时分列已验证、回退、缺项与候选。仅通过参数枚举不能宣称全量画面通过。

### 培养演出实战检查

- 先用 Godot 的 `--headless --script reef.gd --check-only` 检查章节依赖，再运行 `--resolution 1600x900 --disable-vsync --audio-driver Dummy --script culture_mount_vfx_tests.gd -- movie`。输出在 build/culture_batch。它使用章节模拟器与靶场镜头，录制连续帧，不代表手动跑通完整章节，也不会自动编码视频。
- 在 reef_fight.gd 产生已提交的副动作信号，reef.gd 连接到 engine_room.gd，culture_attachment.gd 消费并绑定局部端口。新增组合优先扩展这条路径。新文件检查 pack.gd。录像标清模拟器、相机、原速或慢放。
- 每个测试使用新日志，将标准输出和错误一起保存。检查进程退出码，再用本技能目录下的 `python scripts/check_logs.py 日志文件...` 检查整份日志。即使末尾统计零失败也可能有脚本加载错误。不要把中断、缺汇总、挂点缺项或旧截图当成通过。新增测试若采用其他汇总格式，同步更新解析并验证正反例。
