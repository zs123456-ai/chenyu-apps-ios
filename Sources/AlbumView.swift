import SwiftUI
import PhotosUI

struct AlbumView: View {
    @StateObject private var store = AlbumStore()
    @State private var mode = 0
    @State private var selected: AlbumPhoto?
    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var importing = false
    @State private var importMessage: String?
    @AppStorage("chenyu.album.code") private var albumCode: String = ""
    @State private var codePrompt = false
    @State private var codeInput = ""
    @State private var placePrompt = false
    @State private var placeInput = ""
    @State private var editingPhoto: AlbumPhoto?
    @State private var syncNote = ""

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 3)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                review
                toolbar
                syncCard
                content
            }
            .padding(18)
        }
        .background(Brand.paper.ignoresSafeArea())
        .navigationTitle("拾光")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Brand.paper, for: .navigationBar)
        .overlay(alignment: .bottom) {
            if let importMessage {
                Text(importMessage)
                    .font(.system(size: 13))
                    .foregroundStyle(Brand.paper)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Brand.ink))
                    .padding(.bottom, 26)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: importMessage)
        .sheet(item: $selected) { photo in
            detail(for: photo)
        }
        .alert("输入同步码", isPresented: $codePrompt) {
            TextField("例如 K7M2QP", text: $codeInput)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
            Button("取消", role: .cancel) { codeInput = "" }
            Button("加入") { Task { await joinAlbum() } }
        } message: {
            Text("6 位字母与数字，不区分大小写。")
        }
        .onChange(of: pickerItems) { _, newItems in
            Task { await importPhotos(newItems) }
        }
    }

    // MARK: 月度回顾

    private var review: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.290, green: 0.247, blue: 0.200),
                            Color(red: 0.086, green: 0.075, blue: 0.059)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .stroke(Brand.paper.opacity(0.16), lineWidth: 1)
                .frame(width: 190, height: 190)
                .offset(x: 220, y: -60)

            VStack(alignment: .leading, spacing: 8) {
                Text(store.monthCount > 0 ? "\(currentMonth) 月 · \(store.monthCount) 张照片" : "这个月还没有照片")
                    .font(.serif(25))
                    .foregroundStyle(Brand.paper)

                Text(latestText)
                    .font(.mono(10.5))
                    .tracking(1.4)
                    .foregroundStyle(Brand.paper.opacity(0.6))
            }
            .padding(18)

            Text("拾")
                .font(.serif(15))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(Brand.accent)
                .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(18)
        }
        .frame(height: 178)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: 工具条

    private var toolbar: some View {
        HStack(spacing: 10) {
            SectionLabel("全部照片")
            Spacer()

            HStack(spacing: 8) {
                ChipButton(title: "时间", isOn: mode == 0) { mode = 0 }
                ChipButton(title: "地点", isOn: mode == 1) { mode = 1 }
            }

            PhotosPicker(
                selection: $pickerItems,
                maxSelectionCount: 9,
                matching: .images
            ) {
                ZStack {
                    Circle()
                        .fill(Brand.ink)
                        .frame(width: 32, height: 32)
                    if importing {
                        ProgressView()
                            .tint(Brand.paper)
                            .scaleEffect(0.6)
                    } else {
                        Image(systemName: "plus")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Brand.paper)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("从系统相册选择照片")
        }
    }

    // MARK: 内容

    @ViewBuilder
    private var content: some View {
        if mode == 0 {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(store.dayGroups) { group in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(dayLabel(group.day))
                                .font(.mono(10))
                                .tracking(1.2)
                                .foregroundStyle(Brand.muted)
                            Spacer()
                            Text("\(group.photos.count) 张")
                                .font(.mono(10))
                                .foregroundStyle(Brand.muted)
                        }
                        LazyVGrid(columns: columns, spacing: 6) {
                            ForEach(group.photos) { photo in
                                tile(photo)
                            }
                        }
                    }
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(store.groups) { group in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(group.name)
                                .font(.mono(10))
                                .tracking(1.2)
                                .foregroundStyle(Brand.muted)
                            Spacer()
                            Text("\(group.photos.count) 张")
                                .font(.mono(10))
                                .foregroundStyle(Brand.muted)
                        }
                        LazyVGrid(columns: columns, spacing: 6) {
                            ForEach(group.photos) { photo in
                                tile(photo)
                            }
                        }
                    }
                }
            }
        }
    }

    private func tile(_ photo: AlbumPhoto) -> some View {
        Button {
            selected = photo
        } label: {
            Color.clear
                .aspectRatio(1, contentMode: .fit)
                .overlay { fill(photo, thumbnail: true) }
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay(alignment: .bottomLeading) {
                    Text(photo.place)
                        .font(.mono(9))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.45), radius: 3, y: 1)
                        .padding(.horizontal, 6)
                        .padding(.bottom, 5)
                }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func fill(_ photo: AlbumPhoto, thumbnail: Bool = false) -> some View {
        if let name = photo.fileName,
           let image = thumbnail ? store.thumbnail(named: name) : store.image(named: name) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            LinearGradient(
                colors: toneColors(photo.tone),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private func detail(for photo: AlbumPhoto) -> some View {
        VStack(spacing: 18) {
            Color.clear
                .frame(height: 320)
                .overlay { fill(photo) }
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(photo.place)
                        .font(.serif(18))
                        .foregroundStyle(Brand.ink)
                    Text(dateText(photo.date))
                        .font(.mono(10.5))
                        .foregroundStyle(Brand.muted)
                }
                Spacer()
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        RoundButton(title: "‹", filled: false) { step(-1) }
                        RoundButton(title: "›", filled: false) { step(1) }
                    }
                    RoundButton(title: "改地点", filled: false) {
                        placeInput = photo.place == "新照片" ? "" : photo.place
                        editingPhoto = photo
                        placePrompt = true
                    }
                    RoundButton(title: "删除这张", filled: false) {
                        store.remove(photo)
                        selected = nil
                    }
                }
                .frame(width: 120)
            }

            Spacer(minLength: 0)
        }
        .padding(20)
        .background(Brand.paper.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .alert("照片地点", isPresented: $placePrompt) {
            TextField("例如：外婆家", text: $placeInput)
            Button("取消", role: .cancel) {}
            Button("保存") {
                if let target = editingPhoto {
                    store.updatePlace(target, place: placeInput)
                }
                selected = nil
            }
        } message: {
            Text("地点用于「按地点」分组，留空会归到「未分类」。")
        }
    }

    // MARK: 导入

    @MainActor
    private func importPhotos(_ items: [PhotosPickerItem]) async {
        guard !items.isEmpty else { return }

        importing = true
        var added = 0

        for item in items {
            guard let data = try? await item.loadTransferable(type: Data.self) else { continue }
            if await store.addImage(data: data) {
                added += 1
            }
        }

        importing = false
        pickerItems = []
        importMessage = added > 0 ? "已添加 \(added) 张照片" : "这些照片没能读取，换几张试试"

        try? await Task.sleep(nanoseconds: 1_800_000_000)
        importMessage = nil
    }

    // MARK: 云同步

    @ViewBuilder
    private var syncCard: some View {
        if SyncService.shared.isConfigured {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    SectionLabel("云同步")
                    Spacer()
                    Text(albumCode.isEmpty ? "未连接" : "已连接")
                        .font(.mono(10.5))
                        .foregroundStyle(Brand.muted)
                }

                CardBox {
                    if albumCode.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("在一台设备上「创建相册」会得到 6 位同步码；另一台输入同一个码，就能看到同一批照片。")
                                .font(.system(size: 12.5))
                                .lineSpacing(4)
                                .foregroundStyle(Brand.muted)

                            HStack(spacing: 8) {
                                RoundButton(title: "创建相册") {
                                    Task { await createAlbum() }
                                }
                                RoundButton(title: "输入同步码", filled: false) {
                                    codeInput = ""
                                    codePrompt = true
                                }
                            }
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(albumCode)
                                    .font(.mono(20))
                                    .tracking(3)
                                    .foregroundStyle(Brand.ink)

                                Spacer()

                                Button("断开") {
                                    albumCode = ""
                                    syncNote = ""
                                }
                                .font(.system(size: 12))
                                .foregroundStyle(Brand.muted)
                                .buttonStyle(.plain)
                            }

                            HStack(spacing: 8) {
                                RoundButton(title: "上传本地照片") {
                                    Task { await pushPhotos() }
                                }
                                RoundButton(title: "拉取云端照片", filled: false) {
                                    Task { await pullPhotos() }
                                }
                            }

                            if !syncNote.isEmpty {
                                Text(syncNote)
                                    .font(.mono(10.5))
                                    .foregroundStyle(Brand.muted)
                            }
                        }
                    }
                }
            }
        }
    }

    @MainActor
    private func createAlbum() async {
        do {
            let code = try await SyncService.shared.createAlbum()
            albumCode = code
            syncNote = "把 \(code) 输入到另一台设备即可同步。"
        } catch {
            syncNote = error.localizedDescription
        }
    }

    @MainActor
    private func joinAlbum() async {
        do {
            let code = try await SyncService.shared.albumExists(codeInput)
            albumCode = code
            codeInput = ""
            syncNote = "已加入相册 \(code)。"
            await pullPhotos()
        } catch {
            syncNote = error.localizedDescription
        }
    }

    @MainActor
    private func pushPhotos() async {
        guard !albumCode.isEmpty else { return }
        var uploaded = 0

        for photo in store.photos where !photo.synced {
            guard let name = photo.fileName, let data = store.imageDiskData(named: name) else { continue }
            do {
                try await SyncService.shared.upload(
                    album: albumCode,
                    id: photo.id.uuidString,
                    jpeg: data,
                    place: photo.place,
                    date: photo.date
                )
                store.markSynced(photo)
                uploaded += 1
            } catch {
                syncNote = error.localizedDescription
                return
            }
        }

        syncNote = uploaded > 0 ? "已上传 \(uploaded) 张。" : "没有需要上传的新照片。"
    }

    @MainActor
    private func pullPhotos() async {
        guard !albumCode.isEmpty else { return }
        do {
            let remote = try await SyncService.shared.photos(album: albumCode)
            var added = 0

            for item in remote where !store.photos.contains(where: { $0.id.uuidString == item.id }) {
                let data = try await SyncService.shared.download(item.url)
                if store.addRemote(id: item.id, place: item.place, date: item.date, data: data) {
                    added += 1
                }
            }

            syncNote = added > 0 ? "新增 \(added) 张云端照片。" : "已是最新。"
        } catch {
            syncNote = error.localizedDescription
        }
    }

    // MARK: 工具

    private func step(_ delta: Int) {
        guard let current = selected,
              let index = store.sortedPhotos.firstIndex(of: current) else { return }
        let target = index + delta
        guard store.sortedPhotos.indices.contains(target) else { return }
        selected = store.sortedPhotos[target]
    }

    private func dayLabel(_ day: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) { return "今天" }
        if calendar.isDateInYesterday(day) { return "昨天" }
        let formatter = DateFormatter()
        formatter.dateFormat = "M 月 d 日"
        return formatter.string(from: day)
    }

    private func toneColors(_ index: Int) -> [Color] {
        let pairs: [[Color]] = [
            [Color(red: 0.788, green: 0.627, blue: 0.541), Color(red: 0.659, green: 0.475, blue: 0.373)],
            [Color(red: 0.604, green: 0.655, blue: 0.604), Color(red: 0.435, green: 0.490, blue: 0.439)],
            [Color(red: 0.725, green: 0.659, blue: 0.529), Color(red: 0.557, green: 0.486, blue: 0.365)],
            [Color(red: 0.553, green: 0.596, blue: 0.639), Color(red: 0.400, green: 0.443, blue: 0.486)],
            [Color(red: 0.847, green: 0.804, blue: 0.722), Color(red: 0.714, green: 0.663, blue: 0.561)],
            [Color(red: 0.659, green: 0.608, blue: 0.549), Color(red: 0.490, green: 0.447, blue: 0.392)]
        ]
        return pairs[abs(index) % pairs.count]
    }

    private var currentMonth: Int {
        Calendar.current.component(.month, from: Date())
    }

    private var latestText: String {
        guard let latest = store.sortedPhotos.first else {
            return "点右上角的加号，从系统相册添加照片"
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "M 月 d 日"
        return "最近一次 · \(latest.place) · \(formatter.string(from: latest.date))"
    }

    private func dateText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy 年 M 月 d 日"
        return formatter.string(from: date)
    }
}
