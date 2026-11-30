# Building pack 01 integration

The four approved source images now replace building placeholders in the map.

| Destination | Collision footprint | Interaction point |
| --- | --- | --- |
| Kaset 97 | `(692,70,105,69)` | Existing `(744,153)` |
| Bengkel Chan | `(820,57,112,82)` | Existing `(874,152)` |
| Gerai Salmah | `(686,288,115,76)` | Existing `(740,375)` |
| Chop shop | Existing southeast block `(679,906,112,76)` | New marked bay `(735,1000)` |

The first three keep their original footprints and entrances. The chop shop
reuses the former ambient bakery block instead of adding a building across
the east road. A paved approach joins the east road to its drop-off bay. Sale,
map marker, context prompt and street guide use the same entrance coordinate.
Old saves parked at the former marker `(859,884)` remain on clear road; saved
progress and vehicle ownership are not reset. A nearby decorative tree moves
slightly toward the curb to keep the garage approach visually clear.

## Art and upgrades

`tools/prepare_building_pack.py` thresholds source alpha, trims transparent
padding, resizes with nearest-neighbour sampling and reduces each runtime
texture to a 64-colour palette. Original generated images are preserved.
The first three runtime sizes match their original building rectangles; the
chop shop is fitted to the existing southeast block. Source crop bounds,
world dimensions and hashes are in `runtime_buildings.json` beside the sources.

Godot draws location lettering on each blank sign panel. Salmah's narrow sign
reads `SALMAH`; her full location name remains in mission text. The old generic
Kaset door overlays are removed so they do not cover the new art. Stock crates
remain when it is owned; the business upgrade lights the actual neon panel.

Open `scenes/building_gallery.tscn` and press F6 to see the new buildings,
original kopitiam for comparison, NPC/car scale and upgraded cassette shop.

## Verification

Godot 4.7.2 import and gallery runtime checks passed. The building suite passes
61 checks covering registered textures and footprints, fitted sign text,
contact access, a vehicle-clear route from the east road, the updated map
marker, actual sale/repair interactions, Kaset purchase and Salmah's mission.
The 121-check crime suite and 34-check NPC/gore suite also pass (216 total).
The crime suite includes a five-minute simulation.

```sh
godot --headless --path . --script tests/building_pack_test.gd
godot --headless --path . --script tests/crime_sandbox_test.gd
godot --headless --path . --script tests/npc_gore_test.gd
```

Prepared textures were visually inspected at native scale and enlarged with
nearest-neighbour sampling. Rendered gameplay still needs a human playtest.
No new image generation or SpriteCook credits were used during integration.
