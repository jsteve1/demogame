# HELLHAUL

An endless wasteland convoy game made in Godot 4. You drive a tanker carrying three
drums of clean water while a clan of raiders called the Magpies tries to tear it apart.
Kill raiders, collect their scrap, bolt on upgrades, and keep rolling until the rig dies.

## Play

1. Install [Godot 4.6 or newer](https://godotengine.org/download) (standard version).
2. Open Godot, choose **Import**, and pick `project.godot` in this folder.
3. Press **F5**.

| Control | Key | Gamepad |
|---|---|---|
| Steer | WASD or arrows | Left stick |
| Boost (rams, no crash damage) | Space or Shift | A |
| Focus fire at the cursor | Hold left mouse | |
| Zoom | Mouse wheel | |
| Pick an upgrade | 1, 2, 3 or click | Stick and A |
| Reroll upgrades | R | X |
| Pause / mute / fullscreen | Esc / M / F11 | Start |

Guns aim and fire on their own. Swerve hard to throw off raiders who climb aboard.

## What's in it

- **Three forms** for the driver, Juno Pike, and the rig: Junker, Road Captain
  (level 8, leather jacket and shotgun) and Half Machine (level 18, half steel, with a rail
  cannon, a shoulder flamethrower and a hovering rig with laser turrets).
- **8 weapons**, 10 rig upgrades and 3 hired crew. A maxed weapon evolves if you own its partner upgrade.
- **5 raider types**, gold elites, and a boss every three minutes.
- **4 regions** that change as you drive.

## Where things are

| Path | What it does |
|---|---|
| `scripts/game.gd` | Run state, input, camera, XP, the three forms |
| `scripts/upgrades.gd` | Every upgrade and its text |
| `scripts/arsenal.gd` | How weapons and crew behave |
| `scripts/horde.gd` | Raider stats, spawning, boss |
| `scripts/world.gd` | Road, scenery, region colours, pickups |
| `scripts/models.gd` | 3D models, built in code |
| `assets/sprites/` | Character sheets: 6 frames wide, 8 facings tall, 128 px cells |

Character sheets are plain PNGs, so you can paint over them. To rebuild them from the sculpts:

```bash
godot --path . -s tools/bake_sprites.gd
```

```bash
godot --headless --path . -s tools/pack_sprites.gd
```

Add `-- hero0 hero1` to either one to redo only those characters.

`python3 tools/make_audio.py` rebuilds the sounds and music.

## Tests

```bash
godot --headless --fixed-fps 60 --path . -s tests/input_test.gd
```

```bash
godot --headless --fixed-fps 30 --path . -- --bot --secs=300
```

```bash
godot --path . -- --bot --perf --god --level=9 --at=480 --secs=525
```

The first checks the controls. The second lets a bot play a run and prints its progress.
The third measures the real frame rate in a crowded late fight.

To continue work with an AI agent on your own PC, see `HANDOFF.md`.

## Credits

Fonts: Bungee and Barlow Condensed, both under the SIL Open Font License (see `assets/fonts`).
