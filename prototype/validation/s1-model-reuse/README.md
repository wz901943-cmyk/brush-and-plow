# S1：旧纯模型与 V08 的有限适配证据

本目录归档独立审查通过的适配补丁、冻结输入哈希及脱敏测试结果。**不是自包含运行工程，不是正式农业玩法接线或存档系统，也不代表 S2 范围批准。**

## 精确源码范围与来源

完整正向补丁仅新增 14 个文件：旧来源的农田、库存、物品目录、物品定义四个完整纯模型脚本；两份原样模型测试；四份小型文本 Resource 夹具；以及新测试桥、适配测试、隔离启动器和说明。V08 本来没有这些依赖，保留这些必要文件才能重放，不能把本包理解为仅一小段适配函数。

来源是用户提供并授权必要复用的旧 farm-story 工程冻结输入，版本与逐文件哈希见 source-inputs.json。发布目标限同用户的私有 brush-and-plow 仓库；选定冻结文件未发现第三方版权/SPDX/许可标记，未据此推断旧仓库整体或公开传播许可。没有导入第三方素材，旧 HUD / World / Rules / Store / 场景 / 存档与大素材均不在补丁中；完整 V08 及素材也未纳入。

桥用 region ID + tile index 定位地块，将 V08 完整斜投影基向量映射给旧模型；显式 water 意图不会被旧成熟优先规则变成 harvest。状态由测试实例持有，区域释放/重建后保持；copy_wet_to_v08 只是显式测试投影，正常游戏未调用。E装备、倾壶落点、正式会话/F5所有权、UI和联合世界恢复仍未接入。

## 实际运行与独立审查

- Godot 4.7.2.stable.official.ed1daf0bf。
- 旧库存 58/58（含250次操作序列）、旧农田 53/53、新适配 75/75、V08原回归 102/102（10次过图）均为本轮实际重跑，退出码均为0；不合并计算独立玩法实验数量。
- 独立 Astra 初审接受有限 S1 结论；两个 P3 测试缺口补齐后，经限定复审关闭，无新增代码/测试阻塞。
- 农田恢复：合法且会改变现场的首行、非法重复末行，精确拒绝且目标地图/另图/库存不变；合法恢复后改输入行及嵌套坐标不影响模型。
- 忙碌保护：独立、冻结处理的真实 Main 夹具，phase=idle、倾壶age进行中、待投影湿度不同，精确返回busy且状态/计数/音频标志不变。它是状态夹具，不冒充真实装备或倾壶输入联调。
- 初次导入退出0；后续测试错误与失败诊断均保留为历史，最终75项不沿用早期71项结果。这里只发布必要摘要，不含原始日志或会话。

外部独立审查记录不代替 GitHub APPROVE。当前交付未做原生窗口/全屏/DPI/听感、磁盘存档、跨季/管水/多年生或联合库存+农田恢复验收；headless缩放事件验证不能当原生GUI通过。

## 原件访问限制与结论边界

本次结束时再次读取旧原目录哈希、HEAD/限定状态的请求，被自动审批在进程执行前拒绝，未重试、换路或调整权限。因此**没有重新核验旧原件的结束状态**。原目录最后一次成功核验时间、版本和哈希作为冻结基线保留，不标成当前实测。

P3跟进实际确认：隔离副本70个冻结输入（V08 60 + 旧依赖10）匹配已有哈希，V08原60文件也一致；旧模型、桥和正常V08玩法源码未改，仅补适配测试。根目录出现过来源未判断的临时目录，只记录状态差异，没有检查内容或清理。APPDATA / LOCALAPPDATA / TEMP / TMP、缓存和日志位于隔离任务目录，实际user://已核实；未启动或写入源游戏存档。

所以本包发布的是**针对冻结输入的有限技术结论**，不是对旧原目录最新状态或整个游戏的确认。

## 文件与有条件重放

- patches/model-reuse.forward.patch / rollback.patch：完整适配与回退；仅新增/撤销14源文件，不清理生成UID、缓存或证据。
- patches/astra-p3-test-followup.patch：相对71项初审版本的测试差异，仅供复审，不能叠加到完整正向补丁后。
- source-inputs.json：V08外部基线60文件、旧冻结10文件、来源上下文和新文件哈希。
- evidence：两旧模型、75项适配、102项V08结果，以及收据/访问限制/失败摘要。
- SHA256SUMS.txt：本包文件校验。三个补丁字节与已审版本一致，且在最终副本只读Git apply检查通过。

新克隆不能仅凭本目录直接运行游戏。先取得匹配 source-inputs.json 的完整外部 V08 基线，按其60文件清单复制到稳定用户 Temp 下全新的 [TASK_ROOT]/project，排除缓存、旧证据和.git；旧模型依赖已在补丁内，**无需再次读取旧源目录**。

在 [TASK_ROOT]/proof/source-before.json 建立本地身份记录，含 isolated_project、original_project、old_source_root：前者为新副本，后两者是基线及历史来源路径记录，不得等于副本。旧来源字段仅作字符串身份比较，不要求访问旧目录，也不能代替冻结哈希验证或据此宣称原件复验。标记不入库，脚本不能从源工程直接启动。

校验后，只在副本执行以下步骤；变量指向操作者实际文件，不含个人目录或安装位置假设：

~~~powershell
git -C $probeProject apply --check $forwardPatch
git -C $probeProject apply $forwardPatch
& "$probeProject/tools/run_reuse_probe.ps1" -Mode Import -Godot $enginePath
& "$probeProject/tools/run_reuse_probe.ps1" -Mode LegacyItems -Godot $enginePath
& "$probeProject/tools/run_reuse_probe.ps1" -Mode LegacyFarm -Godot $enginePath
& "$probeProject/tools/run_reuse_probe.ps1" -Mode Adapter -Godot $enginePath
& "$probeProject/tools/run_reuse_probe.ps1" -Mode Regression -Godot $enginePath
~~~

$enginePath 指向已有、版本相符的Godot；补丁保留已审可覆盖默认值，不要求同一安装路径。所有过程限定临时profile；不安装依赖，不写源工程，不接磁盘游戏保存。未另做全新克隆/CI自包含重放，不把此说明当已执行的可移植性验收。
