package com.shabbirashab.takzo

import android.content.Context

/** Rule 3: only bank and wallet SMS are kept. The word list comes from the Dart side. */
object SmsGate {
    private const val PREFS = "takzo_native"
    private const val KEY = "gate_tokens"
    private val splitter = Regex("[^\\p{L}\\p{N}]+")

    private fun norm(s: String) = " " + s.lowercase().replace(splitter, " ").trim() + " "

    fun setTokens(c: Context, tokens: List<String>) {
        c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putStringSet(KEY, tokens.toSet()).apply()
    }

    /** True when the sender (or text) holds a known bank word. Nothing is saved when false. */
    fun isBank(c: Context, sender: String, body: String): Boolean {
        val tokens = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getStringSet(KEY, null) ?: return false
        val s = norm(sender)
        val b = norm(body)
        return tokens.any { t -> val n = " $t "; s.contains(n) || b.contains(n) }
    }
}
