// proc_prefs.ash -- the settings, and the reader they go through.
//
// They are all KoLmafia preferences, so they are set with `set` in the gCLI and
// are findable: `get proc` lists them. procIncludeNone also has a command of
// its own, `proc none on|off`, because it is the one a host changes by hand.
//
// THE DEFAULT LIVES IN THE READER, not in KoLmafia's defaults file. A defaults
// file is the installation's, not the repository's, so a default written there
// is one more thing to keep in step with an update -- and a preference that has
// never been set reads as the empty string, which the reader below has to
// handle anyway.

string procPref(string name, string fallback) {
	string set = get_property(name);
	return set == "" ? fallback : set;
}

// --- The settings -----------------------------------------------------------

// WHETHER SAYING ANYTHING MOVES THE NAME ON. Off by default, and deliberately:
// the first thing anybody does with a new install is see what it does, and the
// cost of finding that out is their own name looking wrong in front of a room.
boolean procOn() {
	return procPref("procRotate", "false").to_boolean();
}

// WHETHER THE PLAIN NAME IS ONE OF THE TURNS. On by default for a reason that
// will date: with one proclamation owned, excluding None leaves a cycle of one
// and nothing ever changes. Once there are two, turning it off is what stops
// the name going plain every other line.
boolean procIncludesNone() {
	return procPref("procIncludeNone", "true").to_boolean();
}

// WHETHER THE TRIGGER SAYS WHAT IT DECIDED. Off by default, because it is for
// finding something out rather than for running with: with it on, every line
// that reaches procTurn and is turned away gets a gCLI line of its own.
//
// It exists because procTurn has THREE ways to do nothing -- the name was not
// the host's, there was nothing to rotate between, or the switch itself failed
// -- and said nothing on any of them. From outside, a rotation that is not
// happening looks identical in all three cases, and the only evidence left is
// a preference that was never written. Two of those three were chased in turn,
// on a real install, before anybody thought to ask the code which one it had
// taken; this is so that question can be asked.
boolean procDebugOn() {
	return procPref("procDebug", "false").to_boolean();
}
