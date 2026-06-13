import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case invalidResponse
    case unauthorized
    case server(statusCode: Int, message: String?)
    case decoding(Error)
    case transport(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "URL invalida."
        case .invalidResponse:
            return "Respuesta invalida del servidor."
        case .unauthorized:
            return "Tu sesion expiro. Inicia sesion nuevamente."
        case .server(_, let message):
            return message ?? "No pudimos completar la solicitud."
        case .decoding:
            return "No pudimos leer la respuesta del servidor."
        case .transport:
            return "Revisa tu conexion e intenta de nuevo."
        }
    }
}
