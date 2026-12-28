#!/usr/bin/env python3
"""Speaks data/voices.json and writes assets/audio/voice/{hi,en}/<id>.ogg and
data/voice_shapes.json (how loud each line is, 25 times a second: the mouths).

The speaker is Kokoro-82M v1.0 (Apache-2.0), run as ONNX; the package is
kokoro-multi-lang-v1_0 from the releases of github.com/k2-fsa/sherpa-onnx.
A man's voice is a mixture of the model's voices, then his chest (pitch and size),
a little room, and level (ffmpeg with rubberband). Whisper (small, same releases)
listens to every line and prints what it understood, with a likeness 0..1.

  pip install onnxruntime sherpa-onnx phonemizer espeakng-loader soundfile numpy
  make_voices.py <kokoro folder> <whisper-small folder> [line ids ...]"""
import sys,json,subprocess,os,difflib,re,unicodedata,tempfile,glob
from pathlib import Path
import soundfile as sf, sherpa_onnx as so
TMP=tempfile.mkdtemp()
import numpy as np, onnxruntime as ort, espeakng_loader, re
from phonemizer.backend.espeak.wrapper import EspeakWrapper
EspeakWrapper.set_library(espeakng_loader.get_library_path()); EspeakWrapper.set_data_path(espeakng_loader.get_data_path())
from phonemizer.backend import EspeakBackend
K=sys.argv[1].rstrip('/')+'/'
TOK={l.rstrip('\n').rsplit(' ',1)[0]:int(l.rsplit(' ',1)[1]) for l in open(K+'tokens.txt',encoding='utf8') if l.strip()}
V=np.fromfile(K+'voices.bin','<f4').reshape(-1,510,256)
o=ort.SessionOptions(); o.intra_op_num_threads=3
M=ort.InferenceSession(K+'model.onnx',o,providers=['CPUExecutionProvider'])
B={l:EspeakBackend(l,preserve_punctuation=True,with_stress=True,language_switch='remove-flags') for l in ('hi','en-gb')}
NAMES='af_alloy af_aoede af_bella af_heart af_jessica af_kore af_nicole af_nova af_river af_sarah af_sky am_adam am_echo am_eric am_fenrir am_liam am_michael am_onyx am_puck am_santa bf_alice bf_emma bf_isabella bf_lily bm_daniel bm_fable bm_george bm_lewis ef_dora em_alex em_santa ff_siwis hf_alpha hf_beta hm_omega hm_psi if_sara im_nicola jf_alpha jf_gongitsune jf_nezumi jf_tebukuro jm_kumo pf_dora pm_alex pm_santa zf_xiaobei zf_xiaoni zf_xiaoxiao zf_xiaoyi zm_yunjian zm_yunxi zm_yunxia zm_yunyang'.split()
def phon(t,lang):
    p=B[lang].phonemize([t.replace('।','.')])[0].strip()
    if lang=='en-gb': p=p.replace('əʊ','Q').replace('eɪ','A').replace('aɪ','I').replace('aʊ','W').replace('ɔɪ','Y').replace('tʃ','ʧ').replace('dʒ','ʤ').replace('r','ɹ').replace('e','ɛ') if False else p.replace('tʃ','ʧ').replace('dʒ','ʤ')
    else: p=p.replace('tʃ','ʧ').replace('dʒ','ʤ')
    return p
def say(t,lang,mix,speed=1.0):
    p=phon(t,lang); ids=[TOK[c] for c in p if c in TOK]; lost={c for c in p if c not in TOK}
    s=sum(w*V[NAMES.index(n)][len(ids)] for n,w in mix.items())
    a=M.run(None,{M.get_inputs()[0].name:np.array([[0]+ids+[0]],np.int64),M.get_inputs()[1].name:s[None].astype('f4'),M.get_inputs()[2].name:np.array([speed],'f4')})[0].ravel()
    return a,p,lost
W=sys.argv[2].rstrip('/')+'/small-'
def rec(l): return so.OfflineRecognizer.from_whisper(encoder=W+'encoder.int8.onnx',decoder=W+'decoder.int8.onnx',tokens=W+'tokens.txt',language=l,num_threads=2)
R={'hi':rec('hi'),'en-gb':rec('en')}
def hear(a,l):
    st=R[l].create_stream(); st.set_option('max_tokens_per_second','30'); st.accept_waveform(24000,a); R[l].decode_stream(st); return st.result.text
def pitch(a,r=24000):
    out=[]
    for i in range(0,len(a)-1024,512):
        f=a[i:i+1024]
        if (f**2).mean()<1e-3: continue
        c=np.correlate(f,f,'full')[1023:]; lo,hi=int(r/300),int(r/60); k=lo+c[lo:hi].argmax()
        if c[k]>.4*c[0]: out.append(r/k)
    return round(float(np.median(out))) if out else 0
REPO=str(Path(__file__).resolve().parents[2])+'/'
D=json.load(open(REPO+'data/voices.json'))['lines']
# speaker: Hindi mixture, English mixture, pitch, formant scale (<1 = bigger man), speed
WHO={
 'pratap':({'hm_omega':.65,'am_onyx':.35},{'bm_george':.55,'am_onyx':.45},.97,.93,.92),
 'amar':({'hm_omega':.6,'am_michael':.4},{'bm_george':.7,'am_michael':.3},1.08,1.0,.98),
 'bahlol':({'hm_omega':.5,'am_onyx':.5},{'bm_lewis':.6,'am_onyx':.4},.84,.86,.93),
 'salar':({'hm_omega':.6,'am_fenrir':.4},{'bm_fable':.7,'am_fenrir':.3},1.04,.98,1.06),
 'kiladar':({'hm_omega':.6,'bm_lewis':.4},{'bm_lewis':1},.92,.92,.92),
 'abdulla':({'hm_omega':.4,'am_onyx':.6},{'am_onyx':1},.76,.80,.88),
 'faujdar':({'hm_omega':.7,'bm_daniel':.3},{'bm_daniel':1},.90,.94,.90),
 'harawal':({'hm_omega':.5,'am_fenrir':.5},{'am_fenrir':.5,'bm_lewis':.5},.86,.88,1.0),
 'sultan':({'hm_omega':.8,'am_echo':.2},{'bm_fable':.5,'bm_lewis':.5},.88,.90,.94),
 'guard_a':({'hm_omega':1},{'bm_daniel':.5,'am_michael':.5},.94,.95,1.02),
 'guard_b':({'hm_omega':.5,'am_michael':.5},{'am_eric':.5,'bm_lewis':.5},.88,.90,1.04),
 'guard_c':({'hm_omega':.6,'am_liam':.4},{'am_liam':.5,'bm_daniel':.5},1.02,1.0,1.06),
 'men':({'hm_omega':1},{'bm_george':1},1.0,1.0,1.0)}
def ff(src,dst,af): subprocess.run(['ffmpeg','-y','-loglevel','error','-i',src,'-af',af,'-ar','24000','-ac','1']+(['-c:a','libvorbis','-q:a','4'] if dst.endswith('ogg') else [])+[dst],check=True)
def norm(t): return re.sub(r'[^\w]','',unicodedata.normalize('NFC',t).lower())
def like(a,b): return difflib.SequenceMatcher(None,norm(a),norm(b)).ratio()
EN={'Mewar':'Mevaar','Pratap':'Prataap',"Kiladar":'Killahdaar','Faujdar':'Fowjdaar'}
def spoken(t,l):
    if l=='hi': return unicodedata.normalize('NFD',t).replace('\u0916\u093c','\u0916').replace('\u0915\u093c','\u0915').replace('\u0917\u093c','\u0917')
    for a,b in EN.items(): t=t.replace(a,b)
    return t
def make(i,l):
    who,hi,en=D[i]; mh,me,p,f,sp=WHO[who]; t=hi if l=='hi' else en
    a,_,lost=say(spoken(t,l),'hi' if l=='hi' else 'en-gb',mh if l=='hi' else me,sp); a=a/np.abs(a).max()*.9
    nz=np.nonzero(np.abs(a)>.015)[0]; a=a[max(0,nz[0]-600):nz[-1]+1800]
    tmp=f'{TMP}/{l}_{i}.wav'; one=a.astype('f4')
    if who=='men':     # a dozen throats, no two alike
        n=len(a)+9000; m=np.zeros(n); r=np.random.default_rng(5)
        for k in range(12):
            sf.write(tmp,a,24000); ff(tmp,TMP+'/m.wav',f'rubberband=pitch={r.uniform(.8,1.15):.3f}:tempo={r.uniform(.94,1.06):.3f}'); b=sf.read(TMP+'/m.wav')[0]; o=r.integers(0,3000); b=b[:n-o]; m[o:o+len(b)]+=b*r.uniform(.4,1)
        a=m/np.abs(m).max()*.9; p=f=1
    sf.write(tmp,a,24000); out=REPO+f'assets/audio/voice/{l}/{i}.ogg'
    size=f'asetrate=24000*{f},aresample=24000,rubberband=pitch={p/f:.4f}:tempo={1/f:.4f}' if f!=1 else f'rubberband=pitch={p}'
    ff(tmp,out,size+',highpass=f=70,equalizer=f=160:t=q:w=1:g=2.5,equalizer=f=3200:t=q:w=1.2:g=2,acompressor=threshold=-20dB:ratio=3:attack=8:release=120:makeup=2,aecho=0.9:0.5:38|71:0.10|0.06,loudnorm=I=-17:TP=-2:LRA=7,afade=t=in:d=0.01')
    y=sf.read(out)[0].astype('f4'); h=hear(one if who=='men' else y,l if l=='hi' else 'en-gb'); return like(h,t),h,len(y)/24000,pitch(y),lost

if __name__=='__main__':
    for i in D:
        if len(sys.argv)>3 and i not in sys.argv[3:]: continue
        for l in ('hi','en'):
            r=make(i,l); print(l,i,'%.2f'%r[0],'%.1fs F0 %d |'%(r[2],r[3]),r[1],r[4] or '',flush=True)
    R=REPO
    o={}; t={}
    for f in sorted(glob.glob(R+'assets/audio/voice/*/*.ogg')):
        l=f.split('/')[-2]; a=np.frombuffer(subprocess.run(['ffmpeg','-loglevel','error','-i',f,'-f','f32le','-ac','1','-ar','24000','-'],capture_output=True).stdout,'f4')
        n=len(a)//960+1; r=np.array([np.sqrt((a[i*960:(i+1)*960]**2).mean()) if len(a[i*960:]) else 0 for i in range(n)]); r=np.convolve(r,[.2,.6,.2],'same'); r=(r/np.percentile(r,92)).clip(0,1)
        o[os.path.basename(f)[:-4]+'_'+l]=''.join(str(int(round(9*x))) for x in r); t[l]=t.get(l,0)+len(a)/24000
    json.dump(o,open(R+'data/voice_shapes.json','w')); print(len(o),t)
