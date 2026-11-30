# Guided opening and compact HUD

## First session

The primary title choice is Start story (Replay intro after completion).
Continue also routes a save without completed introduction progress through the
lesson. Existing business milestones, money, vehicle collection, and the
cash-chase reward flag remain; unfinished encounters are safely left behind.

1. Ah Hock returns home. Read the short paused story card; E continues.
2. Follow the gold marker to Uncle Lim using WASD or arrow keys. E talks.
3. Lim explains the missing money. Walk to the marked Saga; F enters it.
4. Drive to the nearby gold marker, stop, and F exits.
5. Return to Lim. The collectors arrive after his briefing.
6. Hold Space to fight; Shift dodges. Take a car and ram the getaway car three times.
7. Get out, E recovers the bag, break police sight, and return the cash to Lim.

Early lessons disable attacks, lethal pedestrian collisions, crime reports,
and advanced activity shortcuts. The marked Saga is selected directly and
repaired if wrecked during the driving lesson. Police are introduced only after
recovering the bag. Defeat returns to a retry briefing without a cash or ammo
penalty. The first cash-chase completion still pays RM180 once; replay does not
pay again. Normal sandbox combat and crime remain unchanged after the lesson.

## Screen layout

At the 480 x 270 internal resolution:

- Objective, health and cash share an 18-pixel top strip.
- Only one contextual control hint appears at the bottom.
- Wanted status appears in a small tag only when relevant.
- The central playfield is clear of persistent panels.
- Minimap is off on launch. V explicitly enables a 90 x 61 bottom-left map;
  it stays hidden during the introduction, combat, dialogue and other panels.
- M opens the full district map and pauses the simulation. M or Escape closes it.
- J, Tab and H open the existing job board, ledger and street guide after the intro.
- Story cards pause the world and disappear when dismissed.

Escape opens pause options: G gore, V minimap, I replay introduction. The tutorial
uses its own saved stage, so Continue resumes a safe checkpoint. A saved driving
stage resumes at entering the Saga; an interrupted action encounter resumes at
Lim's briefing. Completed stages remain completed after reload.

## Verification

`godot --headless --path . --script tests/guided_intro_test.gd`

The suite uses real movement and vehicle input to cover the walk/drive/exit/return
route, story pause, deliberate combat start, cash recovery and completion,
save/resume, retry, explicit map controls and HUD bounds. Existing crime,
NPC/gore and building suites cover unchanged sandbox systems. Headless checks do
not replace a visual playtest in the Godot editor.
