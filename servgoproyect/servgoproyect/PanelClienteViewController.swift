import UIKit
import MapKit

// ══════════════════════════════════════════════
// MARK: - Panel Cliente Principal
// ══════════════════════════════════════════════
class PanelClienteViewController: UIViewController {

    @IBOutlet weak var saludoLabel: UILabel!
    @IBOutlet weak var tablaServiciosCercanos: UITableView!
    @IBOutlet weak var mapaServicios: MKMapView!
    @IBOutlet weak var buscarTextField: UITextField!

    private var todos:     [CDServicio] = []
    private var mostrados: [CDServicio] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        setupTable()
        setupMapa()
        setupBuscar()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        saludoLabel.text = "Hola, \(UserDefaults.standard.string(forKey: "userName") ?? "Usuario") 👋"
        reload()
    }

    // MARK: - Setup
    private func setupTable() {
        tablaServiciosCercanos.dataSource = self
        tablaServiciosCercanos.delegate   = self
    }

    private func setupMapa() {
        mapaServicios.layer.cornerRadius = 15
        // Center Lima
        let lima = CLLocationCoordinate2D(latitude: -12.0464, longitude: -77.0428)
        mapaServicios.setRegion(
            MKCoordinateRegion(center: lima, latitudinalMeters: 15000, longitudinalMeters: 15000),
            animated: false)
    }

    private func setupBuscar() {
        buscarTextField.addTarget(self, action: #selector(buscarChanged), for: .editingChanged)
        buscarTextField.delegate = self
    }

    // MARK: - Data
    private func reload(busqueda: String = "") {
        if busqueda.isEmpty {
            todos = CoreDataManager.shared.fetchServicios(activos: true)
        } else {
            todos = CoreDataManager.shared.fetchServicios(busqueda: busqueda)
        }
        mostrados = todos
        tablaServiciosCercanos.reloadData()
        pinMapaServicios()
    }

    @objc private func buscarChanged() {
        let q = buscarTextField.text ?? ""
        reload(busqueda: q)
    }

    // MARK: - Mapa pins
    private func pinMapaServicios() {
        mapaServicios.removeAnnotations(mapaServicios.annotations)
        let districtCoords: [String: (Double, Double)] = [
            "Miraflores": (-12.119, -77.029), "San Isidro": (-12.100, -77.037),
            "Surco":      (-12.130, -76.990), "La Molina":  (-12.075, -76.940),
            "Barranco":   (-12.150, -77.020), "Lince":      (-12.083, -77.035),
            "Chorrillos": (-12.170, -77.020), "San Borja":  (-12.100, -77.000),
        ]
        for (i, s) in mostrados.enumerated() {
            let base = districtCoords[s.distrito ?? ""] ?? (-12.046, -77.042)
            let pin  = MKPointAnnotation()
            let jit  = Double(i % 10) * 0.002
            pin.coordinate = CLLocationCoordinate2D(latitude: base.0 + jit, longitude: base.1 + jit)
            pin.title      = s.titulo
            pin.subtitle   = "S/ \(String(format: "%.0f", s.precio))"
            mapaServicios.addAnnotation(pin)
        }
    }
}

// MARK: - TableView
extension PanelClienteViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tv: UITableView, numberOfRowsInSection s: Int) -> Int { mostrados.count }

    func tableView(_ tv: UITableView, cellForRowAt ip: IndexPath) -> UITableViewCell {
        let cell = tv.dequeueReusableCell(withIdentifier: "CeldaProveedor", for: ip)
        let s = mostrados[ip.row]
        // Tags 100=nombre, 101=datos, 102=precio (defined in cliente.storyboard)
        if let lNom = cell.viewWithTag(100) as? UILabel {
            lNom.text = "\(s.proveedorNombre ?? "") — \(s.categoria ?? "")"
        }
        if let lDat = cell.viewWithTag(101) as? UILabel {
            let rating = s.rating > 0 ? String(format: "⭐️ %.1f", s.rating) : "Sin rating"
            lDat.text = "\(rating)  •  \(s.distrito ?? "")"
        }
        if let lPrc = cell.viewWithTag(102) as? UILabel {
            lPrc.text = "S/ \(String(format: "%.0f", s.precio))"
        }
        return cell
    }

    func tableView(_ tv: UITableView, didSelectRowAt ip: IndexPath) {
        tv.deselectRow(at: ip, animated: true)
        let vc = DetalleServicioViewController(servicio: mostrados[ip.row])
        navigationController?.pushViewController(vc, animated: true)
    }
}

// MARK: - TextField
extension PanelClienteViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ tf: UITextField) -> Bool { tf.resignFirstResponder(); return true }
}

// ══════════════════════════════════════════════
// MARK: - Detalle Servicio (Cliente)
// ══════════════════════════════════════════════
class DetalleServicioViewController: UIViewController {

    private let servicio: CDServicio

    init(servicio: CDServicio) { self.servicio = servicio; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = servicio.titulo
        view.backgroundColor = .systemBackground
        buildUI()
    }

    private func buildUI() {
        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)

        let stack = UIStackView()
        stack.axis = .vertical; stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)

        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            stack.topAnchor.constraint(equalTo: scroll.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -20),
            stack.widthAnchor.constraint(equalTo: scroll.widthAnchor, constant: -40),
        ])

        // Info card
        let card = makeCard()
        let cardStack = UIStackView(); cardStack.axis = .vertical; cardStack.spacing = 10
        cardStack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(cardStack)
        NSLayoutConstraint.activate([
            cardStack.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            cardStack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            cardStack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            cardStack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),
        ])

        let info: [(String, String)] = [
            ("📂", servicio.categoria ?? ""),
            ("📍", servicio.distrito ?? ""),
            ("👤", servicio.proveedorNombre ?? ""),
            ("📝", servicio.descripcion ?? ""),
            ("⭐️", servicio.rating > 0 ? String(format: "%.1f / 5.0", servicio.rating) : "Sin calificaciones"),
        ]
        for (icon, text) in info {
            let row = UIStackView(); row.axis = .horizontal; row.spacing = 8
            let ico = UILabel(); ico.text = icon; ico.setContentHuggingPriority(.defaultHigh, for: .horizontal)
            let lbl = UILabel(); lbl.text = text; lbl.font = .systemFont(ofSize: 15)
            lbl.numberOfLines = 0; lbl.textColor = .label
            row.addArrangedSubview(ico); row.addArrangedSubview(lbl)
            cardStack.addArrangedSubview(row)
        }

        // Desglose de precio con IGV (calculado UNA sola vez)
        let desglose = CoreDataManager.desglosePrecio(servicio.precio)
        let precioCard = makeCard()
        let precioStack = UIStackView()
        precioStack.axis = .vertical; precioStack.spacing = 6
        precioStack.translatesAutoresizingMaskIntoConstraints = false
        precioCard.addSubview(precioStack)
        NSLayoutConstraint.activate([
            precioStack.topAnchor.constraint(equalTo: precioCard.topAnchor, constant: 16),
            precioStack.leadingAnchor.constraint(equalTo: precioCard.leadingAnchor, constant: 16),
            precioStack.trailingAnchor.constraint(equalTo: precioCard.trailingAnchor, constant: -16),
            precioStack.bottomAnchor.constraint(equalTo: precioCard.bottomAnchor, constant: -16),
        ])
        func filaPrecio(_ label: String, _ valor: Double, destacar: Bool = false) -> UIStackView {
            let row = UIStackView(); row.axis = .horizontal
            let l = UILabel(); l.text = label
            let v = UILabel(); v.text = String(format: "S/ %.2f", valor); v.textAlignment = .right
            if destacar {
                l.font = .systemFont(ofSize: 18, weight: .bold)
                v.font = .systemFont(ofSize: 18, weight: .bold)
                v.textColor = .systemIndigo
            } else {
                l.font = .systemFont(ofSize: 15); l.textColor = .secondaryLabel
                v.font = .systemFont(ofSize: 15); v.textColor = .label
            }
            row.addArrangedSubview(l)
            row.addArrangedSubview(v)
            v.setContentHuggingPriority(.required, for: .horizontal)
            return row
        }
        precioStack.addArrangedSubview(filaPrecio("Subtotal", desglose.subtotal))
        precioStack.addArrangedSubview(filaPrecio("IGV (18%)", desglose.igv))
        let sep = UIView(); sep.backgroundColor = .separator
        sep.heightAnchor.constraint(equalToConstant: 1).isActive = true
        precioStack.addArrangedSubview(sep)
        precioStack.addArrangedSubview(filaPrecio("Total", desglose.total, destacar: true))

        stack.addArrangedSubview(card)
        stack.addArrangedSubview(precioCard)

        // Reservar / Agendar hora
        let reservarBtn = makeButton("📅 Reservar / Agendar hora", color: .systemIndigo)
        reservarBtn.addAction(UIAction { [weak self] _ in self?.abrirAgenda() }, for: .touchUpInside)
        stack.addArrangedSubview(reservarBtn)

        // Reviews
        let reviewsBtn = makeButton("⭐️ Ver / Agregar Reseñas", color: .systemYellow)
        reviewsBtn.addAction(UIAction { [weak self] _ in self?.openReviews() }, for: .touchUpInside)
        stack.addArrangedSubview(reviewsBtn)

        // Favorite
        let isFav = CoreDataManager.shared.isFavorito(servicioID: servicio.id!)
        let favBtn = makeButton(isFav ? "❤️ Quitar de favoritos" : "🤍 Agregar a favoritos",
                                color: isFav ? .systemPink : .systemGray)
        favBtn.addAction(UIAction { [weak self] _ in
            guard let self, let id = self.servicio.id else { return }
            CoreDataManager.shared.toggleFavorito(servicioID: id)
            self.navigationController?.popViewController(animated: true)
        }, for: .touchUpInside)
        stack.addArrangedSubview(favBtn)

        // Contact
        let callBtn = makeButton("📞 Llamar al proveedor", color: .systemBlue)
        callBtn.addAction(UIAction { _ in
            if let url = URL(string: "tel://+51999000001") { UIApplication.shared.open(url) }
        }, for: .touchUpInside)
        stack.addArrangedSubview(callBtn)

        // WhatsApp
        let waBtn = makeButton("💬 Enviar WhatsApp", color: .systemGreen)
        waBtn.addAction(UIAction { [weak self] _ in
            let msg = "Hola, vi tu servicio *\(self?.servicio.titulo ?? "")* en ServiLocal. ¿Disponible?"
            let enc = msg.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
            if let url = URL(string: "https://wa.me/51999000001?text=\(enc)") {
                UIApplication.shared.open(url)
            }
        }, for: .touchUpInside)
        stack.addArrangedSubview(waBtn)
    }

    private func openReviews() {
        guard let id = servicio.id else { return }
        let vc = ReseñasViewController(servicioID: id, servicioTitulo: servicio.titulo ?? "")
        navigationController?.pushViewController(vc, animated: true)
    }

    private func abrirAgenda() {
        let vc = AgendarReservaViewController(servicio: servicio)
        navigationController?.pushViewController(vc, animated: true)
    }

    private func makeCard() -> UIView {
        let v = UIView()
        v.backgroundColor = .secondarySystemBackground
        v.layer.cornerRadius = 16
        return v
    }

    private func makeButton(_ title: String, color: UIColor) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.backgroundColor = color
        b.setTitleColor(.white, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        b.layer.cornerRadius = 14
        b.heightAnchor.constraint(equalToConstant: 52).isActive = true
        return b
    }
}

// ══════════════════════════════════════════════
// MARK: - Favoritos Tab
// ══════════════════════════════════════════════
class FavoritosViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private var favoritos: [CDServicio] = []
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "❤️ Favoritos"
        view.backgroundColor = .systemGroupedBackground
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self; tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "fav")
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
        favoritos = CoreDataManager.shared.fetchFavoritos()
        tableView.reloadData()
    }

    func tableView(_ tv: UITableView, numberOfRowsInSection s: Int) -> Int { favoritos.count }

    func tableView(_ tv: UITableView, cellForRowAt ip: IndexPath) -> UITableViewCell {
        var cell = tv.dequeueReusableCell(withIdentifier: "fav", for: ip)
        cell = UITableViewCell(style: .subtitle, reuseIdentifier: "fav")
        let s = favoritos[ip.row]
        cell.textLabel?.text = s.titulo
        cell.detailTextLabel?.text = "\(s.categoria ?? "")  •  S/ \(String(format: "%.0f", s.precio))  •  \(s.distrito ?? "")"
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    func tableView(_ tv: UITableView, didSelectRowAt ip: IndexPath) {
        tv.deselectRow(at: ip, animated: true)
        navigationController?.pushViewController(
            DetalleServicioViewController(servicio: favoritos[ip.row]), animated: true)
    }
}

// ══════════════════════════════════════════════
// MARK: - Reseñas
// ══════════════════════════════════════════════
class ReseñasViewController: UIViewController, UITableViewDataSource {

    private let servicioID: UUID
    private let servicioTitulo: String
    private var reseñas: [CDReseña] = []
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    init(servicioID: UUID, servicioTitulo: String) {
        self.servicioID    = servicioID
        self.servicioTitulo = servicioTitulo
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Reseñas"
        view.backgroundColor = .systemGroupedBackground
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "r")
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            systemItem: .add, primaryAction: UIAction { [weak self] _ in self?.agregarReseña() })
        reload()
    }

    private func reload() {
        reseñas = CoreDataManager.shared.fetchReseñas(servicioID: servicioID)
        tableView.reloadData()
    }

    func numberOfSections(in tableView: UITableView) -> Int { 2 }
    func tableView(_ tv: UITableView, titleForHeaderInSection s: Int) -> String? {
        s == 0 ? "Promedio" : "Reseñas (\(reseñas.count))"
    }
    func tableView(_ tv: UITableView, numberOfRowsInSection s: Int) -> Int { s == 0 ? 1 : reseñas.count }

    func tableView(_ tv: UITableView, cellForRowAt ip: IndexPath) -> UITableViewCell {
        var cell = UITableViewCell(style: .subtitle, reuseIdentifier: "r")
        if ip.section == 0 {
            let avg = reseñas.isEmpty ? 0.0 : Double(reseñas.map{Int($0.estrellas)}.reduce(0,+)) / Double(reseñas.count)
            cell.textLabel?.text = reseñas.isEmpty ? "Sin reseñas aún" : String(format: "⭐️ %.1f / 5.0", avg)
            cell.detailTextLabel?.text = "\(reseñas.count) reseña(s)"
        } else {
            let r = reseñas[ip.row]
            cell.textLabel?.text = "\(String(repeating:"⭐",count:Int(r.estrellas)))  \(r.clienteNombre ?? "")"
            cell.detailTextLabel?.text = r.comentario
            cell.detailTextLabel?.numberOfLines = 0
        }
        return cell
    }

    private func agregarReseña() {
        let vc = UIAlertController(title: "⭐️ Calificación", message: "Selecciona estrellas y agrega tu reseña",
                                   preferredStyle: .alert)
        vc.addTextField { $0.placeholder = "Tu nombre"; $0.text = UserDefaults.standard.string(forKey: "userName") }
        vc.addTextField { $0.placeholder = "Comentario" }
        let stars = [1,2,3,4,5]
        for st in stars {
            vc.addAction(UIAlertAction(title: "\(String(repeating:"⭐",count:st)) \(st) estrella(s)", style: .default) { [weak self] _ in
                let nombre = vc.textFields?[0].text ?? "Usuario"
                let comment = vc.textFields?[1].text ?? ""
                CoreDataManager.shared.addReseña(servicioID: self!.servicioID, clienteNombre: nombre,
                                                  estrellas: Int16(st), comentario: comment)
                self?.reload()
            })
        }
        vc.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        present(vc, animated: true)
    }
}

// ══════════════════════════════════════════════
// MARK: - Perfil Cliente
// ══════════════════════════════════════════════
class PerfilClienteViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Mi Perfil"
        view.backgroundColor = .systemGroupedBackground
        buildUI()
    }

    private func buildUI() {
        let stack = UIStackView()
        stack.axis = .vertical; stack.spacing = 20; stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 40),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])

        // Avatar
        let avatarView = UIView()
        avatarView.backgroundColor = UIColor(red: 0.898, green: 0.98, blue: 0.918, alpha: 1)
        avatarView.layer.cornerRadius = 44
        avatarView.translatesAutoresizingMaskIntoConstraints = false
        avatarView.widthAnchor.constraint(equalToConstant: 88).isActive = true
        avatarView.heightAnchor.constraint(equalToConstant: 88).isActive = true

        let initial = UILabel()
        let name = UserDefaults.standard.string(forKey: "userName") ?? "Usuario"
        initial.text = String(name.prefix(1)).uppercased()
        initial.font = .systemFont(ofSize: 36, weight: .bold)
        initial.textColor = .systemGreen
        initial.textAlignment = .center
        initial.translatesAutoresizingMaskIntoConstraints = false
        avatarView.addSubview(initial)
        NSLayoutConstraint.activate([
            initial.centerXAnchor.constraint(equalTo: avatarView.centerXAnchor),
            initial.centerYAnchor.constraint(equalTo: avatarView.centerYAnchor),
        ])
        stack.addArrangedSubview(avatarView)

        let nameLbl = UILabel()
        nameLbl.text = name
        nameLbl.font = .systemFont(ofSize: 22, weight: .bold)
        stack.addArrangedSubview(nameLbl)

        let roleLbl = UILabel()
        roleLbl.text = "🟢 Cliente"
        roleLbl.font = .systemFont(ofSize: 14, weight: .semibold)
        roleLbl.textColor = .systemGreen
        stack.addArrangedSubview(roleLbl)

        // Mis Reservas
        let reservasBtn = makeBtn("📅 Mis Reservas", color: .systemIndigo)
        reservasBtn.addAction(UIAction { [weak self] _ in
            self?.navigationController?.pushViewController(MisReservasViewController(), animated: true)
        }, for: .touchUpInside)
        stack.addArrangedSubview(reservasBtn)

        // Photo button
        let photoBtn = makeBtn("📸 Cambiar Foto de Perfil", color: .systemBlue)
        photoBtn.addAction(UIAction { [weak self] _ in self?.cambiarFoto() }, for: .touchUpInside)
        stack.addArrangedSubview(photoBtn)

        // Logout
        let logoutBtn = makeBtn("Cerrar Sesión", color: .systemRed)
        logoutBtn.addAction(UIAction { [weak self] _ in self?.cerrarSesion() }, for: .touchUpInside)
        stack.addArrangedSubview(logoutBtn)
    }

    private func makeBtn(_ title: String, color: UIColor) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.backgroundColor = color; b.setTitleColor(.white, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        b.layer.cornerRadius = 14
        b.widthAnchor.constraint(equalToConstant: 280).isActive = true
        b.heightAnchor.constraint(equalToConstant: 50).isActive = true
        return b
    }

    private func cambiarFoto() {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.allowsEditing = true
        picker.delegate = self
        present(picker, animated: true)
    }

    private func cerrarSesion() {
        let s = UIAlertController(title: "¿Cerrar sesión?", message: nil, preferredStyle: .actionSheet)
        s.addAction(UIAlertAction(title: "Cerrar sesión", style: .destructive) { _ in
            UserDefaults.standard.removeObject(forKey: "userRole")
            SceneDelegate.switchRoot(storyboard: "Main")
        })
        s.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        present(s, animated: true)
    }
}

extension PerfilClienteViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func imagePickerController(_ picker: UIImagePickerController,
                                didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        picker.dismiss(animated: true)
        // In a real app: upload to server/CoreData. Here we show a confirmation.
        let a = UIAlertController(title: "✅ Foto actualizada", message: nil, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default))
        present(a, animated: true)
    }
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}
