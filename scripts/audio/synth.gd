class_name Synth
## Offline version of the Web Audio graph the original game built for every sound (src/audio/Audio.ts):
## oscillators with exponential/linear glides and LFO vibrato, filtered noise (white/pink/brown through
## RBJ biquads, with the Web Audio Q conventions) and exponential envelopes. A recipe is a list of layer ops;
## render() mixes them into a mono float buffer that to_wav() turns into an AudioStreamWAV.
##
## op "tone":  {type, f0, f1, t, dur, env, glide ("exp"|"lin"), detune (cents), lfo: {f, g0, g1, t0, t1}}
## op "noise": {kind, ftype, freq, q, t, env, freq_end, rate}
## env: {a, d, s, r, peak}

const SR := 24000

static var white := PackedFloat32Array()
static var pink := PackedFloat32Array()
static var brown := PackedFloat32Array()


## Seeded noise buffers (same generators as the original's makeNoise).
static func ensure_noise() -> void:
	if white.size():
		return
	white = _make_noise("white", 2)
	pink = _make_noise("pink", 3)
	brown = _make_noise("brown", 4)


static func _make_noise(kind: String, seconds: float) -> PackedFloat32Array:
	var n := int(SR * seconds)
	var d := PackedFloat32Array()
	d.resize(n)
	var r := U.seeded(kind.length() * 1000 + int(seconds))
	var b0 := 0.0
	var b1 := 0.0
	var b2 := 0.0
	var last := 0.0
	for i in n:
		var w := r.next() * 2 - 1
		if kind == "white":
			d[i] = w
		elif kind == "pink":
			b0 = 0.997 * b0 + w * 0.029591
			b1 = 0.985 * b1 + w * 0.032534
			b2 = 0.95 * b2 + w * 0.048056
			d[i] = (b0 + b1 + b2 + w * 0.05) * 2.2
		else:
			last = (last + 0.02 * w) / 1.02
			d[i] = last * 3.5
	return d


static func env_end(e: Dictionary) -> float:
	return e.a + e.d + e.get("r", 0.0)


## Envelope value x seconds after the layer started (Web Audio exponential ramps).
static func env_at(e: Dictionary, x: float) -> float:
	var peak: float = e.get("peak", 1.0)
	var a := maxf(0.001, e.a)
	if x <= 0:
		return 0.0001
	if x < a:
		return 0.0001 * pow(peak / 0.0001, x / a)
	var sv := maxf(0.0001, peak * e.get("s", 0.0001))
	var d: float = e.d
	if x < e.a + d:
		return peak * pow(sv / peak, (x - e.a) / maxf(1e-6, d))
	if e.has("r") and e.r > 0:
		var rx: float = x - e.a - d
		if rx < e.r:
			return sv * pow(0.0001 / sv, rx / e.r)
		return 0.0001
	return sv


static func op_end(op: Dictionary) -> float:
	return op.t + env_end(op.env) + 0.05


static func render(ops: Array, extra := 0.05) -> PackedFloat32Array:
	ensure_noise()
	var length := 0.0
	for op in ops:
		length = maxf(length, op_end(op))
	var n := int((length + extra) * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	for op in ops:
		if op.op == "tone":
			_tone(out, op)
		elif op.op == "raw":
			_mix_raw(out, op)
		else:
			_noise(out, op)
	return out


static func _mix_raw(out: PackedFloat32Array, op: Dictionary) -> void:
	var d: PackedFloat32Array = op.data
	var t0 := int(op.t * SR)
	var g: float = op.get("gain", 1.0)
	for i in d.size():
		var j := t0 + i
		if j >= out.size():
			break
		out[j] += d[i] * g


## A pre-rendered buffer as a recipe layer.
static func raw(data: PackedFloat32Array, t := 0.0, gain := 1.0) -> Dictionary:
	return {"op": "raw", "data": data, "t": t, "gain": gain, "env": {"a": 0.0, "d": float(data.size()) / SR}}


# ---------------------------------------------------------------- gun foley
## A metal part hitting home (mag seating, slide slamming, bolt closing): a click of noise, inharmonic metal modes
## ringing out from f, and a low knock of the gun's body.
static func clack(f: float, gain := 1.0, decay := 0.03, knock := 220.0) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var n := int((decay * 6.0 + 0.03) * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	var inv := 1.0 / SR
	var lp := 0.0
	for i in int(0.0025 * SR):
		var w := rng.randf() * 2.0 - 1.0
		lp += 0.5 * (w - lp)
		out[i] += (w - lp) * 1.3 * (1.0 - float(i) / (0.0025 * SR))
	var ratios := [1.0, 1.58, 2.31, 3.17, 4.43]
	var amps := [1.0, 0.65, 0.45, 0.3, 0.18]
	for k in ratios.size():
		var ff: float = f * ratios[k] * rng.randf_range(0.97, 1.03)
		if ff > SR * 0.45:
			continue
		var dk: float = decay * (1.0 - 0.13 * k)
		var ph := rng.randf()
		for i in n:
			var x := i * inv
			out[i] += sin(TAU * (ph + ff * x)) * amps[k] * 0.5 * exp(-x / dk)
	for i in mini(n, int(0.12 * SR)):
		var x := i * inv
		out[i] += sin(TAU * knock * x) * 0.55 * exp(-x / 0.018)
	return _norm(out, gain)


## Metal sliding on metal (a mag sliding out, a slide or bolt drawn back): gritty band noise around f.
static func scrape(dur: float, f: float, gain := 0.5) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var n := int((dur + 0.02) * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	var inv := 1.0 / SR
	var a_lo := 1.0 - exp(-TAU * f * 1.8 * inv)
	var a_hi := 1.0 - exp(-TAU * f * 0.55 * inv)
	var l1 := 0.0
	var l2 := 0.0
	var grain := 1.0
	var hold := 0
	for i in n:
		var x := i * inv
		var w := rng.randf() * 2.0 - 1.0
		l1 += a_lo * (w - l1)
		l2 += a_hi * (l1 - l2)
		hold -= 1
		if hold <= 0:
			hold = rng.randi_range(int(0.002 * SR), int(0.006 * SR))
			grain = rng.randf_range(0.35, 1.0)
		var e := minf(1.0, x / 0.008) * clampf((dur - x) / 0.015, 0.0, 1.0)
		out[i] = (l1 - l2) * grain * e
	return _norm(out, gain)


static func _norm(d: PackedFloat32Array, gain: float) -> PackedFloat32Array:
	var peak := 0.0
	for v in d:
		peak = maxf(peak, absf(v))
	var g := gain / maxf(peak, 1e-4)
	for i in d.size():
		d[i] *= g
	return d


# ---------------------------------------------------------------- real gunshots
## A firearm report built from what a real one is made of (all times in seconds):
##  crack  - the bullet's supersonic N-wave + a hiss of muzzle gas (rifles, snipers; small for pistols/shotguns)
##  body   - the muzzle blast: noise through a lowpass that sweeps from body_f0 down to body_f1, decaying body_tau
##  thump  - the low punch you feel: a sine dropping to thump_f, decaying thump_tau
##  mech   - the action cycling (slide / bolt carrier) mech_t after the shot: metal resonances + a click
##  tail   - the room answering: a few echoes of the shot plus a diffuse noise tail (tail_tau), darker (tail_lp)
##  drive  - soft clipping for punch. `pitch` scales every frequency (variation between renders).
static func gun(pr: Dictionary) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var pitch: float = pr.get("pitch", 1.0)
	var total: float = float(pr.get("tail", 0.5)) + 0.12
	var n := int(total * SR)
	var dry := PackedFloat32Array()
	dry.resize(n)
	var inv := 1.0 / SR
	# --- crack: N-wave then hiss
	var crack: float = pr.get("crack", 0.5)
	if crack > 0:
		var nw := maxi(4, int(0.0011 * SR))
		for i in nw:
			dry[i] += crack * (1.0 - 2.0 * float(i) / nw)
		var htau: float = pr.get("hiss_tau", 0.005)
		var lp := 0.0
		var a_hp := 1.0 - exp(-TAU * 2500.0 * inv)
		for i in int(htau * 6 * SR):
			var w := rng.randf() * 2.0 - 1.0
			lp += a_hp * (w - lp)
			dry[i] += (w - lp) * crack * 0.9 * exp(-i * inv / htau)
	# --- body: swept lowpass noise (2 poles)
	var body: float = pr.get("body", 1.0)
	var btau: float = pr.get("body_tau", 0.04)
	var f0: float = pr.get("body_f0", 7000.0) * pitch
	var f1: float = pr.get("body_f1", 800.0) * pitch
	var y1 := 0.0
	var y2 := 0.0
	for i in mini(n, int(btau * 7 * SR)):
		var x := i * inv
		var fc := f1 + (f0 - f1) * exp(-x / (btau * 0.6))
		var a := 1.0 - exp(-TAU * fc * inv)
		var w := rng.randf() * 2.0 - 1.0
		y1 += a * (w - y1)
		y2 += a * (y1 - y2)
		var att := minf(1.0, x / 0.0008)
		dry[i] += y2 * body * 3.4 * att * exp(-x / btau)
	# --- thump: dropping sine
	var thump: float = pr.get("thump", 0.8)
	var tf: float = pr.get("thump_f", 80.0) * pitch
	var ttau: float = pr.get("thump_tau", 0.07)
	var ph := 0.0
	for i in mini(n, int(ttau * 7 * SR)):
		var x := i * inv
		var f := tf * (1.0 + 1.2 * exp(-x / 0.012))
		ph += f * inv
		dry[i] += sin(TAU * ph) * thump * 0.42 * minf(1.0, x / 0.0015) * exp(-x / (ttau * 0.75))
	# --- mechanism: two damped metal modes + a click
	var mech: float = pr.get("mech", 0.0)
	if mech > 0:
		var mt := int(float(pr.get("mech_t", 0.02)) * SR)
		var mf: float = pr.get("mech_f", 2600.0) * pitch
		for k in 2:
			var start := mt + (k * int(0.009 * SR))
			var ff := mf * (1.0 + 0.37 * k) * rng.randf_range(0.97, 1.03)
			for i in int(0.05 * SR):
				var j := start + i
				if j >= n:
					break
				var x := i * inv
				dry[j] += sin(TAU * ff * x) * mech * (0.7 - 0.3 * k) * exp(-x / 0.009)
				if i < int(0.002 * SR):
					dry[j] += (rng.randf() * 2.0 - 1.0) * mech * 0.6 * (1.0 - float(i) / (0.002 * SR))
	# --- extra layers (e.g. a launcher's pop) from the recipe
	# --- tail: echoes of the dry shot, darker, plus a diffuse noise tail
	var out := dry.duplicate()
	var tlp: float = pr.get("tail_lp", 2000.0)
	var ta := 1.0 - exp(-TAU * tlp * inv)
	for e in pr.get("echoes", []):
		var dly := int(float(e[0]) * SR * rng.randf_range(0.92, 1.08))
		var eg: float = float(e[1]) * 0.55
		var lp1 := 0.0
		var lp2 := 0.0
		for i in mini(int(0.12 * SR), n - dly):
			lp1 += ta * (dry[i] - lp1)
			lp2 += ta * (lp1 - lp2)
			out[i + dly] += lp2 * eg
	var tg: float = pr.get("tail_gain", 0.3)
	var tt: float = pr.get("tail_tau", 0.2)
	var d1 := 0.0
	var d2 := 0.0
	var d3 := 0.0
	var mod := rng.randf() * TAU
	for i in range(int(0.006 * SR), n):
		var x := i * inv
		var w := rng.randf() * 2.0 - 1.0
		# the room gets darker as it rings out
		var tb := 1.0 - exp(-TAU * tlp * (0.35 + 0.65 * exp(-x / (tt * 1.5))) * inv)
		d1 += tb * (w - d1)
		d2 += tb * (d1 - d2)
		d3 += tb * (d2 - d3)
		var swell := minf(1.0, (x - 0.006) / 0.04)
		var wob := 0.8 + 0.2 * sin(mod + x * 19.0)
		out[i] += d3 * tg * 1.1 * swell * wob * exp(-x / tt)
	# --- soft clip + normalise
	var drive: float = pr.get("drive", 2.0)
	var norm := 1.0 / tanh(drive)
	var peak := 0.0
	for i in n:
		out[i] = tanh(out[i] * drive) * norm
		peak = maxf(peak, absf(out[i]))
	var g := 0.92 / maxf(peak, 1e-4)
	var fade := int(0.03 * SR)
	for i in n:
		out[i] *= g
		if i > n - fade:
			out[i] *= float(n - i) / fade
	return out


static func _tone(out: PackedFloat32Array, op: Dictionary) -> void:
	var t0 := int(op.t * SR)
	var stop := int(op_end(op) * SR)
	var f0 := maxf(1.0, op.f0)
	var f1 := maxf(1.0, op.f1)
	var dur := maxf(1e-4, op.dur)
	var exp_glide: bool = op.get("glide", "exp") == "exp"
	var det := pow(2.0, op.get("detune", 0.0) / 1200.0)
	var lfo: Dictionary = op.get("lfo", {})
	var has_lfo := not lfo.is_empty()
	var typ: String = op.type
	var e: Dictionary = op.env
	var phase := 0.0
	var inv_sr := 1.0 / SR
	var n := out.size()
	for i in range(maxi(0, t0), mini(stop, n)):
		var x := (i - t0) * inv_sr
		var k := minf(1.0, x / dur)
		var f := (f0 * pow(f1 / f0, k) if exp_glide else f0 + (f1 - f0) * k) * det
		if has_lfo:
			var lx: float = x + op.t
			var g: float = lfo.g0
			if lfo.g1 != lfo.g0:
				var lk := clampf((lx - lfo.t0) / maxf(1e-4, lfo.t1 - lfo.t0), 0, 1)
				g = lfo.g0 * pow(lfo.g1 / lfo.g0, lk)
			if lx >= lfo.t0 and lx <= lfo.t1:
				f += g * sin(TAU * lfo.f * (lx - lfo.t0))
		var dt := f * inv_sr
		phase += dt
		phase -= floorf(phase)
		var s := 0.0
		match typ:
			"sine":
				s = sin(TAU * phase)
			"triangle":
				s = 1.0 - 4.0 * absf(phase - 0.5)
			"square":
				s = (1.0 if phase < 0.5 else -1.0) + _blep(phase, dt) - _blep(fmod(phase + 0.5, 1.0), dt)
			_:
				s = 2.0 * phase - 1.0 - _blep(phase, dt)
		out[i] += s * env_at(e, x)


## PolyBLEP correction (keeps square/saw from aliasing badly, like Web Audio's band-limited oscillators).
static func _blep(t: float, dt: float) -> float:
	if dt <= 0:
		return 0.0
	if t < dt:
		var x := t / dt
		return x + x - x * x - 1.0
	if t > 1.0 - dt:
		var x := (t - 1.0) / dt
		return x * x + x + x + 1.0
	return 0.0


static func _coeffs(ftype: String, freq: float, q: float) -> Array:
	var f := clampf(freq, 10.0, SR * 0.49)
	var w0 := TAU * f / SR
	var cw := cos(w0)
	var sw := sin(w0)
	var b0: float
	var b1: float
	var b2: float
	var alpha: float
	if ftype == "bandpass":
		alpha = sw / (2.0 * maxf(1e-4, q))
		b0 = alpha
		b1 = 0.0
		b2 = -alpha
	else:
		# Web Audio: lowpass/highpass Q is in dB
		alpha = sw / (2.0 * pow(10.0, q / 20.0))
		if ftype == "lowpass":
			b0 = (1 - cw) / 2
			b1 = 1 - cw
			b2 = (1 - cw) / 2
		else:
			b0 = (1 + cw) / 2
			b1 = -(1 + cw)
			b2 = (1 + cw) / 2
	var a0 := 1 + alpha
	return [b0 / a0, b1 / a0, b2 / a0, -2 * cw / a0, (1 - alpha) / a0]


static func _noise(out: PackedFloat32Array, op: Dictionary) -> void:
	var buf: PackedFloat32Array = white if op.kind == "white" else (pink if op.kind == "pink" else brown)
	var t0 := int(op.t * SR)
	var stop := int(op_end(op) * SR)
	var e: Dictionary = op.env
	var rate: float = op.get("rate", 1.0)
	var pos: float = op.get("offset", randf() * 1.2) * SR
	var freq: float = op.freq
	var fe: float = op.get("freq_end", 0.0)
	var sweep_t: float = e.a + e.d
	var c := _coeffs(op.ftype, freq, op.q)
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0
	var inv_sr := 1.0 / SR
	var n := out.size()
	var bl := buf.size()
	for i in range(maxi(0, t0), mini(stop, n)):
		var x := (i - t0) * inv_sr
		if fe > 0 and (i - t0) % 16 == 0:
			c = _coeffs(op.ftype, freq * pow(fe / freq, minf(1.0, x / maxf(1e-4, sweep_t))), op.q)
		var xi := int(pos) % bl
		var xin := buf[xi]
		pos += rate
		var y: float = c[0] * xin + c[1] * x1 + c[2] * x2 - c[3] * y1 - c[4] * y2
		x2 = x1
		x1 = xin
		y2 = y1
		y1 = y
		out[i] += y * env_at(e, x)


static func to_wav(data: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = data.size()
	return w


## Make a buffer loop without a click: crossfade its last `fade` seconds into the start.
static func make_loopable(d: PackedFloat32Array, fade := 0.2) -> PackedFloat32Array:
	var f := int(fade * SR)
	var n := d.size() - f
	var out := d.slice(0, n)
	for i in f:
		var k := float(i) / f
		out[i] = d[i] * k + d[n + i] * (1.0 - k)
	return out


# ---------------------------------------------------------------- recipe helpers
static func env(a: float, d: float, peak := 1.0, s := -1.0, r := 0.0) -> Dictionary:
	var e := {"a": a, "d": d, "peak": peak}
	if s >= 0:
		e.s = s
	if r > 0:
		e.r = r
	return e


static func tone(type: String, f0: float, f1: float, t: float, dur: float, e: Dictionary, glide := "exp", detune := 0.0, lfo := {}) -> Dictionary:
	return {"op": "tone", "type": type, "f0": f0, "f1": f1, "t": t, "dur": dur, "env": e, "glide": glide, "detune": detune, "lfo": lfo}


static func noise(kind: String, ftype: String, freq: float, q: float, t: float, e: Dictionary, freq_end := 0.0, rate := 1.0) -> Dictionary:
	return {"op": "noise", "kind": kind, "ftype": ftype, "freq": freq, "q": q, "t": t, "env": e, "freq_end": freq_end, "rate": rate, "offset": randf() * 1.2}


## A short plastic click (used everywhere).
static func click(t: float, freq := 3200.0, vol := 0.5, dur := 0.012) -> Dictionary:
	return noise("white", "bandpass", freq, 3, t, env(0.001, dur, vol))
