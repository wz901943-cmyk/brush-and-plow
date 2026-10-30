# 来源与复用边界

- 环境：用户认可 v0.2 后请求的一次 image_gen 参考编辑，原输出保留在 `art/candidates/2026-10-29/riverside-courtyard-v0.3/generated-background.png`，完整编辑提示词同目录 IMAGE_EDIT_PROMPT.txt。本目录只复制不含人物/UI的环境参考。
- 7前景PNG：从这张环境候选按 layout.json 内人工多边形拆分 alpha、保留像素；没有用代码生成替代场景美术。原底图物件仍存在，当前覆盖/透显只是验证手段，不是生产级干净模块。
- 芷清：源 `prototype/farm-day-v09/assets/heroine/lu-zhiqing-four-directions-v0.3.png`，SHA256 b4b112fa8ffe2442b5be26d99d6262d2593addc0e24dbe8ce7daf3ed906796a6。人物正背行走12帧与 metadata 复用原认可输入，像素不重绘；左右仍静态。
- 控制：actor.gd、geometry.gd 精确复制原 V09；test_config.gd 只保留其必要同值常量，没有引入旧农田/库存/存档模型。
- HUD：compact_hud.gd、hud_slot.gd 从 V09 派生，仅本样板皮肤；保留控件级点击拦截、无选中检查和原输入坐标处理。使用系统字体名，不复制商业字体文件。
- tools/render_hidden.py：复用已有隐藏父窗口 GPU 渲染工具，仅改用本样板夹具。没有原生输入控制或用户窗口操作。
- 没有新第三方下载/依赖/软件安装；运行只需已装Godot。辅助渲染/清单脚本使用本机现有Python/Pillow，不是游戏运行依赖。

