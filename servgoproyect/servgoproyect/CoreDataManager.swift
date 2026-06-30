import CoreData
import UIKit

// MARK: - CoreData Manager (singleton)
// All CRUD for: Usuario, Servicio, Reseña, Favorito
final class CoreDataManager {
    static let shared = CoreDataManager()
    private init() {}

    // ─────────────────────────────────────
    // MARK: IGV (Perú = 18%)
    // El precio del servicio se considera SUBTOTAL (sin IGV).
    // El IGV se calcula UNA sola vez sobre el subtotal.
    // ─────────────────────────────────────
    static let IGV_RATE = 0.18

    /// Devuelve (subtotal, igv, total) a partir del precio base del servicio.
    static func desglosePrecio(_ subtotal: Double) -> (subtotal: Double, igv: Double, total: Double) {
        let igv = (subtotal * IGV_RATE).rounded(toPlaces: 2)
        let total = (subtotal + igv).rounded(toPlaces: 2)
        return (subtotal.rounded(toPlaces: 2), igv, total)
    }

    private var ctx: NSManagedObjectContext {
        AppDelegate.shared.context
    }

    private func save() { AppDelegate.shared.saveContext() }

    // ─────────────────────────────────────
    // MARK: USUARIOS
    // ─────────────────────────────────────
    func saveUser(nombre: String, email: String, rol: String) {
        // Upsert by email
        let req: NSFetchRequest<CDUsuario> = CDUsuario.fetchRequest()
        req.predicate = NSPredicate(format: "email == %@", email)
        if let existing = try? ctx.fetch(req).first {
            existing.nombre = nombre
            existing.rol    = rol
        } else {
            let u = CDUsuario(context: ctx)
            u.id        = UUID()
            u.nombre    = nombre
            u.email     = email
            u.rol       = rol
            u.fechaAlta = Date()
            u.activo    = true
        }
        save()
    }

    func fetchAllUsers() -> [CDUsuario] {
        let req: NSFetchRequest<CDUsuario> = CDUsuario.fetchRequest()
        req.sortDescriptors = [NSSortDescriptor(key: "nombre", ascending: true)]
        return (try? ctx.fetch(req)) ?? []
    }

    func deleteUser(_ user: CDUsuario) { ctx.delete(user); save() }

    // ─────────────────────────────────────
    // MARK: SERVICIOS
    // ─────────────────────────────────────
    func addServicio(titulo: String, categoria: String, descripcion: String,
                     precio: Double, distrito: String, proveedorNombre: String) {
        let s        = CDServicio(context: ctx)
        s.id         = UUID()
        s.titulo     = titulo
        s.categoria  = categoria
        s.descripcion = descripcion
        s.precio     = precio
        s.distrito   = distrito
        s.proveedorNombre = proveedorNombre
        s.fechaAlta  = Date()
        s.activo     = true
        s.rating     = 0
        save()
    }

    func fetchServicios(activos: Bool? = nil) -> [CDServicio] {
        let req: NSFetchRequest<CDServicio> = CDServicio.fetchRequest()
        if let activos {
            req.predicate = NSPredicate(format: "activo == %@", NSNumber(value: activos))
        }
        req.sortDescriptors = [NSSortDescriptor(key: "fechaAlta", ascending: false)]
        return (try? ctx.fetch(req)) ?? []
    }

    func fetchServicios(busqueda: String) -> [CDServicio] {
        let req: NSFetchRequest<CDServicio> = CDServicio.fetchRequest()
        req.predicate = NSPredicate(
            format: "activo == YES AND (titulo CONTAINS[cd] %@ OR categoria CONTAINS[cd] %@ OR distrito CONTAINS[cd] %@)",
            busqueda, busqueda, busqueda)
        req.sortDescriptors = [NSSortDescriptor(key: "rating", ascending: false)]
        return (try? ctx.fetch(req)) ?? []
    }

    func toggleServicio(_ servicio: CDServicio) {
        servicio.activo.toggle()
        save()
    }

    func deleteServicio(_ servicio: CDServicio) { ctx.delete(servicio); save() }

    // ─────────────────────────────────────
    // MARK: RESEÑAS
    // ─────────────────────────────────────
    func addReseña(servicioID: UUID, clienteNombre: String, estrellas: Int16, comentario: String) {
        let r           = CDReseña(context: ctx)
        r.id            = UUID()
        r.servicioID    = servicioID
        r.clienteNombre = clienteNombre
        r.estrellas     = estrellas
        r.comentario    = comentario
        r.fecha         = Date()
        save()
        updateRating(servicioID: servicioID)
    }

    func fetchReseñas(servicioID: UUID) -> [CDReseña] {
        let req: NSFetchRequest<CDReseña> = CDReseña.fetchRequest()
        req.predicate = NSPredicate(format: "servicioID == %@", servicioID as CVarArg)
        req.sortDescriptors = [NSSortDescriptor(key: "fecha", ascending: false)]
        return (try? ctx.fetch(req)) ?? []
    }

    private func updateRating(servicioID: UUID) {
        let reseñas = fetchReseñas(servicioID: servicioID)
        guard !reseñas.isEmpty else { return }
        let avg = Double(reseñas.map { Int($0.estrellas) }.reduce(0, +)) / Double(reseñas.count)
        let req: NSFetchRequest<CDServicio> = CDServicio.fetchRequest()
        req.predicate = NSPredicate(format: "id == %@", servicioID as CVarArg)
        if let s = try? ctx.fetch(req).first { s.rating = avg; save() }
    }

    // ─────────────────────────────────────
    // MARK: FAVORITOS
    // ─────────────────────────────────────
    func toggleFavorito(servicioID: UUID) {
        let req: NSFetchRequest<CDFavorito> = CDFavorito.fetchRequest()
        req.predicate = NSPredicate(format: "servicioID == %@", servicioID as CVarArg)
        if let existing = try? ctx.fetch(req).first {
            ctx.delete(existing)
        } else {
            let f = CDFavorito(context: ctx)
            f.id         = UUID()
            f.servicioID = servicioID
            f.fecha      = Date()
        }
        save()
    }

    func isFavorito(servicioID: UUID) -> Bool {
        let req: NSFetchRequest<CDFavorito> = CDFavorito.fetchRequest()
        req.predicate = NSPredicate(format: "servicioID == %@", servicioID as CVarArg)
        return (try? ctx.count(for: req)) ?? 0 > 0
    }

    func fetchFavoritos() -> [CDServicio] {
        let req: NSFetchRequest<CDFavorito> = CDFavorito.fetchRequest()
        let favs = (try? ctx.fetch(req)) ?? []
        let ids = favs.compactMap { $0.servicioID }
        guard !ids.isEmpty else { return [] }
        let sreq: NSFetchRequest<CDServicio> = CDServicio.fetchRequest()
        sreq.predicate = NSPredicate(format: "id IN %@", ids)
        return (try? ctx.fetch(sreq)) ?? []
    }

    // ─────────────────────────────────────
    // MARK: RESERVAS (agendamiento de horarios)
    // ─────────────────────────────────────

    /// Horas de atención disponibles por día.
    static let HORAS_ATENCION = ["08:00","09:00","10:00","11:00","12:00",
                                 "14:00","15:00","16:00","17:00","18:00"]

    /// Normaliza una fecha a su día (sin hora) para comparar.
    private func inicioDia(_ fecha: Date) -> Date {
        Calendar.current.startOfDay(for: fecha)
    }

    /// ¿Está libre esta hora para este servicio en esta fecha?
    func horaDisponible(servicioID: UUID, fecha: Date, hora: String) -> Bool {
        let req: NSFetchRequest<CDReserva> = CDReserva.fetchRequest()
        let dia = inicioDia(fecha)
        let finDia = Calendar.current.date(byAdding: .day, value: 1, to: dia)!
        req.predicate = NSPredicate(
            format: "servicioID == %@ AND hora == %@ AND fecha >= %@ AND fecha < %@ AND estado != %@",
            servicioID as CVarArg, hora, dia as NSDate, finDia as NSDate, "cancelada")
        return ((try? ctx.count(for: req)) ?? 0) == 0
    }

    /// Devuelve solo las horas libres de un servicio en una fecha dada.
    func horasDisponibles(servicioID: UUID, fecha: Date) -> [String] {
        Self.HORAS_ATENCION.filter { horaDisponible(servicioID: servicioID, fecha: fecha, hora: $0) }
    }

    /// Intenta crear una reserva. Devuelve nil si la hora ya fue tomada (carrera).
    @discardableResult
    func crearReserva(servicio: CDServicio, fecha: Date, hora: String,
                      clienteNombre: String, clienteEmail: String) -> CDReserva? {
        guard let sid = servicio.id else { return nil }
        // Re-verificar disponibilidad justo antes de guardar (evita doble reserva).
        guard horaDisponible(servicioID: sid, fecha: fecha, hora: hora) else { return nil }

        let desglose = Self.desglosePrecio(servicio.precio)
        let r = CDReserva(context: ctx)
        r.id              = UUID()
        r.servicioID      = sid
        r.servicioTitulo  = servicio.titulo
        r.proveedorNombre = servicio.proveedorNombre
        r.clienteNombre   = clienteNombre
        r.clienteEmail    = clienteEmail
        r.fecha           = fecha
        r.hora            = hora
        r.precio          = desglose.subtotal
        r.igv             = desglose.igv
        r.total           = desglose.total
        r.estado          = "confirmada"
        r.fechaCreacion   = Date()
        save()
        return r
    }

    func fetchReservas(clienteEmail: String? = nil) -> [CDReserva] {
        let req: NSFetchRequest<CDReserva> = CDReserva.fetchRequest()
        if let email = clienteEmail {
            req.predicate = NSPredicate(format: "clienteEmail == %@", email)
        }
        req.sortDescriptors = [NSSortDescriptor(key: "fecha", ascending: true)]
        return (try? ctx.fetch(req)) ?? []
    }

    func cancelarReserva(_ reserva: CDReserva) {
        reserva.estado = "cancelada"
        save()
    }

    func deleteReserva(_ reserva: CDReserva) { ctx.delete(reserva); save() }

    // ─────────────────────────────────────
    // MARK: SEED DATA (primera vez)
    // ─────────────────────────────────────
    func seedIfNeeded() {
        let req: NSFetchRequest<CDServicio> = CDServicio.fetchRequest()
        guard (try? ctx.count(for: req)) == 0 else { return }

        let servicios: [(String, String, String, Double, String, String)] = [
            ("Gasfitería urgente 24h", "Plomería",     "Reparación de tuberías, desagüe y filtraciones.",    80,  "Miraflores", "Carlos Ríos"),
            ("Electricista certificado","Electricidad","Instalaciones eléctricas, cortocircuitos, tableros.", 70,  "San Isidro", "Luis Torres"),
            ("Clases de matemáticas",  "Educación",    "Refuerzo escolar y universitario. Todos los niveles.",50, "Surco",      "Ana Lima"),
            ("Pintura de interiores",  "Pintura",      "Pintamos tu casa o departamento. Trabajo garantizado.",120,"La Molina", "Pedro Quispe"),
            ("Reparación de laptops",  "Tecnología",   "Laptops, PCs, formateo, virus, hardware.",            60,  "Lince",     "Jorge Vega"),
            ("Servicio de limpieza",   "Hogar",        "Limpieza profunda de casas y departamentos.",         90,  "Barranco",  "Rosa Flores"),
            ("Mudanza y carga",        "Transporte",   "Camioneta para mudanzas en Lima.",                    150, "Chorrillos","Miguel Soto"),
            ("Diseño de logotipos",    "Diseño",       "Logos, flyers, banners y branding.",                  100, "Miraflores","Daniela Cruz"),
        ]
        for s in servicios {
            addServicio(titulo: s.0, categoria: s.1, descripcion: s.2,
                       precio: s.3, distrito: s.4, proveedorNombre: s.5)
        }
        // Demo users
        saveUser(nombre: "Administrador", email: "admin@servilocal.com", rol: "admin")
        saveUser(nombre: "Juan Pérez",    email: "juan@gmail.com",        rol: "cliente")
    }
}

// MARK: - Helper para redondeo monetario
extension Double {
    func rounded(toPlaces places: Int) -> Double {
        let divisor = pow(10.0, Double(places))
        return (self * divisor).rounded() / divisor
    }
}
