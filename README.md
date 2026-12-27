# ProcAndRoll

Rotates your Kingdom of Loathing **name proclamation** as you speak, so no two
lines in a row wear the same one. A proclamation decorates your name in chat and
on your character sheet; you normally switch between the ones you own from a cog
on `charsheet.php`.

## Install

Everything below is typed in KoLmafia's Graphical CLI (`General` → `Graphical
CLI`).

**1. Get the files.**

```
git checkout ivanlei/ProcAndRoll
```

`git list ProcAndRoll` confirms it landed; `git update ProcAndRoll` picks up
later changes. Both match on any unambiguous part of the name.

**2. Hook up something that notices you speak.** Nothing rotates until something
calls `procTurn()` with each line's sender. There is one `chatbotScript` slot,
so check what has it:

```
get chatbotScript
```

*Empty* — take it, then open chat once. KoLmafia only looks for a chatbot script
when a chat pane asks for chat, so the preference alone starts nothing.

```
set chatbotScript = proc_chatbot.ash
```

*Your own chatbot* — add two lines to it, above anything that returns early on
your own messages, which are the ones this needs to see.

```
import <proc_name.ash>

void main(string sender, string message, string channel) {
    procTurn(sender);
    ...
}
```

If your `main` takes a fourth parameter, KoLmafia hands it the message's JSON.
Prefer `procTurnById(<the who.id out of it>)`: an id cannot be decorated and a
name can, which has broken this once already (see below).

*A game host's shipped chatbot* — don't edit it, `git update` will replace it.
If the host has a setting naming a script to hand each sender to, point it at
`proc_chatline.ash`:

```
set <that host's setting> = proc_chatline.ash
```

**3. Turn it on.** It is off until you do.

```
proc on
```

**4. Check it.**

```
proc
```

Then say two lines where the chatbot hears them. The switch happens *after* a
line, so the first one still wears whatever was already set.

### From a working copy

On the machine the repository is written on there is no checkout to update:

```
tools/dev-install.sh <KoLmafia root>
```

Same folders, plus the ASH tests that `git checkout` does not carry. It copies
rather than symlinks — read its header before changing that — so rerun it after
every edit.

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

The first two have commands above; use those. `procIncludeNone` is on by default
because with one proclamation owned, excluding the plain name leaves a cycle of
one and nothing changes. Own two, and `proc none off` is what stops your name
going plain every other line.

`proc` refetches your character sheet, so a proclamation bought since the last
run turns up by itself. Nothing here holds a list of proclamations.

## Caveats

- **It fires after the line, not before.** There is no hook on a chat send —
  `RelayRequest.run()` answers a chat request before it would consider a relay
  override — so the setting moves once a line has gone and the next one differs.
- **A chatbot does not see everything you say.** On a stock KoLmafia the channel
  list excludes `/games` entirely.
- **Nothing bounds the rate.** One character-sheet post per line, so the ceiling
  is however fast lines arrive: fine for typing, not for anything scripted.
- **A bot's own lines count as yours.** KoLmafia cannot tell a sent line from a
  typed one, so a handler that announces things rotates on its own
  announcements. Accepted deliberately; the alternative is guessing which of
  your lines were really yours.

### A decorated name is not one name

Some proclamations draw your name several times over to build a shadow or an
echo, each copy its own text node — so a sender with the markup stripped off is
the name repeated, end to end, with nothing in between. Counted on the character
sheet in KoLmafia's own test resources:

| | | copies |
|---|---|---|
| 1 | Fiery | 1 |
| 2 | Frosty | **2** |
| 3 | Foul | 1 |
| 4 | Eerie | **4** |

A straight `procPlain(sender) == my_name()` therefore held for the plain name
and Fiery and failed on Frosty and Eerie: every line you said read as somebody
else's, no error anywhere, and no `proc` command could free it — the only thing
that moves the rotation on is a line it had started refusing. It sat parked on
Eerie.

`procSameName` asks instead whether the text is the name a whole number of times
over. Not `contains`, which would rotate on anyone whose name contains yours
(`Owl` in `Owlbear`). It takes the name as an argument so the suite can pin it
with nobody logged in, where `my_name()` is `""` — which is why the original was
never covered.

## Checks

```
python3 .github/check.py
```

Imports resolve, every call has a definition, no definition sits below its first
use, no identifier collides with an ASH reserved word. It does **not** run the
ASH suite, so a green CI check is not evidence the tests ran. In a client:

```
call tests/proc_name.test.ash
```

Only on disk if you installed with `dev-install.sh`. The suite touches no
preference, file or network, so it runs logged out. `procFetch` and `procSet`
are not called from it — checking them means changing your own name.

## Measured, not documented

The wiki has nothing on proclamations, so `relay/proc_name.ash` was read off a
real character sheet:

- **The switch is one POST**: `charsheet.php`, `action=namecgi`, `whichcgi=<n>`,
  session password. Set 0, read back 0, set 1, read back 1.
- **The same page is the catalogue** — one radio per proclamation owned, plus
  None, with the name and blurb in the `<label>` beside it.
- **`whichcgi` is the proclamation's own id**, not a position in the list.
  Nothing assumes the numbers are contiguous.
- **`charsheet.php` is not a chat request**, which is the only reason a script
  can do any of this: `GenericRequest.shouldIgnore()` refuses
  `submitnewchat.php` and `newchatmessages.php` and nothing else.

## Privacy

No player names, no chat or game history, nothing read off a live install, no
other repository named — in code, tests, fixtures, documentation or commit
messages. Test fixtures use invented names.
