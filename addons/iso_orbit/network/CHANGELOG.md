# Network Changelog

## 2.0.0

- Added server-authoritative multiplayer. A player can join a running game and reclaim the same slot after a
  disconnect within the configured grace period. The default is 60 seconds.
- Added ENet transport with optional DTLS and an in-process transport for a local host and repeatable tests
  with latency, packet loss and outages.
- Added `NetWorld` for spawning objects, assigning ownership, sending events and tracking objects across spaces.
  Clients interpolate remote objects and can predict their own input and reconcile it with the server.
- Added connection status and recovery controls. Players who remain connected can keep playing when another
  player disconnects.
- The connection overlay's message keeps a minimum width, so short messages no longer squeeze the panel.

See the [migration guide from 1.3.0](../../../docs/en/migration-2.0.md) in the demo repository.
