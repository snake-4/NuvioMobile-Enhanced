package com.nuvio.app.features.player

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.CastConnected
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import nuvio.composeapp.generated.resources.Res
import nuvio.composeapp.generated.resources.player_cast_casting_to
import org.jetbrains.compose.resources.stringResource
import platform.Foundation.NSURL

internal fun isIosCastableSource(url: String, audioUrl: String?): Boolean {
    if (!audioUrl.isNullOrBlank()) return false
    val parsed = NSURL(string = url)
    val scheme = parsed.scheme?.lowercase() ?: return false
    if (scheme != "http" && scheme != "https") return false
    return parsed.host?.lowercase()?.let {
        it.isNotBlank() && it !in setOf("localhost", "127.0.0.1", "0.0.0.0", "::1", "[::1]")
    } == true
}

internal fun iosCastContentType(url: String, streamType: String?): String {
    val normalizedType = streamType.orEmpty().lowercase()
    val path = url.substringBefore('?').lowercase()
    return when {
        normalizedType.contains("hls") || path.endsWith(".m3u8") -> "application/x-mpegurl"
        normalizedType.contains("dash") || path.endsWith(".mpd") -> "application/dash+xml"
        path.endsWith(".webm") -> "video/webm"
        else -> "video/mp4"
    }
}

@Composable
internal fun PlayerCastOverlay(deviceName: String) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black)
            .padding(horizontal = 32.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        Icon(
            imageVector = Icons.Rounded.CastConnected,
            contentDescription = null,
            tint = Color.White,
            modifier = Modifier.size(56.dp),
        )
        Text(
            text = stringResource(Res.string.player_cast_casting_to, deviceName),
            color = Color.White,
            fontSize = 16.sp,
            textAlign = TextAlign.Center,
            style = MaterialTheme.typography.bodyLarge,
        )
    }
}
