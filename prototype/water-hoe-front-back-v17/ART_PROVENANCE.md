# 素材来源与接入边界

本轮不调用生成器、不重新绘制。来源为用户下载的 `lu-zhiqing-front-back-farming-cloud-v0.1.zip`，原 ZIP 保留。

- ZIP：14,461,794 bytes。
- SHA256：`dc3d8473ea74caf756de65da14873b4ea03bbba58da5d4cd532d4961746b12e5`。
- 对应云端源包：`libfile_6bbdb99d29848191a75318caf2df13c2` v0；原离线总览不冒充本机引擎证据。
- 安全解包 54 文件，53 条校验通过。解包原件放在本候选 `.local-data/source-package-v01`，不重复复制大图集/视频到运行资源。
- 仅复制四组各 6 张最终透明 PNG 到 `assets/front-back`，字节保持不变。源 manifest 原件在 `source/cloud-manifest.json`，窄适配数据在 `source/front-back.json`。
- 云端 manifest 的 `uniform_action_scale` 记录之前已完成的处理；运行只用最终 PNG 的 `72/485`，不再应用该加工系数。
- V15 已认可 B 帧集和 V16 侧向图及其参数分别复用到 `assets/walk-b` / `assets/actions`，均核对原哈希。V16 原 player 仅复制为 `scripts/side_player.gd`，新增正背适配在 `scripts/player.gd`。原工程未改。
- 本轮产出的 `front-back-engine-check.png` 为实际 Godot 渲染静帧核查板，非新生成美术、非完整循环视频。

目标仍是默认粉卫衣、白裙、深棕双辫及原认可视角的整人动作试样；轻微轮廓差异保留，不将候选宣称最终资产。
