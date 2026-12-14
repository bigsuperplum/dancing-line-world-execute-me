# world.execute(me); — 素材与节奏来源

当前第十四版以用户现有工程为基础，继续参考指定同人PV [BV1g1DbYYEVr](https://www.bilibili.com/video/BV1g1DbYYEVr)，将意象落实为实体障碍与原生3D叙事舞台，原语言计数使用独立复核时刻。参考和实看范围见[第十四版参考](../../reports/world_execute_v14/REFERENCE_TIMING.md)，对象对应见[意象覆盖](../../reports/world_execute_v14/IMAGERY_COVERAGE.md)，当前设计见[SONG_DESIGN.md](SONG_DESIGN.md)。不把指定PV误称为已核实的Mili官方MV，不把原创机械装置说成视频模型。全文349个逐词歌词仍删除；仅保留场景需要的短状态、计数、地面进度与片尾标题。

官方关卡实机用于学习清晰路面、门框/边界、章节光色与皇冠的地面呈现，来源与局限写在参考报告；旧[第九版空间参考](../../reports/world_execute_v9/REFERENCE.md)、[第七版All About Us参考](../../reports/world_execute_v7/ALL_ABOUT_US_REFERENCE.md)保留为历史。用户已确认使用Caviar Dreams；中文与多语言用现有MiSans，韩文넷/한국어另附[本地Noto子集](fonts/README.md)，遵循[SIL OFL](fonts/OFL-Noto.txt)。音频、采音证据与原代码许可保持以下记录。

## 官方音频

- 曲名：`world.execute(me);`
- 演出者：Mili
- 版本：**Miracle Milk 原版**；不是 2022 年 `Key Ingredient ver.` 钢琴重编版。
- [Mili 官方专辑介绍](https://projectmili.com/miracle-milk)：2016 年 10 月 12 日发行，曲目 11。
- [Mili 官方 MV](https://www.youtube.com/watch?v=ESx_hy1n7HA)。
- 下载来源：[osu! Featured Artist — Mili](https://osu.ppy.sh/beatmaps/artists/331)，`Miracle Milk` 专辑，曲目 ID `8184`。
- [官方公开 .osz 下载包](https://assets.ppy.sh/artists/331/Miracle%20Milk/Mili%20-%20world.execute(me)%3B.osz)。
- 下载日期：**2026-10-22（Asia/Shanghai）**。

原始下载包保存在 `.tools/source/world-execute.osz`。该 ZIP 格式包包含：

| 包内文件 | 字节数 | 本工程路径 |
| --- | ---: | --- |
| `audio.mp3` | 5,097,683 | `Levels/WorldExecuteMe/audio.mp3` |
| `Mili - world.execute(me);.osu` | 895 | `Levels/WorldExecuteMe/source.osu` |

音频未重新编码。使用本机 FFprobe 实测：**212.362449 秒（3:32.362449）**，MP3、44,100 Hz、双声道、192 kbps。osu! 官方曲目元数据显示长度 `3:32`。

## 官方定时模板

`source.osu` 是 osu! 官方下载包附带的**空白定时模板**，不是 Mapperatorinator 的生成结果，也不是任何社区谱师的完整谱面。其 `[HitObjects]` 为空，物件数为 **0**。

唯一的 `[TimingPoints]` 记录为：

```text
213,461.538461538462,4,0,0,100,1,0
```

对应首拍偏移 **213 ms**、每拍 **461.538461538462 ms**、**130 BPM**、**4/4**。后续生成流程可将它作为同步参考；正式关卡转向事件的来源应在生成产物或生成报告中另外说明。

## 正式 AI 节奏

`generated.osu` 是本任务实际运行 Mapperatorinator 得到的原始 AI 谱面；当前 `chart.json` 是人声优先、适量简化后的玩法数据，409 个原音头仍完整保留来源审计，未全部作为独立转向。

- 框架：Godot Line commit `ba7e9da4f42b29a5e310f0ee45a514f201998c18`。
- 生成器：Mapperatorinator commit `0e2b0e387aab4b35c64b0b11b12d47578dea7587`。
- 模型：`OliBomby/Mapperatorinator-v32/gamemode=0`，revision `74f22583400d259bf424819e11027c17933efe54`。
- 模型权重 SHA-256：`dc60cf15609a1e93bf2280b360f00ba30b833c8e95d088db21babe44e1c4d6e9`（已与官方记录核对）。
- 参数：difficulty `3.0`、year `2023`、seed `20261022`、`in_context=[TIMING]`、`output_type=[MAP]`、`generate_positions=false`。
- 执行环境：Python 3.10.20、PyTorch 2.10.0 + CUDA 13.0、RTX 5060 Laptop。
- 原始输出含 409 个唯一非 spinner 音头和 3 个 spinner。第一版按 220 ms 间隔筛掉 6 个音头，403 点保存在 `chart_v1_backup.json`；第三版恢复全部 409 个音头的来源映射，spinner 不作为转向。
- 全曲 212362 ms。第三版 799 次转向、实际最短间隔 47 ms；各转弯来源见 `turn_events`。
- `generated.osu` SHA-256：`304ab0adf1fd7ea0053488bd2e0a3471748c3ecba47267b0dcb2a01a93c76803`。

完整真实调用命令与来源标记见 `chart.json` 的 metadata。

## 第三版人声音节与参考

第三版（2026-10-23）实际重新分析 Demucs 分离的人声，并交叉使用英语字符 CTC、多语言音素 CTC、声学重新起音。684 个人声候选全部入谱；原始 Mapper 409 音头全部映射，共生成 799 个转弯（390 vocal、292 both、117 未匹配人声的 Mapper 转弯）。旧版 659 点和原报告分别保存在 `chart_v2_backup.json`、`vocal_events_v2_backup.json`。

音节候选不因低置信度或短间隔被删除。479 个歌词发音核、64 个补充音素核、141 个未转录重新起音均记录证据。第三版当时记录 594 个候选需听辨，315 个声学峰没有独立音节证据；第四版待听辨数更新为 595，见下文。候选保留率不能证明演唱中每个音节都采齐。当前完整分析见 `VOCAL_ANALYSIS.md` 与 `vocal_events.json`。

英语 CTC 使用 `facebook/wav2vec2-base-960h`，revision `22aad52d435eb6dbaf354bdad9b0da84ce7d6156`；音素 CTC 使用 `facebook/wav2vec2-lv-60-espeak-cv-ft`，revision `ae45363bf3413b374fecd9dc8bc1df0e24c3b7f4`。两模型均已实际推理，权重 SHA256 保存在报告中。CMU 发音词典只提供强制对齐目标；目标文本做过模型推断修订，尚未经人工逐词听辨。

采音方向参考 Dancing Line 官方关卡 All About Us 的公开实机录像。已检查可访问 SHAvibe 录像的画面及简介；上传者不是已核实的官方发布账号，也未取得原版输入记录。具体证据与限制见 [参考报告](../../reports/world_execute_v3/ALL_ABOUT_US_REFERENCE.md)。

## 第四版歌曲意象与视觉参考

第四版重新执行声学提取、缓存发射矩阵上的强制对齐与谱面融合。相邻词 176/177 的音素核归属已修正；initialization、our、circumference 的发音数量歧义已写入逐点 JSON。仍为 684 个人声候选、799 次转向，595 个候选需听辨，所有转弯时间与第三版相同。该轮是证据归属与审计修正，没有把模型偏好当作人工确认。详见 [本轮采音核对](../../reports/world_execute_v4/SAMPLING_AUDIT.md) 与 [统计和哈希](../../reports/world_execute_v4/sampling_summary.json)。

第四版继续检查上述《All About Us》实机，并新增检查 SHAvibe 的 [The Ocean](https://www.youtube.com/watch?v=11CzBKg6Txg) 与 [The Cathedral (Rock Remix)](https://www.youtube.com/watch?v=R_bNiP0lG_A) 公开实机抽帧。重点是道路可读性、近路留白、中景地标、空间收拢与展开，以及随段落变化的镜头构图。上传者身份未认定为官方发布账号；抽帧不能还原原关相机算法，也不能证明每个演唱音节对应一个转向。媒体校验值、观察内容与限制见 [官方关卡风格参考](../../reports/world_execute_v4/OFFICIAL_STYLE_REFERENCE.md)。

关卡沿用八段地形和原生网格，加入电路、组装方块、坐标轴、圆、波形、无限符号、蔬果与小猫、隔离灯、碎片、执行门与合拢的心形。视觉窗口来自实际 CTC 词区间与作者编排；执行门使用对应词最早的人声候选时间定位。它们照应歌曲，但不是新增采音事件，也没有被记为人工听辨证据。路线与镜头设计见 [SONG_DESIGN.md](SONG_DESIGN.md)。

用户此前提供的 [B 站演示 BV1WMaf69Eso](https://www.bilibili.com/video/BV1WMaf69Eso) 继续作为多场景、地形和景深完成度参考；公开预览帧可见森林、水域、遗迹、村镇等场景，观察边界见 `REFERENCE_NOTES.md`。本工程模型、地形和材质由 GDScript 原生生成，未提取参考视频的游戏素材。八段地形切换时刻沿用官方 130 BPM / 213 ms 定时的整小节边界；歌曲地标与运镜窗口另行编排，不等同于章界。

## 第五版动态歌词 PV 与字形

用户指定 [B 站 BV1g1DbYYEVr](https://www.bilibili.com/video/BV1g1DbYYEVr/)，标题 `[Mili/熟肉] world.execute(me);`，上传者 NiroNako，简介指向 YouTube `cn4M-fH08XY`。本次已通过公开视频 API 获取并实际检查 214.058 秒的 640×360 视频，以及几何、对象和执行段更密集的抽帧。[早期搬运 BV1sx411C75U](https://www.bilibili.com/video/BV1sx411C75U/) 标题明确标为同人 PV，简介将歌词视频归于韩国创作者 땡닢。因此本次将它记为用户指定动态歌词 PV，不冒称 Mili 官方 MV；不将搬运简介等同于独立授权证明。实际观察、媒体 SHA256 和时间限制见 [MV_REFERENCE.md](../../reports/world_execute_v5/MV_REFERENCE.md)。

第五版将旧自然场景重做为 20 组黑白细线主题，加入实际饼形到圆环、波形生长、茄子/杯子/猫剪影、红色执行扫描带、原创代码逐行出现和后段心形。网格与动画均由项目代码生成，未提取参考视频的游戏资源。旧 `song_cues.json` 保留第四版窗口，第五版当时的 MV 主题由 `WorldArt.gd` 内定义。

沿路文字参考 All About Us 实机中词块参与路线结构的做法，采用用户回复“就是这个”后已确认选用的工程现有 `CaviarDreams.TTF`。字体选择已确定；尚未取得官方发布材料，用户确认和视觉比较不作为官方原字体身份的独立证明。作者 Lauren Thompson 的 [发布页](https://www.dafont.com/caviar-dreams.font) 提供本工程字体来源信息。原 TTF 不变，新增字形轮廓预处理输出供实体字形渲染/碰撞，细节和实际截图见 [FONT_REFERENCE.md](../../reports/world_execute_v5/FONT_REFERENCE.md)。80 个选定短词来自私有 CTC 目标和已有候选，保留词 ID 与未听辨状态，不增加采音统计。第五版未因视觉重做确认 595 个采音疑点，最终整合及导出另行验收。

当前玩法已按人声优先与适量简化规则，从旧 799 转向改为 712 转向：原始 684 个人声分析候选完整保留，632 个进入玩法；409 个 Mapper 音头中 309 个附属于人声、82 个独立保留、18 个仅审计。所有来源可追溯不等于全部进入玩法，详见 [本轮采音审计](../../reports/world_execute_v5/SAMPLING_AUDIT.md)。五处跳跃的视觉参考包括实际核验的十年叔叔 BV1UW411g7AM，未将另一上传者的 BV1Us411A7pA 误认作十年叔叔，见 [The Faded 来源记录](../../reports/world_execute_v5/FADED_REFERENCE.md)。

## 第六版全文与桌面平放（历史）

第六版继续实际检查 All About Us 的完整实机缓存及 38–68 秒抽帧，观察立起词块、倾斜词块与后来平放在平台上的文字。第六版当时采用这种文字参与地面构图的做法：私人演唱对齐目标的全部 349 词生成独立入场、翻转与平放状态，保留词 ID、大小写、候选 ID 和未听辨标志；20 组主题也先动画后平放。该目标做过模型推断修订，349/349 覆盖不能视为人工转录或听辨通过；该逐词方案后来已删除。

第六版字形采用用户已确认选用的工程 Caviar Dreams，未改原 TTF。当时新增全部 50 个所需字符的轮廓数据，网格与碰撞保留字腔；桌面阻挡面避让词块和主题占位。历史设计见 [桌面图案记录](../../reports/world_execute_v6/TABLETOP_ART.md)，实现和来源边界见 [全文歌词系统](../../reports/world_execute_v6/LYRIC_SYSTEM.md) 与 [字体记录](../../reports/world_execute_v6/FONT_REFERENCE.md)。该轮测试、完整回放与导出记录于 [第六版验证](../../reports/world_execute_v6/VALIDATION.md)，仅代表第六版，不能作为当前源码的通过结论。

## 第八版 PV 细节与功能文字（历史）

第八版实际分析同一用户指定视频 **BV1g1DbYYEVr**，没有换用另一版本；该歌曲情境来源在第九版保留。实际缓存为 `.tools/reference/style_v5/mv_0.mp4`，SHA-256 为 `453e6f0bfc7f2070eadc3d5b7ac5d56c1a855b10f76e309adfb779b232b80af9`。本地视频为 640×360、25 fps；容器含音轨共 214.058 秒，视频流 213.920 秒。来源仍按上述搬运页记录，不将其升级称为已核实的 Mili 官方 MV。

第八版在 `.tools/reference/mv_v8/frames/` 保存原视频 **5348 帧**供局部复核；根任务已实际查看全片 **4 fps 的 18 张接触表、856 个样本**，并追加几何与心形两个 8 秒窗口、**8 fps 共 128 个补充样本**。补充时刻与全片采样有重叠；不声称已逐张实看全部 5348 原帧。360p 中极小代码和故障瞬态存在辨识限制，不据模糊字迹补写完整转录。

使用临时低采样 PCM 和跨窗口波形相关测得，编排可采用 **游戏音频秒 ≈ MV 视频秒 − 0.280 秒**。这是解码音轨内容的时间对应，不是设备播放延迟、人工听辨或音节正确性证明。详细方法、窗口一致性、缓存路径和实际观察见 [第八版参考](../../reports/world_execute_v8/MV_REFERENCE.md)。

第八版 `mv_direction.json` 编排 **64 个细节窗口**，当时显示少量界面功能词、状态文字与片尾标题，**不恢复349个逐词歌词**；第九版保留窗口时序，但不再显示整套旁路卡片。场景、图形、动画和滤镜均由项目代码重建，未把参考视频截图或视频帧作为游戏纹理、模型或动画资产。`mv_detail_glyphs.json` 基于原 `#Template/[Resources]/CaviarDreams.TTF` 的 **95 个可打印 ASCII 字符（32–126）**轮廓预处理生成，原字体文件不变，也不据此改变字体的来源或权利归属。

该版画面、物理和整合结果保留于 [第八版验证](../../reports/world_execute_v8/VALIDATION.md)，仅代表当时版本；当前设计映射见 [SONG_DESIGN.md](SONG_DESIGN.md)。采音仍有 **595个候选待听辨**，视觉开发不解决或确认这些疑点。

## 第九版实体地形与空间参考

本轮用户另指定 [BV1Uj411n7t5](https://www.bilibili.com/video/BV1Uj411n7t5)，标题《『十年/跳舞的线社区』数学 臣妾真的做不到啊！》，上传者十年叔叔，上传日期2023-12-29。它用于参考纸页落差、网格折面、悬空框架和实体夹道的空间关系，不作为本曲音频或采音来源，也不称为官方关卡。

实际视频轨缓存 `.tools/reference/mv_v9/reference.mp4` 为1920×1080、30fps、167.400秒、44,693,680字节，SHA-256为 `39ae1b8723308b3191141db344f84d8d9e85990d75143607be644939fc46f8ff`。已逐张实看全片1fps接触表168个样本，另有三处2fps窗口共36个补充样本，并查看64、81、124、154秒四张原尺寸图；补充时刻存在重叠，未声称逐帧看完。摘要、缓存路径及观察边界见 [第九版参考](../../reports/world_execute_v9/REFERENCE.md)。录像能证明可见空间关系，不能直接证明其碰撞层。

本项目通过 `MVTrackDesign.gd` 和 `MVGameplayWorld.gd` 原创生成地形与实体，没有提取该录像的模型、纹理或关卡工程。地面及障碍使用可见网格生成同源碰撞；64组实体的核心几何保持静态，显隐与材质响应时钟，不把旧JSON中的 `animation` 字段当作当前实体动画完成证明。当前地图文字仅保留片尾标题及进度牌，原Caviar Dreams及其轮廓来源不变，349个逐词歌词保持删除。实现、物理与画面状态分别见 [实体融合说明](../../reports/world_execute_v9/IMPLEMENTATION.md) 和 [第九版验证](../../reports/world_execute_v9/VALIDATION.md)，历史缓存与回放不替代本轮结果。

第九版未改动原音频与转向图表，保留712次严格90°转向、10钻石、3皇冠和5次跳跃。采音仍有595个候选待人工听辨，实体地形与自动回放不能替代逐音节听辨。

## 校验值（SHA-256）

| 文件 | SHA-256 |
| --- | --- |
| `world-execute.osz` | `9330ba29b7969cb36109e3fda48124362afc44d0b488b79b2757b623c53bc823` |
| `audio.mp3` | `028ea8b1cf10c5faeca6ff4b2f6acbe3bd0926a5c2c045e7893857d505dbad61` |
| `source.osu` | `67aad5bdc2ef99e149298e116e97806e0209a3a37b2b4fc119268ac55c39476a` |

## 权利说明

歌曲版权归原权利人所有，工程代码的开源许可不覆盖歌曲。此处记录了官方公开下载来源；不将 osu! Featured Artist 身份解释为对其他游戏公开发行或再分发音频的授权。分享关卡源码时应保留来源说明，公开发行含音频的游戏前应另行确认适用许可。
