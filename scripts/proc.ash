// proc.ash -- the gCLI command.
//
//   proc              what you own, which one is active, and whether rotation is on
//   proc next         move it on by hand, and say why if it could not
//   proc on | proc off   turn the rotation on or off
//
// Install puts this in scripts/, so KoLmafia takes `proc ...` as a call to it
// with the rest of the line as the argument.
//
// THE REASONS ARE PRINTED HERE AND NOWHERE ELSE. procTurn() -- the one a
// trigger calls -- deliberately says nothing at all, because it runs behind
// whatever noticed you spoke and a printed line would arrive detached from
// anything you did. This command is where somebody is looking, so this is where
// a failure is worth a sentence.

import <proc_name.ash>

// THE LIST IS REFETCHED, NOT READ FROM THE CACHE. Somebody typing `proc` is
// usually asking because something looked wrong, and the cache is the most
// likely thing to be wrong -- a proclamation bought since the last fetch is
// missing from it. So the reply is whatever charsheet.php says now, which also
// refills the cache for the rotation.
void procCliList() {
	procForget();
	proc_name [int] owned = procOwned();
	if (count(owned) == 0) {
		print("proc: could not read the proclamation list -- are you logged in?", "red");
		return;
	}
	foreach i, row in owned {
		print("  " + row.which + "  "
			// None is the row with no name. Printed as words rather than as an
			// empty column, because a blank line in a list reads as a fault.
			+ (row.name == "" ? "(the plain name)" : row.name)
			+ (row.blurb == "" ? "" : " -- " + row.blurb)
			+ (row.active ? "   <-- active" : ""),
			row.active ? "green" : "black");
	}
	// THE TWO SETTINGS WITH THE LIST, because what the list means depends on
	// them: somebody looking at four proclamations wants to know whether the
	// rotation is even on, and whether the plain name is one of the turns.
	int turns = count(procCycle());
	print("proc: rotation is " + (procOn() ? "ON" : "off")
		+ ", the plain name is "
		+ (procIncludesNone() ? "in the cycle" : "out of the cycle")
		+ ", so there "
		+ (turns == 1 ? "is 1 turn" : "are " + turns + " turns") + " in it",
		procOn() && turns < 2 ? "red" : "olive");
	// A ROTATION THAT CANNOT ROTATE IS WORTH SAYING ONCE, here, where somebody
	// is looking.
	if (procOn() && turns < 2) {
		print("proc: nothing to rotate between -- own another proclamation, or"
			+ " put the plain name in the cycle (procIncludeNone)", "red");
	}
}

// VARARGS, so that a bare `proc` is a legal call. With `void main(string rest)`
// KoLmafia has no value for the parameter, asks for one with a modal dialog,
// and every gCLI command typed behind it queues up until somebody notices --
// measured here, by typing `proc` at a client with this script installed.
//
// ONE WORD HOLDS THE WHOLE ARGUMENT. KoLmafia hands a script its arguments as a
// single string unless the call is parenthesised (CallScriptCommand: "Without
// parentheses, the parameters are a single string"), so count(words) is 1 for
// `proc next` and 0 for a bare `proc`, and words[0] is everything that was
// typed after the command. Nothing here needs splitting it -- every verb below
// is one word, and anything longer falls through to the last line, which says
// what it did not understand.
void main(string ... words) {
	string rest = count(words) > 0 ? words[0] : "";
	string asked = rest.to_lower_case();
	switch (asked) {
	case "":
		procCliList();
		return;
	case "next":
		proc_switch went = procNext();
		if (!went.ok) {
			print("proc: " + (went.why == "" ? "did nothing" : went.why), "red");
			return;
		}
		print("proc: now wearing "
			+ (went.name == "" ? "the plain name" : went.name)
			+ " (" + went.which + ")", "green");
		return;
	case "on":
	case "off":
		set_property("procRotate", asked == "on" ? "true" : "false");
		print("proc: rotation is " + (asked == "on" ? "ON" : "off"), "olive");
		// ON WITH NOTHING TO ROTATE BETWEEN IS THE ONE CASE WORTH CHECKING
		// IMMEDIATELY, since the feature then does nothing and says nothing,
		// and it has just been told to start.
		if (asked == "on" && count(procCycle()) < 2) {
			print("proc: but there is nothing to rotate between -- `proc` says why", "red");
		}
		return;
	}
	print("proc: don't know \"" + rest + "\". Try `proc`, `proc next`"
		+ " or `proc on|off`.", "red");
}
