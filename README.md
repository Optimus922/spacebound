# 潮汐信标 / Tidewake

原创 2D 像素探索沙盒，项目暂名。第一阶段是单星球、单人、离线的可玩原型，不是商店发行版。

- `build/Tidewake/Tidewake.exe`：Windows x86_64 试玩版，无需单独安装引擎。
- `试玩说明.txt`：按键、任务、备份路径与操作提示。
- `preview/`：Godot 实机截图、无声演示视频。`landing.png` 是正常开局；图集中的其他场景用测试脚本设置时间、物资及位置。视频通过游戏内的输入和交互逻辑录制。
- `game/project.godot`：Godot 4.6.3 工程，Compatibility 渲染器，640 x 360 基准分辨率。
- `tools/`：项目像素画的 Python 源码。PNG 已随工程提供，游戏运行不依赖 Python。
- `notices/`：引擎与字体许可，发布时一起保留。
- `PROJECT_CHATLOG.md`：项目需求、阶段成果和后续开发上下文，便于在其他机器继续工作。

## 开发

用 Godot 导入 `game/project.godot`，按 F6 或 F5 运行主场景。也可在项目根目录用 PowerShell：

```powershell
$godot = 'H:\download\Chrome\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64_console.exe'
& $godot --headless --path game --import
& $godot --path game -- --isolated
& $godot --headless --path game --fixed-fps 60 --script res://tests/smoke.gd
& $godot --headless --path game --fixed-fps 30 --script res://tests/reel.gd
& $godot --path game --fixed-fps 60 --script res://tests/gallery.gd -- "--out=$PWD/preview"
```

`--isolated` 不读写正常存档。`smoke.gd` 在独立临时文件中验证存读档和损坏恢复。`reel.gd` 以键鼠事件走完采集、制作、修复、下矿、解码首个信号舱及召回。录制时去掉 `--headless` 并传入 `-- --frames=已有目录的绝对路径`。在 30 fps 下将 `f%05d.png` 用最近邻放大到 1280 x 720 后编码为 H.264。

生成图像：`python tools/art.py`。本机验证环境为 Python 3.13、Pillow 12.2.0。使用固定种子及像素绘制指令，不下载任何美术资源。改图请修改对应的 `tools/*.py`，直接修改导出的同名 PNG 会在重建时被覆盖。

导出：`powershell -NoProfile -File tools/package.ps1`。本机缓存位于 `.cache/templates/`。迁移机器时，从与编辑器完全匹配的官方模板包中提取 `templates/windows_release_x86_64.exe` 和 `templates/windows_debug_x86_64.exe` 到 `.cache/templates/`，或将预设中的两个自定义模板路径清空并安装官方模板。

## 结构

| 模块 | 责任 |
| --- | --- |
| `planet.gd` / `ground.gd` | 确定性地貌、双层地块、矿脉、植被和任务房间；按行合并碰撞 |
| `pilot.gd` / `foe.gd` | Godot 角色物理、移动、喷射、两类敌人 |
| `actions.gd` / `inventory.gd` | 采集、建造、拆除、枪械、道具、配方及材料结算 |
| `view.gd` / `darkness.gdshader` | 分层视差、角色帧、昼夜、动态灯光、粒子 |
| `hud.gd` | 中文状态栏、任务、制作、地表地图和暂停界面 |
| `game.gd` / `save.gd` | 主循环、任务、输入、单槽存档、版本校验和备份 |

## 资产记录

角色、装备、地貌、界面像素图、建筑和敌人均由本项目脚本绘制，未提取或描摹参考游戏的贴图、代码、角色、地图或剧情。未使用 Unity 或外部生成式图像服务。当前不含音轨。

| 组件 | 来源 | 版本与记录 |
| --- | --- | --- |
| Godot | [官方构建](https://github.com/godotengine/godot-builds/releases/tag/4.6.3-stable) | 4.6.3.stable.official.7d41c59c4；MIT 及组件声明见 `notices/GODOT-*` |
| Fusion Pixel Font | [发行包](https://github.com/TakWolf/fusion-pixel-font/releases/tag/2026.11.10) | 12px monospaced zh_hans，未改字形；SIL OFL 1.1 和上游许可见 `notices/OFL.txt`、`notices/LICENSES/` |

已核对下载包 SHA-256：

```text
3fbe2c0e2dec9d537ab9ec97bcf8da91dcf23357fc51f67092dd068d839290a8  Godot_v4.6.3-stable_export_templates.tpz
2d13900c20b57a01c00eea13b1f050a96a3392d1db7fbf2b1b6b8aee59ca7859  fusion-pixel-font-12px-monospaced-ttf-v2026.11.10.zip
```

## 后续里程碑

1. 试玩反馈：先核对移动手感、矿物辨识、制作节奏和洞穴难度。当前只有一个活动存档，新世界会替换旧进度；未做联网和手柄支持。
2. 航行原型：登陆艇内部、航图、第二颗不同引力的星球、跨星球持久化、可放置工作站和仓储。
3. 内容扩展：更多生物行为、遗迹事件、装备分支、生态与任务线。补齐来源可追溯的音效及配乐。
4. 商业化准备：核查最终名称和资产许可、键位自定义、手柄、多语言、存档迁移、性能与兼容性测试、外部试玩、发行构建和商店材料。当前没有上传、签名或接入 Steam 服务。
