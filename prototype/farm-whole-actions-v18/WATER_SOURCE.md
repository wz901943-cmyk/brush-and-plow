# 水流分离v02来源

原24正背PNG和V16侧向PNG保留不变；来源沿用INTEGRATION_SOURCE.md。新运行替换仅四张：front-watering和back-watering的frame02/03，位于assets/whole-actions/front-back-water-clean。

内置默认imagegen完成一次去水流编辑，原始输出art/water-separation-v02/generated-sheet.png，提示PROMPT.txt；工具未公开精确模型ID。输出1254×1254，统一登记到原1280×1280四格参考，再仅合成水流遮罩区域；前两格修复板登记偏移(0,-1)，后两格(0,0)。原人物整帧未做整体位移/拉伸/分件挂工具，脸发服装及所有遮罩外RGBA保持字节相同。遮罩内恢复被水遮住的鞋部，非重新设计主角。首轮提取遗留低alpha水边，扩大同一水流遮罩清理，未再次调用生成器。

清理和壶嘴参数、源/输出哈希见art/water-separation-v02/manifest.json。新资源仍为完整人物+水壶，水滴单独运行。按每颗出生时刻选择02/03帧的实测出口坐标，避免帧切换时把旧水滴起点跳到当前壶嘴。

背向原烘焙图在380ms同时出水和落地；新表现保留380出水、980收水、1400总长，改为200ms飞行后580落地/湿土。原来源manifest不改，这个派生覆盖明确记录在water-separation-v02/manifest.json。

唯一额外生成是锄地远端姿势可行性试样，未通过且未绑定，见art/hoe-reach-pilot-v02。它不是水流运行资产，也不是批准人物新造型。
