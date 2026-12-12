import Foundation
import Testing
@testable import Bum_a_Reel

struct AppLaunchTests {
    @Test func bundleIdentifierIsSet() {
        #expect(Bundle(for: AppDelegate.self).bundleIdentifier == "com.ibizabroker.bumareel")
    }
}
