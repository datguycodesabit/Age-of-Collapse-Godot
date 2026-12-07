"""Build 63 x 88 mm printable cards from the project's original rendered models."""
from pathlib import Path
import ast, re, json
from PIL import Image
from reportlab.pdfgen import canvas
from reportlab.lib.units import mm
from reportlab.lib.pagesizes import A4, letter
from reportlab.lib.colors import HexColor
from reportlab.lib.utils import ImageReader
from pypdf import PdfReader

ROOT = Path(__file__).resolve().parents[3]
OUT = Path(__file__).resolve().parent
def const(path, name):
    text = (ROOT/path).read_text()
    return ast.literal_eval(re.search(r'const '+name+r' := (\[.*?\n\])',text,re.S)[1])
names = const('game/presentation/dice_expedition_monsters.gd', 'NAMES')
profiles = const('game/simulation/dice_enemy_combat.gd', 'PROFILES')
rewards = ast.literal_eval(re.search(r'const BOUNTY := (\[[^\n]+\])',
    (ROOT/'game/simulation/dice_expedition_rules.gd').read_text())[1])
colors = ['#467553', '#367681', '#755881']
W,H = 63*mm,88*mm
def card(c, x, y, z, p, *, details=None):
    name = names[z][p]
    hp, faces = profiles[z][p]
    accent=colors[z]
    subtitle=f"ZONE {z+1}  /  {['BALANCED','STRIKER','TANK'][p]}"
    bounty=rewards[z]
    portrait=OUT/'sprites'/f"{name.lower().replace(' ','_')}.png"
    footer='AGE OF COLLAPSE  /  MONSTER'
    card_number=f'{z*3+p+1:02d} / 09'
    if details:
        name,subtitle,hp,faces,bounty,accent,portrait,footer,card_number = [
            details[key] for key in ['name','subtitle','hp','faces','bounty','accent','portrait','footer','number']]
    c.saveState()
    c.translate(x,y)
    c.setFillColor(HexColor('#f6f0e4')); c.rect(0,0,W,H,fill=1,stroke=0)
    c.setStrokeColor(HexColor('#342d36')); c.setLineWidth(.65)
    c.roundRect(1.5*mm,1.5*mm,W-3*mm,H-3*mm,2.5*mm,fill=0)
    c.setFillColor(HexColor(accent)); c.roundRect(3*mm,74*mm,W-6*mm,10.5*mm,1.6*mm,fill=1,stroke=0)
    c.setFillColor(HexColor('#ffffff')); c.setFont('Helvetica-Bold',10.8)
    c.drawString(5*mm,80.1*mm,name)
    c.setFont('Helvetica',7.2)
    c.drawString(5*mm,76.3*mm,subtitle)
    # Light portrait field keeps dark voxel silhouettes readable.
    c.setFillColor(HexColor('#e6e0d3')); c.roundRect(3*mm,34*mm,57*mm,38.5*mm,1.6*mm,fill=1,stroke=0)
    im=Image.open(portrait).convert('RGBA')
    bbox=im.getchannel('A').getbbox()
    if details and 'portrait_crop' in details:
        bbox=details['portrait_crop']
    if not bbox: raise ValueError(f'Empty portrait: {name}')
    assert bbox[0]>0 and bbox[1]>0 and bbox[2]<im.width and bbox[3]<im.height, (name,bbox)
    im=im.crop(bbox)
    iw,ih=im.size
    scale=min(51*mm/iw,34*mm/ih)
    c.drawImage(ImageReader(im),W/2-iw*scale/2,36*mm+(34*mm-ih*scale)/2,iw*scale,ih*scale,mask='auto')
    c.setFillColor(HexColor('#342d36')); c.setFont('Helvetica-Bold',10)
    c.drawString(5*mm,28.5*mm,f'{hp} HP')
    c.setFont('Helvetica-Bold',7.4)
    c.drawRightString(58*mm,28.5*mm,f'Bounty: {bounty} Gold')
    c.setFont('Helvetica',5.7)
    c.drawCentredString(W/2,26*mm,'DIE FACE  >  ATTACK BELOW')
    for i, attack in enumerate(faces):
        xx=(5+i*9)*mm
        c.setFillColor(HexColor(accent)); c.roundRect(xx,17.8*mm,8*mm,7*mm,1*mm,fill=1,stroke=0)
        # Vector pips, not font glyphs.
        dots={1:[(0,0)],2:[(-1,-1),(1,1)],3:[(-1,-1),(0,0),(1,1)],
              4:[(-1,-1),(-1,1),(1,-1),(1,1)],5:[(-1,-1),(-1,1),(0,0),(1,-1),(1,1)],
              6:[(-1,-1),(-1,0),(-1,1),(1,-1),(1,0),(1,1)]}[i+1]
        c.setFillColor(HexColor('#ffffff'))
        for dx,dy in dots: c.circle(xx+4*mm+dx*1.65*mm,21.3*mm+dy*1.65*mm,.43*mm,fill=1,stroke=0)
        c.setFillColor(HexColor('#342d36')); c.setFont('Helvetica-Bold',11)
        c.drawCentredString(xx+4*mm,12.1*mm,str(attack))
    c.setStrokeColor(HexColor('#b7aa94')); c.setLineWidth(.4)
    c.line(5*mm,9*mm,58*mm,9*mm)
    c.setFont('Helvetica',5.4); c.setFillColor(HexColor('#655b60'))
    c.drawString(5*mm,5.7*mm,footer)
    c.drawRightString(58*mm,5.7*mm,card_number)
    c.restoreState()

checks={}
for label,size in [('letter',letter),('a4',A4)]:
    file=OUT/f'monster_cards_{label}.pdf'
    c=canvas.Canvas(str(file),pagesize=size)
    c.setTitle('Age of Collapse - Monster Cards - 63 x 88 mm')
    pw,ph=size; gap=1*mm
    left=(pw-3*W-2*gap)/2; bottom=(ph-3*H-2*gap)/2
    for z in range(3):
        for p in range(3):
            x=left+p*(W+gap); y=bottom+(2-z)*(H+gap)
            card(c,x,y,z,p)
    # Shared, short cut marks sit entirely in the white gutters/margins.
    c.setStrokeColor(HexColor('#777777')); c.setLineWidth(.2)
    for col in range(3):
        for row in range(3):
            x=left+col*(W+gap); y=bottom+row*(H+gap)
            for xx in [x,x+W]:
                c.line(xx,y-.4*mm,xx,y-1.5*mm)
                c.line(xx,y+H+.4*mm,xx,y+H+1.5*mm)
            for yy in [y,y+H]:
                c.line(x-.4*mm,yy,x-1.5*mm,yy)
                c.line(x+W+.4*mm,yy,x+W+1.5*mm,yy)
    c.setFillColor(HexColor('#555555')); c.setFont('Helvetica',5.5)
    c.drawCentredString(pw/2,ph-3.7*mm,'PRINT AT 100% / ACTUAL SIZE - 63 x 88 mm - CUT ON MARKS')
    c.setStrokeColor(HexColor('#555555'))
    c.line(left,3.2*mm,left+50*mm,3.2*mm)
    c.line(left,2.6*mm,left,3.8*mm);c.line(left+50*mm,2.6*mm,left+50*mm,3.8*mm)
    c.drawString(left+52*mm,2.6*mm,'50 mm scale check')
    c.showPage(); c.save()
    pdf=PdfReader(file)
    assert len(pdf.pages)==1
    text=pdf.pages[0].extract_text()
    assert all(n in text for group in names for n in group)
    assert all(text.count(f'Bounty: {reward} Gold') == 3 for reward in rewards)
    assert all(abs(float(pdf.pages[0].mediabox[i+2])-size[i])<.01 for i in range(2))
    checks[label]={'pages':1,'cards':9,'card_mm':[63,88],'page_points':list(size)}
(OUT/'verification.json').write_text(json.dumps(checks,indent=2)+'\n')
print(json.dumps(checks))
