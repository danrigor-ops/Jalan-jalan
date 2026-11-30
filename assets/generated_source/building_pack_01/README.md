# Building pack 01 source art

Four generated buildings based on the existing kopitiam style: Kaset 97, Bengkel Chan, Gerai Salmah and the chop shop. Raw sources retain their original resolution. The runtime textures are integrated through `scripts/kopitiam_street.gd`. Rebuild them with `python tools/prepare_building_pack.py` using Pillow. The source crop bounds and runtime hashes are in `runtime_buildings.json`.

The chop shop was fitted to an existing 112x76 southeast building plot rather than adding a road-blocking footprint. Its marked bay is at (735,1000). The other three buildings keep their existing map footprints and interaction points.

Images were generated directly with built-in image generation; no SpriteCook credits were used.
