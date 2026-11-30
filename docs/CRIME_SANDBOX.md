# Crime sandbox gameplay pass

The goal is a repeatable action loop: take a risk, attract police, escape and
spend the proceeds. Campaign expansion and new paid art generation are paused
for this gameplay prototype.

## Starting a playtest

Choose **Cash chase** at the title. Existing Coming Home jobs can be selected
again from J after leaving them for the opening. A saved active wanted level
must be escaped before the opening can start. Choose **Continue** to resume
regular play with the new systems.

1. Fight with held Space, dodge with Shift, or use the left mouse to aim and
   attack. Take a nearby car with F and chase the red getaway car.
2. Ram it three times, get out, and press E on the cash bag. Escape the police
   and return to Lim. The opening pays only on its first clear.
3. Try a cashbox robbery, vehicle sale, crew takeover or jetty contract. H
   shows controls and locations; M shows the activity markers.
4. Buy equipment and repair damaged vehicles to test whether the rewards
   change the next encounter.

## Systems delivered

- Parked and traffic vehicle theft, a persistent vehicle fleet, eight handling
  profiles, handbrake, damage, wrecking, repair and chop-shop sales. Stolen
  traffic is replenished away from the player after 35 seconds.
- Directional melee, a purchasable bat and pistol, ammunition, mouse aim,
  repeated held attacks, hit effects, loot, destructible street crates,
  gunshot audio and a wanted siren.
- Shop hold-ups with a held-input progress bar and cooldowns, passerby mugging,
  a timed contraband run, a crew encounter and recurring racket collections.
- Witness reports, three response levels with two to four pursuing units,
  building-based line of sight, pathfinding, last-seen searches, safehouse
  hiding, arrest, cash penalties and ammunition confiscation.
- A fight/chase/recovery/escape opening, title entry point, a street guide,
  crime HUD, vehicle condition display and activity/police map markers.

## Saves and compatibility

Crime state uses a separate `crime` section in the existing atomic checkpoint.
Cash, equipment, owned racket, cooldowns, wanted severity, fleet and opening
completion persist. In-flight robberies and contraband do not reload halfway;
their unearned rewards are not paid. The opening can be retried. Existing
Coming Home van/escort retry behavior is retained. Loading a mission retry
restores crime state before any retry checkpoint is written.

Arrest abandons an unfinished Coming Home job but retains its saved stages and
completed jobs. It leaves legacy campaign milestones and businesses intact.
The original first-delivery route remains accessible through free roam for
existing progress; first-clearing the new opening joins at the awning milestone.

## Validation

Godot 4.7.2 headless import and runtime checks passed. The test runner performs
121 checks, including a five-minute simulated game loop with repeated police
responses. Coverage includes opening progression and one-time rewards, theft,
robbery cooldowns, bullet occlusion, navigation around shophouses, search
expiry, safehouse visibility, arrest, equipment and wanted persistence, old
save migration, the Coming Home van, racket income, timed cargo, wrecks,
repairs and traffic theft.

Run with:

```sh
godot --headless --path . --script tests/crime_sandbox_test.gd
```

The runner restores the checkpoint it found before running and disables audio
playback during automated checks. The simulation checks state and runtime
behavior. Human playtesting is still needed for difficulty, feel and rendered
readability; no rendered gameplay capture was available in this environment.

This is the first crime gameplay prototype. Police response uses arcade ramming
and on-foot pursuit; neutral patrol schedules, a full arsenal, large heists,
and a citywide faction campaign are future work.

## Vehicle recovery and getaway collision fix

Press T in or beside a wreck (within 38 world pixels) to call Chan for roadside
engine repair. It costs RM45 in the sandbox and is free throughout the guided
introduction. It repairs the existing fleet entry, saves its condition, and
works in both districts. It preserves the car's position, model, ownership, hot
status and wanted level. No charge occurs without an eligible wreck or enough
cash. E at Chan's workshop retains the existing repair and respray service.

The red getaway car now loops through connected main, cross, east, west and
lower roads. The old westward return segment crossed a building. Movement is
checked in steps no longer than four pixels with a vehicle collision radius of
16 pixels, including across long frames and route corners. A blocked segment
stops at the obstacle instead of passing through it.

`tests/vehicle_recovery_test.gd` covers several complete laps, every waypoint,
forced wall obstruction, long frames, real T input, cost and no-charge cases,
continued driving, persistence, hot/wanted preservation, tutorial recovery,
selection beside another healthy car and recovery in the port.
