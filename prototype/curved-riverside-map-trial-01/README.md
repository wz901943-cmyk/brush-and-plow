> 暂停归档状态（2026-10-30）：R01技术结果保留；用户对美术反馈为空旷、不好看，**美术未通过**。后续应先统一整景风格再拆素材；本次没有重做地图或生成新图。详见仓库 GDD/planning/PAUSE_2026-10-30.md。

# 曲岸小院：独立地图方法试作 01

**当前状态：R01 可玩模块美术试验，美术未通过，开发暂停。** 用户已批准一轮 imagegen 美术试做；本轮七份模块素材已实际换入，布局与通行基线保持。最新画面、替换范围和限制见 [ART_R01.md](ART_R01.md)。原技术版不满意反馈与后续授权均保留在 [FEEDBACK.md](FEEDBACK.md)。

双击本目录 **launch.cmd** 即可游玩。使用本机已有 Godot **4.7.2.stable.official.ed1daf0bf**，路径 `D:\godot\Godot_v4.7.2-stable_win64.exe`。入口、项目、素材副本、`.godot` 导入缓存、TEMP/TMP、用户数据和日志均在本独立目录；不需要安装其他工具。

WASD / 方向键行走；滚轮、＋／－缩放；Tab 或右上按钮切换全景；R 或“回院”回到安全位置；P 播放沿岸往返演示，按方向键可接管；Esc 退出。没有读取、迁移或写入任何旧存档。

本轮只做一个小院与门外弯曲岸带。屋门前可达，院门可双向通过，沿岸可连续行走，水面、房屋、墙、树干和桌凳由实际物理碰撞阻挡。没有桥头，因本轮不加入桥或新出口。屋门只是可达性检查点，室内未接入；小菜地只有规则分格展示，没有农事、计时、音效或经济系统。

## 本轮方法与尺度

先按角色实际碰撞体规划“屋门—院内—院门—弯曲岸带—返回”的短路线，再添加独立景物。地图世界边界 1440×960，默认相机 1.05 倍，全景 0.82 倍，都是试验参数。B 版角色仍为 72 单位身体高度、155 单位/秒、8 帧 800ms；右向用原生 `Sprite2D.flip_h`。脚部圆半径 6、中心相对脚锚点 `(0,-4)`，与已认可 V15 保持一致。正背走动复用 V10 已有六帧，未生成新人物或新动作。

`map_layout.json` 保存岸线和院内路的控制点、贝塞尔手柄、物件位置及墙段。`Curve2D` 烘焙点直接生成水面多边形与碰撞多边形，岸带步道也从同一曲线偏移绘制。`Path2D` 只承载引导曲线，实际地面、水面与岸沿由 `terrain.gd` 绘制，不把路径节点当作画面。只有六块规则菜地使用 `TileMapLayer`；房屋、树、桌与矮墙按足底 Y 排序，树后遮住角色时透显景物。

视觉方向参考 V10 临河庭院和已认可人物。技术版曾用 SVG 与原生多边形占位，用户对其美术不满意。R01 改用内置 imagegen 生成的独立透明主屋、树、灌木、茶桌，以及岸沿、土面与矮墙纹理；素材原字节、锚点、比例和实际提示词存于 `assets/art-r01/`。没有使用完整背景图替代分层场景，也没有使用旧 farm-story 工程。

参考并应用 [level-design](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/main/skills/disciplines/level-design/SKILL.md) 的角色尺寸、可达路线和先验证后装饰流程，以及 [godot-tilemap](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/main/skills/godot/godot-tilemap/SKILL.md) 的分层规则格与 TileSet 数据指导。本轮只阅读参考，无 SmartShape2D 或 MCP 安装。

## 实际画面与检查

R01 实际引擎画面：`deliverables/riverside-art-r01-default.png`、`riverside-art-r01-panorama.png`，另有屋门前和岸边画面；行走演示为 `riverside-art-r01-walk.mp4`，18 秒、1280×800、30fps。录像通过同一角色控制器与物理碰撞沿预设路径行走。截图与视频均由独立隐藏 GPU 窗口捕获，没有接管用户键鼠；长捕获限时及完整帧选取说明见 `ART_R01.md`。旧技术版媒体保留 `riverside-map-trial01-*` 原文件名。

R01 的 33 项引擎检查通过，61 个实际碰撞体与技术版完全一致，真实 `launch.cmd --headless` 入口冒烟成功；门前、树前后、院门、岸边、默认和全景视角已经实际渲染检查。这些仅证明技术表现，不构成用户美术方向验收。详细证据及原技术版失败修复边界见 `TEST_RESULTS.md`。尚未在用户前台窗口专项测试原生键鼠手感、全屏、DPI、失焦；布局舒适度与新美术仍待用户体验。

所有复制素材的来源与 SHA256 在 `SOURCE_ASSETS.json`；结束时 22 份源文件及副本字节比对见 `SOURCE_PROTECTION.json`。本轮写入仅在本目录，未修改主开发的 `farm-whole-actions-v18`、共享入口、根工程或 Git 状态，也没有提交、推送或更新 Notion。

Library 交付当前受阻：传输助手首先在网络连接检查失败，后续联网重试被自动审批明确拒绝。两份文件均完整保留在 `deliverables/`，尚无 Library 文件 ID；需要用户明确允许把这两份非公开文件保存到个人 Library 后再继续。状态与拒绝原因见 `LIBRARY_UPLOAD_STATUS.json`。
