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
            hull_placeholder_shape.gd         the boat, and its paint color
            oar_shapes.gd                     oars and the sweep paddle, with realistic blades
            boat_bumping.gd                   two boats nudging apart
            bow_spray.gd                      foam at the bow after a perfect boost
  player/   controller_input.gd, player_camera.gd
            player_devices.gd                 which player has which controller or keyboard
            face_button_swap.gd               remembers controllers with swapped buttons
            split_screen.gd                   two views and the white bar
  world/    paddling_lake.tscn                the calm lake
            one_or_two_players.gd             adds player 2 to the lake or race
            lake_ground_shape.gd              where land and water are
            lake_scenery.gd                   placeholder land, trees, lighthouse
            water/                            wave math and water shader (must match), laid in tiles
            surface_looks.gd                  what wood, bark, stone, and paint look like
            shape_builder.gd                  turned, curved, and soft-edged shapes
            scattered_copies.gd               draws many copies of one shape cheaply
            ground.gdshader                   grass, sand, and lake bed
            plants/                           plant shapes, looks, and the scripts that draw their pictures
                                              forest.gd picks the level of detail for each tree
            sky/sunny_sky.exr                 the sky picture, which also lights the lake
            textures/                         bumpy surfaces, splash shapes, and curl noise
            bake_sky_and_textures.gd          redraws the sky and textures
  effects/  splash.gd                         every splash: drops and mist, run on the graphics card
            splash_motion.gdshader            how they move
            splash_look.gdshader              how they are drawn
            splash_over_life.tres             size and fade curves, safe to edit
  race/     buoy_race.tscn                    a timed race on the same lake, with its own plain look
            race_course.gd                    turns a track into its path, ropes, and obstacles
            tracks/                           one file of numbers for each track
            lessons/                          the same for lessons, plus their prompts
            lesson_display.gd                 shows the prompts, with moving sticks or keys
            buoy_race.gd                      laps, times, crashes
            lap_recording.gd                  writes down a lap and saves the best one
            ghost_boat.gd                     see-through boat that replays the best lap
            race_course_shapes.gd             placeholder buoys, rocks, start gate
            race_scenery.gd                   the lake drawn plainly for the race
            race_hud.gd                       timer and speed
  fishing/  fishing_lake.tscn                 experiment: the lake with a rod
            fishing.gd                        rod out, cast, bite, fight, catch
            cast_windup_and_throw.gd          casting rules
            bait_rigging.gd                   tracing the bait on, and grading it
            fish_fight.gd                     fight rules: drag, line, tricks
            fish_flight.gd                    flying a tired fish in, flips and catching
            rod_and_line_visuals.gd, lure_splash.gd, fishing_sounds.gd, fishing_display.gd
  fish/     fish_species.gd                   each species and how it fights
            fish_body.gd                      a low-poly fish
            fish_school.gd                    fish wandering near the boats
  online/   race_server.gd                    rooms, results, and passing positions along
            race_connection.gd                one game's line to the server, and the shared clock
            online_messages.gd                what they say to each other
            online_race.gd                    countdown and standings, added to the buoy race
            other_boat.gd                     a friend's boat, predicted to where it is now
  ui/       main_menu.tscn, main_menu.gd      the main scene, and the server when started with -- server
            prototype_help_and_debug.gd
  tests/    test_paddling_feel.gd, test_buoy_race.gd, test_two_players.gd, test_fishing_rules.gd,
            test_fishing_scene.gd, test_bait_and_buttons.gd, test_fish_flight.gd, test_online_race.gd, test_menu.gd, test_waves.gd, test_shapes.gd, slow_network.gd (a pretend bad connection), fishing_bot.gd (plays for the tests), capture_screenshots.gd,
            measure_visuals.gd                speed and pictures from fixed places
```

## Planned [Proposed]

Create each folder when it is first needed.

```
game/
  fish/         species/<species_name>.tres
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
