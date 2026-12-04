-- BordelloGuard entity script (ported from NScript::CV_BordelloScript::CBordelloGuard)

local GROUP_SELECT_NONE             = 0
local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local HERO_ABILITY_HEAL_LIFE_SPELL  = 0xE

function Init(quest, me)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
end

local function IsHitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

function Main(quest, me)
    local S = BordelloState
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end
    S.ActorGuard = me

    while me:IsAlive() do
        local hero = quest:GetHero()
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            if quest:GetHealth(me) > 0.0 then
                local tag
                if S.BecomeNunnery then
                    tag = "TEXT_QST_B13_GUARD_EMPLOYED_NUNNERY"
                elseif S.HeroWorksInBrothel(quest) then
                    tag = "TEXT_QST_B13_GUARD_STRANGE_LADY"
                elseif S.HeroPartying then
                    tag = "TEXT_QST_B13_GUARD_HERO_EXHAUSTED"
                elseif S.IsHeroDressedAsLady(quest) then
                    tag = "TEXT_QST_B13_GUARD_FEMALE_NO_ENTRY"
                elseif S.PlayerOwned then
                    tag = "TEXT_QST_B13_GUARD_GREETING"
                else
                    tag = "TEXT_QST_B13_GUARD_MALE_NO_ENTRY"
                end
                me:Speak(hero, tag, GROUP_SELECT_NONE, false, true, false)
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

        elseif IsHitByHeroNonHeal(me) then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            if quest:GetHealth(me) > 0.0 then
                me:Speak(hero, "TEXT_QST_B13_GUARD_ATTACKED" .. S.GetHeroStatusTextTag(quest), GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

        elseif not S.HeroPartying and not S.HeroWorksInBrothel(quest) and not S.PlayerOwned
               and quest:IsDistanceBetweenThingsUnder(me, hero, 3.0)
               and not S.CutscenePlaying and not S.MagicianSleeping then
            S.CutsceneArgs["$DIALOGUE"] = "TEXT_QST_B13_GUARD_ENTRY_REFUSED" .. S.GetHeroStatusTextTag(quest)
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            S.PlayCutscene(quest, "CS_BORDELLO_KICKEDOUT", false)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        if not quest:NewScriptFrame() then break end
    end

    me:ReleaseControl()
end
