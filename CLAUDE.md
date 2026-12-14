# MyHomeApp — Claude Instructions

This file contains project-level instructions for Claude Code when working in this repo. Skim it before making changes.

## What this project is

A native iOS client for the MyHomeHub. Built with SwiftUI. The app is currently maintained by a single developer, but it's intended to grow — design choices should be **idiomatic SwiftUI that scales** as features, screens, and contributors are added.

Concretely:

- **Prefer well-maintained libraries over custom reimplementations of common UI/infra patterns** (toasts, popups, charts, image loading, keychain wrappers, etc.) — added via SPM. Custom code is for project-specific logic, not generic infrastructure. Pick libraries with active maintenance, a real user base, and a small API surface; avoid bringing in a framework when a 50-line helper would do.
- **Reach for native SwiftUI patterns first** (`@Observable`, `@Environment`, `NavigationStack`, `.task`, view modifiers). Don't invent a parallel system when SwiftUI already has one.
- **Design for the next contributor**, not just today's feature. Centralize cross-cutting concerns (auth state, error presentation, navigation root) so screens don't each reinvent them, but don't pre-build layers for a need you can't name.
- **Abstract on purpose, not by reflex.** An abstraction earns its place when it keeps the codebase clean and tidy — it removes real duplication, gives a cross-cutting concern one home, or there's a credible chance a coming feature will need the same seam. It does not earn its place just because a feature exists: no factory, wrapper, or protocol per simple screen or model. One hand-written composition root (`App/AppContainer.swift`) is the whole DI story — no DI framework, resolver, repository-over-service-over-data-source stacks, or custom reactive frameworks. Idiomatic SwiftUI is the bar; scalability comes from clean boundaries, not from layers.
- **Consistency beats a smaller diff.** Where this project already has a way of doing something (the `AppContainer` DI story, the loader/screen split, `FooRouter` destinations, `FooDraft` editors, the `FooError.text(for:)` error channels), follow it even when a local one-off would be less code. Look for the existing pattern before writing a new one; two ways to do the same thing cost more than one slightly heavier way done everywhere.

## Toolchain & targets

| Setting                          | Value                                             |
| -------------------------------- | ------------------------------------------------- |
| Xcode                            | 26.x (latest)                                     |
| Swift                            | 5.0                                               |
| iOS Deployment Target            | **26.0** (app target)                             |
| Devices                          | iPhone + iPad (universal, see `Info` orientations)|
| Concurrency                      | `async`/`await`, `@MainActor` explicit (see below)|
| UI                               | SwiftUI only (no UIKit screens unless required)   |
| Default actor isolation          | **nonisolated** (`SWIFT_DEFAULT_ACTOR_ISOLATION`) |

Use iOS 26 APIs freely — including the Observation framework (`@Observable`), `NavigationStack`,
`.scrollTargetBehavior` and anything newer. Nothing in the codebase needs a backwards-compatibility
`if #available` check any more; delete them rather than carrying them forward.

## Project structure

```
MyHomeApp/
├── App/                             # Composition root
│   ├── MyHomeApp.swift              #   @main — `AppContainer.live()` + `.inject(container)`
│   ├── AppContainer.swift           #   Owns stores (public) + services (private); builds every ViewModel
│   ├── AppContainerPreviewBuilder.swift  # `AppContainer.preview()...build()` — mock-backed container for #Preview
│   ├── View+AppContainer.swift      #   `.inject(_:)` puts the container and each store into the environment
│   └── RootView.swift               #   serverSetup / login / main, driven by store state
├── ContentView.swift                # Root TabView
├── Assets.xcassets/                 # Colors, images, app icon
├── Core/                            # One folder per domain (Auth, Devices, Scenarios, ServerConfig,
│   │                                #   Registration, Colors, Toast, Hub):
│   ├── Foo/FooService.swift         #   protocol
│   ├── Foo/HubFooService.swift      #   real impl over MyHomeAPIClient
│   ├── Foo/MockFooService.swift     #   in-memory impl for previews
│   ├── Foo/FooStore.swift           #   only when state outlives a screen (see Architecture)
│   ├── Foo/Models/                  #   wire models, errors, limits
│   └── Foo/Persistence/             #   protocol + UserDefaults/Keychain + InMemory impls
├── Shared/                          # Components/, Modifiers/, Extensions/
└── Screens/                         # Feature screens
    ├── Devices/                     #   FooView (loader), FooScreen, FooViewModel, FooRouter, FooDestinationView
    │   ├── List/                    #     list, rows, filters
    │   └── Entry/                   #     presented editor: FooSheet (loader), FooScreen, FooViewModel, FooDraft
    ├── Scenarios/                   #   same shape (+ Entry/Actions, Entry/Triggers)
    ├── Auth/  Registration/  ServerSetup/  Settings/

MyHomeAppTests/                      # Swift Testing unit tests
├── Mocks/                           # Stub services/persistence + `Foo.fixture()` builders
└── Core/  Screens/  Shared/         # Mirrors the app layout

MyHomeAppUITests/                    # XCUITest UI tests (XCTest — Swift Testing
                                     #   doesn't yet cover XCUIApplication,
                                     #   measure, or XCTAttachment)
```

Feature-folder layout. Each `Screens/Foo/` folder owns its loader view, screen, view model, router and
feature-local models; `List/` and `Entry/` split a list screen from its presented editor once the folder
grows. Cross-feature code goes in `Core/` or `Shared/`.

## Architecture

MVVM with SwiftUI, one composition root:

- **DI is `AppContainer` + `@Environment`, nothing else.** `AppContainer` (`@Observable @MainActor`) owns
  the stores as public `let`s and the services as `private let`s, and exposes one `buildFooViewModel(...)`
  per screen. `MyHomeApp` creates `AppContainer.live()`; `.inject(container)` puts the container and every
  store into the environment. Views read them with `@Environment(AppContainer.self)` /
  `@Environment(ToastStore.self)` only — no custom `EnvironmentValues` `@Entry` keys, no `.shared`
  singletons, no default *dependencies* on view-model inits (a default for a plain state seed —
  `selectedRoom: DeviceRoomFilter = .all` — is fine; a default service or store is not). Views never
  take a service. Previews build a
  mock-backed container: `FooView().inject(AppContainer.preview().withServers([...]).build())`.
- **Loader / Screen split.** `FooView` (or `FooSheet` for a presented editor) is the loader: it holds
  `@State private var viewModel: FooViewModel?`, builds it from the container in `.task` / `.onAppear`
  (guarded by `viewModel == nil`), shows a `ProgressView` until then, and is the only view that knows about
  the container. `FooScreen` takes a non-optional `@Bindable var viewModel: FooViewModel` and renders.
  `Screens/Devices/DevicesView.swift` → `DevicesScreen.swift` is the reference.
- **Views** (`struct: View`) are dumb. No business logic in `body`. No network calls from `body`. Trigger
  async work via `.task { }`.
- **ViewModels** are `@Observable` `@MainActor` classes that own screen state. Every dependency comes
  through `init`, with no defaults; only `AppContainer` (and tests, with stubs) construct them.
- **Services** are stateless: a `protocol` (`DeviceService`) + `HubDeviceService` for production +
  `MockDeviceService` for previews. Tests use `Stub*` types from `MyHomeAppTests/Mocks/`. To fetch a
  whole paginated hub list, send `all=true`: the hub then returns every match in a single page, and the
  service returns its plain items.
- **Stores** are `@Observable @MainActor` state that outlives a screen (`SessionStore`,
  `ServerConfigStore`, `RegistrationStore`, `SavedColorsStore`, `ToastStore`). A feature gets a store
  exactly when its state outlives a screen — not before. A store owns its service and persistence; a
  view model receives the store *or* that feature's service, never both.
- **Routers own destinations as values.** A screen with presentation gets `FooRouter` (`@Observable
  @MainActor`) holding `var destination: Destination?`, where `enum Destination: Identifiable, Hashable`
  carries ids / modes — never a constructed view model. `FooScreen` binds
  `.sheet(item: $router.destination)` to `FooDestinationView`, which maps the case to a `BarSheet`; the
  sheet builds its own view model from the container and reports back through `onChanged` / `onDeleted`
  closures. Routers also own push paths as values: a stack-based flow's router holds `var path: [Route]`
  (`enum Route: Hashable`) with one intent method per transition, the stack binds
  `NavigationStack(path: $router.path)`, and closures call those intents instead of editing the path —
  `Screens/Auth/AuthRouter.swift` is the reference.
- **Error channels.** Initial load failure → `state = .failed(message)`, rendered inline
  (`ContentUnavailableView`) and nowhere else. Refresh or in-place action failure → `toastStore.error(...)`,
  state untouched (and the optimistic write rolled back). Form save inside a sheet → an inline
  `errorMessage` on the editor view model. Messages come from the domain's `FooError.text(for:)`: `FooError`
  is a caseless enum conforming to `HubEntityError` (`Core/Hub/Models/HubEntityError.swift`) that declares
  only its own properties unique to that model (like `notFound` / `conflict`) and inherits `text(for:)` — never a copy of the `HubAPIError`
  switch. Anything that isn't a `HubAPIError` maps to `FooError.generic`. A domain whose service or persistence throws cases
  of its own (`AuthError`, `RegistrationError`, `ServerConfigError`) keeps them on that enum: its `text(for:)` renders those cases and hands every other
  error to a private nested `HubEntityError` conformer.
- **Models** are `struct`s. Use `Codable`/`Identifiable`/`Equatable`/`Hashable` as needed.
- **Editors use a draft model.** When a screen edits a wire model that is immutable, enum-shaped, or keyed by
  something that isn't a stable list identity, add a `FooDraft` next to the screen: flat, `var`-based, rows
  carry a `UUID`, with `init(foo:)` in and a `payload` out. `Screens/Scenarios/ScenarioDraft.swift` is the
  reference. Don't bend the wire model into a form model.
- **Wire vocabularies the hub owns stay open.** Fields whose values the hub can extend at will (e.g. a
  scenario's `group`, which the hub creates on demand) stay plain `String`s, not closed enums, so an
  unknown value can't fail decoding of a whole page. Closed enums are for vocabularies the app genuinely
  knows in full (`DeviceRoom`, `DeviceType`).
- **Mirror the hub's validation, never invent your own.** Where the client re-checks something the hub
  also checks — field lengths, a name pattern, the trigger logic grammar — the copy exists only to spare
  the user a round trip, so it must match the hub exactly and say where it came from
  (`Core/Scenarios/Models/ScenarioLimits.swift`, `ScenarioLogicExpression`). The hub source is the
  sibling `smarthome` repo; its Postman collection is `api/my-home-hub.postman_collection.json`.

The full conventions are in [.claude/guides/implementing.md](.claude/guides/implementing.md) and [.claude/agents/reviewer.md](.claude/agents/reviewer.md).

## Build & test

The scheme is **MyHomeApp**. Use the **iPhone 13 mini on iOS 26.5** simulator.

Two simulators share the name `iPhone 13 mini` (one per installed runtime), so **always pin `OS=26.5` in
the destination** — an unqualified `name=iPhone 13 mini` resolves to whichever xcodebuild picks first, and
the iOS 18.6 one can no longer run the app at all.

The scheme ships two test plans:

- **UnitTests** (default) — unit target only, code coverage off. This is the fast loop; use it for everything except an explicit pre-push/CI check.
- **AllTests** — unit + UI tests, coverage on. Only run this when the user explicitly asks for the UI tests.

```bash
# Build
xcodebuild build \
  -scheme MyHomeApp \
  -destination 'platform=iOS Simulator,name=iPhone 13 mini,OS=26.5'

# Run unit tests (fast — no UI tests, no coverage)
xcodebuild test \
  -scheme MyHomeApp \
  -destination 'platform=iOS Simulator,name=iPhone 13 mini,OS=26.5' \
  -testPlan UnitTests

# Run everything incl. UI tests (slow — only when explicitly asked)
xcodebuild test \
  -scheme MyHomeApp \
  -destination 'platform=iOS Simulator,name=iPhone 13 mini,OS=26.5' \
  -testPlan AllTests

# Lint (requires SwiftLint — see below)
swiftlint
```

Discover available simulators with `xcrun simctl list devices available`.

**Before reporting a task done that touched Swift code, you MUST run both of these and report the result:**

1. `xcodebuild build -scheme MyHomeApp -destination 'platform=iOS Simulator,name=iPhone 13 mini,OS=26.5'` — project must build
2. `swiftlint` from the repo root — must have no new errors; address any new warnings your changes introduced

Don't run tests after every change. Run the **UnitTests** plan when the user explicitly asks, or when you've edited files under `MyHomeAppTests/` and need to verify the tests you touched. Always scope to `-testPlan UnitTests` — never run the UI tests (`AllTests`) unless the user explicitly asks for them.

If `iPhone 13 mini` isn't available, check `xcrun simctl list devices available` and pick another iOS 26.x simulator. If you cannot run a step (sandbox / tool missing), say so explicitly — do not claim success.

## Linting

[SwiftLint](https://github.com/realm/SwiftLint) is configured via `.swiftlint.yml` at the repo root. An
SPM build-tool plugin runs it during every `xcodebuild build`, so the build already surfaces lint warnings
inline — but run `swiftlint` from the repo root as its own step anyway, so you see the full result rather
than whatever the build log happened to print (see Build & test — part of the mandatory pre-report checks).

This one is enforced, not just asked for: [.claude/hooks/swiftlint-gate.sh](.claude/hooks/swiftlint-gate.sh)
runs on the `Stop` hook (wired in [.claude/settings.json](.claude/settings.json)). If the working tree has
Swift changes and `swiftlint` reports an error, the turn is blocked and the errors come back to be fixed.
Warnings are reported but don't block, and a turn that touched no Swift files skips the check entirely.
There is no equivalent *hook* for the build — too slow for every turn — so that gate is still on you and
the pre-report rule above.

## Coding rules

The whole list, and the single home for it. The guides and agent file add role-specific workflow, not their own copy
of these rules — if you're about to restate one of them elsewhere, link here instead.

- `struct`/`enum` over `class`. `let` over `var`.
- No force unwraps (`!`) or force casts (`as!`) except for compile-time constants (`URL(string: "...")!`).
- No `print(...)` in production code — use `os.Logger`.
- **Default actor isolation is `nonisolated`.** Mark `@MainActor` explicitly on Views, ViewModels, and anything that mutates UI state. Plain value types (model enums/structs) need no annotation.
- No singletons or default *dependencies* in view-model inits — every dependency is injected; `AppContainer` is the only production caller. A default for a plain state seed is fine.
- Use the asset catalog for colors, through its generated symbols (`Assets.xcassets/Colors`: `.accentPrimary`,
  `.textSecondary`, `.backgroundTertiary`, `.danger`, …) — leading dot where a `ShapeStyle` or `Color` is
  expected (`.foregroundStyle(.textSecondary)`), `Color.backgroundPrimary` where a view is
  (`Color.backgroundPrimary.ignoresSafeArea()`). Never `Color("Name")`: its typo compiles and renders nothing,
  so `swiftlint` errors on it (`color_by_name` in `.swiftlint.yml`). Don't hardcode hex.
- A full-width primary action is `.buttonStyle(.primary)` (`.primary(isLoading:)` when it shows a spinner),
  dimmed through `.disabled(_:)` — don't hand-build its fill, frame, corners or `.white` text. A full-width
  card-coloured action (coloured text on `BackgroundSecondary`) is `.buttonStyle(.secondary(tint:))`, with
  `isLoading:` and `.disabled(_:)` the same way.
- One primary type per file; file name matches the type.
- **Comment the why, never the what.** Code says what it does; a comment exists only when a reader can't
  see *why* it was written that way — a hub quirk, a workaround, a non-obvious ordering constraint, a
  deliberate deviation from these rules. If the code is self-explanatory, leave it uncommented.
  - Keep it to one line where one line does it. No filler ("This function is responsible for…", "Note
    that…", "Simply"), no restating the signature, no step-by-step narration of the lines below.
  - No section banners (`// ===== Properties =====`), no `// MARK:` in production files unless the file is
    genuinely long and mixed, no commented-out code, no TODO without a reason.
  - `///` doc comments are not required just because something is `public` or non-private. Add one when the
    contract isn't obvious from the name and types (units, a value range, who owns the returned object,
    what throws) and skip it otherwise.
  - A shortcut with a known limit is the one thing that must be commented: `shortcut: <the limit>, <when to
    upgrade>`.
- Screen-level views get a `#Preview`. For small reusable components, add one only when the canvas would actually help iterate (e.g. multiple states shown side-by-side) — a lone capsule on a 6.7" canvas is noise.

## Test conventions

- **Unit tests use Swift Testing** (`import Testing`, `@Test`, `#expect`, `#require`). UI tests remain XCTest until Swift Testing covers `XCUIApplication`.
- Test suite types are `struct`s (not classes). Swift Testing creates a fresh instance per `@Test`, so put fixture setup in `init()` and use stored `let` properties — no `setUp`/`tearDown`.
- Test method names are `camelCase` with **no `test` prefix** (e.g. `loadGroupsDevicesByRoom`). The `@Test` attribute is what marks them as tests.
- Group related tests with `// MARK: -` dividers (e.g. `// MARK: - load() — grouping`). They show up in Xcode's jump bar and minimap.
- Use `#expect(a == b)` for assertions, `#expect(a == b, "message")` to attach context, and `try #require(...)` for **preconditions** the rest of the test depends on — unwrap optionals through `#require`, never through `?` chains or `?? default` inside an `#expect`. `#expect(optional?.x == y)` fails with a confusing boolean message when the optional is `nil`; `#expect(optional ?? sentinel == y)` can pass *vacuously* when `sentinel` happens to equal `y`. Both are silent ways for a broken test to feel fine.
- Use the fluent `Device.fixture()` builder for test devices, not raw `Device(...)` initializers. The builder lives in `MyHomeAppTests/Mocks/Device+Fixture.swift` and exposes semantic methods (`newDevice(...)`, `inRoom(_:)`, `asTuya(...)`, `asZigbee(...)`, `withControls(...)`, etc.).
- Mock service classes conforming to a `Sendable` protocol use `final class ... : Protocol, @unchecked Sendable`. Tests serialize their own access.
- Test suites that touch a `@MainActor` ViewModel are themselves `@MainActor` (annotate the `struct`). The ViewModel reference can stay `let` even when the test mutates its properties — it's a reference type.

## Before you change anything

Applies to every request that changes files, with or without `/work`.

1. **Understand the problem first.** Read the request and the code it touches, plus the hub's side (the
   sibling `smarthome` repo) when the wire is involved. For a bug, find the root cause before proposing a
   fix.
2. **Ask before building.** If anything would change *what* gets built or *how* a fix should behave — UX,
   scope, edge cases, which of two reasonable designs — ask, all questions together, each with a
   recommended answer, and wait for the reply. Don't ask what the code, the hub source or this file
   already answers, and don't invent questions when nothing is open: then just proceed.
   A question that only surfaces mid-work gets the same treatment: stop and ask, don't guess.
3. **Work in a worktree** — see below — unless the user says otherwise. Enter it only after the questions
   are settled, before the first edit.

### Worktrees

- Create it with the `EnterWorktree` tool and a short kebab-case name for the task. If the session is
  already in a worktree, stay in it. Read-only work (questions, reviews, investigation) needs none.
- **Skip the worktree** when the user says so ("work here", "no worktree"), or when the task is about
  changes that exist only in the current checkout: a worktree starts from a commit, so it doesn't contain
  uncommitted work. If the main checkout has uncommitted changes the task seems to depend on, ask.
- `.worktreeinclude` copies the gitignored `Local.xcconfig` across; without that file the project doesn't
  build. If it's missing in the worktree, copy it from the main checkout.
- Run builds, tests and `swiftlint` from the worktree root. The first build there is slow: DerivedData is
  keyed by project path.
- Subagents must work in the worktree, not the main checkout: give them its absolute path.
- Leave the worktree in place when done and report its path and branch. Never remove, merge or push it
  unless asked.

## Agent workflow

One agent plans, codes and tests in a single context; a separate `reviewer` subagent then looks with fresh
eyes. Don't split the first three across subagents unless the user asks: each handoff costs a cold start and
loses reasoning.

- `.claude/guides/` — role guides, read at the step they cover: [planning](.claude/guides/planning.md),
  [implementing](.claude/guides/implementing.md), [testing](.claude/guides/testing.md). They add
  role-specific detail; the rules themselves live in this file.
- `.claude/agents/reviewer.md` — the one subagent. Reports findings against project standards, fixes
  nothing. Runs once; again only when a Critical finding was fixed.

Slash commands live in `.claude/commands/`:

- `/work <description>` — a feature or bug end to end: gathers requirements and asks any open questions,
  triages into a trivial / small-fix / full lane, works in a worktree, then plans, codes, tests and (full
  lane) has it reviewed. Once the questions are answered it runs straight through. Never commits.
- `/test [scope]` — writes tests for code that already exists, then has them reviewed.

## Skills

`.claude/skills/` holds third-party skills vendored into this repo (MIT, committed so they can be read and
edited here):

- **swiftui-pro** — SwiftUI review: deprecated API, data flow, navigation, accessibility, resizability
- **swift-concurrency-pro** — async/await, actor isolation, cancellation review
- **swift-architecture-skill** — the MVVM playbook. Trimmed to MVVM: the other playbooks and the
  selection guide were deleted, since the architecture decision here is settled.

`ponytail` (the laziness / over-engineering pass) comes from the plugin enabled in
[.claude/settings.json](.claude/settings.json), not from this folder.

### Skill conflicts — resolved once, here

**This file wins on conflict.** The vendored skills are written for a generic project. These five
disagreements are known; apply the resolution and don't re-litigate them per agent, per review or per turn.
This section is the authority — the guides and agent file link here instead of keeping their own copies.

| The skill says | This project | Why |
| --- | --- | --- |
| iOS 27 / Xcode 27.1 / Swift 6.4 (swiftui-pro); Swift 6.2 strict concurrency (swift-concurrency-pro) | iOS 26.0 / Swift 5.0 language mode | Take their deprecation and data-flow findings; ignore version advice above iOS 26 and Swift 6-only constructs (typed throws, `~Copyable`, `sending`). |
| Add an `#available` check for a newer API | Never add one; delete any you find | The whole codebase builds against iOS 26.0. |
| `ObservableObject` / `@StateObject` / `@EnvironmentObject` are an option | Observation only | There is no legacy path at this deployment target. |
| "Don't introduce a third-party framework without asking" | *Prefer* a maintained SPM library for generic UI/infra | See Dependencies below. Still ask before a framework-sized dependency. |
| "Do not suggest `@unchecked Sendable`" | Test mocks use `final class Stub…: Protocol, @unchecked Sendable` | Deliberate: tests serialize their own access, and the alternative (an actor) would make every stub call `await`. Production code follows the skill — no `@unchecked Sendable` there. |

swift-architecture-skill will also offer to re-pick the architecture: it is settled (MVVM + `AppContainer` +
loader/screen split + routers). Don't run a fit check, a selection guide or a "Deep Refactor Mode".

## Dependencies

- **SPM only** — no CocoaPods or Carthage. Pin versions via `Package.resolved`.
- **Prefer existing libraries for common patterns** (toasts, popups, charts, image loading, keychain, etc.) over rolling your own. Choose libraries that are actively maintained, have a real user base, and have a small API surface.
- Reserve hand-rolled code for project-specific logic (services, models, screens, business rules). Don't reimplement generic UI infrastructure that a maintained package already solves well.

## Things to avoid

- Don't add comments that restate the code (`// Increment counter` above `counter += 1`) — see the comment rule under Coding rules.
- Don't create planning / decision docs unless explicitly asked.
- Don't add files to the Xcode project that should not be compiled (`README.md`, `.gitignore`, `.swiftlint.yml`, `LICENSE`). Either leave them out of the project entirely or add them with **all target memberships unchecked**.
- Don't refactor unrelated code while fixing a bug. Keep changes scoped to the request.

## Git

- Default branch: `main`
- Commit messages: short, imperative ("Add device pairing sheet", not "Added").
- Only commit when explicitly asked. This is backed by the permission rules in
  [.claude/settings.json](.claude/settings.json): only read-only git commands (`status`, `diff`, `log`,
  `show`, `blame`, …) are pre-approved, so `commit`, `push`, `reset`, `checkout` and `rebase` each need an
  explicit OK at the prompt.
