# Godot folder structure and naming

**[Agreed]** Built in Godot, tracked with git, PC first.

**[Proposed]** Planned layout. None of these folders exist yet; create each one when it is first needed.

Group files by **game feature**, not file type, so a feature's scene, script, and settings sit together.

```
game/
  project.godot
  boat/         boat_movement.gd, paddle_stroke_timing.gd
  fishing/      cast_windup_and_throw.gd, fish_fight.gd, line_tension.gd
  fish/         fish_behavior.gd, species/<species_name>.tres
  cat/          cat_behavior.gd, cat_trading.gd, cat_growth.gd
  world/        coves/<cove_name>/, water/, day_night_cycle.gd
  restoration/  cove_health.gd, buildings/
  player/       controller_input.gd, player_camera.gd
  ui/           fish_journal/
  save/         save_and_load.gd, released_fish_records.gd
  audio/        music/, sfx/
  shared/       only things used by three or more features
tests/          mirrors game/
```

- Use `snake_case` for game files and `kebab-case` for docs.
- Name scripts after what they do: `line_tension.gd`, not `manager.gd` or `utils.gd`.
- Keep tunable numbers in resource files or exported variables, not buried in code.
