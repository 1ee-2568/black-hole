"""Original stereo score, 48 kHz. Run using Blender Python or python + numpy."""
from pathlib import Path
import wave
import numpy as np

root=Path(__file__).resolve().parent
rate=48000
t=np.arange(rate*20)/rate
rng=np.random.default_rng(704)
tau=2*np.pi
def fade(a,b):
 x=np.clip((t-a)/(b-a),0.,1.)
 return x*x*(3-2*x)
def phase(freq):
 return np.cumsum(np.broadcast_to(freq,t.shape))*tau/rate
def band(center,width):
 f=np.fft.rfftfreq(len(t),1/rate)
 spectrum=np.exp(-.5*((f-center)/width)**2)*np.exp(1j*rng.uniform(0,tau,len(f)))
 x=np.fft.irfft(spectrum)
 return x/x.std()

# A low C pedal with a slowly falling octave, crossed fifths and bowed partials.
rise=fade(.4,18.8)
breath=.84+.16*np.cos(tau*(.095*t+.003*t*t))
sub=phase(32.70-.27*rise+.045*np.sin(1.2*t))
fall=phase(65.4*np.exp2(-rise))
bed=(.21+.15*rise)*np.sin(sub)+.15*np.sin(fall+.2)
bed+=.14*np.sin(2*sub+.43*np.sin(1.1*t))+.08*np.sin(3*sub+.7)
bed+=.05*band(47,14)
core=bed*breath*fade(0.,2.6)
channels=[]
for side in (-1,1):
 x=core.copy()
 for idx,(frequency,amp,start,end) in enumerate([
     (98.0,.096,.2,15.),(130.81,.063,1.,19.),(196.,.048,2.,18.6),
     (293.66,.034,4.,16.5),(392.,.019,5.4,19.),(523.25,.011,9.,19.6)]):
  env=fade(start,start+4.)*fade(end,end-4.)
  ph=phase(frequency+side*.064+.08*np.sin(t*.59+idx)-rise*frequency*.0035)
  x+=amp*env*(np.sin(ph+idx)+.18*np.sin(2*ph+side*.6))
 # Diffuse air with two broad crescendos at disc transit and approach.
 for at,span,level in [(5.,4.,.32),(13.9,2.8,1.),(18.6,1.25,.82)]:
  wash=.043*band(132,64)+.019*band(420,191)+.005*band(1620,735)
  x+=level*wash*np.exp(-((t-at-.18*side)/span)**2)
 x+=.073*np.sin(phase(47.+6.*fade(16.,19.)))*fade(10.,18.5)
 channels.append(x*fade(0.,.85)*fade(20.,18.55))
stereo=np.tanh(1.24*np.stack(channels,axis=1))
stereo*=.84/np.max(np.abs(stereo))
with wave.open(str(root/'Undertow.wav'),'wb') as out:
 out.setparams((2,2,rate,len(t),'NONE',''))
 out.writeframes((stereo*32767).astype('<i2').tobytes())
