# OpenCity • OpenSC4 build
This self-contained Godot project is in the AGPL-3.0-or-later continuation of
OpenSC4 at db0bf4a7c57264f4ad55674d9b16997d986ff992. The graded orthographic camera
and SurfaceTool terrain pipeline are adapted from OpenSC4. The original
SC4 file readers are not invoked by this game, and no EA game files, UI, artwork
or branding are bundled. See LICENSE in the parent checkout and MIT
Godot attribution/license. OpenStreetMap map data is ODbL; see maps/MAP-DATA.md.

Use Godot 4.8 with the single-threaded Web export template installed.
  godot --headless --path . --script tests/district_test.gd
  mkdir -p dist
  godot --headless --path . --export-release Web dist/index.html
  python3 tools/package_web.py

Open over HTTPS. Standalone browser games should ship with the corresponding
source ZIP linking back to the exact build. Game credits, terrain heights,
building behavior and plot footprint are not financial or land survey data.
