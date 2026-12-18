# 跃港行动 · Port Shift 2.7

Godot 4.6.1 + GDScript 原创局域网第一人称竞技游戏。Windows x64，兼容 OpenGL。运行时无需外网、账号或开发工具。

![训练场分区调试](preview/v27/zones.jpg)

## V2.7 战斗反馈与分区伤害

[24 秒实机录屏](preview/v27/PortShift-V2.7.mp4) · [战斗实拍](preview/v27/README.md) · [平衡参数和示例](game/rules/BALANCE27.md) · [测试报告](TEST_REPORT.md) · [实测日志](tests/results27.txt)

- **试射**　进入训练场，按 F6 让靶移动，F7 切换防护，F5 重置。通过 Godot 运行工程时，训练场 F8 可叠加显示随骨骼运动的 15 个判定区。正式包关闭调试显示。
- **判读反馈**　白色表示普通命中，金色双层标记表示头部，蓝色数字表示被防具吸收的数值，橙红色表示击败。数字在相邻命中间合并，训练面板单列最近一次结果。防具耐久分开显示。
- **调整显示和音效**　设置页的「HUD 设置」可将数字放到准星旁、角色旁或关闭。「命中反馈」和「战斗表现」可调标记、确认音色、数字大小与时长、手臂摆动及镜头效果。「辅助功能」提供减少动态效果。经典回合竞技默认不显示数字，房主可在房间参数中允许。
- **查看数据**　阵亡后查看本次生命与最终对手交手的伤害及吸收分布。可观战时，点击按钮或按 Enter。按 Tab 选择行动员看当局统计，个人资料中点「战斗统计」查看分区占比与近 20 场命中率。旧档案原有数据保留。
- **联机**　全员请使用 PS27.1。房主根据射线及角色骨骼计算最近交点，再按防护与对局状态结算。客户端可先播放操作动画和声音，命中标记、数字、破碎与战报以房主确认为准。

**[V2.5 和 V2.6 界面对照](preview/v26/index.html)**　解压源码包后双击 `preview/v26/index.html`。拖动分隔线对比 21 组实拍，或打开「更多实拍」查看另外 12 张画面。支持左右方向键、缩略图切页和查看原图。另见 [历史测试报告](TEST_REPORT.md) 和 [2.6 实测日志摘录](tests/results26.txt)。

## V2.6 界面

- **选模式与地图**　主菜单点「开始游戏」，依次选择玩法与地图。可随机选图、快速开始离线对战，或继续配置房间与机器人。
- **展示装备和角色**　仓库内拖动旋转、滚轮缩放，可切灯光、背景、第一人称和检视。星标管理收藏，「存入购买预设」按槽位保存。角色页面确认后保存在本机。联机按实际阵营匹配同序外观，数值保持一致。自选头像仅用于本机档案与主菜单。
- **对战**　按 B 进入补给，经济对局按房主规则结算，经典回合购买阶段支持退款。装备轮换模式禁止购买。按住 Tab 可点选队员查看当局数据、静音。结算可跳过数字滚动，房主能立即重开或返回房间。
- **资料和设置**　总览和各模式显示最近 20 场，可点开详情。读取已有战绩时仅补充缺失字段，常用装备从新版开始按持有时间累计。当前设置有十一个分页，提供冲突换键、准星与 HUD 预览、显示变更 12 秒确认和辅助配色。选择「应用」提交修改。
- **离线启动**　Windows 玩家可直接使用 [快速说明](PLAY.txt)。分发包附引擎声明和中文字体许可证。完整工程在 `game/`，界面主题、动画、图标、字体及页面实现位于 `game/ui/`。

### 原有高清地图


**[五张地图的同机位实拍对比和原图](preview/v25/index.html)**　下载源码包并解压后，双击打开 `preview/v25/index.html`，不用启动服务器。可拖动分隔线对比 2.4 和 2.5 的全景、出生视角，或比较低画质与高画质。另有 [六种玩法实拍](GALLERY.md) 和 [性能测试](TEST_REPORT.md)。

### 五张地图的变化

| 地图 | 新建筑与路线 | 交互 |
| --- | --- | --- |
| 07 号工业货场 | 西仓二层调度室、装卸台、冷藏车与叉车 | 调度室门与后窗 |
| 黄沙古城 | 月泉陶坊通往集市，砂岩地下廊道保留 | 陶坊南门 |
| 极地基地 | 两侧冰芯实验室、控制台和玻璃连廊 | 两扇实验室门，连廊中央南窗 |
| 深海码头 | 驳船上层驾驶舱、木栈桥和港务室 | 舱门及舱前上窗 |
| 霓虹街区 | 便利店、东侧餐厅、车库和城市天桥 | 餐厅入口和便利店上窗 |

瞄准交互门并按 **E** 开关。门口有人时无法关闭。附近没有门时 E 仍用于拾取。子弹可以击碎表内列出的窗格。由房主判定开关、破碎和通行，机器人接近门时自动开门。雷达下方显示所在分区。

在「装备仓库」点击 **独立展厅**。使用左键拖动、滚轮缩放，切换四名角色、两套手套、15 款装备及角色动作。按 Esc 返回。也可直接用浏览器打开 [同机位实拍对比和完整图册](preview/hd/index.html)，在“检视与开镜”中播放实机序列。

## 开始游戏

本机可双击 `build/PortShift-V2.7.exe`。分发 `build/PortShift-V2.7-Win64.zip` 后请先解压。源码工程通过 Godot 导入 `game/project.godot`，完成导入后按 F5。联机需要双方都用 V2.7。

- **一个人玩**。点击「人机对战」，选地图、1～9 名机器人和难度，在「模式与规则」选择玩法，再点「确认并返回」和「开始对战」。9 名机器人对应单人 5v5。原来的「单人训练」保留训练靶。
- **局域网一起玩**。房主在「局域网大厅」选择「创建房间」，可设置名字、密码、地图和「模式与规则」。房间容量为 2～10 人，包含机器人及观战席。可以限制中途加入、观战及友军伤害。队友在「局域网大厅」双击自动搜索结果，有密码时先填入口令。也可以填写房主 IPv4。同机测试可用 127.0.0.1。可信专用网络需允许 UDP 27816 对战和 27817 搜索。
- 在大厅选边、投票选图，再由其他真人准备。房主可增减机器人和设置难度。房主开始后，所有客户端确认读图，再进行 3 秒倒计时。有机器人时优先为真人腾出位置，离开后按目标人数补位。
- 按住 M 看全图，Tab 看本场数据，主菜单「个人资料」看本机分模式战绩。Y 全体聊天，U 队伍聊天，Enter 发送，Esc 取消。C 打开轮盘并标记当前位置。Esc → 玩家管理可静音。V 为可选的队内按住通话，在音频设置里主动开启。中文播报依赖 Windows 已安装的中文系统语音。
- B 打开补给，1～5 或滚轮切换，Q 切回，G 丢弃，E 拾取，F 检视。右键循环开镜，按住模式用滚轮切倍率。房主可在 Esc 菜单切图重开。
- [完整操作及经济规则](PLAY.txt) · [装备、道具与地图图册](GALLERY.md) · [更新记录](CHANGELOG.md) · [实测报告](TEST_REPORT.md)

![局域网房间](preview/v26/lobby.jpg)

## 六种玩法

| 模式 | 默认规则 |
| --- | --- |
| [团队竞赛](preview/v26/team.jpg) | 100 生命，3 秒复活，先到 30 分获胜。可免费选装，也可启用经济和每次复活独立购买窗口。 |
| [回合竞技](preview/v26/round.jpg) | 一人一条生命。15 秒购买，120 秒对战，5 秒回合展示。歼灭对方或在超时时依次比较存活人数和存活者总生命值。完全相同算平局，不加分。 |
| [个人竞技](preview/v26/personal.jpg) | 全员独立排名，3 秒复活，最高 1.2 秒保护。默认 30 分，可限时。平分时优先阵亡更少者，仍相同按玩家 ID 排序。 |
| [据点争夺](preview/v26/domination.jpg) | 在 A、B、C 点独占 3 秒，双方都在时暂停。每个已占点每秒提供 1 分，目标 200 分。 |
| [夺旗](preview/v26/flags.jpg) | 携对方旗帜回本方基地得分，先得 3 分。携带者阵亡或离开时掉旗，己方接触可归还，超时 15 秒归位。 |
| [装备轮换](preview/v26/rotation.jpg) | 共 15 级，全场共享顺序，可设随机。默认每级 1 分，完成末级即胜。暂时锁定自由选装。 |

### 回合、观战和经济

- 默认先赢 13 回合，完成 12 回合后交换出生区域并重置经济。12 比 12 开启加时后须领先 2 分。若调整胜场目标，换边发生在完成「目标减一」回合后。可在[比赛规则](preview/v26/rules.jpg)关闭换边或加时。
- 开战后新进队员等下一回合出场。允许观战时，阵亡后可从报告进入队友视角，左键下一位、右键上一位，空格切换[第一人称](preview/v26/spectate.jpg)和[第三人称](preview/v26/chase.jpg)。观战席不记录个人战绩。
- 按 B 打开[补给](preview/v26/buy.jpg)，可快速购买、重复上次、收藏并购买预设、查历史。回合购买期可从最近一笔开始逐笔退款。默认起始 800，上限 16000，胜方 3000 加团队奖励 500，败方 1500，连败每次递增 500，最多递增四次。个人击败加 300。可在「回合经济」修改。
- 房主可暂停和恢复比赛。联机按 Esc 发起重开、换图或换模式投票，30 秒内超过半数真人参赛者投同一项即生效。结算后 12 秒自动回厅。原来的重开、手动回厅和切图仍可用。
- [详细计分板](preview/v26/score.jpg)记录有效生命伤害和 12 秒助攻。结算展示 3D MVP、成绩曲线与回合历史。[个人资料](preview/v26/profile.jpg)按模式保存累计数据和最近 20 场，统计时长只计已结算比赛。

![赛后排名](preview/v26/result.jpg)

### 设置和连接

设置包含 60～110° FOV、分倍率灵敏度、镜头晃动、准星、画质、帧率上限、窗口或无边框全屏和键位互换。配置和收藏写入 `user://settings.cfg`，个人资料写入 `user://career24.cfg`，兼容保留原有 `user://record.cfg`。房间密码不落盘。

协议为 PS27.1，请让所有玩家一起更新。房主退出后房间关闭，断线重进为新席位。口令只用于准入，语音、文字和对局数据没有端到端加密。请在可信局域网内使用。

## 工程结构

| 路径 | 用途 |
| --- | --- |
| game/main.tscn、scripts/match.gd | 主场景、主机裁决、选装与 ENet 同步 |
| game/scripts/modes/ | 模式基类、六种模式、地图目标定义 |
| game/scripts/systems/ | 回合、经济、观战、战绩、房间配置、目标显示 |
| game/rules/defaults.tres、zone0～4.tres | 比赛参数及各地图的三个据点和两处旗座 |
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
- `tools/hd/rebuild.ps1` 仅重建角色和装备资源。需使用本机 Blender 自带的 Python 与 NumPy，参数可指定 Godot、Blender 和 Python 路径。加 `-Capture` 刷新图标、展厅与实机画面。旧地图重建脚本与该流程独立。重新生成会覆盖脚本产物，先保存手工编辑。
- `game/tests/hd_probe.gd` 检查材质、UV、骨骼与动作。hd_ui.gd 检查展厅交互，hd_stage.gd 在有图形环境下测试同屏渲染。`tests/hd_files.py` 以源码根目录为基准检查交付文件，可传入 2.1 源码压缩包进行比对。

## 平衡及内容调整

调整 `game/gear/NN.tres` 中的 capacity、power、interval、load_time、price、optics、radius、duration 等字段。空 optics 表示普通准星，1 为红点，2、4、8 为倍率。ID 00～14 优先读取高清 PBR 资源，旧版分件 GLB 保留作回退。道具继续走旧版材质路径。装备视角、待机、移动、开镜、切换、换弹、检视和使用动画由代码按参数计算。修改外形或 optics 后可重新生成模型和图标。

房主负责命中、伤害、生命、护甲、货币、购买、掉落、投掷和胜负。玩家本机模拟移动并向房主报告，房主检查范围及生命轮次。动态姿态采用约 20 Hz 状态快照与远端插值，库存、地图和场景事件通过可靠消息同步。适用于可信局域网。未提供公网匹配、反作弊或房主迁移。机器人使用单独的导航资源。移动依赖 NavigationAgent3D 和场景碰撞。目标观察受视野、距离、障碍物和烟雾限制。

## 地图制作

- `art/maps25/` 保存新 Blender 工程。保留与 `game/terrain/` 的相对目录结构，Blender 会从该目录读取摄影贴图。保留的旧版 .blend 供回看。修改新版地图请使用 `tools/maps25/`，直接执行旧的 model.py 或 districts.py 会重新导出旧版资源。
- `forge.py` 负责独立材质槽、按米投射的平铺 UV、顶点着色与导出。`districts25.py` 定义分区，`logistics.py`、`landmarks.py` 生成可复用建筑和道具。`lighting.py` 把静态遮蔽、局部照明及污迹水渍遮罩烘焙成独立地表图。
- 每个 GLB 按材质槽关联引擎贴图，避免把一套大图重复嵌入多个 GLB。脱离工程单独预览 GLB 不能呈现所有细节。Blender 工程内保留 PBR 节点。美术见 `game/assets/*.glb`，静态碰撞见同目录的 arena、dunes、polar、pier、neon JSON，灯光、门窗和标识见 *_world.json。运行时系统在 `game/scripts/maps25/`，小地图与导航在 `game/navigation/`，点位在 `game/rules/zone*.tres`。
- 默认可离线构建。只有需要重新获取摄影原图时，才依次用 Python 运行 `tools/maps25/fetch.py`，用 Blender 后台运行 `tools/maps25/materials.py`。导入后用 Python 运行 `tools/maps25/imports.py` 并再次导入，生成压缩纹理。来源在 [素材许可](ART_LICENSES.md) 和 [下载清单](art/maps25/sources.json)。
- 只重做一张地图时可用 `& 'D:\blende\blender.exe' -b --factory-startup --python-exit-code 1 --python tools/maps25/forge.py -- dunes`。其余地图键为 harbor、polar、pier、neon。改动布局后重新烘焙导航并检查据点。用 `sites24.gd -- tune` 搜索并写入新点位，省略 tune 只检查。

## 重建和测试

PowerShell 从项目根目录运行。默认路径对应本机，换机可传 -Godot 和 -Blender。打包脚本使用项目本地 `.work/windows_release_x86_64.exe`，也可从已安装的 Godot 4.6.1 官方导出模板复制。源码包不含引擎、模板或导入缓存。

```powershell
.\tools\build.ps1
# 可选。-RebuildModels 会重新导出五张地图、碰撞、导航和雷达图，请先另存手工修改。
.\tools\build.ps1 -RebuildModels
```

生成或更新预览后再打包。图形测试需要可用的桌面会话。测试脚本会写入测试战绩、修改设置和截图。以下命令按顺序在项目根目录的新 PowerShell 会话执行，避免两个房主占用相同端口。

```powershell
$godot = 'D:\godot\Godot_v4.6.1-stable_win64_console.exe'
$python = 'D:\blende\5.3\python\bin\python.exe'
$env:APPDATA = Join-Path $PWD '.work\qa27'
$env:LOCALAPPDATA = $env:APPDATA
New-Item -ItemType Directory -Force -Path $env:APPDATA | Out-Null
& $godot --headless --path game --import
& $godot --headless --path game --script res://tests/sites24.gd
& $godot --path game --windowed --resolution 1920x1080 --audio-driver Dummy --disable-vsync --fixed-fps 60 --script res://tests/maps25.gd -- all cards
& $godot --path game --windowed --resolution 1920x1080 --audio-driver Dummy --disable-vsync --script res://tests/bench25.gd -- all
& $python tests/check27.py $godot
& $python tests/check24.py $godot --complete
& $python tests/network24.py $godot
& $python tests/lan.py $godot
& $python tests/lan.py $godot --sync
& $python tests/lan.py $godot --full
& $python tests/room23.py $godot
& $python tests/room23.py $godot --voice
& $godot --headless --path game --fixed-fps 60 --script res://tests/layout26.gd
& $godot --headless --path game --script res://tests/soak26.gd
& $godot --path game --windowed --resolution 1920x1080 --audio-driver Dummy --disable-vsync --fixed-fps 60 --script res://tests/layout26.gd
& $godot --path game --windowed --resolution 1920x1080 --audio-driver Dummy --disable-vsync --fixed-fps 60 --script res://tests/capture27.gd
& $godot --path game --windowed --resolution 1920x1080 --audio-driver Dummy --disable-vsync --script res://tests/bench27.gd
.\tests\release27.ps1
& $python tools/package.py
& $python tests/package27.py --source
```

`check24.py` 使用单独的测试存档，验证脚本退出码和完成标记。其余直接启动的脚本可能写入本机测试战绩，可先在独立 PowerShell 会话把 `$env:APPDATA` 和 `$env:LOCALAPPDATA` 设置为项目内的 .work 下的临时目录。读图需要已导入的工程。稳定性脚本用真实时间运行 1810 秒。成品自检由 `-- --offline-check` 显式触发，在不改比分的情况下跑完一场 9 BOT 对局、核对重开、五图材质与 HDR 资源后退出，不写入个人战绩。

独立的 `game/tests/navigation25.gd` 可从碰撞数据重新烘焙 `game/navigation`。应在导入后运行，再重新导入。正常构建无需重建美术或烘焙导航。

`game/tests/baseline26.gd` 用于在 V2.5 基线采集改版前的画面，有已存在文件保护。刷新局域网实拍时，另开一个独立测试进程运行 `--headless --script res://tests/advertise26.gd`，再用`--script res://tests/capture26.gd -- lan`。两个进程使用不同的测试存档。重新渲染透明装备图请用图形模式执行 `--script res://tests/icons.gd -- ui26` 并重新导入。无需重建模型。

### 重建 2.7 增量资源

工程已经包含导出文件。下面的命令仅用于重建分区骨架、动作库、声音与碰撞材质索引。复用深蓝的 47 骨骼和原地图构造逻辑，不需要重新烘焙地图。Blender 使用 5.3，命令在仓库根目录执行。

```powershell
$blender = 'D:\blende\blender.exe'
& $python tools/combat27/audio.py
& $blender -b --factory-startup --python-exit-code 1 --python tools/combat27/reactions.py
foreach ($level in 'harbor','dunes','polar','pier','neon') {
    & $blender -b --factory-startup --python-exit-code 1 --python tools/combat27/surfaces.py -- $level
}
& $godot --headless --path game --import
& $godot --headless --path game --script res://tests/rig27.gd
& $godot --headless --path game --script res://tests/reactions27.gd
& $godot --headless --path game --import
& $python tests/check27.py $godot
```

录制脚本使用单独测试存档。它会对准训练靶真实发射，报告片段调用对局的同一伤害入口以复现固定防护数值。录屏启用 Godot Movie Maker，MP4 仅需在制作端转码，游戏没有视频工具依赖。

```powershell
& $godot --path game --windowed --resolution 1280x720 --disable-vsync --fixed-fps 30 --write-movie "$PWD/.work/live27.avi" --script res://tests/capture27.gd -- movie
ffmpeg -i .work/live27.avi -c:v libx264 -crf 17 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart preview/v27/PortShift-V2.7.mp4
```
