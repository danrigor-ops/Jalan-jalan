"""Normalize approved NPC sources to 32px cells; requires Pillow."""
from pathlib import Path
from statistics import median
from PIL import Image
import json,hashlib
ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'assets/generated_source/npcs';OUT=ROOT/'assets/characters';records=[]
for source,target,rows in [('story_npcs_source.png','story_npcs.png',4),('pedestrians_source.png','pedestrians.png',6)]:
 im=Image.open(SRC/source).convert('RGBA');frames=[]
 alpha=im.getchannel('A');bands=[];start=None;last=None
 for y in range(im.height):
  active=sum(alpha.getpixel((x,y))>=140 for x in range(im.width))>=4
  if active:
   if start is None:start=y
   last=y
  elif start is not None and y-last>8:
   bands.append((max(0,start-1),min(im.height,last+2)));start=None
 if start is not None:bands.append((max(0,start-1),min(im.height,last+2)))
 if len(bands)!=rows:raise ValueError((source,'Unexpected row bands',bands))
 for row in range(rows):
  for col in range(8):
   frame=im.crop((round(col*im.width/8),bands[row][0],round((col+1)*im.width/8),bands[row][1]))
   frame.putalpha(frame.getchannel('A').point(lambda a:255 if a>=140 else 0))
   box=frame.getbbox()
   if not box:raise ValueError((source,col,row,'empty cell'))
   frames.append(frame.crop(box))
 scale=min(24/median(f.height for f in frames[:8]),28/max(f.height for f in frames),30/max(f.width for f in frames))
 atlas=Image.new('RGBA',(256,rows*32))
 for i,frame in enumerate(frames):
  size=(max(1,round(frame.width*scale)),max(1,round(frame.height*scale)))
  frame=frame.resize(size,Image.Resampling.NEAREST)
  atlas.alpha_composite(frame,(i%8*32+(32-frame.width)//2,i//8*32+29-frame.height))
 atlas=atlas.quantize(colors=96,method=Image.Quantize.FASTOCTREE,dither=Image.Dither.NONE).convert('RGBA')
 path=OUT/target;atlas.save(path)
 records.append({'file':'assets/characters/'+target,'columns':8,'rows':rows,'cell':[32,32],'foot':[16,29],'scale':scale,'source_row_bands':bands,'sha12':hashlib.sha256(path.read_bytes()).hexdigest()[:12]})
(SRC/'runtime_atlases.json').write_text(json.dumps(records,indent=2)+'\n')
plate=Image.new('RGBA',(256,340),'#514953')
plate.alpha_composite(Image.open(OUT/'story_npcs.png'),(0,0));plate.alpha_composite(Image.open(OUT/'pedestrians.png'),(0,144))
plate.resize((1024,1360),Image.Resampling.NEAREST).save('/tmp/npc_runtime_preview.png')
print(json.dumps(records))
