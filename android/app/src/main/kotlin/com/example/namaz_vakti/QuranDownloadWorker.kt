package com.example.namaz_vakti

import android.content.Context
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.BufferedInputStream
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL

/** Long-running foreground worker for the persistent complete-surah queue. */
class QuranDownloadWorker(
    appContext: Context,
    parameters: WorkerParameters,
) : CoroutineWorker(appContext, parameters) {

    override suspend fun doWork(): Result = withContext(Dispatchers.IO) {
        val sessionId = inputData.getString(QuranDownloadManager.workerSessionInputKey).orEmpty()
        try {
            if (!QuranDownloadManager.isCurrentSession(applicationContext, sessionId)) {
                return@withContext Result.success()
            }
            var queue = QuranDownloadManager.readQueue(applicationContext)
            while (queue.length() > 0) {
                if (isStopped) return@withContext Result.retry()
                if (!QuranDownloadManager.isCurrentSession(applicationContext, sessionId)) {
                    return@withContext Result.success()
                }
                val item = queue.getJSONObject(0)
                val chapterId = item.getInt("chapter_id")
                val reciterId = item.getInt("reciter_id")
                val name = item.optString("name", "Quran $chapterId")
                val url = item.getString("url")
                val expectedSize = item.optLong("file_size", 0L)
                val directory = File(
                    applicationContext.filesDir,
                    "quran_audio/$reciterId",
                ).apply { mkdirs() }
                val chapter = chapterId.toString().padStart(3, '0')
                val destination = File(directory, "$chapter.mp3")
                val partial = File(directory, "$chapter.mp3.part")

                if (!destination.exists() || destination.length() <= 0L) {
                    download(
                        url = url,
                        destination = destination,
                        partial = partial,
                        chapterId = chapterId,
                        name = name,
                        expectedSize = expectedSize,
                        sessionId = sessionId,
                    )
                }

                if (!QuranDownloadManager.isCurrentSession(applicationContext, sessionId)) {
                    return@withContext Result.success()
                }
                queue.remove(0)
                QuranDownloadManager.markItemComplete(applicationContext, queue)
            }
            if (QuranDownloadManager.isCurrentSession(applicationContext, sessionId)) {
                QuranDownloadManager.markComplete(applicationContext)
            }
            Result.success()
        } catch (_: CancellationException) {
            if (QuranDownloadManager.isCurrentSession(applicationContext, sessionId)) {
                QuranDownloadManager.markWaitingAfterStop(applicationContext)
            }
            Result.retry()
        } catch (_: IOException) {
            if (QuranDownloadManager.isCurrentSession(applicationContext, sessionId)) {
                // running → waiting_wifi on Wi-Fi loss (docs/03 §2.6); WorkManager
                // retries once the UNMETERED constraint holds again.
                if (QuranDownloadManager.lostUnmeteredNetwork(applicationContext)) {
                    QuranDownloadManager.markWaitingAfterStop(applicationContext)
                    return@withContext Result.retry()
                }
                QuranDownloadManager.markError(applicationContext)
            }
            Result.failure()
        } catch (_: Exception) {
            if (QuranDownloadManager.isCurrentSession(applicationContext, sessionId)) {
                QuranDownloadManager.markError(applicationContext)
            }
            Result.failure()
        }
    }

    private suspend fun download(
        url: String,
        destination: File,
        partial: File,
        chapterId: Int,
        name: String,
        expectedSize: Long,
        sessionId: String,
    ) {
        var existingBytes = if (partial.exists()) partial.length() else 0L
        var connection = openConnection(url, existingBytes)
        var responseCode = connection.responseCode
        if (existingBytes > 0L && responseCode != HttpURLConnection.HTTP_PARTIAL) {
            connection.disconnect()
            partial.delete()
            existingBytes = 0L
            connection = openConnection(url, 0L)
            responseCode = connection.responseCode
        }
        if (responseCode != HttpURLConnection.HTTP_OK &&
            responseCode != HttpURLConnection.HTTP_PARTIAL
        ) {
            connection.disconnect()
            throw IOException("Quran audio HTTP $responseCode")
        }

        val responseLength = connection.contentLengthLong.coerceAtLeast(0L)
        val totalBytes = when {
            responseLength > 0L -> existingBytes + responseLength
            expectedSize > 0L -> expectedSize
            else -> 0L
        }
        var receivedBytes = existingBytes
        var lastUpdateAt = 0L
        QuranDownloadManager.updateRunningState(
            applicationContext,
            chapterId,
            name,
            partial.path,
            progress(receivedBytes, totalBytes),
        )
        setForeground(
            QuranDownloadManager.foregroundInfo(
                applicationContext,
                name,
                (progress(receivedBytes, totalBytes) * 100).toInt(),
            )
        )

        try {
            BufferedInputStream(connection.inputStream).use { input ->
                FileOutputStream(partial, existingBytes > 0L).use { output ->
                    val buffer = ByteArray(DEFAULT_BUFFER_SIZE * 4)
                    while (true) {
                        if (isStopped ||
                            !QuranDownloadManager.isCurrentSession(
                                applicationContext,
                                sessionId,
                            )
                        ) throw CancellationException("Worker stopped")
                        val count = input.read(buffer)
                        if (count < 0) break
                        output.write(buffer, 0, count)
                        receivedBytes += count
                        val now = System.currentTimeMillis()
                        if (now - lastUpdateAt >= 500L) {
                            val fraction = progress(receivedBytes, totalBytes)
                            QuranDownloadManager.updateRunningState(
                                applicationContext,
                                chapterId,
                                name,
                                partial.path,
                                fraction,
                            )
                            setForeground(
                                QuranDownloadManager.foregroundInfo(
                                    applicationContext,
                                    name,
                                    (fraction * 100).toInt(),
                                )
                            )
                            lastUpdateAt = now
                        }
                    }
                    output.fd.sync()
                }
            }
        } finally {
            connection.disconnect()
        }

        if (partial.length() < 1024L || !hasMp3Signature(partial)) {
            partial.delete()
            throw IOException("Invalid Quran MP3")
        }
        if (destination.exists()) destination.delete()
        if (!partial.renameTo(destination)) {
            partial.copyTo(destination, overwrite = true)
            partial.delete()
        }
    }

    private fun openConnection(url: String, existingBytes: Long): HttpURLConnection {
        return (URL(url).openConnection() as HttpURLConnection).apply {
            connectTimeout = 30_000
            readTimeout = 30_000
            instanceFollowRedirects = true
            useCaches = false
            if (existingBytes > 0L) setRequestProperty("Range", "bytes=$existingBytes-")
            connect()
        }
    }

    private fun progress(received: Long, total: Long): Double {
        if (total <= 0L) return 0.0
        return (received.toDouble() / total.toDouble()).coerceIn(0.0, 1.0)
    }

    private fun hasMp3Signature(file: File): Boolean {
        val header = ByteArray(4096)
        val count = file.inputStream().use { it.read(header) }
        if (count >= 3 &&
            header[0].toInt() == 0x49 &&
            header[1].toInt() == 0x44 &&
            header[2].toInt() == 0x33
        ) return true
        for (index in 0 until (count - 1).coerceAtLeast(0)) {
            val first = header[index].toInt() and 0xff
            val second = header[index + 1].toInt() and 0xff
            if (first == 0xff && second and 0xe0 == 0xe0) return true
        }
        return false
    }
}
