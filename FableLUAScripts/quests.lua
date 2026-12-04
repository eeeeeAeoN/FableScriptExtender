Quests = {

    FSE_Master = {
        name = "Q_SunnyvaleMaster",        file = "Master/FSE_Master",
        id = 1000,
        section = "",        is_master = true,
        entity_scripts = {}
    },

    StatueMaster = {
        name = "V_StatueMaster",        file = "StatueMaster/StatueMaster",
        id = 1001,
        section = "S_VSM",        entity_scripts = {
            { name = "StatueMasterStatue", file = "StatueMaster/Entities/StatueMasterStatue", id = 61 },
            { name = "StatueMasterCellarDoors", file = "StatueMaster/Entities/StatueMasterCellarDoors", id = 62 },
            { name = "StatueMasterChest", file = "StatueMaster/Entities/StatueMasterChest", id = 63 },
        }
	},
	
    MazeResearch = {
        name = "V_MazeResearch",        file = "MazeResearch/MazeResearch",
        id = 1002,
        section = "S_VMR",        entity_scripts = {
            { name = "EmptyGrave", file = "MazeResearch/Entities/EmptyGrave", id = 64 },
            { name = "HistoryBookcase", file = "MazeResearch/Entities/HistoryBookcase", id = 65 },
        }
    },
	
	MeetSister = {
		name = "QS_MeetSister",		file = "MeetSister/MeetSister",
		id = 1003,
		section = "S_QSMS",		entity_scripts = {
			{ name = "MeetSisterMessenger", file = "MeetSister/Entities/MeetSisterMessenger", id = 66 },
			{ name = "MeetSisterSister", file = "MeetSister/Entities/MeetSisterSister", id = 67 },
		}
	},
	
    GuardianSisterInfo2 = {
        name = "QS_GuardianSisterInfo2_SisterInBanditCamp",        file = "GuardianSisterInfo2/GuardianSisterInfo2",
        id = 1004,
        section = "S_QSGSI2",        entity_scripts = {
            { name = "MazeAtTavern", file = "GuardianSisterInfo2/Entities/MazeAtTavern", id = 68 },
        }
    },

    GuardianTrophyDealerInfo = {
        name = "QS_GuardianTrophyDealerInfo",        file = "GuardianTrophyDealerInfo/GuardianTrophyDealerInfo",
        id = 1005,
        section = "S_QSGTDI",        entity_scripts = {
            { name = "GTDI_Maze", file = "GuardianTrophyDealerInfo/Entities/GTDI_Maze", id = 69 },
        }
    },

    GuardianSisterInfo = {
        name = "QS_GuardianSisterInfo",        file = "GuardianSisterInfo/GuardianSisterInfo",
        id = 1006,
        section = "S_QSGSI",        entity_scripts = {
            { name = "MazeAtTavern", file = "GuardianSisterInfo/Entities/MazeAtTavern", id = 70 },
        }
    },

    HerosOldHouse = {
        name = "Q_HerosOldHouse",        file = "HerosOldHouse/HerosOldHouse",
        id = 1007,
        section = "S_QHOH",        entity_scripts = {
            { name = "GhostFisherman", file = "HerosOldHouse/Entities/GhostFisherman", id = 71 },
            { name = "FishermansWife", file = "HerosOldHouse/Entities/FishermansWife", id = 72 },
            { name = "ExtraBooty", file = "HerosOldHouse/Entities/ExtraBooty", id = 73 },
        }
    },

    WaspBoss = {
        name = "Q_WaspBoss",        file = "WaspBoss/WaspBoss",
        id = 1008,
        section = "S_QWB",        entity_scripts = {
            { name = "GratefulVillagerSpawn", file = "WaspBoss/Entities/GratefulVillagerSpawn", id = 74 },
            { name = "WaspChaser",            file = "WaspBoss/Entities/WaspChaser",            id = 75 },
            { name = "WaspChaseWoman",        file = "WaspBoss/Entities/WaspChaseWoman",        id = 76 },
            { name = "WaspAttacker",          file = "WaspBoss/Entities/WaspAttacker",          id = 77 },
            { name = "WaspVictim",            file = "WaspBoss/Entities/WaspVictim",            id = 78 },
            { name = "FleeingWoman",          file = "WaspBoss/Entities/FleeingWoman",          id = 79 },
            { name = "WaspHelper",            file = "WaspBoss/Entities/WaspHelper",            id = 80 },
            { name = "QueenHornet",           file = "WaspBoss/Entities/QueenHornet",           id = 81 },
            { name = "HornetDrone",           file = "WaspBoss/Entities/HornetDrone",           id = 82 },
        }
    },

    DragonBossFight = {
        name = "Q_DragonBossFight",        file = "DragonBossFight/DragonBossFight",
        id = 1009,
        section = "S_QDBF",        entity_scripts = {
            { name = "Dragon", file = "DragonBossFight/Entities/Dragon", id = 83 },
        }
    },

    SummoningTheShip = {
        name = "Q_SummoningTheShip",        file = "SummoningTheShip/SummoningTheShip",
        id = 1010,
        section = "S_QSTS",        entity_scripts = {
            { name = "STS_BriarRose",        file = "SummoningTheShip/Entities/STS_BriarRose",        id = 84 },
            { name = "SummonerAttacker",     file = "SummoningTheShip/Entities/SummonerAttacker",     id = 85 },
            { name = "SummonerMinion",       file = "SummoningTheShip/Entities/SummonerMinion",       id = 86 },
            { name = "FireHeartHolder",      file = "SummoningTheShip/Entities/FireHeartHolder",      id = 87 },
            { name = "FireHeart",            file = "SummoningTheShip/Entities/FireHeart",            id = 88 },
            { name = "M_ActivateLighthouse", file = "SummoningTheShip/Entities/M_ActivateLighthouse", id = 89 },
        }
    },

    TentacleKrakenBossFight = {
        name = "Q_TentacleKrakenBossFight",        file = "TentacleKrakenBossFight/TentacleKrakenBossFight",
        id = 1011,
        section = "S_QTKBF",        entity_scripts = {
            { name = "KrakenMinion", file = "TentacleKrakenBossFight/Entities/KrakenMinion", id = 90 },
            { name = "M_Experience", file = "TentacleKrakenBossFight/Entities/M_Experience", id = 91 },
            { name = "TheKraken",    file = "TentacleKrakenBossFight/Entities/TheKraken",    id = 92 },
        }
    },

    Fisherman = {
        name = "V_Fisherman",        file = "Fisherman/Fisherman",
        id = 1012,
        section = "S_VFM",        entity_scripts = {
            { name = "Fisherman",              file = "Fisherman/Entities/Fisherman",              id = 93 },
            { name = "M_FishermanWaspSpawn",   file = "Fisherman/Entities/M_FishermanWaspSpawn",   id = 94 },
            { name = "FishermanBulletinBoard", file = "Fisherman/Entities/FishermanBulletinBoard", id = 95 },
            { name = "FishermanWasp",          file = "Fisherman/Entities/FishermanWasp",          id = 96 },
        }
    },

    OakValeRevisited = {
        name = "CS_OakValeRevisited",        file = "OakValeRevisited/OakValeRevisited",
        id = 1013,
        section = "CS_OVR",        entity_scripts = {}
    },

    ExpressionWait = {
        name = "Expression_Wait",        file = "ExpressionWait/ExpressionWait",
        id = 1014,
        section = "",        no_master_data = true,        entity_scripts = {}
    },

    ExpressionFollow = {
        name = "Expression_Follow",        file = "ExpressionFollow/ExpressionFollow",
        id = 1015,
        section = "",        no_master_data = true,        entity_scripts = {}
    },

    ExpressionSteal = {
        name = "Expression_Steal",        file = "ExpressionSteal/ExpressionSteal",
        id = 1016,
        section = "",        no_master_data = true,        entity_scripts = {}
    },

    ExpressionPickpocket = {
        name = "Expression_Pickpocket",        file = "ExpressionPickpocket/ExpressionPickpocket",
        id = 1017,
        section = "",        no_master_data = true,        entity_scripts = {}
    },

    ExpressionPicklock = {
        name = "Expression_Picklock",        file = "ExpressionPicklock/ExpressionPicklock",
        id = 1018,
        section = "",        no_master_data = true,        entity_scripts = {}
    },

    ExpressionDig = {
        name = "Expression_Dig",        file = "ExpressionDig/ExpressionDig",
        id = 1019,
        section = "",        no_master_data = true,        entity_scripts = {}
    },

    ExpressionFish = {
        name = "Expression_Fish",        file = "ExpressionFish/ExpressionFish",
        id = 1020,
        section = "",        no_master_data = true,        entity_scripts = {}
    },

    BowerstoneTownLifeIntro = {
        name = "Q_BowerstoneTownLifeIntro",        file = "BowerstoneTownLifeIntro/BowerstoneTownLifeIntro",
        id = 1021,
        section = "S_QBTLI",        entity_scripts = {
            { name = "BowerstoneIntroGuard",       file = "BowerstoneTownLifeIntro/Entities/BowerstoneIntroGuard",       id = 97 },
            { name = "BowerstoneIntroGuardToPosh", file = "BowerstoneTownLifeIntro/Entities/BowerstoneIntroGuardToPosh", id = 98 },
        }
    },

    TrophyDealer = {
        name = "V_TrophyDealer",        file = "TrophyDealer/TrophyDealer",
        id = 1022,
        section = "S_VTD",        entity_scripts = {
            { name = "TrophyDealerInCave", file = "TrophyDealer/Entities/TrophyDealerInCave", id = 99 },
            { name = "DemonDoorFace",      file = "TrophyDealer/Entities/DemonDoorFace",      id = 100 },
        }
    },

    ScytheInfo = {
        name = "QS_ScytheInfo",        file = "ScytheInfo/ScytheInfo",
        id = 1023,
        section = "S_QSSI",        entity_scripts = {
            { name = "ScytheMarker",     file = "ScytheInfo/Entities/ScytheMarker",     id = 101 },
            { name = "ScytheNearOracle", file = "ScytheInfo/Entities/ScytheNearOracle", id = 102 },
        }
    },

    SingingStones = {
        name = "V_SingingStones",        file = "SingingStones/SingingStones",
        id = 1024,
        section = "S_VSS",        entity_scripts = {
            { name = "SingingStone",    file = "SingingStones/Entities/SingingStone",    id = 103 },
            { name = "ManWithDoorName", file = "SingingStones/Entities/ManWithDoorName", id = 104 },
        }
    },

    RockTrollFirstEncounter = {
        name = "V_RockTrollFirstEncounter",        file = "RockTrollFirstEncounter/RockTrollFirstEncounter",
        id = 1025,
        section = "S_VRTFE",        entity_scripts = {
            { name = "RTFE_Sparrow",          file = "RockTrollFirstEncounter/Entities/RTFE_Sparrow",          id = 105 },
            { name = "RTFE_RockTroll",         file = "RockTrollFirstEncounter/Entities/RTFE_RockTroll",         id = 106 },
            { name = "M_RTFERockTrollTrigger", file = "RockTrollFirstEncounter/Entities/M_RTFERockTrollTrigger", id = 107 },
        }
    },

    BeardyBaldy = {
        name = "V_BeardyBaldy",        file = "BeardyBaldy/BeardyBaldy",
        id = 1026,
        section = "S_VBB",        entity_scripts = {
            { name = "BB_BeardyBaldyMan", file = "BeardyBaldy/Entities/BB_BeardyBaldyMan", id = 108 },
        }
    },

    LUAGameflow = {
        name = "Gameflow",        file = "LUAGameflow/LUAGameflow",
        id = 1027,
        section = "S_GF",        entity_scripts = {}
    },

    LUAGameflowAssistance = {
        name = "GameflowAssistance",        file = "LUAGameflowAssistance/LUAGameflowAssistance",
        id = 1028,
        section = "S_GFA",        entity_scripts = {}
    },

    NewOakValeIntro = {
        name = "Q_NewOakValeIntro",        file = "NewOakValeIntro/NewOakValeIntro",
        id = 1029,
        section = "S_QNOVI",        entity_scripts = {
            { name = "NOVI_LiveFather",    file = "NewOakValeIntro/Entities/NOVI_LiveFather",    id = 109 },
            { name = "NOVI_Theresa",       file = "NewOakValeIntro/Entities/NOVI_Theresa",       id = 110 },
            { name = "NOVI_Guard",         file = "NewOakValeIntro/Entities/NOVI_Guard",         id = 111 },
            { name = "NOVI_Villager",      file = "NewOakValeIntro/Entities/NOVI_Villager",      id = 112 },
            { name = "NOVI_Bully",         file = "NewOakValeIntro/Entities/NOVI_Bully",         id = 113 },
            { name = "NOVI_Victim",        file = "NewOakValeIntro/Entities/NOVI_Victim",        id = 114 },
            { name = "NOVI_TeddyGirl",     file = "NewOakValeIntro/Entities/NOVI_TeddyGirl",     id = 115 },
            { name = "NOVI_AffairMan",     file = "NewOakValeIntro/Entities/NOVI_AffairMan",     id = 116 },
            { name = "NOVI_AffairWoman",   file = "NewOakValeIntro/Entities/NOVI_AffairWoman",   id = 117 },
            { name = "NOVI_AffairWife",    file = "NewOakValeIntro/Entities/NOVI_AffairWife",    id = 118 },
            { name = "NOVI_BookTrader",    file = "NewOakValeIntro/Entities/NOVI_BookTrader",    id = 119 },
            { name = "NOVI_BarrelMan",     file = "NewOakValeIntro/Entities/NOVI_BarrelMan",     id = 120 },
            { name = "NOVI_BarrelThug",    file = "NewOakValeIntro/Entities/NOVI_BarrelThug",    id = 121 },
            { name = "NOVI_Barrel",        file = "NewOakValeIntro/Entities/NOVI_Barrel",        id = 122 },
            { name = "NOVI_CreatedBeetle", file = "NewOakValeIntro/Entities/NOVI_CreatedBeetle", id = 123 },
            { name = "OVI_DeadFather",     file = "NewOakValeIntro/Entities/OVI_DeadFather",     id = 124 },
        }
    },

    GuildTrainingWoodsMelee = {
        name = "Q_GuildTrainingWoodsMelee",        file = "GuildTrainingWoodsMelee/GuildTrainingWoodsMelee",
        id = 1030,
        section = "S_QGTWM",        entity_scripts = {
            { name = "ScorpionHome", file = "GuildTrainingWoodsMelee/Entities/ScorpionHome", id = 125 },
        }
    },

    GuildTraining = {
        name = "Q_GuildTraining",        file = "GuildTraining/GuildTraining",
        id = 1031,
        section = "S_QGT",        entity_scripts = {
            { name = "AppleGirl",           file = "GuildTraining/Entities/AppleGirl",           id = 126 },
            { name = "ApprenticeSpeedTest", file = "GuildTraining/Entities/ApprenticeSpeedTest", id = 127 },
            { name = "SpeedFriend",         file = "GuildTraining/Entities/SpeedFriend",         id = 128 },
            { name = "RaceMarker",          file = "GuildTraining/Entities/RaceMarker",          id = 129 },
            { name = "MeleeApprentice",     file = "GuildTraining/Entities/MeleeApprentice",     id = 130 },
            { name = "CombatApprentice",    file = "GuildTraining/Entities/CombatApprentice",    id = 131 },
            { name = "SkillApprentice",     file = "GuildTraining/Entities/SkillApprentice",     id = 132 },
            { name = "WillApprentice",      file = "GuildTraining/Entities/WillApprentice",      id = 133 },
            { name = "HeroBed",             file = "GuildTraining/Entities/HeroBed",             id = 134 },
            { name = "SkillTarget",         file = "GuildTraining/Entities/SkillTarget",         id = 135 },
            { name = "WillDummy",           file = "GuildTraining/Entities/WillDummy",           id = 136 },
            { name = "BirdKiller",          file = "GuildTraining/Entities/BirdKiller",          id = 137 },
            { name = "KillBird",            file = "GuildTraining/Entities/KillBird",            id = 138 },
            { name = "PreMeleeMaze",        file = "GuildTraining/Entities/PreMeleeMaze",        id = 139 },
        }
    },

    GuildTrainingDeparture = {
        name = "Q_GuildTrainingDeparture",        file = "GuildTrainingDeparture/GuildTrainingDeparture",
        id = 1032,
        section = "S_QGTD",        entity_scripts = {
            { name = "TheRealGuildmaster", file = "GuildTrainingDeparture/Entities/TheRealGuildmaster", id = 140 },
        }
    },

    GuildTrainingWoodsDeparture = {
        name = "Q_GuildTrainingWoodsDeparture",        file = "GuildTrainingWoodsDeparture/GuildTrainingWoodsDeparture",
        id = 1033,
        section = "S_QGTWD",        entity_scripts = {
            { name = "ArtifactThief", file = "GuildTrainingWoodsDeparture/Entities/ArtifactThief", id = 141 },
            { name = "FinalMaze",     file = "GuildTrainingWoodsDeparture/Entities/FinalMaze",     id = 142 },
            { name = "ScorpionHome",  file = "GuildTrainingWoodsDeparture/Entities/ScorpionHome",  id = 143 },
        }
    },

    GuildTrainingPreMelee = {
        name = "Q_GuildTrainingPreMelee",        file = "GuildTrainingPreMelee/GuildTrainingPreMelee",
        id = 1034,
        section = "S_QGTPM",        entity_scripts = {
            { name = "TheRealGuildmaster", file = "GuildTrainingPreMelee/Entities/TheRealGuildmaster", id = 144 },
            { name = "PreMeleeWhisper",    file = "GuildTrainingPreMelee/Entities/PreMeleeWhisper",    id = 145 },
            { name = "PreMeleeDummy",      file = "GuildTrainingPreMelee/Entities/PreMeleeDummy",      id = 146 },
        }
    },

    GuildTrainingMelee = {
        name = "Q_GuildTrainingMelee",        file = "GuildTrainingMelee/GuildTrainingMelee",
        id = 1035,
        section = "S_QGTM",        entity_scripts = {
            { name = "TheRealGuildmaster", file = "GuildTrainingMelee/Entities/TheRealGuildmaster", id = 147 },
            { name = "MeleeOpponent",      file = "GuildTrainingMelee/Entities/MeleeOpponent",      id = 148 },
            { name = "MeleeThunder",       file = "GuildTrainingMelee/Entities/MeleeThunder",       id = 149 },
        }
    },

    GuildTrainingSkill = {
        name = "Q_GuildTrainingSkill",        file = "GuildTrainingSkill/GuildTrainingSkill",
        id = 1036,
        section = "S_QGTS",        entity_scripts = {
            { name = "TheRealGuildmaster", file = "GuildTrainingSkill/Entities/TheRealGuildmaster", id = 150 },
        }
    },

    GuildTrainingWill = {
        name = "Q_GuildTrainingWill",        file = "GuildTrainingWill/GuildTrainingWill",
        id = 1037,
        section = "S_QGTW",        entity_scripts = {
            { name = "TheRealGuildmaster", file = "GuildTrainingWill/Entities/TheRealGuildmaster", id = 151 },
        }
    },

    GuildTrainingWoodsWill = {
        name = "Q_GuildTrainingWoodsWill",        file = "GuildTrainingWoodsWill/GuildTrainingWoodsWill",
        id = 1038,
        section = "S_QGTWW",        entity_scripts = {
            { name = "WillWhisper", file = "GuildTrainingWoodsWill/Entities/WillWhisper", id = 152 },
        }
    },

    OrchardFarmRaidGood = {
        name = "Q_OrchardFarmRaidGood",        file = "OrchardFarmRaidGood/OrchardFarmRaidGood",
        id = 1039,
        section = "S_QOFRG",        entity_scripts = {}
    },

    OrchardFarmRaidEvil = {
        name = "Q_OrchardFarmRaidEvil",        file = "OrchardFarmRaidEvil/OrchardFarmRaidEvil",
        id = 1040,
        section = "S_QOFRE",        entity_scripts = {}
    },

    OrchardFarmRaid = {
        name = "Q_OrchardFarmRaid",        file = "OrchardFarmRaid/OrchardFarmRaid",
        id = 1041,
        section = "S_QOFR",        entity_scripts = {
            { name = "TeamSpawn",              file = "OrchardFarmRaid/Entities/TeamSpawn",              id = 153 },
            { name = "Artefact",               file = "OrchardFarmRaid/Entities/Artefact",               id = 154 },
            { name = "CrateTeamMember",        file = "OrchardFarmRaid/Entities/CrateTeamMember",        id = 155 },
            { name = "OrchardFarmWhisper",     file = "OrchardFarmRaid/Entities/OrchardFarmWhisper",     id = 156 },
            { name = "FarmRearEntrance",       file = "OrchardFarmRaid/Entities/FarmRearEntrance",       id = 157 },
            { name = "M_WhisperFarmRaidIntro", file = "OrchardFarmRaid/Entities/M_WhisperFarmRaidIntro", id = 158 },
            { name = "MK_OFI_GWLL_WHIS2",      file = "OrchardFarmRaid/Entities/MK_OFI_GWLL_WHIS2",      id = 159 },
        }
    },

    TraderEscort = {
        name = "Q_TraderEscort",        file = "TraderEscort/TraderEscort",
        id = 1042,
        section = "S_QTE",        entity_scripts = {
            { name = "DarkwoodTrader",          file = "TraderEscort/Entities/DarkwoodTrader",          id = 160 },
            { name = "FleshEatingBalverine",    file = "TraderEscort/Entities/FleshEatingBalverine",    id = 161 },
            { name = "InfectedBalverine",       file = "TraderEscort/Entities/InfectedBalverine",       id = 162 },
            { name = "TraderComment",           file = "TraderEscort/Entities/TraderComment",           id = 163 },
            { name = "DarkwoodAssassinSpawn",   file = "TraderEscort/Entities/DarkwoodAssassinSpawn",   id = 164 },
            { name = "DarkwoodBalverineTrader", file = "TraderEscort/Entities/DarkwoodBalverineTrader", id = 165 },
            { name = "RockTrollTrigger",        file = "TraderEscort/Entities/RockTrollTrigger",        id = 166 },
            { name = "DarkwoodRockTroll",       file = "TraderEscort/Entities/DarkwoodRockTroll",       id = 167 },
            { name = "MagicBarrier",            file = "TraderEscort/Entities/MagicBarrier",            id = 168 },
            { name = "TE_BanditLeader",         file = "TraderEscort/Entities/TE_BanditLeader",         id = 169 },
            { name = "BanditCronies",           file = "TraderEscort/Entities/BanditCronies",           id = 170 },
            { name = "DW5_Balv",                file = "TraderEscort/Entities/DW5_Balv",                id = 171 },
            { name = "EndTrader",               file = "TraderEscort/Entities/EndTrader",               id = 172 },
        }
    },

    HobbeToothContest = {
        name = "Q_HobbeToothContest",        file = "HobbeToothContest/HobbeToothContest",
        id = 1043,
        section = "S_QHTC",        entity_scripts = {
            { name = "Q_HobbeToothHobbe",   file = "HobbeToothContest/Entities/Q_HobbeToothHobbe",   id = 173 },
            { name = "Q_HobbeToothWhisper", file = "HobbeToothContest/Entities/Q_HobbeToothWhisper", id = 174 },
            { name = "OrchardFarmFarmer",   file = "HobbeToothContest/Entities/OrchardFarmFarmer",   id = 175 },
            { name = "DrinkingHobbe",       file = "HobbeToothContest/Entities/DrinkingHobbe",       id = 176 },
            { name = "DrinkersReactMarker", file = "HobbeToothContest/Entities/DrinkersReactMarker", id = 177 },
            { name = "SpawnNewHobbe",       file = "HobbeToothContest/Entities/SpawnNewHobbe",       id = 178 },
            { name = "HobbeBarrel",         file = "HobbeToothContest/Entities/HobbeBarrel",         id = 179 },
        }
    },

    SickChild = {
        name = "V_SickChild",        file = "SickChild/SickChild",
        id = 1044,
        section = "S_VSC",        entity_scripts = {
            { name = "SickChildsMother",     file = "SickChild/Entities/SickChildsMother",     id = 180 },
            { name = "SickChild",            file = "SickChild/Entities/SickChild",            id = 181 },
            { name = "SickChildsSister",     file = "SickChild/Entities/SickChildsSister",     id = 182 },
            { name = "Witch",                file = "SickChild/Entities/Witch",                id = 183 },
            { name = "ManInLove",            file = "SickChild/Entities/ManInLove",            id = 184 },
            { name = "MansLover",            file = "SickChild/Entities/MansLover",            id = 185 },
            { name = "IngredientOwner",      file = "SickChild/Entities/IngredientOwner",      id = 186 },
            { name = "TalkingTrader1",       file = "SickChild/Entities/TalkingTrader1",       id = 187 },
            { name = "TalkingTrader2",       file = "SickChild/Entities/TalkingTrader2",       id = 188 },
            { name = "WomanToAttract",       file = "SickChild/Entities/WomanToAttract",       id = 189 },
            { name = "SickChildFishingSpot", file = "SickChild/Entities/SickChildFishingSpot", id = 190 },
        }
    },

    DemonDoors = {
        name = "V_DemonDoors",        file = "DemonDoors/DemonDoors",
        id = 1045,
        section = "S_DDRS",        entity_scripts = {
            { name = "DF_ShineLight",       file = "DemonDoors/Entities/DF_ShineLight",       id = 191 },
            { name = "DF_ThunderHelmet",    file = "DemonDoors/Entities/DF_ThunderHelmet",    id = 192 },
            { name = "DF_CombatMult",       file = "DemonDoors/Entities/DF_CombatMult",       id = 193 },
            { name = "DF_Dragon",           file = "DemonDoors/Entities/DF_Dragon",           id = 194 },
            { name = "DF_SummonsCreatures", file = "DemonDoors/Entities/DF_SummonsCreatures", id = 195 },
            { name = "DF_BeEvil",           file = "DemonDoors/Entities/DF_BeEvil",           id = 196 },
            { name = "DF_DoDamage",         file = "DemonDoors/Entities/DF_DoDamage",         id = 197 },
            { name = "DF_EatPies",          file = "DemonDoors/Entities/DF_EatPies",          id = 198 },
            { name = "DF_GiveGift",         file = "DemonDoors/Entities/DF_GiveGift",         id = 199 },
            { name = "DF_DressAsBandit",    file = "DemonDoors/Entities/DF_DressAsBandit",    id = 200 },
            { name = "DF_ThreeSuits",       file = "DemonDoors/Entities/DF_ThreeSuits",       id = 201 },
            { name = "DF_MarryLadyGrey",    file = "DemonDoors/Entities/DF_MarryLadyGrey",    id = 202 },
            { name = "DF_SexMad",           file = "DemonDoors/Entities/DF_SexMad",           id = 203 },
            { name = "DF_KeyHoarder",       file = "DemonDoors/Entities/DF_KeyHoarder",       id = 204 },
        }
    },

    ChickenKicking = {
        name = "V_ChickenKicking",        file = "ChickenKicking/ChickenKicking",
        id = 1046,
        section = "S_VCK",        entity_scripts = {
            { name = "ChickenMaster", file = "ChickenKicking/Entities/ChickenMaster", id = 205 },
            { name = "ChickenSign",   file = "ChickenKicking/Entities/ChickenSign",   id = 206 },
            { name = "KickedChicken", file = "ChickenKicking/Entities/KickedChicken", id = 207 },
            { name = "Spectator",     file = "ChickenKicking/Entities/Spectator",     id = 208 },
        }
    },
    HobbeCave = {
        name = "Q_HobbeCave",        file = "HobbeCave/HobbeCave",
        id = 1047,
        section = "S_QHC",        entity_scripts = {
            { name = "HobbeSpawn",             file = "HobbeCave/Entities/HobbeSpawn",             id = 209 },
            { name = "HobbeTorrent",           file = "HobbeCave/Entities/HobbeTorrent",           id = 210 },
            { name = "HobbeRoaming",           file = "HobbeCave/Entities/HobbeRoaming",           id = 211 },
            { name = "HobbeLeader",            file = "HobbeCave/Entities/HobbeLeader",            id = 212 },
            { name = "HobbeLarder",            file = "HobbeCave/Entities/HobbeLarder",            id = 213 },
            { name = "Granny",                 file = "HobbeCave/Entities/Granny",                 id = 214 },
            { name = "Nymph",                  file = "HobbeCave/Entities/Nymph",                  id = 215 },
            { name = "James",                  file = "HobbeCave/Entities/James",                  id = 216 },
            { name = "JamesCommentMarker",     file = "HobbeCave/Entities/JamesCommentMarker",     id = 217 },
            { name = "JamesCommentMarkerAdv",  file = "HobbeCave/Entities/JamesCommentMarkerAdv",  id = 218 },
            { name = "BanditCommentMarker",    file = "HobbeCave/Entities/BanditCommentMarker",    id = 219 },
            { name = "BanditSacrifice",        file = "HobbeCave/Entities/BanditSacrifice",        id = 220 },
            { name = "BanditInRoomSample",     file = "HobbeCave/Entities/BanditInRoomSample",     id = 221 },
            { name = "CheckTheSilverKeyChest", file = "HobbeCave/Entities/CheckTheSilverKeyChest", id = 222 },
            { name = "InvisibleCage",          file = "HobbeCave/Entities/InvisibleCage",          id = 223 },
        }
    },
    TravellingHeroes = {
        name = "V_TravellingHeroes",        file = "TravellingHeroes/TravellingHeroes",
        id = 1048,
        section = "S_VTH",        entity_scripts = {
            { name = "TH_ThunderBoy",             file = "TravellingHeroes/Entities/TH_ThunderBoy",             id = 224 },
            { name = "TH_ThunderGirl",            file = "TravellingHeroes/Entities/TH_ThunderGirl",            id = 225 },
            { name = "TH_Maze",                   file = "TravellingHeroes/Entities/TH_Maze",                   id = 226 },
            { name = "TH_Thunder",                file = "TravellingHeroes/Entities/TH_Thunder",                id = 227 },
            { name = "TH_Whisper",                file = "TravellingHeroes/Entities/TH_Whisper",                id = 228 },
            { name = "TH_SnowTroll",              file = "TravellingHeroes/Entities/TH_SnowTroll",              id = 229 },
            { name = "TH_Trigger_Bowerstone",     file = "TravellingHeroes/Entities/TH_Trigger_Bowerstone",     id = 230 },
            { name = "TH_Trigger_Guild_Maze",     file = "TravellingHeroes/Entities/TH_Trigger_Guild_Maze",     id = 231 },
            { name = "TH_Trigger_Guild_Rose",     file = "TravellingHeroes/Entities/TH_Trigger_Guild_Rose",     id = 232 },
            { name = "TH_Trigger_Oakvale",        file = "TravellingHeroes/Entities/TH_Trigger_Oakvale",        id = 233 },
            { name = "TH_Trigger_Oakvale_Gossip", file = "TravellingHeroes/Entities/TH_Trigger_Oakvale_Gossip", id = 234 },
            { name = "TH_MagicBarrier",           file = "TravellingHeroes/Entities/TH_MagicBarrier",           id = 235 },
            { name = "TH_Trigger_NorthernWastes", file = "TravellingHeroes/Entities/TH_Trigger_NorthernWastes", id = 236 },
        }
    },
    TourGuide = {
        name = "V_TourGuide",        file = "TourGuide/TourGuide",
        id = 1049,
        section = "S_VTG",        entity_scripts = {
            { name = "TourGuideGuide",    file = "TourGuide/Entities/TourGuideGuide",    id = 237 },
            { name = "TourGuideFollower", file = "TourGuide/Entities/TourGuideFollower", id = 238 },
        }
    },
    PicnicAreaAfterWaspBoss = {
        name = "V_PicnicAreaAfterWaspBoss",        file = "PicnicAreaAfterWaspBoss/PicnicAreaAfterWaspBoss",
        id = 1050,
        section = "S_VPAAWB",        entity_scripts = {
            { name = "PAAWB_Villager", file = "PicnicAreaAfterWaspBoss/Entities/PAAWB_Villager", id = 239 },
            { name = "PAAWB_Guard",    file = "PicnicAreaAfterWaspBoss/Entities/PAAWB_Guard",    id = 240 },
        }
    },
    IntroductionToTrophies = {
        name = "V_IntroductionToTrophies",        file = "IntroductionToTrophies/IntroductionToTrophies",
        id = 1051,
        section = "S_VITT",        entity_scripts = {
            { name = "BriarRose",            file = "IntroductionToTrophies/Entities/BriarRose",            id = 241 },
            { name = "TrophiesIntroWatcher", file = "IntroductionToTrophies/Entities/TrophiesIntroWatcher", id = 242 },
            { name = "TrophiesBriarTrophy",  file = "IntroductionToTrophies/Entities/TrophiesBriarTrophy",  id = 243 },
            { name = "TrophiesIntroTable",   file = "IntroductionToTrophies/Entities/TrophiesIntroTable",   id = 244 },
        }
    },
    BeggarAndChild = {
        name = "V_BeggarAndChild",        file = "BeggarAndChild/BeggarAndChild",
        id = 1052,
        section = "S_VBAC",        entity_scripts = {
            { name = "LookoutPointBeggar", file = "BeggarAndChild/Entities/LookoutPointBeggar", id = 245 },
            { name = "BeggarBully",        file = "BeggarAndChild/Entities/BeggarBully",        id = 246 },
        }
    },
    GhostGrannyNecklace = {
        name = "V_GhostGrannyNecklace",        file = "GhostGrannyNecklace/GhostGrannyNecklace",
        id = 1053,
        section = "S_VGGN",        entity_scripts = {
            { name = "GhostGrannyNecklace",      file = "GhostGrannyNecklace/Entities/GhostGrannyNecklace",      id = 247 },
            { name = "GhostGrannyDaughterInLaw", file = "GhostGrannyNecklace/Entities/GhostGrannyDaughterInLaw", id = 248 },
            { name = "GhostGrannySon",           file = "GhostGrannyNecklace/Entities/GhostGrannySon",           id = 249 },
        }
    },
    GuildMaster = {
        name = "V_GuildMaster",        file = "GuildMaster/GuildMaster",
        id = 1054,
        section = "S_VGM",        entity_scripts = {
            { name = "GuildMasterGameFlow", file = "GuildMaster/Entities/GuildMasterGameFlow", id = 250 },
        }
    },
    TalentlessBard = {
        name = "V_TalentlessBard",        file = "TalentlessBard/TalentlessBard",
        id = 1055,
        section = "S_VTB",        entity_scripts = {
            { name = "TB_BardSpawnPoint", file = "TalentlessBard/Entities/TB_BardSpawnPoint", id = 251 },
            { name = "TB_Bard",           file = "TalentlessBard/Entities/TB_Bard",           id = 252 },
        }
    },
    GlobalWatchForHeroDeath = {
        name = "Global_WatchForHeroDeath",        file = "GlobalWatchForHeroDeath/GlobalWatchForHeroDeath",
        id = 1056,
        section = "",        no_master_data = true,        entity_scripts = {}
    },
    GlobalDebugCycleThroughSpeech = {
        name = "Global_DebugCycleThroughSpeech",        file = "GlobalDebugCycleThroughSpeech/GlobalDebugCycleThroughSpeech",
        id = 1057,
        section = "",        no_master_data = true,        entity_scripts = {}
    },
    GlobalTeleportToHeroGuild = {
        name = "Global_TeleportToHeroGuild",        file = "GlobalTeleportToHeroGuild/GlobalTeleportToHeroGuild",
        id = 1058,
        section = "",        no_master_data = true,        entity_scripts = {}
    },
    GlobalToggleTimeDisplay = {
        name = "Global_ToggleTimeDisplay",        file = "GlobalToggleTimeDisplay/GlobalToggleTimeDisplay",
        id = 1059,
        section = "",        no_master_data = true,        entity_scripts = {}
    },
    GlobalGiveHeroItemsFromRewardChest = {
        name = "Global_GiveHeroItemsFromRewardChest",        file = "GlobalGiveHeroItemsFromRewardChest/GlobalGiveHeroItemsFromRewardChest",
        id = 1060,
        section = "",        no_master_data = true,        entity_scripts = {}
    },
    GlobalOpenChest = {
        name = "Global_OpenChest",        file = "GlobalOpenChest/GlobalOpenChest",
        id = 1061,
        section = "",        no_master_data = true,        entity_scripts = {}
    },
    PersonalScriptMain = {
        name = "PersonalScriptMain",        file = "PersonalScriptMain/PersonalScriptMain",
        id = 1062,
        section = "S_PSM",        entity_scripts = {}
    },
    LadyGreyWifeManager = {
        name = "LadyGreyWifeManager",        file = "LadyGreyWifeManager/LadyGreyWifeManager",
        id = 1063,
        section = "S_LGWM",        entity_scripts = {}
    },
    PersonalScript_GlobalThings = {
        name = "PersonalScript_GlobalThings",        file = "PersonalScript_GlobalThings/PersonalScript_GlobalThings",
        id = 1064,
        section = "S_PSGT",        entity_scripts = {
            { name = "ClickableDoor",                 file = "PersonalScript_GlobalThings/Entities/ClickableDoor",                 id = 253 },
            { name = "TeleportPoint",                 file = "PersonalScript_GlobalThings/Entities/TeleportPoint",                 id = 254 },
            { name = "HERO_GUILD_TELEPORT_MARKER",    file = "PersonalScript_GlobalThings/Entities/HERO_GUILD_TELEPORT_MARKER",    id = 255 },
            { name = "BowerstoneTeleportPointMarker", file = "PersonalScript_GlobalThings/Entities/BowerstoneTeleportPointMarker", id = 256 },
            { name = "OF_MainGates",                  file = "PersonalScript_GlobalThings/Entities/OF_MainGates",                  id = 257 },
            { name = "KG_Gate",                       file = "PersonalScript_GlobalThings/Entities/KG_Gate",                       id = 258 },
            { name = "DragonGate",                    file = "PersonalScript_GlobalThings/Entities/DragonGate",                    id = 259 },
            { name = "TestGateSwitch",                file = "PersonalScript_GlobalThings/Entities/TestGateSwitch",                id = 260 },
            { name = "InvisibleBarrier",              file = "PersonalScript_GlobalThings/Entities/InvisibleBarrier",              id = 261 },
            { name = "BSGateGuard",                   file = "PersonalScript_GlobalThings/Entities/BSGateGuard",                   id = 262 },
            { name = "TargetForKey",                  file = "PersonalScript_GlobalThings/Entities/TargetForKey",                  id = 263 },
            { name = "EndGameBarrier",                file = "PersonalScript_GlobalThings/Entities/EndGameBarrier",                id = 264 },
            { name = "LadyGreysBed",                  file = "PersonalScript_GlobalThings/Entities/LadyGreysBed",                  id = 265 },
            { name = "ArcheryCompetitionSignpost",    file = "PersonalScript_GlobalThings/Entities/ArcheryCompetitionSignpost",    id = 266 },
            { name = "MK_HS2_SOUL",                   file = "PersonalScript_GlobalThings/Entities/MK_HS2_SOUL",                   id = 267 },
            { name = "MK_HS3_SOUL",                   file = "PersonalScript_GlobalThings/Entities/MK_HS3_SOUL",                   id = 268 },
            { name = "MK_HSE_SOUL",                   file = "PersonalScript_GlobalThings/Entities/MK_HSE_SOUL",                   id = 269 },
        }
    },
    HeroBoasts = {
        name = "HeroBoasts",        file = "HeroBoasts/HeroBoasts",
        id = 1065,
        section = "S_HB",        entity_scripts = {}
    },
    BookCollecting = {
        name = "V_BookCollecting",        file = "BookCollecting/BookCollecting",
        id = 1066,
        section = "S_VBC",        entity_scripts = {
            BS_Teacher = { id = 270, file = "BookCollecting/Entities/BS_Teacher" },
        }
    },
    ChapelOfEvil = {
        name = "V_ChapelOfEvil",        file = "ChapelOfEvil/ChapelOfEvil",
        id = 1067,
        section = "S_VCOE",        entity_scripts = {
            COE_AcolyteEvil = { id = 271, file = "ChapelOfEvil/Entities/COE_AcolyteEvil" },
            COE_AltarEvil   = { id = 272, file = "ChapelOfEvil/Entities/COE_AltarEvil" },
            COE_Victim      = { id = 273, file = "ChapelOfEvil/Entities/COE_Victim" },
        }
    },
    BanditToll = {
        name = "V_BanditToll",        file = "BanditToll/BanditToll",
        id = 1068,
        section = "S_VBT",        entity_scripts = {
            M_TollBandit     = { id = 274, file = "BanditToll/Entities/M_TollBandit" },
            TollBandit       = { id = 275, file = "BanditToll/Entities/TollBandit" },
            M_TauntingBandit = { id = 276, file = "BanditToll/Entities/M_TauntingBandit" },
            TauntingBandit   = { id = 277, file = "BanditToll/Entities/TauntingBandit" },
            BlockingBandit   = { id = 278, file = "BanditToll/Entities/BlockingBandit" },
            ReluctantTrader  = { id = 279, file = "BanditToll/Entities/ReluctantTrader" },
            SafeTrader       = { id = 280, file = "BanditToll/Entities/SafeTrader" },
            M_BanditLeader   = { id = 281, file = "BanditToll/Entities/M_BanditLeader" },
            BanditLeader     = { id = 282, file = "BanditToll/Entities/BanditLeader" },
            GuildSealWarning = { id = 283, file = "BanditToll/Entities/GuildSealWarning" },
        }
    },
    ParanoidWhispers = {
        name = "V_ParanoidWhispers",        file = "ParanoidWhispers/ParanoidWhispers",
        id = 1069,
        section = "S_VPW",        entity_scripts = {
            SecretWhisperingMan    = { id = 284, file = "ParanoidWhispers/Entities/SecretWhisperingMan" },
            SecretWhisperingFriend = { id = 285, file = "ParanoidWhispers/Entities/SecretWhisperingFriend" },
            PW_NecklaceDiggingSpot = { id = 286, file = "ParanoidWhispers/Entities/PW_NecklaceDiggingSpot" },
        }
    },
    RandomPopulationSim = {
        name = "V_RandomPopulationSim",        file = "RandomPopulationSim/RandomPopulationSim",
        id = 1070,
        section = "S_VRPS",        entity_scripts = {
            RandomPopulationVillager = { id = 287, file = "RandomPopulationSim/Entities/RandomPopulationCreature" },
            RandomPopulationGuard    = { id = 288, file = "RandomPopulationSim/Entities/RandomPopulationCreature" },
            RandomPopulationBandit   = { id = 289, file = "RandomPopulationSim/Entities/RandomPopulationCreature" },
        }
    },
    BodyGuard = {
        name = "V_BodyGuard",        file = "BodyGuard/BodyGuard",
        id = 1071,
        section = "S_VBGu",        entity_scripts = {
            BodyGuard                     = { id = 290, file = "BodyGuard/Entities/BodyGuard" },
            HenchmanComment               = { id = 291, file = "BodyGuard/Entities/HenchmanComment" },
            HenchmanRegionEntranceComment = { id = 292, file = "BodyGuard/Entities/HenchmanRegionEntranceComment" },
            HenchmanRegionExitComment     = { id = 293, file = "BodyGuard/Entities/HenchmanRegionExitComment" },
            M_BodyGuardRespawn            = { id = 294, file = "BodyGuard/Entities/M_BodyGuardRespawn" },
        }
    },
    AmbushScam = {
        name = "V_AmbushScam",        file = "AmbushScam/AmbushScam",
        id = 1072,
        section = "S_VAS",        entity_scripts = {
            AS_Ambusher  = { id = 295, file = "AmbushScam/Entities/AS_Ambusher" },
            AS_Trickster = { id = 296, file = "AmbushScam/Entities/AS_Trickster" },
            AS_Buddy     = { id = 297, file = "AmbushScam/Entities/AS_Buddy" },
        }
    },
    AssassinAttacks = {
        name = "V_AssassinAttacks",        file = "AssassinAttacks/AssassinAttacks",
        id = 1073,
        section = "S_VAA",        entity_scripts = {
            M_AssassinTrigger   = { id = 298, file = "AssassinAttacks/Entities/M_AssassinTrigger" },
            AttackingAssassin   = { id = 299, file = "AssassinAttacks/Entities/AttackingAssassin" },
            ChestHidingAssassin = { id = 300, file = "AssassinAttacks/Entities/ChestHidingAssassin" },
            AssassinChest       = { id = 301, file = "AssassinAttacks/Entities/AssassinChest" },
        }
    },
    TempleOfLight = {
        name = "V_TempleOfLight",        file = "TempleOfLight/TempleOfLight",
        id = 1074,
        section = "S_VTOL",        entity_scripts = {
            TOL_AcolyteGood = { id = 302, file = "TempleOfLight/Entities/TOL_AcolyteGood" },
            TOL_AltarGood   = { id = 303, file = "TempleOfLight/Entities/TOL_AltarGood" },
        }
    },
    ArcheryCompetition = {
        name = "V_ArcheryCompetition",        file = "ArcheryCompetition/ArcheryCompetition",
        id = 1075,
        section = "S_VAC",        entity_scripts = {
            AC_Owner         = { id = 304, file = "ArcheryCompetition/Entities/AC_Owner" },
            AC_DummyStatic   = { id = 305, file = "ArcheryCompetition/Entities/AC_DummyStatic" },
            AC_DummyMoving   = { id = 306, file = "ArcheryCompetition/Entities/AC_DummyMoving" },
            M_AC_DummyStatic = { id = 307, file = "ArcheryCompetition/Entities/M_AC_DummyStatic" },
            M_AC_DummyMoving = { id = 308, file = "ArcheryCompetition/Entities/M_AC_DummyMoving" },
        }
    },
    HauntedHouse = {
        name = "V_HauntedHouse",        file = "HauntedHouse/HauntedHouse",
        id = 1076,
        section = "S_VHH",        entity_scripts = {
            M_UndeadHere      = { id = 309, file = "HauntedHouse/Entities/M_UndeadHere" },
            HHUndead          = { id = 310, file = "HauntedHouse/Entities/HHUndead" },
            M_QuestControl    = { id = 311, file = "HauntedHouse/Entities/M_QuestControl" },
            M_HeroInsideHouse = { id = 312, file = "HauntedHouse/Entities/M_HeroInsideHouse" },
        }
    },
    FisticuffsClub = {
        name = "V_FisticuffsClub",        file = "FisticuffsClub/FisticuffsClub",
        id = 1077,
        section = "S_VFCC",        entity_scripts = {
            FisticuffsClubRing = { id = 313, file = "FisticuffsClub/Entities/FisticuffsClubRing" },
            FisticuffsMember   = { id = 314, file = "FisticuffsClub/Entities/FisticuffsMember" },
            Tyler              = { id = 315, file = "FisticuffsClub/Entities/Tyler" },
            RingFighter        = { id = 316, file = "FisticuffsClub/Entities/RingFighter" },
        }
    },
    Bordello = {
        name = "V_Bordello",        file = "Bordello/Bordello",
        id = 1078,
        section = "S_VB",        entity_scripts = {
            Madame           = { id = 317, file = "Bordello/Entities/Madame" },
            BordelloLady     = { id = 318, file = "Bordello/Entities/BordelloLady" },
            BordelloGuard    = { id = 319, file = "Bordello/Entities/BordelloGuard" },
            Magicman         = { id = 320, file = "Bordello/Entities/Magicman" },
            BordelloClient   = { id = 321, file = "Bordello/Entities/BordelloClient" },
            M_HeroDownstairs = { id = 322, file = "Bordello/Entities/M_HeroDownstairs" },
            BordelloEntrance = { id = 323, file = "Bordello/Entities/BordelloEntrance" },
        }
    },
    HiddenBooty = {
        name = "V_HiddenBooty",        file = "HiddenBooty/HiddenBooty",
        id = 1079,
        section = "S_VHB",        entity_scripts = {
            M_HiddenBooty = { id = 324, file = "HiddenBooty/Entities/M_HiddenBooty" },
        }
    },
    LostTrader = {
        name = "V_LostTrader",        file = "LostTrader/LostTrader",
        id = 1080,
        section = "S_VLT",        entity_scripts = {
            LostTraderTrader      = { id = 325, file = "LostTrader/Entities/LostTraderTrader" },
            LostTraderBrother     = { id = 326, file = "LostTrader/Entities/LostTraderBrother" },
            LostTraderBanditSpawn = { id = 327, file = "LostTrader/Entities/LostTraderBanditSpawn" },
        }
    },
    MayorsInvitation = {
        name = "V_MayorsInvitation",        file = "MayorsInvitation/MayorsInvitation",
        id = 1081,
        section = "S_VMI",        entity_scripts = {
            LadyGrey      = { id = 328, file = "MayorsInvitation/Entities/LadyGrey" },
            WiseVillager  = { id = 329, file = "MayorsInvitation/Entities/WiseVillager" },
            MI_InfoKeeper = { id = 330, file = "MayorsInvitation/Entities/MI_InfoKeeper" },
        }
    },
    ExposeMayor = {
        name = "V_ExposeMayor",        file = "ExposeMayor/ExposeMayor",
        id = 1082,
        section = "S_VEM",        entity_scripts = {
            EM_SuspiciousVillager = { id = 331, file = "ExposeMayor/Entities/EM_SuspiciousVillager" },
            EM_Sheriff            = { id = 332, file = "ExposeMayor/Entities/EM_Sheriff" },
            EM_FlashLightPoint    = { id = 333, file = "ExposeMayor/Entities/EM_FlashLightPoint" },
            EM_Rhodri             = { id = 334, file = "ExposeMayor/Entities/EM_Rhodri" },
            HH_CellarDoor         = { id = 335, file = "ExposeMayor/Entities/HH_CellarDoor" },
        }
    },
    HeroDuel = {
        name = "V_HeroDuel",        file = "HeroDuel/HeroDuel",
        id = 1083,
        section = "S_VHD",        entity_scripts = {
            Thunder   = { id = 336, file = "HeroDuel/Entities/Thunder" },
            Spectator = { id = 337, file = "HeroDuel/Entities/Spectator" },
        }
    },
    MurderTwistFinal = {
        name = "V_MurderTwistFinal",        file = "MurderTwistFinal/MurderTwistFinal",
        id = 1084,
        section = "S_VMTF",        entity_scripts = {
            MurderTwistSheriff       = { id = 338, file = "MurderTwistFinal/Entities/MurderTwistSheriff" },
            MurderTwistSheriffGuard  = { id = 339, file = "MurderTwistFinal/Entities/MurderTwistSheriffGuard" },
            MurderTwistAssassin      = { id = 340, file = "MurderTwistFinal/Entities/MurderTwistAssassin" },
            MurderTwistAssassinGuard = { id = 341, file = "MurderTwistFinal/Entities/MurderTwistAssassinGuard" },
        }
    },
    Oracle = {
        name = "V_Oracle",        file = "Oracle/Oracle",
        id = 1085,
        section = "S_VO",        entity_scripts = {
            VO_OracleMarker = { id = 342, file = "Oracle/Entities/VO_OracleMarker" },
            VO_Woman        = { id = 343, file = "Oracle/Entities/VO_Woman" },
        }
    },
    SwordInTheStone = {
        name = "V_SwordInTheStone",        file = "SwordInTheStone/SwordInTheStone",
        id = 1086,
        section = "S_VSITS",        entity_scripts = {
            SwordOfStrength = { id = 344, file = "SwordInTheStone/Entities/SwordOfStrength" },
            SwordCrowd      = { id = 345, file = "SwordInTheStone/Entities/SwordCrowd" },
        }
    },
    BanditCamp = {
        name = "Q_BanditCamp",        file = "BanditCamp/BanditCamp",
        id = 1087,
        section = "S_QBC",        entity_scripts = {
            Gate1GuardOuter = { id = 346, file = "BanditCamp/Entities/Gate1GuardOuter" },
            Gate1GuardInner = { id = 347, file = "BanditCamp/Entities/Gate1GuardInner" },
        }
    },
    WhiteBalverineKnotholeGlade = {
        name = "Q_WhiteBalverineKnotholeGlade",        file = "WhiteBalverineKnotholeGlade/WhiteBalverineKnotholeGlade",
        id = 1088,
        section = "S_QWBKG",        entity_scripts = {
            WB_Villager       = { id = 348, file = "WhiteBalverineKnotholeGlade/Entities/WB_Villager" },
            WB_WhiteBalverine = { id = 349, file = "WhiteBalverineKnotholeGlade/Entities/WB_WhiteBalverine" },
            WB_ScaredVillager = { id = 350, file = "WhiteBalverineKnotholeGlade/Entities/WB_ScaredVillager" },
            WB_Guard1         = { id = 351, file = "WhiteBalverineKnotholeGlade/Entities/WB_Guard1" },
            WB_Guard2         = { id = 352, file = "WhiteBalverineKnotholeGlade/Entities/WB_Guard2" },
            KG_Chief          = { id = 353, file = "WhiteBalverineKnotholeGlade/Entities/KG_Chief" },
        }
    },

    KnotholeGladeGates = {
        name = "V_KnotholeGladeGates",        file = "KnotholeGladeGates/KnotholeGladeGates",
        id = 1089,
        section = "S_VKGG",        entity_scripts = {
            KGG_VillagerOutside   = { id = 354, file = "KnotholeGladeGates/Entities/KGG_VillagerOutside" },
            KGG_SurpriseBalverine = { id = 355, file = "KnotholeGladeGates/Entities/KGG_SurpriseBalverine" },
        }
    },

    WhiteBalverineWW = {
        name = "Q_WhiteBalverineWW",        file = "WhiteBalverineWW/WhiteBalverineWW",
        id = 1090,
        section = "S_QWBW",        entity_scripts = {
            KG_Chief              = { id = 356, file = "WhiteBalverineWW/Entities/KG_Chief" },
            WBWW_WhiteBalverine   = { id = 357, file = "WhiteBalverineWW/Entities/WBWW_WhiteBalverine" },
            WBWW_SoldierBalverine = { id = 358, file = "WhiteBalverineWW/Entities/WBWW_SoldierBalverine" },
        }
    },

    OakValeBanditRaid = {
        name = "Q_OakValeBanditRaid",        file = "OakValeBanditRaid/OakValeBanditRaid",
        id = 1091,
        section = "S_QOVBR",        entity_scripts = {
            M_RestartMarker        = { id = 359, file = "OakValeBanditRaid/Entities/M_RestartMarker" },
            OakValeBanditRaidBandit = { id = 360, file = "OakValeBanditRaid/Entities/OakValeBanditRaidBandit" },
        }
    },

    BanditCampBossBattle = {
        name = "Q_BanditCampBossBattle",        file = "BanditCampBossBattle/BanditCampBossBattle",
        id = 1092,
        section = "S_QBCBB",        entity_scripts = {
            Gate2Guard1      = { id = 361, file = "BanditCampBossBattle/Entities/Gate2Guard1" },
            BCGameMaster     = { id = 362, file = "BanditCampBossBattle/Entities/BCGameMaster" },
            AssassinMarker   = { id = 363, file = "BanditCampBossBattle/Entities/AssassinMarker" },
            Assassin1        = { id = 364, file = "BanditCampBossBattle/Entities/Assassin1" },
            Assassin2        = { id = 365, file = "BanditCampBossBattle/Entities/Assassin2" },
            Assassin3        = { id = 366, file = "BanditCampBossBattle/Entities/Assassin3" },
            Gate3Guard       = { id = 367, file = "BanditCampBossBattle/Entities/Gate3Guard" },
            CampHostage      = { id = 368, file = "BanditCampBossBattle/Entities/CampHostage" },
            CampHostage2     = { id = 369, file = "BanditCampBossBattle/Entities/CampHostage2" },
            CampHostageDoor  = { id = 370, file = "BanditCampBossBattle/Entities/CampHostageDoor" },
            CampHostageGuard = { id = 371, file = "BanditCampBossBattle/Entities/CampHostageGuard" },
            BanditForger     = { id = 372, file = "BanditCampBossBattle/Entities/BanditForger" },
            BanditKing       = { id = 373, file = "BanditCampBossBattle/Entities/BanditKing" },
            CROWDBANDITS     = { id = 374, file = "BanditCampBossBattle/Entities/CROWDBANDITS" },
        }
    },

    BanditCampPath = {
        name = "V_BanditCampPath",        file = "BanditCampPath/BanditCampPath",
        id = 1093,
        section = "S_VBCP",        entity_scripts = {
            BCP_Bandit = { id = 375, file = "BanditCampPath/Entities/BCP_Bandit" },
        }
    },

    HeroDolls = {
        name = "V_HeroDolls",        file = "HeroDolls/HeroDolls",
        id = 1094,
        section = "S_VHDS",        entity_scripts = {
            BS_Teacher = { id = 376, file = "HeroDolls/Entities/BS_Teacher" },
        }
    },

    UndeadRising = {
        name = "Q_UndeadRising",        file = "UndeadRising/UndeadRising",
        id = 1095,
        section = "S_QUR",        entity_scripts = {
            UndeadRisingCentre             = { id = 377, file = "UndeadRising/Entities/UndeadRisingCentre" },
            UndeadRisingFirefly            = { id = 378, file = "UndeadRising/Entities/UndeadRisingFirefly" },
            UndeadRisingZombieAttacker     = { id = 379, file = "UndeadRising/Entities/UndeadRisingZombieAttacker" },
            UndeadRisingBoss               = { id = 380, file = "UndeadRising/Entities/UndeadRisingBoss" },
            UndeadRisingZombieAttackerBoss = { id = 381, file = "UndeadRising/Entities/UndeadRisingZombieAttackerBoss" },
        }
    },

    FishingCompetition = {
        name = "V_FishingCompetition",        file = "FishingCompetition/FishingCompetition",
        id = 1096,
        section = "S_VFC",        entity_scripts = {
            BountyHuntActivationChecker = { id = 382, file = "FishingCompetition/Entities/BountyHuntActivationChecker" },
            FishCompCompetitor          = { id = 383, file = "FishingCompetition/Entities/FishCompCompetitor" },
            FishCompOrganiser           = { id = 384, file = "FishingCompetition/Entities/FishCompOrganiser" },
        }
    },

    MurderTwist = {
        name = "V_MurderTwist",        file = "MurderTwist/MurderTwist",
        id = 1097,
        section = "S_VMT",        entity_scripts = {
            MurderTwistLeader             = { id = 385, file = "MurderTwist/Entities/MurderTwistLeader" },
            MurderTwistBrotherYounger     = { id = 386, file = "MurderTwist/Entities/MurderTwistBrotherYounger" },
            MurderTwistBrother            = { id = 387, file = "MurderTwist/Entities/MurderTwistBrother" },
            MurderTwistBrotherOlder       = { id = 388, file = "MurderTwist/Entities/MurderTwistBrotherOlder" },
            MurderTwistBrotherFriend      = { id = 389, file = "MurderTwist/Entities/MurderTwistBrotherFriend" },
            MurderTwistBrotherOlderFriend = { id = 390, file = "MurderTwist/Entities/MurderTwistBrotherOlderFriend" },
            MurderTwistBuriedGem          = { id = 391, file = "MurderTwist/Entities/MurderTwistBuriedGem" },
        }
    },

    EscortTrader_Manager = {
        name = "QR_EscortTrader_Manager",        file = "EscortTrader_Manager/EscortTrader_Manager",
        id = 1098,
        section = "S_QRETM",        entity_scripts = {}
    },

    EscortTrader = {
        name = "QR_EscortTrader",        file = "EscortTrader/EscortTrader",
        id = 1099,
        section = "S_QRET",        entity_scripts = {
            AttackingBandit = { id = 392, file = "EscortTrader/Entities/AttackingBandit" },
            M_BanditTrigger = { id = 393, file = "EscortTrader/Entities/M_BanditTrigger" },
            TraderToEscort  = { id = 394, file = "EscortTrader/Entities/TraderToEscort" },
        }
    },

    TraderConflictEvil = {
        name = "Q_TraderConflictEvil",        file = "TraderConflictEvil/TraderConflictEvil",
        id = 1100,
        section = "S_QTCE",        entity_scripts = {
            IsAGuard           = { id = 395, file = "TraderConflictEvil/Entities/IsAGuard" },
            TC_BanditFighter   = { id = 396, file = "TraderConflictEvil/Entities/TC_BanditFighter" },
            TC_BanditFollower  = { id = 397, file = "TraderConflictEvil/Entities/TC_BanditFollower" },
            TC_GuardSpawnPoint = { id = 398, file = "TraderConflictEvil/Entities/TC_GuardSpawnPoint" },
            TC_Villager        = { id = 399, file = "TraderConflictEvil/Entities/TC_Villager" },
        }
    },

    TraderConflictGood = {
        name = "Q_TraderConflictGood",        file = "TraderConflictGood/TraderConflictGood",
        id = 1101,
        section = "S_QTCG",        entity_scripts = {
            TraderToRescue        = { id = 400, file = "TraderConflictGood/Entities/TraderToRescue" },
            TC_BanditGuard        = { id = 401, file = "TraderConflictGood/Entities/TC_BanditGuard" },
            TC_BanditHostageKeeper = { id = 402, file = "TraderConflictGood/Entities/TC_BanditHostageKeeper" },
            BCMTrader             = { id = 403, file = "TraderConflictGood/Entities/BCMTrader" },
            BCGameMaster          = { id = 404, file = "TraderConflictGood/Entities/BCGameMaster" },
            BanditExtra           = { id = 405, file = "TraderConflictGood/Entities/BanditExtra" },
            CampHostageDoor       = { id = 406, file = "TraderConflictGood/Entities/CampHostageDoor" },
        }
    },

    BountyHunt = {
        name = "Q_BountyHunt",        file = "BountyHunt/BountyHunt",
        id = 1102,
        section = "S_QBH",        entity_scripts = {
            BH_Hostage1       = { id = 407, file = "BountyHunt/Entities/BH_Hostage1" },
            BH_Hostage2       = { id = 408, file = "BountyHunt/Entities/BH_Hostage2" },
            BH_GangLeader     = { id = 409, file = "BountyHunt/Entities/BH_GangLeader" },
            BH_GangDeputy1    = { id = 410, file = "BountyHunt/Entities/BH_GangDeputy1" },
            BH_GangDeputy2    = { id = 411, file = "BountyHunt/Entities/BH_GangDeputy2" },
            BH_GangGrunt      = { id = 412, file = "BountyHunt/Entities/BH_GangGrunt" },
            BH_GangGruntSpawn = { id = 413, file = "BountyHunt/Entities/BH_GangGruntSpawn" },
        }
    },

    AmbushTraders = {
        name = "Q_AmbushTraders",        file = "AmbushTraders/AmbushTraders",
        id = 1103,
        section = "S_QAT",        entity_scripts = {
            AT_BanditAlly       = { id = 414, file = "AmbushTraders/Entities/AT_BanditAlly" },
            AT_BanditContact    = { id = 415, file = "AmbushTraders/Entities/AT_BanditContact" },
            AT_BanditContactEnd = { id = 416, file = "AmbushTraders/Entities/AT_BanditContactEnd" },
            AT_Phase1Guard      = { id = 417, file = "AmbushTraders/Entities/AT_Phase1Guard" },
            AT_Phase1Archer     = { id = 418, file = "AmbushTraders/Entities/AT_Phase1Archer" },
            AT_Phase3Guard      = { id = 419, file = "AmbushTraders/Entities/AT_Phase3Guard" },
            AT_Phase3Archer     = { id = 420, file = "AmbushTraders/Entities/AT_Phase3Archer" },
            AT_ConvoyMember     = { id = 421, file = "AmbushTraders/Entities/AT_ConvoyMember" },
            AT_ConvoySpy        = { id = 422, file = "AmbushTraders/Entities/AT_ConvoySpy" },
            AT_Sentry           = { id = 423, file = "AmbushTraders/Entities/AT_Sentry" },
        }
    },

    RansomVictim = {
        name = "Q_RansomVictim",        file = "RansomVictim/RansomVictim",
        id = 1104,
        section = "S_QRV",        entity_scripts = {
            VictimsFather        = { id = 424, file = "RansomVictim/Entities/VictimsFather" },
            VictimsBrother       = { id = 425, file = "RansomVictim/Entities/VictimsBrother" },
            Victim               = { id = 426, file = "RansomVictim/Entities/Victim" },
            Ransommer            = { id = 427, file = "RansomVictim/Entities/Ransommer" },
            RansomHelper         = { id = 428, file = "RansomVictim/Entities/RansomHelper" },
            VictimsBrotherHelper = { id = 429, file = "RansomVictim/Entities/VictimsBrotherHelper" },
            RandomAttacker       = { id = 430, file = "RansomVictim/Entities/RandomAttacker" },
            VictimsFatherGuard   = { id = 431, file = "RansomVictim/Entities/VictimsFatherGuard" },
            RansomRevenge        = { id = 432, file = "RansomVictim/Entities/RansomRevenge" },
            NPCComment           = { id = 433, file = "RansomVictim/Entities/NPCComment" },
        }
    },

    Arena = {
        name = "Q_Arena",        file = "Arena/Arena",
        id = 1105,
        section = "S_QA",        entity_scripts = {
            Cham                = { id = 434, file = "Arena/Entities/Cham" },
            Flick               = { id = 435, file = "Arena/Entities/Flick" },
            Shadow              = { id = 436, file = "Arena/Entities/Shadow" },
            Needle              = { id = 437, file = "Arena/Entities/Needle" },
            Roth                = { id = 438, file = "Arena/Entities/Roth" },
            CellWhisper         = { id = 439, file = "Arena/Entities/CellWhisper" },
            ArenaCellDoorGuard  = { id = 440, file = "Arena/Entities/ArenaCellDoorGuard" },
            ArenaCellDoorGuard2 = { id = 441, file = "Arena/Entities/ArenaCellDoorGuard2" },
            ArenaCellExitGuard  = { id = 442, file = "Arena/Entities/ArenaCellExitGuard" },
            WhisperAlly         = { id = 443, file = "Arena/Entities/WhisperAlly" },
            SUMMONED_CREATURE   = { id = 444, file = "Arena/Entities/SUMMONED_CREATURE" },
            ArenaEnemy          = { id = 445, file = "Arena/Entities/ArenaEnemy" },
            ArenaSpawn          = { id = 446, file = "Arena/Entities/ArenaSpawn" },
            CagedBalverine      = { id = 447, file = "Arena/Entities/CagedBalverine" },
        }
    },

    HangingTreeEvil = {
        name = "Q_HangingTreeEvil",        file = "HangingTreeEvil/HangingTreeEvil",
        id = 1106,
        section = "S_QHTE",        entity_scripts = {
            HTE_AmbushPoint    = { id = 448, file = "HangingTreeEvil/Entities/HTE_AmbushPoint" },
            HTE_AssaultGuard   = { id = 449, file = "HangingTreeEvil/Entities/HTE_AssaultGuard" },
            HTE_FreedomFighter = { id = 450, file = "HangingTreeEvil/Entities/HTE_FreedomFighter" },
            HTE_Audience       = { id = 451, file = "HangingTreeEvil/Entities/HTE_Audience" },
            HTE_Prisoner       = { id = 452, file = "HangingTreeEvil/Entities/HTE_Prisoner" },
            HTE_Executioner    = { id = 453, file = "HangingTreeEvil/Entities/HTE_Executioner" },
            GUARD1             = { id = 454, file = "HangingTreeEvil/Entities/GUARD1" },
            GUARD2             = { id = 455, file = "HangingTreeEvil/Entities/GUARD2" },
        }
    },

    HangingTreeGood = {
        name = "Q_HangingTreeGood",        file = "HangingTreeGood/HangingTreeGood",
        id = 1107,
        section = "S_QHTG",        entity_scripts = {
            HTG_Prisoner          = { id = 456, file = "HangingTreeGood/Entities/HTG_Prisoner" },
            HTG_Guard             = { id = 457, file = "HangingTreeGood/Entities/HTG_Guard" },
            HTG_AmbushPoint       = { id = 458, file = "HangingTreeGood/Entities/HTG_AmbushPoint" },
            HTG_AmbushPointRear   = { id = 459, file = "HangingTreeGood/Entities/HTG_AmbushPointRear" },
            HTG_AmbushPointCond   = { id = 460, file = "HangingTreeGood/Entities/HTG_AmbushPointCond" },
            HTG_AmbushPointBackup = { id = 461, file = "HangingTreeGood/Entities/HTG_AmbushPointBackup" },
            HTG_Executioner       = { id = 462, file = "HangingTreeGood/Entities/HTG_Executioner" },
            HTG_Audience          = { id = 463, file = "HangingTreeGood/Entities/HTG_Audience" },
            HTG_Boss              = { id = 464, file = "HangingTreeGood/Entities/HTG_Boss" },
            HTG_FreedomFighter    = { id = 465, file = "HangingTreeGood/Entities/HTG_FreedomFighter" },
        }
    },

    OpeningGraveyardSecretPassage = {
        name = "Q_OpeningGraveyardSecretPassage",        file = "OpeningGraveyardSecretPassage/OpeningGraveyardSecretPassage",
        id = 1108,
        section = "S_QOGSP",        entity_scripts = {
            SpeakingMarker                 = { id = 466, file = "OpeningGraveyardSecretPassage/Entities/SpeakingMarker" },
            UndeadLieutenant               = { id = 467, file = "OpeningGraveyardSecretPassage/Entities/UndeadLieutenant" },
            SecretPassageSkeleton          = { id = 468, file = "OpeningGraveyardSecretPassage/Entities/SecretPassageSkeleton" },
            SecretPassageFirstGate         = { id = 469, file = "OpeningGraveyardSecretPassage/Entities/SecretPassageFirstGate" },
            SecretPassageGate              = { id = 470, file = "OpeningGraveyardSecretPassage/Entities/SecretPassageGate" },
            SecretPassageGraveyardKeeper   = { id = 471, file = "OpeningGraveyardSecretPassage/Entities/SecretPassageGraveyardKeeper" },
            SecretPassageSarcophagos       = { id = 472, file = "OpeningGraveyardSecretPassage/Entities/SecretPassageSarcophagos" },
            SecretPassageMan               = { id = 473, file = "OpeningGraveyardSecretPassage/Entities/SecretPassageMan" },
            SecretPassageWoman             = { id = 474, file = "OpeningGraveyardSecretPassage/Entities/SecretPassageWoman" },
            SecretPassageKeeperFriend      = { id = 475, file = "OpeningGraveyardSecretPassage/Entities/SecretPassageKeeperFriend" },
            StartGravekeeperCutsceneMarker = { id = 476, file = "OpeningGraveyardSecretPassage/Entities/StartGravekeeperCutsceneMarker" },
            UndeadSpawnCutscene            = { id = 477, file = "OpeningGraveyardSecretPassage/Entities/UndeadSpawnCutscene" },
            GraveyardDemon                 = { id = 478, file = "OpeningGraveyardSecretPassage/Entities/GraveyardDemon" },
            CeremonialEffect               = { id = 479, file = "OpeningGraveyardSecretPassage/Entities/CeremonialEffect" },
        }
    },

    SecretPassage = {
        name = "Q_SecretPassage",        file = "SecretPassage/SecretPassage",
        id = 1109,
        section = "S_QSP",        entity_scripts = {
            SP_AmbushGuard              = { id = 480, file = "SecretPassage/Entities/SP_AmbushGuard" },
            SP_InvestigatingGuard       = { id = 481, file = "SecretPassage/Entities/SP_InvestigatingGuard" },
            SP_SecretPassageGuard       = { id = 482, file = "SecretPassage/Entities/SP_SecretPassageGuard" },
            SP_DeskGuard                = { id = 483, file = "SecretPassage/Entities/SP_DeskGuard" },
            SP_UndeadTrigger            = { id = 484, file = "SecretPassage/Entities/SP_UndeadTrigger" },
            SP_NymphTrigger             = { id = 485, file = "SecretPassage/Entities/SP_NymphTrigger" },
            SP_ScreamerTrigger          = { id = 486, file = "SecretPassage/Entities/SP_ScreamerTrigger" },
            MotherTorture               = { id = 487, file = "SecretPassage/Entities/MotherTorture" },
            TortureDoorCourtyard        = { id = 488, file = "SecretPassage/Entities/TortureDoorCourtyard" },
            DoorToMothersTortureChamber = { id = 489, file = "SecretPassage/Entities/DoorToMothersTortureChamber" },
        }
    },

    BreakSiege = {
        name = "Q_BreakSiege",        file = "BreakSiege/BreakSiege",
        id = 1110,
        section = "S_QBS",        entity_scripts = {
            ImprisonedBanditLeader = { id = 490, file = "BreakSiege/Entities/ImprisonedBanditLeader" },
            KG_ChiefBreakSiege     = { id = 491, file = "BreakSiege/Entities/KG_ChiefBreakSiege" },
            GuardToHelpDefend      = { id = 492, file = "BreakSiege/Entities/GuardToHelpDefend" },
            BanditAttacker         = { id = 493, file = "BreakSiege/Entities/BanditAttacker" },
            BanditSiegeLeader      = { id = 494, file = "BreakSiege/Entities/BanditSiegeLeader" },
            KG_Sheriff             = { id = 495, file = "BreakSiege/Entities/KG_Sheriff" },
            GuardHoldingBandit     = { id = 496, file = "BreakSiege/Entities/GuardHoldingBandit" },
            BanditFirstWave        = { id = 497, file = "BreakSiege/Entities/BanditFirstWave" },
            DisplacedTrader        = { id = 498, file = "BreakSiege/Entities/DisplacedTrader" },
        }
    },

    PrisonEscapeRescueMother = {
        name = "Q_PrisonEscapeRescueMother",        file = "PrisonEscapeRescueMother/PrisonEscapeRescueMother",
        id = 1111,
        section = "S_QPERM",        entity_scripts = {
            PrisonGuard          = { id = 499, file = "PrisonEscapeRescueMother/Entities/PrisonGuard" },
            PrisonerAccomplice   = { id = 500, file = "PrisonEscapeRescueMother/Entities/PrisonerAccomplice" },
            Prisoner             = { id = 501, file = "PrisonEscapeRescueMother/Entities/Prisoner" },
            PrisonEscapeGuard    = { id = 502, file = "PrisonEscapeRescueMother/Entities/PrisonEscapeGuard" },
            MotherTorture        = { id = 503, file = "PrisonEscapeRescueMother/Entities/MotherTorture" },
            GuardMotherEscape    = { id = 504, file = "PrisonEscapeRescueMother/Entities/GuardMotherEscape" },
            InventoryChest       = { id = 505, file = "PrisonEscapeRescueMother/Entities/InventoryChest" },
            TortureDoorPassage   = { id = 506, file = "PrisonEscapeRescueMother/Entities/TortureDoorPassage" },
            TortureDoorCourtyard = { id = 507, file = "PrisonEscapeRescueMother/Entities/TortureDoorCourtyard" },
            CellDoorHero         = { id = 508, file = "PrisonEscapeRescueMother/Entities/CellDoorHero" },
            CellDoor             = { id = 509, file = "PrisonEscapeRescueMother/Entities/CellDoor" },
            StoreRoomDoor        = { id = 510, file = "PrisonEscapeRescueMother/Entities/PrisonKeyDoor" },
            TortureChamberDoor   = { id = 511, file = "PrisonEscapeRescueMother/Entities/PrisonKeyDoor" },
            BarracksDoor         = { id = 512, file = "PrisonEscapeRescueMother/Entities/PrisonKeyDoor" },
            PrisonKeyDoor        = { id = 513, file = "PrisonEscapeRescueMother/Entities/PrisonKeyDoor" },
        }
    },

    PrisonRace = {
        name = "Q_PrisonRace",        file = "PrisonRace/PrisonRace",
        id = 1112,
        section = "S_QPR",        entity_scripts = {
            PrisonRaceGuard            = { id = 514, file = "PrisonRace/Entities/PrisonRaceGuard" },
            PrisonRaceWinningPostGuard = { id = 515, file = "PrisonRace/Entities/PrisonRaceWinningPostGuard" },
            PrisonRaceWarden           = { id = 516, file = "PrisonRace/Entities/PrisonRaceWarden" },
            PrisonRacer                = { id = 517, file = "PrisonRace/Entities/PrisonRacer" },
            PrisonRaceStartingGuard    = { id = 518, file = "PrisonRace/Entities/PrisonRaceStartingGuard" },
            WaypointSpeedCheck         = { id = 519, file = "PrisonRace/Entities/WaypointSpeedCheck" },
        }
    },

    PrisonWardenGame = {
        name = "Q_PrisonWardenGame",        file = "PrisonWardenGame/PrisonWardenGame",
        id = 1113,
        section = "S_QPWG",        entity_scripts = {
            PrisonWarden      = { id = 520, file = "PrisonWardenGame/Entities/PrisonWarden" },
            SecretBook        = { id = 521, file = "PrisonWardenGame/Entities/SecretBook" },
            ExitWardensOffice = { id = 522, file = "PrisonWardenGame/Entities/ExitWardensOffice" },
            DoNotTarget       = { id = 523, file = "PrisonWardenGame/Entities/DoNotTarget" },
        }
    },

    MinionCamp = {
        name = "Q_MinionCamp",        file = "MinionCamp/MinionCamp",
        id = 1114,
        section = "S_QMC",        entity_scripts = {
            BriarRose      = { id = 524, file = "MinionCamp/Entities/BriarRose" },
            FadeinSummoner = { id = 525, file = "MinionCamp/Entities/FadeinSummoner" },
            MC_SpawnPoint  = { id = 526, file = "MinionCamp/Entities/MC_SpawnPoint" },
            MC_Minion      = { id = 527, file = "MinionCamp/Entities/MC_Minion" },
            MC_MinionGuard = { id = 528, file = "MinionCamp/Entities/MC_MinionGuard" },
        }
    },

    MinionClifftopChase = {
        name = "Q_MinionClifftopChase",        file = "MinionClifftopChase/MinionClifftopChase",
        id = 1115,
        section = "S_QMCC",        entity_scripts = {
            BalverineFightingGuard = { id = 529, file = "MinionClifftopChase/Entities/BalverineFightingGuard" },
            CorneredGuard          = { id = 530, file = "MinionClifftopChase/Entities/CorneredGuard" },
            GuardNotThisWay        = { id = 531, file = "MinionClifftopChase/Entities/GuardNotThisWay" },
            GuardToLeadTheWay      = { id = 532, file = "MinionClifftopChase/Entities/GuardToLeadTheWay" },
            InvisibleCage          = { id = 533, file = "MinionClifftopChase/Entities/InvisibleCage" },
            M_Guard                = { id = 534, file = "MinionClifftopChase/Entities/M_Guard" },
            M_Minion               = { id = 535, file = "MinionClifftopChase/Entities/M_Minion" },
            M_NotThisWay           = { id = 536, file = "MinionClifftopChase/Entities/M_NotThisWay" },
            MagicBarrier           = { id = 537, file = "MinionClifftopChase/Entities/MagicBarrier" },
            MagicBarrierGraveyard  = { id = 538, file = "MinionClifftopChase/Entities/MagicBarrierGraveyard" },
            MapKeeper              = { id = 539, file = "MinionClifftopChase/Entities/MapKeeper" },
            MinionAttackingGuard   = { id = 540, file = "MinionClifftopChase/Entities/MinionAttackingGuard" },
            MinionEscort           = { id = 541, file = "MinionClifftopChase/Entities/MinionEscort" },
            MinionEscortEnd        = { id = 542, file = "MinionClifftopChase/Entities/MinionEscortEnd" },
            MinionFieldGenerator   = { id = 543, file = "MinionClifftopChase/Entities/MinionFieldGenerator" },
            MinionSpawnAdv         = { id = 544, file = "MinionClifftopChase/Entities/MinionSpawnAdv" },
            MinionSpawner          = { id = 545, file = "MinionClifftopChase/Entities/MinionSpawner" },
            MinionTrollSummoner    = { id = 546, file = "MinionClifftopChase/Entities/MinionTrollSummoner" },
            MinionWarningGuard     = { id = 547, file = "MinionClifftopChase/Entities/MinionWarningGuard" },
            RockTroll              = { id = 548, file = "MinionClifftopChase/Entities/RockTroll" },
        }
    },

    WizardBattle = {
        name = "Q_WizardBattle",        file = "WizardBattle/WizardBattle",
        id = 1116,
        section = "S_QWZB",        entity_scripts = {
            HKC_VillagerScreamer = { id = 549, file = "WizardBattle/Entities/HKC_VillagerScreamer" },
            HKC_ScreamerPoint    = { id = 550, file = "WizardBattle/Entities/HKC_ScreamerPoint" },
            ChasingScreamer      = { id = 551, file = "WizardBattle/Entities/ChasingScreamer" },
            InitialScreamerPoint = { id = 552, file = "WizardBattle/Entities/InitialScreamerPoint" },
            HKC_Maze             = { id = 553, file = "WizardBattle/Entities/HKC_Maze" },
            EndGameBarrier       = { id = 554, file = "WizardBattle/Entities/EndGameBarrier" },
        }
    },

    EndGame = {
        name = "Q_EndGame",        file = "EndGame/EndGame",
        id = 1117,
        section = "S_QEG",        entity_scripts = {
            M_UndeadSpawn       = { id = 555, file = "EndGame/Entities/M_UndeadSpawn" },
            GatewayUndead       = { id = 556, file = "EndGame/Entities/GatewayUndead" },
            HookCoastTeleporter = { id = 557, file = "EndGame/Entities/HookCoastTeleporter" },
            MK_GHC_HERO3        = { id = 558, file = "EndGame/Entities/MK_GHC_HERO3" },
            MazeJournal         = { id = 559, file = "EndGame/Entities/MazeJournal" },
        }
    },

    EndGameBossBattle = {
        name = "Q_EndGameBossBattle",        file = "EndGameBossBattle/EndGameBossBattle",
        id = 1118,
        section = "S_QEGBB",        entity_scripts = {
            EndGameJackOfBladesBoss = { id = 560, file = "EndGameBossBattle/Entities/EndGameJackOfBladesBoss" },
            EndGameSister           = { id = 561, file = "EndGameBossBattle/Entities/EndGameSister" },
            SwordVoid               = { id = 562, file = "EndGameBossBattle/Entities/SwordVoid" },
            TheRealGuildmaster      = { id = 563, file = "EndGameBossBattle/Entities/TheRealGuildmaster" },
        }
    },

    EndGameFocalSites = {
        name = "Q_EndGameFocalSites",        file = "EndGameFocalSites/EndGameFocalSites",
        id = 1119,
        section = "S_QEGFS",        entity_scripts = {
            EndGameFocalSite    = { id = 564, file = "EndGameFocalSites/Entities/EndGameFocalSite" },
            EndGameJackOfBlades = { id = 565, file = "EndGameFocalSites/Entities/EndGameJackOfBlades" },
            EndGameScythe       = { id = 566, file = "EndGameFocalSites/Entities/EndGameScythe" },
            EndGameScarletRobe  = { id = 567, file = "EndGameFocalSites/Entities/EndGameScarletRobe" },
            EndGameThunder      = { id = 568, file = "EndGameFocalSites/Entities/EndGameThunder" },
            PermanentBarrier    = { id = 569, file = "EndGameFocalSites/Entities/PermanentBarrier" },
            BattleMinion        = { id = 570, file = "EndGameFocalSites/Entities/BattleMinion" },
            BattleGuard         = { id = 571, file = "EndGameFocalSites/Entities/BattleGuard" },
        }
    },

    FireHeart = {
        name = "Q_FireHeart",        file = "FireHeart/FireHeart",
        id = 1120,
        section = "S_QFHT",        entity_scripts = {
            DF_Fireheart              = { id = 572, file = "FireHeart/Entities/DF_Fireheart" },
            PuzzleBlockMoon           = { id = 573, file = "FireHeart/Entities/PuzzleBlockMoon" },
            PuzzleBlockSun            = { id = 574, file = "FireHeart/Entities/PuzzleBlockSun" },
            ProphetCage               = { id = 575, file = "FireHeart/Entities/ProphetCage" },
            FH_Prisoner               = { id = 576, file = "FireHeart/Entities/FH_Prisoner" },
            FH_BriarRose              = { id = 577, file = "FireHeart/Entities/FH_BriarRose" },
            FH_GuildMaster            = { id = 578, file = "FireHeart/Entities/FH_GuildMaster" },
            FH_Scythe                 = { id = 579, file = "FireHeart/Entities/FH_Scythe" },
            FH_Villager               = { id = 580, file = "FireHeart/Entities/FH_Villager" },
            FH_MemorialCutsceneMarker = { id = 581, file = "FireHeart/Entities/FH_MemorialCutsceneMarker" },
        }
    },

    AwakeningTheOracle = {
        name = "Q_AwakeningTheOracle",        file = "AwakeningTheOracle/AwakeningTheOracle",
        id = 1121,
        section = "S_QATO",        entity_scripts = {
            OracleTablet               = { id = 582, file = "AwakeningTheOracle/Entities/OracleTablet" },
            FinalTabletSarcophagus     = { id = 583, file = "AwakeningTheOracle/Entities/FinalTabletSarcophagus" },
            NecropolisGhost            = { id = 584, file = "AwakeningTheOracle/Entities/NecropolisGhost" },
            NecropolisGate             = { id = 585, file = "AwakeningTheOracle/Entities/NecropolisGate" },
            LostBayCutsceneTrigger     = { id = 586, file = "AwakeningTheOracle/Entities/LostBayCutsceneTrigger" },
            ChunkCollectionIndicator   = { id = 587, file = "AwakeningTheOracle/Entities/ChunkCollectionIndicator" },
            NecropolisEnemy            = { id = 588, file = "AwakeningTheOracle/Entities/NecropolisEnemy" },
            ScytheBeforeGettingTablets = { id = 589, file = "AwakeningTheOracle/Entities/ScytheBeforeGettingTablets" },
            ATO_MagicBarrier           = { id = 590, file = "AwakeningTheOracle/Entities/ATO_MagicBarrier" },
            FinalSummoner              = { id = 591, file = "AwakeningTheOracle/Entities/FinalSummoner" },
            PretendGuard               = { id = 592, file = "AwakeningTheOracle/Entities/PretendGuard" },
        }
    },

    HeroSouls = {
        name = "Q_HeroSouls",        file = "HeroSouls/HeroSouls",
        id = 1122,
        section = "S_QHSS",        entity_scripts = {
            NotForODG    = { id = 593, file = "HeroSouls/Entities/NotForODG" },
            EndScythe    = { id = 594, file = "HeroSouls/Entities/EndScythe" },
            EndBriarRose = { id = 595, file = "HeroSouls/Entities/EndBriarRose" },
        }
    },

    HeroSoulsArena = {
        name = "Q_HeroSoulsArena",        file = "HeroSoulsArena/HeroSoulsArena",
        id = 1123,
        section = "S_QHSA",        entity_scripts = {
            NotForODG             = { id = 596, file = "HeroSoulsArena/Entities/NotForODG" },
            SummonerToKill        = { id = 597, file = "HeroSoulsArena/Entities/SummonerToKill" },
            ArenaHeroGate         = { id = 598, file = "HeroSoulsArena/Entities/ArenaHeroGate" },
            HOHGuard              = { id = 599, file = "HeroSoulsArena/Entities/HOHGuard" },
            Summoner1             = { id = 600, file = "HeroSoulsArena/Entities/Summoner1" },
            Summoner2             = { id = 601, file = "HeroSoulsArena/Entities/Summoner2" },
            HeroSoulsEnemy        = { id = 602, file = "HeroSoulsArena/Entities/HeroSoulsEnemy" },
            BlockedEntrance       = { id = 603, file = "HeroSoulsArena/Entities/BlockedEntrance" },
            DyingVillager         = { id = 604, file = "HeroSoulsArena/Entities/DyingVillager" },
            HSA_ScreamingVillager = { id = 605, file = "HeroSoulsArena/Entities/HSA_ScreamingVillager" },
        }
    },

    HeroSoulsBriar = {
        name = "Q_HeroSoulsBriar",        file = "HeroSoulsBriar/HeroSoulsBriar",
        id = 1124,
        section = "S_QHSB",        entity_scripts = {
            BriarRose           = { id = 606, file = "HeroSoulsBriar/Entities/BriarRose" },
            BRIAR_ROSE_IMPOSTER = { id = 607, file = "HeroSoulsBriar/Entities/BRIAR_ROSE_IMPOSTER" },
            HSB_MagicBarrier    = { id = 608, file = "HeroSoulsBriar/Entities/HSB_MagicBarrier" },
        }
    },

    HeroSoulsGuildmaster = {
        name = "Q_HeroSoulsGuildmaster",        file = "HeroSoulsGuildmaster/HeroSoulsGuildmaster",
        id = 1125,
        section = "S_QHSG",        entity_scripts = {
            Guildmaster_HS        = { id = 609, file = "HeroSoulsGuildmaster/Entities/Guildmaster_HS" },
            GuardOutsideWoods     = { id = 610, file = "HeroSoulsGuildmaster/Entities/GuardOutsideWoods" },
            MuteGuardOutsideWoods = { id = 611, file = "HeroSoulsGuildmaster/Entities/MuteGuardOutsideWoods" },
            GuardInWoods          = { id = 612, file = "HeroSoulsGuildmaster/Entities/GuardInWoods" },
            WaitingGuardInWoods   = { id = 613, file = "HeroSoulsGuildmaster/Entities/WaitingGuardInWoods" },
            HSG_DistanceChecker   = { id = 614, file = "HeroSoulsGuildmaster/Entities/HSG_DistanceChecker" },
            SoulInfoAcolyte       = { id = 615, file = "HeroSoulsGuildmaster/Entities/SoulInfoAcolyte" },
        }
    },

    HeroSoulsMother = {
        name = "Q_HeroSoulsMother",        file = "HeroSoulsMother/HeroSoulsMother",
        id = 1126,
        section = "S_QHSM",        entity_scripts = {
            SummonerToKill = { id = 616, file = "HeroSoulsMother/Entities/SummonerToKill" },
            HS_Screamer    = { id = 617, file = "HeroSoulsMother/Entities/HS_Screamer" },
        }
    },

    HeroSoulsNostro = {
        name = "Q_HeroSoulsNostro",        file = "HeroSoulsNostro/HeroSoulsNostro",
        id = 1127,
        section = "S_QHSN",        entity_scripts = {
            SummonerToKill         = { id = 618, file = "HeroSoulsNostro/Entities/SummonerToKill" },
            GuardNearGraveyardPath = { id = 619, file = "HeroSoulsNostro/Entities/GuardNearGraveyardPath" },
            UndeadSoldier          = { id = 620, file = "HeroSoulsNostro/Entities/UndeadSoldier" },
            Nostro                 = { id = 621, file = "HeroSoulsNostro/Entities/Nostro" },
            SUMMONED_CREATURE      = { id = 622, file = "HeroSoulsNostro/Entities/SUMMONED_CREATURE" },
        }
    },

    HeroSoulsThunder = {
        name = "Q_HeroSoulsThunder",        file = "HeroSoulsThunder/HeroSoulsThunder",
        id = 1128,
        section = "S_QHST",        entity_scripts = {
            HeroThunder = { id = 623, file = "HeroSoulsThunder/Entities/HeroThunder" },
        }
    },

    ArenaHoldingScript = {
        name = "Q_ArenaHoldingScript",        file = "ArenaHoldingScript/ArenaHoldingScript",
        id = 1129,
        section = "S_AHS",        entity_scripts = {
            EntranceGuard  = { id = 624, file = "ArenaHoldingScript/Entities/EntranceGuard" },
            EntranceGuard2 = { id = 625, file = "ArenaHoldingScript/Entities/EntranceGuard2" },
            OakvaleFan     = { id = 626, file = "ArenaHoldingScript/Entities/OakvaleFan" },
            BowerstoneFan  = { id = 627, file = "ArenaHoldingScript/Entities/BowerstoneFan" },
            HookCoastFan   = { id = 628, file = "ArenaHoldingScript/Entities/HookCoastFan" },
            FanMarker      = { id = 629, file = "ArenaHoldingScript/Entities/FanMarker" },
        }
    },

    BanditCampHoldingScript = {
        name = "Q_BanditCampHoldingScript",        file = "BanditCampHoldingScript/BanditCampHoldingScript",
        id = 1130,
        section = "S_QBCHS",        entity_scripts = {}
    },

    RansomVictimChiefsHouse = {
        name = "Q_RansomVictimChiefsHouse",        file = "RansomVictimChiefsHouse/RansomVictimChiefsHouse",
        id = 1131,
        section = "S_QRVCH",        entity_scripts = {}
    },
}