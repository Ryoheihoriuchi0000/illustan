import SwiftUI

struct PlanView: View {
    @Environment(Study.self) private var study
    @Environment(\.dismiss) private var dismiss
    @State private var pick: Int?
    @State private var buy = false
    private let row: CGFloat = 60

    var body: some View {
        let b = study.book, ok = study.learned(in: b), left = b.words.count - ok, now = pick ?? study.perDay
        VStack(spacing: 0) {
            PageHead(title: "1日の単語数") { IconButton(name: "chevron.left", label: "戻る") { dismiss() }.padding(.leading, -14).accessibilityIdentifier("back") } right: { EmptyView() }
            VStack(spacing: 18) {
                HStack(spacing: 14) {
                    BookCover(book: b)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(b.title).font(.system(size: 18, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                        Bar(value: Double(ok) / Double(b.words.count), tint: .level(b))
                        Text("覚えた \(ok.formatted())　残り \(left.formatted())").font(.system(size: 13)).foregroundStyle(Color.sub)
                    }
                }
                .padding(.horizontal, 14).padding(.vertical, 12).card()
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        Text("1日の単語数").frame(maxWidth: .infinity)
                        Text("完了までの日数").frame(maxWidth: .infinity)
                    }
                    .font(.system(size: 14, weight: .bold)).frame(height: 44)
                    .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 2) }
                    ZStack {
                        Rectangle().fill(Color.ink).frame(height: row + 6)
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(Array(stride(from: 5, through: 100, by: 5)), id: \.self) { n in
                                    let far = abs(n - now) / 5
                                    HStack(spacing: 0) {
                                        Text("\(n)語").frame(maxWidth: .infinity)
                                            .overlay {
                                                if !study.plus, n > Study.freeLimit {
                                                    Image(systemName: "lock.fill").font(.system(size: far == 0 ? 19 : 15, weight: .bold)).offset(x: far == 0 ? 52 : 42).accessibilityLabel("Plus")
                                                }
                                            }
                                        Text("\(((left + n - 1) / n).formatted())日").frame(maxWidth: .infinity)
                                    }
                                    .font(.system(size: far == 0 ? 28 : far == 1 ? 21 : 18, weight: far == 0 ? .heavy : .bold))
                                    .foregroundStyle(far == 0 ? .white : Color(white: far == 1 ? 0.45 : 0.72))
                                    .frame(height: row).contentShape(Rectangle())
                                    .onTapGesture { withAnimation { pick = n } }
                                    .accessibilityElement(children: .combine).accessibilityAddTraits(.isButton).accessibilityIdentifier("n-\(n)")
                                }
                            }
                            .scrollTargetLayout()
                        }
                        .scrollPosition(id: $pick, anchor: .center).scrollTargetBehavior(.viewAligned)
                        .contentMargins(.vertical, row * 2, for: .scrollContent).scrollIndicators(.hidden)
                        .frame(height: row * 5)
                    }
                    .padding(.vertical, 10)
                }
                .clipShape(RoundedRectangle(cornerRadius: 18)).card(18)
                Spacer(minLength: 0)
                Button("決定") {
                    if now == study.perDay { dismiss() } else if !study.plus, now > Study.freeLimit { buy = true } else { study.setPerDay(now); dismiss() }
                }
                .buttonStyle(BigButton()).accessibilityIdentifier("set")
            }
            .padding(.horizontal, 20).padding(.top, 4).padding(.bottom, 12)
        }
        .background(Color.white).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .onAppear { if pick == nil { pick = study.perDay } }
        .onChange(of: pick) { old, _ in if old != nil { Haptic.pick.play() } }  // every number that passes the middle
        .fullScreenCover(isPresented: $buy, onDismiss: { if study.plus { study.setPerDay(now); dismiss() } }) { PlusView() }
    }
}
