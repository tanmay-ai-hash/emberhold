// All sound is synthesised: wind, Kiln rumble, effects and a slow generative score.
(() => {
  let ac, master, windG, windF, rumbleG, musicG, verb, nextNote = 0, bar = 0, on = true;
  const A = (EH.A = {});
  const hz = (m) => 440 * Math.pow(2, (m - 69) / 12);
  A.start = () => {
    if (ac) { ac.resume(); return; }
    const C = window.AudioContext || window.webkitAudioContext; if (!C) return;
    ac = new C(); master = ac.createGain(); master.gain.value = on ? 0.7 : 0; master.connect(ac.destination);
    const len = ac.sampleRate * 4, buf = ac.createBuffer(1, len, ac.sampleRate), d = buf.getChannelData(0);
    let l = 0; for (let i = 0; i < len; i++) { l = l * 0.97 + (Math.random() * 2 - 1) * 0.03; d[i] = l * 9; }
    for (let i = 0; i < 4000; i++) d[len - 4000 + i] = d[len - 4000 + i] * (1 - i / 4000) + d[i] * (i / 4000);
    const loop = (type, f, q) => { const s = ac.createBufferSource(), b = ac.createBiquadFilter(), g = ac.createGain(); s.buffer = buf; s.loop = true; b.type = type; b.frequency.value = f; b.Q.value = q; g.gain.value = 0; s.connect(b).connect(g).connect(master); s.start(); return [b, g]; };
    [windF, windG] = loop('bandpass', 420, 1.4); [, rumbleG] = loop('lowpass', 90, 0.8);
    const ir = ac.createBuffer(2, ac.sampleRate * 3.5, ac.sampleRate); for (let c = 0; c < 2; c++) { const x = ir.getChannelData(c); for (let i = 0; i < x.length; i++) x[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / x.length, 2.6); }
    verb = ac.createConvolver(); verb.buffer = ir; const vg = ac.createGain(); vg.gain.value = 0.5; verb.connect(vg).connect(master);
    musicG = ac.createGain(); musicG.gain.value = 0.55; musicG.connect(master); musicG.connect(verb);
    nextNote = ac.currentTime + 1;
  };
  A.toggle = () => { on = !on; if (master) master.gain.setTargetAtTime(on ? 0.7 : 0, ac.currentTime, 0.1); return on; };
  A.isOn = () => on;
  function tone(f, t, dur, vol, type = 'sine', out = musicG, attack = 0.01) {
    const o = ac.createOscillator(), g = ac.createGain(); o.type = type; o.frequency.value = f;
    g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol, t + attack); g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.connect(g).connect(out); o.start(t); o.stop(t + dur + 0.05); return o;
  }
  // Score: a drone and sparse bells that wander over a scale chosen by the weather.
  const CALM = [0, 2, 3, 7, 9, 10], GRIM = [0, 1, 3, 7, 8, 11]; let step = 4;
  function music(storm) {
    if (nextNote > ac.currentTime + 0.5) return;
    if (nextNote < ac.currentTime) nextNote = ac.currentTime + 0.1;
    const scale = storm > 0.3 ? GRIM : CALM, t = nextNote, root = [50, 46, 48, 45][Math.floor(bar / 8) % 4];
    if (bar % 8 === 0) for (const k of [0, 7, scale[2] + 12]) { const o = tone(hz(root - 12 + k), t, 13, 0.07, 'triangle', musicG, 3.5); o.detune.value = Math.random() * 10 - 5; }
    if (Math.random() < (storm > 0.3 ? 0.4 : 0.62)) {
      step = Math.max(0, Math.min(11, step + Math.floor(Math.random() * 5) - 2));
      const f = hz(root + 12 + scale[step % 6] + 12 * Math.floor(step / 6));
      tone(f, t, 3.4, 0.09); tone(f * 2.76, t, 0.9, 0.018); tone(f * 2, t, 1.8, 0.022);
    }
    bar++; nextNote += storm > 0.3 ? 1.9 : 1.5;
  }
  A.update = (S) => {
    if (!ac || !on) return;
    const T = EH.outside(S), storm = Math.max(0, Math.min(1, (-T - 50) / 45)), t = ac.currentTime;
    windG.gain.setTargetAtTime(0.1 + storm * 0.6 + 0.05 * Math.sin(t * 0.7) * (1 + storm * 2), t, 0.6);
    windF.frequency.setTargetAtTime(380 + 260 * storm + 140 * Math.sin(t * 0.37) + 60 * Math.sin(t * 1.1), t, 0.5);
    rumbleG.gain.setTargetAtTime(S.kiln.lit ? 0.1 + EH.kilnPower(S) * 0.05 + (S.kiln.over ? 0.15 : 0) : 0, t, 0.8);
    music(storm);
  };
  A.sfx = (n) => {
    if (!ac || !on) return; const t = ac.currentTime, T = (...a) => tone(...a);
    if (n === 'click') T(620, t, 0.07, 0.07, 'triangle', master);
    if (n === 'build') { T(150, t, 0.16, 0.25, 'square', master); T(95, t + 0.09, 0.2, 0.25, 'triangle', master); }
    if (n === 'no') T(130, t, 0.2, 0.14, 'sawtooth', master);
    if (n === 'good') [0, 5, 9].forEach((k, i) => T(hz(67 + k), t + i * 0.09, 0.9, 0.08, 'sine', verb));
    if (n === 'bad') [0, -3].forEach((k, i) => T(hz(48 + k), t + i * 0.22, 1.4, 0.16, 'triangle', master));
    if (n === 'law') { T(70, t, 0.4, 0.5, 'sine', master); T(hz(50), t + 0.05, 2.4, 0.12, 'triangle', verb); }
    if (n === 'whistle') { const o = T(740, t, 1.1, 0.05, 'triangle', verb, 0.12); o.frequency.linearRampToValueAtTime(690, t + 1); T(932, t, 1, 0.035, 'triangle', verb, 0.12); }
  };
})();
