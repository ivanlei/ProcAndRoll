# ProcAndRoll

Rotates your Kingdom of Loathing **name proclamation** as you speak, so a
conversation does not go by with every line of yours wearing the same one.

A proclamation decorates your name in chat and on your character sheet. You
switch between the ones you own from a cog beside your name on `charsheet.php`.
This does that switching for you, once per line you say.

## Install

Every command below is typed in KoLmafia's **Graphical CLI** — `General`
→ `Graphical CLI` in the menu bar, which opens a window with a command line
along the bottom. The same commands work in the relay browser's CLI.

### 1. Get the files

```
git checkout ivanlei/ProcAndRoll
```

That is KoLmafia's own git manager. It clones the repository into
`git/ivanlei-ProcAndRoll` under your KoLmafia folder and copies into the install
the top-level folders it recognises — `scripts`, `relay`, `data`, `images`,
`ccs` and `planting`, of which this repository has the first two. `tests/` is
not one of them, which is why the ASH suite is not installed this way (see
**Checks**).

Confirm it landed, and pick up a later change:

```
git list ProcAndRoll
```

```
git update ProcAndRoll
```

Both take any unambiguous part of the project name, so `ProcAndRoll` is enough
and `ivanlei-ProcAndRoll` works too.

### 2. Make something notice when you speak

Nothing rotates until something calls `procTurn()` with each line's sender.
Which of the three cases below applies depends on what is already in KoLmafia's
single `chatbotScript` slot, because there is only one and something else may
hold it. Check first:

```
get chatbotScript
```

**If that came back empty**, take the slot:

```
set chatbotScript = proc_chatbot.ash
```

Then **open chat once**, if KoLmafia's chat is not already running. The
preference alone starts nothing: KoLmafia only looks for a chatbot script when a
chat pane asks for chat, so with chat stopped the setting sits there doing
nothing. Once chat is running it is read fresh for every message and needs no
restart.

**If it names a chatbot of your own**, add two lines to that file. The call goes
*above* anything that returns early on your own messages: most chatbots ignore
their own host's lines, and those are exactly the lines this needs to see.

```
import <proc_name.ash>

void main(string sender, string message, string channel) {
    procTurn(sender);
    ...
}
```

Your chatbot is your own file, so nothing overwrites this.

**If your `main` declares a fourth parameter, use the id instead.** KoLmafia
hands a four-parameter chatbot the message's own JSON, and that carries the
sender's player id:

```
void main(string sender, string message, string channel, string json) {
    procTurnById(<the who.id out of json>);
    ...
}
```

Prefer it wherever you have it. A name has to be compared through whatever
markup KoL has wrapped it in, and that comparison has been wrong once already
(see **A decorated name is not one name** below); an id cannot be decorated, so
there is nothing there to get wrong or to break again when KoL adds a
proclamation nobody here has seen.

**If it names a game host's shipped chatbot**, do not edit it — a shipped script
is replaced by the next `git update` and rotation stops with no error and no
sign of why. If the host offers a setting naming a script to hand each line's
sender to, point it at `proc_chatline.ash`, which exists for exactly this and
takes the sender alone:

```
set <that host's setting> = proc_chatline.ash
```

### 3. Turn it on

```
proc on
```

Rotation is **off until this is typed**, deliberately: the first thing anybody
does with a new install is see what it does, and the cost of finding that out is
your own name looking wrong in front of a room.

### 4. Decide whether the plain name is one of the turns

```
proc none off
```

With one proclamation owned, **leave this alone** — the plain, undecorated name
is in the cycle by default, and taking it out would leave a cycle of one with
nothing to rotate between. Once you own two, `proc none off` is what stops your
name going plain every other line. `proc none` on its own says which way it
currently stands, and `proc none on` puts the plain name back.

### 5. Check it

```
proc
```

Lists what you own, marks which one is active, and says whether rotation is on
and how many turns are in the cycle. Say two lines anywhere the chatbot hears
and your name should differ between them — remembering the switch happens
*after* a line, so the first one after `proc on` still wears whatever was
already set.

### Installing from a working copy

On a machine where the repository is being *written* there is no checkout for
`git update` to update. Use the shell script instead, from a terminal rather
than the gCLI:

```
tools/dev-install.sh <KoLmafia root>
```

It copies the same two folders plus the thing the git manager would never
carry — the ASH tests, which have to land in `scripts/tests/` for
`call tests/proc_name.test.ash` to find them. Read its header before changing
it: it copies rather than symlinks, and the reason is a measured KoLmafia
behaviour, not a preference. The install goes stale the moment a file is edited,
so run it again before testing.

## The commands

| | |
|---|---|
| `proc` | what you own, which is active, and whether rotation is on |
| `proc next` | move it on by hand, and say why if it could not |
| `proc on` / `proc off` | turn the rotation on or off |
| `proc none` | whether the plain name is one of the turns |
| `proc none on` / `proc none off` | put the plain name in the cycle, or leave it out |

## The settings

| setting | default | |
|---|---|---|
| `procRotate` | `false` | whether saying anything moves the name on |
| `procIncludeNone` | `true` | whether the plain, undecorated name is one of the turns |
| `procDebug` | `false` | whether the trigger says what it decided, per line |

The first two have commands of their own above, which is the way to reach them:
`set procRotate = true` does the same thing to the same preference, but nothing
about `true` says which way round it means. `procDebug` has no command on
purpose — it is for finding something out rather than for running with, and with
it on every line that reaches the trigger and is turned away gets a gCLI line of
its own:

```
set procDebug = true
```

`procIncludeNone` defaults to on for a reason that will date: with one
proclamation owned, excluding the plain name leaves a cycle of one and nothing
ever changes. Once you own two, turning it off is what stops your name going
plain every other line.

`proc` reads your character sheet fresh each time, so a proclamation bought
since the last run turns up by itself — nothing here holds a list of
proclamations, and a list written into a file here would be wrong the day it was
written.

## The trigger

`procTurn(sender)` is the whole hook — whatever sees your line calls it with the
sender it saw, and this decides whether that was you and whether to move the
name on. The two scripts above are each one call to it: `proc_chatbot.ash` for
KoLmafia to run as the chatbot, `proc_chatline.ash` for a handler that hands
over a sender and nothing else. `procTurnById(who)` is the same turn taken on a
player id, for a caller that has one.

**After the line, not before it**, which is the one compromise in the feature.
There is no hook on a chat send: `RelayRequest.run()` answers a chat request and
returns before it would consider a relay override, so nothing can choose a
proclamation and *then* speak. What this does instead is move the setting on
once a line has gone, so the next one differs — which looks the same in a room
(no two consecutive lines alike) and is not the same thing (the first line after
you switch the feature on wears whatever was already set).

A KoLmafia chatbot is one such trigger, and an unreliable one by nature:
KoLmafia only passes a chatbot some of what you say, and on a stock KoLmafia the
channel list it passes leaves `/games` out entirely.

**Nothing here bounds the rate.** `procTurn` fires once per line, so the ceiling
is however fast lines arrive — slow for a person typing, not slow for anything
scripted. A trigger that can fire quickly wants a gap of its own.

**A bot's own lines count as yours**, which is the part that surprises people.
KoLmafia cannot tell a line a script sent from one you typed: every
public-channel message reaches the chatbot with no own-sender filter, and a sent
line comes back through the poll like any other. So if the handler you hook this
into also *announces* things, it rotates on its own announcements — several per
event, across however many channels it says them in, each one a character-sheet
post. That is accepted rather than worked around, because the alternative is
this guessing which of your lines were really yours.

### A decorated name is not one name

**Some proclamations draw your name more than once**, and this is the one thing
to know before touching the own-sender test. KoL stacks copies of the name to
build a shadow, a sheen or an echo, and each copy is a text node of its own, so
a sender with the markup taken off is the name *repeated*, end to end, with
nothing in between. Counted on the character sheet captured in KoLmafia's own
test resources:

| | proclamation | copies of your name |
|---|---|---|
| 1 | Fiery | 1 |
| 2 | Frosty | **2** |
| 3 | Foul | 1 |
| 4 | Eerie | **4** |

This shipped as a straight `procPlain(sender) == my_name()`, which held while
the cycle was the plain name and Fiery and failed the moment it reached Frosty
or Eerie. It is the worst shape a bug here can take: every line you said was
read as somebody else's, `procTurn` says nothing on any rejection path, and no
`proc` command could free it — because the only thing that moves the rotation
on is a line it had started refusing. It sat parked on Eerie.

So `procSameName` asks whether the text is the name written a whole number of
times, not whether it merely contains it. A `contains` test would be shorter and
would rotate on a line from anyone whose name contains yours — `Owl` inside
`Owlbear`. And it takes the name to compare against as an argument rather than
reading `my_name()` itself, which is what lets the suite pin it: nobody is
logged in there, `my_name()` is `""`, and a comparison written inline against it
is a comparison no test can reach. That is why this went uncaught.

## Checks

```
python3 .github/check.py
```

Resolves every `import <x.ash>`, checks that every call has a definition, that
no definition sits below its first use, and that no identifier collides with a
name ASH has reserved.

It does **not** run the ASH suite — that needs a KoLmafia, so a green CI check
is not evidence the tests ran. Run them in a client:

```
call tests/proc_name.test.ash
```

The tests are only on disk if the install came from `tools/dev-install.sh`:
`git checkout` carries `scripts/` and `relay/` and leaves `tests/` behind.

That suite touches no preference, no file and no network, so it runs in a
KoLmafia with nobody logged in. The two functions that do reach KoL —
`procFetch` and `procSet` — are not called from it, since checking them would
mean changing your own name.

## What was read off a real character sheet

The wiki has nothing on proclamations at all, so everything in
`relay/proc_name.ash` was measured:

- **The switch is one post.** `charsheet.php`, `action=namecgi`, `whichcgi=<n>`,
  and the session password. Set 0, read back 0, set 1, read back 1.
- **The same page is the catalogue.** A plain GET renders one radio per
  proclamation owned plus None, with the name and its blurb in the `<label>`
  beside it.
- **`whichcgi` is the proclamation's own id**, not a position in the list. KoL
  builds its CSS class from the same number. Nothing here assumes the numbers
  are contiguous, or that any particular one means anything.
- **`charsheet.php` is not a chat request**, which is the only reason any of this
  can be done from a script. `GenericRequest.shouldIgnore()` refuses
  `submitnewchat.php` and `newchatmessages.php` and nothing else, so
  `visit_url()` posts this happily.

## Privacy

No player names, no chat or game history, nothing read off a live install, and
no other repository named — not in the code, the tests, the fixtures, the
documentation or a commit message. Test fixtures use invented names.
