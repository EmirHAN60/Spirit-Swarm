import SwiftUI

@main
struct SpiritSwarmApp: App {
    @StateObject private var model = GameModel()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            ZStack {
                GameView(model: model).ignoresSafeArea()
                // Menus and numbers stay inside the safe area, away from the notch and the home bar.
                HUDView(hud: model.hud, model: model)
                MenuView(model: model)
            }
            .background(Color(uiColor: Theme.night).ignoresSafeArea())
            .preferredColorScheme(.dark)
            .statusBarHidden()
            .persistentSystemOverlays(.hidden)
            .onChange(of: phase) { _, new in
                if new == .active { model.setAwake(true) }
                if new == .background || new == .inactive { model.setAwake(false) }
            }
            .task {
                guard !Self.isTesting else { return }
                model.startServices()
            }
        }
    }

    /// The tests bring their own services.
    private static var isTesting: Bool {
        #if DEBUG
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        #else
        false
        #endif
    }
}
