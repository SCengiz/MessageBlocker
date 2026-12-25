import SwiftUI

struct ContentView: View {
    @State private var keywords: [String] = KeywordStore.load()
    @State private var safeWords: [String] = KeywordStore.loadSafeWords()
    @State private var newKeyword: String = ""
    @State private var newSafeWord: String = ""
    @State private var block0850: Bool = KeywordStore.isBlocking0850()
    @State private var blockAds: Bool = KeywordStore.isBlockingAds()
    @State private var categoryStates: [String: Bool] = Dictionary(
        uniqueKeysWithValues: KeywordStore.categories.map { ($0.id, KeywordStore.isCategoryEnabled($0.id)) }
    )
    @State private var testText: String = ""

    @FocusState private var keywordFocused: Bool
    @FocusState private var safeFocused: Bool

    // MARK: - Türetilmiş değerler

    private var enabledCategories: Int {
        categoryStates.values.filter { $0 }.count
    }

    private var activeRuleCount: Int {
        enabledCategories + keywords.count + (block0850 ? 1 : 0) + (blockAds ? 1 : 0)
    }

    private var trimmedKeyword: String {
        newKeyword.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedSafeWord: String {
        newSafeWord.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var testReason: String? {
        let trimmed = testText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return KeywordStore.blockReason(sender: nil, body: trimmed)
    }

    private var testSafeWord: String? {
        let trimmed = testText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return KeywordStore.safeMatch(in: trimmed)
    }

    // MARK: - Gövde

    var body: some View {
        ZStack {
            BackgroundGradient()

            ScrollView {
                VStack(spacing: 18) {
                    header
                    statusCard
                    categoriesCard
                    otherRulesCard
                    keywordsCard
                    safeWordsCard
                    testCard
                    footerNote
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 44)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    // MARK: - Başlık

    private var header: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(colors: [Color.accentBlue, Color.accentViolet],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .frame(width: 66, height: 66)
                    .shadow(color: Color.accentViolet.opacity(0.35), radius: 12, y: 5)

                Image(systemName: "bubble.left.slash.fill")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(.white)
            }

            Text("SC Message Blocker")
                .font(.title2.weight(.bold))

            Text("İstemediğin mesajlar sana hiç ulaşmadan İstenmeyen'e gider")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 10)
        .padding(.bottom, 2)
    }

    // MARK: - Durum

    private var statusCard: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.accentBlue.opacity(0.12))
                    .frame(width: 58, height: 58)
                Text("\(activeRuleCount)")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.accentBlue)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(activeRuleCount == 0 ? "Hiç kural yok" : "kural aktif")
                    .font(.headline)
                Text(activeRuleCount == 0
                     ? "Aşağıdan bir grup aç ya da kendi kelimeni ekle."
                     : "\(enabledCategories) hazır grup, \(keywords.count) kendi kelimen.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .cardStyle()
    }

    // MARK: - Hazır kural grupları

    private var categoriesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle("Hazır kural grupları", icon: "square.grid.2x2.fill")

            Text("Her grup, o türe ait onlarca kelimeyi birden kapsar. Tek tek kelime girmene gerek yok.")
                .font(.caption)
                .foregroundStyle(.secondary)

            ForEach(Array(KeywordStore.categories.enumerated()), id: \.element.id) { index, category in
                if index > 0 { Divider() }
                categoryRow(category)
            }
        }
        .padding(16)
        .cardStyle()
    }

    private func categoryRow(_ category: BlockCategory) -> some View {
        Toggle(isOn: categoryBinding(category.id)) {
            HStack(spacing: 12) {
                Image(systemName: category.systemImage)
                    .font(.system(size: 15))
                    .foregroundStyle(Color.accentBlue)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(Color.accentBlue.opacity(0.10)))

                VStack(alignment: .leading, spacing: 2) {
                    Text(category.title)
                        .font(.subheadline.weight(.medium))
                    Text(category.detail)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .tint(Color.accentBlue)
    }

    private func categoryBinding(_ id: String) -> Binding<Bool> {
        Binding(
            get: { categoryStates[id] ?? true },
            set: { newValue in
                categoryStates[id] = newValue
                KeywordStore.setCategory(id, enabled: newValue)
            }
        )
    }

    // MARK: - Diğer kurallar

    private var otherRulesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle("Diğer kurallar", icon: "slider.horizontal.3")

            Toggle(isOn: $blockAds) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Ticari reklam SMS'leri")
                        .font(.subheadline.weight(.medium))
                    Text("Reklam SMS'leri yasa gereği bir ret satırı taşır (“Red … yaz … gönder”, “İYS”). Bu satırı taşıyan mesaj, markası ne olursa olsun engellenir.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .tint(Color.accentBlue)
            .onChange(of: blockAds) { _, value in KeywordStore.setBlockingAds(value) }

            Divider()

            Toggle(isOn: $block0850) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("0850 ile başlayan numaralar")
                        .font(.subheadline.weight(.medium))
                    Text("Bu numaralardan gelen SMS'ler engellenir. Bazı kurumlar da 0850 kullandığı için varsayılan olarak kapalı.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .tint(Color.accentBlue)
            .onChange(of: block0850) { _, value in KeywordStore.setBlocking0850(value) }
        }
        .padding(16)
        .cardStyle()
    }

    // MARK: - Kendi kelimelerin

    private var keywordsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle("Kendi kelimelerin", icon: "textformat.abc")

            Text("Bu kelimelerden biri geçen mesaj engellenir. Büyük/küçük harf, Türkçe karakter ve m3t1n2 gibi bozuk yazımlar da yakalanır.")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                TextField("Örnek: metin2", text: $newKeyword)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($keywordFocused)
                    .submitLabel(.done)
                    .onSubmit(addKeyword)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.fieldBackground))

                Button(action: addKeyword) {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(canAddKeyword ? Color.accentBlue : Color.accentBlue.opacity(0.35))
                        )
                }
                .buttonStyle(.plain)
                .disabled(!canAddKeyword)
            }

            if keywords.isEmpty {
                emptyHint("Henüz kendi kelimen yok.")
            } else {
                FlowLayout(spacing: 8) {
                    ForEach(keywords, id: \.self) { word in
                        KeywordChip(text: word) { removeKeyword(word) }
                    }
                }
            }
        }
        .padding(16)
        .cardStyle()
    }

    // MARK: - Güvenli liste

    private var safeWordsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle("Bunlar hep gelsin", icon: "checkmark.shield.fill", tint: .green)

            Text("Bu kelimelerden biri geçen mesaj hiçbir kural tarafından engellenmez. Faturan ve kargon kaybolmasın diye tüm kuralların üstündedir.")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                TextField("Örnek: fatura", text: $newSafeWord)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($safeFocused)
                    .submitLabel(.done)
                    .onSubmit(addSafeWord)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.fieldBackground))

                Button(action: addSafeWord) {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(canAddSafeWord ? Color.green : Color.green.opacity(0.35))
                        )
                }
                .buttonStyle(.plain)
                .disabled(!canAddSafeWord)
            }

            if safeWords.isEmpty {
                emptyHint("Güvenli liste boş — her mesaj kurallara tabi.")
            } else {
                FlowLayout(spacing: 8) {
                    ForEach(safeWords, id: \.self) { word in
                        KeywordChip(text: word) { removeSafeWord(word) }
                    }
                }
            }
        }
        .padding(16)
        .cardStyle()
    }

    // MARK: - Deneme kutusu

    private var testCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Kuralını dene", icon: "checkmark.seal.fill")

            Text("Bir mesaj yaz ya da gelen bir reklamı yapıştır; engellenip engellenmeyeceğini burada görürsün.")
                .font(.caption)
                .foregroundStyle(.secondary)

            TextField("Mesaj metni", text: $testText, axis: .vertical)
                .lineLimit(2...6)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.fieldBackground))

            if !testText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                if let reason = testReason {
                    testResult(icon: "nosign", tint: .red,
                               title: "Bu mesaj engellenir",
                               detail: "\(reason). İstenmeyen klasörüne düşer, bildirim gelmez.")
                } else if let safe = testSafeWord {
                    testResult(icon: "checkmark.shield.fill", tint: .green,
                               title: "Bu mesaj sana ulaşır",
                               detail: "Güvenli listendeki “\(safe)” kelimesi geçiyor, hiçbir kural engelleyemez.")
                } else {
                    testResult(icon: "checkmark.circle.fill", tint: .green,
                               title: "Bu mesaj sana ulaşır",
                               detail: "Hiçbir kurala takılmıyor, normal akışında kalır.")
                }
            }
        }
        .padding(16)
        .cardStyle()
    }

    private func testResult(icon: String, tint: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(tint)
                .font(.title3)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(tint.opacity(0.12)))
    }

    // MARK: - Alt bilgi

    private var footerNote: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(Color.accentBlue)
            Text("Filtre yalnızca tanımadığın numaralardan gelen SMS'lere bakar. Rehberindeki kişilerden ve daha önce yazıştığın numaralardan gelen mesajlar filtreye hiç uğramaz, engellenemez.\n\nKurala takılan mesaj silinmez: Mesajlar → filtre simgesi → İstenmeyen klasöründe durur.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.accentBlue.opacity(0.08)))
    }

    // MARK: - Küçük parçalar

    private func sectionTitle(_ text: String, icon: String, tint: Color = Color.accentBlue) -> some View {
        Label {
            Text(text).font(.headline)
        } icon: {
            Image(systemName: icon).foregroundStyle(tint)
        }
    }

    private func emptyHint(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 6)
    }

    // MARK: - İşlemler

    private var canAddKeyword: Bool {
        !trimmedKeyword.isEmpty &&
        !keywords.contains { $0.caseInsensitiveCompare(trimmedKeyword) == .orderedSame }
    }

    private var canAddSafeWord: Bool {
        !trimmedSafeWord.isEmpty &&
        !safeWords.contains { $0.caseInsensitiveCompare(trimmedSafeWord) == .orderedSame }
    }

    private func addKeyword() {
        guard canAddKeyword else { return }
        keywords.append(trimmedKeyword)
        KeywordStore.save(keywords)
        newKeyword = ""
    }

    private func removeKeyword(_ word: String) {
        keywords.removeAll { $0 == word }
        KeywordStore.save(keywords)
    }

    private func addSafeWord() {
        guard canAddSafeWord else { return }
        safeWords.append(trimmedSafeWord)
        KeywordStore.saveSafeWords(safeWords)
        newSafeWord = ""
    }

    private func removeSafeWord(_ word: String) {
        safeWords.removeAll { $0 == word }
        KeywordStore.saveSafeWords(safeWords)
    }
}

// MARK: - Kelime etiketi

private struct KeywordChip: View {
    let text: String
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Text(text)
                .font(.subheadline.weight(.medium))
                .lineLimit(1)

            Button(action: onDelete) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 18, height: 18)
                    .background(Circle().fill(Color.chipClose))
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, 12)
        .padding(.trailing, 6)
        .padding(.vertical, 7)
        .background(
            Capsule().fill(Color.chipBackground)
        )
        .overlay(
            Capsule().stroke(Color.primary.opacity(0.06), lineWidth: 1)
        )
    }
}

// MARK: - Yardımcı görünümler

private struct BackgroundGradient: View {
    var body: some View {
        LinearGradient(
            colors: [Color.screenTop, Color.screenBottom],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

private struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.cardBackground)
                    .shadow(color: Color.black.opacity(0.06), radius: 12, y: 4)
            )
    }
}

private extension View {
    func cardStyle() -> some View { modifier(CardStyle()) }
}

private extension Color {
    static let accentBlue = Color(red: 0.25, green: 0.47, blue: 0.95)
    static let accentViolet = Color(red: 0.52, green: 0.33, blue: 0.93)

    static let screenTop = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.07, green: 0.07, blue: 0.10, alpha: 1)
            : UIColor(red: 0.96, green: 0.97, blue: 1.00, alpha: 1)
    })

    static let screenBottom = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.04, green: 0.04, blue: 0.06, alpha: 1)
            : UIColor(red: 0.93, green: 0.94, blue: 0.98, alpha: 1)
    })

    static let cardBackground = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.13, green: 0.13, blue: 0.16, alpha: 1)
            : .white
    })

    static let fieldBackground = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.18, green: 0.18, blue: 0.22, alpha: 1)
            : UIColor(red: 0.95, green: 0.95, blue: 0.97, alpha: 1)
    })

    static let chipBackground = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.20, green: 0.20, blue: 0.25, alpha: 1)
            : UIColor(red: 0.94, green: 0.95, blue: 0.98, alpha: 1)
    })

    static let chipClose = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.30, green: 0.30, blue: 0.36, alpha: 1)
            : UIColor(red: 0.86, green: 0.87, blue: 0.91, alpha: 1)
    })
}

// MARK: - Etiketleri satırlara saran yerleşim

private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var rowWidth: CGFloat = 0
        var rowHeight: CGFloat = 0
        var totalHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if rowWidth > 0, rowWidth + spacing + size.width > maxWidth {
                totalHeight += rowHeight + spacing
                rowWidth = size.width
                rowHeight = size.height
            } else {
                rowWidth += rowWidth > 0 ? spacing + size.width : size.width
                rowHeight = max(rowHeight, size.height)
            }
        }
        totalHeight += rowHeight

        return CGSize(width: maxWidth == .infinity ? rowWidth : maxWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

#Preview {
    ContentView()
}
