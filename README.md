# Name That Tune

A pass-the-phone party game. Hear a sliver of a song, name it fast, and trust nobody.

There are two versions: a native iPhone app in `ios/` (Apple Music plus built-in tunes) and the first web version in `web/`.

## Run it
Open `web/index.html` in a browser. Nothing to install. Run the rule tests with `node web/test.js`.

"Let Claude build the set" only appears when the page is opened as a Claude artifact.

## Rules
- Three rounds. Each player hears their own clip and picks from 6 look-alike titles. Points fall from 1,000 to 200 over 15 seconds.
- Difficulty sets which part of the song plays: Easy is the chorus, Medium the very start, Hard a random spot, Expert the ending. Press and hold a level to read about it. Death matches always start from the beginning.
- Free-ball: type the title instead. Close spelling counts. Right pays double the clock, wrong costs the clock. The clock runs over 30 seconds.
- Round 1 winner loses two wrong answers from their list for the rest of the rounds.
- Round 2 winner: if it is the same player, they may cut 0.1s from someone's clips. Otherwise they get the fewer-answers perk.
- Optional bracket: the bottom two play a death match (song from the start, until someone names it), and the survivor plays the leader, first to two.

## Files
- `web/engine.js`: rules, look-alike answers, spelling-tolerant matching. No screen or sound code.
- `web/songs.js`: 59 public domain melodies as note data.
- `web/synth.js`: plays them.
- `web/index.html`: the screens.

## iPhone app
SwiftUI, iOS 17 and later. `ios/project.yml` describes the project; run `xcodegen` in `ios/` on a Mac to make the Xcode project. GitHub Actions builds it and plays a full game in the simulator on every push. To put it on a phone, see `ios/TESTFLIGHT.md`. Each build also leaves an unsigned `NameThatTune.ipa` on its Actions page.

Chorus times live in `ios/NameThatTune/Resources/choruses.json`. `chorus-finder/README.md` explains how they are found, checked and updated when songs are added.
