/// The storyteller event: a ghost who opts in takes root as an Overgrowth, partway into the round.
/datum/round_event_control/antagonist/solo/overgrowth
	name = "Overgrowth"
	// USER DECISION: tags and weight are placeholders until chosen.
	tags = list(
		TAG_COMBAT,
		TAG_NATURE,
		TAG_VILLIAN,
	)
	roundstart = FALSE
	antag_flag = ROLE_OVERGROWTH
	antag_datum = /datum/antagonist/overgrowth
	shared_occurence_type = SHARED_HIGH_THREAT
	base_antags = 1
	maximum_antags = 1
	weight = 3
	max_occurrences = 1
	earliest_start = OVERGROWTH_EVENT_EARLIEST
	typepath = /datum/round_event/overgrowth
	restricted_roles = DEFAULT_ANTAG_BLACKLISTED_ROLES
	/// No Overgrowth starts after this much of the round has passed.
	var/latest_start = OVERGROWTH_EVENT_LATEST

/datum/round_event_control/antagonist/solo/overgrowth/canSpawnEvent(players_amt, gamemode, fake_check)
	. = ..()
	if(!.)
		return
	if(world.time - SSticker.round_start_time > latest_start)
		return FALSE
	// Maps without sites never get one.
	if(!length(GLOB.overgrowth_sites))
		return FALSE

/// Ghosts and lobby players who opted in, rather than the living.
/datum/round_event_control/antagonist/solo/overgrowth/get_candidates()
	. = list()
	for(var/mob/M as anything in GLOB.player_list)
		if(!isobserver(M) && !isnewplayer(M))
			continue
		if(!M.client?.prefs || !(ROLE_OVERGROWTH in M.client.prefs.be_special))
			continue
		if(is_banned_from(M.ckey, list(ROLE_OVERGROWTH, ROLE_SYNDICATE)))
			continue
		. += M

/datum/round_event/overgrowth
	fakeable = FALSE

/datum/round_event/overgrowth/start()
	INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(run_overgrowth_event))
