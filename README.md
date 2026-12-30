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

Run `BVCArchitectPlanetGridTest suite run` in GT. Plot mapping has been
checked on GT only. It derives geometry without allocating land or
assigning player rights.
