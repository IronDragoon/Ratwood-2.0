// Overgrowth antagonist. These are starting values, meant to be tuned in play.

/// Biomass a new Overgrowth starts with.
#define OVERGROWTH_STARTING_BIOMASS 100
/// Radius of the Mat patch a new Heart spawns with.
#define OVERGROWTH_STARTING_MAT_RADIUS 2
/// How far the Spore Field reaches past the Mat, on the same z-level.
#define OVERGROWTH_FIELD_FRINGE 3
/// The highest Bloom; reaching it unlocks the Wonder.
#define OVERGROWTH_MAX_BLOOM 4

/// Biomass it costs to spread Mat onto one tile.
#define OVERGROWTH_MAT_COST 5
/// Integrity of one Mat tile.
#define OVERGROWTH_MAT_INTEGRITY 50
/// Fire damage a Mat tile takes each time a fire on it burns (before the fire weakness multiplier).
#define OVERGROWTH_MAT_FIRE_DAMAGE 15

/// Wall: Biomass cost and integrity. Walls are meant to be very slow to break.
#define OVERGROWTH_WALL_COST 25
#define OVERGROWTH_WALL_INTEGRITY 1500
/// Lasher: Biomass cost, integrity, and the damage it deals every SSobj tick to everyone beside it.
#define OVERGROWTH_LASHER_COST 60
#define OVERGROWTH_LASHER_INTEGRITY 300
#define OVERGROWTH_LASHER_DAMAGE 20
/// Integrity restored for each Biomass spent mending a structure.
#define OVERGROWTH_REPAIR_PER_BIOMASS 10
/// Share of its integrity a structure loses each SSobj tick while it has no Mat under it.
#define OVERGROWTH_UNROOTED_DECAY 0.05

/// The faction of the Overgrowth's own creatures, which its growths never strike.
#define FACTION_OVERGROWTH "overgrowth"

/// What the Overmind's clicks do.
#define OVERGROWTH_MODE_MAT "Mat"
#define OVERGROWTH_MODE_WALL "Wall"
#define OVERGROWTH_MODE_LASHER "Lasher"
#define OVERGROWTH_MODE_MEND "Mend"
#define OVERGROWTH_MODE_WONDER "Wonder"

/// Biomass the Wonder costs to start.
#define OVERGROWTH_WONDER_COST 1500
/// Integrity of the growing Wonder. Not in the values table; picked to match a Wall.
#define OVERGROWTH_WONDER_INTEGRITY 1500
/// How long the Wonder takes to grow once started.
#define OVERGROWTH_WONDER_GROW_TIME (15 MINUTES)
/// How long after the Wonder is destroyed before it can be started again.
#define OVERGROWTH_WONDER_COOLDOWN (10 MINUTES)

/// Triumphs for the Overmind's player, by the highest stage reached. Only the highest is given.
#define OVERGROWTH_TRIUMPHS_BLOOM_3 3
#define OVERGROWTH_TRIUMPHS_BLOOM_4 5
#define OVERGROWTH_TRIUMPHS_WONDER 10
/// Triumphs for each living person inside the Spore Field when the Heart dies.
#define OVERGROWTH_TRIUMPHS_HEART_KILL 1

/// Damage a creeping growth deals each SSobj tick to the door, window or obstacle it grips.
#define OVERGROWTH_CREEPER_DAMAGE 10
/// Integrity of a creeping growth, which townsfolk can hit or burn off.
#define OVERGROWTH_CREEPER_INTEGRITY 40

/// Biomass each living Fruiting Body adds per minute.
#define OVERGROWTH_FRUITING_INCOME 15
/// How often a new Fruiting Body tries to sprout.
#define OVERGROWTH_SPROUT_INTERVAL (3 MINUTES)
/// The nearest a Fruiting Body may sprout to the Heart, in tiles.
#define OVERGROWTH_SPROUT_MIN_DISTANCE 30
/// Random turfs tried for each sprouting before giving up until the next one.
#define OVERGROWTH_SPROUT_TRIES 50

/// The storyteller event's window, in round time.
#define OVERGROWTH_EVENT_EARLIEST (20 MINUTES)
#define OVERGROWTH_EVENT_LATEST (75 MINUTES)
/// How long ghosts have to answer a poll for the role.
#define OVERGROWTH_POLL_TIME (30 SECONDS)
/// How long the chosen player has to pick a site before one is picked for them.
#define OVERGROWTH_SITE_CHOICE_TIME (30 SECONDS)
/// How many sites the chosen player picks from.
#define OVERGROWTH_SITES_OFFERED 3
/// How long the Overmind's player can be disconnected before the role is offered to ghosts.
#define OVERGROWTH_ABSENCE_TIME (5 MINUTES)
/// How often a dormant Heart offers the role to ghosts again.
#define OVERGROWTH_REPOLL_INTERVAL (3 MINUTES)

/// Heart integrity at Bloom 1.
#define OVERGROWTH_HEART_BASE_INTEGRITY 2000
/// Heart integrity added by each Bloom past the first.
#define OVERGROWTH_HEART_INTEGRITY_PER_BLOOM 1000
/// Integrity the Heart regains each SSobj tick once it's out of combat.
#define OVERGROWTH_HEART_REGEN 10
/// How long the Heart must go undamaged before it starts regenerating.
#define OVERGROWTH_HEART_REGEN_DELAY (30 SECONDS)

/// Fire damage multiplier for every Overgrowth structure.
#define OVERGROWTH_FIRE_DAMAGE_MULT 2
/// How long the Mat and structures take to wither once the Heart dies.
#define OVERGROWTH_WITHER_TIME (90 SECONDS)
