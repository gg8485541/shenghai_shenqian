# 炼血熔炉美术接入记录

## 实机核对

[路线图](../build/furnace-map.png) · [血泵圣坛](../build/furnace-G.png) · [泵房圣母](../build/furnace-H.png) · [拆件对照](../build/furnace-split.png)

| 部位 | 破拆后 | 再生时 |
| --- | --- | --- |
| 沸血泵臂 | [泵臂移除，远肩留下断管](../build/furnace-empty-4.png) | [再生芽沿断管生长](../build/furnace-break-4.png) |
| 焚炉心囊 | [心囊飞离，露出空胸座](../build/furnace-empty-5.png) | [胸腔长出再生芽](../build/furnace-break-5.png) |

- 战斗与地图共用[熔炉背景](../art/furnace/foundry.png)。四道入池口在地池脉动前 1.2 秒逐渐增亮。地图普通节点从已冻结的遭遇选取代表怪，G 优先显示血泵司祭，H 显示圣母。
- [透明图集](../art/furnace/pumps.png)上排依次为司祭空底座、心泵腺体、焚炉心囊，下排为空胸座、断管、再生芽。各部件按图集坐标取图。血泵司祭使用独立底盘 `ch_pump_priest`，拆腺后停止搏动，嫁接时显示替换器官。
- 圣母保留原躯干、双臂、抓爪和融合颚。旧躯干里的红芯仍在源图中，运行时以暗底和空胸座覆盖，再独立绘制心囊。点击、选中弧、飞肢起点和再生芽跟随当前动作。两处均沿用已有破拆互锁规则。

在项目根目录运行以下命令。预览使用种子 42，G、H 开场截图各推进 90 个战斗刻。破拆图分别重新进入 H，将甲壳设为 1 后走实际受击流程，再把再生计时推至末刻。拆件对照的嫁接和蓄力姿势由预览脚本指定。

```powershell
godot_console --audio-driver Dummy --script furnace_preview.gd
godot_console --headless --script furnace_art_tests.gd
godot_console --headless --script pack.gd
```

Godot 4.4.1 源码运行和项目目录外独立 PCK 加载各通过 61 项检查，涵盖图集边界、地图只读、拆腺、移动挂点、飞肢、互锁及再生。截图与自动检查未覆盖所有加压、融合与嫁接组合。

## 生成记录

使用内置 ImageGen 分两次从文字生成原画。背景为不透明 PNG，图集启用透明背景。两张原图直接保存到上方链接的路径。下列为生成时使用的提示词。

### 熔炉背景

```text
Original game environment art, a single wide 16:9 full-bleed backdrop for a gothic dark fantasy side-scrolling 2D RPG battle. "The Sanguine Foundry", a colossal cavernous iron cathedral smelting liquid crimson. Exact side view, flat theatrical stage with distant depth. In the BACKGROUND central third, a massive egg-shaped industrial blast furnace suspended by chains and branching hammered brass artery pipes like a mechanical anatomical heart. Its ribbed black iron fire grate radiates concentrated fierce yellow-orange heat below an ornate rose window pressure valve. Four bright narrow lava-like crimson streams empty into a dark red steaming reservoir BEHIND the stage. Vast receding rows of smokestacks, hanging chains and tall cylindrical pressure tanks in smoky deep maroon-black shadows either side. Gothic pointed arch supports and large bundles of braided red biological tubes fastened by bronze bands along extreme left and right frame. Thin fiery highlights in silhouette. Quiet darker low contrast negative space behind gameplay on both sides, strong central landmark. CRITICAL: continuous perfectly flat horizontal walkable metal platform runs straight across from left edge to right edge at 79% from the top, solid dark flat top with subtle worn bronze seams and warm red reflections, front fascia of bolted iron slabs and little orange slit vents below. Bottom 15% shows vertical underside of platform with pipes. Horizon level, no vanishing-point walkway, no steps. Highly detailed hand painted illustration, sharp inked edges, painterly atmospheric perspective, oil glazes, aged metal, ember-red and cool blue-black shadows, powerful lighting. No gears or clocks. No characters, no people, no monsters, no faces, no text, no UI, no logos, no framing or lettering.
```

### 司祭与圣母器官

```text
A TRANSPARENT production sprite atlas for an original gothic biomechanical fantasy action RPG. EXACTLY SIX distinct painted cutouts on a clean transparent background in an evenly spaced THREE COLUMN x TWO ROW landscape 3:2 grid with empty transparent gutters. Equal square cells. Use large centered objects with 8 percent padding in each cell. Every piece fully visible and isolated, no overlap. Masterful hand-painted polished inked concept art in the style of a 2D dark fantasy sidescroller. Aged copper, ornate thin gilded gothic filigree, dark steel, wine-red living muscle hoses, hot glowing crimson and amber internal highlights, cool rim light. Crisp black contours. No cast shadows, no colored background, no glow outside silhouettes, no letters or borders.
Top row left cell: FULL BODY of a small, hunched floating blood pump priest monster facing LEFT. A pale pointed ivory plague mask with one narrow fiery slit, crouched mechanical insect-like arms of copper pistons, dark crimson muscle tubes, arched back supporting three slim upright brass exhaust pipes. Exposed empty circular dark metal socket in center of chest. No heart. Lower body a tangled dangling skirt of looping blood-filled hoses and little needle tips, no feet. A broad readable compact silhouette. 
Top row center cell: ONLY the detached pump gland for this priest. A round fleshy ruby red beating blood bladder squeezed by two brass piston clamps, short curled arterial tubes and a tiny pressure gauge at the top. No creature.
Top row right cell: ONLY the boss's ornate FURNACE HEART: a round incandescent orange-red jewel-like anatomical heart sac, enveloped by an intricate thin pointed arch gold reliquary cage, a blazing yellow core with crimson veins. Vertical and compact, in slight left-facing three-quarter view. No hoses, no torso.
Bottom row left cell: ONLY an EMPTY matching chest socket for this boss heart: a circular dark hollow black cavity with jagged broken brass gothic filigree rim, tiny torn crimson wires inside. View from front. NO glowing center, no heart.
Bottom row center cell: ONLY a BROKEN hydraulic arm connector pointing left. Ruptured thick copper pipe with ragged edges in a bolted flange, snapped tubing, several short frayed red sinews dangling down, dark hollow opening facing left, connector end on right.
Bottom row right cell: ONLY one regenerating furnace bud, half-open pointed red chitin petals enclosing a small glowing golden seed sprouting upwards out of a dark knotted metal root with a copper collar, little crimson tendrils. 
Precisely six objects. Maintain transparency between pipes and appendages. No repeated subjects.
```
