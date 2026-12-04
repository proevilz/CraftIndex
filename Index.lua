local _, Index = ...

local slots = {
    Boots = "INV_Boots_01", Bracer = "INV_Bracer_07", Bracers = "INV_Bracer_07",
    Chest = "INV_Chest_Chain", Cloak = "INV_Misc_Cape_18", Gloves = "INV_Gauntlets_04",
    Neck = "INV_Jewelry_Necklace_01", Shield = "INV_Shield_04",
    Glove = "INV_Gauntlets_04",
    Camping = "Spell_Fire_Fire", Reagents = "INV_Enchant_DustStrange",
    Rods = "INV_Staff_Goldfeathered_01", Oils = "INV_Potion_105", Wands = "INV_Wand_01",
    Weapon = "INV_Sword_04", ["Two-Handed"] = "INV_Axe_09",
}

local shortLabels = { Amulet = "Neck", ["Runed Enchanting Rods"] = "Rods", ["Runed Enchanting Rod"] = "Rods",
    ["Wizard Oils"] = "Oils", ["Wizard Oil"] = "Oils", ["Two-Handed Weapons"] = "Two-Handed", ["Two-Handed Weapon Enchant"] = "Two-Handed" }

function Index.Build(root)
    local groups, byKey, recipes, seen = {}, {}, {}, {}
    local function visit(node, category)
        for _, child in ipairs(node.GetNodes and node:GetNodes() or node.nodes or {}) do
            local data = child.GetData and child:GetData() or child.data or {}
            local cat = data.categoryInfo or category
            local info = data.recipeInfo
            if not data.categoryInfo and info and info.recipeID and info.name and not seen[info.recipeID] then
                local name = cat and cat.name or "Misc."
                -- The native Favorites branch can repeat recipes from their actual category.
                if not (cat and (cat.isFavorites or name == (FAVORITES or "Favorites"))) then
                    local key = cat and (cat.categoryID or name) or "misc"
                    local group = byKey[key]
                    if not group then
                        local label = name:gsub(" Enchants$", ""):gsub("^Two%-Handed Weapon$", "Two-Handed")
                        label = shortLabels[label] or label
                        group = {key = key, label = label, fullName = name:gsub("^Amulet%f[%A]", "Neck"), icon = slots[label] or info.icon}
                        byKey[key] = group
                        groups[#groups + 1] = group
                    end
                    local short = info.name:match("^Enchant .- %- (.+)$") or info.name
                    recipes[#recipes + 1] = {info = info, label = short, group = group}
                    seen[info.recipeID] = true
                end
            end
            visit(child, cat)
        end
    end
    visit(root)
    table.sort(groups, function(a, b) return a.label < b.label end)
    table.sort(recipes, function(a, b)
        if a.label == b.label then return a.info.recipeID < b.info.recipeID end
        return a.label < b.label
    end)
    table.insert(groups, 1, {key = "all", label = "All Recipes", icon = "INV_Misc_Book_09"})
    table.insert(groups, 1, {key = "fav", label = "Favorites", icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"})
    return groups, recipes
end
