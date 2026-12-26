# 7 Up 7 Down RNG Analyzer

An Android-first, offline-first Flutter research app for recording and analyzing categorical outcomes from an online two-dice 7 Up 7 Down game.

## Current features
- Local SQLite history; no account, cloud, or paid API required.
- Manual UP / DOWN / Lucky 7 entry.
- Bulk paste import and CSV text export.
- Fair-dice baseline: DOWN 15/36, Lucky 7 6/36, UP 15/36.
- Frequencies, entropy, streaks, runs, transition counts and chi-square goodness-of-fit statistic.
- Adaptive round-by-round ensemble using long-run Bayesian rates, the latest 30 outcomes, first-order transitions and repeated two-step contexts; expert weights are recalibrated from previous one-step-ahead log losses.
- Weak signals are shrunk toward fair-dice probabilities rather than amplified into confident-looking guesses.
- Each forecast is saved locally before the next round; recording the actual result scores that forecast and automatically creates the next one.
- Forecast hit rate, mean log loss and Brier score are tracked from actual saved forecasts.
- Chronological walk-forward scoring with a fair baseline that handles the UP/DOWN probability tie.

## Run
```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

## Important scientific limits
The three labels are a lossy aggregation of two dice. They do not reveal individual dice, exact sums within a category, timestamps, the casino's algorithm, its seed, or its internal state. A statistical deviation is not proof of exploitable bias. A transition pattern found in a finite history may be random noise.

The adaptive ensemble and displayed probabilities are research estimates, not guaranteed next-round probabilities. Its expert weights adapt to previous forecast log losses, but adaptation is not proof of a machine-learning edge or guaranteed improvement on every round. The app measures forecast performance as new outcomes are recorded; only sustained out-of-sample improvement over the fair baseline would be evidence of a useful signal. Walk-forward results are retrospective and can be overfit; use a pre-registered untouched holdout and independent replication before claiming predictive value. No statistical test can certify or crack a secure casino RNG.

## Data
History is stored locally in SQLite on the device. CSV export is shown as selectable text so it can be copied into a file. Keep a separate backup before clearing app data or uninstalling.
