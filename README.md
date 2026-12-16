# 跃港行动 · Port Shift 2.3

Godot 4.6.1 + GDScript 原创局域网第一人称竞技游戏。Windows x64，兼容 OpenGL。运行时无需外网、账号或开发工具。

![主菜单](preview/v23/home_1920x1080.png)

在主菜单点击 **3D 模型展厅**。使用左键拖动、滚轮缩放，切换四名角色、两套手套、15 款装备及角色动作。按 Esc 返回。也可直接用浏览器打开 [同机位实拍对比和完整图册](preview/hd/index.html)，在“检视与开镜”中播放实机序列。

## 开始游戏

本机可双击 `build/PortShift-V2.3.exe`。分发 `build/PortShift-V2.3-Win64.zip` 后请先解压。源码工程通过 Godot 导入 `game/project.godot`，完成导入后按 F5。联机需要双方都用 V2.3。

- **一个人玩**。点击「人机对战」，选地图、1～9 名机器人和难度。9 名机器人对应单人 5v5。原来的「单人练习」保留训练靶。
- **局域网一起玩**。房主选择「创建房间」，可设置名字、密码、免费或经济模式。队友在「加入房间」双击自动搜索结果，有密码时先填入口令。也可以填写房主 IPv4。同机测试可用 127.0.0.1。可信专用网络需允许 UDP 27816 对战和 27817 搜索。
- 在大厅选边、投票选图，再由其他真人准备。房主可增减机器人和设置难度。房主开始后，所有客户端确认读图，再进行 3 秒倒计时。有机器人时优先为真人腾出位置，离开后按目标人数补位。
- 按住 M 看全图，Tab 看计分板和本地战绩。Y 全体聊天，U 队伍聊天，Enter 发送，Esc 取消。C 打开轮盘并标记当前位置。Esc → 玩家管理可静音。V 为可选的队内按住通话，在音频设置里主动开启。中文播报依赖 Windows 已安装的中文系统语音。
- B 打开补给，1～5 或滚轮切换，Q 切回，G 丢弃，E 拾取，F 检视。右键循环开镜，按住模式用滚轮切倍率。房主可在 Esc 菜单切图重开。
- [完整操作及经济规则](PLAY.txt) · [装备、道具与地图图册](GALLERY.md) · [更新记录](CHANGELOG.md) · [实测报告](TEST_REPORT.md)

![局域网房间](preview/v23/lobby_1920x1080.png)
![人机对战](preview/v23/match_1920x1080.png)
![结算](preview/v23/victory_1920x1080.png)

## 2.3 操作和规则

- 设置包含 60～110° FOV、分倍率灵敏度、镜头晃动、准星、画质、帧率上限、窗口或无边框全屏和键位互换。设置写入 user://settings.cfg，本地累计写入 user://record.cfg。房间密码不落盘。
- 100 HP、3 秒复活、30 分获胜。10 分钟计时结束进入加时，胜分不变。结算时展示胜队 MVP。房主可立即重开或返回大厅，联机房间默认 12 秒后回厅。
- 中途加入的玩家可以看到当前对局。房主关闭房间结束会话。口令只用于准入，语音、文字和对局数据没有端到端加密。请在可信局域网内使用。

## 工程结构

| 路径 | 用途 |
| --- | --- |
| game/main.tscn、scripts/match.gd | 主场景、主机裁决、选装与 ENet 同步 |
| game/gear/*.tres | 24 项装备属性。ID 00～14 为射击装备，15～23 为道具 |
| game/scripts/spec.gd、catalog.gd | 自定义 Resource 及有序注册表。新增条目时保持索引与 ID 相同 |
| game/scripts/pilot.gd | 角色移动、单相机视野、程序动画、远程外观 |
| game/scripts/field.gd、fx.gd | 房主投掷碰撞、掉落物、区域计时、特效池 |
| game/scripts/arena.gd | 地图切换、独立天光、碰撞、静态训练靶、加载导航网格 |
| game/scripts/interface.gd、lens.gdshader | 中文菜单、计分、补给、瞄准镜 |
| game/scripts/squad.gd、game/navigation/ | 房主运行机器人，五套导航网格、俯视图 |
| game/scripts/room.gd、comms.gd | 发现与验证、大厅和地图确认、队伍消息与可选语音 |
| game/scripts/sound.gd | 原创合成环境声与效果、空间播放池、系统中文播报 |
| game/scripts/preferences.gd、overlay.gd | 输入与显示设置、地图、战绩与 MVP |
| art/、game/assets/ | Blender 工程、GLB、场景碰撞 JSON |
| game/icons/、game/cards/、preview/ | 实机生成的透明图标、地图卡片和截图 |
| tools/shapes.py、model.py、kit.py、districts.py、scenery.py | 共享建模函数、货场及角色、装备、分区布局、场景细节 |
| game/tests/、tests/lan.py | 场景测试、渲染工具、多进程测试 |

## 2.2 美术资源

- [美术来源](ART_LICENSES.md) · [进度与验收](PROGRESS.md) · [实际测试数据](TEST_REPORT.md)
- `art/hd/` 包含角色、双臂、装备、投射源以及带 16 个 Action 的 Blender 动画工程。源工程和 GLB 均引用 `game/assets/hd/textures/`，请保留项目相对目录。高清装备与轻量版共享贴图。
- `game/assets/hd/humanoid.res` 是共享 AnimationLibrary。hd_actor.gd 组装 AnimationTree 并根据移动距离、方向、姿态混合，动作可以在展厅播放。未增加网络字段，具体着装由阵营和玩家 ID 选择。
- `tools/hd/rebuild.ps1` 单独重建本次高清资源。需使用本机 Blender 自带的 Python 与 NumPy，参数可指定 Godot、Blender 和 Python 路径。加 `-Capture` 刷新图标、展厅与实机画面。旧地图重建脚本与该流程独立。重新生成会覆盖脚本产物，先保存手工编辑。
- `game/tests/hd_probe.gd` 检查材质、UV、骨骼与动作。hd_ui.gd 检查展厅交互，hd_stage.gd 在有图形环境下测试同屏渲染。`tests/hd_files.py` 以源码根目录为基准检查交付文件，可传入 2.1 源码压缩包进行比对。

## 平衡及内容调整

调整 `game/gear/NN.tres` 中的 capacity、power、interval、load_time、price、optics、radius、duration 等字段。空 optics 表示普通准星，1 为红点，2、4、8 为倍率。ID 00～14 优先读取高清 PBR 资源，旧版分件 GLB 保留作回退。道具继续走旧版材质路径。装备视角、待机、移动、开镜、切换、换弹、检视和使用动画由代码按参数计算。修改外形或 optics 后可重新生成模型和图标。

房主负责命中、伤害、生命、护甲、货币、购买、掉落、投掷和胜负。玩家本机模拟移动并向房主报告，房主检查范围及生命轮次。动态姿态采用约 20 Hz 状态快照与远端插值，库存、地图和场景事件通过可靠消息同步。适用于可信局域网。未提供公网匹配、反作弊或房主迁移。机器人使用单独的导航资源。移动依赖 NavigationAgent3D 和场景碰撞。目标观察受视野、距离、障碍物和烟雾限制。

## 重建和测试

PowerShell 从项目根目录运行。默认路径对应本机，换机可传 -Godot 和 -Blender。打包脚本使用项目本地 `.work/windows_release_x86_64.exe`，也可从已安装的 Godot 4.6.1 官方导出模板复制。源码包不含引擎、模板或导入缓存。

```powershell
.\tools\build.ps1
# 可选。重建会覆盖手工修改过的模型及碰撞数据，先另存修改。
.\tools\build.ps1 -RebuildModels
```

生成或更新预览后再打包。图形测试需要可用的桌面会话。测试期间请关闭其他占用相同端口的房间。

```powershell
$godot = 'D:\godot\Godot_v4.6.1-stable_win64_console.exe'
$python = 'D:\blende\5.3\python\bin\python.exe'
& $godot --headless --path game --import
foreach ($test in 'solo','controls','optics','items','levels','squad23','round23','audio23','input23','poses23') {
    & $godot --headless --path game --fixed-fps 60 --script "res://tests/$test.gd"
}
& $python tests/lan.py $godot
& $python tests/lan.py $godot --sync
& $python tests/lan.py $godot --full
& $python tests/room23.py $godot
& $python tests/room23.py $godot --voice
& $godot --path game --windowed --resolution 1920x1080 --fixed-fps 60 --script res://tests/experience23.gd -- menu result
& $python tools/package.py
& $python tests/package23.py --source
```

独立的 `game/tests/navigation23.gd` 可从碰撞数据重新烘焙 `game/navigation`。应在导入后运行，再重新导入。正常构建无需重建美术或烘焙导航。
