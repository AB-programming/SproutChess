# 芽芽棋境 v0.6 · 时光沙漏

[开发进度与历版完成清单](docs/开发进度.md) · [试玩说明](docs/试玩说明.txt) · [最新验收记录](docs/沙漏验收.md)

Windows 离线 3D 养成自走棋原型。默认进入六关远征，也可从棋盘进入雪铃山径、无尽试炼或林间演练场。每次远征重新分配金币、培养等级、选择祝福。灵兽亲密度、星砂、熟练度、装备、伙伴战绩、试炼纪录和雪星会跨远征保留。没有账号、付费或联网功能。

## 试玩

双击 `dist/SproutChess/SproutChess.exe`。也可以完整解压 `dist/SproutChess-v0.6-Win64.zip` 后双击其中的程序。保留同目录的 `.pck`。详见 [中文说明](docs/试玩说明.txt) 和 [本版验收记录](docs/沙漏验收.md)。

从伙伴营地挑选三人，用金币招募、升级，激活组合羁绊。过关选择祝福。左键拖蓝方，Esc 取消，空格开战或暂停，Q 施放春雨，E 施放落雷，F2 切换画质，F11 全屏。演练场里可对比两套预设站位，不会改变远征进度。

### 时光沙漏

在结算页点击「时光沙漏」，试试把原局的落雷换成救急的春雨。[夜巡回放](docs/夜巡回放.png) · [试演对比](docs/试演对比.png) · [带入重试](docs/战术计划.png)

1. 拖动时间轴，或点击左侧关键事件跳转。空格播放或暂停，方向键左右各移动半秒，支持 0.5、1、2 倍速。点击施法事件会停在用掉次数之前。
2. 在远征、雪境和试炼中，可以按 Q、E 或已解锁的 R 试放战术。更早的施法保留，从当前时刻起改用新选择。「重新选招」会清除试演里的施法安排，跳到第 2 秒。
3. 「寻找胜机」抽样比较不同施法时间，包含不施法、原局方案和已解锁的战术。有双生花祝福时，还会尝试冷却结束后接第二招。推荐结果优先考虑胜负、胜局存活人数和剩余生命，不保证找到所有胜局。
4. 「恢复原局」切回原回放。按 Esc 返回真实结算，胜负和奖励保持不变。演练场只提供回看。
5. 远征或雪境失败、平局时，可将有施法的试演方案「带入重试」。返回布阵后确认开战，下一场会按游戏时间自动施放。点击紫色计划栏或成功手动施法，可取消剩余安排。远征重试加成和阵容变化可能改变结果。

回放只在本次结算内提供。换模式、重开或退出游戏会清除临时计划。

### 灵兽同行

从布阵页顶部的[灵兽园](docs/灵兽园.png)选择一只灵兽和一名出战伙伴，再点右下方确认。三只都能免费选择，不占棋格。右键点击己方棋子可更换跟随对象，替换伙伴时灵兽留在原出战位置。想取消同行，回灵兽园点击「休息」。

| 灵兽 | 技能触发条件 | 一星、二星、三星效果 |
| --- | --- | --- |
| 炭火龙 | 伙伴每命中 3 次 | 对目标与附近敌人各造成 18、24、30 点伤害 |
| 云朵鲸 | 开场和伙伴每命中 3 次 | 为伙伴与附近友军刷新 18、24、30 点护盾，不叠加 |
| 花蜜蜂 | 伙伴每命中 2 次 | 为生命比例最低的友军回复 16、22、28 点生命，靠近伙伴时多回一半 |

试试让云朵鲸跟随射手，把两名前排放在射手的斜前方，拖动时观察[护盾覆盖人数](docs/灵兽布阵.png)。战斗中按触发时的距离判定，溅射不会额外蓄力。战报单列灵兽的实际伤害、吸收量或治疗量。

远征每胜一关，同行灵兽获得 1 点亲密度，夜巡胜利获得 2 点。达到 3 点和 8 点时各升一星。雪境和试炼沿用已解锁的星级，可以临时换搭配，返回远征恢复原选择。这两个模式不增加亲密度。演练场保持无灵兽。

### 雪铃山径

点击标题右侧的雪花按钮打开 [雪境地图](docs/雪境地图.png)。远征已通关时也能从结算页进入。任选五名伙伴中的三名，固定 2 级，每关开战前都可免费换人。雪兔每两次命中会冻结目标，霜角鹿王的第三击会冻住全队。

首关把近卫放在青色盾牌格、射手放在橙色双剑格。符文根据开战时的站位生效，伙伴离开格子后效果保持到这场结束。烈阳使攻击提高 45%，坚冰使生命提高 55%，风铃使攻击间隔缩短 30%。

每关最多 3 星，分别奖励获胜、全员存活和完成关卡目标。可以在不同胜局中分次完成。每颗新星奖励 1 星砂，9 星永久解锁战术 R，冻结敌方全队 1.8 秒。冰封可在雪境、远征、试炼中使用，与 Q 和 E 共用施放次数。退出雪境恢复原远征，雪境只保存摘星与解锁进度。

### 其他玩法

- 在星辉工坊查看伙伴档案、旋转 3D 模型和预览动作。用星砂打造六件装备，任意转交。熟练度达到 8 点解锁每名伙伴的专长。
- 远征布阵时开启夜巡。敌方生命提高 25%，陨星会袭击扎堆的伙伴。胜利额外获得 2 星砂和 1 熟练度。
- 在无尽试炼中任选三人，每 4 波夜巡、每 5 波菇王。每突破一波最高纪录奖励 1 星砂。失败、平局或退出后结束试炼，远征进度保持原样。

v0.6 和 v0.5 共用 `user://firefly-v5.save` 及备份。如果都不可用，依次尝试迁移 v0.4、v0.3、v0.2 的本机旧档，保留迁移来源。直接从 v0.2 导入时每次历史通关补发 3 星砂，最多计算 100 次。

## 工程

每次提交新功能或修复时，同步更新[开发进度](docs/开发进度.md)，写明玩家可见的变化、验证结果和仍待验证的事项。

使用 Godot 4.5.1 Standard x86_64、GDScript 和 Vulkan Mobile。用 Godot 导入 `game/project.godot`，按 F5 运行。工程不依赖外部插件或 Blender。使用 Godot 生成的配置和资源唯一标识文件可以一起提交。

| 文件 | 用途 |
| --- | --- |
| `game/rules.gd` | 职业、属性、攻速、射程、双方站位、计时和落点合法性 |
| `game/battle.gd` | 每秒 60 个逻辑步，广度优先寻路，预留起点和终点，弹丸与同一逻辑步命中结算 |
| `game/replay.gd`、`replay_view.gd`、`tactic_search.gd` | 战斗回放、时间轴、试演、候选施法方案比较和重试计划面板 |
| `game/familiar.gd`、`spirit_view.gd`、`spirit_model.gd`、`spirit_gallery.gd` | 灵兽技能和成长、选择与战报、三维模型和灵兽园展示 |
| `game/main.gd` | 输入和布阵、战斗、最后一击停留、结算四个阶段 |
| `game/expedition.gd` | 关卡、试炼波次、换人、等级、羁绊、祝福、结算和存档迁移 |
| `game/snow.gd`、`snow_view.gd`、`snow_field.gd` | 六关数据、符文和评分、山径地图、雪景与冰封特效 |
| `game/collection.gd` | 伙伴档案、熟练度、专长、装备和历史纪录 |
| `game/showcase.gd`、`workshop_view.gd` | 3D 伙伴展示、工坊、装备交互和夜巡预警 |
| `game/journey_view.gd` | 营地、敌情预览、战报、战术反馈、远征手册和通关界面 |
| `game/shapes.gd`、`garden.gd`、`piece.gd` | 程序化三维造型、林地和棋盘缓存、分部关节动画和灯光 |
| `game/hud.gd`、`chimes.gd` | 中文界面、血条、弹道和程序合成短音效 |
| `game/tests` | 无界面的规则测试与有画面的自动试玩 |
| `tests/licenses.gd` | 从引擎生成 Godot 和随附组件许可清单 |

## 重新构建

准备 [Godot 4.5.1 官方标准版与同版本导出模板](https://godotengine.org/download/archive/4.5.1-stable/)。本机已在工作区 `.tools/godot` 放置开发工具和 Windows x86_64 模板，源代码压缩包不含工具链。在项目根目录使用 PowerShell 7 执行以下命令。

```powershell
./build.ps1
```

换电脑时可以使用 `./build.ps1 -Godot 'D:/Godot/Godot_v4.5.1-stable_win64_console.exe'` 指定引擎路径。脚本依次运行规则、进度和无窗口自动试玩测试，导出程序、收集许可并打包。下列命令分别跑时光沙漏、灵兽、雪境、远征、精致模式演练和流畅模式演练。测试会静音，不会覆盖玩家进度。

```powershell
./dist/SproutChess/SproutChess.exe --fullscreen --log-file "$PWD/artifacts/release-replay.log" -- --tour --replay --fast
./dist/SproutChess/SproutChess.exe --fullscreen --log-file "$PWD/artifacts/release-spirits.log" -- --tour --spirits --fast
./dist/SproutChess/SproutChess.exe --log-file "$PWD/artifacts/release-snow.log" -- --tour --snow --fast --capture
./dist/SproutChess/SproutChess.exe --log-file "$PWD/artifacts/release-tour.log" -- --tour --workshop --fast --capture
./dist/SproutChess/SproutChess.exe --fullscreen --log-file "$PWD/artifacts/quality.log" -- --verify
./dist/SproutChess/SproutChess.exe --fullscreen --log-file "$PWD/artifacts/fast.log" -- --verify --fast
```

在 `--tour` 后附加 `--spirits` 会带三只灵兽分别挑战首关，附加 `--snow` 会试打雪境六关，附加 `--workshop` 会先检查试炼、装备和夜巡再跑远征。各项测试都可附加 `--capture` 在程序旁的 checks 目录生成游戏截图。截屏有额外开销，性能测试应单独运行。日志中的 `TOUR failures=0`、`VERIFY failures=0` 分别表示章节和演练场的自动检查通过。

## 素材记录

本原型的模型、动作、界面图形、视觉效果和提示音均由仓库内的代码生成。中文调用系统字体，优先 Microsoft YaHei UI，未分发字体文件。引擎作者为 Godot Engine contributors、Juan Linietsky 和 Ariel Manzur。引擎使用 MIT 许可，分发时保留包内 `Godot-LICENSES.txt`，其中包含引擎版权、许可文本及关联组件声明。未从参考游戏提取模型、音效或界面素材。
