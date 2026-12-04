-- TargetForKey.lua
-- Entity script for TargetForKey in PersonalScript_GlobalThings

local SCRIPT_AI_PRIORITY_CONTROL = 4
local targetForKeyDone = false

function Init(quest, me)
    quest:EntitySetAsDrawable(me, false)
    targetForKeyDone = false
end

function OnPersist(quest, me, context)
    targetForKeyDone = quest:PersistTransferBool(context, "TargetForKeyDone", targetForKeyDone)
end

function Main(quest, me)
    if not quest:NewScriptFrame() or not me:IsAlive() then
        return
    end

    if targetForKeyDone
        or quest:IsQuestActive("Q_MinionCamp") then
        quest:RemoveThing(me, false, true)
        return
    end

    while not me:MsgIsHitBy("") do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            return
        end
    end

    local putKeyHere = quest:GetNearestWithScriptName(me, "GenerateKeyHere")
    if putKeyHere and not putKeyHere:IsNull() then
        quest:CreateObjectOnEntity("OBJECT_SILVER_KEY", putKeyHere, "")
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:Pause(1.0)
        quest:PlayCutscene("CS_STANDING_STONE", { HERO = hero })
    end

    local stone = quest:GetThingWithScriptName("EndGameFocalSite")
    if stone and not stone:IsNull() then
        quest:SetThingPersistent(stone, true)
        stone:SetDataString("TXT_CLICK_NOTHING_STUCK")
    end

    targetForKeyDone = true
    quest:RemoveThing(me, false, true)
end
