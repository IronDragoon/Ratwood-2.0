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
