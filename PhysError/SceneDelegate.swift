//
//  SceneDelegate.swift
//  PhysError
//

import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate, UISplitViewControllerDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let window = self.window,
              let splitViewController = window.rootViewController as? UISplitViewController else { return }

        if !splitViewController.isCollapsed,
           let navigationController = splitViewController.viewControllers.last as? UINavigationController {
            navigationController.topViewController?.navigationItem.leftBarButtonItem = splitViewController.displayModeButtonItem
        }
        splitViewController.delegate = self

        if let appDelegate = UIApplication.shared.delegate as? AppDelegate,
           let masterNavigationController = splitViewController.viewControllers.first as? UINavigationController,
           let controller = masterNavigationController.topViewController as? MasterViewController {
            controller.managedObjectContext = appDelegate.persistentContainer.viewContext
        }
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        (UIApplication.shared.delegate as? AppDelegate)?.saveContext()
    }

    // MARK: - Split view

    func splitViewController(_ splitViewController: UISplitViewController, collapseSecondary secondaryViewController: UIViewController, onto primaryViewController: UIViewController) -> Bool {
        if let secondaryAsNavController = secondaryViewController as? UINavigationController,
           let topAsDetailController = secondaryAsNavController.topViewController as? DetailViewController,
           topAsDetailController.project == nil {
            return true
        }
        return false
    }
}
