# StarExplorer：Godot 4 星际探索沙盒游戏技术架构与开发路线

> 文档用途：作为 AI 编程助手、技术设计助手和项目协作助手的长期项目上下文。  
> 项目代号：StarExplorer  
> 文档版本：0.1  
> 状态：初始技术方案，具体实现参数应通过原型和性能测试验证。

---

## 1. 项目概述

StarExplorer 是一款以《Starbound》为参考方向的 2D 横版像素风格星际探索沙盒游戏。项目使用 Godot 4 和 GDScript 开发，采用单机模式，宇宙规模近似无限，星球采用程序化生成与手工设计内容相结合的混合生成方式。

### 1.1 已确定的设计方向

| 项目 | 当前选择 |
|---|---|
| 星球生成 | Hybrid：程序化生成 + 手工设计区域 |
| 宇宙规模 | Infinite：近似无限、按需生成 |
| 游戏模式 | Single Player：单机 |
| 美术风格 | Pixel Art：像素风 |
| 开发语言 | GDScript |
| 游戏引擎 | Godot 4.x |

### 1.2 核心设计原则

1. 宇宙负责组织星系和星球。
2. 星球负责组织地表、地下世界、生态和结构。
3. 世界负责组织 Chunk。
4. Chunk 保存地形数据，TileMapLayer 只负责表现。
5. 程序化生成必须可复现，使用确定性 Seed。
6. 玩家修改与原始程序化生成结果分离保存。
7. 远距离内容按需生成、加载、模拟和卸载。
8. 先完成技术原型和性能验证，再大规模制作内容。
9. 生成算法、存档格式和内容定义必须版本化。
10. 尽量采用 Godot 原生能力和 GDScript；只有 Profiling 证明有必要时才引入 C++ 扩展。

---

## 2. 总体技术架构

建议采用分层、模块化、数据驱动架构。

```text
Game Application
├── Main Menu / Settings / Save Selection
├── Scene Management
└── Game State
    │
    ├── Universe System
    │   ├── Universe Seed
    │   ├── Galaxy / Star System Generation
    │   ├── Planet Index
    │   ├── Galaxy Map
    │   └── Exploration Records
    │
    ├── Planet System
    │   ├── Planet Profile
    │   ├── Planet Template
    │   ├── Biome Generation
    │   ├── Terrain Generation
    │   ├── Cave / Ore Generation
    │   └── Structure Placement
    │
    ├── World Runtime
    │   ├── World Manager
    │   ├── Chunk Manager
    │   ├── Chunk Data
    │   ├── Chunk Renderer
    │   ├── Collision Manager
    │   ├── Entity Manager
    │   └── EnvironmentSystem
    │       ├── EnvironmentCore / Grid / Scheduler
    │       ├── LiquidSystem
    │       ├── GasSystem
    │       ├── AtmosphereSystem
    │       ├── TemperatureSystem
    │       ├── EnvironmentInteraction
    │       ├── EnvironmentRenderer
    │       └── EnvironmentStorage
    │
    ├── Gameplay Systems
    │   ├── Player
    │   ├── Inventory
    │   ├── Crafting
    │   ├── Combat
    │   ├── Quest
    │   ├── NPC / Creature AI
    │   └── Ship / Travel
    │
    ├── Content System
    │   ├── Items
    │   ├── Tiles
    │   ├── Biomes
    │   ├── Planets
    │   ├── Creatures
    │   ├── Structures
    │   └── Recipes
    │
    └── Persistence
        ├── Save Manager
        ├── Universe Metadata
        ├── Planet Metadata
        ├── Chunk Data
        ├── Entity State
        └── Backups
```

### 2.1 技术选型

| 模块 | 推荐方案 |
|---|---|
| 引擎 | Godot 4.x，锁定具体稳定版本 |
| 脚本 | GDScript，尽可能使用静态类型 |
| 2D 渲染 | Godot 2D Renderer |
| 地形表现 | TileMapLayer |
| 地形数据 | 自定义 Chunk 数据结构 |
| 噪声 | FastNoiseLite |
| 随机 | 固定算法的确定性 Seed 派生 |
| 数据配置 | Godot Resource，必要时辅以 JSON |
| 存档 | JSON 元数据 + 二进制 Chunk 文件 |
| 索引数据 | 初期 JSON；复杂后再评估 SQLite |
| 后台计算 | WorkerThreadPool / Thread，遵守线程安全边界 |
| UI | Control 系列节点 |
| 音频 | Godot AudioStreamPlayer 系列 |
| MOD | 初期数据驱动，后期再设计安全的扩展接口 |

不要为了追求理论性能过早引入 C++、C# 或复杂 ECS 插件。先用 Godot Profiler、Monitors 和实际压力场景定位瓶颈。

---

## 3. 宇宙系统：近似无限宇宙

### 3.1 坐标层级

```text
Universe
└── Galaxy Coordinate
    └── Star System Coordinate
        └── Planet Coordinate
            └── World Coordinate
                └── Chunk Coordinate
                    └── Tile Coordinate
```

不必预先创建所有 Galaxy、Star System 或 Planet 节点。宇宙数据应按坐标和 Seed 计算，只有玩家查看或访问时才实例化需要的数据。

示例标识：

```text
galaxy:       120_-85
star_system:  120_-85_03
planet:       120_-85_03_02
world:        120_-85_03_02_surface
chunk:        15_-3
```

### 3.2 确定性 Seed

新存档创建时产生 Universe Seed。子级 Seed 由父级 Seed 和坐标、索引派生：

```text
Universe Seed
  └── Galaxy Seed
      └── Star System Seed
          └── Planet Seed
              ├── Biome Seed
              ├── Terrain Seed
              ├── Cave Seed
              ├── Ore Seed
              └── Structure Seed
```

要求：

- 相同 Universe Seed 和坐标必须生成相同结果。
- 不同系统使用独立 Seed，避免一个子系统新增随机调用后影响其他内容。
- 不要把引擎通用 `hash()` 直接当作永久存档协议。
- 正式版本实现固定、可测试的整数混合哈希算法，并记录算法版本。
- 随机数生成器应明确算法及版本，避免升级后世界生成发生意外变化。

伪代码：

```gdscript
func derive_planet_seed(
    universe_seed: int,
    galaxy_x: int,
    galaxy_y: int,
    system_index: int,
    planet_index: int
) -> int:
    # TODO: 使用项目自有、版本固定的 seed mixing 算法。
    return stable_hash([
        universe_seed,
        galaxy_x,
        galaxy_y,
        system_index,
        planet_index
    ])
```

以上 `stable_hash()` 是待实现接口，不是 Godot 内置函数。

### 3.3 星球数据

建议 Planet 数据至少包含：

```text
PlanetData
├── planet_id
├── generation_version
├── seed
├── template_id
├── star_system_id
├── planet_type
├── gravity
├── atmosphere
├── temperature
├── difficulty
├── biome_profile
├── discovery_state
└── generated_structure_index
```

宇宙地图应按需生成星系与星球摘要，不加载整颗星球的地形。

---

## 4. 混合式星球生成

星球由程序化基础世界与手工设计结构组成。

### 4.1 两类内容

**程序化内容：**

- 地表地形和地貌
- 地下岩层和洞穴
- 矿物与资源分布
- 生态区域
- 随机生物
- 随机遗迹和小型结构

**手工内容：**

- 主线剧情地点
- 特殊文明遗迹
- Boss 场景
- 关键 NPC 聚落
- 任务专属地点
- 独特地下城

### 4.2 Planet Template

每种星球使用一个模板定义生成规则。例如：

```text
Desert Planet Template
├── Surface
│   ├── Sand: 80%
│   ├── Rock: 10%
│   └── Special Terrain: 10%
├── Underground
│   ├── Soil / Stone
│   ├── Ore Distribution
│   └── Cave Rules
├── Biomes
│   ├── Dunes
│   ├── Rocky Desert
│   └── Oasis
├── Random Structures
└── Fixed Story Anchors
```

比例仅为示意，应由配置和测试确定。

### 4.3 结构生成

不要让每个 Chunk 各自独立决定大型结构，否则会造成跨 Chunk 接缝、重叠和重复生成。

建议：

1. 在星球级别生成结构布局索引。
2. 为每个结构分配稳定 ID、模板 ID、位置和旋转信息。
3. Chunk 生成时查询与自身相交的结构。
4. 由 Chunk 渲染/数据生成阶段写入对应部分。
5. 保存结构是否已生成、是否已被玩家修改等状态。

结构应有稳定 ID，避免玩家离开星球再回来时重复生成。

---

## 5. Chunk 世界系统

这是项目最核心的底层系统。必须把地形数据和 Godot 场景节点分离。

### 5.1 初始参数

| 参数 | 初始建议 |
|---|---:|
| Chunk 宽度 | 32 Tiles |
| Chunk 高度 | 32 Tiles |
| Tile 像素尺寸 | 16 × 16 |
| Chunk 像素尺寸 | 512 × 512 |
| 近距离渲染范围 | 5 × 5 Chunks |
| 预加载范围 | 7 × 7 Chunks |
| 完整 AI 活跃范围 | 约 3 × 3 Chunks |

以上均为初始测试参数，不是最终性能保证。应根据目标硬件和实际 Profiling 调整。

### 5.2 Chunk 数据结构

```text
WorldChunk
├── chunk_coordinate
├── foreground: PackedInt32Array
├── background: PackedInt32Array
├── walls: PackedInt32Array
├── liquid_data
├── entity_records
├── modification_data
├── generation_version
├── modified
└── metadata
```

GDScript 初始结构示例：

```gdscript
class_name WorldChunk
extends RefCounted

const CHUNK_SIZE: int = 32

var chunk_position: Vector2i
var foreground: PackedInt32Array
var background: PackedInt32Array
var walls: PackedInt32Array
var modified: bool = false

func _init(pos: Vector2i) -> void:
    chunk_position = pos
    foreground.resize(CHUNK_SIZE * CHUNK_SIZE)
    background.resize(CHUNK_SIZE * CHUNK_SIZE)
    walls.resize(CHUNK_SIZE * CHUNK_SIZE)
```

注意：

- 需要定义 Tile ID 的保留值，例如 0 表示空。
- 必须统一 Tile 坐标到数组索引的转换规则。
- 负坐标必须正确处理，使用数学意义上的 floor division，而不是简单截断。
- 数组尺寸和序列化格式必须有版本。
- 不要在 Chunk 数据里保存大量 Node 引用。

### 5.3 Chunk 生命周期

建议状态：

```text
UNLOADED
  ├──> LOADING_FROM_SAVE
  └──> GENERATING
          |
          v
        READY
          |
          v
       RENDERED
          |
          v
       MODIFIED
          |
          v
        SAVING
          |
          v
       UNLOADED
```

状态机应允许从存档加载与重新生成两条路径。Chunk Manager 负责：

1. 计算玩家周围需要的 Chunk 集合。
2. 读取已保存数据或生成新数据。
3. 管理生成任务队列和优先级。
4. 将数据提交给主线程进行渲染。
5. 管理碰撞和实体激活范围。
6. 保存修改后的 Chunk。
7. 卸载不再需要的渲染节点并保留必要数据。

### 5.4 场景结构

```text
PlanetWorld
├── ChunkRenderRoot
│   ├── ChunkView_0_0
│   │   ├── ForegroundLayer
│   │   ├── BackgroundLayer
│   │   └── WallLayer
│   └── ...
├── EntityRoot
├── Player
├── LightingRoot
└── EffectsRoot
```

可以使用 TileMapLayer 作为地形表现单元。不要为每个 Tile 创建独立 Node。也不要无节制地为每个 Chunk 建立过多复杂节点；应通过实际场景测试选择合适的分组和渲染策略。

---

## 6. 地形生成管线

地形生成建议拆分成多个可测试阶段：

```text
1. Planet Parameters
   ↓
2. Large-scale Landform
   ↓
3. Biome Distribution
   ↓
4. Surface / Underground Terrain
   ↓
5. Caves and Ore Veins
   ↓
6. Structure Placement
   ↓
7. Flora / Creature Spawn Points
   ↓
8. Chunk Data Output
```

### 6.1 Noise 分工

使用 FastNoiseLite 或自定义算法：

| Noise / Field | 用途 |
|---|---|
| Continental | 大陆与海洋 |
| Mountain | 山脉和高地 |
| Surface | 地表起伏 |
| Cave | 地下洞穴 |
| Ore | 矿物分布 |
| Temperature | 温度 |
| Humidity | 湿度 |

不同用途使用独立 Seed 和参数。

### 6.2 地表高度示意

```gdscript
func get_surface_height(x: int) -> int:
    var large_value: float = large_noise.get_noise_1d(x * 0.002)
    var medium_value: float = medium_noise.get_noise_1d(x * 0.015)
    var small_value: float = small_noise.get_noise_1d(x * 0.08)

    return int(
        120.0
        + large_value * 35.0
        + medium_value * 12.0
        + small_value * 3.0
    )
```

参数只是示意。实际生成需要处理星球边界、地貌过渡、相邻 Chunk 连续性和世界尺寸定义。

### 6.3 地下分层

初期可定义可配置的深度层：

| 深度示例 | 地层 | 可能内容 |
|---|---|---|
| 0–100 | 地表 | 草地、沙漠、雪地 |
| 100–250 | 浅层地下 | 土壤、石头、普通矿物 |
| 250–450 | 深层地下 | 稀有矿物、洞穴 |
| 450–700 | 地底深处 | 岩浆、特殊生物 |
| 700+ | 核心区域 | 稀有资源、特殊遗迹 |

不同星球可使用不同深度模板。深度值必须是配置参数，不要硬编码在生成器中。

### 6.4 矿物生成

矿物分布应综合：

- 星球类型
- 深度范围
- 地质区域
- Noise 分布
- 矿脉形状
- 稀有度
- 特定生态或结构规则

矿物定义示例：

```text
Iron:
  depth: 80-300
  abundance: 0.15
  biome: Any

Gold:
  depth: 150-450
  abundance: 0.05
  biome: Rocky

Crystal:
  depth: 300-700
  abundance: 0.015
  biome: Crystal_Cavern
```

数值仅供初始配置测试。

---

## 7. 实体、NPC 与 AI

### 7.1 数据与表现分离

不要让所有实体都成为持续运行的 Node。

建议采用轻量 Entity Manager / ECS-like 管理方式，不必一开始引入完整 ECS 框架。

| 实体 | 建议实现 |
|---|---|
| 玩家 | CharacterBody2D |
| 活跃 NPC | Node2D / CharacterBody2D |
| 活跃怪物 | CharacterBody2D |
| 远处 NPC | 数据对象 |
| 远处怪物 | 数据对象 |
| 掉落物 | 轻量节点或批量管理 |
| 子弹 | 对象池 |
| 粒子 | GPUParticles2D |

### 7.2 分级模拟

| 距离 / 状态 | 更新策略 |
|---|---|
| 玩家附近 | 完整 AI、碰撞、动画 |
| 中距离 | 低频 AI、简化逻辑 |
| 远距离 | 暂停视觉表现，只保留必要持久状态 |

建议先从简单规则开始，再根据测试调整更新频率。

### 7.3 AI

初期使用有限状态机 FSM：

```text
IDLE
PATROL
DETECT_PLAYER
CHASE
ATTACK
HURT
DEAD
```

复杂生物后续再考虑行为树。实体卸载时应保存需要持久化的状态，例如位置、生命值、存活状态、掉落状态和任务关联信息。

---

## 8. 存档系统

### 8.1 推荐目录结构

```text
user://saves/
└── Save_001/
    ├── universe.json
    ├── player.json
    ├── ship.json
    ├── exploration.json
    ├── planets/
    │   ├── planet_001/
    │   │   ├── planet.json
    │   │   ├── chunks/
    │   │   │   ├── 0_0.bin
    │   │   │   ├── 0_1.bin
    │   │   │   └── 1_0.bin
    │   │   └── entities/
    │   │       └── entities.bin
    │   └── planet_002/
    └── backups/
```

初期可以使用 JSON 保存元数据和探索索引，二进制文件保存 Chunk 数据。SQLite 不是必需品；只有在索引查询和关系数据复杂后再评估。

### 8.2 只保存玩家修改

未修改的 Chunk 可由 Seed 和生成版本重新生成，不必保存完整地形。

```text
读取 Planet Seed
      ↓
生成原始 Chunk
      ↓
读取玩家修改记录
      ↓
应用修改
      ↓
得到最终 Chunk
```

如果玩家挖掉 10 个方块或建造房屋，只需保存相应修改数据，或保存修改后的 Chunk 二进制快照。

### 8.3 版本兼容

每颗星球记录：

```json
{
  "planet_id": "planet_001",
  "generation_version": 1,
  "seed": 123456789,
  "template_id": "desert_planet"
}
```

必须处理生成算法升级问题：

- 保留旧版生成逻辑；或
- 编写明确的世界迁移流程；或
- 在生成后持久化必要的基础数据。

不能让新版本算法无提示地改变旧存档中尚未保存的区域。

### 8.4 安全性

- 临时文件写入完成后再替换正式文件。
- 定期自动保存。
- 关键操作后保存。
- 定期备份。
- 保存格式版本号。
- 数据完整性校验。
- 对存档损坏提供恢复策略。

---

## 9. 内容系统与数据驱动

### 9.1 PlanetConfig

```gdscript
class_name PlanetConfig
extends Resource

@export var planet_id: String
@export var display_name: String
@export var gravity: float = 1.0
@export var temperature: float = 30.0
@export var surface_biome: String
@export var underground_biome: String
@export var generation_template: String
@export var atmosphere_type: String
@export var difficulty: int = 1
```

### 9.2 ItemDefinition

```gdscript
class_name ItemDefinition
extends Resource

@export var item_id: String
@export var display_name: String
@export_multiline var description: String
@export var max_stack: int = 99
@export var icon: Texture2D
@export var category: String
@export var rarity: int = 0
```

物品实例在背包中主要保存稳定 ID、数量和必要的实例属性，而不是重复保存整份定义。

```json
{
  "item_id": "item_iron_ore",
  "count": 25
}
```

### 9.3 结构模板

建议结构模板包含：

- 唯一结构 ID
- 模板版本
- 占地尺寸
- Tile 数据
- 实体摆放点
- 触发器
- 生成条件
- 旋转 / 镜像规则
- 与其他结构的冲突规则

---

## 10. 性能与线程架构

### 10.1 主要优化原则

| 避免 | 推荐 |
|---|---|
| 每个 Tile 一个 Node | TileMapLayer 批量渲染 |
| 每帧扫描全部实体 | 空间分区与活动集合 |
| 每帧重复生成地形 | Chunk 缓存 |
| 远处实体完整 AI | 分级模拟 |
| 高频临时对象创建 | 复用对象和数组 |
| 无限制动态光源 | 控制活动光源数量 |
| 主线程同步生成大量地形 | 后台计算 + 主线程提交 |

### 10.2 后台生成

推荐流程：

```text
Main Thread
  └── 创建 Chunk Generation Request
        ↓
Worker Thread
  ├── 计算地形数据
  ├── 计算洞穴
  ├── 计算矿物
  └── 返回纯数据结果
        ↓
Main Thread
  ├── 接收结果
  ├── 更新 Chunk Data
  ├── 创建 / 更新 TileMapLayer
  └── 更新碰撞
```

线程安全边界：

- 工作线程只处理纯数据和线程安全计算。
- 不要在工作线程中直接修改 SceneTree、Node、TileMapLayer 或 UI。
- 主线程负责将结果提交到场景树。
- 生成任务应支持取消、去重和优先级。
- 玩家快速移动时，优先处理当前附近 Chunk。
- 对后台任务队列设置上限，避免无限积压。

### 10.3 初始性能目标

| 指标 | 初始目标 |
|---|---|
| 目标帧率 | 60 FPS |
| 典型帧时间 | 16.67 ms 内 |
| Chunk 生成 | 不阻塞主线程 |
| Chunk 加载 | 分帧完成 |
| 地形挖掘 | 即时反馈 |
| 存档 | 不明显阻塞游戏 |
| 星球切换 | 避免长时间冻结 |

这些是项目验收目标，不是未经测试的性能承诺。应建立固定基准场景和可重复的压力测试。

---

## 11. 建议的项目目录

```text
StarExplorer/
├── project.godot
├── scenes/
│   ├── main/
│   ├── player/
│   ├── world/
│   ├── environment/
│   │   ├── core/
│   │   ├── liquid/
│   │   ├── gas/
│   │   ├── atmosphere/
│   │   ├── temperature/
│   │   ├── interaction/
│   │   └── rendering/
│   ├── entities/
│   ├── spaceship/
│   └── ui/
├── scripts/
│   ├── autoload/
│   │   ├── game_manager.gd
│   │   ├── scene_manager.gd
│   │   ├── save_manager.gd
│   │   ├── content_registry.gd
│   │   └── audio_manager.gd
│   ├── universe/
│   ├── planet/
│   ├── world/
│   ├── environment/
│   │   ├── core/
│   │   ├── liquid/
│   │   ├── gas/
│   │   ├── atmosphere/
│   │   ├── temperature/
│   │   ├── interaction/
│   │   └── rendering/
│   ├── entities/
│   │   └── ai/
│   ├── gameplay/
│   └── ui/
├── resources/
│   ├── planets/
│   ├── biomes/
│   ├── tiles/
│   ├── items/
│   ├── monsters/
│   ├── weapons/
│   ├── structures/
│   ├── recipes/
│   └── environment/
│       ├── liquids/
│       ├── gases/
│       ├── atmospheres/
│       ├── temperatures/
│       └── reactions/
├── data/
│   ├── planets/
│   ├── items/
│   └── localization/
├── assets/
│   ├── sprites/
│   ├── tilesets/
│   ├── animations/
│   ├── sounds/
│   ├── music/
│   └── fonts/
├── addons/
└── tests/
    ├── unit/
    ├── integration/
    └── performance/
```

目录可以随着项目发展调整，但模块边界应保持清晰。

---

## 12. 游戏运行流程

```text
启动游戏
  ↓
创建或读取存档
  ↓
加载 Universe Seed 和玩家状态
  ↓
按需生成星系 / 星球摘要
  ↓
加载目标星球
  ↓
Chunk Manager 计算活动区域
  ↓
加载存档 Chunk 或生成新 Chunk
  ↓
主线程提交渲染和碰撞
  ↓
玩家探索、采集、建造、战斗
  ↓
保存 Chunk 修改和实体状态
  ↓
离开星球时保存必要状态并卸载活动场景
```

星球离开后不应丢失数据。切换星球只需保存必要状态、卸载活动场景，再加载目标星球。

---

## 13. 八阶段开发路线

### 阶段 1：基础工程与角色控制

任务：

- 建立 Godot 项目和目录结构。
- 设置像素分辨率、缩放和纹理过滤。
- 实现玩家移动和跳跃。
- 实现摄像机跟随。
- 建立 TileMapLayer。
- 完成基础碰撞。

验收标准：玩家能够在简单像素世界中移动、跳跃并与地形碰撞。

### 阶段 2：Chunk 世界系统

任务：

- Chunk 数据结构。
- Chunk Manager。
- 动态加载和卸载。
- 地形渲染。
- 地形挖掘与放置。
- Chunk 边界处理。
- 后台生成任务队列。

验收标准：玩家能够在连续地图中探索、挖掘和建造，Chunk 切换不造成明显卡顿。

### 阶段 3：程序化星球生成

任务：

- Seed 系统。
- Noise 地形。
- 地下洞穴。
- 矿物生成。
- 生态区域。
- 星球模板。

验收标准：相同 Seed 可复现相同星球，不同 Seed 能产生可观察的差异。

### 阶段 4：宇宙与星际航行

任务：

- 星系坐标。
- 恒星系生成。
- 星球摘要和索引。
- 银河地图 UI。
- 飞船和星球切换。

验收标准：玩家可以探索不同星球并在星球之间航行。

### 阶段 5：资源、生存与环境原型

任务：

- EnvironmentCore 基础接口。
- 水的基础流动与液面渲染原型。
- 气体浓度、氧气与毒气原型。
- 星球大气配置与玩家环境状态读取。
- 背包。
- 物品定义。
- 采集。
- 制作。
- 装备。
- 资源消耗。

验收标准：形成采集、制作、升级的基础循环。

### 阶段 6：生态与战斗系统

任务：

- NPC。
- 怪物 AI。
- 武器和攻击。
- 掉落物。
- 生物群落。
- 天气和昼夜。

验收标准：星球具有可互动生态和基础战斗体验。

### 阶段 7：混合式世界内容

任务：

- 手工建筑模板。
- 随机遗迹。
- 文明和聚落。
- 任务系统。
- Boss。
- 特殊剧情星球。

验收标准：程序化世界中存在稳定、可识别且有探索价值的独特内容。

### 阶段 8：完整化和发布准备

任务：

- 飞船内部。
- 科技树。
- 完整 UI。
- 音乐和音效。
- 存档兼容。
- 性能优化。
- 测试与发布。

验收标准：形成可持续游玩的单机游戏版本。

### 时间估算

以下是个人开发的粗略工作量参考，不是承诺：

| 阶段 | 估算 |
|---|---:|
| 基础工程 | 1–2 周 |
| Chunk 系统 | 2–4 周 |
| 星球生成 | 3–5 周 |
| 宇宙系统 | 2–4 周 |
| 生存系统 | 2–4 周 |
| 生态战斗 | 3–6 周 |
| 世界内容 | 4–8 周 |
| 完整化 | 4–8 周 |

建议优先完成阶段 1–4，并进行压力测试，再投入大量美术和内容制作。

---

## 14. MVP：第一个可玩版本

不要一开始追求完整游戏。第一版 MVP 建议包含：

| 内容 | MVP 目标 |
|---|---|
| 宇宙 | 1 个可探索星系 |
| 星球 | 3 种基础星球 |
| 地形 | 地表、地下、洞穴 |
| Chunk | 动态加载和卸载 |
| 资源 | 10 种基础材料 / 矿物 |
| 生物 | 5 种基础怪物 |
| 建造 | 方块挖掘和放置 |
| 飞船 | 星球之间切换 |
| 存档 | Seed + Chunk 修改记录 |
| 探索 | 星球发现和探索记录 |
| 环境原型 | 水池流动、基础气体扩散、星球大气危险状态 |

MVP 验收重点是系统闭环，而不是内容数量。

---

## 15. 关键技术风险与决策

### 15.1 生成算法升级

风险：更新 Noise 参数或算法后，旧世界未生成区域与已生成区域不一致。

措施：

- 保存 generation_version。
- 保留旧版生成逻辑或制定迁移策略。
- Seed 派生算法版本化。
- 对生成结果建立回归测试。

### 15.2 Chunk 边界

风险：洞穴、矿脉、地形和建筑在 Chunk 边界出现断裂。

措施：

- 生成算法使用全局世界坐标，而不是 Chunk 局部坐标。
- 对跨 Chunk 结构使用星球级结构索引。
- 统一坐标转换和负坐标处理规则。

### 15.3 存档一致性

风险：崩溃或异常退出导致 Chunk 文件损坏。

措施：

- 临时文件写入后原子替换。
- 重要数据备份。
- 文件校验和版本字段。
- 存档恢复测试。

### 15.4 线程安全

风险：后台线程直接操作 Node 或 TileMapLayer 导致错误。

措施：

- 后台只计算纯数据。
- 主线程更新场景树。
- 任务队列支持取消和优先级。

### 15.5 性能过早优化

风险：在没有测量的情况下引入复杂架构，增加维护成本。

措施：

- 建立固定压力测试场景。
- 使用 Godot Profiler。
- 记录帧时间、内存、活动 Chunk 数、实体数量和任务队列长度。
- 只有 Profiling 证明有必要时才引入原生扩展。

---

## 16. 第一轮实际开发任务清单

按以下顺序实施：

1. 建立 Godot 4 项目和目录结构。
2. 设置像素分辨率、缩放和纹理过滤。
3. 实现 Player 移动和摄像机。
4. 实现 WorldChunk 数据结构。
5. 实现 ChunkManager 动态加载和卸载。
6. 实现 TileMapLayer 地形渲染。
7. 实现 Seed 确定性地形生成。
8. 实现地形挖掘和方块放置。
9. 实现 Chunk 保存和读取。
10. 建立 Chunk 压力测试场景。

### 第一轮完成标准

- 玩家能够在测试世界中移动。
- 世界由多个 Chunk 组成。
- Chunk 能按玩家位置加载和卸载。
- Chunk 边界没有明显地形断裂。
- 同一个 Seed 能稳定复现地形。
- 挖掘和放置方块能正确修改 Chunk 数据。
- 退出并重新进入后，玩家修改能够恢复。
- 压力测试时没有明显的主线程长时间阻塞。

---

## 17. 给 AI 编程助手的协作约定

AI 助手在参与项目时应遵循以下约定：

1. 先阅读本文件，再阅读项目现有代码和配置。
2. 不要假设文档中的模块已经实现；必须检查仓库实际状态。
3. 不要一次性生成整个游戏。按开发阶段和小任务迭代。
4. 每次修改前说明涉及的文件、职责和依赖。
5. 优先复用现有架构，不要擅自引入重复管理器或第二套数据模型。
6. 所有 GDScript 优先使用静态类型和明确的返回类型。
7. 避免巨型脚本；按职责拆分模块。
8. 场景树、Node、TileMapLayer 和 UI 只能在主线程操作。
9. 后台线程只处理纯数据计算。
10. 所有持久化数据必须考虑版本号和兼容性。
11. 所有随机生成必须可复现，并使用独立子系统 Seed。
12. 修改生成算法时，必须考虑旧存档兼容。
13. 不要把 TileMap 当作唯一世界数据源。
14. 新增系统时，同时提供基本测试或可重复的验证步骤。
15. 重要技术决策应记录到 ADR（Architecture Decision Record）或本文档。
16. 如果需求与本文档冲突，先指出冲突和影响，不要默默改变核心架构。
17. 不要为了性能提前引入 C++；先用实际 Profiling 证明瓶颈。

### AI 每次任务建议输出

- 本次目标
- 现有代码检查结果
- 设计方案
- 修改文件列表
- 完整实现
- 如何在 Godot 中运行和验证
- 已知问题与下一步建议

---

## 18. 当前项目状态与下一步

当前状态：**架构设计阶段，尚未确认任何模块已经在项目仓库中实现。**

下一步建议：

**优先开发阶段 1 + 阶段 2：基础工程、玩家控制和 Chunk 世界系统。**

先建立一个独立技术验证工程，验证 Chunk 数据、加载卸载、TileMapLayer 渲染、挖掘建造、保存恢复和性能，再扩展星球与宇宙系统。

本项目的长期目标是：使用 Godot 和 GDScript，构建一款拥有近似无限宇宙、混合式星球生成、丰富地下世界、自由建造与探索体验的 2D 像素风单机星际沙盒游戏。

---

# 19. EnvironmentSystem：液体、气体、大气与温度系统

本章是 StarExplorer 环境模拟系统的正式技术规范。环境系统采用**完整模式**：支持液体、气体混合物、氧气、大气环境、局部压力、温度和跨系统环境反应。完整模式不等于全世界每个 Tile 都进行高精度物理模拟；系统必须采用按需模拟、活跃区域和分级更新。

## 19.1 设计目标与边界

EnvironmentSystem 是 World Runtime 下的一级子系统，与 ChunkManager、EntityManager 等模块协作。它不是单纯的水或烟雾特效模块，未来还将支持星球生存条件、密闭基地、飞船生命维持、环境危害和生态交互。

目标：

1. 液体具有容量、重力流动、横向扩散、液面和跨 Chunk 连续性。
2. 多种气体可以在同一空间共存，并按浓度扩散。
3. 星球具有大气配置；局部洞穴和密闭房间可以形成独立环境。
4. 氧气是气体混合物中的一种气体成分，不是独立的“空气条”模拟器。
5. 压力由气体数量、温度和空间体积等因素计算或近似计算。
6. 温度支持环境基准温度、局部温度、热源和热传递。
7. 环境反应采用数据驱动规则和事件协调，避免子系统相互形成循环依赖。
8. 环境数据与渲染分离；不得为每个液体或气体 Cell 创建 Node。
9. 环境模拟必须支持 Chunk 加载、卸载、休眠、存档和恢复。
10. 所有模拟参数可配置，并通过自动化测试和实际 Profiling 校准。

非目标（初期不做）：

- 不模拟真实 Navier–Stokes 流体。
- 不模拟每个气体分子的运动。
- 不要求对整颗星球每个 Tile 持续模拟温度、压力和气体。
- 不追求真实化学反应求解器。
- 不在未经 Profiling 证明前引入 GPU 通用计算或 C++ 扩展。

## 19.2 总体模块结构

```text
WorldManager
└── EnvironmentSystem
    ├── EnvironmentCore
    │   ├── EnvironmentGrid
    │   ├── EnvironmentCell / ChunkEnvironmentData
    │   ├── EnvironmentScheduler
    │   ├── EnvironmentEventQueue
    │   └── EnvironmentRegionRegistry
    │
    ├── LiquidSystem
    │   ├── LiquidSimulator
    │   ├── LiquidRenderer
    │   └── LiquidDefinitionRegistry
    │
    ├── GasSystem
    │   ├── GasSimulator
    │   ├── GasRenderer
    │   └── GasDefinitionRegistry
    │
    ├── AtmosphereSystem
    │   ├── PlanetAtmosphereProfile
    │   ├── AtmosphereRegion
    │   ├── AtmosphereBoundary
    │   └── PressureService
    │
    ├── TemperatureSystem
    │   ├── TemperatureSimulator
    │   ├── HeatSourceRegistry
    │   └── ThermalMaterialRegistry
    │
    ├── EnvironmentInteraction
    │   ├── ReactionRegistry
    │   └── ReactionResolver
    │
    ├── EnvironmentRenderer
    │   ├── LiquidRenderLayer
    │   └── GasRenderLayer
    │
    └── EnvironmentStorage
        ├── ChunkEnvironmentCodec
        ├── RegionStateStore
        └── EnvironmentMigration
```

模块职责：

| 模块 | 职责 | 不应负责 |
|---|---|---|
| EnvironmentSystem | 生命周期、系统协调、统一入口 | 具体流动公式 |
| EnvironmentGrid | 全局 Cell 查询、Chunk 映射、可通行性查询 | 场景渲染 |
| EnvironmentScheduler | 模拟频率、队列、优先级、休眠 | 修改具体模拟规则 |
| LiquidSystem | 液体容量和流动 | 直接管理 Chunk 生命周期 |
| GasSystem | 气体混合物和浓度传播 | 直接修改地形 Node |
| AtmosphereSystem | 星球大气、区域边界、压力和呼吸环境查询 | 绘制雾效 |
| TemperatureSystem | 温度和热传递 | 直接生成蒸汽节点 |
| EnvironmentInteraction | 解析跨系统反应 | 直接持有所有模拟数据的私有副本 |
| EnvironmentRenderer | 根据快照绘制液体和气体 | 改变模拟数据 |
| EnvironmentStorage | 编解码、版本迁移 | 参与实时模拟 |

## 19.3 关键概念：大气、气体、氧气与压力

这些概念必须严格区分：

- **Atmosphere（大气）**：星球或局部空间的环境状态、气体组成及边界条件。
- **Gas（气体）**：实际存在于空间中的气体物种，例如氧气、氮气、毒气、蒸汽和烟雾。
- **Oxygen（氧气）**：GasMixture 中的一种气体成分，供需要呼吸的实体使用。
- **Pressure（压力）**：局部气体状态的派生环境量，受气体总量、温度和空间体积影响。

星球大气配置提供基准状态；局部 GasMixture 保存相对于该基准的实际变化。不能在每个 Tile 重复存储完整星球大气配置。

推荐两层模型：

1. **区域基准层**：PlanetAtmosphereProfile 提供星球表面或指定区域的基准温度、压力和气体组成。
2. **局部模拟层**：玩家附近、密闭房间、气体源附近或被修改的区域，按 Cell 保存局部气体状态。

在普通开放地表，实体可以直接查询星球大气基准，不必为每个地表 Tile 建立独立 GasCell。当地形或建筑形成封闭空间、发生泄漏或环境异常时，再建立或激活局部模拟区域。

## 19.4 EnvironmentGrid 与 Chunk 数据模型

WorldManager / ChunkManager 是 Chunk 生命周期的唯一所有者。EnvironmentGrid 通过接口访问 Chunk 数据，不得自行创建第二套 Chunk 生命周期。

建议逻辑组合：

```text
ChunkEnvironmentData
├── LiquidLayerData
├── GasLayerData
├── TemperatureLayerData
├── BoundaryState
└── EnvironmentMetadata
```

逻辑上可把 Cell 描述为：

```text
EnvironmentCell
├── LiquidCell (optional)
├── GasMixture (optional)
├── TemperatureCell (optional)
└── Flags
```

但不要求在每个 Tile 实例化一个 GDScript 对象。运行时应使用紧凑数组、稀疏表或按需分配的数据块。

### 19.4.1 LiquidCell

初期建议容量为 0～255：

```gdscript
class_name LiquidCell
extends RefCounted

var liquid_id: int = 0
var amount: int = 0
var flags: int = 0
```

- `liquid_id == 0` 或 `amount == 0` 表示无液体。
- 一个 Cell 初期只允许一种主液体；如果未来需要乳化、混合或分层，应作为明确的扩展设计，不要隐式混合不同 ID。
- `amount` 表示 Cell 内液体占用量，不直接等同于世界物理单位。
- 液体总量在没有蒸发、反应、生成或消耗时必须守恒。

### 19.4.2 GasMixture

同一个空间可以同时存在多种气体。不要把氧气、毒气、蒸汽等固定写成 GasCell 的独立字段。

逻辑结构：

```gdscript
class_name GasMixture
extends RefCounted

# 示例逻辑接口。正式运行时可改为按 GasRegistry 索引的紧凑数组。
var species_amounts: Dictionary = {}

func get_amount(gas_id: StringName) -> int:
    return int(species_amounts.get(gas_id, 0))
```

生产实现要求：

- GasDefinition 使用稳定 ID。
- GasRegistry 将稳定 ID 映射为运行时整数索引。
- 活跃区域优先使用 PackedInt32Array 或其他连续内存布局。
- 对零浓度物种进行稀疏处理，避免每个 Cell 为所有气体分配空间。
- 气体数量/浓度必须有明确单位或归一化规则。
- 不得把不同物种的“浓度百分比”直接相加后当作压力；应定义统一的数量模型。

### 19.4.3 TemperatureCell

```gdscript
class_name TemperatureCell
extends RefCounted

var temperature_c: float = 20.0
var heat_source_w: float = 0.0
var flags: int = 0
```

温度模型至少区分：

- 区域基准温度。
- 局部温度偏移或实际温度。
- 热源输入。
- 热传递与散热。
- 材料热传导属性。

初期可用游戏化近似模型，但字段命名和单位必须一致。温度用于气体浮力、相变和实体环境伤害时，应统一使用摄氏度或开尔文，不可混用。

### 19.4.4 坐标和 Chunk 边界

- 所有环境查询使用全局 Tile 坐标作为公共接口。
- 负坐标必须使用 floor division / floor modulo 语义，不能直接依赖向零截断的整数除法。
- Chunk 未加载不等于空气、真空或空白空间。
- Chunk 边界需要保存必要的待处理转移、邻接状态或可重建信息。
- 邻接 Chunk 加载后，重新激活边界附近的环境模拟。
- Chunk 卸载前，先完成正在进行的模拟事务或将其安全序列化，禁止一半转移已提交、一半转移丢失。

## 19.5 LiquidSystem：液体模拟

### 19.5.1 推荐算法

使用基于 Cell 的简化元胞自动机 / 质量转移模型，不使用真实流体力学作为初期实现。

基本优先级：

1. 向下流动。
2. 下方受阻时向较低液面一侧横向扩散。
3. 通过局部压力或高度差逐步均衡。
4. 可选地支持特殊液体的上浮、黏滞和不同流动速率。

### 19.5.2 更新顺序与质量守恒

不要在扫描 Cell 时立即修改目标 Cell。采用两阶段或双缓冲转移：

1. 从当前快照读取 Cell。
2. 计算候选转移。
3. 将转移写入 TransferBuffer。
4. 解决源 Cell 可用量和目标 Cell 容量约束。
5. 汇总并提交转移。
6. 标记发生变化的 Cell 和邻居为活跃。

同一模拟周期必须避免一个单位液体被多个目标重复取走。横向扫描方向可交替改变，但不能把交替扫描当作质量守恒的替代方案。

### 19.5.3 LiquidDefinition

```gdscript
class_name LiquidDefinition
extends Resource

@export var liquid_id: StringName
@export_range(0, 255) var flow_down_rate: int = 255
@export_range(0, 255) var flow_side_rate: int = 32
@export var viscosity: float = 1.0
@export var density: float = 1.0
@export var emissive: bool = false
@export var damage_per_second: float = 0.0
```

配置字段必须真正参与模拟或表现；未实现的字段应标记为预留，不应误导为已经生效。

### 19.5.4 液体渲染

模拟数据与渲染完全分离。渲染至少分为：

- 主体填充：根据 amount 计算高度或覆盖程度。
- 液面轮廓：结合相邻 Cell 的填充高度，避免单纯方块拼接。
- 接触边缘：处理液体与固体地形的边缘。
- 表面动画：轻微波纹或流动变化。
- 特效：气泡、落水和溅水，按需使用对象池或 GPU 粒子。

初期可使用 Node2D 自定义绘制，随后根据 Profiling 决定是否改为 Mesh / RenderingServer。Shader 可用于纹理扰动和轻微动画，但必须保持像素风格，避免过度模糊。

## 19.6 GasSystem：多物种气体模拟

### 19.6.1 GasDefinition

```gdscript
class_name GasDefinition
extends Resource

@export var gas_id: StringName
@export var diffusion_rate: float = 0.2
@export var buoyancy: float = 0.0
@export var temperature_sensitivity: float = 0.0

@export var breathable: bool = false
@export var toxic: bool = false
@export var flammable: bool = false
@export var corrosive: bool = false

@export var color: Color = Color.WHITE
@export_range(0.0, 1.0) var opacity: float = 0.5
@export var glow_strength: float = 0.0
```

`buoyancy` 是相对于周围混合物的上浮/下沉倾向，不应与密度简单等同。气体垂直迁移可受温度和混合物性质影响。

### 19.6.2 扩散模型

初期采用网格浓度扩散：

1. 读取当前 Cell 和相邻可通行 Cell。
2. 对每个气体物种计算浓度差驱动的候选转移。
3. 根据扩散率、温度、浮力和方向权重调整转移量。
4. 将所有转移记录到缓冲区。
5. 统一结算并提交。
6. 激活受影响 Cell。

要求：

- 使用快照计算，避免遍历顺序影响结果。
- 单个 Cell 的转出量不得超过当前可用量。
- 转入量不得超过定义的空间/数值上限。
- 没有边界交换、反应、生成或消耗时，气体总量守恒。
- 多物种分别计算，允许同一 Cell 同时存在多种气体。
- 墙体和密闭边界阻止气体转移；门、通风口等通过可配置的通行/交换规则处理。

### 19.6.3 气体类型初始内容

建议初期准备：

- Oxygen：氧气。
- Nitrogen：氮气或惰性背景气体。
- ToxicGas：毒气。
- Steam：蒸汽。
- Smoke：烟雾。
- FlammableGas：可燃气体。

这些是内容配置，不应写死在模拟器代码中。异星气体、氨气、氢气等以后可以通过新增 GasDefinition 扩展。

### 19.6.4 气体视觉表现

气体不是液体，不应绘制成有固定液面的填充方块。推荐三层：

1. 浓度基础层：颜色和透明度由浓度映射。
2. 云雾纹理层：低频噪声、缓慢漂移、边缘扰动。
3. 局部粒子层：少量气泡、微粒或闪烁特效。

推荐 Node2D / 自定义绘制 + Shader + 少量 GPUParticles2D。不得为每个气体 Cell 创建粒子节点。Shader 动画不能改变实际 GasMixture 数据。

## 19.7 AtmosphereSystem：星球大气与局部空间

### 19.7.1 PlanetAtmosphereProfile

每颗星球可关联一个 AtmosphereProfile Resource：

```gdscript
class_name AtmosphereProfile
extends Resource

@export var atmosphere_id: StringName
@export var base_pressure_kpa: float = 101.325
@export var base_temperature_c: float = 20.0
@export var gas_composition: Dictionary = {}

@export var breathable: bool = true
@export var corrosive: bool = false
@export var hazardous: bool = false
@export var wind_strength: float = 0.0
```

要求：

- `gas_composition` 的归一化规则必须明确，配置加载时校验总量。
- 气体组成的比例与绝对压力是两个不同概念。
- PlanetAtmosphereProfile 是基准配置，不代表每个 Tile 都要存储一份完整拷贝。
- 星球地表开放空间默认从该配置读取环境状态。

### 19.7.2 AtmosphereRegion

局部空间区域用于管理洞穴、房间、基地和飞船舱室：

```text
AtmosphereRegion
├── region_id
├── cell_membership / region_bounds
├── gas_state_reference
├── temperature_state
├── pressure_estimate
├── boundary_type
├── sealed_state
└── last_simulation_tick
```

区域级数据主要用于拓扑、管理、压力估算和整体状态。若区域内部存在明显浓度或温度差异，仍必须保留局部 Cell 数据，不能只用一个区域平均值覆盖局部差异。

### 19.7.3 密闭空间与连通性

采用 Flood Fill / 连通区域分析作为初期方案：

- 可通气 Cell 形成空间连通图。
- 与星球外部或 Chunk 外部环境边界连通的区域，使用对应外部大气作为边界条件。
- 不与外界连通的区域可成为独立 AtmosphereRegion。
- 地形、门、通风口或墙体变化时，标记受影响区域进行重建。
- 不得每帧对整个世界执行 Flood Fill。
- 跨 Chunk 的区域必须通过边界连通信息合并分析，不能在单个 Chunk 内独立判断是否密闭。

区域拆分或合并时，必须保留气体总量。可根据原 Cell 成员关系把气体分配到新区域，不能简单把旧区域平均值复制到每个新区域。

### 19.7.4 外部大气交换

开放洞穴与星球大气交换；密闭空间不自动交换；半开放空间可由门、通风口或孔洞定义交换系数。交换属于明确的边界通量，应纳入质量守恒账目。

### 19.7.5 压力模型

不应简单将压力定义为总浓度除以固定常数。数据模型应保留气体数量、温度和有效空间体积之间的关系。

若实现接近物理的模型，可参考理想气体关系：

`P * V = n * R * T`

初期可使用游戏化归一化单位，但必须在项目内统一单位和换算规则。建议压力统一用 kPa 或统一的游戏压力单位；温度统一用摄氏度存储并在需要物理公式时转换为 Kelvin。

## 19.8 TemperatureSystem：温度和热传递

温度系统至少包含：

- BaseTemperature：星球/区域基准温度。
- LocalTemperature：局部实际温度或温度偏移。
- HeatSource：熔岩、火焰、设备、恒星辐射等热源。
- HeatTransfer：相邻 Cell 或区域间热量传播。
- Cooling：向环境散热。
- ThermalMaterial：材料热传导或热容量配置。

初期实现建议：

1. 基准温度由 PlanetConfig / AtmosphereProfile 提供。
2. 热源只激活附近区域。
3. 采用简化的局部热传递，不对整个世界持续扫描。
4. 材料热属性通过 Resource 配置。
5. 温度改变通过事件通知相变、气体浮力或实体环境状态。
6. 休眠区域采用离线时间结算或有上限的近似，不要无限积累模拟步数。

## 19.9 EnvironmentInteraction：跨系统反应

LiquidSystem、GasSystem、TemperatureSystem 不得直接形成循环调用。跨系统反应统一由 EnvironmentInteraction 根据事件和数据驱动规则协调。

建议反应数据包含：

```text
ReactionDefinition
├── reaction_id
├── input_conditions
├── required_temperature_range
├── required_pressure_range
├── required_species_or_liquid
├── output_changes
├── heat_delta
├── rate_limit / cooldown
└── priority
```

初期反应：

| 条件 | 结果 |
|---|---|
| 液体达到蒸发条件 | 液体减少并产生蒸汽 |
| 蒸汽冷却到凝结条件 | 蒸汽减少并产生液体 |
| 水体达到冻结条件 | 液体转为冰或冻结状态 |
| 冰达到融化条件 | 冰转为液体 |
| 热源持续工作 | 附近温度升高 |
| 氧气不足 | 生物呼吸状态改变 |
| 毒气达到危害阈值 | 生物或玩家受到环境影响 |
| 空间边界开放 | 局部气体与外部大气交换 |

每个反应必须明确输入、输出、能量变化和触发频率。反应要防止同一事件重复消费、无限循环和同一周期多次执行。可燃气体与氧气的反应留到后续阶段，初期不实现复杂燃烧链。

## 19.10 EnvironmentScheduler：更新频率与活跃区域

模拟频率与渲染频率分开。以下为原型起始值，必须用 Profiler 校准：

| 子系统 | 原型频率 | 更新策略 |
|---|---:|---|
| LiquidSystem | 10～20 Hz | 活跃 Cell |
| GasSystem | 5～10 Hz | 活跃区域 |
| TemperatureSystem | 1～2 Hz | 热源附近及活跃区域 |
| AtmosphereSystem | 事件驱动 + 定期校正 | 区域/边界 |
| Renderer | 游戏渲染帧率 | 可见区域 |

区域状态：

- ACTIVE：正常模拟。
- LOW_ACTIVITY：降低频率。
- SLEEPING：暂停普通模拟，但记录必要状态和时间戳。
- UNLOADED：Chunk 数据保存后卸载。

活跃触发来源包括：玩家挖掘或放置 Tile、液体注入/排出、气体源启停、门开关、墙体变化、热源变化、Chunk 加载和边界状态变化。

离线/休眠结算必须有最大时间步长、最大迭代次数和稳定性限制。不能简单假设所有环境过程都可以按线性时间一次性补算。

## 19.11 Chunk 生命周期与边界事务

ChunkManager 仍是 Chunk 生命周期唯一所有者。EnvironmentSystem 订阅 Chunk 生命周期事件，并维护环境模拟所需的边界状态。

Chunk 环境边界至少需要表达四个方向的相邻状态：

```text
ChunkEnvironmentBoundary
├── North
├── South
├── East
└── West
```

边界状态可以包含：

- 邻接 Chunk ID 和加载状态。
- 边界 Cell 的液体/气体摘要或必要快照。
- 尚未提交的转移事务。
- 边界是否为世界外部大气边界。
- 上次同步版本或 Tick。

规则：

1. 未加载 Chunk 不是默认空白空间。
2. 若邻接 Chunk 已生成但未加载，应从持久化/确定性生成数据获得边界条件，不能凭空流入。
3. 跨 Chunk 转移要么完整提交，要么完整回滚/保留待处理状态。
4. Chunk 卸载前，暂停并结算涉及该 Chunk 的环境事务。
5. 相邻 Chunk 加载后，重新激活边界附近 Cell。
6. 跨 Chunk 密闭空间分析使用边界连接信息。
7. 环境质量守恒测试必须覆盖 Chunk 加载/卸载过程。

## 19.12 EnvironmentStorage：存档和版本兼容

延续项目总体存档策略：JSON 元数据 + 二进制 Chunk 数据 + 稀疏修改记录。

建议存档：

```text
Save/
├── universe.json
├── planets/
│   └── <planet_id>/
│       ├── planet.json
│       ├── atmosphere.json
│       ├── regions/
│       │   └── region_index.bin
│       └── chunks/
│           ├── <x>_<y>.bin
│           └── ...
└── backups/
```

持久化原则：

- 未修改的程序化初始环境可由 Seed 和生成版本再生。
- 玩家修改的液体、气体源、设备状态和重要环境变化必须保存。
- 重要密闭基地的区域拓扑可保存索引，也可以在加载后重建；选择必须以数据一致性测试为依据。
- 普通短暂烟雾可按玩法策略不持久化或只保存短期状态。
- 长期毒气源、储气设备、基地氧气系统等必须保存。
- 存档需包含 `environment_schema_version`、`liquid_algorithm_version`、`gas_algorithm_version`、`temperature_algorithm_version`、`atmosphere_config_version`。
- 写入临时文件并校验成功后再替换正式文件；保留备份。
- 存档数据必须校验范围、ID 和长度，防止损坏数据导致越界或异常分配。

## 19.13 渲染实现建议

| 技术 | 建议用途 | 注意事项 |
|---|---|---|
| Node2D `_draw()` | 初期网格和轮廓绘制 | 避免每 Cell 一个 Node |
| Shader | 波纹、云雾扰动、透明度 | 不得负责权威模拟数据 |
| Mesh / RenderingServer | 后期批量渲染优化 | 先 Profiling 再引入 |
| GPUParticles2D | 少量气泡、溅水、局部微粒 | 不为每个 Cell 创建粒子系统 |
| TileMapLayer | 固体地形 | 不承担主要液体/气体数据存储 |

液体视觉应区分主体、液面轮廓和接触边缘。气体视觉应以浓度云雾为主，不应出现固定方块液面。像素艺术要求避免不必要的模糊、抗锯齿和过度平滑。

## 19.14 线程安全与数据提交

后台线程只处理纯数据快照，不直接访问或修改：

- SceneTree / Node。
- TileMapLayer。
- RenderingServer 中需要主线程上下文的场景对象。
- UI。
- 共享的权威 EnvironmentGrid 数据。

建议流程：

1. 主线程从 EnvironmentGrid 复制或构建不可变模拟快照。
2. Worker 计算转移结果。
3. Worker 返回独立结果缓冲区。
4. 主线程检查 Chunk / 数据版本仍然匹配。
5. 主线程统一提交结果。
6. 若版本不匹配则丢弃或重新排队。

任务队列必须支持限流、去重、优先级、取消和过期任务检测。不要让多个 Worker 同时写同一个 Chunk 的同一环境层。

## 19.15 初始内容与配置建议

建议先建立下列 Resource：

```text
resources/environment/
├── liquids/
│   ├── water.tres
│   ├── lava.tres
│   ├── oil.tres
│   └── poison_liquid.tres
├── gases/
│   ├── oxygen.tres
│   ├── nitrogen.tres
│   ├── toxic_gas.tres
│   ├── steam.tres
│   ├── smoke.tres
│   └── flammable_gas.tres
├── atmospheres/
│   ├── breathable_earthlike.tres
│   ├── thin_atmosphere.tres
│   ├── toxic_atmosphere.tres
│   └── vacuum.tres
├── temperatures/
│   └── thermal_material_defaults.tres
└── reactions/
    ├── evaporation.tres
    ├── condensation.tres
    ├── freezing.tres
    └── melting.tres
```

以上是初始内容清单，不代表所有类型都必须在第一个原型中实现。

## 19.16 测试场景与验收标准

建议建立独立 `EnvironmentTest` 场景，包含：

1. 平坦地面水池、阶梯、斜坡、狭窄通道。
2. 两个相邻 Chunk 的液体跨界流动。
3. 多种气体在开放洞穴中扩散。
4. 密闭房间、开门、挖墙、重新封闭。
5. 星球表面大气与地下洞穴交换。
6. 真空外部环境和密闭基地。
7. 热源、冷源、蒸汽、凝结和冻结。
8. Chunk 卸载/加载前后状态一致。
9. 负坐标 Chunk 和世界边界。
10. 大面积静止液体、气体和多个活跃区域压力测试。

自动化测试最低要求：

| 测试 | 验收标准 |
|---|---|
| 液体质量守恒 | 无生成/消耗/反应时总量不变 |
| 气体质量守恒 | 无边界交换/反应时各物种总量不变 |
| 转移上限 | 源 Cell 不会转出超过现有量 |
| 容量上限 | 目标 Cell 不会超过定义上限 |
| Chunk 往返 | 卸载再加载后数据一致 |
| Chunk 边界 | 跨边界转移不丢失、不重复 |
| 密闭区域拆分 | 气体按 Cell 归属正确分配 |
| 区域合并 | 不凭空增加或丢失气体 |
| 确定性 | 相同输入快照和版本得到一致结果（若算法设计为确定性） |
| 线程提交 | 过期快照不会覆盖新版本数据 |
| 存档迁移 | 旧版本数据能被验证和迁移 |
| 负坐标 | 全局坐标到 Chunk/Local 坐标映射正确 |

性能测试要记录：活跃 Cell 数量、活跃 Chunk 数量、每 Tick 计算耗时、队列长度、转移数量、渲染耗时、内存占用和休眠区域数量。不要只以“帧率看起来正常”作为验收标准。

## 19.17 分阶段实施计划

| 阶段 | 范围 | 完成标准 |
|---|---|---|
| E0 EnvironmentCore | Grid、事件、调度、Chunk 接口、存储接口 | 环境数据可创建、查询、修改和序列化 |
| E1 Liquid Prototype | 水容量、流动、扩散、渲染、Chunk 边界 | 地下水池和挖墙流动稳定 |
| E2 Gas Prototype | 多物种浓度、扩散、氧气、毒气、云雾渲染 | 气体可共存、扩散且守恒 |
| E3 Atmosphere | 星球大气、密闭空间、区域连通、压力估算 | 不同星球和密闭基地环境不同 |
| E4 Temperature | 热源、热传递、冷却 | 温度影响局部环境 |
| E5 Interaction | 蒸发、凝结、冻结、融化、环境危害 | 跨系统反应可配置、无循环触发 |
| E6 Optimization | 休眠、离线结算、压力测试和存档优化 | 大规模区域稳定运行 |

建议 E0 与现有 Chunk 原型并行设计，但不要在 Chunk 数据接口尚未稳定时实现所有环境模拟。E1 和 E2 应先分别完成独立原型，再接入完整环境交互。

## 19.18 环境系统的关键技术决策记录

| 决策项 | 当前决定 |
|---|---|
| 系统定位 | World Runtime 下的一级子系统 |
| 设计模式 | 完整模式 |
| 液体算法 | Cell 容量 + 简化元胞自动机/转移缓冲 |
| 气体算法 | 多物种浓度网格 + 扩散 |
| 氧气模型 | GasMixture 中的气体物种 |
| 大气模型 | 星球基准 Profile + 局部 AtmosphereRegion |
| 压力模型 | 根据气体数量、温度、体积计算或近似计算 |
| 温度模型 | 基准温度 + 局部温度 + 热源/热传递 |
| 密闭空间 | Flood Fill / 连通区域分析，事件触发重建 |
| 跨系统交互 | EnvironmentEvent + ReactionRegistry |
| 渲染 | 模拟与渲染分离 |
| Chunk | 复用现有 ChunkManager 生命周期 |
| 存档 | 版本化 Chunk 环境数据 + 稀疏修改 |
| 性能 | 活跃区域、分级 Tick、休眠和限流 |
| 线程 | 后台纯数据计算，主线程版本校验和提交 |

本章中的数值和算法均为初始工程方案。最终参数必须通过可运行原型、自动化测试和 Profiling 验证；AI 编程助手不得把建议值视为已验证的最终性能结论。

---

## 20. 更新后的项目状态与下一步

当前仍处于架构设计阶段。本文件新增 EnvironmentSystem 设计，不代表液体、气体、大气或温度系统已经在 Godot 工程中实现。

下一步建议：

1. 让 AI 编程助手先阅读本文件和当前仓库。
2. 盘点现有 WorldManager、ChunkManager、ChunkData 和 SaveManager 的真实实现。
3. 对照第 19 章列出接口冲突、缺失项和风险。
4. 优先确定 Chunk 环境数据接口及全局坐标转换。
5. 建立 EnvironmentCore 最小原型。
6. 先验证液体跨 Chunk 流动，再验证气体扩散和密闭空间。
7. 每个阶段完成自动化测试和性能记录后再继续。

AI 助手必须遵守第 17 章的协作约定：小步实施、先检查代码、说明修改文件、给出验证方式，不得一次性生成全部环境系统。


