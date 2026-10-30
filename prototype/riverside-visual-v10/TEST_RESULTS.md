# V10 差异验证记录

实际 Godot：4.7.2.stable.official.ed1daf0bf。仅验证本次独立视觉样板，没有重跑 V09 农事/睡眠/存档或长稳测试，也不继承旧通过数。

- 导入：`python tools/run.py import --name initial-import`，exit0，日志无脚本错误。
- 最终差异：`python tools/run.py test --name final-delta-40`，**40/40，exit0**。使用引擎事件路由、CharacterBody2D 物理移动与碰撞；不是原生 Windows 输入。
- 真实批处理入口：设置独立 profile 与 BP_VISUAL_FORCE_IMPORT=1，执行 `launch.cmd --headless --audio-driver Dummy --fixed-fps 60 --script res://tests/test_visual_sample.gd`。导入和运行两段均完成，同40项再次通过。只验证了批处理的 headless 入口及首次导入分支，未打开可见游戏窗口。

40项包括：独立 user://、原移动参数/脚底锚点、出生和重置位置；连续物理移动从院内经门到岸带并返回、绕屋到后侧并返回；房/树/墙/水的点查询与实际移步阻挡；装饰/空白不拦点击、工具按钮拦截及键鼠切换；说明暂停/恢复；7前景层的树、房、墙前后关系；3档相机缩放的鼠标映射、1600×1000引擎窗口布局。通路测试逐帧移动，没有用瞬移冒充往返；遮挡与碰撞边界夹具另有明确坐标设置。

GPU 离屏渲染：`tools/render_hidden.py` 使用已验证的不可见 NOACTIVATE 父窗口，未发送桌面鼠标/键盘。最终人工看图6种：final-home、final-tree-behind、final-house-rear、final-wall-behind、final-wall-front（均1280×800中文），final-home-small-en（960×600英文）。每个进程 exit0，父窗口未显示，前后台焦点收据一致；实际PNG和引擎日志在各自 `.local-data/evidence/<名称>/`。房后夹具改到实际屋顶投影覆盖的可站位置后，单独重渲染为 final-house-rear；旧不充分画面保留，不作为房后最终证据。

最初测试脚本有两处动态方法返回值推断导致解析失败，记录于 initial-delta；显式标注 Vector2 后通过，未归因给原工程。随后只补墙体移步碰撞和绕屋可达性，最终40项完成。没有改动 V09 实现。

Codex未测：原生可见窗口键鼠、系统焦点切换、Windows最大化/独立全屏、不同监视器DPI、音频与长时间稳定性；这些不能由上述 headless/隐藏渲染冒充通过。用户已实际体验并认可整体感觉，具体范围见下文；手工切层边缘及透显方式没有逐项反馈。没有新增游戏音效、农事、保存或过图系统。

本次源码/资产与运行收据对应、旧工程/存档保护和最终清单见 DELIVERY_MANIFEST.json、SOURCE_PROTECTION.json。没有提交、推送或合并。

用户体验记录（2026-10-29 13:01–13:02 UTC）：用户对本次样板说“还可以其实”；在被问到是静图还是已打开样板后，明确答“体验过了”。因此可记录“独立可走动视觉样板已由用户实际体验，整体感觉认可”。不能据此把全屏、DPI、失焦、稳定性或所有细项标为已测，也不扩大为最终美术、整个阶段或原 V09 验收。此次只更新反馈文字与对应文档清单哈希，没有运行代码/素材变化，没有重复测试。

