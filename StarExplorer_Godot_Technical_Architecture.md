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
    │   ├── Lighting / Weather
    │   └── Entity Manager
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
│   └── recipes/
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

### 阶段 5：资源与生存系统

任务：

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
