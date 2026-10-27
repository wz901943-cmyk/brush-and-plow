# 《晴耕雨画》设计文档总索引

英文名：Brush & Plow。初始化日期：2026-10-26。更新日期：2026-10-27。

## 当前进度与分支入口（2026-10-27）

最新GDD、设计决定和参考索引维护在 **main**，入口为 [GDD_MASTER](GDD/GDD_MASTER.md)。三个可独立启动的占位原型已备份到私有 `prototype/local-passage-20261027` 分支，未合并main、未创建PR；原型分支内的GDD是继承的旧快照，最新设计以main为准。

| 原型 | 分支入口 | 当前范围 |
|---|---|---|
| V1 局部通行 | [README](https://github.com/wz901943-cmyk/brush-and-plow/blob/prototype/local-passage-20261027/prototype/local-passage/README.md) | 家园—祖辈家—集市通路、占位碰撞与镜头 |
| V2 家园空间 | [README](https://github.com/wz901943-cmyk/brush-and-plow/blob/prototype/local-passage-20261027/prototype/homestead-space-v02/README.md) | 生活庭院、种养分区与空间尺度候选 |
| V3 区域切换 | [README](https://github.com/wz901943-cmyk/brush-and-plow/blob/prototype/local-passage-20261027/prototype/region-transition-v03/README.md) | 庭院↔村庄一对候选出口，含免松键版 |

用户已初步认可三版整体体验，认可范围与既有测试结果见[验证补记 V-P001](GDD/DESIGN_REGISTER.md#十四占位原型有限验证与用户体验补记2026-10-27)。这不冻结正式尺寸、参数或美术规范。以下保留设计正文状态及各次归档阶段记录；其中“只归档、不开发”等表述指当时范围。本轮只同步文档状态，不重跑测试或授权后续自动实现、推送、合并。

**当前交付：CH01-R01、CH02-R01 仍待人工审查；CH10／CH11 已归档十四份视觉、关系、家园分区与区域入口参考，完整正文仍未开始；其余10章正文未开始。认可范围见登记表 D-A001、D-A002、D-M001—D-M007；D-A003 为一页参考整理交付，均不构成整章批准。既有确认范围保持。**

## 唯一文档根目录

本项目根目录 `D:\brush&plow` 是唯一设计文档根目录。复用现有 `design-review/2026-10-26/` 作为来源与审查归档，新建 `GDD/` 管理正式设计；不另建平行的 docs/design 体系。

## 阅读入口

| 用途 | 文件 | 当前性质 |
|---|---|---|
| 正式 GDD 目录、章节状态及依赖 | [GDD_MASTER](GDD/GDD_MASTER.md) | CH01/CH02 待审查；CH10/CH11 参考已归档，完整正文未开始 |
| 来源、题号归属、待确认修改及治理规则 | [设计登记表](GDD/DESIGN_REGISTER.md) | 管理记录，不是新玩法批准书 |
| 视觉、沿河关系、家园分区与区域入口原件 | [参考归档索引](art/reference/2026-10-27/README.md) | 14份原件、来源与SHA256；局部方向认可，非冻结规范或正式地图 |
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
├─ art/reference/2026-10-27/        # 十四份参考原件及最小索引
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

按第 300 题，下一阶段重点是新版世界观、美术与地图。CH01/CH02 首轮稿已形成；此前场景、沿河关系、局部布局及家园分区参考保留，本次仅追加区域与出入口连接图及两项合图认可记录，保留独立区域切换规则，不实现切换或开展完整正文、技术验证。完整玩法正文、平衡数值及开发计划在相关成果明确后再编写，详见 GDD_MASTER。

初始化检查时只发现上述 7 份既有资料，没有既有 README、正式 GDD 或独立世界观、美术规范、地图设计稿，因此没有重复建设或迁移原文件。当前世界观稿直接维护在 CH02；当前十四份参考已见 art/reference/2026-10-27/，其中美术参考、关系、家园分区与区域入口资料均非冻结规范或正式地图布局。对话末尾提到的附件不在本地这 7 份资料内，不作为已取得的正式设计文件。

**本次区域入口参考归档与必要记录同步后停止；CH01／CH02 及 CH10／CH11 均无整章批准，不自动推进完整正文、美术地图制作、Godot 技术验证或代码开发。**
