# CLAUDE.md

The iOS apps of Lumio, a multi-tenant cloud point of sale for retail and counter-service F&B in Indonesia. Written in Swift with SwiftUI. The backend is the `lumio-api` repository.

@CONTRIBUTING.md

## Fixed

- Two apps in one Xcode project, as on Android: an owner app and a cashier app. Decided by the iOS developer on 24 December 2026. The release they belong to is O1 in [docs/open-questions.md](docs/open-questions.md).
- The product decisions of the owner are the same for every Lumio client. They are in `CLAUDE.md` of `lumio-android`, "Fixed", and are not copied here.
- Light mode only, by the decision of the design owner for the Lumio apps on 19 December 2026.

## Defaults

Set with the project. The iOS developer can change them.

| | Owner | Cashier |
|---|---|---|
| Target and scheme | `LumioOwner` | `LumioCashier` |
| Name on the device | Lumio | Lumio Kasir |
| Bundle id | `com.app.lumio` | `com.app.lumio.cashier`, a placeholder (O2) |
| Device | iPhone | iPad |

- Swift 6 language mode, SwiftUI, iOS 17 and later.
- One device family per app. The App Store lets an app add a device later, but not drop one.
- No third-party libraries.

## Docs

The index is [docs/README.md](docs/README.md).

- [docs/architecture.md](docs/architecture.md): the targets, the folders inside an app and the import rules. Read it before adding a file, folder or module.
- [docs/open-questions.md](docs/open-questions.md): every point not decided yet. Open points live only there.

## API contract

The API is REST. Its contract is `openapi.json`, kept in the `lumio-api` repository and served at `GET /openapi.json`. Requests and models follow that file. When the app needs something the file does not describe, ask the owner for the API change instead of guessing.

## UI language

Indonesian. The writing rules are on the Get Started page of the [Lumio Design System](https://www.figma.com/design/1uZvrveIPF9qCKn9s6m3pY/Lumio-Design-System), under "Writing".

## Checks

Run from the repository root with Xcode 27.3 or later.

```
xcrun swift-format lint --strict --recursive --parallel .
xcodebuild -project Lumio.xcodeproj -scheme LumioOwner -destination 'generic/platform=iOS Simulator' build
xcodebuild -project Lumio.xcodeproj -scheme LumioCashier -destination 'generic/platform=iOS Simulator' build
xcodebuild test -project Lumio.xcodeproj -scheme LumioOwner -destination 'platform=iOS Simulator,name=iPhone 17'
(cd LumioKit && xcodebuild test -scheme LumioKit-Package -destination 'platform=iOS Simulator,name=iPhone 17')
```

`xcrun swift-format format --in-place --recursive --parallel .` fixes the format. The rules are in `.swift-format`.

CI (`.github/workflows/ci.yml`) runs the same commands on every pull request, and the release build of both apps without signing. When GitHub has no macOS runner for a job, `.github/workflows/rerun.yml` starts the job again, up to 5 attempts. It never starts a failed step again.

## Releases

Both are in `Lumio.xcodeproj/project.xcproj`: the version is `MARKETING_VERSION`, once per app, and the build number is `CURRENT_PROJECT_VERSION`, once for both apps. Signing, the tag format and the files of a GitHub Release are not set up yet.

The build number leads from a build to its pull request, as the version code does in `lumio-android`:

- Every pull request into `develop` raises `CURRENT_PROJECT_VERSION` by one and adds a line on top of the newest section of [CHANGELOG.md](CHANGELOG.md): the new build number and the exact title of the pull request.
- When another pull request is merged first, rebase, take the next number and move the line back to the top.
- An epic branch is never rebased. It takes the number and the line in the branch that merges `develop` into it.
- `MARKETING_VERSION` changes only in the version commit of a release. After a release, new lines go under `## Unreleased`, and the next version commit gives that section its version. It does not raise `CURRENT_PROJECT_VERSION`.

The job `pr-rules` (`.github/workflows/pr.yml`) checks the number, the line, the title, the issue id and the commit messages, and that no older line is lost. A pull request into an epic branch has no number and no line to check. In a back-merge it checks only the older lines. It does not run for release pull requests.

## Claude Code

- Always loaded: `.claude/rules/git-workflow.md`, `code-quality.md`, `subagents.md`.
- No path rules yet. A path rule is added when the code it governs exists.
- Agents: researcher, research-lead, implementer, designer, reviewer. When to use each is in `.claude/rules/subagents.md`.
- Skills: `/open-pr`, and `/release`, which only the owner's request starts.
