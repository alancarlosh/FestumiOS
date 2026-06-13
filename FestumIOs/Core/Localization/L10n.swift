import Foundation

enum L10n {
    enum Error {
        static let loginMissingFields = String(localized: "Ingresa tu correo y contrasena.")
        static let loginFailed = String(localized: "No pudimos iniciar sesion.")
        static let registrationMissingFields = String(localized: "Completa todos los campos.")
        static let registrationFailed = String(localized: "No pudimos crear tu cuenta.")
        static let servicesLoadFailed = String(localized: "No pudimos cargar los servicios.")
        static let cartLoadFailed = String(localized: "No pudimos cargar tu carrito.")
        static let cartRemoveFailed = String(localized: "No pudimos eliminar el servicio.")
        static let checkoutFailed = String(localized: "No pudimos enviar tu pedido.")
        static let serviceDetailLoadFailed = String(localized: "No pudimos cargar el detalle.")
        static let serviceAddFailed = String(localized: "No se pudo agregar el servicio al carrito.")
        static let ordersLoadFailed = String(localized: "No pudimos cargar tus pedidos.")
        static let orderDetailLoadFailed = String(localized: "No pudimos cargar el detalle del pedido.")
        static let orderCancelFailed = String(localized: "No pudimos cancelar el pedido.")
    }

    enum Success {
        static let cartRemoved = String(localized: "Servicio eliminado del carrito.")
        static let checkoutSent = String(localized: "Pedido enviado.")
        static let serviceAddedToCart = String(localized: "Servicio agregado al carrito.")
        static let serviceAlreadyInCart = String(localized: "Este servicio ya esta en el carrito.")
        static let orderCancelled = String(localized: "Tu pedido fue cancelado.")
    }
}
