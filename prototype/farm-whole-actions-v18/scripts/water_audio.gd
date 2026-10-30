extends RefCounted

# Locally generated placeholder: a sustained, softly faded shower and soil
# patter. No downloaded recording, fixed pitched sweep, impact or paid asset.
const SAMPLE_RATE := 24000
const DURATION := 0.70
const ATTACK := 0.11
const RELEASE := 0.18

static func make_stream() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2041027
	var count := int(SAMPLE_RATE * DURATION)
	var values := PackedFloat32Array()
	values.resize(count)
	var fine := 0.0
	var body := 0.0
	var low := 0.0
	var texture := 0.0
	var grain := 0.0
	var grain_left := 0
	var grain_length := 1
	var peak := 0.0
	var squares := 0.0
	for i in count:
		var time := float(i) / SAMPLE_RATE
		var noise := rng.randf_range(-1, 1)
		fine = fine * 0.54 + noise * 0.46
		body = body * 0.94 + noise * 0.06
		low = low * 0.994 + noise * 0.006
		texture = texture * 0.998 + rng.randf_range(-1, 1) * 0.002
		if grain_left <= 0:
			grain_length = rng.randi_range(430, 1250)
			grain_left = grain_length
			grain = rng.randf_range(0.15, 0.55)
		var grain_phase := 1.0 - float(grain_left) / grain_length
		var patter := sin(PI * grain_phase) * grain
		grain_left -= 1
		var envelope := smoothstep(0, ATTACK, time) * (1.0 - smoothstep(DURATION - RELEASE, DURATION, time))
		# Broad-band, uneven fine drops over a low watery body; smooth envelopes
		# avoid a shot-like attack even on rapid input or low speaker volume.
		var value := ((fine - body) * (0.45 + patter * 0.30) + (body - low) * 0.75 + low * 0.25) * (0.90 + texture * 2.0) * envelope
		values[i] = value
		peak = maxf(peak, absf(value))
		squares += value * value
	var gain := minf(0.065 / maxf(0.0001, sqrt(squares / count)), 0.40 / maxf(0.0001, peak))
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	for i in count:
		pcm.encode_s16(i * 2, int(values[i] * gain * 32767))
	var stream := AudioStreamWAV.new()
	stream.mix_rate = SAMPLE_RATE
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.data = pcm
	return stream
