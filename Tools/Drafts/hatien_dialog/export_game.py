#!/usr/bin/env python3
"""Puts the story into the game: Resources/Images/levels/hatien_story/*.jpg and Game/Levels/HaTienStory/Lines.lua.
Run after build.py:  uv run --with playwright --with pillow python export_game.py   (needs Chrome and ffmpeg)
The maps are photographed from a build of the player page made for the game, with their names set large enough for the 240x240 screen."""
import io, os, pathlib, shutil, subprocess, sys
from PIL import Image
from playwright.sync_api import sync_playwright
here = pathlib.Path(__file__).parent.resolve(); root = here.parents[2]
art = root / 'Resources/Images/levels/hatien_story'; lua = root / 'Game/Levels/HaTienStory/Lines.lua'
W, H, FPS = 480, 270, 10
MAP = (720, 405)                                              # maps carry small names: keep them at the Mac window's width
ONLY = int(sys.argv[1]) if len(sys.argv) > 1 else None          # try one line: writes a still beside this file

# the page shows nothing but the map, 16:9, with big names
PAGE_CSS = 'iframe{width:960px!important;height:540px!important;transition:none!important}#head,#box,.key{display:none!important}'
MAP_CSS = ('#map text{font-size:31px!important}#map .u{font-size:30px!important}#map .isle{font-size:24px!important}'
           '#uni rect{stroke-width:5px!important}')

def save(png, path, size=(W, H)):
    Image.open(io.BytesIO(png)).convert('RGB').resize(size, Image.LANCZOS).save(path, quality=80)

def film(src, name, fps=FPS):
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', str(src), '-vf', f'fps={fps},scale={W}:{H}', '-q:v', '6',
                    str(art / f'{name}_%03d.jpg')], check=True)
    return len(list(art.glob(f'{name}_*.jpg')))

subprocess.run([sys.executable, str(here / 'build.py')], env={**os.environ, 'GAME': '1'}, check=True)

with sync_playwright() as p:
    b = p.chromium.launch(channel='chrome'); g = b.new_page(viewport={'width': 1920, 'height': 1080}); errors = []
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
    if ONLY is None:
        shutil.rmtree(art, ignore_errors=True)
    art.mkdir(parents=True, exist_ok=True)
    made = {}
    for i, line in enumerate(lines):
        if ONLY is not None and i > ONLY: break
        g.evaluate(f'show({i})')
        if line['map'] in ('region', 'battle'):
            frames = []
            for _ in range(int(3.6 * FPS)):
                g.clock.run_for(1000 // FPS)
                g.evaluate("k=>{for(const e of document.getElementById(k).contentDocument.querySelectorAll('text'))"
                           "if(e.textContent==='Rạch Giá')e.style.display='none'}", line['map'])    # no line needs it, and it crowds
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
            if hits: print('line', i + 1, 'names overlap:', hits)
            if ONLY == i:
                save(frames[-1], here / 'build/try.jpg', MAP)
            elif ONLY is None:
                small = [Image.open(io.BytesIO(f)).convert('RGB').resize(MAP, Image.LANCZOS) for f in frames]
                while len(small) > 1 and small[-1].tobytes() == small[-2].tobytes(): small.pop()   # hold the last frame
                for n, im in enumerate(small, 1): im.save(art / f'm{i + 1:02d}_{n:03d}.jpg', quality=80)
                line['clip'], line['frames'] = f'm{i + 1:02d}', len(small)
        else:
            line['when'] = 'Spring 1784' if line['map'] == 'court' else 'Hà Tiên, 1785'
    b.close()
assert not errors, errors
if ONLY is not None:
    sys.exit(print('wrote build/try.jpg'))

pictures = {'court': (film(here / 'court.mp4', 'court'), True),
            'picture': (film(here.parent / 'hatien_film/hatien.mp4', 'walk'), True)}      # they walk across again
q = lambda s: '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'
rows = []
for line in lines:
    if line['map'] in pictures:
        clip = 'court' if line['map'] == 'court' else 'walk'
        frames, loop = pictures[line['map']]
    else:
        clip, frames, loop = line['clip'], line['frames'], False
    rows.append(f"    {{ clip = {q(clip)}, frames = {frames}, loop = {str(loop).lower()}, when = {q(line['when'])}, "
                f"who = {q(line['who'])},\n      text = {q(line['text'])} }},")
lua.parent.mkdir(parents=True, exist_ok=True)
lua.write_text('-- Written by Tools/Drafts/hatien_dialog/export_game.py from Documents/Design/hatien-dialog.md. Do not edit here.\n'
               f'return {{\n    fps = {FPS},\n' + '\n'.join(rows) + '\n}\n')
print('wrote', len(rows), 'lines,', len(list(art.glob('*.jpg'))), 'frames')
