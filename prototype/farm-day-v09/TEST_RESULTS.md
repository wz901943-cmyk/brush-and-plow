# V09-07阶段收尾：安装与有限试玩认可

2026-10-29独立审查无P0–P2，唯一P3无选中浮签问题已按下方记录修复并完成中文11/11、英文11/11差异复测。未重跑历史回归或长稳。

随后安装到本地原launch.cmd入口：安装前确认无Godot进程；旧版完整103源码文件及新增5文件清单已本地备份，实际更新9个已有文件并新增5个，最终108文件哈希匹配。只做一次隔离profile headless导入和一次主场景8帧短启动，两者exit0、无脚本错误，构建V09-internal-greenleaf-07、实际Godot4.7.2稳定官方版。短启动经显式--quit-after 8正常结束，不是用户可交互窗口测试。安装后默认profile内7个文件哈希与安装前一致，根HEAD/分支/index保留；不关闭用户窗口、不接管键鼠。

用户在2026-10-29 09:30UTC试玩后认可本次紧凑HUD局部体验。没有将这条反馈扩大为原生全屏/独占全屏、DPI、多显示器或失焦每项专项通过，也不是整个S3或最终美术验收。历史不明退出观察项仍保留。

本次提交收尾仅在候选README/TEST_RESULTS补充这些事实，运行代码、测试代码及资产与已审P3修复候选相同；不为纯记录更新重跑测试。下方保留的实现/修复阶段记录中的“未安装、未提交”是当时状态，后续状态以本节及实际Git提交/PR记录为准。远程发布另等本批范围确认，尚未推送、创建PR或合并。

---

# 独立审查P3：无选中名称浮签（本次差异复测）

独立审查无P0–P2，发现合法快照 `selected=-1` 且末槽青菜×2 时，浮签误读 `slots[-1]`。修复仅在 `compact_hud.gd`：无有效选中槽时隐藏并清空名称，跳过浮签布局；有选中时正常恢复。模型、保存、主输入和素材未改。

本轮只运行 `BP_HUD_SELECTION_ONLY=1` 对应专项，中文 **11/11**、英文 **11/11**，两个Godot进程exit0且无脚本错误。包括合法夹具、无工具/无按下槽、隐藏空名称、缩放与刷新、键盘重选末槽/水壶、再次清选、鼠标重选和库存保持。报告为 `hud-hud07-p3-caption-zh.json` / `hud-hud07-p3-caption-en.json`，原始日志与launch收据同profile归档。正常测试模式也包含新增用例，但没有重跑整套或长稳；下方448条是上轮已审查候选的保留证据，不是修后全量重跑。

```powershell
$env:BP_HUD_SELECTION_ONLY='1'
try {
    & .\tools\run.ps1 -Mode Hud -Profile hud-caption-replay-zh -Language zh
    & .\tools\run.ps1 -Mode Hud -Profile hud-caption-replay-en -Language en
} finally {
    Remove-Item Env:\BP_HUD_SELECTION_ONLY -ErrorAction SilentlyContinue
}
```

本轮没有桌面键鼠、原生窗口测试或重渲染。下方GPU图片属于P3修复前的有效选中场景，保留作已审查布局证据，不冒充本次无选中画面。未安装、提交或发布。完整清单、正反补丁、P3局部补丁与重放哈希已在外部审查包刷新；原103源文件和用户资料保护保持。

---

# V09-07 紧凑 HUD：本轮实际验证

候选构建 `V09-internal-greenleaf-07`；基线 PR #8 / `2538228fc48ae4b681060ceb73125bf279e56a3d`，实际引擎 `4.7.2.stable.official.ed1daf0bf`。本轮不安装到原工程，不提交/推送/合并。以下均为本轮真正执行；基线06的历史原生测试没有冒充07覆盖。用户只认可了静态v02布局，运行效果待验收。

## 结果与方法

| 检查 | 实际结果 | 证据（相对 `.local-data/evidence/`） |
|---|---:|---|
| headless 导入 | exit0，最终日志无脚本错误 | `launch-hud07-final-import.json`、`hud07-final-import.log` |
| 新 HUD 简中路由 | 80/80，exit0 | `hud-hud07-final-hud-zh3.json` |
| 新 HUD 英文探针 | 80/80，exit0 | `hud-hud07-final-hud-en3.json` |
| 原场景/正常事件路线 | 58/58，exit0 | `scene-hud07-final-scene2.json` |
| 模型/联合保存 | 83/83，exit0 | `models-hud07-final-models.json` |
| 点击收获/旧持壶槽 | 41/41，exit0 | `click-upgrade-hud07-final-click2.json` |
| 旧桌状态/场景/真实文件故障 | 64/64，exit0 | `table-state-table-hud07-final.json` |
| 旧桌备份新进程恢复 | 7/7，exit0 | `table-startup-table-hud07-final.json` |
| 真实文件故障/多重暂停 | 30/30，exit0 | `review-review-hud07-final.json` |
| 缺失主档备份新进程恢复 | 5/5，exit0 | `recovery-startup-review-hud07-final.json` |

合计 **448条断言**，含两种语言重复、夹具有效性和边界断言，不是448种独立玩法。模型83项运行之后仅补齐HUD短失败提示和渲染/测试夹具；模型、保存、模型测试文件哈希此后未变。新HUD最终80项、场景58项和点击41项均覆盖补齐提示后的运行时。

新HUD通过 `Input.parse_input_event` 经真实 Godot Viewport、Control 和 `_unhandled_input` 路由。尺寸覆盖1280×800、960×600、1600×1000、2560×1494、2560×1600；上/下空白、装饰卡、按钮底下真实田格采用明确的同帧 canvas-offset 夹具，验证透明区可浇水、按钮不穿透。还检查鼠标/键盘切槽、同槽重复点按、忙碌拒绝后选中态、库存/菜单暂停与恢复、普通镜头收获/重复点击、无工具/无效目标/远距短提示。58项原场景检查包含按键实际移动碰撞和家园农场往返；没有把测试瞬移说成正常步行。

窗口尺寸是 headless Viewport/Window 测试，失焦为既有可控焦点夹具，**不是原生 Windows 最大化/全屏/焦点/DPI 实测**。没有新增 OS 键鼠操作。本轮未运行旧69项原生功能、旧25分钟/20分钟长测或实际launch.cmd双击；启动器和入口文件哈希与已验证基线保持，未以旧结果冒称新界面实测。

保存故障包含本机真实源/目标文件句柄失败，失败后备份和新进程恢复仍可用。TableCorner→TableStartup 与 ReviewFaults→RecoveryStartup 依次使用同一隔离profile；前一进程的日志/launch/game收据归档到 `table-hud07-final-first-process/` 和 `review-hud07-final-first-process/`，未被第二进程覆盖。与用户默认槽分离。

## 实际画面

使用现有Godot OpenGL3 Compatibility/AMD 780M，通过看不见、不可激活的Win32父窗口嵌入渲染，不显示原生交互窗、不发送桌面输入。各轮有真实PID/退出码0/前台句柄前后相同的收据：

- `hud07-final-home/viewport.png`：实际1280×800，庭院/旧桌局部E提示。
- `hud07-final-farm-target/viewport.png`：实际1280×800，农场目标高亮/局部左键浇水提示；仅指针位置使用本地事件夹具。
- `hud07-final-en960/viewport.png`：实际960×600，小尺寸英文长度/字体检查。

已逐图查看实际像素，节气显示“待接入”/Pending；无上下通栏，中文、工具图标与选中态可读。它们是生产场景渲染和受控状态夹具，不是外部概念图，也不证明操作系统全屏/失焦已测。另保留初次农场无指针图 `hud07-final-farm/`。所有渲染音频驱动Dummy，未重新评价水声听感。

## 本轮失败与处理

- 初次导入exit0但日志有新增texts缩进解析错误；该轮不算通过。统一制表符后最终导入及脚本运行无解析错误。
- 初轮HUD75断言有3个选择态失败：Button先自动切换，权威数据未变时set_item早退未复位；改为每次先 `set_pressed_no_signal` 同步，再决定是否重绘。最终含同槽/忙碌拒绝检查通过。
- 旧点击41项初轮唯一失败是旧断言依赖Button.text；新槽是图标。改为检查可见性、真实item_id、tooltip及工具唯一数量；行为断言保持，最终41通过。
- 两次79项新增远距提示夹具失败：R重置点本来靠近家门，E正确打开睡眠确认；改为用按键真实走到交互范围外再按E，最终80×2通过，没有为错误夹具改玩法。
- Table/Review首轮误用不符合脚本安全前缀的profile，仅执行隔离保护即拒绝1项，未跑故障体；改用独立 `table-`/`review-` 前缀，完整重跑通过。失败JSON、日志保留。
- 隐藏渲染的首个农场指针夹具被后续帧覆盖，没有把它算高亮图；稳定镜头后冻结渲染夹具、经本地鼠标事件设置目标并断言0号格，再生成最终目标图。生产指针代码未因该夹具更改。

## 重放

在本候选目录，用新的profile名；下面不是原生桌面自动控制：

```powershell
& .\tools\run.ps1 -Mode Import -Profile hud-replay-import
& .\tools\run.ps1 -Mode Hud -Profile hud-replay-zh -Language zh
& .\tools\run.ps1 -Mode Hud -Profile hud-replay-en -Language en
& .\tools\run.ps1 -Mode Scene -Profile hud-replay-scene
& .\tools\run.ps1 -Mode Models -Profile hud-replay-models
& .\tools\run.ps1 -Mode ClickUpgrade -Profile hud-replay-click
& .\tools\run.ps1 -Mode TableCorner -Profile table-hud-replay
# 先复制本轮log、launch和game收据到单独目录，再运行：
& .\tools\run.ps1 -Mode TableStartup -Profile table-hud-replay
& .\tools\run.ps1 -Mode ReviewFaults -Profile review-hud-replay
# 同样先归档上一进程收据和日志，再运行：
& .\tools\run.ps1 -Mode RecoveryStartup -Profile review-hud-replay
```

可选真实GPU离屏图（Windows、已有GPU驱动与Python标准库；不安装依赖、不操作桌面）：

```powershell
python .\tools\render_hud_hidden.py --case courtyard --language zh --size 1280x800 --name hud-review-home
python .\tools\render_hud_hidden.py --case farm --language zh --size 1280x800 --name hud-review-farm
python .\tools\render_hud_hidden.py --case courtyard --language en --size 960x600 --name hud-review-en
```

每次用新name，产物仅在忽略的`.local-data`；脚本只终止它自行创建且超时/意外激活的渲染进程，不操作其他进程。

## 剩余边界

- 待独立代码审查、用户对实际大小/工具识别/提示时机的体验；本轮没有全菜单美术制作。
- 真实窗口最大化、拖动/焦点返回、系统全屏/独占全屏、不同DPI/多显示器及原生鼠标仍需后续获准窗口验收。模拟坐标和旧版本实测不能替代。
- 完整节气系统/开局节气/日期映射未实现或冻结，节气占位是明确缺口，不用“春分”假装已有数据。
- 历史专用PID不明消失未在本轮复现或归因，继续保留观察项；没有宣称已修复。
- 原D盘运行工程103文件哈希、根HEAD/分支/index结束核验一致；不访问用户默认存档、不安装候选、不关闭用户窗口。源资产14件及模型/保存代码与基线一致。补丁和源码清单位于本轮外部审查包，排除`.godot`、`.local-data`、新生成UID、日志/截图/保存资料。
