"""Tres propuestas de camiseta relaxed oversized: fichas con vista frontal, posterior y lateral.
Todo se dibuja a escala desde las medidas (cm), así las proporciones son las reales.
Uso: python3 camisetas.py <carpeta_salida>   -> escribe propuesta-A/B/C.html
"""
import math, sys, os
S = 7.0  # px por cm

P = {
 'A': dict(nombre='A · Clásica pesada', idea='La base de la línea: cuadrada, limpia, sin nada que distraiga.',
   color='#232529', cname='Negro lavado', hilo='#3b3e44', gsm=260, tela='Jersey de algodón peinado 100 %, punto compacto',
   pecho=61, largo=73, largo_esp=73, hombro=56, caida=5.0, manga=25, boca=22, cuello=19, rib=2.2, fdrop=9.0, bajo=61,
   notas=['Hombro caído 5 cm, costura de hombro con cinta de refuerzo','Cuello de rib 1×1 de 2.2 cm, doble pespunte',
          'Bajo y mangas con dobladillo de 2.5 cm a doble aguja','Costuras laterales (no tubular) para que no se tuerza',
          'Lavado enzimático + suavizado: negro apenas deslavado en costuras'], det=dict()),
 'B': dict(nombre='B · Construcción a la vista', idea='El lujo está en cómo está hecha: paneles, costuras planas y bajo escalonado.',
   color='#3a3d42', cname='Gris carbón', hilo='#5a5e65', gsm=280, tela='Jersey pesado de algodón, teñido en prenda (pigmento)',
   pecho=63, largo=69, largo_esp=72, hombro=58, caida=6.0, manga=23, boca=23, cuello=19.5, rib=2.8, fdrop=8.5, bajo=63,
   notas=['Cuerpo más corto y cuadrado; espalda 3 cm más larga','Aberturas laterales de 7 cm en el bajo',
          'Paneles laterales y costura central en espalda, en costura plana (flatlock) tono sobre tono',
          'Costura de hombro adelantada 2 cm','Cuello de rib 2×1 de 2.8 cm, tapacostura en nuca',
          'Teñido en prenda: el color se aclara solo en los cantos'], det=dict(panel=True, split=True, cb=True, flat=True)),
 'C': dict(nombre='C · Noventas', idea='Como una camiseta de 1994 bien cuidada: más larga de manga, tela con textura y una sola costura.',
   color='#d9d4c6', cname='Blanco envejecido', hilo='#b9b3a2', gsm=240, tela='Jersey flameado (slub) de algodón, cuerpo tubular',
   pecho=59, largo=75, largo_esp=75, hombro=54, caida=4.0, manga=27, boca=21, cuello=18.5, rib=2.0, fdrop=9.5, bajo=58,
   notas=['Manga más larga (27 cm), llega cerca del codo','Cuerpo tubular: sin costuras laterales, como las de los 90',
          'Pespunte sencillo (single stitch) en bajo y mangas','Cuello de rib 1×1 de 2 cm, cerrado y firme',
          'Hilo flameado: textura irregular visible','Lavado con piedra suave: tono hueso, no blanco óptico'], det=dict(single=True, slub=True, noside=True)),
}

def pts(p, back=False):
    nw=p['cuello']/2; sh=p['hombro']/2; sl=p['caida']
    a=math.radians(28); L=p['manga']; so=p['boca']
    sx,sy=sh,sl
    tx,ty=sx+L*math.cos(a), sy+L*math.sin(a)
    bx,by=tx-so*math.sin(a), ty+so*math.cos(a)
    ux=p['pecho']/2; uy=by-max(bx-ux,0)*math.tan(a)
    largo=p['largo_esp'] if back else p['largo']
    hx,hy=p['bajo']/2, largo
    return dict(nw=nw,s=(sx,sy),t=(tx,ty),b=(bx,by),u=(ux,uy),h=(hx,hy),a=a,largo=largo)

def X(v): return v*S
def outline(p, back=False):
    g=pts(p,back); nw=g['nw']; drop=2.2 if back else p['fdrop']
    r=lambda q:(X(q[0]),X(q[1])); l=lambda q:(-X(q[0]),X(q[1]))
    d=f"M{-X(nw):.1f},0 "
    d+=f"Q0,{X(drop*1.9):.1f} {X(nw):.1f},0 "
    for q in (g['s'],g['t'],g['b']): d+="L%.1f,%.1f "%r(q)
    d+="L%.1f,%.1f "%r(g['u'])
    d+="L%.1f,%.1f "%r(g['h'])
    d+="Q0,%.1f %.1f,%.1f "%(X(g['h'][1]+1.2),*l(g['h']))
    d+="L%.1f,%.1f "%l(g['u'])
    d+="L%.1f,%.1f "%l(g['b'])
    for q in (g['t'],g['s']): d+="L%.1f,%.1f "%l(q)
    return d+"Z", g

def dash(hilo, w=1.0, da='4 3', op=.9): return f'fill="none" stroke="{hilo}" stroke-width="{w}" stroke-dasharray="{da}" opacity="{op}"'

def view(p, key, back=False):
    d,g=outline(p,back); det=p['det']; hilo=p['hilo']; col=p['color']
    nw=g['nw']; rib=p['rib']; drop=2.2 if back else p['fdrop']
    dark = '#000' ; cid=f'c{key}{"b" if back else "f"}'
    o=[f'<clipPath id="{cid}"><path d="{d}"/></clipPath>']
    o.append(f'<path d="{d}" fill="#000" opacity=".35" filter="url(#sh)"/>')
    o.append(f'<path d="{d}" fill="{col}"/>')
    o.append(f'<g clip-path="url(#{cid})">')
    o.append(f'<rect x="-420" y="-40" width="840" height="700" filter="url(#{"slub" if det.get("slub") else "knit"})" opacity="{.5 if det.get("slub") else .38}"/>')
    o.append('<rect x="-420" y="-40" width="840" height="700" fill="url(#light)"/>')
    # caída: pliegues suaves desde la axila y en el bajo
    ux,uy=X(g['u'][0]),X(g['u'][1]); hy=X(g['h'][1])
    o.append(f'<g filter="url(#b9)" fill="none" stroke-linecap="round">'
             f'<path d="M{ux-6:.0f},{uy+10:.0f} Q{ux-50:.0f},{uy+110:.0f} {ux-22:.0f},{hy-30:.0f}" stroke="#000" stroke-width="16" opacity=".30"/>'
             f'<path d="M{-ux+6:.0f},{uy+10:.0f} Q{-ux+50:.0f},{uy+110:.0f} {-ux+22:.0f},{hy-30:.0f}" stroke="#000" stroke-width="16" opacity=".30"/>'
             f'<path d="M{ux-60:.0f},{uy+40:.0f} Q{ux-80:.0f},{uy+160:.0f} {ux-66:.0f},{hy-10:.0f}" stroke="#fff" stroke-width="12" opacity=".07"/>'
             f'<path d="M{-ux+60:.0f},{uy+40:.0f} Q{-ux+80:.0f},{uy+160:.0f} {-ux+66:.0f},{hy-10:.0f}" stroke="#fff" stroke-width="12" opacity=".07"/>'
             f'<path d="M{X(g["s"][0]):.0f},{X(g["s"][1])+8:.0f} L{ux+4:.0f},{uy-6:.0f}" stroke="#000" stroke-width="12" opacity=".22"/>'
             f'<path d="M{-X(g["s"][0]):.0f},{X(g["s"][1])+8:.0f} L{-ux-4:.0f},{uy-6:.0f}" stroke="#000" stroke-width="12" opacity=".22"/></g>')
    # desgaste de lavado en cantos
    o.append(f'<path d="{d}" fill="none" stroke="#fff" stroke-width="7" opacity=".10" filter="url(#b3)"/>')
    o.append('</g>')
    seam=f'fill="none" stroke="#000" stroke-width="1.1" opacity=".42"'
    for sgn in (1,-1):
        sx,sy=sgn*X(g['s'][0]),X(g['s'][1]); uxs=sgn*ux
        # sisa (hombro caído)
        o.append(f'<path d="M{sx:.1f},{sy:.1f} Q{sx-sgn*10:.1f},{(sy+uy)/2:.1f} {uxs:.1f},{uy:.1f}" {seam}/>')
        o.append(f'<path d="M{sx-sgn*3:.1f},{sy+2:.1f} Q{sx-sgn*13:.1f},{(sy+uy)/2:.1f} {uxs-sgn*3:.1f},{uy:.1f}" {dash(hilo,.9)}/>')
        # dobladillo de manga
        a=g['a']; tx,ty=sgn*X(g['t'][0]),X(g['t'][1]); bx,by=sgn*X(g['b'][0]),X(g['b'][1])
        for k in ([2.5] if det.get('single') else [2.5,1.9]):
            ox,oy=-sgn*k*S*math.cos(a), -k*S*math.sin(a)
            o.append(f'<path d="M{tx+ox:.1f},{ty+oy:.1f} L{bx+ox:.1f},{by+oy:.1f}" {dash(hilo,.9)}/>')
        # hombro (delante: costura adelantada en B)
        if (not back) and det.get('flat'):
            o.append(f'<path d="M{sgn*X(nw+rib*.4):.1f},{X(1.6):.1f} L{sx:.1f},{sy+X(2):.1f}" {seam}/><path d="M{sgn*X(nw+rib*.4):.1f},{X(1.6)+3:.1f} L{sx:.1f},{sy+X(2)+3:.1f}" {dash(hilo,.9,"2 2")}/>')
        if det.get('panel'):
            px=sgn*X(g['u'][0]-7)
            o.append(f'<path d="M{uxs-sgn*X(1):.1f},{uy:.1f} Q{px:.1f},{uy+40:.1f} {px:.1f},{hy:.1f}" {seam}/>')
            o.append(f'<path d="M{uxs-sgn*X(1)-sgn*3:.1f},{uy+2:.1f} Q{px-sgn*3:.1f},{uy+40:.1f} {px-sgn*3:.1f},{hy:.1f}" {dash(hilo,.9,"2 2")}/>')
        if det.get('split'):
            hx=sgn*X(g['h'][0])
            o.append(f'<path d="M{hx:.1f},{hy-X(7):.1f} L{hx-sgn*1.5:.1f},{hy:.1f}" stroke="#0a0a0a" stroke-width="2.2" opacity=".7"/>')
            o.append(f'<path d="M{hx-sgn*5:.1f},{hy-X(8):.1f} L{hx-sgn*5:.1f},{hy-4:.1f}" {dash(hilo,.9)}/>')
    # bajo
    hx=X(g['h'][0])
    for k in ([2.5] if det.get('single') else [2.5,1.9]):
        o.append(f'<path d="M{-hx+2:.1f},{hy-k*S:.1f} Q0,{hy-k*S+X(1.2):.1f} {hx-2:.1f},{hy-k*S:.1f}" {dash(hilo,.9)}/>')
    if back and det.get('cb'):
        o.append(f'<path d="M0,{X(drop+rib):.1f} L0,{hy:.1f}" {seam}/><path d="M3,{X(drop+rib):.1f} L3,{hy:.1f}" {dash(hilo,.9,"2 2")}/>')
    # cuello
    if not back:
        o.append(f'<path d="M{-X(nw):.1f},0 Q0,{X(2.2*1.9):.1f} {X(nw):.1f},0 Q0,{X(drop*1.9):.1f} {-X(nw):.1f},0 Z" fill="#0c0c0d" opacity=".85"/>')
        o.append(f'<path d="M{-X(nw-rib*.5):.1f},{X(.2):.1f} Q0,{X(2.2*1.9+rib*1.1):.1f} {X(nw-rib*.5):.1f},{X(.2):.1f}" fill="none" stroke="{col}" stroke-width="{X(rib)*.8:.1f}" opacity=".95"/>')
    inner=drop
    o.append(f'<path d="M{-X(nw+rib*.15):.1f},{X(rib*.25):.1f} Q0,{X(inner*1.9+rib*1.75):.1f} {X(nw+rib*.15):.1f},{X(rib*.25):.1f}" fill="none" stroke="{col}" stroke-width="{X(rib):.1f}" stroke-linecap="butt"/>')
    o.append(f'<path d="M{-X(nw+rib*.15):.1f},{X(rib*.25):.1f} Q0,{X(inner*1.9+rib*1.75):.1f} {X(nw+rib*.15):.1f},{X(rib*.25):.1f}" fill="none" stroke="#000" stroke-width="{X(rib):.1f}" stroke-dasharray="1.2 2.6" opacity=".22"/>')
    o.append(f'<path d="M{-X(nw+rib*.7):.1f},{X(rib*.2):.1f} Q0,{X(inner*1.9+rib*2.9):.1f} {X(nw+rib*.7):.1f},{X(rib*.2):.1f}" {seam}/>')
    o.append(f'<path d="M{-X(nw+rib*.7)-2:.1f},{X(rib*.5):.1f} Q0,{X(inner*1.9+rib*2.9)+7:.1f} {X(nw+rib*.7)+2:.1f},{X(rib*.5):.1f}" {dash(hilo,.9)}/>')
    if back:  # tapacostura de nuca
        o.append(f'<path d="M{-X(nw+2):.1f},{X(1.2):.1f} Q0,{X(8):.1f} {X(nw+2):.1f},{X(1.2):.1f}" {dash(hilo,.9)}/>')
    o.append(f'<path d="{d}" fill="none" stroke="#000" stroke-width="1.2" opacity=".5"/>')
    return ''.join(o), g

def side(p, key):
    """Perfil puesto: cuerpo como columna, manga colgando. Muestra caída, largo delantero/trasero y boca de manga."""
    col=p['color']; hilo=p['hilo']; det=p['det']
    Lf,Lb=p['largo'],p['largo_esp']; dep=27.0; so=p['boca']; L=p['manga']; top=p['caida']*0.6
    f=-dep/2; b=dep/2
    d=(f"M{X(-4):.1f},{X(1.5):.1f} Q{X(f-2):.1f},{X(10):.1f} {X(f-1.5):.1f},{X(26):.1f} L{X(f-0.5):.1f},{X(Lf):.1f} "
       f"Q{X(0):.1f},{X((Lf+Lb)/2+1):.1f} {X(b+1.5):.1f},{X(Lb):.1f} L{X(b+1):.1f},{X(24):.1f} Q{X(b+1.5):.1f},{X(6):.1f} {X(5):.1f},{X(-1):.1f} Q{X(1):.1f},{X(-1.5):.1f} {X(-4):.1f},{X(1.5):.1f} Z")
    cid=f'c{key}s'
    o=[f'<clipPath id="{cid}"><path d="{d}"/></clipPath>',f'<path d="{d}" fill="#000" opacity=".35" filter="url(#sh)"/>',f'<path d="{d}" fill="{col}"/>',
       f'<g clip-path="url(#{cid})"><rect x="-200" y="-40" width="400" height="700" filter="url(#{"slub" if det.get("slub") else "knit"})" opacity=".4"/><rect x="-200" y="-40" width="400" height="700" fill="url(#lightS)"/></g>']
    if not det.get('noside'):
        o.append(f'<path d="M{X(1):.1f},{X(top+so*0.55):.1f} L{X(1.5):.1f},{X((Lf+Lb)/2 - (7 if det.get("split") else 0)):.1f}" fill="none" stroke="#000" stroke-width="1.1" opacity=".4"/>')
    if det.get('split'):
        o.append(f'<path d="M{X(1.5):.1f},{X((Lf+Lb)/2-7):.1f} L{X(0.5):.1f},{X(Lf+0.4):.1f} M{X(1.5):.1f},{X((Lf+Lb)/2-7):.1f} L{X(2.6):.1f},{X(Lb-0.3):.1f}" stroke="#0a0a0a" stroke-width="2" fill="none" opacity=".75"/>')
    for k in ([2.5] if det.get('single') else [2.5,1.9]):
        o.append(f'<path d="M{X(f):.1f},{X(Lf-k):.1f} Q0,{X((Lf+Lb)/2-k+1):.1f} {X(b+1):.1f},{X(Lb-k):.1f}" {dash(hilo,.9)}/>')
    # manga
    sw=so/2
    m=(f"M{X(-sw*0.55):.1f},{X(top+1):.1f} Q{X(0):.1f},{X(top-2.5):.1f} {X(sw*0.6):.1f},{X(top+1):.1f} L{X(sw):.1f},{X(top+L):.1f} "
       f"Q0,{X(top+L+1.2):.1f} {X(-sw):.1f},{X(top+L):.1f} Z")
    o.append(f'<path d="{m}" fill="{col}"/><path d="{m}" fill="url(#lightS)"/><path d="{m}" fill="none" stroke="#000" stroke-width="1.1" opacity=".5"/>')
    for k in ([2.5] if det.get('single') else [2.5,1.9]):
        o.append(f'<path d="M{X(-sw)+2:.1f},{X(top+L-k):.1f} Q0,{X(top+L-k+1.2):.1f} {X(sw)-2:.1f},{X(top+L-k):.1f}" {dash(hilo,.9)}/>')
    o.append(f'<path d="M{X(-sw*0.55):.1f},{X(top+1):.1f} Q{X(0):.1f},{X(top-2.5):.1f} {X(sw*0.6):.1f},{X(top+1):.1f}" {dash(hilo,.9)}/>')
    # cuello de perfil
    o.append(f'<path d="M{X(-4.5):.1f},{X(1.8):.1f} Q{X(1):.1f},{X(-2.4):.1f} {X(5.3):.1f},{X(-1.0):.1f}" fill="none" stroke="{col}" stroke-width="{X(p["rib"]):.1f}"/>'
             f'<path d="M{X(-4.5):.1f},{X(1.8):.1f} Q{X(1):.1f},{X(-2.4):.1f} {X(5.3):.1f},{X(-1.0):.1f}" fill="none" stroke="#000" stroke-width="{X(p["rib"]):.1f}" stroke-dasharray="1.2 2.6" opacity=".22"/>')
    o.append(f'<path d="{d}" fill="none" stroke="#000" stroke-width="1.2" opacity=".5"/>')
    return ''.join(o)

def cota(x1,y1,x2,y2,txt,off=(0,-8)):
    mx,my=(x1+x2)/2+off[0],(y1+y2)/2+off[1]
    return (f'<g stroke="#4a515a" stroke-width="1.2" fill="none"><path d="M{x1},{y1} L{x2},{y2}"/>'
            f'<path d="M{x1},{y1-5} L{x1},{y1+5} M{x2},{y2-5} L{x2},{y2+5}"/></g>' if abs(y1-y2)<1 else
            f'<g stroke="#4a515a" stroke-width="1.2" fill="none"><path d="M{x1},{y1} L{x2},{y2}"/><path d="M{x1-5},{y1} L{x1+5},{y1} M{x2-5},{y2} L{x2+5},{y2}"/></g>') + \
           f'<text x="{mx}" y="{my}" text-anchor="middle" font-size="15" fill="#2b3038" font-family="Helvetica,Arial,sans-serif" font-weight="700">{txt}</text>'

DEFS='''<svg width="0" height="0" style="position:absolute"><defs>
<radialGradient id="light" cx=".38" cy=".22" r=".95"><stop offset="0" stop-color="#fff" stop-opacity=".13"/><stop offset=".55" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".28"/></radialGradient>
<linearGradient id="lightS" x1="0" x2="1"><stop offset="0" stop-color="#fff" stop-opacity=".12"/><stop offset=".5" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".26"/></linearGradient>
<filter id="knit"><feTurbulence type="fractalNoise" baseFrequency="1.3 1.3" numOctaves="3" seed="3"/><feColorMatrix values="0 0 0 0 .5 0 0 0 0 .5 0 0 0 0 .5 0 0 0 .55 0"/></filter>
<filter id="slub"><feTurbulence type="fractalNoise" baseFrequency=".012 .9" numOctaves="3" seed="8"/><feColorMatrix values="0 0 0 0 .35 0 0 0 0 .33 0 0 0 0 .28 0 0 0 .75 -.12"/></filter>
<filter id="b9"><feGaussianBlur stdDeviation="9"/></filter><filter id="b3"><feGaussianBlur stdDeviation="3"/></filter>
<filter id="sh" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="12"/><feOffset dx="8" dy="14"/></filter>
</defs></svg>'''
CSS='''body{margin:0;width:2160px;background:#eceae5;font-family:Helvetica,Arial,sans-serif;color:#1c1e22}
.top{background:#17181b;color:#e9e6de;padding:34px 56px 30px;display:flex;justify-content:space-between;align-items:flex-end}
.top h1{margin:0;font-size:46px;font-weight:700;letter-spacing:-.01em}.top p{margin:8px 0 0;font-size:22px;color:#a9a69d;max-width:1200px}
.tag{font-size:16px;letter-spacing:.16em;text-transform:uppercase;color:#8b8880;text-align:right;line-height:1.7}
.views{display:grid;grid-template-columns:1.25fr 1.25fr .7fr;gap:0;padding:26px 40px 0}
.v{text-align:center}.v svg{width:100%;height:auto}.v b{display:block;font-size:15px;letter-spacing:.18em;text-transform:uppercase;color:#6d6a63;margin-top:-6px}
.info{display:grid;grid-template-columns:1fr 1.25fr 1fr;gap:44px;padding:30px 56px 44px}
h3{font-size:15px;letter-spacing:.16em;text-transform:uppercase;color:#6d6a63;margin:0 0 12px;border-bottom:1.5px solid #c9c5bb;padding-bottom:8px}
table{border-collapse:collapse;width:100%;font-size:20px}td{padding:6px 0;border-bottom:1px solid #d9d5cb}td:last-child{text-align:right;font-weight:700}
ul{margin:0;padding-left:22px;font-size:20px;line-height:1.5}.chip{display:flex;align-items:center;gap:16px;font-size:20px;margin-bottom:12px}
.sw{width:74px;height:74px;border-radius:6px;border:1px solid rgba(0,0,0,.25)}.small{font-size:17px;color:#6d6a63;line-height:1.5}'''

def ficha(key):
    p=P[key]; f,g=view(p,key); b,_=view(p,key,True); s=side(p,key)
    ux=X(g['u'][0]); uy=X(g['u'][1]); hy=X(p['largo'])
    cot=cota(-ux,hy+34,ux,hy+34,f"pecho {p['pecho']} cm",off=(0,22))
    vb='-400 -60 800 660'
    html=f'''<!doctype html><html><head><meta charset="utf-8"><style>{CSS}</style></head><body>{DEFS}
<div class="top"><div><h1>Camiseta relaxed oversized · Propuesta {p["nombre"]}</h1><p>{p["idea"]}</p></div>
<div class="tag">90s Luxury Vintage<br>Talla base M/L · escala real<br>Sin logotipos</div></div>
<div class="views"><div class="v"><svg viewBox="{vb}">{f}{cot}</svg><b>Frontal</b></div>
<div class="v"><svg viewBox="{vb}">{b}</svg><b>Posterior</b></div>
<div class="v"><svg viewBox="-224 -60 448 660">{s}</svg><b>Lateral (puesta)</b></div></div>
<div class="info"><div><h3>Color y tela</h3><div class="chip"><div class="sw" style="background:{p["color"]}"></div><div><b>{p["cname"]}</b><br><span class="small">{p["color"].upper()}</span></div></div>
<div class="small">{p["tela"]}<br><b style="color:#1c1e22;font-size:22px">{p["gsm"]} g/m²</b> (objetivo; validar con muestra)</div></div>
<div><h3>Construcción</h3><ul>{"".join(f"<li>{n}</li>" for n in p["notas"])}</ul></div>
<div><h3>Medidas en plano (cm)</h3><table>
<tr><td>Ancho de pecho</td><td>{p["pecho"]}</td></tr><tr><td>Largo delantero / espalda</td><td>{p["largo"]} / {p["largo_esp"]}</td></tr>
<tr><td>Ancho de hombros</td><td>{p["hombro"]}</td></tr><tr><td>Caída de hombro</td><td>{p["caida"]:g}</td></tr>
<tr><td>Largo de manga</td><td>{p["manga"]}</td></tr><tr><td>Boca de manga</td><td>{p["boca"]}</td></tr>
<tr><td>Ancho de cuello / rib</td><td>{p["cuello"]:g} / {p["rib"]:g}</td></tr><tr><td>Relación ancho : largo</td><td>{p["pecho"]/p["largo"]:.2f}</td></tr></table></div></div>
</body></html>'''
    return html

if __name__=='__main__':
    out=sys.argv[1]; os.makedirs(out,exist_ok=True)
    for k in P: open(f'{out}/propuesta-{k}.html','w').write(ficha(k))
