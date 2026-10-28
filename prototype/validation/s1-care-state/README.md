# S1：既有照料状态交接验证

本目录只保存已审查的补丁、精确源码哈希和脱敏测试证据，**不是自包含运行工程，也不是正式存档系统**。V08 运行基线、角色 PNG、行走帧和声音没有随本次发布进入 main；完整运行基线及素材引入另作范围核验。

## 实现与审核范围

补丁相对外部 `prototype/soft-front-back-v08` 工程根目录，只改 `scripts/main.gd`，新增 `tests/care_state_boundary_test.gd` 与 `tools/run_state_probe.ps1`。只捕获既有 `can_equipped` 和 `wet_tiles`，复制输入输出数组，完整校验后原子应用并同步 actor；过图、重置、倾壶中拒绝恢复，无音效/计数/动作重播。正常游戏没有调用恢复入口。快照是测试数据，不承诺正式存档格式、六格数量或新农业规则；不代表 S2 范围批准。

独立 Astra 审查未发现阻塞性实现缺陷。两处 P3 测试弱项已补齐并复审关闭：稳定但无角色的对象精确返回 ERR_UNCONFIGURED；不同有效快照精确返回 OK 并替换状态，再验证无副作用、无引用共享及夹具恢复。没有因此重构实现。这里记录的是外部独立审查结论，不冒充 GitHub 原生 approval。

## 本轮实际证据

- 引擎：`4.7.2.stable.official.ed1daf0bf`，使用既有安装，未安装软件。
- 最终新增验收 **50/50**；原回归 **102/102**，含 **10 次区域切换**；退出码均为 0。历史 46 项不是本轮最终数量。
- 最终测试与补丁源码 SHA256 一致；原 V08 的 60 个源文件集合和 SHA256 前后完全一致，原型分支/HEAD/未跟踪状态未变。
- APPDATA、LOCALAPPDATA、TEMP、TMP 在测试子进程中重定向到临时任务目录；实际 `user://` 已核实位于该隔离 profile。没有启动原游戏或加载/写入既有游戏存档。
- 初次 headless 导入退出码 0；P3 跟进只改测试，实际重跑 Probe 和 Regression，没有将旧收据当新运行。
- 本轮未运行 GUI、真实窗口键鼠、全屏/DPI或主观音效验收；没有磁盘存档、崩溃恢复、跨日/季节、成长/收获/背包测试。历史窗口测试没有复用为本次结果。

`evidence/probe-tests.json` 与 `regression-tests.json` 保留实际断言和数值；`run-summary.json` 提供收据、源码哈希、局限及脱敏规则；`log-summary.txt` 仅含必要结果行，不含原始日志或会话。

## 文件与补丁

- `baseline-sha256.json`：外部 V08 基线的 60 文件校验清单；对应文件不在此包中。`repository_context_head` 是当时原型工作区上下文，不能据此认为未跟踪 V08 已包含在该 commit。
- `patches/care-state.forward.patch`：完整 S1 补丁。
- `patches/care-state.rollback.patch`：回退这三个源文件的改动，不清理生成缓存或证据。
- `patches/astra-p3-test-followup.patch`：相对早期 46 项版本的测试差异，仅供审核，**不要在完整正向补丁后再次叠加**。
- `SHA256SUMS.txt`：本目录交付文件校验；补丁字节与已审版本一致。

## 有条件的重放说明

新克隆本仓库**不能仅凭本目录运行 V08**。先取得完整外部基线，逐文件匹配 `baseline-sha256.json`，才可以重放。不要在正在使用的原工程或存档目录直接应用补丁。

1. 依据清单，把匹配基线的 60 个文件复制到一个全新 `[TASK_ROOT]/project`，排除缓存和旧证据。`[TASK_ROOT]` 必须在当前用户 `AppData/Local/Temp` 的稳定目录下，不使用执行工具随命令销毁的临时目录，不复制 `.git` 或链接目标。
2. 在 `[TASK_ROOT]/proof/source-before.json` 写入实际 `original_project` 与 `isolated_project` 两个绝对路径，分别指向只读基线和新副本；它们必须不同。这个本地身份标记不入库。先完成基线哈希验证，不能借标记跳过验证。
3. 在新副本检查并应用完整正向补丁。下面变量均由操作者指向本机实际路径；不提供用户名或本机安装路径假设。

```powershell
git -C $probeProject apply --check $forwardPatch
git -C $probeProject apply $forwardPatch
& "$probeProject/tools/run_state_probe.ps1" -Mode Import -Godot $enginePath
& "$probeProject/tools/run_state_probe.ps1" -Mode Probe -Godot $enginePath
& "$probeProject/tools/run_state_probe.ps1" -Mode Regression -Godot $enginePath
```

`$enginePath` 指向已安装且版本相符的 Godot。补丁保留审核时的可覆盖引擎默认配置，重放时显式传入此参数。启动器会拒绝缺少身份标记或不在临时目录的工程；Profile、日志和缓存应全部留在任务目录。说明步骤由实际隔离流程整理，**未另做全新克隆/CI重放验收**，不据此声称可移植性已完整验证。

回退前仅在该副本执行 `git -C $probeProject apply --check $rollbackPatch`，检查通过后再应用回退补丁；不要对原游戏操作。正向补丁反向检查、回退补丁正向检查和 P3 差异反向检查，均已在本地最终副本以只读方式通过。
