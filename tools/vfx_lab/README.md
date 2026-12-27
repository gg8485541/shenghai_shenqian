# 圣骸深潜 · 熔炉试验场

从项目根目录用 Godot 4.4 运行 `godot --audio-driver Dummy --script res://tools/vfx_lab/preview.gd`，或双击本目录下的 preview.cmd。脚本会优先使用 GODOT 环境变量，其次查找本机 E 盘的 Godot 和 PATH。试验场只调用绘图模块，不读写战斗和养成进度。可见局部短闪。

| 按键 | 操作 |
| --- | --- |
| 1 至 6 | 从头单项循环 |
| A | 切换自动轮播 |
| S | 正常速度与四分之一速 |
| 空格、左右键 | 暂停或继续、按 60 帧每秒逐帧前后移动 |
| B、H、Esc | 切换背景明暗、隐藏界面、退出 |

## 检查画面

相机固定，时间以秒计。每段 3 秒，录制分辨率为 1280 × 720。预览时长与动作编排仅用于观察造型，不代表战斗判定或技能冷却。

| 起始时间 | 样品 | 观察点 |
| --- | --- | --- |
| 00:00 | 过载跳弧 | 钻头与甲壳之间的电流，主干和分支以不同频率变化 |
| 00:03 | 复眼灼线 | 从甲壳上缘向下扫，火星离开接触点后继续飞行 |
| 00:06 | 臼炮轰击 | 背部抛射、爆点、烟团与地面余热依次散去 |
| 00:09 | 活体再生 | 螺旋丝线在角色前后穿行，中间降低亮度 |
| 00:12 | 深渊护膜 | 边缘折射纹、冲击传播和中心透光 |
| 00:15 | 多器官联动 | 五种效果错峰出现，检查镜片、胸口和武器轮廓 |

预览复用项目内的潜水员、清理蟹、熔炉背景和 paint_fragments 图集。combat_motion.gd 由正式战斗和试验场共用，负责主电弧、炮击、再生和火星。effects.gd、membrane.gdshader 和 stage.gd 仅用于演示编排，不进入正式包。正式护膜使用 shaders/ward_edge.gdshader，并按护膜来源着色。

## 战斗场景复查

运行 `godot --audio-driver Dummy --script res://tools/vfx_lab/check.gd`，会在正式 reef 场景中注入可重复的视觉事件，输出 build/vfx_lab/combat_1.png 至 combat_4.png。依次检查跳弧与再生、炮击与复眼、近战和范围效果、减弱闪光及关闭碎片。该检查不模拟完整战局，也不测帧率。

## 同屏压力与战斗回放

从项目根目录运行以下命令。两次测量应串行执行。使用 1600 × 900、关闭垂直同步与帧率上限的开发环境。耗时包含渲染和脚本工作，按相邻 frame_post_draw 计时。它不能区分 CPU 与 GPU 瓶颈。

```powershell
godot --disable-vsync --audio-driver Dummy --script res://tools/vfx_lab/stress.gd
godot --disable-vsync --audio-driver Dummy --script res://tools/vfx_lab/stress.gd -- battle
```

- 第一条输出 build/vfx_lab/final.json 和 final_0 至 final_4 截图。依次为基准、持续场域、九技能加八条弹道、同等负载关闭闪光和碎片、来袭预警。每档预热 18 帧，采集 120 帧。截图在计时结束后延长场域寿命以便观察。预警档保留游戏的同落点筛选。
- 第二条输出 battle.json，按每秒 100 个逻辑步推进最多六秒战斗，每秒采样 60 帧。使用真实事件，不走结算存档。省略常规鼠标交互、命中停顿和变速，不能代表完整通关性能。
- 录制时在第二条末尾加 film 和一个可写的 RGB 文件路径。默认固定镜头，参数末尾加 shake 可沿用玩家的震屏偏好。录制跳过性能报告，编码命令同下方，宽高改为 1600x900。

## 重新录制

在项目根目录运行以下命令。输出路径请使用可写的新文件名。原始视频约 2.99 GB，编码后可以移除原始视频。命令末尾追加 clean 可关闭界面，单独传入 stills 可将高光截图写到 build/vfx_lab。

```powershell
godot --audio-driver Dummy --disable-vsync --script res://tools/vfx_lab/preview.gd -- capture C:/Temp/foundry.rgb
ffmpeg -f rawvideo -pixel_format rgb24 -video_size 1280x720 -framerate 60 -i C:/Temp/foundry.rgb -an -c:v libx264 -preset veryfast -crf 15 -pix_fmt yuv420p -movflags +faststart build/vfx_lab/foundry.mp4
```
