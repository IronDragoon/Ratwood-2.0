/// Anything an Overgrowth grows. It belongs to one Overgrowth and burns easily.
/obj/structure/overgrowth
	name = "fungal growth" // PLACEHOLDER
	desc = "A knot of pale fungus." // PLACEHOLDER
	icon = 'icons/roguetown/misc/foliage.dmi'
	icon_state = "mushroomcluster" // PLACEHOLDER sprite
	density = TRUE
	anchored = TRUE
	max_integrity = 100
	/// The Overgrowth this belongs to.
	var/datum/overgrowth/overgrowth
	var/withering = FALSE
	/// Whether the Mat under this has been destroyed, so it's slowly dying.
	var/unrooted = FALSE
	/// Whether this blocks the route to the Heart that the path rule keeps open.
	var/blocks_path = FALSE

/obj/structure/overgrowth/Initialize(mapload, datum/overgrowth/owner)
	. = ..()
	overgrowth = owner
	overgrowth?.structures += src

/obj/structure/overgrowth/Destroy()
	STOP_PROCESSING(SSobj, src)
	overgrowth?.structures -= src
	overgrowth = null
	return ..()

/obj/structure/overgrowth/take_damage(damage_amount, damage_type = BRUTE, damage_flag = "", sound_effect = TRUE, attack_dir, armor_penetration = 0, object_damage_multiplier = 1)
	if(damage_type == BURN || damage_flag == "fire")
		damage_amount *= OVERGROWTH_FIRE_DAMAGE_MULT
	return ..()

/// The Mat under this has been destroyed: it dies slowly unless Mat grows back beneath it.
/obj/structure/overgrowth/proc/lose_roots()
	if(unrooted || withering)
		return
	unrooted = TRUE
	START_PROCESSING(SSobj, src)

/obj/structure/overgrowth/process()
	if(!unrooted)
		return
	if(overgrowth?.owns_mat(get_turf(src)))
		unrooted = FALSE
		return
	take_damage(max_integrity * OVERGROWTH_UNROOTED_DECAY, BRUTE, "", FALSE)

/// Crumbles away at a random moment within the wither time.
/obj/structure/overgrowth/proc/wither()
	if(withering)
		return
	withering = TRUE
	addtimer(CALLBACK(src, PROC_REF(finish_wither)), rand(0, OVERGROWTH_WITHER_TIME))

/obj/structure/overgrowth/proc/finish_wither()
	visible_message(span_notice("[src] shrivels and crumbles away.")) // PLACEHOLDER
	qdel(src)

/// The structure an Overgrowth defends. Destroying it defeats the Overgrowth.
/obj/structure/overgrowth/heart
	name = "fungal heart" // PLACEHOLDER
	desc = "A swollen, pulsing knot of fungus. Spores drift from it with every throb." // PLACEHOLDER
	color = "#b08cc4" // PLACEHOLDER
	max_integrity = OVERGROWTH_HEART_BASE_INTEGRITY
	/// When the Heart last took damage, for its out-of-combat regeneration.
	var/last_damaged = 0
	/// The spore plume rising over the Heart.
	var/obj/effect/overgrowth_plume/plume

/obj/structure/overgrowth/heart/Initialize(mapload, datum/overgrowth/owner)
	. = ..()
	transform = matrix() * 1.5 // PLACEHOLDER: a scaled-up cluster stands in for the Heart's sprite
	plume = new(loc)
	update_bloom()
	START_PROCESSING(SSobj, src)

/obj/structure/overgrowth/heart/Destroy()
	STOP_PROCESSING(SSobj, src)
	QDEL_NULL(plume)
	var/datum/overgrowth/owner = overgrowth
	// Cleared here, not in heart_destroyed(), which skips an Overgrowth that's already defeated.
	if(owner?.heart == src)
		owner.heart = null
	. = ..()
	owner?.heart_destroyed()

/obj/structure/overgrowth/heart/take_damage(damage_amount, damage_type = BRUTE, damage_flag = "", sound_effect = TRUE, attack_dir, armor_penetration = 0, object_damage_multiplier = 1)
	. = ..()
	if(.)
		last_damaged = world.time

/**
 * Matches the Heart to its Overgrowth's Bloom.
 *
 * Its maximum integrity follows the Bloom. A rise is added as healing, not a jump to full health,
 * and the plume grows with it.
 */
/obj/structure/overgrowth/heart/proc/update_bloom()
	var/bloom = overgrowth?.bloom || 1
	var/new_max = OVERGROWTH_HEART_BASE_INTEGRITY + OVERGROWTH_HEART_INTEGRITY_PER_BLOOM * (bloom - 1)
	obj_integrity = clamp(obj_integrity + new_max - max_integrity, 1, new_max)
	max_integrity = new_max
	plume?.set_size(bloom)

/// A dormant Heart looks dull and its plume thins.
/obj/structure/overgrowth/heart/proc/update_dormant()
	// PLACEHOLDER: the dormant look.
	var/dormant = overgrowth?.dormant
	color = dormant ? "#7a6a82" : initial(color)
	if(plume)
		plume.alpha = dormant ? 60 : initial(plume.alpha)

/// The Heart is never left to wither for want of Mat; it has to be killed.
/obj/structure/overgrowth/heart/lose_roots()
	return

/obj/structure/overgrowth/heart/process()
	overgrowth?.heart_tick()
	if(obj_integrity < max_integrity && world.time >= last_damaged + OVERGROWTH_HEART_REGEN_DELAY)
		obj_integrity = min(obj_integrity + OVERGROWTH_HEART_REGEN, max_integrity)

/// The maze piece: a dense, opaque wall that is very slow to break.
/obj/structure/overgrowth/wall
	name = "fungal wall" // PLACEHOLDER
	desc = "A dense, rubbery wall of fungus, thick as a tree trunk." // PLACEHOLDER
	icon_state = "mushroomclusterunhappy" // PLACEHOLDER sprite
	color = "#6d5a7a" // PLACEHOLDER
	opacity = TRUE
	max_integrity = OVERGROWTH_WALL_INTEGRITY
	blocks_path = TRUE

/// A fixed growth that lashes everyone standing beside it.
/obj/structure/overgrowth/lasher
	name = "lasher" // PLACEHOLDER
	desc = "A coil of whip-like fungal tendrils, twitching at every footstep." // PLACEHOLDER
	icon_state = "mushroomcluster" // PLACEHOLDER sprite
	color = "#a0506a" // PLACEHOLDER
	max_integrity = OVERGROWTH_LASHER_INTEGRITY
	blocks_path = TRUE

/obj/structure/overgrowth/lasher/Initialize(mapload, datum/overgrowth/owner)
	. = ..()
	START_PROCESSING(SSobj, src)

/obj/structure/overgrowth/lasher/process()
	. = ..()
	if(!QDELETED(src))
		lash()

/// Strikes every living creature on the eight tiles around it, except through a corner of Walls.
/obj/structure/overgrowth/lasher/proc/lash()
	if(withering)
		return
	var/struck = FALSE
	for(var/mob/living/victim in orange(1, src))
		if(victim.stat == DEAD || (FACTION_OVERGROWTH in victim.faction))
			continue
		if(!isturf(victim.loc) || !Adjacent(victim))
			continue
		var/zone = pick(BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
		var/armor = victim.run_armor_check(zone, "slash", damage = OVERGROWTH_LASHER_DAMAGE)
		victim.apply_damage(OVERGROWTH_LASHER_DAMAGE, BRUTE, zone, armor)
		victim.visible_message(span_danger("[src] lashes [victim]!"), span_userdanger("[src] lashes me!")) // PLACEHOLDER
		struck = TRUE
	if(struck)
		playsound(src, "plantcross", 60, TRUE) // PLACEHOLDER sound

/**
 * A creeping growth gripping a closed door, window or other obstacle, breaking it a little each tick.
 *
 * Once nothing dense is left on its tile, it gives way to Mat. Townsfolk can scrape or burn it off,
 * which stops the damage; whatever it has already done stays done.
 */
/obj/structure/overgrowth/creeper
	name = "creeping fungus" // PLACEHOLDER
	desc = "Pale fungus has crept into every seam here, prising it apart." // PLACEHOLDER
	icon_state = "tinymushrooms" // PLACEHOLDER sprite
	color = "#c4a8d6" // PLACEHOLDER
	density = FALSE
	layer = ABOVE_MOB_LAYER // Above closed doors, so it can be clicked and hit.
	max_integrity = OVERGROWTH_CREEPER_INTEGRITY

/obj/structure/overgrowth/creeper/Initialize(mapload, datum/overgrowth/owner)
	. = ..()
	START_PROCESSING(SSobj, src)

/// It stands on the obstacle's tile, not on Mat, so it has no roots to lose.
/obj/structure/overgrowth/creeper/lose_roots()
	return

/obj/structure/overgrowth/creeper/process()
	if(withering)
		return
	var/turf/T = get_turf(src)
	var/list/obstacles = overgrowth_mat_obstacles(T)
	if(!length(obstacles))
		if(overgrowth && !overgrowth.defeated && overgrowth_ground_holds_mat(T))
			overgrowth.grow_mat(T)
		qdel(src)
		return
	var/obj/target = obstacles[1]
	target.take_damage(OVERGROWTH_CREEPER_DAMAGE, BRUTE, "", FALSE)

/**
 * A mushroom that sprouts far from the nest and feeds its Overgrowth while it lives.
 *
 * The Overmind can't see or reach it. Any hit, or a hand pulling it up, destroys it.
 */
/obj/structure/overgrowth/fruiting_body
	name = "fruiting body" // PLACEHOLDER
	desc = "A fat, pale mushroom, its cap dusted with spores. It looks as if it would burst at a touch." // PLACEHOLDER
	icon_state = "glowshroom1" // PLACEHOLDER sprite, borrowed from the kneestingers
	color = "#c9a6dd" // PLACEHOLDER
	density = FALSE
	layer = BELOW_OBJ_LAYER
	max_integrity = 1
	damage_deflection = 0
	blade_dulling = DULLING_CUT

/obj/structure/overgrowth/fruiting_body/Initialize(mapload, datum/overgrowth/owner)
	. = ..()
	overgrowth?.fruiting_bodies += src
	overgrowth?.overmind?.update_readout()

/obj/structure/overgrowth/fruiting_body/Destroy()
	var/datum/overgrowth/owner = overgrowth
	owner?.fruiting_bodies -= src
	. = ..()
	owner?.overmind?.update_readout()

/// It never stood on Mat, so it has no roots to lose.
/obj/structure/overgrowth/fruiting_body/lose_roots()
	return

/obj/structure/overgrowth/fruiting_body/attack_hand(mob/living/user)
	. = ..()
	if(.)
		return
	user.changeNext_move(CLICK_CD_MELEE)
	user.visible_message(span_warning("[user] tears [src] out of the ground."), span_notice("I tear [src] out of the ground.")) // PLACEHOLDER
	qdel(src)
	return TRUE

/**
 * The column of spores over a Heart, growing with each Bloom.
 *
 * It sits on a plane above the lighting, so it shows by night as well as day.
 */
/obj/effect/overgrowth_plume
	name = "spore plume" // PLACEHOLDER
	icon = 'icons/effects/96x96.dmi'
	icon_state = "smoke2" // PLACEHOLDER sprite
	color = "#c9a6dd" // PLACEHOLDER
	alpha = 150
	pixel_x = -32
	plane = ABOVE_LIGHTING_PLANE
	layer = 1 // Under the Overmind's fog, which shares this plane.
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/// Scales the plume for a Bloom, keeping its foot on the Heart.
/obj/effect/overgrowth_plume/proc/set_size(bloom)
	var/scale = GLOB.overgrowth_plume_scale[clamp(bloom, 1, length(GLOB.overgrowth_plume_scale))]
	var/matrix/M = matrix()
	M.Scale(scale)
	// Scaling works from the icon's centre, 48 px up; this lifts the bottom back to just above the Heart.
	M.Translate(0, 48 * scale - 32)
	animate(src, transform = M, time = 5 SECONDS)

/**
 * The Overgrowth's final work. Left alone for long enough, it blooms and wins the round.
 *
 * The town can destroy it while it grows, which loses the Biomass spent on it.
 */
/obj/structure/overgrowth/wonder
	name = "vast growth" // PLACEHOLDER
	desc = "A towering, swelling mass of fungus, swaying though there is no wind." // PLACEHOLDER
	icon_state = "mushroomcluster" // PLACEHOLDER sprite
	color = "#e0b0ff" // PLACEHOLDER
	max_integrity = OVERGROWTH_WONDER_INTEGRITY
	blocks_path = TRUE
	/// How long it has grown so far. It doesn't grow while the Heart is dormant.
	var/growth = 0
	/// When growth was last counted.
	var/last_growth_tick
	/// Whether it has finished growing.
	var/complete = FALSE
	/// The countdown warnings already given, as minutes left in text, each mapped to TRUE.
	var/list/warned = list()

/obj/structure/overgrowth/wonder/Initialize(mapload, datum/overgrowth/owner)
	. = ..()
	last_growth_tick = world.time
	transform = matrix() * 2 // PLACEHOLDER: a scaled-up cluster stands in for the Wonder's sprite
	START_PROCESSING(SSobj, src)

/obj/structure/overgrowth/wonder/Destroy()
	var/datum/overgrowth/owner = overgrowth
	var/is_current = owner?.wonder == src
	. = ..()
	if(!is_current)
		return
	if(complete)
		owner.wonder = null // A grown Wonder's win stands; losing the structure afterwards changes nothing.
	else
		owner.wonder_destroyed()

/obj/structure/overgrowth/wonder/process()
	. = ..()
	if(QDELETED(src) || withering || complete || !overgrowth)
		return
	if(!overgrowth.dormant)
		growth += world.time - last_growth_tick
	last_growth_tick = world.time
	var/left = time_left()
	if(left <= 0)
		complete = TRUE
		overgrowth.complete_wonder()
		return
	// Warn at the smallest mark the time left is under, and count every larger mark as passed with it.
	var/mark
	for(var/minutes in list(1, 5, 10))
		if(left <= minutes MINUTES)
			mark = minutes
			break
	if(!mark || warned["[mark]"])
		return
	for(var/minutes in list(1, 5, 10))
		if(minutes >= mark)
			warned["[minutes]"] = TRUE
	// PLACEHOLDER: the countdown warnings.
	overgrowth.tell_town(span_danger("[overgrowth.name]'s vast growth swells. It will bloom within [mark] minute\s."))

/// How long until it blooms.
/obj/structure/overgrowth/wonder/proc/time_left()
	return max(OVERGROWTH_WONDER_GROW_TIME - growth, 0)
