# Bit Survivors — Agent Instructions

## Git restrictions (mandatory)

Do **NOT** run any git commands that read from, write to, or modify the repository. Specifically:

- `git push`
- `git pull`
- `git commit`
- `git add`
- `git reset`
- `git checkout` / `git switch`
- `git merge`
- `git rebase`
- `git clone`
- `git fetch`
- `git stash`
- `git branch`
- `git tag`
- `git remote`
- `git init`
- Any `git` invocation via shell tools (e.g. `git ...`, `git -c ...`)

If you need to inspect repository state, read files directly using the read tool. Do not use `git log`, `git diff`, `git status`, or `git show`.

## Why

This project is managed externally. All repository changes are applied through the harness, not by the coding agent. Running git commands can corrupt the working tree or diverge from the intended change set.

## Exceptions

None. If a task appears to require git, stop and ask the user instead.

## Efficiency & Token-Saving Rules

- **Search before reading**: Never read large files (`db.gd`, `main.gd`, `boss.gd`, `GAMEDATA.md`, `CHANGELOG.md`) in full. Use `Select-String` to locate exact lines, then read only the relevant ~30–80 line range.
- **No re-reading**: Do not re-read files or sections you already read or just edited in the same session unless an edit failed.
- **Batch tool calls**: Combine independent `read_file`, `edit_file`, and `write_file` calls in parallel in a single turn. Use `edit_file`'s `Edits` array to apply multiple changes to one file in a single call.
- **Cap shell output**: Pipe noisy `Select-String` / test commands through `Select-Object -First 40` or `-Last 20` (or match only `OK|FAIL|ERROR`) so terminal output never bloats context.
- **Keep replies concise**: Report only changed files (with clickable links) and test summary lines. Do not re-quote code or repeat plans already in `TODO.md`.
- **Docs**: Track task progress in `TODO.md` (check off completed items only). Only update `GAMEDATA.md` and `CHANGELOG.md` when explicitly asked.
- **Tests**: Do not run the full test suite on small visual/tuning edits unless asked. When testing, run only the relevant flag(s) and filter output to pass/fail summary lines.
- **No unnecessary subagents**: Handle 1–4 file tasks directly instead of spawning subagents.
- **Check `TODO.md` first**: Read only the active phase section of `TODO.md` before starting a new phase instead of exploring the whole repo.

## Quick Project Reference

- **Godot CLI**: `E:\godot\Godot_v4.7.2-stable_win64_console.exe`
- **Test command**: `& "E:\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -- <flag>`
  - Flags: `--smoketest`, `--weapontest`, `--enemytest`, `--uitest`
- **Key files**:
  - `scripts/data/db.gd` — all stats, rosters, boss schedules, weapons, passives, tuning constants
  - `scripts/main.gd` — run loop, pools, spatial grid, spawning, flyby flocks, level-ups
  - `scripts/entities/boss.gd` — boss AI & all 15 signature attacks (`_tick_special`)
  - `scripts/entities/boss_hazard.gd` — boss orbs, telegraphs, zones, rings
  - `scripts/entities/enemy.gd` — mob AI, separation, `make_flyby()`, `make_goblin()`
  - `scripts/entities/player.gd` — movement, damage, i-frames, slow
  - `scripts/systems/enemy_spawner.gd` — wave eras, timed & random events, boss schedule
  - `scripts/weapons/weapon.gd` — weapon firing & behaviors
