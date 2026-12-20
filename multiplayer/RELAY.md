# BioForge co-op relay — one Durable Object per room

Shared co-op (web and Godot) speaks one protocol over
one relay on Adam's Cloudflare account:

- Worker: `bioforge-relay`
  (`wss://bioforge-relay.nomadthegrey71.workers.dev`)
- Durable Object class `BioForgeRoom`, binding `ROOMS`:
  one DO instance per room code (`idFromName(code)`),
  hibernation WebSocket API, broadcast each message to
  everyone else in the room, never echo the sender.
- Source of record: `relay/worker.js` + `relay/wrangler.toml`
  in the web repo (`NomadtheGrey/BioForge`), deployed via
  Workers Builds (root directory `relay/`,
  `npx wrangler deploy`). The dashboard cannot create DO
  bindings/migrations; Git deploy carries them.
- No second account or instance is needed for Godot:
  the Godot client (`multiplayer/presence.gd`) connects
  to `/room/<CODE>` and sends the web envelope
  `{type, id, senderId, senderName, senderColor,
  roomCode, payload, timestamp}`. Web and Godot peers
  in one room hear each other; payload shapes that
  differ by client (parked country vs web snapshots)
  are ignored by the other client's filters.
- Verified 2026-12-20: `GET /` answers 200
  "BioForge room relay is running." The dev VM's egress
  proxy breaks Godot's direct `wss://` TLS handshake, so
  the two-peer proof runs against
  `tests/relay_standin.py` (identical room/broadcast
  semantics on loopback); live-relay play is Adam's
  laptop check.
