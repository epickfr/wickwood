# Wickwood

A tiny top-down survival roguelike made in Godot 4.

You are a candle in a haunted house. Your flame drains on its own. Grab wicks to keep it lit, and don't let the ghosts touch you.

After about 25 seconds, shades start spawning: they creep slowly, flash red as a windup, then lunge in a straight line before recovering. They're worth 75 in a flare instead of 50.

After about 15 seconds, mites start spawning: small fast clinger enemies. They don't kill on touch - they latch onto you and drain about 8 wick per second each, orbiting the candle until you flare them off (or die from the drain). They're worth 50 in a flare.

Enemies no longer pop in out of nowhere: 3 seconds before one spawns, a transparent pulsing danger zone appears at its edge spot with a translucent arrow pointing right at it, colour-coded by enemy type (pale blue ghost, red shade, purple mite). The enemy materialises there when the 3 seconds run out.

Caltrops pick up off the floor (3 charges per pickup, max 9). Press C to drop a temporary patch at your feet: ghosts, shades and mites inside are slowed to 35% speed, and any enemy that lingers in the patch for 0.8s is killed. Patches last 7 seconds.

## Run

Open the folder in Godot 4.8 or run Godot with `--path` pointed at this folder.

## Controls

- ENTER (or SPACE) on the title screen: start a run
- WASD or arrow keys: move
- SPACE: flare - burns 25% wick, clears nearby ghosts for 50 points each (75 for shades)
- MOUSE: walk near clutter (bottles, books, chalices), click it to pick it up, click again to fling it at your cursor. It shatters on a ghost or shade and kills it.
- Rare powerups appear on the floor with a timer bar: HASTE (speed up 6s), BLAZE (free flares 6s), CHILL (ghosts slowed 4s). Pick them up by touching them.
- C: place a caltrop patch at your feet. Caltrop pickups give 3 charges (max 9); charges show on the HUD.
- TOTAL ASH is shown as a badge in the top-right of the main menu (and on the shop and game over screens), and during a run it sits left of SCORE in the top HUD.
- Upgrade draft: first at 150 score, then the gap grows by 75 each time (150, 375, 675, 1050...). Pick one of three cards with 1, 2 or 3
- R: restart after your flame goes out
- M: go back to the main menu from the game over screen
- S (main menu): open the shop. Every run's score is banked as ash (saved to disk in `user://wickwood_save.json`). Three tabs (TAB or LEFT/RIGHT cycles through them):
  - CANDLES: 6 candle variants with different flare/drain/speed/score twists.
  - LEVELS: 6 arena levels that repaint the whole room and bend a rule - DUSTY PARLOUR (free, classic), CANDLELIT CELLAR (800 ash, wick pickups +10), MOONLIT GARDEN (1600 ash, enemies 12% slower, drain 10% faster), EMBER ATTIC (3000 ash, enemies 15% faster, score +30%), FROZEN HALL (4500 ash, flare radius +25%, drain 15% faster), THE VOID (7000 ash, ghosts spawn 25% faster, score +50%).
  - REBIRTH: burn everything for a permanent ash bonus. Costs 10,000 ash the first time and doubles with each rebirth (10k, 20k, 40k, 80k...). Press 1 to pay it: your ash total, owned candles, owned levels and equipped picks reset to the start (EMBER / DUSTY PARLOUR), and every run from then on banks +0.25x more ash per rebirth (x1.25, x1.50, x1.75...). It only touches ash, never score. The multiplier shows on the menu badge, the menu line and the game over banked line, and is saved with your progress.
  - Press 1-6 to buy or equip the row in the CANDLES / LEVELS tabs, ESC to go back.
  - Each candle has its own look in the arena (body shape/colour, wax trim, flame colour and glow): EMBER classic white/orange, TALLOW squat cream with drips, BEESWAX gold striped, VIGIL tall crimson with gold bands, HOLLOW narrow dark with a hollow slot and cyan flame, BLACKLIGHT black-violet with a purple halo.
  - During a run the HUD text tints to match the active level's palette. Menu, shop and game-over screens keep their own colours.

## Files

- `project.godot` - Godot project config
- `main.tscn` - the only scene
- `main.gd` - all the game logic and drawing
