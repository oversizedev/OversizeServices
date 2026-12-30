//
// Copyright © 2026 Alexander Romanov
// MockSettingsService.swift
//

import Foundation
import OversizeServices

actor MockSettingsService: SettingsServiceProtocol {
    private(set) var notificationEnabled = true
    private(set) var soundsEnabled = true
    private(set) var vibrationEnabled = true
    private(set) var cloudKitEnabled = true
    private(set) var cloudKitCVVEnabled = true
    private(set) var healthKitEnabled = true
    private(set) var pinCodeEnabled = true
    private(set) var blurMinimizeEnabled = true
    private(set) var fastEnter = true
    private(set) var biometricEnabled = true
    private(set) var appLockTimeout: TimeInterval = 30
    private(set) var storedPINCode = "0000"
    private(set) var biometricChangeStates: [Bool] = []

    func setNotificationEnabled(_ isEnabled: Bool) {
        notificationEnabled = isEnabled
    }

    func setSoundsEnabled(_ isEnabled: Bool) {
        soundsEnabled = isEnabled
    }

    func setVibrationEnabled(_ isEnabled: Bool) {
        vibrationEnabled = isEnabled
    }

    func setCloudKitEnabled(_ isEnabled: Bool) {
        cloudKitEnabled = isEnabled
    }

    func setCloudKitCVVEnabled(_ isEnabled: Bool) {
        cloudKitCVVEnabled = isEnabled
    }

    func setHealthKitEnabled(_ isEnabled: Bool) {
        healthKitEnabled = isEnabled
    }

    func setPinCodeEnabled(_ isEnabled: Bool) {
        pinCodeEnabled = isEnabled
    }

    func setBlurMinimizeEnabled(_ isEnabled: Bool) {
        blurMinimizeEnabled = isEnabled
    }

    func setFastEnter(_ isEnabled: Bool) {
        fastEnter = isEnabled
    }

    func setAppLockTimeout(_ timeout: TimeInterval) {
        appLockTimeout = timeout
    }

    func getPINCode() -> String {
        storedPINCode
    }

    func setPINCode(pin: String) {
        storedPINCode = pin
    }

    func updatePINCode(oldPIN: String, newPIN: String) -> Bool {
        guard oldPIN == storedPINCode else { return false }
        storedPINCode = newPIN
        return true
    }

    func isSetPinCode() -> Bool {
        !storedPINCode.isEmpty
    }

    func biometricChange(_ newState: Bool) async -> Bool {
        biometricChangeStates.append(newState)
        biometricEnabled = newState
        return true
    }
}
