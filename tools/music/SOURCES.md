# Where the score comes from

The music is original: written as code in `score.py` / `cues.py` for this game and rendered offline. No recording of anyone's music is used.
It is played on these instrument recordings, all free to use in a commercial game without credit:

| Source | Used for | Licence | From |
|---|---|---|---|
| VSCO 2 Community Edition (Versilian Studios, Sam Gossner) | strings, horns, trombones, tuba, trumpet, flute, oboe, clarinet, harp, timpani, bass drum, snare, cymbals | CC0 1.0 | npm `@minicut/music-samples-1`, `-2`, `tiny-orchestra` |
| Versilian Community Sample Library | woodblocks (the clockwork tick) | CC0 1.0 | npm `@minicut/music-samples-1` |
| MuseScore_General soundfont (S. Christian Collins and others, from FluidR3 by Frank Wen) | choir, oohs, shamisen, shakuhachi breath, tubular bells, tremolo and high violins | MIT, parts CC0 / public domain | Debian `musescore-general-soundfont-lossless` |
| Florestan Ahh Choir | second choir | CC0 1.0 (as stated by its Hugging Face page) | huggingface.co/datasets/NicolaDiSalvatore/florestan-ahh-choir-soundfont |
| Modelled in `sampler.py` | taiko (odaiko, nagado, shime), rim clicks, gong, the hall | ours | |
| `assets/sfx/koto` | koto | ours (V6.2's own string) | |

"Gears of the Shogun" (`assets/music/gears_of_the_shogun_*.mp3`) is Noah's own record and is untouched.
The recordings themselves are not in the repository; `fetch.sh` downloads them.
