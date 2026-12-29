//
// Copyright © 2023 Alexander Romanov
// LocalNotificationService.swift
//

import OversizeCore
import SwiftUI
@preconcurrency import UserNotifications

#if !os(tvOS)
public protocol LocalNotificationServiceProtocol: Sendable {
    func requestAuthorization() async throws
    func fetchCurrentSettings() async
    func schedule(localNotification: LocalNotification) async
    func scheduleNotification(id: UUID, title: String, body: String, timeInterval: Double, repeatNotification: Bool, scheduleType: LocalNotification.ScheduleType, dateComponents: DateComponents) async
    func fetchPendingIds() async -> [String]
    func removeRequest(withIdentifier identifier: String)
    func requestAccess() async -> Result<Bool, Error>
}

public final class LocalNotificationService: NSObject, @unchecked Sendable {
    let notificationCenter = UNUserNotificationCenter.current()
    private let lock = NSLock()
    private var storedIsGranted = false
    private var storedPendingRequests: [UNNotificationRequest] = []
    @AppStorage("SettingsStore.SilentNotificationSetting") var silentNotificationSetting: Bool = false

    override public init() {
        super.init()
        notificationCenter.delegate = self
    }

    var isGranted: Bool {
        get { lock.withLock { storedIsGranted } }
        set { lock.withLock { storedIsGranted = newValue } }
    }

    var pendingRequests: [UNNotificationRequest] {
        get { lock.withLock { storedPendingRequests } }
        set { lock.withLock { storedPendingRequests = newValue } }
    }
}

extension LocalNotificationService: LocalNotificationServiceProtocol {
    @MainActor
    public func requestAuthorization() async throws {
        try await notificationCenter.requestAuthorization(options: [.sound, .badge, .alert])
        await fetchCurrentSettings()
    }

    public func fetchCurrentSettings() async {
        let currentSettings = await notificationCenter.notificationSettings()
        isGranted = (currentSettings.authorizationStatus == .authorized)
    }

    public func requestAccess() async -> Result<Bool, Error> {
        let _ = try? await requestAuthorization()
        let currentSettings = await notificationCenter.notificationSettings()
        switch currentSettings.authorizationStatus {
        case .notDetermined:
            return .failure(NotificationError.permissionNotDetermined)
        case .denied:
            return .failure(NotificationError.accessDenied)
        case .authorized:
            return .success(true)
        case .provisional:
            return .failure(NotificationError.accessDenied)
        case .ephemeral:
            return .failure(NotificationError.accessDenied)
        @unknown default:
            return .failure(NotificationError.unknown(nil))
        }
    }

    @MainActor
    public func scheduleNotification(
        id: UUID = UUID(),
        title: String,
        body: String,
        timeInterval: Double = 5,
        repeatNotification: Bool = false,
        scheduleType: LocalNotification.ScheduleType,
        dateComponents: DateComponents = Calendar.current.dateComponents([.day, .minute, .second], from: Date.now),
    ) {
        Task {
            switch scheduleType {
            case .time:
                let localNotification = LocalNotification(
                    id: id,
                    title: title,
                    body: body,
                    timeInterval: timeInterval,
                    repeats: repeatNotification,
                )
                await schedule(localNotification: localNotification)
            case .calendar:
                let localNotification = LocalNotification(
                    id: id,
                    title: title,
                    body: body,
                    dateComponents: dateComponents,
                    repeats: repeatNotification,
                )
                await schedule(localNotification: localNotification)
            }
        }
    }

    @MainActor
    public func schedule(localNotification: LocalNotification) async {
        let content = UNMutableNotificationContent()
        content.title = localNotification.title
        content.body = localNotification.body
        content.categoryIdentifier = localNotification.categoryIdentifier

        if let subtitle = localNotification.subtitle {
            content.subtitle = subtitle
        }
        if let bundleImageName = localNotification.bundleImageName {
            if let url = Bundle.main.url(forResource: bundleImageName, withExtension: "") {
                if let attachment = try? UNNotificationAttachment(identifier: bundleImageName, url: url) {
                    content.attachments = [attachment]
                }
            }
        }
        if let userInfo = localNotification.userInfo {
            content.userInfo = userInfo
        }

        if !silentNotificationSetting {
            content.sound = .default
        }

        if localNotification.scheduleType == .time {
            guard let timeInterval = localNotification.timeInterval else { return }
            let trigger = UNTimeIntervalNotificationTrigger(
                timeInterval: timeInterval,
                repeats: localNotification.repeats,
            )
            let request = UNNotificationRequest(identifier: localNotification.id.uuidString, content: content, trigger: trigger)
            try? await notificationCenter.add(request)
        } else {
            guard let dateComponents = localNotification.dateComponents else { return }
            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: localNotification.repeats)
            let request = UNNotificationRequest(identifier: localNotification.id.uuidString, content: content, trigger: trigger)
            try? await notificationCenter.add(request)
        }
        await fetchPendingRequests()
    }

    public func fetchPendingRequests() async {
        pendingRequests = await notificationCenter.pendingNotificationRequests()
    }

    public func fetchPendingIds() async -> [String] {
        let requests = await notificationCenter.pendingNotificationRequests()
        pendingRequests = requests
        return requests.map(\.identifier)
    }

    public func removeRequest(withIdentifier identifier: String) {
        notificationCenter.removePendingNotificationRequests(withIdentifiers: [identifier])
        lock.withLock {
            storedPendingRequests.removeAll { $0.identifier == identifier }
        }
    }

    public func removeAllRequests(ignoreNotifications: [String] = []) {
        if ignoreNotifications.isEmpty {
            notificationCenter.removeAllPendingNotificationRequests()
            pendingRequests = []
        } else {
            for request in pendingRequests {
                if !(ignoreNotifications.contains(request.identifier)) {
                    removeRequest(withIdentifier: request.identifier)
                }
            }
        }
    }
}

extension LocalNotificationService: UNUserNotificationCenterDelegate {
    public func userNotificationCenter(
        _: UNUserNotificationCenter,
        willPresent _: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void,
    ) {
        Task { await fetchPendingRequests() }
        completionHandler(silentNotificationSetting ? [.banner] : [.sound, .banner])
    }

    public func userNotificationCenter(
        _: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void,
    ) {
        NotificationCenter.default.post(
            name: Notification.Name("Deeplink"),
            object: nil,
            userInfo: response.notification.request.content.userInfo,
        )
        completionHandler()
    }
}
#endif
