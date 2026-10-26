# 《晴耕雨画》设计文档总索引

英文名：Brush & Plow。初始化日期：2026-10-26。更新日期：2026-10-27。

**当前交付：CH01-R01 定位与核心体验稿、CH02-R01 世界观稿，均待人工审查。其余12章仍为未开始的骨架。D-W001 当代设施方向及 P-V001 核心体验与支柱、P-W001 沿河多节点空间方向、P-W002 开场状态 A 已获确认；本轮另有 D-W004 所列13项逐段确认及 D-N001 伴侣偶尔自主协助经营的局部修订；整章及其余提案未批准。**

## 唯一文档根目录

本项目根目录 `D:\brush&plow` 是唯一设计文档根目录。复用现有 `design-review/2026-10-26/` 作为来源与审查归档，新建 `GDD/` 管理正式设计；不另建平行的 docs/design 体系。

## 阅读入口

| 用途 | 文件 | 当前性质 |
|---|---|---|
| 正式 GDD 目录、章节状态及依赖 | [GDD_MASTER](GDD/GDD_MASTER.md) | CH01/CH02 待审查，其余正文未开始 |
| 来源、题号归属、待确认修改及治理规则 | [设计登记表](GDD/DESIGN_REGISTER.md) | 管理记录，不是新玩法批准书 |
| 300 题定位入口 | [原始选择索引](design-review/2026-10-26/decisions-300.md) | 原始回答的提取索引，保留不改 |
| 完整题目、选项与用户回答 | [完整对话](design-review/2026-10-26/conversation.md) | 回查实际决定及上下文 |
| 助手对各题的确认文字 | [确认回复汇编](design-review/2026-10-26/confirmations-300.md) | 辅助说明；额外扩展不自动成为决定 |
| 结构化题目与回答 | [300 题 JSON](design-review/2026-10-26/_source/decisions-300.json) | 结构化定位资料 |
| 分享页原始快照 | [HTML 快照](design-review/2026-10-26/_source/shared-conversation.html) | 留存来源 |
| 文字口径、交接规则与缺口 | [一致性审查](design-review/2026-10-26/review.md) | 审查判断及建议 |
| 玩法、体验、成本及循环建议 | [Astra 整体审查](design-review/2026-10-26/system-experience-review.md) | 2026-10-26；建议未自动获批 |

## 目录结构

```text
D:\brush&plow\
├─ README.md
├─ GDD/
│  ├─ GDD_MASTER.md
│  ├─ DESIGN_REGISTER.md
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

## 资料关系与使用规则

1. 原始 300 项决定是依据。读取所选选项、用户实际回答及用户明确修订；不能只看助手总结。
2. 两份审查报告提供问题与候选方案，不覆盖原决定。第 20、31、243、256、264、283 题的修改建议均在设计登记表中标为**待确认**。
3. 正式 GDD 逐步整理已确认决定；新建议须有明确人工批准证据，未知内容标为待设计。原始记录和报告均不移动、不改写。
4. 骨架中的栏目不是新增玩法承诺。“正文未开始”也不表示推翻已有决定或要求重选 300 题。
5. 新版设计不继承历史 Demo 的地图、数量、功能、资产规格或开发范围。

## 当前重点与停止点

按第 300 题，下一阶段重点是新版世界观、美术与地图。CH01/CH02 首轮稿已形成；美术视觉方向、地图概念结构随后按必要输入及人工审查结果推进。完整玩法正文、平衡数值及开发计划在相关成果明确后再编写，详见 GDD_MASTER。

初始化检查时只发现上述 7 份既有资料，没有既有 README、正式 GDD 或独立世界观、美术规范、地图设计稿，因此没有重复建设或迁移原文件。当前世界观稿直接维护在 CH02；尚未产生独立美术规范或地图设计稿。对话末尾提到的附件不在本地这 7 份资料内，不作为已取得的正式设计文件。

**本轮两章审查稿交付后停止，等待人工审查与批准；不自动推进其他章节、美术地图制作或代码开发。**
