# Iteration 1: Crafting Usability

## Status

- Current status: in progress
- Done: craft panel restructure, output preview, failure reasons, quick add to first empty slot, missing-material hints, clear inputs after craft
- Remaining: run one in-engine manual validation pass in Godot and decide whether to add stronger output-slot highlighting

## Goal Summary

Upgrade the existing crafting backend into a system that players can understand, use, and feel progress from on their first visit to the backpack management scene.

## Current Problems

- The crafting area is easy to miss.
- Missing-material hints are weak.
- The flow relies too much on drag and drop.
- Success and failure feedback are not clear enough.
- Crafting is not presented strongly enough as part of a build path.

## Scope For This Iteration

- Rework the right-side crafting area so the flow reads clearly as input slots to result preview to craft action.
- Add material-state messages for empty slots, filled slots, valid recipes, and invalid combinations.
- Add missing-material hints from item details and near-complete recipe tracking.
- Add quick actions such as one-click add to the first empty craft slot.
- Return explicit failure reasons instead of a generic failure.

## Implemented This Round

1. Craft slots now support both drag-and-drop and one-click add from the selected item.
2. The crafting area now shows live state text, output preview, and partial recipe hints.
3. `CraftingManager` and `RunManager` now expose detailed preview and failure-reason data.
4. Craft success clears the input slots and reports the output landing row and column.
5. Item details show craft targets, and the management scene shows near-complete recipe goals.

## Out Of Scope

- No multi-cell items yet.
- No second class yet.
- No battle-mode rewrite.
- No full recipe-system rewrite.

## Acceptance Criteria

- A new player can identify the crafting area on first entry.
- Correct materials show an immediate output preview.
- The UI explains what material is still missing.
- Craft success clearly removes inputs and produces output.
- Craft failure explains why it failed.

## Task Breakdown

- [x] Rework crafting information hierarchy and layout.
- [x] Add status copy and output preview logic.
- [x] Extend `CraftingManager` and `RunManager` for detailed failure reasons.
- [x] Add quick add and post-craft cleanup feedback.
- [ ] Run one manual validation pass in the Godot scene.

## Risks And Dependencies

- This depends on the current backpack management layout remaining mostly intact.
- Output landing is currently text feedback, not a visual highlight.
- Iteration 2 depends on this usability layer being stable first.
