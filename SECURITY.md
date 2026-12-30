# Security Policy

## Supported Versions

- **Odin**: dev-2026-07-nightly (compiled with `odin build game.odin -file -out:cat_game`)
- **Raylib**: vendor:raylib (dev-2026-07)
- **JSON**: core:encoding/json (ships with Odin)

## Security Notes

- The game reads `level.json` from the current directory. Ensure the file is trusted before loading.
- The tracking allocator logs memory leaks to stderr on shutdown. Do not ship with leaks disabled.
- The game writes `level.json` on exit. Ensure the filesystem is readable/writable.

## Reporting a Vulnerability

You can submit a vulnerability issue by creating an issue in the Issues tab.
