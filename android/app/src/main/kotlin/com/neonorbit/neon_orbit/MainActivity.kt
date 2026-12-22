package com.neonorbit.neon_orbit

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.sin

class MainActivity : FlutterActivity() {
    private val channelName = "com.neonorbit/native"
    private val audioExecutor = Executors.newFixedThreadPool(4)
    private val sampleRate = 22050

    private val musicPlaying = AtomicBoolean(false)
    private val musicIntensity = AtomicInteger(0) // 0=normal, 1=fever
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
                        musicIntensity.set(level)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun startMusicLoop() {
        if (musicPlaying.getAndSet(true)) return
        musicThread = Thread {
            val bufferSamples = sampleRate / 4 // 250ms per beat step (120 BPM 8th notes)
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
            var step = 0
            try {
                track.play()
                val buf = ShortArray(bufferSamples)
                while (musicPlaying.get()) {
                    val freq = bassNotes[step % bassNotes.size]
                    val fever = musicIntensity.get() > 0
                    val vol = if (fever) 0.11 else 0.075
                    for (i in 0 until bufferSamples) {
                        val t = i.toDouble() / sampleRate
                        val progress = i.toDouble() / bufferSamples
                        val env = exp(-progress * 3.8)
                        var s = sin(2.0 * PI * freq * t) * 0.75 +
                                sin(2.0 * PI * freq * 2.0 * t) * 0.25
                        if (fever) {
                            s += sin(2.0 * PI * freq * 4.0 * t) * 0.15
                        }
                        buf[i] = (s * env * vol * Short.MAX_VALUE)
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
