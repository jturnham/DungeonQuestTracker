local _, DQT = ...

DQT.UI = DQT.UI or {}
local UI = DQT.UI
local L=DQT.L

local stateColors = {
    completed = "|cff55ff55"..L["Completed"].."|r",
    ready = "|cff00ccff"..L["Ready"].."|r",
    active = "|cffffff55"..L["In Progress"].."|r",
    missing = "|cffff9955"..L["Missing"].."|r",
    locked = "|cffaaaaaa"..L["Locked"].."|r",
    unavailable = "|cff777777"..L["Unavailable"].."|r",
}

local collapsedHeight = 32
local expandedHeight = 104
local rowGap = 8
local contentWidth = 690
local viewportHeight = 470
local stateIcons = {
    completed = "Interface\\RaidFrame\\ReadyCheck-Ready",
    ready = "Interface\\GossipFrame\\ActiveQuestIcon",
    active = "Interface\\Icons\\INV_Misc_Book_09",
    missing = "Interface\\GossipFrame\\AvailableQuestIcon",
    locked = "Interface\\Icons\\INV_Misc_Lockbox_01",
    unavailable = "Interface\\RaidFrame\\ReadyCheck-NotReady",
}

local function AddTooltip(widget, title, body)
    widget:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(type(title) == "function" and title() or (title and L[title]))
        local text = type(body) == "function" and body() or body
        if text and text ~= "" then GameTooltip:AddLine(type(body)=="function" and text or L[text], 1, 1, 1, true) end
        GameTooltip:Show()
    end)
    widget:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end
UI.AddTooltip = AddTooltip

local function WrapText(text)
    if text.SetWordWrap then text:SetWordWrap(true) end
    if text.SetNonSpaceWrap then text:SetNonSpaceWrap(true) end
end

local function CreateButton(parent, text, width)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width or 120, 24)
    button:SetText(L[text])
    return button
end

local function FormatLocation(location)
    if not location then return "Unknown" end
    local parts = { location.name or "Unknown", location.zone or "Unknown zone" }
    if location.subzone then table.insert(parts, location.subzone) end
    if location.coordinates then table.insert(parts, location.coordinates) end
    return table.concat(parts, ", ")
end

local function QuestIsExpanded(questID)
    UI.expandedQuests = UI.expandedQuests or {}
    return UI.expandedQuests[questID] == true
end

local function ApplyCardBackdrop(frame)
    frame.bg = frame:CreateTexture(nil, "BACKGROUND")
    frame.bg:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    frame.bg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    frame.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    frame.bg:SetVertexColor(0.05, 0.05, 0.05, 0.92)

    frame.borderTop = frame:CreateTexture(nil, "OVERLAY")
    frame.borderTop:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    frame.borderTop:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    frame.borderTop:SetHeight(1)
    frame.borderTop:SetTexture("Interface\\Buttons\\WHITE8X8")
    frame.borderTop:SetVertexColor(0.45, 0.38, 0.24, 0.95)

    frame.borderBottom = frame:CreateTexture(nil, "OVERLAY")
    frame.borderBottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    frame.borderBottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    frame.borderBottom:SetHeight(1)
    frame.borderBottom:SetTexture("Interface\\Buttons\\WHITE8X8")
    frame.borderBottom:SetVertexColor(0.45, 0.38, 0.24, 0.95)

    frame.borderLeft = frame:CreateTexture(nil, "OVERLAY")
    frame.borderLeft:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    frame.borderLeft:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    frame.borderLeft:SetWidth(1)
    frame.borderLeft:SetTexture("Interface\\Buttons\\WHITE8X8")
    frame.borderLeft:SetVertexColor(0.45, 0.38, 0.24, 0.95)

    frame.borderRight = frame:CreateTexture(nil, "OVERLAY")
    frame.borderRight:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    frame.borderRight:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    frame.borderRight:SetWidth(1)
    frame.borderRight:SetTexture("Interface\\Buttons\\WHITE8X8")
    frame.borderRight:SetVertexColor(0.45, 0.38, 0.24, 0.95)
end

local function CreateRow(parent, index)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(contentWidth, expandedHeight)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -((index - 1) * (expandedHeight + rowGap)))
    row:RegisterForClicks("LeftButtonUp")

    row.toggle = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.toggle:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -2)
    row.toggle:SetWidth(18)
    row.toggle:SetJustifyH("LEFT")

    row.status = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.icon:SetPoint("TOPLEFT", row.toggle, "TOPRIGHT", 3, 0)
    row.status:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 5, 0)
    row.status:SetWidth(88)
    row.status:SetJustifyH("LEFT")

    row.title = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.title:SetPoint("TOPLEFT", row.status, "TOPRIGHT", 10, 0)
    row.title:SetWidth(490)
    row.title:SetJustifyH("LEFT")
    WrapText(row.title)

    row.share = CreateFrame("Button", nil, row)
    row.share:SetSize(24, 24)
    row.share:SetPoint("TOPRIGHT", row, "TOPRIGHT", -4, 2)
    row.share:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
    row.share:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down")
    row.share:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    AddTooltip(row.share, "Share quest", function() return row.shareReason or "" end)

    row.detail = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.detail:SetPoint("TOPLEFT", row, "TOPLEFT", 22, -32)
    row.detail:SetWidth(contentWidth - 30)
    row.detail:SetJustifyH("LEFT")
    WrapText(row.detail)

    row.reason = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.reason:SetPoint("TOPLEFT", row.detail, "BOTTOMLEFT", 0, -6)
    row.reason:SetWidth(contentWidth - 30)
    row.reason:SetJustifyH("LEFT")
    WrapText(row.reason)

    row.party = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.party:SetPoint("TOPLEFT", row.reason, "BOTTOMLEFT", 0, -6)
    row.party:SetWidth(contentWidth - 30)
    row.party:SetJustifyH("LEFT")
    WrapText(row.party)

    AddTooltip(row, function() return row.fullTitle or "Quest" end, function() return row.tooltipText or "" end)

    return row
end

local function CreateTurnInRow(parent, index)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(690, 56)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -((index - 1) * 62))

    row.rank = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.rank:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -2)
    row.rank:SetWidth(28)
    row.rank:SetJustifyH("LEFT")

    row.title = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.title:SetPoint("TOPLEFT", row.rank, "TOPRIGHT", 10, 0)
    row.title:SetWidth(620)
    row.title:SetJustifyH("LEFT")
    WrapText(row.title)

    row.detail = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.detail:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -5)
    row.detail:SetWidth(620)
    row.detail:SetJustifyH("LEFT")
    WrapText(row.detail)
    row:EnableMouse(true)
    AddTooltip(row, function() return row.tooltipTitle or "Turn-in" end, function() return row.tooltipText or "" end)

    return row
end

local pickupTrackerIcon = "Interface\\Icons\\INV_Misc_Spyglass_03"

local function TogglePickupTracker(key)
    if not key or not DQT.pickupRouteDungeons[key] then return end
    DQT.PickupMap:ToggleTrackedDungeon(key)
end

local function CreateDungeonCard(parent, index)
    local card = CreateFrame("Button", nil, parent)
    card:SetSize(contentWidth, 124)
    card:RegisterForClicks("LeftButtonUp")
    card.pickupTrack=CreateFrame("CheckButton",nil,card)
    card.pickupTrack:SetSize(24,24)
    card.pickupTrack:SetPoint("TOPRIGHT",card,"TOPRIGHT",-4,-4)
    card.pickupTrack:SetNormalTexture(pickupTrackerIcon)
    card.pickupTrack:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
    card.pickupTrack:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD")
    card.pickupTrack:SetScript("OnClick",function() TogglePickupTracker(card.dungeonKey) end)
    AddTooltip(card.pickupTrack,"Pickup tracker",function()
        return DQT.PickupMap:IsTracking(card.dungeonKey) and "Remove this dungeon from the pickup route." or "Add this dungeon to the pickup route."
    end)
    card:SetScript("OnClick", function() if card.dungeonKey then DQT:OpenDungeon(card.dungeonKey) end end)
    ApplyCardBackdrop(card)

    card.art = card:CreateTexture(nil, "ARTWORK")
    card.art:SetPoint("TOPLEFT", card, "TOPLEFT", 4, -4)
    card.art:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -4, 4)
    card.art:SetTexCoord(0.08, 0.92, 0.15, 0.82)
    card.art:SetAlpha(0.48)

    card.shade = card:CreateTexture(nil, "BORDER")
    card.shade:SetTexture("Interface\\Buttons\\WHITE8X8")
    card.shade:SetVertexColor(0, 0, 0, 0.45)
    card.shade:SetPoint("TOPLEFT", card, "TOPLEFT", 4, -4)
    card.shade:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -4, 4)

    card.name = card:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    card.name:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -16)
    card.name:SetWidth(650)
    card.name:SetJustifyH("LEFT")
    WrapText(card.name)

    card.meta = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    card.meta:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -8)
    card.meta:SetWidth(650)
    card.meta:SetJustifyH("LEFT")
    WrapText(card.meta)

    card.summary = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    card.summary:SetPoint("TOPLEFT", card.meta, "BOTTOMLEFT", 0, -7)
    card.summary:SetWidth(650)
    card.summary:SetJustifyH("LEFT")
    WrapText(card.summary)

    card.party = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    card.party:SetPoint("TOPLEFT", card.summary, "BOTTOMLEFT", 0, -7)
    card.party:SetWidth(650)
    card.party:SetJustifyH("LEFT")
    WrapText(card.party)
    AddTooltip(card, function() return card.dungeonName or "Dungeon" end, function() return card.notes or "" end)

    return card
end

function UI:Create()
    if self.frame then return end

    local frame = CreateFrame("Frame", "DungeonQuestTrackerForeverFrame", UIParent, "BasicFrameTemplateWithInset")
    frame:SetFrameStrata("MEDIUM")
    local windowBackground = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    windowBackground:SetPoint("TOPLEFT", 4, -4)
    windowBackground:SetPoint("BOTTOMRIGHT", -4, 4)
    windowBackground:SetColorTexture(0.06, 0.06, 0.06, 1)
    if type(UISpecialFrames)=="table" then table.insert(UISpecialFrames,"DungeonQuestTrackerForeverFrame") end
    frame:SetSize(780, 620)
    frame:SetPoint("CENTER")
    frame:Hide()
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); if UI.SaveWindowPosition then UI:SaveWindowPosition() end end)

    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.title:SetPoint("LEFT", frame.TitleBg, "LEFT", 6, 0)
    frame.title:SetText(DQT.L["DungeonQuestTrackerForever"])

    frame.version = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    frame.version:SetJustifyH("RIGHT")
    frame.version:SetText("v" .. tostring(DQT.version or "0.2.0"))
    frame.optionsButton = CreateFrame("Button", nil, frame)
    frame.optionsButton:SetSize(16, 16)
    frame.optionsButton:SetNormalTexture("Interface\\Icons\\INV_Misc_Gear_01")
    frame.optionsButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    frame.optionsButton:SetScript("OnClick", function() UI:ShowOptions() end)
    AddTooltip(frame.optionsButton, "Options")
    frame.compactButton = CreateFrame("Button", nil, frame)
    frame.compactButton:SetSize(24, 24)
    if frame.CloseButton then
        frame.compactButton:SetPoint("RIGHT", frame.CloseButton, "LEFT", -2, 0)
    else
        frame.compactButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -30, -2)
    end
    frame.optionsButton:SetPoint("RIGHT", frame.compactButton, "LEFT", -6, 0)
    frame.version:SetPoint("RIGHT", frame.optionsButton, "LEFT", -8, 0)
    frame.compactButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    frame.compactButton:SetScript("OnClick", function() DQT:SetOption("display.compact", not DQT:GetOption("display.compact")) end)
    AddTooltip(frame.compactButton, function() return DQT:GetOption("display.compact") and "Switch to full mode" or "Switch to compact mode" end)

    frame.nav = CreateFrame("Frame", nil, frame)
    frame.nav:SetSize(730, 30)
    frame.nav:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -38)

    frame.primaryButton = CreateButton(frame.nav, "Dungeons", 118)
    frame.primaryButton:SetPoint("LEFT", frame.nav, "LEFT", 0, 0)
    frame.primaryButton:SetScript("OnClick", function()
        if UI.currentView == "options" then UI:CloseOptions()
        elseif UI.currentView == "travel" then UI:CloseTravelOptions()
        elseif UI.currentView == "pickups" then DQT:OpenDungeon(UI.currentDungeonKey)
        elseif UI.currentView == "list" then
            if UI.currentDungeonKey then DQT:OpenDungeon(UI.currentDungeonKey) end
        else
            UI:ShowDungeonList()
        end
    end)

    frame.turnInsButton = CreateButton(frame.nav, "Turn-ins", 118)
    frame.turnInsButton:SetPoint("LEFT", frame.primaryButton, "RIGHT", 8, 0)
    frame.turnInsButton:SetScript("OnClick", function() UI:ShowTurnIns() end)

    frame.partyButton = CreateButton(frame.nav, "Check Party", 118)
    frame.partyButton:SetPoint("LEFT", frame.turnInsButton, "RIGHT", 8, 0)
    frame.partyButton:SetScript("OnClick", function()
        if UI.currentDungeonKey then DQT:RequestPartyDungeonStatus(UI.currentDungeonKey); UI:ShowPartyReadiness(UI.currentDungeonKey) end
    end)

    frame.shareButton = CreateButton(frame.nav, "Share All", 118)
    frame.shareButton:SetPoint("LEFT", frame.partyButton, "RIGHT", 8, 0)
    frame.shareButton:SetScript("OnClick", function()
        if UI.currentDungeonKey then UI:RequestShareAll(UI.currentDungeonKey) end
    end)
    AddTooltip(frame.partyButton, "Check Party", "Requests this dungeon's quest status from party members running DQT. Checks have a five-second cooldown; responses expire after two minutes.")
    AddTooltip(frame.shareButton, "Share All", "Requests sharing of active or ready quests the client marks shareable. Requires a group; drop, object and prerequisite quests may not be shareable.")

    frame.pickupButton = CreateFrame("Button", nil, frame.nav)
    frame.pickupButton:SetSize(24, 24)
    frame.pickupButton:SetPoint("RIGHT", frame.nav, "RIGHT", -4, 0)
    frame.pickupButton:SetNormalTexture("Interface\\Icons\\INV_Misc_Map_01")
    frame.pickupButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    frame.pickupButton:SetScript("OnClick", function() UI:ShowPickups() end)
    AddTooltip(frame.pickupButton, "Pickup route", "Missing quest pickups grouped by zone and giver. Select a stop to open its zone map with numbered pickup pins where coordinates are available.")
    frame.pickupStart = CreateButton(frame.nav, "Start zone", 190)
    frame.pickupStart:SetPoint("LEFT", frame.turnInsButton, "RIGHT", 8, 0)
    frame.pickupStart:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    frame.pickupStart:SetScript("OnClick", nil)
    AddTooltip(frame.pickupStart, "Starting zone", function()
        return (UI.pickupPlan and UI.pickupPlan.startZone or "") .. "\n" .. (UI.pickupPlan and UI.pickupPlan.startReason or "") .. "\nKnown transport connections can reorder zones; unresolved legs remain explicit. Not optimized for travel time."
    end)
    local function RouteTool(field, texture, title, action)
        local button=CreateFrame("Button",nil,frame.nav)
        button:SetSize(24,24)
        button:SetNormalTexture(texture)
        button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD")
        button:SetScript("OnClick",action)
        frame[field]=button
        AddTooltip(button,title)
    end
    RouteTool("pickupNext","Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up","Focus next pickup",function() UI:FocusNextPickup() end)
    RouteTool("pickupRefresh","Interface\\Buttons\\UI-RefreshButton","Refresh pickup route",function()
        if DQT.PickupMap then DQT.PickupMap:InvalidateRoute() end
        UI:ShowPickups(true)
    end)
    RouteTool("pickupReset","Interface\\Icons\\INV_Misc_Gear_01","Reset pickup preferences",function()
        if DQT.PickupMap then DQT.PickupMap:ClearRoute() end
        DQT:ResetPickupOptions()
    end)
    RouteTool("pickupFlights","Interface\\Icons\\Ability_Mount_Wyvern_01","Flight paths",function() UI:ShowTravelOptions() end)
    RouteTool("pickupTrack",pickupTrackerIcon,"Add or remove this dungeon from the pickup route",function()
        TogglePickupTracker(UI.currentDungeonKey)
    end)

    frame.searchLabel = frame.nav:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.searchLabel:SetPoint("LEFT", frame.nav, "LEFT", 370, 0)
    frame.searchLabel:SetText(DQT.L["Search"])
    frame.search = CreateFrame("EditBox", nil, frame.nav, "InputBoxTemplate")
    frame.search:SetSize(235, 24)
    frame.search:SetPoint("LEFT", frame.searchLabel, "RIGHT", 10, 0)
    frame.search:SetAutoFocus(false)
    frame.search:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    frame.search:SetMaxLetters(100)
    frame.search:SetScript("OnTextChanged", function(self)
        UI.searchText = self:GetText() or ""
        if UI.currentView == "list" then UI:ShowDungeonList() end
    end)
    frame.search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    frame.search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    frame.clearSearch = CreateFrame("Button", nil, frame.nav, "UIPanelCloseButton")
    frame.clearSearch:SetSize(24, 24)
    frame.clearSearch:SetPoint("LEFT", frame.search, "RIGHT", 4, 0)
    frame.clearSearch:SetScript("OnClick", function() frame.search:SetText(""); frame.search:ClearFocus() end)
    AddTooltip(frame.clearSearch, "Clear search")

    frame.syncOption = CreateFrame("CheckButton", nil, frame.nav, "UICheckButtonTemplate")
    frame.syncOption:SetSize(24, 24)
    frame.syncOption:SetPoint("RIGHT", frame.nav, "RIGHT", -80, 0)
    frame.syncLabel = frame.nav:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.syncLabel:SetPoint("LEFT", frame.syncOption, "RIGHT", 2, 0)
    frame.syncLabel:SetText(DQT.L["Party sync"])
    frame.syncOption:SetScript("OnClick", function(self) DQT:SetQuestDataSync(self:GetChecked() and "on" or "off") end)
    AddTooltip(frame.syncOption, "Party quest-data sync", "Opt in to exchange missing quest records with grouped DQT users through Check Party. Party-supplied XP is not used for ranking.")

    frame.subtitle = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.subtitle:SetPoint("TOPLEFT", frame, "TOPLEFT", 22, -76)
    frame.subtitle:SetWidth(720)
    frame.subtitle:SetJustifyH("LEFT")
    WrapText(frame.subtitle)

    frame.content = CreateFrame("Frame", nil, frame)
    frame.content:SetSize(720, 470)
    frame.content:SetPoint("TOPLEFT", frame, "TOPLEFT", 24, -112)

    frame.checklistScroll = CreateFrame("ScrollFrame", "DungeonQuestTrackerForeverChecklistScrollFrame", frame, "UIPanelScrollFrameTemplate")
    frame.checklistScroll:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 0, 0)
    frame.checklistScroll:SetPoint("BOTTOMRIGHT", frame.content, "BOTTOMRIGHT", -28, 0)
    frame.checklistScroll:Hide()
    frame.checklistContent = CreateFrame("Frame", nil, frame.checklistScroll)
    frame.checklistContent:SetSize(690, 470)
    frame.checklistScroll:SetScrollChild(frame.checklistContent)

    frame.emptyMessage = frame.checklistContent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.emptyMessage:SetPoint("TOPLEFT", frame.checklistContent, "TOPLEFT", 0, -12)
    frame.emptyMessage:SetWidth(680)
    frame.emptyMessage:SetJustifyH("LEFT")
    frame.emptyMessage:Hide()

    frame.dungeonScroll = CreateFrame("ScrollFrame", "DungeonQuestTrackerForeverDungeonScrollFrame", frame, "UIPanelScrollFrameTemplate")
    frame.dungeonScroll:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 0, 0)
    frame.dungeonScroll:SetPoint("BOTTOMRIGHT", frame.content, "BOTTOMRIGHT", -28, 0)
    frame.dungeonScroll:Hide()

    frame.dungeonContent = CreateFrame("Frame", nil, frame.dungeonScroll)
    frame.dungeonContent:SetSize(contentWidth, 470)
    frame.dungeonScroll:SetScrollChild(frame.dungeonContent)

    frame.turnInScroll = CreateFrame("ScrollFrame", "DungeonQuestTrackerForeverTurnInScrollFrame", frame, "UIPanelScrollFrameTemplate")
    frame.turnInScroll:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 0, 0)
    frame.turnInScroll:SetPoint("BOTTOMRIGHT", frame.content, "BOTTOMRIGHT", -28, 0)
    frame.turnInScroll:Hide()

    frame.turnInContent = CreateFrame("Frame", nil, frame.turnInScroll)
    frame.turnInContent:SetSize(contentWidth, 470)
    frame.turnInScroll:SetScrollChild(frame.turnInContent)

    frame.listEmpty = frame.dungeonContent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.listEmpty:SetPoint("TOPLEFT", frame.dungeonContent, "TOPLEFT", 12, -20)
    frame.listEmpty:SetWidth(650)
    frame.listEmpty:SetJustifyH("LEFT")
    WrapText(frame.listEmpty)
    frame.listEmpty:Hide()

    frame.rows = {}
    frame.dungeonCards = {}
    frame.turnInRows = {}
    frame.filterSummary = CreateFrame("Button", nil, frame)
    frame.filterSummary:SetSize(690, 20)
    frame.filterSummary:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 24, 8)
    frame.filterSummary.text = frame.filterSummary:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    frame.filterSummary.text:SetAllPoints()
    frame.filterSummary.text:SetJustifyH("LEFT")
    frame.filterSummary:SetScript("OnClick", function() UI:ShowFilterReasons() end)
    AddTooltip(frame.filterSummary, function() return UI.currentView == "pickups" and "Pickup route assumptions" or "Filters" end, function()
        if UI.currentView == "pickups" then return "Pickup preferences are independent of checklist filters. Required preparation remains visible. Same-map order uses recorded coordinates; transport-aware zone order prefers fewer legs, then lower base fares. Entrances are approaches, not surveyed portals. Terrain, waiting and elapsed travel time are not modeled." end
        return DQT:GetFilterSummary()
    end)

    self.frame = frame
    if self.ApplyWindowPreferences then self:ApplyWindowPreferences(); self:RestoreWindow() end
end

function UI:IsCompact()
    return DQT:GetOption("display.compact")
end

function UI:ApplyLayout()
    local frame, compact = self.frame, self:IsCompact()
    contentWidth = compact and 430 or 610
    viewportHeight = compact and 350 or 420
    frame:SetSize(compact and 520 or 700, compact and 500 or 570)
    frame.nav:SetWidth(compact and 470 or 650)
    frame.content:SetSize(contentWidth+30, viewportHeight)
    frame.subtitle:SetWidth(contentWidth+30)
    frame.emptyMessage:SetWidth(contentWidth-10)
    frame.listEmpty:SetWidth(contentWidth-24)
    frame.filterSummary:SetWidth(contentWidth)
    for _, child in ipairs({frame.checklistContent, frame.dungeonContent, frame.turnInContent}) do child:SetWidth(contentWidth) end
    for _, button in ipairs({frame.primaryButton, frame.turnInsButton, frame.partyButton, frame.shareButton}) do button:SetWidth(100) end
    frame.searchLabel:ClearAllPoints()
    frame.searchLabel:SetPoint("LEFT", frame.nav, "LEFT", 140, 0)
    frame.search:SetWidth(compact and 215 or 275)
    local texture = DQT:GetOption("display.compact") and "UI-Panel-BiggerButton" or "UI-Panel-SmallerButton"
    frame.compactButton:SetNormalTexture("Interface\\Buttons\\" .. texture .. "-Up")
    frame.compactButton:SetPushedTexture("Interface\\Buttons\\" .. texture .. "-Down")
    if self.ApplyWindowPreferences then self:ApplyWindowPreferences() end
end

function UI:FitContent()
    local top = math.max(112, 76+self.frame.subtitle:GetStringHeight()+14)
    viewportHeight = math.max(120, self.frame:GetHeight()-top-38)
    self.frame.content:ClearAllPoints()
    self.frame.content:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 24, -top)
    self.frame.content:SetHeight(viewportHeight)
end

function UI:UpdateNav()
    if not self.frame then return end
    self:ApplyLayout()
    local listView = self.currentView == "list"
    self.frame.pickupButton:SetShown((self.currentView == "checklist" or self.currentView == "pickups") and DQT.pickupRouteDungeons[self.currentDungeonKey] == true)
    self.frame.pickupStart:SetShown(self.currentView == "pickups")
    self.frame.pickupStart:SetWidth(self:IsCompact() and 90 or 190)
    local previous=self.frame.pickupStart
    for _,button in ipairs({self.frame.pickupNext,self.frame.pickupRefresh,self.frame.pickupReset,self.frame.pickupFlights,self.frame.pickupTrack}) do
        button:ClearAllPoints()
        button:SetPoint("LEFT",previous,"RIGHT",4,0)
        button:SetShown(self.currentView=="pickups")
        previous=button
    end
    self.frame.filterSummary:SetShown(self.currentView ~= "options")
    self.frame.search:SetShown(listView)
    self.frame.searchLabel:SetShown(listView)
    self.frame.clearSearch:SetShown(listView)
    self.frame.syncOption:SetShown(listView and not self:IsCompact())
    self.frame.syncLabel:SetShown(listView and not self:IsCompact())
    self.frame.syncOption:SetChecked(DQT.db and DQT.db.partyDataSync or false)
    if not listView then self.frame.search:ClearFocus() end
    self.frame.primaryButton:ClearAllPoints()
    self.frame.turnInsButton:ClearAllPoints()
    if self.frame.partyButton then self.frame.partyButton:ClearAllPoints() end
    if self.frame.shareButton then self.frame.shareButton:ClearAllPoints() end

    if self.currentView == "list" then
        self.frame.primaryButton:Hide()
        self.frame.turnInsButton:SetPoint("LEFT", self.frame.nav, "LEFT", 0, 0)
        self.frame.turnInsButton:Enable()
        if self.frame.partyButton then self.frame.partyButton:Hide() end
        if self.frame.shareButton then self.frame.shareButton:Hide() end
    else
        self.frame.primaryButton:SetText(DQT.L["Back"])
        self.frame.primaryButton:SetPoint("LEFT", self.frame.nav, "LEFT", 0, 0)
        self.frame.primaryButton:Show()
        self.frame.primaryButton:Enable()
        self.frame.turnInsButton:SetPoint("LEFT", self.frame.primaryButton, "RIGHT", 8, 0)
        self.frame.turnInsButton:Enable()
        if self.currentView == "checklist" then
            self.frame.partyButton:SetPoint("LEFT", self.frame.turnInsButton, "RIGHT", 8, 0)
            self.frame.partyButton:Show()
            self.frame.partyButton:Enable()
            self.frame.shareButton:SetPoint("LEFT", self.frame.partyButton, "RIGHT", 8, 0)
            self.frame.shareButton:Show()
            self.frame.shareButton:Enable()
        else
            if self.frame.partyButton then self.frame.partyButton:Hide() end
            if self.frame.shareButton then self.frame.shareButton:Hide() end
        end
    end
end
function UI:ClearRows()
    if not self.frame then return end
    self.frame.content:Show()
    self.frame.checklistScroll:Hide()
    self.frame.emptyMessage:Hide()
    self.frame.listEmpty:Hide()
    if self.frame.optionsScroll then self.frame.optionsScroll:Hide() end
    if self.frame.dungeonScroll then
        self.frame.dungeonScroll:Hide()
        self.frame.dungeonScroll:SetVerticalScroll(0)
    end
    if self.frame.turnInScroll then
        self.frame.turnInScroll:Hide()
        self.frame.turnInScroll:SetVerticalScroll(0)
    end
    for _, row in ipairs(self.frame.rows) do row:Hide() end
    for _, card in ipairs(self.frame.dungeonCards) do card:Hide() end
    for _, row in ipairs(self.frame.turnInRows) do row:Hide(); row:SetScript("OnMouseUp",nil) end
    for _,row in ipairs(self.frame.travelRows or {}) do row:Hide() end
    if self.frame.hearthSettings then self.frame.hearthSettings:Hide() end
    if self.frame.clearTravelTimings then self.frame.clearTravelTimings:Hide() end
end
function UI:GroupChecklistQuests(quests)
    local groups, roots, result = {}, {}, {}
    for _, entry in ipairs(quests or {}) do
        local root, depth, visited = entry.questID, 0, {}
        local quest = entry.quest
        while quest and quest.followUpOf and not visited[root] do
            visited[root] = true
            root, depth = quest.followUpOf, depth + 1
            quest = DQT:GetQuest(root)
        end
        if not groups[root] then groups[root] = {}; roots[#roots + 1] = root end
        local copy = {}
        for key, value in pairs(entry) do copy[key] = value end
        copy.chainRoot, copy.chainDepth = root, depth
        groups[root][#groups[root] + 1] = copy
    end
    for _, root in ipairs(roots) do
        local entries = groups[root]
        local children, byID, emitted = {}, {}, {}
        for _, entry in ipairs(entries) do byID[entry.questID] = entry end
        for _, entry in ipairs(entries) do
            local parent = entry.quest.followUpOf
            local visited = {}
            while parent and not byID[parent] and not visited[parent] do
                visited[parent] = true
                local quest = DQT:GetQuest(parent)
                parent = quest and quest.followUpOf
            end
            entry.visibleParent = parent and byID[parent] and parent or nil
            if entry.visibleParent then
                children[parent] = children[parent] or {}
                children[parent][#children[parent] + 1] = entry
            end
        end
        local function Append(entry)
            if emitted[entry.questID] then return 0, 0 end
            emitted[entry.questID] = true
            result[#result + 1] = entry
            local count, ready = 0, 0
            for _, child in ipairs(children[entry.questID] or {}) do
                local descendants, childReady = Append(child)
                count = count + 1 + descendants
                ready = ready + childReady + (child.state == "ready" and 1 or 0)
            end
            entry.chainChildren, entry.chainReady = count, ready
            return count, ready
        end
        for _, entry in ipairs(entries) do if not entry.visibleParent then Append(entry) end end
        for _, entry in ipairs(entries) do Append(entry) end
    end
    return result
end

function UI:PositionChecklistRows(status)
    local y, hidden, open = 0, {}, {}
    self.expandedChains = self.expandedChains or {}
    for index, questStatus in ipairs(status.quests or {}) do
        local row = self.frame.rows[index]
        local parent = questStatus.visibleParent
        local chainOpen = self.expandedChains[questStatus.questID]
        if chainOpen == nil then chainOpen = parent ~= nil end
        open[questStatus.questID] = chainOpen
        hidden[questStatus.questID] = parent and (hidden[parent] or not open[parent]) or false
        if row and hidden[questStatus.questID] then row:Hide()
        elseif row then
            local compact = self:IsCompact()
            local branch = (questStatus.chainChildren or 0) > 0
            local title = row.checklistTitle
            if branch then
                title = title .. string.format(" (%d follow-ups%s)", questStatus.chainChildren,
                    (questStatus.chainReady or 0) > 0 and string.format("; %d ready", questStatus.chainReady) or "")
                if compact then title = (chainOpen and "- " or "+ ") .. title end
            end
            row.title:SetText(title)
            local expanded = not compact and QuestIsExpanded(questStatus.questID)
            local headerHeight = math.max(compact and 24 or collapsedHeight, row.title:GetStringHeight() + (compact and 8 or 12))
            local height = headerHeight
            row.detail:ClearAllPoints()
            row.detail:SetPoint("TOPLEFT", row, "TOPLEFT", 22, -headerHeight)
            if expanded then
                height = math.max(expandedHeight, headerHeight + row.detail:GetStringHeight() + row.reason:GetStringHeight() + row.party:GetStringHeight() + 30)
            end
            row:SetHeight(height)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", self.frame.checklistContent, "TOPLEFT", row.chainIndent or 0, -y)
            row.detail:SetShown(expanded)
            row.reason:SetShown(expanded)
            if row.party then row.party:SetShown(expanded) end
            row.toggle:SetText((branch and chainOpen or not branch and expanded) and "-" or "+")
            row:Show()
            y = y + height + (compact and 4 or rowGap)
        end
    end
    self.frame.checklistContent:SetHeight(math.max(viewportHeight, y))
    self.frame.checklistScroll:SetVerticalScroll(math.min(self.frame.checklistScroll:GetVerticalScroll(), math.max(0, y - viewportHeight)))
end

function UI:ShowDungeon(status)
    self:Create()
    if self.currentDungeonKey ~= status.key then
        self.pickupStartZone = nil
        if DQT.PickupMap then DQT.PickupMap:ClearRoute() end
    end
    self.currentDungeonKey = status.key
    self.currentView = "checklist"
    self.frame.checklistScroll:SetVerticalScroll(0)
    self:RenderChecklist(status)
end

function UI:RenderChecklist(status)
    local grouped = {}
    for key, value in pairs(status) do grouped[key] = value end
    grouped.quests = self:GroupChecklistQuests(status.quests)
    status = grouped
    self:ClearRows()
    self:UpdateNav()
    local counts = status.counts or {}
    self.frame.checklistScroll:Show()
    if #status.quests == 0 then
        local message = #(status.dungeon.quests or {}) == 0 and "No quests recorded yet." or "No quests recorded for your faction."
        if status.hidden and status.hidden > 0 then message = "No quests match your filters." end
        self.frame.emptyMessage:SetText(message .. "\n\n" .. (status.dungeon.notes or ""))
        self.frame.emptyMessage:Show()
    end
    self.frame.subtitle:SetText(string.format(
        DQT.L["%s | %s | Done %d / %d | Ready %d | Active %d | Missing %d"],
        status.dungeon.name .. (status.dungeon.provisionalData and " [Provisional]" or ""),
        status.dungeon.recommendedLevel or "unknown",
        counts.completed or 0,
        #(status.quests or {}),
        counts.ready or 0,
        counts.active or 0,
        counts.missing or 0
    ))
    if self:IsCompact() then self.frame.subtitle:SetText(status.dungeon.name .. (status.dungeon.provisionalData and " [Provisional]" or "")) end
    self:FitContent()
    self:UpdateFilterSummary(status.hidden or 0)

    for index, questStatus in ipairs(status.quests) do
        local row = self.frame.rows[index]
        if not row then
            row = CreateRow(self.frame.checklistContent, index)
            self.frame.rows[index] = row
        end

        local quest = questStatus.quest
        local statusText = stateColors[questStatus.state] or questStatus.stateReason or "Unknown"
        local prereqText = ""
        if quest.prerequisites and #quest.prerequisites > 0 then prereqText = " | Chain info available" end

        row.questID = questStatus.questID
        row.fullTitle = quest.name .. " (#" .. questStatus.questID .. ")"
        row.icon:SetTexture(stateIcons[questStatus.state] or stateIcons.missing)
        row.status:SetText(statusText)
        local compact = self:IsCompact()
        row.chainIndent = math.min(questStatus.chainDepth or 0, 3) * 16
        local width = contentWidth - row.chainIndent
        local name = quest.name
        if quest.followUpOf then
            name = "Follow-up: " .. name
            if not questStatus.visibleParent then
                local root = DQT:GetQuest(questStatus.chainRoot)
                name = (root and root.name or "Quest chain") .. " > " .. name
            end
        end
        row:SetWidth(width)
        row.detail:SetWidth(width-30)
        row.reason:SetWidth(width-30)
        row.party:SetWidth(width-30)
        row.toggle:SetShown(not compact)
        row.icon:SetShown(not compact)
        row.status:SetShown(not compact)
        row.share:SetShown(not compact)
        row.title:ClearAllPoints()
        if compact then
            row.title:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -2)
            row.title:SetWidth(width-8)
            local label=statusText:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
            row.title:SetText((statusText:match("^(|c%x%x%x%x%x%x%x%x)") or "") .. name .. " ["..label.."]|r")
        else
            row.title:SetPoint("TOPLEFT", row.status, "TOPRIGHT", 10, 0)
            row.title:SetWidth(width-200)
            row.title:SetText(string.format(DQT.L["%s (#%d)"], name, questStatus.questID))
        end
        row.checklistTitle = row.title:GetText()
        row.title:SetFontObject(DQT:GetOption("display.largeText") and "GameFontNormalLarge" or "GameFontNormal")
        row.detail:SetText("Pickup: " .. FormatLocation(quest.pickup) .. " | Turn in: " .. FormatLocation(quest.turnIn) .. prereqText)
        local chainNotes = {}
        for _, prereq in ipairs(quest.prerequisites or {}) do
            if prereq.note then table.insert(chainNotes, DQT:FormatQuestReferences(prereq.note)) end
        end
        local reason = (questStatus.stateReason or "") .. " | " .. (quest.objectives or "")
        if quest.followUpOf then
            local parent = DQT:GetQuest(quest.followUpOf)
            reason = reason .. "\nDungeon follow-up: " .. DQT:GetQuestDisplayName(quest.followUpOf) .. "."
        end
        if quest.partySupplied then reason = reason .. "\nParty supplied: " .. tostring(quest.source) .. " (v" .. tostring(quest.sourceVersion or "unknown") .. "); needs review, XP excluded."
        elseif quest.awaitingFinalVerification and not quest.detailsSourceReviewed then reason = reason .. "\nQuest requirements or contact details need verification." end
        if quest.verification and quest.verification.conflict then reason = reason .. "\nSource conflict: " .. quest.verification.conflict end
        if #chainNotes > 0 then reason = reason .. "\nChain: " .. table.concat(chainNotes, " ") end
        row.reason:SetText(reason)
        row.tooltipText = (questStatus.stateReason or "") .. "\nPickup: " .. FormatLocation(quest.pickup) .. "\nTurn in: " .. FormatLocation(quest.turnIn)
        if quest.awaitingFinalVerification and not quest.detailsSourceReviewed then row.tooltipText=row.tooltipText .. "\nQuest requirements or contact details need verification." end
        if status.dungeon.provisionalData then row.tooltipText=row.tooltipText .. "\nClassic-source quest data; Forever changes still need review." end
        if #chainNotes > 0 then row.tooltipText = row.tooltipText .. "\nChain: " .. table.concat(chainNotes, " ") end
        local canShare, shareReason = false, "Only active or ready quests can be shared."
        if questStatus.state == "active" or questStatus.state == "ready" then
            if DQT:IsGrouped() then
                canShare, shareReason = DQT:GetQuestShareState(questStatus.questID, quest.name)
            else shareReason = "Join a party before sharing quests." end
        end
        row.shareReason = shareReason
        row.share:SetEnabled(canShare)
        row.share:SetAlpha(canShare and 1 or 0.35)
        row.share:SetScript("OnClick", function()
            if not DQT:IsGrouped() then DQT:Print("Join a party before sharing quests."); return end
            local ok, result = DQT:ShareQuest(questStatus.questID, quest.name)
            DQT:Print(quest.name .. ": " .. tostring(result))
        end)
        if row.party then row.party:SetText(DQT:GetPartyQuestSummary(status.key, questStatus.questID)) end
        row:SetScript("OnClick", function()
            local branch = (questStatus.chainChildren or 0) > 0
            if branch then
                UI.expandedChains = UI.expandedChains or {}
                local chainOpen = UI.expandedChains[questStatus.questID]
                if chainOpen == nil then chainOpen = questStatus.visibleParent ~= nil end
                UI.expandedChains[questStatus.questID] = not chainOpen
            elseif UI:IsCompact() then return end
            UI.expandedQuests = UI.expandedQuests or {}
            if not UI:IsCompact() then
                UI.expandedQuests[questStatus.questID] = branch and UI.expandedChains[questStatus.questID]
                    or not branch and not UI.expandedQuests[questStatus.questID]
            end
            UI:PositionChecklistRows(status)
        end)
        row:Show()
    end

    self:PositionChecklistRows(status)
    self.frame:Show()
end

function UI:ShowTurnIns(preserveScroll)
    self:Create()
    local scroll = preserveScroll and self.frame.turnInScroll:GetVerticalScroll() or 0
    self.currentView = "turnins"
    self:UpdateNav()
    self:ClearRows()
    self:UpdateNav()
    self.frame.content:Hide()
    self.frame.turnInScroll:Show()
    self.frame.turnInScroll:SetVerticalScroll(0)
    self.frame.filterSummary.text:SetText(DQT:GetOption("filters.ignoreGrayTurnIns") and "Turn-in filter: gray quests excluded" or "Turn-in filters: none")

    local turnIns = DQT:GetGlobalTurnInPriority() or { quests = {}, context = {}, xpToLevel = 0 }
    local context = turnIns.context or {}
    self.frame.subtitle:SetText(string.format(
        DQT.L["All dungeon turn-ins | Level %s | XP %s/%s | To level %s"],
        tostring(context.level or "?"),
        tostring(context.currentXp or 0),
        tostring(context.maxXp or 0),
        tostring(turnIns.xpToLevel or 0)
    ))
    if self:IsCompact() then self.frame.subtitle:SetText("Turn-ins | Level " .. tostring(context.level or "?") .. " | To level " .. tostring(turnIns.xpToLevel or 0)) end
    self:FitContent()

    if not turnIns.quests or #turnIns.quests == 0 then
        local row = self.frame.turnInRows[1]
        if not row then
            row = CreateTurnInRow(self.frame.turnInContent, 1)
            self.frame.turnInRows[1] = row
        end
        row.rank:SetText(DQT.L["-"])
        row.title:SetText(DQT.L["No ready-to-turn-in dungeon quests detected yet."])
        row.detail:SetText("")
        row:SetWidth(contentWidth)
        row.title:SetWidth(contentWidth-50)
        row.detail:SetShown(not self:IsCompact())
        row.tooltipTitle, row.tooltipText = "No ready turn-ins", ""
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", self.frame.turnInContent, "TOPLEFT", 0, 0)
        row:SetHeight(math.max(32, row.title:GetStringHeight()+12))
        row:Show()
        self.frame.turnInContent:SetHeight(viewportHeight)
        self.frame:Show()
        return
    end

    local y = 0
    for index, item in ipairs(turnIns.quests) do
        local row = self.frame.turnInRows[index]
        if not row then
            row = CreateTurnInRow(self.frame.turnInContent, index)
            self.frame.turnInRows[index] = row
        end

        local dingText = item.dings and " | levels you" or ""
        local riskText = ""
        if item.risk == "gray-next-level" then
            riskText = " | turns gray next level"
        elseif item.risk == "green-next-level" then
            riskText = " | turns green next level"
        elseif item.risk == "lower-next-level" then
            riskText = " | lower XP next level"
        end
        row.rank:SetText(tostring(index) .. ".")
        row.title:SetText(item.quest.name .. " - " .. DQT:FormatTurnInXP(item) .. dingText .. riskText)
        if item.locationGrouped then row.title:SetText(row.title:GetText() .. " | same stop") end
        local dungeonName = item.dungeon and item.dungeon.name or "Unknown dungeon"
        local lossText = ""
        if item.xpLossOnLevel and item.xpLossOnLevel > 0 then
            lossText = " | loses " .. tostring(item.xpLossOnLevel) .. " XP after level"
        end
        row.detail:SetText("[" .. dungeonName .. "] Turn in: " .. FormatLocation(item.quest.turnIn) .. " | Quest level " .. tostring(item.quest.questLevel or "?") .. " | " .. tostring(item.currentColor or "unknown") .. " now -> " .. tostring(item.nextColor or "unknown") .. " next" .. lossText .. " | XP source " .. tostring(item.xpSource or "unknown"))
        row.tooltipTitle = item.quest.name .. " - " .. DQT:FormatTurnInXP(item) .. dingText .. riskText
        row.tooltipText = "[" .. dungeonName .. "] Turn in: " .. FormatLocation(item.quest.turnIn) .. lossText .. " | XP source " .. tostring(item.xpSource or "unknown")
        local compact = self:IsCompact()
        row:SetWidth(contentWidth)
        row.title:SetWidth(contentWidth-50)
        row.detail:SetWidth(contentWidth-50)
        row.detail:SetShown(not compact)
        if compact then row.title:SetText(item.quest.name) end
        local height = compact and math.max(24, row.title:GetStringHeight()+8) or math.max(56, row.title:GetStringHeight() + row.detail:GetStringHeight() + 17)
        row:SetHeight(height)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", self.frame.turnInContent, "TOPLEFT", 0, -y)
        y = y + height + (compact and 4 or 8)
        row:Show()
    end

    self.frame.turnInContent:SetHeight(math.max(viewportHeight, y))
    self.frame.turnInScroll:SetVerticalScroll(math.min(scroll, math.max(0, y - viewportHeight)))
    self.frame:Show()
end
function UI:ShowPickups(preserveScroll)
    if not self.currentDungeonKey or not DQT.pickupRouteDungeons[self.currentDungeonKey] then return end
    self:Create()
    local scroll = preserveScroll and self.frame.turnInScroll:GetVerticalScroll() or 0
    self.currentView = "pickups"
    self:ClearRows()
    self:UpdateNav()
    self.frame.content:Hide()
    self.frame.turnInScroll:Show()
    local plan = DQT:GetDungeonPickupRoute(self.currentDungeonKey)
    self.pickupPlan = plan
    self.frame.pickupNext:SetEnabled(#plan.stops>0 or plan.destination~=nil or (plan.readyReturns and #plan.readyReturns>0))
    if DQT.PickupMap then DQT.PickupMap:SetRoute(plan) end
    local startLabel=plan.zones[1] or "No pickup stops"
    if self:IsCompact() and #startLabel>11 then startLabel=startLabel:sub(1,8).."..." end
    self.frame.pickupStart:SetText(startLabel)
    self.frame.pickupStart:SetEnabled(false)
    self.frame.subtitle:SetText(plan.dungeon.name .. " | Pickups | Level " .. tostring(plan.context.level or "?") .. " | " .. #plan.stops .. " stops")
    self:FitContent()
    self.frame.filterSummary.text:SetText("Pickups | Suggested order" .. (plan.dungeon.provisionalData and " | Provisional" or "") .. (plan.excluded>0 and " | "..plan.excluded.." excluded" or ""))
    local entries = {}
    for i, stop in ipairs(plan.stops) do
        local names, shortNames = {}, {}
        for _, entry in ipairs(stop.quests) do
            names[#names+1] = (entry.preparation and "Preparation: " or "") .. entry.quest.name .. (entry.notes ~= "" and "\n" .. entry.notes or "")
            shortNames[#shortNames+1] = (entry.preparation and "Prep: " or "") .. entry.quest.name
        end
        entries[#entries+1] = {stop=stop, rank=tostring(i), title=FormatLocation(stop.location), compactDetail=table.concat(shortNames,"\n"), detail=table.concat(names,"\n") .. (not stop.x and "\nNo coordinates; stop order provisional." or "")}
    end
    if plan.destination then
        local stop=plan.destination
        entries[#entries+1]={stop=stop,rank="E",title="Entrance: "..FormatLocation(stop.location),compactDetail=stop.location.note or "Location unverified",
            detail=(stop.location.note or "Entrance coordinates are not recorded; this destination is text-only.").."\nTransport legs do not estimate terrain, waiting or elapsed travel time."}
    end
    for _,entry in ipairs(plan.progress) do
        entries[#entries+1]={stop=entry.stop,rank=entry.state=="ready" and "T" or "-",title=(entry.state=="ready" and "Turn in: " or "Finish: ")..entry.quest.name,
            compactDetail=FormatLocation(entry.location),detail=entry.reason.."\nReturn to: "..FormatLocation(entry.location)}
    end
    if plan.itinerary then
        local byStop,ordered={},{}
        for _,entry in ipairs(entries) do if entry.stop then byStop[entry.stop]=entry end end
        for _,step in ipairs(plan.itinerary) do
            if step.kind=="travel" then
                local detail=step.route and DQT.Travel:Describe(step.route)
                    or "No permitted recorded transport connection. Flight knowledge, walking links or transport coverage may be incomplete; arrange this leg separately."
                if step.boarding then
                    detail=step.boarding.."\n"..(step.route and detail or "Travel to the boarding point and arrange onward travel after arrival. Departure proximity uses approximate map positions.")
                end
                ordered[#ordered+1]={rank="->",title="Travel: "..step.fromZone.." -> "..step.toZone,
                    compactDetail=step.boarding or (step.route and (step.route.hops.." transport leg(s) | "..step.route.fare.." copper base") or "Unresolved connection"),detail=detail}
                for _,stop in ipairs(step.transportStops or {}) do
                    ordered[#ordered+1]={stop=stop,rank="F",title="Transport approach: "..FormatLocation(stop.location),
                        compactDetail="Observed approach, not a surveyed path",detail=(stop.location.source or "Recorded location").."\nWalk to the flight master; this marker does not establish a walkable ground path."}
                end
            elseif byStop[step.stop] then ordered[#ordered+1]=byStop[step.stop] end
        end
        for _,entry in ipairs(entries) do if not entry.stop then ordered[#ordered+1]=entry end end
        entries=ordered
    end
    for _, group in ipairs({{plan.blocked,"Blocked"},{plan.inside,"Dungeon / item pickup"},{plan.unknown,"Unknown pickup"}}) do
        for _, entry in ipairs(group[1]) do
            entries[#entries+1] = {rank="-",title=group[2] .. ": " .. entry.quest.name, compactDetail=FormatLocation(entry.quest.pickup), detail=FormatLocation(entry.quest.pickup) .. "\n" .. (entry.reason or "") .. (entry.notes ~= "" and "\n" .. entry.notes or "")}
        end
    end
    for _,entry in ipairs(plan.futureSteps or {}) do
        local verb=entry.kind=="pickup" and "Pick up" or entry.kind=="turnIn" and "Return" or "Objective"
        entries[#entries+1]={rank="?",title="Later (conditional): "..verb.." - "..entry.quest.name,
            compactDetail=entry.location and FormatLocation(entry.location) or "See quest log",
            detail=entry.condition.."\n"..(entry.location and FormatLocation(entry.location) or entry.quest.objectives or "Follow the quest log.")..(entry.location and entry.location.note and "\n"..entry.location.note or "").."\nPreview only: this step is not ready, does not unlock quests, and is excluded from next-stop guidance."}
    end
    if #entries == 0 then entries[1] = {rank="-",title=#(plan.dungeon.quests or {})==0 and "No quests recorded yet." or "No missing pickups for your character.",detail="Owned quests and excluded pickups are omitted; unrecorded data remains unknown."} end
    local y = 0
    for i, entry in ipairs(entries) do
        local row = self.frame.turnInRows[i]
        if not row then row=CreateTurnInRow(self.frame.turnInContent,i); self.frame.turnInRows[i]=row end
        row:SetWidth(contentWidth)
        row.title:SetWidth(contentWidth-50)
        row.detail:SetWidth(contentWidth-50)
        row.rank:SetText(entry.rank)
        row.title:SetText(entry.title)
        row.detail:SetText(self:IsCompact() and (entry.compactDetail or "") or entry.detail)
        row.detail:Show()
        row.tooltipTitle, row.tooltipText = entry.title, entry.detail
        row:SetScript("OnMouseUp", entry.stop and function(_,button)
            if button == "LeftButton" and DQT.PickupMap then
                local ok,reason=DQT.PickupMap:OpenStop(entry.stop)
                if not ok and DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("DQT: " .. reason) end
            end
        end or nil)
        local height = math.max(self:IsCompact() and 32 or 40,row.title:GetStringHeight()+row.detail:GetStringHeight()+(self:IsCompact() and 12 or 18))
        row:SetHeight(height)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT",self.frame.turnInContent,"TOPLEFT",0,-y)
        row:Show()
        y=y+height+(self:IsCompact() and 4 or 8)
    end
    self.frame.turnInContent:SetHeight(math.max(viewportHeight,y))
    self.frame.turnInScroll:SetVerticalScroll(math.min(scroll,math.max(0,y-viewportHeight)))
    self.frame:Show()
end

function UI:FocusNextPickup()
    if self.currentView~="pickups" then return end
    self:ShowPickups(true)
    local plan=self.pickupPlan
    local stop=plan and (plan.stops[1] or plan.destination)
    for _,step in ipairs(plan and plan.itinerary or {}) do if step.stop then stop=step.stop; break end end
    if not stop or not DQT.PickupMap then return end
    local ok,reason=DQT.PickupMap:OpenStop(stop)
    if not ok then DQT:Print(reason) end
end

function UI:RefreshCurrentDungeon()
    if not self.frame or not self.frame:IsShown() then return end
    if self.currentView == "options" then self:RefreshOptions(); return end
    if self.currentView == "travel" then self:ShowTravelOptions(); return end
    if self.currentView == "list" then self:ShowDungeonList(true); return end
    if self.currentView == "turnins" then self:ShowTurnIns(true); return end
    if self.currentView == "pickups" then self:ShowPickups(true); return end
    if not self.currentDungeonKey then return end
    local status = DQT:GetDisplayDungeonStatus(self.currentDungeonKey)
    if status then self:RenderChecklist(status) end
end

function UI:UpdatePickupSelections()
    if not self.frame then return end
    for _, card in ipairs(self.frame.dungeonCards) do
        if card:IsShown() then card.pickupTrack:SetChecked(DQT.PickupMap:IsTracking(card.dungeonKey)) end
    end
end

function UI:ShowDungeonList(preserveScroll)
    self:Create()
    local scroll = preserveScroll and self.frame.dungeonScroll:GetVerticalScroll() or 0
    self:ClearRows()
    self.currentView = "list"
    self:UpdateNav()
    self.frame.subtitle:SetText(DQT.L["Dungeons"])
    self:FitContent()
    self.frame.content:Hide()
    self.frame.dungeonScroll:Show()
    self.frame.dungeonScroll:SetVerticalScroll(0)

    local y = 0
    local cardIndex, hidden = 0, 0
    local context = DQT:PrepareQuestScan(DQT:GetPlayerContext())
    local query = string.lower(self.searchText or ""):match("^%s*(.-)%s*$")
    for _, key in ipairs(DQT:GetListDungeonKeys()) do
        local dungeon = DQT.dungeons[key]
        local matches = string.find(string.lower(dungeon.name .. " " .. key .. " " .. (dungeon.location or "")), query, 1, true)
        local status = matches and DQT:GetDisplayDungeonStatus(key, context)
        dungeon = status and status.dungeon or dungeon
        if status and (query ~= "" or DQT:ShouldShowDungeon(status, context)) and matches then
            cardIndex = cardIndex + 1
            local counts = status.counts or {}
            local card = self.frame.dungeonCards[cardIndex]
            if not card then
                card = CreateDungeonCard(self.frame.dungeonContent, cardIndex)
                self.frame.dungeonCards[cardIndex] = card
            end

            card:ClearAllPoints()
            card:SetPoint("TOPLEFT", self.frame.dungeonContent, "TOPLEFT", 0, -y)
            local art = dungeon.art or "Interface\\DialogFrame\\UI-DialogBox-Background-Dark"
            if card.artPath ~= art then card.art:SetTexture(art); card.artPath = art end
            card.dungeonKey = key
            card.pickupTrack:SetShown(DQT.pickupRouteDungeons[key] == true)
            card.pickupTrack:SetChecked(DQT.PickupMap:IsTracking(key))
            card.name:SetText(dungeon.name .. (dungeon.provisionalData and " [Provisional]" or ""))
            card.dungeonName = dungeon.name
            card.notes = dungeon.notes
            card.meta:SetText(string.format(DQT.L["Level %s | %s | %s"], tostring(dungeon.minLevel or "?"), dungeon.recommendedLevel or "unknown", dungeon.location or "location unknown"))
            card.summary:SetText(string.format(DQT.L["Ready %d | Active %d | Missing %d | Done %d / %d"], counts.ready or 0, counts.active or 0, counts.missing or 0, counts.completed or 0, #(status.quests or {})))
            if #(dungeon.quests or {}) == 0 then card.summary:SetText(DQT.L["No quests recorded yet"]) end
            card.party:SetText(DQT:GetPartyDungeonSummary(key))
            local compact = self:IsCompact()
            card:SetWidth(contentWidth)
            for _, region in ipairs({card.bg, card.art, card.shade, card.borderTop, card.borderBottom, card.borderLeft, card.borderRight, card.meta, card.summary, card.party}) do region:SetShown(not compact) end
            card.name:ClearAllPoints()
            card.name:SetPoint("TOPLEFT", card, "TOPLEFT", compact and 0 or 18, compact and -4 or -16)
            card.name:SetWidth(compact and contentWidth-48 or contentWidth-76)
            for _, region in ipairs({card.meta,card.summary,card.party}) do region:SetWidth(contentWidth-36) end
            card.name:SetFontObject(DQT:GetOption("display.largeText") and "GameFontNormalLarge" or compact and "GameFontNormal" or "GameFontNormalLarge")
            if compact then card.notes = card.meta:GetText() .. "\n" .. card.summary:GetText() .. "\n" .. card.party:GetText() .. "\n" .. (dungeon.notes or "") end
            local height = compact and math.max(28, card.name:GetStringHeight()+12) or math.max(124, card.name:GetStringHeight() + card.meta:GetStringHeight() + card.summary:GetStringHeight() + card.party:GetStringHeight() + 54)
            card:SetHeight(height)
            card:Show()
            y = y + height + (compact and 4 or 8)
        elseif matches then hidden = hidden+1
        end
    end

    self.frame.dungeonContent:SetHeight(math.max(viewportHeight, y))
    self.frame.dungeonScroll:SetVerticalScroll(math.min(scroll, math.max(0, y - viewportHeight)))
    if cardIndex == 0 then
        self.frame.listEmpty:SetText(query ~= "" and "No dungeons match your search." or "No dungeons match your filters.")
        self.frame.listEmpty:Show()
    end
    self:UpdateFilterSummary(hidden, true)
    if query ~= "" then self.frame.filterSummary.text:SetText(DQT.L["Filters: bypassed for search"]) end

    self.frame:Show()
end
function UI:Toggle()
    self:Create()
    if self.frame:IsShown() then self.frame:Hide(); return end
    self:ShowDungeonList()
end









