local _, DQT = ...

DQT.pickupRouteDungeons = {}
local instanceZones = {["Dire Maul"]=true, ["Blackrock Spire"]=true, ["Stratholme"]=true,
    ["Scarlet Monastery"]=true, ["The Temple of Atal'Hakkar"]=true,
    ["Temple of Atal'Hakkar"]=true, ["Sunken Temple"]=true, ["Deadmines"]=true}
for key, dungeon in pairs(DQT.dungeons) do
    DQT.pickupRouteDungeons[key] = true
    instanceZones[dungeon.name] = true
end

local function Coordinates(location)
    local x, y = tostring(location.coordinates or ""):match("^%s*(%d+%.?%d*)%s*,%s*(%d+%.?%d*)%s*$")
    x, y = tonumber(x), tonumber(y)
    if x and y and x >= 0 and x <= 100 and y >= 0 and y <= 100 then return x, y end
end
local function StopKey(location)
    return table.concat({location.zone or "", location.name or "", location.subzone or "", location.coordinates or "", tostring(location.mapID or "")}, "|")
end
local function Distance(a, b)
    local dx, dy = a.x-b.x, a.y-b.y
    return math.sqrt(dx*dx + dy*dy)
end
-- Coordinate-space ordering only: no conversion to travel time or cross-zone distance.
local function OrderStops(stops, start, origin)
    table.sort(stops, function(a,b) return a.key < b.key end)
    local positioned, unknown = {}, {}
    for _, stop in ipairs(stops) do
        local target = stop.x and positioned or unknown
        target[#target+1] = stop
    end
    local best, current = {}, origin or start
    while #positioned > 0 do
        local choice, distance = 1, nil
        for i,stop in ipairs(positioned) do
            local value = current and Distance(current,stop) or 0
            if not distance or value < distance then choice,distance=i,value end
        end
        current=table.remove(positioned,choice)
        best[#best+1]=current
    end
    for _, stop in ipairs(unknown) do best[#best+1] = stop end
    return best
end

-- Project onto a shared continent before comparing pickups across zone borders.
-- Without a valid projection, only coordinates on the same map are comparable.
local function NearestStops(stops,player,maps)
    if not player or not maps then return stops end
    local projections={}
    local function Point(mapID,x,y)
        if not mapID or not x or not y then return end
        if projections[mapID]==nil then
            local parent=mapID
            if C_Map and type(C_Map.GetMapInfo)=="function" and type(C_Map.GetMapRectOnMap)=="function" then
                for _=1,12 do
                    local ok,info=pcall(C_Map.GetMapInfo,parent)
                    if not ok or type(info)~="table" then break end
                    if info.mapType==2 then
                        local good,l,r,t,b=pcall(C_Map.GetMapRectOnMap,mapID,parent)
                        local function Valid(v) return type(v)=="number" and v==v and v>=0 and v<=1 end
                        if good and Valid(l) and Valid(r) and Valid(t) and Valid(b) and r>l and b>t then
                            projections[mapID]={mapID=parent,left=l,top=t,width=r-l,height=b-t}
                        end
                        break
                    end
                    parent=info.parentMapID
                    if not parent then break end
                end
            end
            projections[mapID]=projections[mapID] or false
        end
        local rect=projections[mapID]
        if rect then return {mapID=rect.mapID,x=rect.left*100+x*rect.width,y=rect.top*100+y*rect.height} end
        return {mapID=mapID,x=x,y=y}
    end
    local current=Point(player.mapID,player.x,player.y)
    if not current then return stops end
    local points,used,result={},{},{}
    for i,stop in ipairs(stops) do points[i]=Point(maps:ResolveLocation(stop.location),stop.x,stop.y) end
    for _=1,#stops do
        local choice,distance,fallback
        for i,stop in ipairs(stops) do
            if not used[i] then
                fallback=fallback or i
                local point=points[i]
                if current and point and current.mapID==point.mapID then
                    local value=Distance(current,point)
                    if not distance or value<distance or (value==distance and stop.key<stops[choice].key) then
                        choice,distance=i,value
                    end
                end
            end
        end
        choice=choice or fallback
        used[choice]=true
        result[#result+1]=stops[choice]
        current=points[choice]
    end
    return result
end

local factionHubs = {
    Horde = {Orgrimmar=1, ["Thunder Bluff"]=2, Undercity=3},
    Alliance = {Ironforge=1, ["Stormwind City"]=2, Darnassus=3},
}
-- Count nearby eligible pickups only within the same zone. Percent coordinates
-- are a cluster heuristic, not comparable physical distances between zone maps.
local function StartingCluster(byZone, faction)
    local best
    for zone, stops in pairs(byZone) do
        local total = 0
        for _, stop in ipairs(stops) do total=total+#stop.quests end
        for _, anchor in ipairs(stops) do
            local count, distance = #anchor.quests, 0
            if anchor.x then
                for _, stop in ipairs(stops) do
                    if stop ~= anchor and stop.x then
                        local value = Distance(anchor,stop)
                        if value <= 10 then count=count+#stop.quests; distance=distance+value*#stop.quests end
                    end
                end
            end
            local candidate = {zone=zone,stop=anchor,count=count,total=total,positioned=anchor.x and 1 or 0,
                hub=(factionHubs[faction] or {})[zone] or 99,distance=distance/count}
            local better = not best
            if best then
                if candidate.count ~= best.count then better=candidate.count>best.count
                elseif candidate.total ~= best.total then better=candidate.total>best.total
                elseif candidate.positioned ~= best.positioned then better=candidate.positioned>best.positioned
                elseif candidate.hub ~= best.hub then better=candidate.hub<best.hub
                elseif zone ~= best.zone then better=zone<best.zone
                elseif candidate.distance ~= best.distance then better=candidate.distance<best.distance
                else better=anchor.key<best.stop.key end
            end
            if better then best=candidate end
        end
    end
    return best
end

function DQT:GetDungeonPickupRoute(key, startZone, context)
    context = context or self:PrepareQuestScan(self:GetPlayerContext())
    local keys = type(key)=="table" and key or {key}
    local dungeon = keys[1] and self:GetDungeon(keys[1])
    local combined = #keys>1
    local result = {key=not combined and keys[1] or nil, dungeon=dungeon, stops={}, zones={}, blocked={}, inside={}, unknown={}, progress={}, excluded=0, context=context}
    if not dungeon then return result end
    local visited, states, groups, byZone, progressSeen, filtered = {}, {}, {}, {}, {}, {}
    local currentZone
    if type(GetRealZoneText) == "function" then
        local ok,zone=pcall(GetRealZoneText)
        if ok and type(zone)=="string" then currentZone=zone end
    end
    if currentZone == "Stormwind" then currentZone="Stormwind City" end
    local function Location(quest)
        local location=quest.pickup or {}
        -- Alternative contacts are used only when explicitly recorded, never inferred.
        for _, candidate in ipairs(quest.pickupAlternatives or {}) do
            if candidate.zone==currentZone and (not candidate.faction or candidate.faction==context.faction)
                and type(candidate.name)=="string" then return candidate end
        end
        return location
    end
    local function State(id, quest)
        if not states[id] then
            local state, reason = self:GetQuestState(id, quest, context)
            states[id] = {state=state, reason=reason}
        end
        return states[id]
    end
    local function Add(id, preparation, depth, sourceDungeon)
        if depth > 64 then return end
        local quest = self:GetQuest(id)
        if not quest then return end
        local status = State(id, quest)
        if status.state == "active" or status.state == "ready" then
            if preparation and not progressSeen[id] then
                progressSeen[id]=true
                local entry={questID=id,quest=quest,state=status.state,location=quest.turnIn,notes="",
                    reason=status.state=="ready" and "Turn in this prerequisite before picking up the next step." or "Finish this prerequisite's objectives, then turn it in before the next step."}
                if status.state=="ready" and quest.turnIn then
                    local x,y=Coordinates(quest.turnIn)
                    entry.stop={kind="turnIn",key="prerequisite:"..id,location=quest.turnIn,quests={{questID=id,quest=quest}},x=x,y=y}
                end
                result.progress[#result.progress+1]=entry
            end
            return
        end
        if visited[id] or status.state == "completed" then return end
        if status.state == "unavailable" then visited[id]=true; result.excluded=result.excluded+1; return end
        if not preparation and ((not self:GetOption("pickups.includeGray") and self:IsQuestGray(quest,context))
            or (not self:GetOption("pickups.includeBreadcrumbs") and quest.breadcrumbOnly)
            or (not self:GetOption("pickups.includeClass") and quest.classes)) then
            if not filtered[id] then filtered[id]=true; result.excluded=result.excluded+1 end
            return
        end
        if filtered[id] then filtered[id]=nil; result.excluded=result.excluded-1 end
        visited[id] = true
        local entry = {questID=id, quest=quest, preparation=preparation, reason=status.reason}
        local notes = {}
        for _, prerequisite in ipairs(quest.prerequisites or {}) do
            if not self:IsPrerequisiteSatisfied(prerequisite, context) and prerequisite.questID then
                local parent = self:GetQuest(prerequisite.questID)
                if parent and not prerequisite.anyOf and prerequisite.relationship=="required" then Add(prerequisite.questID, true, depth+1, sourceDungeon) end
                notes[#notes+1] = prerequisite.note or ("Complete " .. (parent and parent.name or self:GetQuestDisplayName(prerequisite.questID)))
            elseif prerequisite.note then
                notes[#notes+1] = prerequisite.note
            end
        end
        entry.notes = self:FormatQuestReferences(table.concat(notes, " "))
        if status.state == "locked" then result.blocked[#result.blocked+1]=entry; return end
        local location = Location(quest)
        local pickupType = self:GetQuestPickupType(quest)
        local dungeonLocation = instanceZones[location.zone] or (location.zone and location.zone:find("Scarlet Monastery",1,true))
        if pickupType == "drop" or dungeonLocation then result.inside[#result.inside+1]=entry; return end
        local description=string.lower((location.zone or "").." "..(location.name or ""))
        if not location.zone or not location.name or description:find("unknown",1,true) or description:find("awaiting verification",1,true) then
            result.unknown[#result.unknown+1]=entry; return
        end
        local stopKey = StopKey(location)
        local stop = groups[stopKey]
        if not stop then
            local x,y = Coordinates(location)
            stop = {key=stopKey, location=location, quests={}, x=x, y=y,provisional=sourceDungeon.provisionalData}
            groups[stopKey] = stop
            byZone[location.zone] = byZone[location.zone] or {}
            byZone[location.zone][#byZone[location.zone]+1] = stop
        end
        stop.provisional = stop.provisional or sourceDungeon.provisionalData
        stop.quests[#stop.quests+1] = entry
    end
    for index, dungeonKey in ipairs(keys) do
        local selected = self.pickupRouteDungeons[dungeonKey] and (index==1 and dungeon or self:GetDungeon(dungeonKey))
        if selected then
            for _, id in ipairs(selected.quests or {}) do Add(id, false, 0, selected) end
        end
    end
    for zone in pairs(byZone) do result.zones[#result.zones+1] = zone end
    table.sort(result.zones)
    local manual = startZone and byZone[startZone] ~= nil
    local player=self:GetOption("pickups.usePlayerPosition") and self.PickupMap and self.PickupMap:GetPlayerPosition()
    local localStart=not manual and currentZone and byZone[currentZone] ~= nil
    local cluster=StartingCluster(localStart and {[currentZone]=byZone[currentZone]} or byZone,context.faction)
    if not manual then
        startZone=localStart and currentZone or (cluster and cluster.zone)
    end
    result.startZone = startZone
    result.automaticStart = not manual
    result.startReason = manual and "Manually selected starting zone." or (cluster and ("Suggested from " .. cluster.count .. " nearby missing pickups for " .. (context.faction or "your character") .. ". Same-zone coordinate heuristic; not a travel-time estimate.") or "No eligible pickup stops.")
    if not manual then
        result.startReason=localStart and "Starting in your current zone. Stops within the zone use recorded coordinates, not your exact position."
            or "No eligible pickups in your current zone, or zone unavailable. Starting with the largest nearby missing-pickup cluster; cross-zone travel is not optimized."
    end
    for i, zone in ipairs(result.zones) do
        if zone == startZone then table.remove(result.zones,i); table.insert(result.zones,1,zone); break end
    end
    local travelContext=self.Travel and self.Travel:Context(context.faction,context.class)
    local orderingContext=travelContext and self.Travel:ForkContext(travelContext)
    local pickupOrigin=currentZone
    if travelContext then
        result.readyReturns=self.Travel:ReadyReturns(result.progress,currentZone,orderingContext)
        local last=result.readyReturns[#result.readyReturns]
        if last then
            pickupOrigin=last.location.zone
            local mapID=self.PickupMap and self.PickupMap:ResolveLocation(last.location)
            player=last.x and mapID and {x=last.x,y=last.y,mapID=mapID} or nil
        end
    end
    if travelContext and (travelContext.flights or travelContext.transports or travelContext.hearth) then
        result.zones=self.Travel:OrderZones(result.zones,startZone,manual and startZone or pickupOrigin,orderingContext)
        if #result.zones>0 then startZone=result.zones[1]; result.startZone=startZone end
    end
    if not combined and self:GetOption("pickups.finishAtEntrance") then
        local location=dungeon.entrance or {name=dungeon.name.." entrance (location unverified)",zone=dungeon.location or "Unknown entrance"}
        local x,y=Coordinates(location)
        result.destination={kind="entrance",key="entrance:"..keys[1],location=location,quests={},x=x,y=y,provisional=not location.verifiedForever}
        -- Visit the entrance after pickups; it must not change nearest-pickup priority.
    end
    for _, zone in ipairs(result.zones) do
        local anchor = not manual and cluster and zone==cluster.zone and cluster.stop.x and cluster.stop or nil
        local spaces,spaceKeys={},{}
        for _,stop in ipairs(byZone[zone]) do
            local space=tostring(stop.location.mapID or "zone")
            if not spaces[space] then spaces[space]={}; spaceKeys[#spaceKeys+1]=space end
            spaces[space][#spaces[space]+1]=stop
        end
        table.sort(spaceKeys)
        for _,space in ipairs(spaceKeys) do
            local stops=spaces[space]
            local mapID=player and self.PickupMap and self.PickupMap:ResolveLocation(stops[1].location)
            local origin=not manual and zone==startZone and player and mapID==player.mapID and player or nil
            local fixed=not origin and anchor and (anchor.location.mapID or "zone")== (stops[1].location.mapID or "zone") and anchor or nil
            for _,stop in ipairs(OrderStops(stops,fixed,origin)) do result.stops[#result.stops+1]=stop end
            if origin then result.startReason=(result.readyReturns and #result.readyReturns>0 and "Starting after the ready prerequisite returns. " or "Starting from your current map position. ").."Recorded coordinates suggest the order; terrain and travel times are not modeled." end
        end
    end
    if not manual and player and #result.stops>0 then
        result.stops=NearestStops(result.stops,player,self.PickupMap)
        local seen={}
        result.zones={}
        for _,stop in ipairs(result.stops) do
            local zone=stop.location.zone
            if not seen[zone] then seen[zone]=true; result.zones[#result.zones+1]=zone end
        end
        result.startZone=result.zones[1]
        result.startReason=(result.readyReturns and #result.readyReturns>0 and "Starting after the ready prerequisite returns. " or "Starting from your current map position. ")
            .."Always choosing the nearest remaining positioned pickup on comparable maps. Distances are approximate; terrain and travel times are not modeled."
    end
    for _, list in ipairs({result.blocked,result.inside,result.unknown,result.progress}) do
        table.sort(list,function(a,b) return a.questID < b.questID end)
    end
    if travelContext then
        result.itinerary=self.Travel:BuildItinerary(result,currentZone,travelContext)
        result.futureSteps=self.Travel:FutureSteps(result,context)
    end
    return result
end
