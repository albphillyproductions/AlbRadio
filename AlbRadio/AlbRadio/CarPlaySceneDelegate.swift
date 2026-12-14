import UIKit
import CarPlay

/// CarPlay scene delegate. CarPlay shows the shared Now Playing template;
/// actual playback control comes from RadioPlayer's MPNowPlayingInfoCenter
/// and MPRemoteCommandCenter setup — there is no separate player here.
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {

    private var interfaceController: CPInterfaceController?

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = interfaceController
        interfaceController.setRootTemplate(CPNowPlayingTemplate.shared, animated: true, completion: nil)
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = nil
    }
}
