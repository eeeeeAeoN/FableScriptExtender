-- HeroDolls quest script (ported from NScript::CV_HeroDollsScript)

HeroDollsState = HeroDollsState or {
    HeroDollScriptEnded = false,
    KidIntroDone        = false,
}

local HERO_DOLL_DEFS = {
    "OBJECT_DOLL_BRIAR_ROSE_01",
    "OBJECT_DOLL_MAZE_01",
    "OBJECT_DOLL_SCARLET_ROBE_01",
    "OBJECT_DOLL_THUNDER_01",
    "OBJECT_DOLL_WHISPER_01",
    "OBJECT_DOLL_TWINBLADE_01",
    "OBJECT_DOLL_SCYTHE_01",
}

function HeroDollsState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "V_HeroDolls"
    end
    return name
end

function HeroDollsState.HeroHasAllDolls(quest)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return false end
    for _, defName in ipairs(HERO_DOLL_DEFS) do
        if not quest:IsObjectInThingsPossession(defName, hero) then
            return false
        end
    end
    return true
end

function HeroDollsState.HeroHasAnyDolls(quest)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return false end
    for _, defName in ipairs(HERO_DOLL_DEFS) do
        if quest:IsObjectInThingsPossession(defName, hero) then
            return true
        end
    end
    return false
end

function HeroDollsState.RemoveHeroDolls(quest)
    for _, defName in ipairs(HERO_DOLL_DEFS) do
        quest:TakeObjectFromHero(defName)
    end
end

function Init(quest)
    HeroDollsState.HeroDollScriptEnded = false
    HeroDollsState.KidIntroDone        = false
end

function OnPersist(quest, context)
    local S = HeroDollsState
    S.KidIntroDone = quest:PersistTransferBool(context, "KidIntroDone", S.KidIntroDone)
end

function Main(quest)
    quest:AddEntityBinding("BS_Teacher", "HeroDolls/Entities/BS_Teacher")
    quest:FinalizeEntityBindings()
end
