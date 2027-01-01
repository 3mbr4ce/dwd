# Changelog

## 5.0.0 (2027-01-01)
**Welcome to the WASD AddOn Suite.** AWA, DSD, DWD and WSW now belong together: same look, same version number, and an update every second Saturday.

### New
* DWD is now part of the WASD AddOn Suite by 3mbr4ce.
* The About page shows all four addons of the suite, in English and German: Settings > About DWD, or `/dwd about`.
* DWD has the look of the suite: one big window with Home, History, Compare and Settings, and the small window in the same style.

### Changed
* The extra window for the advanced comparison is gone. In depth and Plan a session are now pages of Compare, always there.
* The corner for changing the window size is gone. Window size is a slider in Settings > General.
* The settings are sorted into fewer pages, with a search. Rarely used ones are behind "Show all settings".
* The tour is shorter: 11 steps instead of 39.
* No donation link in the game any more. Linktree stays.
* Your sessions and settings from 3.0.0 stay. If you never changed the number size, it gets the new, bigger one.

## 3.0.0 (2026-12-18)
* About, README and LICENSE now link to Linktree, my addons on CurseForge and Ko-fi.
* The About text points to CurseForge for my other addons.

## 0.4.0 (2026-12-13)
New
* **Demo mode** (Settings > General or `/dwd demo`): ten made-up sessions, a running session, a filled XP bar and a
  ready comparison. Nice for trying everything out and for screenshots. Nothing is saved, your own data is back as
  soon as you turn it off.
* **DWD in the game's Options > AddOns**: logo, buttons to open DWD's settings or history, the About text and links
  to copy. `/dwd about` jumps there, Settings > About has a button for it too.
* **ESC closes DWD**, like any other window.
* **Resize grip** in the bottom-right corner of the big window: drag to make it wider or taller, double-click for the
  default size. The history shows as many rows as fit.
* **Addon compartment**: DWD is in the addon list under the minimap.
* **Minimap button tooltip** shows what DWD is doing right now (running, not saved yet, or how many sessions are saved).
* New icon and logo, bigger title bar with name, `/dwd` and version in the big window.
* About text and links updated (Linktree, YouTube, DSD, DWD and AWA on GitHub).
* Tour: 39 steps, now also for demo mode, the Options page and the resize grip.

Changed
* The second look is now called **Blizzard** (was Classic Forever).
* Dangerous buttons say "Sure? Click again" and go back to normal after 4 seconds.

## 0.3.0 (2026-12-13)
New
* **STOP -> name -> SAVE.** STOP opens a popup with a default name (zone + date) you can change. SAVE (or Enter) stores
  the session in the history under that name and starts a fresh session. DISCARD (click twice) throws it away.
  The RESET button is gone: once stopped, the STOP button turns into SAVE. Level-ups open the popup too (without
  taking the keyboard). Unsaved sessions survive a reload and the popup comes back.
* **History**: name column, rename with the pencil, A / B to add to Compare, x to delete.
* **Window grows downwards**: the top-left corner is fixed, tabs of different height never move the window up.
* **Advanced comparison in its own tall window** right of DWD (kill log, mobs, details for A or B, as many rows as fit).
  The simulator stays under the comparison table.
* **Layout editor** (Settings > Layout): the small window live; click any part to remove it or bring it back, drag
  rows to reorder them. Without icon, title, /dwd and lock the title bar disappears and - / + and X move down.
  Small window width, number size, compact spacing.
* **XP bar** (off by default): segmented, no text, tooltip with current / needed / rested / session XP; segments,
  height, width, gap, colour, rested and session highlight.
* **Visibility**: always / hide in combat / only in combat, hide while resting, fade out when the mouse is away,
  layer (strata), keep on screen.
* **Minimap button** (left: show / hide, right: settings, drag to move).
* **Tour**: 36 steps through every button and tab, background darkened, speech bubble. Offered on first start,
  also in Settings > General and `/dwd tour`.
* **About** (Settings > About): by 3mbr4ce, with YouTube, Twitch, Linktree and AWA links to copy.
* Settings now have 8 sub-tabs in two rows.

Fixed
* Compare (Modern style): the column of the session that is not highlighted was covered by its background. All
  values now sit above the column backgrounds.

Changed
* `/dwd reset` now discards the stopped session; new `/dwd save`, `/dwd discard`, `/dwd tour`.
* Saved position is now the window's top-left corner (older positions are converted on the first load).

## 0.2.0 (2026-12-13)
New
* **Session total** in the timer's bottom line: "Total: N XP", all mob-kill XP since START.
* **+ / - toggle** next to the X: DWD starts minimized; + opens the big window, - shrinks it again.
* **History tab**: the last 50 sessions are saved automatically (STOP, level-up, RESET, logout) with date, level,
  zone, time, kills, XP and XP/min. Best session highlighted, tooltip details, delete one or clear all. A running
  session can be compared too.
* **Compare tab**: pick two sessions (A / B), Reset to start over. Full stat table with differences, normalised by
  time: XP/min, XP/hour, XP/kill, kills/min, seconds/kill, XP each session would make in the other one's time, time
  for 1,000 XP. The more profitable session gets a green border and a plain verdict ("Session B is more profitable, +1.3 % XP per minute").
* **Advanced comparison** (Settings toggle, off by default): kill log (sequence, time, mob, XP, running total),
  XP per mob, in-depth numbers (min / median / max XP per kill, gaps between kills, first vs second half pace)
  and a **simulator** with sliders for session length, play time between breaks and break length (projected XP,
  kills, XP/hour with breaks, XP lost to breaks, time to ding) for A and B side by side.
* **Settings tab** with sub-tabs: Appearance (Modern or Classic Forever style, background opacity, window size,
  font size), Language, Comparison, General (lock, debug, clear history).
* **Language switch, live**: English / Deutsch / follow the game client. All texts change instantly, no /reload,
  independent of the client language. Also `/dwd lang en|de|auto`.
* **Classic Forever style**: Blizzard dialog border, dark tinted background, red panel buttons, gold text.
* New slash commands: `/dwd expand | collapse | history | compare | settings | lang | skin`.

Unchanged
* Only mob kills count (kill = XP change + kill message; quest XP ignored), auto-stop on level-up, RESET before the
  next START. The mob name is only read for the kill log and never decides whether XP counts.

Notes
* SavedVariables `DWDDB` gets `history` and new settings; v0.1 data is kept.
* Sessions saved before 0.2 have no kill log (the advanced views say so).
