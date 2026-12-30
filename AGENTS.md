# JADE 项目入口

Godot 项目位于 `jade/`。处理游戏开发任务前，先阅读[项目协作约定](jade/AGENTS.MD)。

新增系统、修改玩法或修复缺陷后，Codex 默认在 [`res://Whitebox.tscn`](jade/Whitebox.tscn) 中实际触发并验证本次改动，按[白盒测试指南](jade/Document/whitebox.md)检查结果。白盒无法复现的行为，在对应场景验证并说明原因。仅启动场景不能证明功能通过。
