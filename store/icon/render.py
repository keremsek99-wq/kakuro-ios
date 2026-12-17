"""Renders the app icon (direction A, Otto up close) to Kakuro/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png."""
import asyncio, os
from playwright.async_api import async_playwright
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "Kakuro", "Assets.xcassets", "AppIcon.appiconset", "AppIcon-1024.png")

async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path=os.environ.get("CHROME", "/usr/bin/google-chrome"))
        pg = await b.new_page(viewport={"width": 256, "height": 256}, device_scale_factor=4)
        await pg.goto("file://" + os.path.join(HERE, "icon.html"))
        await pg.wait_for_timeout(300)
        tmp = os.path.join(HERE, "icon-tmp.png")
        await pg.screenshot(path=tmp, clip={"x": 0, "y": 0, "width": 256, "height": 256})
        await b.close()
    # App Store icons must be opaque RGB.
    Image.open(tmp).convert("RGB").save(OUT)
    os.remove(tmp)

asyncio.run(main())
