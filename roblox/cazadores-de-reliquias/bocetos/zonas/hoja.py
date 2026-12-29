# Las cuatro postales juntas (2 x 2, cada una a 960 x 540) para escoger de un vistazo.
from PIL import Image
from pathlib import Path
aqui = Path(__file__).resolve().parent; hoja = Image.new('RGB', (1920, 1080))
for i, n in enumerate(('desierto', 'nieve', 'volcan', 'mar')):
    hoja.paste(Image.open(aqui / f'{n}.png').convert('RGB').resize((960, 540), Image.NEAREST), ((i % 2) * 960, (i // 2) * 540))
hoja.save(aqui / 'hoja.png')
