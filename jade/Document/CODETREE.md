# 项目脚本索引

## 如何定位脚本

接到脚本修改任务时，先按功能关键词、中文名或类名查下表，再打开对应路径核对实现。例如，需求写的是“调整敌人追踪速度”，可以先查“追踪”。涉及多个脚本时，沿命中脚本的调用或信号连接查看相关文件。若没有匹配项或路径失效，先在相关模块中定向查找，确认后补全或修正记录。

## 白盒测试入口

Codex 默认从 [`res://Whitebox.tscn`](../Whitebox.tscn) 验证新系统和玩法改动。要调整地形或测试点，编辑 [`res://RoomSystem/Room/room_whitebox.tscn`](../RoomSystem/Room/room_whitebox.tscn)。感知显示由 [BWhitebox](../RoomSystem/Logic/B-whitebox.gd) 控制。接入步骤、运行命令和验证方法见[白盒测试指南](whitebox.md)。

## 脚本索引

| 脚本中文名 | 类名（class_name） | 脚本作用 | 脚本路径 |
| --- | --- | --- | --- |
| 挂壁火把 | 未声明 | 控制挂壁火把的点燃、熄灭、火星发射和灯光闪烁。 | `res://Assets/wall_torch/wall_torch.gd` |
| 挂壁火把火焰着色器 | 未声明 | 沿视线采样三维噪声，绘制动态火焰和底部光晕。 | `res://Assets/wall_torch/combustion.gdshader` |
| 游戏管理器 | BGameManager | 协调全局游戏流程和跨场景生命周期。 | `res://Manager/B-game-manager.gd` |
| 第一人称玩家 | BPlayer | 协调玩家输入、权限、移动、视角、受击扣血、场景交互和换房重置。 | `res://PlayerSystem/Logic/B-player.gd` |
| 单帧操作意图 | BPlayerIntent | 记录一次物理帧的持续按键和未被界面消费的操作。 | `res://PlayerSystem/Data/B-player-intent.gd` |
| 操作限制凭证 | BControlToken | 记录一次操作限制的来源、禁用项和鼠标请求。 | `res://PlayerSystem/Data/B-control-token.gd` |
| 移动结果 | BMotionResult | 保存物理移动后的位移、有效步距和着地状态。 | `res://PlayerSystem/Data/B-motion-result.gd` |
| 隐藏点 | BHidingSpot | 处理进入、强制退出与卸载，独立回收躲藏的操作和感知凭证。 | `res://PlayerSystem/Logic/B-hiding-spot.gd` |
| 玩家输入 | BPlayerInput | 采集持续按键并缓存未消费的单次操作。 | `res://PlayerSystem/Logic/B-player-input.gd` |
| 玩家操作控制 | BPlayerControl | 合并各来源的操作限制并管理鼠标模式。 | `res://PlayerSystem/Logic/B-player-control.gd` |
| 移动状态机 | BMovementStateMachine | 按方向和奔跑资格决定待机、行走或奔跑。 | `res://PlayerSystem/Logic/B-movement-state-machine.gd` |
| 玩家移动 | BMovement | 统一执行主动移动、推力和重力并测量有效步距。 | `res://PlayerSystem/Logic/B-movement.gd` |
| 玩家脚步 | BFootsteps | 根据有效步距和着地变化报告脚步与落地。 | `res://PlayerSystem/Logic/B-footsteps.gd` |
| 躲藏视野遮罩 | 未声明 | 在屏幕中心保留透明椭圆，向四边渐变至纯黑。 | `res://PlayerSystem/hiding_mask.gdshader` |
| 第一人称镜头 | BCameraRig | 控制俯仰和镜头起伏，提供独立的稳定交互视点。 | `res://PlayerSystem/Logic/B-camera-rig.gd` |
| 玩家屏息 | BBreathHold | 独立记录屏息状态并通知监听者。 | `res://PlayerSystem/Logic/B-breath-hold.gd` |
| 玩家体力与肺活量 | BPlayerReserve | 分别管理体力或肺活量的消耗、恢复和耗尽限制。 | `res://PlayerSystem/Logic/B-player-reserve.gd` |
| 威胁追踪 | BThreatTracker | 按怪物实例追踪锁定并在来源离场时自动清理。 | `res://PlayerSystem/Logic/B-threat-tracker.gd` |
| 玩家提示界面 | BPlayerHud | 显示生命、体力、肺活量、交互提示、房间反馈与危险警告。 | `res://PlayerSystem/Logic/B-player-hud.gd` |
| 房间管理器 | BRoomManager | 协调单局房间的加载、交互、单向切换和撤离结算。 | `res://RoomSystem/Manager/B-room-manager.gd` |
| 房间地形配置 | BRoomData | 保存单个房间地形的唯一标识、类型和场景引用。 | `res://RoomSystem/Data/B-room-data.gd` |
| 房间类型配置 | BRoomTypeData | 保存一个房间类型的抽取权重和可用地形清单。 | `res://RoomSystem/Data/B-room-type-data.gd` |
| 房间抽取 | BRoomSelection | 校验房间目录并先按权重抽取类型，再从该类型内等概率抽取地形。 | `res://RoomSystem/Logic/B-room-selection.gd` |
| 游戏交互点 | BGameInteractable | 定义交互提示、距离、优先级和可用条件，向所属对象发出交互请求。 | `res://InteractionSystem/Logic/B-game-interactable.gd` |
| 交互管理器 | BInteractionManager | 从玩家视点筛选交互目标并提交交互请求。 | `res://InteractionSystem/Manager/B-interaction-manager.gd` |
| 房间实例 | BRoom | 校验手动摆放的房间组件并管理本次访问中的钥匙、出口锁与交互提示。 | `res://RoomSystem/Logic/B-room.gd` |
| 白盒测试场景 | BWhitebox | 切换白盒固定观察者、影子怪物与双组件验收台。 | `res://RoomSystem/Logic/B-whitebox.gd` |
| 白盒地面网格 | 未声明 | 在白盒地面绘制间隔一米的网格，方便估测移动和交互距离。 | `res://RoomSystem/Room/whitebox_grid.gdshader` |
| 物品定义 | BItemData | 保存物品表中一行的共享属性。 | `res://ItemSystem/Data/B-item-data.gd` |
| 物品数据库 | BItemDatabase | 校验并加载物品表，提供定义和图标查询。 | `res://ItemSystem/Data/B-item-database.gd` |
| 通用库存 | BInventory | 校验并原子增减和转移物品数量。 | `res://ItemSystem/Data/B-inventory.gd` |
| 物品列表行 | BItemRow | 显示图标、名称与数量并上报点击的物品 ID。 | `res://ItemSystem/Logic/B-item-row.gd` |
| 纵向物品列表 | BItemList | 绑定库存并刷新物品行，转发点击事件。 | `res://ItemSystem/Logic/B-item-list.gd` |
| 物品宝箱 | BItemChest | 保存容器物资、搜索耗时和完成状态，提供交互提示。 | `res://SearchSystem/Logic/B-item-chest.gd` |
| 玩家背包 | BPlayerBackpack | 持有玩家库存，校验负重并处理物品接收和双向存取。 | `res://PlayerSystem/Logic/B-player-backpack.gd` |
| 搜索管理器 | BSearchManager | 按房间生成并绑定容器，协调搜索计时、操作限制和物资存取。 | `res://SearchSystem/Manager/B-search-manager.gd` |
| 物品面板 | BItemPanel | 显示等待动画和双栏库存，转发关闭与物品转移请求。 | `res://ItemSystem/Manager/B-item-panel.gd` |
| 物品系统验证 | BItemCheck | 提供双宝箱验证场景并检查配置和库存交互。 | `res://ItemSystem/Logic/B-item-check.gd` |
| 搜索刷新点 | BSearchPoint | 按房间筛选刷新点、执行保底并创建独立容器。 | `res://SearchSystem/Logic/B-search-point.gd` |
| 玩家系统验证 | BPlayerCheck | 验证独立玩家的体力、肺活量、移动、镜头、躲藏、权限和来源清理。 | `res://PlayerSystem/Logic/B-player-check.gd` |
| 感知抑制凭证 | BSuppressionToken | 记录单次申请的来源、通道及强度倍率。 | `res://DetectionSystem/Data/B-suppression-token.gd` |
| 感知线索记录 | BClueRecord | 保存感知时的目标标识、位置、时刻和强度。 | `res://DetectionSystem/Data/B-clue-record.gd` |
| 声音事件 | BSoundEvent | 在发声瞬间固定声源线索供听者共享。 | `res://DetectionSystem/Data/B-sound-event.gd` |
| 判定盒基类 | BDetectionChannel | 保留空间候选并按当前基础条件和各凭证计算有效强度。 | `res://DetectionSystem/Logic/B-detection-channel.gd` |
| 视觉判定盒 | BVisualArea | 按角色姿态提供当前可见的身体采样点。 | `res://DetectionSystem/Logic/B-visual-area.gd` |
| 光源判定盒 | BLightArea | 按绑定灯笼的实时可见性、位置和亮度提供线索。 | `res://DetectionSystem/Logic/B-light-area.gd` |
| 声音判定盒 | BSoundArea | 逐次检查发声请求并立即发布有效事件。 | `res://DetectionSystem/Logic/B-sound-area.gd` |
| 判定盒组件 | BDetectionComponent | 校验多通道抑制申请并在解除或来源退出时回收凭证。 | `res://DetectionSystem/Logic/B-detection-component.gd` |
| 怪物感知组件 | BMonsterPerception | 复查重叠目标、筛选视觉及听觉并分别保留实时与历史线索。 | `res://DetectionSystem/Logic/B-monster-perception.gd` |
| 房间声音分发器 | BRoomSoundDispatcher | 在发声时筛选当前房间的听者并固定各自的位置。 | `res://DetectionSystem/Manager/B-room-sound-dispatcher.gd` |
| 判定盒验证 | BDetectionCheck | 通过实际玩家和房间自动验证通道、事件快照、来源清理和换房。 | `res://DetectionSystem/Logic/B-detection-check.gd` |
| 怪物线索决策 | BMonsterAI | 根据目标实时与历史线索选择追击、调查或放弃，仅在干预成功时要求退出。 | `res://DetectionSystem/Logic/B-monster-ai.gd` |
| 盒子模式配置 | BModeProfile | 定义模式名和启用集合，供多个组件只读复用。 | `res://DetectionSystem/Data/B-mode-profile.gd` |
| 盒子效果 | BBoxEffect | 记录一次效果的来源编号、作用范围和强度倍率。 | `res://DetectionSystem/Data/B-box-effect.gd` |
| 感知结果 | BSenseResult | 按值保存单次确认的来源、感知盒、位置和接收强度。 | `res://DetectionSystem/Data/B-sense-result.gd` |
| 强度规则 | BStrengthRule | 统一处理强度乘积、非法值与非零阈值判断。 | `res://DetectionSystem/Logic/B-strength-rule.gd` |
| 盒子控制器 | BBoxController | 为单个组件保存模式、开关和独立的效果凭证。 | `res://DetectionSystem/Logic/B-box-controller.gd` |
| 盒子组件基类 | BBoxComponent | 登记直属盒子并提供两侧一致的模式和效果接口。 | `res://DetectionSystem/Logic/B-box-component.gd` |
| 空间盒基类 | BSensorBox | 隔离碰撞形状并读取所属组件的有效开关和倍率。 | `res://DetectionSystem/Logic/B-sensor-box.gd` |
| 判定盒基类（新版） | BDetectionArea | 为所属对象提供持续线索的采样位置和有效强度。 | `res://DetectionSystem/Logic/B-detection-area.gd` |
| 视觉判定盒（新版） | BVisualSource | 提供身体部位的可见采样点。 | `res://DetectionSystem/Logic/B-visual-source.gd` |
| 气息判定盒 | BBreathSource | 按当前呼吸状态提供气息。 | `res://DetectionSystem/Logic/B-breath-source.gd` |
| 光源判定盒（新版） | BLightSource | 按灯具实际的世界位置和可见亮度提供线索。 | `res://DetectionSystem/Logic/B-light-source.gd` |
| 发声快照 | BSoundPulse | 固定单次声音的编号、来源、坐标、时刻与强度。 | `res://DetectionSystem/Data/B-sound-pulse.gd` |
| 声音判定盒（新版） | BSoundSource | 响应独立发声动作并同步提交有效声音。 | `res://DetectionSystem/Logic/B-sound-source.gd` |
| 判定组件（新版） | BExposureComponent | 管理可被检测的盒子并在发声时先采样全部听者再通知。 | `res://DetectionSystem/Logic/B-exposure-component.gd` |
| 感知盒基类 | BPerceptionDetector | 按形状、距离和接收强度检查同类型线索。 | `res://DetectionSystem/Logic/B-perception-detector.gd` |
| 视觉感知盒 | BVisualDetector | 检查视觉采样点的视角和遮挡。 | `res://DetectionSystem/Logic/B-visual-detector.gd` |
| 光源感知盒 | BLightDetector | 检查光源采样点的视角和遮挡。 | `res://DetectionSystem/Logic/B-light-detector.gd` |
| 气息感知盒 | BBreathDetector | 按全向或定向范围和距离衰减检测呼吸点。 | `res://DetectionSystem/Logic/B-breath-detector.gd` |
| 声音感知盒 | BSoundDetector | 在发声瞬间按听者当前位置和状态检查声音。 | `res://DetectionSystem/Logic/B-sound-detector.gd` |
| 持续线索表 | BSenseCache | 合并同一目标同一通道的候选并保留最强命中。 | `res://DetectionSystem/Data/B-sense-cache.gd` |
| 感知组件 | BPerceptionComponent | 汇总多个感知盒的持续结果并按次通知听觉命中。 | `res://DetectionSystem/Logic/B-perception-component.gd` |
| 双组件验收台 | BBoxLab | 展示两名观察者的实时读数和开关效果。 | `res://DetectionSystem/Logic/B-box-lab.gd` |
| 双组件自动验收 | BBoxRegression | 驱动实际物理帧和白盒换房验证感知与判定行为。 | `res://DetectionSystem/Logic/B-box-regression.gd` |
| 隐藏点类型 | BHidingType | 定义隐藏点的场景、显示名称和独立抑制通道。 | `res://HidingSystem/Data/B-hiding-type.gd` |
| 隐藏候选点 | BHidingCandidate | 提供房间内手摆的生成位置与朝向并抽取可用类型。 | `res://HidingSystem/Logic/B-hiding-candidate.gd` |
| 隐藏系统验证 | BHidingCheck | 提供双蓝方块试玩房间，验证正式关卡布局、感知、操作和异常清理。 | `res://HidingSystem/Logic/B-hiding-check.gd` |
| 隐藏点布局 | BHidingLayout | 保留本关选定的点位和类型，按房间实例生成或清理隐藏点。 | `res://HidingSystem/Logic/B-hiding-layout.gd` |
| 房间隐藏配置 | BHidingRoomConfig | 校验房间的隐藏点数量范围并筛选不重叠的候选位置。 | `res://HidingSystem/Logic/B-hiding-room-config.gd` |
| 隐藏点生成器 | BHidingGenerator | 开局逐房抽取隐藏布局，换房时装卸当前房间的隐藏点。 | `res://HidingSystem/Manager/B-hiding-generator.gd` |
| 玩家躲藏规则 | BHidingRules | 统一限制躲藏时的移动、外部交互、观察角度和可用物品。 | `res://PlayerSystem/Logic/B-hiding-rules.gd` |
| 随身背包面板 | BBackpackPanel | 独立展示和排序随身物品，向玩家提交使用请求并管理界面凭证。 | `res://PlayerSystem/Manager/B-backpack-panel.gd` |
| 影子怪物线索 | BShadowClue | 独立保存一个感知通道最后确认的坐标和到期时刻。 | `res://ShadowMonsterSystem/Data/B-shadow-clue.gd` |
| 影子怪物状态节点 | BShadowState | 控制当前状态的显示、处理和特效启停并通知进入与退出。 | `res://ShadowMonsterSystem/Logic/B-shadow-state.gd` |
| 影子怪物巡逻状态 | BShadowPatrol | 沿刷新朝向往返选择巡逻路点。 | `res://ShadowMonsterSystem/Logic/B-shadow-patrol.gd` |
| 影子怪物返回状态 | BShadowReturn | 保持返回速度向刷新点移动。 | `res://ShadowMonsterSystem/Logic/B-shadow-return.gd` |
| 影子怪物追踪状态 | BShadowTrack | 持有单个通道的记忆并追向最后确认的位置。 | `res://ShadowMonsterSystem/Logic/B-shadow-track.gd` |
| 影子怪物状态机 | BShadowStateMachine | 依据感知与攻击进度切换五个状态节点并调度当前行动。 | `res://ShadowMonsterSystem/Logic/B-shadow-state-machine.gd` |
| 影子怪物攻击 | BShadowAttack | 管理起手与收招，在出手帧复核视觉和覆盖并只结算一次。 | `res://ShadowMonsterSystem/Logic/B-shadow-attack.gd` |
| 影子怪物攻击区域 | BShadowAttackArea | 分别检查起手距离与出手瞬间玩家受击盒的实际覆盖。 | `res://ShadowMonsterSystem/Logic/B-shadow-attack-area.gd` |
| 影子怪物移动 | BShadowMovement | 沿导航路径巡逻、追向记忆坐标或加速回到刷新点。 | `res://ShadowMonsterSystem/Logic/B-shadow-movement.gd` |
| 影子怪物 | BShadowMonster | 采集本帧线索并协调每只怪物的行动、锁定与离场清理。 | `res://ShadowMonsterSystem/Logic/B-shadow-monster.gd` |
| 影子怪物验收场景 | BShadowCheck | 组装白盒导航与红色胶囊，提供木桶起测和逐通道读数。 | `res://ShadowMonsterSystem/Logic/B-shadow-check.gd` |
| 影子怪物自动回归 | BShadowRegression | 在真实白盒房间逐帧核对索敌、绕墙、攻击、返程与跨房清理。 | `res://ShadowMonsterSystem/Logic/B-shadow-regression.gd` |

## 登记约定

- 每个实际存在的项目脚本占一行。中文名和作用与脚本头注释保持一致。作用写明“负责什么对象的什么行为”，方便按需求用词检索。
- 类名照抄脚本中的 class_name；未声明时填“未声明”。路径填写从项目根目录起算的完整 res:// 路径，保留实际大小写。
- 按 document/script-guidelines.md 创建脚本时，在同一次修改中登记。脚本移动、改名或职责变化时更新原行，删除时移除原行。
