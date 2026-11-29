import Flutter
import UIKit
import XCTest

class RunnerTests: XCTestCase {

  @MainActor
  func testLaunchCreatesFlutterScene() throws {
    let scene = try XCTUnwrap(
      UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .first { $0.delegate is FlutterSceneDelegate },
      "Launch must connect a window scene through FlutterSceneDelegate."
    )
    let controller = try XCTUnwrap(
      scene.windows.compactMap { $0.rootViewController as? FlutterViewController }.first,
      "The scene must load the Main storyboard's Flutter view controller."
    )
    XCTAssertNotNil(controller.engine, "Scene launch must initialize the Flutter engine.")
  }

}
