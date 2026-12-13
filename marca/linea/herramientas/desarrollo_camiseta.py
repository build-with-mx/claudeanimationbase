"""Etapa 4: versiones mejoradas de HUELLA y PUENTE, con detalles de construcción.
Uso: python3 desarrollo_camiseta.py <carpeta>  -> huella-v2.html, puente-v2.html
"""
import sys, math, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import conceptos_camiseta as cc
from conceptos_camiseta import X, S, INK, LN, ST, geo, outline, body, neck, hems, armholes, tag, clip, side, BASE
DK='#8f8c83'; MID='#d6d3ca'

def huella():
    p=dict(BASE,largo=74,largo_esp=75,manga=26.5,rib=2.4); o={}
    for back in (False,True):
        d,g=outline(p,back); ux,uy=X(g['u'][0]),X(g['u'][1]); hy=X(g['h'][1]); hx=X(g['h'][0]); a=g['a']; cid='h2b' if back else 'h2f'
        s=body(d,MID)+clip(cid,d)+f'<g clip-path="url(#{cid})">'
        s+=f'<path d="M-400,{hy-X(3.5):.1f} Q0,{hy-X(3.5)+X(1.2):.1f} 400,{hy-X(3.5):.1f} L400,{hy+20} L-400,{hy+20} Z" fill="{DK}"/>'
        for sgn in (1,-1):
            tx,ty=sgn*X(g['t'][0]),X(g['t'][1]); bx,by=sgn*X(g['b'][0]),X(g['b'][1]); k=2.8
            ox,oy=-sgn*k*S*math.cos(a),-k*S*math.sin(a)
            s+=f'<path d="M{tx:.1f},{ty:.1f} L{bx:.1f},{by:.1f} L{bx+ox:.1f},{by+oy:.1f} L{tx+ox:.1f},{ty+oy:.1f} Z" fill="{DK}"/>'
            s+=f'<path d="M{tx+ox:.1f},{ty+oy:.1f} L{bx+ox:.1f},{by+oy:.1f}" stroke="{INK}" stroke-width=".8" fill="none"/>'
            ox2,oy2=-sgn*.6*S*math.cos(a),-.6*S*math.sin(a)
            s+=f'<path d="M{tx+ox2:.1f},{ty+oy2:.1f} L{bx+ox2:.1f},{by+oy2:.1f}" {ST}/>'
        if not back:
            px,py,pw,ph=X(8.5),X(19),X(11.5),X(13.5)
            pk=f"M{px:.1f},{py:.1f} L{px+pw:.1f},{py:.1f} L{px+pw:.1f},{py+ph-X(2.2):.1f} L{px+pw/2:.1f},{py+ph:.1f} L{px:.1f},{py+ph-X(2.2):.1f} Z"
            s+=f'<path d="{pk}" fill="{DK}"/><path d="M{px:.1f},{py:.1f} L{px:.1f},{py+ph-X(2.2):.1f} L{px+pw/2:.1f},{py+ph:.1f} L{px+pw:.1f},{py+ph-X(2.2):.1f} L{px+pw:.1f},{py:.1f}" {ST}/>'
            for bxk in (px,px+pw): s+=f'<path d="M{bxk-3:.1f},{py+1:.1f} L{bxk+3:.1f},{py+1:.1f}" stroke="{INK}" stroke-width="2.6"/>'
        else:
            s+=f'<rect x="{-X(3.2):.1f}" y="{X(7.4):.1f}" width="{X(6.4):.1f}" height="{X(3.2):.1f}" fill="{DK}"/>'
            s+=f'<path d="M{-X(g["nw"]+3):.1f},{X(2.2):.1f} Q0,{X(9.5):.1f} {X(g["nw"]+3):.1f},{X(2.2):.1f}" {ST}/>'
        s+='</g>'
        s+=f'<path d="M{-hx+2:.1f},{hy-X(3.5):.1f} Q0,{hy-X(3.5)+X(1.2):.1f} {hx-2:.1f},{hy-X(3.5):.1f}" stroke="{INK}" stroke-width=".8" fill="none"/>'
        s+=f'<path d="M{-hx+2:.1f},{hy-X(.7):.1f} Q0,{hy-X(.7)+X(1.2):.1f} {hx-2:.1f},{hy-X(.7):.1f}" {ST}/>'
        s+=neck(p,g,back)
        # hombro: sin costura de sisa visible distinta; se mantiene sisa caída
        s+=armholes(g)
        if not back: s+=tag(1,X(8.5)+X(11.5)+50,X(15),X(8.5)+X(9),X(23))+tag(2,-hx-38,hy-70,-hx+26,hy-X(1.8))+tag(4,-X(g['t'][0])+6,X(g['t'][1])-36,-X(g['t'][0])+14,X(g['t'][1])+8)+tag(5,-70,-34,-X(g['nw'])-4,X(2.4))
        else: s+=tag(3,X(3.2)+56,X(3),X(2),X(8.8))+tag(6,-hx-36,hy-20,-hx+30,hy+2)
        o['b' if back else 'f']=s
    o['s']=side(p,front=74,back=75)
    return p,o
def huella_det():
    D=[]
    # 1 bolsa: sección
    D.append(('Bolsa mudada al interior', f'''<rect x="20" y="40" width="300" height="14" fill="{MID}" stroke="{INK}"/><rect x="110" y="40" width="130" height="14" fill="{DK}" stroke="{INK}"/>
<path d="M110,58 L110,150 Q175,176 240,150 L240,58" fill="#f7f5ef" stroke="{INK}" stroke-width="1.5"/><path d="M110,30 L110,62 M240,30 L240,62" stroke="#b3202a" stroke-width="1.5" stroke-dasharray="4 3"/>
<text x="175" y="28" text-anchor="middle" font-size="13">cara exterior: sombra + pespunte al tono</text><text x="175" y="120" text-anchor="middle" font-size="13">bolsa interior</text><text x="175" y="200" text-anchor="middle" font-size="12" fill="#55524b">corte transversal</text>'''))
    D.append(('Dobladillo soltado', f'''<path d="M60,20 L60,150" stroke="{INK}" stroke-width="10" /><path d="M60,20 L60,104" stroke="{MID}" stroke-width="8"/><path d="M60,104 L60,150" stroke="{DK}" stroke-width="8"/>
<path d="M48,104 L72,104" stroke="{INK}" stroke-width="1.2"/><path d="M48,140 L72,140" stroke="#b3202a" stroke-width="1.5" stroke-dasharray="4 3"/>
<text x="90" y="66" font-size="13">tono deslavado</text><text x="90" y="108" font-size="13">quiebre del dobladillo original</text><text x="90" y="126" font-size="13">3.5 cm de tono original</text><text x="90" y="144" font-size="13">pespunte de seguridad a 7 mm</text><text x="90" y="164" font-size="13">canto crudo, enrolla 3–4 mm</text>'''))
    D.append(('Nuca', f'''<path d="M30,40 Q170,110 310,40" fill="none" stroke="{INK}" stroke-width="14"/><path d="M30,40 Q170,110 310,40" fill="none" stroke="#f7f5ef" stroke-width="11"/><path d="M30,40 Q170,110 310,40" fill="none" stroke="{INK}" stroke-width="11" stroke-dasharray="1 3" opacity=".5"/>
<rect x="125" y="112" width="90" height="44" fill="{DK}"/><path d="M158,134 h24" stroke="{MID}" stroke-width="2"/><path d="M20,66 Q170,150 320,66" {ST}/>
<text x="170" y="180" text-anchor="middle" font-size="13">sombra de etiqueta 6.4 × 3.2 cm · único signo de marca:</text><text x="170" y="198" text-anchor="middle" font-size="13">bordado tonal de 2.4 cm (opcional)</text>'''))
    return D

def puente():
    p=dict(BASE,caida=6.5,manga=26,boca=23,rib=2.6,largo=72,largo_esp=74); o={}
    for back in (False,True):
        d,g=outline(p,back); ux,uy=X(g['u'][0]),X(g['u'][1]); hy=X(g['h'][1]); hx=X(g['h'][0]); cid='p2b' if back else 'p2f'
        peak=X(17 if not back else 23); pw=X(6.5)   # ancho del panel lateral en el bajo
        s=body(d)+clip(cid,d)
        hat=''.join(f'<path d="M-400,{y} L400,{y}" stroke="{INK}" stroke-width=".6" opacity=".32"/>' for y in range(-20,int(hy)+30,7))
        # zona a contrahilo = puente + paneles laterales (todo menos el centro)
        centro=f"M{-ux+X(2.2):.1f},{uy+X(4):.1f} Q0,{2*peak-uy-X(4):.1f} {ux-X(2.2):.1f},{uy+X(4):.1f} L{hx-pw:.1f},{hy+12:.1f} L{-hx+pw:.1f},{hy+12:.1f} Z"
        s+=f'<mask id="{cid}m"><rect x="-400" y="-80" width="800" height="700" fill="#fff"/><path d="{centro}" fill="#000"/></mask>'
        s+=f'<g clip-path="url(#{cid})"><g mask="url(#{cid}m)">{hat}</g></g>'
        s+=f'<path d="M{-hx+pw:.1f},{hy+3:.1f} L{-ux+X(2.2):.1f},{uy+X(4):.1f} Q0,{2*peak-uy-X(4):.1f} {ux-X(2.2):.1f},{uy+X(4):.1f} L{hx-pw:.1f},{hy+3:.1f}" {LN}/>'
        s+=f'<path d="M{-hx+pw+5:.1f},{hy:.1f} L{-ux+X(2.2)+5:.1f},{uy+X(4)+4:.1f} Q0,{2*peak-uy-X(4)+7:.1f} {ux-X(2.2)-5:.1f},{uy+X(4)+4:.1f} L{hx-pw-5:.1f},{hy:.1f}" {ST}/>'
        # cinta "espina" sobre la línea de hombro, del cuello al puño
        for sgn in (1,-1):
            x0,y0=sgn*X(g['nw']+p['rib']*.75),X(.6); x1,y1=sgn*X(g['s'][0]),X(g['s'][1]); x2,y2=sgn*X(g['t'][0]),X(g['t'][1])
            for off in (3.5,9):
                s+=f'<path d="M{x0:.1f},{y0+off:.1f} L{x1:.1f},{y1+off:.1f} L{x2-sgn*2:.1f},{y2+off*.9:.1f}" {ST}/>'
        s+=neck(p,g,back)
        # dobladillos profundos de 4 cm, una aguja
        a=g['a']
        for sgn in (1,-1):
            tx,ty=sgn*X(g['t'][0]),X(g['t'][1]); bx,by=sgn*X(g['b'][0]),X(g['b'][1]); ox,oy=-sgn*4*S*math.cos(a),-4*S*math.sin(a)
            s+=f'<path d="M{tx+ox:.1f},{ty+oy:.1f} L{bx+ox:.1f},{by+oy:.1f}" {ST}/>'
        s+=f'<path d="M{-hx+2:.1f},{hy-X(4):.1f} Q0,{hy-X(4)+X(1.2):.1f} {hx-2:.1f},{hy-X(4):.1f}" {ST}/>'
        if not back: s+=tag(1,0,-36,0,X(13))+tag(2,-hx-44,uy+90,-hx+X(3),uy+X(16))+tag(3,X(18),peak+40,X(14),2*peak-uy+34)+tag(4,X(30),-22,X(22),X(6.5))+tag(6,-70,hy+26,-40,hy-X(3.6))
        else: s+=tag(5,0,peak+44,0,2*peak-uy-X(4)+50)
        o['b' if back else 'f']=s
    ex=f'<path d="M{X(-13.5):.1f},{X(21):.1f} Q0,{X(30):.1f} {X(14.5):.1f},{X(27):.1f}" {LN}/><path d="M{X(-3.2):.1f},{X(26.5):.1f} L{X(-3.4):.1f},{X(73):.1f} M{X(3.6):.1f},{X(27.5):.1f} L{X(3.8):.1f},{X(73.6):.1f}" {LN}/>'
    o['s']=side(p,front=72,back=74,extra=ex)
    return p,o
def puente_det():
    D=[]
    hat=''.join(f'<path d="M0,{y} L340,{y}" stroke="{INK}" stroke-width=".6" opacity=".35"/>' for y in range(0,220,6))
    hatv=''.join(f'<path d="M{x},0 L{x},220" stroke="{INK}" stroke-width=".6" opacity=".35"/>' for x in range(0,340,6))
    D.append(('Dirección del tejido', f'''<clipPath id="pd1"><rect x="20" y="20" width="140" height="150"/></clipPath><clipPath id="pd2"><rect x="180" y="20" width="140" height="150"/></clipPath>
<g clip-path="url(#pd1)">{hatv}</g><g clip-path="url(#pd2)">{hat}</g><rect x="20" y="20" width="140" height="150" fill="none" stroke="{INK}"/><rect x="180" y="20" width="140" height="150" fill="none" stroke="{INK}"/>
<text x="90" y="190" text-anchor="middle" font-size="13">centro: al hilo</text><text x="250" y="190" text-anchor="middle" font-size="13">puente y laterales: a contrahilo</text><text x="170" y="210" text-anchor="middle" font-size="12" fill="#55524b">mismo tejido flameado, girado 90°</text>'''))
    D.append(('Cinta “espina” en el hombro', f'''<path d="M20,70 L320,70" stroke="{INK}" stroke-width="12"/><path d="M20,70 L320,70" stroke="#f7f5ef" stroke-width="10"/>
<rect x="60" y="78" width="220" height="9" fill="#cfcabd" stroke="{INK}"/><path d="M60,58 L60,96 M280,58 L280,96" stroke="#b3202a" stroke-width="1.5" stroke-dasharray="4 3"/><path d="M90,58 L90,96 M250,58 L250,96" stroke="#b3202a" stroke-width="1.5" stroke-dasharray="4 3" opacity=".0"/>
<text x="170" y="48" text-anchor="middle" font-size="13">exterior: dos pespuntes paralelos a 1 cm</text><text x="170" y="118" text-anchor="middle" font-size="13">interior: cinta de algodón en espiga de 1 cm</text><text x="170" y="138" text-anchor="middle" font-size="13">evita que el contrahilo se cuelgue</text><text x="170" y="200" text-anchor="middle" font-size="12" fill="#55524b">corte transversal</text>'''))
    D.append(('Axila: el arco se vuelve panel', f'''<path d="M30,30 L150,80 L150,210 M150,80 Q230,40 320,34 M150,80 L196,210" fill="none" stroke="{INK}" stroke-width="1.6"/>
<path d="M150,80 L30,120" fill="none" stroke="{INK}" stroke-width="1.6"/><path d="M156,86 L201,208" {ST}/><path d="M158,74 Q232,46 320,42" {ST}/>
<text x="230" y="150" font-size="13">centro</text><text x="158" y="200" font-size="12" transform="rotate(70 170 180)"></text><text x="14" y="180" font-size="13">panel lateral</text><text x="14" y="198" font-size="13">(6.5 cm en el bajo)</text><text x="210" y="26" font-size="13">puente</text><text x="40" y="70" font-size="13">manga</text>'''))
    return D

CSS=cc.CSS+'''.dv{display:grid;grid-template-columns:1.15fr 1.15fr .55fr;padding:20px 50px 0}.dv .v svg{width:100%}
.dd{display:grid;grid-template-columns:repeat(3,1fr);gap:26px;padding:8px 56px 10px}.dd .k{background:#f7f5ef;border:1.5px solid #cfcbc0;border-radius:6px;padding:14px 16px 6px}.dd h4{margin:0 0 4px;font-size:14px;letter-spacing:.16em;text-transform:uppercase;color:#77736a}.dd svg{width:100%;font-family:Helvetica,Arial,sans-serif}
.inf{display:grid;grid-template-columns:1.25fr 1fr 1fr;gap:44px;padding:24px 56px 40px}.inf h3{font-size:14px;letter-spacing:.16em;text-transform:uppercase;color:#77736a;margin:0 0 10px;border-bottom:1.5px solid #c9c5bb;padding-bottom:8px}
table{border-collapse:collapse;width:100%;font-size:18px}td{padding:5px 0;border-bottom:1px solid #d9d5cb}td:last-child{text-align:right;font-weight:700}.inf p,.inf li{font-size:18px;line-height:1.45}.inf ol{padding-left:0}'''
def hoja(titulo,sub,p,o,det,calls,mejoras,tela,proceso):
    vb='-330 -60 660 560'
    dets=''.join(f'<div class="k"><h4>{t}</h4><svg viewBox="0 0 340 220">{s}</svg></div>' for t,s in det)
    cl=''.join(f'<li><i>{i+1}</i><span>{t}</span></li>' for i,t in enumerate(calls))
    mj=''.join(f'<li style="display:list-item;margin-left:20px">{t}</li>' for t in mejoras)
    pr=''.join(f'<li style="display:list-item;margin-left:20px">{t}</li>' for t in proceso)
    return f'''<!doctype html><html><head><meta charset="utf-8"><style>{CSS}</style></head><body>
<div class="top"><h1>{titulo}</h1><p>{sub}</p></div>
<div class="dv"><div class="v"><svg viewBox="{vb}">{o["f"]}</svg><b>Frontal</b></div><div class="v"><svg viewBox="{vb}">{o["b"]}</svg><b>Posterior</b></div><div class="v"><svg viewBox="-160 -60 320 560">{o["s"]}</svg><b>Lateral</b></div></div>
<div class="dd">{dets}</div>
<div class="inf"><div><h3>Construcción</h3><ol>{cl}</ol><h3 style="margin-top:18px">Qué mejoró frente al concepto</h3><ul style="padding:0;margin:0">{mj}</ul></div>
<div><h3>Material y color</h3><p>{tela}</p><h3 style="margin-top:18px">Orden de proceso</h3><ol style="padding:0;margin:0;list-style:decimal">{pr}</ol></div>
<div><h3>Medidas en plano · M/L (propuesta)</h3><table><tr><td>Ancho de pecho</td><td>{p["pecho"]}</td></tr><tr><td>Largo frente / espalda</td><td>{p["largo"]} / {p["largo_esp"]}</td></tr><tr><td>Ancho de hombros</td><td>{p["hombro"]}</td></tr><tr><td>Caída de hombro</td><td>{p["caida"]:g}</td></tr><tr><td>Largo de manga</td><td>{p["manga"]:g}</td></tr><tr><td>Boca de manga</td><td>{p["boca"]}</td></tr><tr><td>Cuello ancho / rib</td><td>{p["cuello"]} / {p["rib"]:g}</td></tr></table></div></div></body></html>'''
if __name__=='__main__':
    out=sys.argv[1]
    p,o=huella()
    open(out+'/huella-v2.html','w').write(hoja('Camiseta 01 · HUELLA · versión 2','Minimalismo experimental · el diseño es lo que se retiró · sin logotipos · gris oscuro = tono original conservado',p,o,huella_det(),
      ['Sombra de bolsa: tono original. La bolsa retirada se vuelve a coser <b>por dentro</b> sobre la misma línea: el contorno es un pespunte al tono, y queda una bolsa interior útil',
       'Dobladillo soltado: banda de 3.5 cm de tono original, quiebre marcado, pespunte de seguridad a 7 mm y canto crudo',
       'Nuca: sombra de la etiqueta exterior retirada; único lugar para un signo de marca mínimo','Mangas con el mismo dobladillo soltado',
       'Cuello de rib 1×1 de 2.4 cm, doble pespunte, tapacostura de hombro a hombro','Espalda 1 cm más larga para que el bajo no suba al sentarse'],
      ['Las perforaciones del hilo se cierran al lavar el jersey: las cambié por un pespunte real al tono, que sí dura','La bolsa ya no se tira: pasa al interior. El detalle deja de ser solo imagen y se vuelve función',
       'El canto crudo ahora lleva pespunte de seguridad para que no se desteja ni se enrolle de más','Dos remates (presillas) tonales en las esquinas de la bolsa: lo único con relieve'],
      'Jersey de algodón peinado, <b>250 g/m²</b> (objetivo). Teñido pigmento en prenda, <b>Washed Black</b>; la sombra queda en negro más profundo. Alternativa: Faded Brown.',
      ['Coser completa, con bolsa, etiqueta exterior y dobladillos hilvanados','Teñido pigmento + lavado con piedra/enzima (lo cubierto se deslava menos)','Retirar bolsa, etiqueta y soltar dobladillos','Coser la bolsa por dentro; pespunte de seguridad en cantos','Suavizado final']))
    p,o=puente()
    open(out+'/puente-v2.html','w').write(hoja('Camiseta 01 · PUENTE · versión 2','Construcción · una pieza de puño a puño y paneles laterales a contrahilo enmarcan un centro al hilo · sin logotipos · rayado = dirección del tejido',p,o,puente_det(),
      ['Pieza “puente”: mangas y hombros en una sola pieza, sin costura de hombro ni de sisa, a contrahilo','Paneles laterales a contrahilo (6.5 cm en el bajo): sustituyen la costura lateral y el cuchillo de axila',
       'Costura en arco sobre el pecho que continúa hacia abajo como unión del panel: una sola línea','Cinta de espiga interior del cuello al puño; por fuera, dos pespuntes paralelos',
       'Espalda: el arco baja 6 cm más que al frente, como canesú','Dobladillos profundos de 4 cm, a una aguja'],
      ['El contrahilo se colgaba en los hombros: la cinta de espiga lo fija y, de paso, dibuja una línea del cuello al puño','El cuchillo de axila era una pieza suelta difícil de coser: ahora es un panel lateral completo, más limpio y más fácil',
       'En jersey liso el cambio de dirección casi no se nota: pasé a jersey <b>flameado</b>, donde el giro de 90° sí se ve','Dobladillos de 4 cm en vez de doble aguja: acabado de sastrería'],
      'Jersey flameado (slub) de algodón, <b>260 g/m²</b> (objetivo). Teñido en prenda, <b>Charcoal</b>: las costuras toman un tono apenas distinto. Alternativa: Stone.',
      ['Cortar puente y laterales a contrahilo; centros al hilo','Fijar la cinta de espiga antes de unir','Unir arcos y paneles; cuello; dobladillos','Teñido en prenda y lavado enzimático','Revisar que los hombros no hayan cedido']))
