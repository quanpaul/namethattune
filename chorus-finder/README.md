# Finding where the chorus starts

Goal: a chorus time for each song, with a confidence that can be trusted, so Easy only uses songs marked Ready.

1. `fetch.py` looks up timed lyrics on lrclib.net. Lyrics are copyrighted: keep them on the working machine, never in this folder, the repo or the tracker.
2. `truth.py` and `ev.py` load songs whose sections were timed by hand (McGill Billboard and SALAMI, CC0; Harmonix, MIT). Clone `urinieto/harmonixset`, `corpusmusic/billboardcorpus` and `DDMAL/salami-data-public` into `data/struct/` first. `data/feat.csv` is the TidyTuesday Billboard `audio_features.csv`, used only for song lengths. CoCoPops (CC BY-NC) was used for an early test only. Don't ship anything from it.
3. `feat.py`, `train.py` and `train2.py` train the model and test it only on songs it has not seen. Always look at the 90% group in the test before trusting new scores.
4. `score2.py` scores every song in `rows.json` and writes `scored.json`. `tl.py` then `tracker.py` rebuild the tracker workbook in `out/`.
5. `export.py` writes the times the app uses, `ios/NameThatTune/Resources/choruses.json`.

`gsheet.py` builds the workbook behind the Google Sheet. `spot.json` lists the songs in the current spot check.

Statuses: Ready is 90% or more, Check 75 to 90%, Suspect under 75%, Missing means no timed lyrics.

Adding songs: add them to `rows.json`, update `hits.json` in the app to match, run fetch, score2, tl, tracker and export, then listen to 61 random new Ready songs. Two wrong or fewer passes (95% sure that at least 90% are right). Three or more fails: raise the bar and sample again.

Everything the scripts download goes in `data/`, which git ignores. Run them with `python3 -I`. Install numpy, scikit-learn and openpyxl.

Limits: a time only fits a recording of the listed length. The app checks Apple Music's length and plays from the start if it differs by more than 3 seconds. Test songs lean towards pop and the 1958 to 1991 charts; country, rock, metal and R&B had only 14 to 28 test songs each.
Rebuilding makes a new workbook. Copy "Your check" marks from the current tracker first.
