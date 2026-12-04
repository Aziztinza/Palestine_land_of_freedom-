# Web deployment (Cloudflare Pages)

Live: https://palestine-land-of-freedom.pages.dev

Steps (Godot 4.3, single-thread web template, no special headers needed):
1. `godot --headless --path . --export-release Web build/web/index.html` (preset in export_presets.cfg)
2. Cloudflare Pages allows files up to 25 MiB but index.wasm is ~35 MB, so split it:
   `split -b 18000000 -d index.wasm index.wasm.part && mv index.wasm.part00 index.wasm.part1 && mv index.wasm.part01 index.wasm.part2 && rm index.wasm`
   The preset injects a small script that fetches both parts and joins them in the browser.
3. `wrangler pages deploy build/web --project-name palestine-land-of-freedom --branch main`

Font: fonts/Cairo.ttf (SIL OFL) is set as the default theme font, because browsers have no system Arabic font.
