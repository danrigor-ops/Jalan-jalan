# NPC sprites and optional pixel blood

Eight generated story identities now match their dialogue portraits in the
world: Uncle Lim, Kak Salmah, Devi, Azman, Mr Chan, Ravi, Elaine Tan and Jabbar.
Salmah's escort uses her sprite and movement direction. Jabbar's sparring
appearance matches his contact sprite. Eight civilian designs cycle through
ambient walkers, with walking, back-facing, fleeing and fallen states. Minor
unnamed contacts use civilian variants. Other enemy fighters keep their prior
art; civilian source sheets are not repurposed as a new gang design.

## Pixel blood

Small red pixel bursts and fading ground stains accompany successful human
melee and bullet hits, fatalities and high-speed pedestrian impacts. Player
and escort damage also produce blood. Guarded attacks, dodges, invulnerability,
wall crashes, crates and empty vehicle impacts do not produce human blood.
Existing non-blood impact flashes remain available in either mode.

- Select **Gore: ON/OFF** on the title screen with mouse or keyboard.
- During play press **Escape**, then **G** to toggle it while paused.
- The default is on. Off immediately clears live particles and stains and
  prevents new blood. Combat, injuries, fallen poses, money, missions and
  wanted responses are unchanged by this visual choice.
- The preference is atomically saved to `user://preferences.cfg`, separately
  from campaign checkpoints. Reloading a campaign does not reset it.

The effect has its own random generator and capped storage (192 particles,
48 stains). It neither consumes gameplay random numbers nor changes combat.
Particles expire within 0.55 seconds; stains fade and expire after 8–14 seconds.
District and room tags prevent blood appearing in a different scene.

## Assets and review

`tools/prepare_npc_atlases.py` reconstructs the two runtime atlases with Pillow.
The generated pedestrian source has uneven row spacing; the script detects
transparent row bands before cropping. It uses one scale per source family,
nearest-neighbour sampling, reduced palettes and a `(16,29)` foot anchor inside
32x32 cells. Source originals and measured bounds are preserved.

Open `scenes/npc_gallery.tscn` in Godot and press F6 to review the story cast,
walking/fleeing/fallen civilians and a pixel blood preview. G toggles the same
saved preference in that scene.

## Validation

Godot 4.7.2 imports and the NPC gallery run without script errors. The existing
crime suite passes 121 checks including the five-minute simulation. A separate
NPC/gore suite passes 34 checks covering menu input, saved preferences, immediate
clearing, melee/gun/car impacts, guarded and invulnerable hits, non-human wall
impacts, district/interior isolation and effect memory/lifetime limits.

```sh
godot --headless --path . --script tests/crime_sandbox_test.gd
godot --headless --path . --script tests/npc_gore_test.gd
```

Both test runners restore the user's files after testing. Runtime sprites were
visually reviewed at native scale and nearest-neighbour zoom; rendered gameplay
readability and feel still need a human playtest. No new image generation or
SpriteCook credits were used for this integration.
