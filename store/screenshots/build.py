import os, re, sys
from PIL import Image, ImageFilter
HERE=os.path.dirname(os.path.abspath(__file__))
ids={"629568c3cbeca03d08c22f2f3dec8432":"home.png","cbb8f2c09e623136fabd63ba2980d821":"level-selected.png","f8cdcb9892d622fac7a715efc560e7fe":"level-intro.png",
"a15a267ea8481eb7f48eed326ced2212":"daily.png","ad4c7d0a595cd953ffa22dc6f4e3e754":"regulars.png","a718f7eef89277f81f6eb21b100e5209":"level-hard.png",
"08ce43a298363b6481c4b357a899c350":"otto-cheer.svg","137c9b9d5a667229af781511bab335f6":"otto-smile.svg","e399727b3e13631f10643d133ca2ead2":"pip.svg",
"f88d03004957e3c9b3bbf6a800fc42db":"mabel.svg","118700adff7c9d3f61ba628be025d14f":"bruno.svg","c837d07f0e039d9dd05c17a0cc99e0f8":"juno.svg",
"d886837b2f1d2e1485cf6f063663ac83":"tiko.svg","c78f80ee65ab2540d683b8f2166c4aa3":"felix.svg"}
src=open(os.path.join(HERE,'panels.dc.html')).read()
style=re.search(r'<style>(.*?)</style>',src,re.S).group(1).replace('{{','{').replace('}}','}')
body=src.split('<div style="position: absolute; left: 40px; top: 40px; width: 1800px; height: 650px; border-radius: 24px; overflow: hidden; background: #BFE6F2">',1)[1]
body=body.split('<div class="cut"',1)[0]
for k,v in ids.items(): body=body.replace('/_blob/'+k,'build/'+v)
assert '/_blob/' not in body
fonts="""@font-face{font-family:'Baloo 2';font-weight:800;src:url(fonts/baloo-2-latin-800-normal.woff2)}
@font-face{font-family:Nunito;font-weight:800;src:url(fonts/nunito-latin-800-normal.woff2)}
@font-face{font-family:Nunito;font-weight:900;src:url(fonts/nunito-latin-900-normal.woff2)}"""
html=f"""<!doctype html><html><head><meta charset="utf-8"><style>{fonts}{style}
html,body{{margin:0;background:#BFE6F2}}</style></head><body>
<div id="scene" style="zoom: 1.1; position: relative; width: 1800px; height: 651.82px; overflow: hidden; background: #BFE6F2">{body}</div></body></html>"""
open(os.path.join(HERE,'prod.html'),'w').write(html)
print(len(html))

# Screens: full-size simulator shots if given (a folder with the CI names), else the bundled 644 px ones, upscaled.
os.makedirs(os.path.join(HERE,'build'),exist_ok=True)
ci={'home':'02-home','level-selected':'13-level-selected','level-intro':'03-level-intro','daily':'07-daily','regulars':'20-regulars','level-hard':'05-level-medium'}
full=sys.argv[1] if len(sys.argv)>1 else None
for f in os.listdir(os.path.join(HERE,'img')):
    src=os.path.join(HERE,'img',f); dst=os.path.join(HERE,'build',f)
    stem=f.rsplit('.',1)[0]
    if f.endswith('.png'):
        if full and os.path.exists(os.path.join(full,ci[stem]+'.png')):
            Image.open(os.path.join(full,ci[stem]+'.png')).convert('RGB').save(dst)
        else:
            im=Image.open(src).convert('RGB')
            im=im.resize((im.width*2,im.height*2),Image.LANCZOS).filter(ImageFilter.UnsharpMask(radius=1.6,percent=60,threshold=2))
            im.save(dst)
    else:
        open(dst,'wb').write(open(src,'rb').read())
