# 潮汐信标 / Tidewake

原创 2D 像素探索沙盒，项目暂名。单人离线试玩版，基于 **0.2.0 双星回声** 新增序章「来自长夏的回声」、生物群落、深层探索、第三颗星球澜汐星、武器工坊与宝箱。

**熔潮试炼**：正式模式中，修复霁潮星信标、解码三座地下信号舱，在 X 0、深度 371 米同步星核后，再按 E 挑战熔潮守望者。避开冲刺线，半血后甲壳展开，改为交替发射五枚和六枚扇形弹幕。远离平台或死亡可回来重试。击败后跟随金色标记，靠近守望者宝箱按 E 开启，获得一把未拥有的组合枪及材料。开箱后，四把组合枪才可在工坊制作或从未开启的深层遗物箱获得。此前开出组合枪的奖励改为额外 5 潮晶；旧档已有枪可继续用。镜头震动默认关闭，Esc 可以重新开启。

`build/Tidewake-Trial.app` 或 `-- --trial`：独立雨天试玩，预置三舱进度、红棱激光枪和材料。远离着陆点，在露天地表寻找雨翎鳐；M → K 到星核，E 同步，再按 E 挑战。雨势随时间渐入渐出，每场雨翎鳐击杀可得 3 根感应须。

In the campaign, repair the beacon, decode all three Breaktide pods, link the core at X 0 / 371 m and press E again. Defeat the Tide Warden and press E at its gold chest to unlock hybrid recipes and drops. In `Tidewake-Trial.app`, find a Rainfin outdoors away from spawn, then use M → K and press E twice. Camera shake defaults to off; toggle it with Esc.

右上角按 Y / U / J 或点击地图、地区、任务独立切换。默认只显示 61 × 33 格小地图。白色为自己，红色为敌人，金色为首领，青色为无人机和补氧水母。点击图面打开大地图。

Toggle the minimap, area and quest with Y / U / J. Click the minimap to expand. Dodge the Warden’s charge, then weave between alternating five- and six-shot volleys when the shell splits at half health.

![守望者宝箱](preview/Prize.png)

![小地图与两阶段战斗](preview/Warden.png)

**防具试玩**：`build/Tidewake-Gear.app` 或 `-- --gear` 从临时装备面板开始，材料足够制作全部八件装备。正式模式按 V 或从背包进入。上下选择，回车制作并穿上，再按卸下；同槽自动替换，重新装备免费。铁壳全套接触减伤 40%，潜潮全套减伤 22% 并降低一半耗氧。饰品二选一：回流线圈在能量恢复时每秒多回 10 点，星核护符将星核液伤害减半，可与星核同步叠加。

Open `Tidewake-Gear.app` for a temporary run with supplies. Press V for gear, use the arrows to select and Enter to craft, equip or remove. Iron grants 40% contact resistance. Dive grants 22% and halves oxygen use. Equip one charm for faster energy recovery or protection from core pools.

![装备面板](preview/Gear.png)

**采掘试玩**：打开 `build/Tidewake-Mining.app` 或使用 `-- --mining`，自带相位镐。选中 `1`，按住左键挖矿；按 `X` 或点击快捷栏左侧的网格切换范围。2×2 对准格线交点，3×3 对准中心格。青色小格是本次会挖掉的地块，一轮按最硬一格计时，每格分别入包。临时试玩不读写正式进度。

Open `Tidewake-Mining.app` to try the phase pick without touching your save. Press `1` and hold left click to mine. Use `X` or click the grid beside the hotbar to switch sizes. Aim at a grid intersection for 2×2 and a tile center for 3×3. In the campaign, craft the alloy and phase picks with `B`.

![强化镐、相位镐和三格矿道实机对比](preview/Mining.png)

**武器试玩**：打开 `build/Tidewake-Arsenal.app` 或使用 `-- --arsenal`，从带武器箱的遗迹开始，附有全套制作材料。`E` 开箱，回车立即装备，`G` 打开武器工坊，`Q` 轮换已拥有的枪，`2` 取枪，按住左键射击。试玩模式不读写正式进度。

Open `Tidewake-Arsenal.app` for a temporary run with crafting supplies. Press `E` at the cache, `Enter` to equip, `G` to craft, `Q` to cycle guns, `2` to draw, and hold left click to fire. Use `M` then `Z` to see unopened caches on the local map.

九把枪共用武器库。旧 v6 存档保留原有七把枪的解锁状态；新增两把在通过熔潮试炼后可从工坊制作或深层遗物箱获得。

Veil Dart homes through rock and hits one foe. Orbit Ray locks onto a visible enemy on each pulse and stops at walls. Rift Lance pierces walls and enemies in a straight line.

![组合武器工坊](preview/Hybrids.png)

![遗迹、开箱与组合武器配方](preview/Arsenal.png)

- 正式模式下，先用离子枪击败甲兽，再用 4 铜、5 赤杉木和 2 硬甲片制造绽火霰弹枪。飞鳐掉感应须，电鳗掉电鳗囊，深层怪物掉更多材料。伐木、采果和采矿提供其他原料。
- 红棱激光枪贯穿沿线敌人，逐风追踪枪锁定前方可见目标，幽径相位枪穿过岩层。星群蜂巢炮先散射再追踪，断层光矛的激光可穿墙。幽潮猎针会隔墙追踪，命中首个敌人后消失。巡星光束每发锁定准星左右约 25° 内最近的可见敌人，贯穿沿线敌人，遇墙停止。弦霜星三座音叉全部校准后，每次开火节省 3 点能量。
- `M` 局部地图标出未开箱的位置，悬停查看坐标和类型。野外物资箱、勘探武器箱、深层遗物箱都有材料，分别有机会开出基础、进阶、组合枪。遗迹比同级野外箱更容易开出成品，重复枪回收为 5 枚潮晶。每箱限领一次，独立于剧情设施。

**海洋试玩**：打开 `build/Tidewake-Ocean.app` 或在 Godot 启动参数中追加 `-- --ocean`。从码头右侧入海，`A/D` 游动，`W` 或空格上浮，`S` 下潜。氧气可用约 50 秒，浮到水面、靠近粉色水母或进入海底站可以补氧。避开追击的鳗鱼，从天窗或侧门进入建筑，游到中央按 `E`。三站联网后解锁循环呼吸。试玩地图中按 `1`、`2`、`3` 可直达三站；退出清空试玩进度。

In `Tidewake-Ocean.app`, head right from the pier. Swim with A/D, rise with W or Space and dive with S. Surface or find a pink jelly or dome for oxygen. Press E at each console to unlock the rebreather. In the temporary demo, use M then 1–3 to visit the domes.

![澜汐星实机截图](preview/Thalune.png)

正式模式：修复霁潮星信标后在登陆艇按 `E`，用方向键或鼠标选择澜汐星，回车启航。4 级星球，重力 0.80 g。育潮温室位于珊瑚浅滩（X +28，26 米），听海塔位于巨藻林（X −64，53 米），深海档案馆位于暮蓝深沟（X +108，88 米）。继续向下可进入烟囱洞群和沉盐星渊。同步珍珠星核可得 6 份潮晶，并减半高压盐池伤害。

**深层试玩**：Mac 打开 `build/Tidewake-Biomes.app`，或启动 Godot 时追加 `-- --biomes`。按 `M` 打开地图，悬停识别群落、等级和矿石，`Z` 或滚轮切换全星与局部。点击地图选择附近落点，地图中按 `K` 直达星核、`Tab` 切换星球。自带喷射背包，退出即清空，不读写正式进度。常规模式和序章试玩需自行探索。

In `Tidewake-Biomes.app`, press `M` for the map, `Z` or scroll to zoom, click to land, `Tab` to switch planets and `K` to reach the core. Press `E` on the central platform to link to it and `B` to craft pick upgrades. Progress is temporary. Press `L` in the field to change languages.

![两颗星球的星核](preview/Planet-Cores.png)

每颗星球 4096 × 432 格，横向是原来的 8 倍，面积是原来的 24 倍。地下有五层群落，越往下敌人越强。前 15 米维持初始采掘速度，天然地层与矿石到 350 米时耗时为浅层的 3.7 倍。初始镐仍可挖通所有普通矿层。

- 新世界首个信号舱右侧约 6 米有铁矿。`B` 制作强化镐（6 铁、3 铜，2×2、1.65 倍采速），再用强化镐、6 钴、4 钛制作相位镐（3×3、2.65 倍采速）。制作后自动选中最大范围；旧存档按已有镐解锁，之后记住选中的范围。砍树、拆背景墙、直接瞄准灯具和金属等设施仍是单格。除铜、潮晶外，铁、银、钴、钛依次在更深处出现，矿带有交叠。
- 全星图底部圆环标出星核，位于 X 0、深度 371 米。霁潮星的熔潮内海有岩浆和熔心石，弦霜星的液氮深渊有液氮和霜髓晶。岩浆灼伤，液氮还会减速、消耗能量。靠近中央平台按 `E` 同步，每颗星可领取一次 6 份特有矿物，并永久减半本星核液伤害。
- 存档 v6：保存武器库、当前枪、怪物材料和各星球宝箱状态。兼容 v5 三星档和 v4 双星档，已探索星球只在空地补箱，不改地形和背景墙。读取 v1–v3 时将原地貌、建筑、背景墙与角色平移到新星球中央，打开旧边界。旧区域不重新布矿，请在原边界以外或更深处寻找新矿藏。

| 星球 | 地表 | 地下 | 天空 |
| --- | --- | --- | --- |
| 霁潮星 · 2 级 | 绯叶谷、碧潮林、紫雾丘 | 回音矿层、荧根窟、深蓝断层 | 云上庭、琥珀浮礁 |
| 弦霜星 · 5 级 | 弦雪原、镜冰谷、紫晶脊 | 棱镜洞、冰裂渊、盐霜廊 | 浮冰阶、极光尖岛 |

每处群落的等级在母星等级 ±1 之间，着陆区低一级。等级影响当地敌人的生命与接触伤害。地表坡度、树种、地下洞形、矿脉密度和浮岛形状由所在群落决定。同一种子和生成版本可重建同一分布。原有星球保留旧地貌；尚未访问的星球按新规则生成。

[两星群落分布](preview/Biome-Maps.png) · [六处实机画面](preview/Biomes.png)

[序章与首个任务 · 带声实机录像](preview/Long-Summer.mp4)

新世界从 42 秒的像素序章开始。`空格` 下一句、`P` 暂停或继续、`Esc` 跳过、`L` 切换简体中文和英语。已有进度直接继续游戏，按 `Esc` →「重看序章」可播放后回到暂停菜单。`H` 开关新手引导。正常模式保存引导偏好和序章完成状态，语言偏好独立保存到 `user://tidewake_language.cfg`。

Mac 本地试玩：`build/Tidewake-Prologue.app` 每次从序章开始，退出不留进度；`build/Tidewake.app` 使用正常存档。两者都支持拖动窗口缩放和 `F11` 切换全屏。Mac 在安装与 Godot 4.6.3 匹配的 macOS 导出模板后，从项目根目录运行 `python3 tools/package_macos.py` 生成本机签名的通用应用。

For a fresh, temporary playthrough open `Tidewake-Prologue.app`. `Tidewake.app` resumes your save. Press `L` to change languages, `Space` for the next line, `P` to pause the film, `Esc` to skip, and `H` to toggle the field guide. Replay the film from the pause menu.

![弦霜星实机截图](preview/frost.png)

[32 秒带声实机演示](preview/Glass-Orbit.mp4) · [双星航图](preview/orbit.png) · [音叉校准](preview/tuner.png) · [音量设置](preview/mixer.png)

修复霁潮星信标后，在登陆艇旁按 `E` 再按回车，前往重力为 0.48 g 的弦霜星。用 `M` 找到三座音叉，靠近按 `E`，待“回传频谱”出现后用 `1` 至 `4` 或鼠标复奏。数字和灯光足以在静音时完成。全部校准后，离子枪每发耗能从 7 降至 4，返航后依然有效。

- `build/Tidewake/Tidewake.exe`：Windows x86_64 导出路径；现有 0.2.0 包早于本次深层探索更新。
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
& $godot --path game -- --prologue
& $godot --path game -- --prologue --lang=en
& $godot --headless --path game --fixed-fps 60 --script res://tests/prologue.gd
& $godot --path game -- --isolated
& $godot --path game -- --biomes
& $godot --path game -- --mining
& $godot --headless --path game --fixed-fps 60 --script res://tests/mining.gd
& $godot --path game -- --arsenal
& $godot --headless --path game --fixed-fps 60 --script res://tests/arsenal.gd
& $godot --path game -- --ocean
& $godot --headless --path game --fixed-fps 60 --script res://tests/ocean.gd
& $godot --headless --path game --fixed-fps 60 --script res://tests/biomes.gd
& $godot --headless --path game --fixed-fps 60 --script res://tests/depths.gd
& $godot --path game -- --voyage
& $godot --headless --path game --fixed-fps 60 --script res://tests/smoke.gd
& $godot --headless --path game --fixed-fps 60 --script res://tests/voyage.gd
& $godot --path game --fixed-fps 60 --script res://tests/voyage.gd -- "--out=$PWD/preview"
& $godot --headless --path game --fixed-fps 30 --script res://tests/reel.gd
& $godot --path game --fixed-fps 60 --script res://tests/gallery.gd -- "--out=$PWD/preview"
```

`--prologue` 临时体验剧情和引导；`--isolated` 直接从地面开始，`--voyage` 直接试航。三者都不写入正常存档。`smoke.gd` 验证基础玩法、存读档和损坏恢复。`voyage.gd` 验证双星往返、地貌和任务持久化、旧档迁移、天气和音频切换、音叉及奖励。提供 `--out` 时还会录制七张截图，需启用渲染。`reel.gd` 以键鼠事件走完采集、制作、修复、下矿、解码首个信号舱及召回。

`tests/prologue.gd` 使用独立测试档检查序章、跳过、重看、旧档兼容和任务进度。去掉 `--headless` 并追加 `-- --out=<已有目录>` 可输出两种语言的 640 × 360 检查图。`tests/reel.gd` 用 `--fixed-fps 30 --write-movie <路径>.avi` 并在脚本参数后追加 `-- --prologue` 可录制从轨道到修复信标的连续演示。序章图层由 `tools/prologue.py` 生成，动态镜头、表情与照片见 `game/scripts/prologue.gd`；翻译源在 `game/i18n/tide.csv`，修改后使用 Godot 重新导入。

`tests/depths.gd` 验证矿镐用时、矿物掉落、地下敌人、地图缩放、星核交互、危险环境及旧版存档迁移。带渲染并追加 `-- --out=<已有目录>` 可采集双语画面。深层矿物、工具与星核像素图源文件为 `tools/depths.py`。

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
| `biomes.gd` / `tools/biomes.py` | 地表、地下、天空的种子分区、群落等级和专属像素图生成 |
| `planet.gd` / `ground.gd` | 确定性地貌、双层地块、矿脉、星核和任务房间；在角色周围按行合并碰撞 |
| `pilot.gd` / `foe.gd` | Godot 角色物理、移动、喷射、两类敌人 |
| `actions.gd` / `inventory.gd` | 采集、建造、拆除、枪械、道具、配方及材料结算 |
| `view.gd` / `darkness.gdshader` | 分层视差、角色帧、昼夜、动态灯光、粒子 |
| `hud.gd` / `tuner.gd` | 界面、地图、航图、音叉出题与复奏、音量设置 |
| `prologue.gd` / `field_guide.gd` | 开场演出、矿石引导、制作与首个信标回信 |
| `game.gd` / `save.gd` | 主循环、航行、单槽三星存档、版本迁移和备份 |
| `sound.gd` / `default_bus_layout.tres` | 分轨混音、方位与衰减、天气和洞穴环境、星球主题切换、限幅 |

## 资产记录

角色、装备、地貌、界面像素图、建筑和敌人均由本项目脚本绘制，未提取或描摹参考游戏的贴图、代码、角色、地图或剧情。未使用 Unity 或外部生成式图像服务。

霁潮星使用 [《红叶潮间》](game/audio/red_canopy.ogg)（80 秒），弦霜星使用 [《玻璃轨道》](game/audio/glass_orbit.ogg)（120 秒），澜汐星使用 [《潜蓝洋流》](game/audio/blue_current.ogg)（96 秒）。海洋素材可单独运行 `tools/ocean.py` 与 `tools/ocean_audio.py` 重建，音频脚本使用 NumPy 和带 libvorbis 的 FFmpeg，可通过 `FFMPEG` 指定路径。制作记录见 [AUDIO.txt](notices/AUDIO.txt)。`Esc` → 声音设置可分开调整背景音乐、环境天气、动作音效。

| 组件 | 来源 | 版本与记录 |
| --- | --- | --- |
| Godot | [官方构建](https://github.com/godotengine/godot-builds/releases/tag/4.6.3-stable) | 4.6.3.stable.official.7d41c59c4；MIT 及组件声明见 `notices/GODOT-*` |
| Fusion Pixel Font | [发行包](https://github.com/TakWolf/fusion-pixel-font/releases/tag/2026.11.10) | 12px monospaced zh_hans，未改字形；SIL OFL 1.1 和上游许可见 `notices/OFL.txt`、`notices/LICENSES/` |

已核对下载包 SHA-256：

```text
3fbe2c0e2dec9d537ab9ec97bcf8da91dcf23357fc51f67092dd068d839290a8  Godot_v4.6.3-stable_export_templates.tpz
2d13900c20b57a01c00eea13b1f050a96a3392d1db7fbf2b1b6b8aee59ca7859  fusion-pixel-font-12px-monospaced-ttf-v2026.11.10.zip
```


其他星球的星核 Boss：弦霜星完成三座音叉并同步星核后，挑战霜冠巡礼者。第一阶段用间歇冰柱封锁站位，第二阶段转为旋转光束，颜色从青白改成橙金。澜汐星接通三座海底站并同步星核后，挑战沉盐吞潮者。它是侧身游动的深海裂颚巨兽：第一阶段张口吸水牵引，第二阶段张开上下颚，用两道水压刃交替扑咬，颜色从碧绿改成珊红。两者击败后都掉落独立 Boss 宝箱，宝箱位置按各星球分别保存，冰箱给霜髓晶，沉盐箱给电鳗囊。

Other core bosses: the Rime Crown uses timed ice columns, then becomes a rotating beam after its shell changes from cyan-white to amber. The Brine Maw is a side-swimming splitjaw predator: it inhales water in phase one, then snaps two pressure blades across the arena in phase two. Each boss drops a persistent local chest with planet-specific materials.

**三颗星球的最终 Boss**：弦霜星完成三座音叉并同步星核后，挑战霜冠巡礼者。第一阶段用间歇冰柱封锁站位，第二阶段改为旋转光束，颜色从青白切到橙金。澜汐星接通三座海底站并同步星核后，挑战沉盐吞潮者。它改为侧身游动的裂颚巨兽，第一阶段张口吸水，第二阶段张开上下颚并交替发射两道水压刃，颜色从碧绿切到珊红。两颗星球的 Boss 都会在击败后掉落本星独立宝箱，靠近按 `E` 开箱领取。

The Rime Crown uses timed ice columns, then a rotating beam after its shell changes from cyan-white to amber. The Brine Maw pulls the player into a shrinking vortex, then leaves moving gaps in a coral-red pressure ring. Each boss drops a persistent local chest.

## 后续里程碑

1. 试玩反馈：核对两星音量平衡、长期聆听感受、低重力手感与音叉难度。当前只有一个活动存档，新世界会替换全部星球进度。
2. 基地与航行：登陆艇内部、可放置工作站和仓储。
3. 内容扩展：更多生物行为、遗迹事件、装备分支、生态与任务线。
4. 商业化准备：核查最终名称和资产许可、键位自定义、手柄、多语言、存档迁移、性能与兼容性测试、外部试玩、发行构建和商店材料。当前没有上传、签名或接入 Steam 服务。
