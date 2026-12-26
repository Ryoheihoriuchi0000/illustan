import SwiftUI

struct WordListView: View {
    @Environment(Study.self) private var study
    @State private var find = ""
    @State private var kind = 0
    @State private var hide = false  // the meanings
    @State private var hidePic = false
    @State private var shown: Set<String> = []
    @State private var open: Word?
    @FocusState private var typing: Bool
    private let kinds = ["全部", "学習中", "覚えた", "☆"]

    private var words: [Word] {
        let q = find.trimmingCharacters(in: .whitespaces).lowercased()
        return Library.shared.words(of: study.book).filter { w in
            let m = study.mark(w.id)
            switch kind {
            case 1: if !m.seen || m.ok { return false }
            case 2: if !m.ok { return false }
            case 3: if !m.star { return false }
            default: break
            }
            return q.isEmpty || w.w.lowercased().contains(q) || w.ja.contains(q)
        }
    }

    var body: some View {
        let list = words
        VStack(spacing: 0) {
            HStack {
                Text("単語一覧").font(.system(size: 24, weight: .bold)).accessibilityAddTraits(.isHeader)
                Spacer()
                eye("絵", $hidePic).accessibilityIdentifier("hide-pic")
                eye("意味", $hide).accessibilityIdentifier("hide")
            }
            .frame(height: 52)
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").font(.system(size: 16, weight: .bold)).foregroundStyle(Color.sub)
                TextField("単語を検索", text: $find).font(.system(size: 16)).focused($typing)
                    .textInputAutocapitalization(.never).autocorrectionDisabled().submitLabel(.done).accessibilityIdentifier("find")
                if !find.isEmpty { Button { find = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Color.sub) }.buttonStyle(Touch(feel: .back)).accessibilityLabel("入力を削除") }
            }
            .padding(.horizontal, 12).frame(height: 42).overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color.ink, lineWidth: 2) }
            HStack(spacing: 0) {
                ForEach(kinds.indices, id: \.self) { i in
                    Button { kind = i } label: {
                        Text(kinds[i]).font(.system(size: 14, weight: .bold)).frame(maxWidth: .infinity).frame(height: 36)
                            .foregroundStyle(kind == i ? Color.paper : .ink).background(kind == i ? Color.ink : .paper)
                    }
                    .accessibilityAddTraits(kind == i ? .isSelected : []).accessibilityIdentifier("kind-\(i)")
                    if i < kinds.count - 1 { Rectangle().fill(Color.ink).frame(width: 2, height: 36) }
                }
            }
            .buttonStyle(Touch(feel: .pick)).clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color.ink, lineWidth: 2) }.padding(.vertical, 12)
            if list.isEmpty {
                Text("単語がありません").font(.system(size: 16, weight: .bold)).foregroundStyle(Color.sub).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) { ForEach(list) { row($0) } }
                }
                .scrollDismissesKeyboard(.immediately).scrollIndicators(.visible)
            }
        }
        .padding(.horizontal, 20)
        .sheet(item: $open) { WordSheet(word: $0) }
    }

    /// Hides one part of every row or shows it again. A tap on a row shows what is hidden there.
    private func eye(_ t: String, _ off: Binding<Bool>) -> some View {
        Button { off.wrappedValue.toggle(); shown = [] } label: {
            HStack(spacing: 5) { Image(systemName: off.wrappedValue ? "eye.slash" : "eye").font(.system(size: 13, weight: .bold)).frame(width: 20); Text(t) }
        }
        .buttonStyle(Pill(filled: off.wrappedValue)).accessibilityLabel(t + (off.wrappedValue ? "を表示" : "を非表示"))
    }
    private func row(_ w: Word) -> some View {
        let shut = !shown.contains(w.id), covered = hide && shut, noPic = hidePic && shut, ok = study.isOK(w.id)
        return HStack(spacing: 0) {
            Button { if covered || noPic { shown.insert(w.id) } else { typing = false; open = w } } label: {
                HStack(spacing: 12) {
                    PictureView(word: w, side: 52, learned: ok).padding(3).background(ok ? Color.sunPaper : .art).clipShape(RoundedRectangle(cornerRadius: 11))
                        .overlay { if ok { RoundedRectangle(cornerRadius: 11).strokeBorder(Color.ink, lineWidth: 2) } }.opacity(noPic ? 0 : 1)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: w.w).font(.system(size: 19, weight: .bold))
                        Text(w.ja).font(.system(size: 13)).foregroundStyle(Color.sub)
                            .overlay { if covered { RoundedRectangle(cornerRadius: 4).fill(Color.ink) } }
                            .accessibilityLabel(covered ? "意味は非表示" : w.ja)
                    }
                    .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .accessibilityIdentifier("row-\(w.id)")
            MarkButtons(word: w).padding(.trailing, -8)
        }
        .buttonStyle(Touch()).frame(height: 66)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 2) }
    }
}

struct WordSheet: View {
    let word: Word
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 0) {
            PageHead(title: "") { EmptyView() } right: { IconButton(name: "xmark", label: "閉じる") { dismiss() }.padding(.trailing, -10).accessibilityIdentifier("close") }
            WordCard(word: word).padding(.horizontal, 20)
        }
        .background(Color.paper).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .onDisappear { Speech.shared.stop() }
    }
}

/// The star and "覚えた" at the end of a row.
struct MarkButtons: View {
    let word: Word
    @Environment(Study.self) private var study
    var body: some View {
        let m = study.mark(word.id)
        HStack(spacing: 0) {
            IconButton(name: m.star ? "star.fill" : "star", label: m.star ? "星を外す" : "星を付ける", size: 19, feel: m.star ? .back : .star) { study.toggleStar(word.id) }
                .opacity(m.star ? 1 : 0.3).frame(width: 40)
            IconButton(name: "checkmark", label: m.ok ? "覚えたを外す" : "覚えたにする", size: 18, feel: m.ok ? .back : .learned) { study.toggleOK(word.id) }
                .opacity(m.ok ? 1 : 0.15).frame(width: 36)
        }
    }
}
