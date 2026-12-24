class_name L
## Localization-ready string table.
##
## All fixed UI strings live here; UI code calls L.t("key") for plain strings
## and L.f("key", [args]) for formatted ones. To translate the game, add more
## tables keyed by locale (or swap t()/f() for Godot's TranslationServer) —
## call sites never change. Keys use dot notation: <screen>.<name>.
##
## NOTE: DB content strings (weapon/enemy/boss names and descriptions, hero
## descriptions, boss titles) are per-item data in DB and are translated there
## in a full localization pass; they are not part of this chrome table.

const STRINGS := {
	# --- Title screen ---
	"title.name": "BIT SURVIVORS",
	"title.start": "START RUN",
	"title.upgrades": "UPGRADES",
	"title.bestiary": "Codex",
	"title.quit": "Quit",
	"title.best_fmt": "Best time: %s   ·   Total gold: %d   ·   Runs: %d",
	"title.time_none": "--:--",
	"title.controls": "WASD / arrows / touch & drag to move — weapons fire automatically — ESC pauses",
	"hero.bonus.Knight": "+10 HP, +1 Armor",
	"hero.bonus.Wizard": "+10% Area",
	"hero.bonus.Ranger": "+10% Move Speed",
	"hero.bonus.Cleric": "+0.3 HP/s Regen",

	# --- Map select ---
	"map.title": "CHOOSE YOUR GROUND",
	"map.subtitle": "— where will tonight's blood be spilled? —",
	"map.start": "START RUN",
	"map.back": "BACK",
	"map.hero_fmt": "Hero: %s",
	"map.cleared": "★ CLEARED",
	"map.uncleared": "Not cleared",
	"map.best_fmt": "Best %s",
	"map.loop_fmt": "L%d",
	"map.mode_classic": "CLASSIC SURVIVAL",
	"map.mode_gauntlet": "GAUNTLET HUNT",
	"map.gauntlet_subtitle": "Sec I: Grass / Dungeon → Sec II: Snow / Sand → Finale: Crystal Caves (3 Monoliths each)",
	"map.gauntlet_sec1": "SECTION I · START",
	"map.gauntlet_sec2": "SECTION II",
	"map.gauntlet_sec_iii": "SECTION III",
	"map.gauntlet_sec3": "FINALE",
	"map.gauntlet_cleared_fmt": "★ GAUNTLET CLEARED · Best %s",
	"map.gauntlet_best_stage_fmt": "Gauntlet Best: Map %d/5",
	"gauntlet.section_fmt": "SECTION %d",
	"gauntlet.finale": "FINALE",

	# --- Bestiary ---
	"bestiary.title": "CODEX",
	"bestiary.sec_bestiary": "Bestiary",
	"bestiary.sec_arsenal": "Arsenal",
	"bestiary.enemies_fmt": "Enemies (%d/%d)",
	"bestiary.bosses_fmt": "Bosses (%d/%d)",
	"bestiary.weapons_fmt": "Weapons (%d)",
	"bestiary.items_fmt": "Items (%d)",
	"bestiary.cores_fmt": "Cores (%d)",
	"bestiary.slain_fmt": "Slain: %d",
	"bestiary.undiscovered": "???",
	"bestiary.close": "Close",

	# --- HUD ---
	"hud.lv_fmt": "LV %d",
	"hud.gold_fmt": "GOLD %d",
	"hud.kills_fmt": "KILLS %d",
	"hud.evo": "EVO",
	"hud.boss": "BOSS",
	"hud.chest": "CHEST",
	"hud.shrine_altar": "ALTAR",
	"hud.shrine_obelisk": "OBELISK",
	"hud.shrine_forge": "FORGE",
	"hud.monolith": "MONOLITH",
	"hud.portal": "PORTAL",
	"hud.gauntlet_fmt": "MONOLITHS %d/%d",
	"hud.gauntlet_portal": "ENTER PORTAL",
	"hud.endless_fmt": "ENDLESS · LOOP %d",

	# --- Level-up menu ---
	"levelup.title": "LEVEL UP!",
	"levelup.reroll": "Reroll (R)",
	"levelup.skip": "Skip",
	"levelup.rerolls_fmt": "Rerolls left: %d",
	"levelup.new": "New!",
	"levelup.evolution": "EVOLUTION!",
	"levelup.lv_fmt": "Lv %d",
	"levelup.rank_fmt": "Rank %d",
	"levelup.bonus": "Bonus",

	# --- Forge Anvil overlay ---
	"forge.title": "FORGE ANVIL",
	"forge.subtitle": "Choose a Global Elemental Core (max 2 slots, applies to all weapons)",
	"forge.equip": "EQUIP CORE",
	"forge.replace_fmt": "REPLACE %s",
	"forge.synergy_fmt": "SYNERGY: %s",
	"forge.skip": "Skip",
	"forge.equipped_fmt": "FORGED: %s!",

	# --- Level-up bonus choices ---
	"choice.feast": "Feast",
	"choice.feast_desc": "Restore 40% of max health.",
	"choice.treasure": "Treasure",
	"choice.treasure_desc": "Gain 25 gold.",
	"choice.vitality": "Vitality",
	"choice.vitality_desc": "+10 max health, permanently.",

	# --- Settings ---
	"settings.title": "SETTINGS",
	"settings.button": "Settings",
	"settings.music_on": "Music",
	"settings.music_vol": "Music Volume",
	"settings.sfx_on": "Sound Effects",
	"settings.sfx_vol": "SFX Volume",
	"settings.display_mode": "Display Mode",
	"settings.windowed": "Windowed",
	"settings.fullscreen": "Fullscreen",
	"settings.dmg_nums": "Damage Numbers",
	"settings.allow_cheats": "Allow Cheats",
	"settings.back": "Back",

	# --- Pause menu ---
	"pause.title": "PAUSED",
	"pause.music": "Music",
	"pause.sfx": "Sound effects",
	"pause.resume": "Resume",
	"pause.restart": "Restart Run",
	"pause.quit": "Quit to Title",
	"pause.hint": "F1 grant all · F2 +3x XP · F3 map boss · F4 cheat menu\nF5 bomb · F6 +1:00 time · F7 god mode · F8 gold",
	"pause.weapons_fmt": "Weapons: %s",
	"pause.passives_fmt": "Passives: %s",
	"pause.no_upgrades": "No upgrades yet.",

	# --- End screen ---
	"end.win_title": "YOU SURVIVED!",
	"end.win_text_fmt": "The %s has fallen.\nThe night is yours.",
	"end.lose_title": "YOU DIED",
	"end.lose_text": "The horde overwhelmed you...\nbut every run makes you stronger.",
	"end.new_best": "— NEW BEST!",
	"end.time_fmt": "Time survived:  %s%s",
	"end.level_fmt": "Level reached:  %d",
	"end.kills_fmt": "Enemies slain:  %d",
	"end.gold_fmt": "Gold earned:    %d",
	"end.best_fmt": "Best time:      %s",
	"end.endless_loop_fmt": "Endless loop:   Loop %d",
	"end.hero_fmt": "Hero:           %s",
	"end.dps_header": "WEAPON DAMAGE BREAKDOWN",
	"end.continue_endless": "Continue (Endless)",
	"end.play_again": "Play Again",
	"end.main_menu": "Main Menu",

	# --- Shop ---
	"shop.title": "PERMANENT UPGRADES",
	"shop.gold_fmt": "Gold: %d",
	"shop.back": "Back",
	"shop.maxed": "MAXED",
	"shop.buy_fmt": "Buy · %d g",
	"shop.rank_fmt": "Rank %d/%d",

	# --- Banners & toasts ---
	"banner.ring_fmt": "THE %s CLOSE IN!",
	"banner.horde": "A HORDE RUSHES YOU!",
	"banner.swarm": "SWARM INCOMING!",
	"banner.elite_fmt": "An ELITE %s appears!",
	"banner.elite_wave": "AN ELITE WAVE CLOSES IN!",
	"banner.goblin": "A TREASURE GOBLIN APPEARS!",
	"banner.goblin_escaped": "The treasure goblin escaped!",
	"banner.goblin_loot": "GOBLIN LOOT!",
	"banner.fountain": "A HEALING FOUNTAIN APPEARS!",
	"banner.flyby_bats": "A SWARM OF BATS SWOOPS IN!",
	"banner.flyby_crows": "A MURDER OF CROWS SWOOPS IN!",
	"banner.flyby_wolves": "A WOLF PACK HUNTS YOU!",
	"banner.flyby_jackals": "JACKAL RAIDERS AMBUSH!",
	"banner.flyby_glow_bats": "GLOW BATS ERUPT FROM THE CAVERN!",
	"banner.flyby_flame_skulls": "FLAME SKULLS SWARM THE ASH!",
	"banner.pincer": "PINCER AMBUSH!",
	"banner.blood_moon": "THE BLOOD MOON RISES!",
	"banner.boss_approaches_fmt": "%s APPROACHES!",
	"banner.boss_slain": "BOSS SLAIN!",
	"banner.gauntlet_stage_fmt": "%s · %s — AWAKEN 3 MONOLITHS!",
	"banner.portal_open_fmt": "ASCENDING TO %s!",
	"banner.boss_enraged_fmt": "%s IS ENRAGED!",
	"banner.win_fmt": "%s IS SLAIN!",
	"banner.endless_start": "ENDLESS MODE — LOOP 1! (1.5× GOLD)",
	"banner.endless_loop_fmt": "ENDLESS LOOP %d — FOES GROW STRONGER!",
	"banner.shrine_fmt": "A %s HAS APPEARED!",
	"banner.shrine_blood": "BLOOD ALTAR: +18% MIGHT!",
	"banner.shrine_greed": "GREED OBELISK: 3 ELITES SUMMONED!",
	"toast.shrine_blood_fmt": "Sacrificed %d HP for +18%% permanent Might!",
	"toast.shrine_greed": "Defeat the 3 Greed Elites for 3x Gold + guaranteed Chest!",
	"toast.shrine_forge": "FORGE ANVIL CAPTURED! Pick an Elemental Core.",
	"toast.shrine_despawn": "The untouched shrine faded away...",
	"toast.magnet": "MAGNET! All XP pulled to you",
	"toast.bomb": "KA-BOOM! Screen cleared",
	"toast.clock_fmt": "TIME STOPPED for %ds",
	"toast.fountain": "The fountain restores you!",
	"toast.fountain_gone": "The fountain dried up...",
	"toast.idol_fmt": "GOLDEN IDOL! +%d gold!",
	"toast.relic_xp_fmt": "ARCANE RELIC! +%d XP & Magnet!",
	"toast.chest": "CHEST!",
	"toast.god_on": "GOD MODE ON",
	"toast.god_off": "GOD MODE OFF",
	"toast.time_skip_fmt": "TIME +1:00 (%s)",
	"toast.learned_fmt": "%s learned!",
	"toast.weapon_lv_fmt": "%s Lv %d!",
	"toast.evolved_fmt": "%s EVOLVED!",
	"toast.passive_rank_fmt": "%s rank %d!",
	"toast.feast": "Feast! Health restored.",
	"toast.treasure_fmt": "Treasure! +%d gold.",
	"toast.vitality_fmt": "Vitality! +%d max HP.",
	"toast.endless_chest_fmt": "ENDLESS CHEST! %s",
}


## Plain lookup. Unknown keys pass through so missing entries are visible.
static func t(key: String) -> String:
	return str(STRINGS.get(key, key))


## Formatted lookup: t(key) % args. Keep placeholders in the table in sync
## with the args each call site passes.
static func f(key: String, args: Array) -> String:
	return t(key) % args
