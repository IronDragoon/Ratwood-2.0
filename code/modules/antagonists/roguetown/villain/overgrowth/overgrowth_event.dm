/// Every Overgrowth spawn site on the map.
GLOBAL_LIST_EMPTY(overgrowth_sites)

/**
 * A place an Overgrowth can take root, placed by mappers well away from town.
 *
 * Its name is what the player sees when choosing, such as "Marsh east of the mill". A map with none
 * of these never rolls the Overgrowth event.
 */
/obj/effect/landmark/overgrowth_site
	name = "Overgrowth site"
	icon_state = "x4"

/obj/effect/landmark/overgrowth_site/Initialize(mapload)
	. = ..()
	GLOB.overgrowth_sites += src

/obj/effect/landmark/overgrowth_site/Destroy()
	GLOB.overgrowth_sites -= src
	return ..()

/// Asks ghosts who wants to be the Overgrowth, then lets the first willing one pick a site and take root there.
/proc/run_overgrowth_event()
	if(!length(GLOB.overgrowth_sites))
		message_admins("The Overgrowth event could not run: this map has no Overgrowth sites.")
		return
	// PLACEHOLDER: poll wording.
	var/list/candidates = pollGhostCandidates("Do you want to play as an Overgrowth, a spreading fungus with a Heart to defend?", ROLE_OVERGROWTH, null, ROLE_OVERGROWTH, OVERGROWTH_POLL_TIME, POLL_IGNORE_OVERGROWTH)
	for(var/mob/candidate as anything in shuffle(candidates))
		if(!candidate.client)
			continue
		var/turf/site = choose_overgrowth_site(candidate)
		if(!site || !candidate.client)
			continue
		var/datum/overgrowth/overgrowth = spawn_overgrowth(site, candidate)
		if(overgrowth)
			message_admins("An Overgrowth has taken root at [ADMIN_VERBOSEJMP(site)].")
			log_game("An Overgrowth took root at [AREACOORD(site)].")
			return
	message_admins("The Overgrowth event found no willing player.")

/**
 * Offers a player a few random sites by name, and returns the turf they chose.
 *
 * If they don't answer in time, one of the offered sites is picked for them.
 */
/proc/choose_overgrowth_site(mob/player)
	var/list/sites = list()
	for(var/obj/effect/landmark/overgrowth_site/site as anything in GLOB.overgrowth_sites)
		if(isopenturf(site.loc) && !istransparentturf(site.loc))
			sites += site
	if(!length(sites))
		return
	var/list/offered = list()
	for(var/i in 1 to min(OVERGROWTH_SITES_OFFERED, length(sites)))
		var/obj/effect/landmark/overgrowth_site/site = pick_n_take(sites)
		var/label = site.name
		var/copy = 2
		while(offered[label])
			label = "[site.name] ([copy++])"
		offered[label] = site
	// PLACEHOLDER: prompt wording.
	var/choice = tgui_input_list(player, "Where will your Heart take root?", "Overgrowth", offered, timeout = OVERGROWTH_SITE_CHOICE_TIME)
	var/obj/effect/landmark/overgrowth_site/chosen = offered[choice] || offered[pick(offered)]
	return get_turf(chosen)
