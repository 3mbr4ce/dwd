![DWD - Ding When Done](docs/logo.png)

# DWD - Ding When Done

**Part of [WASD AddOn Suite](https://github.com/3mbr4ce/wasd-addon-suite) by 3mbr4ce**

[![YouTube](https://img.shields.io/badge/youtube-FF0000?logo=youtube)](https://www.youtube.com/@3mbr4ce) [![Ko-fi](https://img.shields.io/badge/ko--fi-FF5E5B?logo=kofi)](https://ko-fi.com/T1Y62C3ZJB) [![Linktree](https://img.shields.io/badge/linktree-43E55E?logo=linktree)](https://linktr.ee/3mbr4ce)

***
**Grind tracker for World of Warcraft: Forever.** Press Start, kill mobs, and DWD tells you how long and how many kills are left until your next level. It saves, names and compares your grind sessions, so you can see which spot really pays off. In English and German. Type **/dwd**.

![The small window](docs/img/dwd-01-mini.png)

***
## Features

* **Time and kills to the next level**, from your mob kills only. Quest XP never counts. DWD stops by itself when you ding.
* **Small window** that stays open while you grind, with one button: **Start**, then **Stop and save**.
* **Home**: your pace, your last sessions, your best spot and your latest kills.
![Home](docs/img/dwd-06-home.png)

* **History**: your last 50 sessions, each with its own name. Click one to see everything about it, rename it, delete it or compare it.
![History](docs/img/dwd-02-history.png)

* **Compare**: two sessions side by side, measured by XP per minute. The better spot is named at the top.
![Compare](docs/img/dwd-03-compare.png)

* **In depth**: every kill in order, the XP of every mob, and detailed numbers for both sessions.
![Every kill of two sessions](docs/img/dwd-05-in-depth.png)

* **Plan a session**: see what both spots would give you in an hour or an evening, with breaks.
![Plan a session](docs/img/dwd-07-plan.png)

* **Your small window**: click a part to hide it, drag a row to move it. Width, number size and less space if you like.
![Settings for the small window](docs/img/dwd-04-settings.png)

* **XP bar** (off at first): a slim bar under the small window with your XP, your rested XP and what this session gave you.
* **When to show**: hide DWD in combat or only show it there, hide it in inns and cities, or fade it out while your mouse is somewhere else.
* **Two looks** (Modern and Blizzard), window size, text size and background.
* **English and German**, switched in the settings without a reload.
* **Sample data** to try every page, and a short **tour**. Your own sessions are not touched.
* **Minimap button**, and a place in the addon list under the minimap.

***
## Using it

1. Press **Start** and kill mobs. The time and the kills left show up after your first kill and get better with every one.
2. Press **Stop and save** when you are done. DWD suggests a name from the zone and the date. Change it if you like and press Enter.
3. Grind somewhere else, save that too, and open **Compare**. Now you know which spot is better.

The **+** on the small window opens the big one. Escape closes them one after the other.

***
## How it works

DWD reads your XP from the game and counts an XP gain as a kill only when the game's kill message comes with it. Quest turn-ins and anything without a kill message are left out. This works in any game language.

* The numbers are averages of the session so far, so with only a few kills they are rough.
* If DWD does not count your kills, `/dwd check` shows why. `/dwd strict off` then counts every XP gain except quests.
* A running session cannot go on after a logout or reload. DWD keeps what you have and asks for a name when you are back.
* If the game hides your XP, DWD says so and does not guess.

***
## Installation

1. Download **DWD-5.0.0.zip** from [Releases](https://github.com/3mbr4ce/dwd/releases) and put the **`DWD`** folder into `<WoW Forever>/_forever_/Interface/AddOns/` (the folder must contain `DWD.toc` directly). Your sessions and settings from earlier versions stay.
2. Start the game and type `/dwd`.

If you had an older DWD, delete its `DWD` folder first. Your sessions are saved somewhere else.

***
## Commands

* `/dwd` opens or closes the small window
* `/dwd start`, `/dwd stop`, `/dwd save`, `/dwd discard` do the same as the buttons
* `/dwd home`, `/dwd history`, `/dwd compare`, `/dwd settings` open that page
* `/dwd tour` starts the tour
* `/dwd demo` turns sample data on or off
* `/dwd lock` / `/dwd unlock` locks the small window in its place
* `/dwd reset-window` puts both windows back
* `/dwd status` shows the current numbers in the chat
* `/dwd check` is a test for the case that DWD does not count
* `/dwd about` opens the About page: the suite and links
* `/dwd help` lists all commands

***
## Why "DWD"?

The addon had its three letters before it had a name. D, W, D sit right under your fingers on WASD, so `/dwd` is typed in a second between two pulls. The full name came afterwards to fit the letters: **Ding When Done**. That's the whole idea: keep grinding, and DWD tells you when you're done and the ding comes.

***
## Credits

DWD started with a friend who plays a mage and wanted to compare AoE grinds: which packs of mobs give the most XP? Thank you for the idea!

***
## WASD AddOn Suite

Four small addons for World of Warcraft: Forever, each made for one job. Same look, same version, an update every second Saturday.

| Addon | Type | What it does |
|---|---|---|
| [**AWA** - Azeroth Weighing & Assay](https://github.com/3mbr4ce/awa) | `/awa` | Counts the ore and herbs you gather and tells you what they are worth. |
| [**DSD** - Deal Some Death](https://github.com/3mbr4ce/dsd) | `/dsd` | Tracks your world PvP kills, deaths and assists, and shares them with your friends. |
| [**DWD** - Ding When Done](https://github.com/3mbr4ce/dwd) | `/dwd` | Shows the time and kills left until your next level. |
| [**WSW** - Whisper Some Wishes](https://github.com/3mbr4ce/wsw) | `/wsw` | Asks players near you for buffs and portals with one click. |

I build these addons for the way I play: small, simple, and each one made for one job. I still use plenty of other addons too. If you were looking for something this simple, they are for you as well.

***
## Author

Made by **3mbr4ce**. Find all my addons on [CurseForge](https://www.curseforge.com/members/3mbr4ce/projects) and everything else on [Linktree](https://linktr.ee/3mbr4ce).

Found a bug or have an idea? Open an [issue on GitHub](https://github.com/3mbr4ce/dwd/issues).

***
## Support

DWD is free, like everything in the WASD AddOn Suite. If it makes your time in Azeroth a bit more fun, feel free to buy me a coffee. No obligation at all.

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/T1Y62C3ZJB)

***
## License

© 2026-2027 3mbr4ce. All rights reserved. You may download DWD from its official pages (CurseForge and the GitHub releases) and use it in World of Warcraft. Please do not copy, modify or redistribute it without written permission.

***
<sub>**Made with the help of AI.** I'm a generalist. I grew up with PCs and have been experimenting with all sorts of software since 2000, and in another community I'm a 3D artist who makes visual novels. So I know both sides: AI has hurt real artists of all kinds, and I take that seriously. I think the problem is the people who abuse it, not the tool. In the right hands, and in artists' hands too, it opens doors to so much more.</sub>
