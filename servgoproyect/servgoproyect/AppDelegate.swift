import UIKit
import CoreData

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        setupAppearance()
        CoreDataManager.shared.seedIfNeeded()   // Garantiza datos para cualquier rol
        return true
    }

    func application(_ application: UIApplication,
                     configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    // MARK: - CoreData
    lazy var persistentContainer: NSPersistentContainer = {
        let container = NSPersistentContainer(name: "ServGoModel")
        container.loadPersistentStores { _, error in
            if let error { fatalError("CoreData: \(error)") }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        return container
    }()

    var context: NSManagedObjectContext { persistentContainer.viewContext }

    func saveContext() {
        let ctx = persistentContainer.viewContext
        guard ctx.hasChanges else { return }
        try? ctx.save()
    }

    static var shared: AppDelegate { UIApplication.shared.delegate as! AppDelegate }

    private func setupAppearance() {
        UINavigationBar.appearance().tintColor = .systemIndigo
        UITabBar.appearance().tintColor = .systemIndigo
    }
}
