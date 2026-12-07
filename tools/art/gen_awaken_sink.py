"""Poses do F despertado do Aurélio: a cada tique ele enfia a espada mais
fundo. Parte do quadro ajoelhado de skill_plunge e desce a parte de cima
(punho, mãos, ombros, cabeça) e a lâmina [2, 5, 9] px, cortando a lâmina no
chão, e acende brasa no chão em volta. Grava skill_awaken/03 e skill_sink_2/3
(tranco = pose anterior 1 px acima). Uso: python tools/art/gen_awaken_sink.py
e depois pack_frames.py heroes/wanderer."""
from pathlib import Path
from PIL import Image
ROOT = Path(__file__).resolve().parents[2] / "art_src" / "heroes" / "wanderer"
base=Image.open(str(ROOT/'skill_plunge/05.png')).convert('RGBA')
FLOOR=98; SEAM=76; BX=(108,119)
def sink(d, cracks):
    out=Image.new('RGBA',base.size,(0,0,0,0))
    lower=base.crop((0,SEAM,180,140)); out.alpha_composite(lower,(0,SEAM))
    # tira a lâmina de baixo (vai ser redesenhada mais funda)
    for y in range(SEAM,FLOOR):
        for x in range(*BX): out.putpixel((x,y),(0,0,0,0))
    # lâmina: desce d e é cortada no chão
    blade=base.crop((BX[0],SEAM,BX[1],FLOOR))
    tmp=Image.new('RGBA',(BX[1]-BX[0],FLOOR-SEAM),(0,0,0,0)); tmp.alpha_composite(blade.crop((0,0,blade.width,blade.height-d)),(0,d))
    out.alpha_composite(tmp,(BX[0],SEAM))
    # parte de cima (cabeça, tronco, braços, mãos, punho) desce d
    upper=base.crop((0,0,180,SEAM)); out.alpha_composite(upper,(0,d))
    # boca da lâmina no chão: brasa/rachadura crescendo
    px=out.load(); cx=(BX[0]+BX[1])//2
    for i,(dx,dy,c) in enumerate(cracks):
        x,y=cx+dx,FLOOR-1-dy
        if px[x,y][3]==0 or c[0]>200: px[x,y]=c
    return out
O=(40,10,6,255); R=(150,40,10,255); Y=(250,170,50,255); W=(255,240,170,255)
c1=[(-3,0,R),(-4,0,O),(-5,0,R),(3,0,R),(4,0,O),(5,0,R),(-2,0,Y),(2,0,Y),(-1,0,W),(1,0,W),(-2,1,R),(2,1,R)]
c2=c1+[(-5,0,R),(-6,0,O),(-7,0,R),(5,0,R),(6,0,O),(7,0,R),(-3,1,Y),(3,1,Y),(-1,0,W),(1,0,W)]
c3=c2+[(-8,0,R),(-9,0,O),(-10,1,R),(-11,1,O),(8,0,R),(9,1,O),(10,1,R),(11,0,O),(-4,1,R),(4,1,R),(-5,1,Y),(5,1,Y),(0,2,Y),(-2,1,W),(2,1,W)]
poses = [sink(d, c) for d, c in ((2, c1), (5, c2), (9, c3))]


def lifted(image, n):
    out = Image.new("RGBA", image.size, (0, 0, 0, 0))
    out.alpha_composite(image.crop((0, n, image.width, image.height)), (0, 0))
    return out


poses[0].save(ROOT / "skill_awaken" / "03.png")
for name, pose, before in (("skill_sink_2", poses[1], poses[0]), ("skill_sink_3", poses[2], poses[1])):
    (ROOT / name).mkdir(exist_ok=True)
    lifted(before, 1).save(ROOT / name / "00.png")
    pose.save(ROOT / name / "01.png")
    pose.save(ROOT / name / "02.png")
print("poses do despertado gravadas")
