#pragma once
#include "FableAPI.h"
#include "EntityScriptingAPI.h"
#include <list> 
#include <vector> 
#include <set> 

struct CScriptThing;
struct CRGBColour {
    unsigned char R, G, B, A;
};
struct CScriptGameResourceObjectScriptedThingBase;
struct CRGBFloatColour; 
struct CScreenFilterSThingByPass; 
struct C3DVector;
struct C2DVector {
    float x, y;
};
struct CThing;
struct CRGBColour;
struct CScriptGameResourceObjectMovieBase;
struct CWideString;
struct CRightHandedSet
{
    C3DVector Up;
    C3DVector Forward;
};
struct C2DCoordI {
    int x;
    int y;
};
struct CTimer
{
    int TimerIndex;
};
struct CCounter
{
    int RelevantWorldFrame;
};
enum ETutorialCategory : __int32
{
    TUTORIAL_CATEGORY_NONE = 0x0,
    TUTORIAL_CATEGORY_ABILITY_ASSIGNING = 0x1,
    TUTORIAL_CATEGORY_ABILITY_CYCLING = 0x2,
    TUTORIAL_CATEGORY_BASIC_OBJECTS = 0x3,
    TUTORIAL_CATEGORY_BED = 0x4,
    TUTORIAL_CATEGORY_BOASTING = 0x5,
    TUTORIAL_CATEGORY_CAMERA = 0x6, // Value is 6
    TUTORIAL_CATEGORY_CHARITY_SHOP = 0x7,
    TUTORIAL_CATEGORY_CHEST = 0x8,
    TUTORIAL_CATEGORY_COMBAT_MULTIPLIER = 0x9,
    TUTORIAL_CATEGORY_CREATURE_DROP = 0xA,
    TUTORIAL_CATEGORY_DYING = 0xB,
    TUTORIAL_CATEGORY_DEMON_DOOR = 0xC,
    TUTORIAL_CATEGORY_DOOR = 0xD,
    TUTORIAL_CATEGORY_EXPERIENCE = 0xE,
    TUTORIAL_CATEGORY_EXPERIENCE_SPENDING = 0xF,
    TUTORIAL_CATEGORY_EXPRESSION = 0x10,
    TUTORIAL_CATEGORY_FLIRTING = 0x11,
    TUTORIAL_CATEGORY_FLOURISHING_MOVE = 0x12,
    TUTORIAL_CATEGORY_GOLDMARKERS = 0x13,
    TUTORIAL_CATEGORY_GUILD_SEAL = 0x14,
    TUTORIAL_CATEGORY_INTERACTING = 0x15,
    TUTORIAL_CATEGORY_INVENTORY = 0x16,
    TUTORIAL_CATEGORY_INVENTORY_ASSIGNING = 0x17,
    TUTORIAL_CATEGORY_LEVELLING_UP = 0x18,
    TUTORIAL_CATEGORY_MORALITY = 0x19,
    TUTORIAL_CATEGORY_MOVEMENT = 0x1A,
    TUTORIAL_CATEGORY_QUEST = 0x1B,
    TUTORIAL_CATEGORY_QUEST_CARD = 0x1C,
    TUTORIAL_CATEGORY_RENOWN = 0x1D,
    TUTORIAL_CATEGORY_TAKING_QUESTS = 0x1E,
    TUTORIAL_CATEGORY_TELEPORTING = 0x1F,
    TUTORIAL_CATEGORY_TRADE_ITEM = 0x20,
    TUTORIAL_CATEGORY_SEARCHING = 0x21,
    TUTORIAL_CATEGORY_SNEAK = 0x22,
    TUTORIAL_CATEGORY_BUILDING_OWNERSHIP = 0x23,
    TUTORIAL_CATEGORY_FISHING_GAME = 0x24,
    TUTORIAL_CATEGORY_ORACLE_GAME = 0x25,
    TUTORIAL_CATEGORY_WORLD_MAP = 0x26,
    TUTORIAL_CATEGORY_ALCOHOL = 0x27,
    TUTORIAL_CATEGORY_AUGMENTATION = 0x28,
    TUTORIAL_CATEGORY_ARMOUR = 0x29,
    TUTORIAL_CATEGORY_BOMB = 0x2A,
    TUTORIAL_CATEGORY_CLOTHES = 0x2B,
    TUTORIAL_CATEGORY_FOOD = 0x2C,
    TUTORIAL_CATEGORY_FISHING_ROD = 0x2D,
    TUTORIAL_CATEGORY_GIFT = 0x2E,
    TUTORIAL_CATEGORY_HAIRSTYLE = 0x2F,
    TUTORIAL_CATEGORY_POTION = 0x30,
    TUTORIAL_CATEGORY_RESURRECTION_PHIAL = 0x31,
    TUTORIAL_CATEGORY_SILVER_KEY = 0x32,
    TUTORIAL_CATEGORY_SPADE = 0x33,
    TUTORIAL_CATEGORY_TATTOO = 0x34,
    TUTORIAL_CATEGORY_TROPHY = 0x35,
    TUTORIAL_CATEGORY_WEAPON = 0x36,
    TUTORIAL_CATEGORY_WEAPON_LEGENDARY = 0x37,
    TUTORIAL_CATEGORY_APOLOGY = 0x38,
    TUTORIAL_CATEGORY_BATTLE_CRY = 0x39,
    TUTORIAL_CATEGORY_BELCH = 0x3A,
    TUTORIAL_CATEGORY_EVIL_LAUGH = 0x3B,
    TUTORIAL_CATEGORY_FART = 0x3C,
    TUTORIAL_CATEGORY_FLIRT = 0x3D,
    TUTORIAL_CATEGORY_FOLLOW = 0x3E,
    TUTORIAL_CATEGORY_GIGGLE = 0x3F,
    TUTORIAL_CATEGORY_HEROIC_STANCE = 0x40,
    TUTORIAL_CATEGORY_MIDDLE_FINGER = 0x41,
    TUTORIAL_CATEGORY_PELVIC_THRUST = 0x42,
    TUTORIAL_CATEGORY_PICKLOCK = 0x43,
    TUTORIAL_CATEGORY_PICKPOCKET = 0x44,
    TUTORIAL_CATEGORY_SHIT = 0x45,
    TUTORIAL_CATEGORY_SNEER = 0x46,
    TUTORIAL_CATEGORY_STEAL = 0x47,
    TUTORIAL_CATEGORY_THANKS = 0x48,
    TUTORIAL_CATEGORY_VICTORY_PUMP = 0x49,
    TUTORIAL_CATEGORY_WAIT = 0x4A,
    TUTORIAL_CATEGORY_COCK_A_DOODLE_DO = 0x4B,
    TUTORIAL_CATEGORY_CROTCH_GRAB = 0x4C,
    TUTORIAL_CATEGORY_KISS_MY_ASS = 0x4D,
    TUTORIAL_CATEGORY_FLAMENCO = 0x4E,
    TUTORIAL_CATEGORY_COSSACK = 0x4F,
    TUTORIAL_CATEGORY_AIR_GUITAR = 0x50,
    TUTORIAL_CATEGORY_BALLET = 0x51,
    TUTORIAL_CATEGORY_SATURDAY_NIGHT_FEVER = 0x52,
    TUTORIAL_CATEGORY_TAP = 0x53,
    TUTORIAL_CATEGORY_Y = 0x54,
    TUTORIAL_CATEGORY_M = 0x55,
    TUTORIAL_CATEGORY_C = 0x56,
    TUTORIAL_CATEGORY_A = 0x57,
    TUTORIAL_CATEGORY_CRIME_WEAPONOUT = 0x58,
    TUTORIAL_CATEGORY_CRIME_TRESPASSING = 0x59,
    TUTORIAL_CATEGORY_CRIME_VANDALISM = 0x5A,
    TUTORIAL_CATEGORY_CRIME_THEFT = 0x5B,
    TUTORIAL_CATEGORY_CRIME_ASSAULT = 0x5C,
    TUTORIAL_CATEGORY_CRIME_GBH = 0x5D,
    TUTORIAL_CATEGORY_CRIME_MURDER = 0x5E,
    TUTORIAL_CATEGORY_COUNT = 0x5F,
};
enum ETextGroupSelectionMethod; 
enum EMorality : __int32
{
    MORALITY_SUPER_EVIL = 0x0,
    MORALITY_VERY_EVIL = 0x1,
    MORALITY_EVIL = 0x2,
    MORALITY_NEUTRAL = 0x3,
    MORALITY_GOOD = 0x4,
    MORALITY_VERY_GOOD = 0x5,
    MORALITY_SUPER_GOOD = 0x6,
};
enum EHeroTrainableStatType : __int32
{
    HERO_STAT_STRENGTH_PHYSIQUE = 0x0,
    HERO_STAT_STRENGTH_HEALTH = 0x1,
    HERO_STAT_STRENGTH_TOUGHNESS = 0x2,
    HERO_STAT_SKILL_SPEED = 0x3,
    HERO_STAT_SKILL_ACCURACY = 0x4,
    HERO_STAT_SKILL_STEALTH = 0x5,
    HERO_STAT_WILL_WEAPON_MAGIC = 0x6,
    HERO_STAT_WILL_ABILITY_MAGIC = 0x7,
    HERO_STAT_WILL_PURE_MAGIC = 0x8,
    HERO_STAT_WILL_MAGIC_POWER = 0x9,
    NUMBER_OF_TRAINABLE_HERO_STATS = 0xA,
};
enum EHeroTitle : __int32
{
    TITLE_NONE = 0x0,
    TITLE_REAPER = 0x1,
    TITLE_SHADOWHUNTER = 0x2,
    TITLE_MALEFICUS = 0x3,
    TITLE_DEATHBRINGER = 0x4,
    TITLE_ASSASSIN = 0x5,
    TITLE_NECROMANCER = 0x6,
    TITLE_AVATAR = 0x7,
    TITLE_PILGRIM = 0x8,
    TITLE_LIBERATOR = 0x9,
    TITLE_PALADIN = 0xA,
    TITLE_DRUID = 0xB,
    TITLE_RANGER = 0xC,
    TITLE_RUNEMASTER = 0xD,
    TITLE_HOOD = 0xE,
    TITLE_GLADIATOR = 0xF,
    TITLE_SABRE = 0x10,
    TITLE_ARROWDODGER = 0x11,
    TITLE_PIEMASTER = 0x12,
    TITLE_CHICKEN_CHASER = 0x13,
    TITLE_ARSEFACE = 0x14,
    TITLE_JACK = 0x15,
    TITLE_MAZE = 0x16,
    TITLE_SCARLET_ROBE = 0x17,
    TITLE_SCYTHE = 0x18,
    TITLE_THUNDER = 0x19,
    TITLE_WHISPER = 0x1A,
    TITLE_TWINBLADE = 0x1B,
    TITLE_BRIAR_ROSE = 0x1C,
    TITLE_LADY_GREY = 0x1D,
    TITLE_GUILDMASTER = 0x1E,
    TITLE_SCORPION_SLAYER = 0x1F,
    TITLE_DEATH_BRINGER = 0x20
};
enum EGameAction : __int32
{
    GAME_ACTION_NULL = 0x0,
    GAME_ACTION_LOCK_TARGET = 0x1,
    GAME_ACTION_OPEN_INVENTORY = 0x2,
    GAME_ACTION_OPEN_IN_GAME_MENU = 0x3,
    GAME_ACTION_TOGGLE_MINI_MAP = 0x4,
    GAME_ACTION_PAUSE = 0x5,
    GAME_ACTION_INTERACT = 0x6,
    GAME_ACTION_BLOCK = 0x7,
    GAME_ACTION_SPECIAL_ATTACK = 0x8,
    GAME_ACTION_ATTACK = 0x9,
    GAME_ACTION_FIRE_RANGED_WEAPON = 0xA,
    GAME_ACTION_UNARMED_ATTACK = 0xB,
    GAME_ACTION_ARMED_MELEE_ATTACK = 0xC,
    GAME_ACTION_UNSHEATHE_MELEE_WEAPON = 0xD,
    GAME_ACTION_UNSHEATHE_RANGED_WEAPON = 0xE,
    GAME_ACTION_SHEATHE_MELEE_WEAPON = 0xF,
    GAME_ACTION_SHEATHE_RANGED_WEAPON = 0x10,
    GAME_ACTION_TOGGLE_SILENT_MOVE = 0x11,
    GAME_ACTION_TOGGLE_CINEMATIC_AND_USER_CAMERA = 0x12,
    GAME_ACTION_TOGGLE_FIRST_PERSON_VIEW = 0x13,
    GAME_ACTION_SKIP_PAST_TEXT = 0x14,
    GAME_ACTION_SKIP_CUT_SCENE = 0x15,
    GAME_ACTION_ANSWER_QUESTION_YES = 0x16,
    GAME_ACTION_ANSWER_QUESTION_NO = 0x17,
    GAME_ACTION_ANSWER_QUESTION_THIRD = 0x18,
    GAME_ACTION_INVENTORY_SELECT = 0x19,
    GAME_ACTION_ATTRACT_EXPERIENCE_ORBS = 0x1A,
    GAME_ACTION_ROTATE_GUI_SCREENS_LEFT = 0x1B,
    GAME_ACTION_ROTATE_GUI_SCREENS_RIGHT = 0x1C,
    GAME_ACTION_JUMP = 0x1D,
    GAME_ACTION_SPRINT = 0x1E,
    GAME_ACTION_RUN = 0x1F,
    GAME_ACTION_SNEAK = 0x20,
    GAME_ACTION_INVENTORY_A = 0x21,
    GAME_ACTION_INVENTORY_B = 0x22,
    GAME_ACTION_INVENTORY_X = 0x23,
    GAME_ACTION_INVENTORY_Y = 0x24,
    GAME_ACTION_INVENTORY_UP = 0x25,
    GAME_ACTION_INVENTORY_DOWN = 0x26,
    GAME_ACTION_INVENTORY_LEFT = 0x27,
    GAME_ACTION_INVENTORY_RIGHT = 0x28,
    GAME_ACTION_INVENTORY_WHITE = 0x29,
    GAME_ACTION_TAVERN_GAMES_INSTRUCTIONS = 0x2A,
    GAME_ACTION_FISHING_REEL_IN = 0x2B,
    GAME_ACTION_FISHING_CANCEL = 0x2C,
    GAME_ACTION_TOGGLE_FIRST_PERSON_TARGETING = 0x2D,
    GAME_ACTION_FIRST_PERSON_TARGET_LOCK = 0x2E,
    GAME_ACTION_FIRST_PERSON_ZOOM_IN = 0x2F,
    GAME_ACTION_GENERAL_LEAVE_PLAYER_MODE = 0x30,
    GAME_ACTION_DEBUG_JUMP_1 = 0x31,
    GAME_ACTION_DEBUG_JUMP_2 = 0x32,
    GAME_ACTION_DEBUG_CAMERA = 0x33,
    GAME_ACTION_DEBUG_SHIFT = 0x34,
    GAME_ACTION_TAKE_PHOTO_FOR_PHOTOJOURNAL = 0x35,
    GAME_ACTION_ASSIGNABLE_SPECIAL_MOVE = 0x36,
    GAME_ACTION_QUICK_ACCESS_ITEM = 0x37,
    GAME_ACTION_CONTEXT_SENSITIVE_ITEM = 0x38,
    GAME_ACTION_CYCLE_THROUGH_SPELLS = 0x39,
    GAME_ACTION_COIN_GOLF_CANCEL_AIM = 0x3A,
    GAME_ACTION_CONFIRM_RESET_TO_FRONT_END = 0x3B,
    GAME_ACTION_MOVEMENT = 0x3C,
    GAME_ACTION_CAMERA_ROTATE = 0x3D,
    GAME_ACTION_CAMERA_ROTATE_LEFT = 0x3E,
    GAME_ACTION_CAMERA_ROTATE_RIGHT = 0x3F,
    GAME_ACTION_CAMERA_ZOOM_IN = 0x40,
    GAME_ACTION_CAMERA_ZOOM_OUT = 0x41,
    GAME_ACTION_ORACLE_MINIGAME_UP = 0x42,
    GAME_ACTION_ORACLE_MINIGAME_DOWN = 0x43,
    GAME_ACTION_ORACLE_MINIGAME_LEFT = 0x44,
    GAME_ACTION_ORACLE_MINIGAME_RIGHT = 0x45,
    GAME_ACTION_ORACLE_MINIGAME_QUIT = 0x46,
    GAME_ACTION_MOVE_MOUSE_ON_GUI = 0x47,
    GAME_ACTION_TOGGLE_LIVE_GUI = 0x48,
    GAME_ACTION_OPEN_EXPRESSION_MENU = 0x49,
    GAME_ACTION_TOGGLE_DEACTIVATE_LOCK_TARGET = 0x4A,
    GAME_ACTION_FIRST_PERSON_LOOKAROUND = 0x4B,
    GAME_ACTION_INVENTORY_UNSELECT = 0x4C,
    GAME_ACTION_CAMERA_MOVE_DOUBLE_AXIS = 0x4D,
    GAME_ACTION_CHARGE_GUILD_SEAL = 0x4E,
    GAME_ACTION_TAVERN_GAME_MOVEMENT = 0x4F,
    GAME_ACTION_TAVERN_GAME_CAMERA = 0x50,
    GAME_ACTION_TAVERN_GAME_ACTION_BUTTON = 0x51,
    GAME_ACTION_TAVERN_GAME_ALTERNATE_BUTTON = 0x52,
    GAME_ACTION_TAVERN_GAME_QUIT = 0x53,
    GAME_ACTION_PROJECTILE_TARGETING_ANALOGUE_ZOOM = 0x54,
    GAME_ACTION_TOGGLE_PASSIVE_AGGRESSIVE_MODE = 0x55,
    GAME_ACTION_ACTIVATE_SPELL_MODE = 0x56,
    GAME_ACTION_EXPRESSION_SHIFT = 0x57,
    GAME_ACTION_SCROLL_DESCRIPTION_UP = 0x58,
    GAME_ACTION_SCROLL_DESCRIPTION_DOWN = 0x59,
    GAME_ACTION_OPEN_WEAPONS_MENU = 0x5A,
    GAME_ACTION_OPEN_CLOTHING_MENU = 0x5B,
    GAME_ACTION_OPEN_ITEMS_MENU = 0x5C,
    GAME_ACTION_OPEN_CURRENT_QUESTS_MENU = 0x5D,
    GAME_ACTION_CYCLE_THROUGH_SPELLS_KEYBOARD = 0x5E,
    GAME_ACTION_TOGGLE_KILL_EVERYTHING_MODE = 0x5F,
    GAME_ACTION_OPEN_MAGIC_MENU = 0x60,
    GAME_ACTION_OPEN_EXPRESSIONS_MENU = 0x61,
    GAME_ACTION_OPEN_PERSONALITY_MENU = 0x62,
    GAME_ACTION_OPEN_LOGBOOK_MENU = 0x63,
    GAME_ACTION_OPEN_MAP_MENU = 0x64,
    GAME_ACTION_SCROLL_MENU = 0x65,
    GAME_ACTION_ZOOM_MAP_OUT = 0x66,
    GAME_ACTION_ZOOM_MAP_IN = 0x67,
    GAME_ACTION_SCROLL_MAP_LEFT = 0x68,
    GAME_ACTION_SCROLL_MAP_RIGHT = 0x69,
    GAME_ACTION_SCROLL_MAP_DOWN = 0x6A,
    GAME_ACTION_SCROLL_MAP_UP = 0x6B,
    GAME_ACTION_OPTIONS_SLIDER_LEFT = 0x6C,
    GAME_ACTION_OPTIONS_SLIDER_RIGHT = 0x6D,
    GAME_ACTION_DIGITAL_ANALOGUE_ZOOM_IN = 0x6E,
    GAME_ACTION_DIGITAL_ANALOGUE_ZOOM_OUT = 0x6F,
    GAME_ACTION_TOGGLE_VIEW_HERO_MODE = 0x70,
    GAME_ACTION_CENTRE_CAMERA = 0x71,
    GAME_ACTION_BETTING = 0x72,
    GAME_ACTION_COUNT = 0x73,
};
enum EMiniGameType : __int32
{
    MINIGAME_NONE = 0x0,
    MINIGAME_FISHING = 0x1,
    MINIGAME_DIGGING = 0x2,
    MINIGAME_PICKPOCKET = 0x3,
    MINIGAME_PICKLOCK = 0x4,
    MINIGAME_STEAL = 0x5,
    MINIGAME_TROPHY = 0x6,
    MINIGAME_ORACLE = 0x7,
};
enum ECameraOp : __int32
{
    CAM_OP_SPEAKEE_LEFT_ZOOM_ON_SPEAKER = 0x0,
    CAM_OP_SPEAKEE_RIGHT_ZOOM_ON_SPEAKER = 0x1,
    CAM_OP_SPEAKER_LEFT_ZOOM_ON_SPEAKEE = 0x2,
    CAM_OP_SPEAKER_RIGHT_ZOOM_ON_SPEAKEE = 0x3,
    CAM_OP_ZOOM_ON_SPEAKER_FACE = 0x4,
    CAM_OP_ZOOM_ON_SPEAKEE_FACE = 0x5,
};
enum EDoorTriggerType; 
enum EScriptVillageAttitude : __int32
{
    VILLAGE_ATTITUDE_NEUTRAL = 0x0,
    VILLAGE_ATTITUDE_HOSTILE = 0x1,
    VILLAGE_ATTITUDE_FRIENDLY = 0x2,
};
enum ECrime : __int32
{
    CRIME_NONE = 0x0,
    CRIME_WEAPON_OUT = 0x1,
    CRIME_TRESPASS = 0x2,
    CRIME_VANDALISM = 0x3,
    CRIME_LOCKPICKING = 0x4,
    CRIME_PICK_POCKETS = 0x5,
    CRIME_THEFT = 0x6,
    CRIME_ASSAULT = 0x7,
    CRIME_GBH = 0x8,
    CRIME_MURDER = 0x9,
    CRIME_LAST = 0xA,
};
enum EOpinionPostDeedType : __int32
{
    OPINION_POST_DEED_TYPE_NULL = 0x0,
    OPINION_POST_DEED_TYPE_RECIPIENT = 0x1,
    OPINION_POST_DEED_TYPE_WITNESSES = 0x2,
    OPINION_POST_DEED_TYPE_VILLAGE = 0x4,
    OPINION_POST_DEED_TYPE_GUARDS = 0x10,
    OPINION_POST_DEED_TYPE_RECIPIENT_AND_WITNESSES = 0x3,
    OPINION_POST_DEED_TYPE_ALL = 0x7,
};
enum ETargetingType : __int32
{
    TARGETING_NULL = 0x0,
    TARGETING_USABLE = 0x1,
    TARGETING_TALKABLE = 0x2,
    TARGETING_STAB = 0x4,
    TARGETING_SHOOTABLE = 0x8,
    TARGETING_MELEE = 0x10,
    TARGETING_ZTARGETING = 0x20,
};
enum ECutsceneBehaviour : __int32
{
    CUTSCENE_BEHAVIOUR_DEFAULT = 0x0,
    CUTSCENE_BEHAVIOUR_PAUSED = 0x1,
    CUTSCENE_BEHAVIOUR_NOT_PAUSED = 0x2, // Value is 2
};
enum ESex : __int32
{
    SEX_NULL = 0x0,
    SEX_MALE = 0x1,
    SEX_FEMALE = 0x2,
    NO_OF_SEXES = 0x3,
};
enum ECreatureGroup; 
enum EOpinionAttitudeType; 
enum EOpinion; 
enum EOpinionDeedType; 
enum EOpinionReactionType; 
enum EMusicSetType; 
enum EScriptAIPriority;
enum EHeroAbility : __int32
{
    HERO_ABILITY_NULL = 0x0,
    HERO_ABILITY_FORCE_PUSH = 0x1,
    HERO_ABILITY_TIME_SPELL = 0x2,
    HERO_ABILITY_ENFLAME_SPELL = 0x3,
    HERO_ABILITY_PHYSICAL_SHIELD_SPELL = 0x4,
    HERO_ABILITY_TURNCOAT_SPELL = 0x5,
    HERO_ABILITY_DRAIN_LIFE_SPELL = 0x6,
    HERO_ABILITY_RAISE_DEAD_SPELL = 0x7,
    HERO_ABILITY_BERSERK = 0x8,
    HERO_ABILITY_DOUBLE_STRIKE = 0x9,
    HERO_ABILITY_SUMMON_SPELL = 0xA,
    HERO_ABILITY_LIGHTNING_SPELL = 0xB,
    HERO_ABILITY_BATTLE_CHARGE = 0xC,
    HERO_ABILITY_ASSASSIN_RUSH = 0xD,
    HERO_ABILITY_HEAL_LIFE_SPELL = 0xE,
    HERO_ABILITY_GHOST_SWORD_SPELL = 0xF,
    HERO_ABILITY_FIREBALL_SPELL = 0x10,
    HERO_ABILITY_MULTI_ARROW = 0x11,
    HERO_ABILITY_DIVINE_WRATH_SPELL = 0x12,
    HERO_ABILITY_UNHOLY_POWER_SPELL = 0x13,
    MAX_NUMBER_OF_HERO_ABILITIES = 0x14 // Keep this for range checking
};
enum EClothingCoversArea : __int32
{
    COVERS_BODY_AREA_NULL = 0x0,
    COVERS_BODY_AREA_FEET = 0x1,
    COVERS_BODY_AREA_LEGS = 0x2,
    COVERS_BODY_AREA_ARSE = 0x4,
    COVERS_BODY_AREA_BODY = 0x8,
    COVERS_BODY_AREA_HEAD = 0x10,
    COVERS_BODY_AREA_ARMS = 0x20,
    COVERS_BODY_AREA_HANDS = 0x40,
    COVERS_BODY_AREA_FACE = 0x80,
    COVERS_BODY_AREA_MOUSTACHE = 0x100,
    COVERS_BODY_AREA_HORN = 0x200,
};
enum EScriptingStateGroups; 
enum EMusicSetType : __int32
{
    MUSIC_SET_NULL = 0x1,
    MUSIC_SET_FRESCO_WEDDING = 0x2,
    MUSIC_SET_CHAPEL_OF_EVIL = 0x3,
    MUSIC_SET_GUILD = 0x4,
    MUSIC_SET_GUILD_DAY = 0x5,
    MUSIC_SET_GUILD_NIGHT = 0x6,
    MUSIC_SET_HALL_OF_HEROES = 0x7,
    MUSIC_SET_TEMPLE_OF_LIGHT = 0x8,
    MUSIC_SET_ARENA_FANFARE = 0x9,
    MUSIC_SET_BANDIT_CAMP = 0xA,
    MUSIC_SET_BOWERSTONE = 0xB,
    MUSIC_SET_CAVES = 0xC,
    MUSIC_SET_DARKWOOD = 0xD,
    MUSIC_SET_GRAVEYARD = 0xE,
    MUSIC_SET_GRAVEYARD_PASSAGE = 0xF,
    MUSIC_SET_GREATWOOD = 0x10,
    MUSIC_SET_HAUNTED_HOUSE = 0x11,
    MUSIC_SET_LOOKOUT_POINT = 0x12,
    MUSIC_SET_OAKVALE = 0x13,
    MUSIC_SET_WITCHWOOD = 0x14,
    MUSIC_SET_QUEST_SUCCEEDED = 0x15,
    MUSIC_SET_QUEST_FAILED = 0x16,
    MUSIC_SET_BOSS = 0x17,
    MUSIC_SET_DANGER = 0x18,
    MUSIC_SET_PRISON = 0x19,
    MUSIC_SET_HOOK_COAST = 0x1A,
    MUSIC_SET_KNOTHOLE_GLADE = 0x1B,
    MUSIC_SET_EXECUTION_TREE = 0x1C,
    MUSIC_SET_GIBBET_WOODS = 0x1D,
    MUSIC_SET_KRAKEN_CHAMBER = 0x1E,
    MUSIC_SET_INTERLUDE = 0x1F,
    MUSIC_SET_DANGER_ONLY = 0x20,
    MUSIC_SET_DRAGON = 0x21,
    MUSIC_SET_ARENA_FIGHT = 0x22,
    MUSIC_SET_ARENA_FANFARE_01 = 0x23,
    MUSIC_SET_ARENA_FANFARE_02 = 0x24,
    MUSIC_SET_ARENA_FANFARE_03 = 0x25,
    MUSIC_SET_ARENA_FANFARE_04 = 0x26,
    MUSIC_SET_ARENA_FANFARE_05 = 0x27,
    MUSIC_SET_ARENA_FANFARE_06 = 0x28,
    MUSIC_SET_ARENA_FANFARE_07 = 0x29,
    MUSIC_SET_ARENA_FANFARE_08 = 0x2A,
    MUSIC_SET_ARENA_FANFARE_09 = 0x2B,
    MUSIC_SET_ARENA_FANFARE_10 = 0x2C,
    MUSIC_SET_CUTSCENE_DEAD_DAD = 0x2D,
    MUSIC_SET_CUTSCENE_FEET = 0x2E,
    MUSIC_SET_CUTSCENE_GUILD_CEREMONY = 0x2F,
    MUSIC_SET_CUTSCENE_TWINBLADE = 0x30,
    MUSIC_SET_CUTSCENE_THERESA_01 = 0x31,
    MUSIC_SET_CUTSCENE_THERESA_02 = 0x32,
    MUSIC_SET_CUTSCENE_WIZARD_BATTLE_INTRO = 0x33,
    MUSIC_SET_CUTSCENE_WIZARD_BATTLE_OUTRO = 0x34,
    MUSIC_SET_CUTSCENE_PRISON_MOTHER = 0x35,
    MUSIC_SET_CUTSCENE_JACK_BOSS_FIGHT_INTRO = 0x36,
    MUSIC_SET_CUTSCENE_JACK_BOSS_FIGHT_OUTRO = 0x37,
    MUSIC_SET_CUTSCENE_JACK_CAPTURES = 0x38,
    MUSIC_SET_CUTSCENE_GUILD_ARRIVAL = 0x39,
    MUSIC_SET_CUTSCENE_COLLECT_FIREHEART = 0x3A,
    MUSIC_SET_CUTSCENE_DRAGON_DEATH = 0x3B,
    MUSIC_SET_CUTSCENE_DRAGON_FIGHT_INTRO = 0x3C,
    MUSIC_SET_CUTSCENE_DRAGON_FIGHT_OUTRO_EVIL = 0x3D,
    MUSIC_SET_CUTSCENE_DRAGON_FIGHT_OUTRO_GOOD = 0x3E,
    MUSIC_SET_CUTSCENE_DRAGON_FIGHT_OUTRO_CHOICE = 0x3F,
    MUSIC_SET_CUTSCENE_ONE_YEAR_LATER = 0x40,
    MUSIC_SET_CUTSCENE_ORACLE_AWAKENS = 0x41,
    MUSIC_SET_CUTSCENE_SCYTHE_MESSAGE = 0x42,
    MUSIC_SET_CUTSCENE_SOUL2_MOTHER_INTRO = 0x43,
    MUSIC_SET_CUTSCENE_SOUL2_MOTHER_SUCCESS = 0x44,
    MUSIC_SET_CUTSCENE_SOUL3_GUILDMASTER_INTRO = 0x45,
    MUSIC_SET_CUTSCENE_SUMMON_SHIP_INTRO = 0x46,
    MUSIC_SET_CUTSCENE_SUMMON_SHIP_OUTRO = 0x47,
    MUSIC_SET_CUTSCENE_SOUL3_GUILDMASTER_OUTRO_EVIL = 0x48,
    MUSIC_SET_CUTSCENE_SOUL3_GUILDMASTER_OUTRO_GOOD = 0x49,
    MUSIC_SET_CUTSCENE_GATE_OPENS_BRIAR_ROSE = 0x4A,
    MUSIC_SET_CUTSCENE_GATE_OPENS_SCYTHE = 0x4B,
    MUSIC_SET_INTRO = 0x4C,
    NO_MUSIC_SETS = 0x4D,
};
namespace NEntityEvents {
    enum EEventType : __int32
    {
        EVENT_HIT_BY = 0x1,
        EVENT_TALKED_TO = 0x2,
        EVENT_EXPRESSION_PERFORMED_TO = 0x3,
        EVENT_APOLOGY_RECEIVED = 0x4,
        EVENT_ITEM_USED = 0x5,
        EVENT_DIED = 0x6,
        EVENT_TRIGGERED = 0x7,
        EVENT_KNOCKED_OUT = 0x8,
        EVENT_RECEIVED_MONEY = 0x9,
        EVENT_RECEIVED_ITEM = 0xA,
        EVENT_SHOWN_ITEM = 0xB,
        EVENT_SOLD_ITEM = 0xC,
        EVENT_KILL_LOCKED = 0xD,
        EVENT_VILLAGE_MOB_AWESOME_HERO = 0xE,
        EVENT_VILLAGE_MOB_LYNCHED_HERO = 0xF,
        EVENT_VILLAGE_HERO_WELCOMED = 0x10,
        EVENT_VILLAGE_RESPONDED_TO_HERO = 0x11,
        EVENT_HERO_HAS_BEEN_SPOKEN_TO_BY_VILLAGERS = 0x12,
        EVENT_HERO_HAS_BEEN_SPOTTED_PICKPOCKETING = 0x13,
        EVENT_HERO_HAS_BEEN_SPOTTED_PICKINGLOCK = 0x14,
        EVENT_HERO_HAS_BEEN_SPOTTED_STEALING = 0x15,
        EVENT_CREATURE_INTERACTION_TARGET = 0x16,
        EVENT_CREATURE_READY_FOR_INTERACTION = 0x17,
        EVENT_CHILD_HURT_GO_TO_MOTHER = 0x18,
        EVENT_VILLAGER_INTERACTION = 0x19,
        EVENT_PERFORMED_SPECIAL_ABILITY = 0x1A,
        EVENT_HIT_BY_SPECIAL_ABILITY = 0x1B,
        EVENT_OPENED_CHEST = 0x1C,
        EVENT_HIT_THING = 0x1D,
        EVENT_ATTACKED_WITH_MELEE_WEAPON_WITHOUT_HITTING_ANYTHING = 0x1E,
        EVENT_ATTACKED_WITH_BARE_HANDS_WITHOUT_HITTING_ANYTHING = 0x1F,
        EVENT_ATTACKED_WITH_FLOURISH_WITHOUT_HITTING_ANYTHING = 0x20,
        EVENT_TALKED_TO_ANYONE = 0x21,
        EVENT_KILLED_CREATURE = 0x22,
        EVENT_MORALITY_CHANGED = 0x23,
        EVENT_CUT_SCENE_ANIM_EVENT = 0x24,
        EVENT_CREATURE_CHARGING = 0x25,
        EVENT_FIRED_SHOT = 0x26,
        EVENT_SHOT_STRUCK = 0x27,
        EVENT_RECEIVED_ITEM_IN_INVENTORY = 0x28,
        EVENT_KICKED = 0x29,
    };
}
namespace CHeroLogBook {
    namespace CHeroLogBookEntry {
        enum ECategory : __int32
        {
            CATEGORY_QUEST = 0x0,
            CATEGORY_STORY = 0x1,
            CATEGORY_TUTORIAL = 0x2,
            CATEGORY_BASICS = 0x3,
            CATEGORY_OBJECTS = 0x4,
            CATEGORY_TOWNS = 0x5,
            CATEGORY_HERO = 0x6,
            CATEGORY_COMBAT = 0x7,
        };
    }
}
template<class T> class CArray; 

// --- TYPE DEFS ---
typedef void(__thiscall* tDestructor)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tError)(CGameScriptInterfaceBase* This, const CCharString* pErrorType, const CCharString* pMessage, const CCharString* pContext, unsigned int unknown);
typedef void(__thiscall* tTraceMessage)(CGameScriptInterfaceBase* This, const CCharString* pMessage);
typedef void(__thiscall* tValidate)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetDebugCameraType)(CGameScriptInterfaceBase* This, int cameraType);
typedef void(__thiscall* tDeactivateBoastUi)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsXbox)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tNewScriptFrame)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tStartScriptingEntity)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, CScriptGameResourceObjectScriptedThingBase* pScriptObject, EScriptAIPriority ePriority);
typedef bool(__thiscall* tIsEntityUnderScriptedControl)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tIsActiveThreadTerminating)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsLevelLoaded)(CGameScriptInterfaceBase* This, const CCharString* pLevelName);
typedef bool(__thiscall* tIsRegionLoaded)(CGameScriptInterfaceBase* This, const CCharString* pRegionName);
typedef bool(__thiscall* tIsRegionLoadedAndPreloaded)(CGameScriptInterfaceBase* This, const CCharString* pRegionName);
typedef bool(__thiscall* tIsRegionDefLoaded)(CGameScriptInterfaceBase* This, const CCharString* pRegionDef);
typedef const CCharString* (__thiscall* tGetRegionName)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tMsgIsLevelLoaded)(CGameScriptInterfaceBase* This, const CCharString* pLevelName);
typedef bool(__thiscall* tMsgIsLevelUnloaded)(CGameScriptInterfaceBase* This, const CCharString* pLevelName);
typedef bool(__thiscall* tMsgOnLevelLoaded)(CGameScriptInterfaceBase* This, std::list<CCharString>* pOutLevelNames);
typedef bool(__thiscall* tMsgOnLevelUnloaded)(CGameScriptInterfaceBase* This, std::list<CCharString>* pOutLevelNames);
typedef bool(__thiscall* tMsgIsRegionLoaded)(CGameScriptInterfaceBase* This, const CCharString* pRegionName);
typedef bool(__thiscall* tMsgIsRegionUnloaded)(CGameScriptInterfaceBase* This, const CCharString* pRegionName);
typedef bool(__thiscall* tMsgOnRegionLoaded)(CGameScriptInterfaceBase* This, CCharString* pOutRegionName);
typedef bool(__thiscall* tMsgOnRegionUnloaded)(CGameScriptInterfaceBase* This, CCharString* pOutRegionName);
typedef bool(__thiscall* tMsgOnRegionPreunload)(CGameScriptInterfaceBase* This, CCharString* pOutRegionName);
typedef bool(__thiscall* tMsgOnQuestCompleted)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef bool(__thiscall* tMsgOnAnyQuestCompleted)(CGameScriptInterfaceBase* This, CCharString* pOutQuestName);
typedef bool(__thiscall* tMsgOnQuestFailed)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef bool(__thiscall* tMsgOnQuestCompletedBeforeScreenShown)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef bool(__thiscall* tMsgOnQuestFailedBeforeScreenShown)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef bool(__thiscall* tMsgOnQuestAccepted)(CGameScriptInterfaceBase* This, CCharString* pOutQuestName);
typedef bool(__thiscall* tMsgOnFeatAccepted)(CGameScriptInterfaceBase* This, int* pOutFeatID);
typedef bool(__thiscall* tMsgIsBoastMade)(CGameScriptInterfaceBase* This, int boastID);
typedef bool(__thiscall* tMsgOnHeroCastSpell)(CGameScriptInterfaceBase* This, EHeroAbility* pAbility);
typedef bool(__thiscall* tMsgOnHeroPickedPocket)(CGameScriptInterfaceBase* This, CScriptThing* pTargetThing);
typedef bool(__thiscall* tMsgOnHeroPickedLock)(CGameScriptInterfaceBase* This, CScriptThing* pTargetThing);
typedef bool(__thiscall* tMsgOnFishingGameFinished)(CGameScriptInterfaceBase* This, CScriptThing* pFishingSpot);
typedef bool(__thiscall* tMsgOnTavernGameFinished)(CGameScriptInterfaceBase* This, const CScriptThing* pGame);
typedef bool(__thiscall* tMsgOnHeroRewardedWithItemsFrom)(CGameScriptInterfaceBase* This, CCharString* pOutContainerName);
typedef bool(__thiscall* tMsgOnChestOpeningCancelled)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tDontPopulateNextLoadedRegion)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tGetWanderingPopulationScriptDefNameInCurrentRegion)(CGameScriptInterfaceBase* This, CCharString* pOutDefName);
typedef void(__thiscall* tGetWanderingPopulationScriptDefNameInRegion)(CGameScriptInterfaceBase* This, const CCharString* pRegionName, CCharString* pOutDefName);
typedef bool(__thiscall* tIsHeroAllowedHenchmenInCurrentRegion)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsHeroAllowedHenchmenInRegion)(CGameScriptInterfaceBase* This, const CCharString* pRegionName);
typedef void(__thiscall* tPostAddScriptedEntities)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsPlayerHoldingUnsheatheRangedWeaponButton)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsPlayerHoldingLockTargetButton)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsPlayerHoldingFireRangedWeaponButton)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsPlayerHoldingFirstPersonTargetingButton)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsHeroInProjectileWeaponMode)(CGameScriptInterfaceBase* This);
typedef CScriptThing* (__thiscall* tGetHero)(CGameScriptInterfaceBase* This);
typedef CScriptThing* (__thiscall* tGetHeroTargetedThing)(CGameScriptInterfaceBase* This, CScriptThing* pResult);
typedef CScriptThing* (__thiscall* tGetThingWithScriptName1)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pName);
typedef CScriptThing* (__thiscall* tGetThingWithScriptName2)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pName, const CCharString* pRegionName);
typedef CScriptThing* (__thiscall* tGetRandomThingWithScriptName)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pName);
typedef int(__thiscall* tGetAllThingsWithScriptName)(CGameScriptInterfaceBase* This, const CCharString* pName, std::vector<CScriptThing>* pOutThings);
typedef int(__thiscall* tGetAllCreaturesInAreaWithScriptName)(CGameScriptInterfaceBase* This, const CCharString* pName, const C3DVector* pPosition, float radius, std::vector<CScriptThing>* pOutThings);
typedef CScriptThing* (__thiscall* tGetNearestWithScriptName)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CScriptThing* pRelativeTo, const CCharString* pName);
typedef CScriptThing* (__thiscall* tGetFurthestWithScriptName)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CScriptThing* pRelativeTo, const CCharString* pName);
typedef int(__thiscall* tGetAllThingsWithDefNameByDistanceFrom)(CGameScriptInterfaceBase* This, const CScriptThing* pRelativeTo, const CCharString* pDefName, std::vector<CScriptThing>* pOutThings);
typedef int(__thiscall* tGetAllThingsWithDefName)(CGameScriptInterfaceBase* This, const CCharString* pDefName, std::vector<CScriptThing>* pOutThings);
typedef CScriptThing* (__thiscall* tGetNearestWithDefName)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CScriptThing* pRelativeTo, const CCharString* pDefName);
typedef CScriptThing* (__thiscall* tGetFurthestWithDefName)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CScriptThing* pRelativeTo, const CCharString* pDefName);
typedef CScriptThing* (__thiscall* tGetThingWithUID)(CGameScriptInterfaceBase* This, CScriptThing* pResult, unsigned __int64 uid);
typedef int(__thiscall* tGetAllCreaturesExcludingHero)(CGameScriptInterfaceBase* This, std::vector<CScriptThing>* pOutThings);
typedef int(__thiscall* tGetAllThingsInLevel)(CGameScriptInterfaceBase* This, const CCharString* pLevelName, std::vector<CScriptThing>* pOutThings);
typedef bool(__thiscall* tIsThingWithThisUIDAlive)(CGameScriptInterfaceBase* This, unsigned __int64 uid);
typedef int(__thiscall* tRegisterTimer)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tDeregisterTimer)(CGameScriptInterfaceBase* This, int timerId);
typedef void(__thiscall* tSetTimer)(CGameScriptInterfaceBase* This, int timerId, int time);
typedef int(__thiscall* tGetTimer)(CGameScriptInterfaceBase* This, int timerId);
typedef CScriptThing* (__thiscall* tCreateCreature)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pDefName, const C3DVector* pPosition, const CCharString* pScriptName, bool unknown);
typedef CScriptThing* (__thiscall* tCreateCreatureNearby)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pDefName, const C3DVector* pPosition, float radius, const CCharString* pScriptName, bool doGenerateAction);
typedef CScriptThing* (__thiscall* tCreateCreatureOnEntity)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pDefName, const CScriptThing* pOnThing, const CCharString* pScriptName);
typedef CScriptThing* (__thiscall* tTurnCreatureInto)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CScriptThing* pTarget, const CCharString* pNewDefName);
typedef void(__thiscall* tSetCreatureCreationDelayFrames)(CGameScriptInterfaceBase* This, int frames);
typedef void(__thiscall* tResetCreatureCreationDelayFrames)(CGameScriptInterfaceBase* This);
typedef CScriptThing* (__thiscall* tCreateObject1)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pDefName, const C3DVector* pPosition, float rotation, const CCharString* pScriptName);
typedef CScriptThing* (__thiscall* tCreateObject2)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pDefName, const C3DVector* pPosition, const CCharString* pScriptName);
typedef CScriptThing* (__thiscall* tCreateObjectOnEntity)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pDefName, const CScriptThing* pOnThing, const CCharString* pScriptName);
typedef bool(__thiscall* tMsgOnBoastMade)(CGameScriptInterfaceBase* This, int* pOutBoastID, CCharString* pOutBoastName);
typedef bool(__thiscall* tMsgOnBoastsMade)(CGameScriptInterfaceBase* This, std::vector<std::pair<long, CCharString>>* pOutBoasts);
typedef void(__thiscall* tRemoveBoastMessage)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsQuestStartScreenActive)(CGameScriptInterfaceBase* This, CCharString* pOutQuestName);
typedef bool(__thiscall* tMsgOnLeavingQuestStartScreen)(CGameScriptInterfaceBase* This, CCharString* pOutQuestName);
typedef bool(__thiscall* tMsgOnLeavingExperienceSpendingScreen)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tMsgIsGameInfoClickedPast)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tMsgIsTutorialClickedPast)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tMsgIsActionModeButtonPressed)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tMsgOnExpressionPerformed)(CGameScriptInterfaceBase* This, CCharString* pOutExpressionName);
typedef bool(__thiscall* tMsgIsCutSceneSkipped)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tRemoveAllCutSceneSkippedMessages)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tMsgOnHeroHairTypeChanged)(CGameScriptInterfaceBase* This, EClothingCoversArea area, CCharString* pOutHairName);
typedef bool(__thiscall* tMsgOnHeroUsedTeleporter)(CGameScriptInterfaceBase* This, CCharString* pOutTeleporterName);
typedef bool(__thiscall* tMsgOnHeroUsedGuildSeal)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tMsgOnGameSavedManually)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tMsgOnHeroSlept)(CGameScriptInterfaceBase* This, bool* pOutWasInterrupted);
typedef bool(__thiscall* tMsgOnHeroFiredRangedWeapon)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tAddScreenMessage)(CGameScriptInterfaceBase* This, const CCharString* pMessage, ETextGroupSelectionMethod eMethod);
typedef void(__thiscall* tAddScreenTitleMessage)(CGameScriptInterfaceBase* This, const CCharString* pMessage, float duration, bool bUnknown);
typedef void(__thiscall* tDisplayGameInfo)(CGameScriptInterfaceBase* This, const CCharString* pInfoKey);
typedef void(__thiscall* tDisplayGameInfoText)(CGameScriptInterfaceBase* This, const CWideString* pWideText);
typedef bool(__thiscall* tIsSafeToDisplayGameInfo)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tDisplayTutorial)(CGameScriptInterfaceBase * This, ETutorialCategory eCategory);
typedef bool(__thiscall* tIsTutorialSystemEnabled)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tGiveHeroWeapon)(CGameScriptInterfaceBase* This, const CCharString* pWeaponDefName, bool bEquip);
typedef void(__thiscall* tSetWeaponAsHerosActiveWeapon)(CGameScriptInterfaceBase* This, const CCharString* pWeaponDefName);
typedef void(__thiscall* tGiveHeroItem)(CGameScriptInterfaceBase* This, const CScriptThing* pItemThing);
typedef bool(__thiscall* tGiveHeroItemsFromContainer)(CGameScriptInterfaceBase* This, const CScriptThing* pContainerThing, bool bShowUI);
typedef CScriptThing* (__thiscall* tCreateEffectAtPosition)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pEffectName, const C3DVector* pPosition, const CCharString* pScriptName, float angle,bool independent_object, bool always_update);
typedef CScriptThing* (__thiscall* tCreateEffectOnThing)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pEffectName, const CScriptThing* pOnThing, const CCharString* pBoneName, const CCharString* pScriptName, bool independent_object, bool always_update);
typedef CScriptThing* (__thiscall* tCreateLight)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const C3DVector* pPosition, const CRGBColour* pColour, const CCharString* pScriptName, float inner_radius, float outer_radius, float flicker);
typedef CScriptThing* (__thiscall* tCreateExperienceOrb)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const C3DVector* pPosition, int amount);
typedef CScriptThing* (__thiscall* tCreateExplosion)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pDefName, const C3DVector* pPosition, const C3DVector* pDirection, CCharString scriptName);
typedef CScriptThing* (__thiscall* tCreatePhysicalBarrier)(CGameScriptInterfaceBase* This, CScriptThing* pResult, float size, const C3DVector* pPosition, const C3DVector* pDirection, CCharString scriptName);
typedef CScriptThing* (__thiscall* tCreateRumble)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const C3DVector* pPosition, float f1, float f2, CCharString scriptName);
typedef void(__thiscall* tClearAllRumbles)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tRemoveThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool b1, bool b2);
typedef void(__thiscall* tShowOnScreenMessage1)(CGameScriptInterfaceBase* This, const C2DVector* pPosition, const CCharString* pMessage, const CRGBColour* pColour, const CCharString* pFontName);
typedef void(__thiscall* tShowMessageWithButtons)(CGameScriptInterfaceBase* This, const CCharString* pMessage, const CCharString* pButton1Response, const CCharString* pButton2Response, float displayTime);
typedef void(__thiscall* tShowOnScreenMessage3)(CGameScriptInterfaceBase* This, const CCharString* pMessage, float duration);
typedef void(__thiscall* tModifyThingHealth)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, float amount, bool bUnknown);
typedef void(__thiscall* tEntitySetMaxHealth)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, float maxHealth, bool bSetCurrentToMax);
typedef void(__thiscall* tSetThingAsKilled)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tGiveHeroNewQuestObjective)(CGameScriptInterfaceBase* This, const CCharString* pObjectiveText, unsigned int objectiveID);
typedef void(__thiscall* tTellHeroQuestObjectiveCompleted)(CGameScriptInterfaceBase* This, unsigned int objectiveID);
typedef void(__thiscall* tTellHeroQuestObjectiveFailed)(CGameScriptInterfaceBase* This, unsigned int objectiveID);
typedef void(__thiscall* tSetQuestWorldMapOffset)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, const C2DCoordI* pOffset);
typedef bool(__thiscall* tIsHeroOnQuest)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tHeroReceiveMessageFromGuildMaster)(CGameScriptInterfaceBase* This, const CCharString* pMessage, const CCharString* pSound, bool b1, bool b2);
typedef void(__thiscall* tSetGuildMasterMessages)(CGameScriptInterfaceBase* This, bool bAreEnabled);
typedef void(__thiscall* tActivateMultipleQuests)(CGameScriptInterfaceBase* This, const CArray<CCharString>* pQuestNames);
typedef void(__thiscall* tActivateQuestWithoutLoadingResources)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef void(__thiscall* tActivateMultipleQuestsWithoutLoadingResources)(CGameScriptInterfaceBase* This, const CArray<CCharString>* pQuestNames);
typedef void(__thiscall* tDeactivateQuestLater)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, unsigned int delay);
typedef void(__thiscall* tPrepareQuestsWhenFinalQuestIsActivated)(CGameScriptInterfaceBase* This, const CCharString* pFinalQuestName);
typedef void(__thiscall* tPrepareQuestsWhenFinalQuestIsCompleted)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsQuestActive)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef bool(__thiscall* tIsQuestRegistered)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef bool(__thiscall* tIsQuestCompleted)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef bool(__thiscall* tIsQuestFailed)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef void(__thiscall* tSetQuestAsCompleted)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, bool b1, bool b2, bool b3);
typedef void(__thiscall* tSetQuestAsFailed)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, bool b1, const CWideString* pMessage, bool b2);
typedef void(__thiscall* tSetQuestAsPersistent)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, bool bIsPersistent);
typedef const CCharString* (__thiscall* tGetExclusiveQuestScriptName)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tRemoveQuestCardFromGuild)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef void(__thiscall* tRemoveQuestCardFromHero)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef void(__thiscall* tRemoveAllAvailableQuestCardsFromGuild)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tFailAllActiveQuests)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tGetAllActiveQuestInfo)(CGameScriptInterfaceBase* This, std::vector<CCharString>* pOutNames, std::vector<CCharString>* pOutDescriptions);
typedef void(__thiscall* tAddFeatCard)(CGameScriptInterfaceBase* This, int featID, const CCharString* pName, const CCharString* pDescription);
typedef void(__thiscall* tAddBoast)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, int boastID, int renown, int gold, bool bIsBoast, const CCharString* pBoastText, int textID);
typedef void(__thiscall* tRemoveBoast)(CGameScriptInterfaceBase* This, int boastID, const CCharString* pQuestName);
typedef void(__thiscall* tSetBoastAsFailed)(CGameScriptInterfaceBase* This, int boastID, const CCharString* pQuestName);
typedef void(__thiscall* tSetBoastAsCompleted)(CGameScriptInterfaceBase* This, int boastID, const CCharString* pQuestName);
typedef bool(__thiscall* tIsBoastTaken)(CGameScriptInterfaceBase* This, int boastID, const CCharString* pQuestName);
typedef void(__thiscall* tAddLogBookEntry)(CGameScriptInterfaceBase* This, const CWideString* pTitle, const CWideString* pDescription, const CWideString* pTexture, CHeroLogBook::CHeroLogBookEntry::ECategory eCategory);
typedef void(__thiscall* tKickOffDeathScreen)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tKickOffCreditsScreen)(CGameScriptInterfaceBase* This, CCharString* pCreditsName);
typedef void(__thiscall* tSetPreferredQuickAccessItem)(CGameScriptInterfaceBase* This, const CCharString* pItemName, int dPadDirection, int slot);
typedef CCharString* (__thiscall* tGetDeathRecoveryMarkerName)(CGameScriptInterfaceBase* This, CCharString* pResult);
typedef void(__thiscall* tSetDeathRecoveryMarkerName)(CGameScriptInterfaceBase* This, const CCharString* pMarkerName);
typedef void(__thiscall* tResetDeathRecoveryMarkerNameToDefault)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsToFailQuestOnDeath)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetWhetherToFailQuestOnDeath)(CGameScriptInterfaceBase* This, bool bShouldFail);
typedef void(__thiscall* tResetWhetherToFailQuestOnDeathToDefault)(CGameScriptInterfaceBase* This);
typedef CScriptThing* (__thiscall* tGetMostRecentValidUsedTarget)(CGameScriptInterfaceBase* This, CScriptThing* pResult);
typedef CCharString* (__thiscall* tGetMostRecentValidUsedTargetName)(CGameScriptInterfaceBase* This, CCharString* pResult);
typedef void(__thiscall* tDisplayQuestInfo)(CGameScriptInterfaceBase* This, bool bDisplay);
typedef void(__thiscall* tSetQuestInfoName)(CGameScriptInterfaceBase* This, const char* pName);
typedef void(__thiscall* tSetQuestInfoText)(CGameScriptInterfaceBase* This, const char* pText);
typedef int(__thiscall* tAddQuestInfoBar)(CGameScriptInterfaceBase* This, float current, float max, const CRGBColour* pColour1, const CRGBColour* pColour2, const CCharString* pTexture, const CCharString* pText, float scale);
typedef int(__thiscall* tAddQuestInfoBarHealth)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CRGBColour* pColour, const CCharString* pTexture, float scale);
typedef int(__thiscall* tAddQuestInfoTimer)(CGameScriptInterfaceBase* This, const CTimer* pTimer, const CCharString* pText, float scale);
typedef int(__thiscall* tAddQuestInfoCounter1)(CGameScriptInterfaceBase* This, const CCharString* pText, int count, float scale);
typedef int(__thiscall* tAddQuestInfoCounter2)(CGameScriptInterfaceBase* This, const CCounter* pCounter, const CCharString* pText, float scale);
typedef int(__thiscall* tAddQuestInfoCounterList)(CGameScriptInterfaceBase* This, const CCharString* pText, int count, float scale);
typedef int(__thiscall* tAddQuestInfoTick1)(CGameScriptInterfaceBase* This, EGameAction eAction, bool bState, float scale);
typedef int(__thiscall* tAddQuestInfoTick2)(CGameScriptInterfaceBase* This, const CCharString* pText, bool bState, float scale);
typedef void(__thiscall* tUpdateQuestInfoBar)(CGameScriptInterfaceBase* This, int id, float current, float max, float scale);
typedef void(__thiscall* tChangeQuestInfoBarColour)(CGameScriptInterfaceBase* This, int id, const CRGBColour* pColour1, const CRGBColour* pColour2);
typedef void(__thiscall* tUpdateQuestInfoTimer)(CGameScriptInterfaceBase* This, int id, float scale);
typedef void(__thiscall* tUpdateQuestInfoCounter)(CGameScriptInterfaceBase* This, int id, int count, int max);
typedef void(__thiscall* tUpdateQuestInfoCounterList)(CGameScriptInterfaceBase* This, int id, int count, int max);
typedef void(__thiscall* tUpdateQuestInfoTick)(CGameScriptInterfaceBase* This, int id, bool bState);
typedef void(__thiscall* tRemoveQuestInfoElement)(CGameScriptInterfaceBase* This, int id);
typedef void(__thiscall* tRemoveAllQuestInfoElements)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tDisplayTime)(CGameScriptInterfaceBase* This, bool bDisplay);
typedef void(__thiscall* tDisplayMoneyBag)(CGameScriptInterfaceBase* This, bool bDisplay);
typedef void(__thiscall* tDisplayMiniGameInfo)(CGameScriptInterfaceBase* This, bool bDisplay, EMiniGameType eType);
typedef void(__thiscall* tUpdateMiniGameInfoBar)(CGameScriptInterfaceBase* This, float value);
typedef bool(__thiscall* tIsEntityPickPocketable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tIsEntityPickLockable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tIsEntityStealable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntitySetAsPickPocketed)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntitySetAsPickLocked)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntitySetAsStolen)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tMiniMapAddMarker)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pMarkerName);
typedef void(__thiscall* tMiniMapSetMarkerGraphic)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pGraphicName);
typedef void(__thiscall* tMiniMapRemoveMarker)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tMiniMapRemoveAllMarkers)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tMiniMapAllowRouteBetweenRegions)(CGameScriptInterfaceBase* This, const CCharString* pRegion1, const CCharString* pRegion2, bool bAllow);
typedef void(__thiscall* tMiniMapSetAsEnabled)(CGameScriptInterfaceBase* This, bool bIsEnabled);
typedef void(__thiscall* tEntitySetAsHiddenOnMiniMap)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsHidden);
typedef void(__thiscall* tSetHUDEnabled)(CGameScriptInterfaceBase* This, bool bIsEnabled);
typedef bool(__thiscall* tTextEntryExists)(CGameScriptInterfaceBase* This, const CCharString* pTextKey);
typedef CCharString* (__thiscall* tGetValidTextEntryNameWithAttitude)(CGameScriptInterfaceBase* This, CCharString* pResult, const CScriptThing* pThing, const CCharString* pTextKey);
typedef void(__thiscall* tEntitySetWillBeUsingNarrator)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pDialogueKey);
typedef void(__thiscall* tFadeScreenOutUntilNextCallToFadeScreenIn)(CGameScriptInterfaceBase* This, float fadeTime, float holdTime);
typedef bool(__thiscall* tIsScreenFadingOut)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tEndCutFade)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tEndLetterBox)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tRemoveHeroClothing)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetHeroAsWearing)(CGameScriptInterfaceBase* This, const CCharString* pClothingDefName);
typedef void(__thiscall* tChangeHeroHairstyle)(CGameScriptInterfaceBase* This, const CCharString* pHairstyleDefName);
typedef void(__thiscall* tRemoveHeroHairstyle)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsWearingHairstyle)(CGameScriptInterfaceBase* This, CScriptThing* pThing, const CCharString* pHairstyleDefName);
typedef bool(__thiscall* tIsPlayerCarryingItemOfType)(CGameScriptInterfaceBase* This, const CCharString* pDefName);
typedef bool(__thiscall* tIsPlayerWieldingWeapon)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsEntityWieldingWeapon)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tIsEntityWieldingMeleeWeapon)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tIsEntityWieldingRangedWeapon)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tGetPreviouslyWieldedMeleeWeaponName)(CGameScriptInterfaceBase* This, CCharString* pOutName);
typedef bool(__thiscall* tGetPreviouslyWieldedRangedWeaponName)(CGameScriptInterfaceBase* This, CCharString* pOutName);
typedef bool(__thiscall* tIsEntityAbleToAttack)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef CScriptThing* (__thiscall* tEntityGetThingInPrimarySlot)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CScriptThing* pThing);
typedef void(__thiscall* tApplyHeroPenaltyForDeath)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tGiveHeroTitle)(CGameScriptInterfaceBase* This, const CCharString* pTitleKey);
typedef EHeroTitle(__thiscall* tGetHeroTitle)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tEntitySetAsMarryable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsMarryable);
typedef void(__thiscall* tEntitySetAsAbleToRegionFollowWhenMarried)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bCanFollow);
typedef void(__thiscall* tEntityForceMarriageToHero)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsForced);
typedef bool(__thiscall* tIsEntityMarriedToHero)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tIsEntityMarriable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tGetHeroHasMarried)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tGetHeroHasCurrentMarriage)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tGetHeroHasDivorcedMarriage)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tGetHeroHasChildren)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tGetHeroHasMurderedWife)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsHeroChild)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tCancelHeroTeleportEffects)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetNumberOfTimesHeroHasHadSex)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetNumberOfTimesHeroHasHadSex)(CGameScriptInterfaceBase* This, int count);
typedef void(__thiscall* tSetHeroAsHavingHadSex)(CGameScriptInterfaceBase* This, bool bHasHadSex);
typedef void(__thiscall* tSetHeroAsHavingHadGaySex)(CGameScriptInterfaceBase* This, bool bHasHadGaySex);
typedef void(__thiscall* tGiveThingHeroRewardItem)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pItemDefName, const CCharString* pBoneName);
typedef void(__thiscall* tGiveThingItemInHand)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pItemDefName, bool bShow);
typedef void(__thiscall* tGiveThingItemInSlot)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pItemDefName, const CCharString* pSlotName);
typedef void(__thiscall* tGiveHeroExpression)(CGameScriptInterfaceBase* This, const CCharString* pExpressionName, int level, bool bShowPopup);
typedef bool(__thiscall* tHeroHasExpression)(CGameScriptInterfaceBase* This, const CCharString* pExpressionName);
typedef bool(__thiscall* tIsHeroPerformingExpression)(CGameScriptInterfaceBase* This, const CCharString* pExpressionName);
typedef bool(__thiscall* tIsDPadButtonHeldForExpression)(CGameScriptInterfaceBase* This, const CCharString* pExpressionName);
typedef void(__thiscall* tEntityFollowThing)(CGameScriptInterfaceBase* This, const CScriptThing* pFollower, const CScriptThing* pTarget, float distance, bool bUnknown);
typedef void(__thiscall* tEntityStopFollowing)(CGameScriptInterfaceBase* This, const CScriptThing* pFollower);
typedef bool(__thiscall* tGetFollowingEntityList)(CGameScriptInterfaceBase* This, const CScriptThing* pTarget, std::vector<CScriptThing>* pOutFollowers);
typedef bool(__thiscall* tGetHeroSummonedCreaturesList)(CGameScriptInterfaceBase* This, std::vector<CScriptThing>* pOutCreatures);
typedef bool(__thiscall* tGetPerceivingHeroEntityList)(CGameScriptInterfaceBase* This, std::vector<CScriptThing>* pOutEntities);
typedef bool(__thiscall* tIsEntityFollowingHero)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntitySetAsAllowedToFollowHero)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsAllowed);
typedef void(__thiscall* tEntitySetAsAllowedToChangeRegionFollowingState)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsAllowed);
typedef void(__thiscall* tEntitySetAsRespondingToFollowAndWaitExpressions)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bDoesRespond);
typedef void(__thiscall* tEntitySetAsMirroringHeroEnemyRelationsWhileFollowing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bDoesMirror);
typedef void(__thiscall* tTeleportAllFollowersToHeroPosition)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tEntityTeleportToHeroPosition)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tSendEntityEvent)(CGameScriptInterfaceBase* This, NEntityEvents::EEventType eEvent, const CScriptThing* pSender, const CScriptThing* pReceiver, CThing* pExtraData);
typedef float(__thiscall* tGetWaterHeightAtPosition)(CGameScriptInterfaceBase* This, const C3DVector* pPosition);
typedef bool(__thiscall* tIsFishingSpotEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pSpot);
typedef void(__thiscall* tDisableFishingSpot)(CGameScriptInterfaceBase* This, const CScriptThing* pSpot);
typedef void(__thiscall* tUpdateFishWeight)(CGameScriptInterfaceBase* This, const CScriptThing* pSpot);
typedef float(__thiscall* tGetBestFishWeight)(CGameScriptInterfaceBase* This, const CCharString* pFishName);
typedef void(__thiscall* tHeroGoFishing)(CGameScriptInterfaceBase* This, bool bGo);
typedef int(__thiscall* tGetHeroFishingLevel)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tHeroGoDigging)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tHeroStopDigging)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tHeroPlayOracleMinigame)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsHeroPlayingOracleMinigame)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tHasHeroWonOracleMinigame)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tHeroPlayFireheartMinigame)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tHeroQuitFireheartMinigame)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tHasHeroForceQuitFireheartMinigame)(CGameScriptInterfaceBase* This);
typedef float(__thiscall* tGetHeroHealth)(CGameScriptInterfaceBase* This);
typedef float(__thiscall* tGetHeroHealthMax)(CGameScriptInterfaceBase* This);
typedef float(__thiscall* tGetHeroHealthPercentage)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetHeroWillEnergy)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetHeroWillEnergyMax)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetHeroWillEnergyPercentage)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tChangeHeroHealthBy)(CGameScriptInterfaceBase* This, float amount, bool b1, bool b2);
typedef int(__thiscall* tGetHeroGold)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetHeroAbleToGainExperience)(CGameScriptInterfaceBase* This, bool bCanGain);
typedef void(__thiscall* tSheatheHeroWeapons)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetHeroWillAsUsable)(CGameScriptInterfaceBase* This, bool bIsUsable);
typedef void(__thiscall* tSetHeroWeaponsAsUsable)(CGameScriptInterfaceBase* This, bool bIsUsable);
typedef void(__thiscall* tSetWeaponOutCrimeEnabled)(CGameScriptInterfaceBase* This, bool bIsEnabled);
typedef void(__thiscall* tSetGuardsIgnoreCrimes)(CGameScriptInterfaceBase* This, bool bDoIgnore);
typedef void(__thiscall* tRemoveAllHeroWeapons)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsReportedOrUnreportedCrimeKnown)(CGameScriptInterfaceBase* This, const CScriptThing* pVillage);
typedef void(__thiscall* tConfiscateAllHeroItems)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tConfiscateAllHeroWeapons)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tConfiscateItemsOfTypeFromHero)(CGameScriptInterfaceBase* This, const CCharString* pDefName);
typedef void(__thiscall* tReturnAllConfiscatedItemsToHero)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tGiveHeroTutorial)(CGameScriptInterfaceBase* This, ETutorialCategory eCategory);
typedef void(__thiscall* tMakeHeroCarryItemInHand1)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool setAsActive, bool setAsPersistent);
typedef void(__thiscall* tMakeHeroCarryItemInHand2)(CGameScriptInterfaceBase* This, const CCharString* pDefName);
typedef void(__thiscall* tAddTattooToHero)(CGameScriptInterfaceBase* This, const CCharString* pTattooDefName);
typedef void(__thiscall* tGiveHeroAbility)(CGameScriptInterfaceBase* This, EHeroAbility eAbility, bool bGive);
typedef bool(__thiscall* tIsPlayerZTargetingThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tIsPlayerCreatureBlocking)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsPlayerCreatureReadyToFireProjectileWeapon)(CGameScriptInterfaceBase* This, float* pOutChargeAmount);
typedef int(__thiscall* tGetPlayerCreatureCombatMultiplier)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetPlayerCreatureCombatMultiplierRunningNumHits)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tResetPlayerCreatureCombatMultiplier)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsPlayerCreatureFlourishEnabled)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetPlayerCreatureOnlyTarget)(CGameScriptInterfaceBase* This, const CScriptThing* pTarget);
typedef void(__thiscall* tResetPlayerCreatureOnlyTarget)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tRespawnHero)(CGameScriptInterfaceBase* This, bool bUnknown);
typedef float(__thiscall* tGetHeroMorality)(CGameScriptInterfaceBase* This);
typedef EMorality(__thiscall* tGetHeroMoralityCategory)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tChangeHeroMoralityDueToTheft)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tChangeHeroMoralityDueToPicklock)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tGiveHeroRenownPoints)(CGameScriptInterfaceBase* This, int amount);
typedef int(__thiscall* tGetHeroRenownLevel)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsHeroRenownLevelFull)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tIncreaseHeroRenownLevel)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetHeroStrengthLevel)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetHeroSkillLevel)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetHeroWillLevel)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetHeroStatLevel)(CGameScriptInterfaceBase* This, EHeroTrainableStatType eStat);
typedef int(__thiscall* tGetHeroStatMax)(CGameScriptInterfaceBase* This, EHeroTrainableStatType eStat);
typedef void(__thiscall* tSetHeroAge)(CGameScriptInterfaceBase* This, float age);
typedef float(__thiscall* tGetHeroAge)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetHeroAsTeenager)(CGameScriptInterfaceBase* This, bool bIsTeen);
typedef void(__thiscall* tSetHeroAsApprentice)(CGameScriptInterfaceBase* This, bool bIsApprentice);
typedef float(__thiscall* tGetDistanceHeroCanBeHeardFrom)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetHeroRoughExperienceLevel)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetHeroExperienceAvailableToSpend)(CGameScriptInterfaceBase* This);
typedef float(__thiscall* tGetHeroFatness)(CGameScriptInterfaceBase* This);
typedef float(__thiscall* tGetHeroScariness)(CGameScriptInterfaceBase* This);
typedef float(__thiscall* tGetHeroAttractiveness)(CGameScriptInterfaceBase* This);
typedef float(__thiscall* tGetHeroWillEnergyLevel)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetHeroWillEnergyLevel)(CGameScriptInterfaceBase* This, float level);
typedef void(__thiscall* tSetHeroWillEnergyAsAbleToRefill)(CGameScriptInterfaceBase* This, bool bCanRefill);
typedef int(__thiscall* tGetNumberOfItemsOfTypeInInventory)(CGameScriptInterfaceBase* This, const CCharString* pDefName);
typedef bool(__thiscall* tIsHeroHandLampLit)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetHeroHandLampAsLit)(CGameScriptInterfaceBase* This, bool bIsLit);
typedef bool(__thiscall* tIsWearingClothingItem)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pClothingDefName);
typedef bool(__thiscall* tIsHeroNaked)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tEntityResetAsPureAINarrator)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef int(__thiscall* tAddNewConversation)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool b1, bool b2);
typedef void(__thiscall* tAddPersonToConversation)(CGameScriptInterfaceBase* This, int conversationID, const CScriptThing* pPerson);
typedef void(__thiscall* tAddLineToConversation)(CGameScriptInterfaceBase* This, int conversationID, const CCharString* pLine, bool bUnknown, const CScriptThing* pSpeaker, const CScriptThing* pListener);
typedef void(__thiscall* tRemoveConversation)(CGameScriptInterfaceBase* This, int conversationID, bool bUnknown);
typedef bool(__thiscall* tIsConversationActive)(CGameScriptInterfaceBase* This, int conversationID);
typedef void(__thiscall* tPlayAVIMovie)(CGameScriptInterfaceBase* This, const CCharString* pMovieName);
typedef void(__thiscall* tEntityAttachToScript)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pQuestName);
typedef void(__thiscall* tEntitySetCombatAbility)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, float ability);
typedef void(__thiscall* tEntitySetRangedTarget)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CScriptThing* pTarget);
typedef void(__thiscall* tEntityClearRangedTarget)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntitySetTargetingType)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, ETargetingType eType);
typedef void(__thiscall* tEntitySetTargetingValidTargetWithoutLOS)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsValid);
typedef void(__thiscall* tEntityTeleportToPosition)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const C3DVector* pPos, float f, bool b1, bool b2);
typedef void(__thiscall* tEntitySetFacingAngle)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, float angle, bool bUnknown);
typedef void(__thiscall* tEntitySetCutsceneBehaviour)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, ECutsceneBehaviour eBehaviour);
typedef ESex(__thiscall* tEntityGetSex)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntitySetAsAbleToWalkThroughSolidObjects)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bCanWalkThrough);
typedef void(__thiscall* tEntitySetAsRespondToHit)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bDoesRespond);
typedef void(__thiscall* tEntitySetAsDamageable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsDamageable);
typedef void(__thiscall* tEntitySetAsLocked)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsLocked);
typedef void(__thiscall* tEntityDecapitate)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntityGiveGold)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, int amount);
typedef void(__thiscall* tEntitySetAllowBossPhaseChanges)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bAllow);
typedef int(__thiscall* tEntityGetBossPhase)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntitySetBossPhase)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, int phase);
typedef void(__thiscall* tEntityResetCreatureMode)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tEntitySetAsReceivingEvents)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bReceivesEvents);
typedef void(__thiscall* tEntitySetAsToAddToComboMultiplierWhenHit)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bAddsToCombo);
typedef void(__thiscall* tEntitySetAsToAddToStatChangesWhenHit)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bAddsToStats);
typedef void(__thiscall* tEntityLeaveCombatStance)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntitySetAsUseMovementInActions)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bUseMovement);
typedef void(__thiscall* tEntitySetAsDisplayingEmoteIcon)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bDisplaysIcon);
typedef void(__thiscall* tEntitySetAsCollidableToThings)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsCollidable);
typedef void(__thiscall* tEntityEnableGravity)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsEnabled);
typedef void(__thiscall* tEntitySetLightAsOn)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsOn);
typedef void(__thiscall* tEntityFadeOut)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, float duration);
typedef void(__thiscall* tEntityFadeIn)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, float duration);
typedef void(__thiscall* tEntityBeginLoadingAnimation)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pAnimName);
typedef void(__thiscall* tEntityBeginLoadingBasicAnimations)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tEntityCastForcePush)(CGameScriptInterfaceBase* This, const CScriptThing* pCaster, bool bUnknown);
typedef void(__thiscall* tEntityCastLightningAtTarget)(CGameScriptInterfaceBase* This, const CScriptThing* pCaster, const CScriptThing* pTarget);
typedef void(__thiscall* tBeginLoadingMesh)(CGameScriptInterfaceBase* This, const CCharString* pMeshName);
typedef bool(__thiscall* tEntityWillTeleportToArea)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, C3DVector pos, float f1, float f2);
typedef void(__thiscall* tEntityStartScreamerSuperAttackThing)(CGameScriptInterfaceBase* This, const CScriptThing* pScreamer, const CScriptThing* pTarget);
typedef void(__thiscall* tEntityEndScreamerSuperAttackThing)(CGameScriptInterfaceBase* This, const CScriptThing* pScreamer);
typedef void(__thiscall* tSetHeroGuideToShowQuestCardsWhenSpokenTo)(CGameScriptInterfaceBase* This, bool bShow);
typedef void(__thiscall* tSetLightColour)(CGameScriptInterfaceBase* This, const CScriptThing* pLight, const CRGBColour* pColour);
typedef void(__thiscall* tCreatureGeneratorSetFamily)(CGameScriptInterfaceBase* This, const CScriptThing* pGenerator, const CCharString* pFamilyName);
typedef void(__thiscall* tCreatureGeneratorTrigger)(CGameScriptInterfaceBase* This, const CScriptThing* pGenerator);
typedef void(__thiscall* tCreatureGeneratorSetAlwaysCreateCreaturesOnTrigger)(CGameScriptInterfaceBase* This, const CScriptThing* pGenerator, bool bAlwaysCreate);
typedef bool(__thiscall* tCreatureGeneratorIsDepleted)(CGameScriptInterfaceBase* This, const CScriptThing* pGenerator);
typedef bool(__thiscall* tCreatureGeneratorIsDestroyed)(CGameScriptInterfaceBase* This, const CScriptThing* pGenerator);
typedef void(__thiscall* tCreatureGeneratorSetGeneratedCreatureScriptName)(CGameScriptInterfaceBase* This, const CScriptThing* pGenerator, const CCharString* pScriptName);
typedef void(__thiscall* tCreatureGeneratorSetNumTriggers)(CGameScriptInterfaceBase* This, const CScriptThing* pGenerator, int numTriggers);
typedef int(__thiscall* tCreatureGeneratorGetNumGeneratedCreatures)(CGameScriptInterfaceBase* This, const CScriptThing* pGenerator);
typedef bool(__thiscall* tCreatureGeneratorAreAllCreaturesAlive)(CGameScriptInterfaceBase* This, const CScriptThing* pGenerator);
typedef void(__thiscall* tCreatureGeneratorAddTriggerer)(CGameScriptInterfaceBase* This, const CScriptThing* pGenerator, const CScriptThing* pTriggerer);
typedef void(__thiscall* tCreatureGeneratorRemoveTriggerer)(CGameScriptInterfaceBase* This, const CScriptThing* pGenerator, const CScriptThing* pTriggerer);
typedef void(__thiscall* tSetCreatureGeneratorEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pGenerator, bool bIsEnabled);
typedef void(__thiscall* tPauseAllEntities)(CGameScriptInterfaceBase* This, bool bIsPaused);
typedef void(__thiscall* tSetAllowScreenFadingOnNextRegionChange)(CGameScriptInterfaceBase* This, bool bIsAllowed);
typedef void(__thiscall* tSetAllowScreenFadingIfAlreadyFaded)(CGameScriptInterfaceBase* This, bool bIsAllowed);
typedef void(__thiscall* tSetToKeepHeroAbilitiesDuringCutscenes)(CGameScriptInterfaceBase* This, bool bDoKeep);
typedef void(__thiscall* tSetToDisplayTutorialsDuringCutscenes)(CGameScriptInterfaceBase* This, bool bDoDisplay);
typedef void(__thiscall* tSetCutsceneMode)(CGameScriptInterfaceBase* This, bool bIsInCutscene, bool bUnknown);
typedef bool(__thiscall* tIsInCutscene)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetCutsceneSkippable)(CGameScriptInterfaceBase* This, bool bIsSkippable);
typedef void(__thiscall* tSetCutsceneSkippableWhilePaused)(CGameScriptInterfaceBase* This, bool bIsSkippable);
typedef void(__thiscall* tSetCutsceneActionMode)(CGameScriptInterfaceBase* This, bool bIsActionMode, const CCharString* pActionName);
typedef void(__thiscall* tPreloadNewScene)(CGameScriptInterfaceBase* This, float fUnknown);
typedef void(__thiscall* tStartProgressDisplay)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tStopProgressDisplay)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetScreenMessagesEnabled)(CGameScriptInterfaceBase* This, bool bIsEnabled);
typedef bool(__thiscall* tIsHeroControlledByPlayer)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsInMovieSequence)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tCancelAbilitiesForCutscene)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tResumeAbilitiesForCutscene)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tCancelUsingAbility)(CGameScriptInterfaceBase* This, EHeroAbility eAbility);
typedef void(__thiscall* tSetAbilityAvailability)(CGameScriptInterfaceBase* This, EHeroAbility eAbility, bool bIsAvailable);
typedef void(__thiscall* tSetEnvironmentalEffectsAlwaysUpdate)(CGameScriptInterfaceBase* This, bool bAlwaysUpdate);
typedef void(__thiscall* tSetDeadCreaturesAndExperienceOrbsAndDropBagsAsHidden)(CGameScriptInterfaceBase* This, bool bIsHidden);
typedef void(__thiscall* tRemoveDeadCreature)(CGameScriptInterfaceBase* This, const CCharString* pCreatureName);
typedef void(__thiscall* tCameraSetCameraPreloadFlag)(CGameScriptInterfaceBase* This, bool bPreload);
typedef void(__thiscall* tCameraCircleAroundThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const C3DVector* pOffset, float duration);
typedef void(__thiscall* tCameraCircleAroundPos)(CGameScriptInterfaceBase* This, const C3DVector* pPos, const C3DVector* pOffset, float duration);
typedef void(__thiscall* tCameraMoveToPosAndLookAtPos)(CGameScriptInterfaceBase* This, const C3DVector* pCamPos, const C3DVector* pTargetPos, float duration);
typedef void(__thiscall* tCameraMoveToPosAndLookAtThing)(CGameScriptInterfaceBase* This, const C3DVector* pCamPos, const CScriptThing* pTargetThing, float duration);
typedef void(__thiscall* tCameraMoveBetweenLookingAt1)(CGameScriptInterfaceBase* This, const C3DVector* pStartPos, const C3DVector* pEndPos, const CScriptThing* pTargetThing, float f1, float f2);
typedef void(__thiscall* tCameraMoveBetweenLookingAt2)(CGameScriptInterfaceBase* This, const C3DVector* pStartPos, const C3DVector* pEndPos, const C3DVector* pTargetPos, float f1, float f2);
typedef void(__thiscall* tCameraMoveBetweenLookFromAndLookTo)(CGameScriptInterfaceBase* This, const C3DVector* pStartFrom, const C3DVector* pStartTo, const C3DVector* pEndFrom, const C3DVector* pEndTo, float duration);
typedef void(__thiscall* tCameraUseCameraPoint1)(CGameScriptInterfaceBase* This, const CScriptThing* pCamPoint, const C3DVector* pOffset, const CRightHandedSet* pRotation, float duration, int i1, int i2);
typedef void(__thiscall* tCameraUseCameraPoint2)(CGameScriptInterfaceBase* This, const CCharString* pCamPointName, const C3DVector* pOffset, const CRightHandedSet* pRotation, float duration, int i1, int i2);
typedef void(__thiscall* tCameraUseCameraPoint3)(CGameScriptInterfaceBase* This, const CScriptThing* pCamPoint, const CScriptThing* pTarget, float duration, int i1, int i2);
typedef void(__thiscall* tCameraUseCameraPoint4)(CGameScriptInterfaceBase* This, const CCharString* pCamPointName, const CScriptThing* pTarget, float duration, int i1, int i2);
typedef void(__thiscall* tCameraDoConversation)(CGameScriptInterfaceBase* This, const CScriptThing* pSpeaker, const CScriptThing* pListener, ECameraOp eOp, bool bUnknown);
typedef void(__thiscall* tCameraDefault)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tCameraResetToViewBehindHero)(CGameScriptInterfaceBase* This, float duration);
typedef bool(__thiscall* tIsCameraInScriptedMode)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tCameraUseScreenEffect)(CGameScriptInterfaceBase* This, float f1, float f2, float f3);
typedef void(__thiscall* tCameraCancelScreenEffect)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsCameraPosOnScreen)(CGameScriptInterfaceBase* This, const C3DVector* pPos);
typedef float(__thiscall* tGetGameAngleXY)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tCameraEarthquakeIntensityAtPos)(CGameScriptInterfaceBase* This, const C3DVector* pPos, float intensity, float duration);
typedef void(__thiscall* tCameraShake)(CGameScriptInterfaceBase* This, float intensity, float duration);
typedef void(__thiscall* tOpenDoor)(CGameScriptInterfaceBase* This, const CScriptThing* pDoor);
typedef void(__thiscall* tCloseDoor)(CGameScriptInterfaceBase* This, const CScriptThing* pDoor);
typedef void(__thiscall* tOpenHouseDoors)(CGameScriptInterfaceBase* This, const CScriptThing* pHouse);
typedef void(__thiscall* tCloseHouseDoors)(CGameScriptInterfaceBase* This, const CScriptThing* pHouse);
typedef void(__thiscall* tJamDoor)(CGameScriptInterfaceBase* This, const CScriptThing* pDoor);
typedef void(__thiscall* tSetDoorTriggerType)(CGameScriptInterfaceBase* This, const CScriptThing* pDoor, EDoorTriggerType eType);
typedef void(__thiscall* tOverrideAutomaticHouseLocking)(CGameScriptInterfaceBase* This, const CScriptThing* pHouse, bool bOverride);
typedef void(__thiscall* tSetHouseOwnedByPlayer)(CGameScriptInterfaceBase* This, const CScriptThing* pHouse, bool bIsOwned, bool bUnknown);
typedef void(__thiscall* tSetBuyableHouseAsScripted)(CGameScriptInterfaceBase* This, const CScriptThing* pHouse, bool bIsScripted);
typedef bool(__thiscall* tIsChestOpen)(CGameScriptInterfaceBase* This, const CScriptThing* pChest);
typedef bool(__thiscall* tOpenChest)(CGameScriptInterfaceBase* This, const CScriptThing* pChest, bool bUnknown);
typedef void(__thiscall* tCloseChest)(CGameScriptInterfaceBase* This, const CScriptThing* pChest);
typedef int(__thiscall* tGetNumberOfKeysNeededToUnlockChest)(CGameScriptInterfaceBase* This, const CScriptThing* pChest, CCharString* pOutKeyName);
typedef void(__thiscall* tDisplayLockedChestMessage)(CGameScriptInterfaceBase* This, const CScriptThing* pChest);
typedef void(__thiscall* tSetTrophyAsMountable)(CGameScriptInterfaceBase* This, const CScriptThing* pTrophy, bool bIsMountable);
typedef void(__thiscall* tSetVillageLimbo)(CGameScriptInterfaceBase* This, const CScriptThing* pVillage, bool bIsInLimbo);
typedef void(__thiscall* tSetCreatureNotReload)(CGameScriptInterfaceBase* This, const CScriptThing* pCreature);
typedef bool(__thiscall* tIsSleepingTime)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEnableGuards)(CGameScriptInterfaceBase* This, const CScriptThing* pVillage, bool bIsEnabled);
typedef void(__thiscall* tEnableVillagerDefTypes)(CGameScriptInterfaceBase* This, const CScriptThing* pVillage, bool bIsEnabled, const CCharString* pDefName);
typedef CScriptThing* (__thiscall* tTryToRespawnDefNamed)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CScriptThing* pThing, const CCharString* pDefName, const C3DVector* pPos);
typedef void(__thiscall* tClearHeroEnemyOfGuards)(CGameScriptInterfaceBase* This, const CScriptThing* pVillage);
typedef void(__thiscall* tSetThingAsUsable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsUsable);
typedef void(__thiscall* tSetThingHomeBuilding)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CScriptThing* pHouse);
typedef void(__thiscall* tSetVillageAttitude)(CGameScriptInterfaceBase* This, const CScriptThing* pVillage, EScriptVillageAttitude eAttitude);
typedef void(__thiscall* tAddCrimeCommitted)(CGameScriptInterfaceBase* This, const CScriptThing* pVillage, ECrime eCrime, bool bUnknown, const CScriptThing* pCriminal, const CScriptThing* pVictim, EOpinionPostDeedType eDeedType);
typedef void(__thiscall* tGiveThingBestEnemyTarget)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CScriptThing* pTarget);
typedef void(__thiscall* tClearThingBestEnemyTarget)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntitySetInLimbo)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsInLimbo, bool bUnknown);
typedef bool(__thiscall* tIsEntityInLimbo)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tEntityGetShotStrikePos)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, C3DVector* pOutPos);
typedef void(__thiscall* tEntitySetNegateAllHits)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bNegate);
typedef void(__thiscall* tEntitySetEvadeAllHits)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bEvade);
typedef void(__thiscall* tEntitySetAbleToBeEngagedInCombat)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsAble);
typedef void(__thiscall* tEntitySetAlwaysBlockAttacksFromThing)(CGameScriptInterfaceBase* This, const CScriptThing* pBlocker, const CScriptThing* pAttacker, bool bBlock);
typedef void(__thiscall* tEntitySetAttackThingImmediately)(CGameScriptInterfaceBase* This, const CScriptThing* pAttacker, const CScriptThing* pTarget, bool b1, bool b2);
typedef void(__thiscall* tEntitySetCombatType)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pCombatType);
typedef void(__thiscall* tEntityResetCombatTypeToDefault)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntitySetMaxNumberOfAttackers)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, int maxAttackers);
typedef void(__thiscall* tEntityClearMaxNumberOfAttackers)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntitySetPerceptionVariables)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, float f1, float f2, float f3);
typedef void(__thiscall* tSetThingPersistent)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsPersistent);
typedef void(__thiscall* tEntitySetThingAsWantingMoney)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, int amount);
typedef void(__thiscall* tEntitySetAppearanceMorphSeed)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, int seed);
typedef void(__thiscall* tSetEntityAsRegionFollowing)(CGameScriptInterfaceBase* This, const CScriptThing* pFollower, const CScriptThing* pTarget, bool bFollow);
typedef void(__thiscall* tSetEntityAsFollowingHeroThroughTeleporters)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bFollow);
typedef void(__thiscall* tEntitySetAppearanceSeed)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, unsigned int seed);
typedef void(__thiscall* tEntityGetAppearanceSeed)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, unsigned int* pOutSeed);
typedef void(__thiscall* tEntitySetAsForSale)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bForSale);
typedef void(__thiscall* tEntitySetStockItemPrice)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, int price);
typedef int(__thiscall* tEntityGetStockItemPrice)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntityPlayObjectAnimation)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pAnimName, bool bUnknown);
typedef void(__thiscall* tEntitySetMaxRunningSpeed)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, float speed);
typedef void(__thiscall* tEntitySetMaxWalkingSpeed)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, float speed);
typedef void(__thiscall* tEntityResetMaxRunningSpeed)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntityResetMaxWalkingSpeed)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntityAttachToVillage)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CScriptThing* pVillage);
typedef void(__thiscall* tEntitySetAsSittingOnFloor)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsSitting);
typedef void(__thiscall* tEntitySetAsHavingBoundHands)(CGameScriptInterfaceBase* This, CScriptThing* pThing, bool bIsBound);
typedef void(__thiscall* tEntitySetAsRemoveAllMovementBlockingModes)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tEntitySetAsScared)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsScared);
typedef void(__thiscall* tEntitySetAsDrunk)(CGameScriptInterfaceBase* This, CScriptThing* pThing, bool bIsDrunk);
typedef void(__thiscall* tEntityForceToLookAtThing)(CGameScriptInterfaceBase* This, const CScriptThing* pLooker, const CScriptThing* pTarget);
typedef void(__thiscall* tEntityForceToLookAtCamera)(CGameScriptInterfaceBase* This, const CScriptThing* pLooker, bool bLook);
typedef void(__thiscall* tEntityForceToLookAtNothing)(CGameScriptInterfaceBase* This, const CScriptThing* pLooker);
typedef void(__thiscall* tEntityResetForceToLookAt)(CGameScriptInterfaceBase* This, const CScriptThing* pLooker);
typedef void(__thiscall* tEntitySetShotAccuracyPercentage)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, int accuracy);
typedef CScriptThing* (__thiscall* tEntityGetStandingOnThing)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CScriptThing* pThing);
typedef CScriptThing* (__thiscall* tEntityGetStandingInsideBuilding)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CScriptThing* pThing);
typedef void(__thiscall* tEntityDropGenericBox)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntitySheatheWeapons)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bUnknown);
typedef void(__thiscall* tEntityUnsheatheWeapons)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bUnknown);
typedef void(__thiscall* tEntityUnsheatheMeleeWeapon)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bUnknown);
typedef void(__thiscall* tEntityUnsheatheRangedWeapon)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bUnknown);
typedef void(__thiscall* tEntitySetAlpha)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, float alpha, bool bUnknown);
typedef void(__thiscall* tAddQuestRegion)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, const CCharString* pRegionName);
typedef void(__thiscall* tActivateQuest)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef void(__thiscall* tAddQuestCard)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, const CCharString* pQuestDescription, bool b1, bool b2);
typedef void(__thiscall* tKickOffQuestStartScreen)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, bool isStory, bool isGold);
typedef CCharString* (__thiscall* tGetActiveQuestName)(CGameScriptInterfaceBase* This, CCharString* result);
typedef void(__thiscall* tSetQuestCardGoldReward)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, int amount);
typedef void(__thiscall* tSetQuestCardRenownReward)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, int amount);
typedef void(__thiscall* tGiveHeroQuestCardDirectly)(CGameScriptInterfaceBase* This, const CCharString* pTextDBEntry, const CCharString* pQuestName, bool bFlag);
typedef void(__thiscall* tSetQuestCardObjective)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, const CCharString* pObjectiveText, const CCharString* pRegion1, const CCharString* pRegion2);
typedef void(__thiscall* tSetCreatureGeneratorsEnabledDuringScript)(CGameScriptInterfaceBase* This, const CCharString* pRegionName, bool bIsEnabled);
typedef void(__thiscall* tSetCreatureGeneratorsCreatureGroupAsEnabled)(CGameScriptInterfaceBase* This, ECreatureGroup eGroup, bool bIsEnabled);
typedef bool(__thiscall* tIsCreatureGenerationEnabledForRegion)(CGameScriptInterfaceBase* This, const CCharString* pRegionName);
typedef bool(__thiscall* tIsCreatureFlying)(CGameScriptInterfaceBase* This, const CScriptThing* pCreature);
typedef void(__thiscall* tSetTeleporterAsActive)(CGameScriptInterfaceBase* This, const CScriptThing* pTeleporter, bool bIsActive);
typedef bool(__thiscall* tIsTeleporterActive)(CGameScriptInterfaceBase* This, const CScriptThing* pTeleporter);
typedef void(__thiscall* tSetTeleportingAsActive)(CGameScriptInterfaceBase* This, bool bIsActive);
typedef bool(__thiscall* tIsTeleportingActive)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetRegionExitAsActive)(CGameScriptInterfaceBase* This, const CScriptThing* pExit, bool bIsActive);
typedef void(__thiscall* tSetRegionEntranceAsActive)(CGameScriptInterfaceBase* This, const CScriptThing* pEntrance, bool bIsActive);
typedef void(__thiscall* tSetRegionTextDisplayAsActive)(CGameScriptInterfaceBase* This, bool bIsActive);
typedef void(__thiscall* tSetHeroSleepingAsEnabled)(CGameScriptInterfaceBase* This, bool bIsEnabled);
typedef bool(__thiscall* tIsHeroSleepingEnabled)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetExperienceSpendingAsEnabled)(CGameScriptInterfaceBase* This, bool bIsEnabled);
typedef void(__thiscall* tSetMoralityChangingAsEnabled)(CGameScriptInterfaceBase* This, bool bIsEnabled);
typedef void(__thiscall* tSetSummonerDeathExplosionAffectsHero)(CGameScriptInterfaceBase* This, bool bDoesAffect);
typedef CScriptThing* (__thiscall* tGetNearestEnabledDiggingSpot)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CScriptThing* pRelativeTo);
typedef bool(__thiscall* tIsDiggingSpotEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pSpot);
typedef bool(__thiscall* tIsDiggingSpotHidden)(CGameScriptInterfaceBase* This, const CScriptThing* pSpot);
typedef void(__thiscall* tSetDiggingSpotAsHidden)(CGameScriptInterfaceBase* This, const CScriptThing* pSpot, bool bIsHidden);
typedef bool(__thiscall* tCheckForCameraMessage)(CGameScriptInterfaceBase* This, const CCharString* pMessage);
typedef void(__thiscall* tWaitForCameraMessage)(CGameScriptInterfaceBase* This, const CCharString* pMessage);
typedef void(__thiscall* tSetThingAsConscious)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsConscious, const CCharString* pAnimName);
typedef void(__thiscall* tSetFireToThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tExtinguishFiresOnThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tIsThingOnFire)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tAddItemToContainer)(CGameScriptInterfaceBase* This, const CScriptThing* pContainer, const CCharString* pItemDefName);
typedef void(__thiscall* tRemoveItemFromContainer)(CGameScriptInterfaceBase* This, const CScriptThing* pContainer, const CCharString* pItemDefName);
typedef void(__thiscall* tEntitySetDeathContainerAsEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsEnabled);
typedef void(__thiscall* tGetItemDefNamesFromContainer)(CGameScriptInterfaceBase* This, const CScriptThing* pContainer, std::vector<CCharString>* pOutNames);
typedef void(__thiscall* tSetCreatureBrain)(CGameScriptInterfaceBase* This, const CScriptThing* pCreature, const CCharString* pBrainName);
typedef void(__thiscall* tPause)(CGameScriptInterfaceBase* This, float duration);
typedef void(__thiscall* tStartMovieSequence)(CGameScriptInterfaceBase* This, const CCharString* sequenceName, CScriptGameResourceObjectMovieBase* movieObject);
typedef void(__thiscall* tFixMovieSequenceCamera)(CGameScriptInterfaceBase* This, bool isFixed);
typedef void(__thiscall* tPauseAllNonScriptedEntities)(CGameScriptInterfaceBase* This, bool isPaused);
typedef void(__thiscall* tSetCreatureGeneratorsEnabled)(CGameScriptInterfaceBase* This, const CCharString* pRegionName, bool bEnabled);
typedef bool(__thiscall* tIsObjectInThingsPossession)(CGameScriptInterfaceBase* This, const CCharString* pObjectDefName, const CScriptThing* pThing);
typedef void(__thiscall* tEntitySetCombatEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsEnabled);
typedef void(__thiscall* tEntitySetSleepEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsEnabled);
typedef void(__thiscall* tDebugGetAllTextEntriesForTargetedThing)(CGameScriptInterfaceBase* This, std::set<unsigned long>* pOutEntries);
typedef void(__thiscall* tEntitySetThingAsEnemyOfThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing1, const CScriptThing* pThing2);
typedef void(__thiscall* tEntityUnsetThingAsEnemyOfThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing1, const CScriptThing* pThing2);
typedef void(__thiscall* tEntitySetThingAsAllyOfThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing1, const CScriptThing* pThing2);
typedef void(__thiscall* tEntityUnsetThingAsAllyOfThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing1, const CScriptThing* pThing2);
typedef void(__thiscall* tEntitySetInFaction)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pFactionName);
typedef void(__thiscall* tSetFactionAsAlliedToFaction)(CGameScriptInterfaceBase* This, const CCharString* pFaction1, const CCharString* pFaction2);
typedef void(__thiscall* tSetFactionAsNeutralToFaction)(CGameScriptInterfaceBase* This, const CCharString* pFaction1, const CCharString* pFaction2);
typedef void(__thiscall* tSetFactionAsEnemyToFaction)(CGameScriptInterfaceBase* This, const CCharString* pFaction1, const CCharString* pFaction2);
typedef bool(__thiscall* tAreEntitiesEnemies)(CGameScriptInterfaceBase* This, const CScriptThing* pThing1, const CScriptThing* pThing2);
typedef EOpinionAttitudeType(__thiscall* tGetNextInOpinionAttitudeGraph)(CGameScriptInterfaceBase* This, EOpinionAttitudeType eCurrent);
typedef void(__thiscall* tGetOpinionAttitudeAsString)(CGameScriptInterfaceBase* This, EOpinionAttitudeType eAttitude, CCharString* pOutString);
typedef EOpinionAttitudeType(__thiscall* tEntityGetOpinionAttitudeToPlayer)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntityGetOpinionAttitudeToPlayerAsString)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, CCharString* pOutString);
typedef float(__thiscall* tEntityGetOpinionOfPlayer)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, EOpinion eOpinion);
typedef void(__thiscall* tEntitySetOpinionReactionMaskByInt)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, int mask);
typedef void(__thiscall* tEntitySetOpinionDeedMaskByString)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pMaskName);
typedef void(__thiscall* tEntitySetOpinionDeedMaskByInt)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, int mask);
typedef void(__thiscall* tEntitySetOpinionDeedTypeEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, EOpinionDeedType eDeed, bool bIsEnabled);
typedef void(__thiscall* tEntitySetOpinionAttitudeEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, EOpinionAttitudeType eAttitude, bool bIsEnabled);
typedef void(__thiscall* tEntitySetOpinionReactionEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, EOpinionReactionType eReaction, bool bIsEnabled);
typedef void(__thiscall* tEntitySetPersonalityOverrideByInt)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, int personality);
typedef void(__thiscall* tEntitySetPersonalityOverrideByString)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pPersonalityName);
typedef void(__thiscall* tEntityClearPersonalityOverride)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntitySetAsOpinionSourceByInt)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, int sourceID);
typedef void(__thiscall* tEntitySetAsOpinionSourceByString)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pSourceName);
typedef void(__thiscall* tEntityUnsetAsOpinionSource)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bUnknown);
typedef void(__thiscall* tOpinionSourceSetAsExclusive)(CGameScriptInterfaceBase* This, const CScriptThing* pSource, bool bIsExclusive);
typedef void(__thiscall* tOpinionSourceSetAsAttentionGrabbing)(CGameScriptInterfaceBase* This, const CScriptThing* pSource, bool bIsGrabbing);
typedef void(__thiscall* tEntityPostOpinionDeedToAll)(CGameScriptInterfaceBase* This, const CScriptThing* pActor, EOpinionDeedType eDeed);
typedef void(__thiscall* tEntityPostOpinionDeedToRecipient)(CGameScriptInterfaceBase* This, const CScriptThing* pActor, EOpinionDeedType eDeed, const CScriptThing* pRecipient);
typedef void(__thiscall* tEntityPostOpinionDeedToRecipientVillage)(CGameScriptInterfaceBase* This, const CScriptThing* pActor, EOpinionDeedType eDeed, const CScriptThing* pVillage);
typedef int(__thiscall* tEntityPostOpinionDeedKeepSearchingForWitnesses)(CGameScriptInterfaceBase* This, const CScriptThing* pActor, EOpinionDeedType eDeed, const CScriptThing* pRecipient);
typedef void(__thiscall* tRemoveOpinionDeedStillSearchingForWitnesses)(CGameScriptInterfaceBase* This, const CScriptThing* pActor, int deedID);
typedef bool(__thiscall* tIsDeedWitnessed)(CGameScriptInterfaceBase* This, int deedID);
typedef bool(__thiscall* tCanThingBe_Seen_ByOtherThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing1, const CScriptThing* pThing2);
typedef bool(__thiscall* tCanThingBe_NearlySeen_ByOtherThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing1, const CScriptThing* pThing2);
typedef bool(__thiscall* tCanThingBe_Smelled_ByOtherThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing1, const CScriptThing* pThing2);
typedef bool(__thiscall* tCanThingBe_Heard_ByOtherThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing1, const CScriptThing* pThing2);
typedef bool(__thiscall* tIsThingAwareOfOtherThingInAnyWay)(CGameScriptInterfaceBase* This, const CScriptThing* pThing1, const CScriptThing* pThing2);
typedef void(__thiscall* tEntitySetAsAwareOfThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing1, const CScriptThing* pThing2);
typedef void(__thiscall* tEntitySetSoundRadius)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, float radius);
typedef void(__thiscall* tEntitySetSmellRadius)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, float radius);
typedef void(__thiscall* tEntitySetSightRadius)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, float radius);
typedef void(__thiscall* tEntitySetExtendedSightRadius)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, float radius);
typedef void(__thiscall* tEntitySetGiveUpChaseRadius)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, float radius);
typedef float(__thiscall* tEntityGetHearingRadius)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tManuallyTriggerTrap)(CGameScriptInterfaceBase* This, const CScriptThing* pTrap);
typedef bool(__thiscall* tManuallyResetTrap)(CGameScriptInterfaceBase* This, const CScriptThing* pTrap);
typedef void(__thiscall* tSetTimeOfDay)(CGameScriptInterfaceBase* This, float time);
typedef int(__thiscall* tGetTimeOfDay)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetTimeAsStopped)(CGameScriptInterfaceBase* This, bool bIsStopped, int* pOutUnknown);
typedef void(__thiscall* tFastForwardTimeTo)(CGameScriptInterfaceBase* This, float time, float duration);
typedef bool(__thiscall* tIsTimeOfDayBetween)(CGameScriptInterfaceBase* This, int startTime, int endTime);
typedef int(__thiscall* tGetDayOfWeek)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetDayCount)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetWorldFrame)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetConstantFPS)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tEntitySetStategroupEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pStateGroupName, bool bEnabled);
typedef void(__thiscall* tEntitySetAllStategroupsEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bEnabled);
typedef void(__thiscall* tEntitySetOpinionReactionsEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bEnabled);
typedef void(__thiscall* tEntitySetDeedReactionsEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bEnabled);
typedef void(__thiscall* tSetReadableObjectTextTag)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pTextTag);
typedef void(__thiscall* tTransitionToTheme)(CGameScriptInterfaceBase* This, const CCharString* pThemeName, float duration);
typedef void(__thiscall* tResetToDefaultTheme)(CGameScriptInterfaceBase* This, float duration);
typedef void(__thiscall* tTransitionToThemeAllInternals)(CGameScriptInterfaceBase* This, const CCharString* pThemeName, float duration);
typedef void(__thiscall* tResetToDefaultThemeAllInternals)(CGameScriptInterfaceBase* This, float duration);
typedef void(__thiscall* tTransitionToThemeExternals)(CGameScriptInterfaceBase* This, const CCharString* pThemeName, float duration);
typedef void(__thiscall* tResetToDefaultThemeExternals)(CGameScriptInterfaceBase* This, float duration);
typedef void(__thiscall* tSetEnvironmentThemeWeightAllChannels)(CGameScriptInterfaceBase* This, const CCharString* pThemeName, float weight);
typedef void(__thiscall* tSetEnvironmentThemeWeightAllInternals)(CGameScriptInterfaceBase* This, const CCharString* pThemeName, float weight);
typedef void(__thiscall* tSetEnvironmentThemeWeightExternals)(CGameScriptInterfaceBase* This, const CCharString* pThemeName, float weight);
typedef void(__thiscall* tSetSoundThemesAsEnabledForRegion)(CGameScriptInterfaceBase* This, const CCharString* pRegionName, bool bIsEnabled);
typedef void(__thiscall* tSetAllSoundsAsMuted)(CGameScriptInterfaceBase* This, bool bIsMuted);
typedef void* (__thiscall* tRadialBlurFadeTo1)(CGameScriptInterfaceBase* This, float f1, float f2, float f3, float f4, float f5, float f6, float f7);
typedef void* (__thiscall* tRadialBlurFadeTo2)(CGameScriptInterfaceBase* This, float f1, C3DVector v1, float f2, C3DVector v2, float f3, float f4, float f5);
typedef void(__thiscall* tRadialBlurFadeOut)(CGameScriptInterfaceBase* This, float duration, void* pBlur);
typedef bool(__thiscall* tIsRadialBlurFadeActive)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tCancelRadialBlurFade)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tRadialBlurSetCenterWorldPos)(CGameScriptInterfaceBase* This, void* pBlur, const C3DVector* pPos);
typedef void* (__thiscall* tDisplacementMonochromeEffectColourFadeTo)(CGameScriptInterfaceBase* This, float duration, const CRGBFloatColour* pColour);
typedef void(__thiscall* tDisplacementMonochromeEffectColourFadeOut)(CGameScriptInterfaceBase* This, float duration, void* pEffect);
typedef void* (__thiscall* tScreenFilterFadeTo)(CGameScriptInterfaceBase* This, float f1, float f2, float f3, float f4, float f5, const CRGBFloatColour* pColour, const std::vector<CScreenFilterSThingByPass>* pBypass);
typedef void(__thiscall* tScreenFilterFadeOut)(CGameScriptInterfaceBase* This, float duration, void* pFilter);
typedef void(__thiscall* tSetThingAndCarriedItemsNotAffectedByScreenFilter)(CGameScriptInterfaceBase* This, CScriptThing* pThing, void* pFilter);
typedef void(__thiscall* tUnSetThingAndCarriedItemsNotAffectedByScreenFilter)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef bool(__thiscall* tIsGiftRomantic)(CGameScriptInterfaceBase* This, const CCharString* pGiftName);
typedef bool(__thiscall* tIsGiftFriendly)(CGameScriptInterfaceBase* This, const CCharString* pGiftName);
typedef bool(__thiscall* tIsGiftOffensive)(CGameScriptInterfaceBase* This, const CCharString* pGiftName);
typedef bool(__thiscall* tIsThingABed)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tIsThingAChest)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tIsThingADoor)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tIsThingSmashable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tIsThingSearchable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tApplyScriptBrush)(CGameScriptInterfaceBase* This, const CCharString* pBrushName);
typedef void(__thiscall* tEnableDecals)(CGameScriptInterfaceBase* This, bool bIsEnabled);
typedef unsigned int(__thiscall* tPlayCriteriaSoundOnThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pSoundName);
typedef unsigned int(__thiscall* tPlaySoundOnThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pSoundName);
typedef unsigned int(__thiscall* tPlaySoundAtPos)(CGameScriptInterfaceBase* This, const C3DVector* pPos, const CCharString* pSoundName);
typedef unsigned int(__thiscall* tPlay2DSound)(CGameScriptInterfaceBase* This, const CCharString* pSoundName);
typedef bool(__thiscall* tIsSoundPlaying)(CGameScriptInterfaceBase* This, unsigned int soundID);
typedef void(__thiscall* tEnableSounds)(CGameScriptInterfaceBase* This, bool bIsEnabled);
typedef void(__thiscall* tStopSound)(CGameScriptInterfaceBase* This, unsigned int soundID);
typedef void(__thiscall* tOverrideMusic)(CGameScriptInterfaceBase* This, EMusicSetType eType, bool b1, bool b2);
typedef void(__thiscall* tStopOverrideMusic)(CGameScriptInterfaceBase* This, bool bUnknown);
typedef void(__thiscall* tCacheMusicSet)(CGameScriptInterfaceBase* This, EMusicSetType eType);
typedef void(__thiscall* tEnableDangerMusic)(CGameScriptInterfaceBase* This, bool bIsEnabled);
typedef bool(__thiscall* tIsDangerMusicEnabled)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tStartCountdownTimer)(CGameScriptInterfaceBase* This, float time);
typedef float(__thiscall* tGetCountdownTimer)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tAutoSaveCheckPoint)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tAutoSaveQuestStart)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tAutoSave)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetSavingAsEnabled)(CGameScriptInterfaceBase* This, bool bIsEnabled);
typedef bool(__thiscall* tIsSavingEnabled)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetSaveGameMarkerPos)(CGameScriptInterfaceBase* This, const C3DVector* pPos);
typedef void(__thiscall* tResetToFrontEnd)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetGuildSealRecallLocation)(CGameScriptInterfaceBase* This, const C3DVector* pPos, float angle);
typedef C3DVector* (__thiscall* tGetGuildSealRecallPos)(CGameScriptInterfaceBase* This, C3DVector* pResult);
typedef float(__thiscall* tGetGuildSealRecallAngleXY)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetReadableObjectText)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CWideString* pText);
typedef void(__thiscall* tEntitySetTargetable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bTargetable);
typedef void(__thiscall* tEntityTeleportToThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThingToMove, const CScriptThing* pTargetThing, bool bUnknown);
typedef float(__thiscall* tGetHealth)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntitySetAsDrawable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bDrawable);
typedef void(__thiscall* tGiveHeroObject)(CGameScriptInterfaceBase* This, const CCharString* pObjectDefName, int iAmount, bool bUnknown);
typedef CWideString* (__thiscall* tGetFormattedString)(CGameScriptInterfaceBase* This, CWideString* pResult, const CCharString* pTextKey, const std::vector<CWideString>* pArgs);
typedef CWideString* (__thiscall* tGetTextString)(CGameScriptInterfaceBase* This, CWideString* pResult, const CCharString* pTextKey);
typedef void(__thiscall* tAddRumourCategory)(CGameScriptInterfaceBase* This, const CCharString* pCategoryName);
typedef void(__thiscall* tAddNewRumourToCategory)(CGameScriptInterfaceBase* This, const CCharString* pCategoryName, const CCharString* pRumour);
typedef void(__thiscall* tRemoveRumourCategory)(CGameScriptInterfaceBase* This, const CCharString* pCategoryName);
typedef void(__thiscall* tSetCategoryActivity)(CGameScriptInterfaceBase* This, const CCharString* pCategoryName, bool bIsActive);
typedef void(__thiscall* tAddGossipVillage)(CGameScriptInterfaceBase* This, const CCharString* pCategoryName, const CCharString* pVillageName);
typedef void(__thiscall* tAddGossipFactionToCategory)(CGameScriptInterfaceBase* This, const CCharString* pCategoryName, const CCharString* pFactionName);
typedef void(__thiscall* tSetIsGossipForPlayer1)(CGameScriptInterfaceBase* This, CCharString categoryName, bool bIsForPlayer);
typedef void(__thiscall* tSetIsGossipForPlayer2)(CGameScriptInterfaceBase* This, const CCharString* pCategoryName, bool bIsForPlayer);
typedef void(__thiscall* tUpdateOnlineScore_Archery)(CGameScriptInterfaceBase* This, float score);
typedef void(__thiscall* tUpdateOnlineScore_ChickenKick)(CGameScriptInterfaceBase* This, float score);
typedef void(__thiscall* tUpdateOnlineScore_ChapelOrTemple)(CGameScriptInterfaceBase* This, float score);
typedef void(__thiscall* tUpdateOnlineScore_FishingCompo)(CGameScriptInterfaceBase* This, float score);
typedef void(__thiscall* tUpdateScore_FishingCompetition)(CGameScriptInterfaceBase* This, float score);
typedef float(__thiscall* tGetBestTimePairs)(CGameScriptInterfaceBase* This);
typedef float(__thiscall* tGetBestTimeSorting)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetBestScoreBlackjack)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetBestScoreCoinGolfOakVale)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetBestScoreCoinGolfSnowSpire)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetBestScoreShoveHaPenny)(CGameScriptInterfaceBase* This);
typedef float(__thiscall* tGetBestTimeGuessTheAddition)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsHeroInTavernGame)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetNumHousesOwned)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tStartSneaking)(CGameScriptInterfaceBase* This);
typedef int(__thiscall* tGetStealDuration)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tSetUseableByHero)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsUseable);
typedef void(__thiscall* tSetOwnedByHero)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsOwned);
typedef void(__thiscall* tSetTavernTableAvailableForUse)(CGameScriptInterfaceBase* This, const CScriptThing* pTable, bool bIsAvailable);
typedef void(__thiscall* tSetIsThingTurncoatable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsTurncoatable);
typedef void(__thiscall* tSetIsThingForcePushable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsPushable);
typedef void(__thiscall* tSetIsThingLightningable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsLightningable);
typedef void(__thiscall* tSetIsThingEpicSpellable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bIsSpellable);
typedef bool(__thiscall* tIsThingTurncoated)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tAddCreatureScriptedMode)(CGameScriptInterfaceBase* This, const CScriptThing* pCreature, const CCharString* pMode);
typedef void(__thiscall* tRemoveCreatureScriptedMode)(CGameScriptInterfaceBase* This, const CScriptThing* pCreature);
typedef void(__thiscall* tForceShipsVisible)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tGetSleepingPositionAndOrientationFromBed)(CGameScriptInterfaceBase* This, const CScriptThing* pBed, const CScriptThing* pSleeper, C3DVector* pOutPos, C3DVector* pOutOrient);
typedef void(__thiscall* tSetBedAvailability)(CGameScriptInterfaceBase* This, const CScriptThing* pBed, bool bIsAvailable);
typedef void(__thiscall* tRepopulateVillage)(CGameScriptInterfaceBase* This, const CScriptThing* pVillage);
typedef void(__thiscall* tSmashAllWindowsWithinRadiusOfPoint)(CGameScriptInterfaceBase* This, const C3DVector* pPoint, float radius);
typedef CScriptThing* (__thiscall* tSetResidency)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CScriptThing* pThing, bool bIsResident);
typedef void(__thiscall* tSetThankingPhrase)(CGameScriptInterfaceBase* This, CScriptThing* pThing, unsigned int phraseID);
typedef unsigned int(__thiscall* tGetThankingPhrase)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetThankingPhrase)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetIgnoringPhrase)(CGameScriptInterfaceBase* This, CScriptThing* pThing, unsigned int phraseID);
typedef unsigned int(__thiscall* tGetIgnoringPhrase)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetIgnoringPhrase)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetWanderCentrePoint)(CGameScriptInterfaceBase* This, CScriptThing* pThing, C3DVector center);
typedef C3DVector* (__thiscall* tGetWanderCentrePoint)(CGameScriptInterfaceBase* This, C3DVector* pResult, CScriptThing* pThing);
typedef void(__thiscall* tResetWanderCentrePoint)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetWanderMinDistance)(CGameScriptInterfaceBase* This, CScriptThing* pThing, float distance);
typedef float(__thiscall* tGetWanderMinDistance)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetWanderMinDistance)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetWanderMaxDistance)(CGameScriptInterfaceBase* This, CScriptThing* pThing, float distance);
typedef float(__thiscall* tGetWanderMaxDistance)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetWanderMaxDistance)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetGossipCounter)(CGameScriptInterfaceBase* This, CScriptThing* pThing, int count);
typedef int(__thiscall* tGetGossipCounter)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetGossipCounter)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetMaxGossipPhrase)(CGameScriptInterfaceBase* This, CScriptThing* pThing, int max);
typedef int(__thiscall* tGetMaxGossipPhrase)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetMaxGossipPhrase)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tDeactivateQuest)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, unsigned int unknown);
typedef void(__thiscall* tSetWarningPhrase)(CGameScriptInterfaceBase* This, CScriptThing* pThing, unsigned int phraseID);
typedef unsigned int(__thiscall* tGetWarningPhrase)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetWarningPhrase)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetBeerRequestPhrase)(CGameScriptInterfaceBase* This, CScriptThing* pThing, unsigned int phraseID);
typedef unsigned int(__thiscall* tGetBeerRequestPhrase)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetBeerRequestPhrase)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetScriptingStateGroup)(CGameScriptInterfaceBase* This, CScriptThing* pThing, EScriptingStateGroups eGroup);
typedef EScriptingStateGroups(__thiscall* tGetScriptingStateGroup)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetScriptingStateGroup)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetMaxHeroReactionDistance)(CGameScriptInterfaceBase* This, CScriptThing* pThing, float distance);
typedef float(__thiscall* tGetMaxHeroReactionDistance)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetMaxHeroReactionDistance)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetActionFrequency)(CGameScriptInterfaceBase* This, CScriptThing* pThing, int frequency);
typedef int(__thiscall* tGetActionFrequency)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetActionFrequency)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetActionFrequencyVariation)(CGameScriptInterfaceBase* This, CScriptThing* pThing, float variation);
typedef float(__thiscall* tGetActionFrequencyVariation)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetActionFrequencyVariation)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetAction)(CGameScriptInterfaceBase* This, CScriptThing* pThing, CCharString action);
typedef CCharString* (__thiscall* tGetAction)(CGameScriptInterfaceBase* This, CCharString* pResult, CScriptThing* pThing);
typedef void(__thiscall* tResetAction)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetFaceHeroForAction)(CGameScriptInterfaceBase* This, CScriptThing* pThing, bool bFaceHero);
typedef bool(__thiscall* tGetFaceHeroForAction)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetFaceHeroForAction)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetTargetName)(CGameScriptInterfaceBase* This, CScriptThing* pThing, CCharString targetName);
typedef CCharString* (__thiscall* tGetTargetName)(CGameScriptInterfaceBase* This, CCharString* pResult, CScriptThing* pThing);
typedef void(__thiscall* tResetTargetName)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetFollowDistance)(CGameScriptInterfaceBase* This, CScriptThing* pThing, float distance);
typedef float(__thiscall* tGetFollowDistance)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetFollowDistance)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetAttackHeroOnSight)(CGameScriptInterfaceBase* This, CScriptThing* pThing, bool bAttack);
typedef bool(__thiscall* tGetAttackHeroOnSight)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetAttackHeroOnSight)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetTimeToSpendHarassingHero)(CGameScriptInterfaceBase* This, CScriptThing* pThing, int time);
typedef int(__thiscall* tGetTimeToSpendHarassingHero)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetTimeToSpendHarassingHero)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetCombatNearbyEnemyFleeingBreakOffRange)(CGameScriptInterfaceBase* This, CScriptThing* pThing, float range);
typedef float(__thiscall* tGetCombatNearbyEnemyFleeingBreakOffRange)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetCombatNearbyEnemyFleeingBreakOffRange)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetCombatNearbyBreakOffRange)(CGameScriptInterfaceBase* This, CScriptThing* pThing, float range);
typedef float(__thiscall* tGetCombatNearbyBreakOffRange)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetCombatNearbyBreakOffRange)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetStealStealableItems)(CGameScriptInterfaceBase* This, CScriptThing* pThing, bool bSteal);
typedef bool(__thiscall* tGetStealStealableItems)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetStealStealableItems)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetRecoverStealableItems)(CGameScriptInterfaceBase* This, CScriptThing* pThing, bool bRecover);
typedef bool(__thiscall* tGetRecoverStealableItems)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetRecoverStealableItems)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetTakeStealableItemToRandomDestination)(CGameScriptInterfaceBase* This, CScriptThing* pThing, bool bRandom);
typedef bool(__thiscall* tGetTakeStealableItemToRandomDestination)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetTakeStealableItemToRandomDestination)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetKillSelfAndStealableItemAfterReachingDestination)(CGameScriptInterfaceBase* This, CScriptThing* pThing, bool bKill);
typedef bool(__thiscall* tGetKillSelfAndStealableItemAfterReachingDestination)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetKillSelfAndStealableItemAfterReachingDestination)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetAllowedToFollow)(CGameScriptInterfaceBase* This, CScriptThing* pThing, bool bAllowed);
typedef bool(__thiscall* tGetAllowedToFollow)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetAllowedToFollow)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetTableName)(CGameScriptInterfaceBase* This, CScriptThing* pThing, CCharString tableName);
typedef CCharString* (__thiscall* tGetTableName)(CGameScriptInterfaceBase* This, CCharString* pResult, CScriptThing* pThing);
typedef void(__thiscall* tResetTableName)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetSeatName)(CGameScriptInterfaceBase* This, CScriptThing* pThing, CCharString seatName);
typedef CCharString* (__thiscall* tGetSeatName)(CGameScriptInterfaceBase* This, CCharString* pResult, CScriptThing* pThing);
typedef void(__thiscall* tResetSeatName)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetDisableHeadLooking)(CGameScriptInterfaceBase* This, CScriptThing* pThing, bool bDisabled);
typedef bool(__thiscall* tGetDisableHeadLooking)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetDisableHeadLooking)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetIsPushableByHero)(CGameScriptInterfaceBase* This, CScriptThing* pThing, bool bIsPushable);
typedef bool(__thiscall* tGetIsPushableByHero)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetIsPushableByHero)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetLookForFiniteTime)(CGameScriptInterfaceBase* This, CScriptThing* pThing, bool bFinite);
typedef bool(__thiscall* tGetLookForFiniteTime)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetLookForFiniteTime)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetAvoidRegionExits)(CGameScriptInterfaceBase* This, CScriptThing* pThing, bool bAvoid);
typedef bool(__thiscall* tGetAvoidRegionExits)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetAvoidRegionExits)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tEntitySetAsKillable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bKillable, bool bUnknown);
typedef void(__thiscall* tEntitySetOpinionReactionMask)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pMaskName);
typedef void(__thiscall* tSetThingHasInformation)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool wabder, bool wave, bool continue_ai);
typedef void(__thiscall* tEntitySetFacingAngleTowardsThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CScriptThing* pTarget, bool bUnknown);
typedef void(__thiscall* tGiveHeroYesNoQuestion)(CGameScriptInterfaceBase* This, const CCharString* pQuestionText, const CCharString* pYesText, const CCharString* pNoText, const CCharString* pUnknown, bool bUnknown);
typedef int(__thiscall* tMsgIsQuestionAnsweredYesOrNo)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tTakeObjectFromHero)(CGameScriptInterfaceBase* This, const CCharString* pObjectDefName);
typedef void(__thiscall* tGiveHeroGold)(CGameScriptInterfaceBase* This, int amount);
typedef void(__thiscall* tGiveHeroMorality)(CGameScriptInterfaceBase* This, float amount);
typedef void(__thiscall* tGiveHeroExperience)(CGameScriptInterfaceBase* This, int amount);
typedef void(__thiscall* tClearThingHasInformation)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tFadeScreenOut)(CGameScriptInterfaceBase* This, float fFadeTime, float fHoldTime, CRGBColour color);
typedef void(__thiscall* tFadeScreenIn)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetTargetingDistanceOffset)(CGameScriptInterfaceBase* This, CScriptThing* pThing, float offset);
typedef float(__thiscall* tGetTargetingDistanceOffset)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tResetTargetingDistanceOffset)(CGameScriptInterfaceBase* This, CScriptThing* pThing);
typedef void(__thiscall* tSetPlayerUsingMeleeDummies)(CGameScriptInterfaceBase* This, bool bIsUsing);
typedef bool(__thiscall* tGetPlayerUsingMeleeDummies)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetPlayerUsingRangedDummies)(CGameScriptInterfaceBase* This, bool bIsUsing);
typedef bool(__thiscall* tGetPlayerUsingRangedDummies)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetPlayerUsingWillDummies)(CGameScriptInterfaceBase* This, bool bIsUsing);
typedef bool(__thiscall* tGetPlayerUsingWillDummies)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetCheapHeadLooking)(CGameScriptInterfaceBase* This, bool bIsCheap);
typedef bool(__thiscall* tGetCheapHeadLooking)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetQuitTavernGame)(CGameScriptInterfaceBase* This, bool bQuit);
typedef bool(__thiscall* tGetQuitTavernGame)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetPrizeTavernTable)(CGameScriptInterfaceBase* This, bool bIsPrize);
typedef bool(__thiscall* tGetPrizeTavernTable)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetBettingActive)(CGameScriptInterfaceBase* This, bool bIsActive);
typedef bool(__thiscall* tGetBettingActive)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetBettingAccept)(CGameScriptInterfaceBase* This, bool bAccept);
typedef bool(__thiscall* tGetBettingAccept)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetBettingAmount)(CGameScriptInterfaceBase* This, int amount);
typedef int(__thiscall* tGetBettingAmount)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetCountBetMoneyDown)(CGameScriptInterfaceBase* This, bool bCount);
typedef bool(__thiscall* tGetCountBetMoneyDown)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetSpotTheAdditionBeaten)(CGameScriptInterfaceBase* This, bool bBeaten);
typedef bool(__thiscall* tGetSpotTheAdditionBeaten)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetGlobalTargetingDistanceOffset)(CGameScriptInterfaceBase* This, float offset);
typedef float(__thiscall* tGetGlobalTargetingDistanceOffset)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetTradingPriceMult)(CGameScriptInterfaceBase* This, float mult);
typedef float(__thiscall* tGetTradingPriceMult)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetBoastingEnabled)(CGameScriptInterfaceBase* This, bool bIsEnabled);
typedef bool(__thiscall* tGetBoastingEnabled)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetActiveGossipCategories)(CGameScriptInterfaceBase* This, CCharString category, bool bIsActive);
typedef const std::map<CCharString, bool>* (__thiscall* tGetActiveGossipCategories1)(CGameScriptInterfaceBase* This);
typedef bool* (__thiscall* tGetActiveGossipCategories2)(CGameScriptInterfaceBase* This, CCharString category);
typedef int(__thiscall* tGetActiveGossipCategoriesSize)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tClearActiveGossipCategories)(CGameScriptInterfaceBase* This);
typedef const std::map<CCharString, bool>* (__thiscall* tGetIsGossipForPlayer1)(CGameScriptInterfaceBase* This);
typedef bool* (__thiscall* tGetIsGossipForPlayer2)(CGameScriptInterfaceBase* This, CCharString category);
typedef int(__thiscall* tGetIsGossipForPlayerSize)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tClearIsGossipForPlayer)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetGossip)(CGameScriptInterfaceBase* This, CCharString category, CCharString rumour, int index);
typedef const std::vector<CCharString>* (__thiscall* tGetGossip1)(CGameScriptInterfaceBase* This, CCharString category);
typedef CCharString* (__thiscall* tGetGossip2)(CGameScriptInterfaceBase* This, CCharString* pResult, CCharString category, int index);
typedef int(__thiscall* tGetGossipSize)(CGameScriptInterfaceBase* This, CCharString category);
typedef void(__thiscall* tClearGossip)(CGameScriptInterfaceBase* This, CCharString category);
typedef void(__thiscall* tRemoveGossip)(CGameScriptInterfaceBase* This, CCharString category);
typedef void(__thiscall* tAddGossip1)(CGameScriptInterfaceBase* This, CCharString category);
typedef void(__thiscall* tAddGossip2)(CGameScriptInterfaceBase* This, CCharString category, CCharString rumour);
typedef void(__thiscall* tSetGossipVillages)(CGameScriptInterfaceBase* This, CCharString category, CCharString village, int index);
typedef const std::vector<CCharString>* (__thiscall* tGetGossipVillages1)(CGameScriptInterfaceBase* This, CCharString category);
typedef CCharString* (__thiscall* tGetGossipVillages2)(CGameScriptInterfaceBase* This, CCharString* pResult, CCharString category, int index);
typedef int(__thiscall* tGetGossipVillagesSize)(CGameScriptInterfaceBase* This, CCharString category);
typedef void(__thiscall* tClearGossipVillages)(CGameScriptInterfaceBase* This, CCharString category);
typedef void(__thiscall* tRemoveGossipVillages)(CGameScriptInterfaceBase* This, CCharString category);
typedef void(__thiscall* tAddGossipVillages1)(CGameScriptInterfaceBase* This, CCharString category);
typedef void(__thiscall* tAddGossipVillages2)(CGameScriptInterfaceBase* This, CCharString category, CCharString village);
typedef void(__thiscall* tSetGossipFactions)(CGameScriptInterfaceBase* This, CCharString category, CCharString faction, int index);
typedef const std::vector<CCharString>* (__thiscall* tGetGossipFactions1)(CGameScriptInterfaceBase* This, CCharString category);
typedef CCharString* (__thiscall* tGetGossipFactions2)(CGameScriptInterfaceBase* This, CCharString* pResult, CCharString category, int index);
typedef int(__thiscall* tGetGossipFactionsSize)(CGameScriptInterfaceBase* This, CCharString category);
typedef void(__thiscall* tClearGossipFactions)(CGameScriptInterfaceBase* This, CCharString category);
typedef void(__thiscall* tRemoveGossipFactions)(CGameScriptInterfaceBase* This, CCharString category);
typedef void(__thiscall* tAddGossipFactions1)(CGameScriptInterfaceBase* This, CCharString category);
typedef void(__thiscall* tAddGossipFactions2)(CGameScriptInterfaceBase* This, CCharString category, CCharString faction);
typedef void(__thiscall* tSetTrapAsActive)(CGameScriptInterfaceBase* This, const CScriptThing* pTrap, bool bIsActive);

extern tDestructor           Destructor_API;
extern tError                Error_API;
extern tTraceMessage         TraceMessage_API;
extern tValidate             Validate_API;
extern tSetDebugCameraType   SetDebugCameraType_API;
extern tDeactivateBoastUi    DeactivateBoastUi_API;
extern tIsXbox               IsXbox_API;
extern tNewScriptFrame       NewScriptFrame_API;
extern tStartScriptingEntity                 StartScriptingEntity_API;
extern tIsEntityUnderScriptedControl         IsEntityUnderScriptedControl_API;
extern tIsActiveThreadTerminating            IsActiveThreadTerminating_API;
extern tIsLevelLoaded                        IsLevelLoaded_API;
extern tIsRegionLoaded                       IsRegionLoaded_API;
extern tIsRegionLoadedAndPreloaded           IsRegionLoadedAndPreloaded_API;
extern tIsRegionDefLoaded                    IsRegionDefLoaded_API;
extern tGetRegionName                        GetRegionName_API;
extern tMsgIsLevelLoaded                     MsgIsLevelLoaded_API;
extern tMsgIsLevelUnloaded                   MsgIsLevelUnloaded_API;
extern tMsgOnLevelLoaded                     MsgOnLevelLoaded_API;
extern tMsgOnLevelUnloaded                   MsgOnLevelUnloaded_API;
extern tMsgIsRegionLoaded                    MsgIsRegionLoaded_API;
extern tMsgIsRegionUnloaded                  MsgIsRegionUnloaded_API;
extern tMsgOnRegionLoaded                    MsgOnRegionLoaded_API;
extern tMsgOnRegionUnloaded                  MsgOnRegionUnloaded_API;
extern tMsgOnRegionPreunload                 MsgOnRegionPreunload_API;
extern tMsgOnQuestCompleted                  MsgOnQuestCompleted_API;
extern tMsgOnAnyQuestCompleted               MsgOnAnyQuestCompleted_API;
extern tMsgOnQuestFailed                     MsgOnQuestFailed_API;
extern tMsgOnQuestCompletedBeforeScreenShown MsgOnQuestCompletedBeforeScreenShown_API;
extern tMsgOnQuestFailedBeforeScreenShown    MsgOnQuestFailedBeforeScreenShown_API;
extern tMsgOnQuestAccepted                   MsgOnQuestAccepted_API;
extern tMsgOnFeatAccepted                    MsgOnFeatAccepted_API;
extern tMsgIsBoastMade                       MsgIsBoastMade_API;
extern tMsgOnHeroCastSpell                       MsgOnHeroCastSpell_API;
extern tMsgOnHeroPickedPocket                    MsgOnHeroPickedPocket_API;
extern tMsgOnHeroPickedLock                      MsgOnHeroPickedLock_API;
extern tMsgOnFishingGameFinished                 MsgOnFishingGameFinished_API;
extern tMsgOnTavernGameFinished                  MsgOnTavernGameFinished_API;
extern tMsgOnHeroRewardedWithItemsFrom           MsgOnHeroRewardedWithItemsFrom_API;
extern tMsgOnChestOpeningCancelled               MsgOnChestOpeningCancelled_API;
extern tDontPopulateNextLoadedRegion             DontPopulateNextLoadedRegion_API;
extern tGetWanderingPopulationScriptDefNameInCurrentRegion GetWanderingPopulationScriptDefNameInCurrentRegion_API;
extern tGetWanderingPopulationScriptDefNameInRegion GetWanderingPopulationScriptDefNameInRegion_API;
extern tIsHeroAllowedHenchmenInCurrentRegion     IsHeroAllowedHenchmenInCurrentRegion_API;
extern tIsHeroAllowedHenchmenInRegion            IsHeroAllowedHenchmenInRegion_API;
extern tPostAddScriptedEntities                  PostAddScriptedEntities_API;
extern tIsPlayerHoldingUnsheatheRangedWeaponButton IsPlayerHoldingUnsheatheRangedWeaponButton_API;
extern tIsPlayerHoldingLockTargetButton          IsPlayerHoldingLockTargetButton_API;
extern tIsPlayerHoldingFireRangedWeaponButton    IsPlayerHoldingFireRangedWeaponButton_API;
extern tIsPlayerHoldingFirstPersonTargetingButton IsPlayerHoldingFirstPersonTargetingButton_API;
extern tIsHeroInProjectileWeaponMode             IsHeroInProjectileWeaponMode_API;
extern tGetHero                                  GetHero_API;
extern tGetHeroTargetedThing                     GetHeroTargetedThing_API;
extern tGetThingWithScriptName1                  GetThingWithScriptName_ByName_API;
extern tGetThingWithScriptName2                  GetThingWithScriptName_ByNameAndRegion_API;
extern tGetRandomThingWithScriptName             GetRandomThingWithScriptName_API;
extern tGetAllThingsWithScriptName               GetAllThingsWithScriptName_API;
extern tGetAllCreaturesInAreaWithScriptName      GetAllCreaturesInAreaWithScriptName_API;
extern tGetNearestWithScriptName                 GetNearestWithScriptName_API;
extern tGetFurthestWithScriptName                GetFurthestWithScriptName_API;
extern tGetAllThingsWithDefNameByDistanceFrom GetAllThingsWithDefNameByDistanceFrom_API;
extern tGetAllThingsWithDefName               GetAllThingsWithDefName_API;
extern tGetNearestWithDefName                 GetNearestWithDefName_API;
extern tGetFurthestWithDefName                GetFurthestWithDefName_API;
extern tGetThingWithUID                       GetThingWithUID_API;
extern tGetAllCreaturesExcludingHero          GetAllCreaturesExcludingHero_API;
extern tGetAllThingsInLevel                   GetAllThingsInLevel_API;
extern tIsThingWithThisUIDAlive               IsThingWithThisUIDAlive_API;
extern tRegisterTimer                         RegisterTimer_API;
extern tDeregisterTimer                       DeregisterTimer_API;
extern tSetTimer                              SetTimer_API;
extern tGetTimer                              GetTimer_API;
extern tCreateCreature                        CreateCreature_API;
extern tCreateCreatureNearby                  CreateCreatureNearby_API;
extern tCreateCreatureOnEntity                CreateCreatureOnEntity_API;
extern tTurnCreatureInto                      TurnCreatureInto_API;
extern tSetCreatureCreationDelayFrames        SetCreatureCreationDelayFrames_API;
extern tResetCreatureCreationDelayFrames      ResetCreatureCreationDelayFrames_API;
extern tCreateObject1                         CreateObject_WithRotation_API;
extern tCreateObject2                         CreateObject_NoRotation_API;
extern tCreateObjectOnEntity                  CreateObjectOnEntity_API;
extern tMsgOnBoastMade MsgOnBoastMade_API;
extern tMsgOnBoastsMade MsgOnBoastsMade_API;
extern tRemoveBoastMessage RemoveBoastMessage_API;
extern tIsQuestStartScreenActive IsQuestStartScreenActive_API;
extern tMsgOnLeavingQuestStartScreen MsgOnLeavingQuestStartScreen_API;
extern tMsgOnLeavingExperienceSpendingScreen MsgOnLeavingExperienceSpendingScreen_API;
extern tMsgIsGameInfoClickedPast MsgIsGameInfoClickedPast_API;
extern tMsgIsTutorialClickedPast MsgIsTutorialClickedPast_API;
extern tMsgIsActionModeButtonPressed MsgIsActionModeButtonPressed_API;
extern tMsgOnExpressionPerformed MsgOnExpressionPerformed_API;
extern tMsgIsCutSceneSkipped MsgIsCutSceneSkipped_API;
extern tRemoveAllCutSceneSkippedMessages RemoveAllCutSceneSkippedMessages_API;
extern tMsgOnHeroHairTypeChanged MsgOnHeroHairTypeChanged_API;
extern tMsgOnHeroUsedTeleporter MsgOnHeroUsedTeleporter_API;
extern tMsgOnHeroUsedGuildSeal MsgOnHeroUsedGuildSeal_API;
extern tMsgOnGameSavedManually MsgOnGameSavedManually_API;
extern tMsgOnHeroSlept MsgOnHeroSlept_API;
extern tMsgOnHeroFiredRangedWeapon MsgOnHeroFiredRangedWeapon_API;
extern tAddScreenMessage AddScreenMessage_API;
extern tAddScreenTitleMessage AddScreenTitleMessage_API;
extern tDisplayGameInfo DisplayGameInfo_API;
extern tDisplayGameInfoText DisplayGameInfoText_API;
extern tIsSafeToDisplayGameInfo IsSafeToDisplayGameInfo_API;
extern tDisplayTutorial DisplayTutorial_API;
extern tIsTutorialSystemEnabled IsTutorialSystemEnabled_API;
extern tGiveHeroWeapon GiveHeroWeapon_API;
extern tSetWeaponAsHerosActiveWeapon SetWeaponAsHerosActiveWeapon_API;
extern tGiveHeroItem GiveHeroItem_API;
extern tGiveHeroItemsFromContainer GiveHeroItemsFromContainer_API;
extern tGetHeroGold GetHeroGold_API;
extern tSetHeroAbleToGainExperience SetHeroAbleToGainExperience_API;
extern tSheatheHeroWeapons SheatheHeroWeapons_API;
extern tSetHeroWillAsUsable SetHeroWillAsUsable_API;
extern tSetHeroWeaponsAsUsable SetHeroWeaponsAsUsable_API;
extern tSetWeaponOutCrimeEnabled SetWeaponOutCrimeEnabled_API;
extern tSetGuardsIgnoreCrimes SetGuardsIgnoreCrimes_API;
extern tRemoveAllHeroWeapons RemoveAllHeroWeapons_API;
extern tIsReportedOrUnreportedCrimeKnown IsReportedOrUnreportedCrimeKnown_API;
extern tConfiscateAllHeroItems ConfiscateAllHeroItems_API;
extern tConfiscateAllHeroWeapons ConfiscateAllHeroWeapons_API;
extern tConfiscateItemsOfTypeFromHero ConfiscateItemsOfTypeFromHero_API;
extern tReturnAllConfiscatedItemsToHero ReturnAllConfiscatedItemsToHero_API;
extern tGiveHeroTutorial GiveHeroTutorial_API;
extern tMakeHeroCarryItemInHand1 MakeHeroCarryItemInHand_ByThing_API;
extern tMakeHeroCarryItemInHand2 MakeHeroCarryItemInHand_ByName_API;
extern tAddTattooToHero AddTattooToHero_API;
extern tGiveHeroAbility GiveHeroAbility_API;
extern tIsPlayerZTargetingThing IsPlayerZTargetingThing_API;
extern tIsPlayerCreatureBlocking IsPlayerCreatureBlocking_API;
extern tIsPlayerCreatureReadyToFireProjectileWeapon IsPlayerCreatureReadyToFireProjectileWeapon_API;
extern tGetPlayerCreatureCombatMultiplier GetPlayerCreatureCombatMultiplier_API;
extern tGetPlayerCreatureCombatMultiplierRunningNumHits GetPlayerCreatureCombatMultiplierRunningNumHits_API;
extern tResetPlayerCreatureCombatMultiplier ResetPlayerCreatureCombatMultiplier_API;
extern tIsPlayerCreatureFlourishEnabled IsPlayerCreatureFlourishEnabled_API;
extern tSetPlayerCreatureOnlyTarget SetPlayerCreatureOnlyTarget_API;
extern tResetPlayerCreatureOnlyTarget ResetPlayerCreatureOnlyTarget_API;
extern tRespawnHero RespawnHero_API;
extern tGetHeroMorality GetHeroMorality_API;
extern tGetHeroMoralityCategory GetHeroMoralityCategory_API;
extern tChangeHeroMoralityDueToTheft ChangeHeroMoralityDueToTheft_API;
extern tChangeHeroMoralityDueToPicklock ChangeHeroMoralityDueToPicklock_API;
extern tGiveHeroRenownPoints GiveHeroRenownPoints_API;
extern tGetHeroRenownLevel GetHeroRenownLevel_API;
extern tIsHeroRenownLevelFull IsHeroRenownLevelFull_API;
extern tIncreaseHeroRenownLevel IncreaseHeroRenownLevel_API;
extern tGetHeroStrengthLevel GetHeroStrengthLevel_API;
extern tGetHeroSkillLevel GetHeroSkillLevel_API;
extern tGetHeroWillLevel GetHeroWillLevel_API;
extern tGetHeroStatLevel GetHeroStatLevel_API;
extern tGetHeroStatMax GetHeroStatMax_API;
extern tSetHeroAge SetHeroAge_API;
extern tGetHeroAge GetHeroAge_API;
extern tSetHeroAsTeenager SetHeroAsTeenager_API;
extern tSetHeroAsApprentice SetHeroAsApprentice_API;
extern tGetDistanceHeroCanBeHeardFrom GetDistanceHeroCanBeHeardFrom_API;
extern tGetHeroRoughExperienceLevel GetHeroRoughExperienceLevel_API;
extern tGetHeroExperienceAvailableToSpend GetHeroExperienceAvailableToSpend_API;
extern tGetHeroFatness GetHeroFatness_API;
extern tGetHeroScariness GetHeroScariness_API;
extern tGetHeroAttractiveness GetHeroAttractiveness_API;
extern tGetHeroWillEnergyLevel GetHeroWillEnergyLevel_API;
extern tSetHeroWillEnergyLevel SetHeroWillEnergyLevel_API;
extern tSetHeroWillEnergyAsAbleToRefill SetHeroWillEnergyAsAbleToRefill_API;
extern tGetNumberOfItemsOfTypeInInventory GetNumberOfItemsOfTypeInInventory_API;
extern tIsHeroHandLampLit IsHeroHandLampLit_API;
extern tSetHeroHandLampAsLit SetHeroHandLampAsLit_API;
extern tIsWearingClothingItem IsWearingClothingItem_API;
extern tIsHeroNaked IsHeroNaked_API;
extern tEntitySetCutsceneBehaviour EntitySetCutsceneBehaviour_API;
extern tEntityGetSex EntityGetSex_API;
extern tEntitySetAsAbleToWalkThroughSolidObjects EntitySetAsAbleToWalkThroughSolidObjects_API;
extern tEntitySetAsRespondToHit EntitySetAsRespondToHit_API;
extern tEntitySetAsDamageable EntitySetAsDamageable_API;
extern tEntitySetAsLocked EntitySetAsLocked_API;
extern tEntityDecapitate EntityDecapitate_API;
extern tEntityGiveGold EntityGiveGold_API;
extern tEntitySetAllowBossPhaseChanges EntitySetAllowBossPhaseChanges_API;
extern tEntityGetBossPhase EntityGetBossPhase_API;
extern tEntitySetBossPhase EntitySetBossPhase_API;
extern tEntityResetCreatureMode EntityResetCreatureMode_API;
extern tEntitySetAsReceivingEvents EntitySetAsReceivingEvents_API;
extern tEntitySetAsToAddToComboMultiplierWhenHit EntitySetAsToAddToComboMultiplierWhenHit_API;
extern tEntitySetAsToAddToStatChangesWhenHit EntitySetAsToAddToStatChangesWhenHit_API;
extern tEntityLeaveCombatStance EntityLeaveCombatStance_API;
extern tEntitySetAsUseMovementInActions EntitySetAsUseMovementInActions_API;
extern tEntitySetAsDisplayingEmoteIcon EntitySetAsDisplayingEmoteIcon_API;
extern tEntitySetAsCollidableToThings EntitySetAsCollidableToThings_API;
extern tEntityEnableGravity EntityEnableGravity_API;
extern tEntitySetLightAsOn EntitySetLightAsOn_API;
extern tEntityFadeOut EntityFadeOut_API;
extern tEntityFadeIn EntityFadeIn_API;
extern tEntityBeginLoadingAnimation EntityBeginLoadingAnimation_API;
extern tEntityBeginLoadingBasicAnimations EntityBeginLoadingBasicAnimations_API;
extern tEntityCastForcePush EntityCastForcePush_API;
extern tEntityCastLightningAtTarget EntityCastLightningAtTarget_API;
extern tBeginLoadingMesh BeginLoadingMesh_API;
extern tEntityWillTeleportToArea EntityWillTeleportToArea_API;
extern tEntityStartScreamerSuperAttackThing EntityStartScreamerSuperAttackThing_API;
extern tEntityEndScreamerSuperAttackThing EntityEndScreamerSuperAttackThing_API;
extern tSetHeroGuideToShowQuestCardsWhenSpokenTo SetHeroGuideToShowQuestCardsWhenSpokenTo_API;
extern tSetLightColour SetLightColour_API;
extern tCreatureGeneratorSetFamily CreatureGeneratorSetFamily_API;
extern tCreatureGeneratorTrigger CreatureGeneratorTrigger_API;
extern tCreatureGeneratorSetAlwaysCreateCreaturesOnTrigger CreatureGeneratorSetAlwaysCreateCreaturesOnTrigger_API;
extern tCreatureGeneratorIsDepleted CreatureGeneratorIsDepleted_API;
extern tCreatureGeneratorIsDestroyed CreatureGeneratorIsDestroyed_API;
extern tCreatureGeneratorSetGeneratedCreatureScriptName CreatureGeneratorSetGeneratedCreatureScriptName_API;
extern tCreatureGeneratorSetNumTriggers CreatureGeneratorSetNumTriggers_API;
extern tCreatureGeneratorGetNumGeneratedCreatures CreatureGeneratorGetNumGeneratedCreatures_API;
extern tCreatureGeneratorAreAllCreaturesAlive CreatureGeneratorAreAllCreaturesAlive_API;
extern tCreatureGeneratorAddTriggerer CreatureGeneratorAddTriggerer_API;
extern tCreatureGeneratorRemoveTriggerer CreatureGeneratorRemoveTriggerer_API;
extern tRemoveHeroClothing RemoveHeroClothing_API;
extern tSetHeroAsWearing SetHeroAsWearing_API;
extern tChangeHeroHairstyle ChangeHeroHairstyle_API;
extern tRemoveHeroHairstyle RemoveHeroHairstyle_API;
extern tIsWearingHairstyle IsWearingHairstyle_API;
extern tIsPlayerCarryingItemOfType IsPlayerCarryingItemOfType_API;
extern tIsPlayerWieldingWeapon IsPlayerWieldingWeapon_API;
extern tIsEntityWieldingWeapon IsEntityWieldingWeapon_API;
extern tIsEntityWieldingMeleeWeapon IsEntityWieldingMeleeWeapon_API;
extern tIsEntityWieldingRangedWeapon IsEntityWieldingRangedWeapon_API;
extern tGetPreviouslyWieldedMeleeWeaponName GetPreviouslyWieldedMeleeWeaponName_API;
extern tGetPreviouslyWieldedRangedWeaponName GetPreviouslyWieldedRangedWeaponName_API;
extern tIsEntityAbleToAttack IsEntityAbleToAttack_API;
extern tEntityGetThingInPrimarySlot EntityGetThingInPrimarySlot_API;
extern tApplyHeroPenaltyForDeath ApplyHeroPenaltyForDeath_API;
extern tGiveHeroTitle GiveHeroTitle_API;
extern tGetHeroTitle GetHeroTitle_API;
extern tEntitySetAsMarryable EntitySetAsMarryable_API;
extern tEntitySetAsAbleToRegionFollowWhenMarried EntitySetAsAbleToRegionFollowWhenMarried_API;
extern tEntityForceMarriageToHero EntityForceMarriageToHero_API;
extern tIsEntityMarriedToHero IsEntityMarriedToHero_API;
extern tIsEntityMarriable IsEntityMarriable_API;
extern tGetHeroHasMarried GetHeroHasMarried_API;
extern tGetHeroHasCurrentMarriage GetHeroHasCurrentMarriage_API;
extern tGetHeroHasDivorcedMarriage GetHeroHasDivorcedMarriage_API;
extern tGetHeroHasChildren GetHeroHasChildren_API;
extern tGetHeroHasMurderedWife GetHeroHasMurderedWife_API;
extern tIsHeroChild IsHeroChild_API;
extern tCancelHeroTeleportEffects CancelHeroTeleportEffects_API;
extern tGetNumberOfTimesHeroHasHadSex GetNumberOfTimesHeroHasHadSex_API;
extern tSetNumberOfTimesHeroHasHadSex SetNumberOfTimesHeroHasHadSex_API;
extern tSetHeroAsHavingHadSex SetHeroAsHavingHadSex_API;
extern tSetHeroAsHavingHadGaySex SetHeroAsHavingHadGaySex_API;
extern tGiveThingHeroRewardItem GiveThingHeroRewardItem_API;
extern tGiveThingItemInHand GiveThingItemInHand_API;
extern tGiveThingItemInSlot GiveThingItemInSlot_API;
extern tGiveHeroExpression GiveHeroExpression_API;
extern tHeroHasExpression HeroHasExpression_API;
extern tIsHeroPerformingExpression IsHeroPerformingExpression_API;
extern tIsDPadButtonHeldForExpression IsDPadButtonHeldForExpression_API;
extern tEntityFollowThing EntityFollowThing_API;
extern tEntityStopFollowing EntityStopFollowing_API;
extern tGetFollowingEntityList GetFollowingEntityList_API;
extern tGetHeroSummonedCreaturesList GetHeroSummonedCreaturesList_API;
extern tGetPerceivingHeroEntityList GetPerceivingHeroEntityList_API;
extern tIsEntityFollowingHero IsEntityFollowingHero_API;
extern tEntitySetAsAllowedToFollowHero EntitySetAsAllowedToFollowHero_API;
extern tEntitySetAsAllowedToChangeRegionFollowingState EntitySetAsAllowedToChangeRegionFollowingState_API;
extern tEntitySetAsRespondingToFollowAndWaitExpressions EntitySetAsRespondingToFollowAndWaitExpressions_API;
extern tEntitySetAsMirroringHeroEnemyRelationsWhileFollowing EntitySetAsMirroringHeroEnemyRelationsWhileFollowing_API;
extern tTeleportAllFollowersToHeroPosition TeleportAllFollowersToHeroPosition_API;
extern tEntityTeleportToHeroPosition EntityTeleportToHeroPosition_API;
extern tSendEntityEvent SendEntityEvent_API;
extern tGetWaterHeightAtPosition GetWaterHeightAtPosition_API;
extern tIsFishingSpotEnabled IsFishingSpotEnabled_API;
extern tDisableFishingSpot DisableFishingSpot_API;
extern tUpdateFishWeight UpdateFishWeight_API;
extern tGetBestFishWeight GetBestFishWeight_API;
extern tHeroGoFishing HeroGoFishing_API;
extern tGetHeroFishingLevel GetHeroFishingLevel_API;
extern tHeroGoDigging HeroGoDigging_API;
extern tHeroStopDigging HeroStopDigging_API;
extern tHeroPlayOracleMinigame HeroPlayOracleMinigame_API;
extern tIsHeroPlayingOracleMinigame IsHeroPlayingOracleMinigame_API;
extern tHasHeroWonOracleMinigame HasHeroWonOracleMinigame_API;
extern tHeroPlayFireheartMinigame HeroPlayFireheartMinigame_API;
extern tHeroQuitFireheartMinigame HeroQuitFireheartMinigame_API;
extern tHasHeroForceQuitFireheartMinigame HasHeroForceQuitFireheartMinigame_API;
extern tGetHeroHealth GetHeroHealth_API;
extern tGetHeroHealthMax GetHeroHealthMax_API;
extern tGetHeroHealthPercentage GetHeroHealthPercentage_API;
extern tGetHeroWillEnergy GetHeroWillEnergy_API;
extern tGetHeroWillEnergyMax GetHeroWillEnergyMax_API;
extern tGetHeroWillEnergyPercentage GetHeroWillEnergyPercentage_API;
extern tChangeHeroHealthBy ChangeHeroHealthBy_API;
extern tRemoveAllAvailableQuestCardsFromGuild RemoveAllAvailableQuestCardsFromGuild_API;
extern tFailAllActiveQuests FailAllActiveQuests_API;
extern tGetAllActiveQuestInfo GetAllActiveQuestInfo_API;
extern tAddFeatCard AddFeatCard_API;
extern tAddBoast AddBoast_API;
extern tRemoveBoast RemoveBoast_API;
extern tSetBoastAsFailed SetBoastAsFailed_API;
extern tSetBoastAsCompleted SetBoastAsCompleted_API;
extern tIsBoastTaken IsBoastTaken_API;
extern tAddLogBookEntry AddLogBookEntry_API;
extern tKickOffDeathScreen KickOffDeathScreen_API;
extern tKickOffCreditsScreen KickOffCreditsScreen_API;
extern tSetPreferredQuickAccessItem SetPreferredQuickAccessItem_API;
extern tGetDeathRecoveryMarkerName GetDeathRecoveryMarkerName_API;
extern tSetDeathRecoveryMarkerName SetDeathRecoveryMarkerName_API;
extern tResetDeathRecoveryMarkerNameToDefault ResetDeathRecoveryMarkerNameToDefault_API;
extern tIsToFailQuestOnDeath IsToFailQuestOnDeath_API;
extern tSetWhetherToFailQuestOnDeath SetWhetherToFailQuestOnDeath_API;
extern tResetWhetherToFailQuestOnDeathToDefault ResetWhetherToFailQuestOnDeathToDefault_API;
extern tGetMostRecentValidUsedTarget GetMostRecentValidUsedTarget_API;
extern tGetMostRecentValidUsedTargetName GetMostRecentValidUsedTargetName_API;
extern tDisplayQuestInfo DisplayQuestInfo_API;
extern tSetQuestInfoName SetQuestInfoName_API;
extern tSetQuestInfoText SetQuestInfoText_API;
extern tAddQuestInfoBar AddQuestInfoBar_API;
extern tAddQuestInfoBarHealth AddQuestInfoBarHealth_API;
extern tAddQuestInfoTimer AddQuestInfoTimer_API;
extern tAddQuestInfoCounter1 AddQuestInfoCounter_ByValue_API;
extern tAddQuestInfoCounter2 AddQuestInfoCounter_ByObject_API;
extern tAddQuestInfoCounterList AddQuestInfoCounterList_API;
extern tAddQuestInfoTick1 AddQuestInfoTick_ByAction_API;
extern tAddQuestInfoTick2 AddQuestInfoTick_ByText_API;
extern tUpdateQuestInfoBar UpdateQuestInfoBar_API;
extern tChangeQuestInfoBarColour ChangeQuestInfoBarColour_API;
extern tUpdateQuestInfoTimer UpdateQuestInfoTimer_API;
extern tUpdateQuestInfoCounter UpdateQuestInfoCounter_API;
extern tUpdateQuestInfoCounterList UpdateQuestInfoCounterList_API;
extern tUpdateQuestInfoTick UpdateQuestInfoTick_API;
extern tRemoveQuestInfoElement RemoveQuestInfoElement_API;
extern tRemoveAllQuestInfoElements RemoveAllQuestInfoElements_API;
extern tDisplayTime DisplayTime_API;
extern tDisplayMoneyBag DisplayMoneyBag_API;
extern tDisplayMiniGameInfo DisplayMiniGameInfo_API;
extern tUpdateMiniGameInfoBar UpdateMiniGameInfoBar_API;
extern tIsEntityPickPocketable IsEntityPickPocketable_API;
extern tIsEntityPickLockable IsEntityPickLockable_API;
extern tIsEntityStealable IsEntityStealable_API;
extern tEntitySetAsPickPocketed EntitySetAsPickPocketed_API;
extern tEntitySetAsPickLocked EntitySetAsPickLocked_API;
extern tEntitySetAsStolen EntitySetAsStolen_API;
extern tMiniMapAddMarker MiniMapAddMarker_API;
extern tMiniMapSetMarkerGraphic MiniMapSetMarkerGraphic_API;
extern tMiniMapRemoveMarker MiniMapRemoveMarker_API;
extern tMiniMapRemoveAllMarkers MiniMapRemoveAllMarkers_API;
extern tMiniMapAllowRouteBetweenRegions MiniMapAllowRouteBetweenRegions_API;
extern tMiniMapSetAsEnabled MiniMapSetAsEnabled_API;
extern tEntitySetAsHiddenOnMiniMap EntitySetAsHiddenOnMiniMap_API;
extern tSetHUDEnabled SetHUDEnabled_API;
extern tTextEntryExists TextEntryExists_API;
extern tGetValidTextEntryNameWithAttitude GetValidTextEntryNameWithAttitude_API;
extern tEntitySetWillBeUsingNarrator EntitySetWillBeUsingNarrator_API;
extern tModifyThingHealth ModifyThingHealth_API;
extern tEntitySetMaxHealth EntitySetMaxHealth_API;
extern tSetThingAsKilled SetThingAsKilled_API;
extern tGiveHeroNewQuestObjective GiveHeroNewQuestObjective_API;
extern tTellHeroQuestObjectiveCompleted TellHeroQuestObjectiveCompleted_API;
extern tTellHeroQuestObjectiveFailed TellHeroQuestObjectiveFailed_API;
extern tSetQuestWorldMapOffset SetQuestWorldMapOffset_API;
extern tIsHeroOnQuest IsHeroOnQuest_API;
extern tHeroReceiveMessageFromGuildMaster HeroReceiveMessageFromGuildMaster_API;
extern tSetGuildMasterMessages SetGuildMasterMessages_API;
extern tActivateMultipleQuests ActivateMultipleQuests_API;
extern tActivateQuestWithoutLoadingResources ActivateQuestWithoutLoadingResources_API;
extern tActivateMultipleQuestsWithoutLoadingResources ActivateMultipleQuestsWithoutLoadingResources_API;
extern tDeactivateQuestLater DeactivateQuestLater_API;
extern tPrepareQuestsWhenFinalQuestIsActivated PrepareQuestsWhenFinalQuestIsActivated_API;
extern tPrepareQuestsWhenFinalQuestIsCompleted PrepareQuestsWhenFinalQuestIsCompleted_API;
extern tIsQuestActive IsQuestActive_API;
extern tIsQuestRegistered IsQuestRegistered_API;
extern tIsQuestCompleted IsQuestCompleted_API;
extern tIsQuestFailed IsQuestFailed_API;
extern tSetQuestAsCompleted SetQuestAsCompleted_API;
extern tSetQuestAsFailed SetQuestAsFailed_API;
extern tSetQuestAsPersistent SetQuestAsPersistent_API;
extern tGetExclusiveQuestScriptName GetExclusiveQuestScriptName_API;
extern tRemoveQuestCardFromGuild RemoveQuestCardFromGuild_API;
extern tRemoveQuestCardFromHero RemoveQuestCardFromHero_API;
extern tCreateEffectAtPosition CreateEffect_AtPosition_API;
extern tCreateEffectOnThing    CreateEffect_OnThing_API;
extern tCreateLight          CreateLight_API;
extern tCreateExperienceOrb  CreateExperienceOrb_API;
extern tCreateExplosion      CreateExplosion_API;
extern tCreatePhysicalBarrier CreatePhysicalBarrier_API;
extern tCreateRumble         CreateRumble_API;
extern tClearAllRumbles      ClearAllRumbles_API;
extern tRemoveThing          RemoveThing_API;
extern tShowOnScreenMessage1 ShowOnScreenMessage_WithFont_API;
extern tShowMessageWithButtons ShowMessageWithButtons_API;
extern tShowOnScreenMessage3 ShowMessageAndSuspend_API;
extern tEntityResetAsPureAINarrator EntityResetAsPureAINarrator_API;
extern tAddNewConversation AddNewConversation_API;
extern tAddPersonToConversation AddPersonToConversation_API;
extern tAddLineToConversation AddLineToConversation_API;
extern tRemoveConversation RemoveConversation_API;
extern tIsConversationActive IsConversationActive_API;
extern tPlayAVIMovie PlayAVIMovie_API;
extern tEntityAttachToScript EntityAttachToScript_API;
extern tFadeScreenOutUntilNextCallToFadeScreenIn FadeScreenOutUntilNextCallToFadeScreenIn_API;
extern tIsScreenFadingOut IsScreenFadingOut_API;
extern tEndCutFade EndCutFade_API;
extern tEndLetterBox EndLetterBox_API;
extern tPauseAllEntities PauseAllEntities_API;
extern tSetAllowScreenFadingOnNextRegionChange SetAllowScreenFadingOnNextRegionChange_API;
extern tSetAllowScreenFadingIfAlreadyFaded SetAllowScreenFadingIfAlreadyFaded_API;
extern tSetToKeepHeroAbilitiesDuringCutscenes SetToKeepHeroAbilitiesDuringCutscenes_API;
extern tSetToDisplayTutorialsDuringCutscenes SetToDisplayTutorialsDuringCutscenes_API;
extern tSetCutsceneMode SetCutsceneMode_API;
extern tIsInCutscene IsInCutscene_API;
extern tSetCutsceneSkippable SetCutsceneSkippable_API;
extern tSetCutsceneSkippableWhilePaused SetCutsceneSkippableWhilePaused_API;
extern tSetCutsceneActionMode SetCutsceneActionMode_API;
extern tPreloadNewScene PreloadNewScene_API;
extern tStartProgressDisplay StartProgressDisplay_API;
extern tStopProgressDisplay StopProgressDisplay_API;
extern tSetScreenMessagesEnabled SetScreenMessagesEnabled_API;
extern tIsHeroControlledByPlayer IsHeroControlledByPlayer_API;
extern tIsInMovieSequence IsInMovieSequence_API;
extern tCancelAbilitiesForCutscene CancelAbilitiesForCutscene_API;
extern tResumeAbilitiesForCutscene ResumeAbilitiesForCutscene_API;
extern tCancelUsingAbility CancelUsingAbility_API;
extern tSetAbilityAvailability SetAbilityAvailability_API;
extern tSetEnvironmentalEffectsAlwaysUpdate SetEnvironmentalEffectsAlwaysUpdate_API;
extern tSetDeadCreaturesAndExperienceOrbsAndDropBagsAsHidden SetDeadCreaturesAndExperienceOrbsAndDropBagsAsHidden_API;
extern tRemoveDeadCreature RemoveDeadCreature_API;
extern tCameraSetCameraPreloadFlag CameraSetCameraPreloadFlag_API;
extern tCameraCircleAroundThing CameraCircleAroundThing_API;
extern tCameraCircleAroundPos CameraCircleAroundPos_API;
extern tCameraMoveToPosAndLookAtPos CameraMoveToPosAndLookAtPos_API;
extern tCameraMoveToPosAndLookAtThing CameraMoveToPosAndLookAtThing_API;
extern tCameraMoveBetweenLookingAt1 CameraMoveBetweenLookingAt_ByThing_API;
extern tCameraMoveBetweenLookingAt2 CameraMoveBetweenLookingAt_ByPos_API;
extern tCameraMoveBetweenLookFromAndLookTo CameraMoveBetweenLookFromAndLookTo_API;
extern tCameraUseCameraPoint1 CameraUseCameraPoint_ThingAndOffset_API;
extern tCameraUseCameraPoint2 CameraUseCameraPoint_NameAndOffset_API;
extern tCameraUseCameraPoint3 CameraUseCameraPoint_ThingAndTarget_API;
extern tCameraUseCameraPoint4 CameraUseCameraPoint_NameAndTarget_API;
extern tCameraDoConversation CameraDoConversation_API;
extern tCameraDefault CameraDefault_API;
extern tCameraResetToViewBehindHero CameraResetToViewBehindHero_API;
extern tIsCameraInScriptedMode IsCameraInScriptedMode_API;
extern tCameraUseScreenEffect CameraUseScreenEffect_API;
extern tCameraCancelScreenEffect CameraCancelScreenEffect_API;
extern tIsCameraPosOnScreen IsCameraPosOnScreen_API;
extern tGetGameAngleXY GetGameAngleXY_API;
extern tCameraEarthquakeIntensityAtPos CameraEarthquakeIntensityAtPos_API;
extern tCameraShake CameraShake_API;
extern tOpenDoor OpenDoor_API;
extern tCloseDoor CloseDoor_API;
extern tOpenHouseDoors OpenHouseDoors_API;
extern tCloseHouseDoors CloseHouseDoors_API;
extern tJamDoor JamDoor_API;
extern tSetDoorTriggerType SetDoorTriggerType_API;
extern tOverrideAutomaticHouseLocking OverrideAutomaticHouseLocking_API;
extern tSetHouseOwnedByPlayer SetHouseOwnedByPlayer_API;
extern tSetBuyableHouseAsScripted SetBuyableHouseAsScripted_API;
extern tIsChestOpen IsChestOpen_API;
extern tOpenChest OpenChest_API;
extern tCloseChest CloseChest_API;
extern tGetNumberOfKeysNeededToUnlockChest GetNumberOfKeysNeededToUnlockChest_API;
extern tDisplayLockedChestMessage DisplayLockedChestMessage_API;
extern tSetTrophyAsMountable SetTrophyAsMountable_API;
extern tSetVillageLimbo SetVillageLimbo_API;
extern tSetCreatureNotReload SetCreatureNotReload_API;
extern tIsSleepingTime IsSleepingTime_API;
extern tEnableGuards EnableGuards_API;
extern tEnableVillagerDefTypes EnableVillagerDefTypes_API;
extern tTryToRespawnDefNamed TryToRespawnDefNamed_API;
extern tClearHeroEnemyOfGuards ClearHeroEnemyOfGuards_API;
extern tSetThingAsUsable SetThingAsUsable_API;
extern tSetThingHomeBuilding SetThingHomeBuilding_API;
extern tSetVillageAttitude SetVillageAttitude_API;
extern tAddCrimeCommitted AddCrimeCommitted_API;
extern tGiveThingBestEnemyTarget GiveThingBestEnemyTarget_API;
extern tClearThingBestEnemyTarget ClearThingBestEnemyTarget_API;
extern tEntitySetInLimbo EntitySetInLimbo_API;
extern tIsEntityInLimbo IsEntityInLimbo_API;
extern tEntityGetShotStrikePos EntityGetShotStrikePos_API;
extern tEntitySetNegateAllHits EntitySetNegateAllHits_API;
extern tEntitySetEvadeAllHits EntitySetEvadeAllHits_API;
extern tEntitySetAbleToBeEngagedInCombat EntitySetAbleToBeEngagedInCombat_API;
extern tEntitySetAlwaysBlockAttacksFromThing EntitySetAlwaysBlockAttacksFromThing_API;
extern tEntitySetAttackThingImmediately EntitySetAttackThingImmediately_API;
extern tEntitySetCombatType EntitySetCombatType_API;
extern tEntityResetCombatTypeToDefault EntityResetCombatTypeToDefault_API;
extern tEntitySetMaxNumberOfAttackers EntitySetMaxNumberOfAttackers_API;
extern tEntityClearMaxNumberOfAttackers EntityClearMaxNumberOfAttackers_API;
extern tAddQuestRegion       AddQuestRegion_API;
extern tActivateQuest        ActivateQuest_API;
extern tAddQuestCard         AddQuestCard_API;
extern tKickOffQuestStartScreen KickOffQuestStartScreen_API;
extern tGetActiveQuestName   GetActiveQuestName_API;
extern tSetQuestCardGoldReward SetQuestCardGoldReward_API;
extern tSetQuestCardRenownReward SetQuestCardRenownReward_API;
extern tGiveHeroQuestCardDirectly GiveHeroQuestCardDirectly_API;
extern tSetQuestCardObjective SetQuestCardObjective_API;
extern tEntitySetCombatAbility EntitySetCombatAbility_API;
extern tEntitySetRangedTarget EntitySetRangedTarget_API;
extern tEntityClearRangedTarget EntityClearRangedTarget_API;
extern tEntitySetTargetingType EntitySetTargetingType_API;
extern tEntitySetTargetingValidTargetWithoutLOS EntitySetTargetingValidTargetWithoutLOS_API;
extern tEntityTeleportToPosition EntityTeleportToPosition_API;
extern tEntitySetFacingAngle EntitySetFacingAngle_API;
extern tPause                         Pause_API;
extern tStartMovieSequence            StartMovieSequence_API;
extern tFixMovieSequenceCamera        FixMovieSequenceCamera_API;
extern tPauseAllNonScriptedEntities   PauseAllNonScriptedEntities_API;
extern tSetCreatureGeneratorEnabled SetCreatureGeneratorEnabled_API;
extern tSetCreatureGeneratorsEnabled  SetCreatureGeneratorsEnabled_API;
extern tIsObjectInThingsPossession    IsObjectInThingsPossession_API;
extern tSetReadableObjectTextTag          SetReadableObjectTextTag_API;
extern tEntitySetPerceptionVariables EntitySetPerceptionVariables_API;
extern tSetThingPersistent SetThingPersistent_API;
extern tEntitySetThingAsWantingMoney EntitySetThingAsWantingMoney_API;
extern tEntitySetAppearanceMorphSeed EntitySetAppearanceMorphSeed_API;
extern tSetEntityAsRegionFollowing SetEntityAsRegionFollowing_API;
extern tSetEntityAsFollowingHeroThroughTeleporters SetEntityAsFollowingHeroThroughTeleporters_API;
extern tEntitySetAppearanceSeed EntitySetAppearanceSeed_API;
extern tEntityGetAppearanceSeed EntityGetAppearanceSeed_API;
extern tEntitySetAsForSale EntitySetAsForSale_API;
extern tEntitySetStockItemPrice EntitySetStockItemPrice_API;
extern tEntityGetStockItemPrice EntityGetStockItemPrice_API;
extern tEntityPlayObjectAnimation EntityPlayObjectAnimation_API;
extern tEntitySetMaxRunningSpeed EntitySetMaxRunningSpeed_API;
extern tEntitySetMaxWalkingSpeed EntitySetMaxWalkingSpeed_API;
extern tEntityResetMaxRunningSpeed EntityResetMaxRunningSpeed_API;
extern tEntityResetMaxWalkingSpeed EntityResetMaxWalkingSpeed_API;
extern tEntityAttachToVillage EntityAttachToVillage_API;
extern tEntitySetAsSittingOnFloor EntitySetAsSittingOnFloor_API;
extern tEntitySetAsHavingBoundHands EntitySetAsHavingBoundHands_API;
extern tEntitySetAsRemoveAllMovementBlockingModes EntitySetAsRemoveAllMovementBlockingModes_API;
extern tEntitySetAsScared EntitySetAsScared_API;
extern tEntitySetAsDrunk EntitySetAsDrunk_API;
extern tEntityForceToLookAtThing EntityForceToLookAtThing_API;
extern tEntityForceToLookAtCamera EntityForceToLookAtCamera_API;
extern tEntityForceToLookAtNothing EntityForceToLookAtNothing_API;
extern tEntityResetForceToLookAt EntityResetForceToLookAt_API;
extern tEntitySetShotAccuracyPercentage EntitySetShotAccuracyPercentage_API;
extern tEntityGetStandingOnThing EntityGetStandingOnThing_API;
extern tEntityGetStandingInsideBuilding EntityGetStandingInsideBuilding_API;
extern tEntityDropGenericBox EntityDropGenericBox_API;
extern tEntitySheatheWeapons EntitySheatheWeapons_API;
extern tEntityUnsheatheWeapons EntityUnsheatheWeapons_API;
extern tEntityUnsheatheMeleeWeapon EntityUnsheatheMeleeWeapon_API;
extern tEntityUnsheatheRangedWeapon EntityUnsheatheRangedWeapon_API;
extern tEntitySetAlpha EntitySetAlpha_API;
extern tEntitySetAsKillable           EntitySetAsKillable_API;
extern tEntitySetOpinionReactionMask  EntitySetOpinionReactionMask_API;
extern tSetThingHasInformation        SetThingHasInformation_API;
extern tEntitySetFacingAngleTowardsThing EntitySetFacingAngleTowardsThing_API;
extern tGiveHeroYesNoQuestion         GiveHeroYesNoQuestion_API;
extern tMsgIsQuestionAnsweredYesOrNo  MsgIsQuestionAnsweredYesOrNo_API;
extern tTakeObjectFromHero            TakeObjectFromHero_API;
extern tGiveHeroGold                  GiveHeroGold_API;
extern tGiveHeroMorality              GiveHeroMorality_API;
extern tGiveHeroExperience            GiveHeroExperience_API;
extern tClearThingHasInformation      ClearThingHasInformation_API;
extern tFadeScreenOut                 FadeScreenOut_API;
extern tFadeScreenIn                  FadeScreenIn_API;
extern tSetCreatureGeneratorsEnabledDuringScript SetCreatureGeneratorsEnabledDuringScript_API;
extern tSetCreatureGeneratorsCreatureGroupAsEnabled SetCreatureGeneratorsCreatureGroupAsEnabled_API;
extern tIsCreatureGenerationEnabledForRegion IsCreatureGenerationEnabledForRegion_API;
extern tIsCreatureFlying IsCreatureFlying_API;
extern tSetTeleporterAsActive SetTeleporterAsActive_API;
extern tIsTeleporterActive IsTeleporterActive_API;
extern tSetTeleportingAsActive SetTeleportingAsActive_API;
extern tIsTeleportingActive IsTeleportingActive_API;
extern tSetRegionExitAsActive SetRegionExitAsActive_API;
extern tSetRegionEntranceAsActive SetRegionEntranceAsActive_API;
extern tSetRegionTextDisplayAsActive SetRegionTextDisplayAsActive_API;
extern tSetHeroSleepingAsEnabled SetHeroSleepingAsEnabled_API;
extern tIsHeroSleepingEnabled IsHeroSleepingEnabled_API;
extern tSetExperienceSpendingAsEnabled SetExperienceSpendingAsEnabled_API;
extern tSetMoralityChangingAsEnabled SetMoralityChangingAsEnabled_API;
extern tSetSummonerDeathExplosionAffectsHero SetSummonerDeathExplosionAffectsHero_API;
extern tGetNearestEnabledDiggingSpot GetNearestEnabledDiggingSpot_API;
extern tIsDiggingSpotEnabled IsDiggingSpotEnabled_API;
extern tIsDiggingSpotHidden IsDiggingSpotHidden_API;
extern tSetDiggingSpotAsHidden SetDiggingSpotAsHidden_API;
extern tCheckForCameraMessage CheckForCameraMessage_API;
extern tWaitForCameraMessage WaitForCameraMessage_API;
extern tSetThingAsConscious SetThingAsConscious_API;
extern tSetFireToThing SetFireToThing_API;
extern tExtinguishFiresOnThing ExtinguishFiresOnThing_API;
extern tIsThingOnFire IsThingOnFire_API;
extern tAddItemToContainer AddItemToContainer_API;
extern tRemoveItemFromContainer RemoveItemFromContainer_API;
extern tEntitySetDeathContainerAsEnabled EntitySetDeathContainerAsEnabled_API;
extern tGetItemDefNamesFromContainer GetItemDefNamesFromContainer_API;
extern tSetCreatureBrain SetCreatureBrain_API;
extern tEntitySetCombatEnabled EntitySetCombatEnabled_API;
extern tEntitySetSleepEnabled EntitySetSleepEnabled_API;
extern tDebugGetAllTextEntriesForTargetedThing DebugGetAllTextEntriesForTargetedThing_API;
extern tEntitySetThingAsEnemyOfThing EntitySetThingAsEnemyOfThing_API;
extern tEntityUnsetThingAsEnemyOfThing EntityUnsetThingAsEnemyOfThing_API;
extern tEntitySetThingAsAllyOfThing EntitySetThingAsAllyOfThing_API;
extern tEntityUnsetThingAsAllyOfThing EntityUnsetThingAsAllyOfThing_API;
extern tEntitySetInFaction EntitySetInFaction_API;
extern tSetFactionAsAlliedToFaction SetFactionAsAlliedToFaction_API;
extern tSetFactionAsNeutralToFaction SetFactionAsNeutralToFaction_API;
extern tSetFactionAsEnemyToFaction SetFactionAsEnemyToFaction_API;
extern tAreEntitiesEnemies AreEntitiesEnemies_API;
extern tGetNextInOpinionAttitudeGraph GetNextInOpinionAttitudeGraph_API;
extern tGetOpinionAttitudeAsString GetOpinionAttitudeAsString_API;
extern tEntityGetOpinionAttitudeToPlayer EntityGetOpinionAttitudeToPlayer_API;
extern tEntityGetOpinionAttitudeToPlayerAsString EntityGetOpinionAttitudeToPlayerAsString_API;
extern tEntityGetOpinionOfPlayer EntityGetOpinionOfPlayer_API;
extern tEntitySetOpinionReactionMaskByInt EntitySetOpinionReactionMaskByInt_API;
extern tEntitySetStategroupEnabled        EntitySetStategroupEnabled_API;
extern tEntitySetAllStategroupsEnabled    EntitySetAllStategroupsEnabled_API;
extern tEntitySetOpinionReactionsEnabled  EntitySetOpinionReactionsEnabled_API;
extern tEntitySetDeedReactionsEnabled     EntitySetDeedReactionsEnabled_API;
extern tDeactivateQuest               DeactivateQuest_API;
extern tEntitySetOpinionDeedMaskByString EntitySetOpinionDeedMaskByString_API;
extern tEntitySetOpinionDeedMaskByInt EntitySetOpinionDeedMaskByInt_API;
extern tEntitySetOpinionDeedTypeEnabled EntitySetOpinionDeedTypeEnabled_API;
extern tEntitySetOpinionAttitudeEnabled EntitySetOpinionAttitudeEnabled_API;
extern tEntitySetOpinionReactionEnabled EntitySetOpinionReactionEnabled_API;
extern tEntitySetPersonalityOverrideByInt EntitySetPersonalityOverrideByInt_API;
extern tEntitySetPersonalityOverrideByString EntitySetPersonalityOverrideByString_API;
extern tEntityClearPersonalityOverride EntityClearPersonalityOverride_API;
extern tEntitySetAsOpinionSourceByInt EntitySetAsOpinionSourceByInt_API;
extern tEntitySetAsOpinionSourceByString EntitySetAsOpinionSourceByString_API;
extern tEntityUnsetAsOpinionSource EntityUnsetAsOpinionSource_API;
extern tOpinionSourceSetAsExclusive OpinionSourceSetAsExclusive_API;
extern tOpinionSourceSetAsAttentionGrabbing OpinionSourceSetAsAttentionGrabbing_API;
extern tEntityPostOpinionDeedToAll EntityPostOpinionDeedToAll_API;
extern tEntityPostOpinionDeedToRecipient EntityPostOpinionDeedToRecipient_API;
extern tEntityPostOpinionDeedToRecipientVillage EntityPostOpinionDeedToRecipientVillage_API;
extern tEntityPostOpinionDeedKeepSearchingForWitnesses EntityPostOpinionDeedKeepSearchingForWitnesses_API;
extern tRemoveOpinionDeedStillSearchingForWitnesses RemoveOpinionDeedStillSearchingForWitnesses_API;
extern tIsDeedWitnessed IsDeedWitnessed_API;
extern tCanThingBe_Seen_ByOtherThing CanThingBe_Seen_ByOtherThing_API;
extern tCanThingBe_NearlySeen_ByOtherThing CanThingBe_NearlySeen_ByOtherThing_API;
extern tCanThingBe_Smelled_ByOtherThing CanThingBe_Smelled_ByOtherThing_API;
extern tCanThingBe_Heard_ByOtherThing CanThingBe_Heard_ByOtherThing_API;
extern tIsThingAwareOfOtherThingInAnyWay IsThingAwareOfOtherThingInAnyWay_API;
extern tEntitySetAsAwareOfThing EntitySetAsAwareOfThing_API;
extern tEntitySetSoundRadius EntitySetSoundRadius_API;
extern tEntitySetSmellRadius EntitySetSmellRadius_API;
extern tEntitySetSightRadius EntitySetSightRadius_API;
extern tEntitySetExtendedSightRadius EntitySetExtendedSightRadius_API;
extern tEntitySetGiveUpChaseRadius EntitySetGiveUpChaseRadius_API;
extern tEntityGetHearingRadius EntityGetHearingRadius_API;
extern tManuallyTriggerTrap ManuallyTriggerTrap_API;
extern tManuallyResetTrap ManuallyResetTrap_API;
extern tSetTimeOfDay SetTimeOfDay_API;
extern tGetTimeOfDay GetTimeOfDay_API;
extern tSetTimeAsStopped SetTimeAsStopped_API;
extern tFastForwardTimeTo FastForwardTimeTo_API;
extern tIsTimeOfDayBetween IsTimeOfDayBetween_API;
extern tGetDayOfWeek GetDayOfWeek_API;
extern tGetDayCount GetDayCount_API;
extern tGetWorldFrame GetWorldFrame_API;
extern tGetConstantFPS GetConstantFPS_API;
extern tEntitySetTargetable           EntitySetTargetable_API;
extern tEntityTeleportToThing         EntityTeleportToThing_API;
extern tGetHealth                     GetHealth_API;
extern tEntitySetAsDrawable           EntitySetAsDrawable_API;
extern tGiveHeroObject                GiveHeroObject_API;
extern tTransitionToTheme TransitionToTheme_API;
extern tResetToDefaultTheme ResetToDefaultTheme_API;
extern tTransitionToThemeAllInternals TransitionToThemeAllInternals_API;
extern tResetToDefaultThemeAllInternals ResetToDefaultThemeAllInternals_API;
extern tTransitionToThemeExternals TransitionToThemeExternals_API;
extern tResetToDefaultThemeExternals ResetToDefaultThemeExternals_API;
extern tSetEnvironmentThemeWeightAllChannels SetEnvironmentThemeWeightAllChannels_API;
extern tSetEnvironmentThemeWeightAllInternals SetEnvironmentThemeWeightAllInternals_API;
extern tSetEnvironmentThemeWeightExternals SetEnvironmentThemeWeightExternals_API;
extern tSetSoundThemesAsEnabledForRegion SetSoundThemesAsEnabledForRegion_API;
extern tSetAllSoundsAsMuted SetAllSoundsAsMuted_API;
extern tRadialBlurFadeTo1 RadialBlurFadeTo_NoPos_API;
extern tRadialBlurFadeTo2 RadialBlurFadeTo_WithPos_API;
extern tRadialBlurFadeOut RadialBlurFadeOut_API;
extern tIsRadialBlurFadeActive IsRadialBlurFadeActive_API;
extern tCancelRadialBlurFade CancelRadialBlurFade_API;
extern tRadialBlurSetCenterWorldPos RadialBlurSetCenterWorldPos_API;
extern tDisplacementMonochromeEffectColourFadeTo DisplacementMonochromeEffectColourFadeTo_API;
extern tDisplacementMonochromeEffectColourFadeOut DisplacementMonochromeEffectColourFadeOut_API;
extern tScreenFilterFadeTo ScreenFilterFadeTo_API;
extern tScreenFilterFadeOut ScreenFilterFadeOut_API;
extern tSetThingAndCarriedItemsNotAffectedByScreenFilter SetThingAndCarriedItemsNotAffectedByScreenFilter_API;
extern tUnSetThingAndCarriedItemsNotAffectedByScreenFilter UnSetThingAndCarriedItemsNotAffectedByScreenFilter_API;
extern tIsGiftRomantic IsGiftRomantic_API;
extern tIsGiftFriendly IsGiftFriendly_API;
extern tIsGiftOffensive IsGiftOffensive_API;
extern tIsThingABed IsThingABed_API;
extern tIsThingAChest IsThingAChest_API;
extern tIsThingADoor IsThingADoor_API;
extern tIsThingSmashable IsThingSmashable_API;
extern tIsThingSearchable IsThingSearchable_API;
extern tApplyScriptBrush ApplyScriptBrush_API;
extern tEnableDecals EnableDecals_API;
extern tPlayCriteriaSoundOnThing PlayCriteriaSoundOnThing_API;
extern tPlaySoundOnThing PlaySoundOnThing_API;
extern tPlaySoundAtPos PlaySoundAtPos_API;
extern tPlay2DSound Play2DSound_API;
extern tIsSoundPlaying IsSoundPlaying_API;
extern tEnableSounds EnableSounds_API;
extern tStopSound StopSound_API;
extern tOverrideMusic OverrideMusic_API;
extern tStopOverrideMusic StopOverrideMusic_API;
extern tCacheMusicSet CacheMusicSet_API;
extern tEnableDangerMusic EnableDangerMusic_API;
extern tIsDangerMusicEnabled IsDangerMusicEnabled_API;
extern tStartCountdownTimer StartCountdownTimer_API;
extern tGetCountdownTimer GetCountdownTimer_API;
extern tAutoSaveCheckPoint AutoSaveCheckPoint_API;
extern tAutoSaveQuestStart AutoSaveQuestStart_API;
extern tAutoSave AutoSave_API;
extern tSetSavingAsEnabled SetSavingAsEnabled_API;
extern tIsSavingEnabled IsSavingEnabled_API;
extern tSetSaveGameMarkerPos SetSaveGameMarkerPos_API;
extern tResetToFrontEnd ResetToFrontEnd_API;
extern tSetGuildSealRecallLocation SetGuildSealRecallLocation_API;
extern tGetGuildSealRecallPos GetGuildSealRecallPos_API;
extern tGetGuildSealRecallAngleXY GetGuildSealRecallAngleXY_API;
extern tSetReadableObjectText SetReadableObjectText_API;
extern tGetFormattedString GetFormattedString_API;
extern tGetTextString GetTextString_API;
extern tAddRumourCategory AddRumourCategory_API;
extern tAddNewRumourToCategory AddNewRumourToCategory_API;
extern tRemoveRumourCategory RemoveRumourCategory_API;
extern tSetCategoryActivity SetCategoryActivity_API;
extern tAddGossipVillage AddGossipVillage_API;
extern tAddGossipFactionToCategory AddGossipFactionToCategory_API;
extern tSetIsGossipForPlayer1 SetIsGossipForPlayer_ByObject_API;
extern tSetIsGossipForPlayer2 SetIsGossipForPlayer_ByName_API;
extern tUpdateOnlineScore_Archery UpdateOnlineScore_Archery_API;
extern tUpdateOnlineScore_ChickenKick UpdateOnlineScore_ChickenKick_API;
extern tUpdateOnlineScore_ChapelOrTemple UpdateOnlineScore_ChapelOrTemple_API;
extern tUpdateOnlineScore_FishingCompo UpdateOnlineScore_FishingCompo_API;
extern tUpdateScore_FishingCompetition UpdateScore_FishingCompetition_API;
extern tGetBestTimePairs GetBestTimePairs_API;
extern tGetBestTimeSorting GetBestTimeSorting_API;
extern tGetBestScoreBlackjack GetBestScoreBlackjack_API;
extern tGetBestScoreCoinGolfOakVale GetBestScoreCoinGolfOakVale_API;
extern tGetBestScoreCoinGolfSnowSpire GetBestScoreCoinGolfSnowSpire_API;
extern tGetBestScoreShoveHaPenny GetBestScoreShoveHaPenny_API;
extern tGetBestTimeGuessTheAddition GetBestTimeGuessTheAddition_API;
extern tIsHeroInTavernGame IsHeroInTavernGame_API;
extern tGetNumHousesOwned GetNumHousesOwned_API;
extern tStartSneaking StartSneaking_API;
extern tGetStealDuration GetStealDuration_API;
extern tSetUseableByHero SetUseableByHero_API;
extern tSetOwnedByHero SetOwnedByHero_API;
extern tSetTavernTableAvailableForUse SetTavernTableAvailableForUse_API;
extern tSetIsThingTurncoatable SetIsThingTurncoatable_API;
extern tSetIsThingForcePushable SetIsThingForcePushable_API;
extern tSetIsThingLightningable SetIsThingLightningable_API;
extern tSetIsThingEpicSpellable SetIsThingEpicSpellable_API;
extern tIsThingTurncoated IsThingTurncoated_API;
extern tAddCreatureScriptedMode AddCreatureScriptedMode_API;
extern tRemoveCreatureScriptedMode RemoveCreatureScriptedMode_API;
extern tForceShipsVisible ForceShipsVisible_API;
extern tGetSleepingPositionAndOrientationFromBed GetSleepingPositionAndOrientationFromBed_API;
extern tSetBedAvailability SetBedAvailability_API;
extern tRepopulateVillage RepopulateVillage_API;
extern tSmashAllWindowsWithinRadiusOfPoint SmashAllWindowsWithinRadiusOfPoint_API;
extern tSetResidency SetResidency_API;
extern tSetThankingPhrase SetThankingPhrase_API;
extern tGetThankingPhrase GetThankingPhrase_API;
extern tResetThankingPhrase ResetThankingPhrase_API;
extern tSetIgnoringPhrase SetIgnoringPhrase_API;
extern tGetIgnoringPhrase GetIgnoringPhrase_API;
extern tResetIgnoringPhrase ResetIgnoringPhrase_API;
extern tSetWanderCentrePoint SetWanderCentrePoint_API;
extern tGetWanderCentrePoint GetWanderCentrePoint_API;
extern tResetWanderCentrePoint ResetWanderCentrePoint_API;
extern tSetWanderMinDistance SetWanderMinDistance_API;
extern tGetWanderMinDistance GetWanderMinDistance_API;
extern tResetWanderMinDistance ResetWanderMinDistance_API;
extern tSetWanderMaxDistance SetWanderMaxDistance_API;
extern tGetWanderMaxDistance GetWanderMaxDistance_API;
extern tResetWanderMaxDistance ResetWanderMaxDistance_API;
extern tSetGossipCounter SetGossipCounter_API;
extern tGetGossipCounter GetGossipCounter_API;
extern tResetGossipCounter ResetGossipCounter_API;
extern tSetMaxGossipPhrase SetMaxGossipPhrase_API;
extern tGetMaxGossipPhrase GetMaxGossipPhrase_API;
extern tResetMaxGossipPhrase ResetMaxGossipPhrase_API;
extern tSetWarningPhrase SetWarningPhrase_API;
extern tGetWarningPhrase GetWarningPhrase_API;
extern tResetWarningPhrase ResetWarningPhrase_API;
extern tSetBeerRequestPhrase SetBeerRequestPhrase_API;
extern tGetBeerRequestPhrase GetBeerRequestPhrase_API;
extern tResetBeerRequestPhrase ResetBeerRequestPhrase_API;
extern tSetScriptingStateGroup SetScriptingStateGroup_API;
extern tGetScriptingStateGroup GetScriptingStateGroup_API;
extern tResetScriptingStateGroup ResetScriptingStateGroup_API;
extern tSetMaxHeroReactionDistance SetMaxHeroReactionDistance_API;
extern tGetMaxHeroReactionDistance GetMaxHeroReactionDistance_API;
extern tResetMaxHeroReactionDistance ResetMaxHeroReactionDistance_API;
extern tSetActionFrequency SetActionFrequency_API;
extern tGetActionFrequency GetActionFrequency_API;
extern tResetActionFrequency ResetActionFrequency_API;
extern tSetActionFrequencyVariation SetActionFrequencyVariation_API;
extern tGetActionFrequencyVariation GetActionFrequencyVariation_API;
extern tResetActionFrequencyVariation ResetActionFrequencyVariation_API;
extern tSetAction SetAction_API;
extern tGetAction GetAction_API;
extern tResetAction ResetAction_API;
extern tSetFaceHeroForAction SetFaceHeroForAction_API;
extern tGetFaceHeroForAction GetFaceHeroForAction_API;
extern tResetFaceHeroForAction ResetFaceHeroForAction_API;
extern tSetTargetName SetTargetName_API;
extern tGetTargetName GetTargetName_API;
extern tResetTargetName ResetTargetName_API;
extern tSetFollowDistance SetFollowDistance_API;
extern tGetFollowDistance GetFollowDistance_API;
extern tResetFollowDistance ResetFollowDistance_API;
extern tSetAttackHeroOnSight SetAttackHeroOnSight_API;
extern tGetAttackHeroOnSight GetAttackHeroOnSight_API;
extern tResetAttackHeroOnSight ResetAttackHeroOnSight_API;
extern tSetTimeToSpendHarassingHero SetTimeToSpendHarassingHero_API;
extern tGetTimeToSpendHarassingHero GetTimeToSpendHarassingHero_API;
extern tResetTimeToSpendHarassingHero ResetTimeToSpendHarassingHero_API;
extern tSetCombatNearbyEnemyFleeingBreakOffRange SetCombatNearbyEnemyFleeingBreakOffRange_API;
extern tGetCombatNearbyEnemyFleeingBreakOffRange GetCombatNearbyEnemyFleeingBreakOffRange_API;
extern tResetCombatNearbyEnemyFleeingBreakOffRange ResetCombatNearbyEnemyFleeingBreakOffRange_API;
extern tSetCombatNearbyBreakOffRange SetCombatNearbyBreakOffRange_API;
extern tGetCombatNearbyBreakOffRange GetCombatNearbyBreakOffRange_API;
extern tResetCombatNearbyBreakOffRange ResetCombatNearbyBreakOffRange_API;
extern tSetStealStealableItems SetStealStealableItems_API;
extern tGetStealStealableItems GetStealStealableItems_API;
extern tResetStealStealableItems ResetStealStealableItems_API;
extern tSetRecoverStealableItems SetRecoverStealableItems_API;
extern tGetRecoverStealableItems GetRecoverStealableItems_API;
extern tResetRecoverStealableItems ResetRecoverStealableItems_API;
extern tSetTakeStealableItemToRandomDestination SetTakeStealableItemToRandomDestination_API;
extern tGetTakeStealableItemToRandomDestination GetTakeStealableItemToRandomDestination_API;
extern tResetTakeStealableItemToRandomDestination ResetTakeStealableItemToRandomDestination_API;
extern tSetKillSelfAndStealableItemAfterReachingDestination SetKillSelfAndStealableItemAfterReachingDestination_API;
extern tGetKillSelfAndStealableItemAfterReachingDestination GetKillSelfAndStealableItemAfterReachingDestination_API;
extern tResetKillSelfAndStealableItemAfterReachingDestination ResetKillSelfAndStealableItemAfterReachingDestination_API;
extern tSetAllowedToFollow SetAllowedToFollow_API;
extern tGetAllowedToFollow GetAllowedToFollow_API;
extern tResetAllowedToFollow ResetAllowedToFollow_API;
extern tSetTableName SetTableName_API;
extern tGetTableName GetTableName_API;
extern tResetTableName ResetTableName_API;
extern tSetSeatName SetSeatName_API;
extern tGetSeatName GetSeatName_API;
extern tResetSeatName ResetSeatName_API;
extern tSetDisableHeadLooking SetDisableHeadLooking_API;
extern tGetDisableHeadLooking GetDisableHeadLooking_API;
extern tResetDisableHeadLooking ResetDisableHeadLooking_API;
extern tSetIsPushableByHero SetIsPushableByHero_API;
extern tGetIsPushableByHero GetIsPushableByHero_API;
extern tResetIsPushableByHero ResetIsPushableByHero_API;
extern tSetLookForFiniteTime SetLookForFiniteTime_API;
extern tGetLookForFiniteTime GetLookForFiniteTime_API;
extern tResetLookForFiniteTime ResetLookForFiniteTime_API;
extern tSetAvoidRegionExits SetAvoidRegionExits_API;
extern tGetAvoidRegionExits GetAvoidRegionExits_API;
extern tResetAvoidRegionExits ResetAvoidRegionExits_API;
extern tSetTargetingDistanceOffset SetTargetingDistanceOffset_API;
extern tGetTargetingDistanceOffset GetTargetingDistanceOffset_API;
extern tResetTargetingDistanceOffset ResetTargetingDistanceOffset_API;
extern tSetPlayerUsingMeleeDummies SetPlayerUsingMeleeDummies_API;
extern tGetPlayerUsingMeleeDummies GetPlayerUsingMeleeDummies_API;
extern tSetPlayerUsingRangedDummies SetPlayerUsingRangedDummies_API;
extern tGetPlayerUsingRangedDummies GetPlayerUsingRangedDummies_API;
extern tSetPlayerUsingWillDummies SetPlayerUsingWillDummies_API;
extern tGetPlayerUsingWillDummies GetPlayerUsingWillDummies_API;
extern tSetCheapHeadLooking SetCheapHeadLooking_API;
extern tGetCheapHeadLooking GetCheapHeadLooking_API;
extern tSetQuitTavernGame SetQuitTavernGame_API;
extern tGetQuitTavernGame GetQuitTavernGame_API;
extern tSetPrizeTavernTable SetPrizeTavernTable_API;
extern tGetPrizeTavernTable GetPrizeTavernTable_API;
extern tSetBettingActive SetBettingActive_API;
extern tGetBettingActive GetBettingActive_API;
extern tSetBettingAccept SetBettingAccept_API;
extern tGetBettingAccept GetBettingAccept_API;
extern tSetBettingAmount SetBettingAmount_API;
extern tGetBettingAmount GetBettingAmount_API;
extern tSetCountBetMoneyDown SetCountBetMoneyDown_API;
extern tGetCountBetMoneyDown GetCountBetMoneyDown_API;
extern tSetSpotTheAdditionBeaten SetSpotTheAdditionBeaten_API;
extern tGetSpotTheAdditionBeaten GetSpotTheAdditionBeaten_API;
extern tSetGlobalTargetingDistanceOffset SetGlobalTargetingDistanceOffset_API;
extern tGetGlobalTargetingDistanceOffset GetGlobalTargetingDistanceOffset_API;
extern tSetTradingPriceMult SetTradingPriceMult_API;
extern tGetTradingPriceMult GetTradingPriceMult_API;
extern tSetBoastingEnabled SetBoastingEnabled_API;
extern tGetBoastingEnabled GetBoastingEnabled_API;
extern tSetActiveGossipCategories SetActiveGossipCategories_API;
extern tGetActiveGossipCategories1 GetActiveGossipCategories_WholeMap_API;
extern tGetActiveGossipCategories2 GetActiveGossipCategories_ByCategory_API;
extern tGetActiveGossipCategoriesSize GetActiveGossipCategoriesSize_API;
extern tClearActiveGossipCategories ClearActiveGossipCategories_API;
extern tGetIsGossipForPlayer1 GetIsGossipForPlayer_WholeMap_API;
extern tGetIsGossipForPlayer2 GetIsGossipForPlayer_ByCategory_API;
extern tGetIsGossipForPlayerSize GetIsGossipForPlayerSize_API;
extern tClearIsGossipForPlayer ClearIsGossipForPlayer_API;
extern tSetGossip SetGossip_API;
extern tGetGossip1 GetGossip_All_API;
extern tGetGossip2 GetGossip_ByIndex_API;
extern tGetGossipSize GetGossipSize_API;
extern tClearGossip ClearGossip_API;
extern tRemoveGossip RemoveGossip_API;
extern tAddGossip1 AddGossip_NoRumour_API;
extern tAddGossip2 AddGossip_WithRumour_API;
extern tSetGossipVillages SetGossipVillages_API;
extern tGetGossipVillages1 GetGossipVillages_All_API;
extern tGetGossipVillages2 GetGossipVillages_ByIndex_API;
extern tGetGossipVillagesSize GetGossipVillagesSize_API;
extern tClearGossipVillages ClearGossipVillages_API;
extern tRemoveGossipVillages RemoveGossipVillages_API;
extern tAddGossipVillages1 AddGossipVillages_NoVillage_API;
extern tAddGossipVillages2 AddGossipVillages_WithVillage_API;
extern tSetGossipFactions SetGossipFactions_API;
extern tGetGossipFactions1 GetGossipFactions_All_API;
extern tGetGossipFactions2 GetGossipFactions_ByIndex_API;
extern tGetGossipFactionsSize GetGossipFactionsSize_API;
extern tClearGossipFactions ClearGossipFactions_API;
extern tRemoveGossipFactions RemoveGossipFactions_API;
extern tAddGossipFactions1 AddGossipFactions_NoFaction_API;
extern tAddGossipFactions2 AddGossipFactions_WithFaction_API;
extern tSetTrapAsActive SetTrapAsActive_API;

void InitializeGameInterface(CGameScriptInterfaceBase* pInterface);