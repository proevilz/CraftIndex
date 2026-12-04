local _, Index = ...
local T = C_TradeSkillUI
local page, list, box, panel, state, groups, recipes, categoryPane, recipePane, empty, slotHeading
local profession, searching, queued, restore, searchOffset
local refresh, schedule
local hookedProfitList
local canvas

local function texture(parent, layer, r, g, b, a)
    local t = parent:CreateTexture(nil, layer)
    t:SetColorTexture(r, g, b, a)
    t:SetAllPoints()
    return t
end

local function skin(parent, name, layer)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    t:SetTexture("Interface\\AddOns\\CraftIndex\\Media\\" .. name)
    t:SetAllPoints()
    return t
end

-- Cells in the slot artwork, ordered left to right in four columns.
local slotArt = {
    fav = 0, all = 1, Boots = 2, Bracer = 3, Bracers = 3, Chest = 4,
    Cloak = 5, Glove = 6, Gloves = 6, Neck = 7, Amulet = 7,
    Weapon = 8, ["Two-Handed"] = 9,
}

local function setSlotIcon(texture, entry)
    local cell = slotArt[entry.key] or slotArt[entry.label]
    if cell then
        texture:SetTexture("Interface\\AddOns\\CraftIndex\\Media\\Slots")
        local column, line = cell % 4, math.floor(cell / 4)
        texture:SetTexCoord(column / 4, (column + 1) / 4, line / 4, (line + 1) / 4)
    else
        local icon = entry.icon or "INV_Scroll_03"
        if type(icon) == "string" and not icon:find("\\", 1, true) then
            icon = "Interface\\Icons\\" .. icon
        end
        texture:SetTexture(icon)
        texture:SetTexCoord(.08, .92, .08, .92)
    end
end

local function label(parent)
    local s = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    s:SetFont("Interface\\AddOns\\CraftIndex\\Media\\Lato-Regular.ttf", 12, "")
    s:SetTextColor(.96, .94, .90)
    s:SetShadowColor(0, 0, 0, .75)
    s:SetShadowOffset(1, -1)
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
    local side = p == categoryPane
    row:SetHeight(side and p.step-2 or p.step)
    if side then
        skin(row, "Button")
    else
        local rule = row:CreateTexture(nil, "BACKGROUND")
        rule:SetColorTexture(.45,.35,.24,.22)
        rule:SetHeight(1)
        rule:SetPoint("BOTTOMLEFT", 2,0)
        rule:SetPoint("BOTTOMRIGHT", -2,0)
    end
    row.selection = skin(row, side and "Selected" or "RecipeSelected", "BORDER")
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.name = label(row)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(20, 20)
    row.icon:SetPoint("LEFT", 7, 0)
    row.detail = label(row)
    row.detail:SetTextColor(.93,.91,.87)
    row.detail:SetPoint("RIGHT", -1, 0)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", click)
    row:SetScript("OnEnter", function(self)
        if not self.entry then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.entry.info and self.entry.info.name or self.entry.fullName or self.entry.label)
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
    local inset = maximum > 0 and 6 or 1
    local showSlots = p == recipePane and (activeKey() == "all" or activeKey() == "fav")
    local slotWidth = showSlots and math.max(60, math.floor((p:GetWidth()-inset)*.35)) or 0
    if showSlots and slotHeading then
        slotHeading:SetPoint("BOTTOMLEFT", p, "TOPRIGHT", -inset-slotWidth-1, 6)
    end
    local current = page.SchematicForm:GetRecipeInfo()
    for i = 1, math.max(count, #p.rows) do
        local e = i <= count and p.items[pos+i]
        local row = p.rows[i]
        if e then
            if not row then row = newRow(p, i) p.rows[i] = row end
            local side = p == categoryPane
            row:SetPoint("RIGHT", -inset, 0)
            row.entry = e
            row.icon:SetShown(side)
            if side then
                setSlotIcon(row.icon, e)
            end
            row.name:SetPoint("LEFT", side and 32 or 11, 0)
            row.name:SetPoint("RIGHT", side and -6 or -slotWidth-3, 0)
            row.name:SetText(e.label)
            row.detail:SetWidth(math.max(1,slotWidth))
            row.detail:SetText(slotWidth > 0 and e.group.label or "")
            row.selection:SetShown(side and e.key == activeKey() or
                (e.info and current and e.info.recipeID == current.recipeID) or false)
            row:Show()
        elseif row then row.entry = nil row:Hide() end
    end
end

local function makePane(step)
    local p = CreateFrame("Frame", nil, canvas)
    p.step, p.rows = step, {}
    local bar = CreateFrame("Slider", nil, p)
    p.bar = bar
    bar:SetOrientation("VERTICAL")
    bar:SetPoint("TOPRIGHT", -1,-4)
    bar:SetPoint("BOTTOMRIGHT", -1,4)
    bar:SetWidth(4)
    texture(bar, "BACKGROUND", .15,.12,.09,1)
    local thumb = bar:CreateTexture(nil, "ARTWORK")
    thumb:SetSize(4,16)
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
    slotHeading:SetShown(key == "all" or key == "fav")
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
    texture(panel, "BACKGROUND", .046,.033,.021,1)
    -- The native scroll arrows project past the track. Cover their hit area while
    -- our index is visible, without changing the scrollbar used by the stock list.
    canvas = CreateFrame("Frame", nil, panel)
    if list.ScrollBar then
        local cover = CreateFrame("Frame", nil, panel)
        cover:SetPoint("TOPLEFT", list.ScrollBar, "TOPLEFT", -4, 0)
        cover:SetPoint("BOTTOMRIGHT", list.ScrollBar, "BOTTOMRIGHT", 6, 0)
        cover:SetFrameLevel(math.max(panel:GetFrameLevel(), list.ScrollBar:GetFrameLevel() + 2))
        cover:EnableMouse(true)
        texture(cover, "BACKGROUND", .046,.033,.021,1)
        canvas:SetFrameLevel(cover:GetFrameLevel() + 1)
    end
    -- Reference geometry is measured in a 314-wide recipe browser.
    -- Scale the whole canvas together so font, icon, row and gutter ratios stay consistent.
    canvas:SetAllPoints(panel)
    local function fitCanvas()
        local width = panel:GetWidth()
        if width > 0 then canvas:SetScale(width / 314) end
    end
    fitCanvas()
    panel:HookScript("OnSizeChanged", fitCanvas)
    categoryPane = makePane(30)
    categoryPane:SetPoint("TOPLEFT", 2,-2)
    categoryPane:SetPoint("BOTTOMLEFT", 2,1)
    categoryPane:SetWidth(112)
    recipePane = makePane(23.5)
    recipePane:SetPoint("TOPLEFT", categoryPane, "TOPRIGHT", 5,-26)
    recipePane:SetPoint("BOTTOMRIGHT", -1,1)
    skin(categoryPane, "Panel")
    skin(recipePane, "Panel")
    local header = canvas:CreateTexture(nil, "BACKGROUND", nil, 1)
    header:SetTexture("Interface\\AddOns\\CraftIndex\\Media\\Header")
    header:SetPoint("BOTTOMLEFT", recipePane,"TOPLEFT")
    header:SetPoint("BOTTOMRIGHT", recipePane,"TOPRIGHT")
    header:SetHeight(26)
    local function heading(p, title)
        local s = label(canvas)
        s:SetTextColor(1,.82,.34)
        s:SetPoint("BOTTOMLEFT", p,"TOPLEFT",12,6)
        s:SetText(title)
        return s
    end
    heading(recipePane, "Recipe")
    slotHeading = heading(recipePane, "Slot")
    slotHeading:ClearAllPoints()
    empty = label(recipePane)
    empty:SetPoint("TOPLEFT", 3,-5)
    empty:SetText("No recipes")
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
