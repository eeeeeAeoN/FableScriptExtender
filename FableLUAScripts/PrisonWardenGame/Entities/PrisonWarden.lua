-- PrisonWarden.lua
-- Entity script for PrisonWarden in Q_PrisonWardenGame
-- Ported from NScript::CQ_PrisonWardenGameScript::CPrisonWarden

local SCRIPT_AI_PRIORITY_HIGHEST     = 5
local PRISON_WARDEN_SNEAK_MODIFIER   = 0.2
local PRISON_POETRY_MAX_LINES        = 13

local BOOK_READ_CONFIG = {
    [0] = { marker = "HeroReadBookRed",   openDef = "OBJECT_BOOK_OPEN_01" },
    [1] = { marker = "HeroReadBookGreen", openDef = "OBJECT_BOOK_OPEN_04" },
    [2] = { marker = "HeroReadBookBlue",  openDef = "OBJECT_BOOK_OPEN_02" },
}

function OnTerminated(quest, me)
    quest:RemoveAllQuestInfoElements()
end

function Main(quest, me)
    local S = PrisonWardenGameState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    quest:EntitySheatheWeapons(me, false)

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end

    local doneBefore = quest:GetMasterGameState("PrisonGameDoneBefore")
    local introCS    = doneBefore and "CS_PRISON_GAME_INTRO_SHORT" or "CS_PRISON_GAME_INTRO"
    if not doneBefore then
        quest:SetMasterGameState("PrisonGameDoneBefore", true)
    end

    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)
    quest:PlayCutscene(introCS, { HERO = hero, GUARD = me }, nil, nil, true)
    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    if hero and not hero:IsNull() then hero:ReleaseControl() end

    quest:Pause(0.5)
    quest:DisplayQuestInfo(true)

    local poemTimeBarID = quest:AddQuestInfoBar(
        13.0,
        0.0,
        { R = 255, G = 0, B = 0, A = 255 },
        { R = 0, G = 255, B = 0, A = 255 },
        "HUD_CLOCK_ICON",
        "",
        1.0
    )
    local sneakNoiseBarID = quest:AddQuestInfoBar(
        1.0,
        0.0,
        { R = 255, G = 0, B = 0, A = 255 },
        { R = 0, G = 255, B = 0, A = 255 },
        "HUD_QUEST_ICON_GUARD",
        "",
        1.0
    )
    quest:FadeScreenIn()

    local sneakNoise       = 0.0
    local currentPoemLine  = 0
    local poemConvID       = -1
    hero = quest:GetHero()
    local prevHeroPos      = (hero and not hero:IsNull()) and hero:GetPos() or { x = 0, y = 0, z = 0 }
    local activeQuest      = S.GetQuestName(quest)
    local raceNum          = quest:GetMasterGameState("PrisonRaceNumber") or 0

    while true do
        hero = quest:GetHero()
        if not hero or hero:IsNull() then break end

        local curPos = hero:GetPos()
        local dx = curPos.x - prevHeroPos.x
        local dy = curPos.y - prevHeroPos.y
        local dz = curPos.z - prevHeroPos.z
        local distTravelled = math.sqrt(dx * dx + dy * dy + dz * dz)

        if quest:CanThingBe_Heard_ByOtherThing(hero, me) then
            sneakNoise = sneakNoise + (PRISON_WARDEN_SNEAK_MODIFIER * distTravelled)
        else
            if distTravelled <= 0.0 then
                sneakNoise = sneakNoise - 0.01
            else
                sneakNoise = sneakNoise + (PRISON_WARDEN_SNEAK_MODIFIER * 0.4 * distTravelled)
            end
        end

        local caught = S.HitByHero(me)
            or quest:CanThingBe_Seen_ByOtherThing(hero, me)
            or sneakNoise >= 1.0

        if caught then
            quest:UpdateQuestInfoBar(sneakNoiseBarID, 1.0, -1.0, -1.0)
            if poemConvID >= 0 then
                quest:RemoveConversation(poemConvID, false)
            end
            currentPoemLine = currentPoemLine - 1

            while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:RemoveAllQuestInfoElements()
                    me:ReleaseControl()
                    return
                end
            end

            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            quest:FixMovieSequenceCamera(true)
            quest:PlayCutscene("CS_PRISON_GAME_NOISY", { HERO = hero, GUARD = me }, nil, nil, true)
            quest:FixMovieSequenceCamera(false)
            sneakNoise = 0.0
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            hero:ReleaseControl()
        end

        if sneakNoise < 0.0 then sneakNoise = 0.0 end
        if sneakNoise > 1.0 then sneakNoise = 1.0 end
        quest:UpdateQuestInfoBar(sneakNoiseBarID, sneakNoise, -1.0, -1.0)

        if S.SecretDiaryOpened then
            if poemConvID >= 0 then
                quest:RemoveConversation(poemConvID, false)
            end
            while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:RemoveAllQuestInfoElements()
                    me:ReleaseControl()
                    return
                end
            end

            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            quest:FixMovieSequenceCamera(true)
            quest:PlayCutscene("CS_PRISON_GAME_BOOK_START", { HERO = hero, GUARD = me }, nil, nil, true)

            local cfg = BOOK_READ_CONFIG[S.BookOpened] or BOOK_READ_CONFIG[0]
            local readMarker = quest:GetThingWithScriptName(cfg.marker)
            if readMarker and not readMarker:IsNull() and readMarker:IsAlive() then
                quest:EntityTeleportToThing(hero, readMarker)
                quest:EntitySetFacingAngle(hero, readMarker:GetAngleXY(), true)
            end

            if S.SThingBookOpened and not S.SThingBookOpened:IsNull() and S.SThingBookOpened:IsAlive() then
                local newBook = quest:CreateObject(cfg.openDef, S.SThingBookOpened:GetPos(), "")
                if newBook and not newBook:IsNull() then
                    quest:EntitySetFacingAngle(newBook, S.SThingBookOpened:GetAngleXY() + 0.25, true)
                end
                quest:RemoveThing(S.SThingBookOpened, false, true)
            end

            if raceNum < 1 then
                quest:PlayCutscene("CS_PRISON_GAME_BOOK_EMPTY", { HERO = hero, GUARD = me }, nil, nil, true)
            else
                quest:PlayCutscene("CS_PRISON_GAME_BOOK_KEY", { HERO = hero, GUARD = me }, nil, nil, true)
                quest:MakeHeroCarryItemInHand("")
                quest:TakeObjectFromHero("OBJECT_PRISON_CELL_KEY")
                quest:GiveHeroObject("OBJECT_PRISON_CELL_KEY", -1, false)
                quest:SetMasterGameState("PrisonKeyStolenByHero", true)
            end

            quest:FixMovieSequenceCamera(false)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            hero:ReleaseControl()

            quest:RemoveAllQuestInfoElements()
            quest:DeactivateQuestLater(activeQuest, 1)
            while me:IsAlive() and quest:NewScriptFrame(me) do end
            me:ReleaseControl()
            return
        end

        if poemConvID == -1 or not quest:IsConversationActive(poemConvID) then
            currentPoemLine = currentPoemLine + 1
            if currentPoemLine >= PRISON_POETRY_MAX_LINES then
                break
            end
            local cid      = quest:AddNewConversation(me, false, false)
            local poemLine = string.format("TEXT_QST_055_WARDEN_POEM_%d_%02d", (raceNum % 3) + 1, currentPoemLine)
            quest:AddLineToConversation(cid, poemLine, me, nil, false)
            poemConvID = cid
            quest:UpdateQuestInfoBar(poemTimeBarID, currentPoemLine, -1.0, -1.0)
        end

        prevHeroPos = hero:GetPos()
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:RemoveAllQuestInfoElements()
            me:ReleaseControl()
            return
        end
    end

    -- Poetry finished (time up)
    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                quest:RemoveAllQuestInfoElements()
                me:ReleaseControl()
                return
            end
        end
    end

    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)
    quest:PlayCutscene("CS_PRISON_GAME_FINISHED", { HERO = hero, GUARD = me }, nil, nil, true)
    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    if hero and not hero:IsNull() then hero:ReleaseControl() end

    quest:RemoveAllQuestInfoElements()
    quest:DeactivateQuestLater(activeQuest, 1)
    while me:IsAlive() and quest:NewScriptFrame(me) do end
    me:ReleaseControl()
end
