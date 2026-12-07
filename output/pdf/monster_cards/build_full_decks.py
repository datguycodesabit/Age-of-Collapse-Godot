"""Print the default zone monster quantities in the same profile cycle as deal()."""
from collections import Counter
import json, re, math, sys
import build_sheets as base
sys.path.insert(0, str(base.OUT.parent/'boss_card'))
import build_boss_card as final_boss

settings = (base.ROOT/'game/simulation/dice_expedition_settings.gd').read_text()
counts = [int(re.search(r'"monsters_'+str(z)+r'": \["[^"]+", (\d+),', settings)[1]) for z in range(1,4)]
monsters = [(z, i % len(base.names[z])) for z, count in enumerate(counts) for i in range(count)]
cards = monsters + [(-1, -1)]  # One boss fits the previously unused final-page space.
expected = Counter(base.names[z][p] for z,p in monsters)
checks = {}
for label,size in [('letter',base.letter),('a4',base.A4)]:
    path = base.OUT/f'monster_decks_full_{label}.pdf'
    c = base.canvas.Canvas(str(path),pagesize=size)
    c.setTitle('Age of Collapse - Full Zone Monster Decks - 63 x 88 mm')
    pw,ph=size; gap=base.mm; w,h=base.W,base.H
    left=(pw-3*w-2*gap)/2; bottom=(ph-3*h-2*gap)/2
    for start in range(0,len(cards),9):
        batch=cards[start:start+9]
        for slot,(z,p) in enumerate(batch):
            col,row=slot%3,slot//3
            x=left+col*(w+gap); y=bottom+(2-row)*(h+gap)
            if z < 0:
                final_boss.boss(c,x,y)
            else:
                base.card(c,x,y,z,p)
            c.setStrokeColor(base.HexColor('#777777')); c.setLineWidth(.2)
            for xx in [x,x+w]:
                c.line(xx,y-.4*gap,xx,y-1.5*gap)
                c.line(xx,y+h+.4*gap,xx,y+h+1.5*gap)
            for yy in [y,y+h]:
                c.line(x-.4*gap,yy,x-1.5*gap,yy)
                c.line(x+w+.4*gap,yy,x+w+1.5*gap,yy)
        c.setFillColor(base.HexColor('#555555')); c.setFont('Helvetica',5.5)
        page=start//9+1
        c.drawCentredString(pw/2,ph-3.7*gap,f'FULL MONSTER SET + BOSS - PAGE {page} OF {math.ceil(len(cards)/9)} - PRINT AT 100% / ACTUAL SIZE - 63 x 88 mm')
        c.setStrokeColor(base.HexColor('#555555'))
        c.line(left,3.2*gap,left+50*gap,3.2*gap)
        for xx in [left,left+50*gap]: c.line(xx,2.6*gap,xx,3.8*gap)
        c.drawString(left+52*gap,2.6*gap,'50 mm scale check')
        c.drawRightString(pw-left,2.6*gap,f'{len(batch)} cards on this sheet')
        c.showPage()
    c.save()
    pdf=base.PdfReader(path)
    assert len(pdf.pages)==math.ceil(len(cards)/9)
    found=Counter()
    per_page=[]
    boss_count=0
    for page in pdf.pages:
        text=page.extract_text()
        total=0
        for name in expected:
            n=text.count(name)
            found[name]+=n;total+=n
        bosses=text.count('FINAL BOSS')
        boss_count+=bosses
        per_page.append(total+bosses)
        assert all(abs(float(page.mediabox[i+2])-size[i])<.01 for i in range(2))
    assert found==expected,(found,expected)
    assert boss_count==1
    whole_text='\n'.join(page.extract_text() for page in pdf.pages)
    assert all(whole_text.count(f'Bounty: {base.rewards[z]} Gold') == count
               for z,count in enumerate(counts))
    assert whole_text.count(f'Bounty: {final_boss.hoard} Gold') == 1
    # Verify extracted printed values, not just labels or source arrays.
    for z,group in enumerate(base.names):
        for profile,name in enumerate(group):
            hp,faces=base.profiles[z][profile]
            printed='\n'.join([name,f'ZONE {z+1}  /  '+['BALANCED','STRIKER','TANK'][profile],
                               f'{hp} HP',f'Bounty: {base.rewards[z]} Gold',
                               'DIE FACE  >  ATTACK BELOW',*[str(v) for v in faces]])
            assert whole_text.count(printed)==expected[name], name
    boss_attacks='\n'.join(['DIE FACE  >  ATTACK BELOW',*[str(v) for v in final_boss.faces]])
    assert whole_text.count(boss_attacks)==1
    assert per_page==[len(cards[i:i+9]) for i in range(0,len(cards),9)]
    checks[label]={'pages':len(pdf.pages),'cards':len(cards),'cards_per_page':per_page,'regular_monsters':len(monsters),'boss_cards':boss_count,'zone_totals':counts,'copies_by_monster':dict(expected),'card_mm':[63,88]}
(base.OUT/'full_decks_verification.json').write_text(json.dumps(checks,indent=2)+'\n')
print(json.dumps(checks,indent=2))
