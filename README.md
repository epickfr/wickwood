# Wickwood

A tiny top-down survival roguelike made in Godot 4.

You are a candle in a haunted house. Your flame drains on its own. Grab wicks to keep it lit, and don't let the ghosts touch you.

After about 25 seconds, shades start spawning: they creep slowly, flash red as a windup, then lunge in a straight line before recovering. They're worth 75 in a flare instead of 50.

## Run

Open the folder in Godot 4.8 or run Godot with `--path` pointed at this folder.

## Controls

- ENTER (or SPACE) on the title screen: start a run
- WASD or arrow keys: move
- SPACE: flare - burns 25% wick, clears nearby ghosts for 50 points each
- Upgrade draft: first at 150 score, then the gap grows by 75 each time (150, 375, 675, 1050...). Pick one of three cards with 1, 2 or 3
- R: restart after your flame goes out

## Files

- `project.godot` - Godot project config
- `main.tscn` - the only scene
- `main.gd` - all the game logic and drawing
