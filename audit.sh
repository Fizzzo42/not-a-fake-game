#!/bin/bash
# usage: ./audit.sh <prefix>  -> screenshots-share/audit/au_<prefix>_<res>_*.png + contact sheet
cd /workspace/not-a-fake-game/project
mkdir -p ../screenshots-share/audit
for r in 390x844 430x932 820x1180 844x390 1280x800 1920x1080; do
  DISPLAY=:9 timeout 200 godot --path . --rendering-driver opengl3 --resolution $r res://tests/shot.tscn -- /workspace/not-a-fake-game/screenshots-share/audit audit 3 "$1_$r" 2>&1 | grep -E "SCRIPT ERROR|at: .*gd" | head -5 &
done
wait
python3 - "$1" <<'P'
import sys,glob,os
from PIL import Image
pre=sys.argv[1]; d='/workspace/not-a-fake-game/screenshots-share/audit'
for r in ['390x844','430x932','820x1180','844x390','1280x800','1920x1080']:
    fs=sorted(glob.glob(f'{d}/au_{pre}_{r}_*.png'))
    if not fs: continue
    w,h=map(int,r.split('x')); tw=300 if h>w else 480; th=int(tw*h/w)
    cols=5; rows=(len(fs)+cols-1)//cols
    sheet=Image.new('RGB',(cols*tw,rows*(th+18)),'white')
    from PIL import ImageDraw
    dr=ImageDraw.Draw(sheet)
    for i,f in enumerate(fs):
        im=Image.open(f).convert('RGB').resize((tw,th)); x=(i%cols)*tw; y=(i//cols)*(th+18)
        sheet.paste(im,(x,y+18)); dr.text((x+4,y+3),os.path.basename(f)[len(f'au_{pre}_{r}_'):-4],fill='black')
    sheet.save(f'/workspace/not-a-fake-game/screenshots-share/contact_{pre}_{r}.png')
print('sheets done')
P
