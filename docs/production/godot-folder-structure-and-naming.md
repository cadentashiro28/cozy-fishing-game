# Godot folder structure and naming

**[Agreed]** Built in Godot, tracked with git, PC first.

Group files by **game feature**, not file type, so a feature's scene, script, and settings sit together.

## Exists now

```
game/
  project.godot
  play-prototype.sh
  boat/     boat_movement.gd                  physics, steering, shore, floating
            paddle_stroke_timing.gd           stick and trigger timing for one paddle
            paddling_tuning.tres              every feel number, safe to edit
            paddling_tuning.gd                what each number means
            paddle_visuals_and_splash.gd
            paddle_sounds_and_rumble.gd
            hull_placeholder_shape.gd
  player/   controller_input.gd, player_camera.gd
  world/    paddling_lake.tscn                the main scene
            lake_ground_shape.gd              where land and water are
            lake_scenery.gd                   placeholder land, trees, lighthouse
            water/                            wave math and water shader (must match)
  race/     buoy_race.tscn                    experiment: a timed race on the same lake
            race_course.gd                    track path, ropes, and obstacle positions
            buoy_race.gd                      laps, times, crashes
            lap_recording.gd                  writes down a lap and saves the best one
            ghost_boat.gd                     see-through boat that replays the best lap
            race_course_shapes.gd             placeholder buoys, rocks, start gate
            race_hud.gd                       timer and speed
  ui/       prototype_help_and_debug.gd
  tests/    test_paddling_feel.gd, test_buoy_race.gd, capture_screenshots.gd
```

## Planned [Proposed]

Create each folder when it is first needed.

```
game/
  fishing/      cast_windup_and_throw.gd, fish_fight.gd, line_tension.gd
  fish/         fish_behavior.gd, species/<species_name>.tres
  cat/          cat_behavior.gd, cat_trading.gd, cat_growth.gd
  world/        coves/<cove_name>/, day_night_cycle.gd
  restoration/  cove_health.gd, buildings/
  ui/           fish_journal/
  save/         save_and_load.gd, released_fish_records.gd
  audio/        music/, sfx/
  shared/       only things used by three or more features
```

## Replacing placeholder sounds

Put a `.wav` or `.ogg` with one of these names in `game/audio/sfx/` and it is used automatically:
`paddle_stroke`, `paddle_boost`, `hull_glide_loop`, `hull_crash`.

## Naming

- Use `snake_case` for game files and `kebab-case` for docs.
- Name scripts after what they do: `line_tension.gd`, not `manager.gd` or `utils.gd`.
- Keep tunable numbers in resource files or exported variables, not buried in code.
