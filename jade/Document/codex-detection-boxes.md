# Codex 接入指南 · 判定盒子系统 v1.0

当任务涉及“谁能被发现、谁能发现目标、如何临时屏蔽线索”时，先查本页。玩家、隐藏点、固定观察者和影子怪物均使用统一的判定与感知接口。

实际接入可参考 [玩家判定组件](../PlayerSystem/player.tscn)、[隐藏点凭证](../PlayerSystem/Logic/B-hiding-spot.gd)、[影子怪物](../ShadowMonsterSystem/shadow_monster.tscn) 和 [固定观察者的调查记忆](../DetectionSystem/Logic/B-monster-ai.gd)。玩家头部和躯干分别为 head、torso，屏息只作用于 breath。影子怪物只接收 visual 和 breath。

## 1. 先确定改动落在哪一侧

| 需求 | 挂载位置 | 实现方式 |
| --- | --- | --- |
| 目标能被看见、闻到，或携带灯具 | 目标的判定组件 `BDetectionComponent` | 按部位放置一个或多个同类型判定盒 |
| 怪物可以看、听或感知气息 | 怪物的感知组件 `BPerceptionComponent` | 每个感官单独设置原点、朝向、形状和阈值 |
| 玩家屏息，对所有观察者生效 | 玩家的判定组件 | 对 `breath` 申请零倍率 |
| 只让怪物 A 失明，B 仍能看见 | A 的感知组件 | 只对 A 的 `visual` 申请零倍率 |
| 木桶遮住身体，仍露出灯光 | 被隐藏对象的判定组件 | 只抑制 `visual`，保留 `light` |
| 机关发声，玩家静音时机关仍可被听见 | 机关自己的判定组件 | 由机关的 `BSoundSource` 提交一次发声 |
| 发现后追击、记忆坐标、选择目标、判定攻击命中 | 使用方的行为或战斗脚本 | 读取感知结果，独立处理玩法规则 |

接入前按 [AGENTS.MD](../AGENTS.MD) 和 [CODETREE.md](CODETREE.md) 定位脚本，再检查实际场景、导出引用、信号连接和调用方。新建或移动脚本时遵循 [脚本规范](script-guidelines.md) 并同步索引。仅接入已有通道时，优先复用下列脚本。

## 2. 组装场景

在角色场景中直接创建组件、盒子及其碰撞节点，按需挂载通用脚本。让设计者打开角色场景就能展开、增删和调整盒子。每个 CollisionShape3D 使用独立的形状资源，避免编辑一个部位时连带改变其他部位。

玩家的 DetectionComponent 下有 HeadVisualSource、TorsoVisualSource、BreathSource、SoundSource 和 LightSource，对应 ID 依次为 head、torso、breath、steps 和 lamp。修改节点显示名称时保留这些 ID，脚步和灯光绑定依赖它们。

参考 [可运行示例](../DetectionSystem/box_lab.tscn) 和 [编辑器组装说明](detection-boxes.md)。示例中的 A、B、Target 和按键驱动只用于验收，业务场景无需依赖测试台。

```text
角色或机关（身份由此节点的 get_instance_id() 决定）
├─ 判定组件  Node3D  BDetectionComponent
│  ├─ Head   Area3D  BVisualSource    box_id = head
│  │  └─ CollisionShape3D
│  └─ Steps  Area3D  BSoundSource     box_id = steps
│     └─ CollisionShape3D
└─ 感知组件  Node3D  BPerceptionComponent
   ├─ Front  Area3D  BVisualDetector  box_id = front
   │  └─ CollisionShape3D
   └─ Rear   Area3D  BVisualDetector  box_id = rear
      └─ CollisionShape3D
```

两侧可任选或同时安装。上图中角色不会发现自己。测试时需要另一个对象提供同通道线索。组件直属父节点决定对象身份，避免在角色与两个组件之间分别加不同的分组节点。每个盒子必须是组件的直属子节点。运行时创建盒子时，先配好脚本、ID 和带形状的子节点，再把整个盒子加入组件。

脚本位于 [DetectionSystem/Logic](../DetectionSystem/Logic)。新版判定组件使用 [B-detection-component.gd](../DetectionSystem/Logic/B-detection-component.gd)，感知组件使用 [B-perception-component.gd](../DetectionSystem/Logic/B-perception-component.gd)。

| 通道 | 判定盒 | 感知盒 | 判定条件 |
| --- | --- | --- | --- |
| `visual` | BVisualSource | BVisualDetector | 任一采样点通过范围、视角、遮挡及强度检查 |
| `breath` | BBreathSource | BBreathDetector | 呼吸开启，按距离衰减后达到阈值，可设置全向或定向 |
| `light` | BLightSource | BLightDetector | `lamp` 绑定实际 Light3D，按位置、可见性、亮度和感知盒配置判断 |
| `sound` | BSoundSource | BSoundDetector | 发声瞬间按各听者当时的位置、范围和灵敏度判断 |

- **区分三种标识。** `target_id` 是对象实例编号，`box_id` 是组件内唯一且稳定的盒子名，`channel` 由具体脚本确定。多个视觉盒共用 `visual`，分别使用 `front`、`rear` 等 ID。空 ID 首次登记时取节点名。
- **配置空间。** 示例判定盒使用第 8 层，`collision_layer = 128`、`collision_mask = 0`，保留 `monitorable`。感知盒使用 `collision_layer = 0`、`collision_mask = 128`，开启 `monitoring`。视线的 `block_mask` 单独选择墙体层。双方应在同一物理世界，且 `scope` 引用相同节点或都为空。并存房间应分别指定各自作用域。
- **配置距离。** 每盒放一个直属 CollisionShape3D。感知侧支持球体、盒体、胶囊体和圆柱体。`range_m` 为额外上限，0 表示只受形状限制。朝向取检测原点的局部负 Z 轴。持续检测先看区域重叠，再检查采样点，确保灯或身体采样点移动时判定形状也能覆盖对应位置。

## 3. 使用公共接口控制盒子

两侧均继承 [BBoxComponent](../DetectionSystem/Logic/B-box-component.gd)。通过导出引用或初始化参数注入组件。运行时调用组件方法，避免从业务脚本改写内部字典或共享资源。

| 调用 | 影响范围与生命周期 |
| --- | --- |
| `set_box(&"rear", true)` | 修改一个已登记盒子的基础开关 |
| `set_type(&"visual", false)` | 修改当前已登记的所有视觉盒。需要覆盖未来新增盒子时用通道效果 |
| `set_mode(profile)` | 按 BModeProfile 的 `enabled_ids` 整组切换，清除上个模式的手动基础开关，保留临时效果。相同模式 ID 不重复切换 |
| `set_stopped(true)` | 暂停整个组件，切换模式不会解除。用 `set_stopped(false)` 恢复 |
| `apply(issuer, multiplier, channel, id)` | 返回独立整数凭证。后两项可省略，均为空时影响整个组件，同时指定时取交集 |
| `release(token)` | 在原组件撤销该次效果。重复释放无副作用，来源离树时自动回收 |
| `active_areas(&"visual")` | 仅判定侧可用，列出当前有输出的部位。观察者仍需自行通过检测 |

模式用 [BModeProfile](../DetectionSystem/Data/B-mode-profile.gd) 保存为 `.tres`，通过 `initial_mode` 或 `set_mode()` 使用。可参考 [巡逻](../DetectionSystem/Examples/patrol.tres)、[警戒](../DetectionSystem/Examples/alert.tres)、[休眠](../DetectionSystem/Examples/sleep.tres)。先核对本场景的盒子 ID。多个角色可以共享模式定义，各自维护开关、效果、形状和结果。

### 示例 A · 控制一个可重复开始和结束的临时效果

把以下片段放进负责效果生命周期的 Node 脚本。每个实例负责一项效果。切换目标前先释放原凭证。不要在每个物理帧重复申请。

```gdscript
## 保存本次致盲作用的观察者，用于在原组件上解除。
var _affected: BPerceptionComponent
## 当前效果凭证，零表示没有有效申请。
var _blind_token := 0


func begin_blind(observer: BPerceptionComponent) -> void:
    end_blind()
    if is_instance_valid(observer) and observer.is_inside_tree():
        _affected = observer
        _blind_token = observer.apply(self, 0.0, &"visual")


func end_blind() -> void:
    if is_instance_valid(_affected) and _blind_token != 0:
        _affected.release(_blind_token)
    _affected = null
    _blind_token = 0
```

来源必须在场，返回 0 表示申请失败。倍率应为有限非负数，0 抑制、1 不变、大于 1 增强。多个来源相乘。只遮住头部可对判定组件调用 `exposure.apply(self, 0.0, &"visual", &"head")`。结束时释放自己的凭证，强行开启整个视觉类型会改变其他玩法设置的基础开关。

## 4. 读取结果并触发玩法

### 示例 B · 查询某个目标的实时视觉位置

```gdscript
func read_visual(senses: BPerceptionComponent, target: Node3D) -> BSenseResult:
    if not is_instance_valid(senses) or not is_instance_valid(target):
        return null
    return senses.current(target.get_instance_id(), &"visual")
```

返回空时停止更新目标位置。需要记忆时，由使用方保存上次有效结果的 `position` 和 `timestamp`。失去视觉后继续读取目标的 `global_position` 会让追踪绕过遮挡。

| 时机 | 使用方式 |
| --- | --- |
| 绑定或更换观察者 | 先断开旧连接，连接新信号，再用 `targets(&"visual")` 获取已确认目标的实例 ID 列表。避免重复连接 |
| 首次发现 | `detected(result: BSenseResult)` 按目标和通道各通知一次。回调内可查询已提交结果 |
| 持续追踪 | 每个物理帧按需要调用 `current(id, channel)`。同一目标同一通道取最强匹配，平局优先延续原匹配。前眼换后眼、头部换躯干不会重复通知 |
| 最后一个匹配失效 | `lost(target_id: int, channel: StringName)` 只影响对应通道。失去视觉时气息可能仍有效 |
| 脚步、落地或机关响动 | 在动作确认时调用一次 `steps.emit_sound(1.0)`，其中 `steps` 为 BSoundSource。感知侧监听 `sensed_event(event: BSenseResult)`，同一观察者多耳只报告一次。声音不写入持续表，也不补发 |
| 模式实际切换 | 两侧均可监听 `mode_changed(previous: StringName, current: StringName)`，参数为模式 ID |
| 目标或观察者离场 | 清理业务侧目标引用、订阅和自有凭证。换房后重新绑定，允许未装组件的对象正常工作 |

[BSenseResult](../DetectionSystem/Data/B-sense-result.gd) 提供 `target_id`、`channel`、`source_box_id`、`detector_id`、`point_index`、世界坐标 `position`、启动后秒数 `timestamp` 和接收强度 `strength`。声音另有 `event_id`，持续结果该值为零。

## 5. 验证和排错

1. 在 [Whitebox.tscn](../Whitebox.tscn) 中实际触发本次接入的玩法。按 Y 进入通用验收台，按 [白盒操作表](whitebox.md#新版判定与感知) 检查 A、B 互不影响。通用验收台不含新接入的业务对象，仍需另外验证该对象的实际入口。
2. 未检出时，依次检查父节点身份、Scope、类型、物理层、碰撞形状、采样点、朝向与遮挡。然后检查当前模式、显式停用、残留效果和阈值。接收值为有效源强度 × 有效灵敏度 × 传播倍率，必须大于零且不低于阈值。持续结果在物理采样后更新。
3. 在仓库根目录运行通用回归。检查输出含 `BOX SYSTEM PASS`、退出码为 0 且没有脚本错误。达到帧数上限本身不代表通过。

```powershell
& 'E:\godot4.7\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\jade res://Whitebox.tscn --fixed-fps 60 --quit-after 600 -- --check-boxes
```

交付时说明接入对象、组件和盒子 ID、影响范围、实际触发步骤及结果。涉及换房、目标移除、重复挂载或缺少可选组件时，逐项记录验证情况。
