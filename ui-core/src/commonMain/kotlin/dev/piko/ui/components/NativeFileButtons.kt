package dev.piko.ui.components

import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp

/** Optional host renderer. The shared UI owns callbacks, menu anchors and selection. */
interface NativeFileButtons {
    @Composable
    fun Button(modifier: Modifier, symbol: String, label: String, title: String, emphasized: Boolean, onClick: () -> Unit)
}

val LocalNativeFileButtons = staticCompositionLocalOf<NativeFileButtons?> { null }

@Composable
fun FileActionButton(
    symbol: String,
    label: String,
    onClick: () -> Unit,
    title: String = "",
    width: Int = 44,
    height: Int = 44,
    emphasized: Boolean = false,
    fallback: @Composable () -> Unit,
) {
    val host = LocalNativeFileButtons.current
    if (host == null) fallback()
    else host.Button(Modifier.size(width.dp, height.dp), symbol, label, title, emphasized, onClick)
}
