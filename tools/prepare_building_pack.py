"""Normalize approved building sources to the existing world footprints."""
from pathlib import Path
from PIL import Image,ImageDraw
import json,hashlib
ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT/'assets/generated_source/building_pack_01'
OUT=ROOT/'assets/environment'
items=[('kaset_97_source.png','kaset_97.png',(105,69)),('bengkel_chan_source.png','bengkel_chan.png',(112,82)),('gerai_salmah_source.png','gerai_salmah.png',(115,76)),('chop_shop_source.png','chop_shop.png',(112,76))]
records=[];preview=Image.new('RGBA',(260,190),'#514953');draw=ImageDraw.Draw(preview)
for i,(source,name,size) in enumerate(items):
 im=Image.open(SOURCE/source).convert('RGBA')
 im.putalpha(im.getchannel('A').point(lambda a:255 if a>=140 else 0))
 bounds=im.getbbox()
 if not bounds:raise ValueError(source+' is empty')
 im=im.crop(bounds).resize(size,Image.Resampling.NEAREST)
 im=im.quantize(colors=64,method=Image.Quantize.FASTOCTREE,dither=Image.Dither.NONE).convert('RGBA')
 path=OUT/name;im.save(path)
 records.append({'file':'assets/environment/'+name,'size':list(size),'source':source,'source_crop':list(bounds),'facing':'south','entrance_x':size[0]/2,'sha12':hashlib.sha256(path.read_bytes()).hexdigest()[:12]})
 x=5+(i%2)*130;y=15+(i//2)*95
 preview.alpha_composite(im,(x,y));draw.text((x,y-12),name.split('.')[0],fill='white')
(SOURCE/'runtime_buildings.json').write_text(json.dumps(records,indent=2)+'\n')
preview.resize((1040,760),Image.Resampling.NEAREST).save('/tmp/building_pack_preview.png')
print(json.dumps(records))
