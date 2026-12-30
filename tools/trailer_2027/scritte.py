import re,subprocess
FF=r"C:\Users\vincinefra\AppData\Local\Microsoft\WinGet\Packages\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe\ffmpeg-9.1-full_build\bin\ffmpeg.exe"
src=open("C:/Users/vincinefra/Documents/game/tools/pixel_font.py",encoding="utf8").read()
G={m.group(2):m.group(3).split() for m in re.finditer(r"""^\s+(['"])(.)\1: "([01 ]+)",""",src,re.M)}
PAL={'osso':[(0,(255,250,238)),(1,(206,190,170))],
'cromo':[(0,(255,255,255)),(.42,(120,190,255)),(.5,(30,30,90)),(.58,(255,110,200)),(1,(255,225,130))]}
def col(p,t):
    st=PAL[p]
    for (a,ca),(b,cb) in zip(st,st[1:]):
        if t<=b: k=(t-a)/(b-a); return tuple(int(x+(y-x)*k) for x,y in zip(ca,cb))
    return st[-1][1]
def word(nome,righe,u,pal):
    if isinstance(righe,str): righe=[righe]
    pad=3; W=max(len(r) for r in righe)*6-1+pad*2; H=len(righe)*11-4+pad*2
    on=set()
    for n,r in enumerate(righe):
        ox=pad+(W-pad*2-(len(r)*6-1))//2
        for i,ch in enumerate(r):
            for y,row in enumerate(G.get(ch,[])):
                for x,b in enumerate(row):
                    if b=='1': on.add((ox+i*6+x,pad+n*11+y))
    w,h=W*u,H*u; o=max(2,u*2//3); buf=bytearray(w*h*4)
    def riemp(x0,y0,x1,y1,c):
        x0=max(0,x0);x1=min(w,x1)
        seg=bytes(c)*(x1-x0)
        for y in range(max(0,y0),min(h,y1)): buf[(y*w+x0)*4:(y*w+x1)*4]=seg
    ombra=(70,8,60,255) if pal=='cromo' else (8,4,14,200)
    for x,y in on: riemp(x*u-o+u,y*u-o+u,x*u+u+o+u,y*u+u+o+u,ombra)
    for x,y in on: riemp(x*u-o,y*u-o,x*u+u+o,y*u+u+o,(8,4,14,255))
    for x,y in on:
        ry=(y-pad)%11
        for k in range(u): riemp(x*u,y*u+k,x*u+u,y*u+k+1,col(pal,(ry*u+k)/(7*u-1))+(255,))
    subprocess.run([FF,"-y","-loglevel","error","-f","rawvideo","-pix_fmt","rgba","-s",f"{w}x{h}","-i","-","-frames:v","1",nome+".png"],input=bytes(buf),check=True); print(nome,w,h)
word("w1","THE MIDDLE AGES.",10,'osso')
word("w2",["SOMETHING IS WRONG","WITH THE SKY."],10,'osso')
word("w3",["THE FUTURE","IS BREAKING IN"],14,'cromo')
word("w4",["THINGS HAPPEN HERE."],10,'osso')
word("w5",["NOBODY WARNS YOU."],10,'osso')
word("w6",["FIGHT BACK"],16,'cromo')
word("w7",["FREE DEMO ON ITCH.IO"],11,'osso')
word("w8",["DEMO: ACT I. THIS TRAILER ALSO SHOWS THE FULL GAME."],4,'osso')
word("w9",["THEY GET BIGGER"],14,'cromo')
