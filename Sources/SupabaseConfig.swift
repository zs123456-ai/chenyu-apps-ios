import Foundation

/// Supabase 连接配置
/// 控制台 → Project Settings → API：
///   Project URL      形如 https://abcdefghijkl.supabase.co
///   anon public key  形如 eyJhbGciOiJIUzI1NiIsInR5cCI6...
/// 两项都为空时，拾光里的「云同步」卡片不会出现，其余功能不受影响。
enum SupabaseConfig {
    static let url = ""
    static let anonKey = ""
    static let bucket = "album-photos"

    static var isConfigured: Bool {
        !url.trimmingCharacters(in: .whitespaces).isEmpty &&
        !anonKey.trimmingCharacters(in: .whitespaces).isEmpty
    }
}
