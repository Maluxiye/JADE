# 判定组件与感知组件 · v1.0 手动组装

打开 [box_lab.tscn](../DetectionSystem/box_lab.tscn) 查看完整节点树，按 F6 直接运行。白盒中按 Y 进入同一示例。[验收操作表](whitebox.md#新版判定与感知)列出了各按键的预期结果。

## 先搭一个能看到目标的场景

两个对象的根节点用 Node3D 或角色自身节点。组件放在对象直属子级，盒子放在组件直属子级。节点名可以自定，建议单独填好 Box Id，运行时保持不变。空 ID 首次入树时取节点名。

```text
目标（0, 0, 0）
└─ 判定组件  Node3D · BExposureComponent
   ├─ Head   Area3D · BVisualSource · head
   │  └─ CollisionShape3D
   └─ Torso  Area3D · BVisualSource · torso
      └─ CollisionShape3D
观察者（0, 0, 4）
└─ 感知组件  Node3D · BPerceptionComponent
   └─ Front  Area3D · BVisualDetector · front
      └─ CollisionShape3D
```

1. 在目标的判定组件挂 [B-exposure-component.gd](../DetectionSystem/Logic/B-exposure-component.gd)。Head 高 1.6 米、Torso 高 1.1 米，两个球形碰撞半径均设 0.18 米。判定盒 Collision Layer 仅勾第 8 层，Mask 清空，保留 Monitorable，可关闭 Monitoring。
2. 给观察者的感知组件挂 [B-perception-component.gd](../DetectionSystem/Logic/B-perception-component.gd)。Front 高 1.6 米，球形半径 5 米，朝局部负 Z，Fov Deg 设 100。Layer 清空，Mask 仅勾第 8 层，打开 Monitoring。Block Mask 留第 1 层，在双方之间放该层的 StaticBody3D 墙体即可测试遮挡。
3. 每个 Area3D 挂下面对应脚本，只放一个直属 CollisionShape3D。感知侧支持球、盒、胶囊、圆柱。Range M 是额外的米数上限，0 仅按形状限制。扩大范围时同时检查碰撞形状。运行时自动复制形状。编辑器里复制节点后若要独立调形状，先选“使其唯一”。
4. 两侧 Scope 都留空时，同一物理世界内的对象可以匹配。并存的测试区或房间应分别绑定各自的共同根节点。同一角色可挂两种组件，默认排除同一个父对象。
5. 观察者复制一份，独立调整第二只前眼的形状。需要后眼时，在感知组件下再加一个视觉盒，ID 设 rear，绕 Y 轴转 180°。同一组件内重复 ID 会被拒绝。

## 脚本对照

下表文件都在 [DetectionSystem/Logic](../DetectionSystem/Logic)。第五阶段沿用旧系统供现有玩法调用。类图的 DetectionComponent 在新脚本中命名为 BExposureComponent，避免与旧 BDetectionComponent 重名。新判定盒以 Source 结尾。

| 通道 | 判定盒脚本 | 感知盒脚本 | 配置提示 |
| --- | --- | --- | --- |
| visual | B-visual-source.gd | B-visual-detector.gd | 可在 Samples 指定多个点，留空时取 Source 或盒子原点。 |
| breath | B-breath-source.gd | B-breath-detector.gd | 建议半径 8 米，阈值 0.11，传播倍率为 1 / (1 + 距离米数)。 |
| light | B-light-source.gd | B-light-detector.gd | Lamp 绑定 Light3D。关灯或亮度归零后停止输出，Block Mask 为零时忽略遮挡。 |
| sound | B-sound-source.gd | B-sound-detector.gd | 在动作发生时调用 emit_sound(1.0)。与播放音量独立，两个耳朵只报告一次。 |

持续检测先筛选物理重叠，再检查采样点。身体采样点、灯和判定盒应保持对齐，移动部位可让判定盒跟随骨骼或让它的形状覆盖采样范围。声音和光源的 Falloff 曲线以米为横轴，需设置足够的横轴范围。

## 模式、效果与查询

在检查器中新建 BModeProfile，填写唯一 Mode Id 和 Enabled Ids，另存为 .tres，拖到 Initial Mode。两侧都可以使用模式。留空时全部基础开关默认开启。示例资源在 [Examples](../DetectionSystem/Examples)，巡逻用 front、nose、ears、ears2、lamp，警戒加 rear，休眠只留两个听觉盒。自建场景要保证 ID 与资源一致。

```gdscript
# 放在示例的 A 节点脚本中。effect_owner 是实际施加效果的在场节点。
func demo(effect_owner: Node) -> void:
    # 当前对象的感知组件。
    var senses: BPerceptionComponent = $PerceptionComponent
    senses.set_box(&"front", true)
    senses.set_type(&"visual", true)
    # 零倍率关闭整个视觉类型，包含之后加入的盒子。
    var blind := senses.apply(effect_owner, 0.0, &"visual")
    senses.set_mode(preload("res://DetectionSystem/Examples/alert.tres"))
    # 实际使用时在效果结束时再释放。
    senses.release(blind)
```

- 单盒效果使用 `apply(owner, 0.5, &"visual", &"head")`，应在目标的判定组件上调用。第三、四项留空时影响整个组件。非负倍率相乘，超过 1 表示增强。返回 0 表示申请失败。保管每次的独立凭证，来源离场自动释放。
- 切换模式重置基础开关，保留临时效果、盒子 Enabled 和组件 set_stopped 的显式停用。重复切换相同模式不会发出通知。释放后按当前状态重新计算。
- 先连接 detected、lost、sensed_event、mode_changed，再用 `targets(&"visual")` 主动同步。按对象实例 ID 调用 `current(id, &"visual")` 获取快照，空值表示当前没有该线索。持续结果每个物理帧重算。发现只通知第一次，追踪坐标应持续查询。声音只通知当次，监听者收到的 event_id 可用于日志。场景脚本自行决定历史、追踪与攻击。
