local _, Index = ...
local T = C_TradeSkillUI
local page, list, box, panel, state, groups, recipes, categoryPane, recipePane, empty, slotHeading
local profession, searching, queued, restore, searchOffset
local refresh, schedule
local hookedProfitList

local function texture(parent, layer, r, g, b, a)
    local t = parent:CreateTexture(nil, layer)
    t:SetColorTexture(r, g, b, a)
    t:SetAllPoints()
    return t
end

local function label(parent)
    local s = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    s:SetJustifyH("LEFT")
    s:SetWordWrap(false)
    return s
end

local function activeKey()
    return searching and "all" or state.category
end

local function offset(p)
    if p == categoryPane then return state.sidebar or 0 end
    if searching then return searchOffset or 0 end
    return state.offsets[state.category] or 0
end

local function storeOffset(p, value)
    if p == categoryPane then state.sidebar = value
    elseif searching then searchOffset = value
    else state.offsets[state.category] = value end
end

local function openRecipe(id)
    if T.IsDataSourceChanging and T.IsDataSourceChanging() then return end
    local base = T.GetBaseProfessionInfo()
    if not base or base.professionID ~= profession then return end
    local line, _, parent = T.GetTradeSkillLineForRecipe(id)
    if line ~= profession and parent ~= profession then return end
    if parent == profession and line and line ~= profession and T.GetProfessionChildSkillLineID
        and T.SetProfessionChildSkillLineID and (T.GetProfessionChildSkillLineID() or 0) == 0 then
        T.SetProfessionChildSkillLineID(line)
    end
    T.OpenRecipe(id)
end

local function click(row, mouse)
    local entry = row.entry
    if not entry or not state then return end
    if not entry.info then
        if searching and list.SearchBox then list.SearchBox:SetText("") end
        state.category = entry.key
        schedule()
        return
    end
    local id = entry.info.recipeID
    if mouse == "RightButton" then
        if entry.info.learned then
            T.SetRecipeFavorite(id, not T.IsRecipeFavorite(id))
            schedule()
        end
    elseif IsModifiedClick() then
        local link = T.GetRecipeLink(id)
        if not (link and HandleModifiedItemClick(link)) and IsModifiedClick("RECIPEWATCHTOGGLE") then
            T.SetRecipeTracked(id, not T.IsRecipeTracked(id, false), false)
        end
    else
        if not searching then state.recipe = id end
        openRecipe(id)
    end
end

local function newRow(p, i)
    local row = CreateFrame("Button", nil, p)
    row:SetPoint("TOPLEFT", 1, -(i-1)*p.step)
    row:SetPoint("RIGHT", -9, 0)
    row:SetHeight(p.step)
    row.selection = texture(row, "BACKGROUND", .75, .47, .07, .32)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.name = label(row)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(13, 13)
    row.icon:SetPoint("LEFT", 2, 0)
    row.detail = label(row)
    row.detail:SetTextColor(.69,.62,.47)
    row.detail:SetPoint("RIGHT", -1, 0)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", click)
    row:SetScript("OnEnter", function(self)
        if not self.entry then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.entry.info and self.entry.info.name or self.entry.label)
        if self.entry.info and self.entry.info.learned then
            GameTooltip:AddLine("Right-click to toggle favorite.", .8,.8,.8)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

local function draw(p)
    if not state or not p.items then return end
    local count = math.max(1, math.floor(p:GetHeight()/p.step))
    local maximum = math.max(0, #p.items - count)
    local pos = math.min(offset(p), maximum)
    p.syncing = true
    p.bar:SetMinMaxValues(0, maximum)
    p.bar:SetValue(pos)
    p.bar:SetShown(maximum > 0)
    p.syncing = false
    local current = page.SchematicForm:GetRecipeInfo()
    for i = 1, math.max(count, #p.rows) do
        local e = i <= count and p.items[pos+i]
        local row = p.rows[i]
        if e then
            if not row then row = newRow(p, i) p.rows[i] = row end
            local side = p == categoryPane
            local detailWidth = not side and activeKey() == "all" and math.floor(p:GetWidth()*.33) or 0
            row.entry = e
            row.icon:SetShown(side)
            if side then
                local icon = e.icon or "INV_Scroll_03"
                row.icon:SetTexture(icon:find("\\",1,true) and icon or "Interface\\Icons\\"..icon)
            end
            row.name:SetPoint("LEFT", side and 18 or 3, 0)
            row.name:SetPoint("RIGHT", -detailWidth-2, 0)
            row.name:SetText(e.label)
            row.detail:SetWidth(math.max(1,detailWidth))
            row.detail:SetText(detailWidth > 0 and e.group.label or "")
            row.selection:SetShown(side and e.key == activeKey() or
                (e.info and current and e.info.recipeID == current.recipeID) or false)
            row:Show()
        elseif row then row.entry = nil row:Hide() end
    end
end

local function makePane(step)
    local p = CreateFrame("Frame", nil, panel)
    p.step, p.rows = step, {}
    local bar = CreateFrame("Slider", nil, p)
    p.bar = bar
    bar:SetOrientation("VERTICAL")
    bar:SetPoint("TOPRIGHT", -1,-4)
    bar:SetPoint("BOTTOMRIGHT", -1,4)
    bar:SetWidth(7)
    texture(bar, "BACKGROUND", .15,.12,.09,1)
    local thumb = bar:CreateTexture(nil, "ARTWORK")
    thumb:SetSize(7,16)
    thumb:SetColorTexture(.55,.42,.21,1)
    bar:SetThumbTexture(thumb)
    bar:SetValueStep(1)
    bar:SetObeyStepOnDrag(true)
    bar:SetScript("OnValueChanged", function(_, v)
        if not p.syncing and state then storeOffset(p, math.floor(v+.5)) draw(p) end
    end)
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel", function(_, d) bar:SetValue(bar:GetValue()-d*3) end)
    p:SetScript("OnSizeChanged", function() draw(p) end)
    return p
end

function refresh()
    if not page:IsVisible() then return end
    local profitList = _G.CraftProfitList
    if profitList and profitList ~= hookedProfitList then
        hookedProfitList = profitList
        profitList:HookScript("OnShow", function() panel:Hide() end)
        profitList:HookScript("OnHide", schedule)
    end
    if profitList and profitList:IsShown() then
        panel:Hide()
        return
    end
    local provider = box:GetDataProvider()
    local base = T.GetBaseProfessionInfo()
    if not base or not base.professionID or not provider or not provider.GetRootNode
        or (T.IsDataSourceChanging and T.IsDataSourceChanging()) then
        panel:Hide()
        return
    end
    if profession ~= base.professionID then
        profession, restore = base.professionID, true
        CraftIndexDB[profession] = CraftIndexDB[profession] or {category="all", offsets={}}
        state = CraftIndexDB[profession]
    end
    local query = list.SearchBox and list.SearchBox:GetText() or ""
    if searching ~= (query ~= "") then searchOffset = 0 end
    searching = query ~= ""
    local root = provider:GetRootNode()
    if not root then panel:Hide() return end
    groups, recipes = Index.Build(root)
    local key, visible = activeKey(), {}
    for _, e in ipairs(recipes) do
        if key == "all" or e.group.key == key or (key == "fav" and T.IsRecipeFavorite(e.info.recipeID)) then
            visible[#visible+1] = e
        end
    end
    categoryPane.items, recipePane.items = groups, visible
    empty:SetShown(#visible == 0)
    slotHeading:SetShown(key == "all")
    panel:Show()
    draw(categoryPane)
    draw(recipePane)
    if restore and #recipes > 0 and not searching then
        restore = false
        for _, e in ipairs(visible) do
            if e.info.recipeID == state.recipe then openRecipe(state.recipe) break end
        end
    end
end

function schedule()
    if not panel or queued then return end
    queued = true
    C_Timer.After(0, function() queued = false refresh() end)
end

local function attach()
    if panel then return end
    page = ProfessionsFrame and ProfessionsFrame.CraftingPage
    list = page and page.RecipeList
    box = list and list.ScrollBox
    if not box or not page.SchematicForm then return end
    CraftIndexDB = CraftIndexDB or {}
    panel = CreateFrame("Frame", "CraftIndexPanel", list)
    panel:SetFrameLevel(box:GetFrameLevel()+10)
    panel:SetPoint("TOPLEFT", box)
    panel:SetPoint("BOTTOM", box)
    panel:SetPoint("RIGHT", list.ScrollBar or box, "RIGHT", 0, 0)
    panel:EnableMouse(true)
    texture(panel, "BACKGROUND", .055,.043,.033,1)
    categoryPane = makePane(18)
    categoryPane:SetPoint("TOPLEFT", 2,-17)
    categoryPane:SetPoint("BOTTOMLEFT", 2,1)
    categoryPane:SetWidth(75)
    recipePane = makePane(16)
    recipePane:SetPoint("TOPLEFT", categoryPane, "TOPRIGHT", 2,0)
    recipePane:SetPoint("BOTTOMRIGHT", -1,1)
    local function heading(p, title)
        local s = label(panel)
        s:SetTextColor(1,.82,.34)
        s:SetPoint("BOTTOMLEFT", p,"TOPLEFT",3,2)
        s:SetText(title)
        return s
    end
    heading(categoryPane, "Category")
    heading(recipePane, "Recipe")
    slotHeading = heading(recipePane, "Slot")
    slotHeading:ClearAllPoints()
    slotHeading:SetPoint("BOTTOMRIGHT", recipePane, "TOPRIGHT", -12,2)
    empty = label(recipePane)
    empty:SetPoint("TOPLEFT", 3,-5)
    empty:SetText("No recipes")
    categoryPane:SetWidth(math.max(63, math.min(90, panel:GetWidth()*.30)))
    panel:HookScript("OnSizeChanged", function(self)
        categoryPane:SetWidth(math.max(63, math.min(90, self:GetWidth()*.30)))
    end)
    hooksecurefunc(box, "SetDataProvider", schedule)
    hooksecurefunc(page.SchematicForm, "Init", function() if panel:IsVisible() then draw(recipePane) end end)
    if list.SearchBox then list.SearchBox:HookScript("OnTextChanged", schedule) end
    page:HookScript("OnShow", schedule)
    page:HookScript("OnHide", function() profession = nil panel:Hide() end)
    schedule()
end

local events = CreateFrame("Frame")
for _, event in ipairs({"ADDON_LOADED","TRADE_SKILL_SHOW","TRADE_SKILL_LIST_UPDATE"}) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name ~= "CraftIndex" and not name:find("Professions") then return end
    attach()
    schedule()
end)
