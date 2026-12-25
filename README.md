# 潮汐信标 / Tidewake

原创 2D 像素探索沙盒，项目暂名。第二阶段 **0.2.0 双星回声**，单人离线试玩版。

![弦霜星实机截图](preview/frost.png)

[32 秒带声实机演示](preview/Glass-Orbit.mp4) · [双星航图](preview/orbit.png) · [音叉校准](preview/tuner.png) · [音量设置](preview/mixer.png)

修复霁潮星信标后，在登陆艇旁按 `E` 再按回车，前往重力为 0.48 g 的弦霜星。用 `M` 找到三座音叉，靠近按 `E`，待“回传频谱”出现后用 `1` 至 `4` 或鼠标复奏。数字和灯光足以在静音时完成。全部校准后，离子枪每发耗能从 7 降至 4，返航后依然有效。

- `build/Tidewake/Tidewake.exe`：本地导出的 Windows x86_64 试玩版，独立运行。支持读取 0.1.0 存档，保存后升级至 v2，升级前建议备份。
- `build/Tidewake/Voyage.cmd`：试航模式，已修复信标、装备背包并在艇旁出生，不读取或覆盖正式存档和音量。构建目录和压缩包由打包脚本在本地生成。
- `试玩说明.txt`：按键、任务、备份路径与操作提示。
- `preview/`：Godot 截图与演示。`Glass-Orbit.mp4` 使用游戏实际混音和脚本输入，预置共振芯和天气时间；`Tidewake-Gameplay.mp4` 是第一阶段的无声录像。图集部分场景预置时间、物资和位置。
- `game/project.godot`：Godot 4.6.3 工程，Compatibility 渲染器，640 x 360 基准分辨率。
- `tools/`：像素画和声音的生成脚本。PNG、OGG 和 WAV 已随工程提供，运行游戏不依赖 Python。
- `notices/`：引擎与字体许可、音频来源，发布时一起保留。
- `PROJECT_CHATLOG.md`：项目需求、阶段成果和后续开发上下文，便于在其他机器继续工作。

## 开发

用 Godot 导入 `game/project.godot`，按 F6 或 F5 运行主场景。也可在项目根目录用 PowerShell：

```powershell
$godot = 'H:\download\Chrome\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64_console.exe'
& $godot --headless --path game --import
& $godot --path game -- --isolated
& $godot --path game -- --voyage
& $godot --headless --path game --fixed-fps 60 --script res://tests/smoke.gd
& $godot --headless --path game --fixed-fps 60 --script res://tests/voyage.gd
& $godot --path game --fixed-fps 60 --script res://tests/voyage.gd -- "--out=$PWD/preview"
& $godot --headless --path game --fixed-fps 30 --script res://tests/reel.gd
& $godot --path game --fixed-fps 60 --script res://tests/gallery.gd -- "--out=$PWD/preview"
```

`--isolated` 从头开始但不读写正常存档，`--voyage` 直接试航。`smoke.gd` 验证基础玩法、存读档和损坏恢复。`voyage.gd` 验证双星往返、地貌和任务持久化、旧档迁移、天气和音频切换、音叉及奖励。提供 `--out` 时还会录制七张截图，需启用渲染。`reel.gd` 以键鼠事件走完采集、制作、修复、下矿、解码首个信号舱及召回。

重录第二阶段带声演示（在仓库根目录运行，需 FFmpeg）：

```powershell
New-Item -ItemType Directory -Force .cache | Out-Null
& $godot --path game --write-movie "$PWD/.cache/glass-orbit.avi" --fixed-fps 30 --script res://tests/listening.gd
ffmpeg -y -i .cache/glass-orbit.avi -vf scale=1280:720:flags=neighbor -pix_fmt yuv420p -c:v libx264 -preset fast -crf 17 -c:a aac -b:a 192k -movflags +faststart preview/Glass-Orbit.mp4
```

生成图像：`python tools/art.py`。本机验证环境为 Python 3.13、Pillow 12.2.0。使用固定种子及像素绘制指令，不下载任何美术资源。改图请修改对应的 `tools/*.py`，直接修改导出的同名 PNG 会在重建时被覆盖。

生成声音：安装 NumPy（本机 2.5.5），确保支持 `libvorbis` 的 `ffmpeg` 在 PATH 上，再执行 `python tools/soundtrack.py`。完成后重新导入 Godot 工程。此操作会覆盖同名声音。仅玩游戏或编辑 GDScript 时无需执行。

导出：`powershell -NoProfile -File tools/package.ps1`。本机缓存位于 `.cache/templates/`。迁移机器时，从与编辑器完全匹配的官方模板包中提取 `templates/windows_release_x86_64.exe` 和 `templates/windows_debug_x86_64.exe` 到 `.cache/templates/`，或将预设中的两个自定义模板路径清空并安装官方模板。

## 结构

| 模块 | 责任 |
| --- | --- |
| `planet.gd` / `ground.gd` | 确定性地貌、双层地块、矿脉、植被和任务房间；按行合并碰撞 |
| `pilot.gd` / `foe.gd` | Godot 角色物理、移动、喷射、两类敌人 |
| `actions.gd` / `inventory.gd` | 采集、建造、拆除、枪械、道具、配方及材料结算 |
| `view.gd` / `darkness.gdshader` | 分层视差、角色帧、昼夜、动态灯光、粒子 |
| `hud.gd` / `tuner.gd` | 中文界面、地图、航图、音叉出题与复奏、音量设置 |
| `game.gd` / `save.gd` | 主循环、航行、单槽双星存档、版本迁移和备份 |
| `sound.gd` / `default_bus_layout.tres` | 分轨混音、方位与衰减、天气和洞穴环境、星球主题切换、限幅 |

## 资产记录

角色、装备、地貌、界面像素图、建筑和敌人均由本项目脚本绘制，未提取或描摹参考游戏的贴图、代码、角色、地图或剧情。未使用 Unity 或外部生成式图像服务。

霁潮星使用 [《红叶潮间》](game/audio/red_canopy.ogg)（80 秒），弦霜星使用 [《玻璃轨道》](game/audio/glass_orbit.ogg)（120 秒）。两首曲子、7 个环境与机械循环、48 个短音效均由[项目合成脚本](tools/soundtrack.py)生成，无外部录音、音色包或 MIDI 输入。制作记录见 [AUDIO.txt](notices/AUDIO.txt)。`Esc` → 声音设置可分开调整背景音乐、环境天气、动作音效，正式模式保存至 `user://tidewake_mix.cfg`。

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

1. 试玩反馈：核对两星音量平衡、长期聆听感受、低重力手感与音叉难度。当前只有一个活动存档，新世界会替换两星进度。
2. 基地与航行：登陆艇内部、可放置工作站和仓储。
3. 内容扩展：更多生物行为、遗迹事件、装备分支、生态与任务线。
4. 商业化准备：核查最终名称和资产许可、键位自定义、手柄、多语言、存档迁移、性能与兼容性测试、外部试玩、发行构建和商店材料。当前没有上传、签名或接入 Steam 服务。
