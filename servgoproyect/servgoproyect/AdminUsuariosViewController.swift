import UIKit

class AdminUsuariosViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private var usuarios: [CDUsuario] = []
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Usuarios"
        view.backgroundColor = .systemGroupedBackground
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self; tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "u")
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        usuarios = CoreDataManager.shared.fetchAllUsers()
        tableView.reloadData()
    }

    func tableView(_ tv: UITableView, titleForHeaderInSection s: Int) -> String? {
        "Total: \(usuarios.count) usuarios"
    }
    func tableView(_ tv: UITableView, numberOfRowsInSection s: Int) -> Int { usuarios.count }

    func tableView(_ tv: UITableView, cellForRowAt ip: IndexPath) -> UITableViewCell {
        var cell = UITableViewCell(style: .subtitle, reuseIdentifier: "u")
        let u = usuarios[ip.row]
        cell.textLabel?.text = u.nombre
        cell.detailTextLabel?.text = "\(u.email ?? "")  •  \(u.rol ?? "")"
        cell.imageView?.image = UIImage(systemName: u.rol == "admin" ? "crown.fill" : "person.fill")
        cell.imageView?.tintColor = u.rol == "admin" ? .systemYellow : .systemBlue
        return cell
    }

    func tableView(_ tv: UITableView, trailingSwipeActionsConfigurationForRowAt ip: IndexPath) -> UISwipeActionsConfiguration? {
        let u = usuarios[ip.row]
        let del = UIContextualAction(style: .destructive, title: "Eliminar") { [weak self] _, _, done in
            CoreDataManager.shared.deleteUser(u)
            self?.usuarios = CoreDataManager.shared.fetchAllUsers()
            tv.deleteRows(at: [ip], with: .automatic)
            done(true)
        }
        return UISwipeActionsConfiguration(actions: [del])
    }
}
