# 圣骸深潜 · 蛛皇母机动态样板 01

[打开独立预览](index.html)　·　[24 秒带声音效演示](preview.mp4)　·　[拼装帧](assembly.png)

解压完整目录。用浏览器打开 index.html，无需联网。按 1–4 选择预设，5 重置为自由试招。D 拆足，F 放压，R 重播，空格暂停。点「开启声音」可听动作提示。拖动时间轴会暂停，可用「下一帧」以 0.025 秒为步长推进。时间零点是第一次抖动，之前有 0.75 秒警戒时间。

## 试演脚本

| 视频区间 | 动作及技能时刻 | 预期受到的伤害 |
| --- | --- | ---: |
| 0–6 秒 | 完整追咬，2.00 与 2.45 秒离囊，3.80 与 4.25 秒命中 | 10 |
| 6–12 秒 | 1.43 秒拆足，全部停产 | 0 |
| 12–18 秒 | 2.24 秒拆足，第一拨继续 | 5 |
| 18–24 秒 | 3.04 秒放压，一次清除两拨 | 0 |

试试按 5，拖至 2.20 秒按 F，再按空格。已离囊的第一拨被扫开，第二拨随后才离囊。再试同一时间先拆足，2.70 秒再放压。此时两拨都会被阻止。拆足与离囊同帧时拆足优先，放压与命中同帧时放压优先。自由试招中每个动作限用一次，操作时若时间轴已倒退，会丢弃当前时刻之后的预设动作。

## 装配与适用范围

- 以项目的炼血熔炉原画与三格分镜为依据。5 张透明图集、1 张场景图和 15 张独立切片。每张切片的源区域、支点及名称见 engine.js 中的 regions。
- 母机头胸与腹甲各一件。八条步足复用三段素材，每条腿独立计算关节与落点。近侧输管步足可单独破拆，另外七条只做支撑。8 个囊体分别切换饱满、裂开与干瘪，囊内使用幼虫剪影。
- 每拨 4 只幼虫，交替跑姿、弓背、扑击共 4 张。单拨伤害只结算一次。潜水员有警戒和放压两张姿势，受击有短暂反应。水花、压力波与发光提示由程序绘制。sound.js 用合成音提示双抖、离囊、落水、奔袭、咬合、断足和放压。视频另有低频环境音。
- 这个独立样板用于评审单次追咬的动作和时机。数值按裸伤试算，不模拟实际压力冷却、护膜、借招或编队调度。母机没有位移步态，未接入正式战斗。回巢和补缝留作后续变体。

## 生成记录

使用内置 imagegen。输入图来自 docs/art-furnace-v1。透明图集按区域导出独立部件。预览及视频使用同一套分件动作。
 
### core.png

依次参考 04-brood-engine.png。透明图集。

```text
Production 2D cutout game animation sprite atlas. Use the provided Brood Engine spider image as exact design source. Match its premium glossy painted dark fantasy details: wet blue-black indigo enamel chitin with aged bronze riveted edges, oxblood sinews, amber underlighting and fine cool cyan edge lighting from upper left, deep shadows. Faithful character proportions. True transparent alpha background. Each sprite fully opaque, completely isolated with clean silhouette, no background, diagram, lettering, drop shadows, sparks or effects. Leave transparent margins around EVERY shape, no touching, no cropping. Portrait 2:3 canvas. Two separate parts arranged in a single column, one above another, to assemble later. UPPER HALF: isolate the spider's head with attached THORAX pointing down to the LEFT and extended muscular neck up to the right, 3/4 side view as reference. Large paired long pale curved ivory fangs, glossy eye clusters like glowing red-orange rubies, sharp swept-back armor plates, thick copper pipe running down the neck. Neck ends at right in a broad round joint. Remove all walking limbs and the large abdomen. LOWER HALF: the large plump oval abdomen, seen in the same side view. Upper one-third is crowned with the EXACT large fluted wing-like spiny domed indigo armored shell with golden lip. Lower two thirds exposed, broad continuous smooth DARK RED-black membranous soft belly with subtle veins and folds, a blank deep shadow surface where we will later superimpose individual egg sacs separately. NO EGGS NO HATCHLINGS NO LEGS NO YELLOW SPHERES anywhere. Abdomen axis runs nearly horizontal from neck root on the left up slightly toward back end on right. Each element fills its own half of the page, very wide clean horizontal transparent gap between them.
```

### leg.png

依次参考 04-brood-engine.png。透明图集。

```text
Production 2D cutout game animation sprite atlas. Use the provided Brood Engine spider image as exact design source. Match its premium glossy painted dark fantasy details: wet blue-black indigo enamel chitin with aged bronze riveted edges, oxblood sinews, amber underlighting and fine cool cyan edge lighting from upper left, deep shadows. Faithful character proportions. True transparent alpha background. Each sprite fully opaque, completely isolated with clean silhouette, no background, diagram, lettering, drop shadows, sparks or effects. Leave transparent margins around EVERY shape, no touching, no cropping. Square texture atlas of the three SEPARATE rigid leg segments for this same giant spider. ONLY THREE pieces arranged in THREE HORIZONTAL ROWS. All three pieces are laid out horizontally from left to right like separate cutout puppetry parts, no bends, NO vertical objects. No head, no body or eggs. All three quite thin and long, all three almost the width of canvas. NO assembly, large transparent gutter between rows. 
TOP ROW: isolate one straight chunky, horizontal, exposed brass and dark gunmetal hydraulic piston upper limb from belly socket at LEFT to smooth rounded ball joint at RIGHT; glowing red pressure pipe running along the side.
MIDDLE ROW: horizontal middle leg piece from the knee on the left to the ankle on the right, beautifully swept ridged indigo spiky chitin greave plates over red muscle with brass hinge end-caps and round protruding knee joint. A few elegant spurs. 
BOTTOM ROW: horizontal long, slender, gently curved lower SPIKE FOOT with a round brass hinge on the left, a brass piston and a blue-black chitin sheath tapering to a VERY long single sharp curved needle tip at far RIGHT. The stabbing tip curves slightly DOWN. Exactly 3 independent game sprites. Clearly show the joints so the parts can be connected and rotated.
```

### sac.png

依次参考 04-brood-engine.png、06-swarm.png。透明图集。

```text
Production 2D cutout game animation sprite atlas. Use the provided Brood Engine spider image as exact design source. Match its premium glossy painted dark fantasy details: wet blue-black indigo enamel chitin with aged bronze riveted edges, oxblood sinews, amber underlighting and fine cool cyan edge lighting from upper left, deep shadows. Faithful character proportions. True transparent alpha background. Each sprite fully opaque, completely isolated with clean silhouette, no background, diagram, lettering, drop shadows, sparks or effects. Leave transparent margins around EVERY shape, no touching, no cropping. Square 2x2 grid with large clear transparent gutters. Exactly FOUR separate assets, equally sized one per quadrant, fully visible with no cropping.
TOP LEFT: ONE single plump round amber egg blister from the two rows on mother spider abdomen, with delicate vein filaments on a luminous honey-colored film like the closeup in reference 2, brightest glow near base; remove the insect inside this one, clear empty gold, opaque amber center so we can add a silhouette ourselves. Thin reddish membrane around upper edge. 
TOP RIGHT: SAME single round egg blister just split open from its lower end, with two golden semi-translucent curved petals of membrane curling down on each side as in reference 1, like the two open halves of a wet pod. No insects, no strands. 
BOTTOM LEFT: same egg depleted, a flattened wrinkled dark red sac with crumpled ochre translucent skin, two spent curled lips hanging down and a small bead of honey at the bottom, entirely collapsed and dark. 
BOTTOM RIGHT: single circular brass and indigo armored ankle socket after a spider leg has been pulled off, brass rim, short broken copper pipe stub and two short snapped sinews protruding from its dark red metallic recess. No legs, no head, no body. No other objects.
```

### bug.png

依次参考 04-brood-engine.png、06-swarm.png。透明图集。

```text
A square 2x2 game sprite atlas of FOUR poses of the SAME black hatchling beetle, based entirely on the little black hatchlings running on the ground in the reference images. No mother spider. Only four bugs, one centered in each quadrant. Preserve exquisite glossy details, domed midnight indigo shell tapering aft, one distinctive INCANDESCENT ORANGE LENGTHWISE RACING STRIPE along the back visible in side view, a pair of tiny orange eyes, tiny gold edge accents, six slim scuttling pointed legs, 2 curved biting mandibles. Every beetle viewed from the SIDE looking to screen LEFT and slightly towards viewer, identical scale. Same perspective across frames. Painting for actual 2D fantasy game run cycle animation. Transparent PNG alpha with large transparent gutters between quadrants, no background. Entire silhouettes, precisely isolated sprites. No text, no ground shadows, no sparkle, no frames, no props.
TOP LEFT normal running stride with nearest front leg reaching FORWARD to screen left, middle leg bent BACK, rear leg stretched out. TOP RIGHT alternating running stride near front leg planted BACK under body, near middle leg reaching FORWARD; far legs in opposition. BOTTOM LEFT gathering to jump, abdomen high, head DOWN and legs tucked close to body, mandibles open. BOTTOM RIGHT airborne leaping to the LEFT at an upward angle, front claws outstretched, jaws spread, hind legs streaming behind to right. Only one full bug per cell. Consistent shell, large clean negative space around each sprite.
```

### diver.png

依次参考 06-swarm.png。透明图集。

```text
Two separate full-body character cutout game sprites of the EXACT SAME original adult diver hero seen on the left of the middle and lower panels of this illustration. Extract the two poses. Side view facing RIGHT. Landscape 3:2 transparent PNG, two equally sized full figures next to one another in a horizontal row with ample clear alpha gutter and margins. Preserve rounded chipped ivory brass deep diving helmet with horizontal glowing turquoise glass, tiny brass trident finial on helmet, flowing red scarf, navy diving suit, buckles and brass boots, right hand ending in a mechanical three-prong brass claw. Sharp wet metal details, beautifully polished luminous 2D fantasy character painting, warm rim light upper right, teal bounce. LEFT HALF: combat-ready stance knees slightly bent, brass claw in front at chest height, other fist by hip. RIGHT HALF: same diver same outfit swept low with a deep forward lunge and claw gauntlet extended slightly DOWN towards the ground casting a spell. Back foot remains planted. NO effects, no waves, no drops, no background, no shadows. Include the entire scarves, helmets, boots, claw tips. No creatures, no scenery, no text or dividing lines.
```

### hall.png

依次参考 04-brood-engine.png。场景底图。

```text
Paint ONLY the empty stage background from this image, completely REMOVE all monsters, insects, eggs, spider legs, silk, effects and their shadows, fill in the architecture behind. Widescreen 16:9 horizontal landscape hand-painted cinematic game backdrop, moody soft focus. Ancient gothic cathedral furnace hall, massive art nouveau pipes of tarnished brass, distant vaulted arches disappearing in DARK deep teal sea mist, dim red furnace windows glowing far away at the left and right margins reflecting on shallow rippling water on the floor. Cool cyan ambient skylight from upper left glancing off the wet smooth midnight stone floor. Horizon where walls meet floor at y=64%, ample EMPTY foreground floor, deep shadow in middle of room, subdued contrast. No foreground distractions, no centered glowing light, no creatures, no people, no UI, no panels or text. Used as a clean background plate behind transparent characters.
```
