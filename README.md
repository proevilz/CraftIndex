# CraftIndex

A compact recipe browser for WoW Forever. Open a crafting profession to see a category index beside an alphabetical recipe list. Slot buttons, recipe rows, icons and text scale together with the browser width. Hover a row to read the full recipe name.

- Click a category to narrow the list. Each character remembers the category, scroll positions and last recipe chosen in each profession.
- Type in the profession search box to search across categories. Clear it to return to your category. The profession window's filters still apply.
- Right-click a learned recipe to toggle its in-game favorite. Open **Favorites** to see your starred recipes.
- Click a recipe to open its normal crafting details. The reagent panel, crafting buttons and auction tools stay in their usual places. CraftProfit can display its own list when profit sorting or filtering is active.

## Installation

Copy the CraftIndex folder, including its Media directory, TOC and Lua files, to `_forever_/Interface/AddOns/CraftIndex`, then reload the UI.

## Design reference

The browser uses the column widths, row spacing and slot artwork from this concept.

![CraftIndex profession window concept](docs/concept.jpg)
