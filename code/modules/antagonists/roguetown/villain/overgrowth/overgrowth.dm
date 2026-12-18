/// Every Overgrowth this round, alive or defeated.
GLOBAL_LIST_EMPTY(overgrowths)
/// Heart Biomass income per minute, indexed by Bloom.
GLOBAL_LIST_INIT(overgrowth_heart_income, list(60, 90, 120, 150))
/// The furthest Mat can grow from the Heart, in tiles, indexed by Bloom.
GLOBAL_LIST_INIT(overgrowth_mat_reach, list(7, 12, 18, 25))
/// The most Fruiting Bodies alive at once, indexed by Bloom.
GLOBAL_LIST_INIT(overgrowth_fruiting_cap, list(2, 4, 6, 8))
/// The least time spent in a Bloom before the next can be bought, indexed by the current Bloom.
GLOBAL_LIST_INIT(overgrowth_bloom_wait, list(15 MINUTES, 20 MINUTES, 20 MINUTES))
/// How big the spore plume over the Heart is, indexed by Bloom.
GLOBAL_LIST_INIT(overgrowth_plume_scale, list(0.5, 1.5, 2.5, 3.5))
/// The Biomass price of the next Bloom, indexed by the current Bloom.
GLOBAL_LIST_INIT(overgrowth_bloom_price, list(300, 600, 1000))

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
	/// Every Mat turf this Overgrowth owns, each mapped to the Spore Field turfs it covers. Kept here,
	/// not on the turf, so the cover can still be taken away if something else replaces the turf.
	var/list/turf/mat_tiles = list()
	/// Every structure this Overgrowth owns, the Heart included.
	var/list/obj/structure/overgrowth/structures = list()
	/// The Spore Field: each turf in it, mapped to how many Mat tiles (and the Heart) reach it.
	var/list/turf/field_cover = list()
	/// Living Fruiting Bodies. They are also in structures.
	var/list/obj/structure/overgrowth/fruiting_body/fruiting_bodies = list()
	/// When Biomass income was last paid.
	var/last_income_time
	/// When the next Fruiting Body tries to sprout.
	var/next_sprout_time
	/// How long the Heart has spent in its current Bloom. It only counts while the Heart is earning.
	var/time_in_bloom = 0
	/// Whether the Overmind has been told it can buy the next Bloom.
	var/told_bloom_ready = FALSE
	/// The Blooms whose omen has already gone out, each as text mapped to TRUE, so none repeats. Text keys, because a number would index the list.
	var/list/omens_given = list()
	/// Whether the Heart has died.
	var/defeated = FALSE
	/// The highest Bloom ever reached, for the grading.
	var/highest_bloom = 1
	/// The Wonder, while it grows.
	var/obj/structure/overgrowth/wonder/wonder
	/// Whether a Wonder has finished growing: the full win.
	var/wonder_complete = FALSE
	/// When the Wonder can be started again, after one was destroyed.
	var/wonder_cooldown_until = 0
	/// Whether the Heart has no player: it earns nothing, and its Bloom and Wonder timers pause.
	var/dormant = FALSE
	/// Whether ghosts are being asked to take over right now.
	var/handover_polling = FALSE
	/// The timer for asking ghosts again, while the Heart is dormant.
	var/repoll_timer

/datum/overgrowth/New(turf/heart_turf)
	. = ..()
	GLOB.overgrowths += src
	last_income_time = world.time
	next_sprout_time = world.time + OVERGROWTH_SPROUT_INTERVAL
	heart = new(heart_turf, src)
	// The ground around the Heart is always in the Spore Field, even with every Mat tile burnt away,
	// so the Overmind is never left stranded. The Heart doesn't move, so this is never taken back.
	for(var/turf/T as anything in field_turfs_around(heart_turf))
		field_cover[T] += 1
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
	if(!overgrowth_ground_holds_mat(T))
		to_chat(user, span_warning("My Mat can't take root there."))
		return FALSE
	if(distance_from_heart(T) > mat_reach())
		to_chat(user, span_warning("That is too far from my Heart. I must Bloom to reach further."))
		return FALSE
	if(!mat_links_to(T))
		to_chat(user, span_warning("My Mat can only spread from Mat beside it."))
		return FALSE
	var/list/obstacles = overgrowth_mat_obstacles(T)
	if(length(obstacles))
		return try_creep(T, obstacles, user)
	if(biomass < OVERGROWTH_MAT_COST)
		to_chat(user, span_warning("I need [OVERGROWTH_MAT_COST] Biomass to spread."))
		return FALSE
	adjust_biomass(-OVERGROWTH_MAT_COST)
	grow_mat(T)
	return TRUE

/// Something blocks the tile, such as a closed door: a creeping growth grips it and slowly breaks it, then the Mat moves in.
/datum/overgrowth/proc/try_creep(turf/T, list/obstacles, mob/user)
	// PLACEHOLDER: all of these messages.
	if(locate(/obj/structure/overgrowth/creeper) in T)
		to_chat(user, span_warning("My fungus is already working its way in there."))
		return FALSE
	for(var/obj/obstacle as anything in obstacles)
		if(!obstacle.max_integrity || (obstacle.resistance_flags & INDESTRUCTIBLE))
			to_chat(user, span_warning("Nothing my fungus can do will break [obstacle]."))
			return FALSE
	if(biomass < OVERGROWTH_MAT_COST)
		to_chat(user, span_warning("I need [OVERGROWTH_MAT_COST] Biomass to spread."))
		return FALSE
	adjust_biomass(-OVERGROWTH_MAT_COST)
	var/obj/structure/overgrowth/creeper/creeper = new(T, src)
	var/obj/first = obstacles[1]
	creeper.visible_message(span_warning("Pale fungus creeps over [first], working into every seam."))
	return TRUE

/// Whether any of this Overgrowth's Mat, or its Heart, can spread onto the turf directly.
/datum/overgrowth/proc/mat_links_to(turf/T)
	// The Heart always spreads, so an Overgrowth whose Mat has all been burnt away can start again.
	var/turf/heart_turf = get_turf(heart)
	if(heart_turf && (T == heart_turf || (T in overgrowth_mat_links(heart_turf))))
		return TRUE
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

/// The furthest Mat has ever been able to grow, so the furthest anything the Overgrowth built can stand.
/datum/overgrowth/proc/furthest_reach_ever()
	return GLOB.overgrowth_mat_reach[clamp(highest_bloom, 1, length(GLOB.overgrowth_mat_reach))]

/// Turns a turf into this Overgrowth's Mat, remembering what was there.
/datum/overgrowth/proc/grow_mat(turf/T)
	// A stale record from Mat that something else replaced without telling us.
	if(mat_tiles[T])
		forget_mat(T)
	var/old_type = T.type
	var/old_icon_state = T.icon_state
	var/old_dir = T.dir
	// Leaving new_baseturfs out keeps the old baseturfs, so the floor below still works.
	var/turf/open/floor/rogue/overgrowth_mat/mat = T.ChangeTurf(/turf/open/floor/rogue/overgrowth_mat)
	mat.overgrowth = src
	mat.restore_type = old_type
	mat.restore_icon_state = old_icon_state
	mat.restore_dir = old_dir
	add_field_cover(mat)
	return mat

/// Removes one Mat tile, putting back the floor that was there before. Anything growing on it starts to die.
/datum/overgrowth/proc/remove_mat(turf/open/floor/rogue/overgrowth_mat/mat)
	if(!mat_tiles[mat])
		return
	forget_mat(mat)
	// Something else may have replaced the turf already, such as an admin or a test cleaning up.
	if(owns_mat(mat))
		mat.restore_floor()

/**
 * Stops counting a turf as this Overgrowth's Mat: its share of the Spore Field goes, and anything
 * growing on it starts to die. It doesn't touch the turf itself.
 */
/datum/overgrowth/proc/forget_mat(turf/mat)
	var/list/covered = mat_tiles[mat]
	if(!covered)
		return
	mat_tiles -= mat
	for(var/turf/T as anything in covered)
		var/cover = field_cover[T] - 1
		if(cover > 0)
			field_cover[T] = cover
		else
			field_cover -= T
	for(var/obj/structure/overgrowth/growth in mat)
		growth.lose_roots()
	overmind?.update_fog()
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
	var/list/covered = field_turfs_around(mat)
	for(var/turf/T as anything in covered)
		field_cover[T] += 1
	mat_tiles[mat] = covered
	overmind?.update_fog()

/// The Spore Field turfs one tile reaches: those within the fringe, and the open air rising above them.
/datum/overgrowth/proc/field_turfs_around(turf/center)
	. = list()
	for(var/turf/T as anything in RANGE_TURFS(OVERGROWTH_FIELD_FRINGE, center))
		. += T
		var/turf/above = GET_TURF_ABOVE(T)
		while(istype(above, /turf/open/transparent/openspace))
			. += above
			above = GET_TURF_ABOVE(above)

/datum/overgrowth/proc/in_field(turf/T)
	return T && field_cover[T] > 0

/// Whether the turf is this Overgrowth's Mat.
/datum/overgrowth/proc/owns_mat(turf/T)
	if(!istype(T, /turf/open/floor/rogue/overgrowth_mat))
		return FALSE
	var/turf/open/floor/rogue/overgrowth_mat/mat = T
	return mat.overgrowth == src

/**
 * The Overmind asks to grow a structure on a tile of its Mat.
 *
 * Refused if anything is in the way, if Biomass is short, or if it would close the last route to the Heart.
 * Returns the new structure.
 */
/datum/overgrowth/proc/try_build(turf/T, structure_type, cost, mob/user)
	if(defeated || !T)
		return
	// PLACEHOLDER: all of these refusal messages.
	if(!owns_mat(T))
		to_chat(user, span_warning("I can only grow that on my Mat."))
		return
	if((locate(/obj/structure/overgrowth) in T) || (locate(/mob/living) in T))
		to_chat(user, span_warning("Something is in the way."))
		return
	for(var/atom/movable/thing in T)
		if(thing.density)
			to_chat(user, span_warning("Something is in the way."))
			return
	if(biomass < cost)
		to_chat(user, span_warning("I need [cost] Biomass for that."))
		return
	var/obj/structure/overgrowth/probe = structure_type
	if(initial(probe.blocks_path) && !overgrowth_route_to_heart(src, T))
		to_chat(user, span_warning("That would seal my Heart away. I must leave a way in."))
		return
	adjust_biomass(-cost)
	return new structure_type(T, src)

/// The Overmind mends one of its damaged structures, as far as its Biomass allows. The Heart heals itself.
/datum/overgrowth/proc/try_mend(obj/structure/overgrowth/growth, mob/user)
	if(defeated || !growth || growth.overgrowth != src || growth.withering)
		return FALSE
	// PLACEHOLDER: all of these messages.
	if(istype(growth, /obj/structure/overgrowth/heart))
		to_chat(user, span_warning("My Heart mends itself, given peace."))
		return FALSE
	var/missing = growth.max_integrity - growth.obj_integrity
	if(missing <= 0)
		to_chat(user, span_notice("[growth] is whole."))
		return FALSE
	var/cost = min(CEILING(missing / OVERGROWTH_REPAIR_PER_BIOMASS, 1), FLOOR(biomass, 1))
	if(cost <= 0)
		to_chat(user, span_warning("I have no Biomass to spare."))
		return FALSE
	adjust_biomass(-cost)
	growth.obj_integrity = min(growth.obj_integrity + cost * OVERGROWTH_REPAIR_PER_BIOMASS, growth.max_integrity)
	return TRUE

/// Biomass income per minute: the Heart's, for the current Bloom, plus each living Fruiting Body's.
/datum/overgrowth/proc/income_per_minute()
	var/heart_income = GLOB.overgrowth_heart_income[clamp(bloom, 1, length(GLOB.overgrowth_heart_income))]
	return heart_income + length(fruiting_bodies) * OVERGROWTH_FRUITING_INCOME

/// The most Fruiting Bodies alive at once at the current Bloom.
/datum/overgrowth/proc/fruiting_cap()
	return GLOB.overgrowth_fruiting_cap[clamp(bloom, 1, length(GLOB.overgrowth_fruiting_cap))]

/// Called by the Heart each time it processes.
/datum/overgrowth/proc/heart_tick()
	var/elapsed = world.time - last_income_time
	last_income_time = world.time
	if(dormant)
		// Sprouting waits too, so a Heart left alone doesn't come back to a full set of Fruiting Bodies.
		next_sprout_time += elapsed
		return
	biomass += income_per_minute() * elapsed / (1 MINUTES)
	time_in_bloom += elapsed
	if(!told_bloom_ready && bloom_wait_left() <= 0 && bloom < OVERGROWTH_MAX_BLOOM)
		told_bloom_ready = TRUE
		overmind?.bloom_action?.build_all_button_icons()
		if(overmind)
			to_chat(overmind, span_notice("I am strong enough to Bloom, for [bloom_price()] Biomass.")) // PLACEHOLDER
	if(world.time >= next_sprout_time)
		next_sprout_time = world.time + OVERGROWTH_SPROUT_INTERVAL
		if(length(fruiting_bodies) < fruiting_cap())
			sprout_fruiting_body()
	overmind?.update_readout()

/// Sprouts a Fruiting Body at a random outdoor site far from the Heart. Returns it, or null if no site turned up.
/datum/overgrowth/proc/sprout_fruiting_body()
	var/turf/site = find_sprout_site()
	if(site)
		return new /obj/structure/overgrowth/fruiting_body(site, src)

/**
 * Picks a random outdoor turf far from the Heart, on the Heart's z-level or one stacked above or below it.
 *
 * It tries a limited number of random turfs rather than scanning the map, so it can come back empty.
 */
/datum/overgrowth/proc/find_sprout_site()
	var/turf/heart_turf = get_turf(heart)
	if(!heart_turf)
		return
	var/list/levels = list(heart_turf.z)
	var/turf/stacked = GET_TURF_ABOVE(heart_turf)
	while(stacked)
		levels += stacked.z
		stacked = GET_TURF_ABOVE(stacked)
	stacked = GET_TURF_BELOW(heart_turf)
	while(stacked)
		levels += stacked.z
		stacked = GET_TURF_BELOW(stacked)
	for(var/i in 1 to OVERGROWTH_SPROUT_TRIES)
		var/turf/T = locate(rand(1, world.maxx), rand(1, world.maxy), pick(levels))
		if(distance_from_heart(T) >= OVERGROWTH_SPROUT_MIN_DISTANCE && overgrowth_can_sprout(T))
			return T

/datum/overgrowth/proc/adjust_biomass(amount)
	biomass = max(biomass + amount, 0)
	overmind?.update_readout()

/// How long until the next Bloom can be bought, or 0 if it can now. INFINITY at the last Bloom.
/datum/overgrowth/proc/bloom_wait_left()
	if(bloom >= OVERGROWTH_MAX_BLOOM)
		return INFINITY
	return max(GLOB.overgrowth_bloom_wait[bloom] - time_in_bloom, 0)

/// The Biomass price of the next Bloom.
/datum/overgrowth/proc/bloom_price()
	if(bloom >= OVERGROWTH_MAX_BLOOM)
		return INFINITY
	return GLOB.overgrowth_bloom_price[bloom]

/// The Overmind buys the next Bloom. Returns TRUE if it bloomed.
/datum/overgrowth/proc/try_bloom(mob/user)
	if(defeated)
		return FALSE
	// PLACEHOLDER: all of these messages.
	if(bloom >= OVERGROWTH_MAX_BLOOM)
		to_chat(user, span_warning("I can Bloom no further."))
		return FALSE
	if(bloom_wait_left() > 0)
		to_chat(user, span_warning("I am not ready to Bloom. I must grow for another [DisplayTimeText(bloom_wait_left())]."))
		return FALSE
	var/price = bloom_price()
	if(biomass < price)
		to_chat(user, span_warning("I need [price] Biomass to Bloom."))
		return FALSE
	adjust_biomass(-price)
	set_bloom(bloom + 1)
	to_chat(user, span_notice("I Bloom. My Heart swells, and my reach grows."))
	log_game("The Overgrowth \"[name]\" bought Bloom [bloom].")
	return TRUE

/**
 * Sets the Bloom, whether bought or set by an admin, and applies everything it changes.
 *
 * Reach, income and the Fruiting Body cap read the Bloom when needed. The Heart's integrity, the plume
 * and the omens change here.
 */
/datum/overgrowth/proc/set_bloom(new_bloom)
	var/old_bloom = bloom
	bloom = clamp(new_bloom, 1, OVERGROWTH_MAX_BLOOM)
	if(bloom == old_bloom)
		return
	highest_bloom = max(highest_bloom, bloom)
	time_in_bloom = 0
	told_bloom_ready = FALSE
	heart?.update_bloom()
	for(var/reached in old_bloom + 1 to bloom)
		send_omen(reached)
	overmind?.refresh_buttons()
	overmind?.update_readout()

/// Tells the whole town what the Church senses when the Overgrowth reaches a Bloom. Each omen goes out once.
/datum/overgrowth/proc/send_omen(reached_bloom)
	if(omens_given["[reached_bloom]"])
		return
	var/omen
	// PLACEHOLDER: all omen text is the user's to write.
	switch(reached_bloom)
		if(2)
			omen = "The clergy feel a creeping blight take root [heart_region(FALSE)]. They name it [name]."
		if(3)
			omen = "The blight grows bold. The clergy feel [name] festering [heart_region(TRUE)]."
	if(!omen)
		return
	omens_given["[reached_bloom]"] = TRUE
	tell_town(span_danger(omen))
	log_game("Overgrowth omen for Bloom [reached_bloom]: [omen]")

/// Sends an in-character message, and optionally a sound, to every player.
/datum/overgrowth/proc/tell_town(message, sound)
	for(var/mob/M as anything in GLOB.player_list)
		to_chat(M, message)
		if(sound)
			M.playsound_local(get_turf(M), sound, 100, FALSE, pressure_affected = FALSE)

/**
 * Where the Heart is, in words: measured from the throne, which stands for the town.
 *
 * Roughly, that's only a compass direction; exactly, it's the area's name and a distance as well.
 * Without a throne on the map it falls back to the area's name.
 */
/datum/overgrowth/proc/heart_region(exact, atom/place)
	var/turf/heart_turf = get_turf(place || heart)
	if(!heart_turf)
		return "somewhere in the land" // PLACEHOLDER
	var/area_name = get_area_name(heart_turf)
	var/turf/throne_turf = get_turf(GLOB.king_throne)
	if(!throne_turf)
		return "in [area_name]" // PLACEHOLDER
	// Measure across the ground, as if both were on the same level.
	var/turf/level_heart = locate(heart_turf.x, heart_turf.y, throne_turf.z)
	var/direction = dir2text(get_dir(throne_turf, level_heart))
	if(!direction)
		return "beneath the keep itself, in [area_name]" // PLACEHOLDER
	if(!exact)
		return "somewhere to the [direction] of the keep" // PLACEHOLDER
	var/paces = max(round(get_dist(throne_turf, level_heart), 10), 10)
	return "in [area_name], some [paces] paces [direction] of the keep" // PLACEHOLDER

/// The Heart has died: everything withers and the Overmind becomes a ghost.
/datum/overgrowth/proc/heart_destroyed()
	if(defeated)
		return
	defeated = TRUE
	heart = null
	message_admins("The Overgrowth \"[name]\" has been destroyed.")
	log_game("The Overgrowth \"[name]\" has been destroyed.")
	reward_heart_killers()
	// Fruiting Bodies are in structures too, so they wither with the rest.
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
	var/mob/camera/overmind/overmind = overgrowth.install_overmind(player)
	INVOKE_ASYNC(overmind, TYPE_PROC_REF(/mob/camera/overmind, prompt_name))
	return overgrowth

/// Puts a player in charge, as a new Overmind on the Heart. Returns the Overmind.
/datum/overgrowth/proc/install_overmind(mob/player)
	var/mob/camera/overmind/new_overmind = new(get_turf(heart), src)
	new_overmind.key = player.key
	new_overmind.mind.add_antag_datum(/datum/antagonist/overgrowth)
	return new_overmind

/datum/overgrowth/proc/set_dormant(new_dormant)
	if(dormant == new_dormant)
		return
	dormant = new_dormant
	if(!dormant && repoll_timer)
		deltimer(repoll_timer)
		repoll_timer = null
	heart?.update_dormant()
	message_admins("The Overgrowth \"[name]\" is [dormant ? "now dormant, with no player" : "awake again"].")
	log_game("The Overgrowth \"[name]\" is [dormant ? "now dormant, with no player" : "awake again"].")

/**
 * The Overmind's player has gone: ghosts are asked to take over.
 *
 * Until someone does, the Heart is dormant. If nobody accepts, ghosts are asked again every few minutes.
 */
/datum/overgrowth/proc/offer_handover()
	repoll_timer = null
	if(defeated || handover_polling)
		return
	if(overmind?.client)
		set_dormant(FALSE)
		return
	// A disconnected player still within their grace period keeps the role.
	if(overmind?.absence_timer)
		return
	set_dormant(TRUE)
	handover_polling = TRUE
	INVOKE_ASYNC(src, PROC_REF(run_handover_poll))

/datum/overgrowth/proc/run_handover_poll()
	// PLACEHOLDER: poll wording.
	var/list/candidates = pollGhostCandidates("[name], a spreading fungus, has lost its mind. Do you want to take it over?", ROLE_OVERGROWTH, null, ROLE_OVERGROWTH, OVERGROWTH_POLL_TIME, POLL_IGNORE_OVERGROWTH)
	handover_polling = FALSE
	if(defeated)
		return
	// The old player may have come back while the poll ran.
	if(overmind?.client)
		set_dormant(FALSE)
		return
	for(var/mob/candidate as anything in shuffle(candidates))
		if(candidate.client && take_over(candidate))
			return
	repoll_timer = addtimer(CALLBACK(src, PROC_REF(offer_handover)), OVERGROWTH_REPOLL_INTERVAL, TIMER_STOPPABLE)

/// A new player takes the Overgrowth over. The player who left loses the role, and its credits.
/datum/overgrowth/proc/take_over(mob/player)
	var/mob/camera/overmind/old_overmind = overmind
	if(old_overmind)
		overmind = null
		old_overmind.mind?.remove_antag_datum(/datum/antagonist/overgrowth)
		qdel(old_overmind)
	var/mob/camera/overmind/new_overmind = install_overmind(player)
	set_dormant(FALSE)
	to_chat(new_overmind, span_notice("I have taken over [name]. It has [round(biomass)] Biomass and is at Bloom [bloom].")) // PLACEHOLDER
	message_admins("[key_name_admin(new_overmind)] has taken over the Overgrowth \"[name]\".")
	log_game("[key_name(new_overmind)] took over the Overgrowth \"[name]\".")
	return new_overmind

/**
 * The Overmind asks to start the Wonder on a tile of its Mat.
 *
 * It needs Bloom 4, no Wonder already growing or grown, and the cooldown over. Placement follows the usual
 * building rules, the path rule included. Returns the Wonder.
 */
/datum/overgrowth/proc/try_start_wonder(turf/T, mob/user)
	if(defeated)
		return
	// PLACEHOLDER: all of these refusal messages.
	if(bloom < OVERGROWTH_MAX_BLOOM)
		to_chat(user, span_warning("I must reach my final Bloom before I can grow my Wonder."))
		return
	if(wonder_complete)
		to_chat(user, span_warning("My Wonder has already bloomed."))
		return
	if(wonder)
		to_chat(user, span_warning("My Wonder is already growing."))
		return
	if(world.time < wonder_cooldown_until)
		to_chat(user, span_warning("I am still recovering from the loss of my Wonder. I can try again in [DisplayTimeText(wonder_cooldown_until - world.time)]."))
		return
	wonder = try_build(T, /obj/structure/overgrowth/wonder, OVERGROWTH_WONDER_COST, user)
	if(!wonder)
		return
	// PLACEHOLDER: announcement text and sound.
	tell_town(span_userdanger("The land shudders. [name] has begun to grow something vast [heart_region(TRUE, wonder)]. It will bloom in [DisplayTimeText(OVERGROWTH_WONDER_GROW_TIME)]."), 'sound/misc/evilevent.ogg')
	overmind?.refresh_buttons()
	message_admins("The Overgrowth \"[name]\" has started its Wonder at [ADMIN_VERBOSEJMP(wonder)].")
	log_game("The Overgrowth \"[name]\" started its Wonder at [AREACOORD(wonder)].")
	overmind?.update_readout()
	return wonder

/// The growing Wonder has been destroyed: its Biomass is lost and the Overgrowth must wait to try again.
/datum/overgrowth/proc/wonder_destroyed()
	wonder = null
	if(defeated)
		return
	wonder_cooldown_until = world.time + OVERGROWTH_WONDER_COOLDOWN
	// PLACEHOLDER: all of these messages.
	tell_town(span_notice("The vast growth of [name] has been cut down."))
	if(overmind)
		to_chat(overmind, span_userdanger("My Wonder is destroyed! I must gather myself before I try again."))
	log_game("The Wonder of the Overgrowth \"[name]\" was destroyed.")
	overmind?.refresh_buttons()
	overmind?.update_readout()
	addtimer(CALLBACK(src, PROC_REF(wonder_cooldown_over)), OVERGROWTH_WONDER_COOLDOWN)

/datum/overgrowth/proc/wonder_cooldown_over()
	if(defeated || wonder || wonder_complete)
		return
	overmind?.refresh_buttons()
	if(overmind)
		to_chat(overmind, span_notice("I have gathered myself. I can grow my Wonder again.")) // PLACEHOLDER

/**
 * The Wonder has finished growing: the full win.
 *
 * It sets off the map-wide effect, and the round goes on. The Overgrowth lives, so the town can still kill the Heart.
 */
/datum/overgrowth/proc/complete_wonder()
	wonder_complete = TRUE
	// PLACEHOLDER: the map-wide effect. For now, a town-wide message and sound, and a mood penalty for everyone.
	tell_town(span_userdanger("[name] blooms. A choking cloud of spores rolls across the land, and the air tastes of rot."), 'sound/misc/evilevent.ogg')
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(H.stat != DEAD)
			H.add_stress(/datum/stressevent/overgrowth_wonder)
	overmind?.refresh_buttons()
	message_admins("The Overgrowth \"[name]\" has completed its Wonder.")
	log_game("The Overgrowth \"[name]\" completed its Wonder.")
	overmind?.update_readout()

/// The Heart has died: every living person inside the Spore Field earns a triumph.
/datum/overgrowth/proc/reward_heart_killers()
	// Typed, not "as anything": the list holds the Overmind too, which isn't living and gets nothing.
	for(var/mob/living/L in GLOB.alive_mob_list)
		if(!L.mind || L.stat == DEAD || (FACTION_OVERGROWTH in L.faction))
			continue
		if(in_field(get_turf(L)))
			L.mind.adjust_triumphs(OVERGROWTH_TRIUMPHS_HEART_KILL)

/// The highest stage reached, as triumphs for the Overmind's player. Nothing below Bloom 3.
/datum/overgrowth/proc/triumphs_earned()
	if(wonder_complete)
		return OVERGROWTH_TRIUMPHS_WONDER
	if(highest_bloom >= 4)
		return OVERGROWTH_TRIUMPHS_BLOOM_4
	if(highest_bloom >= 3)
		return OVERGROWTH_TRIUMPHS_BLOOM_3
	return 0

/// The result for the credits: a loss below Bloom 3, partial wins at Blooms 3 and 4, and the full win for a Wonder.
/datum/overgrowth/proc/result_text()
	// PLACEHOLDER: all of the result wording.
	var/fate = defeated ? "before its Heart was destroyed" : "and its Heart still beats"
	if(wonder_complete)
		return span_greentext("[name] grew its Wonder, [fate]. TRIUMPH!")
	if(highest_bloom >= 3)
		return span_greentext("[name] reached Bloom [highest_bloom], [fate]. A partial victory.")
	return span_redtext("[name] reached only Bloom [highest_bloom], [fate]. FAILURE.")
