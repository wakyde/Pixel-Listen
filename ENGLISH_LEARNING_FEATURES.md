# Pixel Listen: Learner-Focused Feature Recommendations

> Scope: product recommendations from an English learner's perspective, grounded in the current repository. This document proposes changes; it does not claim they have been implemented or tested in the app.
>
> Companion document: [OPTIMIZATION_PLAN.md](./OPTIMIZATION_PLAN.md) covers engineering readiness, Windows support, authentication, synchronization, and quality. Its historical findings are not all current; use current source code when determining implementation status.

## 1. Main recommendation

Pixel Listen already offers many individual tools. Its strongest next step is a connected learning routine:

**Choose suitable material → listen without help → investigate a difficulty → practice recalling or saying it → revisit it later → check improvement on unfamiliar material.**

Prioritize three outcomes:

1. **Trustworthy feedback:** scores must reflect actual attempts, and unsupported assessments must be labeled honestly.
2. **A complete practice-and-review cycle:** difficult sentences should become usable practice items, not disappear when a screen closes.
3. **Less decision-making:** learners should know what to study next and be able to start quickly.

After the trust fixes, the highest-value initial bundle is guided listening, a persistent mistake notebook, and audio/context flashcards. A lightweight Today screen should connect these features. More AI panels and more import sources are lower priorities.

## 2. Existing capabilities and actual gaps

“Present” below means an implementation was found in source, not that its full runtime behavior was verified. “Gap” means missing or incomplete in the inspected workflows; it is not a claim about every platform or every possible execution path.

| Area | Present in source | Learner-facing gap |
|---|---|---|
| Listening | Media playback, speed control, previous/next sentence, AB loops and saved loop segments, playback history | Controls are available, but they do not form a guided practice session with explicit completion and review |
| Subtitles | English, native-language, bilingual, and hidden display modes; CEFR word coloring and collocation detection | Progressive help, personal vocabulary knowledge, and persistent subtitle correction need clearer workflows |
| Dictation | Sentence playback, typed answers, character differences, session report, AI mistake analysis, generated practice text | Mistakes live in screen state; generated sentences are displayed rather than delivered as complete audio exercises |
| Vocabulary and memory | Word/phrase/sentence favorites, AI lookup and examples, cloze generation, sentence memorization-worthiness estimates | Looking up or saving an item does not establish mastery; source context and recurring encounters need better preservation |
| Flashcards | SM-2 scheduling, flip-and-rate review, examples, source metadata, Anki import | The inspected review screen is text-oriented; audio-first recall, source replay, and manageable relearning deserve priority |
| Statistics | Flashcard totals, due count, daily reviews, streak, seven-day activity, difficult cards | There is already a statistics page; extend it toward cross-feature learning outcomes instead of adding another isolated chart page |
| AI assistance | Translation, grammar analysis, contextual tutor chat, error-pattern analysis | Existing assistance needs evidence-linked explanations and actions that lead back to practice |
| English songs | Lyrics, liaison annotations, recording, stored score results | Current scoring uses simulated text, not recognition of the learner's recording; it cannot establish pronunciation quality |
| Data continuity | Local database, backend endpoints, some feature-specific API calls | The shell initializes mock authentication; the shared synchronization service only logs. Reliable account-based, cross-device continuity is not complete |
| Home and reminders | Plugin launcher; flashcard notification service | No unified daily learning queue in the inspected home screen; notification configuration needs platform verification, especially Windows |

### Important distinctions

- **CEFR word labels are not a learner placement test or a complete material-difficulty rating.**
- **A sentence's memorization-worthiness score is not evidence that the learner remembers it.**
- **Speech-to-text agreement is not phoneme, stress, intonation, or rhythm assessment.**
- **Anki import already exists.** Export with audio would be an addition.
- **Some feature-specific server calls exist.** This is different from durable offline queuing, conflict handling, and complete synchronization.

## 3. Learner needs to design around

These are product-design hypotheses, not findings from user interviews. Start with independent learners using their own short audio/video material; validate the defaults with real users.

| Learner situation | Main difficulty | Most useful response |
|---|---|---|
| Beginner or returning learner | Material is overwhelming and preparation takes too long | Short starter clips, easy preview, optional hints, simple daily tasks |
| Intermediate learner | Can read a sentence but cannot recognize it in speech | Blind listening, exact sentence replay, connected-speech notes, targeted dictation |
| Learner who forgets vocabulary | Saves many words but cannot recall or use them | Source-linked audio cards, spaced retrieval, controlled new-card load |
| Learner who wants to speak | Understands input but cannot produce an answer | Record-and-compare shadowing, retelling, contextual role-play |
| Busy learner | Does not know what to do in a 10–20 minute session | Continue-learning entry, due reviews, one short focused task, optional reminders |
| Advanced learner | Needs nuance and transfer, not more isolated definitions | Register and collocation feedback, accents, unfamiliar-context recall, longer retelling |

## 4. Priority overview

Priority here is a **learner-value priority**, separate from the engineering phases in OPTIMIZATION_PLAN.md.

- **P0 — Trust and continuity:** address before presenting results as evidence of learning.
- **P1 — Core learning improvements:** the next product iteration after its required foundations.
- **P2 — Expansion:** valuable once the core cycle is reliable.
- **P3 — Defer:** weak near-term return or substantial scope expansion.

Size is a relative scope indicator, not a delivery estimate: **S** = focused existing flow; **M** = multiple screens and/or local persistence; **L** = cross-feature, audio, cloud, or platform work.

| ID | Recommendation | Type | Priority | Size | Why it matters / key dependency |
|---|---|---|---|---|---|
| F01 | Honest scoring and session summaries | Fix | P0 | S–M | False feedback undermines every later progress metric |
| F02 | Reliable local sessions and actionable recovery | Optimize | P0 | M | Learners must not lose answers or be blocked by an AI outage |
| F03 | Guided intensive listening | Optimize + add workflow | P1 | M | Turns existing controls into repeatable practice; depends on F01/F02 |
| F04 | Persistent mistake notebook and targeted retraining | Complete + extend | P1 | M | Converts mistakes into future practice; depends on saved attempts |
| F05 | Audio/context flashcards and review-load control | Optimize + add formats | P1 | M–L | Tests listening and recall, not only recognition of written text |
| F06 | Today screen and adjustable daily plan | Add | P1 | M | Connects due reviews, current material, and weak points |
| F07 | Personal vocabulary and phrase mastery | Optimize + add model | P1 | M | Replaces generic highlighting with learner-relevant help |
| F08 | Difficulty preview and starter material | Add | P1 | M | Reduces poor material choices and first-session friction |
| F09 | Subtitle correction and timing adjustment | Add to existing subtitles | P1 | M | Prevents faulty reference text or timing from damaging practice |
| F10 | Shadowing with real recording comparison | Add to listening; repair songs first | P2 | M–L | Builds spoken production; requires F01 and usable recording/audio handling |
| F11 | Contextual tutor, comprehension checks, and retelling | Extend existing AI | P2 | M | Moves from reading explanations to understanding and using language |
| F12 | Cross-feature progress and weekly guidance | Extend existing statistics | P2 | M | Makes improvement interpretable; requires F01 and persistent activity data |
| F13 | Backup, portable exports, and verified sync | Complete + add | P1 locally; P2 cloud/export | M–L | Protects accumulated learning; cloud work depends on identity/conflict handling |
| F14 | Focus, accessibility, reminders, and mobile audio use | Optimize + extend | P1 usability; P2 mobile | S–L | Removes repeated friction without expanding the core curriculum |

## 5. Detailed recommendations

### F01. Make scores and reports trustworthy

**Learner need:** “Tell me what I actually got right and what I should improve.”

Current evidence:

- The song recording flow calls `_generateSimulatedRecording`, randomly removing words from the reference, then scores and saves that text as the recognized result.
- Song scoring derives its pronunciation, rhythm, and liaison values from text matching and word counts, not acoustic evidence.
- Dictation compares characters at identical positions, so one missing character or word can misalign later comparisons.
- Its session summary uses all available sentences minus accumulated mistakes as the correct count; repeated failed submissions and unattempted sentences can distort the report.

Recommended behavior:

- Immediately suppress or clearly isolate simulated results as demo data; do not count legacy simulated scores in progress trends.
- Until genuine assessment exists, offer playback comparison and self-reflection. If actual ASR is added, call the result **transcript agreement**, not pronunciation quality.
- Align dictation at the word level and show insertion, omission, substitution, and spelling differences. Normalize case/spacing and make punctuation and contraction rules explicit.
- Persist first attempt, retries, hints, and answer reveal separately. Keep “not attempted” distinct from “incorrect.”
- Do not report grammatical equivalence as exact dictation correctness; these are different skills.

Acceptance examples:

- Omitting one word highlights one omission instead of marking the rest of the sentence wrong.
- Trying one of ten sentences does not report nine correct answers.
- Retrying one sentence three times cannot produce a negative correct count.
- Silence or denied microphone permission produces “no assessable recording,” never a fabricated score.

### F02. Preserve sessions and recover without interrupting learning

**Learner need:** “If I leave or something fails, I can continue where I stopped.”

- Save selected material, cue, mode, draft answer, completed attempts, speed, and hint/reveal state locally.
- Offer explicit Resume and Start over choices; ordinary replay should preserve the current draft.
- Distinguish missing file, unsupported media, network error, unavailable AI, and permission denial. Offer a relevant next action.
- Keep local playback, local subtitle aids, dictation comparison, and local reviews usable without AI. Do not imply that uncached AI features work offline.
- Relink moved media without deleting associated favorites, cards, or practice history.

**Acceptance:** close/reopen during an exercise without losing its draft; disconnect the backend and still complete a local practice-and-review session; relink a moved file and recover its source-linked exercises.

### F03. Guided intensive listening

**Learner need:** “Help me practice listening instead of continuously reading subtitles.”

Offer an optional sequence for a short selected clip:

1. Listen without subtitles and answer a simple gist question or self-check.
2. Replay a difficult sentence; allow slower playback and a configurable pause after it.
3. Reveal help progressively: keyword hint → English subtitle → translation/explanation.
4. Type the sentence or selected missing words.
5. Listen again at normal speed without subtitles; save only useful difficulties for review.

Reuse existing subtitle modes, speed controls, AB loops, and sentence navigation. Add bounded repeat counts and practice pauses rather than requiring repeated manual AB setup. A hint or answer reveal must be recorded and must not count as unaided success.

**Acceptance:** complete the sequence by keyboard; pause or skip any step; resume the same step after reopening; existing free-play mode remains available.

### F04. Persistent mistake notebook and targeted retraining

**Learner need:** “Yesterday's difficulties should become today's useful practice.”

- Save mistakes with original answer, typed answer, source identity, cue/time range, subtitle version, first-attempt score, retries, and hint usage.
- Group learner-confirmed issues such as unknown meaning, spelling, missed function word, connected speech, and losing sentence structure.
- Let AI suggest a cause, but do not infer “hearing problem” conclusively from typed text alone. Include “I knew it but mistyped.”
- Offer replay original sentence, retry later, create flashcard, and practice a similar sentence.
- Start with original audio. Generated sentences must have playable matched audio, hidden answers, submission, and feedback before being labeled dictation exercises; label synthesized audio explicitly.
- Maintain one difficulty item with an attempt history instead of creating a duplicate for every retry. Revisit at spaced intervals and allow dismissal or manual correction.

**Acceptance:** an error survives restart, can replay its source, appears in a later practice queue, and retains distinct first/retry results. An AI outage does not prevent saving or reviewing it.

### F05. Make flashcards test listening and usable recall

**Learner need:** “Recognizing a card is not the same as understanding or producing the expression.”

Extend existing cards with:

- **Audio → meaning/text:** play the source clip before revealing written content.
- **Context cloze:** recall a phrase within its original sentence.
- **Meaning/situation → expression:** produce the phrase instead of merely recognizing it.
- Source title, sentence, explanation, original audio range, and one-click return to context.
- Editable AI-generated content, duplicate detection, and preview before saving; do not automatically create a card for every highlighted word.
- New-card limit, bounded review sessions, same-session relearning for failed cards, suspend/retire, and undo-last-rating.

Keep SM-2 initially. A different scheduler is not a substitute for good cards, clear ratings, and manageable workload. Any later scheduler experiment needs preserved review history and an explicit migration strategy.

**Acceptance:** an audio card does not reveal its transcript prematurely; failed items can return later in the same session; repeated saving does not create unwanted duplicates; unavailable source audio has an honest fallback rather than silent failure.

### F06. A Today screen with an adjustable daily plan

**Learner need:** “I have fifteen minutes. What should I do?”

Place learning actions above the existing plugin launcher:

- Continue the last session.
- Review due cards, with a bounded session size and visible remaining backlog.
- Practice a few recurring difficulties.
- Start one short new clip when time remains.

Offer 5-, 15-, and 30-minute presets as editable starting points, not promised durations. The initial queue can be rule-based and local: due reviews first, selected difficult sentences second, then current/new material. Let learners skip, reorder, or choose free exploration.

**Acceptance:** returning learners can start useful practice in one action; a first-time learner gets a starter task; choosing a shorter plan does not delete or silently reschedule overdue work.

### F07. Personal vocabulary and phrase mastery

**Learner need:** “Highlight what I need, not everything that is theoretically difficult.”

- Keep CEFR labels as optional reference information; add personal states such as New, Learning, Familiar, and Retained.
- Track recognition, listening comprehension, and productive recall separately where evidence is available. Viewing a translation is exposure, not mastery.
- Pass the current sentence to word lookup so the displayed meaning matches the context; the current client lookup sends only the word.
- Preserve multiple source encounters and meanings for the same expression. Prefer phrases/collocations as useful study units when appropriate.
- Allow notes, pronunciation playback, dictionary-style definitions, and user corrections. Show which content comes from a dictionary, a local heuristic, or AI.
- Avoid treating proper names and domain terms as automatically advanced unknown vocabulary.

**Acceptance:** marking a word familiar changes future highlighting without deleting past review evidence; two meanings can retain separate examples; AI uncertainty remains visible and editable.

### F08. Help learners choose suitable material

**Learner need:** “Let me know whether this clip is a good use of my time.”

- Offer a skippable goal/interest setup and optional short calibration task. Do not present it as a certified CEFR assessment.
- Preview duration, estimated speech rate, sentence length, vocabulary coverage, and subtitle source/quality. Label estimates and missing data.
- Explain recommendations in plain language: “shorter sentences,” “several expressions you are reviewing,” or “faster speech than your recent clips.”
- Start with transparent local rules and learner-adjustable difficulty, not a complex recommendation model.
- Provide a small set of legally usable short starter clips with checked transcripts and clear attribution; user-owned material remains the main path.

**Acceptance:** a learner can start without importing a file, inspect why a clip was suggested, override the recommendation, and choose material without an AI connection if starter assets are local.

### F09. Subtitle correction and timing workbench

**Learner need:** “A wrong subtitle or badly cut sentence should not become my mistake.”

- Add per-media timing offset, local sentence-boundary adjustment, and preview playback.
- Allow correcting text, splitting/merging cues, and flagging uncertain AI-generated transcription.
- Keep the original subtitle and reversible edits. Assign a revision so old attempts remain interpretable after corrections.
- Let the learner exclude a faulty item from scoring and retry it against the corrected reference.
- Preserve clip/card references across edits through stable source identity and explicit remapping where a cue was split or removed.

**Acceptance:** corrections survive reopening and export; reset restores the original; changing reference text does not silently rewrite historical scores or point existing cards at unrelated audio.

### F10. Shadowing and spoken comparison

**Learner need:** “I want to say the sentence, then hear where I differ.”

Start with a useful non-scoring version:

- Listen → record → alternate original and own recording → retry/save.
- Use sentence duration plus adjustable preparation/ending time, with manual stop; do not use a universal three-second cutoff.
- Keep recording local by default; obtain informed consent before cloud upload and offer deletion.
- Add transcript agreement only after real ASR works. Display uncertain recognition and distinguish ASR failure from learner error.
- Reserve phoneme, stress, timing, and intonation feedback for a validated acoustic assessment capability. Avoid a single supposedly authoritative accent score.

Reuse suitable recording components from songs, but not its simulated scoring logic. Song pronunciation differs from ordinary speech; do not treat singing performance as general speaking proficiency.

**Acceptance:** a sentence longer than three seconds can be recorded fully; silent input is detected; originals and recordings can be compared offline; failed upload does not fabricate feedback.

### F11. Turn AI explanations into comprehension and output practice

**Learner need:** “Help me use what I heard, not just read another explanation.”

Extend the existing tutor rather than adding a second generic chatbot:

- Sentence actions: explain this meaning, explain connected speech, show a simpler paraphrase, ask a gist/detail question, or practice this expression.
- Reference the source sentence and distinguish quotation, interpretation, and generated example.
- Ask for a short typed retelling first; add spoken retelling after F10 is reliable.
- Offer brief role-play using a few selected expressions and feedback on meaning, grammar, naturalness, and appropriateness.
- Suggest at most a few actionable corrections per turn. Let the learner retry before seeing an example answer.
- Validate generated questions against the source and allow reporting ambiguity; accept defensible answers in comprehension mode, while retaining exact-reference rules in dictation mode.

**Acceptance:** a learner can go from a subtitle to one exercise and save its useful expression for review; an explanation failure leaves the original exercise usable; generated examples are not presented as quotations.

### F12. Cross-feature progress that measures learning

**Learner need:** “Am I understanding more, or only spending more time?”

Extend existing flashcard statistics with:

- Attempted sentences and first-attempt unaided dictation performance.
- Delayed recall, separated by exercise type and hint usage.
- Recurring difficulties and their later outcomes.
- Active practice time, clearly separated from passive playback and idle time.
- A weekly suggestion connected to an action, such as “practice these missed function words.”

Do not compare assisted beginner exercises with unassisted advanced clips as though they were equivalent. Show sample sizes and “not enough data” states. Include occasional unfamiliar-context checks so memorizing a clip is not mistaken for general improvement.

**Acceptance:** an empty history shows no invented proficiency score; failed attempts are included; first attempts and retries remain distinct; identical local events are not counted again after synchronization.

### F13. Protect and carry learning data

**Learner need:** “My accumulated learning should survive a new computer or a missing file.”

Recommended order:

1. **P1:** versioned local backup/restore for cards, favorites, attempts, settings, and source references; explain which media/recordings are included.
2. **P2:** portable vocabulary/card exports, then Anki export with optional audio clips. Existing Anki import must remain supported.
3. **P2:** real identity and reliable synchronization, including retries, deletions, conflict behavior, account isolation, and visible status.

Local file paths are not portable media identities. Distinguish synchronized learning metadata from optional transferred media; never advertise that a remote device can play a local-only file. Keep media uploads optional and respect licensing constraints when exporting clips.

**Acceptance:** restore to a fresh local profile without duplicate cards or lost review history; explain and relink missing media; offline edits synchronize without duplicate events; switching accounts does not expose another learner's data.

### F14. Focus, accessibility, and low-friction daily use

**Learner need:** “The tool should stay out of the way.”

Near-term improvements:

- A focus preset with a small set of primary actions; progressive disclosure for advanced AI and analysis panels.
- Adjustable subtitle font/line spacing, sufficient contrast, and labels beyond color alone for CEFR and feedback.
- Discoverable keyboard controls that do not steal normal text-editing keys; visible focus and accessible names.
- Opt-in reminders with time, quiet hours, correct current due count, and a direct route into review. Existing notification code needs platform-specific verification before claiming Windows support.
- Support a missed day without punitive messaging; consistency is useful feedback, not a reason to inflate learning scores.

Later, after target-device validation, add compact mobile review, background audio, lock-screen playback, and offline practice packs. These are platform features requiring device testing, not assumed consequences of using Flutter.

**Acceptance:** complete a short practice session without a mouse; read feedback without relying on color; disable reminders completely; unsupported platforms receive a clear in-app fallback.

## 6. Suggested product sequencing

This is an ordering of product outcomes, not a dated implementation commitment. Detailed technical design and estimates should follow selection of a release scope.

| Stage | Scope | Exit outcome |
|---|---|---|
| Trust baseline | F01; minimum F02; preserve existing playback/review behavior | Feedback reflects real attempts; local work is recoverable; simulated results are excluded |
| Core learner cycle | F03, F04, smallest useful F05; simple F06 entry; necessary F09 corrections; local backup from F13 | A learner can practice a clip, save a difficulty, close the app, and review it with source context later |
| Better fit and clarity | Expand F06/F07/F08/F09/F14; establish consistent activity records | Learners can choose suitable material and complete a manageable daily routine |
| Speaking and continuity | F10/F11/F12; verified cloud/export portion of F13; validated mobile portion of F14 | Learners can practice production and inspect reliable progress across sessions/devices |

If capacity is limited, do not start every P1 item at once. Complete the core learner cycle before broad personalization, mobile work, or more AI-generated content.

### Example fifteen-minute routine

An illustrative preset, adjustable to pace and backlog:

- **3 minutes:** review a bounded set of due audio/cloze cards.
- **7 minutes:** work through a short clip: blind listen, investigate, dictate, and listen again.
- **3 minutes:** retry previous difficulties; substitute record-and-compare once available.
- **2 minutes:** keep a few useful expressions and select the next task.

The user can stop at any point and resume. Completing the time budget is not itself a claim of mastery.

## 7. Validation and success measures

Establish a baseline before choosing numerical targets. These are proposed measurements, not existing telemetry or proven learning effects.

| Question | Measurement | Interpretation guardrail |
|---|---|---|
| Is it easier to start? | Time/actions from opening the app to the first meaningful exercise | Separate first-time setup from returning sessions |
| Does the learning cycle complete? | Sessions reaching practice → save/review → later retrieval | Count durable saved actions, not button taps |
| Does retention improve? | Unaided recall on scheduled later encounters, with sample size | Record the actual delay; do not hide missed reviews or hints |
| Is listening improving? | First-attempt performance and comprehension on comparable unseen clips | Control for difficulty, playback speed, subtitle help, and prior exposure |
| Is review manageable? | Due backlog, session completion, suspended cards, learner-reported burden | A smaller backlog achieved by deleting cards is not better retention |
| Is the app dependable? | Lost-draft incidents, failed source replay, restore results, visible recovery | Report failures as well as successes |
| Is AI worth its cost? | Useful exercise completions versus latency, errors, and optional usage cost | More requests or longer chat sessions are not learning outcomes |

Product evaluation should include a small, diverse learner pilot, including someone new to the app. Observe task completion and ask whether feedback is understandable and actionable. Aggregate only necessary data with consent; raw answers, transcripts, and recordings are sensitive learning data.

## 8. Shared requirements and boundaries

- Maintain a stable relationship between material, subtitle revision, sentence/time range, saved item, and practice attempt. A cue number or local path alone is insufficient across files/devices.
- Store attempts separately from summaries: first/retry, help used, answer revealed, exercise type, timestamps, and scoring version. Avoid pretending old history contains newly introduced fields.
- The current shared Drift schema does not contain a typing-attempt table, despite a backend typing-result model. Durable learner analytics needs a real local write path before dashboards or sync can depend on it.
- Keep local core learning independent of cloud AI. Show provider availability, cancellation/retry behavior, and optional usage limits for expensive generation.
- Use additive, tested migrations and verified backup/restore. Avoid exporting credentials with learning backups.
- Distinguish current code evidence, proposed behavior, and measured learning results in documentation and UI copy.
- No feature should promise a CEFR level, vocabulary size, pronunciation diagnosis, or learning gain without an appropriate validated basis.

## 9. Features to defer

| Idea | Why it is lower priority now | Revisit when |
|---|---|---|
| Social feeds, public rankings, competitive streaks | Adds moderation/privacy work without completing individual practice | Learners demonstrate demand for a specific accountable group workflow |
| More video/cloud-drive integrations | Does not fix what happens after importing material | Existing import success and core learning are dependable |
| Unlimited AI-generated cards/exercises | Risks noise, incorrect content, and overwhelming review load | Quality checks and personal review budgets work |
| Full phoneme/intonation scoring | High validation and integration cost; misleading scores are worse than no score | Real audio assessment is evaluated on representative recordings |
| Replacing SM-2 immediately | Existing schedule is not the main missing learner capability | Reliable review history supports a measured scheduler comparison |
| A full exam-prep, essay-writing, or general reading suite | Broadens the product beyond its strongest listening-centered workflow | User research shows a concrete adjacent need worth a separate scope |
| AI-generated plugin ecosystem | Primarily a platform capability, not a direct answer to a learner's daily problem | The core learning product is proven and extensibility has actual users |

## 10. Source evidence index

These links document the baseline used for recommendations; they are not a list of changes made by this document.

| Evidence | Source |
|---|---|
| Playback controls and AB loops | [control_bar.dart](./platform/plugins/english_listening/lib/widgets/player/control_bar.dart), [player_provider.dart](./platform/plugins/english_listening/lib/providers/player_provider.dart) |
| Subtitle modes and exercise models | [subtitle.dart](./platform/plugins/english_listening/lib/models/subtitle.dart) |
| Dictation session state, report calculation, generated-text display | [typing_screen.dart](./platform/plugins/english_listening/lib/screens/typing_screen.dart) |
| Position-based character scoring | [scoring.dart](./platform/plugins/english_listening/lib/utils/scoring.dart) |
| Existing AI endpoints used by the client | [ai_service.dart](./platform/plugins/english_listening/lib/services/ai_service.dart) |
| Favorites and memorization-worthiness state | [favorites_store.dart](./platform/plugins/english_listening/lib/providers/favorites_store.dart), [memorization_provider.dart](./platform/plugins/english_listening/lib/providers/memorization_provider.dart) |
| Flashcard review and existing statistics | [review_screen.dart](./platform/plugins/flashcards/lib/screens/review_screen.dart), [stats_screen.dart](./platform/plugins/flashcards/lib/screens/stats_screen.dart) |
| Anki import and reminder configuration | [anki_import_screen.dart](./platform/plugins/flashcards/lib/screens/anki_import_screen.dart), [notification_service.dart](./platform/plugins/flashcards/lib/services/notification_service.dart) |
| Simulated recording text and fixed recording duration | [songs/player_screen.dart](./platform/plugins/english_songs/lib/screens/player_screen.dart) |
| Text-derived song scores | [songs/scoring_service.dart](./platform/plugins/english_songs/lib/services/scoring_service.dart) |
| Local schema and logging-only shared sync | [shared_db/database.dart](./platform/shared/shared_db/lib/database.dart), [sync_service.dart](./platform/shared/shared_db/lib/sync_service.dart) |
| Plugin-only home and mock authentication initialization | [home_screen.dart](./platform/shell/lib/screens/home_screen.dart), [main.dart](./platform/shell/lib/main.dart) |

**Bottom line:** make existing feedback honest, connect listening to durable targeted review, and guide the next useful action. These changes offer more immediate learner value than adding another independent tool.
