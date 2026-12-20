"""Exercise the Rust gate's live C interface on alsa-utils recordings."""
import ctypes as c
from pathlib import Path
import struct
import sys
import wave

FRAME = 480
Block = c.c_float * FRAME
lib = c.CDLL(sys.argv[1])
lib.vocum_gate_new.restype = c.c_void_p
lib.vocum_gate_process.argtypes = [c.c_void_p, Block, Block, c.c_float]
lib.vocum_gate_process.restype = None
lib.vocum_gate_free.argtypes = [c.c_void_p]
lib.vocum_gate_free.restype = None


def retained_energy(path):
    with wave.open(str(path)) as clip:
        if clip.getparams()[:3] != (1, 2, 48000):
            raise ValueError(f"Expected mono PCM16 at 48 kHz in {path}")
        samples = struct.unpack(f"<{clip.getnframes()}h", clip.readframes(clip.getnframes()))

    gate = lib.vocum_gate_new()
    if not gate:
        raise RuntimeError("Silero startup failed")
    try:
        # Start closed after 500 ms of silence. Feed the preceding frame as
        # the denoiser output to isolate gate gain from spectral suppression.
        previous = Block()
        energy = 0.
        for start in range(-50 * FRAME, len(samples) + 2 * FRAME, FRAME):
            current = Block() if start < 0 else Block(*(s / 32768 for s in samples[start:start + FRAME]))
            lib.vocum_gate_process(gate, current, previous, 1.)
            energy += sum(s * s for s in previous)
            previous = current
        return energy / sum((s / 32768) ** 2 for s in samples)
    finally:
        lib.vocum_gate_free(gate)


sounds = Path("/usr/share/sounds/alsa")
speech = ["Front_Center", "Front_Left", "Front_Right", "Rear_Center",
          "Rear_Left", "Rear_Right", "Side_Left", "Side_Right"]
for name in speech + ["Noise"]:
    fraction = retained_energy(sounds / f"{name}.wav")
    print(f"{name}: {fraction:.2%} energy retained")
    minimum, maximum = (0., 0.01) if name == "Noise" else (0.90, 1.00001)
    if not minimum <= fraction <= maximum:
        raise SystemExit(f"Unexpected gate response on {name}")
