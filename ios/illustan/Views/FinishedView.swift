import StoreKit
import SwiftUI

/// After the last question: today's words, then the days in a row.
struct FinishedView: View {
    let session: Session
    @State private var streak = false
    @State private var open: Word?
    @Environment(Study.self) private var study
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if streak { StreakView(ids: ids) } else { list }
    }
    /// Today's words, then the ones that were reviewed.
    private var ids: [String] { let t = study.today.ids, d = Set(t); return t + session.reviewed.filter { !d.contains($0) } }

    private var list: some View {
        VStack(spacing: 0) {
            Text("今日の学習完了").font(.system(size: 26, weight: .heavy)).padding(.top, 26)
            Text("今日覚えた単語 \(study.today.done.count)").font(.system(size: 16, weight: .bold)).padding(.top, 4).padding(.bottom, 14)
            Rectangle().fill(Color.line).frame(height: 2)
            ScrollView {
                LazyVStack(spacing: 0) { ForEach(ids.compactMap { Library.shared.word($0) }) { row($0) } }
            }
            // Days in a row begin with the second day; a broken row is not mentioned.
            Button(study.streak > 1 ? "次へ" : "ホームに戻る") { if study.streak > 1 { streak = true } else { dismiss() } }
                .buttonStyle(BigButton()).padding(.vertical, 12).accessibilityIdentifier(study.streak > 1 ? "to-streak" : "finish")
        }
        .padding(.horizontal, 20)
        .sheet(item: $open) { WordSheet(word: $0) }
        .task { try? await Task.sleep(for: .seconds(0.25)); if !Task.isCancelled { Haptic.done.play() } }  // after the button that led here
    }
    private func row(_ w: Word) -> some View {
        let step = min(study.mark(w.id).step, Study.gaps.count)
        return HStack(spacing: 0) {
            Button { open = w } label: {
                HStack(spacing: 12) {
                    PictureView(word: w, side: 56, learned: true).padding(3).background(Color.sunPaper, in: RoundedRectangle(cornerRadius: 12))
                        .clipShape(RoundedRectangle(cornerRadius: 12)).overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color.ink, lineWidth: 2.5) }
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(alignment: .firstTextBaseline, spacing: 9) {
                            Text(verbatim: w.w).font(.system(size: 19, weight: .heavy)).minimumScaleFactor(0.6).layoutPriority(1)
                            Text(w.ja).font(.system(size: 14))
                        }
                        .lineLimit(1)
                        HStack(spacing: 4) {
                            ForEach(0..<Study.gaps.count, id: \.self) { Capsule().fill($0 < step ? Color.ink : Color.track).frame(maxWidth: 26).frame(height: 8) }
                        }
                        .accessibilityElement(children: .ignore).accessibilityLabel("復習 \(step) / \(Study.gaps.count)")
                    }
                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(Touch()).accessibilityIdentifier("done-\(w.id)")
            MarkButtons(word: w).padding(.trailing, -8)
        }
        .frame(height: 86).overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 2) }
    }
}

struct StreakView: View {
    let ids: [String]
    @State private var picture: Image?
    @Environment(Study.self) private var study
    @Environment(\.dismiss) private var dismiss
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        VStack(spacing: 0) {
            StreakHead().padding(.top, 60)
            GeometryReader { g in TodayPictures(ids: ids, size: g.size) }.padding(.top, 26).padding(.bottom, 16)
            VStack(spacing: 14) {
                if let picture {
                    ShareLink(item: picture, preview: SharePreview("\(study.streak)日連続", image: picture)) { Label("シェアする", systemImage: "square.and.arrow.up") }
                        .buttonStyle(BigButton(fill: .paper)).accessibilityIdentifier("share")
                }
                Button("ホームに戻る") { dismiss() }.buttonStyle(BigButton()).accessibilityIdentifier("finish")
            }
            .padding(.bottom, 12)
        }
        .padding(.horizontal, 20)
        .onAppear {
            Haptic.learned.play()
            let r = ImageRenderer(content: ShareCard(ids: ids).environment(study))
            r.scale = 3
            picture = r.uiImage.map { Image(uiImage: $0) }
        }
        .task {  // Apple shows the question at most three times a year
            guard RatingAsk.due(study) else { return }
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { RatingAsk.asked(study); requestReview() }
        }
    }
}

/// The question for a rating: from three days in a row, and then not again for 120 days.
@MainActor enum RatingAsk {
    private static let key = "review.day"
    static func due(_ s: Study) -> Bool { s.streak >= 3 && (UserDefaults.standard.object(forKey: key) as? Int).map { s.day - $0 >= 120 } ?? true }
    static func asked(_ s: Study) { UserDefaults.standard.set(s.day, forKey: key) }
}

private struct StreakHead: View {
    @Environment(Study.self) private var study
    var body: some View {
        VStack(spacing: 0) {
            Text("\(study.streak)日連続").font(.system(size: 34, weight: .heavy)).accessibilityIdentifier("streak")
            Text("今日で合計 \(study.learnedAll.formatted())語").font(.system(size: 16, weight: .bold)).padding(.top, 4)
            HStack {
                ForEach(Array(zip("月火水木金土日", study.week).enumerated()), id: \.offset) { i, x in
                    if i > 0 { Spacer(minLength: 0) }
                    VStack(spacing: 6) {
                        Text(String(x.0)).font(.system(size: 14, weight: .bold))
                        Circle().fill(x.1 ? Color.sun : .paper).overlay { Circle().strokeBorder(x.1 ? Color.ink : Color.pale, lineWidth: 3) }
                            .overlay { if x.1 { Image(systemName: "checkmark").font(.system(size: 17, weight: .heavy)).foregroundStyle(Color.onSun) } }
                            .frame(width: 42, height: 42)
                    }
                    .accessibilityElement(children: .ignore).accessibilityLabel("\(String(x.0))曜日" + (x.1 ? "、学習した" : ""))
                }
            }
            .frame(maxWidth: 400).padding(.top, 26)
        }
    }
}

/// Today's pictures on yellow, five in a row; more in a row when there are many.
private struct TodayPictures: View {
    let ids: [String], size: CGSize
    private let gap: CGFloat = 8
    private func side(_ cols: Int) -> CGFloat {
        let free = size.width - gap * CGFloat(cols - 1)
        return max(8, min(62, free / CGFloat(cols)).rounded(.down))
    }
    private func height(_ cols: Int) -> CGFloat {
        let rows = CGFloat((max(ids.count, 1) + cols - 1) / cols)
        return rows * (side(cols) + gap) - gap
    }
    var body: some View {
        let cols = (5...16).first(where: { height($0) <= size.height }) ?? 16, z = side(cols)
        let fit = max(1, Int((size.height + gap) / (z + gap))) * cols
        VStack(spacing: gap) {
            ForEach(Array(stride(from: 0, to: min(ids.count, fit), by: cols)), id: \.self) { r in
                HStack(spacing: gap) {
                    ForEach(ids[r..<min(r + cols, ids.count)], id: \.self) { id in
                        if let w = Library.shared.word(id) {
                            PictureView(word: w, side: z - 6, learned: true).padding(3).background(Color.sunPaper)
                                .clipShape(RoundedRectangle(cornerRadius: z / 5)).overlay { RoundedRectangle(cornerRadius: z / 5).strokeBorder(Color.ink, lineWidth: z > 40 ? 2.5 : 1.5) }
                        }
                    }
                }
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top).accessibilityHidden(true)
    }
}

/// The picture that is shared.
private struct ShareCard: View {
    let ids: [String]
    var body: some View {
        VStack(spacing: 26) {
            StreakHead()
            TodayPictures(ids: ids, size: CGSize(width: 342, height: ids.count > 10 ? 272 : ids.count > 5 ? 132 : 62))
            Text(AppInfo.name).font(.system(size: 23, weight: .heavy))
        }
        .padding(24).frame(width: 390).background(Color.paper).foregroundStyle(Color.ink).environment(\.colorScheme, .light)
    }
}
