# JustSwing 0.5.1

A standalone, account-wide weapon swing timer for World of Warcraft Forever. Each reported swing starts a countdown. Bars can fill or drain while the remaining seconds count down. There are no libraries or required addons.

## Installation

1. Place the JustSwing folder under `World of Warcraft\_forever_\Interface\AddOns\`. The file path should end in `AddOns\JustSwing\JustSwing.toc`, without a second JustSwing folder.
2. Include the Media directory and restart the client after installation or when adding new textures. Enable JustSwing in AddOns at character select. For Lua-only changes use `/reload`.
3. Log in and use `/js` to configure the bars. By default nothing appears until you swing in combat.

## Controls

- `/justswing` or `/js` opens or closes settings. Drag the panel by its background.
- In **Options → AddOns → JustSwing**, click **Open JustSwing Settings** to close the game options and open the same window. Apply or undo pending changes first. During combat, close game options and use `/js`. The shortcut also works if native category registration is unavailable.
- Check **Preview** outside combat. Uncheck **Lock position**, drag the sample bars, then lock again. Preview pauses during combat and ends when the panel closes.
- **Fill** starts empty and grows to the right. **Drain** starts full and shrinks toward the left. Remaining time rounds up to the next tenth, keeping exact tenths unchanged and showing at least 0.1 while a swing is active. Switching modes also reverses the static preview proportions. New installations and resets use Fill. Upgrades from 0.1.0 keep Drain and saved customizations.
- Select a preset to apply its height, color, label and time defaults. A gold underline marks each active choice. Width, opacity and progression stay unchanged when switching presets.
- Click the **Color** swatch to open the native WoW picker. Changes appear immediately. Cancel restores the original color. Use the separate opacity slider for the entire bar group. If the picker is unavailable, the swatch reports this in chat.
- Toggle **Weapon labels** (MH, OH, R) and **Remaining time** independently. Off-hand and ranged bars can each be hidden. Visible bars stack in main, off, ranged order.
- **Hide outside combat** is checked by default. Uncheck it to keep static tracks and optional labels visible outside combat, without fill, countdown or animation. Changes apply immediately. Preview overrides this choice outside combat and shows sample bars even for unequipped weapons.
- Idle main-hand includes unarmed melee. Idle off-hand and ranged require enabled bars and a recognized weapon in slot 17 or 18. Shields, held items and relics are excluded. If equipment details are unavailable, only recognized weapons appear alongside main-hand. In combat only active swings appear, regardless of idle equipment detection.
- Changes apply immediately. **Reset to defaults** also resets position. WoW saves `JustSwingDB` at logout or UI reload. Preview and debug are session-only.
- `/js debug` toggles local chat diagnostics, off by default. It prints client info, unavailable registrations, timestamps, swing types and durations, speed readings or restrictions, combat transitions and weapon changes. It does not collect combat statistics.

### Presets

Classic is the default at 220 × 16. All presets share one renderer. Existing saved sizes and colors are preserved on upgrade. Reselect a preset to use its latest defaults.

| Preset | Height | Appearance | Labels and time |
| --- | ---: | --- | --- |
| Classic | 16 | One gold frame around the stack, ornamental corners, warm amber on recessed brown tracks and ivory lettering | On |
| Modern | 14 | Rounded translucent tracks, blue gradient and bright leading edge | On |
| Minimal | 3 | Thin high-contrast line with a small moving tick | Off |
| Dark | 18 | Separate riveted gunmetal housings and brushed steel fills | On |
| Silver | 16 | Engraved silver points, sapphire insets, cool blue fill and a pale illuminated edge | On |
| Iron | 18 | Forged plates, copper fittings and rivets, crimson fill and a warm leading edge | On |

Width includes the outer frame. Height controls each row. Classic and Silver add six units above and below the stack, Iron adds seven. Silver and Iron reserve 12 units on either side for their end caps. Thin rows reserve space for text when enabled. The shared renderer slices and tints original 32-bit TGA textures in Media. No external texture library is required.

The six preset buttons occupy two rows. Silver and Iron use the existing settings format. Upgrading keeps your selected preset, custom colors, dimensions and position.

## Compatibility and timing limits

The installed wowf executable reported 1.60.1.71619. Interface 16001 matches multiple local Forever manifests. The [Forever swing API reference](https://wowaddons.gg/forever-api/C_SwingTimer) reviewed for that same build documents `PLAYER_SWING(swingDuration, swingType)` with MainHand 0, OffHand 1 and Ranged 2. JustSwing prefers the client enum and measures seconds from event receipt. In earlier in-game testing, timing matched a reference addon in the scenarios tested. The automated checks for 0.5.1 simulate events and UI behavior. They cannot establish which attacks generate live events or confirm the updated display in-game.

- Only a readable positive player swing starts a countdown. No Retail combat-log dependency, spell-name matching, guessed opening swing, or automatic repetition. If registration fails, preview still works.
- There is no hit/miss result in this payload. Hits, misses and avoided attacks get identical handling **if emitted**. Check actual event coverage against the combat log. Extra attacks and abilities emitting the same event cannot be distinguished. Off-hand and ranged require their own events. Ranged measures the reported interval, with no wind-up or projectile correction.
- On player speed events, [Forever unit APIs](https://wowaddons.gg/forever-api/Unit) supply updated durations when readable. The timer preserves the fraction left. Missing, invalid or secret readings leave it unchanged. The next readable swing corrects drift. Mid-swing haste behavior needs live comparison.
- A change in equipment slot 16 or 17 clears both melee estimates, and slot 18 clears ranged. Tracking resumes at the next swing. If `PLAYER_EQUIPMENT_CHANGED` cannot be registered, swap detection and immediate idle equipment refresh are unavailable. Swing events and settings remain usable. Check `/js debug` for unavailable events. Death and world entry clear all estimates. Combat transitions change visibility without discarding an opening swing.
- Stops, interrupts, movement, parries and special ability resets have no speculative rules. Without another swing notification the current estimate can remain until expiry. No out-of-range or target-change reset. A bar indicates elapsed weapon time only.

## In-game test checklist

1. Temporarily isolate JustSwing from other swing displays. Use `/run print(GetBuildInfo())` to compare build and interface, then `/js debug`. Check for registration warnings or Lua errors.
2. Open `/justswing` and enable preview. Try all presets, then toggle labels, seconds and both secondary bars. Change Fill to Drain and check that all widths reverse while the displayed times stay fixed. Try the swatch twice, first cancelling and then accepting a color. Unlock, drag, relock, close and `/reload`. Reopen preview to confirm saved appearance, direction and position. Close it and re-enable debug after reload.
3. Equip a single melee weapon. Auto-attack a suitable target for at least ten attempts. Compare each combat-log auto-attack, including a miss or avoidance when one occurs, to a single main event. Try both directions and switch mid-swing. Confirm the time continues counting down without restarting. Compare consecutive timestamps to reported seconds during uninterrupted attacks.
4. Take incoming hits and use an unrelated instant ability between swings. Neither should start a new interval. Stop attacking mid-cycle, move away, then resume. Check that the last countdown expires once and the next swing restarts it. Repeat with an interrupted cast and any suspected reset skill. Record differences.
5. Dual wield different speeds if possible. Check that off events restart only the off-hand bar. Hide and restore it during combat. With a supported ranged weapon, repeat using automatic shots and look for ranged events. Missing events mean that path remains unverified.
6. Apply and lose a haste effect during a swing. Compare speed diagnostics and remaining fraction before and after. Swap a weapon mid-countdown and check that stale bars disappear until a new event.
7. With Preview off, leave combat and toggle Hide outside combat. Check that empty tracks appear immediately when unchecked, remain after the previous swing expires and survive `/reload`. Swap a weapon for a shield or relic and check the corresponding idle row disappears. Confirm Preview overrides hiding only outside combat. Test death or a world transition for stale countdowns. Toggle debug off.

For a discrepancy, note build, class, weapon speeds, ability, combat-log outcome and nearby JustSwing timestamps. Record which values were restricted.

## Source and tests

The TOC loads modules into a private addon namespace.

| Module | Responsibility |
| --- | --- |
| UI/Presets.lua | Ordered style definitions |
| Core/Settings.lua | Schema 2 defaults, upgrade from schema 1, validation, preset application and account storage |
| Core/SwingTimer.lua | Independent deadlines, remaining time, speed adjustment and change notification |
| UI/SwingBar.lua | Shared renderer, draggable anchor, static samples and active-only animation |
| UI/Options.lua | Native AddOns launcher, lazily created settings panel and interactions |
| Core/Core.lua | Startup, slash commands, event filtering, API guards and diagnostics |

Run `lua tests/run.lua` from this directory with Lua 5.1 or later. Tests exercise timing, decimal boundaries, settings migration, event registration failures, debug output, picker callbacks and texture fallback. Mock frames check dragging, locking, sliders, reset, preview cleanup, idle visibility, combat transitions, equipment changes, all six presets, Silver and Iron persistence, one to three rows at widths 80, 170, 220 and 500, and the native launcher. Check actual rendering and menu integration in-game. Tests are excluded from the TOC. For distribution package the TOC, Core, UI, Media, README and LICENSE inside JustSwing.

## License

**All Rights Reserved.** You may download, install and use JustSwing free of charge. For materials copyrighted by Albert Ugarph, redistribution, modification for redistribution and reuse of protected source code or artwork require his permission unless applicable law or platform terms permit otherwise. See [LICENSE](LICENSE) for the full terms.
