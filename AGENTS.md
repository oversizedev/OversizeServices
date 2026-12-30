# Repository Guidelines

## Project Overview

OversizeServices is a Swift package (Swift tools 6.1) of service modules that wrap Apple frameworks for
Oversize apps. Minimum platforms: iOS 15.2, macOS 12.1, tvOS 15.2, watchOS 9. It is a public, shared
package: any change to a public declaration can break several apps.

## Project Structure

- `Sources/OversizeServices/` core module: settings, biometrics, Keychain, app state, `Info`,
  `FeatureFlags`, haptics.
- `Sources/Oversize<Name>Service/` one module per system framework: Calendar, Cloud, Contacts,
  FileManager, Health, Location, Notification, Store, Weather, Web.
- `<Module>/ServiceRegistering.swift` Factory registrations of the module. The core module keeps it in
  `Injection/`; `OversizeCloudService` has none because its service needs a container identifier.
- `<Module>/Model/` or `Models/` public value types; `<Module>/Extensions/` framework extensions.
- `Deprecated/` superseded APIs kept as shims; do not build on them.
- `Tests/<Module>Tests/` with `Mocks/` and `Support/`.

Only `OversizeStoreService` depends on another module of the package (`OversizeServices`). Typed errors
(`CalendarError`, `CloudError`, `HealthError`, …) and `Log` come from OversizeCore; add new errors there.

## Build and Test

- Do not run `swift build` or `xcodebuild` in this folder: it creates `.build` artifacts that break Xcode
  package resolution. Build through an app that uses the package, with its `make compile`.
- `Package.swift` uses local sibling packages when `~/Developer/Packages/OversizeCore` exists and remote
  versions otherwise. Check both dependency lists when changing a dependency.
- `swiftformat .` formats sources using `.swiftformat`; `.swiftlint.yml` holds the lint rules.

## CI and Releases

- `.github/workflows/ci.yml` runs on every push: it builds products for all platforms, then runs the tests
  on macOS. Add new products to its matrix. Cloud, Health, Weather and Web are not in the matrix yet.
- Work goes to `dev` through pull requests; `dev` is merged into `main`.
- A push to `main` creates a version tag. `#major`, `#minor` or `#patch` in the commit message selects the
  version part. A tag creates a GitHub release.

## Coding Style

- Swift 6 with strict concurrency, async/await and actors. Four-space indentation.
- No comments except `// MARK:` sections.
- New files start with the project header: copyright line, file name and creation date. No `+` in file names.
- Guard platform differences with `#if os(…)` or `#if canImport(…)`, and annotate newer APIs with
  `@available`. The registration carries the same guards as the service.

## Service Conventions

- A new service is a `public actor` with an empty `public init() {}` and private `@LazyInjected`
  dependencies. Use a `final class: NSObject, Sendable` without mutable state only for system delegates.
- Methods that can fail return `Result<Value, Error>` with typed errors from OversizeCore. Do not mix
  `Result` and `throws` in one service.
- Report an unsupported platform or a missing permission as a failure, never as success.
- Resume a continuation exactly once on every path, including when the framework object is unavailable.
- Settings are read-only properties with `set…` methods over `UserDefaults`; secrets go to `Keychain`.
- Add a protocol only when tests or another package replace the service.
- Do not add `@unchecked Sendable`, locks, `Task.detached`, or `@AppStorage` and `ObservableObject` in
  services.

`SettingsService`, `StoreProductsService` and `OversizeWeatherService` are good references. Some services
predate these rules: Calendar, Contacts, Health, Location and Biometric use `@unchecked Sendable`,
`AppStoreReviewService` and `AppStateService` use `@AppStorage`, and Cloud, Location and body mass methods
throw. Do not copy these patterns; convert a service only as a separate, agreed breaking change.

## Dependency Injection

- Register services as computed properties in `public extension Container`:
  `var weatherService: Factory<OversizeWeatherService> { self { OversizeWeatherService() } }`.
- The default scope creates a new instance and suits stateless services. Use `.cached` when the service
  holds state or the system keeps it weakly as a delegate. Do not use `.singleton`.
- Type the registration by protocol when the service has one.

## Testing

- Swift Testing with `FactoryTesting`. Isolate every test that touches the container with
  `@Test(.container)` or `@Suite(.container)`.
- Cover the success and failure of each operation. Do not call live system services or the network.
- Test files are named `<Type>Tests.swift`; mocks are named `Mock<Service>.swift`.

## Public API and Documentation

- Rename public API by adding the new name and keeping the old one as
  `@available(*, deprecated, renamed: "…")`.
- Never change `UserDefaults` or Keychain key strings, even misspelled ones: apps have stored data.
- Update `README.md` in the same change as the public API: the module table, the example and, for breaking
  changes, the migration section. Examples must compile.

## Commits and Pull Requests

- Short, imperative, capitalized English messages up to 100 characters, without prefixes such as `feat:`.
- Pull requests say in two or three sentences what changed and why, and list breaking changes.
