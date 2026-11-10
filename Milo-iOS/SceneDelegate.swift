//
//  SceneDelegate.swift
//  oakOS-iOS
//
//  Created by Léo Durand on 06/07/2025.
//

import UIKit
import WidgetKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?


    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        // Use this method to optionally configure and attach the UIWindow `window` to the provided UIWindowScene `scene`.
        // If using a storyboard, the `window` property will automatically be initialized and attached to the scene.
        // This delegate does not imply the connecting scene or session are new (see `application:configurationForConnectingSceneSession` instead).
        guard let _ = (scene as? UIWindowScene) else { return }
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        // Called as the scene is being released by the system.
        // This occurs shortly after the scene enters the background, or when its session is discarded.
        // Release any resources associated with this scene that can be re-created the next time the scene connects.
        // The scene may re-connect later, as its session was not necessarily discarded (see `application:didDiscardSceneSessions` instead).
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        // La session ne se tient à jour que pendant que l'app est ouverte.
        if #available(iOS 27.0, *) { MiloNowPlayingBridge.startPump() }
        // Les boutons de volume règlent Milō tant que l'app est au premier plan.
        MiloVolumeButtons.shared.sceneDidBecomeActive(window: window)
    }

    func sceneWillResignActive(_ scene: UIScene) {
        // Centre de contrôle, Face ID, app quittée : les boutons reviennent à
        // l'iPhone, à son volume d'avant.
        MiloVolumeButtons.shared.sceneWillResignActive()
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        // Forcer une reconnexion immédiate au retour du background
        if let vc = window?.rootViewController as? ViewController {
            vc.handleReturnFromBackground()
        }
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        if #available(iOS 27.0, *) { MiloNowPlayingBridge.stopPump() }
        guard let vc = window?.rootViewController as? ViewController else { return }

        // Afficher l'overlay logo pour masquer le contenu dans l'app switcher
        // et éviter le flash d'erreur au retour
        vc.enterBackground()

        // Rafraîchir le widget pour que le volume soit à jour sur l'écran d'accueil.
        // Sauté au lancement à froid, où UIKit émet cet évènement avant même le
        // premier passage au premier plan : réveiller l'extension n'apprendrait rien.
        guard vc.hasCompletedFirstLoad else { return }
        WidgetCenter.shared.reloadAllTimelines()
    }


}

