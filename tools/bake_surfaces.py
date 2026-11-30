"""Bake seamless architectural tiles. Color.a stores inverse emission; detail stores normal XY, roughness and metalness."""
from math import cos, floor, sin, sqrt, tau
from pathlib import Path

from bb_glb_core import encode_png_rgba

SIZE = 128


def clamp(x):
    return min(1.0, max(0.0, x))


def grain(x, y, seed=0):
    n = (x * 374761393 + y * 668265263 + seed * 982451653) & 0x7fffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
    return (n % 10007) / 10007.0


def field(x, y, cells, seed):
    u, v = x * cells / SIZE, y * cells / SIZE
    i, j = floor(u), floor(v)
    u, v = u-i, v-j
    u, v = u*u*(3-2*u), v*v*(3-2*v)
    a, b, c, d = [grain((i+dx) % cells, (j+dy) % cells, seed)
                  for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1))]
    return (a*(1-u)+b*u)*(1-v) + (c*(1-u)+d*u)*v


def tint(rgb, gain):
    return tuple(clamp(channel * gain / 255) for channel in rgb)


def edge(x, y, width):
    return min(x % width, (-x) % width, y % width, (-y) % width)


# Each recipe returns color, height in texels, roughness, metalness and emission mask.
def asphalt(x, y):
    aggregate = grain(x, y)
    wet = clamp((field(x, y, 3, 2) + field(x, y, 8, 7)*0.2 - 0.44)*4)
    gain = (0.75 + 0.35*aggregate + 0.46*(aggregate > 0.94))*(1-0.19*wet)
    return tint((45, 42, 57), gain), aggregate*(1-wet)*0.64, 0.77-0.65*wet, 0.04, 0


def concrete(x, y):
    joint = edge(x, y, 64)
    hole = (min((x-10)%32, (10-x)%32)**2 + min((y-12)%32, (12-y)%32)**2) < 3
    pore = grain(x, y)
    stain = field(x*4, y, 4, 6)
    gain = 0.78+0.16*stain+0.12*pore-0.36*(joint==0)-0.22*hole+0.08*(joint==1)
    return tint((248, 246, 250), gain), min(joint, 2)*0.55-hole*0.7+pore*0.28, 0.72+0.2*pore, 0, 0


def carpet(x, y):
    cross = (x//64 + y//64) % 2
    warp, weft = (y, x) if cross else (x, y)
    pile = sin(tau*(warp/4 + 0.12*sin(weft*tau/8)))
    damp = clamp((field(x,y,3,19)-0.38)*2.1)
    seam = edge(x,y,64)==0
    gain = 1 + grain(x,y)*0.08 + pile*0.045-damp*0.18-seam*0.16-cross*0.035
    return tint((174,151,90),gain), pile*0.16-seam*0.35, 0.97-damp*0.24, 0, 0


def wallpaper(x, y):
    X,Y = x%16, y%16
    motif = abs(abs(X-8)+abs(Y-8)-6)<=1 or X==8
    baseboard = y>=116
    trim = y in (114, 115)
    gain = 1 - 0.12*motif - 0.12*(y/128)**3 + (grain(x,y)-0.5)*0.04
    col = (90,69,38) if baseboard else (71,55,31) if trim else (217,198,119)
    return tint(col,gain), 0.18*motif+0.7*baseboard-0.5*trim, 0.53 if baseboard else 0.84-0.12*motif, 0, 0


def tile(x, y):
    d = edge(x,y,16)
    glaze = grain(x//16,y//16,17)
    cap = min(d,2)/2
    col = (125,154,158) if d==0 else (202,223,225)
    return tint(col,0.91+0.06*glaze+0.04*cap), cap*0.92+0.08*field(x,y,12,8), 0.72 if d==0 else 0.18+glaze*0.11, 0, 0


def water(x, y, deep=False):
    u,v=x*tau/SIZE,y*tau/SIZE
    swell=sin(2*u+v+0.85*sin(2*v))
    chop=sin(5*v-u+1.2*cos(2*u))+0.36*sin(9*v+3*u)
    foam=clamp(1-abs(swell+0.59*chop))**6
    if deep:
        col=(28+107*foam,21+48*foam,38+11*foam)
    else:
        col=(55+104*foam,164+56*foam,174+45*foam)
    return tint(col,0.97+0.05*swell), 2.5*swell+1.3*chop, 0.13+0.15*foam, 0.12 if deep else 0.02, foam*(0.48 if deep else 0.19)


def hull(x, y):
    X,Y=x%32,y%32
    d=edge(x,y,32)
    fastener=X in (4,28) and Y in (4,28)
    stripe=58<=y<=64 and 3<X<29
    label=Y in (9,11) and 5<X<10
    col=(80,91,109) if d==0 or fastener else (223,99,39) if stripe else (110,131,143) if label else (214,219,223)
    gain=0.92+0.06*grain(x//32,y//32)+0.015*sin(tau*y/4)
    return tint(col,gain), min(d,2)*0.65-fastener*0.82, 0.54 if d==0 else 0.25+0.16*grain(x//32,y//32), 0.75 if fastener else 0.13, 0


def foil(x,y):
    u,v=x*tau/SIZE,y*tau/SIZE
    fold=abs(sin(3*u+2*v+1.8*sin(2*v)))+0.57*abs(sin(5*v-u+cos(3*u)))
    binding=edge(x,y,32)<1
    gain=0.76+0.15*fold-binding*0.18
    return tint((249,189,78),gain), fold*3.8-binding*0.8, 0.22+0.16*fold, 0.89, 0


def deck(x,y):
    X,Y=x%32,y%32
    rib=(X+Y if x//32%2 else X-Y)%12 < 3 and 4<X<28 and 4<Y<28
    led=x in (62,63,64) and 5<y%16<11
    paint=2<=y%64<=4 and X<19
    d=edge(x,y,32)
    col=(78,189,211) if led else (201,208,214) if paint else (53,64,78)
    return tint(col,0.90+0.22*rib-0.35*(d==0)), min(d,1)*0.65+rib*0.60, 0.58 if paint else 0.44-0.15*rib, 0.10 if paint or led else 0.71, 0.85*led


def basalt(x,y):
    d=edge(x,y,32)
    inset=3<=d<4
    n=field(x,y,8,41)
    grain_v=grain(x,y,7)
    vein=clamp(1-abs(sin(tau*(x+2*y)/SIZE+3*n))*7)
    gilded=inset and ((x+y)%32 < 14)
    gain=0.81+0.39*n+0.17*grain_v-0.35*(d==0)+0.13*vein
    return tint((142,91,44) if gilded else (54,44,61),gain), min(d,2)*0.68-0.50*inset+0.3*grain_v+0.35*n, 0.24+0.30*n+0.09*grain_v, 0.63 if gilded else 0.08, 0.17*gilded


RECIPES = dict(asphalt=asphalt, concrete=concrete, carpet=carpet, wallpaper=wallpaper,
               tile=tile, pool=water, hull=hull, foil=foil, deck=deck, basalt=basalt,
               sea=lambda x,y: water(x,y,True))


def bake_surfaces(directory):
    directory = Path(directory)
    directory.mkdir(parents=True, exist_ok=True)
    for name, recipe in RECIPES.items():
        samples = [recipe(x,y) for y in range(SIZE) for x in range(SIZE)]
        color, detail = bytearray(), bytearray()
        for y in range(SIZE):
            for x in range(SIZE):
                rgb, _, rough, metal, emission = samples[y*SIZE+x]
                dx = (samples[y*SIZE+(x+1)%SIZE][1]-samples[y*SIZE+(x-1)%SIZE][1])*0.5
                dy = (samples[((y+1)%SIZE)*SIZE+x][1]-samples[((y-1)%SIZE)*SIZE+x][1])*0.5
                length = sqrt(dx*dx+dy*dy+1)
                color.extend(round(clamp(v)*255) for v in (*rgb, 1-emission))
                detail.extend(round(clamp(v)*255) for v in (0.5-0.5*dx/length, 0.5+0.5*dy/length, rough, metal))
        for suffix, pixels in (("color",color), ("surface",detail)):
            (directory / f"{name}_{suffix}.png").write_bytes(encode_png_rgba(SIZE,SIZE,pixels))

