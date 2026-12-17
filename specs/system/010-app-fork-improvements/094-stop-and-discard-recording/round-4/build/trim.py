"""Trims a rendered frame to its content plus a 28 px margin, cutting the empty page below."""
import sys
from PIL import Image, ImageChops

path = sys.argv[1]
img = Image.open(path).convert("RGB")
bg = Image.new("RGB", img.size, img.getpixel((2, img.height - 2)))
box = ImageChops.difference(img, bg).getbbox()
if box:
    img.crop((0, 0, img.width, min(img.height, box[3] + 28))).save(path)
print(path.rsplit("/", 1)[-1], img.width, box[3] + 28 if box else img.height)
