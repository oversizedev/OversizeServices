//
// Copyright © 2022 Alexander Romanov
// SettingsService.swift
//

import FactoryKit
import Foundation
import OversizeCore

// MARK: SettingsServiceProtocol

public protocol SettingsServiceProtocol: Actor {
    var notificationEnabled: Bool { get }
    var soundsEnabled: Bool { get }
    var vibrationEnabled: Bool { get }
    var cloudKitEnabled: Bool { get }
    var cloudKitCVVEnabled: Bool { get }
    var healthKitEnabled: Bool { get }
    var pinCodeEnabled: Bool { get }
    var blurMinimizeEnabled: Bool { get }
    var fastEnter: Bool { get }
    var biometricEnabled: Bool { get }
    var appLockTimeout: TimeInterval { get }
    func setNotificationEnabled(_ isEnabled: Bool)
    func setSoundsEnabled(_ isEnabled: Bool)
    func setVibrationEnabled(_ isEnabled: Bool)
    func setCloudKitEnabled(_ isEnabled: Bool)
    func setCloudKitCVVEnabled(_ isEnabled: Bool)
    func setHealthKitEnabled(_ isEnabled: Bool)
    func setPinCodeEnabled(_ isEnabled: Bool)
    func setBlurMinimizeEnabled(_ isEnabled: Bool)
    func setFastEnter(_ isEnabled: Bool)
    func setAppLockTimeout(_ timeout: TimeInterval)
    func getPINCode() -> String
    func setPINCode(pin: String)
    func updatePINCode(oldPIN: String, newPIN: String) -> Bool
    func isSetPinCode() -> Bool
    @discardableResult
    func biometricChange(_ newState: Bool) async -> Bool
}

public actor SettingsService: SettingsServiceProtocol {
    @Injected(\.biometricService) private var biometricService: BiometricServiceProtocol
    @SecureStorage(Keys.pinCode) private var pinCode: String?
    private let defaults: UserDefaults = .standard

    public init() {}

    public enum Keys {
        // App
        public static let notificationsEnabled = "SettingsStore.notificationsEnabled"
        public static let soundsEnabled = "SettingsStore.soundsEnabled"
        public static let vibrationEnabled = "SettingsStore.vibrationEnabled"
        public static let cloudKitEnabled = "SettingsStore.cloudKitEnabled"
        public static let cloudKitCVVEnabled = "SettingsStore.cloudKitCVVEnabled"
        public static let healthKitEnabled = "SettingsStore.healthKitEnabled"

        // Security
        public static let biometricEnabled = "SettingsStore.biometricEnabled"
        public static let pinCodeEnabend = "SettingsStore.pinCodeEnabend"
        public static let pinCode = "SettingsStore.pinCode"
        public static let blurMinimizeEnabend = "SettingsStore.blurWhenMinimizeEnabend"
        public static let appLockTimeout = "SettingsStore.TimeToLock"
        public static let fastEnter = "SettingsStore.FastEnter"
    }

    private func bool(forKey key: String, default defaultValue: Bool) -> Bool {
        defaults.object(forKey: key) as? Bool ?? defaultValue
    }
}

// MARK: - Values

public extension SettingsService {
    var notificationEnabled: Bool {
        bool(forKey: Keys.notificationsEnabled, default: false)
    }

    var soundsEnabled: Bool {
        bool(forKey: Keys.soundsEnabled, default: false)
    }

    var vibrationEnabled: Bool {
        bool(forKey: Keys.vibrationEnabled, default: true)
    }

    var cloudKitEnabled: Bool {
        bool(forKey: Keys.cloudKitEnabled, default: false)
    }

    var cloudKitCVVEnabled: Bool {
        bool(forKey: Keys.cloudKitCVVEnabled, default: false)
    }

    var healthKitEnabled: Bool {
        bool(forKey: Keys.healthKitEnabled, default: false)
    }

    var pinCodeEnabled: Bool {
        bool(forKey: Keys.pinCodeEnabend, default: false)
    }

    var blurMinimizeEnabled: Bool {
        bool(forKey: Keys.blurMinimizeEnabend, default: false)
    }

    var fastEnter: Bool {
        bool(forKey: Keys.fastEnter, default: false)
    }

    var biometricEnabled: Bool {
        bool(forKey: Keys.biometricEnabled, default: false)
    }

    var appLockTimeout: TimeInterval {
        defaults.object(forKey: Keys.appLockTimeout) as? TimeInterval ?? 60
    }
}

// MARK: - Updates

public extension SettingsService {
    func setNotificationEnabled(_ isEnabled: Bool) {
        defaults.set(isEnabled, forKey: Keys.notificationsEnabled)
    }

    func setSoundsEnabled(_ isEnabled: Bool) {
        defaults.set(isEnabled, forKey: Keys.soundsEnabled)
    }

    func setVibrationEnabled(_ isEnabled: Bool) {
        defaults.set(isEnabled, forKey: Keys.vibrationEnabled)
    }

    func setCloudKitEnabled(_ isEnabled: Bool) {
        defaults.set(isEnabled, forKey: Keys.cloudKitEnabled)
    }

    func setCloudKitCVVEnabled(_ isEnabled: Bool) {
        defaults.set(isEnabled, forKey: Keys.cloudKitCVVEnabled)
    }

    func setHealthKitEnabled(_ isEnabled: Bool) {
        defaults.set(isEnabled, forKey: Keys.healthKitEnabled)
    }

    func setPinCodeEnabled(_ isEnabled: Bool) {
        defaults.set(isEnabled, forKey: Keys.pinCodeEnabend)
    }

    func setBlurMinimizeEnabled(_ isEnabled: Bool) {
        defaults.set(isEnabled, forKey: Keys.blurMinimizeEnabend)
    }

    func setFastEnter(_ isEnabled: Bool) {
        defaults.set(isEnabled, forKey: Keys.fastEnter)
    }

    func setAppLockTimeout(_ timeout: TimeInterval) {
        defaults.set(timeout, forKey: Keys.appLockTimeout)
    }
}

// MARK: - PIN Code

public extension SettingsService {
    func getPINCode() -> String {
        Log.notice("Get PIN Code")
        return pinCode ?? ""
    }

    func setPINCode(pin: String) {
        Log.notice("Set PIN Code")
        pinCode = pin
    }

    func updatePINCode(oldPIN: String, newPIN: String) -> Bool {
        Log.notice("Update PIN Code")
        guard oldPIN == getPINCode() else {
            Log.error("PIN Code Not updated")
            return false
        }
        pinCode = newPIN
        Log.info("PIN Code Updated")
        return true
    }

    func isSetPinCode() -> Bool {
        !getPINCode().isEmpty
    }
}

// MARK: - Biometric

public extension SettingsService {
    @discardableResult
    func biometricChange(_ newState: Bool) async -> Bool {
        Log.notice("Request biometric \(newState ? "enable" : "disable")")
        let reason = "Provide \(biometricService.biometricType.rawValue) to \(newState ? "enable" : "disable")"
        guard await biometricService.authenticating(reason: reason) else { return false }
        defaults.set(newState, forKey: Keys.biometricEnabled)
        Log.info("Biometric authentication \(newState ? "enabled" : "disabled")")
        return true
    }
}
