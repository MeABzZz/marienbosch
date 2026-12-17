"""Generate the ODbL scenario grid from two GDAL/OSM GeoJSON layers.
Usage: python scripts/create-commewijne-grid.py multipolygons.json lines.json
Obtain the layers from the Suriname OpenStreetMap extract at Geofabrik, use
GDAL's OSM driver and spatial filter -55.032 5.860 -54.996 5.892.
"""
import json, sys, math
polys, lines = (json.load(open(path, encoding='utf-8'))['features'] for path in sys.argv[1:3])
W, H = 120, 100
WEST, SOUTH, EAST, NORTH = -55.026, 5.8648, -55.003, 5.8840

def grid(pt):
    return ((pt[0] - WEST)/(EAST-WEST)*W, (NORTH-pt[1])/(NORTH-SOUTH)*H)

def inside(x,y,ring):
    j = len(ring)-1
    hit = False
    for i,(a,b) in enumerate(ring):
        c,d = ring[j]
        if (b>y)!=(d>y) and x<(c-a)*(y-b)/(d-b)+a: hit = not hit
        j=i
    return hit

def rings(feature):
    g=feature['geometry']
    polys=[g['coordinates']] if g['type']=='Polygon' else g['coordinates']
    return [[list(map(grid,ring)) for ring in poly] for poly in polys]

def distance_sq(x,y,a,b):
    dx=b[0]-a[0]; dy=b[1]-a[1]
    if not dx and not dy: return (x-a[0])**2+(y-a[1])**2
    t=max(0,min(1,((x-a[0])*dx+(y-a[1])*dy)/(dx*dx+dy*dy)))
    return (x-a[0]-dx*t)**2+(y-a[1]-dy*t)**2

water = [p for f in polys if f['properties'].get('natural')=='water' for p in rings(f)]
assert any(f['properties'].get('osm_id')=='11908416' for f in polys), 'Missing Commewijne polygon'
woods = [p for f in polys if f['properties'].get('natural') in ('wood','mangrove') or f['properties'].get('landuse')=='forest' for p in rings(f)]
segments=[]
for f in lines:
    if f['properties'].get('waterway')!='canal' or (f['properties'].get('z_order') or 0)<0: continue
    g=f['geometry']
    for line in ([g['coordinates']] if g['type']=='LineString' else g['coordinates']):
        pts=list(map(grid,line))
        segments.extend(zip(pts,pts[1:]))
def contains(x,y,shapes):
    return any(inside(x,y,p[0]) and not any(inside(x,y,r) for r in p[1:]) for p in shapes)

raw=[]
for y in range(H):
    row=''
    for x in range(W):
        a,b=x+.5,y+.5
        row += ('~' if contains(a,b,water) or any(distance_sq(a,b,p,q)<.42 for p,q in segments)
                else 'T' if contains(a,b,woods) and (x*71+y*103+x*y)%17<11 else '.')
    raw.append(row)
near=lambda x,y: any(raw[j][i]=='~' for i,j in ((x-1,y),(x+1,y),(x,y-1),(x,y+1)) if 0<=i<W and 0<=j<H)
rows=[''.join(':' if ch=='.' and near(x,y) else ch for x,ch in enumerate(row)) for y,row in enumerate(raw)]
assert sum(r.count('~') for r in rows) > W*H*.1
assert sum(r.count('.') for r in rows) > W*H*.4
with open('src/commewijneGrid.ts','w') as out:
    out.write('// ODbL data © OpenStreetMap contributors. See MAP-DATA.md. North up.\n')
    out.write('export const commewijneGrid = '+json.dumps(rows,indent=2)+';\n')
print('\n'.join(''.join(r[x] for x in range(0,W,3)) for r in rows[::4]))
print('listing pin grid:',grid((-55.014736,5.87655)))
