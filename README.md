# Jalan Jalan: Empire of Chaos

A Godot 4 action sandbox set in fictional Bandar Seri Bayu, Malaysia, in 1997.
Ah Hock comes home to a struggling family kopitiam, a rusty Proton Saga,
and RM237 in his pocket.

Import `project.godot` in Godot and press **F5**. The project uses GDScript
and the Compatibility renderer. Choose **Start story** for the guided opening,
**Continue** to resume, or **Controls**. Use W/S, the arrow keys, or the mouse
to select a menu item. The introduction teaches walking, talking, entering the
Saga, driving to a nearby marker, and getting out before Lim's cash-chase mission.
Each step has one objective and one relevant control hint. Story cards pause
the action; press E to continue. Advanced activities unlock after the introduction.

The HUD uses a thin top strip and one bottom hint. The minimap is **off by default**;
press **V** to show a small optional map, or **M** for the full map, which pauses
play. Press **Escape, then I** to replay the introduction with existing earnings
and business milestones retained. Continue resumes saved lesson progress;
an interrupted action encounter restarts at its briefing. Tutorial defeat has
no cash or ammunition penalty. See [the introduction notes](docs/GUIDED_INTRO.md).

Ah Hock's world sprite has directional idle, walking, punch, and dodge
poses, plus a hit reaction. These use the existing movement and combat
controls below.

| Input | Action |
| --- | --- |
| WASD or arrow keys | Walk or steer |
| E or Enter | Interact, advance dialogue, or cross between districts at a road sign |
| F | Enter, steal or exit a nearby vehicle |
| T | Call Chan to repair a nearby wreck for RM45 (free during the introduction) |
| Hold Space / left mouse | Attack with the selected weapon; mouse aims |
| Shift | Dodge on foot / handbrake while driving |
| R | Collect takings at the business you are visiting |
| U | Buy a displayed business upgrade |
| Tab | Open the business ledger |
| M | Open or close the district map (pauses play) |
| V | Show or hide the optional minimap |
| J | Open the Coming Home mission board |
| Q | Cycle fists, bought bat and bought pistol |
| Hold G | Rob a nearby cashbox; G also mugs passersby or challenges a crew |
| B | Buy equipment at the back-alley arms dealer |
| H | Open or close the street guide |
| N | Start or replay the cash chase near Lim, when free of other encounters |
| Escape | Pause or close a panel; G toggles gore, V toggles minimap, I replays the introduction while paused |

## Crime sandbox

After the guided movement and driving lesson, fight Lim's collectors, take a car, ram the red
getaway vehicle three times, recover the money, lose the police, and return
to the kopitiam. The first clear pays RM180; replays are practice. This opens
the port road and joins the old campaign at the awning purchase.

- Eight era vehicle classes have different top speeds: Saga, Satria, panel van,
  Iswara, Wira, Perdana, Kancil and pickup. Theft includes parked
  vehicles and moving traffic. Cars take collision damage, slow down when
  badly damaged, and stop when wrecked. Press T in or beside a wreck for
  Chan's roadside engine repair (RM45; free during the introduction). The same
  car stays in place and becomes driveable again; police and its hot status
  remain. Shift brakes sharply for turns.
- Hold G at the grocery, pharmacy or market cashbox for three seconds to
  take RM85. Cashboxes refill after 120 seconds. A passerby can be mugged
  once per session for RM10. Witnesses flee and report crimes.
- Reported crimes create up to three wanted levels. Police respond, navigate
  around buildings, ram vehicles and pursue on foot. Break line of sight
  for 18 seconds, or enter Lim's safehouse with E after five unseen seconds.
  A visible chase cannot be cleared by entering the safehouse. Wanted status
  survives reloading. Armed crimes and attacking police escalate the response.
- The arms dealer is in the alley west of the main crossroads. B first buys
  a bat for RM70, then a pistol with 12 rounds for RM220, then 12 rounds for
  RM35. Q switches weapons. Bullets stop at buildings. Street crates break
  and drop cash; defeated opponents drop cash too.
- Deliver stolen vehicles to the southeast chop shop above the jetty road for RM90–150,
  after losing police. Chan repairs and resprays nearby cars for RM45. A
  respray does not end an active police search.
- Take contraband from the fishing jetty to the market in 65 seconds for
  RM180. The buyer refuses delivery while police are searching. G challenges
  the crew near the gardens; winning claims a racket that accumulates RM15
  every 45 seconds, up to RM150. E collects it there.
- Arrest or defeat returns Ah Hock to Lim, costs 15% of cash (minimum RM30,
  capped by cash held), and confiscates ammunition. Campaign milestones,
  equipment ownership and earned businesses remain. Wrecked cars can also
  lead to arrest if the player stays surrounded.

H describes the activities; M marks dealers, the chop shop, jetty, crew,
robbery cashboxes, safehouse and responding police. Existing jobs and the
new opening cannot run simultaneously. New active encounters restart after
an interruption; earned progress is saved.

Story contacts and pedestrians now use the generated NPC sprites, including
walking, fleeing and fallen pedestrian states. Small pixel blood bursts and
fading stains appear on human melee, bullet and vehicle hits. **Gore: ON/OFF**
is available on the title screen; in play, press **Escape**, then **G**. The
choice persists separately from campaign saves. Turning it off immediately
removes existing blood and suppresses future blood effects without changing
combat, casualties or rewards.

See [the NPC and gore notes](docs/NPC_AND_GORE.md) for details.

See [the gameplay notes](docs/CRIME_SANDBOX.md) for scope and verification.
The generated car, police and weapon art is integrated; open
`scenes/sprite_gallery.tscn` and press F6 for a rotating vehicle and animation preview.

## Story and districts

1. **The First Delivery (legacy route).** The guided cash chase joins the campaign at the awning purchase. The original route remains available to older saves: follow the gold arrow to Uncle Lim. Collect coffee
   from Kak Salmah, clear the market lane, and take the coffee home for RM180.
   Buy the RM120 awning to open the kopitiam for regular trading.
2. **The Last Bus.** Talk to Uncle Lim again. Park near Bengkel Chan and ask for
   the starter, then meet Azman at Bas Bayu within 18 seconds. The job pays
   RM150 and can be retried at the workshop.
3. **Kaset 97.** After reporting to Uncle Lim, meet Devi. Buy Kaset 97 for
   RM280, get RM45 of cassette stock from Ravi at Pasar Bayu, and return to
   Devi to open the shop.
4. **The Megajaya lease.** Return to Uncle Lim for a port pass. Take the east
   road to Pelabuhan Besar, speak to Azman at Koperasi Bayu, collect the signed
   manifest from Ravi at Gudang 3, and show it to Elaine Tan. The co-op pays
   RM220 and opens repeatable RM65 dock jobs. Kantin Dok becomes available for
   RM180 after the lease hearing.
5. **Terms of Trade.** Talk to Uncle Lim after the lease hearing, collect
   Devi's charter, and bring it and Azman's proposal to Elaine. At the port
   office, press **1** to sign the traders' charter for +RM5 per sale at
   Kopitiam Lim and Kaset 97. Press **2** to sign the Megajaya contract
   for RM140 immediately and +RM15 per dock shift. Press **Escape** to
   decide later. The signed agreement is saved and shown in the ledger.
6. **High Water.** After signing, speak to Elaine at the port office.
   Load the Saga at Gudang 3 under the traders' charter, or Koperasi Bayu
   under the Megajaya contract. Deliver cartons to Kaset 97 and Kopitiam
   Lim, in that order, within 36 seconds. Pull up to each door and press
   **E** from the driver's seat. The run pays RM200 on the charter or RM240
   on the contract. Missed deadlines and mid-run reloads return the job to
   the loading stop.

Pekan Lama extends south into Pasar Malam, Taman Bayu and the fishing jetty.
The southern loops connect to the original streets, with more traffic and
pedestrians along the way. The original road to Pelabuhan Besar still leaves
from the east end of the main street.

The Saga accelerates, coasts and slows after an impact. A sufficiently fast
hit can kill pedestrians and defeat street fighters. Pedestrians respawn after
a delay, away from Ah Hock. Story contacts remain available for missions. Crossing the district road
on foot leaves the Saga where you parked it. Follow the gold arrow to the next
story destination.

## Navigation

The minimap tracks Ah Hock, the parked Proton Saga, the current objective,
and the road between districts once it opens. If your job is in the other
district, the gold objective marker first points to the road sign. It moves
to the final destination when you cross. Press **M** for a larger map with
a legend and the district where you left the Saga. The larger map pauses
active play, including the Last Bus delivery timer.

## Dockside Showdown

After resolving the Megajaya lease, talk to Jabbar at the southeast sparring
yard in Pelabuhan Besar. Four fighters take the yard together. The first win
pays RM140. You can spar again after a win or a loss.

Brawlers wind up for close punches, runners mark a line before they dash,
and Jabbar guards before a wide swing. Dodge across a runner's line or out of
Jabbar's circle. Jabbar is open to punches while he recovers. The dodge meter
shows when Shift is ready again. Stepping out of the yard ends the round.

## Sound and dialogue

Each district has its own original music loop. Music fades between
districts and softens while reading dialogue or a menu. The Saga's engine
responds to speed, and separate cues signal ignition, collisions, punches,
hits, blocks, dodges, and money received.

The dialogue panels include portraits for Ah Hock, Uncle Lim, Kak Salmah,
Devi, Azman, Mr Chan, Ravi, Elaine Tan, and Jabbar.

## Business earnings

Earnings accrue during active play. Press **Tab** to check each till, or visit
the business and press **R** to collect. One upgrade per business becomes
available after Uncle Lim grants port access.

| Business | Base earnings | Till capacity | Upgrade |
| --- | --- | --- | --- |
| Kopitiam Lim | RM12 every 25 seconds | RM60 | Outdoor tables, RM75 |
| Kaset 97 | RM20 every 30 seconds | RM100 | Neon sign, RM95 |
| Kantin Dok | RM26 every 22 seconds | RM120 | Serving counter, RM100 |

An upgrade adds RM8 per sale and RM40 to that business's till capacity.

The game saves completed milestones, pending dock jobs, business takings,
upgrades, and district and car location at checkpoints. If you quit during
the timed run, you can load the starter again at Bengkel Chan. Earlier saves
carry over. To replay from the beginning, remove `pekan_lama.cfg` from the
project's Godot user data folder.

## Coming Home chapter

After opening Kaset 97, press **J** to open the six-mission chapter board.
The first three jobs are tracked from your existing progress. You can play
**Licence to Stall** and **Somebody Else's Van** in either order.

- **Licence to Stall** takes Ah Hock into the council kiosk behind the dewan.
  Read the desk records and match Salmah's paid receipt, then choose what to
  do about the broker. The job pays RM90.
- **Somebody Else's Van** starts with Devi and the south impound office.
  Release the green van, press F to enter, and escape the rival crew for
  26 seconds. Avoid four hard impacts. Choose the market or Chan's workshop
  for the cargo and press E at that destination. The job pays RM160.
- **Closing Time** opens after both jobs. Speak to Lim, clear the southern
  market, open its side gate, and escort Salmah through the middle street.
  She waits when you go too far ahead. Protect her at the ambush, then give
  the collection book to Lim. The job pays RM220 and unlocks the port lead.

You can read the mission board at any time. Press **1**, **2** or **3** to
select an available job, or **4** to leave a job and follow your existing
story. Completed jobs keep their rewards and cannot pay twice. Failed
pursuits reset at the impound yard. The escort has a recovery checkpoint.

Older saves retain their businesses, balances and existing story progress.
The three added missions appear on the board. If you already reached the
port story, you can return to these jobs without replaying your earlier
purchases. If you reload inside a small office, Ah Hock returns to its entrance.

## Building pack 01

Kaset 97, Bengkel Chan and Gerai Salmah now use the generated building sprites
at their existing footprints and entrances. The chop shop occupies an existing
southeast block above the jetty road, with a marked drop-off bay and a clear
vehicle approach from the east road. M shows its updated marker.

Open `scenes/building_gallery.tscn` and press F6 to preview the buildings at
world scale, including the cassette shop's business upgrade. See
[building integration notes](docs/BUILDING_PACK_01.md).
