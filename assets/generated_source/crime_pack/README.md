# Generated crime sprite source sheets

Generated directly with built-in image generation, using the existing Ah Hock sprite as the character reference. No SpriteCook credits used. These are high-resolution source sheets, not validated runtime atlases. Cell crops, logical pixel scale, foot baselines and directional weapon poses need alignment and review before Godot integration.

Ah Hock: jade shirt, olive trousers, bat walk/swing and pistol aim/fire poses. Police: navy uniform, walking/running, baton and fallen poses. Patrol car: consistent overhead intact and damaged views; rotate the aligned sprite in the game.

Runtime integration now uses the derived atlases recorded in `../runtime_atlases.json`, rebuilt by `tools/prepare_crime_atlases.py`. The raw sources are retained for future edits.
