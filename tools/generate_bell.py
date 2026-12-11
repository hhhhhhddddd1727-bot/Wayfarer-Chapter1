"""Regenerate Wayfarer's original cinematic bell (optional NumPy asset tool)."""
from pathlib import Path
import wave
import numpy as np

rate = 22050
t = np.arange(int(rate * 2.6)) / rate
partials = [(392, .50, 1.5), (784, .22, 2.0), (1058.4, .13, 2.8), (1791.4, .08, 4.0)]
sound = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, a, d in partials)
sound *= np.minimum(t / .01, 1)
sound = np.clip(sound * .7, -.95, .95)
path = Path(__file__).resolve().parents[1] / 'assets' / 'audio' / 'bell.wav'
with wave.open(str(path), 'wb') as stream:
    stream.setnchannels(1)
    stream.setsampwidth(2)
    stream.setframerate(rate)
    stream.writeframes((sound * 32767).astype('<i2').tobytes())
