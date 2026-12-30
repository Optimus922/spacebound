# 潮汐信标 / Tidewake

原创 2D 像素探索沙盒，单人离线试玩版。当前的五颗核心星球是霁潮星、弦霜星、澜汐星、铸衡星和铭咒星。后续围绕这五种环境深化探索、战斗、建造与装备。

换机接手：[开发步骤](#换机开发) · [项目记录与当前进度](PROJECT_CHATLOG.md) · [长期规则](AGENTS.md)。

## 登陆艇家园与第一章《照片里多了一颗星》

Windows 从 `build/Tidewake/Cabin.cmd` 开始，或使用 Godot 参数 `-- --cabin`。这是独立的临时试玩，预置材料、温室和背包，退出后清空。正式档在任一星球的登陆艇旁按 `N` 进出，也能从 `E` 航图进入。修复信标后收到姐姐的回信，并开放五处集市。

- 舱内用 A / D 走动、E 互动，或点击设施自动走过去。C 在当前可用位置布置或收起家具。地图和日志分别用 M 和 J，P 与船员交谈。L 切换语言。
- 舱体初始有三个可布置位置，右端每次扩建增加四个。第一段用 8 合金板、4 舷窗、3 铁矿，第二段用 3 感应线圈、3 星纹残片、4 舷窗。收起或替换不会丢失家具，制作和委托从背包扣料。
- 仓库上下选物品，左取右存，Shift 操作整组。所有温室共享一批焰果，种一枚，活动 60 秒后收三枚。收起全部温室会暂停生长。医疗舱可把一枚焰果制成两个急救包。武器工作台连接原工坊，陈列柜按各星实际开箱记录点亮。
- 靠近摊位按 E，完成一次委托后可以邀请居民上船。交易界面按 V 到当地街区，走近两处建筑按 E 记录见闻，每处街区奖励一面舷窗纪念旗。N 退出街区，存档后重进从摊位旁继续。招募后仍可在终端交易。
- 查看屋顶照片，选中多出的星。前往弦霜星 1 号音叉和澜汐星深海档案馆，完成对应设施后再按 E。旧档已完成的设施可直接调查。返回照片前查看结果。地面地图按 J 跟踪主线，T 切换视野。家园试玩中，弦霜星地图按 1，澜汐星地图按 3 可直达。

Open `Cabin.cmd` to try the story with temporary supplies. Press E at the photo, use the arrows to compare stars and press Enter. Walk with A/D or click a station. C furnishes the current bay, J opens your log, M plots a course, N boards or leaves and P talks to crew. In the field use M then J to track the chapter. Help a resident at each stall, then invite them aboard. Press V at the stall to explore the district. Visit both landmarks for a pennant.

![家园与照片调查，测试进度实机画面](preview/Cabin.png)

![五处街区和居民委托，测试进度实机画面](preview/Districts.png)

## 采矿、建造与液体

选中矿镐后，左键挖掘地形，挖出的方块材料会进入背包；选择背包中的方块并点选快捷栏，或按右键使用最近选择的建材放置。五颗星球有各自的表层建材，玄武岩、矿石与星球岩层也能收集并用于建造。普通采矿不需要液体采集模块。制作液体采集模块后装入矿镐，左键点满格液体即可收集；部分填充的液体不会被移除。背包显示液体库存。枪械仍用左键，按住 `R` 召回。

Select the pickaxe and left-click terrain to mine it. Mined block materials go into the backpack; select a block there to add it to the quickbar, then place with a click, or right-click to place the last selected building material. Each world has its own surface block, and basalt, ore and planetary stone can also be collected and used for building. Mining does not require the liquid collector module. Craft the module to install it on the pickaxe, then left-click a full liquid cell to collect it; partially filled cells stay in the world. The backpack shows fluid counts. Guns still fire with left-click, and holding `R` recalls the player.

按 `X` 切换已解锁的矿镐范围。装好采集模块后，对准液体按住左键连续采集。2×2 对准格线交点，满区每次收 4 单位。3×3 对准中心格，满区每次收 9 单位。只计入范围内可触及、未受保护且与目标同种的满格，背包空间不足时只取放得下的数量。

Press `X` to cycle through unlocked pickaxe sizes. With the collector installed, hold the left mouse button over a pool. Aim at a grid intersection for 2×2 or the center cell for 3×3. A full area yields 4 or 9 units per stroke. Only full, unprotected cells of the targeted liquid within reach count. Any excess stays in the pool when the backpack fills up.

液氢会把你托起并消耗能量，按住 S 可下潜。石油会减慢游速。按 B 在背包中点选液体，再用左键或右键倒入靠近方块或液体的前景空格。

Liquid hydrogen lifts you and drains energy. Hold S to dive. Petroleum slows swimming. Press B and select a liquid, then use either mouse button to pour it into an empty foreground cell next to a block or liquid.

主线逻辑画布为 1280 × 720，流动的水滴最小为一个逻辑像素。雨水会在有底、两侧有堤岸的低洼处积聚。普通池塘和地下积水可以采完。澜汐星海洋和五颗星球的星核液池会从原来的水域持续补液，用方块堵住的格子会停止补液，挖开后恢复。

Moving drops can be as small as one logical pixel on the 1280 × 720 canvas. Rain collects in low ground with a floor and banks on both sides. Ordinary ponds and underground pools can run dry. Thalune’s ocean and all five core pools refill continuously within their original boundaries. A solid block stops the supply at that cell until you mine it again.

头部没入液体后约 50 秒耗尽氧气，潜潮全套延长至约 100 秒。氧气耗尽后会持续受伤。按 `W` 或空格上浮补氧，三站循环供氧只在澜汐星生效。

Your air lasts about 50 seconds with your head submerged, or 100 seconds in full Dive gear. At zero air you take repeated damage. Rise with `W` or Space to breathe. The three linked facilities recycle air only on Thalune.

每格液体按 0–255 保存填充量。液体向下流动，再按类型向两侧扩散，固体阻挡流动。正式模式会在最后一次采集约 1 秒后把背包和世界一起保存，持续采集期间仍有 30 秒定时存档。

Each liquid cell stores a fill level from 0 to 255. Liquids fall and spread at different rates, and solid blocks stop the flow. In a regular game, the world and backpack save together about one second after the last collection. Periodic saves still run every 30 seconds during continuous collection.

| 星球 | 星核液体 | 可采表层方块 |
| --- | --- | --- |
| 霁潮星 | 岩浆 | 土块 |
| 弦霜星 | 液氮 | 坚冰 |
| 澜汐星 | 高压盐水 | 贝壳岩 |
| 铸衡星 | 电浆 | 熔渣岩 |
| 铭咒星 | 咒墨 | 符石 |

| World | Core liquid | Mineable surface block |
| --- | --- | --- |
| Estuary | Magma | Soil |
| Frost | Liquid nitrogen | Packed ice |
| Ocean | High pressure brine | Shellstone |
| Forge | Plasma | Slag |
| Arcane | Ink | Runestone |

## 五星探索

**五星导航**　Windows 打开 `build/Tidewake/Biomes.cmd` 进入临时勘探。在登陆艇按 `E`，可看各星的设施、星核、首领和宝箱进度，选中已到访的星球会显示下一步。按 `M` 打开地图，按 `T` 或点击「定位目标」查看金色方框，再按一次回到自己的位置。定位只移动视野。地图与航图内都能按 `L` 切换语言。

Press E at the lander to check progress across all five worlds. Select a visited world for the next objective. Open the map with M and press T to focus the gold brackets. Press T again to find yourself. L changes the language in either view.

![五星航图、目标和待领宝箱，测试进度下的中英文实机画面](preview/Routes.png)

**快速试玩**：`build/Tidewake-Biomes.app` 保留任务流程；`build/Tidewake-Trial.app` 预置每颗星球的三处设施已完成。两者均使用临时进度。从霁潮星按 `M`，`4` 直达铸衡星、`5` 直达铭咒星（`Tab` 依次换星），`M` 关闭地图。新星球地图中 `1`–`3` 可直达设施，`K` 直达星核。先按 `E` 同步，再按 `E` 开战，战胜后靠近金色箱子按 `E` 领取。正式版修复信标后在登陆艇按 `E` 选目的地。

| 星球 | 任务与地形 | 星核首领 / 半血变化 |
| --- | --- | --- |
| 霁潮星 | 雨林与矿道，修复信标、解码三舱 | 熔潮守望者：冲锋 → 展甲散射 |
| 弦霜星 | 低重力冰原，校准三座音叉 | 霜冠巡礼者：冰柱 → 橙金旋转光束 |
| 澜汐星 | 潜水管理氧气，恢复三座海底站 | 沉盐吞潮者：吸水 → 珊红裂颚双刃 |
| 铸衡星 / Kilnaxis | 1.18 g，天轨、检修廊和涡轮井。供电站位于 X +14、−58、+82，第三处沿东坡下到 26 米。每站按 E 后守住金弧 5 秒，电栅泛红时跳过。撞锤车与巡弋机掉感应线圈。 | 铸天重锤：避开压锤、起跳越过地波 → 展开青蓝双轨，跳低网、贴地过高网。电浆池会耗能。 |
| 铭咒星 / Vellora | 0.67 g，乘青色气流登浮殿。先解 X +13 晨印，再按本局地图提示解西侧暮印与东侧夜印。东侧分两段上升。符蛾与抄经像掉星纹残片。 | 缄月司书：瞬移并记录三次站位，避开紫印 → 金绿羽翼展开，进入交替出现的绿色保护圈。咒墨池会弹飞角色。 |

Fly from the lander after repairing the beacon. Defend each Kilnaxis relay for five seconds. Ride the Vellora updrafts and follow the rune order on the map. Link each core, press E again to fight and open each boss chest manually. In the temporary Trial build, use M → 4 or 5 → K → E twice.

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

14 把枪共用武器库。工坊点击左右翻页，或用滚轮、方向键连续选择。旧 v6 的 7 把或 9 把枪按原编号保留。新星球的普通宝箱只会抽取当地基础枪，或用本地材料制作：跳弧铳最多再跳两名可见敌人，迟咒笔在落点延时 0.42 秒爆炸。

守望者箱开启组合武器权限。重锤机匣再解锁巡弋电网（追踪 + 连锁），缄月秘匣再解锁隔界铭文（穿墙 + 符爆）。三箱齐备后可制作雷篆共鸣（连锁 + 符爆）。新星球可先去，先开本地箱会保留图纸；后开本地箱则优先奖励对应组合成枪。跨星组合只可制作。

The Warden chest enables hybrids. The Hammer vault adds Hunt Circuit (homing + chain), and the Moon reliquary adds Veil Script (phase + delayed blast). Open all three to craft Storm Script (chain + blast).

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
- 全星图底部圆环标出星核，位于 X 0、深度 371 米。霁潮星的熔潮内海有岩浆和熔心石，弦霜星的液氮深渊有液氮和霜髓晶。岩浆灼伤，液氮还会减速、消耗能量。靠近中央平台按 `E` 同步，每颗星可领取一次 6 份当地矿物，并永久减半本星核液伤害。
- 当前存档为 v9，读取 v8 时保留背包和船舱仓库，补齐液氢和石油栏位。v7 及更早版本获得初始船舱，保留原来的星球进度、背包和武器。v8 记录舱段、摆设、库存、仓库、作物、照明、船员、见闻、第一章和舱内位置。兼容 v6 的 27 个物品栏与两版武器库、v5 三星档和 v4 双星档，已探索星球只在空地补箱。读取 v1–v3 时将原地貌、建筑、背景墙与角色平移到新星球中央，打开旧边界。旧区域不重新布矿，请在原边界以外或更深处寻找新矿藏。

| 星球 | 地表 | 地下 | 天空 |
| --- | --- | --- | --- |
| 霁潮星 · 2 级 | 绯叶谷、碧潮林、紫雾丘 | 回音矿层、荧根窟、深蓝断层 | 云上庭、琥珀浮礁 |
| 弦霜星 · 5 级 | 弦雪原、镜冰谷、紫晶脊 | 棱镜洞、冰裂渊、盐霜廊 | 浮冰阶、极光尖岛 |
| 澜汐星 · 4 级 | 晴环礁及水下的珊瑚浅滩、巨藻林、暮蓝深沟 | 烟囱洞群 | — |
| 铸衡星 · 6 级 | 铆钉原、铸造城、线圈荒原 | 输电廊、涡轮井 | 天轨桁架 |
| 铭咒星 · 7 级 | 刻文台地、幻花谷、碑林 | 重书岩窟、静默墓室 | 浮空回廊 |

每处群落的等级在母星等级 ±1 之间，着陆区低一级。等级影响当地敌人的生命与接触伤害。地表坡度、树种、地下洞形、矿脉密度和浮岛形状由所在群落决定。同一种子和生成版本可重建同一分布。原有星球保留旧地貌；尚未访问的星球按新规则生成。

[两星群落分布](preview/Biome-Maps.png) · [六处实机画面](preview/Biomes.png)

[序章与首个任务 · 带声实机录像](preview/Long-Summer.mp4)

新世界从 42 秒的像素序章开始。`空格` 下一句、`P` 暂停或继续、`Esc` 跳过、`L` 切换简体中文和英语。已有进度直接继续游戏，按 `Esc` →「重看序章」可播放后回到暂停菜单。`H` 开关新手引导。正常模式保存引导偏好和序章完成状态，语言偏好独立保存到 `user://tidewake_language.cfg`。

Mac 本地试玩：`build/Tidewake-Prologue.app` 每次从序章开始，退出不留进度；`build/Tidewake.app` 使用正常存档。两者都支持拖动窗口缩放和 `F11` 切换全屏。Mac 在安装与 Godot 4.6.3 匹配的 macOS 导出模板后，从项目根目录运行 `python3 tools/package_macos.py` 生成本机签名的通用应用。

For a fresh, temporary playthrough open `Tidewake-Prologue.app`. `Tidewake.app` resumes your save. Press `L` to change languages, `Space` for the next line, `P` to pause the film, `Esc` to skip, and `H` to toggle the field guide. Replay the film from the pause menu.

![弦霜星实机截图](preview/frost.png)

[32 秒带声实机演示](preview/Glass-Orbit.mp4) · [双星航图](preview/orbit.png) · [音叉校准](preview/tuner.png) · [音量设置](preview/mixer.png)

修复霁潮星信标后，在登陆艇旁按 `E` 再按回车，前往重力为 0.48 g 的弦霜星。用 `M` 找到三座音叉，靠近按 `E`，待“回传频谱”出现后用 `1` 至 `4` 或鼠标复奏。数字和灯光足以在静音时完成。全部校准后，离子枪每发耗能从 7 降至 4，返航后依然有效。

- `build/Tidewake/Tidewake.exe` 是 Windows x86_64 正式存档入口。解压完整的 `build/Tidewake-0.2.0-win64.zip` 后，可从四个启动脚本进入临时试玩，包括家园版 `Cabin.cmd`。
- `Biomes.cmd` 保留五星设施任务，`Trial.cmd` 预先完成设施任务，方便挑战星核首领。地图快捷键与上方「快速试玩」相同。
- `build/Tidewake/Voyage.cmd`：试航模式，已修复信标、装备背包并在艇旁出生，不读取或覆盖正式存档和音量。构建目录和压缩包由打包脚本在本地生成。
- `试玩说明.txt`：按键、任务、备份路径与操作提示。
- `preview/`：Godot 截图与演示。`Glass-Orbit.mp4` 使用游戏实际混音和脚本输入，预置共振芯和天气时间；`Tidewake-Gameplay.mp4` 是第一阶段的无声录像。图集部分场景预置时间、物资和位置。
- `game/project.godot` 使用 Godot 4.6.3 和 Compatibility 渲染器，逻辑分辨率为 1280 × 720（16:9），窗口按 16:9 等比缩放。
- `tools/`：像素画和声音的生成脚本。PNG、OGG 和 WAV 已随工程提供，运行游戏不依赖 Python。
- `notices/`：引擎与字体许可、音频来源，发布时一起保留。
- `PROJECT_CHATLOG.md`：项目需求、阶段成果和后续开发上下文，便于在其他机器继续工作。

## 换机开发

新机器安装 Git 和 **Godot 4.6.3 标准版**。首次拉取：

```sh
git clone --branch main https://github.com/Optimus922/spacebound.git
cd spacebound
git status -sb
git log -3 --oneline
```

已有副本时先在仓库根目录检查 `git status -sb`。本地修改先另存或提交，工作区干净后用 `git switch main`、`git pull --ff-only origin main` 更新。开发助手从仓库根目录读取 `AGENTS.md`、`PROJECT_CHATLOG.md` 和本文件。Godot 项目管理器导入 **`game/project.godot`**，主场景是 `game/main.tscn`。

PNG、音频、字体和中英翻译随仓库提供，首次导入会重建 `game/.godot/`。仅开发和测试无需复制旧机器的 `build/`、`.cache/`，也无需安装 Python 或导出模板。以下命令从仓库根目录运行，假设 `godot` 在 PATH 上；macOS 可将 `godot` 替换成 `/Applications/Godot.app/Contents/MacOS/Godot`，PowerShell 可替换成 `& $godot`（见下节）。

```sh
godot --headless --path game --import --quiet
godot --headless --path game --fixed-fps 60 --script res://tests/smoke.gd
godot --headless --path game --fixed-fps 60 --script res://tests/frontier.gd
godot --headless --path game --fixed-fps 60 --script res://tests/routes.gd
godot --headless --path game --fixed-fps 60 --script res://tests/field_input.gd
godot --headless --path game --fixed-fps 60 --script res://tests/rain.gd
godot --headless --path game --fixed-fps 60 --script res://tests/liquid.gd
godot --headless --path game --fixed-fps 60 --script res://tests/liquid_module.gd
godot --headless --path game --fixed-fps 60 --script res://tests/ocean.gd
godot --headless --path game --fixed-fps 60 --script res://tests/canvas.gd
godot --headless --path game --fixed-fps 60 --script res://tests/autosave.gd
godot --headless --path game --fixed-fps 60 --script res://tests/liquid_bench.gd -- --five
godot --headless --path game --fixed-fps 60 --script res://tests/core_motion_bench.gd
```

`canvas.gd` 检查视口、相机边界、星核方块碰撞、鼠标命中和双语提示。`autosave.gd` 使用独立测试档检查后台写入、切星、手动保存和损坏恢复。`liquid_bench.gd -- --five` 在五颗星球都已生成的场景下测量星核采集、流体模拟和存档耗时，并读档核对数量。默认测 30 次单格采集，在 `--five` 后追加 `--held2` 或 `--held3` 可检查 2×2 或 3×3 长按采集时的自然补液和每轮入包量。

`core_motion_bench.gd` 使用独立新世界，让角色在霁潮星星核平台高度以每秒 120 像素往返。预热 60 帧后记录 600 帧，期间不采集、不写盘。另测连续两次模拟在液池静置和挖空 3×3 后的耗时，核对自然补满。绘制耗时包含地形，地形包含液体，各项不可直接相加。无窗口结果包含计时代码的开销，不能代表实际 GPU 帧率。

### 1280 × 720 画布与 headless 移动基准

主线逻辑画布为 1280 × 720（16:9），窗口按 16:9 等比缩放。800 × 600 对照在 `.cache/bench-current-800` 临时副本运行，与主线使用相同脚本、资源、星球种子和引擎，只把逻辑画布及视图焦点恢复为 800 × 600。两种画布的像素面积分别为 480,000 和 921,600，后者是前者的 1.92 倍。

2026-12-30 在 Windows 10 22H2、Intel Core i5-7400 @ 3.00 GHz、Godot 4.6.3 stable console 下，以 `--headless --fixed-fps 60` 执行 `core_motion_bench.gd`。星核附近固定往返，seed 73109，每次预热 60 帧并采样 600 帧，共重复两次。表内总耗时含预热。均值、P95 是两次各自样本统计值的算术平均。整帧含脚本计时和 physics-frame 等待。绘制准备是 `_draw()` 的 CPU 侧工作，地形含液体绘制，各列计时有嵌套，不可相加。液体模拟每轮 200 次。

| 画布 | 帧 / 总耗时 | 整帧均值 / P95 | 绘制准备均值 / P95 | 地形均值 / P95 | 液体绘制均值 / P95 | 洞穴均值 / P95 | 液体模拟均值 / P95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 800 × 600 | 两次各 600 / 6.10、6.09 s | 9.210 / 11.484 ms | 4.375 / 4.856 ms | 3.122 / 3.471 ms | 1.633 / 1.914 ms | 0.096 / 0.260 ms | 0.835 / 0.938 ms |
| 1280 × 720 | 两次各 600 / 8.25、8.17 s | 12.420 / 14.895 ms | 7.188 / 7.983 ms | 5.397 / 5.907 ms | 2.384 / 2.720 ms | 0.123 / 0.397 ms | 0.846 / 0.964 ms |
| 640 × 360 内部、1280 × 720 输出 | 两次各 600 / 4.92、4.76 s | 7.327 / 9.783 ms | 2.572 / 3.010 ms | 1.576 / 1.902 ms | 0.772 / 0.964 ms | 0.067 / 0.166 ms | 0.856 / 0.934 ms |

1280 × 720 的整帧 P95 两次为 14.987 和 14.803 ms，分别比 16.67 ms 参考帧预算低 1.683 和 1.867 ms，均值为 12.420 ms。headless 计时存在 CPU 和脚本波动，且不含 GPU、窗口合成、呈现等待或垂直同步时间。这只能说明当前固定场景的 CPU 侧有可见余量，不能保证实机稳定 60 FPS。与 800 × 600 比，1280 × 720 逻辑像素面积增加 1.92 倍，基准整帧均值约增 3.21 ms，P95 约增 3.41 ms。绘制主要热点仍是地形约 5.40 ms 和其中的液体约 2.38 ms，洞穴行复用后平均约 0.12 ms。液体模拟平均约 0.85 ms，未降低频率、液量、星核闪烁或波纹。

剖析脚本在未缓存版记录到约 3901 个可见格 / 帧，83 × 47 扫描范围、约 2232 个洞穴贴图项、531 个液体格项和约 5259 次 Canvas 绘制 API 提交；下落检查约 531 次。无窗口的 RenderingServer draw-call 指标始终为 0，不能据此推算 GPU 批次。已采用有界地下洞穴行 CanvasItem 缓存，按相机窗口和当前行及阴影邻格的实际字节内容刷新，液体和其他动态绘制继续每帧执行。另优化液体下落检查为一次读取底格并复用 ID，同时保留边界和 `_outlet()` 判定。额外画布测试验证移动复用，以及挖掘、放置固体、灯和液体时同步刷新当前行与下方阴影；液体回归对照旧判定覆盖边缘、部分填充和无限源，结果一致。

640 × 360 内部画布样本扫描约 1118 格 / 帧，约为 1280 × 720 的 29%，世界可见宽高均近乎减半，视野面积约四分之一。临时副本保留 1280 × 720 输出，并把 HUD 逻辑尺寸调为 640 × 360；nearest 放大会令同一像素和文字更大、细节更粗。headless 可检查内部尺寸和逻辑命中，不能检查实际窗口图像、鼠标 DPI 映射、字体清晰度或玩家对视野缩小的接受度。因此保留 1280 × 720 主方案，不把低分辨率试验并入项目。

这些是本机 Windows CPU / headless 测量。GPU 绘制负担、真实显示器帧时、nearest 缩放的实际视觉和 macOS 实机性能仍需主人在 Mac 上检查。

本轮 Godot 4.6.3 headless 20 组回归全部通过，共 19,865 项。通过的项目包括 `canvas` 379、`liquid` 1216、`smoke` 43、`voyage` 36、`trial` 45、`arsenal` 70、`frontier` 122、`biomes` 17232、`depths` 46、`routes` 302、`field_input` 4、`rain` 40、`liquid_module` 15、`ocean` 29、`autosave` 23、`cabin` 169、`cabin_campaign` 16、`prologue` 28、`mining` 31 和 `gear` 19。五星采集基准的 1×1、2×2、3×3 操作分别写入并读回 30、120、270 单位，均各执行一次存档。headless 不测 GPU 呈现、真实显示器帧率或 Mac 实机表现。

先看导入日志是否有 `SCRIPT ERROR` 或资源缺失，再看各组测试是否全过。`rain.gd` 检查积水条件、液滴、浸没、氧气和翻译宽度；去掉 `--headless` 并追加 `-- --out=<已有目录>` 可保存中英文低氧画面。`frontier.gd` 检查新星球任务、实际射击击杀、逐星开箱、五世界读档及跨星武器。`routes.gd` 验证航图与目标定位，去掉 `--headless` 并追加 `-- --out=<已有目录>` 可输出八张双语检查图。改动枪械或旧存档后再跑 `arsenal.gd`，改动首领或掉落后再跑 `trial.gd`。

**个人游戏进度单独迁移**：Git 只同步工程。若想接着玩，先退出游戏，备份目标机器已有存档，再将原机 `tidewake_01.sav` 和已有的 `.sav.bak` 复制到新机对应目录。语言和音量偏好可另带 `tidewake_language.cfg`、`tidewake_mix.cfg`。只继续开发可跳过。

- macOS：`~/Library/Application Support/Godot/app_userdata/Tidewake/`
- Windows：`%APPDATA%\Godot\app_userdata\Tidewake\`

## 开发与导出

用 Godot 导入 `game/project.godot`，按 F6 或 F5 运行主场景。也可在项目根目录用 PowerShell：

```powershell
$godot = 'C:\Tools\Godot\Godot_v4.6.3-stable_win64_console.exe' # 换成当前机器上的实际路径
& $godot --headless --path game --import
& $godot --path game -- --prologue
& $godot --path game -- --prologue --lang=en
& $godot --headless --path game --fixed-fps 60 --script res://tests/prologue.gd
& $godot --path game -- --isolated
& $godot --path game -- --cabin
& $godot --headless --path game --fixed-fps 60 --script res://tests/cabin.gd
& $godot --path game -- --biomes
& $godot --path game -- --mining
& $godot --headless --path game --fixed-fps 60 --script res://tests/mining.gd
& $godot --path game -- --arsenal
& $godot --headless --path game --fixed-fps 60 --script res://tests/arsenal.gd
& $godot --headless --path game --fixed-fps 60 --script res://tests/frontier.gd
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

`tests/prologue.gd` 使用独立测试档检查序章、跳过、重看、旧档兼容和任务进度。去掉 `--headless` 并追加 `-- --out=<已有目录>` 可输出两种语言的 1280 × 720 检查图。`tests/reel.gd` 用 `--fixed-fps 30 --write-movie <路径>.avi` 并在脚本参数后追加 `-- --prologue` 可录制从轨道到修复信标的连续演示。序章图层由 `tools/prologue.py` 生成，动态镜头、表情与照片见 `game/scripts/prologue.gd`。翻译源在 `game/i18n/tide.csv`，修改后使用 Godot 重新导入。

`tests/depths.gd` 验证矿镐用时、矿物掉落、地下敌人、地图缩放、星核交互、危险环境及旧版存档迁移。带渲染并追加 `-- --out=<已有目录>` 可采集双语画面。深层矿物、工具与星核像素图源文件为 `tools/depths.py`。

重录第二阶段带声演示（在仓库根目录运行，需 FFmpeg）：

```powershell
New-Item -ItemType Directory -Force .cache | Out-Null
& $godot --path game --write-movie "$PWD/.cache/glass-orbit.avi" --fixed-fps 30 --script res://tests/listening.gd
ffmpeg -y -i .cache/glass-orbit.avi -vf scale=1600:1200:flags=neighbor -pix_fmt yuv420p -c:v libx264 -preset fast -crf 17 -c:a aac -b:a 192k -movflags +faststart preview/Glass-Orbit.mp4
```

生成图像：`python tools/art.py`。本机验证环境为 Python 3.13、Pillow 12.2.0。使用固定种子及像素绘制指令，不下载任何美术资源。改图请修改对应的 `tools/*.py`，直接修改导出的同名 PNG 会在重建时被覆盖。

生成声音：安装 NumPy（本机 2.5.5），确保支持 `libvorbis` 的 `ffmpeg` 在 PATH 上，再执行 `python tools/soundtrack.py`。完成后重新导入 Godot 工程。此操作会覆盖同名声音。仅玩游戏或编辑 GDScript 时无需执行。

Windows 导出：从匹配 Godot 4.6.3 的官方模板包中提取 `templates/windows_release_x86_64.exe` 和 `templates/windows_debug_x86_64.exe` 到仓库的 `.cache/templates/`，在 PowerShell 中指定上面的 `$godot`，再执行 `powershell -NoProfile -File tools/package.ps1 -Godot $godot`。macOS 安装匹配的导出模板后执行 `python3 tools/package_macos.py`；非默认安装路径可通过 `GODOT` 环境变量指定。成品均放在 `build/`。

## 结构

| 模块 | 责任 |
| --- | --- |
| `biomes.gd` / `tools/biomes.py` | 地表、地下、天空的种子分区、群落等级和专属像素图生成 |
| `planet.gd` / `ground.gd` | 确定性地貌、双层地块、矿脉、星核和任务房间；在角色周围按行合并碰撞 |
| `pilot.gd` / `foe.gd` | 角色物理、移动、喷射、游泳、各星生物及熔潮守望者 |
| `sentinel.gd` / `apex.gd` | 弦霜星与澜汐星、铸衡星与铭咒星的 Boss 攻击和预警 |
| `actions.gd` / `inventory.gd` | 采集、建造、拆除、枪械、道具、配方及材料结算 |
| `view.gd` / `darkness.gdshader` | 分层视差、角色帧、昼夜、动态灯光、粒子 |
| `hud.gd` / `tuner.gd` | 界面、地图、航图、音叉出题与复奏、音量设置 |
| `prologue.gd` / `field_guide.gd` | 开场演出、矿石引导、制作与首个信标回信 |
| `game.gd` / `save.gd` | 主循环、航行、单槽五星存档、版本迁移和备份 |
| `cabin.gd` / `deck.gd` | 船舱状态与校验、装修和交易、街区与船员、第一章交互和绘制 |
| `sound.gd` / `default_bus_layout.tres` | 分轨混音、方位与衰减、天气和洞穴环境、星球主题切换、限幅 |

## 资产记录

船舱和居民街区的原始像素绘制脚本为 `tools/cabin.py`。舱内主题曲《舷窗灯火 / Windowlight》由 `tools/cabin_audio.py` 调用项目合成工具生成。运行 `tests/cabin.gd` 时去掉 `--headless` 并追加 `-- --out=<已有目录>` 可输出双语检查图。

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

新星球的像素图源在 `tools/frontier.py` 和 `tools/arsenal.py`；动态机关、符阵和攻击预警由 `view.gd`、`apex.gd` 绘制。铸衡星和铭咒星目前分别沿用本作《玻璃轨道》和《潜蓝洋流》。
