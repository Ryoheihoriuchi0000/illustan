#if CHECK || DEBUG
import CryptoKit
import StoreKit
import SwiftUI

/// Only in the builds for TestFlight: the owner goes through the drawings that are not approved yet. Right: approved. Left: no, later. A tap: no, with what to change.
/// The builds for the App Store are made without CHECK, and even a build with it shows nothing outside TestFlight.
struct Verdict: Codable, Equatable {
    enum Kind: String, Codable, CaseIterable, Identifiable {
        case ok, later, fix
        var id: String { rawValue }
        var name: String { switch self { case .ok: "承認"; case .later: "却下・後回し"; case .fix: "却下・指示" } }
    }
    var kind: Kind, text: String, date: Date
    var drawing: String  // a drawing that changes afterwards, or the words under it, comes back to be looked at again
}

/// A drawing to look at: of a word, or one of "コア" ("core:off", "core:off/get off").
@MainActor struct CheckItem: Identifiable {
    enum Art { case word(Word), core(String) }
    let id: String, w: String, pos: String, ja: String, en: String, tr: String, art: Art
    init(_ x: Word) { id = x.id; w = x.w; pos = x.pos; ja = x.ja; en = x.en; tr = x.tr; art = .word(x) }
    private init(id: String, w: String, pos: String, ja: String, en: String, tr: String, core: String) { self.id = id; self.w = w; self.pos = pos; self.ja = ja; self.en = en; self.tr = tr; art = .core(core) }
    static let core: [CheckItem] = CoreGroup.all.flatMap { g in
        g.cores.flatMap { c in
            [CheckItem(id: "core:" + c.w, w: c.w, pos: g.name, ja: c.ja, en: c.ask[0][0].replacingOccurrences(of: "＿", with: "*" + c.w.replacingOccurrences(of: "-", with: "") + "*"), tr: c.ask[0][1], core: c.p)]
                + c.items.compactMap { i in i.p.map { CheckItem(id: "core:\(c.w)/\(i.w ?? "")", w: i.w ?? "", pos: i.rest.map { "\(c.w) ＋ \($0)" } ?? c.w, ja: i.ja ?? "", en: i.en ?? "", tr: i.tr ?? "", core: $0) } }
        }
    }
    var isCore: Bool { if case .core = art { true } else { false } }
    var note: String? { if case .word(let x) = art { Pictures.shared.note(x) } else { nil } }
    var approved: Bool { if case .word(let x) = art { Pictures.shared.approved(x) } else { false } }
    var hash: String {
        let d = switch art { case .word(let x): Pictures.shared.text(x) + Data((note ?? "").utf8); case .core(let p): Data(p.utf8) }
        return SHA256.hash(data: d).prefix(4).map { String(format: "%02x", $0) }.joined()
    }
}
private struct CheckPicture: View {
    let item: CheckItem, side: CGFloat
    var color = false
    var body: some View {
        switch item.art {
        case .word(let x): PictureView(word: x, side: side, color: color)
        case .core(let p): CoreArt(p: p, side: side * 0.86).padding(side * 0.07)
        }
    }
}

@MainActor @Observable
final class Checks {
    static let shared = Checks()
    private(set) var all: [String: Verdict] = [:]
    private(set) var words: [CheckItem] = []  // not looked at yet
    private(set) var cores: [CheckItem] = []
    private(set) var before: [CheckItem] = []  // approved before this screen: they stand in the folder too, and are not part of the report
    @ObservationIgnored private let core = Dictionary(uniqueKeysWithValues: CheckItem.core.map { ($0.id, $0) })
    @ObservationIgnored private let file = URL.applicationSupportDirectory.appending(path: "check.json")

    private init() {
        if let d = try? Data(contentsOf: file), let a = try? JSONDecoder().decode([String: Verdict].self, from: d) { all = a }
        refresh()
    }
    static func allowed() async -> Bool {
        #if DEBUG
        return true
        #else
        guard case .verified(let t) = try? await AppTransaction.shared else { return false }
        return t.environment != .production
        #endif
    }
    private func item(_ id: String) -> CheckItem? { core[id] ?? Library.shared.word(id).map { CheckItem($0) } }
    func refresh() {
        all = all.filter { id, v in item(id).map { $0.hash == v.drawing } ?? false }
        let open = Library.shared.words.filter { all[$0.id] == nil }
        words = open.filter { !Pictures.shared.approved($0) }.map { CheckItem($0) }; before = open.filter { Pictures.shared.approved($0) }.map { CheckItem($0) }
        cores = CheckItem.core.filter { all[$0.id] == nil }
    }
    func set(_ w: CheckItem, _ k: Verdict.Kind?, _ text: String = "") {
        all[w.id] = k.map { Verdict(kind: $0, text: text, date: .now, drawing: w.hash) }
        if k == nil { refresh() } else { words.removeAll { $0.id == w.id }; cores.removeAll { $0.id == w.id }; before.removeAll { $0.id == w.id } }
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let d = try? JSONEncoder().encode(all) { try? d.write(to: file, options: .atomic) }
    }
    func list(_ k: Verdict.Kind) -> [(word: CheckItem, verdict: Verdict)] {
        all.filter { $0.value.kind == k }.sorted { $0.value.date > $1.value.date }.compactMap { id, v in item(id).map { (word: $0, verdict: v) } }
    }
    var report: String {
        Verdict.Kind.allCases.map { k in
            let l = list(k)
            return "【\(k.name)】\(l.count)\n" + (k == .fix ? l.map { "\($0.word.id)：\($0.verdict.text)" }.joined(separator: "\n") : l.map(\.word.id).joined(separator: ","))
        }.joined(separator: "\n\n")
    }
}

struct CheckView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var move = CGSize.zero
    @State private var leaving = false
    @State private var writing: CheckItem?
    @State private var draft = ""
    @State private var list = false
    @State private var color = false  // a tap on the picture shows it in color; the next card starts in black and white
    @AppStorage("check.core") private var core = false  // which of the two piles
    private let checks = Checks.shared
    private var rest: [CheckItem] { core ? checks.cores : checks.words }

    var body: some View {
        VStack(spacing: 0) {
            PageHead(title: "絵の確認") {
                IconButton(name: "xmark", label: "閉じる") { dismiss() }.padding(.leading, -10).accessibilityIdentifier("check-close")
            } right: { Button("一覧") { list = true }.buttonStyle(Pill()).accessibilityIdentifier("check-list") }
            HStack(spacing: 0) {
                ForEach([false, true], id: \.self) { k in
                    Button { core = k; draft = ""; color = false } label: {
                        Text(k ? "コア" : "単語・熟語").font(.system(size: 14, weight: .bold)).frame(maxWidth: .infinity).frame(height: 36)
                            .foregroundStyle(core == k ? Color.paper : .ink).background(core == k ? Color.ink : .paper).contentShape(Rectangle())
                    }
                    .accessibilityIdentifier(k ? "check-core" : "check-words").accessibilityAddTraits(core == k ? .isSelected : [])
                }
            }
            .buttonStyle(Touch(feel: .pick)).clipShape(RoundedRectangle(cornerRadius: 12)).overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color.ink, lineWidth: 2) }
            .disabled(leaving).padding(.horizontal, 20).padding(.top, 2).padding(.bottom, 8)
            Text("残り \(rest.count)").font(.system(size: 14, weight: .bold)).foregroundStyle(Color.sub).accessibilityIdentifier("check-rest")
            if let w = rest.first {
                ZStack {
                    if rest.count > 1 { card(rest[1], color: false) }
                    card(w, color: color) { if !leaving, !w.isCore { color.toggle(); Haptic.pick.play() } }
                        .overlay(alignment: .top) { stamp }
                        .rotationEffect(.degrees(move.width / 25)).offset(move)
                        .onTapGesture { if !leaving { writing = w; Haptic.tap.play() } }
                        .gesture(DragGesture(minimumDistance: 12).onChanged { if !leaving { move = $0.translation } }.onEnded { end($0, w) })
                        .accessibilityElement(children: .combine).accessibilityIdentifier("check-card")
                        .accessibilityValue(color ? "カラー" : "白黒").accessibilityAction(named: "白黒とカラーの切り替え") { color.toggle() }
                        .accessibilityAction(named: "承認") { checks.set(w, .ok) }.accessibilityAction(named: "却下・後回し") { checks.set(w, .later) }
                }
                .id(w.id).padding(.horizontal, 20).padding(.vertical, 12)
            } else {
                Text("未確認の絵はありません").font(.system(size: 16, weight: .bold)).foregroundStyle(Color.sub).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            HStack {
                Text("← 却下・後回し"); Spacer(); Text("文字をタップ 却下・指示"); Spacer(); Text("承認 →")
            }
            .font(.system(size: 13, weight: .bold)).foregroundStyle(Color.sub).padding(.horizontal, 20).padding(.bottom, 14)
        }
        .frame(maxWidth: 560).frame(maxWidth: .infinity)
        .background(Color.paper).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .onAppear { checks.refresh() }.onChange(of: Pictures.shared.version) { checks.refresh() }
        .sheet(item: $writing) { w in
            CheckNote(word: w, text: $draft) { checks.set(w, .fix, draft); draft = "" }
        }
        .onChange(of: side) { _, n in if !leaving { (n == 0 ? Haptic.back : .edge).play() } }
        .onChange(of: rest.first?.id) { draft = ""; color = false }
        .fullScreenCover(isPresented: $list) { CheckList() }
    }

    private var side: Int { move.width > 30 ? 1 : move.width < -30 ? -1 : 0 }  // which stamp shows
    @ViewBuilder private var stamp: some View {
        if abs(move.width) > 30 {
            Text(move.width > 0 ? "承認" : "却下・後回し").font(.system(size: 24, weight: .heavy)).foregroundStyle(move.width > 0 ? Color.onSun : .paper)
                .padding(.horizontal, 18).padding(.vertical, 8).background(move.width > 0 ? Color.sun : Color.ink, in: Capsule()).padding(.top, 16)
        }
    }
    private func end(_ g: DragGesture.Value, _ w: CheckItem) {
        guard !leaving else { return }
        let x = abs(g.predictedEndTranslation.width) > abs(g.translation.width) ? g.predictedEndTranslation.width : g.translation.width
        guard abs(x) > 130, abs(x) > abs(g.translation.height) else { withAnimation(.snappy) { move = .zero }; return }
        leaving = true; (x > 0 ? Haptic.learned : .throwCard).play()
        withAnimation(.easeOut(duration: 0.18)) { move = CGSize(width: x > 0 ? 700 : -700, height: g.translation.height) } completion: {
            checks.set(w, x > 0 ? .ok : .later); move = .zero; leaving = false
        }
    }
    private func card(_ w: CheckItem, color: Bool, tap: @escaping () -> Void = {}) -> some View {
        VStack(spacing: 6) {
            GeometryReader { g in
                let z = min(g.size.width, g.size.height)
                CheckPicture(item: w, side: z - 6, color: color).padding(3).clipShape(RoundedRectangle(cornerRadius: 14)).card(14, width: 2, on: .art)
                    .contentShape(Rectangle()).onTapGesture(perform: tap).frame(width: g.size.width, height: g.size.height)
            }
            if let n = w.note { Text(n.replacingOccurrences(of: "|", with: "　")).font(.system(size: 15, weight: .bold)).foregroundStyle(Color.sub) }
            Text(verbatim: w.w).font(.system(size: w.w.count > 22 ? 27 : 34, weight: .heavy)).lineLimit(w.w.count > 22 ? 2 : 1).minimumScaleFactor(0.45)
            Text("\(w.pos)　\(w.ja)").font(.system(size: 19, weight: .bold))
            marked(w.en, underline: true).font(.system(size: 15))
            Text(w.tr).font(.system(size: 13)).foregroundStyle(Color.sub)
        }
        .multilineTextAlignment(.center).minimumScaleFactor(0.7).padding(16).frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle()).card(20)
    }
}

/// What to change. Closing it without saving leaves the drawing where it was.
struct CheckNote: View {
    let word: CheckItem
    @Binding var text: String
    let save: () -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var typing: Bool
    private var empty: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    var body: some View {
        VStack(spacing: 14) {
            PageHead(title: "変更の指示") { EmptyView() } right: { IconButton(name: "xmark", label: "閉じる") { dismiss() }.padding(.trailing, -10).accessibilityIdentifier("note-close") }.padding(.horizontal, -20)
            HStack(alignment: .top, spacing: 12) {
                CheckPicture(item: word, side: 96).padding(3).card(12, width: 2, on: .art)
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: word.w).font(.system(size: 21, weight: .heavy))
                    Text(word.ja).font(.system(size: 15, weight: .bold))
                    if let n = word.note { Text(n.replacingOccurrences(of: "|", with: "　")).font(.system(size: 13)).foregroundStyle(Color.sub) }
                }
                Spacer(minLength: 0)
            }
            TextField("変更する所", text: $text, axis: .vertical).lineLimit(3...8).font(.system(size: 17)).focused($typing)
                .padding(12).card(12, width: 2).accessibilityIdentifier("note-text")
            Button("保存") { save(); dismiss() }.buttonStyle(BigButton()).disabled(empty).accessibilityIdentifier("note-save")
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20).frame(maxWidth: 560).frame(maxWidth: .infinity)
        .background(Color.paper).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .presentationDetents([.medium, .large]).task { typing = true }
    }
}

/// The three folders, with everything known about each drawing. The approved ones include those from before this screen. A tap on a row changes its folder or the text.
struct CheckList: View {
    @Environment(\.dismiss) private var dismiss
    @State private var kind = Verdict.Kind.fix
    @State private var change: CheckItem?
    @State private var writing: CheckItem?
    @State private var draft = ""
    private let checks = Checks.shared

    var body: some View {
        let l: [CheckItem] = checks.list(kind).map(\.word) + (kind == .ok ? checks.before : [])
        VStack(spacing: 0) {
            PageHead(title: "一覧") {
                IconButton(name: "chevron.left", label: "戻る") { dismiss() }.padding(.leading, -14).accessibilityIdentifier("list-back")
            } right: { ShareLink(item: checks.report) { Text("共有") }.buttonStyle(Pill()).disabled(checks.all.isEmpty) }
            HStack(spacing: 0) {
                ForEach(Verdict.Kind.allCases) { k in
                    Button { kind = k } label: {
                        VStack(spacing: 1) { Text(k.name).font(.system(size: 13, weight: .bold)); Text("\(checks.all.values.filter { $0.kind == k }.count + (k == .ok ? checks.before.count : 0))").font(.system(size: 16, weight: .heavy)) }
                            .frame(maxWidth: .infinity).frame(height: 48).foregroundStyle(kind == k ? Color.paper : .ink).background(kind == k ? Color.ink : .paper).contentShape(Rectangle())
                    }
                    .accessibilityIdentifier("folder-\(k.rawValue)").accessibilityAddTraits(kind == k ? .isSelected : [])
                }
            }
            .buttonStyle(Touch(feel: .pick)).clipShape(RoundedRectangle(cornerRadius: 12)).overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color.ink, lineWidth: 2) }
            .padding(.horizontal, 20).padding(.vertical, 10)
            if l.isEmpty {
                Text("絵がありません").font(.system(size: 16, weight: .bold)).foregroundStyle(Color.sub).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView { LazyVStack(spacing: 0) { ForEach(l) { w in row(w, checks.all[w.id]) } }.padding(.horizontal, 20) }
            }
        }
        .frame(maxWidth: 700).frame(maxWidth: .infinity)
        .background(Color.paper).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .confirmationDialog(change?.w ?? "", isPresented: Binding(get: { change != nil }, set: { if !$0 { change = nil } }), titleVisibility: .visible, presenting: change) { w in
            Button("指示を書く") { draft = checks.all[w.id]?.text ?? ""; writing = w; Haptic.tap.play() }
            if kind != .ok { Button("承認") { checks.set(w, .ok); Haptic.learned.play() } }
            if kind != .later { Button("却下・後回し") { checks.set(w, .later); Haptic.throwCard.play() } }
            if !w.approved { Button("未確認に戻す") { checks.set(w, nil); Haptic.back.play() } }
            Button("キャンセル", role: .cancel) { Haptic.back.play() }
        }
        .sheet(item: $writing) { w in CheckNote(word: w, text: $draft) { checks.set(w, .fix, draft) } }
    }
    private func row(_ w: CheckItem, _ v: Verdict?) -> some View {
        Button { change = w } label: {
            HStack(alignment: .top, spacing: 12) {
                CheckPicture(item: w, side: 110).padding(3).card(12, width: 2, on: .art)
                VStack(alignment: .leading, spacing: 3) {
                    if let v, !v.text.isEmpty { Text(v.text).font(.system(size: 16, weight: .heavy)).foregroundStyle(Color.onSun).padding(.horizontal, 6).padding(.vertical, 3).background(Color.sun, in: RoundedRectangle(cornerRadius: 6)) }
                    Text(verbatim: w.w).font(.system(size: 19, weight: .heavy))
                    Text("\(w.pos)　\(w.ja)").font(.system(size: 14, weight: .bold))
                    if let n = w.note { Text(n.replacingOccurrences(of: "|", with: "　")).font(.system(size: 13)) }
                    marked(w.en, underline: true).font(.system(size: 13))
                    Text(w.tr).font(.system(size: 12)).foregroundStyle(Color.sub)
                    if let v { Text(v.date, format: .dateTime.year().month().day().hour().minute()).font(.system(size: 12)).foregroundStyle(Color.sub) }
                }
                Spacer(minLength: 0)
            }
            .multilineTextAlignment(.leading).padding(.vertical, 12).contentShape(Rectangle())
            .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 2) }
        }
        .buttonStyle(Touch()).accessibilityElement(children: .combine).accessibilityIdentifier("check-\(w.id)")
    }
}
#endif
