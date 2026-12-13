<p align="center"><img src="docs/logo.png" alt="DWD - Ding When Done" width="160"></p>

# DWD - Ding When Done

Grind tracker for World of Warcraft: Forever. Press START, kill mobs, and DWD tells you how long and how many kills are left until your next level. It saves, names and compares your grind sessions, so you can see which spot really pays off. Type **`/dwd`**.

**Version 0.4.0.** English and German, switchable live in the settings. Please report what you see in game.

<p align="center">
  <img src="docs/img/dwd-01-mini.png" alt="The small window" width="49%">
  <img src="docs/img/dwd-02-history.png" alt="History" width="49%">
</p>
<p align="center">
  <img src="docs/img/dwd-03-compare.png" alt="Compare" width="49%">
  <img src="docs/img/dwd-04-settings.png" alt="Settings" width="49%">
</p>
<p align="center">
  <img src="docs/img/dwd-05-in-depth.png" alt="Advanced comparison with the in-depth window" width="98%">
</p>

[![YouTube](https://img.shields.io/badge/youtube-FF0000?logo=youtube)](https://www.youtube.com/@3mbr4ce) [![Ko-fi](https://img.shields.io/badge/ko--fi-FF5E5B?logo=kofi)](https://ko-fi.com/T1Y62C3ZJB) [![Linktree](https://img.shields.io/badge/linktree-43E55E?logo=linktree)](https://linktr.ee/3mbr4ce)

## Features
* **Time and kills to the next level**: averaged from your mob kills only. Quest XP never counts. DWD stops by itself when you ding.
* **Small window**: starts minimized, grows downwards with its top edge fixed. **+** opens the big window, ESC or X hides it.
* **Save and name sessions**: STOP opens a popup with a default name (zone and date). SAVE stores the session and starts a fresh one.
* **History**: your last 50 sessions with time, kills, XP and XP per minute. Rename, delete, or add to Compare.
* **Compare**: two sessions side by side, normalised by time. The better one gets a green border.
* **Advanced comparison** (optional): every kill in order, XP per mob, detailed numbers and a simulator for sessions with breaks.
* **Layout editor**: the small window live in the settings. Click any part to hide it, drag rows to reorder them.
* **XP bar** (off by default): segmented, with a tooltip for current, needed, rested and session XP.
* **Visibility**: hide in combat, only in combat, hide while resting, fade out when the mouse is away.
* **Two looks**: Modern (flat and dark) or Blizzard (dialog border, red buttons, gold text). Opacity, window size, font size, resize grip.
* **Demo mode**: made-up sessions for trying everything out and for screenshots. Nothing is saved.
* **Tour**: 39 steps through every button and tab.
* **Minimap button**, the addon compartment, and a page in the game's **Options > AddOns** with About and links.

## How it works
DWD reads your XP from the game (`UnitXP` / `UnitXPMax`) and counts an XP gain as a kill only when the game's kill message ("<mob> dies, you gain N experience") arrives with it. XP that comes with a quest turn-in is ignored, and so is anything without a kill message (exploration and so on). This works on any client language.

Limits:
* If kills don't count on your realm, `/dwd check` shows whether kill messages arrive. `/dwd strict off` then counts every XP gain except quests.
* A running session can't continue after a logout or reload. It is kept as NOT SAVED and the name popup comes back.
* Estimates are averages of the session so far. With only a few kills the numbers are rough.
* If the game hides your XP (for example in some restricted areas), DWD shows `XP HIDDEN` and doesn't guess.

## Installation
1. Download **DWD-0.4.0.zip** from [Releases](https://github.com/3mbr4ce/dwd/releases) and put the **`DWD`**
   folder into `<WoW Forever>/_forever_/Interface/AddOns/` (the folder must contain `DWD.toc` directly).
2. Start the game, then type `/dwd`.

## Commands
| | |
|---|---|
| `/dwd` | open or close the window |
| `/dwd settings` | open the settings |
| `/dwd about` | DWD's page in the game's Options > AddOns |
| `/dwd start`, `/dwd stop`, `/dwd save` | same as the buttons |
| `/dwd expand`, `/dwd collapse` | big or small window |
| `/dwd history`, `/dwd compare` | open that tab |
| `/dwd demo` | demo mode on or off |
| `/dwd tour` | the guided tour |
| `/dwd lock`, `/dwd unlock` | lock the window position |
| `/dwd status` | the current numbers in chat |
| `/dwd check` | can DWD read your XP, do kill messages arrive? |
| `/dwd help` | all commands |

## Author

Made by **3mbr4ce** · [Linktree](https://linktr.ee/3mbr4ce)

My addons for WoW Forever, all free:

| Addon | What it does |
|---|---|
| [DSD - Deal Some Death](https://github.com/3mbr4ce/dsd) | world PvP kills, deaths and assists, kill streaks and an announcer, shared with your friends |
| [DWD - Ding When Done](https://github.com/3mbr4ce/dwd) | grind tracker: time and kills left to your next level |
| [AWA - Azeroth Weighing & Assay](https://github.com/3mbr4ce/AWA) | mining and herbalism sessions and what your haul is worth |

## Support

DWD is free. If it saves you some time or makes your grinding a bit more fun, feel free to buy me a coffee. No obligation at all.

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/T1Y62C3ZJB)

## License

© 2026 3mbr4ce. All rights reserved. See [LICENSE](LICENSE).
You may download DWD from its official pages (CurseForge and the GitHub releases) and use it in World of Warcraft.
Please do not copy, modify or redistribute it without written permission.
