# 造物主心室 · 半苏醒造物主、裂变天使与场景

[路线图](../build/chamber-map.png) · [黄金齿廊蓄力](../build/chamber-wind.png) · [造躯圣坛群战](../build/chamber-G.png) · [四态对照](../build/chamber-split.png)

## 本轮交付

第五层新增 `ch_fission_angel`，使用现有 `back_socket`。双翼共用一个破拆部位，取同一张翼刃切片，分别在躯干前后绘制。蓄力时两翼上扬、翼缘增亮、光环加速。破拆后双翼一同移除，背部留下破损的瓷金轴承。原生翼刃、嫁接蜂巢从对应的背座飞出。六区实际引用的非首领底盘去重共 17 套。

| 形态 | 装配 | 脱离 | 破拆后 |
| --- | --- | --- | --- |
| 炽光翼刃 | [黄金齿廊](../build/chamber-native.png) | [翼刃飞离](../build/chamber-native-flight.png) | [断翼背座](../build/chamber-native-break.png) |
| 修会蜂巢 | [造躯圣坛](../build/chamber-graft.png) | [蜂巢飞离](../build/chamber-graft-flight.png) | [背座清空](../build/chamber-graft-break.png) |

战斗与地图使用同一张放射状心室背景，战斗中金色心脏周期性发光。三阶段[管路接管](../build/chamber-hijack.png)时红色光点从心脏沿两侧血管外流，[信号倒灌](../build/chamber-surge.png)后青色光点向心脏回流。分岔和休整卡片显示当前层的房间名。

## 半苏醒造物主

[三套武装对照](../build/chamber-regalia.png) · [律心蓄力](../build/chamber-heart.png) · [拆除律心](../build/chamber-heart-break.png)

- 一阶段的[机巧炮臂](../build/chamber-mech.png)、[虫群镰臂](../build/chamber-bio.png)和[圣骸刃臂](../build/chamber-sacred.png)分别对应灼烧、流血和脆化。武装与律心可点击或按 Tab 选择。原生部位拆下后锁定战利品，替换臂耗尽时仅触发自断和换装，整场仍只登记一个原生部位。选择律心则保留空胸座。
- 生命降至 66% 进入二阶段。玩家主臂[飞向首领手掌](../build/chamber-transfer.png)，分别可见[肉钻](../build/chamber-stolen.png)、[血镰](../build/chamber-scythe.png)或[素体短钳](../build/chamber-claw.png)。使用玩家的实际装备和主臂绘制函数，保留肉钻的外观与分支装饰。参看[肉钻反击](../build/chamber-strike.png)、[血镰反击](../build/chamber-scythe-strike.png)和[拆壳归还](../build/chamber-returned.png)。
- 生命降至 33% 进入三阶段。仍被夺取的主臂自动归还。胸口两侧装甲展开，首领接管管路，倒灌后光流转向。首领的光环、胸甲翼片和掌心接口复用天使图集。
- 黄金齿轮卫、圣骸拟态体、律法执行官仍分别复用撞锤傀儡、圣骸浮体和调律虫。

## 复查方法

在项目根目录使用 Godot 4.4.1 执行下列命令。预览取常压种子 1，B、G 房分别有原生与嫁接天使。将指定甲壳调至 1 后调用实际受击流程。H 房依次验证两次自断换装，用生命阈值触发阶段切换，缩短反击计时，并分别装备肉钻、血镰和卸下主臂。预览单独推进动画时间以固定截图姿势，未逐帧检查所有阵营和配装组合。

```powershell
godot_console --audio-driver Dummy --script chamber_preview.gd
godot_console --headless --script chamber_art_tests.gd
godot_console --headless --script pack.gd
```

[专项脚本](../chamber_art_tests.gd)在源码和独立 PCK 中各通过 106 项检查，覆盖图集边界、底盘数量、地图快照、宿主名称、飞肢、点击挂点、两次换装、单件奖励锁、三种主臂的夺取与归还、反击、反噬及倒灌事件。

## 原画与生成提示词

### [首领躯干](../art/chamber/creator.png)

```text
One isolated full-body transparent game sprite, the Half-Awakened Creator, an original colossal divine automaton final boss in a gothic dark fantasy 2D side-scrolling RPG. Vertical portrait composition, from crown tip to bottom of trailing robes fully visible. A towering majestic lean humanoid sculpture floating upright with broad shoulders, facing 3/4 towards screen LEFT. A narrow elongated, impassive white porcelain funeral mask, shadowed empty eyes with tiny warm gold glints, vertical split down face. Tall, forked gold gothic mitre of ivory and burnished brass, antler-like cathedral spires. Elaborate dark ribcage encased in sculpted cracked alabaster breastplates with gold trim. At the CENTER of its CHEST is a prominent circular EMPTY, very dark hollow socket lined with a gilded ring for inserting a separate heart. No heart in it. Asymmetrical design: on the viewer's LEFT it is completely missing its entire arm, just a broad armored shoulder ending in a big round dark open brass mechanical attachment joint facing diagonally left, no protrusions from it. On the viewer's RIGHT an intact articulated slender porcelain arm bends down, ending in a graceful long golden skeletal hand held open palm UP and empty by its right hip as if ready to cradle something. Its waist tapers dramatically into a floor-length flowing fan of jagged broken ivory armor panels and midnight blue ecclesiastic vestments trimmed with gold-inlaid luminous filigree, parting to reveal fine hanging bundled crimson and black veins with golden needle tips, no legs. A few thin ribbed maroon hoses curl out from behind its back, deep dark recesses, cool blue reflected shadows. Exceptional highly polished hand-painted gothic fantasy game art, fine dark ink outlines, ornate gilded metalwork, sharp edges, powerful silhouette and rich textures at game scale. Lit from upper left. Entirely mechanical sacred relic, no skin. No weapon, no wings, NO halo behind the head, no scenery, no base, no lettering, no floor or cast shadow. Clean transparent alpha around the whole silhouette and between the arm and torso. One character only, fills canvas with small clear margin.
```

### [首领武装与律心图集](../art/chamber/regalia.png)

```text
Transparent production sprite atlas of EXACTLY FOUR separate cutouts for a dark fantasy 2D RPG. 2 columns by 2 rows on a square canvas. Four equal square cells, clear transparent gutters. Each item must be fully visible with a little transparent padding. Subject: three interchangeable complete weapon arms and one golden mechanical heart for a porcelain deity boss. High quality hand-painted gothic game illustration with crisp dark outlines, refined inked details, saturated deep shadows and gilded patina, dramatic highlights from upper left. Game screen side view, clear bold silhouettes. NO body, NO torso, no letters, no labels, no background, no cast shadows, no glow bleeding outside silhouette.
IMPORTANT: all three weapons have exactly the same orientation and attachment. Each starts at a prominent ROUND gold metal shoulder BALL joint at UPPER RIGHT inside its quadrant. Each extends diagonally down toward bottom LEFT in the same quadrant. Clear silhouettes, ONE full weapon per cell, compact and thick.
TOP LEFT cell: Mechanical arm of a battle god. A round brass shoulder joint at TOP RIGHT connects through an ornate ivory gold armored elbow with visible pistons to a massive bronze and dark steel triple-barreled mechanical pile-driver cannon with a blood-orange glowing core, gun muzzles facing down LEFT. Cracked white enamel inlays, black and gold fluted metal.
TOP RIGHT cell: Insectoid red chitin arm of the same god. Round gold joint at upper right, crimson sinews and black interlocking beetle plates studded with small clustered amber honeycomb cells; the lower arm is a huge organic curved red mantis scythe blade pointing to bottom left, with sharp serrated black edges, golden veins and several tiny spines.
BOTTOM LEFT cell: Sacred arm of the same god. Round gold joint at upper right, tapered gilded arch-shaped wrist housing a fan of THREE long white porcelain angelic sword blades sweeping diagonally down to the lower LEFT like tapered white feathers. Golden luminous cores, ivory and pale cyan, sharp golden spines. 
BOTTOM RIGHT cell: ONLY a compact round brilliant molten gold mechanical HEART. A single large glowing spherical SUN jewel held in an intricate concentric filigree astrolabe cage of dark gilded metal and four short pointed spikes at cardinal directions, glowing hot white yellow center, orange aureole INSIDE cage. Upright front view with circular silhouette, no long projections, NO wings, NO wires. Fits inside a chest opening.
All four fully isolated from each other, clean alpha. No borders or grid lines.
```

四张原画分别通过内置 ImageGen 生成，原始 PNG 保存到项目。首领躯干和两个图集均使用透明背景。场景按 16∶9 绘制。

### [天使四件图集](../art/chamber/angel.png)

```text
A production-ready transparent 2D game sprite sheet of EXACTLY FOUR SEPARATE CUTOUTS organized as a precise 2 column by 2 row grid on a square canvas. Each cutout fits in its own square quadrant with broad transparent gutters. No other objects. Original enemy design "The Fission Angel", a hovering sacred automaton for a gothic dark fantasy side-scrolling action RPG. Highly polished painterly pixel-precise dark linework, inked edges, worn white porcelain armor with fine dark cracks, cool blue-black recessed mechanisms, luminous warm gold and antique brass mountings, a few tiny vermilion cords, glowing golden amber accents, chiaroscuro. Clear bold silhouettes, consistent light from upper left, dark contour for visibility on light backgrounds.
TOP LEFT: the complete WINGLESS BODY of the floating angel, in left-facing side three-quarter view, narrow and vertical, suspended. An eerie featureless elongated ivory mask with a single hot gold eye slit, high split mitre, ornate neck, two slender articulated armored arms folded in prayer in front, a segmented wasp-like torso clad in curved white gilded ceramic plates tapering into dangling pointed white armored skirt shards, trailing a few fine red cables with sharp gold needle tips instead of feet. Empty round black-and-brass hinge visible on its upper back at right. NO wings, NO halo, absolutely nothing protruding from its back. Large enough to fill height of cell.
TOP RIGHT: ONE huge separate right WING BLADE with a prominent round riveted GOLD pivot joint AT BOTTOM LEFT of the cell. From that pivot a fan of three long tapering, gently curved white porcelain sword feathers with elaborate gold edges sweeps DIAGONALLY UP and to the RIGHT, ending in deadly sharp tapering points. Fine radiant amber cores within each blade, bright against strong dark contours. Single wing, no body. 
BOTTOM LEFT: ONLY a round broken wing socket detached joint, frontal view, a dark hollow rough crater enclosed in a cracked gold bearing, broken ivory ceramic edges and a few tiny trailing cut wires, no wing. 
BOTTOM RIGHT: ONLY one elegant, large perfectly circular thin ornate golden mechanical halo, front view, with a ring of short pointed starburst thorns and engraved golden filigree. Hollow transparent center. No head.
Maintain the exact quadrant layout, four objects fully visible with 8 percent breathing room per cell. No floor, no shadows cast on background, no glow outside silhouette, no frames, no typography, no labels, transparent background.
```

### [心室主背景](../art/chamber/ventricle.png)

```text
Original single wide full-bleed 16:9 hand-painted environment backdrop for a side-scrolling 2D gothic fantasy action RPG, no characters. The Maker's Ventricle, a quiet enormous sacred machine cathedral, submerged in midnight petrol-blue shadows. Perfectly level straight-on side view across a horizontal walkable dais. Hero landmark CENTERED at x=50% y=40%: a large hovering ivory PORCELAIN ANATOMICAL HEART like an ornate cracked Fabergé reliquary with sculpted aorta and slender warm glowing gold seams, suspended by thin gold chains inside a huge thin circular golden astrolabe with celestial engravings. Fluted pointed ribs and porcelain lancet arches radiate like a rose window behind this nested mechanical halo. Vast deep dark pitch-blue apse behind it, delicate diffuse shaft of cool light from above. Braided wine-red muscle arteries bound in antique gold and white porcelain collars arc outward from the heart into the walls and roots. Heavy vertical ivory cathedral pillars and thick arterial cables frame the far left and far right. Quiet dark low-contrast negative space on either side of the heart for foreground game combatants. Limited gold highlights, inky ultramarine shadows and charcoal oxidized metal. Delicate falling golden motes, distant atmospheric depth. CRITICAL: a PERFECTLY LEVEL continuous horizontal side-view flat walkway crosses the entire width at 79 percent down the image, polished dark lapis marble with thin gold inlays and a subtle reflection of the heart, straight horizontal gold edging, NO steps, NO path receding into the distance. Under the platform at bottom 15 percent, ornamental arched foundation and a few hanging thin cables. Sharp crisp painterly detailing, richly layered atmospheric shadows, distressed aged surfaces, dramatic sacred atmosphere. Absolutely NO people, NO creatures, NO wings, NO text, no UI, no labels, no borders, no gears or clocks.
```
