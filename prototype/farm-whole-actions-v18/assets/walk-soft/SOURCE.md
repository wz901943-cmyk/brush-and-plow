# 柔和配色正背行走 v0.4 来源

用户下载并认可的包：`lu-front-back-walk-soft-v0.4-package.zip`。原 ZIP 保留，安全解包检查绝对路径、父路径穿越、盘符、符号链接及目标目录范围，全部清单载荷通过 SHA256。运行只使用 down／up 各六张已选 PNG，不重新从网格拆图。

- ZIP：`3145d7cb029de56f725080ead25e564a0402adbbf5a4d2adcd6703b42a0d3fec`
- front-source-grid.png：`dd2e5893abdc9b805e2fad7cc78d390a00a6fbb7b1bfbb3010f4e5bd17a1a878`
- back-source-grid.png：`31a7d89bf94fa7e04e041ff04a16c056d1404c20ac08cc06badd04e69077dc3e`
- 完整输入：`art/reference/2026-10-27/lu-front-back-walk-soft-v0.4/`

已实际查看运行 PNG 和认可对比 GIF 的不同相位，采用中间两组 Front softer／Back softer；旧亮色、未调色旧背面和固定上半身实验均未作为运行帧。十二帧及 `animation.json` 按字节复制，哈希逐项核对，没有再生成、调色、缩放重编码或修动作。

原 PNG 均为 300×500 RGBA，alpha≥128 框与 JSON 重新核验一致：down 合并框 `(9,5)–(293,489)`，up 合并框 `(14,7)–(289,489)`。每方向都用整套固定锚点 `(150,485)` 和共同 `72/484` 缩放，两方向倍率均为 1；未使用可选 1.0125786 背面归一化。原 JSON 的选定预览 scale 1 与可选系数未重复叠加，未逐帧挪动或归一化包围框。

原节奏完整保留：130／120／130／120／130／130ms，760ms 一轮。包内 QA 和 README 明确前期柔和配色处理并非逐像素只改颜色，当前交付 PNG 已由用户认可；本轮不回改这些图，也不将轻微动作差异擅自抹平。

闲置正背和左右继续用 `assets/heroine` 的已认可四向静态 v0.3，因此动静间仍可能有轻微色差。此处只是原型素材接入，不宣称最终量产动画。音效04来源独立见 `assets/audio/SOURCE.md`，不以其 CC0 许可推定人物素材许可。
