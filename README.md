# OversizeServices

[![Swift 6.1](https://img.shields.io/badge/Swift-6.1-orange.svg)](https://swift.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

Service modules for Apple platforms. Each module wraps one system framework behind a small async API and registers its services in a [Factory](https://github.com/hmlongco/Factory) container.

## Modules

| Module | Purpose | Factory registrations | Platforms |
|---|---|---|---|
| `OversizeServices` | Settings, biometrics, Keychain, app state, app info, feature flags, haptics | `settingsService`, `biometricService`, `appStateService` | All |
| `OversizeStoreService` | StoreKit products and purchases, App Store review prompts | `storeKitService`, `storeProductsService`, `appStoreReviewService` | All |
| `OversizeNotificationService` | Local notifications | `localNotificationService` | iOS, macOS, watchOS |
| `OversizeLocationService` | Current location, geocoding | `locationService` | All |
| `OversizeCalendarService` | EventKit events and calendars | `calendarService` | iOS, macOS, watchOS |
| `OversizeContactsService` | Contacts access | `contactsService` | iOS, macOS, watchOS |
| `OversizeHealthService` | Blood pressure, heart rate and body mass in HealthKit | `bloodPressureService`, `bodyMassService` | iOS, macOS 13+ |
| `OversizeFileManagerService` | Local and iCloud documents | `fileManagerService`, `cloudDocumentsService`, `fileManagerSyncService` | All |
| `OversizeCloudService` | CloudKit zones, sharing and participants | None, create it with a container identifier | All |
| `OversizeWebService` | Link previews: title, image, icon, theme color | `linkMetadataService` | iOS 16+, macOS 13+, tvOS 18+, watchOS |
| `OversizeWeatherService` | WeatherKit forecasts | `weatherService` | iOS 17+, macOS 14+, tvOS 17+, watchOS 10+ |

"All" means every platform listed in the requirements.

## Requirements

- iOS 15.2+, macOS 12.1+, tvOS 15.2+, watchOS 9.0+
- Swift 6.1+

## Installation

In Xcode, select **File → Add Package Dependencies** and enter `https://github.com/oversizedev/OversizeServices.git`, or add the package to `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/oversizedev/OversizeServices.git", .upToNextMajor(from: "2.0.0")),
]
```

Add only the products you need to your target:

```swift
.target(
    name: "MyApp",
    dependencies: [
        .product(name: "OversizeServices", package: "OversizeServices"),
        .product(name: "OversizeLocationService", package: "OversizeServices"),
    ]
)
```

`OversizeIntelligenceService` ships as a [separate package](https://github.com/oversizedev/OversizeIntelligenceService).

## Resolving services

Registrations are properties of Factory's `Container`. Import `FactoryKit` and either inject a service or resolve it directly:

```swift
import FactoryKit
import OversizeLocationService

@MainActor
final class PlacesViewModel {
    @Injected(\.locationService) private var locationService: LocationServiceProtocol

    func currentAddress() async throws -> String? {
        guard let coordinate = try await locationService.currentLocation() else { return nil }
        return try await locationService.fetchAddressFromLocation(coordinate).formattedAddress
    }
}

let locationService = Container.shared.locationService()
```

`localNotificationService` is cached, so every consumer gets the same instance. Every other registration returns a new instance on each resolution.

In tests, replace a service with `Container.shared.locationService.register { … }` and isolate the container with the `.container` trait from `FactoryTesting`.

## Services

### OversizeServices

#### Settings

`SettingsService` is an actor over `UserDefaults`; the PIN code is stored in the Keychain. Properties are read-only and every change is a method call.

```swift
import FactoryKit
import OversizeServices

let settingsService = Container.shared.settingsService()

if await !settingsService.soundsEnabled {
    await settingsService.setSoundsEnabled(true)
}

await settingsService.setPINCode(pin: "1234")
let isUpdated = await settingsService.updatePINCode(oldPIN: "1234", newPIN: "5678")
let isBiometricChanged = await settingsService.biometricChange(true)
```

`biometricChange(_:)` asks the user to authenticate and returns `false` when they do not. Face ID needs `NSFaceIDUsageDescription` in Info.plist.

#### Keychain

```swift
import OversizeServices

let keychain = Keychain(service: "com.example.app", accessibility: .whenUnlockedThisDeviceOnly)

try keychain.set("secret", forKey: "token")
let token = try keychain.string(forKey: "token")
try keychain.remove(forKey: "token")
```

`setObject(_:forKey:)` and `object(_:forKey:)` store `Codable` values. For a single optional string there is the `@SecureStorage("key")` property wrapper. `SecureStorageService` is deprecated.

#### App state

`AppStateService` is an `ObservableObject` that tracks launches and onboarding.

```swift
import FactoryKit
import OversizeServices

let appStateService = Container.shared.appStateService()

appStateService.appRun()
if !appStateService.isCompletedOnboarding {
    appStateService.completedOnboarding()
}
```

#### App info, feature flags and haptics

```swift
import OversizeServices

let version = Info.App.version
let reviewUrl = Info.App.appStoreReviewUrl
let supportEmail = Info.Developer.email

let isStoreEnabled = await FeatureFlags.app.storeKit
await TapticEngine.success.vibrate()
```

See [Configuration](#configuration) for the keys behind `Info` and `FeatureFlags`. Haptics play on iOS only.

### OversizeStoreService

`StoreProductsService` loads the app's product catalog. It uses the identifiers from Info.plist, or requests them from the Oversize API by App Store ID when none are configured. `StoreKitService` works with products and purchases directly.

```swift
import FactoryKit
import OversizeStoreService

let storeProductsService = Container.shared.storeProductsService()
let storeKitService = Container.shared.storeKitService()

switch await storeProductsService.fetchProducts() {
case let .success(products):
    if let product = products.autoRenewable.first {
        let purchase = try await storeKitService.purchase(product)
        print(purchase)
    }
    let status = await storeKitService.updateCustomerProductStatus(products: products)
    print(status)
case let .failure(error):
    print(error.localizedDescription)
}
```

`AppStoreReviewService` asks for a review at certain launch and action counts. The system prompt appears on iOS only.

```swift
import FactoryKit
import OversizeStoreService

let reviewService = Container.shared.appStoreReviewService()

await reviewService.launchEvent()
await reviewService.actionEvent()
```

Launch counts come from `AppStateService`, so call `appRun()` on every launch.

### OversizeNotificationService

```swift
import FactoryKit
import Foundation
import OversizeNotificationService

let notificationService = Container.shared.localNotificationService()

switch await notificationService.requestAccess() {
case .success:
    let notification = LocalNotification(
        id: UUID(),
        title: "Reminder",
        body: "Don't forget your appointment",
        timeInterval: 3600
    )
    await notificationService.schedule(localNotification: notification)
    let pendingIds = await notificationService.fetchPendingIds()
    print(pendingIds)
case let .failure(error):
    print(error.localizedDescription)
}
```

`LocalNotification` also accepts `dateComponents` or `date` for calendar triggers. When the user opens a notification, the service posts `Notification.Name("Deeplink")` with the notification's `userInfo`.

The service becomes the delegate of `UNUserNotificationCenter`, and the center keeps its delegate weakly. Resolve it at launch to receive every response.

### OversizeLocationService

```swift
import FactoryKit
import OversizeLocationService

let locationService = Container.shared.locationService()

if let coordinate = try await locationService.currentLocation() {
    let address = try await locationService.fetchAddressFromLocation(coordinate)
    print(address.formattedAddress)
}

let coordinate = try await locationService.fetchCoordinateFromAddress("1 Infinite Loop, Cupertino")
```

Resolve the service on the main actor: Core Location delivers its callbacks on the run loop of the thread that created the service.

`permissionsStatus()` and `systemPermissionsStatus()` also request permission when it has not been determined. Add `NSLocationWhenInUseUsageDescription` to Info.plist.

### OversizeCalendarService

```swift
import FactoryKit
import Foundation
import OversizeCalendarService

let calendarService = Container.shared.calendarService()

let calendars = await calendarService.fetchCalendars()
let events = await calendarService.fetchEvents(
    start: Date(),
    end: Date().addingTimeInterval(7 * 24 * 3600)
)

if #available(macOS 13.0, *) {
    let event = await calendarService.createEvent(
        title: "Team Meeting",
        startDate: Date(),
        endDate: Date().addingTimeInterval(3600),
        location: "Conference Room A",
        alarms: [.fiveMinutesBefore, .oneHourBefore],
        recurrenceRules: .everyWeek
    )
    print(event)
}
```

Each method requests the access it needs. `createEvent` and `deleteEvent` need macOS 13+ and do not change the calendar on watchOS. Calendars whose identifiers are passed in `filtredCalendarsIds` are excluded from the results.

Add `NSCalendarsFullAccessUsageDescription` and `NSCalendarsWriteOnlyAccessUsageDescription` to Info.plist, and `NSCalendarsUsageDescription` for systems before iOS 17 and macOS 14.

### OversizeContactsService

```swift
import Contacts
import FactoryKit
import OversizeContactsService

let contactsService = Container.shared.contactsService()

if case .success = await contactsService.requestAccess() {
    let contacts = await contactsService.fetchContacts(
        keysToFetch: [
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
        ],
        order: .givenName
    )
    print(contacts)
}
```

Add `NSContactsUsageDescription` to Info.plist.

### OversizeHealthService

```swift
import FactoryKit
import Foundation
import HealthKit
import OversizeHealthService

let bloodPressureService = Container.shared.bloodPressureService()

if case .success = await bloodPressureService.requestAuthorization() {
    let saved = await bloodPressureService.saveBloodPressure(
        systolic: 120,
        diastolic: 80,
        heartRate: 75,
        date: Date(),
        syncId: UUID(),
        syncVersion: 1
    )
    print(saved)

    let history: Result<[(UUID, Double, Double, Date)], Error> = await bloodPressureService.fetchBloodPressure(
        startDate: Date().addingTimeInterval(-30 * 24 * 3600)
    )
    print(history)
}

let bodyMassService = Container.shared.bodyMassService()

if case .success = await bodyMassService.requestAuthorization() {
    let sample = try await bodyMassService.saveBodyMass(date: Date(), bodyMass: 70, unit: .gramUnit(with: .kilo))
    print(sample)
}
```

Each service requests access only to its own data types, so call `requestAuthorization()` on every service you use.

`fetchBloodPressure` has two overloads that differ only in the result type, so annotate it: `(UUID, Double, Double, Date)` holds the sample identifier, systolic, diastolic and date, and `(UUID, UUID?, Double, Double, Date)` adds the sync identifier.

Enable the HealthKit capability and add `NSHealthShareUsageDescription` and `NSHealthUpdateUsageDescription` to Info.plist.

### OversizeFileManagerService

`FileManagerSyncService` stores a document locally or in iCloud, depending on `location`. `FileManagerService` and `CloudDocumentsService` work with one storage each.

```swift
import FactoryKit
import Foundation
import OversizeFileManagerService

func save(pickedURL: URL) async {
    let syncService = Container.shared.fileManagerSyncService()
    let location: FileLocation = if case .success = syncService.isICloudContainerAvailable() { .iCloud } else { .local }

    switch await syncService.saveDocument(fileURL: pickedURL, folder: "Documents", location: location) {
    case let .success(savedURL):
        print(savedURL)
    case let .failure(error):
        print(error.localizedDescription)
    }
}
```

Pass security-scoped URLs, such as those from a document picker. A document with the same name is replaced. iCloud needs the iCloud Documents capability.

### OversizeCloudService

```swift
import CloudKit
import OversizeCloudService

func share(records: [CKRecord]) async throws -> CKShare {
    let sharingService = CloudSharingService(containerIdentifier: "iCloud.com.example.app")
    let zone = try await sharingService.ensureZone(zoneName: "shared-list")
    let (share, _) = try await sharingService.createShare(
        zoneID: zone.zoneID,
        records: records,
        title: "Shopping list",
        publicPermission: .none
    )
    return share
}
```

The records must belong to the shared zone. The service also reads zone changes, subscribes to a zone and manages participants (`ShareParticipant`). Its methods throw instead of returning `Result`.

### OversizeWebService

```swift
import FactoryKit
import Foundation
import OversizeWebService

let linkMetadataService = Container.shared.linkMetadataService()

if let url = URL(string: "https://www.apple.com") {
    let metadata = await linkMetadataService.extractMetadata(from: url)
    print(metadata)
}
```

`extractMetadataWithThemeColor(from:)` also reads the page's `theme-color`. On watchOS the image and icon are always `nil`.

### OversizeWeatherService

```swift
import CoreLocation
import FactoryKit
import OversizeWeatherService

let weatherService = Container.shared.weatherService()
let cupertino = CLLocationCoordinate2D(latitude: 37.3349, longitude: -122.009)

switch await weatherService.fetchForecast(location: cupertino) {
case let .success(forecast):
    print(forecast.current.temperature, forecast.isUmbrellaNeeded)
case let .failure(error):
    print(error.localizedDescription)
}
```

Results use native WeatherKit types. Enable the WeatherKit capability and show the attribution Apple requires.

## Configuration

`Info`, `FeatureFlags` and `StoreConfiguration` read the app's Info.plist:

| Key | Type | Contents |
|---|---|---|
| `AppStoreId` | String | App Store ID of the app |
| `TelegramChatId` | String | Support chat |
| `Developer` | Dictionary | `Name`, `Email`, `WebsiteUrl` |
| `Company` | Dictionary | `WebsiteUrl`, `AppStoreId`, `Email`, `CdnUrl`, `Twitter`, `Dribbble`, `Instagram`, `Facebook`, `Telegram` |
| `FeatureFlags` | Dictionary | Booleans: `StoreKit`, `CloudKit`, `HealthKit`, `Notifications`, `Appearance`, `Vibration`, `Sounds`, `FaceID`, `Lookscreen`, `BlurMinimize` |
| `Store` | Dictionary | `ProductIdentifiers`, an array of product identifiers |

A missing key gives `nil`. `AppConfig.plist` in the app bundle is still read as a fallback.

## Migrating to 2.0

- `SettingsService` is an actor and `SettingsServiceProtocol` requires one. Read its properties with `await`.
- Settings are changed with methods: `settingsService.soundsEnabled = true` becomes `await settingsService.setSoundsEnabled(true)`.
- `SettingsService` is no longer an `ObservableObject`. A view that must follow a setting can use `@AppStorage` with a key from `SettingsService.Keys`.
- `biometricChange(_:)` returns whether the setting was changed.
- `LocalNotificationService.removeAllRequests(ignoreNotifications:)` is `async`.
- `LocalNotificationService` no longer has `fetchCurrentSettings()` and `fetchPendingRequests()`. Read the settings from `UNUserNotificationCenter.current().notificationSettings()`, because `requestAccess()` can show the system prompt, and use `fetchPendingIds()` for pending notifications.
- `localNotificationService` returns one shared instance.

## Dependencies

- [OversizeCore](https://github.com/oversizedev/OversizeCore): typed errors, logging and extensions
- [OversizeLocalizable](https://github.com/oversizedev/OversizeLocalizable): localization
- [OversizeNetwork](https://github.com/oversizedev/OversizeNetwork): Oversize API client, used by `OversizeStoreService`
- [Factory](https://github.com/hmlongco/Factory): dependency injection

## License

OversizeServices is released under the MIT license. See [LICENSE](LICENSE) for details.
