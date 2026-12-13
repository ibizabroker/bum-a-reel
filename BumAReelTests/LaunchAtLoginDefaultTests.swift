import Foundation
import ServiceManagement
import Testing
@testable import Bum_a_Reel

struct RegisterFailed: Error {}

final class FakeLoginItem: LoginItem {
    var status = SMAppService.Status.notRegistered
    var registrations = 0
    var fails = false

    func register() throws {
        registrations += 1
        if fails { throw RegisterFailed() }
        status = .enabled
    }
}

struct LaunchAtLoginDefaultTests {
    let defaults = UserDefaults(suiteName: "LaunchAtLoginDefaultTests-\(UUID())")!
    let item = FakeLoginItem()
    let installed = URL(filePath: "/Applications/Bum a Reel.app")

    private func launch(from url: URL? = nil) {
        LaunchAtLoginDefault(item: item, defaults: defaults, appURL: url ?? installed).apply()
    }

    @Test func firstLaunchTurnsItOn() {
        launch()
        #expect(item.status == .enabled)
        #expect(item.registrations == 1)
    }

    @Test func laterLaunchesDoNotRegisterAgain() {
        launch()
        launch()
        #expect(item.registrations == 1)
    }

    @Test func staysOffOnceTheUserTurnsItOff() {
        launch()
        item.status = .notRegistered
        launch()
        #expect(item.status == .notRegistered)
        #expect(item.registrations == 1)
    }

    @Test func aFailedRegistrationIsNotRetried() {
        item.fails = true
        launch()
        launch()
        #expect(item.status == .notRegistered)
        #expect(item.registrations == 1)
    }

    @Test func alreadyOnIsLeftAlone() {
        item.status = .enabled
        launch()
        #expect(item.registrations == 0)
    }

    @Test func aDevBuildNeverRegistersAndLeavesTheDefaultForTheInstalledApp() {
        launch(from: URL(filePath: "/Users/me/Library/Developer/Xcode/DerivedData/BumAReel/Build/Products/Debug/Bum a Reel.app"))
        #expect(item.registrations == 0)
        launch()
        #expect(item.registrations == 1)
    }
}
