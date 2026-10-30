# V12 差异验证记录

构建：`V12-farm-patch-art-01`；实际Godot `4.7.2.stable.official.ed1daf0bf`。基线为已发布V11（工程head ae14b202，PR10 merge 4ca51977）；随后CI PR11 merge 93d3b294只新增.github配置，工程字节相同。

本轮实际执行：

- `tools/run.ps1 -Mode FarmArt -Profile farm-art-focused-01`：33/33、exit0。只复用旧测试的输入/步行辅助函数，覆盖新视觉状态对应关系和引擎内正常键鼠路由；没有执行父测试的102项。包含真实键事件沿既有路径往返、整播浇收、重复点击、落水前后显示、UI点击、睡眠成熟、F6/F7后六格显示恢复、宽屏高亮、无效目标。满包例是明确的隔离夹具后经真实引擎点击，未冒充再次正常积累到满包。
- 最终真实入口：`cmd.exe /d /c launch.cmd --headless --quit-after 3 --audio-driver Dummy`，独立profile `launcher-farm-art-final`，并设置 `BP_CALENDAR_FORCE_IMPORT=1`：强制最终导入及入口均exit0，两日志无SCRIPT ERROR/Parse Error/ERROR。此为同一launch.cmd入口的无窗口冒烟，不声称双击原生窗口已操作。
- 原生GPU、隐藏NOACTIVATE父窗口：1280×800六状态夹具与2048×1189原同构图新局农场，均exit0，前后foreground均264324，未激活或操控桌面窗口。实际查看两张最终PNG，土块UV/透明背景/裁边、菜苗与成熟层次、目标线和中文HUD清楚。混合状态是专门渲染夹具，不是新局默认六格。

最终本地图片：

- `.local-data/evidence/farm-art-states-final/viewport.png`：正常比例，未整地、干土、湿土、干湿幼苗、成熟六格。
- `.local-data/evidence/farm-art-after-wide-final/viewport.png`：2048×1189，与旧V11 `../farm-day-calendar-icons-v11/.local-data/evidence/aspect-after-wide/viewport.png` 使用相同初始农场夹具/尺寸/视角，可作前后对照。未复制或改旧截图。

修正记录与验证边界：

- 首次导入虽然进程exit0，日志发现PackedVector2Array不能直接作const表达式；已改成常量数组、绘制时转换。后续33项及最终导入/渲染无该错误，不把首轮当通过。
- 初次GPU图中邻路色块边缘过硬，最后只把 `draw_path_accent` 改为三笔浅色线条。33项功能/状态映射之后未改presentation、地块/作物绘制、输入、模型或保存；对最后这项纯显示修正仅重渲染受影响的两图并做最终入口/导入，没有重复33项、日历42项或模型存档83项。
- 未运行本轮原生桌面键鼠、真实最大化/独占全屏、DPI/多显示器、失焦回返、长稳、主观水声或用户美术验收。旧未定位长测退出观察项未关闭。新素材只是小片候选，周围仍灰盒。
- V11独立核心17/17/504天、新UI20/20/比例输入39/39及CI42/83属于既有证据。未改模块字节可复用，但这些不是本次V12重跑或V12 CI结果。

全部测试profile、user://、缓存和日志限本候选.local-data；未上传PNG、测试存档或日志。源保护最终结果和交付哈希另见本目录清单与.local-data/evidence。
