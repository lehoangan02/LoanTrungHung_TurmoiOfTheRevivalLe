#!/usr/bin/env python3
"""Puts the story into the game: videos in Resources/Images/levels/hatien_story and Game/Levels/HaTienStory/Lines.lua.
Run after build.py:  uv run --with playwright --with shapely --with imageio-ffmpeg python export_game.py   (needs Chrome)
LÖVE plays only Ogg Theora; imageio-ffmpeg's ffmpeg can write it. hd/ is 1920x1080, small/ is for the 240x240 screen.
The maps are photographed from a build of the player page made for the game, with their names set large.
The game's videos are replaced only when every one is made and no map name overlaps or blinks (--anyway ships them
regardless). Only one export runs at a time: the folder is shared between sessions."""
import fcntl, os, pathlib, shutil, subprocess, sys, tempfile
import imageio_ffmpeg
from playwright.sync_api import sync_playwright
here = pathlib.Path(__file__).parent.resolve(); root = here.parents[2]
art = root / 'Resources/Images/levels/hatien_story'; lua = root / 'Game/Levels/HaTienStory/Lines.lua'
FPS = 10                                                       # of the maps; the films keep their own 30
SIZES = {'hd': (1920, 1080), 'small': (480, 270)}
ANYWAY = '--anyway' in sys.argv
args = [a for a in sys.argv[1:] if a != '--anyway']
ONLY = int(args[0]) if args else None                            # try one line: writes a still beside this file
new = here / 'build/story'                                       # videos are made here, then swapped in
problems = []
(here / 'build').mkdir(exist_ok=True)
lock = open(here / 'build/export.lock', 'w')                     # released by the system however this run ends
try: fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
except OSError: sys.exit('another export is running in this folder: wait for it to finish')

def blinking(seen):
    """Names that go and come back (or come and go) within one line."""
    life = {}
    for frame in seen:
        n = {}
        for text, _, on in frame:
            n[text] = n.get(text, 0) + 1
            past = life.setdefault((text, n[text]), [on])
            if past[-1] != on: past.append(on)
    return [text for (text, _), past in life.items() if len(past) > 2]

# the page shows nothing but the map, 16:9, with big names
PAGE_CSS = 'iframe{width:960px!important;height:540px!important;transition:none!important}#head,#box,.key{display:none!important}'
MAP_CSS = ('#map text{font-size:31px!important}#map .u{font-size:30px!important}#map .isle{font-size:24px!important}'
           '#uni rect{stroke-width:5px!important}')

def encode(name, *source, gop=300):
    for folder, (w, h) in SIZES.items():
        (new / folder).mkdir(parents=True, exist_ok=True)
        subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-v', 'error', *source, '-vf', f'scale={w}:{h}:flags=lanczos',
                        '-an', '-c:v', 'libtheora', '-q:v', '6', '-g', str(gop), '-pix_fmt', 'yuv420p', str(new / folder / f'{name}.ogv')], check=True)

subprocess.run([sys.executable, str(here / 'build.py')], env={**os.environ, 'GAME': '1'}, check=True)

with sync_playwright() as p:
    b = p.chromium.launch(channel='chrome'); errors = []
    g = b.new_page(viewport={'width': 1920, 'height': 1080}, device_scale_factor=2)    # a 960x540 map gives 1920x1080
    g.on('pageerror', lambda e: errors.append(str(e)))
    g.clock.install()                                              # the page's time only moves when we move it
    g.goto((here / 'build/game.html').as_uri())
    g.wait_for_function("document.getElementById('region').contentDocument?.getElementById('map')")
    g.wait_for_function("document.getElementById('battle').contentDocument?.getElementById('map')")
    g.add_style_tag(content=PAGE_CSS)
    for k in ('region', 'battle'):
        g.evaluate("([k,css])=>{const d=document.getElementById(k).contentDocument,s=d.createElement('style');"
                   "s.textContent=css;d.body.appendChild(s)}", [k, MAP_CSS])
    g.evaluate("const s=$('stage');s.style.transform='none';s.style.left='0';s.style.top='0';onresize=null")
    lines = g.evaluate('LINES')
    shutil.rmtree(new, ignore_errors=True)
    made = {}
    for i, line in enumerate(lines):
        if ONLY is not None and i > ONLY: break
        print(f'line {i + 1} of {len(lines)}', flush=True)
        g.evaluate(f'show({i})')
        if line['map'] in ('region', 'battle'):
            frames, seen = [], []
            for _ in range(int(3.6 * FPS)):
                g.clock.run_for(1000 // FPS)
                seen.append(g.evaluate("""k=>[...document.getElementById(k).contentDocument.querySelectorAll('#lab text')]
                    .map(e=>[e.textContent,+e.getAttribute('x'),+getComputedStyle(e).opacity>0.5])""", line['map']))
                if ONLY is None or i == ONLY:
                    frames.append(g.screenshot(clip={'x': 0, 'y': 0, 'width': 960, 'height': 540}))
            line['when'] = g.evaluate("$('when').textContent")
            hits = g.evaluate("""k=>{const d=document.getElementById(k).contentDocument,
                t=[...d.querySelectorAll('#lab text, #fix text')].filter(e=>e.textContent.trim()&&getComputedStyle(e).opacity>0.5&&getComputedStyle(e).display!=='none')
                  .map(e=>[e.textContent,e.getBoundingClientRect()]),out=[];
                for(let i=0;i<t.length;i++)for(let j=i+1;j<t.length;j++){const a=t[i][1],b=t[j][1],
                  w=Math.min(a.right,b.right)-Math.max(a.left,b.left),h=Math.min(a.bottom,b.bottom)-Math.max(a.top,b.top);
                  if(w>2&&h>4)out.push(t[i][0]+' / '+t[j][0])}
                return out}""", line['map'])
            if hits: problems.append(f'line {i + 1} names overlap: {hits}')
            gone = g.evaluate(r"""([k,say])=>[...document.getElementById(k).contentDocument.querySelectorAll('#lab text:not(.u):not(.isle)')]
                .filter(e=>new RegExp(`(?<!\\p{L})${e.textContent}(?!\\p{L})`,'u').test(say)&&+getComputedStyle(e).opacity<0.5)
                .map(e=>e.textContent)""", [line['map'], line['text']])
            if gone: problems.append(f'line {i + 1} says these places but they are hidden: {gone}')
            problems.extend(f'line {i + 1} name blinks: {name}' for name in blinking(seen))
            if ONLY == i:
                (here / 'build/try.png').write_bytes(frames[-1])
            elif ONLY is None:
                while len(frames) > FPS and frames[-1] == frames[-2]: frames.pop()    # stops on the last picture; a shorter video draws black
                line['clip'] = f'm{i + 1:02d}'
                with tempfile.TemporaryDirectory() as tmp:
                    for n, png in enumerate(frames): (pathlib.Path(tmp) / f'{n:03d}.png').write_bytes(png)
                    encode(line['clip'], '-framerate', str(FPS), '-i', f'{tmp}/%03d.png', gop=5)      # a still map with one stored picture draws black
        else:
            line['when'] = 'Spring 1784' if line['map'] == 'court' else 'Hà Tiên, 1785'
    b.close()
assert not errors, errors
if problems: print(*problems, sep='\n')
if ONLY is not None:
    sys.exit(print('wrote build/try.png'))
if problems and not ANYWAY:
    sys.exit('the game is unchanged: fix the names above, or run again with --anyway')

print('court and walk', flush=True)
encode('court', '-i', str(here / 'court.mp4'))
encode('walk', '-i', str(here.parent / 'hatien_film/hatien.mp4'))
shutil.rmtree(art, ignore_errors=True)
shutil.move(new, art)
q = lambda s: '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'
rows = []
for line in lines:
    clip = {'court': 'court', 'picture': 'walk'}.get(line['map']) or line['clip']
    rows.append(f"    {{ clip = {q(clip)}, loop = {str(line['map'] in ('court', 'picture')).lower()}, when = {q(line['when'])}, "
                f"who = {q(line['who'])},\n      text = {q(line['text'])} }},")
lua.parent.mkdir(parents=True, exist_ok=True)
lua.write_text('-- Written by Tools/Drafts/hatien_dialog/export_game.py from Documents/Design/hatien-dialog.md. Do not edit here.\n'
               'return {\n' + '\n'.join(rows) + '\n}\n')
print('wrote', len(rows), 'lines,', len(list(art.glob('hd/*.ogv'))), 'videos')
