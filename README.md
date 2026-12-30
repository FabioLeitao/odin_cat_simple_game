# odin_cat_simple_game

Seguindo dicas do curso de raylib com odin

https://zylinski.se/posts/gamedev-for-beginners-using-odin-and-raylib-1/

https://pkg.odin-lang.org/vendor/raylib/

## Build & Run

```bash
# Build
odin build game.odin -file -out:cat_game

# Run
./cat_game

# Run directly (no binary)
odin run game.odin -file
```

## Controls

- **LEFT / RIGHT**: Move
- **SPACE**: Jump (when grounded)
- **F2**: Toggle editor mode (add/remove platforms with mouse)

## Features

- Platformer gameplay with gravity and collision
- Level editor (F2 to toggle, LEFT click to add, RIGHT click to remove)
- Animation (idle and run)
- Memory leak tracking via `mem.Tracking_Allocator`
- Level persistence to `level.json` on exit

## Structure

- `game.odin` - Main game logic (init, update, draw, shutdown)
- `level.json` - Persisted level data (platforms)
- `cat_run.png` / `cat_idle.png` - Character sprites (4 and 2 frames respectively)
- `platform.png` - Platform sprite
