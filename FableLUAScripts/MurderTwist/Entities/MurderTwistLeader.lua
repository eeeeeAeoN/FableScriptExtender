-- MurderTwistLeader entity script (ported from NScript::CV_MurderTwistScript::CMurderTwistLeader)

local GROUP_SELECT_NONE          = 0
local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Init(quest, me)
    quest:EntitySetAsKillable(me, false, true)
end

local function SpeakLines(quest, me, lines)
    local hero = quest:GetHero()
    for _, line in ipairs(lines) do
        if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
            me:Speak(hero, line, GROUP_SELECT_NONE, false, true, false)
            while me:IsPerformingScriptTask() do
                if not me:IsAlive() or not quest:NewScriptFrame() then return false end
            end
        end
    end
    return true
end

function Main(quest, me)
    local S = MurderTwistState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    -- Phase 1: Initial offer
    while S.MurderTwistState == 1 do
        if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local ok = SpeakLines(quest, me, {
                "Hello (hero name), I don't suppose you could help a gentleman in trouble? There's money in it!",
                "First of all.. ignore this costume, I'm a man of good heart really, but I've been forced into hiding.",
                "You see, I am fortunate enough to come from a rich family and have recently received a large inheritance, as did my three siblings.",
                "Unfortunately, some dark force is at work to take this inheritance from us. I am the last survivor... my siblings have all been mysteriously bumped off.",
                "The inheritance is becoming increasingly less important, I just want bitter sweet revenge.",
            })
            if ok then
                local ans = quest:GiveHeroYesNoQuestion(
                    "Will you help the unfortunate soul in seeking revenge?",
                    "Yes",
                    "No",
                    ""
                )
                if ans == 1 then
                    ok = SpeakLines(quest, me, {
                        "Thank you so much for offering to help! Now, let me explain...",
                        "There are three people I'd like to you kill. Each one responsible for the death of one of my siblings.",
                        "The first person to avenge would be my younger brother, Neal. He was brutally murdered in Oak Vale, and had a priceless thingy stolen so he did.",
                        "Avenge his death... I'm sure you'll find the culprit in Oak Vale. Return the item to me as proof, and the reward is yours.",
                        "Here, use this magic rune to track down the gems. It'll tell you when you're nearby!",
                    })
                    if ok then
                        S.MurderTwistState = 2
                        S.MurderTwistEvent = 2
                    end
                else
                    ok = SpeakLines(quest, me, {
                        "That's a shame... I hoped a hero like you would be able to help me. If you change your mind, I'll be hiding somewhere around here.",
                        "I hope to see you soon...",
                    })
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then me:ReleaseControl(); return end
        end
    end

    -- Phase 2: Younger brother gem
    while S.MurderTwistState == 2 do
        if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local ok
            if S.MurderTwistItemsFound == 0 then
                ok = SpeakLines(quest, me, {
                    "I think my younger brother's murderer is in Oak Vale.",
                    "Return his pricless thingy for a reward, and my gratitude.",
                })
            else
                ok = SpeakLines(quest, me, {
                    "That's it! the gem of X!",
                    "I've been searching for this for... I mean, thanks - you're an honourable gentleman.",
                    "Here's your reward...",
                })
                if ok then
                    quest:GiveHeroGold(200)
                    ok = SpeakLines(quest, me, {
                        "So... fancy having a crack at my other brother, Rhod's, murderer?",
                        "Same rules as before... bring me Rhod's inheritance from Bowerstone and a more generous reward shall be yours.",
                    })
                    if ok then
                        S.MurderTwistState = 3
                        S.MurderTwistEvent = 3
                    end
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then me:ReleaseControl(); return end
        end
    end

    -- Phase 3: Middle brother gem
    while S.MurderTwistState == 3 do
        if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local ok
            if S.MurderTwistItemsFound == 1 then
                ok = SpeakLines(quest, me, {
                    "I think Rhod's murderer is in Bowerstone.",
                    "Return the inheritance to me for a greater reward.",
                })
            else
                ok = SpeakLines(quest, me, {
                    "Aah... this is it! Only one more left and then I can..",
                    "I tell you what. You've done such a grand job of helping me and avenging my poor brothers.",
                    "Here's your reward... ",
                })
                if ok then
                    quest:GiveHeroGold(500)
                    ok = SpeakLines(quest, me, {
                        "I feel I'm getting some closure on the terrible events that have happened recently. But, I have one more favour to ask of you.",
                        "My eldest brother Mike... was beaten to death with a rhubarb and the crystal of Y stolen.",
                        "Prove to me his murderer has been killed by bringing back the item in question, and at last my mind can rest.",
                    })
                    if ok then
                        S.MurderTwistState = 4
                        S.MurderTwistEvent = 5
                    end
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then me:ReleaseControl(); return end
        end
    end

    -- Phase 4: Eldest brother gem & betrayal
    while S.MurderTwistState == 4 do
        if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local ok
            if S.MurderTwistItemsFound == 2 then
                ok = SpeakLines(quest, me, {
                    "I think Mike's murderer is in Knothole Glade.",
                    "Return the inheritance to me for the best reward yet!",
                })
            else
                ok = SpeakLines(quest, me, {
                    "Aah... this is it! The final piece of the puzzle!",
                    "Thanks for your hard work muggins...",
                    "Here's your reward...",
                    "ZILCH!! ZIPPO! NOTHING! You stupid ignorant prick.",
                    "You've been running around like a fool bumping off my brothers for me and running all the risks!",
                    "Now I've got the gems I should rightfully have had! See you around clown.",
                    "MuahahaAHHA..AHAHAa..ha..ha..heh... cough. Get him lads.",
                })
                if ok then
                    S.MurderTwistState = 5
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then me:ReleaseControl(); return end
        end
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame() then break end
    end
    me:ReleaseControl()
end
