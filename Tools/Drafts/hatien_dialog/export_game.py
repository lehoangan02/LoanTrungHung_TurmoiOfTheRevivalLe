#!/usr/bin/env python3
"""Puts the story into the game: videos in Resources/Images/levels/hatien_story and Game/Levels/HaTienStory/Lines.lua.
Run after build.py:  uv run --with playwright --with shapely --with imageio-ffmpeg python export_game.py   (needs Chrome)
LÖVE plays only Ogg Theora; imageio-ffmpeg's ffmpeg can write it. hd/ is 1920x1080, small/ is for the 240x240 screen.
The maps are photographed from a build of the player page made for the game, with their names set large.
The game's videos are replaced only when every one is made and no map name overlaps or blinks and no boat touches land
(--anyway ships them regardless). Only one export runs at a time: the folder is shared between sessions.
A video is encoded again only when its pictures changed; the others come from build/cache."""
import base64, datetime, fcntl, hashlib, os, pathlib, re, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
import imageio_ffmpeg
from playwright.sync_api import sync_playwright
here = pathlib.Path(__file__).parent.resolve(); root = here.parents[2]
art = root / 'Resources/Images/levels/hatien_story'; lua = root / 'Game/Levels/HaTienStory/Lines.lua'
FPS = 10                                                       # of the maps; the films keep their own 30
STEP = 147                                                     # ms of page time per map frame: how fast the armies move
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

def blinking(seen, say=None, life=None, back=False):
    """Names that go and come back (or come and go). Pass the same `life` again to follow them from line to line;
    a line that says a name (`say`) starts that name over."""
    life = {} if life is None else life
    if say:
        for key in [k for k in life if re.search(rf'(?<!\w){re.escape(k[0])}(?!\w)', say)]: del life[key]
    for frame in seen:
        n = {}
        for text, _, on in frame:
            n[text] = n.get(text, 0) + 1
            past = life.setdefault((text, n[text]), [on])
            if past[-1] != on: past.append(on)
    if back:                                  # only a name that was there, left, and returned
        return [text for (text, _), past in life.items() if True in past and past[past.index(True):].count(True) > 1]
    return [text for (text, _), past in life.items() if len(past) > 2]

# the page shows nothing but the map, 16:9, with big names
PAGE_CSS = 'iframe{width:960px!important;height:540px!important;transition:none!important}#head,#box,.key{display:none!important}'
MAP_CSS = ('#map text{font-size:31px!important}#map .u{font-size:30px!important}#map .isle{font-size:24px!important}'
           '#uni rect{stroke-width:5px!important}')

# where on a map any part of a boat (with a little room round it) is over land
AGROUND = r"""k=>{const d=document.getElementById(k).contentDocument,svg=d.getElementById('map'),T=[...d.querySelectorAll('#terrain > *')].reverse(),
  paint=e=>e.getAttribute(e.getAttribute('fill')==='none'?'stroke':'fill'),
  wet=p=>{const e=T.find(e=>e.getAttribute('fill')==='none'?e.isPointInStroke(p):e.isPointInFill(p));return !!e&&/water|deep/.test(paint(e))};
  return [...d.querySelectorAll('#uni path[d^="M-11,-4.5"]')].filter(b=>{const m=b.transform.baseVal.consolidate().matrix;
    return [[-13,-6],[-3,-7],[5,-6],[16,0],[5,6],[-3,7],[-13,6]].some(([x,y])=>{const p=svg.createSVGPoint();p.x=x;p.y=y;return !wet(p.matrixTransform(m))})})
    .map(b=>{const m=b.transform.baseVal.consolidate().matrix;return [Math.round(m.e),Math.round(m.f)]})}"""

cache, used, jobs = here / 'build/cache', set(), []
pool = ThreadPoolExecutor(os.cpu_count())                      # each encoder uses one core, so run one per core

def encode_one(out, args, key):
    hit = cache / f'{key}.ogv'
    if not hit.exists():
        part = cache / f'{key}.{out.parent.name}-{out.stem}.part.ogv'   # own name: two lines can have the same pictures
        subprocess.run([*args, str(part)], check=True); part.replace(hit)
    shutil.copyfile(hit, out)

def encode(name, inputs, *source, gop=300):
    """Queues both sizes of one video. `inputs` are the bytes of the pictures or film it is made from."""
    cache.mkdir(parents=True, exist_ok=True)
    seen = hashlib.sha256()
    for data in inputs: seen.update(hashlib.sha256(data).digest())
    for folder, (w, h) in SIZES.items():
        (new / folder).mkdir(parents=True, exist_ok=True)
        options = ['-vf', f'scale={w}:{h}:flags=lanczos', '-an', '-c:v', 'libtheora', '-q:v', '6', '-g', str(gop), '-pix_fmt', 'yuv420p']
        key = hashlib.sha256(repr((imageio_ffmpeg.get_ffmpeg_version(), options, seen.hexdigest())).encode()).hexdigest()[:32]
        used.add(f'{key}.ogv')
        jobs.append(pool.submit(encode_one, new / folder / f'{name}.ogv',
                                [imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-v', 'error', *source, *options], key))

def coarse(drawing):
    """A map's drawing with its numbers to a tenth: easing leaves differences far below a pixel from run to run."""
    return re.sub(r'-?\d+\.\d+(?:e-?\d+)?', lambda m: f'{float(m[0]) + 0:.1f}', drawing).replace('-0.0', '0.0').encode()

subprocess.run([sys.executable, str(here / 'build.py')], env={**os.environ, 'GAME': '1'}, check=True)

with sync_playwright() as p:
    b = p.chromium.launch(channel='chrome'); errors = []
    g = b.new_page(viewport={'width': 1920, 'height': 1080}, device_scale_factor=2)    # a 960x540 map gives 1920x1080
    g.on('pageerror', lambda e: errors.append(str(e)))
    g.clock.install(time=datetime.datetime(2000, 1, 1))
    g.clock.pause_at(datetime.datetime(2000, 1, 2))                # from the start, the page's time only moves when we move it
    g.goto((here / 'build/game.html').as_uri())
    g.wait_for_function("document.getElementById('region').contentDocument?.getElementById('map')")
    g.wait_for_function("document.getElementById('battle').contentDocument?.getElementById('map')")
    g.add_style_tag(content=PAGE_CSS)
    for k in ('region', 'battle'):
        g.evaluate("([k,css])=>{const d=document.getElementById(k).contentDocument,s=d.createElement('style');"
                   "s.textContent=css;d.body.appendChild(s)}", [k, MAP_CSS])
    g.evaluate("const s=$('stage');s.style.transform='none';s.style.left='0';s.style.top='0';onresize=null")
    lines = g.evaluate('LINES')
    g.clock.run_for(16000 - int(g.evaluate('performance.now()')))  # start every run on the same animation frame
    cdp = g.context.new_cdp_session(g)
    def shot():
        return base64.b64decode(cdp.send('Page.captureScreenshot', {
            'format': 'png', 'optimizeForSpeed': True, 'clip': {'x': 0, 'y': 0, 'width': 960, 'height': 540, 'scale': 1}})['data'])
    style = (b.version + PAGE_CSS).encode()                        # what else decides how a map looks
    shutil.rmtree(new, ignore_errors=True)
    tmp = tempfile.TemporaryDirectory()
    made, lives, back = {}, {'region': {}, 'battle': {}}, set()      # each map's names, followed from line to line
    for i, line in enumerate(lines):
        if ONLY is not None and i > ONLY: break
        print(f'line {i + 1} of {len(lines)}', flush=True)
        g.evaluate(f'show({i})')
        if line['map'] in ('region', 'battle'):
            frames, states, seen, dry = [], [], [], []
            for _ in range(int(3.6 * FPS)):
                g.clock.run_for(STEP)
                seen.append(g.evaluate("""k=>[...document.getElementById(k).contentDocument.querySelectorAll('#lab text')]
                    .map(e=>[e.textContent,+e.getAttribute('x'),+getComputedStyle(e).opacity>0.5])""", line['map']))
                dry += g.evaluate(AGROUND, line['map'])
                if ONLY is None or i == ONLY:
                    picture = g.evaluate("k=>document.getElementById(k).contentDocument.documentElement.outerHTML", line['map'])
                    frames.append(frames[-1] if states and picture == states[-1] else shot())        # nothing moved, same frame
                    states.append(picture)
            line['when'] = g.evaluate("$('when').textContent")
            if dry: problems.append(f'line {i + 1} boats on land, {len(dry)} times, e.g. {dry[0]} and {dry[-1]}')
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
            back.update(f'{line["map"]} map, line {i + 1}: {n} comes back' for n in blinking(seen, line['text'], lives[line['map']], True))
            if ONLY == i:
                (here / 'build/try.png').write_bytes(frames[-1])
            elif ONLY is None:
                while len(frames) > FPS and frames[-1] == frames[-2]: frames.pop()    # stops on the last picture; a shorter video draws black
                line['clip'] = f'm{i + 1:02d}'
                folder = pathlib.Path(tmp.name) / line['clip']; folder.mkdir()
                for n, png in enumerate(frames): (folder / f'{n:03d}.png').write_bytes(png)
                encode(line['clip'], [style, *(coarse(x) for x in states[:len(frames)])], '-framerate', str(FPS), '-i', f'{folder}/%03d.png', gop=5)   # a still map with one stored picture draws black
        else:
            line['when'] = 'Spring 1784' if line['map'] == 'court' else 'Hà Tiên, 1785'
    b.close()
problems.extend(sorted(back))
assert not errors, errors
if problems: print(*problems, sep='\n')
if ONLY is not None:
    sys.exit(print('wrote build/try.png'))
if problems and not ANYWAY:
    sys.exit('the game is unchanged: fix the names above, or run again with --anyway')

print('court and walk', flush=True)
for name, film in (('court', here / 'court.mp4'), ('walk', here.parent / 'hatien_film/hatien.mp4')):
    encode(name, [film.read_bytes()], '-i', str(film))
for job in jobs: job.result()                                  # raises if an encoder failed
for old in cache.iterdir():
    if old.name not in used: old.unlink()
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
