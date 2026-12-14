"""Conecta con el motor de formfabric (patrones y simulación de tela) desde Python.

Rutas, todas cambiables con variables de entorno:
  FORMFABRIC_DIR   carpeta del repositorio formfabric (por defecto /home/user/build-with-mx/formfabric)
  FF_MOTOR_DIR     carpeta con ffb_engine.abi3.so (por defecto .herramientas/formfabric-motor del repo)
El LEEME de esta carpeta explica cómo compilar el motor.
"""
import sys, os, json
_AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(_AQUI, '..', '..', '..', '..'))
FORMFABRIC = os.environ.get('FORMFABRIC_DIR', '/home/user/build-with-mx/formfabric')
MOTOR = os.environ.get('FF_MOTOR_DIR', os.path.join(RAIZ, '.herramientas', 'formfabric-motor'))
if not os.path.exists(os.path.join(MOTOR, 'ffb_engine.abi3.so')):
    sys.exit(f'Falta el motor de formfabric en {MOTOR}. Mira el LEEME de prenda3d para compilarlo.')
os.environ.setdefault('FF_BODIES_DIR', os.path.join(FORMFABRIC, 'assets', 'bodies'))
sys.path.insert(0, MOTOR); sys.path.insert(0, os.path.join(FORMFABRIC, 'python'))
import formfabric as ff
from formfabric import commands as c
cl = ff.connect(); ff.use(cl)
