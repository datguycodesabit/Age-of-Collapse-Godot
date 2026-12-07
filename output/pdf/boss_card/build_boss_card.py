"""Print-only boss reference; game rules and assets are not modified."""
from pathlib import Path
import re, json, sys
from reportlab.pdfgen import canvas
from reportlab.lib.units import mm
from reportlab.lib.pagesizes import A4, letter
from reportlab.lib.colors import HexColor
from pypdf import PdfReader

OUT=Path(__file__).resolve().parent
ROOT=OUT.parents[2]
settings=(ROOT/'game/simulation/dice_expedition_settings.gd').read_text()
def setting(name):
    return int(re.search(r'"'+name+r'": \["[^"]+", (\d+),',settings)[1])
hp,hoard,arrival,center=[setting(n) for n in ['boss_hp','boss_hoard','boss_arrival','boss_attack']]
combat=(ROOT/'game/simulation/dice_enemy_combat.gd').read_text()
faces=[max(0,int(n)+center-4) for n in re.search(r'const BOSS_DAMAGE := \[(.*?)\]',combat)[1].split(',')]
W,H=63*mm,88*mm
# Reuse the regular-card renderer so type, spacing and dice stay consistent.
sys.path.insert(0, str(OUT.parent/'monster_cards'))
import build_sheets as monster_cards

def boss(c,x,y):
    monster_cards.card(c,x,y,0,0,details={
        'name':'FINAL BOSS',
        'subtitle':f'FINAL ENCOUNTER  /  ROUND {arrival}',
        'hp':hp,'faces':faces,'bounty':hoard,'accent':'#894d3b',
        'portrait':OUT/'boss_art_blocky.png',
        # Layout crop only: preserve the blocky figure in the standard art window.
        'portrait_crop':(30,300,1115,1165),
        'footer':'AGE OF COLLAPSE  /  BOSS','number':'BOSS',
    })

checks={}
for label,size in [('card',(W,H)),('letter',letter),('a4',A4)]:
    path=OUT/f'boss_{label}.pdf'
    c=canvas.Canvas(str(path),pagesize=size)
    c.setTitle('Age of Collapse - Final Boss - 63 x 88 mm')
    pw,ph=size;x=(pw-W)/2;y=(ph-H)/2
    boss(c,x,y)
    if label!='card':
        c.setStrokeColor(HexColor('#777777'));c.setLineWidth(.3)
        for xx in [x,x+W]:
            c.line(xx,y-1*mm,xx,y-4*mm);c.line(xx,y+H+1*mm,xx,y+H+4*mm)
        for yy in [y,y+H]:
            c.line(x-1*mm,yy,x-4*mm,yy);c.line(x+W+1*mm,yy,x+W+4*mm,yy)
        c.setFillColor(HexColor('#555555'));c.setFont('Helvetica',8)
        c.drawCentredString(pw/2,y-10*mm,'Print at 100% / Actual Size - 63 x 88 mm')
        sy=y-18*mm;sx=(pw-50*mm)/2
        c.line(sx,sy,sx+50*mm,sy)
        for xx in [sx,sx+50*mm]:c.line(xx,sy-mm,xx,sy+mm)
        c.setFont('Helvetica',6);c.drawCentredString(pw/2,sy-4*mm,'50 mm scale check')
    c.showPage();c.save()
    pdf=PdfReader(path)
    assert len(pdf.pages)==1
    t=pdf.pages[0].extract_text()
    assert 'FINAL BOSS' in t and str(hp) in t and str(hoard) in t
    assert f'Bounty: {hoard} Gold' in t
    assert all(abs(float(pdf.pages[0].mediabox[i+2])-size[i])<.01 for i in range(2))
    checks[label]={'pages':1,'card_mm':[63,88],'hp':hp,'hoard':hoard,'arrival':arrival,'attack_faces':faces}
(OUT/'verification.json').write_text(json.dumps(checks,indent=2)+'\n')
print(json.dumps(checks))
