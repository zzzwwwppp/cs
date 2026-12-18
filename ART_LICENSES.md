# 跃港行动 2.8 美术资源与许可记录

| 范围 | 来源 | 许可与使用说明 |
| --- | --- | --- |
| V2.8 枪械和刀具、2K 贴图、图标 | tools/armory28/models.py、textures.py，tools/hd/bake.py、meshlib.py，game/tests/icons.gd | 12 款原创轮廓，高低细节共用 UV 图集。橡胶细节沿用项目 Cycles 烘焙，凹凸法线及环境遮蔽以程序高度图计算，ORM 按 RGB 分别保存 AO、粗糙度、金属度。无外部模型或贴图 |
| V2.8 装备声音 | tools/armory28/soundbank.py | 使用滤波噪声、包络与衰减振荡器离线合成的 60 个 32 kHz 单声道 WAV，无录音采样 |
| V2.8 视角动作、镜片和实机展示 | game/scripts/pilot.gd、equipment/weapon_controller.gd、lens.gdshader、game/tests/capture28.gd 和 demo28.gd | 运行时程序动画，采用当前高清骨架。Godot 实际渲染，视频经 FFmpeg 转为 H.264 / AAC，无外部配乐 |
| 战斗声音 | tools/combat27/audio.py 合成的 38 个单声道 WAV | 原创程序合成，无外部音频采样。中文播报沿用系统语音，包内不含语音引擎或声音库 |
| 分层受击动作 | tools/combat27/reactions.py、art/combat/reactions.blend | 在本项目深蓝骨架上编制的 10 个原创 Action，Godot 转换脚本为 game/tests/reactions27.gd |
| 反馈标志、分区人体图、实拍 | game/scripts/combat、game/ui/hud、preview/v27 | 原创 CanvasItem 绘图，截图和视频均从本工程运行时采集 |
| 深蓝、寒锋、赤沙、暗影，黑色和棕色手套 | 本项目的 tools/hd/people.py、hands.py 和 meshlib.py | 项目原创生成，未引入第三方人体网格或服饰资产 |
| 历史版 15 款装备源工程（不进入 V2.8 游戏包） | 本项目的 tools/hd/devices.py | 项目原创生成，未提取其他游戏资产或品牌标志 |
| 贴图及烘焙源 | tools/hd/bake.py、relief.py | 由程序生成并用 Blender Cycles 投射橡胶表面。未下载外部纹理或 CC0 库 |
| 骨架与动作 | game/tests/bake_moves.gd、hd_motion.gd、tools/hd/animation.py | 自建骨架、动作与程序姿态，未引用第三方动作库 |
| 实机图、商店图标和建模截图 | Godot 本地运行和 Blender 本地编辑器 | 使用本项目已有场景及新增资产，未使用外部示意图 |
| 地图、原版兼容资产及音效 | 本项目的 9ad68a3 版本 | 继续沿用既有来源与使用条件 |
| 工具与引擎 | Blender 5.3、其自带 Python 和 NumPy、Godot 4.6.1 | 建模脚本用到的工具无需随游戏安装。运行时引擎及组件许可见 Windows 分发包 NOTICE.txt。中文 UI 采用下文的 OFL 字体 |

本清单记录来源，不为仓库另设再许可条款。

## 2.3 声音和导航

- game/scripts/sound.gd 在本地用波形和噪声合成效果声、环境声与交互提示。中文播报由系统语音运行时合成，分发包未包含系统语音文件。没有下载第三方音效。
- game/navigation 下的导航网格与俯视图由 game/tests/navigation23.gd 从现有地图碰撞数据生成。角色庆祝和步态由程序驱动原骨架，未更换美术资源。

## 2.4 目标和头像

- game/scripts/systems/targets.gd 在运行时绘制据点、基地和飘动的双色旗。五张地图的点位独立存放在 game/rules 内。
- game/portraits 下的四张头像由 game/tests/portraits24.gd 在 Godot 中拍摄项目原有角色。preview/v24 为本机游戏画面。未新增第三方素材。

## 2.5 地图美术

地标、道具、场景几何、碰撞和光照遮罩由项目脚本生成。五图使用以下 [Poly Haven 的 CC0 素材](https://polyhaven.com/license)。美术工程和游戏使用了通道重排、裁切缩放及调色版本。源码中的 art/maps25/sources.json 保存各下载地址、作者和 MD5。两个全景使用站点提供的 2K HDR 版本。

| 原始资源 | 作者 |
| --- | --- |
| [asphalt_02](https://polyhaven.com/a/asphalt_02) | Rob Tuytel |
| [cracked_concrete](https://polyhaven.com/a/cracked_concrete) | Dimitrios Savva |
| [concrete_wall_007](https://polyhaven.com/a/concrete_wall_007) | Dario Barresi、Rico Cilliers、Charlotte Baglioni |
| [wood_planks](https://polyhaven.com/a/wood_planks) | Amal Kumar |
| [rusty_metal_02](https://polyhaven.com/a/rusty_metal_02) | Rob Tuytel |
| [metal_plate](https://polyhaven.com/a/metal_plate) | Rob Tuytel |
| [box_profile_metal_sheet](https://polyhaven.com/a/box_profile_metal_sheet) | Amal Kumar |
| [painted_metal_shutter](https://polyhaven.com/a/painted_metal_shutter) | Dario Barresi、Rico Cilliers、Charlotte Baglioni |
| [large_sandstone_blocks](https://polyhaven.com/a/large_sandstone_blocks) | Rob Tuytel |
| [clay_plaster](https://polyhaven.com/a/clay_plaster) | Amal Kumar |
| [cobblestone_floor_03](https://polyhaven.com/a/cobblestone_floor_03) | Rob Tuytel |
| [snow_02](https://polyhaven.com/a/snow_02) | Rob Tuytel |
| [dirty_tiles](https://polyhaven.com/a/dirty_tiles) | Matterfield、Jenelle van Heerden |
| [brick_wall_001](https://polyhaven.com/a/brick_wall_001) | Rob Tuytel、Dimitrios Savva |
| [kloofendal_48d_partly_cloudy_puresky](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky) | 见来源页 |
| [qwantani_dusk_2_puresky](https://polyhaven.com/a/qwantani_dusk_2_puresky) | 见来源页 |

## V2.6 界面

- [Noto Sans SC 变量字体](https://github.com/google/fonts/tree/main/ofl/notosanssc) 取自 Google Fonts 的 Noto Sans SC 目录，SIL Open Font License 1.1。原字体文件改名为 NotoSansSC.ttf，内容未修改。许可证随源码保存在 game/ui/fonts/OFL.txt，Windows 分发包附 OFL.txt。文件 SHA256 为 A3041811A78C361B1DE50F953C805E0244951C21C5BD412F7232EF0D899AF0DA。
- game/ui/icons 下的矢量图标及界面标志由本项目绘制。菜单背景、缩略图由本项目 V2.5 场景渲染，延续上表中的材质授权。历史版 24 张透明装备图来自本项目模型。交互音使用 sound.gd 内生成的音调和噪声，无外部音频依赖。
