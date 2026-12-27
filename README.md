# ProcAndRoll

Rotates your Kingdom of Loathing **name proclamation** as you speak, so no two
lines in a row wear the same one.

## Install

In KoLmafia's Graphical CLI (`General` → `Graphical CLI`):

1. `git checkout ivanlei/ProcAndRoll`
2. `get chatbotScript` — if that names something, see [Other chatbots](#other-chatbots) instead of 3.
3. `set chatbotScript = proc_chatbot.ash`
4. Open a chat window, if chat is not already running.
5. `proc on`
6. `proc`

`git update ProcAndRoll` picks up later changes.

Writing the repository? `tools/dev-install.sh <KoLmafia root>` replaces step 1.

## Commands

| | |
|---|---|
| `proc` | what you own, which is active, whether rotation is on |
| `proc next` | move it on by hand, with the reason if it could not |
| `proc on` / `proc off` | rotation on or off |
| `proc none` | whether the plain name is one of the turns |
| `proc none on` / `proc none off` | put the plain name in the cycle, or leave it out |

## Settings

| | default | |
|---|---|---|
| `procRotate` | `false` | whether speaking moves the name on |
| `procIncludeNone` | `true` | whether the plain, undecorated name is a turn |
| `procDebug` | `false` | a gCLI line per message the trigger turned away |

`procIncludeNone` is on by default because one proclamation plus the plain name
is the only cycle you have. Own two, and `proc none off` stops your name going
plain every other line.

`proc` refetches your character sheet, so a proclamation bought since the last
run turns up by itself.

## Other chatbots

There is one `chatbotScript` slot. If something else holds it:

**Your own script** — add the call above anything that returns early on your own
messages, which are the ones this needs to see.

```
import <proc_name.ash>

void main(string sender, string message, string channel) {
    procTurn(sender);
    ...
}
```

A fourth parameter gets you the message's JSON. Prefer
`procTurnById(<its who.id>)`: an id cannot be decorated and a name can, which
has broken this once already.

**A game host's script** — don't edit it, `git update` replaces it. If it has a
setting naming a script to hand each sender to, point that at
`proc_chatline.ash`.

## Caveats

- **It fires after the line, not before.** There is no hook on a chat send, so
  the setting moves once a line has gone and the *next* one differs.
- **A chatbot misses some of what you say.** On a stock KoLmafia the channel list
  excludes `/games` entirely.
- **Nothing bounds the rate.** One character-sheet post per line, so the ceiling
  is however fast lines arrive.
- **A bot's own lines count as yours.** KoLmafia cannot tell a sent line from a
  typed one, so a handler that announces things rotates on its announcements.
  Deliberate: the alternative is guessing which lines were really yours.

### A decorated name is not one name

Some proclamations draw your name several times to build a shadow or an echo,
each copy its own text node — so a sender with the markup stripped is the name
repeated end to end. From the character sheet in KoLmafia's test resources:

| | | copies |
|---|---|---|
| 1 | Fiery | 1 |
| 2 | Frosty | **2** |
| 3 | Foul | 1 |
| 4 | Eerie | **4** |

So `procPlain(sender) == my_name()` held for the plain name and Fiery and failed
on Frosty and Eerie: every line you said read as somebody else's, silently, and
no `proc` command could free it, because only a line it was refusing moves the
rotation on. It sat parked on Eerie.

`procSameName` asks instead whether the text is the name a whole number of times
over. Not `contains`, which rotates on `Owl` inside `Owlbear`. It takes the name
as an argument so the suite can pin it logged out, where `my_name()` is `""`.

## Checks

`python3 .github/check.py` — imports resolve, every call has a definition, no
definition sits below its first use, no ASH reserved word collisions.

`call tests/proc_name.test.ash` — the ASH suite, which CI cannot run, so a green
check is no evidence it passed. Present only via `dev-install.sh`. It runs logged
out, and does not call `procFetch` or `procSet`, which would change your name.

## Measured, not documented

The wiki has nothing on proclamations, so `relay/proc_name.ash` was read off a
real character sheet:

- **The switch is one POST**: `charsheet.php`, `action=namecgi`, `whichcgi=<n>`,
  session password.
- **The same page is the catalogue** — one radio per proclamation owned, plus
  None, name and blurb in the `<label>`.
- **`whichcgi` is the proclamation's own id**, not a position. Nothing assumes
  the numbers are contiguous.
- **`charsheet.php` is not a chat request**, which is the only reason a script
  can do this at all: `GenericRequest.shouldIgnore()` refuses `submitnewchat.php`
  and `newchatmessages.php` and nothing else.

## Privacy

No player names, no chat or game history, nothing read off a live install, no
other repository named — in code, tests, fixtures, documentation or commit
messages. Test fixtures use invented names.
