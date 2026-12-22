package com.shabbirashab.takzo

import android.content.Context
import org.json.JSONObject
import java.io.File
import java.util.UUID

/**
 * Bank SMS waiting to be saved by the Dart side. A small file in the app's private folder.
 * Items are claimed (so the app and the background worker never take the same one),
 * and only removed after Dart says it saved them.
 */
object SmsQueue {
    private const val FILE = "sms_queue.jsonl"
    private const val CLAIM_MS = 2 * 60 * 1000L
    private val claims = HashMap<String, Long>()

    private fun file(c: Context) = File(c.filesDir, FILE)

    @Synchronized
    fun add(c: Context, sender: String, body: String, atMillis: Long) {
        val o = JSONObject()
            .put("id", UUID.randomUUID().toString())
            .put("sender", sender).put("body", body).put("at", atMillis)
        file(c).appendText(o.toString() + "\n")
    }

    @Synchronized
    fun claim(c: Context): List<Map<String, Any>> {
        val f = file(c)
        if (!f.exists()) return emptyList()
        val now = System.currentTimeMillis()
        val out = ArrayList<Map<String, Any>>()
        for (line in f.readLines()) {
            if (line.isBlank()) continue
            val o = JSONObject(line)
            val id = o.getString("id")
            val claimedAt = claims[id]
            if (claimedAt != null && now - claimedAt < CLAIM_MS) continue
            claims[id] = now
            out.add(mapOf("id" to id, "sender" to o.getString("sender"), "body" to o.getString("body"), "at" to o.getLong("at")))
        }
        return out
    }

    @Synchronized
    fun ack(c: Context, ids: Set<String>) {
        val f = file(c)
        if (!f.exists()) return
        val keep = f.readLines().filter { it.isNotBlank() && !ids.contains(JSONObject(it).getString("id")) }
        if (keep.isEmpty()) f.delete() else f.writeText(keep.joinToString("\n") + "\n")
        ids.forEach { claims.remove(it) }
    }
}
