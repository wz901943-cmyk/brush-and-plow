# 素材与绑定来源

`approved-left-canvas.png` 原封复制自本地已认可四向 v0.3 的左向整理画布。源四向 PNG SHA256 为 `b4b112fa8ffe2442b5be26d99d6262d2593addc0e24dbe8ce7daf3ed906796a6`；画布 SHA256 为 `ea3257c2f87145c32aa44c2334a744c63838a51c64ab2fd5f90bbfa5045ad1f1`。768×768 画布脚根候选 (377,675.5)，有效高度 678；所有样本使用相同 72/678 比例，未逐帧重新对齐。

`rig-parts-v01.png` 为 2026-10-30 使用内置 imagegen、上述原图为唯一风格参考、一次生成的透明静态部件图；SHA256 `824e3af2ccf23332cd7b14c9d0b4e8cc8f69f182035d2e2ed4c1a39611b41c8c`。输出原字节保留，不是整人动画帧。只有部件 UV 裁取与局部网格变形；脸、头发、鞋没有使用生成替代品。裤装是技术例，不代表新正式套装定稿。

提示词（原文）：

> Use case: identity-preserve, static cutout rig production parts. Use the single supplied approved left-facing chibi girl ONLY as style/palette/proportion reference. Create ONE transparent-background sheet, 1536x1024 landscape, arranged exactly three columns by two rows, six isolated large parts centered in their own cell with generous transparent spacing. NO whole character and NO walk poses. We will preserve the original head/face/braids/shoes pixels separately. Hand-drawn soft simple 2D style, same dark brown rounded ink outlines, original soft dusty pink and ivory, flat gentle shading, lower oblique LEFT side view. Top-left: original-style pink sweatshirt TORSO ONLY neck to hip, round ribbed neck and ribbed waist, complete uninterrupted silhouette, NO head, hair, sleeves, arms, hands or skirt. Top-middle: one plump pink LONG SLEEVE ONLY, shoulder cap at top and ivory-pink ribbed cuff at bottom, straight near-vertical neutral rest, slight natural taper, NO hand. Top-right: complete ivory short A-line SKIRT ONLY with a few simple soft-grey pleats and curved hem, three-quarter LEFT side projection matching reference, no hand/legs, complete waist behind sweatshirt. Bottom-left: one smooth pale peach SKIN LEG WITH WHITE ANKLE SOCK, continuous from rounded upper thigh at top through rounded knee to ankle bottom, straight rest, no foot/shoe, no joints marked, match reference proportions; upper thigh must continue into hidden hip for animation. Bottom-middle: one muted grey-green loose STRAIGHT TROUSER LEG ONLY hip to ankle cuff, continuous vertical fabric with subtle knee fold and softly curved lower cuff, simple chibi proportions and sufficient width matching reference thighs, no foot/shoe. Bottom-right: small muted grey-green trouser WAIST/HIP BRIDGE ONLY to connect the two animated legs under the sweatshirt, no legs. Exactly these 6 parts, no extra parts, no labels, no grid borders, no symbols, no watermark, no shadows outside parts. Genuine transparent alpha. Maintain the approved girl's clothing identity in the pink/ivory parts; do not invent buttons, hoodie strings, pockets or accessories.

源部件的实际 alpha 连通包围盒与提示网格并不完全重合，UV 用实际像素测量，不盲按等格切。两套衣装共享 `left_motion.gd` 的腿轨迹、`heroine_rig.gd` 的手臂轨迹和壶嘴变换；裙与裤使用不同层片/权重，鞋作为独立共用层，碰撞只有脚根周围的小圆，不跟衣服外轮廓变化。

音频沿用已认可 `watering-04-trial-v01.wav`，原始出处/CC0 与裁剪参数见相邻 `../audio/SOURCE.md`、`../audio/trial-processing.json`。本轮未新增网络音频依赖或声音候选。

## V14-02 水壶

用户指出原几何占位水壶不够美观后，2026-10-30 使用内置 imagegen，一次生成 `watering-can-v02.png`；原图1254×1254 RGBA，SHA256 `b4949a68718f3d9903f58066293783ee76dc93857e6c0a5c73ef307bef8033cb`。参考为本目录认可人物原图与上一版实际浇水渲染，只生成水壶，不重生人物。完整提示词在 `watering-can-v02-prompt.txt`，未使用CLI或外部模型密钥。

造型为柔和青绿圆壶、奶油白花洒口、少量柔粉把手，深棕描边。原输出透明像素与全部字节保留；alpha≥128可见框(16,328)至(1239,990)。统一显示比例22/1223，握持像素点(1100,376)，壶嘴像素点(79,567)；倾壶变换同步作用于图与流出点。手掌覆盖握把，壶图在前臂/手掌后，远臂在躯干后。

旧几何水壶及旧27文件均在 `.local-data/revisions/v14-left-01`，没有修改V13。新增远臂仍取自上一版相同粉色袖子与原手掌像素，不重新生成上身、脸、头发或衣色。当前仅作候选，未视为水壶或动作正式美术验收。
