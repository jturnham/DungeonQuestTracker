do
    assert(DQT.quests[92432].foreverXp==650 and DQT.quests[92459].foreverXp==270,"Exact-ID published Dalaran referral rewards")
    assert(DQT.quests[92432].pickup.name=="Emissary Jacques" and DQT.quests[92432].pickup.coordinates=="48.3, 60.0","Known referral pickup is no longer unknown")
    for _,id in ipairs({96984,92458,96986,96988,96987,92489,92456,92457}) do
        assert(DQT.quests[id].detailsSourceReviewed and not DQT.quests[id].verifiedForever,"Source-reviewed details do not claim a local client observation")
    end
    assert(not DQT.quests[97287].verification.conflict and DQT.quests[97287].turnIn.zone=="Silverpine Forest","Resolved Horde follow-up is routed outside the city")
    assert(DQT.quests[95697].pickup.name=="Borstan" and DQT.quests[98823].pickup.name=="Bashana Runetotem","Reviewed contact names have no stale beta warning")
    local oldComplete,oldActive,oldContext=DQT.IsQuestComplete,DQT.IsQuestActive,DQT.GetPlayerContext
    local oldState=DQT.GetQuestState
    local done,active,ready={},{},{}
    local player={level=20,faction="Horde",class="WARRIOR",race="Orc"}
    DQT.GetPlayerContext=function() return player end
    DQT.IsQuestComplete=function(_,id) return done[id] or false end
    DQT.IsQuestActive=function(_,id) return active[id] or ready[id] or false end
    DQT.GetQuestState=function(self,id,quest,context)
        if done[id] then return "completed" end
        if ready[id] then return "ready" end
        if active[id] then return "active" end
        local availability,reason=self:GetQuestAvailability(quest,context or player)
        return availability=="available" and "missing" or availability,reason
    end
    assert(DQT:GetQuestAvailability(DQT.quests[92422],player)=="locked")
    assert(DQT:GetQuestAvailability(DQT.quests[356],player)=="available")
    assert(DQT:GetQuestAvailability(DQT.quests[99156],player)=="locked")
    done[356]=true
    assert(DQT:GetQuestAvailability(DQT.quests[99156],player)=="available")
    assert(DQT:GetQuestAvailability(DQT.quests[92422],player)=="locked","The first patrol alone does not unlock Rath'mael")
    active[99156]=true
    assert(DQT:GetQuestAvailability(DQT.quests[92422],player)=="locked","Accepting Riptear is not completing it")
    done[99156]=true
    assert(DQT:GetQuestAvailability(DQT.quests[92422],player)=="available")
    assert(DQT:GetQuestAvailability(DQT.quests[95216],player)=="locked")
    done[367],done[368],done[369]=true,true,true
    assert(DQT:GetQuestAvailability(DQT.quests[95216],player)=="locked","A New Plague is not A Recipe For Death")
    done[447]=true
    assert(DQT:GetQuestAvailability(DQT.quests[450],player)=="available")
    assert(DQT:GetQuestAvailability(DQT.quests[451],player)=="locked")
    done[450]=true
    assert(DQT:GetQuestAvailability(DQT.quests[451],player)=="available")
    assert(DQT:GetQuestAvailability(DQT.quests[95216],player)=="locked")
    done[451]=true
    assert(DQT:GetQuestAvailability(DQT.quests[95216],player)=="available")
    done={}; active={}
    local route=DQT:GetDungeonPickupRoute("ruins-of-lordaeron",nil,player)
    local function Has(list,id)
        for _,entry in ipairs(list) do
            if entry.questID==id then return true end
            for _,quest in ipairs(entry.quests or {}) do if quest.questID==id then return true end end
        end
    end
    assert(Has(route.stops,356) and Has(route.stops,447),"Routes must offer the first available preparation steps")
    assert(not Has(route.stops,92422) and not Has(route.stops,95216),"Locked dungeon quests cannot be immediate pickups")
    ready[99156]=true
    route=DQT:GetDungeonPickupRoute("ruins-of-lordaeron",nil,player)
    assert(Has(route.readyReturns,99156),"Ready preparation gets a real return stop")
    assert(DQT.quests[356].minLevel==6 and DQT.quests[447].minLevel==9,"Dungeon minimum must not be imposed on outdoor preparation")
    for id,expected in pairs({[356]=650,[99156]=900,[447]=900,[450]=1350,[451]=2050}) do
        local xp,source=DQT:GetQuestRewardXP(DQT.quests[id])
        assert(xp==expected and source=="Forever (published)","Preparation rewards require explicit Forever sources")
    end
    assert(DQT.quests[92422].followUpOf==99156 and DQT.quests[95216].followUpOf==451,"Chains remain visually associated")
    player.faction="Alliance"
    assert(DQT:GetQuestAvailability(DQT.quests[99156],player)=="unavailable")
    assert(DQT.quests[96391].preparationOnly and DQT.quests[96391].pickupType=="drop","Underground Map is a real item-started preparation quest")
    assert(DQT.quests[96391].foreverXp==1050 and DQT.quests[96393].followUpOf==96391,"Hall of Thanes preparation has its exact reward and follow-up")
    assert(DQT:GetQuestAvailability(DQT.quests[96393],player)=="locked","Incursion requires the completed map hand-in")
    active[96391]=true
    assert(DQT:GetQuestAvailability(DQT.quests[96393],player)=="locked","Holding Underground Map does not unlock Incursion")
    done[96391]=true
    assert(DQT:GetQuestAvailability(DQT.quests[96393],player)=="available","Completing the map unlocks Incursion without invented earlier gates")
    local binding=DQT.quests[98685]
    assert(binding.foreverXp==3300 and binding.xpPublished and binding.pickup.name=="Lorekeeper Lydros","New Forever libram reward and contact")
    assert(DQT.quests[94972].pickup.name=="Tran'gul" and DQT.quests[94972].pickup.coordinates=="59.5, 44.0","Horde Tome of Twilight uses its own giver at Rog'mar")
    assert(DQT.quests[94975].pickup.name=="Da'grosh" and DQT.quests[94975].turnIn.name=="Da'grosh","Token of Vengeance uses Da'grosh, not Commander Aggro'gosh")
    assert(DQT.quests[94972].objectives:find("Tran'gul",1,true) and DQT.quests[94975].objectives:find("Da'grosh",1,true),"Quest instructions agree with the corrected contacts")
    assert(DQT.quests[720].preparationOnly and DQT.quests[720].pickupType=="object" and DQT.quests[720].foreverXp==1350,"Uldaman map preparation has its own source and reward")
    assert(DQT.quests[721].followUpOf==720 and DQT.quests[3528].followUpOf==4787,"Map and Hakkar acquisition chains are linked")
    assert(DQT.quests[92401].turnIn.name=="Tabitha Heartweaver" and DQT.quests[92401].turnIn.zone=="Silverpine Forest","The investigation corpse is not the Frightened Request turn-in")
    assert(DQT.quests[93604].objectives:find("outdoor elite area",1,true) and DQT.quests[93604].xpReported
        and DQT.quests[93604].foreverXp==8150 and DQT.quests[93604].verification.conflict:find("4,900",1,true),"Outdoor hotfix and XP conflict are independently represented")
    for id,parent in pairs({[93601]=93404,[93604]=93601,[93606]=93604,[93609]=93606}) do
        assert(DQT.quests[id].followUpOf==parent and DQT.quests[id].prerequisites[1].questID==parent,"Shen'dralas return-chain IDs are linked")
    end
    assert(DQT.quests[93601].foreverXp==390 and DQT.quests[93606].foreverXp==3900 and DQT.quests[93609].foreverXp==4850,"Exact-ID published follow-up rewards")
    assert(DQT.quests[93609].pickupType=="drop" and DQT.quests[93609].turnIn.name=="Mithera","Necklace reward starts the final hand-in")
    for _,id in ipairs({7492,7494}) do
        local xp,source=DQT:GetQuestRewardXP(DQT.quests[id])
        assert(xp==1500 and source=="Forever (published)","Dire Maul introductions use their explicit Forever reward provenance")
    end
    done,active,ready={},{},{}
    player.level,player.faction,player.class=60,"Alliance","PALADIN"
    for id,parent in pairs({[378]=303,[7046]=7044,[95788]=95786}) do
        assert(DQT:GetQuestAvailability(DQT.quests[id],player)=="locked","Missing exact prerequisite blocks pickup: "..id)
        active[parent]=true
        assert(DQT:GetQuestAvailability(DQT.quests[id],player)=="locked","Active prerequisite is not completed: "..id)
        done[parent]=true
        assert(DQT:GetQuestAvailability(DQT.quests[id],player)=="available","Completed prerequisite unlocks pickup: "..id)
    end
    player.faction="Horde"
    assert(DQT:GetQuestAvailability(DQT.quests[95036],player)=="locked","Moon-Kissed Blade requires The Debt")
    done[95034]=true
    assert(DQT:GetQuestAvailability(DQT.quests[95036],player)=="available")
    assert(DQT:GetQuestAvailability(DQT.quests[6163],player)=="locked")
    done[6135]=true
    assert(DQT:GetQuestAvailability(DQT.quests[6163],player)=="locked","Duskwing alone does not unlock Ramstein")
    done[6135],done[6136]=nil,true
    assert(DQT:GetQuestAvailability(DQT.quests[6163],player)=="locked","The Corpulent One alone does not unlock Ramstein")
    done[6135]=true
    assert(DQT:GetQuestAvailability(DQT.quests[6163],player)=="available","Both Nathanos elite quests unlock Ramstein")
    DQT.IsQuestComplete,DQT.IsQuestActive,DQT.GetPlayerContext,DQT.GetQuestState=oldComplete,oldActive,oldContext,oldState
    print("Launch review passed: both patrol steps, complete Recipe chain, duplicate-name isolation, real preparation routes/returns, faction/level gates and unknown XP")
end
