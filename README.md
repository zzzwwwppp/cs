# 跃港行动 · Port Shift

Godot 4.6.1 与 GDScript 开发的原创低多边形第一人称竞技游戏。面向 Windows x64，使用 OpenGL 兼容渲染。运行时不需要外部服务、账号或开发工具。

![菜单实机画面](preview/menu.png)

## 启动与联机

- 在本机双击 [PortShift.exe](build/PortShift.exe)，或分发 [Windows 压缩包](build/PortShift-Win64.zip)，解压后运行。
- 点击「单人练习」进入 07 号工业货场。五个固定训练靶会在被击倒 3 秒后恢复。中央露天通道连接两队出生区，A、B 两侧仓库都有楼梯和平台。
- 局域网支持 2～10 人，计入房主。房主点击「创建房间」→「开启房间」。队友在「加入房间」输入房主显示的局域网 IPv4 地址，点击「连接房间」。多网卡时选择与队友同一局域网的地址。
- 使用 UDP 27816。若连接失败，检查游戏是否获准在 Windows 专用网络通信、房间是否满员、路由器是否开启了客户端隔离。同机双开可使用 127.0.0.1。
- 玩家自动加入人数较少的一队，双方均为 100 生命。队友不会互相造成伤害。击败对手得 1 分，阵亡后 3 秒复活。复活保护持续 1.2 秒，射击会提前结束保护。率先拿到 30 分获胜，房主可再开一局。
- 支持中途加入及断线清理。重新加入视为新玩家。房主关闭房间后，其他玩家返回主菜单。

![单人练习实机画面](preview/practice.png)

| 按键 | 功能 |
| --- | --- |
| WASD、鼠标 | 移动、转向 |
| 空格、Shift、Ctrl | 跳跃、加速、下蹲 |
| 鼠标左键、R | 射击、换弹。可按住左键连续射击 |
| 1、2、3 | 切换弧光、流萤、星爆 |
| Tab、Esc | 按住查看计分板、打开菜单 |

设置可调整灵敏度、音量、全屏与窗口。偏好、昵称和最近连接的地址保存至本机 Godot 用户目录下的 settings.cfg。

## 目录

| 路径 | 内容 |
| --- | --- |
| game/project.godot、main.tscn | 编辑器入口与主场景 |
| game/scripts/match.gd | 房间、ENet 同步、回合、得分、复活 |
| game/scripts/pilot.gd | 移动、镜头、装备状态、远端角色插值和姿态 |
| game/scripts/arena.gd | 关卡、光照、碰撞及练习靶 |
| game/scripts/interface.gd、sound.gd | 中文界面及运行时合成的原创音效 |
| art、game/assets | 六套 Blender 工程与 GLB，另有地图碰撞数据 arena.json |
| tools/model.py | Blender 自动建模、顶点色、导出及碰撞布局 |
| tools/build.ps1、tools/notices.gd | 发布打包、许可清单生成 |
| game/tests、tests | Godot 测试场景脚本及多进程驱动 |
| preview、build | 截图及 Windows 成品 |

## 开发与导出

本机已验证 Godot 4.6.1 stable 和 Blender 5.3。用 Godot 导入 game/project.godot 后按 F5。普通开发直接使用已生成的 GLB，无需再次运行 Blender。

在项目根目录用 PowerShell 执行以下命令。第二条会重新生成并覆盖 art 和 game/assets 中的对应模型、碰撞数据，若手工调整过模型请先另存。

```powershell
.\tools\build.ps1
.\tools\build.ps1 -RebuildModels
```

脚本默认使用本机 D 盘工具路径，换机可用 -Godot 和 -Blender 指定可执行文件。导出预设使用项目本地 .work/windows_release_x86_64.exe。当前机器已准备好模板。其他机器可安装 Godot 4.6.1 的官方导出模板后运行脚本，脚本会从用户模板目录复制对应文件。也可以手动将该文件放入 .work。源码压缩包不包含引擎、导出模板和导入缓存。

## 验证

在根目录运行。测试脚本调用本机可执行文件，无需第三方 Python 包。先关闭其他占用 UDP 27816 的房间。

```powershell
$godot = 'D:\godot\Godot_v4.6.1-stable_win64_console.exe'
$python = 'D:\blende\5.3\python\bin\python.exe'
& $godot --headless --path game --script res://tests/solo.gd --fixed-fps 60
& $python tests/lan.py $godot
& $python tests/lan.py $godot --full
& $godot --path game --windowed --resolution 1280x720 --script res://tests/screens.gd
```

- 单人测试覆盖移动、跳蹲冲刺、换弹、装备切换、命中、靶标复活、楼梯、箱体碰撞和菜单。
- 快速网络测试先建立两人对局，再加入八个实例，验证 5 对 5、同步、断线、复活和再来一局。最后将一方预置到 29 分，检查决胜分。
- 完整对局测试让两个进程在中央通道对战，客户端复活后返回中央。使用正常计时、伤害、装填、复活和得分逻辑，从 0 分累计到 30 分，核对双方结算。
- 上述联机测试通过本机 ENet 回环地址完成。独立 Windows EXE 已单独启动验证。未实测不同实体电脑之间的网络环境。

## 联机范围

为保持局域网操作响应，移动由玩家本机模拟，房主检查基本位置范围和当前生命轮次，统一判定命中、弹药、生命、比分与复活。客户端每秒最多约 30 次更新移动，房主每秒约 20 次发送状态，关键事件可靠发送。远端角色插值显示。房间针对可信局域网设计，不含公网匹配、反作弊或房主迁移。

![仓库侧路实机画面](preview/yard.png)
