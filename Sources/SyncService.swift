import Foundation

struct RemotePhoto {
    let id: String
    let place: String
    let date: Date
    let url: URL
}

enum SyncError: LocalizedError {
    case notConfigured
    case message(String)

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "还没有填写 Supabase 配置"
        case .message(let text):
            return text
        }
    }
}

/// Supabase REST + Storage，只用 URLSession，不引第三方 SDK
final class SyncService {
    static let shared = SyncService()

    private let session = URLSession.shared

    var isConfigured: Bool { SupabaseConfig.isConfigured }

    // MARK: 相册

    func createAlbum() async throws -> String {
        let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")

        for _ in 0..<5 {
            let code = String((0..<6).compactMap { _ in alphabet.randomElement() })
            let body = try JSONSerialization.data(withJSONObject: ["code": code])
            let url = try endpoint("/rest/v1/albums")
            let request = makeRequest(
                url,
                method: "POST",
                headers: ["Content-Type": "application/json", "Prefer": "return=minimal"],
                body: body
            )

            let (_, response) = try await session.data(for: request)
            let status = try statusCode(response)

            if status == 200 || status == 201 { return code }
            if status != 409 { throw SyncError.message("创建相册失败（\(status)）") }
        }

        throw SyncError.message("同步码连续冲突，请再试一次")
    }

    func albumExists(_ rawCode: String) async throws -> String {
        let code = normalize(rawCode)
        guard code.count == 6 else { throw SyncError.message("同步码是 6 位") }

        let url = try endpoint("/rest/v1/albums?code=eq.\(code)&select=code")
        let (data, response) = try await session.data(for: makeRequest(url))
        _ = try statusCode(response)

        let rows = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] ?? []
        guard !rows.isEmpty else { throw SyncError.message("没有找到这个同步码") }
        return code
    }

    // MARK: 照片

    func upload(album: String, id: String, jpeg: Data, place: String, date: Date) async throws {
        let path = "\(album)/\(id).jpg"
        let storageURL = try endpoint("/storage/v1/object/\(SupabaseConfig.bucket)/\(path)")

        let uploadRequest = makeRequest(
            storageURL,
            method: "POST",
            headers: ["Content-Type": "image/jpeg", "x-upsert": "true"],
            body: jpeg
        )
        let (_, uploadResponse) = try await session.data(for: uploadRequest)
        _ = try statusCode(uploadResponse, ok: [200, 201])

        let iso = ISO8601DateFormatter().string(from: date)
        let row: [String: Any] = [
            "id": id,
            "album_code": album,
            "place": place.isEmpty ? "未标注" : place,
            "taken_at": iso,
            "storage_path": path
        ]
        let rowBody = try JSONSerialization.data(withJSONObject: row)
        let rowURL = try endpoint("/rest/v1/photos?on_conflict=id")
        let rowRequest = makeRequest(
            rowURL,
            method: "POST",
            headers: [
                "Content-Type": "application/json",
                "Prefer": "resolution=merge-duplicates,return=minimal"
            ],
            body: rowBody
        )

        let (_, rowResponse) = try await session.data(for: rowRequest)
        _ = try statusCode(rowResponse, ok: [200, 201, 204])
    }

    func photos(album: String) async throws -> [RemotePhoto] {
        let url = try endpoint(
            "/rest/v1/photos?album_code=eq.\(album)&select=id,place,taken_at,storage_path&order=taken_at.desc"
        )
        let (data, response) = try await session.data(for: makeRequest(url))
        _ = try statusCode(response)

        let rows = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] ?? []
        let base = SupabaseConfig.url.trimmingCharacters(in: .whitespaces)
        let bucket = SupabaseConfig.bucket

        return rows.compactMap { row in
            guard
                let id = row["id"] as? String,
                let path = row["storage_path"] as? String,
                let publicURL = URL(string: "\(base)/storage/v1/object/public/\(bucket)/\(path)")
            else {
                return nil
            }

            let place = row["place"] as? String ?? "未标注"
            let date = (row["taken_at"] as? String).flatMap { parseDate($0) } ?? Date()
            return RemotePhoto(id: id, place: place, date: date, url: publicURL)
        }
    }

    func download(_ url: URL) async throws -> Data {
        let (data, response) = try await session.data(from: url)
        _ = try statusCode(response)
        return data
    }

    // MARK: 工具

    private func endpoint(_ path: String) throws -> URL {
        guard isConfigured else { throw SyncError.notConfigured }
        let base = SupabaseConfig.url.trimmingCharacters(in: .whitespaces)
        guard let url = URL(string: base + path) else {
            throw SyncError.message("配置里的 Project URL 不合法")
        }
        return url
    }

    private func makeRequest(
        _ url: URL,
        method: String = "GET",
        headers: [String: String] = [:],
        body: Data? = nil
    ) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }
        request.httpBody = body
        return request
    }

    private func statusCode(_ response: URLResponse, ok: Set<Int> = [200, 201, 204]) throws -> Int {
        guard let http = response as? HTTPURLResponse else {
            throw SyncError.message("网络异常")
        }
        guard ok.contains(http.statusCode) else {
            throw SyncError.message("服务返回 \(http.statusCode)")
        }
        return http.statusCode
    }

    private func parseDate(_ text: String) -> Date? {
        let plain = ISO8601DateFormatter()
        if let date = plain.date(from: text) { return date }

        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return fractional.date(from: text)
    }

    private func normalize(_ raw: String) -> String {
        String(raw.uppercased().filter { $0.isLetter || $0.isNumber }.prefix(6))
    }
}
