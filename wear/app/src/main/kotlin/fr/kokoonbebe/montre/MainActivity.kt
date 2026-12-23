package fr.kokoonbebe.montre

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.runtime.mutableStateOf

class MainActivity : ComponentActivity() {
    /** Écran demandé par la tuile ou le cadran : home, meal, sleep, diaper. */
    private val requested = mutableStateOf<String?>(null)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) read(intent)
        setContent {
            KokoonWatchApp(Store.of(this), requested.value) { requested.value = null }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        read(intent)
    }

    override fun onResume() {
        super.onResume()
        Store.of(this).refresh()
    }

    private fun read(intent: Intent) {
        // Données d'exemple pour les captures d'écran (version de test seulement).
        if (BuildConfig.DEBUG) intent.getStringExtra("demo")?.let { Demo.load(this, it) }
        requested.value = intent.getStringExtra(OPEN)
    }

    companion object {
        const val OPEN = "open"
    }
}
