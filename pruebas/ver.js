// Mira las poses en la PC, con las mismas mallas y el mismo esqueleto que usa la app, en Chrome con WebGL:
//   python3 herramientas/judoca.py /tmp/piezas.json && node pruebas/ver.js /tmp/hoja.png 6 320 260 - ogoshi uchimata
// Argumentos: imagen, columnas, ancho y alto de cada cuadro, cámara (giro,altura,distancia, o "-" para la de la técnica) y técnicas.
// id@fase muestra esa fase en 6 momentos (o en N, con N=12 adelante); id solo, todos los cuadros clave; id~, el final de cada fase; id!, el final de la segunda. Necesita playwright.
const fs = require('fs'), path = require('path'), { chromium } = require('playwright')
const d = path.join(__dirname, '..'), js = f => fs.readFileSync(path.join(d, f), 'utf8').replace(/^\.(pragma|import).*$/mg, '')
const [sal, cols, W, H, cam, ...ids] = process.argv.slice(2)
const pag = `<meta charset="utf-8"><body style="margin:0;background:#000"><canvas id=c></canvas><script>
const PZ=${fs.readFileSync('/tmp/piezas.json')};
const E=(()=>{${js('esqueleto.js')};return {contacto,guardar,quieta,cuadro,dura,recorrido,punto,cuaternion,lugar}})();
const M=((Esq)=>{${js('movimientos.js')};return {fases3D,CAMARA,PIEZAS,camara,pon:a=>{ajustes=a}}})(E);
const AJ=(()=>{${fs.existsSync(path.join(d,'ajustes.js'))?js('ajustes.js'):'var A=null'};return A})();M.pon(AJ);const CO=(()=>{${js('contactos.js')};return K})();const ids=${JSON.stringify(ids)},cols=${cols},W=${W},H=${H},cam=${JSON.stringify(cam)};
const L=[];ids.forEach(s=>{const solo=s.endsWith('!'),fin=s.endsWith('~')||solo;const [id,f]=s.replace(/[~!]/,'').split('@');const F=M.fases3D(id);F.forEach((K,i)=>K.f=i);
 if(f!==undefined){const K=F[+f],T=E.dura(K.c);const N=+(location.hash.slice(1)||6),mem={};let hecho=-1;for(let i=0;i<N;i++){const h=Math.round(T*60*i/(N-1));let S;while(hecho<h)S=E.cuadro(K.c,++hecho/60,mem);L.push([id,S,K,id+' f'+f+' '+(h/60).toFixed(2)+'s'])}}
 else F.forEach((K,n)=>(!solo||n===1)&&K.c.forEach((q,i)=>{if(fin?i===K.c.length-1:(i||!n)){E.cuadro(K.c,0);const m={};L.push([id,E.cuadro(K.c,q.va+(i&&q.h>.2?.2:0)),K,id+' '+n+'.'+i])}}))});
const rows=Math.ceil(L.length/cols),c=document.getElementById('c');c.width=cols*W;c.height=rows*H;
const g=c.getContext('webgl',{preserveDrawingBuffer:true,antialias:true});g.getExtension('OES_element_index_uint');
const sh=(t,s)=>{const x=g.createShader(t);g.shaderSource(x,s);g.compileShader(x);if(!g.getShaderParameter(x,g.COMPILE_STATUS))throw g.getShaderInfoLog(x);return x};
const p=g.createProgram();g.attachShader(p,sh(g.VERTEX_SHADER,'attribute vec3 a,n;uniform mat4 m,v;varying vec3 N;void main(){N=mat3(m)*n;gl_Position=v*m*vec4(a,1.);}'));
g.attachShader(p,sh(g.FRAGMENT_SHADER,'precision mediump float;varying vec3 N;uniform vec3 k,L1,L2;uniform float e,o;void main(){vec3 q=normalize(N);if(!gl_FrontFacing)q=-q;float l=.30+.75*max(0.,dot(q,L1))+.18*max(0.,dot(q,L2));gl_FragColor=vec4(k*mix(l,1.,e),o);}'));
g.linkProgram(p);g.useProgram(p);const u=n=>g.getUniformLocation(p,n),A=g.getAttribLocation(p,'a'),Nn=g.getAttribLocation(p,'n');g.enableVertexAttribArray(A);g.enableVertexAttribArray(Nn);
const bufs={};for(const n in PZ){const b=(t,x)=>{const y=g.createBuffer();g.bindBuffer(t,y);g.bufferData(t,x,g.STATIC_DRAW);return y};bufs[n]=[b(g.ARRAY_BUFFER,new Float32Array(PZ[n].p)),b(g.ARRAY_BUFFER,new Float32Array(PZ[n].n)),b(g.ELEMENT_ARRAY_BUFFER,new Uint16Array(PZ[n].f)),PZ[n].f.length]}
const hex=s=>[1,3,5].map(i=>parseInt(s.substr(i,2),16)/255);
const mul=(a,b)=>{const r=[];for(let i=0;i<4;i++)for(let j=0;j<4;j++){let s=0;for(let k=0;k<4;k++)s+=a[k*4+j]*b[i*4+k];r.push(s)}return r};
const pinta=(n,h,k,e=0)=>{const b=bufs[n],R=h.R,q=h.p;g.uniformMatrix4fv(u('m'),false,[...R[0],0,...R[1],0,...R[2],0,...q,1]);g.uniform3fv(u('k'),hex(k));g.uniform1f(u('e'),e);g.bindBuffer(g.ARRAY_BUFFER,b[0]);g.vertexAttribPointer(A,3,g.FLOAT,false,0,0);g.bindBuffer(g.ARRAY_BUFFER,b[1]);g.vertexAttribPointer(Nn,3,g.FLOAT,false,0,0);g.bindBuffer(g.ELEMENT_ARRAY_BUFFER,b[2]);g.drawElements(g.TRIANGLES,b[3],g.UNSIGNED_SHORT,0)};
{const b=(t,x)=>{const y=g.createBuffer();g.bindBuffer(t,y);g.bufferData(t,x,g.STATIC_DRAW);return y};const q=[],n=[],f=[];for(let i=-3;i<=3;i++)for(let j=-3;j<=3;j++){const o=q.length/3,s=24.4;q.push(i*50-s,0,j*50-s,i*50+s,0,j*50-s,i*50+s,0,j*50+s,i*50-s,0,j*50+s);for(let k=0;k<4;k++)n.push(0,1,0);f.push(o,o+2,o+1,o,o+3,o+2)}bufs.piso=[b(g.ARRAY_BUFFER,new Float32Array(q)),b(g.ARRAY_BUFFER,new Float32Array(n)),b(g.ELEMENT_ARRAY_BUFFER,new Uint16Array(f)),f.length]}
{const q=[],f=[],N=24;for(let i=0;i<=N;i++)for(let j=0;j<=N;j++){const a=Math.PI*i/N,b=2*Math.PI*j/N;q.push(Math.sin(a)*Math.cos(b),Math.cos(a),Math.sin(a)*Math.sin(b))}for(let i=0;i<N;i++)for(let j=0;j<N;j++){const a=i*(N+1)+j;f.push(a,a+1,a+N+1,a+1,a+N+2,a+N+1)}const b=(t,x)=>{const y=g.createBuffer();g.bindBuffer(t,y);g.bufferData(t,x,g.STATIC_DRAW);return y};bufs.bola=[b(g.ARRAY_BUFFER,new Float32Array(q)),b(g.ARRAY_BUFFER,new Float32Array(q)),b(g.ELEMENT_ARRAY_BUFFER,new Uint16Array(f)),f.length]}
g.uniform1f(u('o'),1);g.enable(g.DEPTH_TEST);g.enable(g.SCISSOR_TEST);const lab=[];const fallas=[];
L.forEach(([id,S,K,nom],i)=>{const x=(i%cols)*W,y=(rows-1-Math.floor(i/cols))*H;g.viewport(x,y,W,H);g.scissor(x,y,W,H);g.clearColor(.02,.02,.03,1);g.clear(16640);
 const C=M.camara(id).slice();if(cam!=='-')cam.split(',').forEach((q,k)=>{if(q!=='')C[k]=+q});{const c=['t','u'].filter(q=>S[q]).map(q=>S[q].pelvis.p);const y=C[3];C[3]=c.reduce((a,b)=>a+b[0],0)/c.length;C[4]=y;C[5]=c.reduce((a,b)=>a+b[2],0)/c.length}
 const a=C[0]*Math.PI/180,b=C[1]*Math.PI/180,z=[Math.sin(a)*Math.cos(b),Math.sin(b),Math.cos(a)*Math.cos(b)],xx=[Math.cos(a),0,-Math.sin(a)],yy=[z[1]*xx[2]-z[2]*xx[1],z[2]*xx[0]-z[0]*xx[2],z[0]*xx[1]-z[1]*xx[0]],T=[C[3],C[4],C[5]],o=T.map((t,k)=>t+z[k]*C[2]);
 const dt=(p,q)=>p[0]*q[0]+p[1]*q[1]+p[2]*q[2];const V=[xx[0],yy[0],z[0],0,xx[1],yy[1],z[1],0,xx[2],yy[2],z[2],0,-dt(xx,o),-dt(yy,o),-dt(z,o),1];
 const f=1/Math.tan(17*Math.PI/180),n=20,r=1500;g.uniformMatrix4fv(u('v'),false,mul([f*H/W,0,0,0,0,f,0,0,0,0,(r+n)/(n-r),-1,0,0,2*r*n/(n-r),0],V));
 const lz=(q,w)=>{const r=[0,1,2].map(k=>xx[k]*w[0]+(k===1?w[1]:0)+Math.sin(a)*(k===0)*w[2]+Math.cos(a)*(k===2)*w[2]),n=Math.hypot(...r);g.uniform3fv(u(q),r.map(t=>t/n))};lz('L1',[.45,.75,.6]);lz('L2',[-.8,.2,.4]);
 const I=[[1,0,0],[0,1,0],[0,0,1]];pinta('piso',{p:[0,0,0],R:I},'#17694a');
 const col={t:{gi:'#f2f2ee',solapa:'#d3171e',cinto:'#17171a',piel:'#eab48c',pelo:'#3a2416',cara:'#2a1810',ojo:'#ffffff'},u:{gi:'#3f82ff',solapa:'#d3171e',cinto:'#ff8c1a',piel:'#eab48c',pelo:'#17120f',cara:'#2a1810',ojo:'#ffffff'}};
 for(const q of ['t','u'])if(S[q])M.PIEZAS.forEach(([h,m,mat,ab])=>{if(ab===undefined||ab===(S[q][h].a>.5?1:0))pinta(m,S[q][h],col[q][mat])});
 {const V=E.guardar(S);g.disable(g.DEPTH_TEST);g.enable(g.BLEND);g.enable(g.CULL_FACE);g.blendFunc(g.SRC_ALPHA,g.ONE_MINUS_SRC_ALPHA);(CO[id][K.f]||[]).forEach(n=>{const q=E.contacto(V,n);if(!q||q.f<.03)return;const t=q.tipo,r=[0,5,7,11.5][t]*(.55+.45*q.f);const R=x=>[[x,0,0],[0,x,0],[0,0,x]];g.uniform1f(u('o'),q.f*[0,.3,.42,.55][t]);pinta('bola',{p:q.p,R:R(r)},'#ff1a10',.4);if(t===3){g.uniform1f(u('o'),q.f*.6);pinta('bola',{p:q.p,R:R(r*.55)},'#ff4030',1)}});g.uniform1f(u('o'),1);g.disable(g.BLEND);g.disable(g.CULL_FACE);g.enable(g.DEPTH_TEST)}
 S.fallas.forEach(q=>fallas.push(nom+': '+q[0]+' '+q[1]+' '+q[2].toFixed(1)));lab.push('<div style="position:absolute;color:#fff;font:13px sans-serif;left:'+(x+4)+'px;top:'+(Math.floor(i/cols)*H+3)+'px">'+nom+'</div>')});
document.body.insertAdjacentHTML('beforeend',lab.join(''));window.res=[c.width,c.height,fallas]
</script>`
;(async () => {
    fs.writeFileSync('/tmp/ver.html', pag)
    const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] })
    const p = await b.newPage(); p.on('pageerror', e => console.log('ERROR', e.message)); p.on('console', m => m.type() === 'error' && console.log(m.text()))
    await p.goto('file:///tmp/ver.html#' + (process.env.N || 6)); const r = await p.evaluate(() => window.res)
    if (r) { await p.setViewportSize({ width: r[0], height: r[1] }); await p.screenshot({ path: sal }); console.log(r[2].join('\n')) }
    await b.close()
})()
