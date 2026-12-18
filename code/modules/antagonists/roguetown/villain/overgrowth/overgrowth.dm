/// Every Overgrowth this round, alive or defeated.
GLOBAL_LIST_EMPTY(overgrowths)
/// Heart Biomass income per minute, indexed by Bloom.
GLOBAL_LIST_INIT(overgrowth_heart_income, list(60, 90, 120, 150))
/// The furthest Mat can grow from the Heart, in tiles, indexed by Bloom.
GLOBAL_LIST_INIT(overgrowth_mat_reach, list(7, 12, 18, 25))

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
	/// Every Mat turf this Overgrowth owns, each mapped to TRUE.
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
		if(overgrowth_can_hold_mat(T))
			grow_mat(T)

/**
 * The Overmind asks to spread Mat onto a turf.
 *
 * It needs Mat already linked to that turf, the turf within this Bloom's reach of the Heart, and enough Biomass.
 * Returns TRUE if the Mat grew.
 */
/datum/overgrowth/proc/try_spread(turf/T, mob/user)
	if(defeated || !T)
		return FALSE
	if(istype(T, /turf/open/floor/rogue/overgrowth_mat))
		return FALSE
	// PLACEHOLDER: all of these refusal messages.
	if(!overgrowth_can_hold_mat(T))
		to_chat(user, span_warning("My Mat can't take root there."))
		return FALSE
	if(distance_from_heart(T) > mat_reach())
		to_chat(user, span_warning("That is too far from my Heart. I must Bloom to reach further."))
		return FALSE
	if(!mat_links_to(T))
		to_chat(user, span_warning("My Mat can only spread from Mat beside it."))
		return FALSE
	if(biomass < OVERGROWTH_MAT_COST)
		to_chat(user, span_warning("I need [OVERGROWTH_MAT_COST] Biomass to spread."))
		return FALSE
	adjust_biomass(-OVERGROWTH_MAT_COST)
	grow_mat(T)
	return TRUE

/// Whether any of this Overgrowth's Mat can spread onto the turf directly.
/datum/overgrowth/proc/mat_links_to(turf/T)
	for(var/turf/open/floor/rogue/overgrowth_mat/source in overgrowth_mat_link_sources(T))
		if(source.overgrowth == src && (T in overgrowth_mat_links(source)))
			return TRUE
	return FALSE

/// How far from the Heart a turf is, across the ground; z-levels don't count.
/datum/overgrowth/proc/distance_from_heart(turf/T)
	var/turf/heart_turf = get_turf(heart)
	if(!heart_turf || !T)
		return INFINITY
	return max(abs(T.x - heart_turf.x), abs(T.y - heart_turf.y))

/// The furthest Mat can grow from the Heart at the current Bloom.
/datum/overgrowth/proc/mat_reach()
	return GLOB.overgrowth_mat_reach[clamp(bloom, 1, length(GLOB.overgrowth_mat_reach))]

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
	mat_tiles[mat] = TRUE
	add_field_cover(mat)
	return mat

/// Removes one Mat tile, putting back the floor that was there before.
/datum/overgrowth/proc/remove_mat(turf/open/floor/rogue/overgrowth_mat/mat)
	if(!mat_tiles[mat])
		return
	mat_tiles -= mat
	remove_field_cover(mat)
	mat.restore_floor()
	if(overmind && !in_field(get_turf(overmind)))
		overmind.return_to_heart()

/**
 * Adds one Mat tile's share of the Spore Field.
 *
 * That's every turf within the fringe on its z-level, and from each of those, the open air rising above
 * until something solid stops it. The exact turfs are kept on the Mat, so taking them away later
 * stays right even if the open space above has since been built over.
 */
/datum/overgrowth/proc/add_field_cover(turf/open/floor/rogue/overgrowth_mat/mat)
	var/list/covered = list()
	for(var/turf/T as anything in RANGE_TURFS(OVERGROWTH_FIELD_FRINGE, mat))
		covered += T
		var/turf/above = GET_TURF_ABOVE(T)
		while(istype(above, /turf/open/transparent/openspace))
			covered += above
			above = GET_TURF_ABOVE(above)
	for(var/turf/T as anything in covered)
		field_cover[T] += 1
	mat.field_turfs = covered
	overmind?.update_fog()

/datum/overgrowth/proc/remove_field_cover(turf/open/floor/rogue/overgrowth_mat/mat)
	for(var/turf/T as anything in mat.field_turfs)
		var/cover = field_cover[T] - 1
		if(cover > 0)
			field_cover[T] = cover
		else
			field_cover -= T
	mat.field_turfs = null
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
