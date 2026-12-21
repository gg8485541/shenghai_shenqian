# C1.5 美术素材

本批素材使用内置 imagegen 生成。下列 PNG 由 Godot 在运行时加载。角色配装、玻璃反光、气泡、光效、文字和操作区由游戏实时绘制。

| 文件 | 用途 |
| --- | --- |
| [conservatory.png](../art/lab/conservatory.png) | 长廊的视差背景和展馆暗色背景 |
| [vessel.png](../art/lab/vessel.png) | 展馆、长廊和活体培养区共用的单个空舱 |
| [stations.png](../art/lab/stations.png) | 左侧手术台，右侧升降井潜钟 |
| [grafts.png](../art/lab/grafts.png) | 从左上到右下依次为脓球、黑铁甲壳、巨骸骨甲和节肢 |

使用 Godot 4.4.1 运行 `godot --script c15_preview.gd` 可导出四张 2560 × 1440 实机预览图。界面的逻辑尺寸仍为 1600 × 900。默认窗口为 1280 × 720，可在游戏设置中切换全屏。

## 生成提示词

### conservatory.png

不透明背景

Create an ultra wide panoramic 3:1 2D side-scrolling game environment painting, high resolution polished hand-painted fantasy adventure. A continuous sunlit Victorian oceanographer's botanical laboratory conservatory by a turquoise sea. Camera is perfectly side-on facing the long wall, straight-on elevation with a continuous horizontal walkable wooden deck along bottom 26% of frame. No vanishing point down a hallway. Tall luminous arched window bays with elegant dark patinated teal iron ribs, brass detailing, trellises and climbing broad green leaves, warm glowing glass lamps, overhead copper pipes. Through the windows see a hazy turquoise sky, distant blue islands, waterfalls and a hint of a dreamy port of airships far away. Dappled warm morning sunlight from upper left in diagonal atmospheric shafts, diffuse light on waxed floorboards. Low clusters of potted plants and brass scientific gadgets, amber bottles on little low wooden cabinets at wall base, leaving middle airy open and calm for gameplay. Entire foreground floor clear of objects. Exquisite illustrative animation background art with subtle ink edges and fine painterly detail, clean silky cinematic lighting, strong depth, muted jade shadow palette and warm gold, no grunge. Empty, no people, no text, no UI, no borders.

### vessel.png

透明背景

Single isolated steampunk laboratory culture tank sprite on TRANSPARENT background, portrait 1:2.5 image. Exactly one extremely tall and narrow vertical cylindrical crystal glass specimen cylinder filled with limpid deep turquoise water. Closed, perfectly symmetrical, front view orthographic game asset, entire object fits with minimal transparent padding. Width to height 1:2.5. Slim elegant matching RECESSED dome cap and pedestal base in antique polished brass, marine rivets, teal enamel accents, a tiny glowing aqua lens at center of cap, elegant Art Nouveau scallop engraving. Cylinder sides all clear glass, fine rim reflections. Glass water area MUST occupy 82 percent of height, and almost full width, no metal obstructions on sides. The inside is EMPTY dark clear petrol teal with a beautiful delicate shaft of mint light shining from above, tiny air bubbles at perimeter, glowing cyan caustics gently striking the bottom inside the cylinder. Opaque dark teal interior; transparent outside silhouette. Premium polished hand-painted fantasy 2D RPG asset, detailed subtle ink outlines, buttery highlights and intricate metal rendering, smooth gradients. No harsh white glare across the center. No contents, no specimen, no characters, no cables outside, no floor shadow, no words or numbers.

### grafts.png

透明背景

A 2x2 game sprite atlas with four individual fantasy bio-steampunk graft objects. Square transparent canvas. Each sprite centered in its quadrant, full silhouette isolated and separated by generous transparent gutters. No labels, no text, no background, no layout lines. Exquisite highly polished hand painted fantasy RPG inventory icons with fine dark illustrated ink contour and smooth gradients, tactile material and crisp silhouettes, soft warm top left light. TOP LEFT: one perfectly round translucent plump dark carmine rose biological blister with pale sinews and veins curving around it, glowing yellow chartreuse liquid nucleus, moist reflective shine. TOP RIGHT: a single crescent curved heavy blackened gunmetal beetle carapace shoulder pauldron layered with polished bronze brass riveted rims. BOTTOM LEFT: a sculpted ivory massive bone pauldron, curved bone plates growing around a round brass joint, carved organic fluted appearance. BOTTOM RIGHT: one isolated elegant amber chitin insect leg segment with two tapered spines and a little brass ball joint. All four fill their quadrants, studio-quality meticulous magical adventure game art assets, genuine alpha.

### stations.png

透明背景

2D fantasy adventure GAME sprite sheet on TRANSPARENT background, landscape 3:2 ratio, for a side scrolling steampunk undersea conservatory laboratory RPG. Exactly TWO separate isolated full objects side by side aligned at bottom, separated by clear transparent gap. LEFT HALF: a magnificent Victorian alchemist's dark carved walnut surgery worktable, intricate desk drawers with brass handles, domed green lamp on articulated arm, fine surgical tools and teal glass laboratory bottles, large central golden microscope and open illustrated anatomical folio. RIGHT HALF: A tall ornate riveted BRASS DIVING BELL elevator, dark emerald enamel, large round central thick glowing aquamarine glass porthole, brass safety rails, pipe valves, padded base, large shackle ring on top. Both props in straight-on front view, showing just a little of the top surface. No cutoff, no text or labels, no floor, no people, no surrounding scenery. Exceptional high fidelity hand painted illustrative fantasy adventure game asset, crisp fine subtle ink contours, smooth detailed painterly material rendering. Sunlight from upper left, warm gold edge light with cool teal shadows. Aspect ratio of desk including microscope 1.35 wide : 1 high, of diving bell 0.78 wide : 1 high. Real alpha transparency.
