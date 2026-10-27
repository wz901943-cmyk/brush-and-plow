# 晴耕雨画 · 局部通行灰盒 0.1

独立、可丢弃的空间测试工程，2026-10-27。依据本次用户“你能搭吗，我验收成果就行”的授权实现。范围是局部通行验证，不是正式开发范围冻结；GDD 中此前“仅归档、不开发”描述的是此前轮次，本次没有修改这些历史记录或章节状态。

## 打开

在资源管理器双击本目录 **`launch.cmd`**。使用已经安装、实际核验的：

`D:\godot\Godot_v4.7.2-stable_win64.exe`

实际版本：**4.7.2.stable.official.ed1daf0bf**。没有安装软件、下载依赖或修改全局设置。启动器仅在子进程内将 Godot 设置及用户数据目录指向本工程 `.godot/isolated/`；命令脚本中的执行策略仅用于本次 PowerShell 进程。

也可在 PowerShell 执行：

```powershell
& 'D:\brush&plow\prototype\local-passage\tools\run.ps1'
```

用编辑器检查场景：在以上命令后加 `-Editor`。Godot 的 Import 按钮也能直接打开本目录 `project.godot`，但推荐启动器，以保持编辑器配置隔离。首次打开会生成 `.godot/` 缓存。

## 操作

| 键位 | 功能 |
|---|---|
| WASD / 方向键 | 按屏幕方向移动；斜向速度归一化 |
| R | 立即返回家门前，终止演示并清零路程；解卡用 |
| Tab | 全景 / 跟随镜头 |
| + / -（含小键盘） | 调整跟随缩放，范围 0.55–1.80 |
| F1 | 显示实际物理碰撞轮廓 |
| F2 | 从家园出发，经过祖辈家、集市后原路返回；方向键可接管 |
| F12 | 将当前真实运行画面保存到 `evidence/runtime-日期时间.png` |

右上角 X 正常关闭本窗口。没有存档，不会丢失经营进度。

## 交付范围与依据

- 实际打开了 `art/reference/2026-10-27/village-local-layout-v0.1.png` 和 `village-gameplay-view-v0.1.png`，读取 CH10/CH11、DESIGN_REGISTER 中 D-M001/M002、D-A001/A002/A003。
- 三处同岸、弯路串联、家园附近农田、两个独立院落；门口路径连通，路与河之间留出可行走空地。
- 自行程序绘制地面、屋顶双坡面、前侧立面、院墙、摊位和少量树木。参考图没有作为游戏背景或贴图载入；工程不依赖参考图。
- 占位角色与真实 `CharacterBody2D` 碰撞；墙、房屋、摊位、树干及河流为实体。院门留真实缺口，建筑不提供室内进入。
- 高位斜角的二维地面投影，叠加向上的立面高度与深度排序；遮住角色的屋顶会半透明。不是三维透视相机，角色不是正式陆芷清资产。
- 无种植、交易、NPC、日程、剧情、存档、装备或正式 UI。

所有参数均为本次测试取值：`scripts/geometry.gd` 的 `GROUND_X/GROUND_Y` 可调整地面投影；`main.gd` 中布局常量、`ROAD_WIDTH`、`GATE_WIDTH` 与 `follow_zoom` 可继续试验；`actor.gd` 中移动速度与脚底碰撞半径可调整。门宽常量记录测试规格，实际墙段端点定义在院落坐标中，修改门宽时需同时调整端点及门柱。

当前角色脚底碰撞直径 18 投影像素，墙厚约 10；院门两端中心相距约 91.4 投影像素，净宽约 80；主路绘制宽 100 投影像素，门口支路宽 45。单位不是现实米数，也不是已批准的像素规格。主路没有强制轨道约束，可在开敞地面自由行走。

## 验证与验收

实测记录见 [TEST_RESULTS.md](TEST_RESULTS.md)。本地证据：

- `evidence/behavior-tests.json`：25 项真实物理与脚本检查。
- `evidence/window-tests.json`：8 项运行窗口检查。
- `evidence/launcher-test.json`：通过 Windows 默认打开动作实际执行 `launch.cmd` 的入口核查。
- `evidence/window-overview.png`、`window-home.png`、`window-collisions.png`、`window-returned.png`：实际最终工程运行画面。
- `evidence/import.log`、`behavior-run.log`、`window-run.log`：原始运行日志。

建议用户验收：

1. 从家门前手动出院门，去祖辈家门前，再去集市并返回，评价门宽与路线是否顺手。
2. 顶住房屋、院墙及河岸行走，检查不会穿过；沿障碍滑动是正常行为。
3. 绕到房屋后侧，检查角色可辨识、屋顶半透明是否合适。
4. Tab 看全局、+/- 看人物与房屋比例，判断俯视斜角与相对尺度是否舒服。
5. 随时按 R 回家；F2 看完整往返演示，再用方向键接管。

## 复现测试

```powershell
& .\tools\run.ps1 -Godot 'D:\godot\Godot_v4.7.2-stable_win64_console.exe' -Import
& .\tools\run.ps1 -Godot 'D:\godot\Godot_v4.7.2-stable_win64_console.exe' -Test
```

窗口测试工具 `tools/window_check.py` 使用已安装的 Python 标准库。先用 `tools/run.ps1 -Telemetry` 启动本工程，再运行 `python tools/window_check.py`。工具核对本次场景写出的 PID，仅向该窗口发送 Windows 键盘消息、读取实时坐标和真实碰撞对象、触发 F12 保存运行截图；不会关闭其他应用。受系统输入权限限制时会停止并记录失败，不把未执行项判为通过。

所有缓存、日志、截图及运行遥测保留在本地，并由本目录 `.gitignore` 排除；`evidence/.gdignore` 避免把证据图反向导入成游戏贴图。源代码旁 `.gd.uid` 是 Godot 的资源标识元数据。没有外部字体文件，中文使用系统字体。

首次交付阶段记录（保留）：分支 `prototype/local-passage-20261027`，基于 `798f139b896abea4afaf04382702a47ca1601cff`；当时改动仅限本目录，旧Demo与GDD保持原样，先作本地提交，远端推送另待授权。

## 当前交付与用户体验补记（2026-10-27）

V1现已按后续明确授权备份到私有 `prototype/local-passage-20261027` 分支，未合并main、未创建PR。用户原话：“我觉得还行，院子大小之后再定对吧”；消息 `Sentinel_8c5a437677448191a8716d49b8b7736b`。仅记录整体通行感觉的初步认可，院落大小、正式尺度、最终碰撞和美术仍待设计，不把所有参数或未测平台一并判为通过。

既有25项自动、8项本机窗口检查见[TEST_RESULTS](TEST_RESULTS.md)，本轮没有重跑。最新设计见[main GDD](https://github.com/wz901943-cmyk/brush-and-plow/blob/main/GDD/GDD_MASTER.md)。本轮只维护文档并按本次授权提交推送，不构成后续自动推送、合并、PR或新实现许可。
