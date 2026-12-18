# 跃港行动 · Port Shift V2.8

[实机对比页](preview/v28/index.html) · [双实例演示](preview/v28/PortShift-V2.8.mp4) · [玩法与操作](PLAY.txt) · [参数](game/rules/BALANCE28.md) · [测试记录](TEST_REPORT.md) · [资源许可](ART_LICENSES.md)

![AR47 第一人称](preview/v28/ar47-first.jpg)

## 启动和开房

Windows x64 直接运行 `build/PortShift-V2.8.exe`，或完整解压 `build/PortShift-V2.8-Win64.zip`。本地运行，不需要网络账号、开发工具或外网。玩家应使用相同版本的 PS28.1。

1. 在主菜单填昵称。点击「角色与近战」选择队伍外观和免费刀具。
2. 房主通过「开始游戏 → 创建房间」选地图和规则。默认团队死亡竞赛，双方共 10 个位置，机器人可在真人进入时让位。等待室顶部可复制 IP。
3. 朋友到「局域网大厅」双击房间，或输入房主 IPv4。带锁房间先填密码。若搜不到房间，请检查是否处于同一网络、无线客户端隔离、Windows 专用网络对本游戏 UDP 27816 和 27817 的访问。多网卡请选择与朋友同网段的地址。
4. 客人选择队伍并准备，房主开始比赛。Esc 可暂停、调整目标、换模式、重开或返回等待室。换模式会重开。快速单挑可在选好地图后加一名机器人。「真人组队」让所有人共同对抗蓝队机器人。
5. 意外断线后客户端在 20 秒内尝试重连，也可点「立即重试」。房主在检测到断线后暂存会话 25 秒。同一局同一回合恢复原背包、生命、护具、余额与战绩，回合或地图变化按新规则进场。仅支持房主在线、原客户端未退出且尚有可接纳席位的情况。适用于可信局域网。

## 玩法

- 团队死亡竞赛、经典回合竞技、个人竞技，另有据点、夺旗、装备轮换。单人可选训练场或离线人机。默认只有回合竞技启用经济。B 打开补给，防弹衣和头盔购买后直接穿戴。回合购买阶段可逐笔退款。
- 1 主武器、2 副武器、3 近战、4 轮换投掷物、5 携旗时提示基地距离。Q 返回上件装备，F 检视，E 拾取或开门，G 丢弃。S56 支持 2×，AX90 支持 4× 和 8×，近战右键重击。详细操作见 [PLAY.txt](PLAY.txt)。
- 自定义目标、房间人数、机器人数量与难度、阵营限制、经济与娱乐规则位于「模式与规则」。装备规则互斥。统一和随机装备不受阵营限制，装备轮换使用独立序列。回合模式按购买获得防具。无护甲优先于默认满防护。
- 对局记录只保留在本局。不会删除旧历史文件。联机不包含玩家语音或文字聊天。中文播报使用 Windows 已安装的中文 TTS 声音，缺少声音时仍有 UI 和提示音。

## 工程

- Godot 4.6.1，GL Compatibility，项目入口 `game/project.godot`。开发机可运行 `D:\godot\Godot_v4.6.1-stable_win64.exe --path game`，也可在编辑器中导入后按 F5。
- `game/scripts/catalog.gd` 负责稳定标识和旧档转换，`game/gear/` 保存 20 项资源。见 [V2.8 规则](game/rules/BALANCE28.md)。`game/scripts/equipment/` 负责射击、近战和防具，`game/scripts/systems/` 管理经济、重连、规则、观战与本局统计。
- `game/scripts/room.gd` 处理发现、挑战应答和等待室。房主在 `match.gd` 处理射击、购买、拾取、伤害和状态确认。客户端本地预测动作，不负责判定分数。位置仍采用局域网信任模型，未实现公网反作弊。
- 五张高清地图和四个高清角色沿用原工程。12 组装备源工程在 `art/hd/equipment/`，高清与轻量 GLB 位于 `game/assets/hd/equipment/`，2K 贴图在 `game/assets/hd/textures/`。预览复用高清版，地面和第三人称复用轻量版，第一人称挂接现有骨骼手套。近战展示使用程序动画。
- 旧外观的 Blender 工程与旧版工具保留于源码历史目录，未进入正式装备表或游戏包。旧版归档截图只用于对比。V2.7 运行资源和原版分发包在开发机备份目录 `.work/versions/v28/236aea9/`。
- 可选重建仅针对装备。用带 NumPy 的开发 Python 依次运行 `tools/armory28/textures.py` 和 `tools/armory28/soundbank.py`，再执行 `blender -b --factory-startup --python-exit-code 1 -P tools/armory28/models.py`。Godot 先导入，再运行 `godot --path game --script res://tests/icons.gd` 并重新导入。常规打包无需重建美术。
- 在 Windows 安装 Godot 的 4.6.1 x64 导出模板或将 release 模板放入 `.work/windows_release_x86_64.exe`，运行 `./tools/build.ps1`，之后运行 `python tools/package.py` 和 `python tests/package28.py --source`。源码包包括游戏、脚本、Blender 工程、文档和预览，不包括 .git、导入缓存和 Windows 导出模板。
- 复测方法与覆盖范围见 [测试报告](TEST_REPORT.md)。其他版本号的脚本可能仅用于历史版本，当前检查入口以测试报告为准。
