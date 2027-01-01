import SwiftUI

struct BookstoreView: View {
    @StateObject private var store = BookStore()
    @State private var category = BookStore.categories[0]
    @State private var query = ""
    @State private var selecting: ShopBook?
    @State private var name = ""
    @State private var phone = ""
    @State private var pickup = BookStore.pickupOptions[0]
    @State private var errorText = ""
    @State private var confirmation: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                brandCard
                bookSection
                reservationSection
            }
            .padding(18)
        }
        .background(Brand.dark.ignoresSafeArea())
        .navigationTitle("北岸書店")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbarBackground(Brand.dark, for: .navigationBar)
        .sheet(item: $selecting) { book in
            reserveSheet(for: book)
        }
        .alert("预留成功", isPresented: confirmationVisible) {
            Button("好", role: .cancel) {}
        } message: {
            Text(confirmation ?? "")
        }
    }

    private var confirmationVisible: Binding<Bool> {
        Binding(
            get: { confirmation != nil },
            set: { newValue in if !newValue { confirmation = nil } }
        )
    }

    // MARK: 品牌卡

    private var brandCard: some View {
        ZStack(alignment: .bottomTrailing) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Brand.darkCard)

            Text("北岸")
                .font(.serif(74))
                .foregroundStyle(Brand.paper.opacity(0.05))
                .offset(x: 10, y: 18)

            VStack(alignment: .leading, spacing: 10) {
                Text("只卖自己读过的书。\n线上不做购物车，只做到店取书。")
                    .font(.serif(24))
                    .lineSpacing(4)
                    .foregroundStyle(Brand.paper)
                Text("四平路 118 号 · 2013 年开店")
                    .font(.mono(10.5))
                    .tracking(1)
                    .foregroundStyle(Brand.darkMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
        }
        .frame(height: 168)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Brand.paper.opacity(0.1), lineWidth: 1)
        )
    }

    // MARK: 书单

    private var filtered: [ShopBook] {
        let base = store.books(in: category)
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return base }
        return base.filter {
            $0.title.localizedCaseInsensitiveContains(keyword)
                || $0.author.localizedCaseInsensitiveContains(keyword)
        }
    }

    private var bookSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("书单")
                    .font(.mono(10.5))
                    .tracking(1.4)
                    .foregroundStyle(Brand.darkMuted)
                Spacer()
                Text(query.isEmpty ? "\(filtered.count) 本" : "\(filtered.count) 本匹配")
                    .font(.mono(10.5))
                    .foregroundStyle(Brand.darkMuted)
            }

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Brand.darkMuted)

                TextField("搜书名或作者", text: $query)
                    .font(.system(size: 14))
                    .foregroundStyle(Brand.paper)
                    .tint(Brand.paper)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.search)

                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(Brand.darkMuted)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("清除搜索")
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 42)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Brand.paper.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Brand.paper.opacity(0.16), lineWidth: 1)
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(BookStore.categories, id: \.self) { item in
                        Button {
                            category = item
                        } label: {
                            Text(item)
                                .font(.system(size: 13.5))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .foregroundStyle(item == category ? Brand.dark : Brand.paper)
                                .background(
                                    Capsule().fill(item == category ? Brand.paper : Color.clear)
                                )
                                .overlay(
                                    Capsule().stroke(item == category ? Brand.paper : Brand.paper.opacity(0.22), lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }

            if filtered.isEmpty {
                Text("没有匹配的书。\n换个关键词，或者切到「全部」。")
                    .font(.system(size: 13.5))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Brand.darkMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
            } else {
                VStack(spacing: 0) {
                    ForEach(filtered) { book in
                        bookRow(book)
                    }
                }
            }
        }
    }

    private func bookRow(_ book: ShopBook) -> some View {
        Button {
            selecting = book
        } label: {
            HStack(spacing: 14) {
                Text(String(book.title.prefix(1)))
                    .font(.serif(15))
                    .foregroundStyle(Brand.dark)
                    .frame(width: 44, height: 62)
                    .background(
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(cover(book.tone))
                    )

                VStack(alignment: .leading, spacing: 4) {
                    Text(book.title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Brand.paper)
                    HStack(spacing: 8) {
                        Text("\(book.author) · \(book.category)")
                            .font(.system(size: 11.5))
                            .foregroundStyle(Brand.darkMuted)
                        Text(book.stock)
                            .font(.mono(9.5))
                            .foregroundStyle(book.isOrderOnly ? Brand.accent : Brand.darkMuted)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .overlay(
                                Capsule().stroke(
                                    book.isOrderOnly ? Brand.accent.opacity(0.5) : Brand.paper.opacity(0.18),
                                    lineWidth: 1
                                )
                            )
                    }
                }

                Spacer(minLength: 8)

                Text("¥\(book.price)")
                    .font(.mono(13))
                    .foregroundStyle(Brand.paper.opacity(0.82))
            }
            .padding(.vertical, 13)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(Brand.paper.opacity(0.1))
                    .frame(height: 1)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: 我的预留

    private var reservationSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("我的预留")
                    .font(.mono(10.5))
                    .tracking(1.4)
                    .foregroundStyle(Brand.darkMuted)
                Spacer()
                Text("\(store.reservations.count) 单")
                    .font(.mono(10.5))
                    .foregroundStyle(Brand.darkMuted)
            }

            if store.reservations.isEmpty {
                Text("还没有预留。\n点上面的书，选一个到店时间就行。")
                    .font(.system(size: 13.5))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Brand.darkMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 26)
            } else {
                VStack(spacing: 0) {
                    ForEach(store.reservations) { reservation in
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(reservation.title)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Brand.paper)
                                Text("\(reservation.pickup) · \(reservation.name)")
                                    .font(.mono(10))
                                    .foregroundStyle(Brand.darkMuted)
                                Text("\(reservedOn(reservation.date)) 预留")
                                    .font(.mono(9.5))
                                    .foregroundStyle(Brand.darkMuted.opacity(0.75))
                            }
                            Spacer(minLength: 8)
                            Text(reservation.code)
                                .font(.mono(11))
                                .tracking(0.6)
                                .foregroundStyle(Brand.accent)
                            Button {
                                store.cancel(reservation)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(Brand.darkMuted)
                                    .frame(width: 26, height: 26)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 12)
                        .overlay(alignment: .bottom) {
                            Rectangle()
                                .fill(Brand.paper.opacity(0.1))
                                .frame(height: 1)
                        }
                    }
                }
            }
        }
    }

    // MARK: 预留表单

    private func reserveSheet(for book: ShopBook) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(book.title)
                        .font(.serif(20))
                        .foregroundStyle(Brand.ink)
                    Text("\(book.author) · ¥\(book.price) · \(book.stock)")
                        .font(.mono(10.5))
                        .foregroundStyle(Brand.muted)
                }
                Spacer()
                Button {
                    selecting = nil
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Brand.ink)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Brand.ink.opacity(0.06)))
                }
                .buttonStyle(.plain)
            }

            FieldBox("姓名") {
                TextField("怎么称呼你", text: $name)
                    .font(.system(size: 17))
            }

            FieldBox("手机") {
                TextField("11 位手机号", text: $phone)
                    .keyboardType(.numberPad)
                    .font(.system(size: 17))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("取书时间")
                    .font(.mono(10.5))
                    .tracking(1.2)
                    .foregroundStyle(Brand.muted)
                Picker("取书时间", selection: $pickup) {
                    ForEach(BookStore.pickupOptions, id: \.self) { option in
                        Text(option).tag(option)
                    }
                }
                .pickerStyle(.menu)
                .tint(Brand.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 8)
                .frame(height: 46)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Brand.paper)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Brand.rule, lineWidth: 1)
                )
            }

            if !errorText.isEmpty {
                Text(errorText)
                    .font(.mono(10.5))
                    .foregroundStyle(Brand.accent)
            }

            RoundButton(title: "预留这本书") {
                submit(book)
            }

            Text("预留后我们会把书留 48 小时，到店报手机号即可。不收费，也不需要注册。")
                .font(.system(size: 11.5))
                .lineSpacing(3)
                .foregroundStyle(Brand.muted)

            Spacer(minLength: 0)
        }
        .padding(20)
        .background(Brand.paper.ignoresSafeArea())
        .presentationDetents([.height(480), .large])
    }

    private func submit(_ book: ShopBook) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let digits = phone.filter { $0.isNumber }

        guard !trimmedName.isEmpty else {
            errorText = "写上你的称呼"
            return
        }
        guard digits.count == 11 else {
            errorText = "手机号需要 11 位"
            return
        }

        errorText = ""
        let code = store.reserve(book: book, name: trimmedName, phone: digits, pickup: pickup)
        selecting = nil
        name = ""
        phone = ""
        confirmation = "取书码 \(code)，\(pickup)。到店报手机号即可。"
    }

    private func reservedOn(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "M 月 d 日 HH:mm"
        return formatter.string(from: date)
    }

    private func cover(_ index: Int) -> Color {
        let tones: [Color] = [
            Color(red: 0.788, green: 0.627, blue: 0.541),
            Color(red: 0.604, green: 0.655, blue: 0.604),
            Color(red: 0.725, green: 0.659, blue: 0.529),
            Color(red: 0.553, green: 0.596, blue: 0.639),
            Color(red: 0.847, green: 0.804, blue: 0.722),
            Color(red: 0.659, green: 0.608, blue: 0.549)
        ]
        return tones[abs(index) % tones.count]
    }
}
