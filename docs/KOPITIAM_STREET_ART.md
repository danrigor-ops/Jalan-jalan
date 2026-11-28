# Kopitiam Lim street art pass

Three SpriteCook shophouses replace the grocery, Kopitiam Lim and dobi placeholders on the first west-side street. The opening block has textured pavement, the main road has textured asphalt, and the street has plants, crates, a bench, bicycle, cat, lamps, drains and menu board. Kopitiam's bought awning and upgraded outdoor tables use sprites.

The 27-prop collection includes extra cafe furniture and facade fittings for later streets. Only selected props are placed in this pass. Other districts retain their existing art.

## Asset workflow

- `spritecook-assets.json` records the eight retained source asset IDs and SHA-256 prefixes.
- `assets/environment/source/` preserves original PNGs.
- `python tools/prepare_street_art.py` rebuilds crops and runtime textures using Pillow. Props are alpha-trimmed and reduced by half with nearest-neighbor filtering.
- Road and pavement use the solid atlas interior at `(32, 32, 32, 32)`, mirrored into a seamless 64-pixel repeat. Full source atlases remain available for later terrain work.
- Buildings use exact-size Pixel Engine Image output. Prop sheets and terrain use Nano Banana 2.1.
- 90 credits spent: 24 terrain + 18 exact-size buildings + 36 prop sheets + 12 for a rejected undersized building attempt. Final checked balance: 488 credits. Authorized cap: 144.

## Verification

Godot 4.7.2 imports all textures and runs the initial street, awning upgrade, table upgrade and port transition without script errors. Collision checks cover the shop, Lim's approach, the Saga driveway and street spawn; building interiors remain blocked. Visual review covers original sprites and extracted crops. A rendered gameplay screenshot was unavailable in the headless environment.

This pass changes drawing only. Building collision footprints, interaction coordinates, traffic, car impacts and campaign state logic use the existing game code. Street props are decorative and have no physical blockers.
