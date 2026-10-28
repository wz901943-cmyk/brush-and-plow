# 《晴耕雨画》参考归档 · 2026-10-27

[项目索引](../../../README.md) · [设计登记表](../../../GDD/DESIGN_REGISTER.md) · [CH10](../../../GDD/chapters/10-map-scenes-and-space.md) · [CH11](../../../GDD/chapters/11-art-animation-audio-and-ui.md)

本目录保存既有14份参考原件及本次3张主角PNG，合计17份图像／文档物料；本次另附README、校验清单和导入核对共3份配套记录。新服装与镜头图只确认指定方向；V05已获当前大小、贴地和房屋前后遮挡的有限认可，不等于静态图作为正式资产定稿。既有场景图、关系图、分区图及整理文件的性质不变，均不能据归档推定为最终资产、冻结规范或完整地图；准确范围见设计登记表第十至十三、十六节。

## 原件清单与来源

本次由用户将文件放入本机接收目录后，按提供的 SHA256 核对并原样复制；不调用 Library 传输脚本，不编辑图片或重生成文件。下列 Library 条目 ID 仅用于追溯原交付来源，本次不是 Library 编辑回写。接收目录及其中可能保留的 ZIP 留在本机，不纳入 Git。

| 文件 | 性质 | 来源条目 |
|---|---|---|
| [village-color-stages-v0.1.png](village-color-stages-v0.1.png) | 简化三态场景参考（AI概念） | `libfile_47ca5c6bce80819188baf835e9e07b9d` |
| [village-gameplay-view-v0.1.png](village-gameplay-view-v0.1.png) | 高位俯视斜角游玩视角参考（AI概念） | `libfile_dbaa08a8054481918357aabee3a8df79` |
| [art-direction-v0.1.docx](art-direction-v0.1.docx) | 一页美术方向参考（整理文件） | `libfile_d142a0897ae48191b964ac73ff9b2b3d` |
| [art-direction-v0.1.pdf](art-direction-v0.1.pdf) | 同版PDF | `libfile_f9caa1b343248191b87df1af35e246c3` |
| [art-direction-v0.1-preview.png](art-direction-v0.1-preview.png) | 同版PNG预览 | `libfile_750cf46511388191860cd391d58426f6` |
| [village-relationships-v0.1.png](village-relationships-v0.1.png) | 沿河村庄关系草案（关系提案） | `libfile_54583bec79a8819181d36603eabb7c64` |
| [village-relationships-v0.1.pdf](village-relationships-v0.1.pdf) | 同版PDF | `libfile_ba6343dbebdc8191b12a2e36de547289` |
| [village-local-layout-v0.1.png](village-local-layout-v0.1.png) | 局部布局草图（初步位置与通路参考） | 用户本机交付；D-M002 |
| [village-local-layout-v0.1.pdf](village-local-layout-v0.1.pdf) | 同版PDF | 用户本机交付；D-M002 |
| [homestead-functions-v0.1.png](homestead-functions-v0.1.png) | 家园功能需求清单（功能与未定事项参考） | 用户本机交付；D-M003—D-M005 |
| [homestead-zoning-v0.1.png](homestead-zoning-v0.1.png) | 家园功能分区草图（功能关系，非实际尺寸） | 用户本机交付；D-M003—D-M005 |
| [homestead-functions-zoning-v0.1.pdf](homestead-functions-zoning-v0.1.pdf) | 同版清单与分区合版PDF | 用户本机交付；D-M003—D-M005 |
| [region-entrances-v0.1.png](region-entrances-v0.1.png) | 批准前绘制的区域与出入口候选图，非最终地图 | 用户下载ZIP后本机提取；D-M006／D-M007仅确认两项合图 |
| [region-entrances-v0.1.pdf](region-entrances-v0.1.pdf) | 同版PDF，保留生成时的候选状态文字 | 用户下载ZIP后本机提取；D-M006／D-M007 |
| [lu-zhiqing-pink-skirt-v0.4.png](lu-zhiqing-static-prototype-v0.1/lu-zhiqing-pink-skirt-v0.4.png) | D-A004已认可服装方向参考 | `libfile_f37d4205d0508191b544214f08d0b8de`，Library版本3；本机原件归档 |
| [lu-zhiqing-camera-comparison-v0.3.png](lu-zhiqing-static-prototype-v0.1/lu-zhiqing-camera-comparison-v0.3.png) | D-A005只采用最新v0.3右图较低视角方向 | `libfile_4d0ca77dd9d48191912d02c8fe3fd30b`，Library版本2；本机原件归档 |
| [lu-zhiqing-static-v0.1.png](lu-zhiqing-static-prototype-v0.1/lu-zhiqing-static-v0.1.png) | 透明静态候选，V05当前大小、贴地及遮挡获有限认可，非正式资产 | 原交付包，未提供独立Library ID，不猜造；认可边界见V-P002 |

本次从根工作区的同名参考子目录原样复制6文件至 `lu-zhiqing-static-prototype-v0.1/`。[包内说明](lu-zhiqing-static-prototype-v0.1/README.txt)、[SHA256清单](lu-zhiqing-static-prototype-v0.1/SHA256SUMS.txt)、[原导入核对记录](lu-zhiqing-static-prototype-v0.1/IMPORT_VERIFICATION.json)保留原字节；包内说明反映生成时状态，后续V05有限验证见设计登记表V-P002。本轮核对了清单、实际文件哈希及RGBA透明通道，查看了静态图；没有重绘或修边，也未重跑工程测试。原ZIP、工程日志和运行截图未复制到这里。

家园功能分区原交付包为 `homestead-zoning-v0.1.zip`，Library条目 `libfile_e656aaa6989481918e9c7535aa7391d2`；本机以三份已交付原件完成校验归档，不重新下载或上传ZIP。本次区域入口原件从用户默认下载目录的 `region-entrances-v0.1.zip` 安全提取并核验；原ZIP与接收文件保留本机，不纳入Git。

## 已认可范围与限制

- **D-A001：三态场景风格参考。**认可简约深棕线稿、柔和配色、现代生活可辨识，以及线稿／淡彩／浓彩作为初版场景风格方向。具体镜头、布局、色值及图中逐件设施交互未批准。
- **D-A002：历史视角与相对比例参考。**当时认可高位俯视斜角及角色／建筑相对比例；当前镜头方向由D-A005最新v0.3右图的较低斜视替代，原图保留作历史与比例参照。精确角度、缩放、像素尺寸、实际碰撞、行走与遮挡仍需验证；图中人物造型、五官及服装为占位，不是陆芷清最终设计。
- **D-A003：一页美术参考交付。**DOCX、PDF、PNG预览按原件归档；其中线稿复用、色层组织等是建议流程，未验证实现，不因归档变成强制制作规范。
- **D-A004／D-A005：现行主角与较低视角。**新服装及最新v0.3右图方向已获认可，旧默认口径按后续决定替代。两张参考与静态候选已归档；后续V-P002仅确认当前大小、脚底贴地、房屋前后遮挡与试用水声，不冻结正式尺寸、机位、音效参数或新地图布局。该次归档最初仅本地保存；2026-10-28经用户另行允许，这3张PNG及3份配套记录随文档历史发布，其他新素材不因此获上传授权。
- **D-M001：沿河高层关系。**认可家园、独立祖辈住所与日常集市的近邻联系、农田近家园，以及生产和其他生活节点沿河展开。分组不等于场景数；位置、距离、桥数、河流方向、逐点开场状态与解锁条件未定。稻作、蚕桑、茶、油料保留；工坊由村庄或手艺人经营，不属于主角独占，不默认采用待确认的产业收敛。
- **D-M002：局部布局初步方向。**仅认可家园、祖辈家、集市三处同侧河岸、弯路串联、农田近家及独立住宅。尺寸、位置距离、建筑形状、设施数量、镜头参数、实际通行碰撞遮挡仍待验证；不视为正式地图或完整章节批准，不做灰盒。
- **D-M003：养殖空间方向。**养殖在紧邻家园的独立农场生产区；动物种类、数量、设施、面积与开放阶段未定，不从旧庭院继承配置。
- **D-M004：鱼塘空间方向。**鱼塘在村庄独立水域；不默认成为主角私产或私家庭院鱼塘，位置、设施及阶段未定。
- **D-M005：总体功能分区。**认可住宅室内休息／起居／厨房、庭院生活／会客／园艺／自由布置、家旁固定农业区域，以及村庄／手艺人经营的传统工坊。房屋扩建、庭院可用范围、农业区域解锁分别规划；具体先后、条件、房间形状和图中大小位置线路未定。家用手作工作台及独立仓库建筑不是强制要求；不冻结地图，不改灰盒。
- **D-M006：种植与养殖合图。**种植和养殖共用一张家旁农场地图，内部再分区；生活庭院仍独立。面积、设施、内部分界、确切出口和阶段未定。
- **D-M007：鱼塘、河道、荷塘合图。**三者共用一张村庄水域地图；水域产权、可航范围、码头配对、船路与费用等未定。
- 区域入口原图中的两项合图“待确认”文字由D-M006／D-M007更新；原件保留不改。H1／V1等其他候选配对与示意布局仍未定，不能视为全图定稿。Q35独立区域切换、Q36步行／自行车／乌篷船且无直接传送继续有效。
- 2026-10-27归档阶段只同步参考，不替换布局或开展制作，当时CH10／CH11正文未开始。CH11-R01初版现已审核通过，内部候选／待定／待验证保持，CH10正式布局仍未定；归档本身不构成整章批准，CH11后续审核另记，不代表素材定稿。
- 关系图页脚“未同步仓库”描述其生成时状态；当前归档状态以本索引、登记表和 Git 提交记录为准，原图不改。

## 待设计与待验证

精确镜头与技术尺寸、角色最终造型、线宽色值、图层与导出方案、碰撞通行遮挡、具体地图布局及逐节点状态仍未定。除两项合图外，其他区域数量、候选入口配对、交通适用区域、船路与费用仍未定。家园具体面积、动物种类数量、设施清单、房间形状、开场与解锁顺序也未定，当前灰盒临时尺寸不作为规划限制。原有 T-W001—005、T-N001 和六项 Astra 待确认建议保持原状态。现有“基本生活照常、部分内容待恢复”的方向继续有效，图中逐点建议不替代设施清单设计。

## 2026-10-28本地可用性与待归档来源

本轮只更新索引和CH11-R01，未复制、生成或重新归档图片、动画、音频。上表17份物料的哈希均重新匹配；下列根工作树或云端来源不计入这17份文档工作树归档物料。

| 来源 | 实际本机位置／已知说明 | 当前可用性与范围 |
|---|---|---|
| 四向静态v0.3，新眼型与背面遮耳 | 根工作树 `D:\brush&plow\art\reference\2026-10-27\lu-zhiqing-four-directions-v0.3\`；本轮查看原PNG，并核对清单的3个载荷 | 根工作树存在且清单匹配，文档工作树未归档此包；作为当前眼型对照，静态朝向不等于完整动画 |
| 柔和正背行走v0.4 | 根工作树 `D:\brush&plow\art\reference\2026-10-27\lu-front-back-walk-soft-v0.4\`；清单19个载荷匹配 | 根工作树存在，文档工作树未归档；V08只验证正背，动静色差与轻微形体差异保留，正式标准未定 |
| 历史正面带摆臂v0.3 | 根工作树 `D:\brush&plow\art\reference\2026-10-27\lu-front-walk-selected-v0.3\`；清单12个载荷匹配 | 历史对照保留；不替代V08选定的柔和正背版本，不将包内“未接入”阶段说明当成后续工程状态 |
| 云端左向v0.4 | 本轮摘要：用户口头认可先保留，仍有残余滑步 | 有限检查未定位可核验本地原件；具体来源ID／文件名待补，不宣称已归档或已接入 |
| 云端右向v0.2 | 本轮摘要：地面24预览px/s效果认可 | 缺少可核验本地原件；该值只描述预览，不冻结游戏速度或步频 |
| 端午三幅概念试案 | 本轮摘要：同尺寸独立画幅；全村包粽子／搬竹篮旁有孩子玩耍／转头眯眼开心笑 | 未定位可核验本地原件，不能核实同尺寸或宣称归档完成；是分镜候选，村民、场地及正式插图未定，略修长比例不覆盖角色规范 |

本地核查限项目两处参考目录及接收目录的相关文件名，不声称全盘不存在这些文件。根工作树来源仅用上表代码路径说明可用位置，不制造指向未归档文件的可移植链接，也不把云端路径当Windows路径。当前服装图v0.4沿用服装认可范围；眼型按四向静态v0.3的新参考对照，旧图中不同眼型不回写成当前规范。规范与下一轮验收见[CH11-R01](../../../GDD/chapters/11-art-animation-audio-and-ui.md#初版规范正文ch11-r01)。

上述2026-10-27归档阶段“完整正文未开始”等文字保留当时范围；CH11-R01初版审核通过及本次状态发布授权见[登记表第二十九节](../../../GDD/DESIGN_REGISTER.md#二十九ch11-r01初版审核通过2026-10-28本地同步)，内部候选与缺口不因此通过，非整套素材生产完成。本次只交付状态与必要索引，不上传新素材、原始对话或原始300问JSON。

## SHA256

| 原件文件 | SHA256 |
|---|---|
| village-color-stages-v0.1.png | `12ad1b09004f6e3f726e9b5476b82d95e644ab94f11dbc244753455cfa37459e` |
| village-gameplay-view-v0.1.png | `a40bb65025c1a84e2bb669068f5885875056ed3264adcbe7ec1f4dbdb83995e1` |
| art-direction-v0.1.docx | `92fa8762897559969420cc171f1b9c313389c111add9b319a2acac8dcc0de722` |
| art-direction-v0.1.pdf | `e033857eb426d95138f4f988d9b2eb0c60071c71296ba19dca20272147f55062` |
| art-direction-v0.1-preview.png | `11fb0188fb1337433644cd4668c3beed8f1ef56201de2ea45cf8243c69f0204a` |
| village-relationships-v0.1.png | `7e8819dd6181150b4eb82f31eec57368d8092d875539633e2d62a0fce91fcbae` |
| village-relationships-v0.1.pdf | `c41efc6e70dfaabb89b4b8e97e793dd6a77e3ddd4ab9e911e21506ff30cafb83` |
| village-local-layout-v0.1.png | `b519792cfbda55be07587d57f377f0bb2b066e970827a4febf727c30bfe77381` |
| village-local-layout-v0.1.pdf | `caea5af52b5f9d6d7bf66a0485a4137a9e7da49bd182e7eda497d0fdafcac7b2` |
| homestead-functions-zoning-v0.1.pdf | `6e5967cf6c721fe006172aff39cca7d32eda66854930ba05afc0c5acd92e5e02` |
| homestead-functions-v0.1.png | `6bb73b184bdd5c9a8c0b78e47c2be61f93915a5d7c48906416e090f545f1033b` |
| homestead-zoning-v0.1.png | `79d0a8f3ab50a9894980ad09ab6d3fd11ae2b9f51a59600f951220c24aee5c6f` |
| region-entrances-v0.1.png | `3a8392a629acadffd167ad1a1d294936c792ba68873bfde822df7ce4d3df0c35` |
| region-entrances-v0.1.pdf | `39d346079197633f6d797f61299acf52678e3dd8d8443b7f89f8057a974d111e` |
| lu-zhiqing-static-prototype-v0.1/lu-zhiqing-pink-skirt-v0.4.png | `4877fba5369c8ba421b85e9335530959b5540c9f927460f3b9f23faa2aeb22dd` |
| lu-zhiqing-static-prototype-v0.1/lu-zhiqing-camera-comparison-v0.3.png | `72768c9ac26c50419c1556328c6911a7d94f0ed0f7277cce389ad43825fbdc6c` |
| lu-zhiqing-static-prototype-v0.1/lu-zhiqing-static-v0.1.png | `52c6f18b4a3aaa0026442b6fa9e9a029dc75596213c5719f43b6aa8a74c06472` |
