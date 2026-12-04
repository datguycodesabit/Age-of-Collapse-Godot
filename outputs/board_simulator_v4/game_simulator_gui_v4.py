#!/usr/bin/env python3
"""Game balance simulator GUI. Python 3.9+, standard library only.
Run on macOS: python3 game_simulator_gui_v4.py
Standalone balance model; not the complete Godot expedition ruleset.
"""
import csv
import math
import random
import statistics
import tkinter as tk
from tkinter import ttk, filedialog, messagebox
from dataclasses import dataclass

@dataclass
class Settings:
    turns: int = 15
    players: int = 4
    runs: int = 1000
    seed: int = 20261117
    gain: int = 6
    cap: int = 10
    lose_depth: int = 1
    lose_loot: int = 2
    hp1: int = 5
    hp2: int = 8
    hp3: int = 12
    atk1: int = 2
    atk2: int = 3
    atk3: int = 5
    avg_roll: float = 4.5
    delve: int = 1
    retreat: int = 1
    retreat_start: int = 12
    zone2_start: int = 4
    zone3_start: int = 8
    steps_per_turn: int = 1
    loot_per_depth: int = 2
    enhance: int = 2
    p_treasure: float = 25.0
    p_monster: float = 25.0
    p_enhance: float = 25.0

FIELDS = [
    ('Game','turns','Turn limit'),('Game','players','Players per game'),('Game','runs','Monte Carlo games'),('Game','seed','Random seed'),
    ('Board','steps_per_turn','Maximum tile steps per turn'),
    ('Energy','gain','Energy gained each turn'),('Energy','cap','Maximum energy'),('Energy','delve','Energy per outward tile'),('Energy','retreat','Energy per retreat tile'),
    ('Knockdown','lose_depth','Zones lost'),('Knockdown','lose_loot','Loot lost'),
    ('Monsters','hp1','Zone 1 monster HP'),('Monsters','atk1','Zone 1 monster attack'),
    ('Monsters','hp2','Zone 2 monster HP'),('Monsters','atk2','Zone 2 monster attack'),
    ('Monsters','hp3','Zone 3 monster HP'),('Monsters','atk3','Zone 3 monster attack'),
    ('Monsters','avg_roll','Average player attack roll'),
    ('Strategy','retreat_start','Retreat on/after turn'),('Strategy','zone2_start','Allow zone 2 from turn'),('Strategy','zone3_start','Allow zone 3 from turn'),
    ('Rewards','loot_per_depth','Treasure reward × zone'),('Rewards','enhance','Enhancement energy bonus'),
    ('Cards','p_treasure','Treasure chance (%)'),('Cards','p_monster','Monster chance (%)'),('Cards','p_enhance','Enhancement chance (%)'),
]

HEADERS = [
    ('step','Step in turn'),('position_in','Position in (column,row)'),('position_out','Position out (column,row)'),
    ('distance_home','Tile steps to surface'),('visited','Distinct cave tiles visited'),
    ('turn','Turn'),('action','Action'),('zone','Zone'),('start_depth','Depth in'),('start_energy','Energy in'),
    ('gain','Energy gain'),('available','Available'),('card','Card'),('roll','Random draw'),
    ('monster_hp','Monster HP'),('monster_attack','Monster ATK'),('rounds','Combat rounds'),('combat_cost','Combat cost'),
    ('action_cost','Action cost'),('bonus','Energy bonus'),('raw_energy','Energy raw'),('end_energy','Energy out'),
    ('loot_in','Loot in'),('loot_change','Loot earned'),('loot_penalty','Loot penalty'),('loot_out','Loot out'),
    ('depth_penalty','Depth penalty'),('end_depth','Depth out'),('knockdown','Knockdown'),('escaped','Escaped'),('bank','Banked score')
]

def combat(zone, s):
    hp = (s.hp1, s.hp2, s.hp3)[zone-1]
    atk = (s.atk1, s.atk2, s.atk3)[zone-1]
    rounds = math.ceil(hp/s.avg_roll)
    # One energy per attack, monster attacks only between surviving attack rounds.
    return hp, atk, rounds, rounds*s.delve + max(0,rounds-1)*atk

BOARD_WIDTH = 6
BOARD_HEIGHT = 10
ZONE_ROWS = 3


def zone_at(position):
    return 0 if position[1] == 0 else (position[1]-1)//ZONE_ROWS+1


def next_tile(position, retreating, allowed_zone, visited, rng):
    """Four-neighbor movement on an open 6x10 board; row zero is Surface."""
    x, y = position
    if retreating:
        return (x, y-1) if y else position
    limit = allowed_zone*ZONE_ROWS
    candidates = [(nx, ny) for nx, ny in ((x,y+1),(x-1,y),(x+1,y),(x,y-1))
                  if 0 <= nx < BOARD_WIDTH and 1 <= ny <= limit]
    # Advance toward the deepest permitted row. Then explore unvisited neighbors.
    if y < limit:
        return x, y+1
    fresh = [p for p in candidates if p not in visited]
    return rng.choice(fresh or candidates)


def run_player(s, rng):
    validate(s)
    energy = loot = bank = 0
    position = (BOARD_WIDTH//2, 0)
    visited = set()
    escaped = False
    rows = []
    for turn in range(1, s.turns+1):
        if escaped:
            break
        income = s.gain
        for step in range(1, s.steps_per_turn+1):
            start_energy = energy
            available = min(s.cap, energy+income)
            retreating = turn >= s.retreat_start
            allowed = 3 if turn >= s.zone3_start else 2 if turn >= s.zone2_start else 1
            action_cost = s.retreat if retreating else s.delve
            start_position = position
            start_depth = zone_at(position)
            roll = ''
            card = '— (retreat)' if retreating else '— (visited)'
            mhp = matk = rounds = ccost = bonus = earned = penalty = 0
            knocked = False
            # An unaffordable step is a wait, with no draw or displacement.
            waiting = available < action_cost
            if waiting:
                action_cost = 0
                card = '— (insufficient energy)'
            else:
                position = next_tile(position, retreating, allowed, visited, rng)
                if not retreating and position not in visited:
                    visited.add(position)
                    roll = rng.random()
                    if roll < s.p_treasure/100: card = 'Treasure'
                    elif roll < (s.p_treasure+s.p_monster)/100: card = 'Monster'
                    elif roll < (s.p_treasure+s.p_monster+s.p_enhance)/100: card = 'Enhancement'
                    else: card = 'Nothing'
                    if card == 'Monster':
                        mhp, matk, rounds, ccost = combat(zone_at(position), s)
                    if card == 'Treasure': earned = zone_at(position)*s.loot_per_depth
                    if card == 'Enhancement': bonus = s.enhance
            zone = zone_at(position)
            raw_energy = available-action_cost-ccost+bonus
            # Exact payment is legal. Only combat overspending causes knockdown.
            knocked = raw_energy < 0
            if knocked:
                position = (position[0], max(0, position[1]-s.lose_depth*ZONE_ROWS))
                penalty = min(s.lose_loot, loot+earned)
            next_loot = loot+earned-penalty
            escaped = retreating and bool(visited) and position[1] == 0 and not waiting and not knocked
            if escaped:
                bank += next_loot
                next_loot = 0
            end_energy = max(0,min(s.cap,raw_energy))
            rows.append(dict(turn=turn,step=step,position_in=start_position,position_out=position,
                             distance_home=position[1],visited=len(visited),
                             action='Wait' if waiting else 'Retreat' if retreating else 'Delve',
                             zone=zone,start_depth=start_depth,start_energy=start_energy,
                             gain=income,available=available,card=card,roll=round(roll,5) if roll != '' else '',
                             monster_hp=mhp,monster_attack=matk,rounds=rounds,combat_cost=ccost,
                             action_cost=action_cost,bonus=bonus,raw_energy=raw_energy,end_energy=end_energy,
                             loot_in=loot,loot_change=earned,loot_penalty=penalty,loot_out=next_loot,
                             depth_penalty=zone-zone_at(position) if knocked else 0,
                             end_depth=zone_at(position),knockdown='Yes' if knocked else 'No',
                             escaped='Yes' if escaped else 'No',bank=bank))
            energy, loot = end_energy, next_loot
            income = 0  # Regenerate once per turn, never once per tile.
            if escaped or waiting or knocked:
                break
    return dict(score=bank,escaped=int(escaped),depth=zone_at(position),position=position,
                distance_home=position[1],visited=len(visited),carried=loot,
                turns=rows[-1]['turn'],knockdowns=sum(r['knockdown']=='Yes' for r in rows),rows=rows)

def validate(s):
    if not 1<=s.turns<=200: raise ValueError('Turn limit must be 1–200.')
    if not 1<=s.players<=20: raise ValueError('Player count must be 1–20.')
    if not 1<=s.runs<=10000: raise ValueError('Monte Carlo games must be 1–10,000.')
    if s.seed<0: raise ValueError('Seed cannot be negative.')
    if not 1<=s.steps_per_turn<=60: raise ValueError('Tile steps per turn must be 1–60.')
    if not all(math.isfinite(v) for v in vars(s).values()): raise ValueError('Settings must be finite numbers.')
    if s.gain<0 or s.cap<=0: raise ValueError('Energy gain must be nonnegative and cap positive.')
    if s.lose_depth<0 or s.lose_loot<0: raise ValueError('Knockdown penalties cannot be negative.')
    if min(s.hp1,s.hp2,s.hp3)<=0 or min(s.atk1,s.atk2,s.atk3)<0 or s.avg_roll<=0: raise ValueError('Monster HP and roll must be positive; attacks cannot be negative.')
    if min(s.delve,s.retreat,s.loot_per_depth,s.enhance)<0: raise ValueError('Costs and rewards cannot be negative.')
    if not 1<=s.zone2_start<=s.zone3_start<=s.turns+1: raise ValueError('Zone thresholds must satisfy 1 ≤ zone 2 ≤ zone 3 ≤ turns+1.')
    if not 1<=s.retreat_start<=s.turns+1: raise ValueError('Retreat turn must be between 1 and turns+1.')
    if min(s.p_treasure,s.p_monster,s.p_enhance)<0 or sum((s.p_treasure,s.p_monster,s.p_enhance))>100.00001: raise ValueError('Card chances must be nonnegative and sum to ≤100%.')


# Version 3: high-contrast colors for macOS Dark Mode.
# This version uses only basic Tk widgets, rather than ttk themed widgets.
# It is intentionally compatible with the older Tk bundled with macOS Python.
# macOS system Tk in Dark Mode may ignore widget background colors but honor foreground colors.
# Use high-contrast light text on dark surfaces so content remains readable.
BG='#20252b'; WHITE='#272d35'; INK='#f5f7fa'; MUTED='#c7d1dd'; BLUE='#68a9fa'

class App(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title('Delve Game - 6x10 Board Simulator v4')
        self.geometry('1200x780')
        self.minsize(800,550)
        self.configure(bg=BG)
        self.vars={}; self.pages={}; self.games=[]; self.players=[]; self.example=None
        self._build()
        # Important: let the native window paint before running the model.
        self.after(250,self._run)

    def make_button(self,parent,label,command):
        return tk.Button(parent,text=label,command=command,bg=WHITE,fg=INK,activebackground='#3a4c62',
                         relief='groove',bd=1,padx=10,pady=7,font=('Helvetica',11))

    def _build(self):
        bar=tk.Frame(self,bg=WHITE);bar.pack(side='top',fill='x')
        tk.Label(bar,text='DELVE  |  GAME BALANCE SIMULATOR',bg=WHITE,fg=INK,font=('Helvetica',16,'bold')).pack(side='left',padx=14,pady=12)
        self.make_button(bar,'Run simulations',self._run).pack(side='left',padx=4)
        self.make_button(bar,'New random seed',self._seed).pack(side='left',padx=4)
        self.make_button(bar,'Export results CSV',self._export_games).pack(side='left',padx=4)
        self.make_button(bar,'Export turn log CSV',self._export_turns).pack(side='left',padx=4)
        self.status=tk.Label(self,text='Initializing...',bg=BG,fg=MUTED,anchor='w')
        self.status.pack(side='bottom',fill='x',padx=14,pady=4)
        nav=tk.Frame(self,bg=BG);nav.pack(fill='x',padx=12,pady=10)
        stage=tk.Frame(self,bg=BG);stage.pack(fill='both',expand=True,padx=12,pady=(0,8))
        for name in ['Settings','Turn-by-turn','Monte Carlo','Combat math','Rules']:
            frame=tk.Frame(stage,bg=BG)
            self.pages[name]=frame
            self.make_button(nav,name,lambda n=name:self._show(n)).pack(side='left',padx=4)
        self._make_settings();self._make_turns();self._make_results();self._make_combat();self._make_rules()
        self._show('Settings')

    def _show(self,name):
        for f in self.pages.values():f.pack_forget()
        self.pages[name].pack(fill='both',expand=True)

    def _scrolltext(self,parent,mono=False):
        holder=tk.Frame(parent,bg=BG);holder.pack(fill='both',expand=True,padx=8,pady=8)
        sb=tk.Scrollbar(holder);sb.pack(side='right',fill='y')
        widget=tk.Text(holder,yscrollcommand=sb.set,wrap='none',bg=WHITE,fg=INK,
                       font=('Menlo',10) if mono else ('Helvetica',12),borderwidth=1,relief='solid',
                       padx=12,pady=12)
        widget.pack(side='left',fill='both',expand=True);sb.config(command=widget.yview)
        return widget

    def _make_settings(self):
        page=self.pages['Settings']
        tk.Label(page,text='Editable game settings',font=('Helvetica',15,'bold'),bg=BG,fg=INK).pack(anchor='w',padx=12,pady=8)
        holder=tk.Frame(page,bg=BG);holder.pack(fill='both',expand=True)
        canvas=tk.Canvas(holder,bg=BG,highlightthickness=0)
        sc=tk.Scrollbar(holder,command=canvas.yview);sc.pack(side='right',fill='y')
        canvas.pack(fill='both',expand=True);canvas.config(yscrollcommand=sc.set)
        pane=tk.Frame(canvas,bg=BG)
        window=canvas.create_window((0,0),window=pane,anchor='nw')
        pane.bind('<Configure>',lambda e:canvas.configure(scrollregion=canvas.bbox('all')))
        canvas.bind('<Configure>',lambda e:canvas.itemconfigure(window,width=e.width))
        groups={}
        for group,name,label in FIELDS:
            if group not in groups:
                i=len(groups);g=tk.LabelFrame(pane,text=group,bg=WHITE,fg=INK,font=('Helvetica',12,'bold'),padx=10,pady=7)
                g.grid(row=i//3,column=i%3,sticky='nsew',padx=8,pady=7)
                groups[group]=(g,0)
            g,r=groups[group]
            tk.Label(g,text=label,bg=WHITE,fg=INK,anchor='w').grid(row=r,column=0,sticky='w',padx=4,pady=4)
            v=tk.StringVar(value=str(getattr(Settings(),name)));self.vars[name]=v
            tk.Entry(g,textvariable=v,width=10,bg=WHITE,fg=INK,insertbackground=INK,relief='solid',bd=1).grid(row=r,column=1,sticky='e',padx=4,pady=4)
            groups[group]=(g,r+1)
        for i in range(3):pane.columnconfigure(i,weight=1)
        tk.Label(pane,text='Board: 6 columns × 10 rows. Surface: 6 spaces. Each cave zone: 18 spaces.\nOne tile step per turn by default; increase the step limit to test faster travel. Card chances below 100% leave a Nothing remainder.',bg=BG,fg=MUTED,wraplength=950,justify='left').grid(row=(len(groups)+2)//3,column=0,columnspan=3,sticky='w',padx=12,pady=12)

    def _make_turns(self):
        page=self.pages['Turn-by-turn']
        bar=tk.Frame(page,bg=BG);bar.pack(fill='x',pady=8)
        tk.Label(bar,text='Inspect player:',bg=BG,fg=INK,font=('Helvetica',12,'bold')).pack(side='left',padx=12)
        self.selection=tk.StringVar(value='Game 1 / Player 1')
        self.option=tk.OptionMenu(bar,self.selection,'Game 1 / Player 1')
        self.option.configure(bg=WHITE,fg=INK);self.option.pack(side='left',padx=5)
        self.selection.trace_add('write',lambda *_:self._show_player())
        self.turn_summary=tk.Label(page,text='',bg=BG,fg=INK,font=('Helvetica',12,'bold'),anchor='w')
        self.turn_summary.pack(fill='x',padx=12,pady=5)
        tk.Label(page,text='Coordinates are zero-based. Row 0 = Surface; rows 1–3 = Zone 1; 4–6 = Zone 2; 7–9 = Zone 3. Export CSV for all details.',bg=BG,fg=MUTED,anchor='w').pack(fill='x',padx=12)
        self.board=tk.Canvas(page,bg=BG,width=370,height=275,highlightthickness=0)
        self.board.pack(side='left',anchor='n',padx=8,pady=8)
        self.turn_text=self._scrolltext(page,mono=True)

    def _make_results(self):
        page=self.pages['Monte Carlo']
        self.summary=tk.Label(page,text='No results yet',bg=BG,fg=INK,justify='left',font=('Helvetica',13,'bold'),anchor='w')
        self.summary.pack(fill='x',padx=12,pady=10)
        self.hist=tk.Canvas(page,bg=WHITE,height=180,highlightthickness=1,highlightbackground='#8794a5')
        self.hist.pack(fill='x',padx=10,pady=8)
        tk.Label(page,text='Each row is one multiplayer game. Scores are separate for each player.',bg=BG,fg=MUTED,anchor='w').pack(fill='x',padx=12)
        self.results_text=self._scrolltext(page,mono=True)

    def _make_combat(self):
        page=self.pages['Combat math']
        tk.Label(page,text='Combat energy calculations',bg=BG,fg=INK,font=('Helvetica',15,'bold')).pack(anchor='w',padx=12,pady=10)
        self.combat_text=self._scrolltext(page,mono=True)

    def _make_rules(self):
        page=self.pages['Rules']
        rules='''MODEL RULES AND ASSUMPTIONS

The 6x10 board has one Surface row (6 spaces) and three cave zones
of 3 rows x 6 columns (18 spaces each). Coordinates start at zero.
Surface is row 0; Zone 1 rows 1–3; Zone 2 rows 4–6; Zone 3 rows 7–9.
All tiles are open; this balance model does not copy Godot gateways or obstacles.
Players start at (3,0), move through shared edges, and have separate explored tiles.
No PvP, shared discovery depletion, boss, collapse or equipment rules are modeled.

Energy regenerates once per turn, capped at maximum energy.
Each tile step pays the configured outward or retreat cost.
Maximum tile steps per turn defaults to 1; unused energy carries forward.
Zone thresholds only allow deeper travel: they never teleport a player.
Delvers advance to the deepest permitted row, then prefer unvisited neighbors.
A tile draws a random card only on its first outward visit, at most 54 per run.
Treasure earns zone x reward; Enhancement gains energy.
Combat uses average damage: ceil(HP / average roll) attack rounds.
Combat energy = rounds x delve cost + (rounds-1) x monster attack.
Unaffordable movement waits without spending energy or drawing a card.
Exact payment leaving zero energy is legal. Combat deficit causes knockdown,
losing loot and pushing the player back 3 tile rows per configured lost zone.
This knockdown displacement is a penalty, not a retreat or automatic extraction.

At the retreat turn, stop delving and walk one adjacent tile toward row 0
per step. No retreat card draws. Row 9 needs 9 steps; row 7 needs 7.
The Surface spans all columns, so the shortest return runs up the current column.
Bank loot only on a voluntary return to row 0. Loot still carried at the
turn limit scores zero. Returning on the final available step counts.
With the default 1 step/turn and retreat on turn 12, only 4 return steps
remain. A player still in Zone 3 cannot escape under that schedule.

HOW TO USE
1. Edit Settings and click Run simulations.
2. Change retreat timing or steps per turn to test travel budgets.
3. Check Monte Carlo, then select a player on Turn-by-turn.
4. The board shows visited spaces and the final player position.
5. Export CSV for Numbers or Excel. Set the seed to reproduce results.

This standalone Python model retains the supplied simulator's balance defaults.
They are experimental inputs, not the complete Godot expedition ruleset.
'''
        w=self._scrolltext(page);w.insert('1.0',rules);w.config(state='disabled')

    def _settings(self):
        values={}
        for _,name,label in FIELDS:
            raw=self.vars[name].get().strip()
            try:values[name]=float(raw) if name in ('avg_roll','p_treasure','p_monster','p_enhance') else int(raw)
            except ValueError:raise ValueError('%s must be numeric.'%label)
        s=Settings(**values);validate(s);return s

    def _run(self):
        try:s=self._settings()
        except Exception as exc:
            self.status.config(text='Settings error: '+str(exc));messagebox.showerror('Settings error',str(exc));return
        self.status.config(text='Running simulations...');self.update_idletasks()
        rng=random.Random(s.seed);games=[];players=[]
        for gid in range(1,s.runs+1):
            batch=[]
            for pid in range(1,s.players+1):
                player=run_player(s,rng);player['id']=gid;player['player']=pid
                batch.append(player);players.append(player)
            games.append(dict(id=gid,scores=[p['score'] for p in batch],total=sum(p['score'] for p in batch),
                              escaped=sum(p['escaped'] for p in batch),knocks=sum(p['knockdowns'] for p in batch)))
        self.s=s;self.games=games;self.players=players
        scores=[p['score'] for p in players]
        self.summary.config(text='%s games x %s players = %s player runs     |     Average score: %.2f     |     Escape rate: %.1f%%\nHighest score: %s     |     Average knockdowns: %.2f per player'%(
            s.runs,s.players,len(players),statistics.mean(scores),100*sum(p['escaped'] for p in players)/len(players),max(scores),statistics.mean(p['knockdowns'] for p in players)))
        self.results_text.config(state='normal');self.results_text.delete('1.0','end')
        self.results_text.insert('end','GAME     PLAYER SCORES                     TOTAL   ESCAPES    KNOCKDOWNS\n'+'-'*85+'\n')
        for g in games:
            self.results_text.insert('end','%-8s %-33s %-7s %-10s %-8s\n'%(g['id'],', '.join(map(str,g['scores'])),g['total'],str(g['escaped'])+'/'+str(s.players),g['knocks']))
        self.results_text.config(state='disabled')
        menu=self.option['menu'];menu.delete(0,'end')
        # Building a menu with thousands of players would freeze older macOS Tk; cap visible selection.
        count=min(len(players),250)
        for i in range(count):
            label='Game %s / Player %s'%(players[i]['id'],players[i]['player'])
            menu.add_command(label=label,command=lambda x=label:self.selection.set(x))
        self.selection.set('Game 1 / Player 1')
        self._draw_hist(scores);self._show_combat()
        self.status.config(text='Complete: %s independent player runs. First %s players selectable in turn log.'%(len(players),count))

    def _show_player(self):
        if not self.players:return
        import re
        m=re.match(r'Game (\d+) / Player (\d+)',self.selection.get())
        if not m:return
        index=(int(m.group(1))-1)*self.s.players+int(m.group(2))-1
        if index>=len(self.players):return
        p=self.players[index];self.example=p
        self.turn_summary.config(text='Game %s, Player %s | Score: %s | Escaped: %s | Knockdowns: %s | Turns: %s'%(p['id'],p['player'],p['score'],bool(p['escaped']),p['knockdowns'],p['turns']))
        keys=[key for key,_ in HEADERS]
        self._draw_board(p)
        txt=self.turn_text;txt.config(state='normal');txt.delete('1.0','end')
        # Separate readable detailed calculation rows rather than an unreadable 26-column table.
        for r in p['rows']:
            txt.insert('end','TURN %s, STEP %s - %s - %s\n'%(r['turn'],r['step'],r['action'],r['card']))
            txt.insert('end','  Tile: %s -> %s | Steps home: %s | Visited: %s / 54\n'%(r['position_in'],r['position_out'],r['distance_home'],r['visited']))
            txt.insert('end','  Depth: %s -> %s | Zone: %s | Energy: %s + %s = %s available\n'%(r['start_depth'],r['end_depth'],r['zone'],r['start_energy'],r['gain'],r['available']))
            txt.insert('end','  Costs: action %s + combat %s | Enhancement +%s | Raw energy %s -> %s\n'%(r['action_cost'],r['combat_cost'],r['bonus'],r['raw_energy'],r['end_energy']))
            txt.insert('end','  Combat: HP %s, ATK %s, rounds %s | Loot %s + %s - %s -> %s\n'%(r['monster_hp'],r['monster_attack'],r['rounds'],r['loot_in'],r['loot_change'],r['loot_penalty'],r['loot_out']))
            txt.insert('end','  Knockdown: %s | Escape: %s | Banked: %s | Random draw: %s\n\n'%(r['knockdown'],r['escaped'],r['bank'],r['roll']))
        txt.config(state='disabled')

    def _draw_board(self, player):
        canvas=self.board;canvas.delete('all')
        colors=('#47704d','#716344','#4a647c','#645078')
        visited={r['position_out'] for r in player['rows']}
        visited.update(r['position_in'] for r in player['rows'])
        for y in range(BOARD_HEIGHT):
            zone=zone_at((0,y))
            for x in range(BOARD_WIDTH):
                left,top=10+x*30,20+y*24
                canvas.create_rectangle(left,top,left+28,top+22,fill=colors[zone],outline=MUTED)
                if (x,y) in visited:
                    canvas.create_text(left+14,top+11,text='·',fill=INK)
                if (x,y)==player['position']:
                    canvas.create_oval(left+7,top+4,left+21,top+18,fill='#ffe07a',outline='')
            if y in (0,2,5,8):
                label='Surface (6)' if y==0 else 'Zone %s (18)'%zone
                canvas.create_text(200,31+y*24,text=label,fill=INK,anchor='w')
        canvas.create_text(10,8,text='Visited path and final position',fill=INK,anchor='w')

    def _show_combat(self):
        txt=self.combat_text;txt.config(state='normal');txt.delete('1.0','end')
        for zone in (1,2,3):
            hp,attack,rounds,cost=combat(zone,self.s)
            txt.insert('end','ZONE %s\n'%zone)
            txt.insert('end',' Monster HP: %s  |  Monster attack: %s\n'%(hp,attack))
            txt.insert('end',' Rounds: ceil(%s / %s) = %s\n'%(hp,self.s.avg_roll,rounds))
            txt.insert('end',' Combat cost: (%s x %s) + (%s x %s) = %s energy\n\n'%(rounds,self.s.delve,max(0,rounds-1),attack,cost))
        txt.config(state='disabled')

    def _draw_hist(self,scores):
        canvas=self.hist;canvas.delete('all')
        # Use a fixed layout that can draw even before receiving a configure event.
        width=max(800,canvas.winfo_width()); height=180
        bins=10; step=max(1,math.ceil((max(scores)+1)/bins));counts=[0]*bins
        for score in scores:counts[min(bins-1,score//step)]+=1
        left=45; right=width-20;bottom=145; top=15
        canvas.create_line(left,bottom,right,bottom,fill=INK)
        bar=(right-left)/bins; highest=max(counts) or 1
        for i,n in enumerate(counts):
            x=left+i*bar;h=(bottom-top)*n/highest
            canvas.create_rectangle(x+4,bottom-h,x+bar-5,bottom,fill=BLUE,outline='')
            canvas.create_text(x+bar/2,160,text='%s-%s'%(i*step,(i+1)*step-1),fill=INK,font=('Helvetica',9))
            if n:canvas.create_text(x+bar/2,max(10,bottom-h-8),text=str(n),fill=INK,font=('Helvetica',9))

    def _seed(self):
        self.vars['seed'].set(str(random.SystemRandom().randrange(1000000000)));self._run()

    def _export_games(self):
        if not self.games:return
        path=filedialog.asksaveasfilename(defaultextension='.csv',initialfile='game_results.csv',filetypes=[('CSV','*.csv')])
        if not path:return
        with open(path,'w',newline='',encoding='utf-8-sig') as f:
            w=csv.writer(f);w.writerow(['Game','Scores','Total','Escapes','Players','Knockdowns'])
            for g in self.games:w.writerow([g['id'],';'.join(map(str,g['scores'])),g['total'],g['escaped'],self.s.players,g['knocks']])
        self.status.config(text='Saved '+path)

    def _export_turns(self):
        if not self.example:return
        path=filedialog.asksaveasfilename(defaultextension='.csv',initialfile='turn_calculations.csv',filetypes=[('CSV','*.csv')])
        if not path:return
        with open(path,'w',newline='',encoding='utf-8-sig') as f:
            w=csv.writer(f);w.writerow([label for _,label in HEADERS])
            for r in self.example['rows']:w.writerow([r[key] for key,_ in HEADERS])
        self.status.config(text='Saved '+path)

if __name__=='__main__':
    App().mainloop()
