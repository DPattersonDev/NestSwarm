# NestSwarm local trusted PvP service prototype

This is a **separate development service**, bound strictly to `127.0.0.1`. The standard game and direct casual Host/Join are unchanged. Public casual matchmaking and Ranked remain unavailable in the game UI; this prototype is not a deployed or secure public online service.

## What actually runs

- A dedicated headless Godot process with two separate matchmaking queues: casual and ranked. One authenticated account can hold one session/queue/match at a time; ranked pairing uses server-owned Elo and widens rating range over waiting time.
- Local accounts are provisioned via an operator-owned JSON file (never commit real credentials). The service checks the supplied test token and build, rejects unauthenticated/duplicate/stale requests, validates four distinct character names, cells and server-owned upgrade offers with the existing PvP rules. Other players' team/formation/choices stay private until both lock in.
- The dedicated process runs the **existing PvP battle scene and combat logic**; clients submit decisions, never damage/health, ratings or winner claims. Client-to-client relay is disabled. Clients receive authoritative state snapshots and results; compact fixed-field snapshots avoid repeatedly serializing keys in each unreliable packet. Teams remain fixed after round 1 as in existing private PvP; each subsequent planning round offers one upgrade per character. Default first to 3 wins, maximum 9 rounds (then leading score wins or draw).
- A single-process persistent rating store uses same-directory atomic replacement, records unique server-generated match IDs, and refuses conflicting duplicate results. Ranked applies provisional 1000-start Elo; casual never changes rating. If settlement fails, matchmaking pauses instead of claiming rating credit.
- One match executes at a time because the existing combat depends on global GameState. Additional players can wait in separate queues. No reconnect or host migration. Before combat, a leave/disconnect cancels unrated. After combat begins, voluntary or disconnect forfeits award the remaining side; planning timeout with one ready after combat is a forfeit, otherwise cancellation. No public ban/penalty policy is implied.

## Local start

Create an operator-only local account JSON file mapping two or more short account IDs to distinct securely random tokens (at least 16 characters). For instance, generate two **test-only** 32-byte random values with Python's secrets.token_hex(32), write them to a local temporary JSON file, and keep the file out of Git. Avoid logging tokens.

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://scripts/pvp_service/local_service_main.gd -- --accounts=/path/to/local-accounts.json --ratings=/path/to/local-ratings.json --port=24569
```

The service runner deliberately offers no non-loopback bind option. The low-level RPC protocol is shared in `scripts/pvp_service/service.gd`. It currently has test clients, not a public player-facing UI. It is **not suitable for real accounts**: test tokens are sent over localhost without a production authentication/encryption system, and file persistence is single-writer only (not multi-instance database durability).

## Verification

```sh
godot --headless --path . --script res://tests/pvp_service_rating_store_smoke.gd
```

For a real three-process integration test, create a fresh test account JSON file containing `a` and `b` (distinct random tokens), and a new unused rating-file path. Use matching tokens in the two client processes. The test runner uses first-to-two **only for shorter natural combat tests** and accelerates physics without forcing a winner. Normal service runner defaults to first-to-three. Launch server first and wait for `LOCAL SERVICE TEST READY`, then both clients within 15 seconds:

```sh
godot --headless --path . --script res://tests/pvp_service_network.gd -- --role=server --accounts=/path/to/local-accounts.json --ratings=/path/to/fresh-test-ratings.json --port=24569
godot --headless --path . --script res://tests/pvp_service_network.gd -- --role=a --token=<a-test-token> --port=24569
godot --headless --path . --script res://tests/pvp_service_network.gd -- --role=b --token=<b-test-token> --port=24569
```

Both clients exercise authentication, mixed queue isolation, cancellation, formation validation, private lock-ins, authority snapshots, natural multi-round results, server-owned inter-round upgrade offers and rejection of forged upgrade indices, casual vs ranked credit, and server-side persisted duplicate-result checks. No external network or deployment is exercised.

## Required before real online modes

1. Choose authorized hosting and account/authentication infrastructure. Replace local test tokens with authenticated sessions using secure transport. Implement rate limits, adversarial validation/fuzz tests and appropriate privacy/security controls.
2. Isolate combat GameState per match worker; add durable matchmaking sessions, reconnect/cancel/forfeit policy and dedicated worker scheduling. Current one-battle service cannot scale or recover active matches after process exit.
3. Transactional database with server-enforced idempotent match settlement and audit trail; validate against duplicate requests/concurrent workers. Current atomic file replacement protects a single service writer from partial normal writes, not multi-instance or power-loss durability.
4. Build and exercise actual regular/Ranked client queue/draft/placement/result UI with real authenticated accounts and production-ready transport; only then enable public matchmaking.

No paid services, external contact, deployment or changes to the approved offline visuals are part of this prototype.
