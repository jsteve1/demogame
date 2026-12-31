# Handoff: HELLHAUL on the owner's PC

Paste the block below into Claude Code running **on the PC**, not in the cloud.

```text
You are taking over HELLHAUL, a Godot 4 game, on my own PC. I am not a programmer.
Keep replies short, use bullet points, and do the testing yourself. Do not ask me to
test until you have played it and believe it is fully playable.

SETUP
1. Clone https://github.com/jsteve1/demogame and check out the branch
   claude/awesome-archimedes-oxr7cz. Read README.md first.
2. Find my installed Godot 4 (4.6 or newer). Ask me for the path only if you can't find it.
3. Optional: connect a Godot MCP server so you can open the editor, run the game and read
   its errors. One option is the community package @coding-solo/godot-mcp on npm (needs
   Node.js). The cloud session did not test it, so review it before installing. If it
   doesn't work, use Godot from the command line, which is enough.
4. Open the project in the Godot editor on my screen and run it.

TEST ON THIS PC (the cloud machine had no graphics card or speakers)
- godot --headless --path . --import
- godot --headless --fixed-fps 60 --path . -s tests/input_test.gd   (must say ALL PASSED)
- godot --path . -- --bot --secs=300   (a bot plays in a real window; watch it)
- Measure the frame rate, above all after 5 minutes with 80+ raiders. Target 60 FPS.
- Check that sound plays, and take screenshots of each region and all three forms.
Fix what you find, rerun the tests, then commit and push to the same branch.

WHAT THE GAME IS
- Endless chase: a water tanker hunted by raiders, Vampire Survivors style level-ups.
- Three forms: Junker (a nobody), Road Captain (level 8: leather jacket, shotgun), Half Machine
  (level 18: same man, half steel, glowing eye, shoulder flamethrower).
- Look: gritty arcade pixel sprites (real proportions, dark paint, hot red edge light) in an
  inked, cel-shaded 3D world.
- Keep it original. Driver Juno Pike, raiders the Magpies, boss the Foundry. Do not add
  real actors or characters, vehicles or logos from films or other games.

KNOWN LIMITS
- Frame rate and sound levels were measured on an RTX 2080 PC. No person has judged the mix by ear.
- Sprites are baked from 3D sculpts (tools/sprite_people.gd), not hand painted.
- Difficulty was tuned with bots (`--smart` picks upgrades sensibly), not people.
```
