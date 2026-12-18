/// One of the Overmind's build buttons. Picking it decides what the Overmind's clicks do.
/datum/action/overgrowth_mode
	name = "Spread Mat" // PLACEHOLDER
	desc = "Clicks spread Mat onto ground beside my Mat. Costs 5 Biomass a tile." // PLACEHOLDER
	button_icon = 'icons/turf/roguefloor.dmi' // PLACEHOLDER icon
	button_icon_state = "mud1"
	/// The OVERGROWTH_MODE_* this button picks.
	var/mode = OVERGROWTH_MODE_MAT

/datum/action/overgrowth_mode/Trigger(trigger_flags)
	. = ..()
	if(!.)
		return
	var/mob/camera/overmind/overmind = owner
	if(istype(overmind))
		overmind.set_build_mode(mode)

/datum/action/overgrowth_mode/wall
	name = "Grow Wall" // PLACEHOLDER
	desc = "Clicks grow a Wall on my Mat. Costs 25 Biomass. I must always leave a way in to my Heart." // PLACEHOLDER
	button_icon = 'icons/roguetown/misc/foliage.dmi' // PLACEHOLDER icon
	button_icon_state = "mushroomclusterunhappy"
	mode = OVERGROWTH_MODE_WALL

/datum/action/overgrowth_mode/lasher
	name = "Grow Lasher" // PLACEHOLDER
	desc = "Clicks grow a Lasher on my Mat, which strikes anyone beside it. Costs 60 Biomass." // PLACEHOLDER
	button_icon = 'icons/roguetown/misc/foliage.dmi' // PLACEHOLDER icon
	button_icon_state = "mushroomcluster"
	mode = OVERGROWTH_MODE_LASHER

/// Unlocked at the last Bloom: the Overgrowth's final work.
/datum/action/overgrowth_mode/wonder
	name = "Grow Wonder" // PLACEHOLDER
	desc = "Clicks start my Wonder on my Mat, at my final Bloom. Costs 1500 Biomass and takes 15 minutes to bloom. The whole town will know." // PLACEHOLDER
	button_icon = 'icons/roguetown/misc/foliage.dmi' // PLACEHOLDER icon
	button_icon_state = "mushroomcluster"
	mode = OVERGROWTH_MODE_WONDER

/datum/action/overgrowth_mode/wonder/IsAvailable()
	. = ..()
	if(!.)
		return
	var/mob/camera/overmind/overmind = owner
	var/datum/overgrowth/overgrowth = overmind?.overgrowth
	return overgrowth && overgrowth.bloom >= OVERGROWTH_MAX_BLOOM && !overgrowth.wonder && !overgrowth.wonder_complete && world.time >= overgrowth.wonder_cooldown_until

/datum/action/overgrowth_mode/mend
	name = "Mend" // PLACEHOLDER
	desc = "Clicks mend my damaged growths. Each Biomass restores 10 integrity." // PLACEHOLDER
	mode = OVERGROWTH_MODE_MEND

/// Buys the next Bloom. It can be pressed only once enough time has passed in the current Bloom.
/datum/action/overgrowth_bloom
	name = "Bloom" // PLACEHOLDER
	desc = "Spend Biomass to Bloom: my Heart grows tougher, my income and reach grow, and more Fruiting Bodies sprout. The town will sense it." // PLACEHOLDER
	button_icon = 'icons/roguetown/misc/foliage.dmi' // PLACEHOLDER icon
	button_icon_state = "glowshroom1"

/datum/action/overgrowth_bloom/IsAvailable()
	. = ..()
	if(!.)
		return
	var/mob/camera/overmind/overmind = owner
	return istype(overmind) && overmind.overgrowth && !overmind.overgrowth.defeated && overmind.overgrowth.bloom_wait_left() <= 0

/datum/action/overgrowth_bloom/Trigger(trigger_flags)
	. = ..()
	if(!.)
		return
	var/mob/camera/overmind/overmind = owner
	overmind.overgrowth.try_bloom(overmind)
