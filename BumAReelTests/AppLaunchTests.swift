import Foundation
import Testing
@testable import Bum_a_Reel

struct AppLaunchTests {
    private let info = Bundle(for: AppDelegate.self).infoDictionary ?? [:]

    @Test func bundleIdentifierIsSet() {
        #expect(Bundle(for: AppDelegate.self).bundleIdentifier == "com.ibizabroker.bumareel")
    }

    @Test func bothVersionKeysComeFromTheMarketingVersion() {
        let version = info["CFBundleShortVersionString"] as? String
        #expect(version != "1.0")
        #expect(info["CFBundleVersion"] as? String == version)
    }
}
