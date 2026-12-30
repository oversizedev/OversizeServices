//
// Copyright © 2026 Alexander Romanov
// SettingsServiceTests.swift
//

import FactoryKit
import FactoryTesting
import Foundation
@testable import OversizeServices
import Testing

@Suite(.serialized)
final class SettingsServiceTests {
    private static let keys: [String] = [
        SettingsService.Keys.notificationsEnabled,
        SettingsService.Keys.soundsEnabled,
        SettingsService.Keys.vibrationEnabled,
        SettingsService.Keys.cloudKitEnabled,
        SettingsService.Keys.cloudKitCVVEnabled,
        SettingsService.Keys.healthKitEnabled,
        SettingsService.Keys.biometricEnabled,
        SettingsService.Keys.pinCodeEnabend,
        SettingsService.Keys.blurMinimizeEnabend,
        SettingsService.Keys.appLockTimeout,
        SettingsService.Keys.fastEnter,
    ]

    init() {
        StandardDefaults.remove(keys: Self.keys)
    }

    deinit {
        StandardDefaults.remove(keys: Self.keys)
    }

    @Test
    func defaultValues() async {
        let service = SettingsService()

        #expect(await service.notificationEnabled == false)
        #expect(await service.soundsEnabled == false)
        #expect(await service.vibrationEnabled)
        #expect(await service.cloudKitEnabled == false)
        #expect(await service.cloudKitCVVEnabled == false)
        #expect(await service.healthKitEnabled == false)
        #expect(await service.biometricEnabled == false)
        #expect(await service.pinCodeEnabled == false)
        #expect(await service.blurMinimizeEnabled == false)
        #expect(await service.fastEnter == false)
        #expect(await service.appLockTimeout == 60)
    }

    @Test
    func settingsPersistAcrossInstances() async {
        let service = SettingsService()
        await service.setNotificationEnabled(true)
        await service.setSoundsEnabled(true)
        await service.setVibrationEnabled(false)
        await service.setCloudKitEnabled(true)
        await service.setCloudKitCVVEnabled(true)
        await service.setHealthKitEnabled(true)
        await service.setPinCodeEnabled(true)
        await service.setBlurMinimizeEnabled(true)
        await service.setFastEnter(true)
        await service.setAppLockTimeout(120)

        let restored = SettingsService()

        #expect(await restored.notificationEnabled)
        #expect(await restored.soundsEnabled)
        #expect(await restored.vibrationEnabled == false)
        #expect(await restored.cloudKitEnabled)
        #expect(await restored.cloudKitCVVEnabled)
        #expect(await restored.healthKitEnabled)
        #expect(await restored.pinCodeEnabled)
        #expect(await restored.blurMinimizeEnabled)
        #expect(await restored.fastEnter)
        #expect(await restored.appLockTimeout == 120)
    }

    @Test(.container, arguments: [true, false])
    func biometricChangeStoresStateWhenAuthenticationSucceeds(newState: Bool) async {
        UserDefaults.standard.set(!newState, forKey: SettingsService.Keys.biometricEnabled)
        let biometricService = MockBiometricService(biometricType: .faceID, authenticationResult: true)
        Container.shared.biometricService.register { biometricService }

        let service = SettingsService()
        let isChanged = await service.biometricChange(newState)

        #expect(isChanged)
        #expect(await service.biometricEnabled == newState)
        #expect(biometricService.authenticatingReasons == ["Provide Face ID to \(newState ? "enable" : "disable")"])
    }

    @Test(.container)
    func biometricChangeKeepsStateWhenAuthenticationFails() async {
        let biometricService = MockBiometricService(biometricType: .touchID, authenticationResult: false)
        Container.shared.biometricService.register { biometricService }

        let service = SettingsService()
        let isChanged = await service.biometricChange(true)

        #expect(isChanged == false)
        #expect(await service.biometricEnabled == false)
        #expect(biometricService.authenticatingReasons == ["Provide Touch ID to enable"])
    }
}
