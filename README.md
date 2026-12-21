# ProcAndRoll

Rotates your Kingdom of Loathing **name proclamation** as you speak, so a
conversation does not go by with every line of yours wearing the same one.

A proclamation decorates your name in chat and on your character sheet. You
switch between the ones you own from a cog beside your name on `charsheet.php`.
This does that switching for you, once per line you say.

## What it does

| | |
|---|---|
| `proc` | what you own, which is active, and whether rotation is on |
| `proc next` | move it on by hand, and say why if it could not |
| `proc on` / `proc off` | turn the rotation on or off |

| setting | default | |
|---|---|---|
| `procRotate` | `false` | whether saying anything moves the name on |
| `procIncludeNone` | `true` | whether the plain, undecorated name is one of the turns |

Rotation is **off by default**. The first thing anybody does with a new install
is see what it does, and the cost of finding that out is your own name looking
wrong in front of a room.

`procIncludeNone` defaults to on for a reason that will date: with one
proclamation owned, excluding the plain name leaves a cycle of one and nothing
ever changes. Once you own two, turning it off is what stops your name going
plain every other line.

`proc` reads your character sheet fresh each time, so a proclamation bought
since the last run turns up by itself — nothing here holds a list of
proclamations, and a list written into a file here would be wrong the day it was
written.

## Installing

Through KoLmafia's own git manager, which takes the top-level `scripts/` and
`relay/` folders.

On a machine where the repository is being *written* there is no checkout to
update — use `tools/dev-install.sh <KoLmafia root>`, which copies the same
folders plus the ASH tests. Read its header before changing it: it copies rather
than symlinks, and the reason is a measured KoLmafia behaviour, not a
preference.

## The trigger

Nothing here notices that you spoke. `procTurn(sender)` is the whole hook —
whatever sees your line calls it with the sender it saw, and this decides
whether that was you and whether to move the name on.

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
