# Voice capture feasibility (P7-T03)

Status: agent-approved (owner absent), review on return.
Date: 2026-11-09. Kind: desk study plus a dependency resolution check run on
the build box (`flutter pub add <name> --dry-run`). No microphone or device was
available, so recognition quality, latency and permission prompts are
unproven; the harness the plan asks for (`spikes/voice/`) was not built,
because it could only prove that a package compiles.

References: `01-SCREEN-INVENTORY.md` ST-12, `00-STAGE-A-DECISIONS.md` 2.1.2
item 2, `RM` section 4 (China: Google speech services are not reachable).

## Decision

**No speech recognition package is adopted in this build.** The capture flow,
its nine states, the permission states and the review-before-save form are
built behind an interface and tested with a fake engine. The shipped engine
reports "voice input is not available in this build" and the screen offers
"Type instead". Nothing is ever saved without the person confirming the text.

Why: a real engine is allowed only if a package resolves cleanly, has real
Windows and Android support and has **no cloud dependency**. Each candidate
fails at least one of those, or cannot be verified without a device and a
native build:

| Candidate | Resolves | Windows | Android | Cloud dependency | Verdict |
|---|---|---|---|---|---|
| `speech_to_text` 7.5.0 (+ `speech_to_text_windows` 1.0.1, BSD-3-Clause) | yes | yes, through the Windows speech API, which needs the privacy setting "Online speech recognition" on for most languages | yes, the platform `SpeechRecognizer`, which on stock phones is the Google app's service (its README: network based, one-minute limit, per-device quotas); `isRecognitionAvailable` is false without it, common without Google services | **yes**, by default | Rejected: cloud, and unusable in the stated China setting |
| `sherpa_onnx` 2.0.1 (Apache-2.0, offline ONNX models; Windows, Android and other federated implementations resolve) | yes | yes (`sherpa_onnx_windows`) | yes (arm64, armeabi, x86, x86_64) | no | Technically the right answer, **not adopted**: it needs a model of 70 to 200 MB bundled or downloaded from a host reachable in China, a model manager (progress, cancel, delete, storage-full), and a native build to prove any of it, none of which can be done or checked on this box. Recorded as the recommended path |
| Windows speech through own FFI or C++ | n/a | same online privacy setting | n/a | yes | Rejected |
| `record` 7.1.2 (microphone capture, 16 kHz PCM) | yes (Windows and Android implementations resolve) | yes; the MSIX package would need the `microphone` device capability | yes; runtime `RECORD_AUDIO` | no | Needed by the sherpa path, not used on its own |

## What the platforms require (for the day an engine is added)

- **Android:** `RECORD_AUDIO` as a runtime permission. States: not asked, denied
  once (ask again), denied permanently ("don't ask again": only the system
  settings page can undo it, so the screen offers a button that says so).
  Interruptions (an incoming call) must end `listening` and keep what was heard
  as a partial result.
- **Windows (MSIX):** the manifest must declare the `microphone` device
  capability, and the person can also switch the microphone off in Windows
  privacy settings; both look like "permission denied" to the app.
- **Privacy:** audio never leaves the device and is never stored. The review
  form shows only text. With an offline engine nothing is sent anywhere; this
  is why a cloud engine is rejected, not merely deprioritised.
- **Language:** follows the app language when the model supports it; otherwise
  the screen says which language is being heard.

## What is built (headless, proven by tests)

- `VoiceCaptureStateMachine` (pure Dart, `tf_domain`): the nine ST-12 states
  (idle, permissionRequest, listening, understanding, transcribing, review,
  noSpeech, permissionDenied, unavailable), every transition, cancel from any
  state, and the rule that **only `confirm` from review produces a result**.
- `VoiceEngine` interface with `UnavailableVoiceEngine` (shipped) and
  `FakeVoiceEngine` (tests): capabilities, permission query and request, a
  stream of events (level, partial text, final text, error).
- The transcript goes through the existing natural-language capture parser,
  shown as chips; the person edits the text before saving, or discards.

## Open items for the owner

- Decide whether voice capture on Android is worth an offline model of 70 to
  200 MB. If yes, the follow-up is a `sherpa_onnx` engine plus a model manager
  (a task of its own) and a device run of checklist section S2.
- Until then ST-12's "unavailable on this platform" state is what ships, on
  both platforms. This is the outcome `00` section 2.1.2 item 2 anticipates for
  Windows; for Android it is a gap against "Android required", recorded in
  `docs/handoff/DECISIONS.md`.
