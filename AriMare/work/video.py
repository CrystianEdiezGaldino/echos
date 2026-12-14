from PIL import Image,ImageDraw,ImageFont,ImageFilter
import subprocess
base=Image.new('RGB',(1440,800),'#f5eee1')
draw=ImageDraw.Draw(base)
def title(x,y,s,size,font='georgia',col='#252943'):
 draw.text((x,y),s,fill=col,font=ImageFont.truetype('C:/Windows/Fonts/'+font+'.ttf',size),anchor='mm')
title(720,42,'E C H O E S   O F   F A T E',19,'georgiab','#99622e')
title(720,90,'Ari   /   Estudos de movimento',36)
for x in [480,960]:draw.line((x,143,x,750),fill='#d9c8ae')
frames=[]
for j,(act,n,label) in enumerate([('Idle',90,'Repouso'),('Walk',32,'Caminhada'),('Run',22,'Corrida')]):
 x=240+j*480
 title(x,746,label,28)
 shadow=Image.new('L',base.size);ImageDraw.Draw(shadow).ellipse((x-145,673,x+145,694),fill=60);base.paste((89,58,35),(0,0,1440,800),shadow.filter(ImageFilter.GaussianBlur(11)))
 frames.append([Image.open('frames/%s%03d.png'%(act,i)).convert('RGBA') for i in range(1,n+1)])
p=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1440x800','-r','30','-i','-','-c:v','libx264','-threads','4','-crf','17','-pix_fmt','yuv420p','-movflags','+faststart','AriMare/Ari.mp4'],stdin=subprocess.PIPE)
for i in range(180):
 out=base.copy()
 for j,seq in enumerate(frames):
  f=seq[i%len(seq)];out.paste(f,(j*480,113),f)
 if i==0:out.resize((864,480)).save('preview.jpg')
 p.stdin.write(out.tobytes())
p.stdin.close();assert p.wait()==0
