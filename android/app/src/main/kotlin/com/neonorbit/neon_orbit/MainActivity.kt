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

            val bassNotes = doubleArrayOf(
                65.41, 65.41, 77.78, 65.41,
                87.31, 87.31, 98.00, 77.78
            )
            val arpNotes = doubleArrayOf(
                261.63, 311.13, 392.00, 523.25,
                349.23, 392.00, 466.16, 587.33
            )
            val rng = Random(7)
            var step = 0
            try {
                track.play()
                val buf = ShortArray(bufferSamples)
                while (musicPlaying.get()) {
                    val bassFreq = bassNotes[step % bassNotes.size]
                    val arpFreq = arpNotes[step % arpNotes.size]
                    val intensity = musicIntensity.get()
                    val baseVol = when (intensity) {
                        0 -> 0.072
                        1 -> 0.095
                        else -> 0.115
                    }

                    for (i in 0 until bufferSamples) {
                        val t = i.toDouble() / sampleRate
                        val progress = i.toDouble() / bufferSamples
                        val bassEnv = exp(-progress * 3.8)
                        var s = (sin(2.0 * PI * bassFreq * t) * 0.72 +
                                sin(2.0 * PI * bassFreq * 2.0 * t) * 0.28) * bassEnv

                        // Layer 2 (Combo 3-4+): bright melodic synth arpeggio
                        if (intensity >= 1) {
                            val arpEnv = exp(-progress * 6.5)
                            s += sin(2.0 * PI * arpFreq * t) * 0.34 * arpEnv
                        }

                        // Layer 3 (Combo 5+ / Fever): crisp hi-hat tick + octave shimmer
                        if (intensity >= 2) {
                            val hatEnv = exp(-progress * 26.0)
                            val noise = (rng.nextDouble() * 2.0 - 1.0)
                            s += noise * 0.16 * hatEnv
                            val highEnv = exp(-progress * 8.0)
                            s += sin(2.0 * PI * arpFreq * 2.0 * t) * 0.22 * highEnv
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
                        // Mechanical watch-wind slingshot tension tick (pitch rises with step 1..9)
                        val freq = 420.0 + (combo.coerceIn(0, 9) * 65.0)
                        generateSweep(freq, freq * 1.15, 0.024, 0.16)
                    }
                    "launch" -> generateSweep(260.0, 560.0, 0.065, 0.25)
                    "land" -> generateSweep(190.0, 110.0, 0.075, 0.28)
                    "perfect" -> {
                        val scale = doubleArrayOf(
                            523.25, 587.33, 659.25, 783.99, 880.00,
                            1046.50, 1174.66, 1318.51, 1567.98
                        )
                        val idx = (combo - 1).coerceIn(0, scale.size - 1)
                        val freq = scale[idx]
                        generateChime(freq, freq * 1.5, 0.14, 0.30)
                    }
                    "bumper" -> generateChime(660.0, 990.0, 0.11, 0.30)
                    "portal" -> generateArpeggio(doubleArrayOf(392.0, 587.33, 880.0, 1174.66), 0.22, 0.30)
                    "shatter" -> generateNoiseBurst(0.14, 0.30)
                    "shard" -> generateSweep(1200.0, 1850.0, 0.06, 0.22)
                    "powerup" -> generateArpeggio(doubleArrayOf(523.25, 783.99, 1046.50), 0.18, 0.30)
                    "shield_save" -> generateSweep(700.0, 280.0, 0.14, 0.32)
                    "revive" -> generateArpeggio(doubleArrayOf(440.0, 554.37, 659.25, 880.0), 0.28, 0.32)
                    "mission" -> generateArpeggio(doubleArrayOf(659.25, 880.0, 1318.51), 0.25, 0.30)
                    "fever" -> generateArpeggio(doubleArrayOf(523.25, 659.25, 783.99, 1046.50), 0.24, 0.32)
                    "smash" -> generateSweep(380.0, 95.0, 0.11, 0.32)
                    "unlock" -> generateArpeggio(doubleArrayOf(587.33, 783.99, 1174.66), 0.22, 0.28)
                    "gameover" -> generateSweep(300.0, 75.0, 0.30, 0.34)
                    else -> generateSweep(440.0, 440.0, 0.05, 0.2)
                }
                playPcm(samples)
            } catch (_: Throwable) {
            }
        }
    }

    private fun generateNoiseBurst(durationSec: Double, volume: Double): ShortArray {
        val count = (sampleRate * durationSec).toInt()
        val buf = ShortArray(count)
        val rng = Random(13)
        for (i in 0 until count) {
            val t = i.toDouble() / sampleRate
            val progress = i.toDouble() / count
            val env = exp(-progress * 6.5)
            val crinkle = (rng.nextDouble() * 2.0 - 1.0) * 0.65 +
                    sin(2.0 * PI * 1950.0 * t) * 0.35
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
            val t = i.toDouble() / count
            val freq = startFreq + (endFreq - startFreq) * t
            phase += 2.0 * PI * freq / sampleRate
            val env = exp(-t * 4.2) * (1.0 - t * 0.2)
            val s = sin(phase) * env * volume
            buf[i] = (s * Short.MAX_VALUE).toInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
        }
        return buf
    }

    private fun generateChime(freq1: Double, freq2: Double, durationSec: Double, volume: Double): ShortArray {
        val count = (sampleRate * durationSec).toInt()
        val buf = ShortArray(count)
        for (i in 0 until count) {
            val t = i.toDouble() / sampleRate
            val progress = i.toDouble() / count
            val env = exp(-progress * 5.0)
            val s = (0.7 * sin(2.0 * PI * freq1 * t) + 0.3 * sin(2.0 * PI * freq2 * t)) * env * volume
            buf[i] = (s * Short.MAX_VALUE).toInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
        }
        return buf
    }

    private fun generateArpeggio(freqs: DoubleArray, durationSec: Double, volume: Double): ShortArray {
        val count = (sampleRate * durationSec).toInt()
        val buf = ShortArray(count)
        val step = count / freqs.size
        for (i in 0 until count) {
            val t = i.toDouble() / sampleRate
            val fIdx = (i / step).coerceIn(0, freqs.size - 1)
            val localProgress = (i % step).toDouble() / step
            val env = exp(-localProgress * 3.5)
            val s = sin(2.0 * PI * freqs[fIdx] * t) * env * volume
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
        val durationMs = (samples.size * 1000L) / sampleRate + 40L
        Thread.sleep(durationMs)
        track.stop()
        track.release()
    }
}
