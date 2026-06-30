import UIKit

// ══════════════════════════════════════════════
// MARK: - Agendar Reserva (Cliente elige fecha + hora)
// Si la hora ya fue reservada por otro cliente, deja de estar disponible.
// ══════════════════════════════════════════════
class AgendarReservaViewController: UIViewController {

    private let servicio: CDServicio
    private var fechaSeleccionada = Date()
    private var horasLibres: [String] = []

    private let datePicker = UIDatePicker()
    private let collectionView: UICollectionView
    private let resumenLabel = UILabel()

    init(servicio: CDServicio) {
        self.servicio = servicio
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumInteritemSpacing = 10
        layout.minimumLineSpacing = 10
        self.collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Agendar hora"
        view.backgroundColor = .systemGroupedBackground
        buildUI()
        recargarHoras()
    }

    private func buildUI() {
        // DatePicker (solo fecha, desde hoy)
        datePicker.datePickerMode = .date
        datePicker.preferredDatePickerStyle = .inline
        datePicker.minimumDate = Date()
        datePicker.translatesAutoresizingMaskIntoConstraints = false
        datePicker.addTarget(self, action: #selector(fechaCambio), for: .valueChanged)

        let tituloHoras = UILabel()
        tituloHoras.text = "Horas disponibles"
        tituloHoras.font = .systemFont(ofSize: 17, weight: .bold)
        tituloHoras.translatesAutoresizingMaskIntoConstraints = false

        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = .clear
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(HoraCell.self, forCellWithReuseIdentifier: "hora")

        resumenLabel.numberOfLines = 0
        resumenLabel.font = .systemFont(ofSize: 14)
        resumenLabel.textColor = .secondaryLabel
        resumenLabel.textAlignment = .center
        resumenLabel.translatesAutoresizingMaskIntoConstraints = false
        let d = CoreDataManager.desglosePrecio(servicio.precio)
        resumenLabel.text = String(format: "%@ • Subtotal S/ %.2f + IGV S/ %.2f = Total S/ %.2f",
                                   servicio.titulo ?? "", d.subtotal, d.igv, d.total)

        view.addSubview(datePicker)
        view.addSubview(tituloHoras)
        view.addSubview(collectionView)
        view.addSubview(resumenLabel)

        NSLayoutConstraint.activate([
            datePicker.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            datePicker.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            datePicker.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            tituloHoras.topAnchor.constraint(equalTo: datePicker.bottomAnchor, constant: 12),
            tituloHoras.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),

            collectionView.topAnchor.constraint(equalTo: tituloHoras.bottomAnchor, constant: 10),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            collectionView.bottomAnchor.constraint(equalTo: resumenLabel.topAnchor, constant: -12),

            resumenLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            resumenLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            resumenLabel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
        ])
    }

    @objc private func fechaCambio() {
        fechaSeleccionada = datePicker.date
        recargarHoras()
    }

    private func recargarHoras() {
        guard let id = servicio.id else { return }
        horasLibres = CoreDataManager.shared.horasDisponibles(servicioID: id, fecha: fechaSeleccionada)
        collectionView.reloadData()
    }

    private func confirmar(hora: String) {
        let nombre = UserDefaults.standard.string(forKey: "userName") ?? "Cliente"
        let email  = UserDefaults.standard.string(forKey: "userEmail")
                     ?? "\(nombre.lowercased())@servilocal.com"
        let d = CoreDataManager.desglosePrecio(servicio.precio)

        let fmt = DateFormatter(); fmt.dateStyle = .full; fmt.locale = Locale(identifier: "es_PE")
        let msg = String(format: "%@\n%@ a las %@\n\nSubtotal: S/ %.2f\nIGV (18%%): S/ %.2f\nTotal: S/ %.2f",
                         servicio.titulo ?? "", fmt.string(from: fechaSeleccionada), hora,
                         d.subtotal, d.igv, d.total)

        let a = UIAlertController(title: "Confirmar reserva", message: msg, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Confirmar", style: .default) { [weak self] _ in
            guard let self else { return }
            let reserva = CoreDataManager.shared.crearReserva(
                servicio: self.servicio, fecha: self.fechaSeleccionada, hora: hora,
                clienteNombre: nombre, clienteEmail: email)
            if reserva != nil {
                self.exito()
            } else {
                // Otro cliente tomó esa hora primero.
                self.recargarHoras()
                let e = UIAlertController(title: "Hora no disponible",
                    message: "Esa hora acaba de ser reservada por otro cliente. Elige otra.",
                    preferredStyle: .alert)
                e.addAction(UIAlertAction(title: "OK", style: .default))
                self.present(e, animated: true)
            }
        })
        a.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        present(a, animated: true)
    }

    private func exito() {
        let a = UIAlertController(title: "✅ Reserva confirmada",
            message: "Tu hora quedó agendada. Puedes verla en 'Mis Reservas'.",
            preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            self?.navigationController?.popViewController(animated: true)
        })
        present(a, animated: true)
    }
}

extension AgendarReservaViewController: UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {

    func collectionView(_ cv: UICollectionView, numberOfItemsInSection s: Int) -> Int {
        max(horasLibres.count, 1)
    }

    func collectionView(_ cv: UICollectionView, cellForItemAt ip: IndexPath) -> UICollectionViewCell {
        let cell = cv.dequeueReusableCell(withReuseIdentifier: "hora", for: ip) as! HoraCell
        if horasLibres.isEmpty {
            cell.configurarVacio()
        } else {
            cell.configurar(hora: horasLibres[ip.item])
        }
        return cell
    }

    func collectionView(_ cv: UICollectionView, didSelectItemAt ip: IndexPath) {
        guard !horasLibres.isEmpty else { return }
        confirmar(hora: horasLibres[ip.item])
    }

    func collectionView(_ cv: UICollectionView, layout: UICollectionViewLayout,
                        sizeForItemAt ip: IndexPath) -> CGSize {
        if horasLibres.isEmpty { return CGSize(width: cv.bounds.width - 4, height: 44) }
        let cols: CGFloat = 4
        let spacing: CGFloat = 10 * (cols - 1)
        let w = (cv.bounds.width - spacing) / cols
        return CGSize(width: floor(w), height: 48)
    }
}

// MARK: - Celda de hora
private class HoraCell: UICollectionViewCell {
    private let label = UILabel()
    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = UIColor.systemIndigo.withAlphaComponent(0.12)
        contentView.layer.cornerRadius = 12
        label.textAlignment = .center
        label.font = .systemFont(ofSize: 16, weight: .semibold)
        label.textColor = .systemIndigo
        label.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    func configurar(hora: String) {
        label.text = hora
        label.textColor = .systemIndigo
        contentView.backgroundColor = UIColor.systemIndigo.withAlphaComponent(0.12)
    }
    func configurarVacio() {
        label.text = "No hay horas disponibles para esta fecha"
        label.textColor = .secondaryLabel
        label.font = .systemFont(ofSize: 14)
        contentView.backgroundColor = .clear
    }
}

// ══════════════════════════════════════════════
// MARK: - Mis Reservas (Cliente)
// ══════════════════════════════════════════════
class MisReservasViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private var reservas: [CDReserva] = []
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "📅 Mis Reservas"
        view.backgroundColor = .systemGroupedBackground
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self; tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "res")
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
        let nombre = UserDefaults.standard.string(forKey: "userName") ?? "Cliente"
        let email  = UserDefaults.standard.string(forKey: "userEmail")
                     ?? "\(nombre.lowercased())@servilocal.com"
        reservas = CoreDataManager.shared.fetchReservas(clienteEmail: email)
        tableView.reloadData()
    }

    func tableView(_ tv: UITableView, titleForHeaderInSection s: Int) -> String? {
        reservas.isEmpty ? "No tienes reservas aún" : "\(reservas.count) reserva(s)"
    }
    func tableView(_ tv: UITableView, numberOfRowsInSection s: Int) -> Int { reservas.count }

    func tableView(_ tv: UITableView, cellForRowAt ip: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: "res")
        let r = reservas[ip.row]
        let fmt = DateFormatter(); fmt.dateStyle = .medium; fmt.locale = Locale(identifier: "es_PE")
        let estado = r.estado == "cancelada" ? "❌ Cancelada" : "✅ Confirmada"
        cell.textLabel?.text = "\(r.servicioTitulo ?? "")  —  \(r.hora ?? "")"
        cell.detailTextLabel?.numberOfLines = 0
        cell.detailTextLabel?.text = String(format: "%@ • %@\nTotal: S/ %.2f (incl. IGV)  •  %@",
                                            fmt.string(from: r.fecha ?? Date()),
                                            r.proveedorNombre ?? "", r.total, estado)
        if r.estado == "cancelada" { cell.textLabel?.textColor = .secondaryLabel }
        return cell
    }

    func tableView(_ tv: UITableView, trailingSwipeActionsConfigurationForRowAt ip: IndexPath) -> UISwipeActionsConfiguration? {
        let r = reservas[ip.row]
        guard r.estado != "cancelada" else { return nil }
        let cancelar = UIContextualAction(style: .destructive, title: "Cancelar") { [weak self] _, _, done in
            CoreDataManager.shared.cancelarReserva(r)   // libera la hora para otros clientes
            self?.viewWillAppear(true)
            done(true)
        }
        return UISwipeActionsConfiguration(actions: [cancelar])
    }
}
