# cerca cose che spariscono e ricompaiono: pixel (240x135) che cambiano di colpo e tornano uguali entro 6 fotogrammi
import subprocess,sys
from concurrent.futures import ThreadPoolExecutor
FF=r"C:\Users\vincinefra\AppData\Local\Microsoft\WinGet\Packages\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe\ffmpeg-9.1-full_build\bin\ffmpeg.exe"
W,H=240,135
def f(p):
    d=subprocess.run([FF,"-nostdin","-loglevel","error","-i",p,"-vf",f"scale={W}:{H}:flags=area,format=gray","-f","rawvideo","-"],capture_output=True).stdout
    n=len(d)//(W*H); F=[d[i*W*H:(i+1)*W*H] for i in range(n)]; ev=[]
    for i in range(n-7):
        a,b=F[i],F[i+1]; c=[j for j in range(W*H) if abs(a[j]-b[j])>28]
        if not 8<len(c)<W*H*.25: continue
        for k in range(2,7):
            g=F[i+k]; r=[j for j in c if abs(a[j]-g[j])<8]
            if len(r)>=8 and len(r)>.5*len(c):
                ev.append((i,len(r),sum(j%W for j in r)//len(r)*8,sum(j//W for j in r)//len(r)*8)); break
    return p.replace("\\","/").split("/")[-1],n,len(ev),ev[::max(1,len(ev)//6)][:7]
