# 《晴耕雨画》设计文档总索引

英文名：Brush & Plow。初始化日期：2026-10-26。更新日期：2026-10-27。

## 当前分支与最新设计入口（2026-10-27）

本分支 `prototype/local-passage-20261027` 保存三个可独立启动的占位原型，已备份至私有仓库，未合并main、未创建PR。**本分支内GDD及下方设计索引是继承的旧快照，最新设计依据请读取main的[GDD_MASTER](https://github.com/wz901943-cmyk/brush-and-plow/blob/main/GDD/GDD_MASTER.md)和[设计登记表](https://github.com/wz901943-cmyk/brush-and-plow/blob/main/GDD/DESIGN_REGISTER.md)。**本轮不全量同步GDD，以免把原型快照误当当前基线。

| 原型 | 启动与说明 | 当前体验状态 |
|---|---|---|
| V1 局部通行 | [README](prototype/local-passage/README.md) | 整体感觉初步认可，院子大小后定 |
| V2 家园空间 | [README](prototype/homestead-space-v02/README.md) | 候选空间整体感觉初步认可，尺寸与布局未冻结 |
| V3 区域切换 | [README](prototype/region-transition-v03/README.md) | 用户已体验认可最终免松键版，具体参数未冻结 |

各版已跑测试和限制见各目录TEST_RESULTS；本次只同步文档，不重新运行测试或改代码，不授予后续自动推送、合并或新实现权限。

## 继承的设计文档快照（以下历史内容保留）

**当前交付：CH01-R01、CH02-R01 仍待人工审查；CH10／CH11 已归档九份视觉与关系参考（含本次局部草图），完整正文仍未开始；其余10章正文未开始。认可范围见登记表 D-A001、D-A002、D-M001、D-M002；D-A003 为一页参考整理交付，均不构成整章批准。既有确认范围保持。**

## 唯一文档根目录

本项目根目录 `D:\brush&plow` 是唯一设计文档根目录。复用现有 `design-review/2026-10-26/` 作为来源与审查归档，新建 `GDD/` 管理正式设计；不另建平行的 docs/design 体系。

## 阅读入口

| 用途 | 文件 | 当前性质 |
|---|---|---|
| 正式 GDD 目录、章节状态及依赖 | [GDD_MASTER](GDD/GDD_MASTER.md) | CH01/CH02 待审查；CH10/CH11 参考已归档，完整正文未开始 |
| 来源、题号归属、待确认修改及治理规则 | [设计登记表](GDD/DESIGN_REGISTER.md) | 管理记录，不是新玩法批准书 |
| 本轮视觉参考与沿河关系原件 | [参考归档索引](art/reference/2026-10-27/README.md) | 9份原件、来源与SHA256；局部方向认可，非冻结规范或正式地图 |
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
├─ art/reference/2026-10-27/        # 九份参考原件及最小索引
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

按第 300 题，下一阶段重点是新版世界观、美术与地图。CH01/CH02 首轮稿已形成；本次仅归档已获局部认可的场景风格、视角比例、一页美术参考、沿河关系草案及局部布局草图，完整美术／地图正文和技术验证尚未开展。完整玩法正文、平衡数值及开发计划在相关成果明确后再编写，详见 GDD_MASTER。

初始化检查时只发现上述 7 份既有资料，没有既有 README、正式 GDD 或独立世界观、美术规范、地图设计稿，因此没有重复建设或迁移原文件。当前世界观稿直接维护在 CH02；当前九份参考已见 art/reference/2026-10-27/，其中一页美术参考与关系草案均非冻结美术规范或正式地图布局。对话末尾提到的附件不在本地这 7 份资料内，不作为已取得的正式设计文件。

**本次参考归档与必要记录同步后停止；CH01／CH02 及 CH10／CH11 均无整章批准，不自动推进完整正文、美术地图制作、Godot 技术验证或代码开发。**
