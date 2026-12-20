//! Accordance's Silero gate adapted for Vocom's normalized, mono 48 kHz stream.
mod detector;
mod model;

const FRAME: usize = 480;
const HOLD_FRAMES: u8 = 20;
const OPEN_STEP: f32 = 1.0 / 96.0; // 2 ms
const CLOSE_STEP: f32 = 1.0 / 3840.0; // 80 ms

pub struct SpeechGate {
    detector: detector::Detector,
    pending: [f32; FRAME],
    hold: u8,
    gain: f32,
}

impl SpeechGate {
    fn new() -> Option<Self> {
        Some(Self {
            detector: detector::Detector::new()?,
            pending: [0.; FRAME],
            hold: 0,
            gain: 1.,
        })
    }

    fn process(&mut self, input: &[f32; FRAME], output: &mut [f32; FRAME], strength: f32) {
        // Accordance's decimator expects PCM16 levels. Keep the output normalized.
        let score = self.detector.update(&input.map(|s| s * 32768.));
        // The CUDA overlap-add already delays audio one frame. Add one more
        // for lookahead, including at zero strength to keep timing continuous.
        output.swap_with_slice(&mut self.pending);
        self.apply(score, output, strength);
    }

    fn apply(&mut self, score: Option<f32>, output: &mut [f32; FRAME], strength: f32) {
        // Pass audio until the first complete 32 ms window is available.
        if let Some(p) = score {
            if p >= 0.30 || (self.hold > 0 && p >= 0.25) {
                self.hold = HOLD_FRAMES;
            }
        }
        let open = score.is_none() || self.hold > 0;
        self.hold = self.hold.saturating_sub(1);
        for sample in output {
            self.gain = if open {
                (self.gain + OPEN_STEP).min(1.)
            } else {
                (self.gain - CLOSE_STEP).max(0.)
            };
            *sample *= 1. - strength * (1. - self.gain);
        }
    }
}

#[unsafe(no_mangle)]
pub extern "C" fn vocom_gate_new() -> *mut SpeechGate {
    SpeechGate::new().map_or(std::ptr::null_mut(), |gate| Box::into_raw(Box::new(gate)))
}

/// # Safety
/// Pass a live, exclusive gate and disjoint buffers of 480 samples each.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn vocom_gate_process(
    gate: *mut SpeechGate,
    input: *const [f32; FRAME],
    output: *mut [f32; FRAME],
    strength: f32,
) {
    unsafe { (*gate).process(&*input, &mut *output, strength) }
}

/// # Safety
/// Release each non-null pointer from vocom_gate_new exactly once.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn vocom_gate_free(gate: *mut SpeechGate) {
    unsafe { drop(Box::from_raw(gate)) }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn silence_closes_gate_and_bypass_preserves_delayed_audio() {
        let mut gate = SpeechGate::new().unwrap();
        let mut output = [0.5; FRAME];
        gate.process(&[0.; FRAME], &mut output, 1.);
        assert_eq!(output, [0.; FRAME]);
        for _ in 0..20 {
            output.fill(0.5);
            gate.process(&[0.; FRAME], &mut output, 1.);
        }
        assert_eq!(output, [0.; FRAME]);
        output.fill(0.25);
        gate.process(&[0.; FRAME], &mut output, 0.5);
        assert_eq!(output, [0.25; FRAME]);
        output.fill(0.);
        gate.process(&[0.; FRAME], &mut output, 0.);
        assert_eq!(output, [0.25; FRAME]);
    }

    #[test]
    fn uncertain_speech_extends_hold_only_after_onset() {
        let mut gate = SpeechGate::new().unwrap();
        let mut output = [1.; FRAME];
        for _ in 0..10 {
            gate.apply(Some(0.25), &mut output, 1.);
        }
        assert_eq!(gate.gain, 0.);
        output.fill(1.);
        gate.apply(Some(0.30), &mut output, 1.);
        assert!(output[0] > 0. && output[0] < 1.);
        assert_eq!(output[FRAME - 1], 1.);
        for _ in 0..HOLD_FRAMES {
            gate.apply(Some(0.25), &mut output, 1.);
        }
        assert_eq!(gate.hold, HOLD_FRAMES - 1);
        for _ in 0..HOLD_FRAMES + 10 {
            gate.apply(Some(0.), &mut output, 1.);
        }
        assert_eq!(gate.gain, 0.);
    }
}
