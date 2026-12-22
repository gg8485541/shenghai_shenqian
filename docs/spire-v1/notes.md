# 灵视菌塔制作记录

场景、四种敌人和盲眼司祭均使用内置 image_gen 工具生成原画。游戏直接读取本地 PNG，无需联网。

- [菌塔背景](../../art/spire/cathedral.png) 同时用于战斗和地图。地图按已冻结的编队选代表怪，优先追猎件和嫁接件。
- [敌群图集](../../art/spire/choir.png) 的上排为盲视菌卫、菌丝盾甲、深海电母、深海电触，下排为圣庭骨祭、圣骨法杖、神经菌母、灵视菌囊。四件原生器官可以拆除和替换。翼环和眼轮随白瓷躯干绘制。断口沿用共享接口。
- [司祭原图](priest-source.png) 经 `godot --headless --script docs/spire-v1/slice.gd` 提取躯干、千眼冠、孢子肺和菌芽。点击头冠或胸肺可选件，Tab 切换。冠聚光、肺膨胀排孢分别跟随对应招式。首件拆下锁定后，菌芽在原挂点生长。

## 验收

`godot --headless --script spire_art_tests.gd` 检查图集边界、挂点、飞肢、地图只读性、选件与真实破拆。45 项通过，也已在项目目录外通过独立 PCK 运行。

`godot --audio-driver Dummy --script spire_preview.gd` 生成[地图](../../build/spire-map.png)、[精英房](../../build/spire-G.png)、[首领](../../build/spire-H.png)、[拆冠](../../build/spire-break-4.png)、[拆肺](../../build/spire-break-5.png)、[四怪状态对照](../../build/spire-split.png)。破拆截图加速了菌芽计时，四怪对照使用指定姿态。未覆盖所有随机组合的真人试玩。

## 生成提示词

### 菌塔背景

Original video game environment "The Oracular Mycelium Spire". Wide 16:9 horizontal hand-painted side view 2D action RPG battle backdrop, full bleed. An immense drowned gothic cathedral grown entirely of abyssal mushrooms and vertical twisting indigo fungal columns, carved bone arches in living wood, fine hanging strings of bioluminescent cyan neural filaments with a few amber synapse beads. A luminous turquoise misty abyssal shaft recedes in the center, glimmering distant mushroom towers shrouded in haze. Purple shelf fungi with delicately glowing turquoise gills growing from left and right columns. Atmospheric layers, midnight petrol blue and muted amethyst, subdued contrast for gameplay. Intricate ink linework with rich painterly glazes like a lavish dark fantasy illustrated adventure. CRITICAL: a continuous horizontal FLAT walkable platform of ancient wet stone slabs and braided roots extends straight all the way across the screen at 84 percent from top. Bottom 16 percent shows side cutaway with trailing roots. Camera level, strictly side-on like theatrical stage. Clear playable space above floor. No perspective path, no central stairs. Keep middle left and right dark and uncluttered behind characters. Only environment, empty of characters. No figures, faces, creatures, UI, text or borders.

### 敌群图集

Create a TRANSPARENT game sprite atlas, wide landscape ratio 3:2, perfect grid of 4 columns by 2 rows of isolated objects. EIGHT separate sprites total. Every object contained within its own equal cell with transparent gutters. No labels, no frames, no text, no cast shadows, no floor, no outer glow. Each pair consists of a disarmed creature on the left, its detachable equipment on the right. All enemies face screen LEFT, full body, ready for combat in a 2D side scroller. Premium hand painted dark fantasy gothic RPG illustration with sharp black ink edges and detailed painterly highlights, deep shadows, bright readable silhouettes, consistent top left light, ivory bone, bronze, glowing cyan neural threads and violet mushrooms. 
TOP ROW from LEFT to RIGHT, four separate objects:
1. Blind fungal guard: broad stocky bipedal plated fungal knight, blindfolded skull helmet with layered purple bracket fungus armor, mossy bronze, teal gills, heavy boots, both fists empty, front fist extended to screen left. NO shield.
2. ONLY an ornate heavy round shield of layered dark purple mushroom caps, ivory ribs and glowing turquoise mycelium in a radial pattern, copper border. No arm.
3. ONLY an abyssal electro jellyfish, iridescent translucent deep cobalt blue domed bell, luminous cyan lightning neural veins, a few short curled blue frills on the bottom, leftward electric gold eye. No long tentacles attached.
4. ONLY a long bundle of electric jellyfish tentacles, thick round root at TOP, streaming downward in a sinuous s-curve to bottom left, forked spear tips, sparkling cyan filaments.
BOTTOM ROW from LEFT to RIGHT, four separate objects:
1. Sacred bone oracle floating reliquary: a tall elegant levitating pointed egg of cracked white porcelain plates with gold filigree, single large glowing amber eye, pair of short white feather wings spread out to sides, tiny dangling chains, broken gold halo. No staff or arms.
2. ONLY a tall thin vertical scepter of white bone and polished gold topped with an ornate split crescent encircling a luminous amber crystal. No hand. 
3. Neural fungus mother: a floating monster with a wide asymmetrical flared deep crimson and amethyst mushroom cap, peach luminous gills, slender twisting ivory central stalk like a spine, spreading long threadlike maroon root skirt, no legs, no sac attached.
4. ONLY a large plump heart-shaped fungal spore bladder translucent bright coral pink with orange glowing spores, wrapped in thin bronze and dark purple veins with a small stalk connector at top.
Use entire canvas evenly, each object as large as fits with generous transparent clear space on all sides. Clean alpha between appendages. No objects touching.

### 盲眼司祭

Create a transparent modular sprite sheet for an ORIGINAL 2D dark fantasy RPG boss, the Blind Hierophant of the fungal cathedral. Wide landscape 3:2 ratio, absolutely transparent background, four fully separated painted cutouts. NO typography, no labels, no grid lines, no ground, no cast shadows or diffuse outer glow. Sophisticated thick painted rendering, exceptionally crisp fine dark ink contours, highly detailed pale antique ivory, blackened brass, deep violet, luminous teal mycelium. Dramatic highlights from upper left. Strong readable silhouettes and contained shading.
LEFT HALF: one large full length monster body filling the left half from top to bottom with generous padding. Monumental ancient fungal bishop facing LEFT in 3/4 battle pose. Nonhuman small blind eyeless porcelain skull with a gold blindfold, bare skull, huge layered pauldrons of ivory ribs growing purple shelf fungi, teal-lit exposed ribcage, two long segmented bony arms, one reaching threateningly to the left with long empty splayed claws and the other arm low, heavy layered dark purple liturgical robes embroidered with antique gold gothic arches and glowing mycelial threads ending in a flared skirt of gnarled roots. No hat, no crown, no staff, no eyes, no halo on this body. Keep entire figure visible. Leave clear empty gutter between figure and items.
RIGHT HALF: three separate attachments vertically stacked, clear transparent gaps. TOP right: a single spectacular wide fan-shaped openwork gold crown of branching ivory antlers set with MANY large luminous amber eyeballs, one great central amber iris staring outward. Curved concave base to mount onto head. MIDDLE right: one large detachable spore lung cluster, plump translucent blue-violet fleshy air sacs wrapped in curved brass and bone ribs with bright turquoise spores visible inside, compact curling root connector. BOTTOM right: a single small glowing mint green and violet mushroom bud growing from a dark ruptured root socket with copper staples. Each item isolated, no overlaps. All edges sharp with transparent negative spaces between details. Exactly one body, one crown, one lung, one bud.
