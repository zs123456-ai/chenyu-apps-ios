import SwiftUI

@main
struct ChenYuAppsApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .tint(Brand.ink)
        }
    }
}

struct RootView: View {
    var body: some View {
        NavigationStack {
            HomeScreen()
        }
    }
}

enum AppKind {
    case tide
    case album
    case book
}

struct HomeScreen: View {
    var body: some View {
        ZStack {
            Brand.paper.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("三个应用")
                        .font(.serif(24))
                        .foregroundStyle(Brand.ink)
                    Text("THREE APPS · 原型演示")
                        .font(.mono(10))
                        .tracking(1.8)
                        .foregroundStyle(Brand.muted)
                }

                Spacer(minLength: 24)

                HStack(alignment: .top, spacing: 18) {
                    NavigationLink {
                        TideView()
                    } label: {
                        AppTile(title: "潮汐", kind: .tide)
                    }

                    NavigationLink {
                        AlbumView()
                    } label: {
                        AppTile(title: "拾光", kind: .album)
                    }

                    NavigationLink {
                        BookstoreView()
                    } label: {
                        AppTile(title: "北岸书店", kind: .book)
                    }
                }
                .buttonStyle(.plain)

                Spacer(minLength: 24)

                VStack(alignment: .leading, spacing: 8) {
                    Rectangle()
                        .fill(Brand.rule)
                        .frame(height: 1)
                        .padding(.bottom, 6)
                    Text("潮汐 · 记账　拾光 · 家庭相册　北岸 · 书店")
                    Text("数据保存在本机，卸载应用会一并清除。")
                }
                .font(.mono(10.5))
                .foregroundStyle(Brand.muted)
            }
            .padding(22)
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

struct AppTile: View {
    let title: String
    let kind: AppKind

    var body: some View {
        VStack(spacing: 9) {
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(background)
                content
            }
            .aspectRatio(1, contentMode: .fit)
            .shadow(color: Brand.ink.opacity(0.14), radius: 11, y: 8)
            .overlay(alignment: .topTrailing) {
                if kind == .book {
                    Rectangle()
                        .fill(Brand.accent)
                        .frame(width: 13, height: 13)
                        .padding(11)
                }
            }

            Text(title)
                .font(.system(size: 12.5))
                .foregroundStyle(Brand.ink2)
        }
        .frame(maxWidth: .infinity)
    }

    private var background: Color {
        switch kind {
        case .tide:
            return Brand.card
        case .album:
            return Color(red: 0.788, green: 0.627, blue: 0.541)
        case .book:
            return Brand.dark
        }
    }

    @ViewBuilder
    private var content: some View {
        switch kind {
        case .tide:
            HStack(alignment: .bottom, spacing: 4) {
                bar(16)
                bar(26, accent: true)
                bar(20)
                bar(32)
            }
        case .album:
            ZStack {
                Circle()
                    .fill(Color(red: 0.969, green: 0.957, blue: 0.925))
                    .frame(width: 20, height: 20)
                    .offset(x: -10, y: -12)
                Image(systemName: "mountain.2.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(Color(red: 0.969, green: 0.957, blue: 0.925))
                    .offset(y: 7)
            }
        case .book:
            Text("北")
                .font(.serif(30))
                .foregroundStyle(Brand.paper)
        }
    }

    private func bar(_ height: CGFloat, accent: Bool = false) -> some View {
        RoundedRectangle(cornerRadius: 2, style: .continuous)
            .fill(accent ? Brand.accent : Brand.ink)
            .frame(width: 7, height: height)
    }
}
