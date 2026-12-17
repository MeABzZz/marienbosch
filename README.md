# OpenCity

A standalone, modified edition of the classic city simulation, built on [Graeme McCutcheon's HTML5 port](https://github.com/graememcc/micropolisJS). Mariënbosch, the first scenario, uses the real Commewijne shoreline and mapped canals, generalized into an approximate playable area. See [map provenance](MAP-DATA.md). It is not a land survey, an investment offering, or a real property transaction. Nothing in a save or in the game grants real-world rights.

Start on the default map, or switch to a random map. Use the build menu to zone land, add a power plant and connect buildings with power lines and roads. The original simulation handles traffic, population, demand, spending, taxes and disasters. Use arrow keys or WASD to pan with a keyboard. On a touch screen, tap to build and swipe to pan. Save stores progress in the current browser.

## Build

Requires Node.js 20.19+ or 22+.

```sh
npm ci
npm run build
npm test -- --runInBand
python3 -m http.server 8080 --directory dist
```

Open http://localhost:8080. For distribution, also put the matching complete source archive at `dist/SOURCE.zip`. For a committed tree: `git archive --format=zip --output=dist/SOURCE.zip HEAD`. Host the directory on any static host in the same path. It does not need Pagehive, a database, a wallet or an account. The prototype uses local storage for game saves only.

## License and origin

Modified in December 2026. Upstream baseline: `f13a1624d111d235e804bd80f48ba7c9f66a8e0f`. Original simulation by Maxis; open-source Micropolis lineage and JavaScript port by Graeme McCutcheon and contributors. The Micropolis name is a registered trademark of Micropolis Corporation (Micropolis GmbH). This edition is independent and does not claim affiliation or endorsement. See [LICENSE](LICENSE), [COPYING](COPYING) and [MicropolisPublicNameLicense.md](MicropolisPublicNameLicense.md). Preserve all notices when redistributing.

The first build does not include competitions, real parcel boundaries, purchase features, or a real flood model.
