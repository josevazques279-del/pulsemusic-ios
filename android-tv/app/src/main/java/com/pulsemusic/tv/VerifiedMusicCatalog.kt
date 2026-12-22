package com.pulsemusic.tv

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.text.Normalizer

enum class RegionalGenre(val title: String, val subtitle: String, val colorHex: Long) {
    CORRIDOS("Corridos Tumbados", "El sonido urbano del regional", 0xFFFA243C),
    BANDA("Banda", "Sinaloense y romántica", 0xFFF59E0B),
    NORTENO("Norteño", "Acordeón, bajo sexto y clásicos", 0xFF10B981),
    SIERRENO("Sierreño", "Guitarras, requinto y sentimiento", 0xFF8B5CF6),
    MARIACHI("Mariachi", "Tradición e íconos de México", 0xFFE11D48)
}

data class VerifiedArtist(
    val id: String,
    val name: String,
    val genre: RegionalGenre,
    val searchQuery: String = name,
    val colorHex: Long = 0xFFFA243C
)

data class MusicTrack(
    val id: String,
    val title: String,
    val artist: String,
    val album: String,
    val streamUrl: String,
    val artworkUrl: String?,
    val isVerified: Boolean = true,
    val isLiveRadio: Boolean = false
)

object VerifiedMusicCatalog {
    val verifiedArtists: List<VerifiedArtist> = listOf(
        // Corridos Tumbados
        VerifiedArtist("peso-pluma", "Peso Pluma", RegionalGenre.CORRIDOS, colorHex = 0xFFFA243C),
        VerifiedArtist("natanael-cano", "Natanael Cano", RegionalGenre.CORRIDOS, colorHex = 0xFFE11D48),
        VerifiedArtist("junior-h", "Junior H", RegionalGenre.CORRIDOS, colorHex = 0xFF6366F1),
        VerifiedArtist("fuerza-regida", "Fuerza Regida", RegionalGenre.CORRIDOS, colorHex = 0xFFF97316),
        VerifiedArtist("tito-double-p", "Tito Double P", RegionalGenre.CORRIDOS, colorHex = 0xFFDC2626),
        VerifiedArtist("gabito-ballesteros", "Gabito Ballesteros", RegionalGenre.CORRIDOS, colorHex = 0xFF8B5CF6),
        VerifiedArtist("oscar-maydon", "Oscar Maydon", RegionalGenre.CORRIDOS, colorHex = 0xFFEC4899),
        VerifiedArtist("luis-r-conriquez", "Luis R Conriquez", RegionalGenre.CORRIDOS, colorHex = 0xFFEA580C),
        VerifiedArtist("xavi", "Xavi", RegionalGenre.CORRIDOS, colorHex = 0xFF14B8A6),
        VerifiedArtist("eslabon-armado", "Eslabón Armado", RegionalGenre.CORRIDOS, colorHex = 0xFFA855F7),
        VerifiedArtist("chino-pacas", "Chino Pacas", RegionalGenre.CORRIDOS, colorHex = 0xFFEF4444),
        VerifiedArtist("neton-vega", "Neton Vega", RegionalGenre.CORRIDOS, colorHex = 0xFFF43F5E),
        VerifiedArtist("marca-registrada", "Marca Registrada", RegionalGenre.CORRIDOS, "Grupo Marca Registrada", 0xFF2563EB),
        VerifiedArtist("ivan-cornejo", "Iván Cornejo", RegionalGenre.CORRIDOS, colorHex = 0xFF7C3AED),

        // Banda
        VerifiedArtist("banda-ms", "Banda MS", RegionalGenre.BANDA, "Banda MS de Sergio Lizarraga", 0xFFD97706),
        VerifiedArtist("julion-alvarez", "Julión Álvarez", RegionalGenre.BANDA, "Julion Alvarez y su Norteno Banda", 0xFFB45309),
        VerifiedArtist("la-arrolladora", "La Arrolladora", RegionalGenre.BANDA, "La Arrolladora Banda El Limon", 0xFFEAB308),
        VerifiedArtist("banda-el-recodo", "Banda El Recodo", RegionalGenre.BANDA, colorHex = 0xFFCA8A04),
        VerifiedArtist("la-adictiva", "La Adictiva", RegionalGenre.BANDA, colorHex = 0xFFF59E0B),
        VerifiedArtist("banda-los-recoditos", "Banda Los Recoditos", RegionalGenre.BANDA, colorHex = 0xFFEA580C),
        VerifiedArtist("el-fantasma", "El Fantasma", RegionalGenre.BANDA, colorHex = 0xFF9A3412),

        // Norteño
        VerifiedArtist("grupo-frontera", "Grupo Frontera", RegionalGenre.NORTENO, colorHex = 0xFF10B981),
        VerifiedArtist("tigres-del-norte", "Los Tigres del Norte", RegionalGenre.NORTENO, colorHex = 0xFF059669),
        VerifiedArtist("alfredo-olivas", "Alfredo Olivas", RegionalGenre.NORTENO, colorHex = 0xFF0D9488),
        VerifiedArtist("eden-munoz", "Edén Muñoz", RegionalGenre.NORTENO, colorHex = 0xFF0284C7),
        VerifiedArtist("intocable", "Intocable", RegionalGenre.NORTENO, colorHex = 0xFF16A34A),
        VerifiedArtist("calibre-50", "Calibre 50", RegionalGenre.NORTENO, colorHex = 0xFF047857),
        VerifiedArtist("tucanes-de-tijuana", "Los Tucanes de Tijuana", RegionalGenre.NORTENO, colorHex = 0xFF15803D),
        VerifiedArtist("ramon-ayala", "Ramón Ayala", RegionalGenre.NORTENO, "Ramon Ayala y Sus Bravos del Norte", 0xFF0F766E),
        VerifiedArtist("pesado", "Pesado", RegionalGenre.NORTENO, "Grupo Pesado", 0xFF065F46),

        // Sierreño
        VerifiedArtist("christian-nodal", "Christian Nodal", RegionalGenre.SIERRENO, colorHex = 0xFF9333EA),
        VerifiedArtist("carin-leon", "Carín León", RegionalGenre.SIERRENO, colorHex = 0xFF7E22CE),
        VerifiedArtist("virlan-garcia", "Virlán García", RegionalGenre.SIERRENO, colorHex = 0xFF6D28D9),
        VerifiedArtist("ariel-camacho", "Ariel Camacho", RegionalGenre.SIERRENO, "Ariel Camacho y Los Plebes del Rancho", 0xFF5B21B6),
        VerifiedArtist("marca-mp", "Marca MP", RegionalGenre.SIERRENO, colorHex = 0xFFA21CAF),
        VerifiedArtist("alta-consigna", "Alta Consigna", RegionalGenre.SIERRENO, colorHex = 0xFF4F46E5),

        // Mariachi
        VerifiedArtist("vicente-fernandez", "Vicente Fernández", RegionalGenre.MARIACHI, colorHex = 0xFFBE123C),
        VerifiedArtist("alejandro-fernandez", "Alejandro Fernández", RegionalGenre.MARIACHI, colorHex = 0xFF9F1239),
        VerifiedArtist("pepe-aguilar", "Pepe Aguilar", RegionalGenre.MARIACHI, colorHex = 0xFF1D4ED8),
        VerifiedArtist("angela-aguilar", "Ángela Aguilar", RegionalGenre.MARIACHI, colorHex = 0xFFDB2777),
        VerifiedArtist("juan-gabriel", "Juan Gabriel", RegionalGenre.MARIACHI, colorHex = 0xFFC026D3),
        VerifiedArtist("antonio-aguilar", "Antonio Aguilar", RegionalGenre.MARIACHI, colorHex = 0xFFB91C1C)
    )

    val radioStations: List<MusicTrack> = listOf(
        MusicTrack(
            id = "radio-laraza",
            title = "La Raza Regional 24/7",
            artist = "Regional Mexicano en Vivo",
            album = "Radio HD",
            streamUrl = "https://playerservices.streamtheworld.com/api/livestream-redirect/KLAXFM.mp3",
            artworkUrl = null,
            isVerified = true,
            isLiveRadio = true
        ),
        MusicTrack(
            id = "radio-quebuena",
            title = "Qué Buena Banda & Norteño",
            artist = "Banda y Norteño en Vivo",
            album = "Radio HD",
            streamUrl = "https://playerservices.streamtheworld.com/api/livestream-redirect/KBUEFM.mp3",
            artworkUrl = null,
            isVerified = true,
            isLiveRadio = true
        ),
        MusicTrack(
            id = "radio-groovesalad",
            title = "Groove Salad Chill",
            artist = "Ambient / Chillout",
            album = "Radio HD",
            streamUrl = "https://ice2.somafm.com/groovesalad-128-mp3",
            artworkUrl = null,
            isVerified = true,
            isLiveRadio = true
        ),
        MusicTrack(
            id = "radio-vaporwaves",
            title = "Vaporwaves Retro",
            artist = "Synthwave / Retro",
            album = "Radio HD",
            streamUrl = "https://ice2.somafm.com/vaporwaves-128-mp3",
            artworkUrl = null,
            isVerified = true,
            isLiveRadio = true
        )
    )

    private val blockedKeywords = listOf(
        "karaoke", "tribute", "tributo", "originally performed", "in the style of",
        "cover band", "ringtone", "lullaby", "8-bit", "piano version", "made famous by"
    )

    private val normalizedVerifiedNames = verifiedArtists.map { normalize(it.name) }

    fun normalize(input: String): String {
        val decomposed = Normalizer.normalize(input, Normalizer.Form.NFD)
        return decomposed.replace("\\p{InCombiningDiacriticalMarks}+".toRegex(), "")
            .lowercase()
            .trim()
    }

    fun isVerifiedRegionalArtist(name: String): Boolean {
        val norm = normalize(name)
        return normalizedVerifiedNames.any { norm.contains(it) || it.contains(norm) }
    }

    private fun isCleanOfficial(title: String, artist: String, album: String): Boolean {
        val combined = normalize("$title $artist $album")
        return blockedKeywords.none { combined.contains(it) }
    }

    suspend fun searchVerifiedTracks(
        query: String,
        limit: Int = 25,
        regionalOnly: Boolean = true,
        exactArtist: String? = null
    ): List<MusicTrack> = withContext(Dispatchers.IO) {
        try {
            val encoded = URLEncoder.encode(query, "UTF-8")
            val url = URL("https://itunes.apple.com/search?term=$encoded&country=MX&media=music&entity=song&limit=$limit")
            val conn = (url.openConnection() as HttpURLConnection).apply {
                connectTimeout = 8000
                readTimeout = 8000
                requestMethod = "GET"
            }
            val body = conn.inputStream.bufferedReader().use { it.readText() }
            conn.disconnect()

            val json = JSONObject(body)
            val arr = json.optJSONArray("results") ?: return@withContext emptyList()
            val normExact = exactArtist?.let { normalize(it) }
            val seen = mutableSetOf<String>()
            val tracks = mutableListOf<MusicTrack>()

            for (i in 0 until arr.length()) {
                val item = arr.optJSONObject(i) ?: continue
                val title = item.optString("trackName", "")
                val artist = item.optString("artistName", "")
                val album = item.optString("collectionName", "Sencillo")
                val preview = item.optString("previewUrl", "")
                val artistId = item.optLong("artistId", 0L)
                if (title.isBlank() || artist.isBlank() || preview.isBlank() || artistId == 0L) continue
                if (!isCleanOfficial(title, artist, album)) continue

                val normArtist = normalize(artist)
                if (normExact != null) {
                    if (!normArtist.contains(normExact) && !normExact.contains(normArtist)) continue
                } else if (regionalOnly) {
                    if (!isVerifiedRegionalArtist(artist)) continue
                }

                val dedupKey = normalize("$title-$artist")
                if (!seen.add(dedupKey)) continue

                val art = item.optString("artworkUrl100", "")
                    .takeIf { it.isNotBlank() }
                    ?.replace("100x100bb", "600x600bb")

                tracks.add(
                    MusicTrack(
                        id = "${item.optLong("trackId", i.toLong())}-$dedupKey",
                        title = title,
                        artist = artist,
                        album = album,
                        streamUrl = preview,
                        artworkUrl = art,
                        isVerified = true,
                        isLiveRadio = false
                    )
                )
            }
            tracks
        } catch (_: Exception) {
            emptyList()
        }
    }

    suspend fun fetchLyrics(artist: String, title: String): String = withContext(Dispatchers.IO) {
        try {
            val a = URLEncoder.encode(artist, "UTF-8").replace("+", "%20")
            val t = URLEncoder.encode(title, "UTF-8").replace("+", "%20")
            val url = URL("https://api.lyrics.ovh/v1/$a/$t")
            val conn = (url.openConnection() as HttpURLConnection).apply {
                connectTimeout = 6000
                readTimeout = 6000
            }
            val body = conn.inputStream.bufferedReader().use { it.readText() }
            conn.disconnect()
            val lyrics = JSONObject(body).optString("lyrics", "").trim()
            lyrics.ifBlank { "Letra no disponible para \"$title\" de $artist." }
        } catch (_: Exception) {
            "Letra no disponible por el momento para \"$title\" de $artist."
        }
    }
}
