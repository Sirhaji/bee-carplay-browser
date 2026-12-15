import UIKit
import CarPlay

@available(iOS 15.0, *)
@objc(CarPlaySceneDelegate)
class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
    var interfaceController: CPInterfaceController?
    var carWindow: CPWindow?

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController,
        to window: CPWindow
    ) {
        self.interfaceController = interfaceController
        self.carWindow = window

        let browserVC = BeeWebViewController()
        window.rootViewController = browserVC
        window.makeKeyAndVisible()

        // Provide a root CarPlay template so CarPlay scene lifecycle stays active across iOS 15-27
        let openItem = CPListItem(text: "Bee Browser (YouTube)", detailText: "https://www.youtube.com")
        openItem.handler = { [weak browserVC] _, completion in
            browserVC?.loadHome()
            completion()
        }
        let section = CPListSection(items: [openItem])
        let listTemplate = CPListTemplate(title: "Bee", sections: [section])

        if #available(iOS 17.0, *) {
            interfaceController.setRootTemplate(listTemplate, animated: true, completion: nil)
        } else {
            interfaceController.setRootTemplate(listTemplate, animated: true)
        }
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnect interfaceController: CPInterfaceController,
        from window: CPWindow
    ) {
        self.interfaceController = nil
        self.carWindow?.rootViewController = nil
        self.carWindow = nil
    }
}
