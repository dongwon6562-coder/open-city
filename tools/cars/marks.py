"""번호판 글자와 차에 적는 낱말 그림(assets/cars/marks.png). 글꼴은 DejaVu(자유 이용)"""
from PIL import Image, ImageDraw, ImageFont
import glob
F = [f for f in glob.glob("/usr/share/fonts/**/DejaVuSans-Bold.ttf", recursive=True)][0]; W, H = 1024, 384; im = Image.new("L", (W, H), 0); d = ImageDraw.Draw(im)
def put(t, x, y, w, h, m=.10):
    f = ImageFont.truetype(F, 200); b = f.getbbox(t); g = Image.new("L", (b[2] - b[0], b[3] - b[1]), 0); ImageDraw.Draw(g).text((-b[0], -b[1]), t, 255, f); mx, my = int(h * m), int(h * m); im.paste(g.resize((w - mx * 2, h - my * 2), Image.LANCZOS), (x + mx, y + my))
for i, c in enumerate("0123456789ABCDEFHJKLMNPRSTUVWXYZ"): put(c, i % 16 * 64, i // 16 * 64, 64, 64, .14)
put("POLICE", 0, 128, 640, 128); put("TAXI", 640, 128, 384, 128); put("OXBOW", 0, 256, 512, 128); put("ARMORED", 512, 256, 512, 128); im.save("assets/cars/marks.png")
