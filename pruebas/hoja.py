# python3 pruebas/hoja.py id1 id2 ...   (o "todas"): dibuja las posiciones en /tmp/hoja.png con Chrome, para mirarlas
import re,sys,subprocess,os
d=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
js=lambda f: re.sub(r'^\.pragma.*$','',open(f'{d}/{f}',encoding='utf8').read(),flags=re.M)
W,H=360,240
h=f'''<body style="margin:0;background:#000;color:#fff;font:14px sans-serif"><script>{js("figura.js")}\n{js("poses.js")}
const ids={sys.argv[1:]!r}; const L=ids[0]=="todas"?Object.keys(P):ids[0].includes(":")?Object.keys(P).slice(...ids[0].split(":").map(Number)):ids
let html=""; L.forEach(i=>P[i].forEach((e,n)=>html+=`<div style="display:inline-block;width:{W}px;margin:1px"><canvas id="${{i}}_${{n}}" width={W} height={H}></canvas><div>${{i}} ${{n+1}}</div></div>`))
document.body.innerHTML=html
L.forEach(i=>P[i].forEach((e,n)=>dibujar(document.getElementById(i+"_"+n).getContext("2d"),resolver(e),{W},{H},"#ffd400")))
document.title=L.length</script></body>'''
open('/tmp/hoja.html','w').write(h)
filas=int(os.environ.get('FILAS','6'))
subprocess.run(['google-chrome','--headless','--no-sandbox','--disable-gpu','--hide-scrollbars',f'--window-size={int(os.environ.get("COLS","6"))*(W+6)},{filas*(H+24)}','--screenshot=/tmp/hoja.png','/tmp/hoja.html'],stderr=subprocess.DEVNULL)
