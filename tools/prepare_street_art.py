"""Rebuild runtime crops from the checked-in SpriteCook source sheets."""
from pathlib import Path
from PIL import Image
import hashlib, json
ROOT=Path(__file__).resolve().parents[1]
ART=ROOT/'assets/environment'
SOURCES=ART/'source'
NAMES={
 'street_props':['street_table','chair','bin','plant','bench','bollard','drain','crates','lamp'],
 'fittings':['awning_red','awning_teal','awning_ochre','blind','shutters','aircon','hanging_sign','banana','hose'],
 'cafe_props':['cafe_table','wood_table','menu','chair_stack','kopi_tray','food_cabinet','bicycle','gas','cat'],
}
# Keep source originals; crops use measured 3x3 boundaries, trimmed alpha, half scale.
for sheet,names in NAMES.items():
 im=Image.open(SOURCES/(sheet+'.png')).convert('RGBA')
 for i,name in enumerate(names):
  col,row=i%3,i//3
  box=(round(col*im.width/3),round(row*im.height/3),round((col+1)*im.width/3),round((row+1)*im.height/3))
  crop=im.crop(box); bounds=crop.getchannel('A').getbbox()
  if not bounds: raise ValueError(name+' has no pixels')
  crop=crop.crop(bounds)
  crop=crop.resize((max(1,round(crop.width/2)),max(1,round(crop.height/2))),Image.Resampling.NEAREST)
  crop.save(ART/(name+'.png'))
for name in ['kopitiam','grocery','laundry']:
 im=Image.open(SOURCES/(name+'.png')).convert('RGBA'); im.save(ART/(name+'.png'))
for name in ['road','pavement']:
 im=Image.open(SOURCES/(name+'.png')).convert('RGBA')
 crop=im.crop((32,32,64,64))
 # A mirrored 2x2 interior makes both pairs of outer edges wrap exactly.
 tile=Image.new('RGBA',(64,64));tile.paste(crop,(0,0));tile.paste(crop.transpose(Image.Transpose.FLIP_LEFT_RIGHT),(32,0))
 tile.paste(tile.crop((0,0,64,32)).transpose(Image.Transpose.FLIP_TOP_BOTTOM),(0,32))
 tile.save(ART/(name+'.png'))
print('Prepared 32 runtime textures from eight source images.')
