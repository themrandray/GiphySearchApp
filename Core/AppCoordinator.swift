import UIKit

final class AppCoordinator {
    private let navigationController: UINavigationController

    init(navigationController: UINavigationController) {
        self.navigationController = navigationController
    }

    func start() {
        let searchViewController = SearchViewController()
        searchViewController.coordinator = self
        navigationController.viewControllers = [searchViewController]
    }

    func showGifDetails(gifURL: String, title: String) {
        let detailViewController = GifDetailViewController(
            gifURL: gifURL,
            title: title
        )
        navigationController.pushViewController(detailViewController, animated: true)
    }
}
