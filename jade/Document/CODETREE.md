# 项目脚本索引

## 如何定位脚本

接到脚本修改任务时，先按功能关键词、中文名或类名查下表，再打开对应路径核对实现。例如，需求写的是“调整敌人追踪速度”，可以先查“追踪”。涉及多个脚本时，沿命中脚本的调用或信号连接查看相关文件。若没有匹配项或路径失效，先在相关模块中定向查找，确认后补全或修正记录。

## 脚本索引

| 脚本中文名 | 类名（class_name） | 脚本作用 | 脚本路径 |
| --- | --- | --- | --- |
| 游戏管理器 | BGameManager | 协调全局游戏流程和跨场景生命周期。 | `res://Manager/B-game-manager.gd` |
| 第一人称玩家 | BPlayer | 控制玩家的第一人称视角、步行和场景交互。 | `res://PlayerSystem/Logic/B-player.gd` |
| 房间管理器 | BRoomManager | 协调单局房间的加载、交互、单向切换和撤离结算。 | `res://RoomSystem/Manager/B-room-manager.gd` |
| 房间地形配置 | BRoomData | 保存单个房间地形的唯一标识、类型和场景引用。 | `res://RoomSystem/Data/B-room-data.gd` |
| 房间类型配置 | BRoomTypeData | 保存一个房间类型的抽取权重和可用地形清单。 | `res://RoomSystem/Data/B-room-type-data.gd` |
| 房间抽取 | BRoomSelection | 校验房间目录并先按权重抽取类型，再从该类型内等概率抽取地形。 | `res://RoomSystem/Logic/B-room-selection.gd` |
| 游戏交互点 | BGameInteractable | 定义交互提示、距离、优先级和可用条件，向所属对象发出交互请求。 | `res://InteractionSystem/Logic/B-game-interactable.gd` |
| 交互管理器 | BInteractionManager | 从玩家视点筛选交互目标并提交交互请求。 | `res://InteractionSystem/Manager/B-interaction-manager.gd` |
| 房间实例 | BRoom | 校验手动摆放的房间组件并管理本次访问中的钥匙、出口锁与交互提示。 | `res://RoomSystem/Logic/B-room.gd` |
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

## 登记约定

- 每个实际存在的项目脚本占一行。中文名和作用与脚本头注释保持一致。作用写明“负责什么对象的什么行为”，方便按需求用词检索。
- 类名照抄脚本中的 class_name；未声明时填“未声明”。路径填写从项目根目录起算的完整 res:// 路径，保留实际大小写。
- 按 document/script-guidelines.md 创建脚本时，在同一次修改中登记。脚本移动、改名或职责变化时更新原行，删除时移除原行。
