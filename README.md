# 7 Up 7 Down RNG Analyzer

An Android-first, offline-first Flutter research app for recording and analyzing categorical outcomes from an online two-dice 7 Up 7 Down game.

## Current features
- Local SQLite history; no account, cloud, or paid API required.
- Manual UP / DOWN / Lucky 7 entry.
- Bulk paste import and CSV text export.
- Fair-dice baseline: DOWN 15/36, Lucky 7 6/36, UP 15/36.
- Frequencies, entropy, streaks, runs, transition counts and chi-square goodness-of-fit statistic.
- Bayesian-smoothed category estimates and first-order transition candidate.
- Chronological walk-forward scoring with top-pick accuracy and log loss.

## Run
```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

## Important scientific limits
The three labels are a lossy aggregation of two dice. They do not reveal individual dice, exact sums within a category, timestamps, the casino's algorithm, its seed, or its internal state. A statistical deviation is not proof of exploitable bias. A transition pattern found in a finite history may be random noise.

The displayed Bayesian and transition estimates are research candidates, not guaranteed next-round probabilities. Walk-forward results are retrospective and can be overfit; use a pre-registered untouched holdout and independent replication before claiming predictive value. No statistical test can certify or crack a secure casino RNG.

## Data
History is stored locally in SQLite on the device. CSV export is shown as selectable text so it can be copied into a file. Keep a separate backup before clearing app data or uninstalling.
