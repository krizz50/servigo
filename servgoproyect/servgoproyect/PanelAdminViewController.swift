import UIKit
import CoreData

// ══════════════════════════════════════════════
// MARK: - Admin Tab Bar
// ══════════════════════════════════════════════
class AdminTabBarController: UITabBarController {
    override func viewDidLoad() {
        super.viewDidLoad()
        CoreDataManager.shared.seedIfNeeded()   // idempotente; no duplica datos
    }
}

// ══════════════════════════════════════════════
// MARK: - Panel Admin Principal
// ══════════════════════════════════════════════
class PanelAdminViewController: UIViewController {

    @IBOutlet weak var tablaProveedores: UITableView!

    // Stats labels (conectados en admin.storyboard via tags o IBOutlets)
    private var servicios: [CDServicio] = []
    private var usuarios:  [CDUsuario]  = []

    override func viewDidLoad() {
        super.viewDidLoad()
        tablaProveedores.dataSource = self
        tablaProveedores.delegate   = self
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reload()
    }

    private func reload() {
        servicios = CoreDataManager.shared.fetchServicios()
        usuarios  = CoreDataManager.shared.fetchAllUsers()
        tablaProveedores.reloadData()
        updateStats()
    }

    private func updateStats() {
        let activos = servicios.filter { $0.activo }.count
        // Find stat labels by tag (defined in storyboard: lbl-n1=1, lbl-n2=2, lbl-n3=3)
        if let l1 = view.viewWithTag(1) as? UILabel { l1.text = "\(usuarios.count)"  }
        if let l2 = view.viewWithTag(2) as? UILabel { l2.text = "\(activos)"          }
        if let l3 = view.viewWithTag(3) as? UILabel {
            let pendientes = servicios.filter { !$0.activo }.count
            l3.text = "\(pendientes)"
        }
    }

    // MARK: - Quick actions (storyboard buttons)
    @IBAction func verReportesTapped(_ sender: UIButton) {
        showInfo("📋 Reportes", "Total servicios: \(servicios.count)\nActivos: \(servicios.filter{$0.activo}.count)\nUsuarios: \(usuarios.count)")
    }

    @IBAction func moderacionTapped(_ sender: UIButton) {
        let vc = AdminServiciosViewController()
        navigationController?.pushViewController(vc, animated: true)
    }

    @IBAction func soporteTapped(_ sender: UIButton) {
        showInfo("💬 Soporte", "Canal de soporte ServiLocal\nWhatsApp: +51 999 000 001")
    }

    @IBAction func configurarTapped(_ sender: UIButton) {
        let vc = AdminConfigViewController()
        navigationController?.pushViewController(vc, animated: true)
    }

    @IBAction func cerrarSesionTapped(_ sender: Any) {
        let sheet = UIAlertController(title: "¿Cerrar sesión?", message: nil, preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: "Cerrar sesión", style: .destructive) { _ in
            UserDefaults.standard.removeObject(forKey: "userRole")
            SceneDelegate.switchRoot(storyboard: "Main")
        })
        sheet.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        present(sheet, animated: true)
    }

    private func showInfo(_ title: String, _ msg: String) {
        let a = UIAlertController(title: title, message: msg, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default))
        present(a, animated: true)
    }
}

// MARK: - TableView
extension PanelAdminViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tv: UITableView, numberOfRowsInSection s: Int) -> Int { servicios.count }

    func tableView(_ tv: UITableView, cellForRowAt ip: IndexPath) -> UITableViewCell {
        let cell = tv.dequeueReusableCell(withIdentifier: "CeldaAdmin", for: ip)
        let s = servicios[ip.row]
        // Tags defined in admin.storyboard prototype: 200=nombre, 201=subtitulo, 202=badge, 203=rating
        if let lNom  = cell.viewWithTag(200) as? UILabel { lNom.text  = s.proveedorNombre ?? "" }
        if let lSub  = cell.viewWithTag(201) as? UILabel { lSub.text  = "\(s.categoria ?? "") - \(s.distrito ?? "")" }
        if let lBadge = cell.viewWithTag(202) as? UILabel {
            lBadge.text      = s.activo ? "Activo" : "Pausado"
            lBadge.textColor = s.activo ? .systemGreen : .systemOrange
            if let badgeView = cell.viewWithTag(204) {
                badgeView.backgroundColor = s.activo
                    ? UIColor(red: 0.898, green: 0.98, blue: 0.918, alpha: 1)
                    : UIColor(red: 1, green: 0.95, blue: 0.88, alpha: 1)
            }
        }
        if let lRat  = cell.viewWithTag(203) as? UILabel {
            lRat.text = s.rating > 0 ? String(format: "⭐️ %.1f", s.rating) : "Sin rating"
        }
        if let lIcon = cell.viewWithTag(205) as? UILabel {
            let icons = ["Plomería":"🔧","Electricidad":"⚡️","Educación":"📚","Pintura":"🖌️",
                        "Tecnología":"💻","Hogar":"🏠","Transporte":"🚚","Diseño":"🎨"]
            lIcon.text = icons[s.categoria ?? ""] ?? "🔧"
        }
        return cell
    }

    func tableView(_ tv: UITableView, didSelectRowAt ip: IndexPath) {
        tv.deselectRow(at: ip, animated: true)
        let vc = AdminDetalleServicioViewController(servicio: servicios[ip.row])
        navigationController?.pushViewController(vc, animated: true)
    }

    func tableView(_ tv: UITableView, trailingSwipeActionsConfigurationForRowAt ip: IndexPath) -> UISwipeActionsConfiguration? {
        let s = servicios[ip.row]
        let label = s.activo ? "Pausar" : "Activar"
        let toggle = UIContextualAction(style: .normal, title: label) { [weak self] _, _, done in
            CoreDataManager.shared.toggleServicio(s)
            self?.reload()
            done(true)
        }
        toggle.backgroundColor = s.activo ? .systemOrange : .systemGreen
        let del = UIContextualAction(style: .destructive, title: "Eliminar") { [weak self] _, _, done in
            CoreDataManager.shared.deleteServicio(s)
            self?.reload()
            done(true)
        }
        return UISwipeActionsConfiguration(actions: [del, toggle])
    }
}

// ══════════════════════════════════════════════
// MARK: - Admin Servicios (gestión completa)
// ══════════════════════════════════════════════
class AdminServiciosViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private var servicios: [CDServicio] = []
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Gestión de Servicios"
        view.backgroundColor = .systemGroupedBackground
        setupTable()
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            systemItem: .add, primaryAction: UIAction { [weak self] _ in self?.agregarServicio() })
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        servicios = CoreDataManager.shared.fetchServicios()
        tableView.reloadData()
    }

    private func setupTable() {
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self
        tableView.delegate   = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    func tableView(_ tv: UITableView, numberOfRowsInSection s: Int) -> Int { servicios.count }

    func tableView(_ tv: UITableView, cellForRowAt ip: IndexPath) -> UITableViewCell {
        var cell = tv.dequeueReusableCell(withIdentifier: "cell", for: ip)
        cell = UITableViewCell(style: .subtitle, reuseIdentifier: "cell")
        let s = servicios[ip.row]
        cell.textLabel?.text       = s.titulo
        cell.detailTextLabel?.text = "\(s.categoria ?? "")  •  S/ \(String(format: "%.0f", s.precio))  •  \(s.activo ? "✅ Activo" : "⛔ Pausado")"
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    func tableView(_ tv: UITableView, didSelectRowAt ip: IndexPath) {
        tv.deselectRow(at: ip, animated: true)
        navigationController?.pushViewController(
            AdminDetalleServicioViewController(servicio: servicios[ip.row]), animated: true)
    }

    func tableView(_ tv: UITableView, trailingSwipeActionsConfigurationForRowAt ip: IndexPath) -> UISwipeActionsConfiguration? {
        let s = servicios[ip.row]
        let del = UIContextualAction(style: .destructive, title: "Eliminar") { [weak self] _, _, done in
            CoreDataManager.shared.deleteServicio(s)
            self?.servicios = CoreDataManager.shared.fetchServicios()
            tv.deleteRows(at: [ip], with: .automatic)
            done(true)
        }
        return UISwipeActionsConfiguration(actions: [del])
    }

    private func agregarServicio() {
        let a = UIAlertController(title: "Nuevo Servicio", message: nil, preferredStyle: .alert)
        a.addTextField { $0.placeholder = "Título" }
        a.addTextField { $0.placeholder = "Categoría (ej: Plomería)" }
        a.addTextField { $0.placeholder = "Distrito (ej: Miraflores)" }
        a.addTextField { $0.placeholder = "Precio S/"; $0.keyboardType = .decimalPad }
        a.addTextField { $0.placeholder = "Descripción" }
        a.addTextField { $0.placeholder = "Nombre del proveedor" }
        a.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        a.addAction(UIAlertAction(title: "Guardar", style: .default) { [weak self] _ in
            let f = a.textFields!
            guard let titulo = f[0].text, !titulo.isEmpty else { return }
            CoreDataManager.shared.addServicio(
                titulo: titulo, categoria: f[1].text ?? "",
                descripcion: f[4].text ?? "", precio: Double(f[3].text ?? "") ?? 0,
                distrito: f[2].text ?? "", proveedorNombre: f[5].text ?? "Admin")
            self?.viewWillAppear(true)
        })
        present(a, animated: true)
    }
}

// ══════════════════════════════════════════════
// MARK: - Admin Detalle Servicio
// ══════════════════════════════════════════════
class AdminDetalleServicioViewController: UIViewController {

    private let servicio: CDServicio

    init(servicio: CDServicio) { self.servicio = servicio; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = servicio.titulo
        view.backgroundColor = .systemGroupedBackground
        buildUI()
    }

    private func buildUI() {
        let stack = UIStackView()
        stack.axis = .vertical; stack.spacing = 16; stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
        ])

        let info: [(String, String)] = [
            ("📂 Categoría",    servicio.categoria ?? ""),
            ("📍 Distrito",     servicio.distrito ?? ""),
            ("💰 Precio",       "S/ \(String(format: "%.0f", servicio.precio))"),
            ("👤 Proveedor",    servicio.proveedorNombre ?? ""),
            ("⭐️ Rating",      servicio.rating > 0 ? String(format: "%.1f", servicio.rating) : "Sin rating"),
            ("📝 Descripción",  servicio.descripcion ?? ""),
            ("📅 Alta",         servicio.fechaAlta.map { DateFormatter.localizedString(from: $0, dateStyle: .medium, timeStyle: .none) } ?? ""),
        ]

        for (label, value) in info {
            let row = UIStackView()
            row.axis = .horizontal; row.spacing = 8
            let lbl = UILabel(); lbl.text = label; lbl.font = .systemFont(ofSize: 14, weight: .semibold)
            lbl.setContentHuggingPriority(.defaultHigh, for: .horizontal)
            let val = UILabel(); val.text = value; val.font = .systemFont(ofSize: 14)
            val.textColor = .secondaryLabel; val.numberOfLines = 0
            row.addArrangedSubview(lbl); row.addArrangedSubview(val)
            stack.addArrangedSubview(row)
        }

        // Toggle button
        let toggleBtn = UIButton(type: .system)
        toggleBtn.setTitle(servicio.activo ? "⏸ Pausar Servicio" : "▶ Activar Servicio", for: .normal)
        toggleBtn.backgroundColor = servicio.activo ? .systemOrange : .systemGreen
        toggleBtn.setTitleColor(.white, for: .normal)
        toggleBtn.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        toggleBtn.layer.cornerRadius = 12
        toggleBtn.heightAnchor.constraint(equalToConstant: 50).isActive = true
        toggleBtn.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            CoreDataManager.shared.toggleServicio(self.servicio)
            self.navigationController?.popViewController(animated: true)
        }, for: .touchUpInside)
        stack.addArrangedSubview(toggleBtn)

        // Delete button
        let delBtn = UIButton(type: .system)
        delBtn.setTitle("🗑 Eliminar Servicio", for: .normal)
        delBtn.backgroundColor = .systemRed; delBtn.setTitleColor(.white, for: .normal)
        delBtn.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        delBtn.layer.cornerRadius = 12
        delBtn.heightAnchor.constraint(equalToConstant: 50).isActive = true
        delBtn.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            let a = UIAlertController(title: "¿Eliminar?", message: nil, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "Eliminar", style: .destructive) { _ in
                CoreDataManager.shared.deleteServicio(self.servicio)
                self.navigationController?.popViewController(animated: true)
            })
            a.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
            self.present(a, animated: true)
        }, for: .touchUpInside)
        stack.addArrangedSubview(delBtn)
    }
}

// ══════════════════════════════════════════════
// MARK: - Admin Config
// ══════════════════════════════════════════════
class AdminConfigViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Configuración"
        view.backgroundColor = .systemGroupedBackground

        let stack = UIStackView()
        stack.axis = .vertical; stack.spacing = 20
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])

        let info = UILabel()
        info.text = "ServiLocal v1.1\nDesarrollado para LATAM\nXcode 26 · iOS 26 · CoreData\nIGV 18% · Reservas con control de disponibilidad"
        info.textAlignment = .center; info.numberOfLines = 0
        info.textColor = .secondaryLabel; info.font = .systemFont(ofSize: 14)
        stack.addArrangedSubview(info)

        let resetBtn = UIButton(type: .system)
        resetBtn.setTitle("🔄 Reiniciar datos demo", for: .normal)
        resetBtn.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        resetBtn.addAction(UIAction { [weak self] _ in
            // Re-seed
            CoreDataManager.shared.seedIfNeeded()
            self?.navigationController?.popViewController(animated: true)
        }, for: .touchUpInside)
        stack.addArrangedSubview(resetBtn)
    }
}
