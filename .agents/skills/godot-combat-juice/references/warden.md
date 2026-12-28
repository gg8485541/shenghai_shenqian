# 司闸官夺钻反杀 · C 版复用笔记

在《圣骸深潜》根目录核对下列相对路径，只有目标工程含这些文件时才直接调用。C 是用户认可的独立样板，正式版接入状态以当前代码为准。

| 比较 | 文件与用途 |
| --- | --- |
| A 原版 | `tools/warden_fixture.gd` 继承 `reef.gd`，隔离存档，进入泄压肉渠 H 房 |
| B 演出 | `tools/warden_directed.gd` 负责蓄力、切断、翻转、接驳、发射、收爪和声音 |
| C 风格化 | `tools/warden_stylized.gd` 叠加笔触、蒸汽和短暂选择提示，`tools/warden_lens.gdshader` 用 short_flash 分支 |
| 正式逻辑 | `reef_fight.gd` 结算和发事件，`reef.gd` 的 receive、_on_moment 和 _process 接入演出，`combat_moments.gd` 排优先级，`sound.gd` 管发声和限频 |

## 参数起点

- 固定第二阶段，随从已清，生命 118、钻臂甲壳 1，自动接驳，种子 42。使用真实破拆与反击结算。固定教学 `arena.gd` 另有时间轴。
- 此录像每秒 60 帧，常速系数 0.6，战斗每秒 100 刻并叠加既有顿帧与慢放。第 85 帧蓄力，第 296 帧剩 39 刻时完美夺招，第 491 帧在战斗刻 476 反杀，整段 591 帧。不要把这些录像帧号当作生产触发条件。
- 普通破拆、完美夺招、非致死反击、普通终结、反杀的现有顿帧分别是 45、55、50、75、105 毫秒。同帧取最大值。完美夺招表现限频 1.5 秒，结算不应被限频。
- 断口起飞约 0.69 秒后接驳，反击剩 23 个战斗刻时发射。镜头随蓄力、接驳、贯穿切焦，HUD 用逆变换。反杀后约 0.78 秒落地，爪子独立旋转，外壳带动重心下沉。换 Boss 要重算关节、碰地高度、相机边界和投射物长度。样板的 CORE 常量、图集裁切与预设冷却只适合这场戏。
- 普通局部命中只做短受击和材质声音。重点破拆增加断口、方向性火花和扣合音。首领终结再加镜头和落地。关震屏、关闪光、关碎片时仍应看清动作方向。

## 实机对照

1. 在项目根目录运行 `godot_console --headless --script combat_moments_tests.gd`，按改动补测 `audio_tests.gd`、`skill_vfx_tests.gd`。模拟打断、反击落空、同帧击杀和随从存活。需检查其他部位时用拆盾对照，别把护膜演成反击。
2. 复录时使用有图形输出的 Godot。基础命令为 `godot_console --resolution 1600x900 --disable-vsync --write-movie build/warden/original.avi --fixed-fps 60 --quit-after 680 --script tools/warden_take.gd`。先建输出目录。A 无附加参数，B 改用 directed.avi 并追加 `-- --enhanced`，C 改用 stylized.avi 并追加 `-- --stylized`。保留同名 UTF-8 日志。Windows 用 Start-Process 的 RedirectStandardOutput 和 RedirectStandardError 分流并等待退出。
3. `python tools/warden_export.py` 导出 A/B，追加 `--stylized` 导出 B/C。该项目脚本依赖 FFmpeg、微软雅黑和固定样板帧号，直接重录会覆盖同名文件。新实验另选输出目录，按需适配路径和帧点。先检查日志无脚本错误，再验证 H.264 画面、音轨、时长和首尾帧。旧录像在时可看 `build/warden/compare-bc.mp4` 和 `stylized.mp4`。
4. 正式接入先拆掉录制专用的血量、自动接驳、无存档、禁止转场等钩子，检查 `pack.gd` 是否包含新增运行时文件。切勿把录制场景设为主入口。
