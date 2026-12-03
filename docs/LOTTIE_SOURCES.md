# Lottie animations (lottie 3.5.1)

All three files are free LottieFiles community animations under the
**Lottie Simple License (FL 9.13.21)** — https://lottiefiles.com/page/license.
The license allows commercial use and modification; modified files stay under
the same license. Attribution is optional, and is listed here.

They are bundled in `assets/lottie/` (no network fetch). Colours were changed
at bundle time to HomiziColors values (orange `#F75620`, success `#16803C`,
ink `#172033`, line `#E5E7EB`, soft `#F7F8FA`, white). Played through
`HomiziLottie` (`lib/ui/kit/motion/homizi_lottie.dart`), which shows the old
static icon under `flutter test` and when reduced motion is on.

| Asset | Used on | Source | Creator | Recolour |
| --- | --- | --- | --- | --- |
| `homizi_success.json` | DemoSuccessScreen / DemoSuccessBody confirmations | https://lottiefiles.com/free-animation/success-checkmark-jN6a1IDXvg (JSON: https://assets-v2.lottiefiles.com/a/ad8cd255-aba0-4b8e-84fb-bafe8d473463/jN6a1IDXvg.json) | Pipzen Motion | green badge → logoOrange; check stays white; trimmed to end on the full badge (the original shrinks it away for looping) |
| `homizi_kyc_done.json` | KYC "You're verified" | https://lottiefiles.com/free-animation/process-success-EhFVqZgUPP (from https://assets-v2.lottiefiles.com/a/646201ea-1165-11ee-a6e7-7fcad71b6d31/orlMCUh0Cq.lottie) | Johnkutty KM | green → success; grey → line |
| `homizi_empty.json` | EmptyState (`lib/core/widgets/state_views.dart`) | https://lottiefiles.com/free-animation/empty-state-SQcssJDVFY (from https://assets-v2.lottiefiles.com/a/dd0d7b5c-1182-11ee-9c09-970315d2c8b3/2lUywYaHBD.lottie) | Chinmaya | dark → ink; blue-grey → line; greys/peach → soft; orange → logoOrange |

Downloaded 3 Dec 2026 (IST).
