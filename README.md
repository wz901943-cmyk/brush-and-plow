# 《晴耕雨画》设计文档总索引

> **2026-10-30 开发暂停归档**：最新已试玩整合候选为 [V18](prototype/farm-whole-actions-v18/README.md)。本分支用于保存进度，草稿PR不自动合并。恢复入口、验收边界和已知问题见[暂停恢复说明](GDD/planning/PAUSE_2026-10-30.md)。曲岸R01仅为未通过美术验收的试验。

## 独立日历与节气图标候选 V11

[启动与操作](prototype/farm-day-calendar-icons-v11/README.md) · [差异验证与边界](prototype/farm-day-calendar-icons-v11/TEST_RESULTS.md)。入口为该目录的 `launch.cmd`，窗口标记 `V11-calendar-icons-02`。每节气7天、全年168天，第1年夏至第1天开场，大寒到立春换年；日期卡含24个原创简笔画图标，窗口保持等比并扩展可见范围。

本批独立复核与整体试玩认可已完成；原生全屏/DPI/失焦专项未逐项验证。此目录自包含且使用独立测试profile，原V09/V10和既有存档保留，不将临河美术样板或全游戏新功能混入本次发布。下文历史记录保留其原阶段口径。

## 内部试玩工程 V09

[启动方式与操作键](prototype/farm-day-v09/README.md) · [固定构建测试记录](prototype/farm-day-v09/TEST_RESULTS.md)。`V09-internal-greenleaf-04` 是含全部14个运行资产的独立Godot工程，需本机已安装Godot 4.7.2；不依赖旧原型目录或旧存档。

本次青菜整播浇收、睡眠与专用测试槽已通过自动验证和独立Astra复核，用户试玩体验仍待验收，不表示正式数值或全游戏范围冻结。子目录说明中“未提交/推送”等保留固定构建制作时的记录；本次入库状态以本PR/合并记录为准，下面的规划文档记录不据此改写。

英文名：Brush & Plow。初始化日期：2026-10-26。更新日期：2026-10-28。

## 当前进度与分支入口（2026-10-28）

**已合并GDD基线与CH11-R01初版审核状态从 [main](https://github.com/wz901943-cmyk/brush-and-plow/tree/main) 读取。本批规划补稿、第一周六份成果和M1核证清单在 [docs/homestead-zoning-20261027文档分支](https://github.com/wz901943-cmyk/brush-and-plow/tree/docs/homestead-zoning-20261027)和[草稿PR #3](https://github.com/wz901943-cmyk/brush-and-plow/pull/3)交付，尚未合并main。**Astra已审查历史提交`1979c354`，`817f799`为前次R02固定同步版本，不宣称Astra已复核后续提交。本分支入口为 [GDD_MASTER](GDD/GDD_MASTER.md)。下列V1／V2／V3是私有 `prototype/local-passage-20261027` 分支中的早期独立占位原型，保留历史入口；原型内GDD仍是旧快照，不将原型代码并入本次文档。

**最新R03规划补充（2026-10-28 09:04 UTC固定批次）：**本轮更新[完整排期](GDD/PRODUCTION_PLAN.md)、[设计覆盖](GDD/planning/DESIGN_COVERAGE_R01.md)、[AGR-01](GDD/planning/AGR_01.md)及[ROLL-R02](GDD/planning/ROLL_R02.md)。已审补稿明确菜谱名录、渔采操作、事件／节庆状态、复兴修缮交接、音频触发、文本翻译变更、正式测试验收包及统一名录字段；具体规则、名单、参数与执行保持待设计／待开始。此前换装、社交婚后、家具、种养和加工料理交易的规划验收继续有效；DEMO、W1六份及M1正文保持此前已同步版本。原两周窗口与顺序不变，M2—4未开始，详见[本轮登记](GDD/DESIGN_REGISTER.md#三十四r03七块规划补充同步2026-10-28)。

**当前成果与容量：**[第一周统一交接W1-H06](GDD/planning/W1_H06.md)及前五份整理成果均已验收，C1—C4、K1／K2-A有效；七条缺口继续按分类和门槛处理。[M1输入核证](GDD/planning/MATRIX_M1.md)已验收且补齐指定17题原证据，整个MATRIX未完成，M2—4及INTERFACE／SPACE未开始，整个S0未完成。用户估计10月28日本人总投入约2—3小时，非精确计时、不分摊任务或用途；剩余容量未知。56小时为周总投入，112小时含已发生工作，不能据此另排满额。历史源稿中的“未同步／未开始／工时待记”按写作时间保留，当前口径见[收尾同步记录](GDD/DESIGN_REGISTER.md#三十三10月28日已验收成果收尾同步2026-10-28)。

| 原型 | 分支入口 | 当前范围 |
|---|---|---|
| V1 局部通行 | [README](https://github.com/wz901943-cmyk/brush-and-plow/blob/prototype/local-passage-20261027/prototype/local-passage/README.md) | 家园—祖辈家—集市通路、占位碰撞与镜头 |
| V2 家园空间 | [README](https://github.com/wz901943-cmyk/brush-and-plow/blob/prototype/local-passage-20261027/prototype/homestead-space-v02/README.md) | 生活庭院、种养分区与空间尺度候选 |
| V3 区域切换 | [README](https://github.com/wz901943-cmyk/brush-and-plow/blob/prototype/local-passage-20261027/prototype/region-transition-v03/README.md) | 庭院↔村庄一对候选出口，含免松键版 |

用户已初步认可三版整体体验，认可范围与既有测试结果见[验证补记 V-P001](GDD/DESIGN_REGISTER.md#十四占位原型有限验证与用户体验补记2026-10-27)。这不冻结正式尺寸、参数或美术规范。以下保留各次归档阶段记录；其中“只归档、不开发”等表述指当时范围。本轮仅交付指定文档与已批准归档，不重跑游戏测试；本次获授权PR合并以外的后续实现、同步或合并不自动启动。

**局部体验设计：**[首次农场浇水体验规格](GDD/experiences/first-farm-watering-v0.1.md)已整理D-F001确认的流程、开场及操作；其中实现范围建议与独立[验收清单](GDD/experiences/first-farm-watering-acceptance-v0.1.md)保留草案属性。后续原型与有限体验反馈另记V-P002，不将清单整体批准或逐项预填通过，也不默认作为故事开场。

**当前故事开场：**[D-W005与CH02前两日方向](GDD/chapters/02-world-and-narrative.md#43-开场前两日与第二天自由日常d-w005)明确芷清起初探望祖辈、整理旧屋，办完就走；第一日平静安顿，第二日独自附近自由探索，不设固定任务链或强制回屋收尾。具体人物／对白／地点路线、开放边界及后续改变计划的事件待设计；浇水原型不默认作为剧情开场。

**爷爷奶奶人物方向：**[D-W006与CH02第4.4节](GDD/chapters/02-world-and-narrative.md#44-爷爷奶奶的人物方向d-w006)已确认父系二人均健在、同住附近独立住宅，各有性格、爱好与生活，自然关心芷清而不催工作、安排行程或劝留。姓名、年龄、原职业、详细日程和精确距离待设计；D-W005开场及第二天独自探索保持。

**童年玩伴方向：**[D-W007与CH02第6.3节](GDD/chapters/02-world-and-narrative.md#63-童年玩伴的人物方向d-w007)已确认同龄男性玩伴、小时候常一起玩、持续在本地生活、开朗随和有幽默；经营家里的日用品小店。重逢自然聊天后继续工作，不立即发强制任务或劝留，相遇不要求发生在第二天。姓名、精确年龄、外形、店铺细则及恋爱资格待设计。

**当前叙事与村庄基线：**[D-W008](GDD/chapters/02-world-and-narrative.md#当前主线呈现与村民请求d-w008)明确有主线剧情，通过生活、探索和人物事件展开，不以主线任务链推进；村民张贴请求可完成或忽略，触发与请求细则未定。[D-W009](GDD/chapters/02-world-and-narrative.md#53-仍在运转的村庄生活d-w009)确认年轻人在外、部分空屋与公共活动减少，但商店、邻里和农事日常继续；正常水电、手机网络、快递可到及去镇上方便只是生活背景，设施、交通与开放地图未定，不自动增加相关玩法。

**邻里日常与节庆：**[D-W010](GDD/chapters/02-world-and-narrative.md#54-邻里日常与小规模节庆d-w010)已确认串门、河边聊天、小聚餐和仍举办的小规模节庆；节庆以共餐、自制东西的展示分享及聊天为核心。普通小店门口可停坐聊天，祖辈也会出门、自由探望不保证见到。具体日程、住宅访问、场地、座位、菜单／摊位和玩法奖励未定；村民组织及玩家帮忙或只逛的另一个提案仍待确认。

**连接主题与节日样例：**[D-W011](GDD/chapters/02-world-and-narrative.md#45-人与人的连接与逐渐融入d-w011)确认通过与村民筹备、共度多个节日积累感情，逐渐喜欢村庄、舍不得离开；起初办完就走的计划不变。[D-W012](GDD/chapters/08-solar-terms-and-folk-culture.md#21-可调整的节日候选分层d-w012)记录可调整的节日候选分层；[D-W013端午样例](GDD/chapters/08-solar-terms-and-folk-culture.md#32-端午共同包粽子样例d-w013)确认全村一起包粽子、第一人称亲手体验、多幅配乐插图，必须有独立开心近景。具体规则与正式插图未定，不定开场季节、不一次活动即留村或全量制作。

**当前主角与视角：**[D-A004／D-A005对应记录](GDD/chapters/11-art-animation-audio-and-ui.md#当前主角与镜头方向2026-10-27素材已归档)采用柔粉卫衣、白色A字短裙、白运动鞋、深棕双辫及约3头身目标，镜头取最新v0.3右图。两张方向参考及新生成静态候选已核验归档；用户已认可V05当前水声、角色大小、脚底贴地与房屋前后遮挡，见[有限验收V-P002](GDD/chapters/11-art-animation-audio-and-ui.md#v-p002v05静态角色与音效试用的有限验收)。正式资产、参数和完整动画仍未定。

**美术初版已审核通过：**[CH11-R01](GDD/chapters/11-art-animation-audio-and-ui.md#初版规范正文ch11-r01)按统一状态登记为已批准，范围见[审核记录](GDD/DESIGN_REGISTER.md#二十九ch11-r01初版审核通过2026-10-28本地同步)。内部候选、待定、待验证保持，正式素材和整套美术生产未因此完成。新眼型与服色要保持一致；旧服装图只用于服装参考。V08仅正背行走验证，云端左右预览和端午三幅概念试案的原件缺口见[参考状态](art/reference/2026-10-27/README.md#2026-10-28本地可用性与待归档来源)，不宣称完整动画或正式插图已完成。

**当前交付：CH01-R01、CH02-R01仍待人工审查；CH11-R01仅初版已审核通过；CH08局部设计中，完整规则未完成；CH10参考已归档但完整正文未开始，其余9章正文未开始。**既有17份参考／静态小样物料及3份配套记录保持原样，根工作树新包与云端试案不冒充此处归档。其他单项决定范围保持，不将CH11内部未定项目、正式素材或整套生产记为完成。

本轮文档首次分支发布记录为[0fdb7d7](https://github.com/wz901943-cmyk/brush-and-plow/commit/0fdb7d76ac65aff6e9c7d97f0ff10105ff1bb6f2)，包括此前本地提交`13dd159`和CH11整理，当次尚未合并main。祖先提交中的3张主角PNG及3份配套记录获单独发布允许，范围见[第二十七节](GDD/DESIGN_REGISTER.md#二十七文档分支发布与入口一致性维护2026-10-28)；本次正常PR合并交付及main入口口径见[第二十八节](GDD/DESIGN_REGISTER.md#二十八本次文档pr合并授权与main入口口径2026-10-28)。其他新素材、原型代码与原始300问归档仍排除，此前各轮“不提交推送／不合并”等文字保留历史范围，不成为后续无限同步授权。

## 唯一文档根目录

本项目根目录 `D:\brush&plow` 是唯一设计文档根目录。复用现有 `design-review/2026-10-26/` 作为来源与审查归档，新建 `GDD/` 管理正式设计；不另建平行的 docs/design 体系。

## 阅读入口

下表的300问、完整对话、确认汇编及审查原件仅保留在本机主目录的`design-review/2026-10-26/`，未上传GitHub；对应来源链接在远端无法打开是既有保留边界，不通过上传原始对话／JSON补齐。题号、消息编号和原来源链接保持，GDD与参考文件可在本分支阅读。

| 用途 | 文件 | 当前性质 |
|---|---|---|
| 正式 GDD 目录、章节状态及依赖 | [GDD_MASTER](GDD/GDD_MASTER.md) | CH01/CH02待审查；CH11-R01初版已审核通过；CH08局部设计中；CH10完整正文未开始 |
| 新版完整制作排期 | [PLAN-R01及R02](GDD/PRODUCTION_PLAN.md) | R02规划已验收；历史Astra审查基线为1979c354，新提交未宣称复核，PR #3未合并 |
| 当前有效两周执行窗口 | [ROLL-R02](GDD/planning/ROLL_R02.md) | UTC+8 10/28—11/10可调整；10/28总投入自报约2—3小时，单任务未计时 |
| 作物动物名录及种养规则设计 | [AGR-01](GDD/planning/AGR_01.md) | 唯一农业养殖设计工作包；A／B／C三段门槛，工作仍待开始 |
| 全部设计工作覆盖与依赖 | [DESIGN-COVERAGE-R01](GDD/planning/DESIGN_COVERAGE_R01.md) | 14个DES条目及AGR引用，保留全文和验收，不是新增系统或全部设计已完成 |
| 公开Demo范围与门槛 | [DEMO-01](GDD/planning/DEMO_01.md) | 待开始；S3验收后独立确认，制作／测试／实际公开分别授权 |
| 第一周六份空间输入成果 | [B01](GDD/planning/W1_B01.md) · [S02](GDD/planning/W1_S02.md) · [P03](GDD/planning/W1_P03.md) · [R04](GDD/planning/W1_R04.md) · [G05](GDD/planning/W1_G05.md) · [H06](GDD/planning/W1_H06.md) | 整理成果均已验收；仅对应局部决定生效，候选与七条缺口不自动关闭 |
| MATRIX首步输入核证 | [MATRIX-M1](GDD/planning/MATRIX_M1.md) | M1已验收，指定17题原证据已核；M2—4未开始，非全名录或完整MATRIX |
| 来源、题号归属、待确认修改及治理规则 | [设计登记表](GDD/DESIGN_REGISTER.md) | 管理记录，不是新玩法批准书 |
| 视觉、关系、家园分区与主角物料 | [参考归档索引](art/reference/2026-10-27/README.md) | 17份物料及本次3份配套记录；附来源／SHA256，V05仅获指定体验效果认可，非冻结规范或正式地图 |
| 300 题定位入口 | 原始选择索引（仅本地：`design-review/2026-10-26/decisions-300.md`） | 原始回答的提取索引，保留不改 |
| 完整题目、选项与用户回答 | 完整对话（仅本地：`design-review/2026-10-26/conversation.md`） | 回查实际决定及上下文 |
| 助手对各题的确认文字 | 确认回复汇编（仅本地：`design-review/2026-10-26/confirmations-300.md`） | 辅助说明；额外扩展不自动成为决定 |
| 结构化题目与回答 | 300 题 JSON（仅本地：`design-review/2026-10-26/_source/decisions-300.json`） | 结构化定位资料 |
| 分享页原始快照 | HTML 快照（仅本地：`design-review/2026-10-26/_source/shared-conversation.html`） | 留存来源 |
| 文字口径、交接规则与缺口 | 一致性审查（仅本地：`design-review/2026-10-26/review.md`） | 审查判断及建议 |
| 玩法、体验、成本及循环建议 | Astra 整体审查（仅本地：`design-review/2026-10-26/system-experience-review.md`） | 2026-10-26；建议未自动获批 |

## 目录结构

```text
D:\brush&plow\
├─ README.md
├─ GDD/
│  ├─ GDD_MASTER.md
│  ├─ DESIGN_REGISTER.md
│  ├─ PRODUCTION_PLAN.md            # R02规划已验收，PR #3未合并main
│  ├─ planning/
│  │  ├─ AGR_01.md
│  │  ├─ DESIGN_COVERAGE_R01.md
│  │  ├─ DEMO_01.md
│  │  ├─ ROLL_R02.md                # 当前有效两周滚动执行窗口
│  │  ├─ W1_B01.md
│  │  ├─ W1_S02.md
│  │  ├─ W1_P03.md
│  │  ├─ W1_R04.md
│  │  ├─ W1_G05.md
│  │  ├─ W1_H06.md
│  │  └─ MATRIX_M1.md               # 仅M1核证，后续未开始
│  ├─ experiences/                  # 首次浇水规格与待审验收建议
│  └─ chapters/
│     ├─ 01-game-overview.md
│     ├─ 02-world-and-narrative.md
│     ├─ 03-loop-time-and-calendar.md
│     ├─ 04-agriculture-and-resources.md
│     ├─ 05-livestock-fishing-and-gathering.md
│     ├─ 06-processing-cooking-and-economy.md
│     ├─ 07-npc-relationships-and-social.md
│     ├─ 08-solar-terms-and-folk-culture.md
│     ├─ 09-revival-and-permanent-color.md
│     ├─ 10-map-scenes-and-space.md
│     ├─ 11-art-animation-audio-and-ui.md
│     ├─ 12-player-inventory-quests-and-usability.md
│     ├─ 13-scope-platform-language-and-constraints.md
│     └─ 14-balance-risks-and-validation.md
├─ art/reference/2026-10-27/        # 17份物料、主角包3份配套记录及索引
└─ design-review/2026-10-26/        # 现有文件全部保留原位
   ├─ decisions-300.md
   ├─ conversation.md
   ├─ confirmations-300.md
   ├─ review.md
   ├─ system-experience-review.md
   └─ _source/
      ├─ decisions-300.json
      └─ shared-conversation.html
```

> 原始 design-review 材料仅在用户本机保留，没有随本次暂停归档上传；上表对应条目是来源位置说明，不是仓库可下载附件。

## 资料关系与使用规则

1. 原始 300 项决定是依据。读取所选选项、用户实际回答及用户明确修订；不能只看助手总结。
2. 两份审查报告提供问题与候选方案，不覆盖原决定。第 20、31、243、256、264、283 题的修改建议均在设计登记表中标为**待确认**。
3. 正式 GDD 逐步整理已确认决定；新建议须有明确人工批准证据，未知内容标为待设计。原始记录和报告均不移动、不改写。
4. 骨架中的栏目不是新增玩法承诺。“正文未开始”也不表示推翻已有决定或要求重选 300 题。
5. 新版设计不继承历史 Demo 的地图、数量、功能、资产规格或开发范围。

## 当前重点与停止点

按第300题，设计工作优先新版世界观、美术与地图。CH01/CH02首轮稿、后续局部人设与节庆方向及CH11-R01已形成；地图仍只有已认可关系、分区、连接方向及验证样例，未形成完整正式地图。CH11下一轮先核对具体参考和验收缺口，再为地图与素材提供可用输入；完整玩法正文、平衡及开发计划随相关成果与接口明确后编写，详见GDD_MASTER，不由本次文档整理新增实施范围。

初始化检查时只发现上述 7 份既有资料，没有既有 README、正式 GDD 或独立世界观、美术规范、地图设计稿，因此没有重复建设或迁移原文件。当前世界观稿直接维护在 CH02；当前17份物料已见 art/reference/2026-10-27/，其中美术、关系与布局参考均非冻结规范或正式地图；V05仅获上述指定体验效果认可，不是正式角色资产定稿。对话末尾提到的附件不在本地这 7 份资料内，不作为已取得的正式设计文件。

**CH11审核状态此前已独立交付。本轮仅同步四份R03相关固定正文及三个必要索引，更新同一草稿PR #3，不合并main。**CH01／CH02／CH10无整章批准；CH11初版已审核通过，内部待定保持。W1／M1等既有正文、原型、素材与原始记录保持。

规划补稿、前六份整理成果与M1核证的验收范围各自保留；具体内容、物种、地图数、时长、数值、硬期限和实施仍按对应决定确认。此前12份路径映射见[第三十三节](GDD/DESIGN_REGISTER.md#三十三10月28日已验收成果收尾同步2026-10-28)，本轮四份全文及当前同步边界见[第三十四节](GDD/DESIGN_REGISTER.md#三十四r03七块规划补充同步2026-10-28)。未获批准的逐日建议不写成执行表；原日期窗口与有限顺序保持，不自动启动M2—4或公开发布。
