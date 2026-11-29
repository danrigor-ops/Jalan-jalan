# Crime art integration

The generated source art now drives the gameplay renderer. Four compact,
transparent atlases replace vector placeholders for cars, police and equipped
Ah Hock. Source originals are preserved under `assets/generated_source/`.

## Vehicle roster

| Saved model ID | Vehicle | Top speed | Source cell |
| --- | --- | --- | --- |
| 0 | Saga | 220 | 0 |
| 1 | Satria (previously generic hatchback) | 270 | 3 |
| 2 | Panel van | 175 | 6 |
| 3 | Iswara | 225 | 1 |
| 4 | Wira | 245 | 2 |
| 5 | Perdana | 255 | 4 |
| 6 | Kancil | 205 | 5 |
| 7 | Pickup | 195 | 7 |

Speeds are game units per second, tuned as arcade profiles. Traffic receives
model IDs and stealing a car preserves its model. Fresh and old-save worlds
receive five extra parked cars once. The seeding flag persists so selling
cars does not cause them to reappear on reload. Existing IDs 0–2 retain their
handling and remain valid.

Vehicles use 64x64 cells with a shared centre pivot. Source noses face south;
`crime_art.gd` applies the rotation offset for the driving controller's
right-facing angle zero. Below 45% condition, the renderer selects the matching
damaged frame. Traffic, parked/controlled cars, police cars, the opening getaway
Wira, the Coming Home delivery van and its rival all use the atlases.

## Characters

Ah Hock's equipped poses use 32x32 cells with foot baseline `(16,29)`, shared
scale across all poses and separate facing rows. Bat movement, windup and swing
and pistol movement/aim/recoil select frames from the weapon atlas. His original
unarmed, dodge and hurt art remains active for those actions. Police use their
own movement, attack and fallen frames. Defeated police linger briefly as a
fallen officer or damaged car.

## Rebuilding and review

Run `python tools/prepare_crime_atlases.py` with Pillow installed. It uses measured
source cells, a shared scale per family, nearest-neighbour sampling, body-based
pivots and palette reduction. Extended weapons and smoke do not determine body
alignment. Runtime atlas dimensions, pivots and hashes are recorded in
`assets/generated_source/runtime_atlases.json`.

In Godot, open `scenes/sprite_gallery.tscn` and press F6 for all eight rotating
cars, both damage states, four weapon facings and police movement. The main
scene uses the same renderer and atlases.

Godot 4.7.2 import and gallery runtime checks passed. The expanded crime suite
passed 121 checks, including the five-minute simulation, all model IDs in
traffic/parking, model persistence after theft and saving, one-time seeding,
and old saves. Source contact sheets were visually inspected at native scale
and nearest-neighbour zoom. Rendered gameplay still needs a human playtest.
No image generation or SpriteCook credits were used in this integration pass.
