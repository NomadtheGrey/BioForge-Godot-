# BioForge → Godot conversion — checklist

Decision: Adam, 2026-12-13. Repo: NomadtheGrey/BioForge-Godot-
(note trailing hyphen). Web BioForge stays live as reference.
Reason: Godot maintainability/turnaround + multi-platform exports
(web/.exe/.apk). Marketing remains weakest link; hook work parallel.

## Creature models
No model files to convert — creatures are procedural Three.js code.
Species designs/data (194 fauna / 199 flora, 11 biome families,
hybrid graph)
carry over as data; body-building code gets rewritten in GDScript
(primitives/ArrayMesh), family by family.

## Slices (discrete, verified, playable each step)
- [x] 1. Scaffold: Godot 4.7 project, manifesto, wiring-only main,
      WIP branch discipline, conversion checklist in repo.
      (Landed on wip 2026-12-13; headless boot clean.)
- [x] 2. World gen + one biome family + creature spawn/wander.
      (Meadow home census exact; neighbors are marked meadow
      placeholders until slice 4. Landed on wip 2026-12-13.)
- [x] 3. Player controller + camera + HUD basics.
      (First-person WASD/arrows, mouse capture look, sprint/jump,
      health/stamina bars, zone readout, touch drag + hold-move.
      Landed on wip 2026-12-13.)
- [x] 4. Remaining biome families (10) + flora/fungus.
      (All 11 families + variants + hybrid margins by the web
      algorithm and dice; census + bonus tables extracted from
      flora.ts/species.ts; MultiMesh rendering. Landed on wip
      2026-12-13.)
- [x] 5. Creature bodies per family (procedural GDScript).
      Web bodies are bespoke per species (193 switch cases in
      creatureMeshes.ts/creatureMeshesLate.ts); parts extracted
      to data, replayed through MultiMesh shape buckets.
      All 11 families landed 2026-12-13: 194/194 species,
      1062 parts.
- [x] 6. One Law of Life: wild layers, census, absence clock.
      (Pure resolver ported from web immigration.ts: wandering
      transfers, wild births, far-country stranger, Moments,
      shared age field. Parked snapshots persist in a small
      user:// JSON — the minimal slice-9 predecessor, not a
      save system. Landed on wip 2026-12-13.)
- [ ] 7. Pens + managed breeding (Clarissa's request).
- [ ] 8. Crafting/recipes, tools, structures/base building.
- [ ] 9. Saves, settings, export presets (web/.exe/.apk).
- [ ] 10. itch page update / Steam decision.

Status as of 2026-12-13: slices 1-6 landed on wip, glow pass,
flora fix, parity P2 day/night/sky, P2b flora cheap-life,
P3 water (flat grid-look, exact web dealing), P4 batches
1-2 creature motion, and P5 batch 1 structures landed.
Parity order
(Adam): flora → day/night/sky → water → creature motion →
structures → tools/crafting → saves → sound; terrain PARKED;
pens behind parity.

Canonical conversion record: the tracker home
(~/workspace/bioforge-godot/CONVERSION.md); this repo copy is
the checklist plus the known-gaps list below.

## Known gaps / later (fidelity notes from slice 5)
- BURROW MOUSE has no bespoke body — it never had one in the web
  build either (no case in creatureMeshes; renders the default
  amber sphere). Adam to rule: design it a real body later, or
  keep the honest sphere. (Jotted 2026-12-13 at Adam's ask.)
- GLOW PASS DONE 2026-12-13 (Adam's word): emissive truth
  re-extracted from the web cases (181 parts / 60 fauna species;
  71 flora species crown-glow), emissive buckets + shader +
  WorldEnvironment bloom. Numbers DRAFT; bloom always on (no
  day cycle yet). Burrow Mouse left flat per Adam's ruling.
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
- SKY P2 DONE 2026-12-13 (Adam's parity order): 600 s cycle,
  binary suns in mutual orbit, ringed giant + 3 moons, seeded
  star field, web palette/dayness/fog, HUD Day + clock. Phase
  not persisted yet (saves slice). Shelf 1 dome dressing
  (constellations, nebulae, galaxies, comets, meteors, aurora)
  not yet ported. Light/ambient/fog strengths DRAFT.
- Capsules read as ellipsoids; tapered cylinders lose taper;
  spiral_moth's tube spiral reads as a flat torus; flora
  hemisphere caps read as half-height ellipsoids, open cones
  solid.
- MOTION P4 BATCH 1 DONE 2026-12-13: web wander model,
  Brownian idle wiggle (all species), blink hare, hermit
  day-hold, boiler-crab steam, hunter alert regard; DRAFT
  bob/lean/breathing retired. Census in
  world/creature_motion.gd. (Swim/dive landed with P3;
  pond/river species deal again.)
- MOTION P4 BATCH 2 DONE 2026-12-13: social/species
  engines (world/social_motion.gd) — valley staff
  (gladhand/threshold hound escorts, taster verdict),
  answer-deer mirror + calm regard, heartbearer road,
  meadowback sentinel rotation, moon-moth candle road,
  fall-hawk circle/stoop/climb, lodestone stare, hush-hound
  pursuit + heart sanctuary, leash latch, cave citizens
  (gloom skitter dart, spore husk burst — motion only,
  caves are P5, code-path verified). Batch 3 gated on
  taming/modes/tools. Seams named in the module header:
  witness notes, cargo sap drop, talon/bite/burst harm.
- STRUCTURES P5 BATCH 1 DONE 2026-12-13: census of all 46
  StructureType kinds in world/structures.gd header; batch 1
  = world-dealt set (cave mouths + dressing, ruin landmarks
  + dressing/gate by world fate, root bridges, tender
  husks, bone scenery, fulgurite, petrified shrooms, the
  Presence) + starter homestead with beating heart tile.
  Web dealing/collision numbers verbatim; part-row buckets;
  iris doors open on proximity; clear-ground placement law;
  fauna panel barrier wired (unwired in web). Batches 2/3 =
  cavern / ruin interiors. Driven test 33/33; home 3x3 sim
  step ~33 ms headless, 301 buckets.
- STRUCTURES P5 BATCH 2 DONE 2026-12-13: the cavern
  instance (world/cavern.gd). Web CA verbatim, seed =
  instanceId alone; citizens + cave flora deal inside;
  Heart sanctuary 4.5 m; descent stack, vine climb,
  exit through clear-ground; instance space (0,-200,0),
  surface sim pauses underground; sky owns cavern dark
  (numbers DRAFT); doorways on E/USE until tools;
  plantings seam in the parked store (instances renew
  identical, as web). Verified vs an independent Python
  port: grid/features/citizens identical, 5 cases L1-L3.
  Driven test 79/79, boot clean, cavern screenshots.
  Home 3x3 sim ~27 ms, 270 buckets; inside cave ~1.2 ms,
  12 buckets. Batch 3 = ruin interior.
