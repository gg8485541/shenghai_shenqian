# 骨钟工坊拆件图集

内置 image_gen 工具以 [原图](../art/bell/enemies.png) 为输入，生成 [1536 × 1024 透明图集](../art/bell/split.png)。在 [enemy_draw.gd](../enemy_draw.gd) 的 BELL_RIGS 中登记区域、中心、转轴和缩放。前后翼复用同一张翼片，远翼镜像并压暗。

## 生成提示词

Edit target is the attached 2x2 game enemy atlas. Redraw it as a production transparent modular sprite atlas for the same four enemies, exactly 8 isolated cutouts. Landscape 3:2 canvas. Keep original painted ink outlines, colors, polished aged brass, dark carmine muscle cables, ivory bones, silver, original poses, facing LEFT. No white fill between limbs, all negative space transparent. No labels, no lines, no shadows. Two rows of four separate objects, one centered in each equal cell, clear transparent gutters, no objects touch, no clipping. In each pair the small removable object goes LEFT and the corresponding unequipped character goes RIGHT. Draw the detachable parts LARGE, we scale them later.
TOP ROW from left to right:
1. ONLY the oval brass cog shield with anatomical red heart in center as reference, no arm.
2. FULL BODY skeletal armored guard from reference with shield REMOVED. Show the previously hidden bent forearm and empty clenched fist forward on viewer left. Two full legs. No weapon or shield anywhere on body.
3. ONLY the cylindrical horizontal hydraulic piston hammer from reference, big metal cylinder cap pointing left, connector on right. No arm.
4. FULL BODY brass golem from reference, with hammer REMOVED, its bent front arm ends in an empty round mechanical wrist connector facing left. Two full legs. NO weapon.
BOTTOM ROW from left to right:
1. Detached SINGLE giant spread bone feather wing matching the right wing of reference bird, humerus root lower left extending up to the right. One wing only.
2. Original skeletal vulture, full left-facing skull, ribcage with exposed round shoulder joint, feet and feather tail, COMPLETELY WINGLESS, no wings at all.
3. Detached ROUND clockwork core, red anatomical heart in center inside a heavy brass cog ring, no fork or wires.
4. Original floating brass tuning fork machine, prongs facing left, dangling cables, but remove the central heart and inner gears, leaving a circular DARK HOLLOW empty metal recess in the brass shell. No heart inside this object.
Use clean alpha channel. Every object fully visible, precisely separated, eight objects total.
