# The captain's weapon sounds: where they come from

`build_weapons.py` (recipes) + `wlib.py` (its toolkit) layer the recordings below with synthesis and render `assets/sfx/weapons/`,
`assets/sfx/sfx_weapons.json` and the minigun's loops. Every recording is **CC0 (public domain)**, checked on its page on Dec 22, 2026.
To rebuild: unpack each pack under `~/src` at the path in brackets, then `python3 tools/sfx/build_weapons.py [key prefix...]`
(~35 s for all) and `godot --headless --path . --import`.

| Pack | Author | Page | Under `~/src` |
|---|---|---|---|
| The Free Firearm Sound Library | see page | https://opengameart.org/content/the-free-firearm-sound-library | fire |
| Swishes Sound Pack | artisticdude | https://opengameart.org/content/swishes-sound-pack | swishes |
| RPG Sound Pack | artisticdude | https://opengameart.org/content/rpg-sound-pack | rpg |
| 100 CC0 metal and wood SFX | rubberduck | https://opengameart.org/content/100-cc0-metal-and-wood-sfx | oga/<last part of the page> |
| 75 CC0 breaking / falling / hit SFX | rubberduck | https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx | same |
| 100 CC0 SFX | rubberduck | https://opengameart.org/content/100-cc0-sfx | same |
| 100 CC0 SFX #2 | rubberduck | https://opengameart.org/content/100-cc0-sfx-2 | same |
| 80 CC0 RPG SFX | rubberduck | https://opengameart.org/content/80-cc0-rpg-sfx | same |
| 25 CC0 bang / firework SFX | rubberduck | https://opengameart.org/content/25-cc0-bang-firework-sfx | same |
| Fantasy Weapons and Apparel SFX Library | Vehicle | https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library | same |
| Impact | qubodup | https://opengameart.org/content/impact | same |
| Metal Impact Sounds | BMacZero | https://opengameart.org/content/metal-impact-sounds | same |
| Hammer on Anvil | themightyglider | https://opengameart.org/content/hammer-on-anvil | same |
| Gun Reload Sounds | SpringySpringo | https://opengameart.org/content/gun-reload-sounds | same |
| Equipment Clicks III | LFA | https://opengameart.org/content/equipment-clicks-iii | same |
| Rocket engine | see page | https://opengameart.org/content/rocket-engine | same |
| Rocket launch | qubodup | https://opengameart.org/content/rocket-launch | same (launch/launch.wav from the .7z) |
| Thruster | EZduzziteh | https://opengameart.org/content/thruster | same |
| Explosions | EZduzziteh | https://opengameart.org/content/explosions-4 | same |
| Chunky Explosion | Joth | https://opengameart.org/content/chunky-explosion | same |
| Electricity sound effects | see page | https://opengameart.org/content/electricity-sound-effects-0 | electric (spark.wav, continuousspark.wav: capStorm*) |
