// proc_name.ash -- the host's name decoration, and moving it on.
//
// A PROCLAMATION decorates a player's name in chat and on their character
// sheet. A player can own several and switches between them from a cog beside
// their name on charsheet.php. This rotates them, so a host who says several
// lines in an evening does not say all of them wearing the same one.
//
// EVERYTHING HERE WAS READ OFF A REAL CHARACTER SHEET, not inferred from the
// wiki, which had nothing on the item at all:
//
//   THE SWITCH IS ONE POST. charsheet.php, action=namecgi, whichcgi=<n>, and
//   the session password. Measured: set 0, read back 0, set 1, read back 1.
//
//   THE SAME PAGE IS THE CATALOGUE. A plain GET renders one radio per
//   proclamation owned plus None, as
//   <input type="radio" name="whichcgi" value="N" id="ncgiN" [checked]>, with
//   the name and its blurb in the <label> beside it. So nothing here holds a
//   list of proclamations: one bought tomorrow turns up by itself, and a
//   catalogue written into this file would be wrong the day it was written.
//
//   whichcgi IS THE PROCLAMATION'S OWN ID, not a position in the list. KoL
//   generates its CSS class from the same number -- Fiery is `ncgi1` and
//   whichcgi=1 -- so the ids do not shift when another is added. Even so,
//   nothing below assumes the numbers are contiguous or that 1 is anything in
//   particular; the list says what exists and the list is what is walked.
//
// AND charsheet.php IS NOT A CHAT REQUEST, which is the only reason any of
// this can be done from a script at all. GenericRequest.shouldIgnore() refuses
// submitnewchat.php and newchatmessages.php and nothing else. So the whole
// business of a script being unable to post chat -- which is why anything that
// SPEAKS in KoL has to hand its lines to a browser -- has no bearing here.
// visit_url() posts this happily, and that is what makes a rotator possible at
// all.

import <proc_prefs.ash>

// One row of the cog's popup: a proclamation the host owns, or None.
record proc_name {
	int which;      // the whichcgi value, which is the proclamation's own id
	string name;    // "Fiery", or "" for None
	string blurb;   // "This name is on fire."
	boolean active; // the radio KoL rendered as checked
};

// What a switch did, or did not do: enough for a caller to report a failure
// in the caller's own words rather than have this file print one.
record proc_switch {
	boolean ok;
	string why;   // why not, when nothing moved
	int which;    // what is active now
	string name;  // and what it is called
};

string PROC_LIST_PREF = "_procList";
string PROC_LAST_PREF = "_procLast";

// --- Reading the cog's popup -------------------------------------------------

// THE RADIOS, IN THE ORDER THE PAGE PUT THEM IN, which is ascending whichcgi
// and is also the order the cycle walks. KoL writes the list; this does not
// sort it.
//
// A PAGE THAT PARSES TO NOTHING IS A FAILURE, NOT AN EMPTY LIST. charsheet.php
// always has at least the None radio for anybody who owns a proclamation, and
// an empty answer means the fetch failed, the player is logged out, or KoL
// changed the markup. Switching to "the first of nothing" on the strength of
// that is how a script sets something nobody asked for, so every caller below
// checks the count before it acts.
proc_name [int] procParse(string page) {
	proc_name [int] out;
	if (page == "") return out;

	// The whole radio, then its label, in one pass. The label is matched
	// separately below rather than in this pattern, because the markup between
	// the two carries a <style> block and a nest of spans for the decoration
	// itself -- a single pattern spanning both would have to be greedy across
	// all of it and would match the NEXT row's label on the last iteration.
	matcher rows = create_matcher(
		"name=\"whichcgi\" value=\"(\\d+)\" id=\"ncgi(\\d+)\"([^>]*)>", page);
	while (rows.find()) {
		proc_name row;
		row.which = rows.group(1).to_int();
		row.active = rows.group(3).contains_text("checked");

		// The name and the blurb, from the <label> that follows this radio.
		// KoL writes None as a grey <small> with no bold name, and a real one
		// as "<b>Fiery</b>: This name is on fire." -- so an absent name is how
		// None is told apart, and not by its number being zero.
		//
		// CUT TO THE NEXT RADIO FIRST, so the pattern below cannot reach past
		// this row into the following one's label. A matcher over the
		// remainder rather than an offset into the page, because ASH's find()
		// takes a matcher and nothing else -- Java's find(int) is not exposed.
		string rest = page.substring(rows.end());
		matcher next = create_matcher("name=\"whichcgi\" value=\"\\d+\"", rest);
		string label = next.find() ? rest.substring(0, next.start()) : rest;

		matcher named = create_matcher("<small[^>]*><b>([^<]*)</b>:\\s*([^<]*)</small>", label);
		if (named.find()) {
			row.name = named.group(1);
			row.blurb = named.group(2);
		}
		out[count(out)] = row;
	}
	return out;
}

// What the host owns, from KoL.
//
// A FETCH, SO NOT ON THE PATH OF A SPOKEN LINE. procOwned() below is
// what the hook uses; this is what fills it.
proc_name [int] procFetch() {
	return procParse(visit_url("charsheet.php"));
}

// --- Keeping the list between lines -------------------------------------------

// THE LIST IS CACHED, because the alternative is a page fetch every time the
// host says anything. A proclamation is bought once and then owned forever, so
// the list is as close to constant as anything in this script -- and the
// underscore prefix means KoLmafia drops it at rollover, which is a cheap
// enough refresh for something that changes at the rate of a purchase.
//
// Stored as "which:name|which:name", not JSON: nothing outside this file reads
// it, so a format with a parser is a parser nobody needs.
string procPack(proc_name [int] rows) {
	buffer out;
	foreach i, row in rows {
		if (out.length() > 0) out.append("|");
		// The blurb is not kept. It is shown by the gCLI row and the console
		// from a fresh fetch; caching it would mean carrying KoL's prose in a
		// preference for no reader.
		out.append(row.which + ":" + row.name);
	}
	return out.to_string();
}

proc_name [int] procUnpack(string packed) {
	proc_name [int] out;
	if (packed == "") return out;
	foreach i, part in packed.split_string("\\|") {
		if (part == "") continue;
		int at = part.index_of(":");
		if (at < 0) continue;
		proc_name row;
		string which = part.substring(0, at);
		// A packed list that does not parse is treated as no list at all, so
		// the next caller refetches. Half a list is worse than none: the cycle
		// would walk the half it could read and never reach the rest.
		//
		// CLEARED, NOT JUST RETURNED. The first version of this returned `out`
		// as it stood, which is the rows read BEFORE the bad one -- so a field
		// whose second entry was broken handed back a confident list of one
		// and the cache was never refetched. tests/proc_name.test.ash
		// caught it.
		if (!which.is_integer()) {
			clear(out);
			return out;
		}
		row.which = which.to_int();
		row.name = part.substring(at + 1);
		out[count(out)] = row;
	}
	return out;
}

// The list, from the cache when it has one and from KoL when it does not.
proc_name [int] procOwned() {
	proc_name [int] cached = procUnpack(get_property(PROC_LIST_PREF));
	if (count(cached) > 0) return cached;
	proc_name [int] fresh = procFetch();
	// ONLY A LIST WORTH HAVING IS STORED. Caching an empty answer would turn
	// one failed fetch into a feature that stays broken until rollover.
	if (count(fresh) > 0) set_property(PROC_LIST_PREF, procPack(fresh));
	return fresh;
}

void procForget() {
	set_property(PROC_LIST_PREF, "");
}

// --- Which ones the cycle is allowed to use -----------------------------------

// Both settings are read from proc_prefs.ash, where every other one in this
// script lives: procOn() and procIncludesNone().
//
// THE LIST AND THE POSITION COME IN AS ARGUMENTS, and the preference-reading
// wrappers are the two one-liners below them, and the reason for the split is
// testability: a KoLmafia with nobody logged in has no preferences at all --
// set_property does nothing and get_property answers "" -- so a cycle that read
// them itself could not be tested anywhere but in a live client, in front of
// the room.
proc_name [int] procEligible(proc_name [int] owned, boolean none) {
	proc_name [int] out;
	foreach i, row in owned {
		// None is the row with no name, not the row numbered zero -- see
		// procParse(). A future None at some other number still reads
		// as None, and a future proclamation numbered 0 would not.
		if (!none && row.name == "") continue;
		out[count(out)] = row;
	}
	return out;
}

proc_name [int] procCycle() {
	return procEligible(procOwned(), procIncludesNone());
}

// HOW MANY TURNS THE CYCLE HAS, FROM THE CACHE ALONE AND NEVER FROM KoL.
//
// procCycle() above will fetch charsheet.php when the cache is empty,
// which is right for the gCLI and for a rotation about to happen, and quite
// wrong for the console -- which asks for the whole of the game's state every
// three seconds. A page poll must never become a page fetch.
//
// SO AN EMPTY CACHE ANSWERS -1, "not known", rather than 0, "nothing to
// rotate between". The console draws a warning off this and a warning about
// something unknown is worse than none.
int procTurnsCached() {
	proc_name [int] cached = procUnpack(get_property(PROC_LIST_PREF));
	if (count(cached) == 0) return -1;
	return count(procEligible(cached, procIncludesNone()));
}

// --- Moving it on --------------------------------------------------------------

// THE SWITCH, AND THEN THE PROOF. KoL answers the POST with the character
// sheet, so the radio it renders as checked is the switch's own receipt --
// which is why this reads it rather than taking a 200 for an answer. A page
// that answers "fine" and did nothing is the failure that looks like success,
// and a 200 from KoL is not evidence that anything changed.
proc_switch procSet(int which) {
	proc_switch out;
	out.which = -1;

	string page = visit_url("charsheet.php?action=namecgi&whichcgi=" + which
		+ "&pwd=" + my_hash(), true);
	if (page == "") {
		out.why = "KoL said nothing back";
		return out;
	}

	proc_name [int] now = procParse(page);
	if (count(now) == 0) {
		out.why = "could not read the proclamation list back";
		return out;
	}

	foreach i, row in now {
		if (!row.active) continue;
		out.which = row.which;
		out.name = row.name;
	}
	if (out.which != which) {
		out.why = "asked for " + which + ", KoL kept "
			+ (out.which < 0 ? "nothing" : out.which.to_string());
		return out;
	}

	// THE ANSWER IS ALSO A FRESH CATALOGUE, so the cache is refreshed from it
	// rather than left to drift. A proclamation bought since the cache was
	// filled turns up here without anybody asking for a refresh.
	set_property(PROC_LIST_PREF, procPack(now));
	set_property(PROC_LAST_PREF, which.to_string());
	out.ok = true;
	return out;
}

// WHERE THE CYCLE STANDS, and what comes after it.
//
// OFF THE RECORDED LAST RATHER THAN OFF WHAT IS ACTIVE NOW. Reading the active
// one would mean a page fetch before every line, and would also hand the cycle
// to anything else that changes the setting -- the cog itself, another script
// -- so a host who picked one by hand would find the rotation starting over
// from wherever they landed. The recorded position is this feature's own.
int procStep(proc_name [int] cycle, string last) {
	// FEWER THAN TWO IS NOT A CYCLE. One proclamation owned with None left
	// out, or a list that could not be read at all, both land here, and in
	// neither case is there a next one to move to.
	if (count(cycle) < 2) return -1;

	int at = -1;
	if (last.is_integer()) {
		foreach i, row in cycle {
			if (row.which == last.to_int()) at = i;
		}
	}
	// AN UNKNOWN POSITION STARTS AT THE TOP rather than erroring: a cleared
	// preference, a first run, a value KoLmafia never stored because nobody
	// was logged in, or a proclamation dropped from the cycle by the None
	// setting changing -- all land here, and in every one of them the right
	// thing is to carry on from the beginning.
	return cycle[(at + 1) % count(cycle)].which;
}

int procNextWhich() {
	return procStep(procCycle(), get_property(PROC_LAST_PREF));
}

proc_switch procNext() {
	proc_switch out;
	out.which = -1;
	int next = procNextWhich();
	if (next < 0) {
		// NOT AN ERROR. One proclamation owned with None excluded is a cycle of
		// one, which is a setting the host chose and not a fault to report at
		// them every time they speak.
		out.why = count(procOwned()) == 0
			? "could not read the proclamation list"
			: "nothing to rotate between";
		return out;
	}
	return procSet(next);
}

// --- Who said it -----------------------------------------------------------------

// THE SENDER ARRIVES AS MARKUP WHEN THE NAME IS DECORATED, which is this
// feature's own doing and very nearly shipped as a bug in it.
//
// KoLmafia hands a chatbot script the sender as KoL wrote it, and KoL writes a
// decorated name as markup -- `<span data-pname="X"><span class="ncgi1c">X
// </span></span>` -- so the moment the rotation puts a proclamation ON, the
// host's own name stops comparing equal to my_name(), procTurn()
// returns, and the rotation moves exactly once and then never again. A plain
// name arrives plain, so the first switch works and the second does not, which
// is the worst shape a bug of this kind can have.
//
// data-pname FIRST, because KoL puts the name there in full and it is the one
// place that cannot have been broken up by the decoration. The fallback strips
// tags without putting anything in their place: the colouring falls BETWEEN
// letters -- `<span class="ncgi1c">C<i></i></span>OWLick` is one name, not two
// -- so replacing a tag with a space would make "C OWLick" of it.
//
// A STYLE OR SCRIPT BLOCK GOES WITH ITS CONTENTS, because a stylesheet's text
// is not part of anybody's name and taking only the tags off would leave it
// behind as though it were. The character sheet writes each decoration's
// keyframes in a <style> beside the name it decorates, and on a captured sheet
// stripping tags alone yields several hundred characters of CSS with the name
// on the end of it. A chat sender has not been seen carrying one -- if it did,
// every name test in every script reading chat would already be broken, not
// just this one -- so this is belt and braces rather than a fix to something
// observed. It costs two patterns.
string procPlain(string sender) {
	if (!sender.contains_text("<")) return sender;
	matcher named = create_matcher("data-pname=\"([^\"]*)\"", sender);
	if (named.find()) return named.group(1);
	string text = create_matcher("(?s)<style[^>]*>.*?</style>", sender).replace_all("");
	text = create_matcher("(?s)<script[^>]*>.*?</script>", text).replace_all("");
	return create_matcher("<[^>]*>", text).replace_all("");
}

// WAS THAT THE HOST SPEAKING, asked of a name KoL may have written more than
// once.
//
// WHY NOT A STRAIGHT COMPARISON, which is what this was and what made the
// rotation stop. Some proclamations draw the name SEVERAL TIMES over: KoL
// stacks copies of it to build a shadow, a sheen or an echo, and every copy is
// a text node of its own, so taking the tags off yields the name repeated with
// nothing at all between the copies. Counted on the character sheet captured in
// KoLmafia's own test resources, whose blurbs match this cog's exactly:
//
//     1 Fiery   writes the name once
//     2 Frosty  TWICE   -- the text, plus a sheen overlay
//     3 Foul    once
//     4 Eerie   FOUR TIMES -- the text, plus three echoes
//
// So `procPlain(sender) == my_name()` held while the cycle was the plain name
// and Fiery, and failed the moment it reached Frosty or Eerie. The failure is
// the worst shape there is: every line the host said was read as somebody
// else's, procTurn says nothing on any rejection, and no `proc` command could
// free it -- because the only thing that moves the rotation on is a line it had
// started refusing. It sat parked on Eerie.
//
// A WHOLE REPEAT, NOT A SUBSTRING. Asking merely whether the name occurs in the
// text would rotate on a line from anyone whose name contains the host's --
// `Owl` inside `Owlbear` -- so this asks the exact question: is this text that
// name, written end to end, a whole number of times? The copies are contiguous,
// which is what makes that answerable; they were checked to be.
//
// TAKES THE NAME TO COMPARE AGAINST rather than reading my_name() itself, so
// the suite can pin it with nobody logged in, where my_name() is "". That is
// the whole reason the original was never covered: the only test that could
// have caught this needed a name to test against, and the function did not
// take one.
boolean procSameName(string sender, string me) {
	if (sender == "" || me == "") return false;

	string text = procPlain(sender).to_lower_case();
	string mine = me.to_lower_case();
	if (text == mine) return true;

	// A repeat is longer than the name and a whole multiple of it. Both tests
	// are needed before the division: a shorter text cannot be a repeat, and a
	// length that is not a multiple cannot be one either -- and checking that
	// first keeps the loop below from building a string to compare against
	// something it can never equal.
	if (text.length() <= mine.length()) return false;
	if (text.length() % mine.length() != 0) return false;

	string rebuilt = "";
	for i from 1 to text.length() / mine.length() {
		rebuilt = rebuilt + mine;
	}
	return rebuilt == text;
}

// WHAT THE TRIGGER DECIDED, said only when asked for. See procDebugOn() in
// proc_prefs.ash for why this exists at all. Gray because it is diagnostic
// chatter in a window the host is using for other things.
void procSay(string what) {
	if (!procDebugOn()) return;
	print("proc: " + what, "gray");
}

// --- The turn taken after each line the host says -------------------------------

// WHAT A TRIGGER CALLS, and the only thing it needs to call. Whatever notices
// that you spoke -- a chatbot KoLmafia hands your own lines to, or the chat
// page itself -- calls this with the sender it saw and nothing else.
//
// AFTER THE LINE, NOT BEFORE IT, which is the one compromise in this feature
// and is worth stating where someone will read it. There is no hook on a chat
// send: RelayRequest.run() answers a chat request and returns before it would
// consider a relay override, so nothing can choose a proclamation and then
// speak. What this does instead is move the setting on once a line has gone,
// so the NEXT one differs -- which looks the same in a room (no two
// consecutive lines alike) and is not the same thing (the first line after
// switching the feature on wears whatever was already set).
//
// NOTHING HERE BOUNDS THE POST RATE, and that is worth knowing before adding a
// trigger. This fires once per line the host says, so the ceiling is however
// fast those arrive -- slow for somebody typing, not slow for anything
// scripted. A trigger that can fire quickly wants a gap of its own; there is
// none here to rely on.
//
// A BOT'S OWN LINES COUNT AS THE HOST'S, and this is the shape that surprises
// people. KoLmafia cannot tell a line a script sent from one the host typed:
// ChatManager.processMessage hands every public-channel message to the chatbot
// with no own-sender filter, and a sent line comes back through the poll like
// any other. So a chat handler that also announces things rotates on its own
// announcements -- several per event, across however many channels it says them
// in. That is accepted deliberately rather than worked around, because the
// alternative is this file second-guessing which of the host's lines were
// really theirs. Decided 2026-12-21.
//
// AND IT NEVER REPORTS A FAILURE AT THE HOST. A proclamation that did not move
// is worth nothing to somebody mid-conversation, and this runs on the chat
// script's own queue where a printed line would arrive detached from anything
// they did. The gCLI's `proc next` is where a reason is wanted, and it gives
// one.
void procTurn(string sender) {
	// The switch first, so a host who never turns this on pays one preference
	// read and nothing else: this sits on a trigger that fires for every line
	// of chat, and most installs will have it off.
	if (!procOn()) return;

	if (!procSameName(sender, my_name())) {
		// ONLY WHERE IT LOOKS LIKE THE HOST. A line from somebody else being
		// turned away is not a mystery, and one line of gCLI per message of
		// everybody's would bury the one line that is worth reading. The test
		// is deliberately the loose one this function refuses to decide on --
		// does the host's name appear in there at all -- because that is
		// exactly the case where the strict answer is the surprising one.
		if (procDebugOn()
			&& procPlain(sender).to_lower_case()
				.contains_text(my_name().to_lower_case())) {
			procSay("turned away a line that mentions you: sender ["
				+ sender + "] reads as [" + procPlain(sender)
				+ "], you are [" + my_name() + "]");
		}
		return;
	}

	// THE RESULT IS READ RATHER THAN DROPPED, which it was. procNext answers
	// with a reason when it does nothing and procTurn threw that away, so the
	// two remaining ways to do nothing -- no cycle, or the switch failing --
	// were as silent as the first.
	proc_switch went = procNext();
	if (!went.ok) {
		procSay("your line, but no switch: "
			+ (went.why == "" ? "no reason given" : went.why));
	}
}

// THE SAME TURN TAKEN ON AN ID, and the one to prefer where a caller has one.
//
// KoLmafia hands a chatbot script whose main() declares a FOURTH parameter the
// message's own JSON, and that carries the sender's player id. An id cannot be
// decorated, so this needs none of the care above and cannot be defeated by a
// proclamation KoL adds later -- which is exactly what defeated the name test
// once already. procTurn() above remains for a caller that only ever saw a
// name: the shipped chatbot here is a three-parameter main and has no JSON to
// read, and a host's own handler may hand over a sender and nothing else.
//
// Takes the id as the string KoLmafia's my_id() gives, and compares the two as
// numbers so that a JSON field arriving quoted, unquoted or padded all answer
// the same. A non-numeric id on either side is no answer at all, not a match.
void procTurnById(string who) {
	if (!procOn()) return;
	if (!who.is_integer() || !my_id().is_integer()) return;
	if (who.to_int() != my_id().to_int()) return;
	procNext();
}
