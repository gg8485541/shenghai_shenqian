# 圣骸深潜 · 巨蟹动态装配样板 01

解压到同一目录，打开 [index.html](index.html)。页面直接读取本地文件，无需安装工具。也可观看 [20 秒无声演示](preview.mp4)，或检查 [蜂巢拼装帧](assembly.png)。

## 评审

1. 按 1–4 换装，A 触发动作，D 拆除或装回，空格暂停。开启慢放和关节点，逐帧检查背部接口、近钳铰链及腿部触地。
2. 选发条蜂巢，在齐射中破拆。检查已发射的弹体和后续停火。切换肉钻并破拆，暴露腕部断口。孢子肺与原生背甲使用背部断口。
3. 透明底模式隐藏场景和地面接触效果。展开切片栏可逐件打开 PNG。关节点仅用于定位，实际游戏的可选中范围与伤害尚未接入。
4. 轮播演示中的时间点依次为原生夹击 0 秒、六连齐射 3.6 秒、肉钻突刺 9.7 秒和孢子喷吐 14.4 秒。录制分辨率为 1440 × 810，每秒 40 帧。页面画布为 1600 × 900。

## 结构与取舍

- `art/` 保存五张透明图集与空场景，`parts/` 为依照图集区域导出的 13 张独立 PNG，其中 12 张用于动态装配，另有一张整臂备选。保持原图集时，渲染器用同一组区域直接提取纹理。
- `rig.js` 的 regions 记录区域与原图支点。步足共用上节与下节，左右镜像，按八组髋、膝、足坐标分别求解双节关节，支撑时锁定脚点，循环中错开抬足。待机以原地移重为主，暂未制作位移步态。
- 近钳的固定指和活动指围绕同一个黄铜轴旋转。远钳作为一件运动。蜂巢与孢子肺各自连着底圈，破拆时替换为损坏底圈。孔口与喷射位置按图集手工标定。肉钻用蓄势、直刺和刃光表现，未制作绕长轴连续旋转的多角度帧。
- 此版本为独立二维分件演示。未写入主工程资源、碰撞、数值或存档，也没有替换现有敌怪。正式接入前需在实际五怪同屏比例下检查遮挡和攻击前摇。
- 近战部件在大幅伸缩时仍可能露出少量黄铜连接边。正式量产前建议确认是否需要给前后排步足绘制不同透视的版本。

## 原画生成记录

内置 imagegen 以 docs/art-crab-v2 的原画为参考，额外使用同批的 limbs.png 作为近钳参考。渲染器负责拆出图集区域、拼装、关节运动与程序特效。

### body.png

参考顺序为 02-parts.png、01-native.png。透明图集。

```text
Make a genuine transparent PNG sprite atlas of separated, fully painted components for a high-end 2D game. Exact wet iridescent midnight blue and burgundy chitin, glossy carmine tendons, aged riveted brass, turquoise rim light from above left, fiery warm bounce. Preserve rich contrast, silky high definition painterly material depth. Every component must be whole, perfectly isolated on transparent alpha, sharp and fully opaque inside, with plenty of empty alpha gap between different parts. No checkerboard, cast shadows, floor, water, aura, specks, diagrams, guide lines, annotations or text. No other objects. Portrait 2:3 single column with TWO sprites. Image 1 is the exploded crab to extract from, image 2 is only for color and material. TOP: extract the exact central limbless head-torso chassis ALONE from the first image. Have it fill 94% canvas WIDTH, look toward screen LEFT at this precise three quarter angle. Preserve detailed scowling eyes, serrated brow and mandibles. Low wide silhouette. Keep the oval brass-rimmed flat CLOSED dark red membrane dorsal mount visible on top and the lateral sockets. No legs, no arms, no claws, no top shell. BOTTOM: below with clear generous vertical separation, the single removable ridged dark navy blue armored dorsal cover matching the uppermost part in ref 1. Show it as the smooth low wide domed overlapping shield with complete curved riveted golden lip at bottom. It will be laid OVER the upper socket. No face on this second part. Only these TWO completely separated pieces. No other parts. Leave ample alpha gap.
```

### limbs.png

参考顺序为 02-parts.png、01-native.png。透明图集。

```text
Make a genuine transparent PNG sprite atlas of separated, fully painted components for a high-end 2D game. Exact wet iridescent midnight blue and burgundy chitin, glossy carmine tendons, aged riveted brass, turquoise rim light from above left, fiery warm bounce. Preserve rich contrast, silky high definition painterly material depth. Every component must be whole, perfectly isolated on transparent alpha, sharp and fully opaque inside, with plenty of empty alpha gap between different parts. No checkerboard, cast shadows, floor, water, aura, specks, diagrams, guide lines, annotations or text. No other objects. Image 1 is the exploded reference, image 2 the assembled creature primarily for leg joint anatomy and colors. Square canvas, create exactly FOUR separate artillery crab limb sprites, in a clean 2 by 2 equal grid with fully clear transparent gutters. NO torso, face or shell.
TOP LEFT : the single raised far-left COMPLETE arm and its open claw exactly from the left of ref 1, downward curved ivory serrated pincer at left, short blue forearm ending in a cylindrical brass shoulder connector on RIGHT. 
TOP RIGHT : the entire big near open pincer arm from the RIGHT of ref 1, including entire forearm. Brass socket at left, bent elbow arching to right, ivory open toothed fingertips curving towards LOWER LEFT. 
BOTTOM LEFT : isolate precisely one PICKAXE-SHAPED WALKING LEG segment from the lower right of ref 1, angular tapered blue-black armor greave with a single long ivory pointed spike foot facing down and a bit RIGHT, and round bronze knee hinge toward upper LEFT end. 
BOTTOM RIGHT: the corresponding short, thick single UPPER THIGH LINK only, shaped like a chunky horizontal armored cylinder of red sinew armored by blue shell with brass hinge bands at both ends, rounded at each end, running roughly horizontally from left to right. No foot or pincer on this piece. It will bridge the crab belly and the knee hinge.
Only one component per quadrant, each fills most of its quadrant without touching the center line or any edge. All 4 separate, fully inside frame. No repeats.
```

### pinch.png

参考顺序为 01-native.png、limbs.png。透明图集。

```text
Make a genuine transparent PNG sprite atlas of separated, fully painted components for a high-end 2D game. Exact wet iridescent midnight blue and burgundy chitin, glossy carmine tendons, aged riveted brass, turquoise rim light from above left, fiery warm bounce. Preserve rich contrast, silky high definition painterly material depth. Every component must be whole, perfectly isolated on transparent alpha, sharp and fully opaque inside, with plenty of empty alpha gap between different parts. No checkerboard, cast shadows, floor, water, aura, specks, diagrams, guide lines, annotations or text. No other objects. Please create a new rigged close-up pincer parts sheet, use only the BIG FORESHORTENED lower right foreground open crab pincer in image 1 and upper right claw of image 2 as references. Keep exact orientation: fingers pointing diagonally DOWN LEFT, hinge at upper RIGHT, blue shell, ivory serrated jaw tips. Two detached pieces only, vertically separated on transparent background in a portrait 2:3 atlas. 
TOP half of canvas: the huge entire UPPER HALF of the foreground pincer from the brass cuff at upper right down to a single fixed forward curving long sickle upper finger with serrated ivory underside at lower left. Show the armored wide palm on the top right end with an exposed round brass thumb hinge pin on the outside. Remove the entire movable lower finger from the top half: a single sickle-shaped claw. 
BOTTOM half of canvas: the separate curved movable LOWER FINGER of that exact pincer only. It is a long tusk curved like a smile, arc across the page, thicker at upper RIGHT with a matching round brass pivot and dark blue shell root and a pointed ivory tip at lower LEFT. Its teeth face UPWARD on the concave edge for grabbing against the top finger. 
Two completely separate sprites with a completely clear horizontal alpha gap in between. Like two parted jaws. Both tips point left. Each fills 90 percent width. No other parts, no duplicate full pincer, no environmental effects.
```

### back.png

参考顺序为 03-hive.png、05-spore.png。透明图集。

```text
Make a genuine transparent PNG sprite atlas of separated, fully painted components for a high-end 2D game. Exact wet iridescent midnight blue and burgundy chitin, glossy carmine tendons, aged riveted brass, turquoise rim light from above left, fiery warm bounce. Preserve rich contrast, silky high definition painterly material depth. Every component must be whole, perfectly isolated on transparent alpha, sharp and fully opaque inside, with plenty of empty alpha gap between different parts. No checkerboard, cast shadows, floor, water, aura, specks, diagrams, guide lines, annotations or text. No other objects. Portrait 2:3, TWO separate sprites stacked vertically, each fully inside its own half with wide transparent margins. Preserve EXACTLY the designs, 3/4 perspective facing screen LEFT, and lighting of these images. No crab or limbs, no scene.
TOP HALF: extract the entire top-mounted brass HIVE LAUNCHER from image 1 alone with its dark red tendon roots, amber bladders on right, gauge, hose, and complete horizontal thin elliptical brass mounting rim along the bottom; exactly six hexagonal ports in 3 across by 2 rows, angled up left with dim amber seeds. 
BOTTOM HALF: extract JUST the double spore lung of image 2 as one unit, two translucent jade sacs with gold inner pollen and purple plum gill folds, intact matching thin low elliptical brass bottom rim identical to that of upper unit. No airborne particles beyond sacs. Each object occupies about 90% of the width. No overlap. Both entire wide shallow base ellipses must be visible.
```

### drill.png

参考顺序为 04-drill-bone.png、07-break.png。透明图集。

```text
Make a genuine transparent PNG sprite atlas of separated, fully painted components for a high-end 2D game. Exact wet iridescent midnight blue and burgundy chitin, glossy carmine tendons, aged riveted brass, turquoise rim light from above left, fiery warm bounce. Preserve rich contrast, silky high definition painterly material depth. Every component must be whole, perfectly isolated on transparent alpha, sharp and fully opaque inside, with plenty of empty alpha gap between different parts. No checkerboard, cast shadows, floor, water, aura, specks, diagrams, guide lines, annotations or text. No other objects. Portrait 2:3 composition, only THREE distinct parts vertically stacked. TOP HALF: a single full large aggressive bone spiral gun-drill forearm exactly from image 1 with its sharp hooked ivory blades and glowing red muscle core. It points down and LEFT, sharp tip on LOWER LEFT, round brass attachment and short blue armored elbow stump at UPPER RIGHT. Keep tip inside frame. 
MIDDLE THIRD: the empty damaged dorsal socket from the right panel of image 2 as a full shallow oval brass bound DARK organ socket seen from slightly above, short broken tendons poking up, bent metal stubs. No device, ONLY this oval ring with dark hollow inner tissue, no carapace or surrounding crab. Wide and shallow like reference.
BOTTOM: a separate circular arm stump socket facing slightly left and forward towards camera with torn red tendon stubs and an aged riveted brass rim, a round damaged socket for a severed drill arm. All 3 separated by clear alpha gutters. No sparks, no floating debris. Do NOT include any other part of crab. No backgrounds.
```

### hall.png

参考顺序为 01-native.png。场景底图。

```text
Produce an EMPTY BACKGROUND PLATE for the exact same 2D video game battle arena as the reference. Wide cinematic 16:9 landscape. Completely erase the crab, its shadows and any traces of it, no monsters or objects or silhouettes anywhere in the foreground. Paint the missing background: a calm empty stage of shallow water with a few fine subtle turquoise circular ripples covering dark worn flagstones across the bottom 32 percent. The horizon line with distant stone sea-green aqueduct pillars at 68 percent height. Muted dark petrol teal atmosphere in the center, cool defocused misty rows of ruined stone arches receding into the distance, delicate hanging chains and trailing roots at upper corners only, gorgeous volumetric shaft of cyan daylight from upper left, two or three very distant dots of dim amber lanterns in side arches reflected on the water. Cinematic, silky smooth high-end hand-painted RPG quality, slight depth of field edging into bokeh, subtle tonal gradients. Muted contrast for compositing. Sympathetic lighting of reference. No orange in the center, leave center dark and open for a character. No floor ledge in foreground, no architecture obscuring the floor. NO giant crab, animals, no subject, no text, no frame, no UI. Just empty background.
```
