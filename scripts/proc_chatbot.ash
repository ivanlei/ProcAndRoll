// proc_chatbot.ash -- the chatbot script, for an install that has no other.
//
// Install it with:  set chatbotScript = proc_chatbot.ash
//
// THREE PARAMETERS, which is what KoLmafia hands a chatbot script: the sender,
// what they said, and the channel -- empty for a private message. The count is
// not cosmetic. ChatManager.runChatScript reads main's declared parameter count
// and, for a main declaring fewer than three, hands over the sender and the
// content alone for a channel message and RETURNS WITHOUT CALLING AT ALL when
// the channel is empty. A two-parameter version of this file would look right,
// compile, work in a channel, and silently never see a private message.
//
// ONE SLOT, ONE SCRIPT. KoLmafia has a single chatbotScript preference, so this
// file is for an install where nothing else holds it. A host already running a
// chatbot -- their own, or one that came with a game host -- cannot also run
// this one, and does not need to: the README has that case and the one where
// they have no chatbot at all.
//
// THE BODY IS ONE LINE on purpose. Everything the rotation decides lives in
// relay/proc_name.ash, which the gCLI command imports too, so there is one
// answer to "was that the host, and should the name move" rather than one per
// caller. proc_chatline.ash is this same line again, for a host whose own chat
// handler hands over the sender alone.

import <proc_name.ash>

void main(string sender, string message, string channel) {
	procTurn(sender);
}
