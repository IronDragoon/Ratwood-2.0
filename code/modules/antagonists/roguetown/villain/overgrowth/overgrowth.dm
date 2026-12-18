/// Every Overgrowth this round, alive or defeated.
GLOBAL_LIST_EMPTY(overgrowths)
/// Heart Biomass income per minute, indexed by Bloom.
GLOBAL_LIST_INIT(overgrowth_heart_income, list(60, 90, 120, 150))

/**
 * One Overgrowth: its Heart, Mat, Spore Field and Biomass.
 *
 * This is kept apart from the antag datum so that the Overmind's player can change hands
 * without touching the nest.
 */
/datum/overgrowth
	/// The name its player chose.
	var/name = "the Overgrowth" // PLACEHOLDER
	var/biomass = OVERGROWTH_STARTING_BIOMASS
	var/bloom = 1
	var/obj/structure/overgrowth/heart/heart
	var/mob/camera/overmind/overmind
	/// Every Mat turf this Overgrowth owns.
	var/list/turf/mat_tiles = list()
	/// Every structure this Overgrowth owns, the Heart included.
	var/list/obj/structure/overgrowth/structures = list()
	/// The Spore Field: each turf in it, mapped to how many Mat tiles reach it.
	var/list/turf/field_cover = list()
	/// When Biomass income was last paid.
	var/last_income_time
	/// Whether the Heart has died.
	var/defeated = FALSE

/datum/overgrowth/New(turf/heart_turf)
	. = ..()
	GLOB.overgrowths += src
	last_income_time = world.time
	heart = new(heart_turf, src)
	for(var/turf/T as anything in RANGE_TURFS(OVERGROWTH_STARTING_MAT_RADIUS, heart_turf))
		if(can_grow_mat(T))
			grow_mat(T)

/// Whether Mat can grow on a turf. Spreading and its full tile rules are added in ticket 02.
/datum/overgrowth/proc/can_grow_mat(turf/T)
	if(!isopenturf(T) || istype(T, /turf/open/floor/rogue/overgrowth_mat))
		return FALSE
	if(istransparentturf(T) || istype(T, /turf/open/water) || istype(T, /turf/open/lava))
		return FALSE
	for(var/obj/O in T)
		if(O.density && !istype(O, /obj/structure/overgrowth))
			return FALSE
	return TRUE

/// Turns a turf into this Overgrowth's Mat, remembering what was there.
/datum/overgrowth/proc/grow_mat(turf/T)
	var/old_type = T.type
	var/old_icon_state = T.icon_state
	var/old_dir = T.dir
	// Leaving new_baseturfs out keeps the old baseturfs, so the floor below still works.
	var/turf/open/floor/rogue/overgrowth_mat/mat = T.ChangeTurf(/turf/open/floor/rogue/overgrowth_mat)
	mat.overgrowth = src
	mat.restore_type = old_type
	mat.restore_icon_state = old_icon_state
	mat.restore_dir = old_dir
	mat_tiles += mat
	cover_field(mat, 1)
	return mat

/// Removes one Mat tile, putting back the floor that was there before.
/datum/overgrowth/proc/remove_mat(turf/open/floor/rogue/overgrowth_mat/mat)
	if(!(mat in mat_tiles))
		return
	mat_tiles -= mat
	cover_field(mat, -1)
	mat.restore_floor()
	if(overmind && !in_field(get_turf(overmind)))
		overmind.return_to_heart()

/// Adds (1) or removes (-1) one Mat tile's reach from the Spore Field.
/datum/overgrowth/proc/cover_field(turf/center, change)
	for(var/turf/T as anything in RANGE_TURFS(OVERGROWTH_FIELD_FRINGE, center))
		var/cover = field_cover[T] + change
		if(cover > 0)
			field_cover[T] = cover
		else
			field_cover -= T
	overmind?.update_fog()

/datum/overgrowth/proc/in_field(turf/T)
	return T && field_cover[T] > 0

/// Biomass income per minute at the current Bloom.
/datum/overgrowth/proc/income_per_minute()
	return GLOB.overgrowth_heart_income[clamp(bloom, 1, length(GLOB.overgrowth_heart_income))]

/// Called by the Heart each time it processes.
/datum/overgrowth/proc/heart_tick()
	var/elapsed = world.time - last_income_time
	last_income_time = world.time
	biomass += income_per_minute() * elapsed / (1 MINUTES)
	overmind?.update_readout()

/datum/overgrowth/proc/adjust_biomass(amount)
	biomass = max(biomass + amount, 0)
	overmind?.update_readout()

/// Sets the Bloom directly. Buying Blooms, and what each Bloom changes, come in ticket 06.
/datum/overgrowth/proc/set_bloom(new_bloom)
	bloom = clamp(new_bloom, 1, OVERGROWTH_MAX_BLOOM)
	overmind?.update_readout()

/// The Heart has died: everything withers and the Overmind becomes a ghost.
/datum/overgrowth/proc/heart_destroyed()
	if(defeated)
		return
	defeated = TRUE
	heart = null
	message_admins("The Overgrowth \"[name]\" has been destroyed.")
	log_game("The Overgrowth \"[name]\" has been destroyed.")
	for(var/obj/structure/overgrowth/S as anything in structures)
		S.wither()
	for(var/turf/open/floor/rogue/overgrowth_mat/mat as anything in mat_tiles)
		addtimer(CALLBACK(src, PROC_REF(remove_mat), mat), rand(0, OVERGROWTH_WITHER_TIME))
	if(overmind)
		var/mob/camera/overmind/old_overmind = overmind
		overmind = null
		to_chat(old_overmind, span_userdanger("My Heart is destroyed. The Overgrowth withers away.")) // PLACEHOLDER
		old_overmind.ghostize(FALSE)
		qdel(old_overmind)

/**
 * Starts a new Overgrowth on a turf, played by the given player.
 *
 * Returns the new Overgrowth, or null if the player has gone.
 */
/proc/spawn_overgrowth(turf/heart_turf, mob/player)
	if(!heart_turf || !player?.client)
		return
	var/datum/overgrowth/overgrowth = new(heart_turf)
	var/mob/camera/overmind/overmind = new(heart_turf, overgrowth)
	overmind.key = player.key
	overmind.mind.add_antag_datum(/datum/antagonist/overgrowth)
	INVOKE_ASYNC(overmind, TYPE_PROC_REF(/mob/camera/overmind, prompt_name))
	return overgrowth
