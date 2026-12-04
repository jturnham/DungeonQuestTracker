local ui = DQT.UI
local originalGetQuest = DQT.GetQuest
local chain = {
    [900001] = {name="Initial quest"},
    [900002] = {name="First follow-up", followUpOf=900001},
    [900003] = {name="Second follow-up", followUpOf=900002},
    [900004] = {name="Unrelated quest"},
}
DQT.GetQuest = function(self, id) return chain[id] or originalGetQuest(self, id) end
local function Entry(id) return {questID=id, quest=chain[id], state="missing"} end
local input = {Entry(900001), Entry(900004), Entry(900003), Entry(900002)}
local grouped = ui:GroupChecklistQuests(input)
assert(grouped[1].questID == 900001 and grouped[2].questID == 900002 and grouped[3].questID == 900003 and grouped[4].questID == 900004, "Chains render together in prerequisite order")
assert(grouped[3].chainDepth == 2 and grouped[3].visibleParent == 900002, "Follow-up nesting")
assert(input[2].questID == 900004 and not input[1].chainDepth, "Grouping does not mutate source status")
local filtered = ui:GroupChecklistQuests({Entry(900003), Entry(900004)})
assert(filtered[1].chainRoot == 900001 and not filtered[1].visibleParent, "Filtered ancestors retain chain identity")
local oldChains, oldExpanded, oldCompact = ui.expandedChains, ui.expandedQuests, ui.IsCompact
ui.expandedChains, ui.expandedQuests = {}, {}
local status={key="ragefire-chasm",dungeon=DQT.dungeons["ragefire-chasm"],quests=input,counts={missing=4}}
input[3].state="ready"
ui:ShowDungeon(status)
local rows=ui.frame.rows
assert(rows[1]:IsShown() and not rows[2]:IsShown() and not rows[3]:IsShown() and rows[4]:IsShown(),"Chains start collapsed without hiding unrelated quests")
assert(rows[1].title:GetText():find("2 follow-ups; 1 ready",1,true),"Collapsed parent advertises hidden ready follow-ups")
rows[1].scripts.OnClick(rows[1])
assert(rows[2]:IsShown() and rows[3]:IsShown(),"Opening a parent reveals the full chain in one click")
rows[2].scripts.OnClick(rows[2])
assert(not rows[3]:IsShown(),"Nested branches can be collapsed independently")
rows[1].scripts.OnClick(rows[1])
assert(not rows[2]:IsShown() and not rows[3]:IsShown(),"Closing a parent hides its whole subtree")
rows[1].scripts.OnClick(rows[1])
assert(not rows[3]:IsShown(),"Reopening a parent preserves nested collapse state")
rows[2].scripts.OnClick(rows[2])
assert(rows[3]:IsShown(),"Nested branches can be reopened independently")
ui:RenderChecklist(status)
assert(rows[3]:IsShown(),"Quest refresh preserves chain expansion")
ui.IsCompact=function() return true end
ui:RenderChecklist(status)
rows[1].scripts.OnClick(rows[1])
assert(not rows[2]:IsShown() and not rows[3]:IsShown(),"Compact parent clicks also collapse the chain")
rows[1].scripts.OnClick(rows[1])
assert(rows[3]:IsShown(),"Compact parent clicks reopen the chain")
ui:ShowDungeon({key=status.key,dungeon=status.dungeon,quests={Entry(900003)},counts={missing=1}})
assert(rows[1]:IsShown(),"A filtered-out ancestor cannot hide the remaining follow-up")
ui.expandedChains, ui.expandedQuests, ui.IsCompact = oldChains, oldExpanded, oldCompact
chain[900001].followUpOf = 900003
assert(#ui:GroupChecklistQuests(input) == 4, "Malformed cycles do not hang or lose rows")
DQT.GetQuest = originalGetQuest
local oldDB = DQT.db
DQT.db = {filters={ignoreGrayChecklist=false, ignoreRedChecklist=false, hideGrayDungeons=false, hideRedDungeons=false}}
local originalShouldShowDungeon = DQT.ShouldShowDungeon
DQT.ShouldShowDungeon = function() return false end
ui.searchText = "  BLACKROCK  "
ui:ShowDungeonList()
local blackrockCount = 0
for _, card in ipairs(ui.frame.dungeonCards) do
    if card:IsShown() then
        assert(string.find(string.lower(card.name.text), "blackrock", 1, true), "Search only shows matching dungeons")
        blackrockCount = blackrockCount + 1
    end
end
assert(blackrockCount == 3, "Search bypasses filters for Depths and both Spires")
assert(DQT.db.filters.hideRedDungeons == false, "Search does not change saved filters")
ui.searchText = "   "
ui:ShowDungeonList()
assert(ui.frame.listEmpty:IsShown(), "Whitespace search restores visibility filters")
ui.searchText = ""
ui:ShowDungeonList()
assert(ui.frame.listEmpty:IsShown(), "Clearing search restores visibility filters")
DQT.ShouldShowDungeon = originalShouldShowDungeon
ui.searchText = "  wAiLiNg  "
ui:ShowDungeonList()
assert(ui.frame.dungeonCards[1].name.text == "Wailing Caverns", "Case-insensitive search")
assert(not ui.frame.dungeonCards[2]:IsShown(), "Search hides pooled cards")
ui.searchText = "no such dungeon"
ui:ShowDungeonList()
assert(ui.frame.listEmpty:IsShown(), "Search empty state")
ui.searchText = ""
ui:ShowDungeonList()
assert(not ui.frame.listEmpty:IsShown(), "Clearing search removes empty state")
ui.frame.dungeonScroll:SetVerticalScroll(120)
ui:RefreshCurrentDungeon()
assert(ui.frame.dungeonScroll:GetVerticalScroll() == 120, "List refresh preserves scroll")
local card = ui.frame.dungeonCards[1]
local dungeonKey
for key, dungeon in pairs(DQT.dungeons) do
    if dungeon.name == card.name.text then dungeonKey = key end
end
local originalName = DQT.dungeons[dungeonKey].name
DQT.dungeons[dungeonKey].name = string.rep("Long dungeon name ", 100)
ui:ShowDungeonList()
assert(ui.frame.dungeonCards[1]:GetHeight() > 124, "Long card expands")
DQT.dungeons[dungeonKey].name = originalName
local originalPlanner = DQT.GetGlobalTurnInPriority
DQT.GetGlobalTurnInPriority = function()
    local quests = {}
    for i = 1, 12 do
        quests[i] = { quest = { name = string.rep("Long quest name ", 100), turnIn = {name = "NPC", zone = "Zone"} }, effectiveXp = 100 }
    end
    return { quests = quests, context = {}, xpToLevel = 0 }
end
ui:ShowTurnIns()
assert(ui.frame.turnInRows[1]:GetHeight() > 56, "Long turn-in expands")
ui.frame.turnInScroll:SetVerticalScroll(100)
ui:RefreshCurrentDungeon()
assert(ui.frame.turnInScroll:GetVerticalScroll() == 100, "Turn-in refresh preserves scroll")
DQT.GetGlobalTurnInPriority = originalPlanner
ui:ShowDungeonList()
local oldDisplay = DQT.db.display
DQT.db.display = {}
for _, compact in ipairs({false, true}) do
    DQT.db.display.compact = compact
    ui:ShowDungeonList()
    local card = ui.frame.dungeonCards[1]
    assert(card.pickupTrack:IsShown(), "Dungeon card exposes the tracker in both layouts")
    card.pickupTrack.scripts.OnClick()
    assert(DQT.PickupMap.trackedKey == card.dungeonKey and ui.currentView == "list",
        "Card action tracks the selected dungeon while keeping the list open")
    local second = ui.frame.dungeonCards[2]
    second.pickupTrack.scripts.OnClick()
    assert(card.pickupTrack:GetChecked() and second.pickupTrack:GetChecked()
        and DQT.PickupMap.tracker.title:GetText():find("2 dungeons",1,true), "Both selections remain active")
    card.pickupTrack.scripts.OnClick()
    assert(not card.pickupTrack:GetChecked() and DQT.PickupMap.trackedKey == second.dungeonKey,
        "Removing a dungeon keeps the other selection active")
    second.pickupTrack.scripts.OnClick()
    assert(not DQT.PickupMap.trackedKey, "Removing the last selection stops tracking")
end
DQT.db.display = oldDisplay
print("Passed UI: search, pooled cards, empty states, long text and refresh scroll preservation.")
DQT.db = oldDB
