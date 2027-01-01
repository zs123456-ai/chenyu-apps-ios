import Foundation
import UIKit

// MARK: - 潮汐 · 记账

struct TideTransaction: Identifiable, Codable, Equatable {
    var id = UUID()
    var amount: Double
    var category: String
    var note: String
    var date: Date
}

struct CategoryTotal: Identifiable {
    var id: String { name }
    let name: String
    let total: Double
}

final class TideStore: ObservableObject {
    static let categories = ["餐饮", "交通", "日用", "娱乐", "其他"]

    let goalTarget: Double = 32000
    let goalMonthly: Double = 1500

    @Published private(set) var transactions: [TideTransaction] = []
    @Published private(set) var goalSaved: Double = 9600
    @Published private(set) var budget: Double = 6000
    /// 0 表示本月，1 表示上个月，依次往前
    @Published private(set) var monthOffset: Int = 0

    private let storageKey = "chenyu.tide.v1"

    private struct Payload: Codable {
        var transactions: [TideTransaction]
        var goalSaved: Double
        var budget: Double?
    }

    init() {
        load()
    }

    private var calendar: Calendar { Calendar.current }

    var selectedMonth: Date {
        calendar.date(byAdding: .month, value: -monthOffset, to: Date()) ?? Date()
    }

    var monthTitle: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy 年 M 月"
        return formatter.string(from: selectedMonth)
    }

    var isCurrentMonth: Bool { monthOffset == 0 }

    func stepMonth(_ delta: Int) {
        let next = monthOffset + delta
        guard next >= 0, next <= 24 else { return }
        monthOffset = next
    }

    func showCurrentMonth() {
        monthOffset = 0
    }

    var monthTransactions: [TideTransaction] {
        transactions
            .filter { calendar.isDate($0.date, equalTo: selectedMonth, toGranularity: .month) }
            .sorted { $0.date > $1.date }
    }

    var monthTotal: Double {
        monthTransactions.reduce(0) { $0 + $1.amount }
    }

    /// 所选月份按分类汇总，金额从大到小
    var categoryBreakdown: [CategoryTotal] {
        var totals: [String: Double] = [:]
        for item in monthTransactions {
            totals[item.category, default: 0] += item.amount
        }
        return TideStore.categories.compactMap { name in
            guard let total = totals[name], total > 0 else { return nil }
            return CategoryTotal(name: name, total: total)
        }
        .sorted { $0.total > $1.total }
    }

    var usedRatio: Double {
        guard budget > 0 else { return 0 }
        return min(1, monthTotal / budget)
    }

    var goalRatio: Double {
        guard goalTarget > 0 else { return 0 }
        return min(1, goalSaved / goalTarget)
    }

    var lastSevenDays: [Double] {
        let calendar = Calendar.current
        return (0..<7).reversed().map { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: Date()) else { return 0 }
            return transactions
                .filter { calendar.isDate($0.date, inSameDayAs: day) }
                .reduce(0) { $0 + $1.amount }
        }
    }

    func add(amount: Double, category: String, note: String) {
        transactions.append(TideTransaction(amount: amount, category: category, note: note, date: Date()))
        persist()
    }

    func remove(_ transaction: TideTransaction) {
        transactions.removeAll { $0.id == transaction.id }
        persist()
    }

    func deposit(_ amount: Double = 500) {
        goalSaved = min(goalTarget, goalSaved + amount)
        persist()
    }

    func setBudget(_ value: Double) {
        guard value > 0 else { return }
        budget = (value * 100).rounded() / 100
        persist()
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let payload = try? JSONDecoder().decode(Payload.self, from: data) else {
            seed()
            return
        }
        transactions = payload.transactions
        goalSaved = payload.goalSaved
        budget = payload.budget ?? 6000
    }

    private func seed() {
        let calendar = Calendar.current

        func day(_ offset: Int, _ hour: Int, _ minute: Int) -> Date {
            let base = calendar.date(byAdding: .day, value: -offset, to: Date()) ?? Date()
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: base) ?? base
        }

        transactions = [
            TideTransaction(amount: 32, category: "餐饮", note: "午饭", date: day(0, 12, 40)),
            TideTransaction(amount: 6, category: "交通", note: "地铁", date: day(0, 9, 12)),
            TideTransaction(amount: 58, category: "日用", note: "洗衣液", date: day(1, 20, 5)),
            TideTransaction(amount: 128, category: "娱乐", note: "电影两张", date: day(2, 19, 30)),
            TideTransaction(amount: 23.5, category: "餐饮", note: "咖啡", date: day(3, 15, 10)),
            TideTransaction(amount: 42, category: "交通", note: "打车", date: day(5, 22, 0))
        ]
        persist()
    }

    private func persist() {
        let payload = Payload(transactions: transactions, goalSaved: goalSaved, budget: budget)
        if let data = try? JSONEncoder().encode(payload) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}

// MARK: - 拾光 · 家庭相册

struct AlbumPhoto: Identifiable, Codable, Equatable {
    var id = UUID()
    var tone: Int
    var place: String
    var date: Date
    /// 本地沙盒中的文件名；为空表示用 tone 占位色块（示例数据）
    var fileName: String? = nil
    /// 是否已经上传到云端相册
    var synced: Bool = false
}

struct AlbumGroup: Identifiable {
    var id: String { name }
    let name: String
    let photos: [AlbumPhoto]
}

struct AlbumDayGroup: Identifiable {
    var id: Date { day }
    let day: Date
    let photos: [AlbumPhoto]
}

final class AlbumStore: ObservableObject {
    @Published private(set) var photos: [AlbumPhoto] = []

    private let storageKey = "chenyu.album.v1"

    init() {
        load()
    }

    var sortedPhotos: [AlbumPhoto] {
        photos.sorted { $0.date > $1.date }
    }

    var monthCount: Int {
        let calendar = Calendar.current
        return photos.filter { calendar.isDate($0.date, equalTo: Date(), toGranularity: .month) }.count
    }

    var groups: [AlbumGroup] {
        var order: [String] = []
        var grouped: [String: [AlbumPhoto]] = [:]
        for photo in sortedPhotos {
            if grouped[photo.place] == nil {
                order.append(photo.place)
            }
            grouped[photo.place, default: []].append(photo)
        }
        return order.map { AlbumGroup(name: $0, photos: grouped[$0] ?? []) }
    }

    /// 时间视图按天分组，最近的日期在前
    var dayGroups: [AlbumDayGroup] {
        let calendar = Calendar.current
        var order: [Date] = []
        var grouped: [Date: [AlbumPhoto]] = [:]
        for photo in sortedPhotos {
            let day = calendar.startOfDay(for: photo.date)
            if grouped[day] == nil {
                order.append(day)
            }
            grouped[day, default: []].append(photo)
        }
        return order.map { AlbumDayGroup(day: $0, photos: grouped[$0] ?? []) }
    }

    /// 从系统相册选中的图片写入沙盒，返回是否成功
    /// 解码与缩放放在后台线程，避免一次导入 9 张大图时卡住界面
    @MainActor
    @discardableResult
    func addImage(data: Data, place: String = "新照片") async -> Bool {
        let name = UUID().uuidString + ".jpg"
        let encoded = await Task.detached(priority: .userInitiated) {
            Self.encode(data: data, name: name)
        }.value
        guard let encoded, let directory = Self.photosDirectory else { return false }

        do {
            try encoded.jpeg.write(to: directory.appendingPathComponent(encoded.name), options: .atomic)
            try encoded.thumb.write(to: directory.appendingPathComponent(Self.thumbName(for: encoded.name)), options: .atomic)
        } catch {
            return false
        }

        if let preview = UIImage(contentsOfFile: directory.appendingPathComponent(encoded.name).path) {
            fullImageCache.setObject(preview, forKey: encoded.name as NSString)
        }
        if let small = UIImage(contentsOfFile: directory.appendingPathComponent(Self.thumbName(for: encoded.name)).path) {
            thumbCache.setObject(small, forKey: encoded.name as NSString)
        }

        photos.append(AlbumPhoto(tone: 0, place: place, date: Date(), fileName: encoded.name))
        persist()
        return true
    }

    /// 读取沙盒里的原图，带自动回收的内存缓存
    func image(named name: String) -> UIImage? {
        if let hit = fullImageCache.object(forKey: name as NSString) { return hit }
        guard let directory = Self.photosDirectory else { return nil }
        let url = directory.appendingPathComponent(name)
        guard let image = UIImage(contentsOfFile: url.path) else { return nil }
        fullImageCache.setObject(image, forKey: name as NSString)
        return image
    }

    /// 网格用的小图：优先读 <name>_thumb.jpg，老数据没有就现生成并落盘
    func thumbnail(named name: String) -> UIImage? {
        if let hit = thumbCache.object(forKey: name as NSString) { return hit }
        guard let directory = Self.photosDirectory else { return nil }

        let thumbURL = directory.appendingPathComponent(Self.thumbName(for: name))
        if let data = try? Data(contentsOf: thumbURL), let image = UIImage(data: data) {
            thumbCache.setObject(image, forKey: name as NSString)
            return image
        }

        guard let full = image(named: name) else { return nil }
        let small = full.downscaled(maxDimension: Self.thumbDimension)
        if let jpeg = small.jpegData(compressionQuality: 0.7) {
            try? jpeg.write(to: thumbURL, options: .atomic)
        }
        thumbCache.setObject(small, forKey: name as NSString)
        return small
    }

    /// 上传前取原始 JPEG 数据
    func imageDiskData(named name: String) -> Data? {
        guard let directory = Self.photosDirectory else { return nil }
        return try? Data(contentsOf: directory.appendingPathComponent(name))
    }

    func markSynced(_ photo: AlbumPhoto) {
        guard let index = photos.firstIndex(where: { $0.id == photo.id }) else { return }
        photos[index].synced = true
        persist()
    }

    /// 修改照片地点，把导入时默认的「新照片」改成真实地点
    func updatePlace(_ photo: AlbumPhoto, place: String) {
        guard let index = photos.firstIndex(where: { $0.id == photo.id }) else { return }
        let trimmed = place.trimmingCharacters(in: .whitespacesAndNewlines)
        photos[index].place = trimmed.isEmpty ? "未分类" : trimmed
        persist()
    }

    /// 把云端照片落到本机，文件名沿用云端 id，方便两端对齐
    @discardableResult
    func addRemote(id: String, place: String, date: Date, data: Data) -> Bool {
        if photos.contains(where: { $0.id.uuidString == id }) { return false }
        guard let directory = Self.photosDirectory else { return false }
        guard let image = UIImage(data: data) else { return false }

        let resized = image.downscaled(maxDimension: 1600)
        guard let jpeg = resized.jpegData(compressionQuality: 0.82) else { return false }

        let name = id + ".jpg"
        do {
            try jpeg.write(to: directory.appendingPathComponent(name), options: .atomic)
        } catch {
            return false
        }

        imageCacheSet(name: name, full: resized, directory: directory)
        let identifier = UUID(uuidString: id) ?? UUID()
        photos.append(
            AlbumPhoto(
                id: identifier,
                tone: 0,
                place: place,
                date: date,
                fileName: name,
                synced: true
            )
        )
        persist()
        return true
    }

    func remove(_ photo: AlbumPhoto) {
        if let name = photo.fileName {
            fullImageCache.removeObject(forKey: name as NSString)
            thumbCache.removeObject(forKey: name as NSString)
            if let directory = Self.photosDirectory {
                try? FileManager.default.removeItem(at: directory.appendingPathComponent(name))
                try? FileManager.default.removeItem(at: directory.appendingPathComponent(Self.thumbName(for: name)))
            }
        }
        photos.removeAll { $0.id == photo.id }
        persist()
    }

    private let fullImageCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 40
        return cache
    }()

    private let thumbCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 400
        return cache
    }()

    private static let thumbDimension: CGFloat = 400
    private static let thumbSuffix = "_thumb.jpg"

    private static func thumbName(for name: String) -> String {
        (name as NSString).deletingPathExtension + thumbSuffix
    }

    /// 把原图与缩略图同时放进缓存，并落盘缩略图
    private func imageCacheSet(name: String, full: UIImage, directory: URL) {
        fullImageCache.setObject(full, forKey: name as NSString)
        let small = full.downscaled(maxDimension: Self.thumbDimension)
        thumbCache.setObject(small, forKey: name as NSString)
        if let jpeg = small.jpegData(compressionQuality: 0.7) {
            try? jpeg.write(to: directory.appendingPathComponent(Self.thumbName(for: name)), options: .atomic)
        }
    }

    /// 后台线程完成解码、缩放与 JPEG 编码
    private struct EncodedPhoto {
        let name: String
        let jpeg: Data
        let thumb: Data
    }

    private static func encode(data: Data, name: String) -> EncodedPhoto? {
        guard let image = UIImage(data: data) else { return nil }
        let full = image.downscaled(maxDimension: 1600)
        guard let jpeg = full.jpegData(compressionQuality: 0.82) else { return nil }
        let small = full.downscaled(maxDimension: thumbDimension)
        guard let thumb = small.jpegData(compressionQuality: 0.7) else { return nil }
        return EncodedPhoto(name: name, jpeg: jpeg, thumb: thumb)
    }

    private static var photosDirectory: URL? {
        let fileManager = FileManager.default
        guard let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        let directory = base.appendingPathComponent("Photos", isDirectory: true)
        if !fileManager.fileExists(atPath: directory.path) {
            try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        return directory
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode([AlbumPhoto].self, from: data) else {
            seed()
            return
        }
        photos = saved
    }

    private func seed() {
        let calendar = Calendar.current

        func day(_ offset: Int, _ hour: Int) -> Date {
            let base = calendar.date(byAdding: .day, value: -offset, to: Date()) ?? Date()
            return calendar.date(bySettingHour: hour, minute: 20, second: 0, of: base) ?? base
        }

        photos = [
            AlbumPhoto(tone: 0, place: "四平路", date: day(0, 18)),
            AlbumPhoto(tone: 1, place: "四平路", date: day(0, 17)),
            AlbumPhoto(tone: 2, place: "滨江", date: day(2, 15)),
            AlbumPhoto(tone: 3, place: "滨江", date: day(2, 14)),
            AlbumPhoto(tone: 4, place: "外婆家", date: day(6, 12)),
            AlbumPhoto(tone: 5, place: "外婆家", date: day(6, 11))
        ]
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(photos) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}

extension UIImage {
    /// 等比缩放到最长边不超过 maxDimension，避免把原始照片写进沙盒
    func downscaled(maxDimension: CGFloat) -> UIImage {
        let longest = max(size.width, size.height)
        guard longest > maxDimension else { return self }

        let scale = maxDimension / longest
        let target = CGSize(
            width: (size.width * scale).rounded(),
            height: (size.height * scale).rounded()
        )

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true

        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }
    }
}

// MARK: - 北岸书店

struct ShopBook: Identifiable {
    let id: String
    let title: String
    let author: String
    let price: Int
    let category: String
    let stock: String
    let tone: Int

    var isOrderOnly: Bool { stock == "需调货" }
}

struct ShopReservation: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var name: String
    var phone: String
    var pickup: String
    var code: String
    var date: Date
}

final class BookStore: ObservableObject {
    static let categories = ["全部", "文学", "艺术", "社科", "童书"]
    static let pickupOptions = ["今天 18:00 之后", "明天 12:00 之前", "明天 18:00 之后", "本周内，到时电话联系"]

    static let books: [ShopBook] = [
        ShopBook(id: "b1", title: "夜晚的潜水艇", author: "陈春成", price: 56, category: "文学", stock: "在店 2 本", tone: 0),
        ShopBook(id: "b2", title: "山月记", author: "中岛敦", price: 42, category: "文学", stock: "在店 1 本", tone: 1),
        ShopBook(id: "b3", title: "过于喧嚣的孤独", author: "赫拉巴尔", price: 38, category: "文学", stock: "需调货", tone: 2),
        ShopBook(id: "b4", title: "观看之道", author: "约翰·伯格", price: 45, category: "艺术", stock: "在店 3 本", tone: 3),
        ShopBook(id: "b5", title: "侘寂", author: "伦纳德·科伦", price: 52, category: "艺术", stock: "在店 1 本", tone: 4),
        ShopBook(id: "b6", title: "扫地出门", author: "马修·德斯蒙德", price: 68, category: "社科", stock: "在店 1 本", tone: 5),
        ShopBook(id: "b7", title: "沉默的大多数", author: "王小波", price: 49, category: "社科", stock: "在店 2 本", tone: 2),
        ShopBook(id: "b8", title: "野兽国", author: "莫里斯·桑达克", price: 36, category: "童书", stock: "在店 4 本", tone: 0)
    ]

    @Published private(set) var reservations: [ShopReservation] = []

    private let storageKey = "chenyu.beian.v1"

    init() {
        load()
    }

    func books(in category: String) -> [ShopBook] {
        category == "全部" ? Self.books : Self.books.filter { $0.category == category }
    }

    func reserve(book: ShopBook, name: String, phone: String, pickup: String) -> String {
        let code = "NB-" + String(Int.random(in: 1000...9999))
        let reservation = ShopReservation(
            title: book.title,
            name: name,
            phone: phone,
            pickup: pickup,
            code: code,
            date: Date()
        )
        reservations.insert(reservation, at: 0)
        persist()
        return code
    }

    func cancel(_ reservation: ShopReservation) {
        reservations.removeAll { $0.id == reservation.id }
        persist()
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode([ShopReservation].self, from: data) else {
            return
        }
        reservations = saved
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(reservations) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}
