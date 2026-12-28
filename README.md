# Cozy Fishing Game (untitled)

A relaxing 3D controller game about paddling, fishing, and befriending one tabby cat.
**Status: paddling prototype playable. Fishing, the cat, and everything else are still design only.**

Play: `./row` (needs Godot 4.8). Try the buoy race experiment: `./row race`. [All commands](commands-to-play-edit-and-test.md). Change how paddling feels: `game/boat/paddling_tuning.tres`.

New here? Read [the one-pager](docs/game-design-one-pager.md), then open only the file your task needs.

## Where everything is

```
NOTES-what-to-do-next.md                        start here to pick up where we left off
commands-to-play-edit-and-test.md               how to run everything
row                                             the short command itself
game/                                           the Godot project, grouped by feature
docs/
  game-design-one-pager.md                      the whole game on one page
  cozy-rules-never-break.md                     limits every feature must respect
  gameplay/
    controller-button-map.md                    every input, by mode
    paddling-and-boat-movement.md
    casting-and-fish-fighting.md
    core-loop-and-day-night-cycle.md
    fish-behavior-trophies-and-release.md       includes feed / mount / release
    upgrades-and-progression.md
    water-and-island-restoration.md
  cat-and-story/
    cat-behavior-trading-and-growth.md
    opening-sequence-first-day.md
    story-and-lore.md
  world/
    coves-and-island-layout.md
  art-and-audio/
    visual-style-and-sound.md
  production/
    decisions-made-and-why.md
    open-questions-not-decided.md
    build-order-and-prototype-goals.md
    godot-folder-structure-and-naming.md        where future code goes
```

## Rules for keeping this findable

1. Name files after what someone would search for. No `notes.md`, `misc.md`, or `final-v2.md`.
2. One topic, one home. Link to a fact instead of repeating it. The one-pager is the only summary.
3. Mark ideas **[Agreed]** or **[Proposed]**. Only the game's owner can make something Agreed.
4. When a decision changes, update the topic file and `decisions-made-and-why.md` together.
5. When adding, renaming, or removing a file, update the map above.
