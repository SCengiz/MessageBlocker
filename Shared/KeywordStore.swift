import Foundation

enum KeywordStore {
    static let appGroupID = "group.com.soraycengiz.MessageBlocker"
    private static let key = "blockedKeywords"
    private static let defaultKeywords = ["mt2", "metin2", "server"]

    private static var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupID)
    }

    /// Kurallar hem App Group deposuna hem de uygulamanın kendi deposuna yazılır.
    /// Ücretsiz geliştirici hesaplarında App Group yetkisi her zaman çalışmadığı
    /// için, yerel kopya kuralların kaybolmasını önleyen yedek görevi görür.
    static func load() -> [String] {
        if let shared = sharedDefaults?.stringArray(forKey: key), !shared.isEmpty {
            return shared
        }
        if let local = UserDefaults.standard.stringArray(forKey: key), !local.isEmpty {
            // App Group okunamadıysa yerel kopyayı geri yazmayı dene
            sharedDefaults?.set(local, forKey: key)
            return local
        }
        return defaultKeywords
    }

    static func save(_ keywords: [String]) {
        sharedDefaults?.set(keywords, forKey: key)
        UserDefaults.standard.set(keywords, forKey: key)
    }

    // MARK: - 0850 numara engelleme

    private static let block0850Key = "block0850Senders"

    static func isBlocking0850() -> Bool {
        if let shared = sharedDefaults?.object(forKey: block0850Key) as? Bool {
            return shared
        }
        return UserDefaults.standard.bool(forKey: block0850Key)
    }

    static func setBlocking0850(_ enabled: Bool) {
        sharedDefaults?.set(enabled, forKey: block0850Key)
        UserDefaults.standard.set(enabled, forKey: block0850Key)
    }

    /// Gönderen numarası 0850 ile başlıyor mu? Numara +90 850..., 0850...
    /// veya 850... biçimlerinde gelebildiği için hepsi kontrol edilir.
    static func isSender0850(_ sender: String) -> Bool {
        let digits = sender.filter(\.isNumber)
        return digits.hasPrefix("90850") || digits.hasPrefix("0850") || digits.hasPrefix("850")
    }

    // MARK: - Ticari reklam SMS'i engelleme

    private static let blockAdsKey = "blockCommercialAds"

    static func isBlockingAds() -> Bool {
        if let shared = sharedDefaults?.object(forKey: blockAdsKey) as? Bool {
            return shared
        }
        if let local = UserDefaults.standard.object(forKey: blockAdsKey) as? Bool {
            return local
        }
        return true // varsayılan olarak açık
    }

    static func setBlockingAds(_ enabled: Bool) {
        sharedDefaults?.set(enabled, forKey: blockAdsKey)
        UserDefaults.standard.set(enabled, forKey: blockAdsKey)
    }

    /// Türkiye'de ticari elektronik ileti göndermek, mesajın içinde bir "ret"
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

    /// Kelimeyi harf/rakam sınırlarına saygı duyarak arar.
    private static func containsWord(_ text: String, _ word: String) -> Bool {
        text.split(whereSeparator: { !($0.isLetter || $0.isNumber) })
            .contains { String($0) == word }
    }

    // MARK: - Eşleştirme

    /// Mesajın engellenmesi gerekip gerekmediğini söyler.
    static func shouldBlock(sender: String?, body: String?) -> Bool {
        blockReason(sender: sender, body: body) != nil
    }

    /// Mesajın neden engellendiğini okunur biçimde döndürür; engellenmiyorsa nil.
    /// Uygulamadaki deneme kutusu bunu gösteriyor.
    static func blockReason(sender: String?, body: String?) -> String? {
        if isBlocking0850(), let sender, isSender0850(sender) {
            return "0850 ile başlayan numara kuralı"
        }
        guard let body else { return nil }
        if let keyword = matchingKeyword(in: body) {
            return "“\(keyword)” kelime kuralı"
        }
        if isBlockingAds(), looksLikeCommercialAd(body) {
            return "Ticari reklam SMS'i (içinde yasal ret satırı var)"
        }
        return nil
    }

    /// Kısa kurallarda (mt2 gibi) boşluk/noktalama yok sayılırsa masum
    /// metinlerde yanlış eşleşme olabilir; bu yüzden "sıkıştırılmış" arama
    /// yalnızca bu uzunluktan itibaren uygulanır.
    private static let minLengthForSqueezedMatch = 4

    static func matches(_ messageBody: String) -> Bool {
        matchingKeyword(in: messageBody) != nil
    }

    /// Mesaja hangi kuralın takıldığını söyler; hiçbiri takılmazsa nil döner.
    /// Uygulamadaki deneme kutusu bunu kullanarak sebebi gösterebiliyor.
    static func matchingKeyword(in messageBody: String) -> String? {
        let body = normalize(messageBody)
        let squeezedBody = squeeze(body)

        return load().first { keyword in
            let needle = normalize(keyword)
            guard !needle.isEmpty else { return false }

            if body.contains(needle) { return true }

            // "m e t i n 2", "m.e.t.i.n.2", "m-e-t-i-n-2" gibi araya karakter
            // serpiştirilmiş yazımları yakalamak için harf/rakam dışındaki her
            // şey atılmış hâlde de bakılır.
            let squeezedNeedle = squeeze(needle)
            guard squeezedNeedle.count >= minLengthForSqueezedMatch else { return false }
            return squeezedBody.contains(squeezedNeedle)
        }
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
