# Catalyst Architect

Server-side construction for Catalyst. Architect owns the planet grid.
It will own survey geometry and accepted construction revisions. The Unreal
plugin handles authoring and presentation. [Catalyst Architect for Unreal](https://github.com/BenjaVision-Catalyst/catalyst-architect-ue-plugin)

BVC loads the `Core` group of `BaselineOfCatalystArchitect` from the local
`src/` checkout in GT and the GemStone DevKit `--with-seaside` profile. The
default group also selects Core. Load `Tests` to run
`BVCArchitectPlanetGridTest`. Production GemStone will load the same source
through Rowan when its deployment profile is qualified.

## Planet grid

`BVCArchitectPlanetGrid` uses the planet's body-fixed axes and metres. A
grid version fixes the positive whole-metre radius of its spherical core.
Shell course zero starts at that radius. Every shell course is 1 m high.

For an inner course radius `r`, the face resolution `n` is the smallest
power of two with `3r < 2n`. The reference width at a face centre is
`2r/n`. Actual surface widths vary across the face. Subdivision keeps
the original boundaries and splits the top contact into four equal
regions in face coordinates.

| Surface radius | Reference width at the surface | Splits above the surface through +500 m | Reference width at +500 m |
| --- | --- | --- | --- |
| 50 m | 0.781 m | +36, +121, +292 m | 1.074 m |
| 1,000 m | 0.977 m | +366 m | 0.732 m |
| 2,000 m | 0.977 m | 0 splits | 1.221 m |

Save a cell address as `[planetId, gridVersion, face, course, u, v]`.
The grid derives the resolution from the course. The core uses
`[#core, -1, 0, 0]` in the final four fields. Point lookup selects the
dominant axis with X, Y and Z as the tie order. Lateral joins use exact
edge coordinates before projection, and radial joins resolve from either
side through the same subdivision.

GT and GemStone DevKit 3.7.5 ran the same seven grid checks. They cover
address round trips, edge contacts on all six faces, equatorial closure in
both directions, split courses and the core boundary.

## Planetary plots

Send `plotAnchorFor:` to the grid with a canonical construction address.
It returns a `BVCArchitectGridAddress` scoped to the same planet and version.
The core and courses 0–3 map to the core address. After that, the anchor
is the low-U, low-V cell of an 8 × 8 block footprint at course 4, 12, 20, …
Each footprint follows all subdivisions for eight courses. For a one-metre
core the first band starts at radius 5 m and reaches 32 × 32 cells per face
at radius 11 m.

`plotNeighbourOf:across:`, `plotBelow:` and `plotsAbove:do:` accept any cell
in a plot and return or visit neighbouring anchors. Lateral edges use the
same symbols as `neighbourOf:across:`. The core has no side or lower plot.
Iterate all upper contacts, since the first six plots on FirstPlanet each
touch sixteen in the second band. Check fixtures using their full geometry.

Run `BVCArchitectPlanetGridTest suite run` in GT for the geometry checks.

## Plotted areas

Use one `BVCArchitectPlotMap on: grid` per world. Supply nonempty string
IDs and a construction cell anywhere in the intended plot.

```smalltalk
map := BVCArchitectPlotMap on: grid.
map found: 'farm' named: 'Riverside Farm' owner: 'Jupiter' beacon: 'first' at: cell.
decision := map previewAddition: nextCell to: 'farm'.
decision isAllowed ifTrue: [ map add: nextCell to: 'farm' ].
```

`areaAt:` and `areaForBeacon:` return the named area or nil. `plotsIn:`
takes an area ID and returns its connected anchors. To move a beacon,
use `addBeacon:at:in:` before `removeBeacon:`. Removing the last beacon
releases that area's plots. Move a beacon off a plot before removing the plot.

`previewRemoval:from:` and `remove:from:` check connectivity within the
named area through lateral and radial face contacts. Both additions and
removals recheck the current map when applied. Inspect the returned
decision's `reason`, `compactness`, `warns` and `isRestricted`. A removal
reports the lowest surviving affected score, or nil if none remains.

`holdingAt:` and `compactnessAt:` follow one owner's lateral neighbours
across area boundaries on one layer. The span uses the shortest unfolded
surface distances between plot corners. Scores at or below 50% warn.
A horizontal addition below 45% must improve every holding it joins.
Radial additions to the same area are exempt.

Run `BVCArchitectPlotMapTest suite run` in GT. The map is in memory.
The writer must serialize changes and authorize the actor to manage the
applicant area. No world objects are placed or removed by these operations.

## Plot protection

Founding, previewing an addition and applying it use the same consent
check. A border includes horizontal corners and the immediate radial face
contacts. Additional square rings use the combined lateral holding. The
nearest contributing areas share ties and each has its own activity clock.
The reverse search visits at most seven rings around a candidate. Measuring
an affected holding still depends on its size.

The area owner can set standing rules separately for `#connect` and
`#reserve`. Supply the authenticated owner as the last argument.

```smalltalk
map setPermission: #connect for: 'Ada' to: #allow in: 'farm' by: 'Jupiter'.
map setPermission: #reserve for: 'Ada' to: #ask in: 'farm' by: 'Jupiter'.
```

The default is `#ask`. Inspect `decision interests` for a dictionary from
`{areaId. action}` to `{ownerId. rule}`. The same area can require both
actions. `decision stakeholders` deduplicates owners with unanswered
interests. Any `#deny` gives `#denied`, otherwise any unanswered interest
gives `#conditional`. Neither changes membership or creates a request.
The applicant's own interests require no consent.

Pass a resolved land stewardship tier (1–5 or `#new`) to
`stewardshipFor:stars:`. New or missing ratings use tier 3.
`reservationWidthAt:` reports the effective extra width at a member cell.
Use `recordBuildActivityAt:by:authorizedBy:` with a trusted two-argument
block checking the actor and area for build access. The default clock uses
real seconds. Tests inject a seconds block through `on:clock:`.
Run `BVCArchitectPlotProtectionTest suite run` in GT.

## Conditional proposals

Use a fresh request ID and the authenticated player on the serialized writer.
Start with `propose:to:as:by:` for an existing area owned by the player or
`propose:found:named:beacon:as:by:` for a new area. The latter takes the
beacon cell first. The beacon and area remain provisional until acceptance.

```smalltalk
map propose: firstCell to: 'farm' as: 'survey-1' by: 'Jupiter'.
map extend: 'survey-1' with: nextCell by: 'Jupiter'.
map submit: 'survey-1' by: 'Jupiter'.
```

Check each returned symbol before proceeding. Valid draft changes return
`#draft`. Use `withdraw:from:by:` to remove a cell. Keep the founding cell
until last. Removing the last cell abandons the draft. Once submitted,
removing any member withdraws the frozen request. Use a fresh ID to revise it.

Submission returns `#approved` immediately if no votes are required, or
`#pending` while awaiting consent. Inspect `proposalAt:` for anchors, named
interests, applicant, deadline and unanswered owners. Use
`map respond: #approve to: 'survey-1' by: 'Ada'` or respond with `#refuse`.
Use the same standing permission API for future applications. A vote alone
does not change standing rules.

Each review reads current membership and stages additions in private indexes.
Publication requires the original target and affected area identities, valid
geometry and consent. A new interest or newly required vote invalidates the
request. A conflicting permanent claim retires the entire losing proposal.
Use `statusOf:` for the final outcome. Closed IDs cannot be reused.

Expiry runs at or after seven days from submission. The map checks on
access and through `expireProposals`. Inspect `noticesFor:limit:` without
consuming notices. A response supersedes the voter's pending notice.
Closing the proposal replaces outstanding requests with outcome notices.

Run `BVCArchitectPlotProposalTest suite run` and
`BVCArchitectPlotProtectionTest suite run` in GT.

## GT persistence and delivery

`BVCArchitectPlotStore` wraps the map on the serialized editor writer.
Use `create` only for a deliberately new world allocation. Use `recover`
on reopen. Missing, incompatible or incorrectly scoped state fails closed.
The editor device key `{worldOwner. device. #plotsV1}` identifies the
world's plot checkpoint. Its record contains the format version, world key,
plotting revision and trusted STON graph. Keep that graph private to the
host. Never decode client-provided STON.

Use `write:` with a block taking the map for a complete operation. The
store stages changes in a detached graph and invokes the host checkpoint
before sending notices. A failed checkpoint restores the prior record.
`read:` supplies a detached view. The writer must check the authenticated
actor. A plotting revision does not replace a FirstPlanet edit receipt.

Recovery checks grid scope, connected membership, beacon indexes, votes
and notices. It expires overdue requests before reviewing remaining pending
applications. It preserves absolute deadlines, activity times and closed IDs.
Rebind the clock and session receiver on each open.

The default clock records whole Unix seconds on both GT and GemStone.
Version 2 checkpoints use that epoch. Version 1 checkpoints written with
GT's default clock convert activity times and absolute deadlines from
1901 on read. The next write records version 2. Injected test clocks keep
their own units across a round trip. Use the same clock convention to reopen.
The GT reader allows composite keys only for these trusted snapshots and
rebuilds their indexes after resolving object references.

The delivery identity within a world is `{requestId. state. recipient}`.
Deduplicate by this identity before acknowledging. Delivery is at least
once. Acknowledging receipt has no effect on consent. An authenticated
connection can acknowledge only its own delivered events. Reconnect
retries unacknowledged events. The GT owner advances batches of up to 32
per connection through `progress`. Use `retry` to retry outstanding events
on existing connections.

Run `BVCArchitectPlotRecoveryTest suite run` in the GT project with Users
loaded. The store writes one complete plot graph per commit, grouping U,V
pairs by area, face and course. Reopening reconstructs the canonical address
index. Existing embedded graphs with address dictionaries remain readable.

The initial GT storage budget is 512 KiB of UTF-8 snapshot text per world.
For each pending proposal of n cells with P permanent plots, reserve
n(n+1)/2 possible attempts for deferred cells and n(P+n) units for affected
holdings. Totals across pending proposals must fit 256 attempts and 65,536
holding units. These conservative bounds limit synchronous replay. They do
not guarantee elapsed time. Check both budgets before publication and on
recovery. An over-budget write fails with the prior record intact. Never
discard votes or closed IDs to fit. Revisit the budgets and terminal ID
retention before enabling a large world.
