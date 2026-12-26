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

@MainActor @Observable
final class Checks {
    static let shared = Checks()
    private(set) var all: [String: Verdict] = [:]
    private(set) var rest: [Word] = []
    private(set) var before: [Word] = []  // approved before this screen: they stand in the folder too, and are not part of the report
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
    func refresh() {
        all = all.filter { id, v in Library.shared.word(id).map { hash($0) == v.drawing } ?? false }
        let open = Library.shared.words.filter { all[$0.id] == nil }
        rest = open.filter { !Pictures.shared.approved($0) }; before = open.filter { Pictures.shared.approved($0) }
    }
    func set(_ w: Word, _ k: Verdict.Kind?, _ text: String = "") {
        all[w.id] = k.map { Verdict(kind: $0, text: text, date: .now, drawing: hash(w)) }
        if k == nil { refresh() } else { rest.removeAll { $0.id == w.id }; before.removeAll { $0.id == w.id } }
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let d = try? JSONEncoder().encode(all) { try? d.write(to: file, options: .atomic) }
    }
    func list(_ k: Verdict.Kind) -> [(word: Word, verdict: Verdict)] {
        all.filter { $0.value.kind == k }.sorted { $0.value.date > $1.value.date }.compactMap { id, v in Library.shared.word(id).map { (word: $0, verdict: v) } }
    }
    var report: String {
        Verdict.Kind.allCases.map { k in
            let l = list(k)
            return "【\(k.name)】\(l.count)\n" + (k == .fix ? l.map { "\($0.word.id)：\($0.verdict.text)" }.joined(separator: "\n") : l.map(\.word.id).joined(separator: ","))
        }.joined(separator: "\n\n")
    }
    private func hash(_ w: Word) -> String { SHA256.hash(data: Pictures.shared.text(w) + Data((Pictures.shared.note(w) ?? "").utf8)).prefix(4).map { String(format: "%02x", $0) }.joined() }
}

struct CheckView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var move = CGSize.zero
    @State private var leaving = false
    @State private var writing: Word?
    @State private var draft = ""
    @State private var list = false
    @State private var color = false  // a tap on the picture shows it in color; the next card starts in black and white
    private let checks = Checks.shared

    var body: some View {
        VStack(spacing: 0) {
            PageHead(title: "絵の確認") {
                IconButton(name: "xmark", label: "閉じる") { dismiss() }.padding(.leading, -10).accessibilityIdentifier("check-close")
            } right: { Button("一覧") { list = true }.buttonStyle(Pill()).accessibilityIdentifier("check-list") }
            Text("残り \(checks.rest.count)").font(.system(size: 14, weight: .bold)).foregroundStyle(Color.sub).accessibilityIdentifier("check-rest")
            if let w = checks.rest.first {
                ZStack {
                    if checks.rest.count > 1 { card(checks.rest[1], color: false) }
                    card(w, color: color) { if !leaving { color.toggle(); Haptic.pick.play() } }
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
        .background(Color.white).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .onAppear { checks.refresh() }.onChange(of: Pictures.shared.version) { checks.refresh() }
        .sheet(item: $writing) { w in
            CheckNote(word: w, text: $draft) { checks.set(w, .fix, draft); draft = "" }
        }
        .onChange(of: side) { _, n in if !leaving { (n == 0 ? Haptic.back : .edge).play() } }
        .onChange(of: checks.rest.first?.id) { draft = ""; color = false }
        .fullScreenCover(isPresented: $list) { CheckList() }
    }

    private var side: Int { move.width > 30 ? 1 : move.width < -30 ? -1 : 0 }  // which stamp shows
    @ViewBuilder private var stamp: some View {
        if abs(move.width) > 30 {
            Text(move.width > 0 ? "承認" : "却下・後回し").font(.system(size: 24, weight: .heavy)).foregroundStyle(move.width > 0 ? Color.onSun : .white)
                .padding(.horizontal, 18).padding(.vertical, 8).background(move.width > 0 ? Color.sun : Color.ink, in: Capsule()).padding(.top, 16)
        }
    }
    private func end(_ g: DragGesture.Value, _ w: Word) {
        guard !leaving else { return }
        let x = abs(g.predictedEndTranslation.width) > abs(g.translation.width) ? g.predictedEndTranslation.width : g.translation.width
        guard abs(x) > 130, abs(x) > abs(g.translation.height) else { withAnimation(.snappy) { move = .zero }; return }
        leaving = true; (x > 0 ? Haptic.learned : .throwCard).play()
        withAnimation(.easeOut(duration: 0.18)) { move = CGSize(width: x > 0 ? 700 : -700, height: g.translation.height) } completion: {
            checks.set(w, x > 0 ? .ok : .later); move = .zero; leaving = false
        }
    }
    private func card(_ w: Word, color: Bool, tap: @escaping () -> Void = {}) -> some View {
        VStack(spacing: 6) {
            GeometryReader { g in
                let z = min(g.size.width, g.size.height)
                PictureView(word: w, side: z - 6, color: color).padding(3).clipShape(RoundedRectangle(cornerRadius: 14)).card(14, width: 2)
                    .contentShape(Rectangle()).onTapGesture(perform: tap).frame(width: g.size.width, height: g.size.height)
            }
            if let n = Pictures.shared.note(w) { Text(n.replacingOccurrences(of: "|", with: "　")).font(.system(size: 15, weight: .bold)).foregroundStyle(Color.sub) }
            WordTitle(word: w, size: 34)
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
    let word: Word
    @Binding var text: String
    let save: () -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var typing: Bool
    private var empty: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    var body: some View {
        VStack(spacing: 14) {
            PageHead(title: "変更の指示") { EmptyView() } right: { IconButton(name: "xmark", label: "閉じる") { dismiss() }.padding(.trailing, -10).accessibilityIdentifier("note-close") }.padding(.horizontal, -20)
            HStack(alignment: .top, spacing: 12) {
                PictureView(word: word, side: 96, color: false).padding(3).card(12, width: 2)
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: word.w).font(.system(size: 21, weight: .heavy))
                    Text(word.ja).font(.system(size: 15, weight: .bold))
                    if let n = Pictures.shared.note(word) { Text(n.replacingOccurrences(of: "|", with: "　")).font(.system(size: 13)).foregroundStyle(Color.sub) }
                }
                Spacer(minLength: 0)
            }
            TextField("変更する所", text: $text, axis: .vertical).lineLimit(3...8).font(.system(size: 17)).focused($typing)
                .padding(12).card(12, width: 2).accessibilityIdentifier("note-text")
            Button("保存") { save(); dismiss() }.buttonStyle(BigButton()).disabled(empty).accessibilityIdentifier("note-save")
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20).frame(maxWidth: 560).frame(maxWidth: .infinity)
        .background(Color.white).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .presentationDetents([.medium, .large]).task { typing = true }
    }
}

/// The three folders, with everything known about each drawing. The approved ones include those from before this screen. A tap on a row changes its folder or the text.
struct CheckList: View {
    @Environment(\.dismiss) private var dismiss
    @State private var kind = Verdict.Kind.fix
    @State private var change: Word?
    @State private var writing: Word?
    @State private var draft = ""
    private let checks = Checks.shared

    var body: some View {
        let l: [Word] = checks.list(kind).map(\.word) + (kind == .ok ? checks.before : [])
        VStack(spacing: 0) {
            PageHead(title: "一覧") {
                IconButton(name: "chevron.left", label: "戻る") { dismiss() }.padding(.leading, -14).accessibilityIdentifier("list-back")
            } right: { ShareLink(item: checks.report) { Text("共有") }.buttonStyle(Pill()).disabled(checks.all.isEmpty) }
            HStack(spacing: 0) {
                ForEach(Verdict.Kind.allCases) { k in
                    Button { kind = k } label: {
                        VStack(spacing: 1) { Text(k.name).font(.system(size: 13, weight: .bold)); Text("\(checks.all.values.filter { $0.kind == k }.count + (k == .ok ? checks.before.count : 0))").font(.system(size: 16, weight: .heavy)) }
                            .frame(maxWidth: .infinity).frame(height: 48).foregroundStyle(kind == k ? .white : Color.ink).background(kind == k ? Color.ink : .white).contentShape(Rectangle())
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
        .background(Color.white).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .confirmationDialog(change?.w ?? "", isPresented: Binding(get: { change != nil }, set: { if !$0 { change = nil } }), titleVisibility: .visible, presenting: change) { w in
            Button("指示を書く") { draft = checks.all[w.id]?.text ?? ""; writing = w; Haptic.tap.play() }
            if kind != .ok { Button("承認") { checks.set(w, .ok); Haptic.learned.play() } }
            if kind != .later { Button("却下・後回し") { checks.set(w, .later); Haptic.throwCard.play() } }
            if !Pictures.shared.approved(w) { Button("未確認に戻す") { checks.set(w, nil); Haptic.back.play() } }
            Button("キャンセル", role: .cancel) { Haptic.back.play() }
        }
        .sheet(item: $writing) { w in CheckNote(word: w, text: $draft) { checks.set(w, .fix, draft) } }
    }
    private func row(_ w: Word, _ v: Verdict?) -> some View {
        Button { change = w } label: {
            HStack(alignment: .top, spacing: 12) {
                PictureView(word: w, side: 110, color: false).padding(3).card(12, width: 2)
                VStack(alignment: .leading, spacing: 3) {
                    if let v, !v.text.isEmpty { Text(v.text).font(.system(size: 16, weight: .heavy)).foregroundStyle(Color.onSun).padding(.horizontal, 6).padding(.vertical, 3).background(Color.sun, in: RoundedRectangle(cornerRadius: 6)) }
                    Text(verbatim: w.w).font(.system(size: 19, weight: .heavy))
                    Text("\(w.pos)　\(w.ja)").font(.system(size: 14, weight: .bold))
                    if let n = Pictures.shared.note(w) { Text(n.replacingOccurrences(of: "|", with: "　")).font(.system(size: 13)) }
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
