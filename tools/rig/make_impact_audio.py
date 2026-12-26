"""Rebuild the short, non-musical impact layers used in classic battles."""
from pathlib import Path
import wave
import numpy as np

out = Path(__file__).resolve().parents[2] / "assets/presentation/impact_audio"
out.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(577)
rate = 44100
t = np.arange(rate // 2) / rate
for sound, low, decay, crack, ring in [
    ("punch", 64, .055, .72, 0), ("pierce", 78, .043, .96, .20),
    ("guard", 128, .031, .95, .40), ("step", 89, .037, .44, 0),
    ("floor", 49, .089, .56, 0)
]:
    noise = rng.normal(size=t.shape)
    def band(n):
        return np.convolve(noise, np.ones(n)/np.sqrt(n), mode="same")
    body = np.sin(2*np.pi*(low*t + 2.3*(1-np.exp(-t/.014))))
    body = (.65*body + .27*band(94))*np.exp(-t/decay)
    attack = crack*(band(7)-band(62))*.48*np.exp(-t/.017)
    air = .13*band(20)*np.exp(-t/.061)
    if sound == "floor":
        air += .17*band(32)*np.exp(-((t-.073)/.046)**2)
    metal = ring*sum(np.sin(2*np.pi*f*t) for f in [1319, 2147, 3320])*np.exp(-t/.048)
    x = np.tanh(body+attack+metal+air)*np.minimum(t/.001,1)*np.minimum((.5-t)/.04,1)
    with wave.open(str(out/(sound+".wav")), "wb") as w:
        w.setparams((1,2,rate,0,"NONE","not compressed"))
        w.writeframes((x*28500/np.max(np.abs(x))).astype("<i2").tobytes())
