// proc.ash -- the gCLI command.
//
//   proc                 what you own, which one is active, and the settings
//   proc next            move it on by hand, and say why if it could not
//   proc on | proc off   turn the rotation on or off
//   proc none            whether the plain name is one of the turns
//   proc none on | off   put the plain name in the cycle, or leave it out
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

// WHETHER THE PLAIN NAME IS ONE OF THE TURNS, read and written in words.
//
// THE SETTING EXISTED BEFORE THIS COMMAND DID and was reachable only as
// `set procIncludeNone = false`, which is two things nobody should have to
// know: the preference's name, and which way round `true` means. Said in
// words, "the plain name is in the cycle" needs neither.
//
// ANSWERS false ON A WORD IT DOES NOT KNOW rather than printing its own
// complaint, so that `proc none sideways` gets the same one sentence as every
// other thing this command does not understand, written in one place.
boolean procCliNone(string arg) {
	if (arg != "" && arg != "on" && arg != "off") return false;

	if (arg != "") set_property("procIncludeNone", arg == "on" ? "true" : "false");

	print("proc: the plain name is "
		+ (procIncludesNone() ? "IN the cycle" : "OUT of the cycle")
		+ (arg == "" ? " -- `proc none on` puts it in, `proc none off` leaves"
			+ " it out" : ""),
		"olive");

	// LEAVING IT OUT CAN EMPTY THE CYCLE, which is the whole reason this is
	// worth a command of its own rather than a line in a settings table: with
	// one proclamation owned, taking the plain name out leaves a cycle of one
	// and the rotation silently stops. Said here, at the moment it happens,
	// where `proc` would only say it next time somebody asked.
	if (!procIncludesNone() && count(procCycle()) < 2) {
		print("proc: but that leaves nothing to rotate between -- put it back"
			+ " with `proc none on`, or own another proclamation", "red");
	}
	return true;
}

// THE WHOLE ARGUMENT ARRIVES AS ONE STRING, so a two-word verb is split here.
//
// KoLmafia hands a script its arguments as a single string unless the call is
// parenthesised (CallScriptCommand: "Without parentheses, the parameters are a
// single string"), so `proc none off` reaches main() as the one word
// "none off" with nothing having split it.
//
// SPLIT ON RUNS OF WHITESPACE, AND THE EMPTY PIECES DROPPED. Java's split
// leaves a leading empty piece when the string starts with the separator,
// which a line typed with a space after the command does, and `proc  none`
// typed with two spaces would otherwise yield an empty verb.
string [int] procWords(string rest) {
	string [int] out;
	foreach i, part in rest.to_lower_case().split_string("\\s+") {
		if (part == "") continue;
		out[count(out)] = part;
	}
	return out;
}

// VARARGS, so that a bare `proc` is a legal call. With `void main(string rest)`
// KoLmafia has no value for the parameter, asks for one with a modal dialog,
// and every gCLI command typed behind it queues up until somebody notices --
// measured here, by typing `proc` at a client with this script installed.
//
// ONE WORD HOLDS THE WHOLE ARGUMENT -- see procWords() above, which is where
// it is taken apart. count(words) is 1 for `proc next` and 0 for a bare
// `proc`, and words[0] is everything that was typed after the command.
void main(string ... words) {
	string rest = count(words) > 0 ? words[0] : "";
	string [int] said = procWords(rest);
	string verb = count(said) > 0 ? said[0] : "";
	string arg = count(said) > 1 ? said[1] : "";

	// WORDS NOBODY ASKED FOR ARE A FAILURE, NOT SOMETHING TO IGNORE. `none` is
	// the only verb here that takes a word after it, and none of them takes
	// two; anything else typed falls through to the last line, which says what
	// it did not understand. A command that quietly drops the end of what was
	// typed is one that does something other than what it was told to, and says
	// it did.
	boolean extra = count(said) > 2 || (arg != "" && verb != "none");

	if (!extra) {
		switch (verb) {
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
			set_property("procRotate", verb == "on" ? "true" : "false");
			print("proc: rotation is " + (verb == "on" ? "ON" : "off"), "olive");
			// ON WITH NOTHING TO ROTATE BETWEEN IS THE ONE CASE WORTH CHECKING
			// IMMEDIATELY, since the feature then does nothing and says nothing,
			// and it has just been told to start.
			if (verb == "on" && count(procCycle()) < 2) {
				print("proc: but there is nothing to rotate between -- `proc` says why", "red");
			}
			return;
		case "none":
			if (procCliNone(arg)) return;
			break;
		}
	}
	print("proc: don't know \"" + rest + "\". Try `proc`, `proc next`,"
		+ " `proc on|off` or `proc none on|off`.", "red");
}
