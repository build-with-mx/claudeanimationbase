"""Dibujos técnicos (planos a línea) de los 5 conceptos de la primera camiseta de autor.
A escala desde medidas en cm. Uso: python3 conceptos_camiseta.py <salida.html>
"""
import math, sys
S=5.6
INK='#15161a'
def X(v): return v*S
BASE=dict(pecho=61,largo=72,largo_esp=72,hombro=56,caida=5.0,manga=25,boca=22,cuello=19,rib=2.2,fdrop=9.0,bajo=61)

def geo(p,back=False):
    nw=p['cuello']/2; a=math.radians(28); L=p['manga']; so=p['boca']
    sx,sy=p['hombro']/2,p['caida']
    tx,ty=sx+L*math.cos(a), sy+L*math.sin(a)
    bx,by=tx-so*math.sin(a), ty+so*math.cos(a)
    ux=p['pecho']/2; uy=by-max(bx-ux,0)*math.tan(a)
    largo=p['largo_esp'] if back else p['largo']
    return dict(nw=nw,s=(sx,sy),t=(tx,ty),b=(bx,by),u=(ux,uy),h=(p['bajo']/2,largo),a=a,drop=(2.2 if back else p['fdrop']),largo=largo)

def outline(p,back=False,hemcurve=1.2):
    g=geo(p,back); nw=g['nw']
    r=lambda q:(X(q[0]),X(q[1])); l=lambda q:(-X(q[0]),X(q[1]))
    d=f"M{-X(nw):.1f},0 Q0,{X(g['drop']*1.9):.1f} {X(nw):.1f},0 "
    for q in (g['s'],g['t'],g['b'],g['u'],g['h']): d+="L%.1f,%.1f "%r(q)
    d+="Q0,%.1f %.1f,%.1f "%(X(g['h'][1]+hemcurve),*l(g['h']))
    for q in (g['u'],g['b'],g['t'],g['s']): d+="L%.1f,%.1f "%l(q)
    return d+"Z",g

LN=f'fill="none" stroke="{INK}" stroke-width="1.5" stroke-linejoin="round"'
ST=f'fill="none" stroke="{INK}" stroke-width="1" stroke-dasharray="3.5 2.5"'
def neck(p,g,back,raw=False):
    nw=g['nw']; rib=p['rib']; drop=g['drop']; o=''
    if not back:
        o+=f'<path d="M{-X(nw):.1f},0 Q0,{X(2.2*1.9):.1f} {X(nw):.1f},0 Q0,{X(drop*1.9):.1f} {-X(nw):.1f},0 Z" fill="#cfcabd" stroke="{INK}" stroke-width="1"/>'
    o+=f'<path d="M{-X(nw+rib*.75):.1f},{X(rib*.2):.1f} Q0,{X(drop*1.9+rib*2.9):.1f} {X(nw+rib*.75):.1f},{X(rib*.2):.1f}" {LN}/>'
    o+=f'<path d="M{-X(nw+rib*.3):.1f},{X(rib*.1):.1f} Q0,{X(drop*1.9+rib*1.6):.1f} {X(nw+rib*.3):.1f},{X(rib*.1):.1f}" fill="none" stroke="{INK}" stroke-width="{X(rib)*.75:.1f}" stroke-dasharray="1 2.4" opacity=".55"/>'
    return o
def hems(p,g,single=False,skip_bottom=False,raw=False):
    o=''; a=g['a']
    ks=[2.5] if single else [2.5,1.9]
    for sgn in (1,-1):
        tx,ty=sgn*X(g['t'][0]),X(g['t'][1]); bx,by=sgn*X(g['b'][0]),X(g['b'][1])
        if raw: continue
        for k in ks:
            ox,oy=-sgn*k*S*math.cos(a),-k*S*math.sin(a)
            o+=f'<path d="M{tx+ox:.1f},{ty+oy:.1f} L{bx+ox:.1f},{by+oy:.1f}" {ST}/>'
    if not skip_bottom and not raw:
        hx,hy=X(g['h'][0]),X(g['h'][1])
        for k in ks: o+=f'<path d="M{-hx+2:.1f},{hy-k*S:.1f} Q0,{hy-k*S+X(1.2):.1f} {hx-2:.1f},{hy-k*S:.1f}" {ST}/>'
    return o
def armholes(g):
    o=''
    for sgn in (1,-1):
        sx,sy=sgn*X(g['s'][0]),X(g['s'][1]); ux,uy=sgn*X(g['u'][0]),X(g['u'][1])
        o+=f'<path d="M{sx:.1f},{sy:.1f} Q{sx-sgn*9:.1f},{(sy+uy)/2:.1f} {ux:.1f},{uy:.1f}" {LN}/>'
    return o
def tag(n,x,y,tx=None,ty=None):
    o=''
    if tx is not None: o+=f'<path d="M{x:.0f},{y:.0f} L{tx:.0f},{ty:.0f}" stroke="#b3202a" stroke-width="1"/><circle cx="{tx:.0f}" cy="{ty:.0f}" r="2.2" fill="#b3202a"/>'
    return o+f'<circle cx="{x:.0f}" cy="{y:.0f}" r="11" fill="#b3202a"/><text x="{x:.0f}" y="{y+4.5:.0f}" text-anchor="middle" font-size="13" font-weight="700" fill="#fff" font-family="Helvetica,Arial,sans-serif">{n}</text>'
def body(d,fill='#f7f5ef'): return f'<path d="{d}" fill="{fill}" stroke="{INK}" stroke-width="1.8" stroke-linejoin="round"/>'
def clip(i,d): return f'<clipPath id="{i}"><path d="{d}"/></clipPath>'

def side(p,front=None,back=None,swing=0,extra=''):
    Lf=front or p['largo']; Lb=back or p['largo_esp']; dep=27; so=p['boca']; L=p['manga']; top=p['caida']*.6
    f=-dep/2; b=dep/2
    d=(f"M{X(-4):.1f},{X(1.5):.1f} Q{X(f-2):.1f},{X(10):.1f} {X(f-1.5):.1f},{X(26):.1f} L{X(f-.5):.1f},{X(Lf):.1f} "
       f"Q0,{X((Lf+Lb)/2+1):.1f} {X(b+1.5+swing):.1f},{X(Lb):.1f} Q{X(b+1+swing*.6):.1f},{X(45):.1f} {X(b+1):.1f},{X(22):.1f} Q{X(b+1.5):.1f},{X(6):.1f} {X(5):.1f},{X(-1):.1f} Q{X(1):.1f},{X(-1.5):.1f} {X(-4):.1f},{X(1.5):.1f} Z")
    sw=so/2
    m=(f"M{X(-sw*.55):.1f},{X(top+1):.1f} Q0,{X(top-2.5):.1f} {X(sw*.6):.1f},{X(top+1):.1f} L{X(sw):.1f},{X(top+L):.1f} Q0,{X(top+L+1.2):.1f} {X(-sw):.1f},{X(top+L):.1f} Z")
    return body(d)+extra+f'<path d="{m}" fill="#f7f5ef" stroke="{INK}" stroke-width="1.5"/>'

# ---------- los cinco conceptos ----------
def c1():  # TORSIÓN
    p=dict(BASE); o={}
    for back in (False,True):
        d,g=outline(p,back); ux,uy=X(g['u'][0]),X(g['u'][1]); hy=X(g['h'][1]); hx=X(g['h'][0])
        s=body(d)+armholes(g)+neck(p,g,back)+hems(p,g)
        if not back:   # costura que nace en la axila izquierda del usuario (derecha del dibujo) y gira hacia el frente
            x0,xe=ux,ux-X(13)
            s+=f'<path d="M{x0:.1f},{uy:.1f} Q{x0-X(2):.1f},{(uy+hy)/2:.1f} {xe:.1f},{hy+2:.1f}" {LN}/><path d="M{x0-4:.1f},{uy+3:.1f} Q{x0-X(2)-4:.1f},{(uy+hy)/2:.1f} {xe-4:.1f},{hy:.1f}" {ST}/><path d="M{x0+4:.1f},{uy+6:.1f} Q{x0-X(2)+4:.1f},{(uy+hy)/2:.1f} {xe+4:.1f},{hy:.1f}" {ST}/>'
            # manga: costura rotada al frente
            tx,ty=X(g['t'][0]),X(g['t'][1]); bx,by=X(g['b'][0]),X(g['b'][1])
            sx_,sy_=X(g['s'][0]),X(g['s'][1]); s+=f'<path d="M{(sx_+ux)/2-4:.1f},{(sy_+uy)/2+X(3):.1f} L{(tx+bx)/2-X(2.2):.1f},{(ty+by)/2+X(4.2):.1f}" {LN}/>'
            s+=tag(1,ux+40,hy-150,x0-X(3),(uy+hy)/2+20)+tag(3,tx+6,ty-34,(tx+bx)/2,(ty+by)/2-6)+tag(4,-60,hy+26,xe+30,hy-8)
        else:          # la otra costura gira hacia la espalda (en el dibujo posterior, lado derecho del usuario = derecha)
            x0,xe=ux,ux-X(13)
            s+=f'<path d="M{x0:.1f},{uy:.1f} Q{x0-X(2):.1f},{(uy+hy)/2:.1f} {xe:.1f},{hy+2:.1f}" {LN}/><path d="M{x0-4:.1f},{uy+3:.1f} Q{x0-X(2)-4:.1f},{(uy+hy)/2:.1f} {xe-4:.1f},{hy:.1f}" {ST}/><path d="M{x0+4:.1f},{uy+6:.1f} Q{x0-X(2)+4:.1f},{(uy+hy)/2:.1f} {xe+4:.1f},{hy:.1f}" {ST}/>'
            s+=f'<path d="M{X(5):.1f},{X(1.4):.1f} L{X(5.6):.1f},{X(5.4):.1f}" {LN}/>'+tag(2,X(5)+34,-22,X(5.3),X(3))
        o['b' if back else 'f']=s
    seam=f'<path d="M{X(1):.1f},{X(20):.1f} Q{X(-4):.1f},{X(48):.1f} {X(-10):.1f},{X(72):.1f}" {LN}/>'
    o['s']=side(p,extra=seam)
    return o
def c2():  # PUENTE
    p=dict(BASE,caida=6.5,manga=26,boca=23,rib=2.6); o={}
    for back in (False,True):
        d,g=outline(p,back); ux,uy=X(g['u'][0]),X(g['u'][1]); hy=X(g['h'][1])
        peak=X(17 if not back else 22); cid='c2b' if back else 'c2f'
        seamd=f"M{-ux:.1f},{uy:.1f} Q0,{2*peak-uy:.1f} {ux:.1f},{uy:.1f}"
        s=body(d)+clip(cid,d)
        # dirección de hilo: puente a contrahilo (rayado horizontal), cuerpo al hilo
        hat=''.join(f'<path d="M-400,{y} L400,{y}" stroke="{INK}" stroke-width=".6" opacity=".35"/>' for y in range(-20,int(uy)+40,7))
        s+=f'<clipPath id="{cid}y"><path d="M-400,-60 L400,-60 L400,{uy:.1f} L{ux:.1f},{uy:.1f} Q0,{2*peak-uy:.1f} {-ux:.1f},{uy:.1f} L-400,{uy:.1f} Z"/></clipPath>'
        s+=f'<g clip-path="url(#{cid})"><g clip-path="url(#{cid}y)">{hat}</g></g>'
        s+=f'<path d="{seamd}" {LN}/><path d="M{-ux+6:.1f},{uy+3:.1f} Q0,{2*peak-uy+7:.1f} {ux-6:.1f},{uy+3:.1f}" {ST}/>'
        for sgn in (1,-1):   # cuchillo (gusset) en la axila
            bx,by=sgn*X(g['b'][0]),X(g['b'][1])
            s+=f'<path d="M{sgn*ux:.1f},{uy:.1f} L{sgn*(ux-X(3.2)):.1f},{uy+X(7):.1f} L{sgn*ux:.1f},{uy+X(12):.1f}" {LN}/>'
            s+=f'<path d="M{sgn*ux:.1f},{uy:.1f} L{(sgn*ux+bx)/2+sgn*3:.1f},{(uy+by)/2+2:.1f}" {ST}/>'
        s+=neck(p,g,back)+hems(p,g)
        if not back: s+=tag(1,0,-34,0,X(12))+tag(2,-ux-52,uy+70,-ux+X(1.6),uy+X(7))+tag(3,ux-70,peak+34,ux-110,2*peak-uy+62)
        else: s+=tag(4,0,hy+26,0,hy-10)
        o['b' if back else 'f']=s
    ex=f'<path d="M{X(-13.5):.1f},{X(20):.1f} Q0,{X(27):.1f} {X(14.5):.1f},{X(24):.1f}" {LN}/>'
    o['s']=side(p,extra=ex)
    return o
def c3():  # ARCHIVO
    p=dict(BASE,manga=26); o={}
    for back in (False,True):
        d,g=outline(p,back); ux,uy=X(g['u'][0]),X(g['u'][1]); hy=X(g['h'][1]); cid='c3b' if back else 'c3f'
        s=body(d,'#b9b6ad')+clip(cid,d)+f'<g clip-path="url(#{cid})">'
        if not back:  # cara expuesta del doblez: más clara
            s+=f'<rect x="{-X(14):.1f}" y="{-10}" width="{X(28):.1f}" height="{X(36)+10:.1f}" fill="#ecebe4"/>'
            s+=f'<path d="M-400,{X(5.5):.0f} L400,{X(5.5):.0f}" stroke="#ecebe4" stroke-width="0"/>'
        else:         # hombros: decoloración de gancho
            s+=f'<path d="M{-X(40)},-20 L{X(40)},-20 L{X(40)},{X(13)} Q0,{X(3)} {-X(40)},{X(13)} Z" fill="#dedcd4"/>'
        # líneas de doblez (quiebres): verticales a 1/3 y horizontal a media altura
        for x in (-X(14),X(14)): s+=f'<path d="M{x:.1f},-20 L{x:.1f},{hy+10:.1f}" stroke="#f6f5f0" stroke-width="4"/><path d="M{x:.1f},-20 L{x:.1f},{hy+10:.1f}" stroke="{INK}" stroke-width=".7" stroke-dasharray="8 3 1.5 3"/>'
        s+=f'<path d="M-400,{X(36):.1f} L400,{X(36):.1f}" stroke="#f6f5f0" stroke-width="4"/><path d="M-400,{X(36):.1f} L400,{X(36):.1f}" stroke="{INK}" stroke-width=".7" stroke-dasharray="8 3 1.5 3"/>'
        s+='</g>'+armholes(g)+neck(p,g,back)+hems(p,g,single=True)
        if not back: s+=tag(1,-X(14)-70,X(20),-X(8),X(20))+tag(2,X(14)+86,X(48),X(14),X(48))+tag(4,-110,hy+26,-90,hy-12)
        else: s+=tag(3,0,-36,0,X(5))
        o['b' if back else 'f']=s
    o['s']=side(p)
    return o
def c4():  # PLIEGUE
    p=dict(BASE,largo=69,largo_esp=75,manga=24,pecho=62,bajo=62); o={}
    for back in (False,True):
        d,g=outline(p,back,hemcurve=(4.5 if back else .6)); ux,uy=X(g['u'][0]),X(g['u'][1]); hy=X(g['h'][1]); hx=X(g['h'][0])
        s=body(d)+armholes(g)
        if not back:
            for sgn in (1,-1): s+=f'<path d="M{sgn*X(g["nw"]+1.5):.1f},{X(2.2):.1f} L{sgn*X(g["s"][0]):.1f},{X(g["s"][1]+2.6):.1f}" {LN}/>'
            s+=tag(4,X(22)+40,-18,X(20),X(6.2))
        else:
            yk=X(13)
            s+=f'<path d="M{-X(g["s"][0])+9:.1f},{yk+X(2):.1f} Q0,{yk-X(2.5):.1f} {X(g["s"][0])-9:.1f},{yk+X(2):.1f}" {LN}/><path d="M{-X(g["s"][0])+12:.1f},{yk+X(2)+5:.1f} Q0,{yk-X(2.5)+5:.1f} {X(g["s"][0])-12:.1f},{yk+X(2)+5:.1f}" {ST}/>'
            # canesú en rib (rayado vertical fino)
            s+=clip('c4y',f'M{-X(g["s"][0])+9:.1f},{yk+X(2):.1f} Q0,{yk-X(2.5):.1f} {X(g["s"][0])-9:.1f},{yk+X(2):.1f} L{X(g["s"][0]):.1f},{X(g["s"][1]):.1f} L{X(g["nw"]):.1f},0 Q0,{X(4.2):.1f} {-X(g["nw"]):.1f},0 L{-X(g["s"][0]):.1f},{X(g["s"][1]):.1f} Z')
            s+='<g clip-path="url(#c4y)">'+''.join(f'<path d="M{x},-20 L{x},{yk+30:.0f}" stroke="{INK}" stroke-width=".6" opacity=".4"/>' for x in range(-170,171,6))+'</g>'
            # pliegue encontrado al centro
            pw=X(4)
            s+=f'<path d="M0,{yk-X(.4):.1f} L0,{hy+X(3.2):.1f}" {LN}/>'
            for sgn in (1,-1): s+=f'<path d="M{sgn*pw:.1f},{yk:.1f} L{sgn*pw*1.5:.1f},{hy+X(2.6):.1f}" stroke="{INK}" stroke-width="1" stroke-dasharray="9 4"/><path d="M{sgn*pw:.1f},{yk+2:.1f} L0,{yk+X(6):.1f}" {ST}/>'
            s+=tag(1,-X(15),yk-30,-X(8),yk+2)+tag(2,X(13),(yk+hy)/2,X(4.6),(yk+hy)/2)+tag(3,-hx-30,hy-40,-hx+2,hy-X(4))
        for sgn in (1,-1): s+=f'<path d="M{sgn*hx:.1f},{hy-X(9):.1f} L{sgn*(hx-2):.1f},{hy:.1f}" stroke="{INK}" stroke-width="2.6"/>'
        s+=neck(p,g,back)+hems(p,g)
        o['b' if back else 'f']=s
    ex=f'<path d="M{X(1):.1f},{X(22):.1f} L{X(1.5):.1f},{X(62):.1f}" {LN}/><path d="M{X(1.5):.1f},{X(62):.1f} L{X(.5):.1f},{X(69.4):.1f} M{X(1.5):.1f},{X(62):.1f} L{X(4):.1f},{X(73):.1f}" stroke="{INK}" stroke-width="1.6" fill="none"/>'
    o['s']=side(p,front=69,back=75,swing=7,extra=ex)
    return o
def c5():  # HUELLA
    p=dict(BASE,largo=74,largo_esp=74,manga=26.5); o={}
    for back in (False,True):
        d,g=outline(p,back); ux,uy=X(g['u'][0]),X(g['u'][1]); hy=X(g['h'][1]); hx=X(g['h'][0]); cid='c5b' if back else 'c5f'; a=g['a']
        s=body(d,'#dcdad2')+clip(cid,d)+f'<g clip-path="url(#{cid})">'
        dk='#a9a69c'
        # banda oscura del dobladillo soltado (bajo)
        s+=f'<path d="M-400,{hy-X(3.2):.1f} Q0,{hy-X(3.2)+X(1.2):.1f} 400,{hy-X(3.2):.1f} L400,{hy+20} L-400,{hy+20} Z" fill="{dk}"/>'
        for sgn in (1,-1):   # y de mangas
            tx,ty=sgn*X(g['t'][0]),X(g['t'][1]); bx,by=sgn*X(g['b'][0]),X(g['b'][1]); k=2.6
            ox,oy=-sgn*k*S*math.cos(a),-k*S*math.sin(a)
            s+=f'<path d="M{tx:.1f},{ty:.1f} L{bx:.1f},{by:.1f} L{bx+ox:.1f},{by+oy:.1f} L{tx+ox:.1f},{ty+oy:.1f} Z" fill="{dk}"/>'
        if not back:  # sombra de la bolsa retirada (pecho izquierdo del usuario)
            px,py,pw,ph=X(8.5),X(19),X(11.5),X(13)
            pk=f"M{px:.1f},{py:.1f} L{px+pw:.1f},{py:.1f} L{px+pw:.1f},{py+ph-X(2.2):.1f} L{px+pw/2:.1f},{py+ph:.1f} L{px:.1f},{py+ph-X(2.2):.1f} Z"
            s+=f'<path d="{pk}" fill="{dk}"/><path d="{pk}" fill="none" stroke="{INK}" stroke-width="1.4" stroke-dasharray="0.1 4" stroke-linecap="round"/>'
        else:         # sombra de etiqueta exterior retirada en nuca
            s+=f'<rect x="{-X(3.2):.1f}" y="{X(7.2):.1f}" width="{X(6.4):.1f}" height="{X(3.2):.1f}" fill="{dk}"/><rect x="{-X(3.2):.1f}" y="{X(7.2):.1f}" width="{X(6.4):.1f}" height="{X(3.2):.1f}" fill="none" stroke="{INK}" stroke-width="1.4" stroke-dasharray="0.1 4" stroke-linecap="round"/>'
        s+='</g>'
        # quiebre y perforaciones del dobladillo original
        s+=f'<path d="M{-hx+2:.1f},{hy-X(3.2):.1f} Q0,{hy-X(3.2)+X(1.2):.1f} {hx-2:.1f},{hy-X(3.2):.1f}" stroke="{INK}" stroke-width="1.3" stroke-dasharray="0.1 4" stroke-linecap="round" fill="none"/>'
        s+=armholes(g)+neck(p,g,back)
        # canto crudo: línea ondulada fina en lugar de pespunte
        s+=f'<path d="M{-hx:.1f},{hy+3:.1f} Q0,{hy+3+X(1.2):.1f} {hx:.1f},{hy+3:.1f}" stroke="{INK}" stroke-width=".7" stroke-dasharray="1.5 1.5" fill="none"/>'
        if not back: s+=tag(1,X(8.5)+X(11.5)+46,X(16),X(8.5)+X(9),X(22))+tag(2,-hx-34,hy-60,-hx+20,hy-X(1.6))+tag(4,-X(g['t'][0])+10,X(g['t'][1])-34,-X(g['t'][0])+14,X(g['t'][1])+8)
        else: s+=tag(3,X(3.2)+52,X(4),X(2),X(8.6))
        o['b' if back else 'f']=s
    o['s']=side(p,front=74,back=74)
    return o

C=[
 dict(n='01',name='TORSIÓN',cat='Patronaje',fn=c1,idea='Las camisetas tubulares de los 90 se torcían con las lavadas: la costura lateral terminaba en el frente. Aquí ese “defecto” es el patrón. No hay costuras laterales: cada una gira 13 cm, una hacia el frente y otra hacia la espalda.',
  call=['Costura lateral girada 13 cm hacia el frente, en costura plana de 3 agujas a la vista','Unión del rib de cuello desplazada del centro (5 cm a un lado)','Costura de manga girada al frente en la manga del mismo lado','Bajo recto: la torsión está en el patrón, no en la tela, así que no se deforma'],
  tela='Jersey 260 g/m², negro lavado, lavado enzimático'),
 dict(n='02',name='PUENTE',cat='Construcción',fn=c2,idea='Mangas y hombros son una sola pieza que cruza de puño a puño, sin costura de hombro ni de sisa. Va cortada a contrahilo: el mismo tejido, girado 90°, refleja la luz distinto y crea dos tonos sin teñir nada.',
  call=['Pieza “puente”: mangas + hombros en una pieza, a contrahilo (rayado = dirección del punto)','Cuchillo (rombo) en la axila para dar movimiento','Costura en arco sobre el pecho, cubierta con pespunte doble; atrás baja 5 cm más','Cuerpo al hilo, recto y cuadrado'],
  tela='Jersey 270 g/m², gris carbón teñido en prenda'),
 dict(n='03',name='ARCHIVO',cat='Tratamiento textil',fn=c3,idea='Una camiseta guardada doblada 30 años en una bodega: la cara que quedó afuera se aclaró, lo de adentro conservó el color y los dobleces quedaron marcados. Construcción clásica de los 90; todo el diseño está en el lavado.',
  call=['Rectángulo claro: la cara expuesta del doblez (28 × 36 cm)','Quiebres de doblez decolorados: dos verticales y uno horizontal','Espalda: hombros aclarados, como de años colgada en gancho','Cuerpo tubular y pespunte sencillo, como una pieza original'],
  tela='Jersey 240 g/m², gris vintage, teñido pigmento + decolorado localizado'),
 dict(n='04',name='PLIEGUE',cat='Silueta',fn=c4,idea='Arquitectura de camisa en una camiseta: frente limpio y corto; espalda con canesú de rib y un pliegue encontrado que abre volumen al caminar. De frente es sobria; de lado y de espalda tiene movimiento.',
  call=['Canesú de espalda en rib 2×2 (rayado), cortado en curva','Pliegue encontrado de 8 cm de fondo, del canesú al bajo','Bajo trasero curvo, 6 cm más largo; aberturas laterales de 9 cm','Costura de hombro adelantada 2.5 cm'],
  tela='Jersey 250 g/m², blanco envejecido; rib 2×2 al tono'),
 dict(n='05',name='HUELLA',cat='Minimalismo experimental',fn=c5,idea='El “gráfico” es lo que ya no está. Se cose con bolsa, etiqueta exterior y dobladillos; se deslava; y luego se quitan. Quedan sus sombras más oscuras y las perforaciones del hilo. Ningún logotipo, y sin embargo se reconoce a 5 metros.',
  call=['Sombra de bolsa retirada: tono original + perforaciones del pespunte','Dobladillo soltado: banda oscura de 3 cm, quiebre marcado y canto crudo','Nuca: sombra de la etiqueta exterior retirada (aquí puede ir un bordado mínimo, tono sobre tono)','Mangas con el mismo dobladillo soltado: 1.5 cm más largas'],
  tela='Jersey 250 g/m², negro lavado, teñido pigmento + lavado con piedra'),
]
CSS='''body{margin:0;width:2160px;background:#efede7;font-family:Helvetica,Arial,sans-serif;color:#15161a}
.top{background:#15161a;color:#efede7;padding:34px 56px 28px}.top h1{margin:0;font-size:44px}.top p{margin:8px 0 0;color:#a9a69d;font-size:21px}
.row{display:grid;grid-template-columns:430px 520px 520px 250px 1fr;gap:0;align-items:center;border-bottom:1.5px solid #cfcbc0;padding:10px 40px 10px 56px}
.t .n{font-size:15px;letter-spacing:.18em;color:#b3202a;font-weight:700}.t h2{margin:4px 0 2px;font-size:40px;letter-spacing:.02em}
.t .c{font-size:14px;letter-spacing:.16em;text-transform:uppercase;color:#77736a}.t p{font-size:18px;line-height:1.45;margin:12px 20px 10px 0}.t .f{font-size:15px;color:#55524b}
.v{text-align:center}.v svg{width:100%;height:auto;display:block}.v b{font-size:12px;letter-spacing:.2em;text-transform:uppercase;color:#77736a;display:block;margin-top:-8px;padding-bottom:6px}
ol{margin:0;padding:0 0 0 12px;list-style:none;font-size:17px;line-height:1.4}li{margin:0 0 10px;display:flex;gap:10px}
li i{flex:none;width:22px;height:22px;border-radius:50%;background:#b3202a;color:#fff;font-style:normal;font-weight:700;font-size:13px;display:flex;align-items:center;justify-content:center;margin-top:1px}'''
def main(out):
    rows=''
    for c in C:
        v=c['fn']()
        vb='-330 -60 660 560'
        calls=''.join(f'<li><i>{i+1}</i><span>{t}</span></li>' for i,t in enumerate(c['call']))
        rows+=f'''<div class="row"><div class="t"><div class="n">CONCEPTO {c["n"]}</div><h2>{c["name"]}</h2><div class="c">{c["cat"]}</div><p>{c["idea"]}</p><div class="f">{c["tela"]}</div></div>
<div class="v"><svg viewBox="{vb}">{v["f"]}</svg><b>Frontal</b></div><div class="v"><svg viewBox="{vb}">{v["b"]}</svg><b>Posterior</b></div>
<div class="v"><svg viewBox="-160 -60 320 560">{v["s"]}</svg><b>Lateral</b></div><ol>{calls}</ol></div>'''
    open(out,'w').write(f'<!doctype html><html><head><meta charset="utf-8"><style>{CSS}</style></head><body><div class="top"><h1>Camiseta 01 · Cinco conceptos de autor</h1><p>90s Luxury Vintage · dibujos técnicos a escala (talla base M/L) · sin logotipos · gris = zonas de distinto tono por lavado · rayado = dirección del tejido</p></div>{rows}</body></html>')
if __name__=='__main__': main(sys.argv[1])
