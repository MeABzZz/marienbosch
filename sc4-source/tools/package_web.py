"""Store the Wasm as gzip bytes to fit the hosting asset size limit.
The loader decompresses the bytes in-browser before giving them to Godot.
"""
from pathlib import Path
import gzip

p=Path('dist')
wasm=p/'index.wasm'
with wasm.open('rb') as src, gzip.GzipFile(filename='', mode='wb', fileobj=(p/'index-wasm.bin').open('wb'),mtime=0) as out:
    while part:=src.read(1024*1024):
        out.write(part)
html=p/'index.html'
s=html.read_text()
loader='''<meta name="description" content="Play the standalone OpenSC4-based OpenCity riverfront district.">
<script>
const fetchOriginal = window.fetch.bind(window);
window.fetch = async (input, init) => {
  const url = new URL(typeof input === "string" || input instanceof URL ? input : input.url, location.href);
  if (url.origin !== location.origin || !url.pathname.endsWith("/index.wasm"))
    return fetchOriginal(input, init);
  const blobUrl = new URL("index-wasm.bin", url);
  const result = await fetchOriginal(blobUrl, init);
  if (!result.ok || !result.body) return result;
  const response = new Response(result.body.pipeThrough(new DecompressionStream("gzip")),
    { headers: { "Content-Type": "application/wasm", "Content-Length": "__WASM_BYTES__" } });
  return response;
};
</script>
<style>
#legal { position: fixed; right: 9px; bottom: 4px; font: 11px system-ui,sans-serif; color: #e4f7e1;
z-index: 4; padding: 3px 5px; background: #112925; border-radius: 4px; }
#legal a {color: inherit;}
#legal:focus-within {outline: 2px solid white;}
</style>'''.replace('__WASM_BYTES__',str(wasm.stat().st_size))
assert '<script src="index.js">' in s
s=s.replace('</head>',loader+'\n</head>').replace('</body>','<div id="legal"><a href="https://www.openstreetmap.org/copyright">Map license</a> · <a href="opencity-sc4-source.zip">Source / AGPL</a></div></body>')
html.write_text(s)
wasm.unlink()
