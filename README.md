<p align="center"><img src="docs/logo.png" alt="DWD - Ding When Done" width="560"></p>

# DWD - Ding When Done

A grind tracker for **World of Warcraft: Forever**. Press **START**, kill mobs, press **STOP**:
DWD tells you **how long** and **how many kills** are left until your next level, based on the XP of your mob kills.
Name your sessions, keep the last 50 and compare them to find the spot that really pays off.

English and German (switchable in game, no reload). Free to use.

## Features
* **Time and kills to the next level** from your real mob-kill XP (rested bonus included).
* **Only mob kills count.** Quest turn-ins, exploration and other XP are ignored for the average (they still count for "XP left").
* **Stops by itself on a level-up.**
* **Name and save sessions.** STOP asks for a name, SAVE keeps the session and starts a fresh one.
* **History** of your last 50 sessions: rename, delete, pick for compare. Your best session is marked in gold.
* **Compare** two sessions: XP per minute and hour, XP per kill, kills per minute, what each session would make in the other one's time, and a clear verdict. The winner gets a green border.
* **Advanced comparison** (optional): kill log with every mob in order, XP per mob, in-depth numbers, and a **simulator** for session length and breaks.
* **Customizable small window**: remove any part with a click, drag rows around, compact mode, width and number size.
* **Two styles**: Modern (flat dark) and Classic Forever (Blizzard border, red buttons, gold text).
* **XP bar** (optional): segmented, no text, details on hover.
* **Visibility**: hide in combat, show only in combat, hide while resting, fade out when the mouse is away.
* **Minimap button**, **guided tour**, background opacity, window size, font size.

## Installation
1. Download the latest release zip (or **Code > Download ZIP**).
2. Put the folder into `<WoW Forever>/_forever_/Interface/AddOns/` and make sure it is named **`DWD`**
   (the folder must contain `DWD.toc` directly; rename `dwd-main` to `DWD` when you use Download ZIP).
3. Start the game or `/reload`, then type `/dwd`.

On the first start DWD offers a short tour of every button and tab.

## How to use
| Button | |
|---|---|
| **START** | Starts a session and remembers how much XP you still need. |
| **STOP** | Stops the session and asks for a name. |
| **SAVE** | Saves the session under that name in the history and starts fresh. **DISCARD** throws it away. |
| **+ / -** | Opens the big window (History, Compare, Settings) or makes DWD small again. |
| **Key** | Locks the window position. |
| **X** | Hides DWD (`/dwd` or the minimap button brings it back). |

The window keeps its top edge where you put it and always grows downwards.

## Slash commands
| Command | |
|---|---|
| `/dwd` | show / hide |
| `/dwd start`, `/dwd stop`, `/dwd save` | same as the buttons |
| `/dwd discard` | throw the stopped session away |
| `/dwd expand`, `/dwd collapse` | big / small window |
| `/dwd history`, `/dwd compare`, `/dwd settings` | open that tab |
| `/dwd tour` | guided tour |
| `/dwd lang auto\|en\|de` | language |
| `/dwd skin modern\|classic` | style |
| `/dwd lock`, `/dwd unlock` | window position |
| `/dwd opacity 30-100` | background opacity |
| `/dwd strict on\|off` | strict kill counting (default on) |
| `/dwd status` | current numbers in chat |
| `/dwd check` | diagnostics (is XP readable, do kill messages arrive) |
| `/dwd help` | all commands |

## How kills are counted
DWD reads the XP amount from your XP bar (`UnitXP` / `UnitXPMax`), never from chat text, so it works in every client language.
An XP gain counts as a kill only when the game's kill message (`CHAT_MSG_COMBAT_XP_GAIN`) arrives with it. XP that comes
with a quest turn-in is ignored. Ignored XP is shown in the hint line and never changes your averages.

If kills don't show up for you, `/dwd check` shows whether kill messages arrive. `/dwd strict off` then counts every
XP gain except quest turn-ins.

Good to know:
* Estimates are averages of the session so far: the more kills, the better the numbers.
* A session can't keep running through a logout or `/reload`. It comes back as stopped, ready to be named and saved.
* When the game hides your XP (some restricted areas), DWD shows `XP HIDDEN` and continues once XP is readable again.

## Feedback
Found a bug or have an idea? Open an [issue](https://github.com/3mbr4ce/dwd/issues).

## About me
Hey, I'm 3mbr4ce. Right now I spend most of my time in WoW Forever. I'm a pretty casual player: no extensive gold farming,
no high-end raiding, but I know the game, my class and addons really well.

DWD started with one question while grinding: how long until the next ding? It grew into a small session tracker that
names, saves and compares your grind sessions, so you can see which spot really pays off.

Lately I've also been vibe coding my own apps and addons, like [AWA](https://www.curseforge.com/wow/addons/awa-azeroth-weighing-assay)
for mining and herbalism. I build each one for the way I play, and I figured some of you might find them just as useful.
Everything is free to use.

See [CHANGELOG.md](CHANGELOG.md) for all changes.

## Author
Made by **3mbr4ce** · [Linktree](https://linktr.ee/3mbr4ce)

My addons for WoW Forever, all free:

| Addon | What it does |
|---|---|
| [DSD - Deal Some Death](https://github.com/3mbr4ce/dsd) | world PvP kills, deaths and assists, kill streaks and an announcer, shared with your friends |
| [DWD - Ding When Done](https://github.com/3mbr4ce/dwd) | grind tracker: time and kills left to your next level |
| [AWA - Azeroth Weighing & Assay](https://github.com/3mbr4ce/AWA) | mining and herbalism sessions and what your haul is worth |

## Support
DWD is free. If it saves you some time or makes your grind a bit more fun, feel free to buy me a coffee. No obligation at all.

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/T1Y62C3ZJB)

## License
© 2026 3mbr4ce. All rights reserved. See [LICENSE](LICENSE).
You may download DWD from its official pages (CurseForge and the GitHub releases) and use it in World of Warcraft.
Please do not copy, modify or redistribute it without written permission.
