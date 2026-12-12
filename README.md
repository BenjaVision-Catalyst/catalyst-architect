# Catalyst Architect

Server-side construction for Catalyst. Architect will own the planet grid,
survey geometry and accepted construction revisions. The Unreal plugin handles
authoring and presentation. [Catalyst Architect for Unreal](https://github.com/BenjaVision-Catalyst/catalyst-architect-ue-plugin)

BVC loads the `Core` group of `BaselineOfCatalystArchitect` from the local
`src/` checkout in GT and the GemStone DevKit `--with-seaside` profile. The
default group also selects Core. The initial package reserves the portable
source boundary for the grid implementation. Production GemStone will load
the same source through Rowan when its deployment profile is qualified.
