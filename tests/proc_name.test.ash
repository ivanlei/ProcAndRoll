// tests/proc_name.test.ash -- reading the cog's popup, and walking the cycle.
//
// Run from inside KoLmafia:  call tests/proc_name.test.ash
//
// NOTHING HERE TOUCHES A PREFERENCE, A FILE OR THE NETWORK, which is why it
// runs in a KoLmafia with nobody logged in -- where there are no preferences
// at all to read. Every function under test takes what it
// needs as an argument: the page as a string, the list and the cycle position
// as values. The two that do reach KoL (procFetch, procSet) are
// not called from here at all, and could not be checked without changing the
// host's own name.
//
// THE MARKUP BELOW IS WRITTEN BY HAND, NOT CAPTURED. A real charsheet.php
// carries the session password in every unbuff link and in the popup's own
// hidden field, so a fixture cut from one would put it in the repository. The
// shapes here were read off a real page and then retyped: one radio per
// proclamation plus None, the name and blurb in a <small> beside it, and the
// decoration's own <style> block and spans in between -- which is the part
// that makes the parsing worth pinning, because a pattern reaching across it
// picks up the next row's label instead of this one's.
//
// WHAT IS WORTH PINNING. A wrong answer here is the host's name quietly set to
// something they did not choose, or a rotation that stops without saying so.
// The cycle's order, its wrap, and what it does with a list it cannot read are
// the whole of the behaviour.

import <proc_name.ash>

int failures = 0;

void check(string what, string got, string want) {
	if (got == want) print("ok   " + what + ": \"" + got + "\"");
	else {
		print("FAIL " + what + ": got \"" + got + "\", wanted \"" + want + "\"", "red");
		failures = failures + 1;
	}
}

void checkInt(string what, int got, int want) {
	if (got == want) print("ok   " + what + ": " + got);
	else {
		print("FAIL " + what + ": got " + got + ", wanted " + want, "red");
		failures = failures + 1;
	}
}

void checkBool(string what, boolean got, boolean want) {
	if (got == want) print("ok   " + what + ": " + got);
	else {
		print("FAIL " + what + ": got " + got + ", wanted " + want, "red");
		failures = failures + 1;
	}
}

// --- The fixtures ------------------------------------------------------------

// One row of the popup, in KoL's own shape. `extra` is where "checked" goes.
string radio(int which, string extra) {
	return "<tr><td valign=middle><input type=\"radio\" name=\"whichcgi\" value=\""
		+ which + "\" id=\"ncgi" + which + "\"" + extra + "></td><td>";
}

// None: a grey <small> with no bold name, which is how the parser tells it
// apart. Not by the number being zero -- see procParse().
string noneRow(string extra) {
	return radio(0, extra)
		+ "<label for=\"ncgi0\"><b>Testwright</b><br>"
		+ "<small style=\"color: gray\">None</small></label></td></tr>";
}

// A real one, with the decoration's <style> and spans between the radio and
// its label -- the part a greedy pattern runs straight through.
string realRow(int which, string name, string blurb, string extra) {
	return radio(which, extra)
		+ "<label for=\"ncgi" + which + "\"><b><style>\n"
		+ "@keyframes ncgi" + which + "pulse { 0%,100% { color: var(--base); } }\n"
		+ ".ncgi" + which + "c { position: relative; display: inline-block; }\n"
		+ "</style><span class=\"ncgi" + which + "\">"
		+ "<i style=\"left:2%\"></i><span class=\"ncgi" + which + "t\">Testwright</span>"
		+ "</span></b><br><small><b>" + name + "</b>: " + blurb
		+ "</small></label></td></tr>";
}

string popup(string rows) {
	return "<div><form method=\"post\" action=\"charsheet.php\">"
		+ "<input type=\"hidden\" name=\"action\" value=\"namecgi\">"
		+ "<table cellpadding=4 cellspacing=0>" + rows + "</table>"
		+ "<center><input class=button type=\"submit\" value=\"Activate\"></center>"
		+ "</form></div>";
}

// The smallest real sheet: None, and one proclamation active.
string oneProclamation() {
	return popup(noneRow("") + realRow(1, "Fiery", "This name is on fire.", " checked"));
}

// The same account once it owns three, so the cycle has something to walk.
string threeOwned() {
	return popup(noneRow(" checked")
		+ realRow(1, "Fiery", "This name is on fire.", "")
		+ realRow(4, "Frosty", "This name is chilly.", "")
		+ realRow(9, "Regal", "This name has airs.", ""));
}

// A list built by hand, for the cycle tests, so they do not depend on the
// parser being right as well.
proc_name [int] listOf(string spec) {
	proc_name [int] out;
	foreach i, part in spec.split_string(",") {
		if (part == "") continue;
		int at = part.index_of(":");
		proc_name row;
		row.which = part.substring(0, at).to_int();
		row.name = part.substring(at + 1);
		out[count(out)] = row;
	}
	return out;
}

string whichesOf(proc_name [int] rows) {
	buffer out;
	foreach i, row in rows {
		if (out.length() > 0) out.append(",");
		out.append(row.which.to_string());
	}
	return out.to_string();
}

void main() {
	// --- Reading the popup ---------------------------------------------------

	proc_name [int] got = procParse(oneProclamation());
	checkInt("a sheet with one proclamation reads two rows", count(got), 2);
	checkInt("None first, numbered zero", got[0].which, 0);
	check("and with no name, which is how None is known", got[0].name, "");
	checkBool("and not active", got[0].active, false);
	checkInt("then the proclamation, at its own id", got[1].which, 1);
	check("named", got[1].name, "Fiery");
	check("with its blurb", got[1].blurb, "This name is on fire.");
	checkBool("and active, from the checked radio", got[1].active, true);

	// THE LABEL BELONGS TO ITS OWN ROW. This is the assertion the <style>
	// block in the fixture exists for: a pattern spanning from a radio to the
	// next <small> runs through the decoration's markup and lands on the
	// following row's label, so a three-row page would report every name one
	// row early -- and the last row would take whatever came after the table.
	got = procParse(threeOwned());
	checkInt("three owned reads four rows", count(got), 4);
	check("in the page's order, which is ascending", whichesOf(got), "0,1,4,9");
	check("each name with its own row", got[1].name + "/" + got[2].name + "/" + got[3].name,
		"Fiery/Frosty/Regal");
	check("and the blurbs likewise", got[3].blurb, "This name has airs.");
	checkBool("None is the one checked here", got[0].active, true);
	checkBool("and the first real one is not", got[1].active, false);

	// A PAGE THAT PARSES TO NOTHING IS A FAILURE, NOT AN EMPTY LIST. A failed
	// fetch, a logged-out client and markup KoL changed all arrive as this,
	// and the callers check the count before they act on it.
	checkInt("an empty page reads as no list", count(procParse("")), 0);
	checkInt("and so does a page with no popup in it",
		count(procParse("<html><body>Nothing to see</body></html>")), 0);

	// --- Which ones the cycle may use ----------------------------------------

	proc_name [int] owned = listOf("0:,1:Fiery,4:Frosty");
	check("with None in, every row is a turn",
		whichesOf(procEligible(owned, true)), "0,1,4");
	check("with None out, only the real ones",
		whichesOf(procEligible(owned, false)), "1,4");

	// The case of a single proclamation owned, which is every sheet until a
	// second is bought.
	proc_name [int] one = listOf("0:,1:Fiery");
	check("one owned, None in, is a cycle of two",
		whichesOf(procEligible(one, true)), "0,1");
	check("one owned, None out, is a cycle of one",
		whichesOf(procEligible(one, false)), "1");

	// --- Walking it ----------------------------------------------------------

	proc_name [int] cycle = procEligible(owned, true);
	checkInt("from None it goes to the first proclamation",
		procStep(cycle, "0"), 1);
	checkInt("then on to the next", procStep(cycle, "1"), 4);
	checkInt("and wraps back to None", procStep(cycle, "4"), 0);

	// AN UNKNOWN POSITION STARTS AT THE TOP. Every one of these is a real
	// state: never run before, a preference KoLmafia never stored because
	// nobody was logged in, a value left by a cycle the None setting has since
	// changed, and a preference holding something that is not a number at all.
	checkInt("an unset position starts at the top", procStep(cycle, ""), 0);
	checkInt("so does one naming something not in the cycle",
		procStep(cycle, "7"), 0);
	checkInt("and one that is not a number", procStep(cycle, "Fiery"), 0);

	// A CYCLE OF ONE GOES NOWHERE, and says so with -1 rather than setting the
	// one it is already on. procNext() turns this into a reason.
	checkInt("a cycle of one has no next",
		procStep(procEligible(one, false), "1"), -1);
	checkInt("and neither has a cycle of none",
		procStep(procEligible(listOf(""), true), ""), -1);

	// --- The cache's own round trip ------------------------------------------
	//
	// PACKED AND UNPACKED, because what goes through a preference is where a
	// list silently loses a row. The blurb is deliberately not carried.
	string packed = procPack(procParse(threeOwned()));
	check("the list packs to one field", packed, "0:|1:Fiery|4:Frosty|9:Regal");
	proc_name [int] back = procUnpack(packed);
	checkInt("and comes back whole", count(back), 4);
	check("with the numbers intact", whichesOf(back), "0,1,4,9");
	check("and the names", back[1].name + "/" + back[3].name, "Fiery/Regal");

	// HALF A LIST IS WORSE THAN NONE: the cycle would walk the half it could
	// read and never reach the rest, so a field that does not parse is treated
	// as no cache at all and the next caller refetches.
	checkInt("a packed list with a bad number reads as nothing",
		count(procUnpack("0:|x:Fiery|4:Frosty")), 0);
	checkInt("an empty field likewise", count(procUnpack("")), 0);

	// --- Who said it ---------------------------------------------------------
	//
	// THE CASE THIS FEATURE CREATES FOR ITSELF. Turning a proclamation on makes
	// the host's own name arrive as markup, so a comparison against my_name()
	// that does not expect it works until the first switch and never again.
	// The shapes below were read off real chat: data-pname wrapping a
	// decorated span, and the decoration falling between letters.

	check("a plain name is left alone", procPlain("Testwright"), "Testwright");
	check("a decorated one comes back whole",
		procPlain("<span data-pname=\"Testwright\"><span class=\"ncgi1c\">T<i></i>"
			+ "</span>estwright</span>"),
		"Testwright");

	// WITHOUT data-pname, the tags come off and nothing goes in their place.
	// The decoration falls BETWEEN letters -- "T" and "estwright" are one name
	// -- so a tag replaced by a space would make "T estwright" of it.
	check("and without data-pname the tags simply come off",
		procPlain("<b><span class=\"ncgi1c\">T<i></i></span>estwright</b>"),
		"Testwright");
	check("a name with no markup and no angle bracket is untouched",
		procPlain("Testwright Two"), "Testwright Two");
	check("and nothing is still nothing", procPlain(""), "");

	// A DECORATION THAT WRITES THE NAME MORE THAN ONCE, which is what the
	// single-copy case above was quietly standing in for and what shipped
	// broken. KoL stacks copies of the name to build a sheen or an echo and
	// every copy is a text node, so taking the tags off repeats the name with
	// nothing between the copies. The two shapes below are the ones counted on
	// the character sheet captured in KoLmafia's own test resources: Frosty
	// writes the name twice (text plus sheen overlay), Eerie four times (text
	// plus three echoes). procPlain reports what is there, faithfully --
	// deciding whether that is the host is procSameName's job, below.
	check("a two-copy decoration comes back doubled",
		procPlain("<span class=\"ncgi2\"><span class=\"ncgi2t\">Testwright</span>"
			+ "<span class=\"ncgi2s\">Testwright</span></span>"),
		"TestwrightTestwright");
	check("and a four-copy one fourfold",
		procPlain("<span class=\"ncgi4\"><span class=\"ncgi4t\">Testwright</span>"
			+ "<span class=\"ncgi4e\">Testwright</span>"
			+ "<span class=\"ncgi4e\">Testwright</span>"
			+ "<span class=\"ncgi4e\">Testwright</span></span>"),
		"TestwrightTestwrightTestwrightTestwright");

	// A STYLE BLOCK GOES WITH ITS CONTENTS. The sheet writes each decoration's
	// keyframes beside the name, and stripping only the tags would hand back
	// the stylesheet as though the host were called ".ncgi4 { color: #222; }".
	check("a style block and its contents both go",
		procPlain("<b><style>.ncgi4 { color: #222; }</style>"
			+ "<span class=\"ncgi4t\">Testwright</span></b>"),
		"Testwright");

	// --- Was that the host speaking ------------------------------------------
	//
	// THE TEST THE ORIGINAL COULD NOT HAVE, and the reason this bug shipped:
	// the comparison was written inline in procTurn against my_name(), and
	// nobody is logged in here, so there was nothing a case could be written
	// against. Taking the name as an argument is what makes every line below
	// possible.
	checkBool("a plain name is the host",
		procSameName("Testwright", "Testwright"), true);
	checkBool("and so is the same name in another case",
		procSameName("TESTWRIGHT", "testwright"), true);
	checkBool("a decorated name carrying data-pname is the host",
		procSameName("<span data-pname=\"Testwright\"><span class=\"ncgi1c\">T"
			+ "<i></i></span>estwright</span>", "Testwright"), true);

	// THE CASE THAT WAS BROKEN. Both of these were read as somebody else, so
	// the rotation stopped dead the moment it reached one of them -- and
	// stayed stopped, because the only thing that moves it on is a line it had
	// started refusing.
	checkBool("a name written twice over is still the host",
		procSameName("TestwrightTestwright", "Testwright"), true);
	checkBool("and written four times over",
		procSameName("TestwrightTestwrightTestwrightTestwright", "Testwright"),
		true);
	checkBool("as markup, not just as stripped text",
		procSameName("<span class=\"ncgi4\"><span class=\"ncgi4t\">Testwright</span>"
			+ "<span class=\"ncgi4e\">Testwright</span>"
			+ "<span class=\"ncgi4e\">Testwright</span>"
			+ "<span class=\"ncgi4e\">Testwright</span></span>", "Testwright"),
		true);

	// NOT A SUBSTRING TEST, which is the lazy fix and rotates on other
	// people's lines. The first two below are what a `contains` would have let
	// through.
	checkBool("a longer name containing the host's is not the host",
		procSameName("TestwrightTwo", "Testwright"), false);
	checkBool("nor is the host's name inside somebody else's",
		procSameName("NotTestwright", "Testwright"), false);
	checkBool("nor a repeat of something else entirely",
		procSameName("OtherOther", "Testwright"), false);
	checkBool("nor a partial repeat",
		procSameName("TestwrightTestwri", "Testwright"), false);
	checkBool("a different name is not the host",
		procSameName("Somebody", "Testwright"), false);

	// NOTHING IS NOT A MATCH, in either direction. An empty sender is a line
	// this cannot attribute; an empty name is nobody logged in, which is every
	// call made from this suite and must never rotate anything.
	checkBool("an empty sender is nobody", procSameName("", "Testwright"), false);
	checkBool("an empty name matches nothing", procSameName("Testwright", ""), false);
	checkBool("and both empty is still nobody", procSameName("", ""), false);

	if (failures == 0) print("proc_name: all cases passed", "green");
	else print("proc_name: " + failures + " failure(s)", "red");
}
