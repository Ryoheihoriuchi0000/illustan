import StoreKitTest
import XCTest

/// Goes through the app from the real start screen, as a user would, and keeps a picture of every screen.
class Screens: XCTestCase {
    let app = XCUIApplication()
    /// Kept on the simulator: after a failure the rest of the tests go on in a new process, and iOS asks only once.
    static var asked: Bool { get { UserDefaults.standard.bool(forKey: "asked") } set { UserDefaults.standard.set(newValue, forKey: "asked") } }
    override func setUp() { continueAfterFailure = false }

    /// Opens the app. The first time, the question about tracking has to be the first thing on the screen.
    func open() {
        app.launch()
        guard !Self.asked else { return }
        Self.asked = true
        let a = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        XCTAssertTrue(a.waitForExistence(timeout: 60), "no question about tracking"); shot("00-tracking")
        print("TRACKING", a.label, a.staticTexts.allElementsBoundByIndex.map(\.label), a.buttons.allElementsBoundByIndex.map(\.label))
        a.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(a.waitForNonExistence(timeout: 20))
        // The comparison of the two kinds of pictures: once, and never again.
        tap("intro-go") { self.shot("00b-intro") }
        XCTAssertTrue(app.buttons["intro-go"].waitForNonExistence(timeout: 20))
        // The name: asked once, and nothing goes on without it.
        let f = app.textFields["name"]
        XCTAssertTrue(f.waitForExistence(timeout: 20)); XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 20), "no keyboard for the name"); shot("00c-name-empty")
        XCTAssertFalse(app.buttons["name-set"].isEnabled)
        app.typeText("ユイ"); let typed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", "Hii, ユイ"), object: app.staticTexts["hello"].firstMatch); XCTAssertEqual(XCTWaiter().wait(for: [typed], timeout: 20), .completed); shot("00d-name"); tap("name-set")
        XCTAssertTrue(app.buttons["name-set"].waitForNonExistence(timeout: 20)); XCTAssertEqual(app.staticTexts["hello"].firstMatch.label, "Hii, ユイ"); shot("00e-after-name")
    }

    func shot(_ n: String) {
        usleep(700_000)  // let the pressed look and the sheet finish moving
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = n; a.lifetime = .keepAlways
        add(a)
    }
    /// A button of Apple's tab bar. On the Duo it stands at the side and is no "tab bar" to the test.
    func tab(_ i: Int) -> XCUIElement { app.buttons[["ホーム", "単語一覧", "記録", "コア"][i]].firstMatch }
    func tap(_ id: String, line: UInt = #line, before: () -> Void = {}) {
        let e = id.hasPrefix("tab-") ? tab(Int(id.suffix(1))!) : app.descendants(matching: .any)[id].firstMatch
        if id.hasPrefix("book-"), !e.waitForExistence(timeout: 5) {  // the shelf only holds the books near the screen: from the top down
            for _ in 0..<5 { app.swipeDown() }
            for _ in 0..<8 where !(e.exists && e.isHittable) { app.swipeUp(velocity: .slow) }
        }
        XCTAssertTrue(e.waitForExistence(timeout: 20), "no \(id)", line: line)
        before(); e.tap()
    }
}

final class ScreensTest: Screens {
    var today: String { app.staticTexts["today"].label }
    /// The purchases of this test come from illustan.storekit: no money, no account.
    var shop: SKTestSession!
    override func setUpWithError() throws {
        continueAfterFailure = false
        shop = try SKTestSession(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("illustan.storekit"))
        shop.clearTransactions(); shop.disableDialogs = true
    }
    /// The star of the word that is open, not the one of the row behind it.
    func star() {
        var s: XCUIElement?
        wait("no star to tap") { s = app.buttons.matching(identifier: "star").allElementsBoundByIndex.first(where: \.isHittable); return s != nil }
        s?.tap()
    }
    func wait(_ what: String, _ ok: () -> Bool) {
        for _ in 0..<40 { if ok() { return }; usleep(300_000) }
        XCTAssertTrue(ok(), what)
    }

    /// Turns the wheel to a number. It can start anywhere (a test before this one may have left it at 100), and only what is near it is on the screen.
    func wheel(to n: Int) {
        let e = app.descendants(matching: .any)["n-\(n)"].firstMatch
        for _ in 0..<20 {
            if e.exists && e.isHittable { break }
            let seen = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'n-'")).allElementsBoundByIndex.filter(\.isHittable).compactMap { Int($0.identifier.dropFirst(2)) }
            guard let lo = seen.min(), let hi = seen.max() else { break }
            tap("n-\(n < lo ? lo : hi)"); usleep(500_000)
        }
        tap("n-\(n)")
    }

    var count: String { app.staticTexts["count"].label }
    /// The id of the word that is asked.
    var word: String {
        let w = app.staticTexts["word"]
        XCTAssertTrue(w.waitForExistence(timeout: 20))
        return w.label.lowercased().replacingOccurrences(of: " ", with: "-")
    }
    /// The right answer: the page stays, with the translation, until "次へ" or a tap anywhere.
    @discardableResult func right(now: String? = nil, anywhere: Bool = false) -> String {
        let id = word, c = count
        tap("pic-" + id)
        if !app.buttons["next"].waitForExistence(timeout: 10) { print("LOST TAP", id); shot("lost-tap-\(id)"); tap("pic-" + id) }  // the build machines drop a touch now and then
        XCTAssertTrue(app.buttons["next"].waitForExistence(timeout: 10)); XCTAssertEqual(count, c)
        if let now { XCTAssertTrue(app.staticTexts["translation"].exists); XCTAssertTrue(app.buttons["pic-" + id].label.hasPrefix("正解、")); shot(now) }
        usleep(500_000); tap(anywhere ? "translation" : "next")
        wait("no next question after \(c)") { app.buttons["finish"].exists || (app.staticTexts["count"].exists && count != c) }
        return id
    }
    func wrong(_ name: String) -> String {
        let id = word
        let other = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'pic-' AND identifier != %@", "pic-" + id)).firstMatch, o = other.identifier
        other.tap()
        XCTAssertTrue(app.buttons["next"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons[o].label.hasPrefix("不正解、")); XCTAssertTrue(app.buttons["pic-" + id].label.hasPrefix("正解、"))
        shot(name); usleep(500_000); tap("next"); XCTAssertTrue(app.buttons["next"].waitForNonExistence(timeout: 10))
        return id
    }

    func testA_Walk() throws {
        open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        shot("01-home")
        XCTAssertEqual(today, "今日の10語　覚えた 0")
        tap("start")
        XCTAssertEqual(count, "1 / 30"); shot("02-question"); tap("hint"); shot("02b-hint")
        let first = right(now: "03-right"); XCTAssertEqual(count, "2 / 30")
        right(anywhere: true); XCTAssertEqual(count, "3 / 30")
        let missed = wrong("03b-wrong"); XCTAssertEqual(count, "3 / 30"); XCTAssertNotEqual(word, missed)
        tap("skip"); wait("skip leaves all three") { count == "6 / 30" }
        tap("close")
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 10))
        XCTAssertEqual(today, "今日の10語　覚えた 1"); shot("04-home-after")

        // Again: what was right before the app was left counts. Two words are asked twice more, the others three times.
        tap("start"); XCTAssertEqual(count, "1 / 25")
        var forms: [String: Int] = [:], times: [String: Int] = [:]
        while !app.buttons["finish"].exists, times.values.reduce(0, +) < 30 {
            let id = word, plain = !app.staticTexts["example"].exists, text = plain && !app.buttons["pic-" + id].label.hasPrefix("絵")
            let form = text ? "japanese" : plain ? "picture" : "example"
            forms[form, default: 0] += 1
            if forms[form] == 1, plain { shot("02c-" + form) }
            if text, forms[form] == 2 { let c = count; _ = wrong("03c-wrong-japanese"); wait("wrong counts nothing") { count == c }; continue }
            right(now: text && forms[form] == 1 ? "02d-japanese-right" : nil); times[id, default: 0] += 1
        }
        print("FORMS", forms, times)
        XCTAssertEqual(times.count, 9); XCTAssertEqual(times[first], 2); XCTAssertEqual(times[missed], 3)
        XCTAssertEqual(times.values.reduce(0, +), 25); XCTAssertEqual(forms["picture"], 9); XCTAssertEqual(forms["japanese"], 10)
        shot("05-finished")
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'done-'")).firstMatch.tap()
        XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 10)); star(); tap("close"); XCTAssertTrue(app.buttons["close"].waitForNonExistence(timeout: 10))
        tap("finish")
        XCTAssertEqual(today, "今日の10語　覚えた 10")
        shot("06-home-done")

        // The accent color can be tried without Plus; keeping it leads to Plus.
        app.descendants(matching: .any)["設定"].firstMatch.tap(); tap("accent"); shot("06b-accent"); tap("tone-2137BF"); shot("06c-accent-blue")
        tap("set"); XCTAssertTrue(app.buttons["plus-next"].waitForExistence(timeout: 20)); app.swipeUp(); shot("06d-plus-accent"); app.swipeDown(); tap("plus-back"); tap("back"); tap("close")

        tap("tab-1"); shot("07-list")
        tap("hide"); shot("08-list-hidden"); tap("hide-pic"); shot("08b-list-both-hidden"); tap("hide"); shot("08c-list-pic-hidden"); tap("hide-pic")
        tap("kind-3"); shot("09-list-star")
        tap("kind-0")
        tap("find"); app.typeText("office\n"); shot("10-list-find")
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'row-'")).firstMatch.tap()
        XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 10)); shot("11-word"); tap("close")

        tap("tab-2"); shot("12-record")
        tap("plan"); shot("13-plan")
        // Ten new words are free. More of them, in this book or another, lead to Plus.
        tap("n-20"); shot("14-plan-20"); tap("set")
        XCTAssertTrue(app.buttons["plus-next"].waitForExistence(timeout: 20)); tap("plus-back"); tap("back"); tap("tab-0")
        tap("book"); tap("book-toeic/730"); tap("set")
        XCTAssertEqual(today, "今日の0語　覚えた 0"); shot("14b-other-book")
        tap("start"); XCTAssertTrue(app.buttons["plus-next"].waitForExistence(timeout: 20)); tap("plus-back")
        tap("book"); tap("book-toeic/500"); tap("set"); tap("tab-2"); tap("upgrade")
        XCTAssertTrue(app.buttons["plus-next"].waitForExistence(timeout: 20)); shot("p1-plus"); tap("plus-back")
        tap("plan"); tap("n-20"); tap("set"); tap("plus-next")
        wait("no price") { app.buttons["plus-buy"].exists && app.buttons["plus-buy"].isEnabled }
        shot("p2-plus"); XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label ENDSWITH '300' AND label BEGINSWITH '1か月あたり'")).firstMatch.exists, "the price of a month")
        tap("plus-all"); shot("p3-plus")
        tap("com.artemis.illustan.plus.lifetime"); shot("p3b-plus"); tap("com.artemis.illustan.plus.yearly"); tap("plus-buy")
        XCTAssertTrue(tab(0).waitForExistence(timeout: 60)); wait("Plus is not on") { !app.buttons["upgrade"].exists && app.buttons["plan"].isHittable }
        shot("p4-record-plus"); tap("tab-0")
        XCTAssertEqual(today, "今日の20語　覚えた 10")
        shot("15-home-20")
        app.descendants(matching: .any)["設定"].firstMatch.tap()
        XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 10)); shot("16-settings")
        tap("accent"); tap("tone-6F075E"); shot("16b-accent-plus"); tap("set"); tap("close")
        tap("book"); shot("17-books"); tap("book-toeic/730"); tap("set")
        XCTAssertEqual(today, "今日の20語　覚えた 0")
        shot("18-home-730")

        // The record is still there after the app is closed and opened again.
        app.terminate(); open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        tap("tab-2")
        if !app.buttons["plan"].waitForExistence(timeout: 5) {  // on a machine that is out of breath a tap can take seconds and be dropped
            shot("19-lost-tap"); tap("tab-2")
        }
        XCTAssertTrue(app.buttons["plan"].waitForExistence(timeout: 10)); shot("19-record-again")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '覚えた単語' AND label CONTAINS '10'")).firstMatch.exists)
    }

    /// The build for this test carries a wrong picture for "time"; the app has to replace it with the one on the website.
    func testD_NewPicture() throws {
        if let r = ProcessInfo.processInfo.environment["REMOTE"] { app.launchEnvironment["REMOTE"] = r }  // a folder plays the website: a new picture and new words under it
        open()
        tap("tab-0"); tap("book"); tap("book-toeic/500"); tap("set"); tap("tab-1")
        tap("find"); app.typeText("time\n")
        XCTAssertTrue(app.descendants(matching: .any)["row-time"].firstMatch.waitForExistence(timeout: 20))
        tap("row-time"); shot("22-new-picture")
        if app.launchEnvironment["REMOTE"] != nil { XCTAssertTrue(app.staticTexts["note"].label.contains("REMOTE"), "old words: " + app.staticTexts["note"].label) }
        tap("close")

        // The icon on the Home Screen. Closing the app shows it on every phone; the Home press does nothing on the simulator of the Duo.
        XCTAssertTrue(app.buttons["close"].waitForNonExistence(timeout: 10))
        app.terminate(); XCTAssertTrue(app.wait(for: .notRunning, timeout: 20))
        shot("23-after-home")
        let board = XCUIApplication(bundleIdentifier: "com.apple.springboard"), icon = board.icons["ロゼ"].firstMatch
        XCTAssertTrue(icon.waitForExistence(timeout: 20))
        // Where the icon is, not whether it can be tapped: the simulator of the Duo says no to that even with the icon in full view.
        func there() -> Bool { for _ in 0..<8 { if !icon.frame.isEmpty, board.frame.contains(icon.frame) { return true }; usleep(500_000) }; return false }  // the page may still be moving
        for _ in 0..<4 where !there() { board.swipeLeft() }
        XCTAssertTrue(there(), "the icon is at \(icon.frame) of \(board.frame)"); shot("23-icon")
    }

    @MainActor func testB_Many() async throws {
        try await shop.buyProduct(identifier: "com.artemis.illustan.plus.yearly")
        open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        tap("tab-2"); tap("plan")
        for n in [20, 30, 40, 50, 60, 70, 80, 90, 100] { tap("n-\(n)"); usleep(500_000) }
        tap("set"); tap("tab-0"); shot("20-home-100")
        app.descendants(matching: .any)["設定"].firstMatch.tap()
        let erase = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '学習の記録を削除'")).firstMatch
        XCTAssertTrue(erase.waitForExistence(timeout: 10)); erase.tap()
        XCTAssertTrue(app.buttons["削除"].firstMatch.waitForExistence(timeout: 10)); shot("20b-erase")
    }

    /// Plus ends: the next day has ten new words again, everything learned stays, and buying again brings the user's number back.
    @MainActor func testE_End() async throws {
        try await shop.buyProduct(identifier: "com.artemis.illustan.plus.yearly")
        open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("tab-0"); tap("book"); tap("book-toeic/500"); tap("set"); tap("tab-2")
        wait("Plus is not on") { app.buttons["plan"].exists && !app.buttons["upgrade"].exists }
        tap("plan"); wheel(to: 15); tap("set"); tap("tab-0")
        app.descendants(matching: .any)["設定"].firstMatch.tap(); XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 10)); shot("e0-settings-plus")
        tap("accent"); tap("tone-own"); sleep(10); shot("e0-palette")  // the palette takes its time on the simulator
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.72)).tap(); sleep(2); shot("e0-palette-picked"); print("PALETTE own is chosen:", app.descendants(matching: .any)["tone-own"].firstMatch.isSelected)
        app.terminate(); open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        app.descendants(matching: .any)["設定"].firstMatch.tap(); tap("accent"); tap("tone-2137BF"); shot("e0-accent-blue"); tap("set"); XCTAssertTrue(app.buttons["accent"].waitForExistence(timeout: 10)); shot("e0-settings-blue"); tap("close")
        tap("tab-2"); shot("e0-record-blue"); tap("tab-0")
        // Plus is there from the first screen, every time.
        for i in 0..<10 {
            app.terminate(); open()
            XCTAssertTrue(app.staticTexts["today"].waitForExistence(timeout: 60)); XCTAssertTrue(today.hasPrefix("今日の15語"), "launch \(i): \(today)")
        }
        // Pictures in color and the words under them; without Plus the same pictures are black and white.
        tap("tab-0"); shot("e0-home-color"); tap("book"); tap("book-toeic/860"); tap("set"); tap("tab-1"); tap("find"); app.typeText("venture\n"); tap("row-venture")
        XCTAssertTrue(app.staticTexts["note"].waitForExistence(timeout: 10)); shot("e0-word-color"); tap("close"); tap("tab-0"); tap("book"); tap("book-toeic/500"); tap("set")
        app.terminate(); try shop.expireSubscription(productIdentifier: "com.artemis.illustan.plus.yearly")
        app.launchEnvironment["DAYS"] = "1"; open()
        XCTAssertTrue(app.staticTexts["today"].waitForExistence(timeout: 60))
        wait("still Plus: \(today)") { today.hasPrefix("今日の10語") }
        shot("e1-home-ended"); tap("tab-1"); shot("e2-list-ended"); tap("tab-2")
        XCTAssertTrue(app.buttons["upgrade"].waitForExistence(timeout: 10)); shot("e3-record-ended"); tap("tab-0")
        tap("book"); tap("book-toeic/860"); tap("set"); tap("tab-1"); tap("find"); app.typeText("venture\n"); tap("row-venture"); shot("e3-word-ended"); tap("close")
        tap("tab-0"); tap("book"); tap("book-toeic/500"); tap("set")
        // Buying again the way the user does it, on the purchase screen.
        tap("tab-2"); tap("upgrade"); tap("plus-next"); tap("plus-all")
        wait("no price") { app.buttons["plus-buy"].exists && app.buttons["plus-buy"].isEnabled }
        tap("com.artemis.illustan.plus.monthly"); tap("plus-buy")
        XCTAssertTrue(tab(0).waitForExistence(timeout: 60)); wait("still the purchase screen") { !app.buttons["upgrade"].exists && app.buttons["plan"].isHittable }; tap("tab-0")
        wait("Plus did not come back: \(today)") { today.hasPrefix("今日の15語") }
        shot("e4-home-again")
    }

    /// "transaction" (a box and money change hands) must not stand beside a picture of two people shaking hands.
    func testH_Near() {
        app.launchEnvironment["DAYS"] = "20"; app.launchEnvironment["FIRST"] = "transaction"; open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("tab-0"); tap("book"); tap("book-toeic/730"); tap("set")
        for i in 0..<4 {
            tap("start"); XCTAssertEqual(word, "transaction")
            let all = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'pic-'")).allElementsBoundByIndex.map { String($0.identifier.dropFirst(4)) }
            print("CHOICES", all); shot("h\(i)-transaction")
            XCTAssertEqual(Set(all).count, 4); XCTAssertTrue(all.contains("transaction"))
            XCTAssertTrue(Set(all).isDisjoint(with: ["settle", "relation", "resolve", "compromise", "reach-an-agreement", "firmly", "negotiate", "negotiation", "reimburse", "purchaser"]), "\(all)")
            tap("close"); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20))
        }
        tap("book"); tap("book-toeic/500"); tap("set")
    }

    /// The strip and the advertisement at the start, with Google's test units. Run before Plus is bought.
    func test0_Ads() throws {
        app.launchEnvironment["ADS"] = "1"; open()
        let strip = app.descendants(matching: .any).matching(identifier: "ad-strip").firstMatch
        XCTAssertTrue(strip.waitForExistence(timeout: 60)); sleep(12); shot("ad1-home")
        // The strip stands above the tab bar (on the Duo the tabs are at the side). Its white ground goes on behind the bar, so its upper edge is measured.
        let bar = app.tabBars.firstMatch
        if bar.exists { print("STRIP", strip.frame, "BAR", bar.frame); XCTAssertLessThanOrEqual(strip.frame.minY + 50, bar.frame.minY + 1) }
        tap("tab-1"); shot("ad2-list"); tap("tab-2"); shot("ad3-record")
        // コア has no strip: the button of its questions is in that place.
        tap("tab-3"); XCTAssertTrue(app.buttons["core-quiz-all"].waitForExistence(timeout: 20)); sleep(2); shot("ad3-core")
        XCTAssertTrue(app.buttons["core-quiz-all"].isHittable); XCTAssertFalse(strip.exists && strip.isHittable)
        tap("core-on"); sleep(1); shot("ad3-core-on"); tap("core-back"); tap("core-quiz-all"); XCTAssertTrue(app.buttons["core-close"].waitForExistence(timeout: 20)); sleep(1); shot("ad3-core-quiz"); app.buttons["core-close"].firstMatch.tap(); tap("tab-0"); XCTAssertTrue(strip.waitForExistence(timeout: 20)); shot("ad3-home-again")
        // The third time the app is opened: it is started again twice.
        for i in 0..<3 { app.terminate(); app.launch(); sleep(i == 2 ? 25 : 8); shot("ad4-open-\(i)") }
        print("OPENAD home hidden:", !app.buttons["start"].isHittable)
        app.terminate(); app.launchEnvironment["ADS"] = "probe"; app.launch()
        let p = app.staticTexts["probe"]
        if p.waitForExistence(timeout: 90) { print("PROBE", p.label); shot("ad5-probe") }
        // In the first 24 hours there is nothing.
        app.terminate(); app.launchEnvironment["ADS"] = nil; app.launch()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); sleep(5)
        XCTAssertFalse(strip.exists)
        // TestFlight has a switch for the advertisements; turned on, they are there on the first day too.
        for on in [false, true, false] {  // it stays off for the tests after this one
            app.descendants(matching: .any)["設定"].firstMatch.tap()
            let s = app.switches["ads-on"].firstMatch
            XCTAssertTrue(s.waitForExistence(timeout: 20)); sleep(1)  // the sheet stands still
            let want = on ? "1" : "0"
            for _ in 0..<3 where s.value as? String != want { s.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap(); sleep(3) }
            XCTAssertEqual(s.value as? String, want); shot("ad5-switch-\(on)"); tap("close")
            XCTAssertTrue(on ? strip.waitForExistence(timeout: 20) : strip.waitForNonExistence(timeout: 20)); shot("ad5-home-\(on)")
        }
    }

    /// "コア": the five groups, a drawing with its phrases, one with its words, one with sentences, and the questions with a miss.
    func testH_Core() throws {
        open()
        func el(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }
        // The row of groups moves sideways, so the one to tap may be outside the screen.
        func group(_ i: Int) {
            let g = app.buttons["core-group-\(i)"]; XCTAssertTrue(g.waitForExistence(timeout: 20))
            let w = app.windows.firstMatch.frame, mid = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.width / 2, dy: g.frame.midY))
            for _ in 0..<4 {
                let d: CGFloat = g.frame.minX < 0 ? 140 : g.frame.maxX > w.width ? -140 : 0
                if d == 0 { break }
                mid.press(forDuration: 0.05, thenDragTo: mid.withOffset(CGVector(dx: d, dy: 0))); usleep(600_000)
            }
            tap("core-group-\(i)")
        }
        tap("tab-3"); XCTAssertTrue(el("core-in").waitForExistence(timeout: 30)); shot("k1-prepositions")
        app.swipeUp(); shot("k1-prepositions-2")
        for i in 1..<5 { group(i); shot("k2-group-\(i)") }
        group(0); tap("core-off"); XCTAssertTrue(el("item-get off").waitForExistence(timeout: 20)); shot("k3-off")
        tap("item-get off") ; XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 10)); shot("k3-get-off"); tap("close")
        app.swipeUp(); shot("k3-off-2")
        tap("core-back"); tap("core-through"); shot("k3-through"); tap("core-back")
        group(2); tap("core-trans-"); shot("k4-trans"); tap("item-transport"); shot("k4-transport"); tap("close"); tap("core-back")
        group(1); tap("core-however"); shot("k5-however"); tap("core-back")
        group(0); tap("core-on"); tap("core-quiz")
        // Which drawing is asked for stands in the identifier of the sentence.
        var missed = false, n = 0
        while !app.buttons["core-end"].exists, n < 14 {
            let ask = app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'ask-'")).firstMatch
            XCTAssertTrue(ask.waitForExistence(timeout: 20)); let w = String(ask.identifier.dropFirst(4)); n += 1
            shot("k6-ask-\(n)")  // the gap stands at the start, inside or at the end of a line
            if !missed {
                shot("k6-question")
                let wrong = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'pick-' AND identifier != %@", "pick-" + w)).firstMatch
                wrong.tap(); XCTAssertTrue(app.buttons["core-next"].waitForExistence(timeout: 10)); shot("k6-wrong"); usleep(500_000); tap("core-next"); missed = true; continue
            }
            tap("pick-" + w); XCTAssertTrue(app.buttons["core-next"].waitForExistence(timeout: 10)); if n == 2 { shot("k6-right") }
            usleep(500_000); tap("core-next"); usleep(500_000)
        }
        XCTAssertEqual(app.staticTexts["core-score"].label, "8 / 9 正解"); shot("k7-score"); tap("core-end"); tap("core-back")
        XCTAssertFalse(app.staticTexts["覚えた図"].exists)
        // The quiz over the whole group: ten different drawings, then ten more that have not been asked yet.
        var seen = Set<String>()
        tap("core-quiz-all"); shot("k7-all")
        for round in 0..<2 {
            for _ in 0..<10 {
                let ask = app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'ask-'")).firstMatch
                XCTAssertTrue(ask.waitForExistence(timeout: 20)); let w = String(ask.identifier.dropFirst(4)); XCTAssertTrue(seen.insert(w).inserted, "\(w) came twice")
                tap("pick-" + w); XCTAssertTrue(app.buttons["core-next"].waitForExistence(timeout: 10)); usleep(500_000); tap("core-next"); usleep(500_000)
            }
            XCTAssertEqual(app.staticTexts["core-score"].label, "10 / 10 正解"); shot("k7-all-score-\(round)"); tap(round == 0 ? "core-more" : "core-end")
        }
        XCTAssertTrue(app.buttons["core-quiz-all"].waitForExistence(timeout: 20)); shot("k7-list-again")

        // The owner looks at these drawings too, in a pile of their own.
        tap("tab-0"); app.descendants(matching: .any)["設定"].firstMatch.tap(); tap("check"); tap("check-core")
        let card = el("check-card"), rest = app.staticTexts["check-rest"]
        XCTAssertTrue(card.waitForExistence(timeout: 20)); shot("k8-check")
        XCTAssertEqual(rest.label, "残り 250")
        card.swipeRight(); sleep(1); XCTAssertEqual(rest.label, "残り 249"); shot("k8-check-2")
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.93)).tap(); XCTAssertTrue(app.buttons["note-save"].waitForExistence(timeout: 10)); app.typeText("abc"); shot("k8-note"); tap("note-save")
        sleep(1); XCTAssertEqual(rest.label, "残り 248"); tap("check-list"); shot("k9-fix"); tap("folder-ok"); shot("k9-ok")
    }

    /// The name is there after a restart, can be changed in the settings, and a long one stays in its line.
    func test2_Name() throws {  // before anything is bought
        open(); app.terminate(); open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("tab-0")
        XCTAssertTrue(app.staticTexts["hello"].firstMatch.label.hasPrefix("Hii, ")); XCTAssertFalse(app.textFields["name"].exists)
        func change(_ to: String, _ pic: String) {
            app.descendants(matching: .any)["設定"].firstMatch.tap(); tap("name-row")
            let f = app.textFields["name"]; XCTAssertTrue(f.waitForExistence(timeout: 20)); XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 20))
            for _ in 0..<4 where app.buttons["name-set"].isEnabled { app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 24)) }  // some of a fast row of keys get lost
            XCTAssertFalse(app.buttons["name-set"].isEnabled)
            app.typeText(to); shot(pic); tap("name-set"); XCTAssertTrue(app.buttons["name-set"].waitForNonExistence(timeout: 20)); tap("close")
            XCTAssertTrue(app.buttons["close"].waitForNonExistence(timeout: 20)); shot(pic + "-home")
        }
        // Ten letters are the most: with more the button stays gray, and nothing is cut.
        app.descendants(matching: .any)["設定"].firstMatch.tap(); tap("name-row"); XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 20))
        app.typeText("Alexandria Smith"); sleep(1); XCTAssertFalse(app.buttons["name-set"].isEnabled); shot("n0-over"); tap("back"); tap("close")
        change("さくらんぼだいすきで", "n1-long"); XCTAssertEqual(app.staticTexts["hello"].firstMatch.label, "Hii, さくらんぼだいすきで")
        change("ユイ", "n2-short"); XCTAssertEqual(app.staticTexts["hello"].firstMatch.label, "Hii, ユイ")
        // The first line of the page about Plus, for the book with one of the longest names.
        tap("book"); tap("book-toefl/4"); tap("set"); tap("tab-2"); tap("upgrade"); XCTAssertTrue(app.buttons["plus-back"].waitForExistence(timeout: 20)); shot("n3-plus-toefl"); tap("plus-back")
        tap("tab-0"); tap("book"); tap("book-toeic/500"); tap("set")
    }

    /// The books: one to pick, then the two wheels. Each of them turns the other.
    func testL_Books() throws {
        open()
        func n(_ i: String) -> XCUIElement { app.descendants(matching: .any)[i].firstMatch }
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("book"); shot("q0-books"); app.swipeUp(); shot("q1-books-2"); app.swipeUp(); shot("q2-books-3")
        app.swipeDown(); app.swipeDown(); tap("book-toefl/4"); XCTAssertTrue(app.buttons["set"].waitForExistence(timeout: 10)); shot("q3-plan")
        // More words, fewer days: the right wheel goes the other way.
        tap("n-15"); sleep(1); XCTAssertTrue(n("d-132").isHittable); shot("q4-15")
        tap("d-198"); sleep(2); XCTAssertTrue(n("n-10").isHittable); shot("q5-days")
        tap("books-0"); shot("q6-back"); tap("book-toeic/500"); tap("n-10"); sleep(1); tap("set"); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20))
    }

    /// Light, dark and what the iPhone is set to.
    func test1_Look() throws {  // before anything is bought
        open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        func look(_ t: String) { app.descendants(matching: .any)["設定"].firstMatch.tap(); tap("look"); if t == "ダーク" { shot("r0-menu") }; app.buttons[t].firstMatch.tap(); sleep(1); shot("r1-settings-" + t); tap("close") }
        look("ダーク"); shot("r2-home"); tap("book"); shot("r3-books"); tap("books-1"); shot("r4-plan"); tap("back")
        tap("tab-1"); shot("r5-list"); app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'row-'")).firstMatch.tap(); XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 10)); shot("r6-word"); tap("close")
        tap("tab-2"); shot("r7-record"); tap("upgrade"); XCTAssertTrue(app.buttons["plus-back"].waitForExistence(timeout: 20)); shot("r8-plus"); tap("plus-next"); sleep(1); shot("r8b-compare"); tap("plus-back"); tap("plus-back")
        tap("tab-3"); shot("r9-core"); tap("core-on"); shot("r10-core-on"); tap("core-back"); tap("core-quiz-all"); shot("r11-quiz"); app.buttons["core-close"].firstMatch.tap()
        tap("tab-0"); tap("crown"); XCTAssertTrue(app.buttons["plus-back"].waitForExistence(timeout: 20)); tap("plus-back")
        tap("tab-0"); tap("start"); XCTAssertTrue(app.staticTexts["word"].waitForExistence(timeout: 20)); shot("r12-question"); tap("skip"); usleep(600_000); shot("r13-card"); tap("close")
        look("システム")
    }

    /// An account from its first day to its last, with a Firebase on this machine: made, seen on a new phone, wrong password, another person, deleted.
    func testI_Account() throws {
        XCTAssertNotNil(ProcessInfo.processInfo.environment["CLOUD"], "no Firebase on this machine")
        let a = "a\(Int(Date.now.timeIntervalSince1970))@example.com", b = "b" + a.dropFirst()
        app.launchEnvironment["CLOUD"] = "emulator"
        // iOS asks "Save Password?" over the app, a moment after the page with the password has closed. It is not in the recordings, and nothing below it can be pressed.
        let notNow = app.buttons.matching(NSPredicate(format: "label IN %@", ["Not Now", "今はしない"])).firstMatch
        func answer(within s: TimeInterval) { if notNow.waitForExistence(timeout: s) { notNow.tap(); XCTAssertTrue(notNow.waitForNonExistence(timeout: 10), "the question about the password stays") } }
        func tap(_ id: String) {
            let e = app.descendants(matching: .any)[id].firstMatch
            XCTAssertTrue(e.waitForExistence(timeout: 20), "no \(id)")
            if !e.isHittable { answer(within: 5) }
            e.tap()
        }
        func start(fresh: Bool = false) {
            app.terminate(); app.launchEnvironment["FRESH"] = fresh ? "1" : nil; open()
            XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); app.launchEnvironment["FRESH"] = nil
        }
        func settings() { tap("設定"); XCTAssertTrue(app.buttons["account"].waitForExistence(timeout: 20)) }
        func enter(_ mail: String, _ password: String, new: Bool = false, _ name: String? = nil) {
            tap("account"); if let name { shot(name) }
            if new { tap("account-other"); if let name { shot(name + "-new") } }
            tap("mail"); app.typeText(mail); tap("password"); app.typeText(password)
            if let name { shot(name + "-typed") }
            tap("account-go")
        }
        /// The row in the settings, once the page of the account is gone. What it says is printed if it is something else.
        func signed(_ mail: String) {
            let row = app.buttons["account"], back = app.buttons["account-back"]
            for _ in 0..<60 { if !back.exists, row.exists, row.label.contains(mail) { if mail != "未ログイン" { answer(within: 6) }; return }; usleep(500_000) }
            print("ROW", row.exists ? row.label : "-", "| hittable", row.isHittable, "| page", back.exists, "\n", app.debugDescription)
            XCTFail("the row of the account does not say \(mail)")
        }
        func learned(_ n: Int) { wait("not \(n) words") { today.hasSuffix("覚えた \(n)") } }

        start(fresh: true); tap("book"); tap("book-toeic/600"); tap("set"); learned(0)
        tap("start"); for i in 0..<3 { tap("skip"); wait("no next") { app.staticTexts["count"].exists }; if i == 2 { usleep(800_000) } }; tap("close"); learned(3)
        settings(); shot("s0-settings"); enter(a, "secret12", new: true, "s1"); signed(a); shot("s2-settings-in")
        tap("account"); XCTAssertTrue(app.staticTexts["account-mail"].waitForExistence(timeout: 10)); shot("s3-account"); tap("account-back"); tap("close")
        sleep(8)  // it goes up a few seconds after the change

        // A new phone: empty, then everything is there, the book too.
        start(fresh: true); tap("book"); tap("book-toeic/500"); tap("set"); learned(0); settings()
        enter(a, "wrong-one", "s4"); XCTAssertTrue(app.staticTexts["account-message"].waitForExistence(timeout: 20)); shot("s5-wrong"); tap("account-back"); answer(within: 6)
        enter(a, "secret12"); signed(a); tap("close"); tap("book"); tap("book-toeic/600"); tap("set"); learned(3); shot("s6-new-phone")
        tap("start"); tap("skip"); wait("no next") { app.staticTexts["count"].exists }; usleep(800_000); tap("close"); learned(4); sleep(8)

        // Out: the record stays. Another person starts with nothing, and the first one gets everything back.
        settings(); tap("account"); tap("sign-out"); shot("s7-out"); app.alerts.buttons["ログアウト"].firstMatch.tap()
        signed("未ログイン"); tap("close"); learned(4)
        settings(); enter(b, "secret34", new: true); signed(b); tap("close"); tap("book"); tap("book-toeic/600"); tap("set"); learned(0)
        settings(); tap("account"); tap("sign-out"); app.alerts.buttons["ログアウト"].firstMatch.tap(); signed("未ログイン")
        enter(a, "secret12"); signed(a); tap("close"); tap("book"); tap("book-toeic/600"); tap("set"); learned(4)

        // Gone from the cloud, still on this phone. The account cannot be used any more.
        settings(); tap("account"); tap("delete-account"); shot("s8-delete"); app.alerts.buttons["削除"].firstMatch.tap()
        signed("未ログイン"); shot("s9-deleted")
        enter(a, "secret12"); XCTAssertTrue(app.staticTexts["account-message"].waitForExistence(timeout: 20)); tap("account-back"); answer(within: 6); tap("close"); learned(4)
        app.terminate(); app.launchEnvironment["CLOUD"] = nil
    }

    /// One account with a password and with Apple. Deleting it needs Apple's code, so the page before it has to ask Apple: with the password it would only come back.
    @MainActor func testJ_Both() async throws {
        XCTAssertNotNil(ProcessInfo.processInfo.environment["CLOUD"], "no Firebase on this machine")
        let mail = "j\(Int(Date.now.timeIntervalSince1970))@example.com"
        func ask(_ what: String, _ body: [String: Any]) async throws -> [String: Any] {
            var r = URLRequest(url: URL(string: "http://localhost:9099/identitytoolkit.googleapis.com/v1/accounts:\(what)?key=demo")!)
            r.httpMethod = "POST"; r.setValue("application/json", forHTTPHeaderField: "Content-Type"); r.httpBody = try JSONSerialization.data(withJSONObject: body)
            return try JSONSerialization.jsonObject(with: await URLSession.shared.data(for: r).0) as? [String: Any] ?? [:]
        }
        let made = try await ask("signUp", ["email": mail, "password": "secret12", "returnSecureToken": true])
        let apple = #"{"sub":"apple-\#(mail)","email":"\#(mail)","email_verified":true}"#.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!
        let both = try await ask("signInWithIdp", ["idToken": made["idToken"] as? String ?? "", "postBody": "providerId=apple.com&id_token=" + apple, "requestUri": "http://localhost", "returnSecureToken": true])
        XCTAssertEqual(both["localId"] as? String, made["localId"] as? String, "\(both)")

        app.launchEnvironment["CLOUD"] = "emulator"; app.launchEnvironment["FRESH"] = "1"; open()
        let notNow = app.buttons.matching(NSPredicate(format: "label IN %@", ["Not Now", "今はしない"])).firstMatch
        func tap(_ id: String) {
            let e = app.descendants(matching: .any)[id].firstMatch
            XCTAssertTrue(e.waitForExistence(timeout: 20), "no \(id)")
            if !e.isHittable, notNow.waitForExistence(timeout: 5) { notNow.tap() }
            e.tap()
        }
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        tap("設定"); tap("account"); tap("mail"); app.typeText(mail); tap("password"); app.typeText("secret12"); tap("account-go")
        XCTAssertTrue(app.buttons["account-back"].waitForNonExistence(timeout: 30), "not signed in")
        if notNow.waitForExistence(timeout: 20) { notNow.tap(); XCTAssertTrue(notNow.waitForNonExistence(timeout: 10)) }
        tap("account"); sleep(1); tap("delete-account")
        let yes = app.alerts.buttons["削除"].firstMatch
        XCTAssertTrue(yes.waitForExistence(timeout: 20), "no question before deleting"); yes.tap()
        XCTAssertTrue(app.staticTexts["アカウントを削除する前に本人確認をします。"].waitForExistence(timeout: 20)); shot("j1-proof")
        XCTAssertFalse(app.secureTextFields["proof-password"].exists, "the password does not give Apple's code")
        XCTAssertTrue(app.descendants(matching: .any)["apple"].firstMatch.exists, "no button of Apple")
        app.terminate(); app.launchEnvironment["CLOUD"] = nil; app.launchEnvironment["FRESH"] = nil
    }

    /// The owner looks through the drawings: right, left, a tap; closing the note changes nothing; the three folders.
    func testF_Check() throws {
        // The same website as in testD: otherwise the words under "time" change between the two launches, and its card rightly comes back.
        if let r = ProcessInfo.processInfo.environment["REMOTE"] { app.launchEnvironment["REMOTE"] = r }
        open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        app.descendants(matching: .any)["設定"].firstMatch.tap(); tap("check")
        let card = app.descendants(matching: .any)["check-card"].firstMatch, rest = app.staticTexts["check-rest"]
        XCTAssertTrue(card.waitForExistence(timeout: 20)); shot("c1-card")
        let picture = card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)), words = card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.93))
        XCTAssertEqual(card.value as? String, "白黒"); picture.tap(); wait("no color") { card.value as? String == "カラー" }; shot("c1b-color")
        XCTAssertFalse(app.buttons["note-save"].exists); picture.tap(); wait("still color") { card.value as? String == "白黒" }; picture.tap(); wait("no color again") { card.value as? String == "カラー" }
        func left() -> Int { Int(rest.label.filter(\.isNumber)) ?? -1 }
        let n = left(), names = [card.label]
        XCTAssertGreaterThan(n, 6000)
        words.tap(); XCTAssertTrue(app.buttons["note-save"].waitForExistence(timeout: 10)); app.typeText("abc"); shot("c2-note"); tap("note-close")
        XCTAssertTrue(app.buttons["note-save"].waitForNonExistence(timeout: 10)); XCTAssertEqual(left(), n); XCTAssertEqual([card.label], names)
        words.tap(); XCTAssertTrue(app.buttons["note-save"].waitForExistence(timeout: 10)); app.typeText(" def"); tap("note-save"); wait("not saved") { left() == n - 1 }
        let a = card.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.4))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 260, dy: 0))); wait("right") { left() == n - 2 }; wait("the next card is in color") { card.value as? String == "白黒" }
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: -260, dy: 0))); wait("left") { left() == n - 3 }
        card.swipeRight(); wait("swipe") { left() == n - 4 }
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 60, dy: 0)), withVelocity: .slow, thenHoldForDuration: 0.5); sleep(1); XCTAssertEqual(left(), n - 4)
        tap("check-list"); shot("c3-fix"); XCTAssertTrue(app.staticTexts["abc def"].exists || app.buttons.matching(NSPredicate(format: "label CONTAINS 'abc def'")).firstMatch.exists)
        tap("folder-later"); shot("c4-later"); tap("folder-ok"); shot("c5-ok")
        XCTAssertGreaterThan(Int(app.buttons["folder-ok"].label.filter(\.isNumber)) ?? 0, 100, "the ones approved before are missing")
        app.swipeUp(velocity: .slow); shot("c5b-ok-before"); app.swipeDown(); app.swipeDown(); usleep(500_000)
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'check-' AND label CONTAINS '20'")).firstMatch.tap()
        XCTAssertTrue(app.buttons["未確認に戻す"].firstMatch.waitForExistence(timeout: 10)); shot("c6-change"); app.buttons["未確認に戻す"].firstMatch.tap(); tap("list-back")
        wait("not back") { left() == n - 3 }
        app.terminate(); open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        app.descendants(matching: .any)["設定"].firstMatch.tap(); tap("check"); wait("not kept") { left() == n - 3 }
    }

    /// Three days in a row: nothing on the first, the page with the share button from the second, the question for a rating on the third.
    func testG_Streak() throws {
        for d in 0..<3 {
            app.terminate(); app.launchEnvironment["DAYS"] = "\(10 + d)"; open()
            XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("book"); tap("book-toeic/500"); tap("set"); tap("start")
            var n = 0
            while !app.buttons["finish"].exists, !app.buttons["to-streak"].exists, n < 40 { app.buttons["skip"].tap(); usleep(500_000); n += 1 }
            if d == 0 { XCTAssertTrue(app.buttons["finish"].exists); shot("g0-first-day"); continue }
            shot("g\(d)-finished"); tap("to-streak")
            XCTAssertTrue(app.staticTexts["streak"].waitForExistence(timeout: 10)); XCTAssertEqual(app.staticTexts["streak"].label, "\(d + 1)日連続"); shot("g\(d)-streak")
            if d == 1 { tap("share"); sleep(4); shot("g1-share") } else { sleep(5); shot("g2-rating") }
        }
    }

    /// The longest idiom, meaning and example of a book still fit.
    func testC_Long() throws {
        open()
        for (book, ids) in [("toeic/860", [("first-come", "on-a-first-come-first-served-basis"), ("absence of", "in-the-absence-of")]), ("toeic/600", [("advance", "advance")])] {
            tap("tab-0"); tap("book"); tap("book-" + book); tap("set"); tap("tab-1")
            for (find, id) in ids {
                tap("find"); app.typeText(find + "\n")
                tap("row-" + id); shot("21-long-" + id); tap("close")
                app.buttons["入力を削除"].firstMatch.tap()
            }
        }
    }
}

/// The screens for the pictures on the App Store.
final class StoreTest: Screens {
    func testStore() throws {
        // Only words whose drawing the owner has approved: the word, then the four choices.
        let quiz = ["loud,stroke,loud,success,threat"] + ["reluctant", "unwavering", "stroke", "success", "possible", "university", "final", "level", "threat", "justice", "proof", "memorable"].map { "\($0),\($0),scan,plug,fax" }
        for q in quiz {
            let w = String(q.prefix { $0 != "," })
            app.terminate(); app.launchEnvironment["QUIZ"] = q; open()
            XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
            if w == "loud" { tap("book"); XCTAssertTrue(app.buttons["back"].waitForExistence(timeout: 10)); shot("books"); tap("back"); tap("tab-1"); shot("list"); tap("tab-0") }
            tap("start"); XCTAssertTrue(app.staticTexts["word"].waitForExistence(timeout: 20))
            if w == "loud" { shot("question") }
            tap("pic-" + w)
            if w == "loud" { shot("circle") }
            app.terminate(); app.launchEnvironment["CARD"] = w; open()
            XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 20)); shot("word-" + w); app.launchEnvironment["CARD"] = nil
        }
    }
}
