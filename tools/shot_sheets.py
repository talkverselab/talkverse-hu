import sys, glob, os
from PIL import Image, ImageDraw, ImageFont
d = sys.argv[1]
fs = sorted(f for f in glob.glob(os.path.join(d, '*.jpg')) if not os.path.basename(f).startswith('sheet_'))
font = ImageFont.truetype('/System/Library/Fonts/HelveticaNeue.ttc', 34)
groups = [fs[i:i+10] for i in range(0, len(fs), 10)]
for gi, g in enumerate(groups, 1):
    cols, rows = 5, (len(g) + 4) // 5
    tw = 460; ims = []
    for f in g:
        im = Image.open(f); im.thumbnail((tw, 2000)); ims.append((f, im))
    th = max(im.height for _, im in ims)
    W, H = cols * (tw + 10) + 10, rows * (th + 60) + 10
    sh = Image.new('RGB', (W, H), 'white'); dr = ImageDraw.Draw(sh)
    for i, (f, im) in enumerate(ims):
        x = 10 + (i % cols) * (tw + 10); y = 10 + (i // cols) * (th + 60)
        dr.text((x, y), os.path.basename(f).split('_')[0], fill='black', font=font)
        sh.paste(im, (x, y + 50))
    sh.thumbnail((2400, 2400))
    sh.save(os.path.join(d, f'sheet_{gi}.jpg'), quality=80)
    print(f'sheet_{gi}', len(g), sh.size)
