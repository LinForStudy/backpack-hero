$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$required = @(
  'project.godot',
  'AGENTS.md',
  'README.md',
  'docs/design.md',
  'docs/art-direction.md',
  'art/README.md',
  'art/characters/README.md',
  'art/enemies/README.md',
  'art/items/README.md',
  'art/vfx/README.md',
  'art/ui/README.md',
  'art/events/README.md',
  'art/ui/scan_slot_active.png',
  'art/ui/scan_slot.png',
  'art/ui/intent_bubble.png',
  'art/ui/battle_hp_frame.png',
  'art/items/war_banner.png',
  'art/items/golden_key.png',
  'art/items/small_bell.png',
  'art/items/blue_potion.png',
  'art/items/red_potion.png',
  'art/items/poison_bottle.png',
  'art/items/emerald.png',
  'art/items/fire_rune.png',
  'art/items/round_shield.png',
  'art/items/flame_sword.png',
  'art/items/iron_sword.png',
  'art/enemies/goblin_scout.png',
  'art/enemies/candle_imp.png',
  'art/enemies/slime.png',
  'art/characters/swordsman_battle.png',
  'art/characters/swordsman_portrait.png',
  'scenes/MainMenu.tscn',
  'scenes/HeroSelect.tscn',
  'scenes/BattleScene.tscn',
  'scenes/RewardScene.tscn',
  'scenes/BackpackManageScene.tscn',
  'scenes/RunMapScene.tscn',
  'scenes/GameOverScene.tscn',
  'scripts/core/EventBus.gd',
  'scripts/core/GameState.gd',
  'scripts/core/RunManager.gd',
  'scripts/core/SaveManager.gd',
  'scripts/backpack/BackpackManager.gd',
  'scripts/backpack/BackpackGrid.gd',
  'scripts/backpack/BackpackSlot.gd',
  'scripts/backpack/ItemDatabase.gd',
  'scripts/backpack/ItemDragController.gd',
  'scripts/backpack/ItemInstance.gd',
  'scripts/backpack/SynergyResolver.gd',
  'scripts/battle/CombatResolver.gd',
  'scripts/battle/EnemyAI.gd',
  'scripts/battle/StatusEffectManager.gd',
  'scripts/battle/BattleEffectPlayer.gd',
  'scripts/battle/BattleEffectPlayer.gd',
  'scripts/ui/MainMenu.gd',
  'scripts/ui/HeroSelect.gd',
  'scripts/ui/BattleScene.gd',
  'scripts/ui/RewardScene.gd',
  'scripts/ui/BackpackManageScene.gd',
  'scripts/ui/RunMapScene.gd',
  'scripts/ui/GameOverScene.gd',
  'data/items.json',
  'data/enemies.json',
  'data/classes.json',
  'data/rewards.json',
  'assets/fonts/NotoSansSC-VF.ttf'
)
foreach ($rel in $required) {
  $path = Join-Path $root $rel
  if (!(Test-Path $path)) { throw "Missing required file: $rel" }
  if ((Get-Item $path).Length -le 0) { throw "Required file is empty: $rel" }
}

$project = Get-Content -Raw -Encoding UTF8 (Join-Path $root 'project.godot')
foreach ($token in @(
  'run/main_scene="res://scenes/MainMenu.tscn"',
  'EventBus="*res://scripts/core/EventBus.gd"',
  'GameState="*res://scripts/core/GameState.gd"',
  'RunManager="*res://scripts/core/RunManager.gd"',
  'SaveManager="*res://scripts/core/SaveManager.gd"',
  'window/size/viewport_width=1280',
  'renderer/rendering_method="gl_compatibility"'
)) {
  if ($project -notmatch [regex]::Escape($token)) { throw "project.godot missing token: $token" }
}

foreach ($jsonFile in @('items.json', 'enemies.json', 'classes.json', 'rewards.json', 'recipes.json')) {
  $raw = Get-Content -Raw -Encoding UTF8 (Join-Path $root "data/$jsonFile")
  $null = $raw | ConvertFrom-Json
}

$items = Get-Content -Raw -Encoding UTF8 (Join-Path $root 'data/items.json') | ConvertFrom-Json
if ($items.Count -ne 30) { throw 'items.json should contain 30 items.' }
$enemies = Get-Content -Raw -Encoding UTF8 (Join-Path $root 'data/enemies.json') | ConvertFrom-Json
if (@($enemies | Where-Object { $_.tier -eq 'normal' }).Count -ne 8) { throw 'enemies.json should contain 8 normal enemies.' }
if (@($enemies | Where-Object { $_.tier -eq 'elite' }).Count -ne 2) { throw 'enemies.json should contain 2 elite enemies.' }
if (@($enemies | Where-Object { $_.tier -eq 'boss' }).Count -ne 1) { throw 'enemies.json should contain 1 boss.' }
$recipes = Get-Content -Raw -Encoding UTF8 (Join-Path $root 'data/recipes.json') | ConvertFrom-Json
if ($recipes.Count -lt 18) { throw 'recipes.json should contain expanded crafting recipes.' }
foreach ($id in @('burning_core','sunfire_saber','venom_needle','plague_mask','thorn_shield','guard_blade','war_banner')) {
  if (!@($items | Where-Object { $_.id -eq $id })) { throw "items.json missing expanded item: $id" }
}
foreach ($id in @('recipe_burning_core','recipe_sunfire_saber','recipe_venom_needle','recipe_plague_mask','recipe_thorn_shield','recipe_guard_blade','recipe_war_banner')) {
  if (!@($recipes | Where-Object { $_.id -eq $id })) { throw "recipes.json missing expanded recipe: $id" }
}

$allText = Get-ChildItem -Path $root -Recurse -File -Include *.gd,*.tscn,*.json,*.md,*.godot,*.ps1 |
  Where-Object { $_.FullName -notmatch '\\.godot\\' } |
  ForEach-Object { Get-Content -Raw -Encoding UTF8 $_.FullName }
$joined = $allText -join "`n"
foreach ($token in @(
  'damage_dealt',
  'damage_taken',
  'armor_gained',
  'burn_applied',
  'poison_applied',
  'item_triggered',
  'synergy_triggered',
  'turn_started',
  'turn_ended',
  'battle_won',
  'battle_lost',
  'flame_sword',
  'emerald',
  'poison_bottle',
  'backpack_hero_save.json',
  '合成工坊',
  '配方建议',
  'recipe_sunfire_saber',
  'war_banner',
  'guard_blade',
  'thorn_shield',
  'plague_mask',
  'venom_needle',
  'sunfire_saber',
  'burning_core',
  '不能直接商用落地',
  '正式资源目录结构',
  'res://art/enemies/',
  'res://art/items/',
  'get_character_sprite_path',
  'res://art/characters/',
  '第一批正式资源已落地'
)) {
  if ($joined -notmatch [regex]::Escape($token)) { throw "Missing expected token: $token" }
}

$battleScene = Get-Content -Raw -Encoding UTF8 (Join-Path $root 'scripts/ui/BattleScene.gd')
if ($battleScene -match 'while\s+log_box\.get_child_count\(\)\s*>\s*5\s*:\s*\r?\n\s*log_box\.get_child\(0\)\.queue_free\(\)') {
  throw 'BattleScene.gd still contains unsafe while + queue_free log trimming.'
}
foreach ($token in @(
  '路线：火焰爆发',
  '下回合：观察',
  '等待本回合物品触发...',
  '本回合行动',
  '暂停',
  '下一回合',
  '放弃',
  'remove_child(oldest)'
)){
  if ($battleScene -notmatch [regex]::Escape($token)) { throw "BattleScene.gd missing UX/safety token: $token" }
}
foreach ($bad in @([char]0xfffd, '\?\?')) {
  if ($joined -match $bad) { throw "Text contains suspicious mojibake pattern: $bad" }
}

Write-Host 'backpack-hero project check passed.'








