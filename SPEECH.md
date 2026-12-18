# SV+ demo investigation

The running source of audio was SV+. The separate UI process had the preview flag, which creates no watcher. Tests used disposable copies of the two versions' recognizers, reply trackers, queues and workers. No screen feed or demo recording was used. These are observations from one machine, not production telemetry.

## What can create the pause

SV+ and RC1 both confirm two equal OCR readings. Appending words after confirmation creates another job for the suffix. Neither pre-renders the next job. On the audio completion callback, the next job must still be current. Only then does synthesis start. A fresh scan **started after** synthesis must reconfirm visibility before a new AVAudioPlayer starts. Both wait 300 ms after each successful scan, so capture, recognition and scheduling add to that interval. They poll readiness every 15 ms for up to about one second. A timeout drops a job. The 1.5 s error backoff can also disrupt speech. No scan error is established in the demo.

RC1 isolates windows, filters controls and tracks exact continuous source lines. SV+ joins windows and matches substrings. If a line is rewritten in place just before playback, RC1 may invalidate the first job but still speak the suffix. RC1 enables playback rate adjustment. SV+ played at its normal rate. Both versions remove queued speech or continuations after erasure. Erasure alone does not call stop on an active clip. Pause, Stop, Quit, missing permission or a playback failure are different events.

## Reproducible input and results

Start with a twice-confirmed blank view. Supply a first line of “Settings” at t = 0. At the chosen reveal time append a second line, “control voice and speed”, and retain both. Tick the extracted queue and tracker every 300 ms. Use a virtual clock with 10 ms steps, title/suffix/combined render costs of 140/330/430 ms, title duration 560 ms and zero player overhead. At each tick update visibility first, enqueue committed replies, complete any ending player and dispatch if idle. Start only when the scan timestamp is strictly later than render completion. These fixed assumptions isolate job boundaries. They are not a fit to the demo.

| Second line first seen (ms) | Job starts (ms) | Virtual gap (ms) |
|---:|---|---:|
| 0 | 900 | One clip |
| 300 | 1200 | One clip |
| 600 | 600, 1500 | 340 |
| 900 | 600, 1800 | 640 |
| 1200 | 600, 2100 | 940 |
| 1800 | 600, 2700 | 1540 |
| 2100 | 600, 3000 | 1840 |
| 2400 | 600, 3300 | 2140 |
| 2700 | 600, 3600 | 2440 |

Both trackers gave these results on separate lines. The 32-character complete input fit a single 110-character chunk. A 144-character control produced two chunks. With reveal at 600 ms, clearing at 900 or 1200 ms left only the first start. At 600 ms, replacing the first line in place instead of appending a separate line caused RC1 to play only the suffix. A simulated extra observation for a short heading merged the 600 ms reveal into one clip beginning at 1500 ms, costing 900 ms to first sound. Prefetch alone without changing the fresh-scan rule saved no time at 600 or 900 ms in this particular simulation.

## Measured stages

- Each version recognized all nine synthetic bitmaps exactly (title, two lines, one joined line at 32, 48 and 60 px on a black 2880 × 1800 canvas). After the first observation, drawing plus OCR took 17–35 ms across the two versions. These trials omit ScreenCaptureKit and real animation.
- Cold worker startups took 704 ms for SV+ and 660 ms for RC1, including 350 and 328 ms of model load. No model reload was reported for 20 subsequent renders per worker. Five warm requests per variant gave median wall times of 149/426/523 ms for SV+ and 128/403/506 ms for RC1 (title/suffix/joined). A warm SV+ suffix took up to 1210 ms. Timing varied under load. These measurements include pipe overhead.
- In-memory PCM analysis used about 10 ms windows at a −40 dBFS RMS threshold. The longest internal quiet interval across ten joined clips was about 120 ms, and at most 90 ms across ten period-separated controls. Clip boundaries had up to 30 ms of quiet per edge. This does not measure perceived articulation.
- Three sequential muted playback pairs per implementation used actual worker data and an AVAudioPlayer delegate with an artificial 300 ms visibility clock. From first completion callback to second advancing player clock, gaps were 987/497/499 ms for SV+ and 615/706/440 ms for RC1 at 1×. The first callback came about 150–163 ms after the first advancing clock plus clip duration. Subsequent player starts took 38–67 ms. The first cold starts were much slower (749 and 466 ms). These separate trials do not time the physical audio device or include waiting for text to appear. Do not add all stage times blindly because intervals can overlap.

## Recommendation

Keep this change out of the voice-selection build pending a separate experiment. Give a short heading with no terminal punctuation one additional observation, then merge only stable, contiguous growth within the same window and a bounded deadline. Track what actually began playback so an invalidated prefix is not treated as spoken. For already playing speech, allow one cancellable look-ahead render when a suffix is stable. Preserve appearance, age, generation and post-render scan checks at handoff. Never play stale prefetched data or buffer across Pause. Late-arriving words cannot be spoken before they exist. A longer hold delays genuinely short replies and more speculative rendering costs power.

Audibly compare continuous and staged phrases at several reveal speeds, single-line rewrite, erasure before and during playback, long continuations, Pause, output device changes and busy-machine conditions. Measure timing alone with consent. The actual two-second interval and the cause of the first interruption remain unverified.

## 0.5 bundled runtime · isolated follow-up

Tests/Timing.swift exercises the current Replies and SpeechQueue with a virtual clock using the fixed costs above. The full phrase starts at 900 ms. Revealing the second line at 600 ms gives starts at 600 and 1500 ms, hence 340 ms of silence after a 560 ms title. Revealing it at 2100 ms yields starts at 600 and 3000 ms, a gap of 1840 ms. Erasing at 900 or 1200 ms suppresses the subsequent job. Skipping just the heading's second observation in the fixture combines the 600 ms reveal into one start at 1500 ms. It costs 900 ms to first audio. Erasure before that playback still prevents it. This comparison runs only in tests. The production polling, debounce, chunking and freshness logic is unchanged.

With a relocated 0.5 Python runtime and the existing pinned Ryan High pair, a new worker took 446 ms to return the warmup response including 148 ms of model load. Five warm requests per fixture gave the following results. PCM analysis uses approximately 10 ms blocks at −40 dBFS and excludes quiet edges.

| Synthetic fixture | Median wall / worker synthesis | Median audio length | Longest internal quiet |
| --- | ---: | ---: | ---: |
| Heading | 108 / 108 ms | 568 ms | 0 ms |
| Suffix | 315 / 315 ms | 1555 ms | 100 ms |
| Joined | 406 / 406 ms | 1950 ms | 110 ms |

An earlier bundled trial produced a maximum of 90 ms of internal quiet in the joined clips. Ryan timings and output lengths vary. The joined fixture consistently fit a single chunk. Incremental arrival can produce the reported scale of gap without long silence inside the synthesized phrase. The simulation cannot reconstruct the demo, measure actual OCR cadence, prove what was erased, or exclude output scheduling and device effects. No new audible or live test was run. Keep the freshness gates and compare the proposed hold by ear before changing defaults.
