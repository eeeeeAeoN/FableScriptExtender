-- V_Bordello quest script (ported from NScript::CV_BordelloScript)

local HERO_TAVERN_PRICE_MULT = 0.5
local CLIENT_SPAWN_DELAY     = 15
local MAX_CLIENTS            = 3

local DRESS_TROUSERS = {
    "OBJECT_HERO_TROUSERS_DRESS",
    "OBJECT_HERO_TROUSERS_DRESS_GOOD",
    "OBJECT_HERO_TROUSERS_DRESS_EVIL",
}
local DRESS_SHIRTS = {
    "OBJECT_HERO_SHIRT_DRESS",
    "OBJECT_HERO_SHIRT_DRESS_GOOD",
    "OBJECT_HERO_SHIRT_DRESS_EVIL",
}
local DRESS_GLOVES = {
    "OBJECT_HERO_GLOVES_DRESS",
    "OBJECT_HERO_GLOVES_DRESS_GOOD",
    "OBJECT_HERO_GLOVES_DRESS_EVIL",
}
local BEARD_STYLES = {
    "OBJECT_HERO_BEARD_01",
    "OBJECT_HERO_BEARD_02",
    "OBJECT_HERO_BEARD_03",
    "OBJECT_HERO_BEARD_MUTTON_01",
    "OBJECT_HERO_BEARD_LONG_01",
    "OBJECT_HERO_BEARD_CHIN_01",
    "OBJECT_HERO_BEARD_TRAMP_01",
    "OBJECT_HERO_BEARD_WATSON_01",
}
local TASH_STYLES = {
    "OBJECT_HERO_TASHSMITH_01",
    "OBJECT_HERO_TASHTRADER_01",
    "OBJECT_HERO_TASHKHG_01",
    "OBJECT_HERO_TASHSHERIFF_01",
    "OBJECT_HERO_TASHCHINESE_01",
    "OBJECT_HERO_TASHSMALL_01",
}

BordelloState = BordelloState or {
    HadSex                 = false,
    HeroPartying           = false,
    HeroTricking           = false,
    MagicianSleeping       = false,
    PlayerOwned            = false,
    BecomeNunnery          = false,
    PlayerHasLeftRegion    = false,
    HeroFoundDeeds         = false,
    HeroFoundDeedsLocation = false,
    ClientsAlive           = 0,
    WearingWhoreWig        = false,
    CutscenePlaying        = false,
    ClientInUse            = { false, false, false },
    BordelloVillage        = nil,
    BeersDrunk             = 0,
    BeerSetToDPad          = false,
    ActorBoss              = nil,
    ActorGuard             = nil,
    ActorMadam             = nil,
    ActorWhore             = nil,
    CutsceneArgs           = {},
}

function BordelloState.IsHeroDressedAsLady(quest)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return false end
    local clothing = 0
    for _, item in ipairs(DRESS_TROUSERS) do
        if quest:IsWearingClothingItem(hero, item) then
            clothing = clothing + 1
            break
        end
    end
    for _, item in ipairs(DRESS_SHIRTS) do
        if quest:IsWearingClothingItem(hero, item) then
            clothing = clothing + 1
            break
        end
    end
    for _, item in ipairs(DRESS_GLOVES) do
        if quest:IsWearingClothingItem(hero, item) then
            clothing = clothing + 1
            break
        end
    end
    if quest:IsWearingClothingItem(hero, "OBJECT_HERO_HAT_WHOREWIG")
       and quest:IsWearingClothingItem(hero, "OBJECT_HERO_NO_BOOTS") then
        clothing = clothing + 1
    end
    return clothing == 4
end

function BordelloState.HeroWorksInBrothel(quest)
    return BordelloState.HeroTricking and BordelloState.IsHeroDressedAsLady(quest)
end

function BordelloState.GetHeroStatusTextTag(quest)
    if BordelloState.HeroTricking and BordelloState.IsHeroDressedAsLady(quest) then
        return "_HEROWHORE"
    elseif BordelloState.IsHeroDressedAsLady(quest) then
        return "_HEROLADY"
    else
        return "_HEROMAN"
    end
end

function BordelloState.IsHeroWearingBeard(quest)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return false end
    for _, item in ipairs(BEARD_STYLES) do
        if quest:IsWearingHairstyle(hero, item) then
            return true
        end
    end
    return false
end

function BordelloState.IsHeroWearingAnyTash(quest)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return false end
    for _, item in ipairs(TASH_STYLES) do
        if quest:IsWearingHairstyle(hero, item) then
            return true
        end
    end
    return false
end

function BordelloState.PlayCutscene(quest, cutsceneDef, skippableWhilePaused)
    local S = BordelloState
    S.CutscenePlaying = true

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() then
                S.CutscenePlaying = false
                S.CutsceneArgs = {}
                return
            end
        end
    end

    local actors = {}
    if hero and not hero:IsNull() then actors.HERO = hero end
    local boss  = quest:GetThingWithScriptName("Magicman")
    local guard = quest:GetThingWithScriptName("BordelloGuard")
    local madam = quest:GetThingWithScriptName("Madame")
    if boss  and not boss:IsNull()  and boss:IsAlive()  then actors.BOSS  = boss  end
    if guard and not guard:IsNull() and guard:IsAlive() then actors.GUARD = guard end
    if madam and not madam:IsNull() and madam:IsAlive() then actors.MADAM = madam end
    if S.ActorWhore and not S.ActorWhore:IsNull() and S.ActorWhore:IsAlive() then actors.WHORE = S.ActorWhore end

    quest:FixMovieSequenceCamera(true)
    if skippableWhilePaused then
        quest:SetCutsceneSkippableWhilePaused(true)
    end

    quest:PlayCutscene(cutsceneDef, actors, {}, S.CutsceneArgs, true)

    if skippableWhilePaused then
        quest:SetCutsceneSkippableWhilePaused(false)
    end
    quest:FixMovieSequenceCamera(false)

    if hero and not hero:IsNull() then
        hero:ReleaseControl()
    end

    S.CutscenePlaying = false
    S.CutsceneArgs = {}
    S.ActorWhore = nil
end

function Init(quest)
    local S = BordelloState
    S.HadSex                 = false
    S.HeroPartying           = false
    S.HeroTricking           = false
    S.MagicianSleeping       = false
    S.PlayerOwned            = false
    S.BecomeNunnery          = false
    S.PlayerHasLeftRegion    = false
    S.HeroFoundDeeds         = false
    S.HeroFoundDeedsLocation = false
    S.ClientsAlive           = 0
    S.WearingWhoreWig        = false
    S.CutscenePlaying        = false
    S.ClientInUse            = { false, false, false }
    S.BordelloVillage        = nil
    S.BeersDrunk             = 0
    S.BeerSetToDPad          = false
    S.ActorBoss              = nil
    S.ActorGuard             = nil
    S.ActorMadam             = nil
    S.ActorWhore             = nil
    S.CutsceneArgs           = {}
end

function OnPersist(quest, context)
    local S = BordelloState
    S.HadSex                 = quest:PersistTransferBool(context, "HadSex", S.HadSex)
    S.HeroPartying           = quest:PersistTransferBool(context, "HeroPartying", S.HeroPartying)
    S.HeroTricking           = quest:PersistTransferBool(context, "HeroTricking", S.HeroTricking)
    S.MagicianSleeping       = quest:PersistTransferBool(context, "MagicianSleeping", S.MagicianSleeping)
    S.PlayerOwned            = quest:PersistTransferBool(context, "PlayerOwned", S.PlayerOwned)
    S.BecomeNunnery          = quest:PersistTransferBool(context, "BecomeNunnery", S.BecomeNunnery)
    S.PlayerHasLeftRegion    = quest:PersistTransferBool(context, "PlayerHasLeftRegion", S.PlayerHasLeftRegion)
    S.HeroFoundDeeds         = quest:PersistTransferBool(context, "HeroFoundDeeds", S.HeroFoundDeeds)
    S.HeroFoundDeedsLocation = quest:PersistTransferBool(context, "HeroFoundDeedsLocation", S.HeroFoundDeedsLocation)
    S.ClientInUse[1]         = quest:PersistTransferBool(context, "ClientInUse[0]", S.ClientInUse[1])
    S.ClientInUse[2]         = quest:PersistTransferBool(context, "ClientInUse[1]", S.ClientInUse[2])
    S.ClientInUse[3]         = quest:PersistTransferBool(context, "ClientInUse[2]", S.ClientInUse[3])
    S.BeersDrunk             = quest:PersistTransferInt(context, "BeersDrunk", S.BeersDrunk)
end

function WatchForBordelloStatus(quest)
    local S = BordelloState
    while true do
        while quest:IsRegionLoaded("Bordello") do
            if not quest:NewScriptFrame() then return end
        end
        while not quest:IsRegionLoaded("Bordello") do
            if not quest:NewScriptFrame() then return end
        end
        S.PlayerHasLeftRegion = true
        S.HeroPartying        = false
        S.MagicianSleeping    = false
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForDeedStatus(quest)
    local S = BordelloState
    while not quest:IsRegionLoaded("Bordello") do
        if not quest:NewScriptFrame() then return end
    end
    if S.HeroFoundDeeds then return end

    local diggingSpot = quest:GetThingWithScriptName("M_HiddenDeeds")
    if diggingSpot and not diggingSpot:IsNull() then
        quest:EntitySetInLimbo(diggingSpot, true, true)
    end

    while not S.HeroFoundDeedsLocation do
        if not quest:NewScriptFrame() then return end
    end

    if diggingSpot and not diggingSpot:IsNull() then
        quest:EntitySetInLimbo(diggingSpot, false, true)
    end

    while not quest:IsObjectInThingsPossession("OBJECT_DEEDS_BORDELLO", quest:GetHero()) do
        if not quest:NewScriptFrame() then return end
    end

    S.HeroFoundDeeds = true
end

function CreateCustomers(quest)
    local S = BordelloState
    local spawnTimer = quest:RegisterTimer()

    while true do
        while not quest:IsRegionLoaded("Bordello") do
            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(spawnTimer)
                return
            end
        end

        while quest:IsRegionLoaded("Bordello") do
            if quest:GetTimer(spawnTimer) == 0 and S.ClientsAlive < MAX_CLIENTS then
                quest:SetTimer(spawnTimer, CLIENT_SPAWN_DELAY)
                local spawnMkr = quest:GetThingWithScriptName("M_ClientSpawn")
                if spawnMkr and not spawnMkr:IsNull() then
                    local defName = S.BecomeNunnery
                        and "CREATURE_BS_VILLAGER_FEMALE"
                        or  "CREATURE_BS_VILLAGER_MALE"
                    quest:CreateCreature(defName, spawnMkr:GetPos(), "BordelloClient")
                end
            end
            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(spawnTimer)
                return
            end
        end

        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(spawnTimer)
            return
        end
    end
end

function AdjustTavernPrices(quest)
    local S = BordelloState
    while true do
        while not quest:IsRegionLoaded("Bordello") do
            if not quest:NewScriptFrame() then return end
        end

        local hero = quest:GetHero()
        S.BordelloVillage = quest:GetNearestWithDefName(hero, "VILLAGE_BORDELLO")
        local barmaid = quest:GetNearestWithDefName(hero, "CREATURE_OAKVALE_VILLAGER_FEMALE_BARMAID")
        if barmaid and not barmaid:IsNull() then
            quest:EntitySetOpinionReactionMask(barmaid, "OPINION_REACTION_MASK_DONT_SCREAM")
        end
        local barman = quest:GetNearestWithDefName(hero, "CREATURE_OAKVALE_VILLAGER_MALE_BARMAN")
        if barman and not barman:IsNull() then
            quest:EntitySetOpinionReactionMask(barman, "OPINION_REACTION_MASK_DONT_SCREAM")
        end

        while quest:IsRegionLoaded("Bordello") do
            if S.PlayerOwned then
                quest:SetTradingPriceMult(HERO_TAVERN_PRICE_MULT)
                break
            end
            if not quest:NewScriptFrame() then return end
        end

        while quest:IsRegionLoaded("Bordello") do
            if not quest:NewScriptFrame() then return end
        end

        quest:SetTradingPriceMult(1.0)
        S.BeersDrunk = 0
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForHeroLeavingRegionWithBeer(quest)
    local S = BordelloState
    while quest:IsRegionLoaded("Bordello") and S.BeerSetToDPad do
        if not quest:NewScriptFrame() then return end
    end
    S.BeerSetToDPad = false
    quest:SetPreferredQuickAccessItem("OBJECT_BEER_TANKARD", 2, -1)
end

function Main(quest)
    quest:AddEntityBinding("Madame",           "Bordello/Entities/Madame")
    quest:AddEntityBinding("BordelloLady",     "Bordello/Entities/BordelloLady")
    quest:AddEntityBinding("BordelloGuard",    "Bordello/Entities/BordelloGuard")
    quest:AddEntityBinding("Magicman",         "Bordello/Entities/Magicman")
    quest:AddEntityBinding("BordelloClient",   "Bordello/Entities/BordelloClient")
    quest:AddEntityBinding("M_HeroDownstairs", "Bordello/Entities/M_HeroDownstairs")
    quest:AddEntityBinding("BordelloEntrance", "Bordello/Entities/BordelloEntrance")
    quest:FinalizeEntityBindings()

    quest:CreateThread("WatchForBordelloStatus")
    quest:CreateThread("WatchForDeedStatus")
    quest:CreateThread("CreateCustomers")
    quest:CreateThread("AdjustTavernPrices")
end
