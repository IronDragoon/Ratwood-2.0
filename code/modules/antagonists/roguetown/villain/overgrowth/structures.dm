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

/obj/structure/overgrowth/Initialize(mapload, datum/overgrowth/owner)
	. = ..()
	overgrowth = owner
	overgrowth?.structures += src

/obj/structure/overgrowth/Destroy()
	overgrowth?.structures -= src
	overgrowth = null
	return ..()

/obj/structure/overgrowth/take_damage(damage_amount, damage_type = BRUTE, damage_flag = "", sound_effect = TRUE, attack_dir, armor_penetration = 0, object_damage_multiplier = 1)
	if(damage_type == BURN || damage_flag == "fire")
		damage_amount *= OVERGROWTH_FIRE_DAMAGE_MULT
	return ..()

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

/obj/structure/overgrowth/heart/Initialize(mapload, datum/overgrowth/owner)
	. = ..()
	transform = matrix() * 1.5 // PLACEHOLDER: a scaled-up cluster stands in for the Heart's sprite
	START_PROCESSING(SSobj, src)

/obj/structure/overgrowth/heart/Destroy()
	STOP_PROCESSING(SSobj, src)
	var/datum/overgrowth/owner = overgrowth
	. = ..()
	owner?.heart_destroyed()

/obj/structure/overgrowth/heart/take_damage(damage_amount, damage_type = BRUTE, damage_flag = "", sound_effect = TRUE, attack_dir, armor_penetration = 0, object_damage_multiplier = 1)
	. = ..()
	if(.)
		last_damaged = world.time

/obj/structure/overgrowth/heart/process()
	overgrowth?.heart_tick()
	if(obj_integrity < max_integrity && world.time >= last_damaged + OVERGROWTH_HEART_REGEN_DELAY)
		obj_integrity = min(obj_integrity + OVERGROWTH_HEART_REGEN, max_integrity)
