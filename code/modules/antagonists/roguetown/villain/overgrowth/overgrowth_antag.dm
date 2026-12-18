/// The player controlling an Overgrowth, as its Overmind.
/datum/antagonist/overgrowth
	name = "Overgrowth" // PLACEHOLDER
	roundend_category = "Overgrowth"
	antagpanel_category = "Overgrowth"
	// Spawned with its own nest through spawn_overgrowth(), never added to an existing mob.
	show_in_antagpanel = FALSE
	// The grading and credits line come in ticket 07; until then the default "was successful" report would be wrong.
	show_in_roundend = FALSE
	rogue_enabled = TRUE
	/// The Overgrowth this player controls.
	var/datum/overgrowth/overgrowth

/datum/antagonist/overgrowth/on_gain()
	var/mob/camera/overmind/overmind = owner.current
	if(istype(overmind))
		overgrowth = overmind.overgrowth
	. = ..()
	if(!silent)
		greet()

/datum/antagonist/overgrowth/greet()
	// PLACEHOLDER: all of this text is for the user to write.
	to_chat(owner.current, span_userdanger("I am the Overgrowth."))
	to_chat(owner.current, span_notice("I am a spreading fungus with no body, only a Heart to protect. If the Heart dies, so do I."))
	to_chat(owner.current, span_notice("I can move only through my Spore Field, the ground my Mat covers and the air just past it. Anyone standing in it hears me when I speak."))
	to_chat(owner.current, span_notice("Biomass gathers over time. I will spend it to spread and to grow."))
