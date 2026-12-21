// proc_chatline.ash -- the sender of one chat line, and nothing else.
//
// For a host whose chat handler offers to hand each line's sender to a script
// they name: point that setting at this file. The README says which case this
// is and which setting to use.
//
// VARARGS, AND THAT IS THE WHOLE REASON THIS FILE EXISTS rather than a handler
// calling proc_chatbot.ash with the sender. AshRuntime.requestUserParams walks
// main's declared parameters and, for every one it was not given, OPENS A MODAL
// DIALOG asking for it (DataTypes.promptForValue). A handler passing one
// argument to a three-parameter main would raise that dialog once per line of
// chat, with every gCLI command typed afterwards queued behind it -- measured
// here on `proc` itself, before its own main took varargs. The one escape in
// that loop is RelayScriptContext.isServingRelayRequest(), which refuses rather
// than asks, and a chat handler is not serving a relay request: it runs on
// KoLmafia's chat script queue. A vararg parameter breaks out of the loop
// before any prompt, so this takes one argument, or none, and never asks.
//
// ONE WORD HOLDS THE WHOLE NAME, which is what this wants. KoLmafia hands a
// script its whole argument as one string unless the call is parenthesised, so
// a KoL name containing a space -- and they may -- arrives as one name rather
// than as two words.
//
// NO ARGUMENT IS NOT AN ERROR. A handler with nothing to hand over calls this
// with nothing and the name simply does not move: procTurn() returns on an
// empty sender regardless. Nothing is printed either way, for the reason
// written above procTurn().

import <proc_name.ash>

void main(string ... words) {
	procTurn(count(words) > 0 ? words[0] : "");
}
