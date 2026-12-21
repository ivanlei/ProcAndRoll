// proc_prefs.ash -- the two settings, and the reader they go through.
//
// Both are KoLmafia preferences, so they are set with `set` in the gCLI and are
// findable: `get proc` lists them.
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

// --- The two settings -----------------------------------------------------------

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
