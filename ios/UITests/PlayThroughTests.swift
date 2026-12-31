import XCTest

/// Plays a whole three-player game on the built-in tunes, and keeps a picture of every screen.
@MainActor
final class PlayThroughTests: XCTestCase {
    let app = XCUIApplication()
    func shot(_ name: String) { let a = XCTAttachment(screenshot: app.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a) }
    func tap(_ id: String, wait: Double = 12, file: StaticString = #filePath, line: UInt = #line) {
        let e = app.descendants(matching: .any).matching(identifier: id).firstMatch
        XCTAssertTrue(e.waitForExistence(timeout: wait), "no \(id)", file: file, line: line); e.tap()
    }

    func testWholeGame() {
        continueAfterFailure = false
        app.launchArguments = ["-uitest"]; app.launch()
        shot("01-home"); app.swipeUp(); shot("02-home-lower")
        app.buttons["Easy"].press(forDuration: 1); XCTAssertTrue(app.staticTexts["explanation"].waitForExistence(timeout: 5)); shot("02-difficulty-help")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).tap(); XCTAssertTrue(app.staticTexts["explanation"].waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Easy"].isSelected, "holding a level only explains it")
        app.buttons["Expert"].tap(); XCTAssertTrue(app.buttons["Expert"].isSelected); shot("02-expert")
        app.buttons["Apple Music"].tap(); app.buttons["80s"].tap(); shot("02-genres"); app.buttons["Rock"].tap()
        app.buttons["My library"].tap(); shot("02-library"); app.buttons["Built-in tunes"].tap()
        app.buttons["random"].tap(); shot("02-random")
        app.buttons["Start the game"].tap()
        for round in 1...3 {
            for player in 0..<3 {
                XCTAssertTrue(app.buttons["ready"].waitForExistence(timeout: 12))
                if round == 1, player == 0 { shot("03-ready") }
                if round == 1, player == 1 {
                    tap("freeball")
                    XCTAssertTrue(app.staticTexts["What is it?"].waitForExistence(timeout: 12))
                    let box = app.textFields["guess"]
                    box.typeText("zzzz")
                    // A slow simulator can drop keys while its keyboard is still sliding in.
                    sleep(1)
                    if box.value as? String != "zzzz" { print("typing again, the box held \(box.value ?? "nothing")"); box.tap(); box.typeText("zzzz") }
                    XCTAssertEqual(box.value as? String, "zzzz")
                    shot("05-type"); app.buttons["Lock it in"].tap()
                    XCTAssertTrue(app.staticTexts["points"].waitForExistence(timeout: 5))
                    XCTAssertTrue(app.staticTexts["points"].label.hasPrefix("−")); shot("06-free-wrong")
                    app.buttons["Close enough, count it"].tap(); XCTAssertTrue(app.staticTexts["points"].label.hasPrefix("+"))
                } else {
                    tap("ready")
                    if round == 1 { XCTAssertTrue(app.buttons["right"].waitForExistence(timeout: 12)); shot("04-pick") }
                    // Player 1 wins the first two rounds, to earn the cut. Player 2 is always wrong.
                    tap(player == 2 || (round == 2 && player == 0) ? "choice" : "right")
                }
                if round == 3, player == 0 { shot("07-reveal"); app.buttons["Hear it from the top"].tap(); XCTAssertTrue(app.buttons["Stop the song"].waitForExistence(timeout: 5)) }
                tap("next")
            }
            if round < 3 {
                XCTAssertTrue(app.buttons["nextRound"].waitForExistence(timeout: 5)); shot("08-round\(round)")
                if round == 2 { tap("cut", wait: 5); shot("09-cut") }
                tap("nextRound")
            }
        }
        XCTAssertTrue(app.buttons["bracket"].waitForExistence(timeout: 5)); shot("10-standings"); tap("bracket")
        XCTAssertTrue(app.buttons["bothReady"].waitForExistence(timeout: 5)); shot("11-duel-ready"); tap("bothReady")
        tap("wrong0"); shot("12-duel"); tap("right1"); shot("13-duel-result"); tap("afterMatch")
        for _ in 0..<2 { tap("bothReady"); tap("right1"); tap("afterMatch") }
        XCTAssertTrue(app.staticTexts["champion"].waitForExistence(timeout: 5)); shot("14-champion")
        app.buttons["Play again"].tap(); XCTAssertTrue(app.buttons["ready"].waitForExistence(timeout: 5))
    }
}
