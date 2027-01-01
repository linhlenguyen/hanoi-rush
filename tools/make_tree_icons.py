# Draws the icons of the gyms' skill tree (scripts/gym_tree.gd) that make_icons.py does not. Run from the project folder.
from PIL import Image, ImageDraw
D = OUT = 'assets/icons/'
K=(23,26,33,255)
def new():
    m=Image.new('RGBA',(24,24),(0,0,0,0)); return m,ImageDraw.Draw(m)
def rim(m):
    o=m.copy(); p=m.load(); q=o.load()
    for y in range(24):
        for x in range(24):
            if p[x,y][3]==0 and any(0<=x+a<24 and 0<=y+b<24 and p[x+a,y+b][3] for a,b in((1,0),(-1,0),(0,1),(0,-1))): q[x,y]=K
    return o
def save(n,m,r=True): (rim(m) if r else m).save(OUT+n+'.png')
def heart(n,hue,bars):
    m=Image.open(D+'stamina.png').convert('RGBA'); p=m.load()
    import colorsys
    for y in range(24):
        for x in range(24):
            r,g,b,a=p[x,y]
            h,s,v=colorsys.rgb_to_hsv(r/255,g/255,b/255)
            if a and s>.35 and v>.3:
                R,G,B=colorsys.hsv_to_rgb(hue,s*.92,v); p[x,y]=(int(R*255),int(G*255),int(B*255),a)
    d=ImageDraw.Draw(m)
    w=bars*3+1
    if bars:
        d.rectangle([23-w,15,23,23],fill=K)
        for i in range(bars): d.rectangle([24-w+i*3,16,25-w+i*3,22],fill='#ffffff')
    else: # a plus
        d.rectangle([14,15,23,23],fill=K); d.rectangle([18,16,19,22],fill='#fff'); d.rectangle([15,18,22,19],fill='#fff'); 
    m.save(OUT+n+'.png')
heart('stamina2',.37,0); heart('stamina3',.78,0); heart('stamina_p',.08,0); heart('stamina_t',.57,0); heart('stamina_s',.94,0)
# fuel saver: pump and leaf
m,d=new(); d.rectangle([3,4,12,20],fill='#d8432e'); d.rectangle([5,6,10,10],fill='#c9e4ee'); d.rectangle([2,20,13,21],fill='#8f2a22'); d.line([13,12,15,12,15,17,17,17,17,15],fill='#8a8f9c')
d.ellipse([13,3,21,11],fill='#3fb062'); d.rectangle([13,3,16,6],fill='#3fb062'); d.line([14,4,19,9],fill='#bff0c9'); d.line([19,9,20,13],fill='#23703f'); save('saver',m)
# light eater: bowl with a clock
m,d=new(); d.pieslice([2,4,20,22],0,180,fill='#d8432e'); d.rectangle([2,12,20,13],fill='#f6f3ea'); d.line([4,11,18,11],fill='#ffd35c'); d.rectangle([7,21,15,21],fill='#8f2a22')
for x in(5,9): d.line([x,4,x+1,6,x,8],fill='#c3cad4')
d.ellipse([12,1,21,10],fill='#f6f3ea',outline='#4a8fd8'); d.line([16,3,16,6,19,6],fill='#23262e'); save('linger',m)
# second wind: a golden heart with wings
m,d=new()
for s in(0,1):
    f=(lambda x:23-x) if s else (lambda x:x)
    for y,a,b in((6,1,7),(7,1,7),(8,2,7),(9,1,7),(10,2,7),(11,3,7),(12,3,7),(13,5,7)): 
        d.line([f(a),y,f(b),y],fill='#f6f3ea' if y%3 else '#c3cad4')
d.ellipse([6,5,12,11],fill='#ffd35c'); d.ellipse([11,5,17,11],fill='#ffd35c'); d.polygon([(6,9),(17,9),(12,18),(11,18)],fill='#ffd35c'); d.polygon([(13,15),(17,9),(15,9),(11,18)],fill='#f0a63c'); d.rectangle([8,7,9,8],fill='#fff6d8'); save('wind',m)
# steady stack
m,d=new()
for x,y,w,h,c,e in((3,15,17,7,'#b9854f','#8a5a34'),(5,8,13,7,'#cf9d62','#a06c3c'),(7,2,9,6,'#e0b67c','#b9854f')):
    d.rectangle([x,y,x+w-1,y+h-1],fill=c); d.line([x,y+h-1,x+w-1,y+h-1],fill=e); 
d.rectangle([11,2,12,21],fill='#3fb062'); d.line([3,15,19,15],fill='#7a4d2b'); d.line([5,8,17,8],fill='#8a5a34'); save('stack',m)
# pack mule: a full crate and a plus
m,d=new(); d.rectangle([2,8,17,21],fill='#cf9d62'); d.rectangle([2,12,17,12],fill='#8a5a34'); d.rectangle([2,17,17,17],fill='#8a5a34'); d.rectangle([2,8,3,21],fill='#b9854f'); d.rectangle([16,8,17,21],fill='#b9854f'); d.rectangle([5,4,9,7],fill='#4a8fd8'); d.rectangle([10,5,13,7],fill='#d8432e')
d.rectangle([13,1,22,10],fill=K); d.rectangle([17,2,18,9],fill='#ffd35c'); d.rectangle([14,5,21,6],fill='#ffd35c'); save('mule',m)
# small talk: a bubble and a coin
m,d=new(); d.rounded_rectangle([2,2,18,13],3,fill='#f6f3ea'); d.polygon([(5,13),(10,13),(5,18)],fill='#f6f3ea')
for x in(6,10,14): d.rectangle([x,7,x+1,8],fill='#4a8fd8')
d.ellipse([12,11,21,20],fill='#ffd35c',outline='#c08a24'); d.rectangle([16,13,17,18],fill='#c08a24'); save('chat',m)
# tuck in: a speedometer
m,d=new(); d.ellipse([2,3,21,22],fill='#c3cad4'); d.ellipse([4,5,19,20],fill='#274f8a'); d.rectangle([2,18,21,23],fill=(0,0,0,0)); d.rectangle([3,17,20,18],fill='#c3cad4')
for x,y in((6,13),(8,8),(12,6),(15,8)): d.rectangle([x,y,x,y+1],fill='#f6f3ea')
d.rectangle([16,11,18,13],fill='#d8432e'); d.line([11,15,16,9],fill='#ffd35c',width=2); d.rectangle([10,14,12,16],fill='#f6f3ea'); save('tuck',m)
# good name: a medal
m,d=new(); d.polygon([(5,1),(10,1),(13,10),(9,10)],fill='#4a8fd8'); d.polygon([(18,1),(13,1),(10,10),(14,10)],fill='#274f8a'); d.ellipse([5,8,18,21],fill='#ffd35c',outline='#c08a24')
for y,a,b in((11,11,12),(12,11,12),(13,8,15),(14,9,14),(15,10,13),(16,9,14),(17,9,10),(17,13,14)): d.line([a,y,b,y],fill='#f6f3ea')
save('medal',m)
# regulars: people, one calling
m,d=new()
for x,y,sh,sk,hr in((1,8,'#3fb062','#e0a882','#3a2a20'),(14,8,'#9a6fc0','#f5c890','#23262e'),(7,5,'#4a8fd8','#f5c890','#5a3a24')):
    d.rounded_rectangle([x,y+8,x+8,21],2,fill=sh); d.rectangle([x+2,y+2,x+6,y+6],fill=sk); d.rectangle([x+2,y,x+6,y+2],fill=hr); d.point([(x+3,y+4),(x+5,y+4)],fill='#23262e')
d.rectangle([17,1,21,5],fill='#f6f3ea'); d.point([(18,6)],fill='#f6f3ea'); d.rectangle([19,2,19,3],fill='#d8432e'); d.point([(19,4)],fill='#d8432e'); save('regulars',m)
# back on your feet: a boot and an arrow up
m,d=new(); d.rectangle([3,6,10,17],fill='#8a5a34'); d.rounded_rectangle([3,13,18,20],2,fill='#8a5a34'); d.rectangle([2,20,19,21],fill='#23262e'); d.rectangle([2,20,19,20],fill='#c3cad4'); d.rectangle([3,6,10,7],fill='#cf9d62')
for y in(10,13): d.line([6,y,10,y],fill='#f6f3ea')
d.polygon([(17,1),(22,6),(12,6)],fill='#3fb062'); d.rectangle([15,6,19,11],fill='#3fb062'); save('feet',m)
# wet grip: a tyre throwing water
m,d=new(); d.ellipse([5,1,20,16],fill='#3a4048'); d.ellipse([8,4,17,13],fill='#c3cad4'); d.ellipse([11,7,14,10],fill='#3a4048')
for x,y in((7,3),(12,1),(18,3),(5,8),(20,8),(7,14),(18,14)): d.point([(x,y)],fill='#8a8f9c')
d.rectangle([1,17,22,19],fill='#4a8fd8'); d.rectangle([3,20,20,21],fill='#274f8a')
for x,y in((2,12),(4,15),(21,13),(1,15)): d.rectangle([x,y,x+1,y+1],fill='#8fd8ee')
save('wet',m)
# iron rider: a riveted steel plate
m,d=new(); d.polygon([(3,3),(20,3),(20,12),(17,18),(12,21),(11,21),(6,18),(3,12)],fill='#c3cad4'); d.polygon([(12,3),(20,3),(20,12),(17,18),(12,21)],fill='#8a8f9c')
for x,y in((5,5),(17,5),(5,11),(17,11),(11,18)): d.rectangle([x,y,x+1,y+1],fill='#4a505c')
for y,a,b in((7,11,12),(8,11,12),(9,10,13),(10,8,15),(11,9,14),(12,10,13),(13,9,14),(14,9,10),(14,13,14)): d.line([a,y,b,y],fill='#ffd35c')
save('iron',m)
