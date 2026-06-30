# ServiLocal (ServGo) — Marketplace de Servicios para iOS

Aplicación nativa iOS (Swift + UIKit) que conecta clientes con proveedores de servicios locales en Lima. Incluye autenticación por roles, catálogo con mapa, reseñas, favoritos, agendamiento de citas con control de disponibilidad y cálculo de IGV peruano.

## Características

- **Autenticación por roles** (Administrador / Cliente) con sesión persistente vía `UserDefaults`.
- **Catálogo de servicios** con búsqueda en tiempo real por título, categoría o distrito.
- **Mapa interactivo** (MapKit) con pines geolocalizados por distrito de Lima.
- **Sistema de reservas**: el cliente elige fecha (`UIDatePicker`) y hora; una hora reservada queda bloqueada y deja de mostrarse a otros clientes. Re-verificación de disponibilidad antes de confirmar para evitar doble reserva.
- **Cálculo de IGV (18%)** sobre el subtotal, aplicado una sola vez, con desglose Subtotal + IGV = Total.
- **Reseñas y calificaciones** con promedio de estrellas por servicio.
- **Favoritos** persistentes.
- **Panel de administrador**: gestión de servicios (activar/pausar/eliminar), usuarios y estadísticas.
- **Contacto directo** por llamada y WhatsApp.

## Arquitectura

- **Lenguaje**: Swift
- **UI**: UIKit (Storyboards + vistas programáticas)
- **Persistencia**: Core Data (entidades `CDUsuario`, `CDServicio`, `CDReseña`, `CDFavorito`, `CDReserva`)
- **Mapas**: MapKit
- **Patrón**: Singleton `CoreDataManager` para toda la capa de datos (CRUD + reglas de negocio)

## Modelo de datos

| Entidad | Descripción |
|---|---|
| `CDUsuario` | Usuarios del sistema con rol |
| `CDServicio` | Servicios publicados (precio = subtotal sin IGV) |
| `CDReseña` | Calificaciones por servicio |
| `CDFavorito` | Servicios marcados por el cliente |
| `CDReserva` | Citas agendadas con fecha, hora, estado y desglose de precio |

## Lógica de disponibilidad

Cada servicio tiene franjas horarias fijas. Al consultar un día, se filtran las horas que ya tienen una reserva activa (estado distinto de `cancelada`). Antes de confirmar, se vuelve a verificar la disponibilidad para evitar que dos clientes reserven la misma hora. Cancelar una reserva libera nuevamente la hora.

## Credenciales demo

- **Admin**: `admin@servilocal.com` / `admin123`
- **Cliente**: cualquier correo válido con contraseña de 6+ caracteres

## Requisitos

- Xcode 16 o superior
- iOS 17+ (proyecto configurado con carpetas sincronizadas de Xcode)

## Cómo ejecutar

1. Abrir `servgoproyect.xcodeproj` en Xcode.
2. Seleccionar un simulador iOS.
3. Ejecutar (⌘R). Los datos demo se cargan automáticamente en el primer arranque.

---

Proyecto académico — desarrollo de aplicaciones móviles iOS.
