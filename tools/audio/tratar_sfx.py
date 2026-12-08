"""Trata um WAV bruto do Stable Audio: passa-alta, corta silêncio, corta cauda por RMS, fade e normaliza."""
import sys, subprocess, wave, numpy as np
src, dst, hp = sys.argv[1], sys.argv[2], float(sys.argv[3])
raw = subprocess.run(["ffmpeg","-loglevel","error","-i",src,"-af",f"highpass=f={hp}:poles=2,highpass=f={hp}:poles=2","-ac","1","-ar","44100","-f","f32le","-"],capture_output=True,check=True).stdout
d = np.frombuffer(raw, np.float32).astype(np.float64)
sr=44100; win=int(sr*0.01)
env=np.array([np.sqrt(np.mean(d[i:i+win]**2)+1e-12) for i in range(0,len(d),win)])
db=20*np.log10(env/env.max())
start=max(0,(np.argmax(db>-40)-1)*win)
end=(np.where(db>-48)[0][-1]+2)*win
d=d[start:min(end,len(d))]
fi=int(sr*0.003); d[:fi]*=np.linspace(0,1,fi)
fo=min(int(sr*0.06),len(d)//3); d[-fo:]*=np.linspace(1,0,fo)**2
d*=10**(-1/20)/np.abs(d).max()
w=wave.open(dst,'wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(sr)
w.writeframes((d*32767).astype(np.int16).tobytes());w.close()
print(f"{dst} {len(d)/sr:.2f}s")
