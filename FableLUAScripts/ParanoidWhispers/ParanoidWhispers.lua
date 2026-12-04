-- V_ParanoidWhispers quest script (ported from NScript::CV_ParanoidWhispersScript)

local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local function IsHitByHero(entity)
    if not entity or entity:IsNull() or not entity:IsAlive() then
        return false
    end
    if entity:MsgIsHitBy("SCRIPT_NAME_HERO") then
        return true
    end
    if entity:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not entity:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function Init(quest)
    quest:SetStateInt("ParanoidState", 1)
    quest:SetStateBool("HideDiggingSpot", true)
end

function CheckForNecklaceAndQuit(quest)
    local timer = quest:RegisterTimer()
    quest:SetTimer(timer, 0)

    while quest:NewScriptFrame() do
        if quest:GetTimer(timer) == 0 then
            local hero = quest:GetHero()
            if hero and not hero:IsNull()
               and quest:IsObjectInThingsPossession("OBJECT_LADY_GREY_STOLEN_NECKLACE", hero) then
                quest:SetTimer(timer, 3)
                quest:SetQuestCardObjective(
                    "V_MayorsInvitation",
                    "TEXT_QUEST_MAYORS_INVITATION_OBJECTIVE_06",
                    "BowerstonePosh",
                    ""
                )
                quest:DeactivateQuestLater(quest:GetActiveQuestName(), 0)
            end
        end
    end

    quest:DeregisterTimer(timer)
end

function WatchForAngryTraders(quest)
    while not quest:IsRegionLoaded("OakvaleMemorialGarden") do
        if not quest:NewScriptFrame() then return end
    end

    local man = quest:GetThingWithScriptName("SecretWhisperingMan")
    local friend = quest:GetThingWithScriptName("SecretWhisperingFriend")

    local manStartPos = (man and not man:IsNull()) and man:GetPos() or { x = 0, y = 0, z = 0 }
    local friendStartPos = (friend and not friend:IsNull()) and friend:GetPos() or { x = 0, y = 0, z = 0 }

    local angryTimer = quest:RegisterTimer()

    while true do
        local paranoidState = quest:GetStateInt("ParanoidState")
        local hit = false
        if paranoidState ~= 5 then
            hit = IsHitByHero(man) or IsHitByHero(friend)
        end

        if hit then
            quest:SetTimer(angryTimer, 20)
            quest:SetStateInt("ParanoidState", 5)
        end

        if hit or quest:GetStateInt("ParanoidState") == 5 then
            while quest:GetTimer(angryTimer) > 0 do
                if not quest:NewScriptFrame() then
                    quest:DeregisterTimer(angryTimer)
                    return
                end
                if IsHitByHero(man) or IsHitByHero(friend) then
                    quest:SetTimer(angryTimer, 20)
                end
            end

            local manAlive = (man and not man:IsNull() and man:IsAlive())
            local friendAlive = (friend and not friend:IsNull() and friend:IsAlive())
            if (manAlive and not friendAlive) or (not manAlive and friendAlive) then
                quest:DeregisterTimer(angryTimer)
                return
            end

            quest:SetStateInt("ParanoidState", 1)

            if quest:GetDistanceBetweenThingAndPos(man, manStartPos) < 1.0
               and quest:GetDistanceBetweenThingAndPos(friend, friendStartPos) < 1.0 then
                quest:Pause(1.0)
                quest:SetStateInt("ParanoidState", 3)
            end
        else
            local shouldCheckStart = false
            if quest:GetDistanceBetweenThingAndPos(man, manStartPos) > 2.0
               or quest:GetDistanceBetweenThingAndPos(friend, friendStartPos) > 2.0 then
                quest:SetStateInt("ParanoidState", 1)
                shouldCheckStart = true
            elseif quest:GetStateInt("ParanoidState") == 1 then
                shouldCheckStart = true
            end

            if shouldCheckStart
               and quest:GetDistanceBetweenThingAndPos(man, manStartPos) < 1.0
               and quest:GetDistanceBetweenThingAndPos(friend, friendStartPos) < 1.0 then
                quest:Pause(1.0)
                quest:SetStateInt("ParanoidState", 3)
            end
        end

        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(angryTimer)
            return
        end
    end
end

function Main(quest)
    quest:AddEntityBinding("SecretWhisperingMan",    "ParanoidWhispers/Entities/SecretWhisperingMan")
    quest:AddEntityBinding("SecretWhisperingFriend", "ParanoidWhispers/Entities/SecretWhisperingFriend")
    quest:AddEntityBinding("PW_NecklaceDiggingSpot", "ParanoidWhispers/Entities/PW_NecklaceDiggingSpot")
    quest:FinalizeEntityBindings()

    quest:CreateThread("CheckForNecklaceAndQuit")
    quest:CreateThread("WatchForAngryTraders")

    while quest:NewScriptFrame() do
    end
end
