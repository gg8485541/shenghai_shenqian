# 圣骸深潜 · 三阵营变异试装

[全彩图](overview.png) · [纯剪影](silhouettes.png) · [24 秒静音演示](preview.mp4) · [离线试装](index.html) · [透明图集](atlas.png)

## 五怪同屏 · 深度 V 单波样板

[离线战斗](squad.html) · [种子 1357 的静音演示](squad-preview.mp4) · [五席同屏截图](squad.png) · [模拟逻辑](squad-sim.js) · [回归测试](squad-tests.cjs)

保留相邻的巨蟹、哨兵、猎犬目录，直接打开 squad.html。点击「自动演示」看完整一局，或手动点击怪物锁定。数字键 1、2 对应前排，3、4、5 对应后排。按住 E 连射，Q 破拆选中部位，空格暂停或继续。手动锁定或攻击会接管自动演示。种子输入后按回车或「重开」复现阵容，随机换队会回到待战状态。

- 采用 2 前 3 后，前排为护卫巨蟹和哨兵，后排为远程哨兵、毒囊猎犬及一名携带肩眼、修复腺或钟芯的哨兵。随机化阵营、部件、后排顺序、特性和计时。每队两个紫环嫁接体，至多一名修复核心、一只再生怪。巨蟹甲壳完好时后排普通射击减伤 30%，破拆绕过掩护。
- 每席独立计时，招牌蓄力 1.6–2.2 秒，最多两席并发，起手间隔至少 0.8 秒。释放前拆除会打断。已发射弹体继续飞行，受损怪保留轻攻。再生按预览时长加速，仅恢复部分甲壳。
- 画布 1600 × 900。为减少遮挡将两排上下错开，前排按约 0.33 倍、后排约 0.29 倍绘制。按种子 1357 席位，抽取六阵营、武器及多种释放阶段，测得读条下边到首个 alpha ≥ 128 像素最小间距 29 px。飞出器官、弹道及跨席特效不受该测量保证。
- 在此目录运行 `node squad-tests.cjs`。种子 1–1000 检查可复现性、编队名额、蓄力并发和起手间隔，另测掩护、提前打断、发射后破拆和无操作战败。自动策略 1000 局均胜，当前数值为观察动作而设。1357 号演示 19.1 秒清场，打断 3 次，剩余 122 / 240 生命。
- 这是复用样板骨骼的离线交互原型。用局部面板和投射物表达技能，单席只开放一个破拆目标。尚未接入 Godot 正式战斗、六槽卡组、借招掉落、多波补位或存档。

## 特性叠件与随机试装

[随机试装](mix.html) · [六阵营示例](mix-overview.png) · [31 秒静音演示](mix-preview.mp4) · [特性透明图集](traits.png) · [独立切片](trait-parts/) · [提示词](prompt-traits.md)

每次展示一只怪，支持按编号载入、随机抽取、手动选部件、释放、破拆及拖动时间轴。编号固定对应当前版本的组合表。每阵营有巨蟹腐翼 × 4 件臂器、哨兵肩眼或三种头部器官 × 4 件臂器、猎犬三种头部器官 × 原生爪，共 23 套。6 阵营 × 23 套 × 3 个特性选项为 414 个编号，含 138 个无特性对照。巨蟹腐翼与哨兵肩眼占用高位，使用阵营肩片和接缝表达归属，关闭冲突背件。当前只支持单一特性，未模拟多怪波次分配。

视频前 9 秒依次为 005、200、248 的反震。9 至 24 秒为 279、369、096 的破拆再生。24 秒起用 096 演示阻断，28 秒起播放 368 的肩眼释放。试装页的阻断勾选会从头重播，方便比较两种结果。

- 参考 [reef_fight.gd](../../reef_fight.gd) 的三级参数，单次反震显示 10 点，模拟甲壳上限 100，肉芽再生后恢复到 35。演示将破甲和拆器官放在同一帧。1.04 秒破拆，3.93 秒完成加速再生。灼烧或腐蚀达到三层则暂停。器官仍保持拆除。此动画不写入游戏状态。
- [mix.js](mix.js) 与 [organ-core.js](organ-core.js) 共用宿主挂点，棘刺跟随甲片，肉芽在空槽支点生长。对全部 414 项检查组合唯一性、挂点兼容和五个时间采样，共 2070 帧。抽查演示视频与离线交互，未逐帧人工检查每种搭配。实机伤害、多人编队占位和读条遮挡待测。

## 背部与头部器官

[离线试装](organs.html) · [全览图](organs-overview.png) · [27.5 秒无声视频](organs-preview.mp4) · [透明图集](shared_organs.png) · [独立切片](organ-parts/) · [制作提示词](prompt-organs.md)

选择器官后可以切换待机、释放、提前破拆，拖动时间轴可定格。后三件可切换猎犬与哨兵。全览按列独立取景，不能用来直接判断战斗尺寸。原试装页可通过顶部「通用器官」进入。

| 器官 | 实际试装位置 | 释放动作 | 演示起点 |
| --- | --- | --- | --- |
| 骨膜腐翼 | 巨蟹背槽 | 双关节展翼，前扑下拍，回摆再拍 | 0 秒 |
| 肩眼神经束 | 血电哨兵肩环 | 神经束前倾，锁定后放出光束 | 4 秒 |
| 毒囊 | 猎犬与哨兵颈环 | 双管左喷，液滴下坠 | 8 秒 |
| 修复腺 | 猎犬与哨兵颈环 | 腺体舒张，青绿脉冲沿身体扩散 | 12 秒 |
| 发条调律钟芯 | 哨兵与猎犬颈环 | 蓄势震动，依次发出三圈共振 | 16 秒 |

20 秒后依次演示哨兵毒囊、哨兵修复腺、猎犬钟芯的提前破拆。正常演示从第 1.40 秒释放，破拆演示第 1.04 秒中止并露出空口。四秒内按每秒 30 帧含两端采样，8 组 × 2 模式 × 121 帧共 1936 次绘制，无脚本异常。六个裁切框四边均未检出 alpha 大于 32 的像素。

[器官脚本](organs.js) 的 rect 为图集像素，pivot 为切片内像素，sockets 的 rot 为弧度。翼片左右镜像，翼座单独绘制。哨兵颈环是试装新增的适配位，以原头盔支点和猎犬断颈件模拟，替换头盔时关闭原红眼发光。肩眼替代副颚，猎犬颈部器官替代原兽颚。当前仅验证动作外观，未接入 Godot、技能数值、命中检测、同屏净空及实际部位耐久。钟芯齿轮和腺体花瓣仍为整体绘制。

## 巨蟹近战动作修订

[24 秒同步对照](crab-motion.mp4) · [钟槌蓄势与落点](crab-motion.png) · [试装页](index.html)

点「巨蟹重击」直接播放新版钟槌。巨蟹单次预览缩至 3 秒。同步对照前七段每段 3 秒，左旧右新，依次为钟槌、锯盾、血镰、电鞭、原生钳、肉钻与骨刃，最后展示蓄力断腕。下方第一版臂器视频保留作历史对照。

近战动作以出手前后约 0.5 秒的后撤和压身、分组跨步、0.72 秒前冲及回稳组成。蟹身相对待机的前冲量为钟槌 152 px，其余近战 198 px，按 1600 × 900 局部画布计。固定断腕演示仍在 0.38 秒取消攻击。近战七种攻击与六种断腕各按 30 fps 采样 91 帧，无绘制异常。这里只验证预览，实机前需核对前扑位移、部位点击和相邻敌人遮挡。

## 通用臂器 · 巨蟹与血电哨兵

[八组试装](arms-overview.png) · [四件透明图集](shared_arms.png) · [30.4 秒静音演示](arms-preview.mp4) · [制作提示词](prompt-arms.md)

当前默认进入臂器页，点击武器列中的怪物可切换攻击、断腕或拖动进度。切换巨蟹与哨兵时保留新武器，切换猎犬会恢复原生动作。全览和战斗尺寸保留前两批阵营对照。

[arms.js](arms.js) 记录四个矩形区域（图集像素）、腕部支点（切片内像素）、尺寸和角度（弧度）。重锯盾向前压击，液压钟槌下砸时亮起冲击环，弯月血镰横扫后回钩，电须鞭沿鞭身分段摆动。锯盾与钟槌为整体切片，锯齿和液压杆还没有独立骨骼。巨蟹与哨兵的预览脚本增加可选 customArm 开关，换装时隐藏原武器特效，哨兵跳过后续追咬。未改 Godot。

视频每 7.6 秒一组，依次为锯盾、钟槌、血镰、电鞭。每组先看两种底盘攻击，再看一次提前断腕。以动作开始为零点，巨蟹 0.38 秒断腕、0.72 秒出击，哨兵 0.55 秒断腕、0.95 秒出击，另有 0.70 秒起始待机。断腕演示取消出手特效，腕部围边随武器飞出。两种底盘、四件武器、两种动作各取六帧做绘制测试，并抽查视频。仅验证造型与动作，未实现命中、数值、音效及实机编队。

## 第二批 · 母群、渎神、深海

[第二批全彩](overview-b.png) · [纯剪影](silhouettes-b.png) · [透明图集](atlas-b.png) · [24 秒静音演示](preview-b.mp4) · [生成提示词](prompt-b.md)

全览与战斗尺寸可切换两批，动态试装可直接切换原生及全部六阵营。两批合计 18 个透明组件，3 套底盘共 21 种外观（含原生）。

- 母群的钩状几丁质背脊与琥珀卵囊分层，卵囊随呼吸轻微收缩。猎犬背脊前移，给尾刃留空间。
- 渎神的骨刺和肩甲裂纹随蓄力增亮。待机时黑甲与原生甲壳明度接近，辨识主要依赖高耸的分叉轮廓。
- 深海膜鳍绕根部轻摆，肩部电极局部闪亮。膜鳍和电极只表现外观，沿用原有攻击和破拆逻辑。

第二批图集的三列依次为母群、渎神、深海，行顺序同第一批。各阵营的 mounts 依次记录巨蟹、哨兵、猎犬的背件锚点。与下文相同的 0.50× 待机静帧测量结果如下，单位 px。

| 底盘 | 母群 | 渎神 | 深海 |
| --- | ---: | ---: | ---: |
| 巨蟹 | 53 | 30 | 46 |
| 血电哨兵 | 50 | 50 | 50 |
| 沸血猎犬 | 61 | 61 | 61 |

视频依次展示母群巨蟹、深海哨兵、渎神猎犬攻击，14 秒起展示深海巨蟹、渎神哨兵断腕和母群猎犬拆颚。未接入 Godot，五怪同屏与全动作读条净空待测。

## 第一批评审结论

建议按 [13 号方案](../13-通用怪物部件库与阵营变异叠层制作方案.md) 的路线 A 继续打样。先确认三种背脊在战斗里能否被稳定识别，再扩到六阵营。全览图中每行的姿势和武器固定，便于单独判断阵营外观的贡献。每行各自取景，跨行大小请看试装页的 0.50× 模式。

- **保留圣庭哨兵。** 圣环放在头盔后方，与红眼形成同一个视觉中心。放在右肩后时，下半环会被蜷缩副颚挡住。副颚展开后仍需看清三道喉缝，圣环应始终压在头盔与副颚后面。
- **保留腐生巨蟹。** 菌盖的横向分叉、青色菌褶与蓝黑背甲有明显反差。背甲需要给菌根留出位置。若换成蜂巢或孢子肺，应单独设置偏置或关闭这组背脊，以免挡住炮口。
- **修会猎犬待评估。** 修会的排气管也可以顺着脊背后倾，降低三只怪都背同一台机器的感觉。
- **圣庭猎犬已微调。** [待机、蓄力和回撤的同帧对照](halo-review.png) 中，旧版尾尖在蓄力时穿入环内。保留完整圣环，沿躯干向前移 35 个局部坐标单位，倾角从 0.22 调到 0.15 弧度。只在圣环显示时让尾根略向外展，减少两段尾骨向背部的内卷。关掉背脊或切换阵营即恢复原动作。
- **尾刃间距复测。** 0.50× 下按 60 fps 分别采样待机、攻击、拆颚的 0–6.50 秒，含首尾帧。将两段尾骨和圣环本体按实际姿态分层绘制，以 alpha ≥ 32/255 的像素中心计算最近距离。旧版各有 21、148、75 帧重叠，调整后三段各 391 帧均无重叠，最小间距分别约 23、11、11 px。可在动态试装选择猎犬、圣庭、攻击，拖到 2.23 秒，切换纯剪影检查环内净空。
- **暂缓新增武器。** 试挂哨兵骨刃后，巨蟹的腕座能对上，但仍沿用肉钻前刺的动作。正式复用还需要单独定挥砍轨迹、刃尖判定与预告。

建议给文档补三条可执行的规则。

1. 将资产逻辑名与实际文件名分开。巨蟹的 `spore`、`back_stump`、`arm_stump` 在 [现有脚本](../crab-rig-v1/rig.js) 分别叫 `lung`、`socket`、`stump`。哨兵也有自己的 `arm_stump`，断口应随宿主选择。
2. 10 号兼容表尚未列出 13 号的肩环与骨刃。把“宿主 × 挂点 × 器官 × 姿态”的允许组合与禁遮区域列成表。几何上能接合也要单独验动作和预告。特别要标出哨兵肩颚展开区、猎犬喉缝、巨蟹背器发射区。
3. 每个挂点记录父骨、前后层、角度和缩放补偿，并注明破拆时跟随哪一侧。背脊和肩甲留在宿主，腕口围边随武器脱落。将 60/20/15/5 视为制作优先级假设。验收时先隐藏颜色、打乱顺序，记录三秒内认对阵营和底盘的结果，再恢复材质复测。

## 怎么看

整套目录保留在项目 `docs` 下面，双击 [index.html](index.html)。直接引用旁边的 [巨蟹](../crab-rig-v1/)、[哨兵](../sentinel-rig-v1/) 和 [猎犬](../hound-rig-v1/) 脚本与 art 目录，单独复制 shared-kit-v1 无法播放。没有改动原样板、设计稿或 Godot 工程。

- 全览中点击任意组合，进入动态试装。切换背脊、肩甲、遮缝和纯剪影。攻击或破拆播放完可重播，拖时间轴会暂停。
- 巨蟹切换肉钻或哨兵骨刃后可断腕，原生钳保留双指开合。断腕和拆颚为定时演示，按动作起点计算，巨蟹 0.38 秒，哨兵 0.55 秒，猎犬 1.85 秒。动画前有 0.70 秒待机。
- 视频为 1600 × 900、30 fps、无声。0 秒腐生巨蟹试挂骨刃，3 秒圣庭哨兵追咬，8.5 秒修会猎犬扑袭，14 秒起依次展示巨蟹断腕、哨兵断腕和猎犬拆颚。

## 图集和挂点

内置图像生成工具生成一张 1254 × 1254 透明 PNG。列顺序为修会、腐生、圣庭。三行依次对应背件、肩件、围边。切片边界不等距，直接使用 [kit.js](kit.js) 的 `factions` 区域表，从左上角以像素计 x、y、宽、高。九个裁切框四边均未检出 alpha 大于 32 的像素。

| 底盘 | 背部父件 | 前景父件 | 特殊处理 |
| --- | --- | --- | --- |
| 巨蟹 | shell | shell 近侧甲缘 | 肉钻或骨刃及围边绑定腕部 |
| 哨兵 | torso | main_arm | 圣环在躯干之后，腕口围边随骨刃 |
| 猎犬 | torso | 近侧 fore_upper | 背件继承躯干拉伸，肩甲随前肢举落 |

`hosts` 中的锚点相对父件支点，以局部像素计 x、y、宽、高和弧度。背件支点在切片宽度 50%、高度 85.5%，肩件为 50%、48%。围边相对背件二次定位。显示时沿用原骨骼的变换矩阵，无需改写 IK。试件的齿轮与肩甲、眼睛与瓷甲仍画在同一层，未拆成可单独转动或追踪的部件。

## 验证范围

Chrome 本地文件模式下检查过全览选取、跨宿主切换、攻击、断腕、拆颚、暂停、拖动、重播及剪影开关。抽看了攻击和破拆关键帧。以下是 1600 × 900 画布中四格 0.50× 待机静帧的净空，单位 px。原生武器，计时 0.5 秒，隐藏蒸汽和孢子粒子。从模拟读条下缘至最上方 alpha ≥ 32/255 像素行，按整格宽度计算。

| 底盘 | 原生 | 修会 | 腐生 | 圣庭 |
| --- | ---: | ---: | ---: | ---: |
| 巨蟹 | 110 | 43 | 43 | 30 |
| 血电哨兵 | 74 | 38 | 37 | 33 |
| 沸血猎犬 | 61 | 61 | 61 | 68 |

猎犬此帧的读条净空与尾刃到圣环的间距分开测量。打开粒子时，蒸汽和孢子可能进入预留区，正式接入时应在读条附近衰减。五怪同屏占位、整段动作与粒子的净空、点击区域、伤害结算和玩家辨识率仍待验证。第一批未制作其余三阵营、特性叠件和新增器官。

## 图集生成记录

风格参考为 [发条蜂巢](../crab-rig-v1/parts/hive.png)、[蜷缩护肩](../sentinel-rig-v1/parts/pauldron_closed.png)、[猎犬躯干](../hound-rig-v1/parts/torso.png)。使用内置 image_gen，透明背景。最终提示词如下。

```text
Use case: stylized-concept. Produce a SQUARE transparent PNG sprite atlas containing EXACTLY NINE separate gear sprites for a dark fantasy biomechanical creature, in a precise 3 columns x 3 rows grid. Use the supplied three images only as STYLE references for materials, perspective, brushwork and contrast. No existing objects repeated. NO creature, NO background, no grid lines, no text, no ground, no shadows cast on background. Each of the 9 items completely isolated, NEVER touching, keep generous transparent gaps at every third of the canvas horizontally and vertically. Center each item in its own equal square cell. Make each as large as fits with 8% padding on every side.
Columns are faction kits: left aged brass, center luminous fungal, right sacred ivory. ROW ONE are tall, dramatic, large silhouette dorsal crests, all seated on a narrow shallow elliptical socket base with a short meat root at bottom center. Top LEFT: two tall staggered, angled-back riveted brass smokestacks with wide flared sooty open tops, glowing orange slits, coils and a single round ivory steam pressure gauge near base, sinew cables. Top CENTER: wild tiered cluster of three tall, eccentric flaring umbrella mushroom caps, rich violet tops with speckled cyan dots, brilliant turquoise luminous gills clearly visible from below and twisted violet fleshy stems, root knot. Top RIGHT: an imposing near-circular broken gold halo in slight perspective with a big transparent EMPTY CENTER, asymmetric outward long sunburst spear spikes and ivory porcelain shards with thin kintsugi, radiant sharp silhouette, tiny mount at bottom. 
ROW TWO are compact shoulder armor pieces shown from left-facing 3/4 side. Middle LEFT: round exposed toothed brass cog ratchet gearbox with dark hub, wet red tendons clasping underneath. Middle CENTER: a bulbous dark purple alien tumor pauldron with three flared breathing holes glowing cyan inside and a few thin curling hanging mycelium tendrils. Middle RIGHT: elegant pointed layered ivory white cracked porcelain knight pauldron with gold kintsugi and one embedded luminous cold gold vertical cat eye.
ROW THREE are short WIDE crescent strips, front bottom lip of a socket cuff, like shallow smiling U shapes, thin and tapered at the ends. Bottom LEFT: curved arc strip of riveted antique brass edged in dark steel with a few red tendons. Bottom CENTER: curved arc strip of twisted purple fungal roots and bioluminescent cyan nodes, dangling filaments. Bottom RIGHT: curved arc strip of overlapping white porcelain shards with gold filigree in cracks.
Polished richly detailed realistic painterly 2D RPG inventory art, dimensional wet enamel highlights, strong clean dark contours, cool cyan upper-left key and subtle warm orange reflected light underneath. Bold readable shapes, deep shadow values, no diffuse exterior glow, genuine transparent alpha.
```

