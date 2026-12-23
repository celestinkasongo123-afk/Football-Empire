"""Build original monogram crests from club names. Run at repository root."""
import hashlib
import json
import re
import unicodedata
from PIL import Image, ImageDraw, ImageFont

db = json.load(open('data/world.json'))
keys = [k for league in db['competitions'] for k in league['clubs']]
for league in 'be.1 sco.1 at.1 gr.1 tr.1 at.2 en.4 ar.1 jp.1 co.1 cn.1 mx.1 ma.1 dz.1 eg.1'.split():
    start = '2025-07' if league in 'be.1 sco.1 at.1 gr.1 tr.1 at.2 en.4'.split() else '2025'
    keys.extend(sorted({k for row in db['history'][league] if row[0] >= start for k in row[1:3]}))
assert len(set(keys)) == len(keys) == 442
atlas = Image.new('RGBA', (22*160, 21*160))
ink, ivory = '#0b1736', '#fff8e2'
for i, key in enumerate(keys):
    h = hashlib.sha256(key.encode()).digest()
    primary = ['#e42341','#1364df','#118163','#86244b','#2658af','#148ead','#743cb5','#eb5721'][h[0]%8]
    trim = ['#ffe17b','#b4f5fa',ivory][h[1]%3]
    badge = Image.new('RGBA',(320,320))
    d = ImageDraw.Draw(badge)
    for inset, colour in [(8,ivory),(15,ink),(25,trim),(32,primary)]:
        if h[2]%2:
            d.ellipse((inset,inset,320-inset,320-inset),fill=colour)
        else:
            d.polygon([(inset+12,inset+17),(160,inset),(308-inset,inset+17),
                       (290-inset,211-inset//2),(160,312-inset),(30+inset,211-inset//2)],fill=colour)
    for k in range(-2,3):
        x=160+34*k
        d.rounded_rectangle((x-9,58+abs(k)*8,x+9,200-abs(k)*7),5,fill=trim if h[k+3]%2 else ink)
    d.rounded_rectangle((25,111,295,205),12,fill=ink,outline=trim,width=4)
    d.polygon([(160,215),(181,234),(160,255),(139,234)],fill=trim)
    name=unicodedata.normalize('NFKD',db['clubs'][key]['name']).encode('ascii','ignore').decode()
    words=[w for w in re.findall('[A-Z]+',name.upper()) if w not in ('FC','SC','CF','AC','CD','FK','CLUB','DE','CA','AS','SV')]
    code=(''.join(w[0] for w in words) if len(words)>1 else (words or ['FE'])[0])[:4]
    d.text((160,156),code,font=ImageFont.truetype('art/Interface.ttf',71),anchor='mm',fill=ivory,stroke_width=1)
    atlas.paste(badge.resize((160,160), Image.Resampling.LANCZOS),(i%22*160,i//22*160))
atlas.save('art/club_marks.png')
json.dump(keys,open('data/club_marks.json','w'),indent=1)
