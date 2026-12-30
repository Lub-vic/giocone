# monta.py [uscita]: taglia le riprese sulle battute (105 bpm) e monta il trailer
import subprocess,os,re,sys,json
from concurrent.futures import ThreadPoolExecutor
FF=r"C:\Users\vincinefra\AppData\Local\Microsoft\WinGet\Packages\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe\ffmpeg-9.1-full_build\bin\ffmpeg.exe"
PZ=sys.argv[3] if len(sys.argv)>3 else "pz"; B=60/105*4; G="eq=gamma=1.36:contrast=1.10:saturation=1.12"
J=json.load(open(sys.argv[2] if len(sys.argv)>2 else "scaletta.json")); os.makedirs(PZ,exist_ok=True)
def ff(*a): 
    r=subprocess.run([FF,"-nostdin","-y","-loglevel","error",*a],capture_output=True,text=True)
    if r.returncode: print(r.stderr[-600:]); raise SystemExit(1)
def fr(b): return round(b*B*30)
def mark(g,i):
    m=re.search(r"REGIA %s da (\d+)"%i,open(g+".txt",encoding="utf8",errors="ignore").read()); return int(m.group(1))
pos=0; pezzi=[]; suoni=[]
for n,q in enumerate(J["scene"]):
    a,b=fr(pos),fr(pos+q["b"]); q["n"]=n; q["f"]=b-a; q["t"]=a/30; pezzi.append(q); pos+=q["b"]
def fai(q):
    d=q["f"]/30; out=f"{PZ}/{q['n']:02d}.mp4"
    inp=["-framerate",str(30*q.get("vel",1)),"-start_number",str(q["da"]),"-i",q["dir"]+"/%04d.jpg"] if "dir" in q else ["-loop","1","-framerate","30","-i",q["img"]]
    v=f"[0:v]scale=1920:1080,{q.get('filtro',G)},fps=30,setsar=1"
    if q.get("lampo"): v+=",fade=t=in:st=0:d=0.22:color=white"
    if q.get("entra"): v+=f",fade=t=in:st=0:d={q['entra']}"
    if q.get("esce"): v+=f",fade=t=out:st={d-q['esce']:.3f}:d={q['esce']}"
    v+=",scale=in_range=auto:out_range=tv:out_color_matrix=bt709,format=yuv420p,setparams=range=tv:colorspace=bt709:color_primaries=bt709:color_trc=bt709[v0]"; k=1
    for w in q.get("scritte",[]):      # [file, da, a, y, larghezza]
        inp+=["-loop","1","-framerate","30","-t",f"{d:.3f}","-i",w[0]]
        sc=f",scale={w[4]}:-1:flags=neighbor" if len(w)>4 else ""
        v+=f";[{k}:v]format=rgba{sc},fade=t=in:st={w[1]}:d=0.12:alpha=1,fade=t=out:st={w[2]-.25}:d=0.25:alpha=1[w{k}];[v{k-1}][w{k}]overlay=(W-w)/2:{w[3]}:enable='between(t,{w[1]},{w[2]})'[v{k}]"; k+=1
    ch=json.dumps([inp,v,q["f"]]); fc=out+".txt"
    if os.path.exists(out) and os.path.exists(fc) and open(fc).read()==ch: return
    ff(*inp,"-filter_complex",v,"-map",f"[v{k-1}]","-frames:v",str(q["f"]),"-an","-c:v","libx264","-preset","fast","-crf","16","-threads","4","-pix_fmt","yuv420p","-r","30",out); open(fc,"w").write(ch)
with ThreadPoolExecutor(3) as e: list(e.map(fai,pezzi))
open(PZ+"/l.txt","w").write("".join(f"file '{q['n']:02d}.mp4'\n" for q in pezzi))
ff("-f","concat","-safe","0","-i",PZ+"/l.txt","-c","copy",PZ+"/video.mp4")
tot=fr(pos)/30
inp=["-i",PZ+"/video.mp4","-i","C:/Users/vincinefra/Documents/game/godot/audio/musica/freevillage.mp3"]
ms=J["musica"]; t0=ms["bar"]*B
f=[f"[1:a]aresample=48000,aloop=loop=1:size=3949714,atrim=start={ms['da_bar']*B:.4f}:duration={tot-t0:.3f},asetpts=PTS-STARTPTS,volume='{ms['vol']}*if(lt(t,{(ms['botto']-ms['bar'])*B:.3f}),0.5,1)':eval=frame,afade=t=in:d=1.2,afade=t=out:st={tot-t0-2.6:.3f}:d=2.6,adelay={int(t0*1000)}:all=1,aresample=48000,aformat=channel_layouts=stereo,asetpts=N/SR/TB,apad=whole_dur={tot}[m]"]
k=2; nomi=["[m]"]
for q in pezzi:
    if "dir" not in q or q.get("muto"): continue
    g,i=q.get("audio",q["dir"]).split("/"); st=(mark(g,i.replace("_film","").replace("_b",""))+q["da"])/30
    inp+=["-ss",f"{st:.3f}","-t",f"{q['f']/30:.3f}","-i",g+".avi"]
    d=q["f"]/30; f.append(f"[{k}:a]asetpts=PTS-STARTPTS,volume={q.get('vol',1.0)},afade=t=in:d=0.06,afade=t=out:st={d-.15:.3f}:d=0.15,adelay={int(q['t']*1000)}:all=1,aresample=48000,aformat=channel_layouts=stereo,asetpts=N/SR/TB,apad=whole_dur={tot}[s{k}]"); nomi.append(f"[s{k}]"); k+=1
for s in J.get("suoni",[]):      # [file, battuta, volume]
    inp+=["-i",s[0]]; f.append(f"[{k}:a]volume={s[2]},adelay={int(s[1]*B*1000)}:all=1,aresample=48000,aformat=channel_layouts=stereo,asetpts=N/SR/TB,apad=whole_dur={tot}[s{k}]"); nomi.append(f"[s{k}]"); k+=1
f.append("".join(nomi)+f"amix=inputs={len(nomi)}:normalize=0:duration=longest,atrim=duration={tot:.3f},volume={J.get("gain",1)},alimiter=limit=0.84:level=false,aresample=48000[a]")
ff(*inp,"-filter_complex",";".join(f),"-map","[a]",PZ+"/audio.wav")
ff("-i",PZ+"/video.mp4","-i",PZ+"/audio.wav","-map","0:v","-map","1:a","-c:v","libx264","-preset","medium","-crf",str(J.get("crf",18)),"-pix_fmt","yuv420p","-c:a","aac","-b:a","256k","-movflags","+faststart",sys.argv[1])
print("durata",tot)
