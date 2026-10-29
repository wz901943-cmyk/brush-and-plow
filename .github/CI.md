# 轻量 Godot CI

只验证 `prototype/farm-day-calendar-icons-v11`，不改变本地游戏入口、玩法、素材或用户存档。

- 仅目标 main 的 PR `opened` / `synchronize` 触发；不监听分支 push、合并后的 main push、转 ready、reopen 或定时事件。同一 PR 新提交取消旧运行。
- 路径过滤排除文档、缓存与本地数据。对已有代码 PR 的后续纯文档提交，再比较 synchronize 的 before/head；只有文档时不下载引擎、不运行测试。旧 tip 不能读取时安全回退到 PR 范围，不假装可以跳过。
- 每个实际运行明确记录 head SHA。开发者只补变化相关检查；审查读取这个提交的有效 CI 结果，不再手工重跑相同集合。后续失败只修原因或重试失败任务，不使用无依据的 re-run all。
- 单个标准 GitHub-hosted `ubuntu-24.04` job，最多6分钟；无矩阵、self-hosted runner、自动发布或合并。权限仅 `contents: read`；checkout不保留凭据。不新增token、不修改账单/配额/安全设置、不启用付费超额；使用账号现有Actions额度，额度/权限不足时停止报告。

首次配置及后续相关改动使用的小集合：干净无缓存导入；main入口脚本解析；现有 `test_calendar.gd`；现有 `test_models.gd`（农田/库存/日结算与保存验证）。不跑整个历史场景、窗口或长稳矩阵，不把Linux headless当作Windows全屏/DPI/听感证据。

引擎固定 `4.7.2.stable.official.ed1daf0bf`，与本机已验证版本一致；不降版本。下载来自 [Godot官方4.7.2发布](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable) 的非Mono Linux x86_64 zip，SHA256固定为 `cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4`（官方资产API digest），运行时再次检查版本字符串。官方 [actions/checkout v7.0.1](https://github.com/actions/checkout/releases/tag/v7.0.1) 固定提交 `3d3c42e5aac5ba805825da76410c181273ba90b1`。

每个阶段的 user://、XDG配置/缓存、APPDATA与临时日志均位于runner临时profile；测试报告仅写已忽略的 `.local-data`。不读取用户旧槽，不上传存档、截图、原始对话或日志artifact；Actions页面只输出相位、退出码、耗时和测试计数。导入或脚本解析错误、缺失测试报告、非零失败数、引擎版本不匹配均失败并停止后续阶段。

本地只需检查新CI驱动语法与文档/代码筛选，不重复运行上述已有游戏测试；首轮远端运行用于验证workflow本身，实际run链接与终态以PR和Notion回执为准。
