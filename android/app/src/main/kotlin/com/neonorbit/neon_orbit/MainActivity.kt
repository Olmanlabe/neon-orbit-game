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

            // Warm C-major-9 / A-minor-9 porcelain ambient progression
            val bassNotes = doubleArrayOf(
                65.41, 65.41, 82.41, 73.42,
                55.00, 55.00, 65.41, 73.42
            )
            val padThirds = doubleArrayOf(
                164.81, 164.81, 196.00, 196.00,
                130.81, 130.81, 164.81, 174.61
            )
            val arpNotes = doubleArrayOf(
                261.63, 329.63, 392.00, 493.88,
                329.63, 392.00, 523.25, 587.33
            )
            val rng = Random(7)
            var step = 0
            try {
                track.play()
                val buf = ShortArray(bufferSamples)
                while (musicPlaying.get()) {
                    val bassFreq = bassNotes[step % bassNotes.size]
                    val padFreq = padThirds[step % padThirds.size]
                    val arpFreq = arpNotes[step % arpNotes.size]
                    val intensity = musicIntensity.get()
                    val baseVol = when (intensity) {
                        0 -> 0.075
                        1 -> 0.095
                        else -> 0.112
                    }

                    for (i in 0 until bufferSamples) {
                        val t = i.toDouble() / sampleRate
                        val progress = i.toDouble() / bufferSamples
                        val attack = (progress * 18.0).coerceAtMost(1.0)
                        val bassEnv = attack * exp(-progress * 3.1)
                        // Warm sub-bass + soft Rhodes harmonic pad
                        var s = (sin(2.0 * PI * bassFreq * t) * 0.68 +
                                sin(2.0 * PI * bassFreq * 2.0 * t) * 0.22 +
                                sin(2.0 * PI * padFreq * t) * 0.18) * bassEnv

                        // Layer 2 (Combo 3-4+): crystal harp plucked arpeggio
                        if (intensity >= 1) {
                            val arpEnv = attack * exp(-progress * 5.8)
                            s += (sin(2.0 * PI * arpFreq * t) * 0.30 +
                                    sin(2.0 * PI * arpFreq * 2.0 * t) * 0.10) * arpEnv
                        }

                        // Layer 3 (Combo 5+ / Fever): silky brushed shimmer + octave crystalline bell
                        if (intensity >= 2) {
                            val hatEnv = exp(-progress * 28.0)
                            val noise = (rng.nextDouble() * 2.0 - 1.0)
                            s += noise * 0.11 * hatEnv
                            val highEnv = attack * exp(-progress * 7.2)
                            s += (sin(2.0 * PI * arpFreq * 2.0 * t) * 0.19 +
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
                val samples = when (type) {
                    "tick" -> {
                        val freq = 340.0 + (combo.coerceIn(0, 9) * 52.0)
                        generateCrystalTone(freq, freq * 1.5, 0.055, 0.14)
                    }
                    "launch" -> generateSweep(240.0, 590.0, 0.14, 0.23)
                    "land" -> generateCrystalTone(215.0, 322.5, 0.18, 0.25)
                    "perfect" -> {
                        val scale = doubleArrayOf(
                            523.25, 587.33, 659.25, 783.99, 880.00,
                            1046.50, 1174.66, 1318.51, 1567.98
                        )
                        val idx = (combo - 1).coerceIn(0, scale.size - 1)
                        val freq = scale[idx]
                        generateCrystalTone(freq, freq * 1.5, 0.38, 0.30)
                    }
                    "treasure" -> generateArpeggio(
                        doubleArrayOf(523.25, 659.25, 783.99, 1046.50, 1318.51),
                        0.068,
                        0.34,
                        0.32
                    )
                    "bumper" -> generateCrystalTone(659.25, 987.77, 0.24, 0.28)
                    "portal" -> generateArpeggio(
                        doubleArrayOf(392.0, 587.33, 880.0, 1174.66),
                        0.058,
                        0.30,
                        0.29
                    )
                    "shatter" -> generateNoiseBurst(0.24, 0.28)
                    "shard" -> generateCrystalTone(1318.51, 1975.53, 0.20, 0.21)
                    "powerup" -> generateArpeggio(
                        doubleArrayOf(523.25, 783.99, 1046.50),
                        0.062,
                        0.28,
                        0.29
                    )
                    "shield_save" -> generateSweep(680.0, 290.0, 0.22, 0.30)
                    "revive" -> generateArpeggio(
                        doubleArrayOf(440.0, 554.37, 659.25, 880.0),
                        0.072,
                        0.34,
                        0.30
                    )
                    "mission" -> generateArpeggio(
                        doubleArrayOf(659.25, 880.0, 1318.51),
                        0.078,
                        0.34,
                        0.29
                    )
                    "fever" -> generateArpeggio(
                        doubleArrayOf(523.25, 659.25, 783.99, 1046.50),
                        0.062,
                        0.34,
                        0.31
                    )
                    "smash" -> generateSweep(360.0, 92.0, 0.18, 0.30)
                    "unlock" -> generateArpeggio(
                        doubleArrayOf(587.33, 783.99, 1174.66),
                        0.072,
                        0.34,
                        0.28
                    )
                    "gameover" -> generateSweep(290.0, 72.0, 0.44, 0.32)
                    else -> generateCrystalTone(440.0, 660.0, 0.14, 0.18)
                }
                playPcm(samples)
            } catch (_: Throwable) {
            }
        }
    }

    /// Smooth raised-cosine tail over the final 22% of any buffer so no sound ever clicks or cuts off.
    private fun tailFade(progress: Double): Double {
        if (progress <= 0.78) return 1.0
        val u = ((progress - 0.78) / 0.22).coerceIn(0.0, 1.0)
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
            val env = attack * exp(-progress * 6.0) * tailFade(progress)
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
            val attack = (progress * 24.0).coerceAtMost(1.0)
            val freq = startFreq + (endFreq - startFreq) * progress
            phase += 2.0 * PI * freq / sampleRate
            val env = attack * exp(-progress * 4.5) * tailFade(progress)
            val s = (sin(phase) * 0.78 + sin(phase * 2.0) * 0.22) * env * volume
            buf[i] = (s * Short.MAX_VALUE).toInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
        }
        return buf
    }

    /// Warm porcelain/crystal marimba tone with soft 4ms attack, natural ring, and silky tail fade
    private fun generateCrystalTone(freq1: Double, freq2: Double, durationSec: Double, volume: Double): ShortArray {
        val count = (sampleRate * durationSec).toInt()
        val buf = ShortArray(count)
        for (i in 0 until count) {
            val t = i.toDouble() / sampleRate
            val progress = i.toDouble() / count
            val attack = (i / (sampleRate * 0.004)).coerceAtMost(1.0)
            val env = attack * exp(-progress * 5.2) * tailFade(progress)
            val shimmerEnv = attack * exp(-progress * 10.5)
            val s = (0.62 * sin(2.0 * PI * freq1 * t) +
                    0.26 * sin(2.0 * PI * freq2 * t) +
                    0.12 * sin(2.0 * PI * freq1 * 3.0 * t) * shimmerEnv) * env * volume
            buf[i] = (s * Short.MAX_VALUE).toInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
        }
        return buf
    }

    /// Overlapping crystal harp arpeggio with a dedicated ringing tail after the final note
    private fun generateArpeggio(
        freqs: DoubleArray,
        stepSec: Double,
        tailSec: Double,
        volume: Double
    ): ShortArray {
        val totalSec = stepSec * (freqs.size - 1) + tailSec
        val count = (sampleRate * totalSec).toInt().coerceAtLeast(1)
        val stepSamples = (sampleRate * stepSec).toInt().coerceAtLeast(1)
        val buf = ShortArray(count)
        for (i in 0 until count) {
            val t = i.toDouble() / sampleRate
            val progress = i.toDouble() / count
            var mix = 0.0
            for (n in freqs.indices) {
                val startSample = n * stepSamples
                if (i >= startSample) {
                    val localSec = (i - startSample).toDouble() / sampleRate
                    val attack = (localSec / 0.004).coerceAtMost(1.0)
                    val decay = exp(-localSec * 8.2)
                    val f = freqs[n]
                    mix += (0.72 * sin(2.0 * PI * f * t) +
                            0.20 * sin(2.0 * PI * f * 2.0 * t)) * attack * decay
                }
            }
            val s = mix * volume * 0.68 * tailFade(progress)
            buf[i] = (s * Short.MAX_VALUE).toInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
        }
        return buf
    }

    private fun playPcm(samples: ShortArray) {
        val byteSize = samples.size * 2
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

        track.write(samples, 0, samples.size)
        track.play()
        val durationMs = (samples.size * 1000L) / sampleRate + 120L
        Thread.sleep(durationMs)
        track.stop()
        track.release()
    }
}
