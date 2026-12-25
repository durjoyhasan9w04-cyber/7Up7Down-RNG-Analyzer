# 7 Up 7 Down RNG Analyzer

An Android-first, offline-friendly Flutter research app for analyzing recorded outcomes from a two-dice 7 Up 7 Down game.

## Outcome definitions
- DOWN: totals 2–6 (15/36 = 41.67%)
- Lucky 7: total 7 (6/36 = 16.67%)
- UP: totals 8–12 (15/36 = 41.67%)

## Planned analysis
Frequency summaries, streaks, transition counts, entropy, runs, chi-square goodness-of-fit, CSV import/export, and synthetic RNG demonstrations.

## Scientific limitations
Historical patterns do not predict the next fair independent dice roll. UP/DOWN/7 labels are a lossy summary, not raw PRNG output; they cannot by themselves reveal a casino's algorithm, seed, or internal state. No casino cracking or guaranteed predictions are claimed. Synthetic RNG experiments are for controlled learning only.

## Stack
Flutter/Dart, local SQLite storage, offline-first operation, and automated tests.

## Run
Install Flutter, then run `flutter pub get`, `flutter analyze`, `flutter test`, and `flutter run`.
