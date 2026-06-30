import UIKit

class LoginViewController: UIViewController {

    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var passwordTextField: UITextField!
    @IBOutlet weak var loginButton: UIButton!

    override func viewDidLoad() {
        super.viewDidLoad()
        styleUI()
    }

    private func styleUI() {
        loginButton.layer.cornerRadius = 14
        loginButton.clipsToBounds = true
    }

    @IBAction func iniciarSesionPresionado(_ sender: UIButton) {
        let email    = emailTextField.text?.trimmingCharacters(in: .whitespaces) ?? ""
        let password = passwordTextField.text ?? ""

        guard !email.isEmpty, !password.isEmpty else {
            showAlert("Completa todos los campos.")
            return
        }

        // ── Credenciales demo ──────────────────────────
        // Admin: admin@servilocal.com / admin123
        // Cliente: cualquier correo válido con contraseña de 6+ caracteres
        // ──────────────────────────────────────────────
        if email == "admin@servilocal.com" && password == "admin123" {
            UserDefaults.standard.set("admin", forKey: "userRole")
            UserDefaults.standard.set("Administrador", forKey: "userName")
            UserDefaults.standard.set(email, forKey: "userEmail")
            // Save to CoreData
            CoreDataManager.shared.saveUser(nombre: "Administrador",
                                            email: email, rol: "admin")
            SceneDelegate.switchRoot(storyboard: "admin", identifier: "AdminTabBarVC")

        } else if password.count >= 6 {
            UserDefaults.standard.set("cliente", forKey: "userRole")
            let name = email.components(separatedBy: "@").first?.capitalized ?? "Usuario"
            UserDefaults.standard.set(name, forKey: "userName")
            UserDefaults.standard.set(email, forKey: "userEmail")
            CoreDataManager.shared.saveUser(nombre: name, email: email, rol: "cliente")
            SceneDelegate.switchRoot(storyboard: "cliente", identifier: "ClienteTabBarVC")

        } else {
            showAlert("Contraseña incorrecta o muy corta.")
        }
    }

    private func showAlert(_ msg: String) {
        let a = UIAlertController(title: "⚠️", message: msg, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default))
        present(a, animated: true)
    }
}
