//
// Copyright © 2026 Alexander Romanov
// MockSettingsService.swift
//

import Foundation
import OversizeServices

final class MockSettingsService: SettingsServiceProtocol {
    private struct Values {
        var notificationEnabled = true
        var soundsEnabled = true
        var vibrationEnabled = true
        var cloudKitEnabled = true
        var cloudKitCVVEnabled = true
        var healthKitEnabled = true
        var biometricEnabled = true
        var pinCodeEnabled = true
        var blurMinimizeEnabled = true
        var fastEnter = true
        var appLockTimeout: TimeInterval = 30
        var storedPINCode = "0000"
        var biometricChangeStates: [Bool] = []
    }

    private let values: LockedBox<Values> = .init(.init())

    var notificationEnabled: Bool {
        get { values.current.notificationEnabled }
        set { values.mutate { $0.notificationEnabled = newValue } }
    }

    var soundsEnabled: Bool {
        get { values.current.soundsEnabled }
        set { values.mutate { $0.soundsEnabled = newValue } }
    }

    var vibrationEnabled: Bool {
        get { values.current.vibrationEnabled }
        set { values.mutate { $0.vibrationEnabled = newValue } }
    }

    var cloudKitEnabled: Bool {
        get { values.current.cloudKitEnabled }
        set { values.mutate { $0.cloudKitEnabled = newValue } }
    }

    var cloudKitCVVEnabled: Bool {
        get { values.current.cloudKitCVVEnabled }
        set { values.mutate { $0.cloudKitCVVEnabled = newValue } }
    }

    var healthKitEnabled: Bool {
        get { values.current.healthKitEnabled }
        set { values.mutate { $0.healthKitEnabled = newValue } }
    }

    var biometricEnabled: Bool {
        get { values.current.biometricEnabled }
        set { values.mutate { $0.biometricEnabled = newValue } }
    }

    var pinCodeEnabled: Bool {
        get { values.current.pinCodeEnabled }
        set { values.mutate { $0.pinCodeEnabled = newValue } }
    }

    var blurMinimizeEnabled: Bool {
        get { values.current.blurMinimizeEnabled }
        set { values.mutate { $0.blurMinimizeEnabled = newValue } }
    }

    var fastEnter: Bool {
        get { values.current.fastEnter }
        set { values.mutate { $0.fastEnter = newValue } }
    }

    var appLockTimeout: TimeInterval {
        get { values.current.appLockTimeout }
        set { values.mutate { $0.appLockTimeout = newValue } }
    }

    var storedPINCode: String {
        values.current.storedPINCode
    }

    var biometricChangeStates: [Bool] {
        values.current.biometricChangeStates
    }

    func getPINCode() -> String {
        storedPINCode
    }

    func setPINCode(pin: String) {
        values.mutate { $0.storedPINCode = pin }
    }

    func updatePINCode(oldPIN: String, newPIN: String) async -> Bool {
        guard oldPIN == storedPINCode else { return false }
        setPINCode(pin: newPIN)
        return true
    }

    func isSetPinCode() -> Bool {
        !storedPINCode.isEmpty
    }

    func biometricChange(_ newState: Bool) async {
        values.mutate {
            $0.biometricChangeStates.append(newState)
            $0.biometricEnabled = newState
        }
    }
}
