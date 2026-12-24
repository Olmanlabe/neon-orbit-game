package com.neonorbit.neon_orbit

import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.os.Bundle
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.sin
import kotlin.random.Random

class MainActivity : FlutterActivity() {
    private val channelName = "com.neonorbit/native"
    private val audioExecutor = Executors.newFixedThreadPool(4)
    private val sampleRate = 22050

    private val musicPlaying = AtomicBoolean(false)
    // 0 = calm bass, 1 = bass + melodic arp (combo 3-4), 2 = full + hi-hat shimmer (combo 5+ / fever)
    private val musicIntensity = AtomicInteger(0)
    // "studio" | "royal" | "eclipse" | "chronos"
    @Volatile
    private var audioProfile: String = "studio"
    private var musicThread: Thread? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
    }

    override fun onPause() {
        super.onPause()
        stopMusicLoop()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val prefs = getSharedPreferences("neon_orbit_prefs", Context.MODE_PRIVATE)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInt" -> {
                        val key = call.argument<String>("key") ?: ""
                        val def = call.argument<Int>("default") ?: 0
                        result.success(prefs.getInt(key, def))
                    }
                    "setInt" -> {
                        val key = call.argument<String>("key") ?: ""
                        val value = call.argument<Int>("value") ?: 0
                        prefs.edit().putInt(key, value).apply()
                        result.success(true)
                    }
                    "getBool" -> {
                        val key = call.argument<String>("key") ?: ""
                        val def = call.argument<Boolean>("default") ?: false
                        result.success(prefs.getBoolean(key, def))
                    }
                    "setBool" -> {
                        val key = call.argument<String>("key") ?: ""
                        val value = call.argument<Boolean>("value") ?: false
                        prefs.edit().putBoolean(key, value).apply()
                        result.success(true)
                    }
                    "getString" -> {
                        val key = call.argument<String>("key") ?: ""
                        val def = call.argument<String>("default") ?: ""
                        result.success(prefs.getString(key, def) ?: def)
                    }
                    "setString" -> {
                        val key = call.argument<String>("key") ?: ""
                        val value = call.argument<String>("value") ?: ""
                        prefs.edit().putString(key, value).apply()
                        result.success(true)
                    }
                    "playSound" -> {
                        val type = call.argument<String>("type") ?: "launch"
                        val combo = call.argument<Int>("combo") ?: 1
                        playSynthSound(type, combo)
                        result.success(null)
                    }
                    "startMusic" -> {
                        startMusicLoop()
                        result.success(null)
                    }
                    "stopMusic" -> {
                        stopMusicLoop()
                        result.success(null)
                    }
                    "setMusicIntensity" -> {
                        val level = call.argument<Int>("level") ?: 0
                        musicIntensity.set(level.coerceIn(0, 2))
                        result.success(null)
                    }
                    "setAudioProfile" -> {
                        val prof = call.argument<String>("profile") ?: "studio"
                        audioProfile = when (prof) {
                            "royal", "eclipse", "chronos" -> prof
                            else -> "studio"
                        }
                        result.success(null)
                    }
                    "shareScoreCard" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val text = call.argument<String>("text") ?: "Orbelis"
                        if (bytes != null) {
                            try {
                                val dir = File(cacheDir, "shared").apply { mkdirs() }
                                val file = File(dir, "orbelis_score.png")
                                file.writeBytes(bytes)
                                val uri = FileProvider.getUriForFile(
                                    this,
                                    "${applicationContext.packageName}.fileprovider",
                                    file
                                )
                                val intent = Intent(Intent.ACTION_SEND).apply {
                                    type = "image/png"
                                    putExtra(Intent.EXTRA_STREAM, uri)
                                    putExtra(Intent.EXTRA_TEXT, text)
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                }
                                startActivity(Intent.createChooser(intent, "Skoru Paylaş"))
                                result.success(true)
                            } catch (e: Exception) {
                                result.success(false)
                            }
                        } else {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun startMusicLoop() {
        if (musicPlaying.getAndSet(true)) return
        musicThread = Thread {
            val bufferSamples = sampleRate / 4 // 250ms per 8th-note step (120 BPM)
            val track = AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_GAME)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                        .setSampleRate(sampleRate)
                        .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                        .build()
                )
                .setBufferSizeInBytes(bufferSamples * 4)
                .setTransferMode(AudioTrack.MODE_STREAM)
                .build()

            // 4 bespoke musical progressions by theme audio profile
            val studioBass = doubleArrayOf(65.41, 65.41, 82.41, 73.42, 55.00, 55.00, 65.41, 73.42)
            val studioPad  = doubleArrayOf(164.81, 164.81, 196.00, 196.00, 130.81, 130.81, 164.81, 174.61)
            val studioArp  = doubleArrayOf(261.63, 329.63, 392.00, 493.88, 329.63, 392.00, 523.25, 587.33)

            // Royal (İmparatorluk Altını / Kozmik Prizma): Lush D-major-9 golden vibraphone
            val royalBass = doubleArrayOf(73.42, 73.42, 92.50, 82.41, 61.74, 61.74, 73.42, 82.41)
            val royalPad  = doubleArrayOf(185.00, 220.00, 246.94, 220.00, 146.83, 185.00, 220.00, 246.94)
            val royalArp  = doubleArrayOf(293.66, 369.99, 440.00, 554.37, 587.33, 440.00, 554.37, 659.25)

            // Eclipse (Yıldız İmparatoru): Deep F#-minor-9 obsidian sub-bell & choir pad
            val eclipseBass = doubleArrayOf(46.25, 46.25, 55.00, 61.74, 41.20, 41.20, 49.00, 55.00)
            val eclipsePad  = doubleArrayOf(185.00, 185.00, 220.00, 246.94, 164.81, 164.81, 185.00, 220.00)
            val eclipseArp  = doubleArrayOf(369.99, 440.00, 554.37, 493.88, 329.63, 440.00, 554.37, 659.25)

            // Chronos (Kozmik Kronos — Mythic): Celestial E-Lydian grand horology symphony
            val chronosBass = doubleArrayOf(82.41, 82.41, 92.50, 103.83, 61.74, 61.74, 73.42, 82.41)
            val chronosPad  = doubleArrayOf(246.94, 246.94, 277.18, 311.13, 185.00, 207.65, 246.94, 277.18)
            val chronosArp  = doubleArrayOf(329.63, 415.30, 493.88, 622.25, 659.25, 493.88, 622.25, 739.99)

            val rng = Random(7)
            var step = 0
            try {
                track.play()
                val buf = ShortArray(bufferSamples)
                while (musicPlaying.get()) {
                    val prof = audioProfile
                    val idx = step % 8
                    val bassFreq = when (prof) {
                        "royal" -> royalBass[idx]
                        "eclipse" -> eclipseBass[idx]
                        "chronos" -> chronosBass[idx]
                        else -> studioBass[idx]
                    }
                    val padFreq = when (prof) {
                        "royal" -> royalPad[idx]
                        "eclipse" -> eclipsePad[idx]
                        "chronos" -> chronosPad[idx]
                        else -> studioPad[idx]
                    }
                    val arpFreq = when (prof) {
                        "royal" -> royalArp[idx]
                        "eclipse" -> eclipseArp[idx]
                        "chronos" -> chronosArp[idx]
                        else -> studioArp[idx]
                    }
                    val intensity = musicIntensity.get()
                    val baseVol = when (intensity) {
                        0 -> 0.078
                        1 -> 0.098
                        else -> 0.115
                    }

                    for (i in 0 until bufferSamples) {
                        val t = i.toDouble() / sampleRate
                        val progress = i.toDouble() / bufferSamples
                        val attack = (progress * 18.0).coerceAtMost(1.0)
                        val bassEnv = attack * exp(-progress * 2.9)
                        var s = (sin(2.0 * PI * bassFreq * t) * 0.65 +
                                sin(2.0 * PI * bassFreq * 2.0 * t) * 0.22 +
                                sin(2.0 * PI * padFreq * t) * 0.20) * bassEnv

                        // Chronos signature: delicate Swiss watch-escapement harmonic tick + warm Westminster chime
                        if (prof == "chronos") {
                            val tickFreq = if (step % 2 == 0) 2093.0 else 1760.0
                            val tickEnv = exp(-progress * 38.0)
                            s += sin(2.0 * PI * tickFreq * t) * 0.14 * tickEnv
                            val bellEnv = attack * exp(-progress * 4.4)
                            s += (sin(2.0 * PI * arpFreq * t) * 0.26 +
                                    sin(2.0 * PI * arpFreq * 2.0 * t) * 0.10 +
                                    sin(2.0 * PI * arpFreq * 2.998 * t) * 0.04) * bellEnv
                        } else if (prof == "royal") {
                            val vibeEnv = attack * exp(-progress * 4.0)
                            s += (sin(2.0 * PI * padFreq * 2.0 * t) * 0.18 +
                                    sin(2.0 * PI * arpFreq * t) * 0.16) * vibeEnv
                        } else if (prof == "eclipse") {
                            val subEnv = attack * exp(-progress * 2.4)
                            s += sin(2.0 * PI * padFreq * 1.5 * t) * 0.15 * subEnv
                        }

                        // Layer 2 (Combo 3-4+): melodic arpeggio
                        if (intensity >= 1) {
                            val arpEnv = attack * exp(-progress * 5.2)
                            s += (sin(2.0 * PI * arpFreq * t) * 0.28 +
                                    sin(2.0 * PI * arpFreq * 2.0 * t) * 0.11) * arpEnv
                        }

                        // Layer 3 (Combo 5+ / Fever): silky shimmer + celestial octave chime
                        if (intensity >= 2) {
                            val hatEnv = exp(-progress * 28.0)
                            val noise = (rng.nextDouble() * 2.0 - 1.0)
                            s += noise * 0.09 * hatEnv
                            val highEnv = attack * exp(-progress * 6.5)
                            s += (sin(2.0 * PI * arpFreq * 2.0 * t) * 0.20 +
                                    sin(2.0 * PI * arpFreq * 3.0 * t) * 0.06) * highEnv
                        }

                        buf[i] = (s * baseVol * Short.MAX_VALUE)
                            .toInt()
                            .coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt())
                            .toShort()
                    }
                    track.write(buf, 0, buf.size)
                    step++
                }
            } catch (_: Throwable) {
            } finally {
                try {
                    track.stop()
                    track.release()
                } catch (_: Throwable) {}
            }
        }.apply {
            isDaemon = true
            start()
        }
    }

    private fun stopMusicLoop() {
        musicPlaying.set(false)
        musicThread = null
    }

    private fun playSynthSound(type: String, combo: Int) {
        audioExecutor.execute {
            try {
                val prof = audioProfile
                val scale = when (prof) {
                    "royal" -> doubleArrayOf(587.33, 659.25, 739.99, 880.00, 987.77, 1174.66, 1318.51, 1479.98, 1760.00)
                    "eclipse" -> doubleArrayOf(369.99, 440.00, 493.88, 554.37, 659.25, 739.99, 880.00, 987.77, 1108.73)
                    "chronos" -> doubleArrayOf(659.25, 739.99, 830.61, 987.77, 1108.73, 1318.51, 1479.98, 1661.22, 1975.53)
                    else -> doubleArrayOf(523.25, 587.33, 659.25, 783.99, 880.00, 1046.50, 1174.66, 1318.51, 1567.98)
                }
                val samples = when (type) {
                    "tick", "aim_tick" -> {
                        val freq = if (prof == "chronos") {
                            980.0 + (combo.coerceIn(0, 9) * 68.0)
                        } else {
                            340.0 + (combo.coerceIn(0, 9) * 52.0)
                        }
                        generateProfileTone(freq, freq * 1.5, 0.085, 0.14, prof)
                    }
                    "launch" -> when (prof) {
                        "chronos" -> generateSweep(329.63, 739.99, 0.22, 0.22)
                        "eclipse" -> generateSweep(196.00, 493.88, 0.22, 0.23)
                        "royal" -> generateSweep(293.66, 659.25, 0.20, 0.23)
                        else -> generateSweep(240.0, 590.0, 0.18, 0.23)
                    }
                    "land" -> when (prof) {
                        "chronos" -> generateProfileTone(329.63, 493.88, 0.34, 0.26, prof)
                        "eclipse" -> generateProfileTone(185.00, 277.18, 0.32, 0.26, prof)
                        "royal" -> generateProfileTone(293.66, 440.00, 0.28, 0.25, prof)
                        else -> generateProfileTone(215.0, 322.5, 0.24, 0.25, prof)
                    }
                    "perfect" -> {
                        val idx = (combo - 1).coerceIn(0, scale.size - 1)
                        val freq = scale[idx]
                        generateProfileTone(
                            freq,
                            freq * 1.5,
                            if (prof == "chronos") 0.56 else 0.44,
                            0.30,
                            prof
                        )
                    }
                    "treasure" -> generateArpeggio(
                        doubleArrayOf(scale[0], scale[2], scale[3], scale[5], scale[7]),
                        0.068,
                        if (prof == "chronos") 0.52 else 0.40,
                        0.31,
                        prof
                    )
                    "bumper" -> generateProfileTone(scale[2], scale[4], 0.30, 0.27, prof)
                    "portal" -> generateArpeggio(
                        doubleArrayOf(scale[0] * 0.75, scale[2], scale[4], scale[6]),
                        0.058,
                        0.38,
                        0.29,
                        prof
                    )
                    "shatter" -> generateNoiseBurst(0.28, 0.27)
                    "shard" -> generateProfileTone(scale[5], scale[7], 0.26, 0.21, prof)
                    "powerup" -> generateArpeggio(
                        doubleArrayOf(scale[0], scale[3], scale[5]),
                        0.062,
                        0.36,
                        0.28,
                        prof
                    )
                    "shield_save" -> generateSweep(680.0, 290.0, 0.26, 0.29)
                    "revive" -> generateArpeggio(
                        doubleArrayOf(scale[0], scale[2], scale[3], scale[5]),
                        0.072,
                        0.42,
                        0.30,
                        prof
                    )
                    "mission" -> generateArpeggio(
                        doubleArrayOf(scale[2], scale[4], scale[7]),
                        0.078,
                        0.44,
                        0.29,
                        prof
                    )
                    "fever" -> generateArpeggio(
                        doubleArrayOf(scale[0], scale[2], scale[3], scale[5]),
                        0.062,
                        0.44,
                        0.31,
                        prof
                    )
                    "smash" -> generateSweep(360.0, 92.0, 0.24, 0.29)
                    "unlock" -> generateArpeggio(
                        doubleArrayOf(scale[1], scale[3], scale[6]),
                        0.072,
                        0.44,
                        0.28,
                        prof
                    )
                    "gameover" -> generateSweep(290.0, 72.0, 0.52, 0.31)
                    else -> generateProfileTone(scale[0], scale[2], 0.22, 0.18, prof)
                }
                playPcm(samples)
            } catch (_: Throwable) {
            }
        }
    }

    /// Smooth raised-cosine tail over the final 32% of any buffer so no sound EVER clicks or cuts off abruptly.
    private fun tailFade(progress: Double): Double {
        if (progress <= 0.68) return 1.0
        val u = ((progress - 0.68) / 0.32).coerceIn(0.0, 1.0)
        return 0.5 * (1.0 + kotlin.math.cos(PI * u))
    }

    private fun generateNoiseBurst(durationSec: Double, volume: Double): ShortArray {
        val count = (sampleRate * durationSec).toInt()
        val buf = ShortArray(count)
        val rng = Random(13)
        for (i in 0 until count) {
            val t = i.toDouble() / sampleRate
            val progress = i.toDouble() / count
            val attack = (progress * 30.0).coerceAtMost(1.0)
            val env = attack * exp(-progress * 5.2) * tailFade(progress)
            val crinkle = (rng.nextDouble() * 2.0 - 1.0) * 0.58 +
                    sin(2.0 * PI * 2150.0 * t) * 0.27 +
                    sin(2.0 * PI * 3200.0 * t) * 0.15
            val s = crinkle * env * volume
            buf[i] = (s * Short.MAX_VALUE).toInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
        }
        return buf
    }

    private fun generateSweep(startFreq: Double, endFreq: Double, durationSec: Double, volume: Double): ShortArray {
        val count = (sampleRate * durationSec).toInt()
        val buf = ShortArray(count)
        var phase = 0.0
        for (i in 0 until count) {
            val progress = i.toDouble() / count
            val attack = (progress * 22.0).coerceAtMost(1.0)
            val freq = startFreq + (endFreq - startFreq) * progress
            phase += 2.0 * PI * freq / sampleRate
            val env = attack * exp(-progress * 3.8) * tailFade(progress)
            val s = (sin(phase) * 0.78 + sin(phase * 2.0) * 0.22) * env * volume
            buf[i] = (s * Short.MAX_VALUE).toInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
        }
        return buf
    }

    /// Theme-aware studio synthesizer with smooth 5ms attack and velvety non-clipping release tail
    private fun generateProfileTone(
        freq1: Double,
        freq2: Double,
        durationSec: Double,
        volume: Double,
        prof: String
    ): ShortArray {
        val count = (sampleRate * durationSec).toInt()
        val buf = ShortArray(count)
        for (i in 0 until count) {
            val t = i.toDouble() / sampleRate
            val progress = i.toDouble() / count
            val attack = (i / (sampleRate * 0.005)).coerceAtMost(1.0)
            val decayRate = when (prof) {
                "chronos" -> 3.6
                "eclipse" -> 3.9
                "royal" -> 4.3
                else -> 4.8
            }
            val env = attack * exp(-progress * decayRate) * tailFade(progress)
            val shimmerEnv = attack * exp(-progress * 9.5)
            val raw = when (prof) {
                "chronos" -> {
                    // Swiss cathedral-crystal bell partials (1.0 + 1.5 + 2.0 + 2.756)
                    0.50 * sin(2.0 * PI * freq1 * t) +
                            0.22 * sin(2.0 * PI * freq2 * t) +
                            0.18 * sin(2.0 * PI * freq1 * 2.0 * t) * exp(-progress * 5.0) +
                            0.10 * sin(2.0 * PI * freq1 * 2.756 * t) * shimmerEnv
                }
                "royal" -> {
                    // Golden vibraphone + warm shimmering fifth
                    0.56 * sin(2.0 * PI * freq1 * t) +
                            0.28 * sin(2.0 * PI * freq2 * t) +
                            0.16 * sin(2.0 * PI * freq1 * 2.0 * t) * shimmerEnv
                }
                "eclipse" -> {
                    // Deep obsidian bell + sub-octave velvet resonance
                    0.54 * sin(2.0 * PI * freq1 * t) +
                            0.28 * sin(2.0 * PI * freq1 * 0.5 * t) +
                            0.18 * sin(2.0 * PI * freq2 * t) * shimmerEnv
                }
                else -> {
                    // Warm porcelain marimba
                    0.62 * sin(2.0 * PI * freq1 * t) +
                            0.26 * sin(2.0 * PI * freq2 * t) +
                            0.12 * sin(2.0 * PI * freq1 * 3.0 * t) * shimmerEnv
                }
            }
            val s = raw * env * volume
            buf[i] = (s * Short.MAX_VALUE).toInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
        }
        return buf
    }

    /// Overlapping harp / bell arpeggio with generous ringing tail after the final note
    private fun generateArpeggio(
        freqs: DoubleArray,
        stepSec: Double,
        tailSec: Double,
        volume: Double,
        prof: String
    ): ShortArray {
        val totalSec = stepSec * (freqs.size - 1) + tailSec
        val count = (sampleRate * totalSec).toInt().coerceAtLeast(1)
        val stepSamples = (sampleRate * stepSec).toInt().coerceAtLeast(1)
        val buf = ShortArray(count)
        val decayRate = if (prof == "chronos") 5.5 else 7.0
        for (i in 0 until count) {
            val t = i.toDouble() / sampleRate
            val progress = i.toDouble() / count
            var mix = 0.0
            for (n in freqs.indices) {
                val startSample = n * stepSamples
                if (i >= startSample) {
                    val localSec = (i - startSample).toDouble() / sampleRate
                    val attack = (localSec / 0.005).coerceAtMost(1.0)
                    val decay = exp(-localSec * decayRate)
                    val f = freqs[n]
                    mix += if (prof == "chronos") {
                        (0.60 * sin(2.0 * PI * f * t) +
                                0.25 * sin(2.0 * PI * f * 2.0 * t) +
                                0.15 * sin(2.0 * PI * f * 2.756 * t) * exp(-localSec * 12.0)) * attack * decay
                    } else {
                        (0.72 * sin(2.0 * PI * f * t) +
                                0.22 * sin(2.0 * PI * f * 2.0 * t)) * attack * decay
                    }
                }
            }
            val s = mix * volume * 0.66 * tailFade(progress)
            buf[i] = (s * Short.MAX_VALUE).toInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
        }
        return buf
    }

    private fun playPcm(samples: ShortArray) {
        // Append 40ms of zero-padded silence so Android MODE_STATIC never cuts off the final tail
        val pad = (sampleRate * 0.04).toInt()
        val padded = ShortArray(samples.size + pad)
        System.arraycopy(samples, 0, padded, 0, samples.size)
        val byteSize = padded.size * 2
        val track = AudioTrack.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_GAME)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            .setAudioFormat(
                AudioFormat.Builder()
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setSampleRate(sampleRate)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                    .build()
            )
            .setBufferSizeInBytes(byteSize)
            .setTransferMode(AudioTrack.MODE_STATIC)
            .build()
        track.write(padded, 0, padded.size)
        track.play()
        val durationMs = (padded.size * 1000L) / sampleRate + 65L
        Thread.sleep(durationMs)
        track.stop()
        track.release()
    }
}
