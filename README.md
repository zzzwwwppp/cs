# 跃港行动 · Port Shift 2.1

Godot 4.6.1 + GDScript 原创局域网第一人称竞技游戏。Windows x64，兼容 OpenGL。运行时无需外网、账号或开发工具。

![主菜单](preview/menu.png)

在浏览器打开 [建模对比](preview/compare.html)，拖动分界线查看五张地图和双队角色的实机变化。原版画面保存在 `preview/before/`。

## 开始游戏

本机可双击 `build/PortShift.exe`。分发 `build/PortShift-Win64.zip` 后请先解压。源码工程通过 Godot 导入 `game/project.godot`，完成导入后按 F5。V1 和 V2 的网络协议不同，所有玩家应统一使用 V2。

- 在右下角选择地图，进入单人练习，或者创建 2～10 人房间。队友输入房主的 IPv4，使用 UDP 27816。同机测试可用 127.0.0.1。
- B 打开补给，1～5 或滚轮切换，Q 切回，G 丢弃，E 拾取，F 检视。右键循环开镜，按住模式用滚轮切倍率。房主可在 Esc 菜单切图重开。
- [完整操作及经济规则](PLAY.txt) · [装备、道具与地图图册](GALLERY.md) · [更新记录](CHANGELOG.md) · [实测报告](TEST_REPORT.md)

![补给菜单](preview/shop.png)
![四倍镜](preview/zoom4.png)

## 工程结构

| 路径 | 用途 |
| --- | --- |
| game/main.tscn、scripts/match.gd | 主场景、主机裁决、选装与 ENet 同步 |
| game/gear/*.tres | 24 项装备属性。ID 00～14 为射击装备，15～23 为道具 |
| game/scripts/spec.gd、catalog.gd | 自定义 Resource 及有序注册表。新增条目时保持索引与 ID 相同 |
| game/scripts/pilot.gd | 角色移动、单相机视野、程序动画、远程外观 |
| game/scripts/field.gd、fx.gd | 房主投掷碰撞、掉落物、区域计时、特效池 |
| game/scripts/arena.gd | 地图切换、独立天光、碰撞、静态训练靶、导航预留 |
| game/scripts/interface.gd、lens.gdshader | 中文菜单、计分、补给、瞄准镜 |
| game/scripts/sound.gd | 原创合成音效、环境音及播放池 |
| art/、game/assets/ | Blender 工程、GLB、场景碰撞 JSON |
| game/icons/、game/cards/、preview/ | 实机生成的透明图标、地图卡片和截图 |
| tools/shapes.py、model.py、kit.py、districts.py、scenery.py | 共享建模函数、货场及角色、装备、分区布局、场景细节 |
| game/tests/、tests/lan.py | 场景测试、渲染工具、多进程测试 |

## 平衡及内容调整

调整 `game/gear/NN.tres` 中的 capacity、power、interval、load_time、price、optics、radius、duration 等字段。空 optics 表示普通准星，1 为红点，2、4、8 为倍率。每款装备复用一套分件 GLB，根据 first、third 和 drop 切换手部、细节及标记。装备视角、待机、移动、开镜、切换、换弹、检视和使用动画由代码按参数计算。修改外形或 optics 后可重新生成模型和图标。

房主负责命中、伤害、生命、护甲、货币、购买、掉落、投掷和胜负。玩家本机模拟移动并向房主报告，房主检查范围及生命轮次。动态姿态采用约 20 Hz 状态快照与远端插值，库存、地图和场景事件通过可靠消息同步。适用于可信局域网。没有公网匹配、反作弊、房主迁移或 AI 寻路。各地图仅预留 NavigationRegion3D。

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
foreach ($test in 'solo','controls','optics','items','levels') {
    & $godot --headless --path game --fixed-fps 60 --script "res://tests/$test.gd"
}
& $python tests/lan.py $godot
& $python tests/lan.py $godot --sync
& $python tests/lan.py $godot --full
foreach ($test in 'icons','levels','sights') {
    & $godot --path game --fixed-fps 60 --resolution 1280x720 --script "res://tests/$test.gd"
    & $godot --headless --path game --import
}
```
