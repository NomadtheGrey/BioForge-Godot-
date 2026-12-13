# BioForge → Godot conversion — checklist

Decision: Adam, 2026-12-13. Repo: NomadtheGrey/BioForge-Godot-
(note trailing hyphen). Web BioForge stays live as reference.
Reason: Godot maintainability/turnaround + multi-platform exports
(web/.exe/.apk). Marketing remains weakest link; hook work parallel.

## Creature models
No model files to convert — creatures are procedural Three.js code.
Species designs/data (216 species, 11 biome families, hybrid graph)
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
- [ ] 5. Creature bodies per family (procedural GDScript).
      Web bodies are bespoke per species (193 switch cases in
      creatureMeshes.ts/creatureMeshesLate.ts); parts extracted
      to data, replayed through MultiMesh shape buckets.
      Meadow/wetland/fungal/rootwood landed 2026-12-13 (98 sp); 7 to go.
- [ ] 6. One Law of Life: wild layers, census, absence clock.
- [ ] 7. Pens + managed breeding (Clarissa's request).
- [ ] 8. Crafting/recipes, tools, structures/base building.
- [ ] 9. Saves, settings, export presets (web/.exe/.apk).
- [ ] 10. itch page update / Steam decision.

Status as of 2026-12-13: slices 1-4 landed on wip; slice 5
in progress, family by family in hop order.
