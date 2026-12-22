package com.pulsemusic.tv

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.speech.RecognizerIntent
import android.view.KeyEvent
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.activity.viewModels
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.focusable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil.compose.AsyncImage

private val AppleRed = Color(0xFFFA243C)
private val BgDark = Color(0xFF0B0B0F)
private val SurfaceDark = Color(0xFF17171F)
private val CardDark = Color(0xFF1E1E28)

class MainActivity : ComponentActivity() {
    private val viewModel: TvMusicViewModel by viewModels()

    private val voiceLauncher = registerForActivityResult(
        ActivityResultContracts.StartActivityForResult()
    ) { result ->
        if (result.resultCode == Activity.RESULT_OK) {
            val matches = result.data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
            val spoken = matches?.firstOrNull()
            if (!spoken.isNullOrBlank()) {
                viewModel.handleVoiceCommand(spoken)
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            MaterialTheme(
                colorScheme = darkColorScheme(
                    primary = AppleRed,
                    background = BgDark,
                    surface = SurfaceDark,
                    onPrimary = Color.White,
                    onBackground = Color.White,
                    onSurface = Color.White
                )
            ) {
                PulseMusicTvApp(
                    vm = viewModel,
                    onStartVoiceMic = { launchVoiceSearch() },
                    onOpenYouTube = { track -> openFullSongOnYouTube(track) }
                )
            }
        }
    }

    private fun openFullSongOnYouTube(track: MusicTrack) {
        viewModel.pause()
        try {
            val q = java.net.URLEncoder.encode("${track.artist} ${track.title} official audio", "UTF-8")
            val uri = android.net.Uri.parse("https://www.youtube.com/results?search_query=$q")
            startActivity(Intent(Intent.ACTION_VIEW, uri))
        } catch (_: Exception) {
            viewModel.showBanner("Instala YouTube en tu TV/teléfono para abrir la canción completa")
        }
    }

    private fun launchVoiceSearch() {
        try {
            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, "es-MX")
                putExtra(RecognizerIntent.EXTRA_PROMPT, "Di un artista o canción (ej. \"Pon Peso Pluma\")")
            }
            voiceLauncher.launch(intent)
        } catch (_: Exception) {
            viewModel.selectedTab = TvTab.SEARCH
            viewModel.showBanner("Micrófono no disponible en este dispositivo — escribe para buscar")
        }
    }

    // Hardware TV Remote Shortcuts (Microphone, Media Keys, Channel Up/Down, Menu)
    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        return when (keyCode) {
            KeyEvent.KEYCODE_SEARCH,
            KeyEvent.KEYCODE_VOICE_ASSIST,
            KeyEvent.KEYCODE_ASSIST -> {
                launchVoiceSearch()
                true
            }
            KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE -> {
                viewModel.togglePlayPause()
                true
            }
            KeyEvent.KEYCODE_MEDIA_PLAY -> {
                viewModel.resume()
                true
            }
            KeyEvent.KEYCODE_MEDIA_PAUSE -> {
                viewModel.pause()
                true
            }
            KeyEvent.KEYCODE_MEDIA_NEXT,
            KeyEvent.KEYCODE_CHANNEL_UP -> {
                viewModel.nextTrack()
                true
            }
            KeyEvent.KEYCODE_MEDIA_PREVIOUS,
            KeyEvent.KEYCODE_CHANNEL_DOWN -> {
                viewModel.previousTrack()
                true
            }
            KeyEvent.KEYCODE_MEDIA_FAST_FORWARD -> {
                viewModel.seekBy(10_000)
                true
            }
            KeyEvent.KEYCODE_MEDIA_REWIND -> {
                viewModel.seekBy(-10_000)
                true
            }
            KeyEvent.KEYCODE_MENU,
            KeyEvent.KEYCODE_INFO -> {
                if (viewModel.currentTrack != null) {
                    viewModel.showNowPlaying = !viewModel.showNowPlaying
                }
                true
            }
            KeyEvent.KEYCODE_BOOKMARK,
            KeyEvent.KEYCODE_PROG_RED -> {
                viewModel.currentTrack?.let { viewModel.toggleFavorite(it) }
                true
            }
            KeyEvent.KEYCODE_BACK -> {
                when {
                    viewModel.showNowPlaying -> {
                        viewModel.showNowPlaying = false
                        true
                    }
                    viewModel.selectedArtist != null -> {
                        viewModel.closeArtist()
                        true
                    }
                    else -> super.onKeyDown(keyCode, event)
                }
            }
            else -> super.onKeyDown(keyCode, event)
        }
    }
}

@Composable
fun PulseMusicTvApp(
    vm: TvMusicViewModel,
    onStartVoiceMic: () -> Unit,
    onOpenYouTube: (MusicTrack) -> Unit
) {
    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(BgDark)
    ) {
        if (vm.showNowPlaying && vm.currentTrack != null) {
            NowPlayingTvScreen(vm = vm, onStartVoiceMic = onStartVoiceMic, onOpenYouTube = onOpenYouTube)
        } else {
            Column(modifier = Modifier.fillMaxSize()) {
                // Top Apple Music TV Bar + Microphone Shortcut
                TopAppleTvBar(vm = vm, onStartVoiceMic = onStartVoiceMic)

                // Voice / Shortcut feedback banner
                vm.voiceStatusBanner?.let { msg ->
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .background(AppleRed.copy(alpha = 0.22f))
                            .padding(horizontal = 24.dp, vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(Icons.Filled.Mic, contentDescription = null, tint = AppleRed, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(8.dp))
                        Text(msg, color = Color.White, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                    }
                }

                // Main Content
                Box(modifier = Modifier.weight(1f)) {
                    val artist = vm.selectedArtist
                    if (artist != null) {
                        ArtistDetailTvScreen(artist = artist, vm = vm)
                    } else {
                        when (vm.selectedTab) {
                            TvTab.HOME -> HomeTvScreen(vm = vm)
                            TvTab.REGIONAL -> RegionalTvScreen(vm = vm)
                            TvTab.RADIO -> RadioTvScreen(vm = vm)
                            TvTab.FAVORITES -> FavoritesTvScreen(vm = vm)
                            TvTab.SEARCH -> SearchTvScreen(vm = vm, onStartVoiceMic = onStartVoiceMic)
                        }
                    }
                }

                // Floating Apple Music Mini Player Bar + TV Shortcut Hints
                vm.currentTrack?.let { track ->
                    TvMiniPlayerBar(track = track, vm = vm)
                }
            }
        }
    }
}

@Composable
fun TopAppleTvBar(vm: TvMusicViewModel, onStartVoiceMic: () -> Unit) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .background(Color(0xFF111118))
            .padding(horizontal = 20.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        // Brand
        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(
                modifier = Modifier
                    .size(34.dp)
                    .clip(RoundedCornerShape(8.dp))
                    .background(AppleRed),
                contentAlignment = Alignment.Center
            ) {
                Icon(Icons.Filled.MusicNote, contentDescription = null, tint = Color.White, modifier = Modifier.size(20.dp))
            }
            Spacer(Modifier.width(10.dp))
            Column {
                Text("PulseMusic", color = Color.White, fontWeight = FontWeight.Bold, fontSize = 17.sp)
                Text("VERIFICADOS • TV", color = AppleRed, fontWeight = FontWeight.Bold, fontSize = 10.sp)
            }
        }

        Spacer(Modifier.width(12.dp))

        // Navigation Tabs (D-pad focusable)
        LazyRow(
            modifier = Modifier.weight(1f),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            items(TvTab.entries) { tab ->
                val selected = vm.selectedTab == tab && vm.selectedArtist == null
                TvFocusableChip(
                    label = tab.label,
                    selected = selected,
                    onClick = {
                        vm.selectedArtist = null
                        vm.selectedTab = tab
                    }
                )
            }
        }

        // Dedicated TV Microphone Shortcut Button
        TvFocusableButton(
            icon = Icons.Filled.Mic,
            label = "Voz",
            accent = true,
            onClick = onStartVoiceMic
        )
    }
}

@Composable
fun TvFocusableChip(label: String, selected: Boolean, onClick: () -> Unit) {
    var focused by remember { mutableStateOf(false) }
    val bg = when {
        selected -> AppleRed
        focused -> Color.White.copy(alpha = 0.22f)
        else -> Color.White.copy(alpha = 0.08f)
    }
    Box(
        modifier = Modifier
            .clip(RoundedCornerShape(50))
            .background(bg)
            .border(
                width = if (focused) 2.dp else 0.dp,
                color = if (focused) Color.White else Color.Transparent,
                shape = RoundedCornerShape(50)
            )
            .onFocusChanged { focused = it.isFocused }
            .focusable()
            .clickable { onClick() }
            .padding(horizontal = 16.dp, vertical = 9.dp)
    ) {
        Text(label, color = Color.White, fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
    }
}

@Composable
fun TvFocusableButton(
    icon: ImageVector,
    label: String? = null,
    accent: Boolean = false,
    onClick: () -> Unit
) {
    var focused by remember { mutableStateOf(false) }
    val bg = when {
        accent -> AppleRed
        focused -> Color.White.copy(alpha = 0.26f)
        else -> Color.White.copy(alpha = 0.12f)
    }
    Row(
        modifier = Modifier
            .clip(RoundedCornerShape(50))
            .background(bg)
            .border(
                width = if (focused) 2.5.dp else 0.dp,
                color = if (focused) Color.White else Color.Transparent,
                shape = RoundedCornerShape(50)
            )
            .onFocusChanged { focused = it.isFocused }
            .focusable()
            .clickable { onClick() }
            .padding(horizontal = if (label != null) 16.dp else 12.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Icon(icon, contentDescription = label, tint = Color.White, modifier = Modifier.size(20.dp))
        if (label != null) {
            Spacer(Modifier.width(6.dp))
            Text(label, color = Color.White, fontWeight = FontWeight.Bold, fontSize = 14.sp)
        }
    }
}

@Composable
fun HomeTvScreen(vm: TvMusicViewModel) {
    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(20.dp),
        verticalArrangement = Arrangement.spacedBy(22.dp)
    ) {
        // Editorial Genre Shelf
        item {
            Text("Regional Mexicano • Esenciales", color = Color.White, fontSize = 22.sp, fontWeight = FontWeight.Bold)
            Spacer(Modifier.height(12.dp))
            LazyRow(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                items(RegionalGenre.entries) { genre ->
                    GenreBannerCard(genre = genre) {
                        vm.selectedGenre = genre
                        vm.selectedTab = TvTab.REGIONAL
                    }
                }
            }
        }

        // Verified Artists Row
        item {
            Text("Cantantes Verificados", color = Color.White, fontSize = 22.sp, fontWeight = FontWeight.Bold)
            Spacer(Modifier.height(12.dp))
            LazyRow(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                items(VerifiedMusicCatalog.verifiedArtists.take(14)) { artist ->
                    ArtistCircleCard(artist = artist, vm = vm) {
                        vm.openArtist(artist)
                    }
                }
            }
        }

        // Top Regional Mexicano Tracks
        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("Top Regional Mexicano", color = Color.White, fontSize = 22.sp, fontWeight = FontWeight.Bold)
                if (vm.featuredTracks.isNotEmpty()) {
                    TvFocusableButton(icon = Icons.Filled.PlayArrow, label = "Reproducir todo", accent = true) {
                        vm.playTrack(vm.featuredTracks.first(), vm.featuredTracks)
                    }
                }
            }
        }

        if (vm.isLoadingHome && vm.featuredTracks.isEmpty()) {
            item {
                Box(Modifier.fillMaxWidth().padding(32.dp), contentAlignment = Alignment.Center) {
                    CircularProgressIndicator(color = AppleRed)
                }
            }
        } else {
            itemsIndexed(vm.featuredTracks) { index, track ->
                TrackRowTv(
                    track = track,
                    rank = index + 1,
                    isCurrent = vm.currentTrack?.id == track.id,
                    isFavorite = vm.isFavorite(track),
                    onClick = { vm.playTrack(track, vm.featuredTracks) },
                    onToggleFav = { vm.toggleFavorite(track) }
                )
            }
        }
    }
}

@Composable
fun RegionalTvScreen(vm: TvMusicViewModel) {
    val filtered = remember(vm.selectedGenre) {
        val g = vm.selectedGenre
        if (g == null) VerifiedMusicCatalog.verifiedArtists
        else VerifiedMusicCatalog.verifiedArtists.filter { it.genre == g }
    }

    Column(modifier = Modifier.fillMaxSize().padding(horizontal = 20.dp, vertical = 14.dp)) {
        LazyRow(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            item {
                TvFocusableChip("Todos (${VerifiedMusicCatalog.verifiedArtists.size})", vm.selectedGenre == null) {
                    vm.selectedGenre = null
                }
            }
            items(RegionalGenre.entries) { genre ->
                TvFocusableChip(genre.title, vm.selectedGenre == genre) {
                    vm.selectedGenre = genre
                }
            }
        }

        Spacer(Modifier.height(16.dp))

        LazyVerticalGrid(
            columns = GridCells.Adaptive(minSize = 165.dp),
            horizontalArrangement = Arrangement.spacedBy(14.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp),
            modifier = Modifier.fillMaxSize()
        ) {
            items(filtered) { artist ->
                ArtistGridCard(artist = artist, vm = vm) {
                    vm.openArtist(artist)
                }
            }
        }
    }
}

@Composable
fun ArtistDetailTvScreen(artist: VerifiedArtist, vm: TvMusicViewModel) {
    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(20.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                TvFocusableButton(icon = Icons.AutoMirrored.Filled.ArrowBack, label = "Volver") {
                    vm.closeArtist()
                }
                Column {
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        Text(artist.name, color = Color.White, fontSize = 26.sp, fontWeight = FontWeight.Bold)
                        Icon(Icons.Filled.Verified, contentDescription = "Verificado", tint = AppleRed, modifier = Modifier.size(22.dp))
                    }
                    Text("Artista Verificado • ${artist.genre.title}", color = Color.Gray, fontSize = 14.sp)
                }
                Spacer(Modifier.weight(1f))
                if (vm.artistTracks.isNotEmpty()) {
                    TvFocusableButton(icon = Icons.Filled.PlayArrow, label = "Reproducir", accent = true) {
                        vm.playTrack(vm.artistTracks.first(), vm.artistTracks)
                    }
                }
            }
        }

        if (vm.isLoadingArtist) {
            item {
                Box(Modifier.fillMaxWidth().padding(40.dp), contentAlignment = Alignment.Center) {
                    CircularProgressIndicator(color = AppleRed)
                }
            }
        } else {
            itemsIndexed(vm.artistTracks) { idx, track ->
                TrackRowTv(
                    track = track,
                    rank = idx + 1,
                    isCurrent = vm.currentTrack?.id == track.id,
                    isFavorite = vm.isFavorite(track),
                    onClick = { vm.playTrack(track, vm.artistTracks) },
                    onToggleFav = { vm.toggleFavorite(track) }
                )
            }
        }
    }
}

@Composable
fun RadioTvScreen(vm: TvMusicViewModel) {
    Column(modifier = Modifier.fillMaxSize().padding(20.dp)) {
        Text("Radio Regional y en Vivo 24/7", color = Color.White, fontSize = 22.sp, fontWeight = FontWeight.Bold)
        Spacer(Modifier.height(14.dp))
        LazyVerticalGrid(
            columns = GridCells.Adaptive(minSize = 240.dp),
            horizontalArrangement = Arrangement.spacedBy(14.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            items(VerifiedMusicCatalog.radioStations) { station ->
                var focused by remember { mutableStateOf(false) }
                val active = vm.currentTrack?.id == station.id
                Box(
                    modifier = Modifier
                        .height(130.dp)
                        .clip(RoundedCornerShape(16.dp))
                        .background(
                            Brush.linearGradient(
                                listOf(AppleRed, Color(0xFF581C87))
                            )
                        )
                        .border(if (focused || active) 3.dp else 0.dp, Color.White, RoundedCornerShape(16.dp))
                        .onFocusChanged { focused = it.isFocused }
                        .focusable()
                        .clickable { vm.playTrack(station, VerifiedMusicCatalog.radioStations) }
                        .padding(16.dp)
                ) {
                    Column(verticalArrangement = Arrangement.SpaceBetween, modifier = Modifier.fillMaxSize()) {
                        Row(horizontalArrangement = Arrangement.SpaceBetween, modifier = Modifier.fillMaxWidth()) {
                            Icon(Icons.Filled.Radio, contentDescription = null, tint = Color.White)
                            Text("EN VIVO", color = Color.White, fontSize = 11.sp, fontWeight = FontWeight.Bold)
                        }
                        Column {
                            Text(station.title, color = Color.White, fontWeight = FontWeight.Bold, fontSize = 17.sp)
                            Text(station.artist, color = Color.White.copy(alpha = 0.85f), fontSize = 13.sp)
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun FavoritesTvScreen(vm: TvMusicViewModel) {
    Column(modifier = Modifier.fillMaxSize().padding(20.dp)) {
        Text("Tus Favoritas (${vm.favorites.size})", color = Color.White, fontSize = 22.sp, fontWeight = FontWeight.Bold)
        Spacer(Modifier.height(12.dp))
        if (vm.favorites.isEmpty()) {
            Text(
                "Aún no tienes canciones favoritas. Presiona la estrella en cualquier canción o el botón rojo del control remoto.",
                color = Color.Gray
            )
        } else {
            LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                itemsIndexed(vm.favorites) { idx, track ->
                    TrackRowTv(
                        track = track,
                        rank = idx + 1,
                        isCurrent = vm.currentTrack?.id == track.id,
                        isFavorite = true,
                        onClick = { vm.playTrack(track, vm.favorites.toList()) },
                        onToggleFav = { vm.toggleFavorite(track) }
                    )
                }
            }
        }
    }
}

@Composable
fun SearchTvScreen(vm: TvMusicViewModel, onStartVoiceMic: () -> Unit) {
    Column(modifier = Modifier.fillMaxSize().padding(20.dp)) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            OutlinedTextField(
                value = vm.searchQuery,
                onValueChange = { vm.updateSearch(it) },
                placeholder = { Text("Buscar cantante verificado o canción...") },
                singleLine = true,
                modifier = Modifier.weight(1f),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedBorderColor = AppleRed,
                    unfocusedBorderColor = Color.Gray,
                    focusedTextColor = Color.White,
                    unfocusedTextColor = Color.White
                )
            )
            TvFocusableButton(icon = Icons.Filled.Mic, label = "Hablar", accent = true, onClick = onStartVoiceMic)
            TvFocusableChip(
                label = if (vm.regionalOnly) "Solo Regional ✓" else "Todos Verificados",
                selected = vm.regionalOnly
            ) {
                vm.regionalOnly = !vm.regionalOnly
                if (vm.searchQuery.isNotBlank()) vm.updateSearch(vm.searchQuery)
            }
        }

        Spacer(Modifier.height(14.dp))

        if (vm.isSearching) {
            Box(Modifier.fillMaxWidth().padding(32.dp), contentAlignment = Alignment.Center) {
                CircularProgressIndicator(color = AppleRed)
            }
        } else if (vm.searchResults.isEmpty() && vm.searchQuery.isNotBlank()) {
            Text("No se encontraron canciones verificadas para \"${vm.searchQuery}\".", color = Color.Gray)
        } else {
            LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                items(vm.searchResults) { track ->
                    TrackRowTv(
                        track = track,
                        rank = null,
                        isCurrent = vm.currentTrack?.id == track.id,
                        isFavorite = vm.isFavorite(track),
                        onClick = { vm.playTrack(track, vm.searchResults) },
                        onToggleFav = { vm.toggleFavorite(track) }
                    )
                }
            }
        }
    }
}

@Composable
fun GenreBannerCard(genre: RegionalGenre, onClick: () -> Unit) {
    var focused by remember { mutableStateOf(false) }
    Box(
        modifier = Modifier
            .width(240.dp)
            .height(130.dp)
            .clip(RoundedCornerShape(16.dp))
            .background(
                Brush.linearGradient(
                    listOf(Color(genre.colorHex), Color(0xFF14141C))
                )
            )
            .border(if (focused) 3.dp else 0.dp, Color.White, RoundedCornerShape(16.dp))
            .onFocusChanged { focused = it.isFocused }
            .focusable()
            .clickable { onClick() }
            .padding(16.dp)
    ) {
        Column(verticalArrangement = Arrangement.SpaceBetween, modifier = Modifier.fillMaxSize()) {
            Text("VERIFICADOS", color = Color.White.copy(alpha = 0.85f), fontSize = 11.sp, fontWeight = FontWeight.Bold)
            Column {
                Text(genre.title, color = Color.White, fontSize = 20.sp, fontWeight = FontWeight.Bold)
                Text(genre.subtitle, color = Color.White.copy(alpha = 0.85f), fontSize = 12.sp, maxLines = 1)
            }
        }
    }
}

@Composable
fun ArtistCircleCard(artist: VerifiedArtist, vm: TvMusicViewModel, onClick: () -> Unit) {
    var focused by remember { mutableStateOf(false) }
    val artworkUrl = vm.artistArtworkMap[artist.id]
    LaunchedEffect(artist.id) {
        vm.ensureArtistArtwork(artist)
    }
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = Modifier
            .width(104.dp)
            .clip(RoundedCornerShape(14.dp))
            .background(if (focused) Color.White.copy(alpha = 0.14f) else Color.Transparent)
            .border(if (focused) 2.dp else 0.dp, Color.White, RoundedCornerShape(14.dp))
            .onFocusChanged { focused = it.isFocused }
            .focusable()
            .clickable { onClick() }
            .padding(8.dp)
    ) {
        Box(
            modifier = Modifier
                .size(72.dp)
                .clip(CircleShape)
                .background(Color(artist.colorHex)),
            contentAlignment = Alignment.Center
        ) {
            if (!artworkUrl.isNullOrBlank()) {
                AsyncImage(
                    model = artworkUrl,
                    contentDescription = artist.name,
                    contentScale = ContentScale.Crop,
                    modifier = Modifier.fillMaxSize()
                )
            } else {
                Text(artist.name.take(2).uppercase(), color = Color.White, fontWeight = FontWeight.Bold, fontSize = 22.sp)
            }
        }
        Spacer(Modifier.height(6.dp))
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(3.dp)) {
            Text(artist.name, color = Color.White, fontSize = 12.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Icon(Icons.Filled.Verified, contentDescription = null, tint = AppleRed, modifier = Modifier.size(12.dp))
        }
    }
}

@Composable
fun ArtistGridCard(artist: VerifiedArtist, vm: TvMusicViewModel, onClick: () -> Unit) {
    var focused by remember { mutableStateOf(false) }
    val artworkUrl = vm.artistArtworkMap[artist.id]
    LaunchedEffect(artist.id) {
        vm.ensureArtistArtwork(artist)
    }
    Card(
        colors = CardDefaults.cardColors(containerColor = CardDark),
        border = if (focused) BorderStroke(2.5.dp, Color.White) else null,
        shape = RoundedCornerShape(14.dp),
        modifier = Modifier
            .height(110.dp)
            .onFocusChanged { focused = it.isFocused }
            .focusable()
            .clickable { onClick() }
    ) {
        Row(
            modifier = Modifier.fillMaxSize().padding(14.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Box(
                modifier = Modifier
                    .size(58.dp)
                    .clip(RoundedCornerShape(10.dp))
                    .background(Color(artist.colorHex)),
                contentAlignment = Alignment.Center
            ) {
                if (!artworkUrl.isNullOrBlank()) {
                    AsyncImage(
                        model = artworkUrl,
                        contentDescription = artist.name,
                        contentScale = ContentScale.Crop,
                        modifier = Modifier.fillMaxSize()
                    )
                } else {
                    Text(artist.name.take(2).uppercase(), color = Color.White, fontWeight = FontWeight.Bold, fontSize = 18.sp)
                }
            }
            Column(modifier = Modifier.weight(1f)) {
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text(artist.name, color = Color.White, fontWeight = FontWeight.Bold, fontSize = 15.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    Icon(Icons.Filled.Verified, contentDescription = null, tint = AppleRed, modifier = Modifier.size(14.dp))
                }
                Text(artist.genre.title, color = Color.Gray, fontSize = 12.sp, maxLines = 1)
            }
        }
    }
}

@Composable
fun TrackRowTv(
    track: MusicTrack,
    rank: Int?,
    isCurrent: Boolean,
    isFavorite: Boolean,
    onClick: () -> Unit,
    onToggleFav: () -> Unit
) {
    var focused by remember { mutableStateOf(false) }
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(if (focused) Color.White.copy(alpha = 0.14f) else SurfaceDark)
            .border(if (focused) 2.dp else 0.dp, Color.White, RoundedCornerShape(12.dp))
            .onFocusChanged { focused = it.isFocused }
            .focusable()
            .clickable { onClick() }
            .padding(horizontal = 14.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        if (rank != null) {
            Text(
                "$rank",
                color = if (rank <= 3) AppleRed else Color.Gray,
                fontWeight = FontWeight.Bold,
                modifier = Modifier.width(24.dp)
            )
        }

        if (!track.artworkUrl.isNullOrBlank()) {
            AsyncImage(
                model = track.artworkUrl,
                contentDescription = track.title,
                contentScale = ContentScale.Crop,
                modifier = Modifier.size(48.dp).clip(RoundedCornerShape(8.dp))
            )
        } else {
            Box(
                modifier = Modifier.size(48.dp).clip(RoundedCornerShape(8.dp)).background(AppleRed),
                contentAlignment = Alignment.Center
            ) {
                Icon(Icons.Filled.MusicNote, contentDescription = null, tint = Color.White)
            }
        }

        Column(modifier = Modifier.weight(1f)) {
            Text(
                track.title,
                color = if (isCurrent) AppleRed else Color.White,
                fontWeight = FontWeight.SemiBold,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                if (track.isVerified) {
                    Icon(Icons.Filled.Verified, contentDescription = null, tint = AppleRed, modifier = Modifier.size(13.dp))
                }
                Text(track.artist, color = Color.Gray, fontSize = 13.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
        }

        TvFocusableButton(
            icon = if (isFavorite) Icons.Filled.Star else Icons.Filled.StarBorder,
            accent = isFavorite,
            onClick = onToggleFav
        )
    }
}

@Composable
fun TvMiniPlayerBar(track: MusicTrack, vm: TvMusicViewModel) {
    val progress = if (vm.durationMs > 0) (vm.currentPosMs.toFloat() / vm.durationMs.toFloat()).coerceIn(0f, 1f) else 0f
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .background(Color(0xFF1A1A24))
    ) {
        if (!track.isLiveRadio && vm.durationMs > 0) {
            LinearProgressIndicator(
                progress = { progress },
                modifier = Modifier.fillMaxWidth().height(3.dp),
                color = AppleRed,
                trackColor = Color.White.copy(alpha = 0.12f)
            )
        }
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            if (!track.artworkUrl.isNullOrBlank()) {
                AsyncImage(
                    model = track.artworkUrl,
                    contentDescription = track.title,
                    contentScale = ContentScale.Crop,
                    modifier = Modifier.size(44.dp).clip(RoundedCornerShape(8.dp))
                )
            }

            Column(modifier = Modifier.weight(1f).clickable { vm.showNowPlaying = true }) {
                Text(track.title, color = Color.White, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                Text(
                    if (vm.isBuffering) "Cargando audio..." else "${track.artist}  •  🎤 Voz | ⏯ Play | CH+/CH-",
                    color = Color.Gray,
                    fontSize = 11.sp,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
            }

            TvFocusableButton(icon = Icons.Filled.SkipPrevious) { vm.previousTrack() }
            if (vm.isBuffering) {
                Box(
                    modifier = Modifier.size(44.dp).clip(CircleShape).background(AppleRed),
                    contentAlignment = Alignment.Center
                ) {
                    CircularProgressIndicator(color = Color.White, strokeWidth = 2.5.dp, modifier = Modifier.size(20.dp))
                }
            } else {
                TvFocusableButton(icon = if (vm.isPlaying) Icons.Filled.Pause else Icons.Filled.PlayArrow, accent = true) {
                    vm.togglePlayPause()
                }
            }
            TvFocusableButton(icon = Icons.Filled.SkipNext) { vm.nextTrack() }
            TvFocusableButton(icon = Icons.Filled.OpenInFull) { vm.showNowPlaying = true }
        }
    }
}

@Composable
fun NowPlayingTvScreen(
    vm: TvMusicViewModel,
    onStartVoiceMic: () -> Unit,
    onOpenYouTube: (MusicTrack) -> Unit
) {
    val track = vm.currentTrack ?: return
    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(Brush.verticalGradient(listOf(Color(0xFF330F1B), BgDark)))
            .padding(28.dp)
    ) {
        Column(modifier = Modifier.fillMaxSize(), verticalArrangement = Arrangement.SpaceBetween) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                TvFocusableButton(icon = Icons.AutoMirrored.Filled.ArrowBack, label = "Cerrar") {
                    vm.showNowPlaying = false
                }
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    if (!track.isLiveRadio) {
                        TvFocusableButton(icon = Icons.Filled.PlayCircle, label = "Completa en YouTube", accent = true) {
                            onOpenYouTube(track)
                        }
                    }
                    TvFocusableButton(icon = Icons.Filled.Mic, label = "Voz", onClick = onStartVoiceMic)
                    TvFocusableButton(icon = Icons.Filled.GraphicEq, label = vm.selectedEqPreset) { vm.cycleEqPreset() }
                    TvFocusableButton(icon = Icons.Filled.Lyrics, label = "Letra", accent = vm.showLyrics) { vm.toggleLyrics() }
                }
            }

            Row(
                modifier = Modifier.weight(1f).fillMaxWidth().padding(vertical = 20.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(32.dp)
            ) {
                // Big Artwork
                if (!track.artworkUrl.isNullOrBlank()) {
                    AsyncImage(
                        model = track.artworkUrl,
                        contentDescription = track.title,
                        contentScale = ContentScale.Crop,
                        modifier = Modifier.size(280.dp).clip(RoundedCornerShape(20.dp))
                    )
                } else {
                    Box(
                        modifier = Modifier.size(280.dp).clip(RoundedCornerShape(20.dp)).background(AppleRed),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(Icons.Filled.MusicNote, contentDescription = null, tint = Color.White, modifier = Modifier.size(96.dp))
                    }
                }

                if (vm.showLyrics) {
                    Column(
                        modifier = Modifier.weight(1f).fillMaxHeight().verticalScroll(rememberScrollState())
                    ) {
                        Text("Letra", color = AppleRed, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                        Spacer(Modifier.height(10.dp))
                        if (vm.isLoadingLyrics) {
                            CircularProgressIndicator(color = AppleRed)
                        } else {
                            Text(vm.currentLyrics, color = Color.White, fontSize = 20.sp, lineHeight = 30.sp, fontWeight = FontWeight.SemiBold)
                        }
                    }
                } else {
                    Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            Icon(Icons.Filled.Verified, contentDescription = null, tint = AppleRed)
                            Text("ARTISTA VERIFICADO • ${vm.selectedEqPreset.uppercase()}", color = Color.White.copy(alpha = 0.75f), fontSize = 12.sp, fontWeight = FontWeight.Bold)
                        }
                        Text(track.title, color = Color.White, fontSize = 32.sp, fontWeight = FontWeight.Bold, maxLines = 2)
                        Text(track.artist, color = Color.White.copy(alpha = 0.8f), fontSize = 20.sp)
                        Text(track.album, color = Color.Gray, fontSize = 15.sp)

                        Spacer(Modifier.height(12.dp))

                        Row(horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.CenterVertically) {
                            TvFocusableButton(icon = Icons.Filled.SkipPrevious) { vm.previousTrack() }
                            TvFocusableButton(
                                icon = if (vm.isPlaying) Icons.Filled.Pause else Icons.Filled.PlayArrow,
                                label = if (vm.isPlaying) "Pausar" else "Reproducir",
                                accent = true
                            ) { vm.togglePlayPause() }
                            TvFocusableButton(icon = Icons.Filled.SkipNext) { vm.nextTrack() }
                            TvFocusableButton(
                                icon = if (vm.isFavorite(track)) Icons.Filled.Star else Icons.Filled.StarBorder,
                                label = "Favorita",
                                accent = vm.isFavorite(track)
                            ) { vm.toggleFavorite(track) }
                        }
                    }
                }
            }
        }
    }
}
