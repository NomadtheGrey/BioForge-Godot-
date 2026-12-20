# BioForge → Godot conversion — tracker home

Decision: Adam, 2026-12-13. Repo: NomadtheGrey/BioForge-Godot- (created
2026-12-13, note trailing hyphen). Web BioForge stays live as reference.
Reason: Godot maintainability/turnaround + multi-platform exports
(web/.exe/.apk). Marketing remains weakest link; hook work parallel.

## Creature models
No model files to convert — creatures are procedural Three.js code.
Species designs/data (194 fauna / 199 flora, 11 biome families, hybrid graph)
carry over as data; body-building code gets rewritten in GDScript
(primitives/ArrayMesh), family by family.

## Slices (discrete, verified, playable each step)
- [x] 1. Scaffold: Godot 4.7 project, manifesto, wiring-only main,
      WIP branch discipline, conversion checklist in repo.
      (Landed on wip 74ba0b6, 2026-12-13; headless boot clean,
      12 files byte-verified at origin. Local clone:
      ~/workspace/bioforge-godot/repo.)
- [x] 2. World gen + one biome family + creature spawn/wander.
      (Landed on wip b1518c6, 2026-12-13; meadow home census exact,
      neighbors marked meadow placeholders; driven test + boot clean,
      12 files byte-verified at origin.)
- [x] 3. Player controller + camera + HUD basics.
      (Landed on wip 78b6861, 2026-12-13; first-person WASD/arrows,
      mouse capture look, sprint/jump on web numbers, health/stamina
      bars, zone readout, touch drag + hold-move; driven test 12/12
      + boot clean, 9 files byte-verified at origin. First push
      approval timed out; retry approved same day.)
- [x] 4. Remaining biome families (10) + flora/fungus.
      (All 11 families + variants + hybrid margins by the web
      algorithm and dice; census + bonus tables extracted from
      flora.ts/species.ts; MultiMesh rendering. Landed on wip
      2026-12-13.)
- [x] 5. Creature bodies per family (procedural GDScript).
      Web bodies bespoke per species (193 switch cases); parts
      extracted to data, MultiMesh shape buckets. Meadow wip 346288c (44 sp), wetland wip 5ac29fd
      (28 sp), fungal wip 4ee9df7 (11 sp, incl. cavern
      citizens), rootwood wip 5876efb (15 sp) landed
      2026-12-13; ember wip 60c4d8d (12 sp) verified;
      saltglass wip 4e58b7b (20 sp) verified;
      frost wip dabb103 (12 sp) verified;
      precursor wip 102991b (12 sp) verified;
      bone wip ce3c301 (12 sp) verified;
      storm wip 999ab06 (15 sp) verified;
      living wip 61a0545 (13 sp) verified — SLICE 5
      COMPLETE 2026-12-13: 194/194 species, 1062 parts,
      11 landings 346288c..61a0545. Draw calls: home 3x3
      426 creatures/123 MultiMesh instances; far hop-6
      3x3 388 creatures/243.
- [x] 6. One Law of Life: wild layers, census, absence clock.
      LANDED 2026-12-13 on wip a5314b4 + b59154d (one landing,
      two pushes — 138K over the ~131K cap, biggest first;
      10/10 files sha256-verified at origin). Pure resolver
      (world/one_law.gd) ported from web immigration.ts;
      parked snapshots in user://parked_snapshots.json (minimal
      slice-9 predecessor, not a save system). Driven test
      52/52, boot clean 300 frames. Known-gaps section carried
      into repo CONVERSION.md in the same landing.
PARITY SEQUENCE (Adam's order, 2026-12-13 — web state before
new features; terrain PARKED, grid-look stays for now):
- [x] P1. Flora bodies (199 species part data; cone grass out).
      LANDED 2026-12-13 on wip 235821d (199/199 species, 883
      parts, 230 emissive; web deals no grass dressing — cone
      grass deleted, ground painted web-shape).
- [x] P2. Day/Night/Sky (sun cycle, dayness). LANDED
      2026-12-13 on wip de5fd68 (600 s cycle, binary suns,
      ringed giant + moons, seeded stars, web palette/dayness,
      HUD Day + clock; driven test 33/33, noon/midnight
      screenshots). Phase persistence rides saves; Shelf 1 dome
      dressing (constellations/nebulae/galaxies/comets/
      meteors/aurora) is a named follow-up.
- [x] P2b. Flora cheap-life (sway, petal-mill spin, puffbell
      breathing — web motion flavors for plants). LANDED
      2026-12-13 (web census: spin + puffbell hour ported;
      sway is DRAFT — web deals swayOffset, never spends it;
      tumble-sage roll + bounce-cap squash deferred, named in
      world/flora_life.gd; driven test 23/23).
- [x] P3. Water (ponds/rivers, swim; pond species deal again).
      LANDED 2026-12-13, flat grid-look shape per Adam's ruling:
      shaped field ported as math only (world/water_field.gd,
      never rendered), same seed = same ponds/rivers/liquids
      (dump bit-identical vs independent Python port of
      terrain.ts); discs/ribbons flat, depth drives swim state;
      pond/river species deal again (24 swim fauna + lake
      jelly); player wade ladder + lava burn; land-swim ride.
      Basins/channels carving + full terrain are later phases
      on his word. Driven test 24/24, pond/lava screenshots.
- [ ] P4. Creature motion flavors, in batches.
      Batch 1 LANDED 2026-12-13: web wander model (10 Hz
      re-roll chances, no invented pauses), bounded Brownian
      idle wiggle all species (4 flavors + default, id-seeded
      mulberry32), blink-hare blink, hollow-hermit day-hold,
      boiler-crab steam vent, hunter alert regard (24
      unprovoked hunters stop-and-face; provoked tier never
      regards). DRAFT gait bob/lean/breathing retired (web
      has none). Liquid lookup cached per 0.5 m cell: sim
      step 150 -> 25 ms headless (503 creatures + flora).
      Census in world/creature_motion.gd header.
      Batch 2 LANDED 2026-12-13: social/species engines
      (world/social_motion.gd) — valley staff (gladhand +
      threshold hound escorts in/out, taster tasting ->
      hash verdict -> shadow 100 paces/withdraw),
      answer-deer mirror + calm regard (cap 150; hungry
      country keeps 17 m), heartbearer road (heart <-> edge
      post, 6 s rests, cargo clears at heart), meadowback
      sentinel rotation (240 s watch, id order), moon-moth
      candle road (night re-roll 60%, candle < 35 m),
      fall-hawk circle/stoop x2.6/climb 8 s (cover breaks
      stoop; talons gated), lodestone stare 2 s / reset
      2.2x aggro, hush-hound pursuit x1.35 at any range +
      heart-clearing sanctuary, gradient leash latch on the
      regard (DRAFT until modes), cave citizens (gloom
      skitter dart x1.7, spore husk swell/burst/spent —
      motion only, caves P5, code-path verified; neither
      deals yet). Per-zone social context built once at
      load (staff flags/heart/candles/cover/herd) — no 3x3
      scans; sim step flat vs batch 1 shape (~30 ms
      headless home 3x3 on this machine, 503 creatures;
      living staff country ~25 ms / 430). Driven test
      56/56, boot clean, escort + hawk screenshots
      (motion2-a/b.png). Seams: witness/field notes, sap
      drop, armed harm — named in module header.
      Batch 3 (gated): companion orders follow/stay/guard
      patrol/collect/defend (needs taming), hunt chase/bite
      (needs difficulty modes), dissolve flight + flinch
      (need tools/weapons).
      Ghosts, census-only: PeekCycle never wired in web;
      noise helpers serve gen, not motion.
- [x] P5. Structures (caves/ruins/world pieces), own batches.
      COMPLETE 2026-12-13 modulo named seams below (player-
      grown set + Departure quest roads ride tools/quests;
      terrain settling, ladder climb, sigil texture, capsule
      radius remain).
      Census 2026-12-13 (full census in world/structures.gd
      header): 46 StructureType kinds in four families —
      world-dealt (cave_mouth+dressing, ruin_landmark+
      dressing/gate, root bridges, tender_husk, bone scenery,
      fulgurite, petrified_shroom, the_presence), starter
      homestead (heart_tile, root floors, chitin wall, iris
      door, forge, mound), instance interiors (cavern +
      ruin interior + their doorway/feature kinds),
      player-grown (slice 8), Departure set-pieces (quest
      seams). Batch plan: 1 = world-dealt + homestead dealing/
      rendering/collision; 2 = cavern instance; 3 = ruin
      interior instance; Departure pieces ride quest roads.
      Batch 1 LANDED 2026-12-13: web dealing verbatim
      (streams, presence/tier/footprint/spacing numbers,
      world fate from seed), part-row rendering through the
      life buckets, static solids from the web collision
      table (discs, edge-panel boxes, story levels, door
      pass >65%), iris proximity (2.5 m, 0.15 lerp), heart
      tile double-thump + social heart fallback order
      completed (flora -> tile -> middle), clear-ground
      placement law + blink guard, fauna panel barrier wired
      (web function unwired there; fliers exempt, radius
      DRAFT). Census 17x17 default seed: 249 cave mouths,
      274 ruins (162 grand/99 medium/12 small/1 traces,
      fate departure), 25 tender husks, 99 bone fragments,
      36 fulgurite, 15 petrified, 1 leviathan ribs, bridges
      in rootwood only. Driven test 33/33, boot clean,
      homestead + grand-gate screenshots
      (structures-a/b.png). Home 3x3: 536 structure parts,
      301 buckets total, sim step ~33 ms headless (was ~30).
      Limits: cave/ruin interiors batches 2/3 (mouths/gates
      are portal seams), ladder climb seam, sigil rings not
      canvas texture, dressing pieces non-solid as web,
      player capsule 0.35 vs web radius 0.42.
      Batch 2 LANDED 2026-12-13: the cavern instance
      (world/cavern.gd). Web CA verbatim — seed law is the
      instanceId alone (never world seed), stage streams,
      fill 0.45/smooth 5/birth 5/survival 4, chamber repair
      (>=24 kept, pockets sealed, width-2 L-corridors, 2
      loops), southernmost entrance + 3x3 alcove, BFS depth,
      feature bands (fungus/common/rare/hazard), Heart at
      deepest cell, descent chance 0.55/0.4 + hops, vine
      from depth 2, validation + 8-attempt retry, strata
      names, biome tint by depth. Citizens deal inside
      (web bands; skitter roam legs floor-checked), cave
      flora glow_fungus/sunshard/prism, hazards scenery as
      web, Heart sanctuary 4.5 m (+1.5 hp/s, +8 stamina/s).
      Instance space at (0,-200,0); surface sim pauses
      underground (web parked lists); descent stack restores
      levels exactly as left; exit/vine land at the mouth
      anchor through clear-ground; every teleport asked
      against collision first. Doorways on E / USE prompt
      (seam until tools; web steps through on tool click).
      Sky owns cavern dark (web applyCavernLighting shape,
      Godot numbers DRAFT); portal + heart lights web
      color/range, energy DRAFT. Persistence: instances
      renew identical on re-entry (web); only cave
      plantings persist, shape ported into parked store
      (planting itself rides tools). Verified against an
      independent Python port of web cavern.ts +
      cavernFauna.ts: grid/features/citizens identical on
      5 cases (L1-L3). Driven test 79/79, boot 300 frames
      clean, cavern-a/b.png screenshots. Home 3x3 sim
      ~27 ms headless, 270 buckets + 11 meshes; inside
      home cave sim ~1.2 ms, 12 buckets + floor/ceiling,
      811 parts, 5 citizens, 69 plants. Limits: Biolume
      Visor dark-lift is equipment (tools), heart sphere
      representative (web octahedron), hazard scenery
      only as web, interact seam until tools.
      Batch 3 LANDED 2026-12-13: the ruin interior instance
      (world/ruin_interior.gd). Web generator verbatim —
      seed law is the landmark instanceId alone (fate reaches
      it through the world seed's choice), layout/damage
      streams, 8-attempt retry, roomGraph/BSP/placedRooms by
      fate variant, tier sizes 32/40/44 cells, damage pass
      (non-bridge collapse, one shrink, fate overgrowth —
      every step grid-BFS-proved or reverted), features by
      graph depth (shallow clues, cache/clue_deep alternating,
      artifact heart deepest, grand-hall monument: portal
      ring for Follow fates, the Scar for Confront, neither
      for Answer/Honor). Traces refuse with the remnant line.
      Web ruins hold NO citizens/hazards — overgrowth and
      rubble are scenery. Nothing persists: re-entry
      regenerates pristine (web); caches/heart one-shot per
      entry ride tools/quests, glyph lore + fragments +
      ring repair + scar descent are named seams
      (ruin_feature {fate, band, tier} on every feature
      structure; fate never named in UI). Instance office
      generalized (kind cavern/ruin); exit lands at the
      landmark anchor through clear-ground (stuck-in-ruin
      law); wall/rubble solids + feature discs from the web
      collision table; sky ruin gloom (web setRuinMode shape,
      #10151c, no ceiling, numbers DRAFT; visor lift rides
      tools). Verified EXACT vs web generateGameRuin (tsx):
      canonical SHA-256 identical on all 33 fate x tier
      cases (grid/rooms/edges/features/damage/validation) —
      including web's stable-sort ties and the Kruskal
      comparator quirk (b tie-break unreachable). Driven
      test 157/157 (exact hashes, BFS exit reachability,
      monument dealing, enter/exit round trip on a real
      landmark, renew-identical re-entry, traces refusal,
      gloom), import + boot 300 frames clean, ruin-a/b.png
      screenshots (grand gardeners entrance + heart room).
      Home 3x3 sim ~35 ms headless, 281 mesh nodes; inside
      grand ruin sim ~0.04 ms, 9 buckets + floor slab,
      1,139 parts, 18 feature lights, 0 citizens/plants.
      Limits: loot/lore/quest interaction seams (tools),
      dodeca/icosa scenery reads as spheres, glyph tablet
      representative, interact seam until tools.
- [x] 8. Tools/crafting/recipes, base building.
      Census 2026-12-13 (web main c84811a): 603 items (390
      raw / 120 seed / 48 structure / 43 equipment / 2
      fertilizer; 194 samples + 119 propagule seeds are
      generated rows; ten drop shapes vial 195 / seed 120 /
      kit 92 / chunk 62 / puff 42 / cap 35 / orb 19 / gem
      17 / plate 13 / coil 8); 85 recipes (71 composites /
      10 defenses / 3 fertilizers / 1 seeds; 1 kind-spend,
      3 graft, 1 finale-gated); 5 category kinds (cap 37 /
      gel 7 / wool 3 / down 2 / greenery 17, most-abundant-
      first resolver); 7 tool slots (glove/scanner/trowel/
      solvent/lure/builder/striker); pouch tiers 10/25/50/
      100, storage pod/hutch/vault 16/32/64 kinds + sample
      rack 24, clusters pool adjacency; 116 tameable
      species, 58 byproduct sheds, 19 kill-loot tables;
      equipment ladders gauntlet ACT / helmet KNOW /
      Quicksteps MOVE / shield WARD + Left Hand (CTRL).
      Batch staircase: 1 = foundation (items/pouch/harvest/
      drops); 2 = forge + recipes + kind spends + grow
      prerequisites + subgroups UI; 3 = tool slots (scanner,
      trowel planting, solvent dissolve, lure); 4 = equipment
      ladders + Left Hand + striker; 5 = storage + player-
      grown structures/base building; 6 = taming/companions
      + byproducts + culture vat. Modes/quests gate the
      rest (hunt harm, Departure roads).
      Batch 1 LANDED 2026-12-13: item roster extracted as
      data rows (items/item_data.gd, drop shape evaluated
      per item); pouch (items/inventory.gd) with web tier
      caps, overflow-returns-excess, initial gauntlet,
      save-ready dict; glove harvest (items/harvest.gd)
      from the flora table — census finding: web's 25-case
      yield switch is fully shadowed by the table, 33
      table-less species take the switch default — seed
      roll 0-2 weighted, window crops refuse out of hour,
      trimmings compost, regrowth 120 s stage 0->5 with
      render scale riding the stage; dropped items
      (items/dropped_items.gd) ten shapes tinted by item
      color, magnet 5 m/3.5, pickup 2 m, overflow holdoff;
      E/USE prompt doorway-first then glove; pouch panel
      on I / POUCH touch button. Driven test 47/47, boot
      300 clean, tools-a/b.png screenshots (pouch after
      fern harvest; ten drop shapes). Home 3x3 sim ~37 ms
      headless (503 creatures; was ~35). Limits: no forge/
      tool slots yet (glove is the E seam), icons are web
      lucide names as data (panel shows name+color), plant
      regrowth/pouch/drops not persisted until saves,
      harvest reach is the 3.5 m interact seam DRAFT.
      Batch 2 LANDED 2026-12-13: forge + recipes. Recipe
      book extracted as data rows (items/recipe_data.gd;
      subgroup/base membership evaluated by web classifiers
      at extraction); forge law (items/forge.gd) — access
      tiers derived from recipe graph + gear pins (62/17/6),
      forge tether (6 m station / Field Synthesizer tier<3 /
      tier 3 forge-only), kind resolver most-abundant-first
      with pick-transparent preview (1 kind recipe: compost
      from scraps cap x4 + gel x1), atomic craft with
      moment-of-craft overflow, graft/lodestone stamps +
      consume-upgrade inheritance (lodestone pouched-shield
      overflow is a web quirk, ported exact), owned locks in
      web order, finale gift shelved with gate stated
      (uncraftable until Answer visit), grow prerequisites
      one atomic pass (kind slots leaf needs). Workstation
      panel (hud/forge_panel.gd): web tabs + tier row +
      search, Structures subgroup accordion partition
      (base tab 40, defenses shelf 11, default-open first
      craftable shelf), detail costs have/need + block
      reason, craft timer craftTimeMs x0.4 as timestamp
      deadline. Opens B / FORGE touch / E at station
      (doorway > forge > glove). Driven test 41/41, boot
      300 clean, forge-a/b.png screenshots, ~33 ms/frame
      headless home 3x3. Limits: shield growth state lives
      in forge until equipment batch 4; blueprint auto-
      select + structure placement ride batch 5; search
      shows finale gift with gate (web shelves it only
      after visit; Godot states the gate instead).
      Batch 3 LANDED 2026-12-13: tool slots. Slot law
      (items/tools.gd): seven gauntlet slots keys 1-7 +
      touch bar, glove module-free, modules unlock by
      ownership, striker by any of six weapons, locked
      refusals in web words. Scanner logs codex discovery
      counts (field notes ride quests). Trowel: planting
      per propagation table (habitat guards + 1 m spacing
      verbatim, glow spore contextual surface/cavern,
      cave plantings persist via parked capture), wheel
      cycles held seed stock, arrows load fertilizer,
      growth 2.5x/30 s + yield stamp verbatim. Solvent:
      flora dissolve reclaims whole ripe / propagule-only
      unripe (piece species' only reclaim road, no window
      gate); fauna dissolve 8 hp/s x 4 s per Adam's pin,
      companions keyed out, Peaceful stamps nothing —
      combat_armed seam false until modes, death drops
      sample (kill loot batch 6). Lure/builder/striker
      slots stand as named seams (batches 6/5/4).
      Driven test 38/38, boot 300 clean, toolslots-a/b.png
      screenshots, sim ~36 ms/step home 3x3 headless.
      Limits: census species health 0 in extracted table
      (web census health lives in worldGen) — dissolve
      seeds 60 DRAFT until that column is extracted;
      structure dissolve rides batch 5; codex has no
      panel yet (counts only).
      Batch 4 LANDED 2026-12-13: equipment ladders + Left
      Hand + striker. Per-piece state home items/equipment.gd
      (shield graft/lodestone slots moved out of forge,
      batch 2 seam closed; held piece + striker draw
      save-ready, raise/stance runtime postures). Left Hand
      law: auto-fill (THE shield else lantern), never stows,
      CTRL+wheel/arrows + touch tile cycle owned pieces,
      held piece deducted from pouch, craft stows held
      ingredient first; lantern/lamp-shield light only from
      the hand (omni, ground-lit flat-grid seam, braced
      throw 2.5 m). Shield WARD: right-hold/BRACE raise,
      braced slow 0.55 + drain 3/s, guard break 1.5 s,
      bite resolver + graft reflect + Spore Answer +
      lodestone pull 9/4.5 worn 13/5.5 braced complete and
      test-pinned (bite site modes-gated). Helmet KNOW:
      ownership-is-installation derivations, zone read
      tiers 0/1/2 gating the HUD label, radar tiers with
      nearest-ping readout (minimap panel seam), Biolume
      dark-gate dayness<0.25 + brow glow + cavern/ruin lift,
      Spore Filter negates 8/s tax, Shade exposure trim in
      glare country, Glyph cache glow through ruin walls,
      Charge Sight rings built (warning sources seam).
      Quicksteps MOVE: Windlung factors on all stamina
      terms + discrete spends, Waders/Ember Soles answers,
      water module tiers + F stance (opens walk, ponds
      only, rim is shore, eye stands on surface). Striker:
      six weapons, draw swap 7/wheel/tile, pace paid on
      whiffs, companion immunity before cost, close
      reach+grace, ranged ledger aim-point arrival + burst,
      harm combat_armed-gated (Peaceful default).
      WORN/GREW ONWARD words on pouch lines. Driven test
      59/59, boot 600 clean exit 0, equip-a.png day /
      equip-b.png night lantern screenshots, sim ~43 ms/
      frame headless home 3x3 (600-frame run minus startup).
      Limits: no first-person viewmodel (HUD tile + light
      carry the hand); reflect/burst counter-hits + bite
      site ride modes; scar/thaw/stillcold/zot/living face
      effects named seams (spore/marsh spent); light
      energies + shade brightness DRAFT re-bases; terrain
      height for held light rides carving.
      Batch 5 LANDED 2026-12-13: storage + player-grown
      base building. Builder placement (world/base_office.gd):
      blueprint cycle from structure items (pens excluded —
      Clarissa's slice behind parity; heart tile/world set
      excluded), forge auto-select for fresh storage pod/
      sample rack + forge/pouch blueprint select, ghost
      green/red on the same verdict as the click, web grid/
      edge-panel/ground-layer occupancy, panel stacking,
      ceiling/base-panel/base-ceiling/grow-ceiling, vine
      ladder place/extend/climb, hand-placement exemption
      (pod/rack/BioTunnel by glove), costs consumed only
      after validity, surface-only refusals in web words.
      Storage (items/storage.gd): pod 16/25, hutch 32/50,
      vault 64/100 kinds/per-stack verbatim; sample rack
      24/25 samples-only, never upgrades/clusters; adjacency
      cluster pooling derived live (2.6 m connected groups,
      slots sum, deepest per-stack shown, physical stacks
      bounded per pod); deposit/withdraw/upgrade panel
      (hud/base_panel.gd, tap-to-move touch parity); slotted
      upgrades refuse deposit. Movable vaults whole: lift/
      carry/put-down/cancel, kit inert while carrying, quit
      mid-haul parks a projection at the feet. Buildables
      wave renders/collides per web radii: floors/walls
      (rootweave/chitin/saltglass)/iris door (pass >65%),
      hearthpod, planter (timestamp growth, pot scale),
      Bone Chime Sentinel (25 m warn, 60 s cooldown, text
      warning; sound slice owns the bell), Mycologist's
      Wall (cap mounts, glow caps, compost bin timestamp
      catch-up), Slumber Husk (dusk/night gate, wake phase
      0.26, stamina whole; shower/hermit systems unbuilt,
      named seam), plus generic placement for the rest of
      the grown set. Culture Vat line: body/placement/
      movable/dissolve land here; gestation/soup/hatching/
      tier growth ride taming batch 6. BioTunnel line:
      mouth placement + one-pair/two-mouth rule land here;
      pairing/travel/Departure remain the named seam.
      Structure dissolve reclaim (contents, tenant, mounted
      caps, tier kits, structure item; overflow drops;
      world-grown refusals). State save-ready: parked store
      gains additive player_structures + removed_structures
      per zone (contents ride inside entities; no version
      bump, no save system yet). Driven test 52/52, boot
      300 clean exit 0, base-a.png/base-b.png grown-base
      screenshots under Xvfb, sim ~39 ms/step home 3x3
      headless (batch 4 was ~43). Limits: snap-trap turret
      defense verb, banner dye order ported but dye tint
      DRAFT, ghost aim story-floor adaptation DRAFT,
      structure silhouettes DRAFT until pin pass, chime
      sound rides P6, vat gestation + BioTunnel travel
      seams as above, pens NOT built.
      Batch 6 LANDED 2026-12-14: taming/companions +
      byproducts + Culture Vat — slice 8 complete.
      Interaction table extracted evaluated from web
      species modules (world/species_interaction_data.gd:
      194 species, bait 114 nectar/1 predator/1 heart_sap/
      78 null, 58 byproduct sheds, 19 kill-loot tables,
      38 hunt specs, bonus homes/stats). Lure whole
      (world/companion_office.gd): generic nectar eaten
      either way at table odds, chitin carapace-or-2-nectar,
      rootfall rent, answer-deer calm gate before spend,
      heartbearer cargo cap 4 + heart sap answer on
      delivery, hearth dog arrival at heart tile (settled/
      quiet clocks), three spaced offerings, 30-day decide
      clock, undecided departure, pup growth; bait-null
      polite refusal; web copy verbatim. Command ring
      stay->guard->follow->RELEASE? with fresh-tame stay
      entry and confirm panel (touch Buttons); orders:
      follow offset + tamed speed x1.2, hunter patrol ring,
      meadowback sentinel bell (text; sound P6), guard-
      collect sanitation to pouch, defend-in-follow bite
      ledger modes-gated; followers cross zone seams once
      into the center record, stay/guard park in place.
      Sheds: sample tamed 900 s / wild 2400 s + 58
      byproducts, shed-cadence stamp scaling both — web
      loaded-zone timers, parked with the creature (the
      timestamp law is grown things, below). Death sweep
      centralized: sample + kill-loot fan for dissolve/
      striker/projectile/defender kills. Culture Vat
      (world/culture_vat.gd): bands by home tier + hunter
      rise + variant-strange, soup + signature shard,
      gestation 250/375/500 s, tier kits, arrival-law and
      gloom refusals, gentle soft no-op stated; broth gels
      ferment on wall clock (ripe 300 s), warmth-scaled
      vigor/quickness/shed/gentle/swift biases, gel-material
      kinship full strength, bog pace midpoint integral,
      touch re-anchoring on load/remove (web comments'
      law; useVat never called touchVat — named), hatch
      imprinted follow with granted name, broth drunk.
      Panel: broth + gestation faces, sample shelf with
      soup bills, 1 s heartbeat re-read; dissolve returns
      gestating sample + broth gel + tier kits. Companions
      and vat state persist through parked fauna/structures
      whole, reload-verified. Driven test 65/65, import +
      boot 300 clean exit 0, tame-a.png companions+vat /
      tame-b.png Deep Culture Vat panel under Xvfb, sim
      ~41.5 ms/step home 3x3 headless (503 creatures;
      batch 5 ~39 — shed sweep cost, sim-scope fix queued
      as proposal, not pinned). Limits: hunt harm/defend
      bite site modes-gated (Peaceful default), sentinel
      bell sound P6, Asks Back settled-individual release
      consequence + field-note witnesses are those systems'
      seams, hearth decide ring tag not drawn (notices name
      the days), pens NOT built.
- [x] 9. Saves, settings, export presets (web/.exe/.apk).
      LANDED 2026-12-14 on wip. Local saves whole
      (saves/save_system.gd, web saveSystem port): one
      JSON per world under user://saves/, SAVE_FORMAT_
      VERSION 1 never bumps (optional fields + fallbacks;
      wrong-version reads unreadable, corrupt files skip
      the library), atomic temp+rename writes, metadata
      list most-recent-first, delete confirm, imports
      land as NEW saves under a fresh id. Record embeds
      the parked store whole (zones/census/fauna/player
      structures/companions/vat, cave plantings) +
      player/pouch/tools/equipment/drops/sky phase/
      current zone; each world parks to its own seam
      file. Start screen (hud/start_screen.gd): cloud
      door heads Saved Worlds (Adam's ruling), library
      PLAY/DELETE, new game name/seed+dice/difficulty
      with web blurbs. Difficulty is the world's law
      (isArmedAt/isHostileAt verbatim, Refuge excepted):
      Normal/Hostile arm player-side harm beyond (0,0);
      hunt chase/bite + duels remain the modes seam.
      Autosave 30 s + save-on-quit + F5/SAVE button, one
      funnel (web saveNow); mid-delve saves wake outside
      at the mouth anchor; carry projects at the feet.
      Settings (saves/settings.gd, device-only
      user://settings.json): SOUND mix shelf verbatim
      (5 channels, Master fold, effective_gain for P6),
      PANELS toggles for the furniture this build has,
      M mute + O/OPTIONS screen. Cloud mirror client
      (saves/cloud_saves.gd + cloud_words.gd, the web
      6,216-word list verbatim): opt-in words dealt or
      brought home, mirror rides every save fire-and-
      forget, index/bring-down/remove at the door,
      imports as new; words device-only, never in a
      record. Live round-trip against the Worker needs
      Adam's hand (his words are never recorded/asked).
      Export presets (export_presets.cfg): Web, Windows
      Desktop, Android (internet permission for the
      mirror) — all three parse; export blocked only on
      missing templates (+ Android SDK/keystore) on this
      machine. Driven test 51/51 (metadata/law/store/
      import/delete/settings/cloud units + create/play/
      save/load/delete integration), import + boot 300
      clean exit 0, save-a.png start screen / save-b.png
      options under Xvfb. Optimization deferred by Adam
      2026-12-14 ("if we really need to optimize we'll
      do that after") — sim-scope proposal stays queued,
      unpinned. Limits: flora harvest/regrowth state not
      persisted (web saves flora lists; Godot re-deals —
      named), HUD drag offsets seam, co-op/credits/news/
      feedback doors are their own slices, pens NOT built.
- [x] P6. Sound (last parity item before pens).
      LANDED 2026-12-14 on wip. Synth core
      (audio/synth_core.gd, web synthCore port):
      six voices as data rows (reed/glass/thrum/pluck/
      knock/breath, web envelopes verbatim), tones
      rendered procedurally to AudioStreamWAV (synth-
      only, no audio files — Adam's pin), player pool,
      buses mirroring the SOUND shelf (MusicDirector
      fader -> Music, Creatures/Plants/Interface ->
      Master; effective_gain fold by graph, M mute +
      live slider apply). NO DRONE — the hum stays
      retired. Music director (audio/music_director.gd,
      web tunes map whole): 11 family rows, pad +
      motif, place-seeded phrases, night mixes, hybrid
      guest instrument, hearth warmth, underground
      treatment, scar silence, living breathing line,
      precursor FIGURE, bone sigh/absent nights, storm
      pulse/duck. Creature voices
      (audio/creature_voices.gd): pure voice function
      (type band / species hash / individual detune,
      apex signature), occasions greeting/answer/alert/
      imprint/death under chorus discipline (3 max) in
      the conductor (audio/audio_engine.gd, web
      useAudioEngine 4 Hz). Bone chime voiced
      (audio/chime.gd, web spec verbatim, Plants shelf)
      + Meadowback sentinel bell in the individual's
      glass voice (web never wired its sound; numbers
      DRAFT). Legacy verb one-shots
      (audio/verb_sounds.gd: harvest/solvent/strike
      swing-hit-shot/build/door/fertilize/tame/scan/
      craft, web numbers verbatim) ride the Interface
      shelf — web bypassed the shelf by historical
      accident; named divergence. Door whoosh wired
      (web defined, never called). Driven test 43/43
      (bus fold/mute, fader, pure voice/chime, calls,
      director meadow/scar/living, occasions + chorus
      cap, verb renders), import + boot 300 clean exit
      0 (dummy audio). Ambience render for Adam's ear:
      ~/workspace/bioforge-godot/ambience-meadow-noon.wav
      (24 s director schedule mixed offline, peak
      0.22). Limits/seams: idle calls + flee/hurt cries
      stay deferred (web noise-budget pair, Adam's ear
      to judge); comet/shower leans wait on the sky
      roster (Shelf 1 dome dressing); light gestures
      are visual-only on web, nothing to port; sleep
      has no web sound; sentinel bell + verb routing
      need Adam's ear; pens NOT built — next.
- [x] 7. Pens + managed breeding (Clarissa's request) —
      LANDED 2026-12-14 on wip (Adam's word, parity
      complete). The managed expression of the One Law:
      holding_pen grown structure (briar ring radius 6 m
      DRAFT, trough built in) + briar fence/gate panels
      in the blueprint cycle; pens join into YARDS
      (overlap or rim-gap 4 m proposed), caps sum +
      Adam's synergy (+1/join, +1 more/overlap, cap 6
      proposed — all DRAFT constants in
      world/pen_office.gd for the pin pass). Resident =
      tamed, in the union, not following; containment
      holds residents in the union. Pairs chosen by
      penning; cycle FED from trough bio_pellets (1 per
      cycle day, 2-day cycle, 1-day cooldown, trough
      50/pen — DRAFT), timestamp law, empty trough
      pauses never harms, full yard holds ready births
      and starts no cycles. Young born tamed
      (tamed_by "born") on the shared age field; penned
      life stands outside the wild census. UI IS THE
      LAW: placement preview (merged outline ghost +
      "Yard of N — holds X" arithmetic), forge entry,
      inventory description, pen panel (purpose,
      residents, capacity WITH arithmetic, pairs +
      progress + plain-word reasons, trough deposit).
      v1 eligibility: flyers/pond citizens/Hearth Dog
      not pen-bred, panel says why; oversize unruled.
      Dissolve returns pen + trough pellets; split
      yards pause, never cull. Driven test 71/71,
      import + boot 300 clean; pen-a.png (yard union),
      pen-b.png (panel arithmetic). Also fixed:
      nearest_interactable now carries its dispatch
      verb + distance (main read both; neither was set).
      Next was THE PLAYER'S HAND — landed below.
- [x] 8. THE PLAYER'S HAND (attract/repel dial,
      Adam's amendment 2026-10-20) — LANDED
      2026-12-14 on wip, after the pens as slotted.
      Two single-purpose growables (creatures-chair
      lean taken): calling_bloom + bitterthorn_ward
      (items 605-606, recipes DRAFT costs), one dial
      per zone — placement refuses the second while
      the first stands, refusal teaches. NO new save
      state: one_law.gd reads the dial from the
      zone's own player structures in the parked
      snapshot (world/hand_office.gd is the dial's
      home). CALLING raises lines, never ceiling/
      intersection: receiver 90%/70%, steps
      10 min/8 h, birth health 65% + step halved
      (24 h/12 h season — doc said "shortens",
      number DRAFT), calling donor floor 75%.
      WARDED bars all three roads (wandering,
      births, far country) and emigrates residents
      species-blind, up to 2 per absence step
      (wandering clock, cap 4 steps DRAFT), to
      adjacent country whose intersection/ceiling/
      saga removals/dial allow; nowhere legal =
      stays; kept animals never emigrated. Doc
      open point resolved at build (DRAFT): warded
      donor floor waived for neighbor pulls too,
      never-last-of-a-species still holds. Taught:
      item copy, forge entry, placement preview +
      refusal, panel (does/never + wild-vs-census
      count), zone-label line ("The country here
      is called/warded"). Arrivals stay unannounced
      weather. Driven test 35/35, import + boot 300
      clean; hand-a.png (bloom + ward + pen),
      hand-b.png (panel teaching). Next: itch/Steam.
- [ ] 10. itch page update / Steam decision.

Status as of 2026-12-14: slices 1-6 + parity P2-P6 + slice 8 batches 1-6 + slice 9 saves/settings/exports + slice 7 pens + Player's Hand landed — parity complete, pens and dial built; earlier slices 1-6 landed (74ba0b6,
b1518c6, 78b6861, 7e3b145, 11 family landings ending 61a0545,
slice 6 a5314b4+b59154d). FIRST wip→main merge done 2026-12-14 on
Adam's word: PR #1, main e8c5d63, tree identical to wip 1c01f52.
Next: export templates (web/.exe/.apk — presets parse, templates
missing on this machine), then itch/Steam decision (slice 10);
itch copy still serves the stale October web build.
Glow pass landed 2026-12-13 (see known gaps). PARITY RULE
(Adam, 2026-12-13): get the Godot build back to the web
version's state before slice 7 — no new features on a world
that doesn't yet read as BioForge. Flora bodies are the first
parity landing (commissioned same day). Slice 7 (pens +
managed breeding) waits behind parity. Docs
consistency audit (Drive/GitHub/local) CLOSED 2026-12-13: all
23 findings fixed (local + Drive mirrors + MEMORY + repo docs
push 413d7a4, verified at origin); canonicals declared —
tracker home over repo copy, local over Drive mirrors.

## How bodies render (explained for Adam, 2026-12-13)
- **MultiMesh shape buckets = instancing.** Instead of one draw
  call per creature part (426 creatures × ~5 parts = 2,000+ calls),
  parts are sorted into buckets by shape — spheres, boxes, cones,
  cylinders — and each bucket is ONE draw call: "draw this shape N
  times at these positions/scales/rotations/colors." Per-instance
  color keeps each species' paint. Trade-off: a bucket shares one
  material, and animation means the CPU updates transforms — fine
  at our scale (home 3×3: 426 creatures, ~123 draw calls).
- **Glow pass (DONE 2026-12-13).** Web emissive parts (glowing
  eyes, lantern bits) bloom — light spills past the shape's edge.
  Emissive truth was re-extracted from the web cases into the part
  rows (eighth field) and a flora crown-glow table; emissive
  buckets feed a shader (EMISSION = emissive × web intensity ×
  1.6 DRAFT) and the WorldEnvironment blooms past HDR threshold
  1.0. No day cycle yet, so bloom is always on.

## Canonicals (declared 2026-12-13, docs audit)
- This tracker (~/workspace/bioforge-godot/CONVERSION.md) is the
  canonical conversion record. The repo's CONVERSION.md is a copy
  that shrinks to checklist + pointer here (pending the slice 6
  docs push; do not edit repo docs until it lands).
- Local chat archives (~/workspace/chat-merges/, chat-index.md)
  are canonical; Drive copies are mirrors. Edit local first, then
  mirror to Drive.

## Known gaps / later (fidelity notes from slice 5)
- BURROW MOUSE has no bespoke body — it never had one in the web
  build either (no case in creatureMeshes; renders the default
  amber sphere). Adam ruled 2026-12-13: leave it for now, he's
  fine with it; ask later whether to improve/detail it.
- GLOW PASS DONE 2026-12-13 (Adam commissioned after the
  explanation): 181 emissive parts / 60 fauna species + 71 flora
  species (crown glows whole — representative dress) bloom via
  emissive buckets + WorldEnvironment. Driven test green
  (counts, bucket keys, soft_puff cyan, live 65 glow buckets /
  556 instances in home 3x3), screenshot-verified under Xvfb.
  GL Compatibility glow works; enabling it lifts the whole frame
  (background color compensated dark). Numbers DRAFT.
- FLORA FIX DONE 2026-12-13 (Adam spotted cone grass in the
  glow-pass screenshot): all 199 flora species wear exact web
  bodies (883 parts, 230 emissive / 72 species) via
  world/flora_bodies_<family>.gd + BioForgeFloraBuilder, same
  buckets as fauna; crown-glow table retired. Web deals no
  grass tufts — ground is vertex-colored terrain (quadrant
  bases under biome tint, center path); cone/sphere dressing
  deleted, ground paints the web shape (flat until landforms).
  Home 3x3: 455 plants / 2,415 part instances, 200 MultiMesh
  draw calls total. Driven test green, screenshot-verified.
- Capsules read as ellipsoids; tapered cylinders lose taper;
  spiral_moth's tube spiral reads as a flat torus; flora
  hemisphere caps read as half-height ellipsoids, open cones
  solid.
- No swim/dive/steam/Brownian motion flavors yet; pond/river
  species deal nowhere until landforms exist.

## Godot 4.8 upgrade + first exports (2026-12-14, Adam's word)
- Godot 4.8-stable editor + export templates fetched from official
  GitHub releases (godotengine/godot 4.8-stable); templates installed
  ~/.local/share/godot/export_templates/4.8.stable/. Project upgraded
  4.7 -> 4.8: import clean, boot 300 frames exit 0 zero errors, only
  change project.godot features stamp. GDScript project; .NET change
  does not apply.
- Builds local under ~/workspace/bioforge-godot/builds/ (NOT uploaded
  anywhere; Adam's word gates itch/Steam):
  - Web: builds/web/index.html + wasm 32.0 MB, pck 0.93 MB.
    variant/thread_support=false = single-threaded build, no
    COOP/COEP headers needed; itch.io compatible as-is.
    itch zip builds/bioforge-godot-web.zip 10.6 MB, contents at root.
  - Windows: builds/windows/BioForge.exe 104.4 MB (PE32+ x86-64
    verified) + BioForge.pck 0.93 MB. Boot not testable here.
  - Android: BLOCKED, named exactly — no Java SDK, no Android SDK
    (platform-tools), no debug keystore on this machine. Preset +
    templates ready; toolchain install is the remaining step.
- Note: untracked profile_sim.gd in the clone got packed into builds
  (harmless dev script, not referenced by main). Exclude or delete
  before a public build if Adam wants a clean pack.
- Clean rebuild 2026-12-14: profile_sim.gd (+ .uid) moved out of the
  clone to ~/workspace/bioforge-godot/scratch/profile_sim_backup/
  (preserved for the deferred optimization pass, not deleted).
  Re-exported web + Windows to builds-clean/; both .pck files verified
  free of profile_sim (strings check). Clean itch zip:
  builds-clean/bioforge-godot-web-clean.zip (contents at root).
  Builds still local only; merge of the 4.8 stamp and any itch upload
  await Adam's word (choices presented 2026-12-14).

## Recipe-sense obvious fixes (2026-12-14, Adam's word)
- Audits: ~/workspace/blender-proof/SHELF-RECIPE-AUDIT.md +
  RECIPE-SENSE-AUDIT.md (48 sense / 34 stretch / 6 don't).
  Applied the 10 minimal swaps, existing items only, 15 recipe
  lines in items/recipe_data.gd: Chitin-Glass Wall pays
  carapace+saltglass; root furniture/bed pay heartwood/ironwood;
  Yield Fertilizer bone_meal+pellets+dew (carapace freed);
  Memorial heartwood posts + saltglass (resin masonry gone);
  Taming Lure sweet_nectar; Lantern-Fern Lamp seed+compost;
  Spore-Canopy glow_spore; Vine Ladder mouth_vine cutting;
  dew tax dropped (sample rack, woven pouch), Quicksteps
  carapace sole; Holding Pen pellets -> basic_compost (feed
  stays runtime trough cost). 14 copy lines made honest
  (pouch Ribbon-Moss, helm radar band, BioTunnel pellet-fed
  growth). All swap ingredients verified obtainable.
- Tier movements: Holding Pen + Lantern-Fern Lamp tier 1 -> 2
  (basic_compost has a producer recipe); both still
  synthesizer-craftable. All other swapped recipes stay tier 1.
- NOT applied, awaiting Adam's pin: new materials
  (Thorn/Briar, Membrane, tendon), clean_bone spending on
  singular pieces (forge/helm/husk/shield), art edits.
- Web recipes unchanged — Godot book now diverges from web
  on these 15 lines by design.

## Clean bone production + bone spending (2026-12-14, Adam's word)
- Adam: "allow clean bone to be produced like you suggest."
  New recipe craft_clean_bone: bone_meal:2 + resin_sap:1 ->
  clean_bone:1 (counts DRAFT for pin pass), tier 1, Base
  Supplies / Building Materials shelf. Fiction: meal and
  resin knit in the synthesizer into bone stock — grown,
  not gathered. Grave Owl shed (1800 s) stays the wild door;
  clean_bone item copy now names both doors.
- Bone spending on singular pieces (shelf audit option c):
  Bio-Forge Station clean_bone:2 + cinder_scale:1 heat
  (resin/fiber halved, dew dropped — ribcage + crucible
  heart paid); Homestead Helm +clean_bone:1 (bone struts);
  Slumber Husk +clean_bone:1 (ribcage spine); Scute Shield
  +clean_bone:1 (radial bone frame; Lantern/Fenback consume
  upward, bone carried); spike grafts x3 carapace_scale:3 ->
  clean_bone:2 (spike shape paid, copy thorn -> bone-spike).
- Refinement (Adam, same evening): bone belongs to the
  gauntlet FRAME (canonical bone wrist ribs), not sprinkled
  across tool modules — modules pay for what they are
  (glove fiber, scanner lens, trowel heartwood, solvent
  sac/resin, lure sweet, builder fiber, striker spike only
  where art/copy says spike). No base gauntlet recipe exists
  (starting gear), so frame bone is a named seam until one
  does. Field Synthesizer unchanged.
- Supply arithmetic: one-off bone demand = forge 2 + helm 1
  + husk 1 + scute 1 + one spike graft 2 + sentinel 2
  (pre-existing) = 9 clean_bone = 18 bone_meal + 9 resin_sap
  grown, or any mix with owl shed. Bone_meal supply: Marrow
  Deer shed (240 s cadence in interaction data) + gravebloom
  harvest 2-3 per harvest — roughly 6-9 gravebloom harvests
  or a penned deer pair's sheds cover the whole singular set.
  No bulk piece spends bone, so demand does not scale with
  building.
- Tier movements: production tier 1. Forge, helm, sentinel
  access tier 1 -> 2 (clean_bone now has a producer; all
  still synthesizer-craftable, tier < 3). Husk stays 2.
  Shield line access pins unchanged (1/2/3); graft graph
  tiers rise, access pins hold. Nothing unreachable.
- Verification: Godot 4.8 --import clean; boot 300 frames
  exit 0 zero errors unpiped; throwaway driven test book
  89/89 + craft 10/10 (production + every spending line),
  deleted before push.
- NOT in scope: briar/membrane new materials, bulk art
  edits (wall/floor/quicksteps/hearthpod bone -> rootwood).
- Web recipes unchanged — divergence grows by these lines.

## Stretch-recipe pass: copy + cheapness (2026-12-14, Adam's word)
- Adam: "Unless we discover the other stretch items are way
  too cheap to make, it seems prudent to adjust the
  sentences likely." Cheapness check first, copy second.
- WAY too cheap (ingredient additions, counts DRAFT):
  Field Synthesizer +prismatic_core:1 (remote tier 1-2
  crafting had no core/heart; peers pay cores for less),
  Saltglass Pane +soft_fiber:1 (frame was from nothing),
  Hutch Growth Kit +bio_pellet:1 (nutrient unpaid).
  Everything else priced within peer range — modules 3-5
  units, bulk walls/floors cheap by design.
- Copy sentences (23 lines): dew's life-water role stated
  where kept (solvent tank, root-bed living-soft, vat
  dew-kept, lifefinder warmth); named materials softened
  to what is paid (briar fence/gate/pen/barb, bitterthorn
  ward, root-tile floor, saltglass frame); anatomy
  explained (iris petal blades, hearthpod fermentation,
  spit-pod pressure, rucksack fiber flesh, storage-pod
  ribs, biotunnel throat, deep tunnel significance).
  No new promises; no mechanics claimed that don't exist.
- SUPPLY WATCH (Adam, 2026-12-15): Field Synthesizer
  prismatic_core:1 — review the cost if the core proves
  a pain in play. Source correction: prism_cluster is
  cave-only (rare_mineral, 12 per level-1 cave, wild-only
  harvest 1, 2 fertilized); Garden Colossus kill-loot 2
  is the violent door. Cave expedition, not flora trip.
- Stretches remaining, named: briar/thorn and membrane
  vocabulary still wants new items (Adam's pin pending) —
  names Briar Fence/Gate/Barb, Bitterthorn Ward, Holding
  Pen ring, vat/rucksack/tunnel flesh read honest now but
  would read exact with briar + membrane items. Deep
  BioTunnel stays significance-priced by design (gift).
- Tier movements: none (added ingredients are raw, no
  producer recipes). Verified access tiers printed.
- Verification: Godot 4.8 --import clean; boot 300 frames
  exit 0 zero errors unpiped; throwaway driven test 32/32
  (book parses, changed ingredients exist, synthesizer
  core paid, tiers), deleted before push.
- Web recipes unchanged — divergence grows by these lines.

## Modeling language proof: gauntlet hand-shell (2026-12-15)
- Adam's middle-ground ruling: primitives + textures, headless
  Blender, no sticks-and-wires; local melted GLB not salvageable.
  His plan: free hand model, enlarge/duplicate/overlay shell,
  chop fingertips (canonical open caps), procedural texture,
  normal-map ridges.
- Built: base "Realistic Hand" by J-Toastie, CC-BY 3.0, Poly
  Pizza; shell inflated along normals, per-finger fingertip
  chops (all five tips protrude), cuff cone, bone wrist ribs,
  cuff scale plates, procedural bark/carapace + green emissive
  vein seams. 15,425 polys. Crash-dummy fallback not needed.
- Home: ~/workspace/blender-proof/gauntlet-hand/ (README with
  license, renders clay+textured, .blend, .glb, build script).
- Verdict: language works — clean form, parts-as-modules real.
  Gaps vs canonical: too glove-thin (needs chunk/knuckle
  plates), seams spiderweb not crevice glow, ribs too clean,
  plates too subtle, no vine/pods. GLB flat colors only —
  procedural needs bake pass before Godot. Adam's eye next;
  no repo push (proof only).
- v2 texture pass (2026-12-15 evening, Adam: "veiny planty
  texture map"): form untouched, CarapaceBark rebuilt —
  noise-warped voronoi raised vine bands + tendrils, patch-
  gated (spiderweb gone), near-black bark + olive mottling,
  glow pooling in vine troughs + AO crevices. Renders
  gauntlet-textured-v2-{hero,top,side}.png, script
  texture_v2.py, gauntlet-proof-v2.blend. Verdict: planty,
  vines still relief not lashing, plates subtle, chunk pass
  separate. Bake-to-UV-maps now the bottleneck for Godot;
  bake after chunk or bake twice.
- v3 vascular branching (2026-12-15 evening, Adam: v2
  "really good, wrong direction"; wrist = trunk, branches
  fan along back of hand, more branchifying toward
  fingers, vein x plant vascularity; refinement: trunk is
  bigger veins squished together at wrist like a real
  wrist): branches are geometry — 144 tapered tube curves,
  bundle of 7+thumb veins compressed over bone ribs
  fanning to fingers, recursive twigs denser distally,
  surface-projected, palm bare; shell texture back to
  skin (no fake relief), wet vine material + glow pools
  sunk under junctions. Renders gauntlet-textured-v3-
  {hero,top,side}.png, script vascular_v3.py,
  gauntlet-proof-v3.blend, README v3. Verdict: vascular
  read lands; still glove-thin, veins lie on shell not
  lashing it, ribs/plates unchanged. Adam's eye next;
  chunk pass + curve-to-mesh/bake after.
- Forge station proof (2026-12-15 evening, Adam: "If you
  think you can name the parts let him have at it"):
  ~/workspace/blender-proof/forge-station/ — 4 supports,
  rib arcs + spine, carapace worktop, cinder heart sac,
  vine lashing branchifying to heart, resin/fiber, root
  tangle base. Adam correction mid-build: structure is
  pale ROOTWOOD not bone (grown clean_bone never that
  big); small clean bone accents only (pegs, heart-neck
  frame, bird-bone scale). Recipe-vs-art tension noted
  in README for Adam (clean_bone:2 vs rootwood unpaid),
  recipes unchanged. 59,384 polys; renders hero/front/
  rear/top. Misses: grain barely reads, heart pinecone-
  yellow, worktop table-not-anvil. Bake + decimate after
  Adam's verdict. No repo push.
- Forge material pass (2026-12-15 late, Adam: "really
  good... good texturing... organic. Maybe materials"):
  materials_v2.py, forge-mat-{hero,front,rear,top}.png,
  forge-station-materials.blend/.glb. Rootwood grain +
  bark patches (stops reading bone), deep amber lobed
  heart, carapace scale pattern + worn center, vine =
  gauntlet VascularVine verbatim (shared family proof),
  resin transmission/attenuation. Form untouched. Bake
  still owed (world-space procedural + AO + transmission
  don't export); bake after form pass or twice.
- Iris door proof (2026-12-16, Adam's go; concept
  iris-door-concept-v1.webp veiny membrane): parts build
  ~/workspace/blender-proof/iris-door/ — rootwood posts,
  11 petal blades, veiny membrane closed+open renders,
  tendons, resin rim, glow pools; 26,961 polys. Misses:
  petals starburst not iris-overlap, membrane sac too
  solid, veins mint-bright. Godot open = membrane group
  scale + petal rotate on door_open. Bake owed. No push.
- Iris door v2 (2026-12-16, Adam's redesign): membrane two
  halves parting "like a plant cell", supports thickened flush
  (no gap), petal bases wedged at seam covering/protecting iris
  closed, tips raise away + halves part/gather open; veins
  subtle not mint. 29,384 polys, renders iris-v2-* in
  ~/workspace/blender-proof/iris-door/. Misses: open petals
  oversized starburst, closed petals plump scales not blades.
  Godot: door_open drives halves part/gather + petal raise.
  Bake owed. No push, Adam's eye next.
- Iris door v3 (2026-12-16, Adam): petals oversized FINE, not
  slimmed. Cat's-eye opening — halves pinned top/bottom/rim,
  slit widens via shape key, no translation. Vein tubes removed,
  veins by texturing later; membrane plain, UVs ready.
  13,816 polys, renders iris-v3-* closed/half/open. Godot:
  door_open -> morph/blend-shape + petal raise. No push.
- Iris door v4 (2026-12-16, Adam): TWO-PHASE opening — petals
  unfurl door_open 0..0.5, iris widens 0.5..1 (smoothstep each).
  Halves CONTRACT/shrink toward pinned rim to open; EXPAND and
  overlap at center when closed (sealed read, v3 looked open).
  Renders iris-v4-* closed/petals-unfurled/half/open. Godot: one
  morph + petal rotation, phase remap in code. No push.
- Iris door v5 (2026-12-16, Adam): supports fattened ALL AROUND,
  interior curve fitted to oval (SupportHousing inner edge = oval
  circumference, no interior gap any angle); petals attached to
  yellowish resin ring centerline (reference/attachment, ring
  retained even if hidden). Two-phase/cat's-eye/sealed kept.
  14,392 polys, renders iris-v5-* closed/petals-unfurled/open/side.
  Misses: housing broad frame/cushion read, side slab. No push.
- Iris door v6 (2026-12-16, Adam): ring visible fine; housing
  becomes a RING — SupportHousing slab replaced by torus-like
  SupportRing swept around oval (tube radial 0.30/depth 0.36,
  inner tangent = oval exactly, interior curve exact/snug),
  supports shifted back merging into ring, resin ring nested
  visible inside ring front, petals on resin ring. Balanced-
  on-end accepted, grounding fix later (Adam). Two-phase/
  sealed/cat's-eye kept. 16,120 polys, renders iris-v6-*
  closed/petals-unfurled/open/side. Misses: side profile post-
  dominated, ring hides behind petals when open. No push.
- Iris door v7 (2026-12-16, Adam): outer rectangular bits OUT —
  side posts, knobs, lashing, bone pegs, top/base roots removed;
  kept SupportRing, resin ring, petals, membrane, two-phase/
  sealed/cat's-eye. Grounding deferred (ring balances on end).
  11,184 polys, renders iris-v7-* closed/unfurled/open/side.
  Detail: ~/workspace/blender-proof/iris-door/README.md. No push.
- Iris base pedestal (2026-12-16, Adam's exact equations):
  Elliptical Truncated Parabolic Pedestal standalone in
  ~/workspace/blender-proof/iris-door/base/ — R=1.65, H=3.40,
  Y_cut=0.45, s_z=0.55 (DRAFT), a_top=1.05, ring sunk 0.18 into
  top, 2,880 polys, rootwood. Renders base-* alone + seated
  closed/open/side. Grounding deferred item now has its base;
  Adam's eye next. Detail: base/README.md. No push.
- BioForge Slider Bench LIVE (2026-12-16): Space
  `bioforge-slider-bench`, separate slider set/tab per piece
  (Adam: keep them separate), pedestal first with his exact
  equations + bark/gnarl/knot/vein/glow/pulse dials, metrics,
  JSON + Blender Python export; iris/gauntlet/forge tabs queued.
  Adopted from Adam's Gemini pedestal_viewer.html (choking).
  Pins from the same sitting: pulse travels by BRANCH DEPTH,
  not height (Adam: "Branch depth is better than height.
  Would be more realistic"); veins must truly branch
  (trunk→twig), Gemini's wandering stems don't; portal +
  pedestal fuse as one organism — shared organic dials, veins
  crossing the seam, root-flare grip, smooth-union blend with
  a fusion dial (proposed, Adam: "ya, well, that'll work").
  Verified 2026-12-16: bench as built does NOT yet do true
  branching or depth pulse — veins are two-scale ridged noise,
  pulse by normalized height (builder started before the pin).
  Upgrade path: recursive/space-colonization network in
  material space, depth attribute, shader phase by depth,
  existing slider names/exports preserved.
- Fused iris ring + pedestal proof BUILT 2026-12-16; Adam's
  verdict same day: torus didn't truly blend into pedestal and
  veins read glued onto the outside, not under the bark skin —
  algorithm didn't translate 1:1. Welded, not grown as one:
  Adam's Slider Bench params DRAFT (R=2.1, H=8, Y_cut=0.95,
  s_z=0.55 — 4.2x2.31 m footprint, 0.95 m tall; Adam noted he
  hadn't clocked the scale, sliders are for cheap mistakes).
  One continuous skin (join + voxel remesh + relax, smooth-union
  style, no seam), bark/gnarl/knot grown after fusion, 40 true
  branching veins / 7 trunks rooted in pedestal splitting into
  ring, pulse-by-branch-depth as static depth colour (animated
  surge = shader later), petals + cat's-eye two-phase kept.
  57,080 polys, renders + GLB in
  ~/workspace/blender-proof/iris-door/fused/. Misses: bark too
  regular (corrugated ring, pleated skirt), vein twigs pale
  mint/stick-straight/front-only, vertex colour only, bake owed.
  No push. Bench depth upgrade + iris-tab sliders still queued.
- Weird Iris Blender add-on BUILT + delivered 2026-12-16
  (Adam: sliders in Blender instead of chucking numbers at it;
  "make_weird_iris_portal.py ... dork with it"; then "slap on
  whatever it needs to be a plug-in"): installable zip
  ~/workspace/blender-proof/iris-door/slider-script/bioforge-weird-iris-portal-addon.zip
  (single module, Blender 4.2+, accordion N-panel "Weird Iris"
  tab: Pedestal+Ring / Bark, Gnarl+Veins / Door+Pulse; shape
  sliders rebuild live, organic on Grow Organic Skin,
  door_open/glow/pulse live; defaults = Adam's bench numbers;
  also runs as plain script). Fused pedestal+ring+root-grip as
  one skin (voxel-remesh smooth union, Fusion = fillet fatness,
  not analytic SDF), branching veins as carved under-skin
  channels, pulse by branch depth (Blender-only; pulse_phase
  attribute ready for Godot shader). Tested headless Blender
  4.2.23: install/enable/disable/re-enable/build/slider
  rebuild/grow/render clean. Adam installed it on his laptop
  2026-12-16 and iterated same day to v1.4.0: v1.1 portal
  width + petal/membrane controls + per-section materials,
  v1.2 live auto-regrow + veins climbing pedestal→ring,
  v1.3 petals both faces + visible pulse, v1.4 vein tubes
  stripped — veins baked into material attributes, pulse by
  branch depth through the texture (Adam's correction).
  Adam on v1.4 renders 2026-12-16: "I don't know how you
  made those awesome colors, but they are pretty." v1.4
  install/slider verdict pending as of 2026-12-16 16:07 EST.
  Detail: slider-script/README.md.
  Adam's header-library idea same sitting: shared
  bioforge_growth.py machinery (SDF shapes, smooth-union,
  bark/gnarl, under-skin veins, accordion panel builder) so
  other pieces are short make_weird_*.py scripts — portal
  proves machinery first, library extraction step two,
  unpinned. Lesson (Adam): instrument first, numbers second —
  sliders where the geometry lives. No push.
- Weird Gauntlet Blender add-on BUILT + delivered
  2026-12-16 (Adam's notes while poking Iris: hand toggle,
  finger cutoff, vein toggles, leaf-like scales), iterated
  same sitting to v1.1.0 on his notes: "Veins from wrist"
  count selection (1–16, default 7, first dial in Veins
  panel) + "Vein wander (windy)" — veins windy/wandery/
  branchy like roots or real veins, root-walk network,
  under-skin material, no tubes, pulse by branch depth.
  CC-BY hand embedded (J-Toastie), scales cuff-only,
  headless-tested Blender 4.2.23, install-over zip
  ~/workspace/blender-proof/gauntlet-hand/slider-script/bioforge-weird-gauntlet-addon.zip.
  v1.1 install/slider verdict pending as of 2026-12-16
  16:41 EST. Detail: gauntlet-hand/slider-script/README.md.
  No push.
- Model file hygiene (Adam asked 2026-12-16, cleanup done
  same sitting): Drive **BioForge / Models / Iris Portal**
  and **Gauntlet** — one folder per piece, script/addon
  zip/.blend/exports/renders together, exports dated/
  versioned, .blend is source and GLB regenerates,
  Documents is a landing pad only, move don't copy.
  Adam's exported Iris.blend moved out of Documents and
  renamed iris-portal-2026-12-16-adam.blend in Models/Iris
  Portal; both addon zips filed beside their pieces
  (gauntlet zip refreshed to v1.1, size-verified against
  local 2026-12-16).
- Evening addons 2026-12-16 (Adam-directed, all headless-tested
  Blender 4.2.23, install-over zips, no GitHub push): Weird
  Overgrowth (vine/moss script, grows on any model) and Weird
  Forge addons built and iterated (forge heart → split carapace
  chamber v1.2); shared materials component made snap-on, then
  Adam's runtime version: materials folder with preference
  folder picker (not hard-coded), search preference →
  `~/BioForge Materials` → embedded fallback, recipe JSON
  dropped in folder appears without zip rebuild, smart GUI
  attach scans tagged pieces and shows only present components.
  Retrofitted lean zips: Iris v1.6.0, Gauntlet v1.4.0,
  Overgrowth v1.3.0, Forge v1.4.0 — install/slider verdicts
  pending as of 2026-12-16 evening. Detail:
  ~/workspace/blender-proof/bioforge-materials/README.md.
- Weird Homestead 2026-12-16: Adam pinned homestead pieces at
  1 m, concept art first. Seven concepts generated
  (~/workspace/blender-proof/homestead/concepts/INDEX.md);
  Adam liked root floor + briar fence, others (chitin-glass
  wall, corner post, door frame, roof, hero dusk mood) he
  will think about — no model work on those until he says.
  Floor + fence sliders built same evening as Homestead
  v1.1.0: exact 1.000 m footprint, tiled patch proof, 1.7 m
  human + grid toggles, runtime materials from birth, vine
  growth via Overgrowth internally. Misses: low-poly vs
  concept gnarl, weave grid-regular, vein lightning tubes
  not in-material yet. Verdict pending as of 2026-12-16.
  Detail: ~/workspace/blender-proof/homestead/slider-script/README.md.
- Modeling/tools 2026-12-17: BioForge_Tools repo created by
  Adam; five Weird addons + Genre Reroll 0.3 + materials/growth
  libraries staged main 4c78a1f (release zips by hand via
  GitHub Releases). Object tagging (bf_component/bf_feel/
  bf_recipe) retrofitted across addons; Godot feel_office
  prototype pushed 6fad1b7 (particles/pulse from tags, F9
  sliders); lazy-load fix + README pushed 134ea73 with the
  house iris (2026-12-17). Iris-in-
  Godot proof passed (tagged GLB extras → metadata → feel
  office, 7abb350); baked GLB + torch proof c7845bb (7.76 MB
  vs 4.81 unbaked; torch reads best, daylight washes pale,
  petals magenta-glossy). HOUSE IRIS (Adam 2026-12-17): door
  is for player's house — flat threshold, no tree-trunk
  pedestal to climb; pedestal saved for Departure portal.
  Web frame 2.24 m across, centre 1.2 m. Iris v1.8 House Door
  Preset, one animated baked GLB 7.36 MB; v1.9 curl sign
  flipped outward around ring, more curl (tools 72900eb).
  Adam: snail feet livable for now; petals swing+curl, do not
  truly unfurl. One-petal unfurl practice built 2026-12-17
  (~/workspace/blender-proof/petal-unfurl/, zip delivered):
  roll front base→tip, tip hook releases last, sliders
  tightness/speed/final curl; miss closed coil sausage
  front-on. Iris application flips it (flat shield closed →
  roll back over ring): Adam approved 2026-12-17 ~14:15 EST,
  ending ~3/4 furled (tip ~270° over ring, scroll visible,
  slider-tunable), veins/pulse carried through the coil.
  Build in flight as of 2026-12-17 14:20 EST.

## Merge 2026-12-18 — wip → main (PR #2, main c13d741)

- Adam's word 2026-12-18 ~08:27 EST ("Ok please do so", after
  trusting Marlowe to call WIP ready). Delta verified before
  merge: main e8c5d63 → wip 5f908ba, 6 commits (1432769 Godot
  4.8 stamp, 8e21943 recipe obvious fixes, 631332d+b755b62
  clean bone production/spending, 99dbd27 stretch pass, 5f908ba
  gauntlet icons + glass button dress), 14 files +1194/-88.
- Pre-merge tests on wip tree: Godot 4.8 headless --import
  exit 0, boot 300 frames exit 0, zero errors.
- PR #2 merged, main c13d741; origin tree verified identical
  to wip tree (3fc2977). Wip and main now same content; next
  landings stage on wip again. Web untouched; itch copy still
  October web build — stale, refresh at next jump worth
  shipping (Adam deferred itch as "too incremental"
  2026-12-14).

## Parity audit + Codex door (2026-12-20)
- Audit: ~/workspace/bioforge-godot/parity-audit-2026-12-20.md
  (web main c84811a vs Godot main c13d741/wip 5f908ba, trees
  identical pre-fix; import + boot 300 clean). Ranked gaps:
  quests/Departure/Asks Back whole, multiplayer, tutorial/
  How-to/Controls, minimap panel, modes hunt bite/duels,
  BioTunnel travel, news/feedback/credits/playtest kit,
  terrain/viewmodel/flora persistence, perf deferred.
- Fixed in scope: scanner promised "Added to Codex [C]"
  since batch 3 with no C key/screen. hud/codex_panel.gd +
  CODEX [C] seat + C key + Esc + refresh-on-scan; discovered
  x/199 flora, x/194 fauna by name/kind/biomes/scans, search,
  empty state teaches scanner path. Driven test PASS, boot
  clean. Field-note lore remains the quests seam. Wip only;
  merge on Adam's word. Itch still October web build, stale.

## Parity landings 1-5 (2026-12-20, wip only)
Sequence: tutorial → minimap → modes harm → quests core →
multiplayer presence. Each discrete, driven-tested, boot
300 clean, origin hash-verified. Merge only on Adam's word.
1. Tutorial `8098d3b`: 13-step walk, gates never trap,
   HOW [?] help/controls/game info, optional save field.
   Miss: no HUD target highlighting.
2. Minimap `c77f62f`: radar 25/40 m + zone survey, flora
   toggle, tiered Prismatic pings, home rim arrow, hover.
   Miss: cave-exit arrow, biome survey wash, touch inspect.
3. Modes harm `72d0a73`: armed chase/bite table values,
   provoked-only giants, hawk talons, husk burst, shield
   reflect/Spore Answer, death respawn Refuge pouch whole.
   Miss: flora hazards (snap-trap/mouth-vine), duels vs
   explorers (multiplayer seam).
4. Quests core `5a656c8`: 26-quest making chain chapters
   1-3, Q log, tracker card + dismiss/rest, latch +
   silent veteran adoption, gather mirrors Godot recipes.
   Miss: Ask the World, Departure roads, scar choice.
5. Multiplayer presence `9c20100`: WebSocket host/join by
   address, avatars + name plates, host law announced,
   NOMAD LAW callsign guard, two-peer loopback PASS
   (tests/presence_test.tscn). Miss: shared world/entity/
   structure/inventory/quest sync, relay room codes, NAT.
Itch copy still October web build — stale.

## Shared co-op port (2026-12-20, LOCAL — push approval declined)
Adam's word: proceed shared co-op. Built + verified locally
in repo working tree; the wip push approval card was
DECLINED, so nothing landed at origin and no retry was
made. Origin still main c13d741 / wip 9c20100. Merge
still only on Adam's explicit word, after a push he
approves.
- Relay: existing Cloudflare DO reused, same account —
  bioforge-relay Worker, BioForgeRoom DO per room code,
  source relay/ in web repo. GET / 200 verified.
  multiplayer/RELAY.md documents it in Godot repo.
- Transport: presence.gd rewritten to web envelope
  protocol over WebSocketPeer, room codes (6-char web
  charset), seat colors, reconnect 3 s, NOMAD LAW kept.
  Panel: callsign + room code + room chat.
- World sync: host answers newcomer with world_sync
  (targetId-addressed) carrying seed, difficulty, phase,
  zone, host position, parked country. Guest adopts via
  adopt_world into coop_guest parked file, saves
  suppressed while visiting, Leave re-applies own save.
- Live sync: build_placed/removed, flora_harvested,
  fauna_tamed, day_night heartbeat (host, 10 s), chat,
  player_hit through shield consumer. Remote appliers
  in world_view + parked store for unloaded zones.
- Verified: import exit 0, boot 300 exit 0, two-peer
  presence PASS (law+chat+avatar), coop sync PASS
  (build/flora/fauna/day_night/player_hit), parked wire
  round-trip asserts. Two-peer proof used
  tests/relay_standin.py loopback (VM egress proxy
  breaks Godot direct wss TLS); live relay GUI proof
  owed on Adam's laptop.
- Misses: entity state beyond place/remove (storage
  contents, planter, upgrades) not synced; flora
  harvest in unloaded zone not overlaid; zone_request/
  snapshot + tunnel_pair routed but not answered
  (deterministic deal + parked sync covers surface);
  striker cannot yet target peer avatars (player_hit
  receive-only); drops/inventory/quests stay personal
  (web law); GUI unclicked. Itch still October, stale.

## Parity finish landings (2026-12-20, wip only)
Adam: "Ok let's finish what we can for the parity end."
Four discrete landings after shared co-op `3063777`, each
driven-tested, boot 300 clean, origin hash-verified.
Merge only on Adam's explicit word; main still c13d741.
1. Live surfaces `da14c67`: NEWS feed/archive + unread,
   feedback mail door, credits, donate, backquote Playtest
   Kit (debug kit/give/spawn/world/travel/vitals/broadcast,
   fingerprint code lock, code never stored). Test 39/39.
   Miss: web has no EmailJS IDs committed, so mailto/copy
   is the live feedback door; shower visual not rendered.
2. Asks Back + Departure `d81a600`: saga generator/
   Director/latch/consequences, 11 fates/4 families,
   discovery seal, Follow/Answer/Honor/Confront roads,
   scar motive latch. Test 83/83. Miss: ruin loot one-shot
   per entry (interiors regenerate), co-op saga state local.
3. HUD finish `29b8734`: consumable badges, descriptor
   hover/focus/flash, drag grips + device-local layout,
   small-screen chips, zone-label overlap fixed. Test 43/43.
   Miss: layout device-local (web also rides save), tier
   line fixed Tier 1, GUI unclicked.
4. Fidelity `d4092b0`: carved terrain mesh+collision with
   everything seated, first-person gauntlet/tool/Left Hand
   viewmodel, flora persistence + hazards, BioTunnel
   pairing/travel. Test 57/57. Miss: no shared build datum,
   river ribbons flat per segment, viewmodel dress simplified.
Remaining: Adam GUI bug-test on laptop, perf (deferred by
Adam 2026-12-14), field-note lore prose, co-op entity state
beyond place/remove, live-relay GUI proof. Itch copy still
October web build — stale, Godot not ready to ship there
(Adam 2026-12-20).
