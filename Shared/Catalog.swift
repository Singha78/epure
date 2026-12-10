import Foundation

/// Apps connues et leur lien d'ouverture (URL scheme).
/// Une app absente ? Ajoute-la dans Profil › Apps personnalisées.
enum Catalog {
    static let categories: [String] = [
        "Mes apps", "Essentiels", "Messagerie", "Réseaux sociaux", "Vidéo & musique",
        "Productivité", "Déplacements", "Argent & achats", "Bien-être"
    ]

    static let apps: [AppLink] = [
        // Essentiels (apps Apple)
        AppLink(id: "phone", name: "Téléphone", url: "mobilephone://", category: "Essentiels"),
        AppLink(id: "messages", name: "Messages", url: "sms://", category: "Essentiels"),
        AppLink(id: "mail", name: "Mail", url: "message://", category: "Essentiels"),
        AppLink(id: "calendar", name: "Calendrier", url: "calshow://", category: "Essentiels"),
        AppLink(id: "photos", name: "Photos", url: "photos-redirect://", category: "Essentiels"),
        AppLink(id: "notes", name: "Notes", url: "mobilenotes://", category: "Essentiels"),
        AppLink(id: "reminders", name: "Rappels", url: "x-apple-reminderkit://", category: "Essentiels"),
        AppLink(id: "maps", name: "Plans", url: "maps://", category: "Essentiels"),
        AppLink(id: "music", name: "Musique", url: "music://", category: "Essentiels"),
        AppLink(id: "safari", name: "Safari", url: "x-web-search://", category: "Essentiels"),
        AppLink(id: "clock", name: "Horloge", url: "clock-alarm://", category: "Essentiels"),
        AppLink(id: "weather", name: "Météo", url: "weather://", category: "Essentiels"),
        AppLink(id: "books", name: "Livres", url: "ibooks://", category: "Essentiels"),
        AppLink(id: "podcasts", name: "Podcasts", url: "podcasts://", category: "Essentiels"),
        AppLink(id: "files", name: "Fichiers", url: "shareddocuments://", category: "Essentiels"),
        AppLink(id: "wallet", name: "Cartes", url: "shoebox://", category: "Essentiels"),
        AppLink(id: "facetime", name: "FaceTime", url: "facetime://", category: "Essentiels"),
        AppLink(id: "shortcuts", name: "Raccourcis", url: "shortcuts://", category: "Essentiels"),
        AppLink(id: "settings", name: "Réglages", url: "App-prefs:", category: "Essentiels"),
        AppLink(id: "appstore", name: "App Store", url: "itms-apps://", category: "Essentiels"),
        AppLink(id: "health", name: "Santé", url: "x-apple-health://", category: "Essentiels"),

        // Messagerie
        AppLink(id: "whatsapp", name: "WhatsApp", url: "whatsapp://", category: "Messagerie"),
        AppLink(id: "telegram", name: "Telegram", url: "tg://", category: "Messagerie"),
        AppLink(id: "signal", name: "Signal", url: "sgnl://", category: "Messagerie"),
        AppLink(id: "messenger", name: "Messenger", url: "fb-messenger://", category: "Messagerie"),
        AppLink(id: "discord", name: "Discord", url: "discord://", category: "Messagerie"),
        AppLink(id: "gmail", name: "Gmail", url: "googlegmail://", category: "Messagerie"),
        AppLink(id: "outlook", name: "Outlook", url: "ms-outlook://", category: "Messagerie"),
        AppLink(id: "slack", name: "Slack", url: "slack://", category: "Messagerie"),
        AppLink(id: "teams", name: "Teams", url: "msteams://", category: "Messagerie"),

        // Réseaux sociaux
        AppLink(id: "instagram", name: "Instagram", url: "instagram://", category: "Réseaux sociaux"),
        AppLink(id: "tiktok", name: "TikTok", url: "snssdk1233://", category: "Réseaux sociaux"),
        AppLink(id: "x", name: "X", url: "twitter://", category: "Réseaux sociaux"),
        AppLink(id: "facebook", name: "Facebook", url: "fb://", category: "Réseaux sociaux"),
        AppLink(id: "snapchat", name: "Snapchat", url: "snapchat://", category: "Réseaux sociaux"),
        AppLink(id: "threads", name: "Threads", url: "barcelona://", category: "Réseaux sociaux"),
        AppLink(id: "reddit", name: "Reddit", url: "reddit://", category: "Réseaux sociaux"),
        AppLink(id: "pinterest", name: "Pinterest", url: "pinterest://", category: "Réseaux sociaux"),
        AppLink(id: "linkedin", name: "LinkedIn", url: "linkedin://", category: "Réseaux sociaux"),
        AppLink(id: "bereal", name: "BeReal", url: "bereal://", category: "Réseaux sociaux"),
        AppLink(id: "tinder", name: "Tinder", url: "tinder://", category: "Réseaux sociaux"),

        // Vidéo & musique
        AppLink(id: "youtube", name: "YouTube", url: "youtube://", category: "Vidéo & musique"),
        AppLink(id: "netflix", name: "Netflix", url: "nflx://", category: "Vidéo & musique"),
        AppLink(id: "primevideo", name: "Prime Video", url: "aiv://", category: "Vidéo & musique"),
        AppLink(id: "disneyplus", name: "Disney+", url: "disneyplus://", category: "Vidéo & musique"),
        AppLink(id: "twitch", name: "Twitch", url: "twitch://", category: "Vidéo & musique"),
        AppLink(id: "spotify", name: "Spotify", url: "spotify://", category: "Vidéo & musique"),
        AppLink(id: "deezer", name: "Deezer", url: "deezer://", category: "Vidéo & musique"),

        // Productivité
        AppLink(id: "notion", name: "Notion", url: "notion://", category: "Productivité"),
        AppLink(id: "duolingo", name: "Duolingo", url: "duolingo://", category: "Productivité"),

        // Déplacements
        AppLink(id: "googlemaps", name: "Google Maps", url: "comgooglemaps://", category: "Déplacements"),
        AppLink(id: "waze", name: "Waze", url: "waze://", category: "Déplacements"),
        AppLink(id: "uber", name: "Uber", url: "uber://", category: "Déplacements"),

        // Argent & achats
        AppLink(id: "revolut", name: "Revolut", url: "revolut://", category: "Argent & achats"),
        AppLink(id: "amazon", name: "Amazon", url: "com.amazon.mobile.shopping://", category: "Argent & achats"),
        AppLink(id: "vinted", name: "Vinted", url: "vinted://", category: "Argent & achats"),
        AppLink(id: "ubereats", name: "Uber Eats", url: "ubereats://", category: "Argent & achats"),

        // Bien-être
        AppLink(id: "strava", name: "Strava", url: "strava://", category: "Bien-être")
    ]

    static let defaultFavoriteIDs = ["phone", "messages", "whatsapp", "mail", "maps", "music"]

    static var defaultFavorites: [AppLink] {
        defaultFavoriteIDs.compactMap { id in apps.first { $0.id == id } }
    }
}
