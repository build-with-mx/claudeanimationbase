"""Etapa 5: visualización realista (ilustración, no fotografía ni 3D) de HUELLA v2.
Vista de la prenda extendida sobre una superficie. Uso: python3 render_huella.py <salida.html>
"""
import sys, math, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import conceptos_camiseta as cc
from conceptos_camiseta import X, S, BASE
P=dict(BASE,largo=74,largo_esp=75,manga=26.5,rib=2.4)
COL=dict(base="#39383a",dark='#1c1b1d',seam='#6a686a',st='#565456',rib='#39383a',inside='#222123')

DEFS='''<defs>
<filter id="org" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency=".018" numOctaves="2" seed="7"/><feDisplacementMap in="SourceGraphic" scale="5" xChannelSelector="R" yChannelSelector="G"/></filter>
<filter id="mot" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".011 .016" numOctaves="4" seed="3"/><feColorMatrix values="1.9 0 0 0 -.45  1.9 0 0 0 -.45  1.9 0 0 0 -.45  0 0 0 0 1"/></filter>
<filter id="gra" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="1.1" numOctaves="2" seed="11"/><feColorMatrix values="1.5 0 0 0 -.25  1.5 0 0 0 -.25  1.5 0 0 0 -.25  0 0 0 0 1"/></filter>
<filter id="wr" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".005 .011" numOctaves="3" seed="21"/><feGaussianBlur stdDeviation="5"/><feDiffuseLighting surfaceScale="7" diffuseConstant="1.05" lighting-color="#fff"><feDistantLight azimuth="235" elevation="62"/></feDiffuseLighting></filter>
<filter id="b1"><feGaussianBlur stdDeviation=".7"/></filter><filter id="b3"><feGaussianBlur stdDeviation="3"/></filter><filter id="b9" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="9"/></filter>
<pattern id="knit" width=".62" height="4" patternUnits="userSpaceOnUse"><rect width=".2" height="4" fill="#000" opacity=".28"/><rect x=".34" width=".12" height="4" fill="#fff" opacity=".1"/></pattern>
</defs>'''

def render(pre,back):
    p=P; d,g=cc.outline(p,back); a=g['a']; hx,hy=X(g['h'][0]),X(g['h'][1]); nw=g['nw']; rib=p['rib']; drop=g['drop']
    R='x="-340" y="-70" width="680" height="580"'
    o=f'<clipPath id="{pre}c"><path d="{d}"/></clipPath>'
    o+=f'<path d="{d}" fill="#000" opacity=".42" filter="url(#b9)" transform="translate(7,11)"/>'
    o+=f'<g filter="url(#org)">'
    if not back:  # interior de la espalda visto por el cuello
        o+=f'<path d="M{-X(nw):.1f},0 Q0,{X(2.2*1.9):.1f} {X(nw):.1f},0 Q0,{X(drop*1.9):.1f} {-X(nw):.1f},0 Z" fill="{COL["inside"]}"/>'
        o+=f'<path d="M{-X(nw):.1f},1 Q0,{X(2.2*1.9)+5:.1f} {X(nw):.1f},1" fill="none" stroke="{COL["rib"]}" stroke-width="7"/>'
    o+=f'<g clip-path="url(#{pre}c)"><path d="{d}" fill="{COL["base"]}"/>'
    # sombras de tono original
    dk=f'<path d="M-400,{hy-X(3.5):.1f} Q0,{hy-X(3.5)+X(1.2):.1f} 400,{hy-X(3.5):.1f} L400,{hy+30} L-400,{hy+30} Z"/>'
    cre=f'<path d="M{-hx:.1f},{hy-X(3.5):.1f} Q0,{hy-X(3.5)+X(1.2):.1f} {hx:.1f},{hy-X(3.5):.1f}"/>'
    sti=f'<path d="M{-hx:.1f},{hy-X(.7):.1f} Q0,{hy-X(.7)+X(1.2):.1f} {hx:.1f},{hy-X(.7):.1f}"/>'
    seam=''
    for sgn in (1,-1):
        tx,ty=sgn*X(g['t'][0]),X(g['t'][1]); bx,by=sgn*X(g['b'][0]),X(g['b'][1])
        ox,oy=-sgn*2.8*S*math.cos(a),-2.8*S*math.sin(a)
        dk+=f'<path d="M{tx:.1f},{ty:.1f} L{bx:.1f},{by:.1f} L{bx+ox:.1f},{by+oy:.1f} L{tx+ox:.1f},{ty+oy:.1f} Z"/>'
        cre+=f'<path d="M{tx+ox:.1f},{ty+oy:.1f} L{bx+ox:.1f},{by+oy:.1f}"/>'
        o2x,o2y=-sgn*.7*S*math.cos(a),-.7*S*math.sin(a)
        sti+=f'<path d="M{tx+o2x:.1f},{ty+o2y:.1f} L{bx+o2x:.1f},{by+o2y:.1f}"/>'
        sx,sy=sgn*X(g['s'][0]),X(g['s'][1]); ux,uy=sgn*X(g['u'][0]),X(g['u'][1])
        seam+=f'<path d="M{sx:.1f},{sy:.1f} Q{sx-sgn*9:.1f},{(sy+uy)/2:.1f} {ux:.1f},{uy:.1f}"/>'
    px,py,pw,ph=X(8.5),X(19),X(11.5),X(13.5)
    if not back:
        dk+=f'<path d="M{px:.1f},{py:.1f} L{px+pw:.1f},{py:.1f} L{px+pw:.1f},{py+ph-X(2.2):.1f} L{px+pw/2:.1f},{py+ph:.1f} L{px:.1f},{py+ph-X(2.2):.1f} Z"/>'
        sti+=f'<path d="M{px+1.2:.1f},{py:.1f} L{px+1.2:.1f},{py+ph-X(2.2)-.6:.1f} L{px+pw/2:.1f},{py+ph-1.4:.1f} L{px+pw-1.2:.1f},{py+ph-X(2.2)-.6:.1f} L{px+pw-1.2:.1f},{py:.1f}"/>'
    else:
        dk+=f'<rect x="{-X(3.2):.1f}" y="{X(7.4):.1f}" width="{X(6.4):.1f}" height="{X(3.2):.1f}"/>'
    o+=f'<g fill="{COL["dark"]}" filter="url(#b1)" opacity=".93">{dk}</g>'
    # quiebres desgastados y costuras
    o+=f'<g fill="none" stroke="{COL["seam"]}" stroke-width="1.5" opacity=".75" filter="url(#b1)">{cre}</g>'
    o+=f'<g fill="none" stroke="{COL["seam"]}" stroke-width="5" opacity=".42" filter="url(#b3)">{seam}</g>'
    o+=f'<g fill="none" stroke="#111" stroke-width=".9" opacity=".8">{seam}</g>'
    o+=f'<g fill="none" stroke="{COL["st"]}" stroke-width=".7" stroke-dasharray="1.9 1.1" opacity=".95">{sti}</g>'
    if not back:
        for bxk in (px,px+pw): o+=f'<path d="M{bxk-2.6:.1f},{py+1:.1f} L{bxk+2.6:.1f},{py+1:.1f}" stroke="#0c0c0d" stroke-width="2.2"/><path d="M{bxk-2.6:.1f},{py+.4:.1f} L{bxk+2.6:.1f},{py+.4:.1f}" stroke="{COL["seam"]}" stroke-width=".5" stroke-dasharray=".5 .5"/>'
    else:
        o+=f'<path d="M-6.5,{X(9):.1f} h13" stroke="{COL["base"]}" stroke-width="1.1" opacity=".9"/>'
        o+=f'<path d="M{-X(nw+3):.1f},{X(2.2):.1f} Q0,{X(9.5):.1f} {X(nw+3):.1f},{X(2.2):.1f}" fill="none" stroke="{COL["st"]}" stroke-width=".7" stroke-dasharray="1.9 1.1"/>'
    # cuello de rib
    nk=f'M{-X(nw+rib*.3):.1f},{X(rib*.1):.1f} Q0,{X(drop*1.9+rib*1.6):.1f} {X(nw+rib*.3):.1f},{X(rib*.1):.1f}'
    ne=f'M{-X(nw+rib*.75):.1f},{X(rib*.2):.1f} Q0,{X(drop*1.9+rib*2.9):.1f} {X(nw+rib*.75):.1f},{X(rib*.2):.1f}'
    o+=f'<path d="{ne}" fill="none" stroke="{COL["seam"]}" stroke-width="5" opacity=".4" filter="url(#b3)"/>'
    o+=f'<path d="{nk}" fill="none" stroke="{COL["rib"]}" stroke-width="{X(rib)*.78:.1f}"/><path d="{nk}" fill="none" stroke="#fff" stroke-width="{X(rib)*.78:.1f}" stroke-dasharray=".45 .75" opacity=".13"/>'
    o+=f'<path d="{ne}" fill="none" stroke="#0e0e0f" stroke-width="1"/>'
    for k in (.95,1.12): o+=f'<path d="M{-X(nw+rib*k):.1f},{X(rib*.25*k):.1f} Q0,{X(drop*1.9+rib*2.9*k+ (k-.75)*3):.1f} {X(nw+rib*k):.1f},{X(rib*.25*k):.1f}" fill="none" stroke="{COL["st"]}" stroke-width=".6" stroke-dasharray="1.9 1.1"/>'
    # pliegues suaves
    f=''
    for sgn in (1,-1):
        ux,uy=sgn*X(g['u'][0]),X(g['u'][1])
        f+=f'<path d="M{ux:.0f},{uy:.0f} Q{ux-sgn*60:.0f},{uy+30:.0f} {ux-sgn*130:.0f},{uy+110:.0f}"/><path d="M{ux-sgn*6:.0f},{uy+40:.0f} Q{ux-sgn*30:.0f},{uy+150:.0f} {ux-sgn*22:.0f},{uy+260:.0f}"/><path d="M{sgn*X(g["s"][0])+sgn*20:.0f},{X(g["s"][1])+34:.0f} L{sgn*X(g["b"][0])-sgn*30:.0f},{X(g["b"][1])-38:.0f}"/>'
    f+=f'<path d="M-40,{X(30)} Q-20,{X(50)} -46,{X(70)}"/>'
    o+=f'<g fill="none" stroke="#000" stroke-width="13" opacity=".3" filter="url(#b9)">{f}</g><g fill="none" stroke="#fff" stroke-width="7" opacity=".09" filter="url(#b9)" transform="translate(9,-7)">{f}</g>'
    # volumen en bordes, textura y luz
    o+=f'<path d="{d}" fill="none" stroke="#000" stroke-width="26" opacity=".5" filter="url(#b9)"/>'
    o+=f'<rect {R} fill="url(#knit)"/><rect {R} filter="url(#mot)" style="mix-blend-mode:overlay" opacity=".2"/><rect {R} filter="url(#gra)" style="mix-blend-mode:overlay" opacity=".3"/><rect {R} filter="url(#wr)" style="mix-blend-mode:multiply" opacity=".9"/>'
    o+='</g></g>'
    return o

BG='<rect x="-2000" y="-2000" width="4000" height="4000" fill="#d6d3cd"/>'
def view(pre,back,vb): return f'<svg viewBox="{vb}">{DEFS}{BG}{render(pre,back)}</svg>'
def lateral():
    return (f'<svg viewBox="-20 -60 330 560">{DEFS}{BG}<clipPath id="half"><rect x="0" y="-100" width="400" height="700"/></clipPath>'
            f'<g clip-path="url(#half)">{render("lb",True)}{render("lf",False)}<rect x="0" y="-70" width="22" height="600" fill="url(#fold)"/></g>'
            f'<linearGradient id="fold"><stop offset="0" stop-color="#000" stop-opacity=".45"/><stop offset="1" stop-color="#000" stop-opacity="0"/></linearGradient></svg>')
CSS='''body{margin:0;background:#15161a;font-family:Helvetica,Arial,sans-serif;color:#eceae4;width:2160px}
.top{padding:40px 56px 26px}.top h1{margin:0;font-size:46px}.top p{margin:8px 0 0;font-size:21px;color:#a9a69e}
.r{display:grid;gap:14px;padding:0 56px 14px}.r1{grid-template-columns:660fr 660fr 330fr}.r2{grid-template-columns:repeat(3,1fr)}
.c{position:relative}.c svg{display:block;width:100%}.c b{position:absolute;left:16px;bottom:12px;font-size:15px;letter-spacing:.16em;text-transform:uppercase;color:#eceae4;font-weight:700;background:rgba(21,22,26,.78);padding:6px 10px;border-radius:4px}
.nota{padding:10px 56px 40px;font-size:19px;line-height:1.5;color:#a9a69e}'''
def main(out):
    h=f'''<!doctype html><html><head><meta charset="utf-8"><style>{CSS}</style></head><body>
<div class="top"><h1>Camiseta 01 · HUELLA · prueba realista</h1><p>Washed Black · jersey 250 g/m² teñido pigmento · prenda extendida, sin modelo ni escenografía</p></div>
<div class="r r1"><div class="c">{view("f",False,"-330 -60 660 560")}<b>Frontal</b></div><div class="c">{view("b",True,"-330 -60 660 560")}<b>Posterior</b></div><div class="c">{lateral()}<b>Lateral · doblada por el centro</b></div></div>
<div class="r r2"><div class="c">{view("z1",False,"18 88 130 96")}<b>Sombra de bolsa y remates</b></div><div class="c">{view("z2",False,"-188 338 130 96")}<b>Dobladillo soltado · canto crudo</b></div><div class="c">{view("z3",True,"-65 -14 130 96")}<b>Nuca · sombra de etiqueta</b></div></div>
<div class="nota">Ilustración digital a escala de las medidas propuestas. No es fotografía ni modelo 3D fabricable: el contraste real de las sombras, la textura y la caída solo se confirman con una muestra física.</div>
</body></html>'''
    open(out,'w').write(h)
if __name__=='__main__': main(sys.argv[1])
