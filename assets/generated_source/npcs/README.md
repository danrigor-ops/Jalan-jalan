# NPC source art

Eight named story contacts matched to the existing dialogue portraits, plus eight ambient pedestrians. 32 story poses and 48 pedestrian poses, 80 total. Generated with built-in image generation; no SpriteCook credits used.

These are original transparent source sheets. Grid measurements, body scale, foot anchors and runtime animations still need normalization before replacing existing NPC drawing code. `source_layout.json` records intended cell semantics; `generation_prompts.json` retains the prompts.

Integrated runtime atlases are `assets/characters/story_npcs.png` and `assets/characters/pedestrians.png`. Rebuild with `python tools/prepare_npc_atlases.py`. That script detects the actual transparent row bands rather than assuming evenly spaced rows. `runtime_atlases.json` records the measured source bands and runtime pivots.
