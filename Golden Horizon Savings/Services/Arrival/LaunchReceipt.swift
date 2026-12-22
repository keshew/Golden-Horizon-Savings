import Foundation

enum LaunchReceipt {
    static let changed = Notification.Name("horizon.receipt.changed")
    static let selected = Notification.Name("horizon.receipt.selected")
    private static let preferences = UserDefaults.standard

    static var installation: String {
        if let stored = preferences.string(forKey: "horizon.receipt.installation"), UUID(uuidString: stored) != nil { return stored }
        let value = UUID().uuidString.lowercased()
        preferences.set(value, forKey: "horizon.receipt.installation")
        return value
    }

    static var token: String? {
        get { preferences.string(forKey: "horizon.receipt.token") }
        set {
            guard token != newValue else { return }
            preferences.set(newValue, forKey: "horizon.receipt.token")
            NotificationCenter.default.post(name: changed, object: nil)
        }
    }

    static var attribution: String? {
        get { preferences.string(forKey: "horizon.receipt.attribution") }
        set {
            guard attribution != newValue else { return }
            preferences.set(newValue, forKey: "horizon.receipt.attribution")
            NotificationCenter.default.post(name: changed, object: nil)
        }
    }

    static var client: String? {
        get { preferences.string(forKey: "horizon.receipt.client") }
        set { preferences.set(newValue, forKey: "horizon.receipt.client") }
    }

    static var directory: URL? {
        get { address(preferences.string(forKey: "horizon.receipt.directory")) }
        set { preferences.set(newValue?.absoluteString, forKey: "horizon.receipt.directory") }
    }

    static var destination: URL? {
        get { address(preferences.string(forKey: "horizon.receipt.destination")) }
        set { preferences.set(newValue?.absoluteString, forKey: "horizon.receipt.destination") }
    }

    static var notice: String? {
        get { preferences.string(forKey: "horizon.receipt.notice") }
        set { preferences.set(newValue, forKey: "horizon.receipt.notice") }
    }

    static func address(_ value: String?) -> URL? {
        guard let value, let url = URL(string: value), let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme), url.host != nil else { return nil }
        return url
    }

    static func pushIdentifier(_ values: [AnyHashable: Any]) -> String {
        if let value = values["push_id"] { return String(describing: value) }
        if let data = values["data"] as? [String: Any] {
            if let value = data["push_id"] { return String(describing: value) }
        }
        if let raw = values["data"] as? String, let bytes = raw.data(using: .utf8),
           let data = try? JSONSerialization.jsonObject(with: bytes) as? [String: Any],
           let value = data["push_id"] { return String(describing: value) }
        return ""
    }
}

struct ArrivalReceipt {
    let adid: String
    let idfa: String
    let token: String
    let campaign: [String: Any]
    let notice: String?

    func payload() throws -> Data {
        var values = campaign
        if !adid.isEmpty { values["adid"] = adid }
        return try JSONSerialization.data(withJSONObject: ["adjust": values])
    }
}

struct ReceiptExchange {
    static let userAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_3 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"
    var session: URLSession = .shared

    func resolve(_ receipt: ArrivalReceipt) async throws -> URL? {
        let endpoint: URL
        if let saved = LaunchReceipt.directory {
            endpoint = saved
        } else {
            let (_, response) = try await send(URL(string: "https://horizonsavings.cyou/app.php")!, method: "GET")
            guard let discovered = LaunchReceipt.address(response.value(forHTTPHeaderField: "service-link")) else {
                throw URLError(.badServerResponse)
            }
            LaunchReceipt.directory = discovered
            endpoint = discovered
        }
        guard var parts = URLComponents(url: endpoint, resolvingAgainstBaseURL: false) else { throw URLError(.badURL) }
        var fields = [
            URLQueryItem(name: "firebase_push_token", value: receipt.token),
            URLQueryItem(name: "adjust_id", value: receipt.adid),
            URLQueryItem(name: "idfa", value: receipt.idfa),
            URLQueryItem(name: "device_model", value: "iPhone"),
            URLQueryItem(name: "isfrompush", value: receipt.notice == nil ? "0" : "1")
        ]
        if let client = LaunchReceipt.client { fields.append(URLQueryItem(name: "client_id", value: client)) }
        if let notice = receipt.notice, !notice.isEmpty { fields.append(URLQueryItem(name: "push_id", value: notice)) }
        let reserved = Set(fields.map(\.name)).union(["client_id", "push_id"])
        parts.queryItems = (parts.queryItems ?? []).filter { !reserved.contains($0.name) } + fields
        guard let address = parts.url else { throw URLError(.badURL) }
        let (bytes, _) = try await send(address, method: "POST", body: receipt.payload())
        let reply = try JSONDecoder().decode(Reply.self, from: bytes)
        if let client = reply.client_id, UUID(uuidString: client) != nil { LaunchReceipt.client = client.lowercased() }
        guard let destination = LaunchReceipt.address(reply.response),
              var result = URLComponents(url: destination, resolvingAgainstBaseURL: false) else { return nil }
        if let session = reply.session_id,
           !(result.queryItems ?? []).contains(where: { $0.name == "session_id" }) {
            result.queryItems = (result.queryItems ?? []) + [URLQueryItem(name: "session_id", value: session)]
        }
        return result.url
    }

    private func send(_ address: URL, method: String, body: Data? = nil) async throws -> (Data, HTTPURLResponse) {
        var request = URLRequest(url: address, timeoutInterval: 20)
        request.httpMethod = method
        request.httpBody = body
        request.setValue(LaunchReceipt.installation, forHTTPHeaderField: "client-uuid")
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        if body != nil { request.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw URLError(.badServerResponse) }
        return (data, http)
    }

    private struct Reply: Decodable {
        let client_id: String?
        let session_id: String?
        let response: String?
    }
}
