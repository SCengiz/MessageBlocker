import Foundation

/// Hazır kural grubu. Kullanıcı tek tek kelime girmek zorunda kalmasın diye
/// yaygın reklam türleri gruplar hâlinde açılıp kapatılabiliyor.
struct BlockCategory: Identifiable, Hashable {
    let id: String
    let title: String
    let detail: String
    let systemImage: String
    let words: [String]
}

enum KeywordStore {
    static let appGroupID = "group.com.soraycengiz.MessageBlocker"

    private static let keywordsKey = "blockedKeywords"
    private static let safeWordsKey = "safeKeywords"
    private static let block0850Key = "block0850Senders"
    private static let blockAdsKey = "blockCommercialAds"
    private static func categoryKey(_ id: String) -> String { "category_" + id }

    private static let defaultKeywords = ["metin2", "mt2"]

    /// Bu kelimelerden biri geçen mesaj hiçbir koşulda engellenmez. Fatura ve
    /// kargo bildirimlerinin kaybolmaması için diğer tüm kuralların üstündedir.
    private static let defaultSafeWords = [
        "fatura", "ekstre", "son ödeme", "abone no", "sayaç", "tesisat",
        "elektrik", "doğalgaz", "su tüketim",
        "kargo", "takip no", "teslimat", "gönderiniz", "dağıtıma",
        "randevu", "reçete", "tahlil", "sonucunuz"
    ]

    // MARK: - Hazır kural grupları

    static let categories: [BlockCategory] = [
        BlockCategory(
            id: "games",
            title: "Oyun ve özel sunucu reklamları",
            detail: "Metin2, pvp sunucu ve mmorpg açılış duyuruları",
            systemImage: "gamecontroller.fill",
            words: [
                "metin2", "mt2", "pvp", "mmorpg", "knight online", "silkroad",
                "grandmaster", "özel sunucu", "oyun sunucu", "yeni sunucu",
                "sunucumuz", "beta açılış", "oyuncu bekliyor", "online oyna",
                "karakterini", "klan savaş"
            ]
        ),
        BlockCategory(
            id: "betting",
            title: "Bahis, casino ve bonus",
            detail: "Jackpot, deneme bonusu, freespin, iddaa mesajları",
            systemImage: "dice.fill",
            words: [
                "jackpot", "casino", "kumarhane", "bahis", "iddaa", "freespin",
                "free spin", "deneme bonusu", "hoşgeldin bonusu", "çevrimsiz",
                "yatırım şartsız", "slot oyun", "rulet", "poker", "betting",
                "canlı bahis", "bonus", "çevrim şartı", "güvenilir site"
            ]
        ),
        BlockCategory(
            id: "donation",
            title: "Bağış ve yardım talepleri",
            detail: "SMA, hasta çocuk ve yardım kampanyası mesajları",
            systemImage: "heart.fill",
            words: [
                "sma hastası", "sma li", "bağış", "bağışta bulun", "destek olun",
                "yardım kampanya", "hayırsever", "tedavi masraf", "umut ol"
            ]
        ),
        BlockCategory(
            id: "loan",
            title: "Kredi ve borç teklifleri",
            detail: "Anında kredi, limit artışı, borç yapılandırma reklamları",
            systemImage: "banknote.fill",
            words: [
                "anında kredi", "kredi fırsat", "limit artır", "borç yapılandır",
                "nakit avans", "faizsiz kredi", "kredi teklif", "ön onaylı"
            ]
        ),
        BlockCategory(
            id: "shopping",
            title: "İndirim ve kampanya SMS'leri",
            detail: "Son fırsat, net indirim, kupon duyuruları",
            systemImage: "tag.fill",
            words: [
                "son fırsat", "kaçırmayın", "net indirim", "sepette", "kupon kodu",
                "sezon sonu", "stoklarla sınırlı", "size özel indirim"
            ]
        )
    ]

    // MARK: - Depolama
    //
    // Kurallar hem App Group deposuna hem de uygulamanın kendi deposuna
    // yazılır; App Group yetkisi çalışmadığında yerel kopya yedek görevi görür.

    private static var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupID)
    }

    private static func loadList(_ key: String, fallback: [String]) -> [String] {
        if let shared = sharedDefaults?.stringArray(forKey: key), !shared.isEmpty {
            return shared
        }
        if let local = UserDefaults.standard.stringArray(forKey: key), !local.isEmpty {
            sharedDefaults?.set(local, forKey: key)
            return local
        }
        return fallback
    }

    private static func saveList(_ list: [String], key: String) {
        sharedDefaults?.set(list, forKey: key)
        UserDefaults.standard.set(list, forKey: key)
    }

    private static func loadFlag(_ key: String, fallback: Bool) -> Bool {
        if let shared = sharedDefaults?.object(forKey: key) as? Bool { return shared }
        if let local = UserDefaults.standard.object(forKey: key) as? Bool { return local }
        return fallback
    }

    private static func saveFlag(_ value: Bool, key: String) {
        sharedDefaults?.set(value, forKey: key)
        UserDefaults.standard.set(value, forKey: key)
    }

    static func load() -> [String] { loadList(keywordsKey, fallback: defaultKeywords) }
    static func save(_ keywords: [String]) { saveList(keywords, key: keywordsKey) }

    static func loadSafeWords() -> [String] { loadList(safeWordsKey, fallback: defaultSafeWords) }
    static func saveSafeWords(_ words: [String]) { saveList(words, key: safeWordsKey) }

    static func isBlocking0850() -> Bool { loadFlag(block0850Key, fallback: false) }
    static func setBlocking0850(_ enabled: Bool) { saveFlag(enabled, key: block0850Key) }

    static func isBlockingAds() -> Bool { loadFlag(blockAdsKey, fallback: true) }
    static func setBlockingAds(_ enabled: Bool) { saveFlag(enabled, key: blockAdsKey) }

    static func isCategoryEnabled(_ id: String) -> Bool {
        loadFlag(categoryKey(id), fallback: true)
    }

    static func setCategory(_ id: String, enabled: Bool) {
        saveFlag(enabled, key: categoryKey(id))
    }

    static var enabledCategoryCount: Int {
        categories.filter { isCategoryEnabled($0.id) }.count
    }

    // MARK: - Numara kuralı

    /// Numara +90 850..., 0850... veya 850... biçimlerinde gelebiliyor.
    static func isSender0850(_ sender: String) -> Bool {
        let digits = sender.filter(\.isNumber)
        return digits.hasPrefix("90850") || digits.hasPrefix("0850") || digits.hasPrefix("850")
    }

    // MARK: - Ticari reklam SMS'i

    /// Türkiye'de ticari elektronik ileti göndermek, mesajın içinde bir ret
    /// (çıkış) yolu bulundurmayı zorunlu kılıyor: "Red SBEL yaz 4609 gönder",
    /// "Red için ... yazınız", "İYS" gibi. Banka kodu, kargo bildirimi, randevu
    /// hatırlatması gibi ticari olmayan mesajlar bu satırı taşımaz. Reklamın
    /// hangi markayı andığından bağımsız çalıştığı için kelime kovalamaktan
    /// çok daha dayanıklı bir iz.
    static func looksLikeCommercialAd(_ body: String) -> Bool {
        let text = normalize(body)

        if containsWord(text, "iys") { return true }
        if text.contains("ticari ileti") { return true }
        if text.contains("almak istemiyorsaniz") { return true }
        if text.contains("iletisime kapat") { return true }

        // "RED/RET ... yaz / gönder" kalıbı. "red" tam kelime olarak aranır,
        // yoksa "kredi" gibi masum kelimeler yanlışlıkla eşleşir.
        let hasOptOutWord = containsWord(text, "red") || containsWord(text, "ret")
        let hasSendVerb = text.contains("yaz") || text.contains("gonder") || text.contains("gnder")
        return hasOptOutWord && hasSendVerb
    }

    // MARK: - Karar

    /// Mesajın engellenmesi gerekip gerekmediğini söyler.
    static func shouldBlock(sender: String?, body: String?) -> Bool {
        blockReason(sender: sender, body: body) != nil
    }

    /// Mesajın neden engellendiğini okunur biçimde döndürür; engellenmiyorsa nil.
    /// Uygulamadaki deneme kutusu bunu gösteriyor.
    static func blockReason(sender: String?, body: String?) -> String? {
        // Güvenli liste diğer tüm kuralların üstündedir: fatura ve kargo
        // bildirimleri hiçbir koşulda kaybolmasın.
        if let body, safeMatch(in: body) != nil { return nil }

        if isBlocking0850(), let sender, isSender0850(sender) {
            return "0850 ile başlayan numara kuralı"
        }

        guard let body else { return nil }

        if let keyword = matchingKeyword(in: body) {
            return "Kendi kuralın: “\(keyword)”"
        }
        if let category = matchingCategory(in: body) {
            return "\(category.title) (“\(category.matchedWord)”)"
        }
        if isBlockingAds(), looksLikeCommercialAd(body) {
            return "Ticari reklam SMS'i — içinde yasal ret satırı var"
        }
        return nil
    }

    /// Mesajın güvenli listedeki hangi kelimeye takıldığı.
    static func safeMatch(in body: String) -> String? {
        let text = normalize(body)
        let squeezed = squeeze(text)
        return loadSafeWords().first { containsNeedle(text, squeezed, rawNeedle: $0) }
    }

    /// Mesaja kullanıcının hangi kuralının takıldığı.
    static func matchingKeyword(in body: String) -> String? {
        let text = normalize(body)
        let squeezed = squeeze(text)
        return load().first { containsNeedle(text, squeezed, rawNeedle: $0) }
    }

    /// Mesaja hangi hazır grubun hangi kelimesinin takıldığı.
    static func matchingCategory(in body: String) -> (title: String, matchedWord: String)? {
        let text = normalize(body)
        let squeezed = squeeze(text)
        for category in categories where isCategoryEnabled(category.id) {
            if let word = category.words.first(where: { containsNeedle(text, squeezed, rawNeedle: $0) }) {
                return (category.title, word)
            }
        }
        return nil
    }

    static func matches(_ messageBody: String) -> Bool {
        blockReason(sender: nil, body: messageBody) != nil
    }

    // MARK: - Eşleştirme ayrıntıları

    /// Bu uzunluğun altındaki kurallar yalnızca tam kelime olarak aranır.
    /// Aksi hâlde "sma" kelimesi "kısma" içinde, "mt2" kelimesi "problem t2"
    /// içinde eşleşip masum mesajları engellerdi.
    private static let minLengthForSubstring = 5

    private static func containsNeedle(_ text: String, _ squeezedText: String, rawNeedle: String) -> Bool {
        let needle = normalize(rawNeedle)
        guard !needle.isEmpty else { return false }

        let letters = squeeze(needle)
        guard letters.count >= minLengthForSubstring else {
            return containsWord(text, needle)
        }

        if text.contains(needle) { return true }

        // "m e t i n 2", "m.e.t.i.n.2", "m-e-t-i-n-2" gibi araya karakter
        // serpiştirilmiş yazımlar için harf/rakam dışındaki her şey atılır.
        return squeezedText.contains(letters)
    }

    /// Kelimeyi harf/rakam sınırlarına saygı duyarak arar.
    private static func containsWord(_ text: String, _ word: String) -> Bool {
        text.split(whereSeparator: { !($0.isLetter || $0.isNumber) })
            .contains { String($0) == word }
    }

    /// Metni tek bir karşılaştırma biçimine indirger:
    /// 1. Türkçe İ/I/ı/i ayrımını kaldırır.
    /// 2. Reklamcıların filtre atlatmak için kullandığı rakam/sembol
    ///    benzetmelerini harfe çevirir (m3t1n2 -> metin2, met!n2 -> metin2).
    /// 3. Kalan harflerde büyük/küçük harf ve aksan farkını yok sayar.
    private static func normalize(_ s: String) -> String {
        let mapped = String(s.map { char -> Character in
            switch char {
            case "İ", "I", "ı", "i", "1", "!", "|": return "i"
            case "0": return "o"
            case "3": return "e"
            case "4", "@": return "a"
            case "5", "$": return "s"
            case "7": return "t"
            case "8": return "b"
            case "9": return "g"
            default: return char
            }
        })
        return mapped.folding(options: [.diacriticInsensitive, .caseInsensitive],
                              locale: Locale(identifier: "en_US"))
    }

    /// Harf ve rakam dışındaki her şeyi atar.
    private static func squeeze(_ s: String) -> String {
        String(s.filter { $0.isLetter || $0.isNumber })
    }
}
