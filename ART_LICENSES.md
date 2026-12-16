# 跃港行动 2.4 美术资源与许可记录

| 范围 | 来源 | 许可与使用说明 |
| --- | --- | --- |
| 深蓝、寒锋、赤沙、暗影，黑色和棕色手套 | 本项目的 tools/hd/people.py、hands.py 和 meshlib.py | 项目原创生成，未引入第三方人体网格或服饰资产 |
| 15 款虚构装备高清与简化外观 | 本项目的 tools/hd/devices.py | 项目原创生成，未提取其他游戏资产或品牌标志 |
| 贴图及烘焙源 | tools/hd/bake.py、relief.py | 由程序生成并用 Blender Cycles 投射橡胶表面。未下载外部纹理或 CC0 库 |
| 骨架与动作 | game/tests/bake_moves.gd、hd_motion.gd、tools/hd/animation.py | 自建骨架、动作与程序姿态，未引用第三方动作库 |
| 实机图、商店图标和建模截图 | Godot 本地运行和 Blender 本地编辑器 | 使用本项目已有场景及新增资产，未使用外部示意图 |
| 地图、原版兼容资产及音效 | 本项目的 9ad68a3 版本 | 继续沿用既有来源与使用条件 |
| 工具与引擎 | Blender 5.3、其自带 Python 和 NumPy、Godot 4.6.1 | 建模脚本用到的工具无需随游戏安装。运行时引擎及组件许可见 Windows 分发包 NOTICE.txt。中文 UI 调用本机字体，未打包系统字体文件 |

本清单记录来源，不为仓库另设再许可条款。

## 2.3 声音和导航

- game/scripts/sound.gd 在本地用波形和噪声合成效果声、环境声与交互提示。中文播报由系统语音运行时合成，分发包未包含系统语音文件。没有下载第三方音效。
- game/navigation 下的导航网格与俯视图由 game/tests/navigation23.gd 从现有地图碰撞数据生成。角色庆祝和步态由程序驱动原骨架，未更换美术资源。

## 2.4 目标和头像

- game/scripts/systems/targets.gd 在运行时绘制据点、基地和飘动的双色旗。五张地图的点位独立存放在 game/rules 内。
- game/portraits 下的四张头像由 game/tests/portraits24.gd 在 Godot 中拍摄项目原有角色。preview/v24 为本机游戏画面。未新增第三方素材。
