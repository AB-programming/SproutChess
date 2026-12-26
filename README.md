# 芽芽棋境 v0.2 · 萤火远征

Windows 离线 3D 养成自走棋原型。默认进入六关远征，也能切换到原来的林间演练场。暂定成长周期为一次远征，保留通关次数和荆棘难度解锁。没有账号、付费或联网功能。

## 试玩

双击 `dist/SproutChess/SproutChess.exe`。也可以完整解压 `dist/SproutChess-v0.2-Win64.zip` 后双击其中的程序。保留同目录的 `.pck`。详见 [中文说明](docs/试玩说明.txt) 和 [远征验收记录](docs/远征验收.md)。

从伙伴营地挑选三人，用金币招募、升级，激活组合羁绊。过关选择祝福。左键拖蓝方，Esc 取消，空格开战或暂停，Q 施放春雨，E 施放落雷，F2 切换画质，F11 全屏。演练场里可对比两套预设站位，不会改变远征进度。

## 工程

使用 Godot 4.5.1 Standard x86_64、GDScript 和 Vulkan Mobile。用 Godot 导入 `game/project.godot`，按 F5 运行。工程不依赖外部插件或 Blender。使用 Godot 生成的配置和资源唯一标识文件可以一起提交。

| 文件 | 用途 |
| --- | --- |
| `game/rules.gd` | 职业、属性、攻速、射程、双方站位、计时和落点合法性 |
| `game/battle.gd` | 每秒 60 个逻辑步，广度优先寻路，预留起点和终点，弹丸与同一逻辑步命中结算 |
| `game/main.gd` | 输入和布阵、战斗、最后一击停留、结算四个阶段 |
| `game/expedition.gd` | 关卡和难度、伙伴等级、换人、羁绊、祝福、结算和本地存档 |
| `game/journey_view.gd` | 营地、敌情预览、战报、战术反馈、远征手册和通关界面 |
| `game/shapes.gd`、`garden.gd`、`piece.gd` | 程序化三维造型、静态林地缓存、分部关节动画和灯光 |
| `game/hud.gd`、`chimes.gd` | 中文界面、血条、弹道和程序合成短音效 |
| `game/tests` | 无界面的规则测试与有画面的自动试玩 |
| `tests/licenses.gd` | 从引擎生成 Godot 和随附组件许可清单 |

## 重新构建

准备 [Godot 4.5.1 官方标准版与同版本导出模板](https://godotengine.org/download/archive/4.5.1-stable/)。本机已在工作区 `.tools/godot` 放置开发工具和 Windows x86_64 模板，源代码压缩包不含工具链。在项目根目录使用 PowerShell 7 执行以下命令。

```powershell
./build.ps1
```

换电脑时可以使用 `./build.ps1 -Godot 'D:/Godot/Godot_v4.5.1-stable_win64_console.exe'` 指定引擎路径。脚本依次运行规则、进度和无窗口自动试玩测试，导出程序、收集许可并打包。下列命令分别跑远征、精致模式演练和流畅模式演练。测试会静音，不会覆盖玩家进度。

```powershell
./dist/SproutChess/SproutChess.exe --log-file "$PWD/artifacts/release-tour.log" -- --tour --fast --capture
./dist/SproutChess/SproutChess.exe --fullscreen --log-file "$PWD/artifacts/quality.log" -- --verify
./dist/SproutChess/SproutChess.exe --fullscreen --log-file "$PWD/artifacts/fast.log" -- --verify --fast
```

在 `--verify` 后附加 `--capture` 可在程序旁的 checks 目录生成游戏截图。截屏有额外开销，性能测试应单独运行。日志包含分阶段耗时与测试结果，`VERIFY failures=0` 表示自动检查全部通过。

## 素材记录

本原型的模型、动作、界面图形、视觉效果和提示音均由仓库内的代码生成。中文调用系统字体，优先 Microsoft YaHei UI，未分发字体文件。引擎作者为 Godot Engine contributors、Juan Linietsky 和 Ariel Manzur。引擎使用 MIT 许可，分发时保留包内 `Godot-LICENSES.txt`，其中包含引擎版权、许可文本及关联组件声明。未从参考游戏提取模型、音效或界面素材。
