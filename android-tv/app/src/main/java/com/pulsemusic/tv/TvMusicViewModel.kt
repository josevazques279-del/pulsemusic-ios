package com.pulsemusic.tv

import android.app.Application
import android.media.AudioAttributes
import android.media.MediaPlayer
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

enum class TvTab(val label: String) {
    HOME("Inicio"),
    REGIONAL("Regional Mexicano"),
    RADIO("Radio"),
    FAVORITES("Favoritas"),
    SEARCH("Buscar")
}

class TvMusicViewModel(application: Application) : AndroidViewModel(application) {
    var selectedTab by mutableStateOf(TvTab.HOME)
    var selectedGenre by mutableStateOf<RegionalGenre?>(null)
    var selectedArtist by mutableStateOf<VerifiedArtist?>(null)
    var showNowPlaying by mutableStateOf(false)
    var showLyrics by mutableStateOf(false)

    var featuredTracks by mutableStateOf<List<MusicTrack>>(emptyList())
    var artistTracks by mutableStateOf<List<MusicTrack>>(emptyList())
    var searchResults by mutableStateOf<List<MusicTrack>>(emptyList())
    var searchQuery by mutableStateOf("")
    var regionalOnly by mutableStateOf(true)
    var voiceStatusBanner by mutableStateOf<String?>(null)

    var isLoadingHome by mutableStateOf(false)
    var isLoadingArtist by mutableStateOf(false)
    var isSearching by mutableStateOf(false)

    var currentTrack by mutableStateOf<MusicTrack?>(null)
    var isPlaying by mutableStateOf(false)
    var isBuffering by mutableStateOf(false)
    var currentPosMs by mutableIntStateOf(0)
    var durationMs by mutableIntStateOf(0)
    var currentLyrics by mutableStateOf("")
    var isLoadingLyrics by mutableStateOf(false)
    var selectedEqPreset by mutableStateOf("Regional Mexicano")

    val eqPresets = listOf("Regional Mexicano", "Bass Booster", "Apple Digital Master", "Acústico", "Noche")

    val favorites = mutableStateListOf<MusicTrack>()
    val recentlyPlayed = mutableStateListOf<MusicTrack>()
    private var queue: List<MusicTrack> = emptyList()
    private var queueIndex: Int = 0

    private var mediaPlayer: MediaPlayer? = null
    private var progressJob: Job? = null
    private var searchJob: Job? = null

    init {
        loadHome()
    }

    fun loadHome() {
        if (isLoadingHome) return
        viewModelScope.launch {
            isLoadingHome = true
            val spotlights = listOf("Peso Pluma", "Natanael Cano", "Junior H", "Fuerza Regida", "Carin Leon", "Christian Nodal", "Grupo Frontera", "Banda MS")
            val collected = mutableListOf<MusicTrack>()
            for (name in spotlights) {
                val tracks = VerifiedMusicCatalog.searchVerifiedTracks(name, limit = 5, regionalOnly = true)
                collected.addAll(tracks.take(3))
            }
            featuredTracks = collected.distinctBy { VerifiedMusicCatalog.normalize("${it.title}-${it.artist}") }
            isLoadingHome = false
        }
    }

    fun openArtist(artist: VerifiedArtist) {
        selectedArtist = artist
        artistTracks = emptyList()
        viewModelScope.launch {
            isLoadingArtist = true
            artistTracks = VerifiedMusicCatalog.searchVerifiedTracks(
                query = artist.searchQuery,
                limit = 25,
                regionalOnly = false,
                exactArtist = artist.name
            )
            isLoadingArtist = false
        }
    }

    fun closeArtist() {
        selectedArtist = null
    }

    fun updateSearch(query: String) {
        searchQuery = query
        searchJob?.cancel()
        if (query.isBlank()) {
            searchResults = emptyList()
            return
        }
        searchJob = viewModelScope.launch {
            delay(320)
            isSearching = true
            searchResults = VerifiedMusicCatalog.searchVerifiedTracks(
                query = query,
                limit = 30,
                regionalOnly = regionalOnly
            )
            isSearching = false
        }
    }

    fun handleVoiceCommand(spokenText: String) {
        val raw = spokenText.trim()
        val norm = VerifiedMusicCatalog.normalize(raw)
        if (norm.isBlank()) return

        showBanner("Voz: \"$raw\"")

        when {
            norm == "pausa" || norm == "detener" || norm == "para" || norm == "pause" -> {
                pause()
                return
            }
            norm == "reproducir" || norm == "play" || norm == "continua" || norm == "reanudar" -> {
                resume()
                return
            }
            norm.contains("siguiente") || norm.contains("otra") || norm == "next" -> {
                nextTrack()
                return
            }
            norm.contains("anterior") || norm.contains("atras") || norm == "previous" -> {
                previousTrack()
                return
            }
            norm.contains("radio") -> {
                selectedTab = TvTab.RADIO
                selectedArtist = null
                playTrack(VerifiedMusicCatalog.radioStations.first(), VerifiedMusicCatalog.radioStations)
                return
            }
            norm.contains("letra") || norm.contains("lyrics") -> {
                if (currentTrack != null) {
                    showNowPlaying = true
                    toggleLyrics()
                }
                return
            }
            norm.contains("favorit") -> {
                selectedTab = TvTab.FAVORITES
                selectedArtist = null
                return
            }
        }

        val cleanedQuery = raw
            .replace(Regex("^(pon|reproduce|reproducir|busca|buscar|escuchar|quiero escuchar)\\s+", RegexOption.IGNORE_CASE), "")
            .trim()
            .ifBlank { raw }

        val shouldAutoPlay = norm.startsWith("pon ") || norm.startsWith("reproduce ") || norm.startsWith("escuchar ")
        selectedArtist = null
        selectedTab = TvTab.SEARCH
        searchQuery = cleanedQuery

        viewModelScope.launch {
            isSearching = true
            val results = VerifiedMusicCatalog.searchVerifiedTracks(
                query = cleanedQuery,
                limit = 30,
                regionalOnly = regionalOnly
            )
            searchResults = results
            isSearching = false
            if (shouldAutoPlay && results.isNotEmpty()) {
                playTrack(results.first(), results)
                showBanner("Reproduciendo: ${results.first().title} — ${results.first().artist}")
            }
        }
    }

    private fun showBanner(message: String) {
        voiceStatusBanner = message
        viewModelScope.launch {
            delay(3500)
            if (voiceStatusBanner == message) {
                voiceStatusBanner = null
            }
        }
    }

    fun playTrack(track: MusicTrack, list: List<MusicTrack>) {
        queue = list.ifEmpty { listOf(track) }
        queueIndex = queue.indexOfFirst { it.id == track.id }.coerceAtLeast(0)
        startPlayback(queue[queueIndex])
    }

    private fun startPlayback(track: MusicTrack) {
        releasePlayer()
        currentTrack = track
        isBuffering = true
        isPlaying = false
        currentPosMs = 0
        durationMs = 0
        currentLyrics = ""

        recentlyPlayed.removeAll { it.id == track.id }
        recentlyPlayed.add(0, track)
        if (recentlyPlayed.size > 20) {
            recentlyPlayed.removeAt(recentlyPlayed.lastIndex)
        }

        try {
            val mp = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                setDataSource(track.streamUrl)
                setOnPreparedListener { player ->
                    this@TvMusicViewModel.isBuffering = false
                    this@TvMusicViewModel.durationMs = if (track.isLiveRadio) 0 else player.duration.coerceAtLeast(0)
                    player.start()
                    this@TvMusicViewModel.isPlaying = true
                    startProgressUpdater()
                }
                setOnCompletionListener {
                    this@TvMusicViewModel.isPlaying = false
                    if (!track.isLiveRadio) {
                        nextTrack()
                    }
                }
                setOnErrorListener { _, _, _ ->
                    this@TvMusicViewModel.isBuffering = false
                    this@TvMusicViewModel.isPlaying = false
                    true
                }
                prepareAsync()
            }
            mediaPlayer = mp
        } catch (_: Exception) {
            isBuffering = false
            isPlaying = false
        }
    }

    private fun startProgressUpdater() {
        progressJob?.cancel()
        progressJob = viewModelScope.launch {
            while (true) {
                val mp = mediaPlayer
                if (mp != null && isPlaying) {
                    try {
                        currentPosMs = mp.currentPosition
                        if (durationMs <= 0 && !(currentTrack?.isLiveRadio ?: false)) {
                            durationMs = mp.duration.coerceAtLeast(0)
                        }
                    } catch (_: Exception) {}
                }
                delay(400)
            }
        }
    }

    fun togglePlayPause() {
        if (isPlaying) pause() else resume()
    }

    fun pause() {
        try {
            mediaPlayer?.pause()
            isPlaying = false
        } catch (_: Exception) {}
    }

    fun resume() {
        try {
            if (mediaPlayer != null) {
                mediaPlayer?.start()
                isPlaying = true
                startProgressUpdater()
            } else if (queue.isNotEmpty()) {
                startPlayback(queue[queueIndex])
            }
        } catch (_: Exception) {}
    }

    fun nextTrack() {
        if (queue.isEmpty()) return
        queueIndex = (queueIndex + 1) % queue.size
        startPlayback(queue[queueIndex])
    }

    fun previousTrack() {
        if (queue.isEmpty()) return
        queueIndex = if (queueIndex > 0) queueIndex - 1 else queue.lastIndex
        startPlayback(queue[queueIndex])
    }

    fun seekBy(deltaMs: Int) {
        val mp = mediaPlayer ?: return
        if (currentTrack?.isLiveRadio == true) return
        try {
            val target = (mp.currentPosition + deltaMs).coerceIn(0, mp.duration.coerceAtLeast(1))
            mp.seekTo(target)
            currentPosMs = target
        } catch (_: Exception) {}
    }

    fun isFavorite(track: MusicTrack): Boolean = favorites.any { it.id == track.id }

    fun toggleFavorite(track: MusicTrack) {
        if (isFavorite(track)) {
            favorites.removeAll { it.id == track.id }
            showBanner("Quitada de Favoritas")
        } else {
            favorites.add(0, track)
            showBanner("Añadida a Favoritas")
        }
    }

    fun toggleLyrics() {
        showLyrics = !showLyrics
        val track = currentTrack ?: return
        if (showLyrics && currentLyrics.isBlank()) {
            viewModelScope.launch {
                isLoadingLyrics = true
                currentLyrics = if (track.isLiveRadio) {
                    "Transmisión de radio en vivo."
                } else {
                    VerifiedMusicCatalog.fetchLyrics(track.artist, track.title)
                }
                isLoadingLyrics = false
            }
        }
    }

    fun cycleEqPreset() {
        val idx = eqPresets.indexOf(selectedEqPreset)
        selectedEqPreset = eqPresets[(idx + 1) % eqPresets.size]
        showBanner("EQ: $selectedEqPreset")
    }

    private fun releasePlayer() {
        progressJob?.cancel()
        try {
            mediaPlayer?.stop()
            mediaPlayer?.release()
        } catch (_: Exception) {}
        mediaPlayer = null
    }

    override fun onCleared() {
        super.onCleared()
        releasePlayer()
    }
}
