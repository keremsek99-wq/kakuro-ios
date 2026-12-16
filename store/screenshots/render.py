import asyncio, os, sys
HERE=os.path.dirname(os.path.abspath(__file__))
from playwright.async_api import async_playwright
H=651.8182
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path=os.environ.get('CHROME','/usr/bin/google-chrome'))
        pg=await b.new_page(viewport={'width':1980,'height':720},device_scale_factor=4)
        await pg.goto('file://'+os.path.join(HERE,'prod.html'))
        await pg.evaluate('document.fonts.ready')
        await pg.wait_for_timeout(500)
        for i in range(6):
            await pg.screenshot(path=os.path.join(HERE,'out',f'OttosCounter_6.9_{i+1:02d}.png'),clip={'x':330*i,'y':0,'width':330,'height':717})
        await b.close()
asyncio.run(main())
