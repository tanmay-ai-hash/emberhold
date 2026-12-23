import wave,array,math,sys,glob
from concurrent.futures import ProcessPoolExecutor
def f(p):
    w=wave.open(p); a=array.array('h',w.readframes(w.getnframes())); c=w.getnchannels(); x=a[::c]; n=len(x)
    rms=math.sqrt(sum(v*v for v in x[::7])/len(x[::7]))/32768; pk=max(abs(v) for v in x)/32768; zc=sum((x[i]<0)!=(x[i+1]<0) for i in range(0,n-1))/n*w.getframerate()/2
    q=n//8; env=[round(math.sqrt(sum(v*v for v in x[i*q:(i+1)*q:11])/(q//11+1))/32768,2) for i in range(8)]
    return f"{p[6:]:13} {n/w.getframerate():5.1f}s peak {pk:.2f} rms {rms:.3f} brightness {zc:6.0f}Hz loop-jump {abs(x[0]-x[-1])/32768:.3f} envelope {env}"
if __name__=='__main__':
    with ProcessPoolExecutor() as e: print(*e.map(f,sorted(glob.glob('audio/*.wav'))),sep='\n')
