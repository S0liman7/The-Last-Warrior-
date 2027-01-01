# What to do next (after version 2.0)

1. **Play it through as a team.** Do one blind first-time run per person. Note where each player gets stuck, how long each region takes, and how many tries each guardian needs. The guardians' numbers are all in `bosses/*.tres` and their scenes; the enemies' numbers are in `enemies/*.tres`.
2. **Try the hardware we have not tested:** a controller, fullscreen on the presentation screen, and the computer the game will be shown on.
3. **Listen with headphones.** All music and sounds are synthesized. Adjust their volumes in `scripts/sound.gd` calls, or regenerate them with the tools in `tools/`.
4. **Optional art pass.** Replace the ronin sheets in `art/ronin/` with hand-drawn frames of the same size (see `art/ronin/README.md`). Since version 2.8 the road, the blows and the story are PNG files as well: any of them can be painted over by hand (see `docs/SCENES.md`, "Pictures").
5. **Before presenting:** run `tools/check.ps1`, export, and run the packed check (`-- --qa-smoke`) as described in the README.
