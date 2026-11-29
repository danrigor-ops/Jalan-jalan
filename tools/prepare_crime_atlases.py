"""Slice generated source sheets with shared scales and stable world pivots.

Requires Pillow. Run from any directory. Originals are never overwritten.
Characters keep their cell-centre body pivot rather than re-centring on a bat
or muzzle flash. Vehicles use the intact body as the damaged frame's pivot.
"""
from pathlib import Path
from statistics import median
from PIL import Image
import json, hashlib
ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'assets/generated_source'
OUT=ROOT/'assets/characters'
VEHICLES=ROOT/'assets/vehicles'
OUT.mkdir(exist_ok=True);VEHICLES.mkdir(exist_ok=True)
REPORT=[]

def clean(im):
    im=im.convert('RGBA')
    im.putalpha(im.getchannel('A').point(lambda a:255 if a>=140 else 0))
    return im

def cell(im,col,row,cols,rows):
    return clean(im.crop((round(col*im.width/cols),round(row*im.height/rows),round((col+1)*im.width/cols),round((row+1)*im.height/rows))))

def fit_piece(piece,scale,pivot,dest=(16,29),size=32):
    result=Image.new('RGBA',(size,size))
    bounds=piece.getbbox()
    if bounds is None:raise ValueError('Empty source cell')
    cropped=piece.crop(bounds)
    dims=(max(1,round(cropped.width*scale)),max(1,round(cropped.height*scale)))
    cropped=cropped.resize(dims,Image.Resampling.NEAREST)
    offset=(round(dest[0]+(bounds[0]-pivot[0])*scale),round(dest[1]+(bounds[1]-pivot[1])*scale))
    if offset[0]<0 or offset[1]<0 or offset[0]+dims[0]>size or offset[1]+dims[1]>size:
        raise ValueError(f'Frame clipped: {offset}, {dims}, canvas {size}')
    result.alpha_composite(cropped,offset)
    return result

def car_pivot(frame):
    # Dense alpha rows/columns locate the car body, ignoring detached smoke.
    alpha=frame.getchannel('A')
    cols=[sum(1 for y in range(frame.height) if alpha.getpixel((x,y))) for x in range(frame.width)]
    rows=[sum(1 for x in range(frame.width) if alpha.getpixel((x,y))) for y in range(frame.height)]
    xs=[x for x,n in enumerate(cols) if n>=max(cols)*.65]
    ys=[y for y,n in enumerate(rows) if n>=max(rows)*.50]
    return ((xs[0]+xs[-1]+1)/2,(ys[0]+ys[-1]+1)/2)

def character(source,name,fallen=False):
    im=Image.open(SRC/'crime_pack'/source)
    cells=[[cell(im,c,r,8,4) for c in range(8)] for r in range(4)]
    heights=[cells[r][0].getbbox()[3]-cells[r][0].getbbox()[1] for r in range(4)]
    scale=24/median(heights)
    # All standing poses share one scale. A wider fallen pose can be at most 30px.
    max_width=max(f.getbbox()[2]-f.getbbox()[0] for row in cells for f in row)
    scale=min(scale,30/max_width)
    atlas=Image.new('RGBA',(256,128))
    for row in range(4):
        for col in range(8):
            frame=cells[row][col]
            if fallen and col==7:
                box=frame.getbbox();pivot=((box[0]+box[2])/2,box[3])
            else:
                # Feet are measured in the body centre, excluding extended weapons.
                core=frame.crop((round(frame.width*.30),round(frame.height*.55),round(frame.width*.70),frame.height))
                box=core.getbbox()
                foot=round(frame.height*.55)+box[3] if box else frame.getbbox()[3]
                pivot=(frame.width/2,foot)
            normalized=fit_piece(frame,scale,pivot)
            atlas.alpha_composite(normalized,(col*32,row*32))
    atlas=atlas.quantize(colors=64,method=Image.Quantize.FASTOCTREE,dither=Image.Dither.NONE).convert('RGBA')
    atlas.save(OUT/name)
    REPORT.append({'file':'assets/characters/'+name,'cell':[32,32],'columns':8,'rows':4,'pivot':[16,29],'source_scale':scale})

character('ah_hock_weapons_source.png','ah_hock_weapons.png')
character('police_officer_source.png','police_officer.png',True)
# Vehicle order in the runtime atlas matches the stable gameplay model IDs.
# 0 Saga, 1 old hatchback=>Satria, 2 van; 3+ are additions.
im=Image.open(SRC/'era_vehicles/malaysia_1997_vehicles_source.png')
intact=[cell(im,i%4,i//4,4,4) for i in range(8)]
damaged=[cell(im,i%4,i//4+2,4,4) for i in range(8)]
saga=intact[0].getbbox();scale=34/(saga[3]-saga[1])
atlas=Image.new('RGBA',(512,128))
for model,source_index in enumerate([0,3,6,1,2,4,5,7]):
    normal=intact[source_index];hurt=damaged[source_index]
    nbox=normal.getbbox();hbox=hurt.getbbox()
    # Align the intact/damaged car bodies by their bounding-box bottom/centre.
    # Smoke is excluded from the pivot calculation using the central 70%.
    for row,frame in enumerate([normal,hurt]):
        core=frame.crop((round(frame.width*.25),0,round(frame.width*.75),frame.height))
        box=core.getbbox()
        pivot=car_pivot(frame)
        normalized=fit_piece(frame,scale,pivot,(32,32),64)
        atlas.alpha_composite(normalized,(model*64,row*64))
atlas=atlas.quantize(colors=96,method=Image.Quantize.FASTOCTREE,dither=Image.Dither.NONE).convert('RGBA')
atlas.save(VEHICLES/'era_cars.png')
REPORT.append({'file':'assets/vehicles/era_cars.png','cell':[64,64],'columns':8,'rows':2,'pivot':[32,32],'heading':'down','source_scale':scale})
# Police body uses the same 34px length as Saga; damage smoke never sets scale.
im=Image.open(SRC/'crime_pack/police_car_source.png')
frames=[cell(im,0,r,1,2) for r in range(2)]
box=frames[0].getbbox();scale=34/(box[3]-box[1])
atlas=Image.new('RGBA',(128,64))
for col,frame in enumerate(frames):
    core=frame.crop((round(frame.width*.30),0,round(frame.width*.65),frame.height))
    bounds=core.getbbox();pivot=car_pivot(frame)
    atlas.alpha_composite(fit_piece(frame,scale,pivot,(32,32),64),(col*64,0))
atlas=atlas.quantize(colors=64,method=Image.Quantize.FASTOCTREE,dither=Image.Dither.NONE).convert('RGBA')
atlas.save(VEHICLES/'police_car.png')
REPORT.append({'file':'assets/vehicles/police_car.png','cell':[64,64],'columns':2,'rows':1,'pivot':[32,32],'heading':'down','source_scale':scale})
for entry in REPORT:entry['sha12']=hashlib.sha256((ROOT/entry['file']).read_bytes()).hexdigest()[:12]
(ROOT/'assets/generated_source/runtime_atlases.json').write_text(json.dumps(REPORT,indent=2)+'\n')
print(json.dumps(REPORT,indent=2))
# Native-size contact sheet and a nearest-neighbour zoom for visual inspection.
plate=Image.new('RGBA',(512,370),'#514953')
plate.alpha_composite(Image.open(VEHICLES/'era_cars.png'),(0,0))
plate.alpha_composite(Image.open(OUT/'ah_hock_weapons.png'),(0,140))
plate.alpha_composite(Image.open(OUT/'police_officer.png'),(256,140))
plate.alpha_composite(Image.open(VEHICLES/'police_car.png'),(384,300))
plate.resize((1536,1110),Image.Resampling.NEAREST).save('/tmp/crime_sprite_preview.png')
