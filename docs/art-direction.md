# 背包勇者美术方向与资源落地清单

## 参考素材定位

本轮参考的 5 张素材图只作为美术方向参考，不作为可直接进入游戏的正式切图资源。正式资源需要后续单独切图、命名、透明背景处理、Godot 导入设置和授权确认。

## 当前项目已查看文件

- `assets/sprites/backgrounds/*`：主菜单、选人、战斗、奖励、路线地图背景。
- `assets/sprites/characters/*` 与 `assets/sprites/generated_cutouts/*`：当前角色展示和战斗裁切图。
- `assets/sprites/enemies/*`：当前敌人原图。
- `assets/sprites/items/*`：背包物品图标。
- `assets/sprites/ui/*`：按钮、木框、羊皮纸、卡框、血条、背包格、地图节点。
- `scripts/ui/UIHelper.gd`：全局 UI 风格入口。
- `scripts/ui/BattleScene.gd`：横版自动战斗页、HUD、角色/敌人、扫描条。
- `scripts/battle/BattleEffectPlayer.gd`：战斗事件表现和打击特效。
- `scripts/ui/HeroSelect.gd`：职业选择和角色展示。
- `scripts/ui/RewardScene.gd`：战利品卡片。
- `scripts/ui/BackpackManageScene.gd`：背包、物品详情、合成工坊。
- `scripts/ui/RunMapScene.gd`：路线地图和事件节点入口。

## 视觉方向总结

- 世界气质：森林冒险、温暖奇幻、木质边框、羊皮纸信息层、暗底金边 UI。
- 角色比例：Q 版 2D，小头身但装备细节丰富；剑士优先正式化，炼金术士和召唤师先作为后续职业参考。
- 敌人表现：夸张轮廓、明确表情、脚下软阴影、普通/精英/Boss 通过体量和装饰区分。
- 物品图标：深色方形底、统一木框/金边、物体居中、局部高光明显，颜色按功能分组。
- 事件卡：木框 + 羊皮纸标题牌 + 森林插画 + 底部文本留白，用于篝火、商人、祭坛、宝箱、神龛、岔路。

## 当前视觉问题

- 角色和敌人：已有裁切图能支撑横版战斗，但来源和裁切质量仍偏原型，缺少统一朝向、动作帧、脚底阴影标准。
- 物品图标：已有一批图标接近参考图，但新增合成物品目前仍通过别名复用旧图标，内容辨识度不足。
- 战斗 HUD：木质/羊皮纸方向已经接近，但顶部、侧栏、扫描条、日志面板还需要统一厚度、透明度和边框层级。
- 特效：已有斩击、火、毒、命中等程序特效，但缺少正式 sprite sheet 或粒子贴图，强度和风格仍需统一。
- 房间/事件卡：路线地图已有节点底图，但还没有正式事件卡插画体系。
- 背包/合成 UI：合成工坊已经分区，但图标边框、配方行和图鉴仍应等正式 icon frame 出来后再统一替换。

## 正式资源目录结构

- `res://art/characters/`：职业立绘、战斗待机、攻击动作、头像、职业选择展示图。
- `res://art/enemies/`：普通怪、精英怪、Boss 的透明背景战斗图和头像。
- `res://art/items/`：正式物品图标，建议 128x128 源文件，运行时缩放到 34/42/64/70。
- `res://art/vfx/`：斩击、火焰、毒雾、命中、护盾、暴击、治疗等特效序列帧或粒子贴图。
- `res://art/ui/`：按钮、木框、羊皮纸、物品格、血条、标签页、状态徽章、意图气泡。
- `res://art/events/`：篝火、商人、祭坛、宝箱、神龛、岔路等事件/房间卡。
- `res://art/backgrounds/`：正式横版战斗舞台、菜单、路线地图、整理页背景。

## 优先级最高的美术落地点

1. 剑士正式战斗资源：待机、攻击、受击、头像，优先替换 `generated_cutouts` 的临时裁切依赖。
2. 物品图标第一批：铁剑、火焰剑、圆盾、火符文、绿宝石、毒瓶、红/蓝药水、小铃铛、钥匙、骨头、金币、战旗。
3. 战斗 HUD 资源：统一血条、意图气泡、底部扫描槽、日志底板、按钮状态。
4. 敌人第一批：史莱姆、持刀小怪、烛火怪、陶罐拟怪、Boss，全部统一脚底阴影和朝向。
5. 事件卡模板：先做空卡框和 3 张事件图，供路线地图从节点图标升级为卡片事件。

## 下一步最适合制作的正式资源

- `characters/swordsman_idle.png`、`characters/swordsman_attack.png`、`characters/swordsman_portrait.png`
- `enemies/slime.png`、`enemies/candle_imp.png`、`enemies/jar_mimic.png`
- `items/icon_frame_common.png`、`items/iron_sword.png`、`items/fire_rune.png`、`items/poison_bottle.png`、`items/war_banner.png`
- `ui/battle_hp_frame.png`、`ui/intent_bubble.png`、`ui/scan_slot_active.png`
- `events/card_frame.png`、`events/campfire.png`、`events/merchant.png`、`events/chest.png`

## 不能直接商用落地的部分

- 当前参考图整图不能直接作为游戏 UI 背景、图标集、角色图集或事件卡图集使用。
- 参考图里的单个角色、敌人、图标也不能在未切图、未确认授权、未做透明背景和导入规范前直接进入正式资产目录。
- 现有 `assets/sprites/generated_cutouts/` 是过渡裁切资源，应视作临时运行资源，不作为最终美术规范。

## 第一批正式资源已落地

- 角色：`art/characters/swordsman_portrait.png`、`art/characters/swordsman_battle.png`。
- 敌人：`art/enemies/slime.png`、`art/enemies/candle_imp.png`、`art/enemies/goblin_scout.png`。
- 物品图标：`art/items/iron_sword.png`、`art/items/flame_sword.png`、`art/items/round_shield.png`、`art/items/fire_rune.png`、`art/items/emerald.png`、`art/items/poison_bottle.png`、`art/items/red_potion.png`、`art/items/blue_potion.png`、`art/items/small_bell.png`、`art/items/golden_key.png`。
- 额外补位图标：`art/items/war_banner.png`，用于避免新增战旗继续复用铃铛图标。
- 战斗 HUD：`art/ui/battle_hp_frame.png`、`art/ui/intent_bubble.png`、`art/ui/scan_slot.png`、`art/ui/scan_slot_active.png`。

这些资源是项目内第一批可运行正式落点，角色和敌人来源于当前可用透明裁切图的规范化迁移，物品和 HUD 统一了深色底、木质边框、暖金描边方向。后续如有专门绘制的新资产，只要保持同名文件放入 `art/` 目录即可覆盖旧回退资源。
