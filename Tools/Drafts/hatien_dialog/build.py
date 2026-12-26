#!/usr/bin/env python3
"""Builds player.html from Documents/Design/hatien-dialog.md and the two maps.
Needs node, shapely, the battle-map plugin (BATTLE_MAP=its folder) ../hatien_film/hatien.mp4 and court.mp4 (from court.py)."""
import base64, glob, html, json, os, pathlib, re, subprocess
here = pathlib.Path(__file__).parent.resolve(); root = here.parents[2]; out = here / 'build'; out.mkdir(exist_ok=True)
skill = os.environ.get('BATTLE_MAP') or next(iter(glob.glob(os.path.expanduser('~/Library/Application Support/Claude/**/skills/battle-map'), recursive=True)))
run = lambda *a: subprocess.run(a, check=True, cwd=out)
# The page's maps are wide. The game's frames are 16:9 (GAME=1, used by export_game.py), so its map takes in more latitude:
# otherwise the cut edges of the map data show above and below.
GAME = os.environ.get('GAME')
south, north, geo = ('7.88', '15.32', 'geo-game.js') if GAME else ('8.8', '14.4', 'geo.js')
if not (out / geo).exists(): run('python3', f'{skill}/scripts/geo.py', '99', south, '112.5', north, '--width', '1280', '-o', geo)
if not (out / 'inset.js').exists(): run('python3', f'{skill}/scripts/geo.py', '101', '6', '118', '23', '--width', '232', '-o', 'inset.js')
(out / 'both.js').write_text((out / geo).read_text() + (out / 'inset.js').read_text().replace('const GEO=', 'const IN=', 1))
region = here / 'region.js'
if GAME:                                              # with the big names, this one would lie on the island inset
    old = "name:'Nguyễn Huệ',l:[40,30]"; assert old in region.read_text()
    region = out / 'region-game.js'; text = (here / 'region.js').read_text().replace(old, "name:'Nguyễn Huệ',l:[-44,34]")
    # the island names are two lines each: bigger letters need the lines further apart
    # and the inset moves down into open sea, clear of Quy Nhơn and Nguyễn Huệ
    for a, b in (('IX=1036,IY=132', 'IX=1036,IY=396'), ('16.83,-25)', '16.83,-40)'), ('16.83,-9)', '16.83,-12)'), ('11.43,-25)', '11.43,-40)'), ('11.43,-9)', '11.43,-12)')):
        assert a in text, a; text = text.replace(a, b)
    region.write_text(text)
run('node', f'{skill}/scripts/build.js', str(region), 'region.html', '--geo', 'both.js')
run('node', f'{skill}/scripts/build.js', str(here / 'battle.js'), 'battle.html')
# only the map itself, in the colours of the print
LOOK = """<style>:root{color-scheme:light!important;--land:#e8dbbd!important;--land2:#8a9a5b!important;--water:#2f6f86!important;--shore:#2a211c!important;--ink:#1f1915!important;--deep:#1f4f60!important;--tree:#3f6b3a!important}
html,body{overflow:hidden;height:100%;background:var(--land)}main{display:block!important;max-width:none!important;margin:0}aside,footer{display:none!important}
#map{width:100vw!important;height:100vh!important;max-height:none!important}#uni rect{stroke:#1f1915!important;stroke-width:3.5px!important}#uni path[transform]{stroke:#1f1915!important;stroke-width:1.8px!important}
#uni g>path[fill^=var]{stroke:#1f1915!important;stroke-width:2.5px!important}#arr path{stroke:#1f1915!important;stroke-width:1.6px!important}
#map text{font-size:19px!important}#map .isle{font-size:15px!important}#map .u{paint-order:normal;stroke:none!important}#map .u{font-size:18px!important}#map .w{fill:#fff!important}</style>"""
# changes to the engine: steady speed on routes marked lin, bigger blocks, a cannon drawn on artillery
CANNON = ('<path d="M-13,-1L11,-10L15,-3L-8,7Z" fill="var(--on)"/><circle cx="-5" cy="4" r="6.5" fill="${c}" stroke="var(--on)" stroke-width="2.4"/>'
          '<path d="M-11.5,4H1.5M-5,-2.5V10.5" stroke="var(--on)" stroke-width="1.6"/>')
PATCH = [('e=sm(r);return[a[1]', 'e=k.lin?r:sm(r);return[a[1]'),
    ('*42,Y=y+(Math.floor(i/cs)-(rs-1)/2)*28;', '*56,Y=y+(Math.floor(i/cs)-(rs-1)/2)*38;'),
    ('rotate(${d*(i%2?9:-9)})"', 'rotate(${d*(i%2?9:-9)}) scale(1.35)"'),
    ("""<path d="${SYM[q.type]||SYM.infantry}" fill="${q.type==='artillery'?'var(--on)':'none'}" stroke="var(--on)" stroke-width="2"/></g>`""",
     """${q.type==='artillery'?`""" + CANNON + """`:`<path d="${SYM[q.type]||SYM.infantry}" fill="none" stroke="var(--on)" stroke-width="2"/>`}</g>`""")]
PATCH += [
    ('fill="${d>.5?DEAD:c}" stroke="var(--on)" stroke-width="2"/>', 'style="fill:color-mix(in srgb,${DEAD} ${d*100}%,${c})" stroke="var(--on)" stroke-width="2"/>'),
    ('fill="${d>.5?DEAD:c}" stroke="var(--on)" stroke-width="1.3"', 'style="fill:color-mix(in srgb,${DEAD} ${d*100}%,${c})" stroke="var(--on)" stroke-width="1.3"'),
    ("u+=q.type==='ship'?", "const now2=performance.now();q.born??=now2;const in_=sm(cl((now2-q.born)/650)),out_=q.joins?1:sm(cl(((q.out??1e9)-t)/.18)),show_=(q.merged?1:in_)*out_,z_=.6+.4*show_;"
                           "u+=`<g opacity=\"${show_}\" transform=\"translate(${x*(1-z_)},${y*(1-z_)}) scale(${z_})\">`+(q.type==='ship'?"),
    (":block({n:1,...q},x,y,n,c);", ":block({n:1,...q},x,y,n,c))+'</g>';")]
PATCH += [
    ('if(t<(q.in??-1e9)||t>(q.out??1e9))continue;', 'if(t<(q.in??-1e9)||t>(q.out??1e9)){delete q.born;continue}'),
    ('`style="fill:${c}"`', '`style="fill:${c};opacity:${in_*out_}"${t>=(q.hush??1e9)?` data-hush="1"`:""}`')]      # q.hush: the name fades from then on
# an arrow stops behind whatever is travelling along it, instead of running into it
BEHIND = ("function behind(a,t){let g=1;const end=a.p[50];for(const q of B.units){if(q.s!==a.s||t<(q.in??-1e9)||t>(q.out??1e9))continue;"
          "const far=m=>{const[x,y]=at(q.k,m);return Math.hypot(x-end[0],y-end[1])};if(far(a.f)-far(a.e)<40)continue;"
          "const[x,y]=at(q.k,t);let w,h;if(q.type==='ship'){w=h=q.file?(q.n-1)*10+20:(Math.ceil(q.n/2)-1)*(q.big?12.5:10)+(q.big?24:20)}"
          "else if(q.type==='commander'){w=h=28}else{const n=q.n||1,cs=q.cols||(n>4?Math.ceil(n/2):n);w=cs*28+8;h=Math.ceil(n/cs)*19+8}"
          "const i=a.p.findIndex(p=>Math.abs(p[0]-x)<w&&Math.abs(p[1]-y)<h);if(i>=0)g=Math.min(g,Math.max(0,i-1)/50)}return g}\n")
PATCH += [('// ---------- draw one moment ----------', BEHIND + '// ---------- draw one moment ----------'),
    ('const p=sm(cl((t-a.f)/(a.e-a.f))),o=', 'const p=Math.min(sm(cl((t-a.f)/(a.e-a.f))),behind(a,t)),o=')]
# boats marked file sail one behind another, for a narrow river
PATCH += [('bx=-(r-(q.n/2-1)/2)*(big?25:20),by=(i%2?1:-1)*', 'bx=q.file?-(i-(q.n-1)/2)*20:-(r-(q.n/2-1)/2)*(big?25:20),by=q.file?0:(i%2?1:-1)*')]
# boats with an aim turn to it once they attack: aim:[from, x, y]
PATCH += [('return g||0};', 'if(q.aim){const[x,y]=at(k,t),d=Math.atan2(q.aim[2]-y,q.aim[1]-x)-(g||0);g=(g||0)+Math.atan2(Math.sin(d),Math.cos(d))*cl((t-q.aim[0])/.15)}return g||0};')]
def engine(page):
    for old, new in PATCH:
        assert page.count(old) == 1, old
        page = page.replace(old, new)
    return page
maps = {k: engine((out / f'{k}.html').read_text()).replace('<footer>', LOOK + '<footer>') for k in ('region', 'battle')}

lines, scene, view = [], '', None
text = (root / 'Documents/Design/hatien-dialog.md').read_text().split('## Not certain')[0]
for row in text.splitlines():
    if row.startswith('## '): scene = re.sub(r'^## \d+\. ', '', row)
    elif m := re.match(r'<!-- (map (region|battle) (\d+)|picture|court) -->', row):
        view = {'map': m[2], 't': int(m[3])} if m[2] else {'map': m[1]}
    elif m := re.match(r'\*\*(.+?):\*\* (.+)', row):
        said = m[2]; src = re.match(r'\*\((?:old histories|source): \[(.+?)\]\((.+?)\)\)\* ', said)
        lines.append({**view, 'scene': scene, 'who': m[1], 'text': said[src.end():] if src else said,
                      'src': {'name': src[1], 'url': src[2]} if src else None})

b64 = lambda p: base64.b64encode(p.read_bytes()).decode()
page = (here / 'player.template.html').read_text()
for key, value in {
    'LINES': json.dumps(lines, ensure_ascii=False), 'MAPS': json.dumps(maps).replace('</', '<\\/'),
    'FONT': b64(root / 'Resources/Fonts/Itim/Itim-Regular.ttf'),
    'FACES': b64(root / 'Documents/Design/images/cutscene-ha-tien-frame.jpg'),
    'FILM': b64(here.parent / 'hatien_film/hatien.mp4'), 'COURT': b64(here / 'court.mp4')}.items():
    page = page.replace(f'__{key}__', value)
name = 'build/game.html' if GAME else 'player.html'
(here / name).write_text(page); print('wrote', name + ',', len(lines), 'lines')
