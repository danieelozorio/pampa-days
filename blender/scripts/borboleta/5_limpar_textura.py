# Limpa a pintura da asa (tira restos do corpo e da antena) e espalha a cor
# para fora da borda (sem franja escura no alpha scissor). python3 com Pillow.
from PIL import Image, ImageFilter
import numpy as np
a=np.array(Image.open('/tmp/borb/asas_hi.png').convert('RGBA'))
a[:,967:,3]=0          # faixa do corpo (o corpo 3D cobre)
a[575:,925:,3]=0       # antena
m=a[:,:,3]>128
for i in range(6):
    b=np.array(Image.fromarray(np.where(m[...,None],a[:,:,:3],0).astype(np.uint8)).filter(ImageFilter.MaxFilter(5)))
    a[:,:,:3]=np.where(m[...,None],a[:,:,:3],b); m=m|(b.sum(2)>0)
Image.fromarray(a).resize((512,388),Image.LANCZOS).save('/tmp/borb/asa_tex.png')
