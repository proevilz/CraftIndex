# CraftIndex

A compact recipe browser for WoW Forever. Open a crafting profession to see a category index beside an alphabetical recipe list. Slot buttons are 18 UI units tall and recipes are 16. Hover a row to read the full recipe name.

- Click a category to narrow the list. Each character remembers the category, scroll positions and last recipe chosen in each profession.
- Type in the profession search box to search across categories. Clear it to return to your category. The profession window's filters still apply.
- Right-click a learned recipe to toggle its in-game favorite. Open **Favorites** to see your starred recipes.
- Click a recipe to open its normal crafting details. The reagent panel, crafting buttons and auction tools stay in their usual places. CraftProfit can display its own list when profit sorting or filtering is active.

## Installation

Copy the folder containing CraftIndex.toc, Index.lua and Window.lua to `_forever_/Interface/AddOns/CraftIndex`, then reload the UI.

## Design reference

The selected concept is shown below. The addon uses tighter rows and slot buttons than the mockup.

![CraftIndex profession window concept](docs/concept.jpg)
