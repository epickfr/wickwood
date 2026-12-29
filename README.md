# Wickwood

A tiny top-down survival roguelike made in Godot 4.

You are a candle in a haunted house. Your flame drains on its own. Grab wicks to keep it lit, and don't let the ghosts touch you.

After about 25 seconds, shades start spawning: they creep slowly, flash red as a windup, then lunge in a straight line before recovering. They're worth 75 in a flare instead of 50.

## Run

Open the folder in Godot 4.8 or run Godot with `--path` pointed at this folder.

## Controls

- ENTER (or SPACE) on the title screen: start a run
- WASD or arrow keys: move
- SPACE: flare - burns 25% wick, clears nearby ghosts for 50 points each (75 for shades)
- MOUSE: walk near clutter (bottles, books, chalices), click it to pick it up, click again to fling it at your cursor. It shatters on a ghost or shade and kills it.
- Rare powerups appear on the floor with a timer bar: HASTE (speed up 6s), BLAZE (free flares 6s), CHILL (ghosts slowed 4s). Pick them up by touching them.
- Upgrade draft: first at 150 score, then the gap grows by 75 each time (150, 375, 675, 1050...). Pick one of three cards with 1, 2 or 3
- R: restart after your flame goes out
- M: go back to the main menu from the game over screen
- S (main menu): open the shop. Every run's score is banked as ash (saved to disk in `user://wickwood_save.json`), spend it on 6 candle variants with different flare/drain/speed/score twists. Press 1-6 to buy or equip, ESC to go back

## Files

- `project.godot` - Godot project config
- `main.tscn` - the only scene
- `main.gd` - all the game logic and drawing
