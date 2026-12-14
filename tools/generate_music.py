#!/usr/bin/env python3
"""Renders the calm background music loops for the memory scenes.

    python3 tools/generate_music.py

Writes res://audio/music/<scene>.wav (mono, 22.05 kHz, seamless loop with a
WAV 'smpl' loop chunk so Godot imports it already looping). Pure Python, no
dependencies. Each memory gets its own key, tempo, chords and instrument:

  hairclip    morning kitchen    C major, soft piano, 72 bpm
  sweater     movie night        F major, mellow electric piano, 64 bpm
  painting    rainy afternoon    G major, piano and pad, 68 bpm
  teddy_bear  bedtime            D major lullaby in 3/4, music box, 76 bpm
  letter      evening, writing   Eb major, slow piano and warm pad, 58 bpm

Edit SONGS below and run again to change a track.
"""
import math
import os
import random
import struct
from array import array

RATE = 22050
OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio", "music")


def midi_freq(note):
    return 440.0 * 2.0 ** ((note - 69) / 12.0)


# --- Instruments: each returns one rendered note as an array of floats -----

_note_cache = {}


def _render(kind, note, seconds):
    key = (kind, note, round(seconds, 3))
    if key in _note_cache:
        return _note_cache[key]
    f = midi_freq(note)
    n = int(seconds * RATE)
    out = array("f", bytes(4 * n))
    two_pi_over_rate = 2.0 * math.pi / RATE
    if kind == "piano":
        # Soft felt piano: few harmonics, upper ones fade faster.
        partials = [(1, 1.0, 1.4), (2, 0.32, 2.6), (3, 0.12, 4.0), (4, 0.05, 5.5)]
        attack = int(0.012 * RATE)
    elif kind == "epiano":
        # Mellow electric piano: sine body plus a quiet bell partial, gentle tremolo.
        partials = [(1, 1.0, 1.1), (2, 0.18, 2.2), (7.0, 0.05, 9.0)]
        attack = int(0.008 * RATE)
    elif kind == "musicbox":
        # Music box / celesta: bright, quick bell decay.
        partials = [(1, 1.0, 2.4), (3.0, 0.22, 6.0), (5.4, 0.06, 10.0)]
        attack = int(0.003 * RATE)
    elif kind == "bass":
        partials = [(1, 1.0, 0.9), (2, 0.15, 2.0)]
        attack = int(0.03 * RATE)
    else:
        raise ValueError(kind)
    release = int(0.25 * RATE)
    for ratio, amp, decay in partials:
        step = f * ratio * two_pi_over_rate
        if f * ratio > RATE * 0.45:
            continue
        damp = math.exp(-decay / RATE)
        env = amp
        phase = 0.0
        for i in range(n):
            out[i] += math.sin(phase) * env
            phase += step
            env *= damp
    for i in range(min(attack, n)):
        out[i] *= i / attack
    for i in range(min(release, n)):
        out[n - 1 - i] *= i / release
    if kind == "epiano":
        for i in range(n):
            out[i] *= 1.0 + 0.08 * math.sin(i * 2.0 * math.pi * 4.5 / RATE)
    _note_cache[key] = out
    return out


def _pad(notes, seconds):
    """Warm string-ish pad: detuned sine pairs, slow swell in and out."""
    n = int(seconds * RATE)
    out = array("f", bytes(4 * n))
    swell = int(min(1.6, seconds * 0.4) * RATE)
    for note in notes:
        for detune in (0.997, 1.003):
            step = 2.0 * math.pi * midi_freq(note) * detune / RATE
            phase = random.random() * 6.28
            for i in range(n):
                out[i] += math.sin(phase)
                phase += step
    scale = 1.0 / (2 * len(notes))
    for i in range(n):
        env = 1.0
        if i < swell:
            env = i / swell
        elif i > n - swell:
            env = (n - i) / swell
        out[i] *= env * env * scale
    return out


def _mix(buffer, note_samples, start, gain):
    end = min(len(buffer), start + len(note_samples))
    for i in range(start, end):
        buffer[i] += note_samples[i - start] * gain


# --- Reverb: small Schroeder room -----------------------------------------

def _reverb(dry, wet_gain, room):
    combs = [int(RATE * t) for t in (0.0297, 0.0371, 0.0411, 0.0437)]
    out = array("f", bytes(4 * len(dry)))
    for delay in combs:
        buf = [0.0] * delay
        idx = 0
        filt = 0.0
        for i in range(len(dry)):
            y = buf[idx]
            filt = y * 0.6 + filt * 0.4  # damping
            buf[idx] = dry[i] + filt * room
            idx += 1
            if idx == delay:
                idx = 0
            out[i] += y * 0.25
    for delay in (int(RATE * 0.005), int(RATE * 0.0017)):
        buf = [0.0] * delay
        idx = 0
        for i in range(len(out)):
            b = buf[idx]
            x = out[i]
            y = -x * 0.5 + b
            buf[idx] = x + b * 0.5
            out[i] = y
            idx += 1
            if idx == delay:
                idx = 0
    return array("f", (dry[i] + out[i] * wet_gain for i in range(len(dry))))


# --- Songs ----------------------------------------------------------------

# Chords: (bass root, [voicing notes]). Each chord lasts bars_per_chord bars.
SONGS = {
    "hairclip": dict(
        bpm=72, beats=4, bars_per_chord=2, seed=3, lead="piano", accomp="piano",
        scale=[60, 62, 64, 67, 69], pad=0.10,
        chords=[(36, [55, 60, 64, 71]), (33, [57, 60, 64, 67]), (29, [57, 60, 64, 65]), (31, [55, 59, 62, 64])],
        pattern="arp8",
    ),
    "sweater": dict(
        bpm=64, beats=4, bars_per_chord=2, seed=11, lead="epiano", accomp="epiano",
        scale=[65, 67, 69, 72, 74], pad=0.16,
        chords=[(29, [57, 60, 64, 65]), (26, [57, 60, 62, 65]), (34, [57, 62, 65, 69]), (36, [58, 60, 65, 67])],
        pattern="block",
    ),
    "painting": dict(
        bpm=68, beats=4, bars_per_chord=2, seed=7, lead="piano", accomp="piano",
        scale=[67, 69, 71, 74, 76], pad=0.14,
        chords=[(31, [59, 62, 66, 67]), (28, [59, 62, 64, 67]), (36, [59, 64, 67, 71]), (38, [57, 62, 66, 69])],
        pattern="arp8",
    ),
    "teddy_bear": dict(
        bpm=76, beats=3, bars_per_chord=4, seed=5, lead="musicbox", accomp="piano",
        scale=[74, 76, 78, 81, 83], pad=0.10,
        chords=[(38, [62, 66, 69]), (35, [62, 66, 71]), (31, [62, 67, 71]), (33, [61, 64, 69])],
        pattern="waltz",
    ),
    "letter": dict(
        bpm=58, beats=4, bars_per_chord=2, seed=19, lead="piano", accomp="piano",
        scale=[63, 65, 67, 70, 72], pad=0.2,
        chords=[(39, [58, 62, 63, 67]), (36, [58, 60, 63, 67]), (32, [60, 63, 67, 68]), (34, [58, 62, 63, 65])],
        pattern="slow",
    ),
}


def _melody(song, rng, total_bars):
    """Sparse, stepwise melody over the pentatonic scale, an octave up."""
    scale = song["scale"] + [n + 12 for n in song["scale"]]
    beats = song["beats"]
    rhythms4 = [[(0, 2), (2, 2)], [(0, 3), (3, 1)], [(0, 1), (1, 1), (2, 2)], [(0, 4)], [(1, 1), (2, 2)], []]
    rhythms3 = [[(0, 2), (2, 1)], [(0, 3)], [(0, 1), (1, 1), (2, 1)], [(1, 2)]]
    notes = []
    position = len(song["scale"]) // 2
    for bar in range(total_bars):
        rhythm = rng.choice(rhythms3 if beats == 3 else rhythms4)
        # Second half of the loop is quieter: let some bars breathe.
        if bar >= total_bars // 2 and rng.random() < 0.3:
            rhythm = []
        if bar == total_bars - 1:
            rhythm = [(0, beats)]
        for offset, length in rhythm:
            position = max(0, min(len(scale) - 1, position + rng.choice([-2, -1, -1, 0, 1, 1, 2])))
            note = scale[position]
            if bar == total_bars - 1:
                note = song["scale"][0] + 12
            notes.append((bar * beats + offset, length, note))
    return notes


def render(name, song):
    rng = random.Random(song["seed"])
    random.seed(song["seed"])
    beat = 60.0 / song["bpm"]
    beats = song["beats"]
    chords = song["chords"]
    bars_per_chord = song["bars_per_chord"]
    passes = 2
    total_bars = len(chords) * bars_per_chord * passes
    loop_seconds = total_bars * beats * beat
    tail = 5.0
    n = int((loop_seconds + tail) * RATE)
    buf = array("f", bytes(4 * n))

    def at(beat_index):
        return int(beat_index * beat * RATE)

    for bar in range(total_bars):
        root, voicing = chords[(bar // bars_per_chord) % len(chords)]
        bar_beat = bar * beats
        first_of_chord = bar % bars_per_chord == 0
        if first_of_chord:
            _mix(buf, _render("bass", root, beat * beats * bars_per_chord), at(bar_beat), 0.22)
            if song["pad"] > 0:
                _mix(buf, _pad(voicing, beat * beats * bars_per_chord + 1.0), at(bar_beat), song["pad"])
        accomp = song["accomp"]
        pattern = song["pattern"]
        if pattern == "arp8":
            order = [0, 1, 2, 3, 2, 1, 2, 3]
            for k, idx in enumerate(order):
                vel = 0.12 if k % 2 == 0 else 0.08
                _mix(buf, _render(accomp, voicing[idx % len(voicing)], beat * 2.5), at(bar_beat + k * 0.5), vel)
        elif pattern == "block":
            for k, b in enumerate([0, 1.5, 2.5]):
                for v in voicing:
                    _mix(buf, _render(accomp, v, beat * 2.0), at(bar_beat + b) + k * 30, 0.05 if k else 0.07)
        elif pattern == "waltz":
            _mix(buf, _render(accomp, root + 12, beat * 2), at(bar_beat), 0.12)
            for k in (1, 2):
                for v in voicing:
                    _mix(buf, _render(accomp, v, beat * 1.2), at(bar_beat + k), 0.045)
        elif pattern == "slow":
            for k, v in enumerate(voicing):
                _mix(buf, _render(accomp, v, beat * 4), at(bar_beat) + int(k * 0.09 * RATE), 0.08)
            _mix(buf, _render(accomp, voicing[1], beat * 2), at(bar_beat + 2.5), 0.05)

    for start_beat, length, note in _melody(song, rng, total_bars):
        _mix(buf, _render(song["lead"], note, beat * length + 1.2), at(start_beat), 0.2)

    wet = _reverb(buf, 0.55, 0.78)
    loop_n = int(loop_seconds * RATE)
    # Wrap the tail (ringing notes and reverb) onto the start: seamless loop.
    for i in range(n - loop_n):
        wet[i] += wet[loop_n + i]
    samples = wet[:loop_n]
    peak = max(abs(s) for s in samples) or 1.0
    gain = 0.6 / peak
    pcm = array("h", (int(max(-1.0, min(1.0, s * gain)) * 32767) for s in samples))
    _write_wav(os.path.join(OUT_DIR, name + ".wav"), pcm, loop_n)
    print("%s: %.1f s" % (name, loop_seconds))


def _write_wav(path, pcm, loop_frames):
    data = pcm.tobytes()
    fmt = struct.pack("<HHIIHH", 1, 1, RATE, RATE * 2, 2, 16)
    # 'smpl' chunk: one forward loop over the whole file.
    smpl = struct.pack("<IIIIIIIII", 0, 0, int(1e9 / RATE), 60, 0, 0, 0, 1, 0)
    smpl += struct.pack("<IIIIII", 0, 0, 0, loop_frames - 1, 0, 0)
    chunks = b"fmt " + struct.pack("<I", len(fmt)) + fmt
    chunks += b"smpl" + struct.pack("<I", len(smpl)) + smpl
    chunks += b"data" + struct.pack("<I", len(data)) + data
    with open(path, "wb") as handle:
        handle.write(b"RIFF" + struct.pack("<I", 4 + len(chunks)) + b"WAVE" + chunks)


if __name__ == "__main__":
    os.makedirs(OUT_DIR, exist_ok=True)
    for scene_name, song_data in SONGS.items():
        render(scene_name, song_data)
