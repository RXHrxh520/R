package dev.r.app

import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            MaterialTheme {
                Surface(modifier = Modifier.fillMaxSize()) {
                    Info()
                }
            }
        }
    }
}

@Composable
private fun Info() {
    Column(modifier = Modifier.fillMaxSize().padding(24.dp)) {
        Text(text = "compileSdk 37 / targetSdk 37 / minSdk 24")
        Text(text = "device: API ${Build.VERSION.SDK_INT} (${Build.VERSION.RELEASE})")
        Text(text = "native: ${Native.info()}")
    }
}

object Native {
    init {
        System.loadLibrary("r")
    }

    external fun info(): String
}
