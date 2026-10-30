# 水声候选 04 · 试用素材来源

作者：derjuli。作品：[Watering the garden](https://freesound.org/people/derjuli/sounds/467227/)，Freesound ID 467227。[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)；本轮实际核查来源页的作者、名称和许可。用户选定的是这段候选的音色，未因“花园水管”名称替换成其他声音。

用户下载包 `晴耕雨画_选定04_花园水管.zip` 保留在下载位置；SHA256：

`03abc01f2f5299affdbeabf6da284d86b09137597c8aa2f4facab42f478f2360`

安全解包并逐项核对 `SHA256SUMS.txt`。原始 6 秒 `04_花园水管.wav`、来源说明、`provenance.json`、清单与核验记录归档在仓库：

`art/reference/2026-10-27/watering-audio-04-v0.1/`

候选 WAV SHA256：

`d6498655e38c07a36482218ad58882f76f371a94ffbda7fb937bb13a8cfcb9c1`

该候选由来源 HQ MP3 预览的 14–20 秒派生，包内记录了响度处理和边缘淡化；它不是原作者无损 WAV。原始候选字节未改动。

## 游戏内剪辑

运行文件 `watering-04-trial-v01.wav`：48 kHz、立体声、PCM16、0.700 秒。取候选 2.00–2.70 秒，即原预览 16.00–16.70 秒。使用升余弦 70 毫秒淡入、140 毫秒淡出；文件增益 0 dB、运行时 -2 dB，不变速、不变调、不添加合成声。首尾帧均为零，文件无削波。处理参数详见同目录 `trial-processing.json`。

试用 WAV SHA256：

`108e33e061c1586146f13793f6f623199a0a76eb751335ea9e65020345beefad`

动作 0.16 秒开始声音，0.34 秒首次土壤变湿，声音于 0.86 秒结束，0.90 秒动作结束。单声部、不循环；取消时 35 毫秒淡出。以上均为可调试用参数，不是正式设计规格。

原程序声 `scripts/water_audio.gd` 原样保留，可用 `launch.cmd -ProceduralAudio` 对照。`evidence/selected-04-runtime-mix.wav` 是这轮真实窗口的引擎混音录音，可直接试听；关联分析见 `evidence/audio04-integration/mix-analysis.json`。助手未直接进行听觉判断；用户已实机认可当前集成水声，范围见工程 `TEST_RESULTS.md`，不作为最终音频规格冻结。
