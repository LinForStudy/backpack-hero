# 背包勇者 Godot 项目入口

## 项目定位

- 项目名：`背包勇者：一格也不能浪费`
- 类型：Godot 4.x 2D 横屏 Roguelike RPG 原型
- 平台：Windows / Web，本地单机
- 核心循环：整理 6x5 背包，通过物品扫描和相邻连携影响自动回合战斗，战后选奖励并继续推进楼层。

## 目录结构

| 目录 | 用途 |
| --- | --- |
| `scenes/` | Godot 场景入口 |
| `scripts/core/` | Autoload、全局状态、存档、流程管理 |
| `scripts/backpack/` | 背包数据、格子、拖拽、连携 |
| `scripts/battle/` | 自动战斗、敌人意图、状态结算 |
| `scripts/ui/` | 各场景 UI 脚本 |
| `data/` | 物品、敌人、奖励、职业 JSON |
| `assets/fonts/` | 中文字体 |
| `docs/` | 设计与验收记录 |

## 运行与验证

- 用 Godot 4.x 打开 `backpack-hero/project.godot`。
- 运行主场景 `scenes/MainMenu.tscn`。
- 本地检查：`powershell -ExecutionPolicy Bypass -File scripts/check-project.ps1`。

## 边界

- 不接入联网、登录、广告、付费、排行榜或远程存档。
- 存档只写 Godot `user://backpack_hero_save.json`。
- MVP 物品全部按 1x1 处理，但保留 `shape` 数据结构。
- 战斗场景背包只查看，整理场景才允许拖拽、出售、丢弃和新增物品。
