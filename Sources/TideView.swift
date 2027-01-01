import SwiftUI

struct TideView: View {
    @StateObject private var store = TideStore()
    @State private var amountText = ""
    @State private var note = ""
    @State private var category = TideStore.categories[0]
    @State private var budgetPrompt = false
    @State private var budgetInput = ""
    @State private var depositPrompt = false
    @State private var depositInput = "500"
    @FocusState private var amountFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                summary
                entry
                if !store.monthTransactions.isEmpty {
                    breakdown
                }
                ledger
                goal
            }
            .padding(18)
        }
        .background(Brand.paper.ignoresSafeArea())
        .navigationTitle("潮汐")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Brand.paper, for: .navigationBar)
        .scrollDismissesKeyboard(.interactively)
        .alert("月度预算", isPresented: $budgetPrompt) {
            TextField("例如 6000", text: $budgetInput)
                .keyboardType(.numberPad)
            Button("取消", role: .cancel) {}
            Button("保存") {
                let cleaned = budgetInput
                    .replacingOccurrences(of: ",", with: "")
                    .replacingOccurrences(of: "¥", with: "")
                    .trimmingCharacters(in: .whitespaces)
                if let value = Double(cleaned), value > 0 {
                    store.setBudget(value)
                }
            }
        } message: {
            Text("预算只影响进度条与「剩余」的算法，不会改动已记录的账目。")
        }
    }

    // MARK: 本月概览

    private var summary: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    Text(store.monthTitle)
                        .font(.mono(10.5))
                        .tracking(1.4)
                        .foregroundStyle(Brand.muted)

                    Spacer()

                    monthStep("chevron.left", enabled: true) { store.stepMonth(-1) }
                    monthStep("chevron.right", enabled: !store.isCurrentMonth) { store.stepMonth(1) }
                }

                Text(money(store.monthTotal))
                    .font(.serif(42))
                    .foregroundStyle(Brand.ink)
                    .padding(.top, 2)

                if store.isCurrentMonth {
                    Button {
                        budgetInput = String(Int(store.budget))
                        budgetPrompt = true
                    } label: {
                        HStack(spacing: 5) {
                            Text("预算 \(money(store.budget, decimals: false)) · 已用 \(Int((store.usedRatio * 100).rounded()))% · 剩余 \(money(max(0, store.budget - store.monthTotal), decimals: false))")
                                .font(.mono(11))
                                .foregroundStyle(Brand.muted)
                            Image(systemName: "pencil")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(Brand.muted)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("修改月度预算")
                    .padding(.top, 6)

                    budgetBar
                        .padding(.top, 16)

                    weekChart
                        .padding(.top, 18)
                } else {
                    Text("共 \(store.monthTransactions.count) 笔")
                        .font(.mono(11))
                        .foregroundStyle(Brand.muted)
                        .padding(.top, 6)
                }
            }
        }
    }

    private func monthStep(_ icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(enabled ? Brand.ink2 : Brand.muted.opacity(0.45))
                .frame(width: 26, height: 26)
                .background(Circle().fill(Brand.card))
                .overlay(Circle().stroke(Brand.rule, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(icon == "chevron.left" ? "上一个月" : "下一个月")
    }

    private var budgetBar: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Brand.rule)
                Capsule()
                    .fill(Brand.accent)
                    .frame(width: max(0, proxy.size.width * store.usedRatio))
            }
        }
        .frame(height: 6)
    }

    private var weekChart: some View {
        HStack(alignment: .bottom, spacing: 6) {
            ForEach(Array(store.lastSevenDays.indices), id: \.self) { index in
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(barColor(store.lastSevenDays[index]))
                    .frame(maxWidth: .infinity)
                    .frame(height: barHeight(store.lastSevenDays[index]))
            }
        }
        .frame(height: 62, alignment: .bottom)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Brand.rule)
                .frame(height: 1)
                .offset(y: 6)
        }
    }

    private var weekMax: Double {
        max(store.lastSevenDays.max() ?? 0, 1)
    }

    private func barHeight(_ value: Double) -> CGFloat {
        max(4, 58 * value / weekMax)
    }

    private func barColor(_ value: Double) -> Color {
        value >= weekMax && value > 0 ? Brand.accent : Brand.ink.opacity(0.14)
    }

    // MARK: 记一笔

    private var entry: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionLabel("记一笔")
                Spacer()
                Text(todayText)
                    .font(.mono(10.5))
                    .foregroundStyle(Brand.muted)
            }

            CardBox {
                VStack(alignment: .leading, spacing: 14) {
                    FieldBox("金额") {
                        TextField("0.00", text: $amountText)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 17))
                            .focused($amountFocused)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("分类")
                            .font(.mono(10.5))
                            .tracking(1.2)
                            .foregroundStyle(Brand.muted)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(TideStore.categories, id: \.self) { name in
                                    ChipButton(
                                        title: name,
                                        isOn: name == category,
                                        dot: categoryColor(name)
                                    ) {
                                        category = name
                                    }
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }

                    FieldBox("备注") {
                        TextField("例如：午餐", text: $note)
                            .font(.system(size: 17))
                    }

                    RoundButton(title: "存下这一笔") {
                        commit()
                    }
                    .padding(.top, 2)
                }
            }
        }
    }

    private func commit() {
        let cleaned = amountText
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "¥", with: "")
        guard let value = Double(cleaned), value > 0 else {
            amountFocused = true
            return
        }
        store.add(
            amount: (value * 100).rounded() / 100,
            category: category,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        store.showCurrentMonth()
        amountText = ""
        note = ""
        amountFocused = false
    }

    // MARK: 分类占比

    private var breakdown: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionLabel("分类占比")
                Spacer()
                Text(store.monthTitle)
                    .font(.mono(10.5))
                    .foregroundStyle(Brand.muted)
            }

            CardBox {
                VStack(spacing: 13) {
                    ForEach(store.categoryBreakdown) { item in
                        HStack(spacing: 10) {
                            Circle()
                                .fill(categoryColor(item.name))
                                .frame(width: 7, height: 7)

                            Text(item.name)
                                .font(.system(size: 13))
                                .foregroundStyle(Brand.ink2)
                                .frame(width: 36, alignment: .leading)

                            GeometryReader { proxy in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Brand.rule.opacity(0.55))
                                    Capsule()
                                        .fill(categoryColor(item.name))
                                        .frame(width: max(3, proxy.size.width * ratio(item.total)))
                                }
                            }
                            .frame(height: 6)

                            Text("\(Int((ratio(item.total) * 100).rounded()))%")
                                .font(.mono(10))
                                .foregroundStyle(Brand.muted)
                                .frame(width: 32, alignment: .trailing)

                            Text(money(item.total, decimals: false))
                                .font(.mono(10.5))
                                .foregroundStyle(Brand.ink2)
                                .frame(width: 64, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    private func ratio(_ value: Double) -> Double {
        store.monthTotal > 0 ? value / store.monthTotal : 0
    }

    // MARK: 账单

    private var ledger: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionLabel("账单")
                Spacer()
                Text("\(store.monthTransactions.count) 笔")
                    .font(.mono(10.5))
                    .foregroundStyle(Brand.muted)
            }

            if store.monthTransactions.isEmpty {
                Text(ledgerEmptyText)
                    .font(.system(size: 13.5))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Brand.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 26)
            } else {
                VStack(spacing: 0) {
                    ForEach(store.monthTransactions) { transaction in
                        row(for: transaction)
                    }
                }
            }
        }
    }

    private func row(for transaction: TideTransaction) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(categoryColor(transaction.category))
                .frame(width: 8, height: 8)

            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.category)
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(Brand.ink)
                Text(subtitle(for: transaction))
                    .font(.mono(10.5))
                    .foregroundStyle(Brand.muted)
            }

            Spacer(minLength: 8)

            Text("−" + money(transaction.amount))
                .font(.mono(14))
                .foregroundStyle(Brand.ink)

            Button {
                store.remove(transaction)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Brand.muted)
                    .frame(width: 26, height: 26)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 11)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Brand.rule.opacity(0.7))
                .frame(height: 1)
        }
    }

    private func subtitle(for transaction: TideTransaction) -> String {
        let text = timeText(transaction.date)
        return transaction.note.isEmpty ? text : text + " · " + transaction.note
    }

    // MARK: 储蓄目标

    private var goal: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionLabel("储蓄目标")
                Spacer()
                Text("每月 \(money(store.goalMonthly, decimals: false))")
                    .font(.mono(10.5))
                    .foregroundStyle(Brand.muted)
            }

            CardBox {
                HStack(spacing: 18) {
                    ZStack {
                        Circle()
                            .stroke(Brand.rule, lineWidth: 10)
                        Circle()
                            .trim(from: 0, to: store.goalRatio)
                            .stroke(Brand.accent, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text("\(Int((store.goalRatio * 100).rounded()))%")
                            .font(.serif(20))
                            .foregroundStyle(Brand.ink)
                    }
                    .frame(width: 92, height: 92)

                    VStack(alignment: .leading, spacing: 7) {
                        Text("已存 \(money(store.goalSaved, decimals: false)) / 目标 \(money(store.goalTarget, decimals: false))")
                            .font(.mono(10.5))
                            .foregroundStyle(Brand.muted)

                        Text("还差 \(money(max(0, store.goalTarget - store.goalSaved), decimals: false))")
                            .font(.mono(10.5))
                            .foregroundStyle(Brand.muted)

                        RoundButton(title: "存入一笔", filled: false) {
                            depositInput = "500"
                            depositPrompt = true
                        }
                        .frame(width: 124)
                    }

                    Spacer(minLength: 0)
                }
            }
            .alert("存入金额", isPresented: $depositPrompt) {
                TextField("例如 500", text: $depositInput)
                    .keyboardType(.numberPad)
                Button("取消", role: .cancel) {}
                Button("存入") {
                    let cleaned = depositInput
                        .replacingOccurrences(of: ",", with: "")
                        .replacingOccurrences(of: "¥", with: "")
                        .trimmingCharacters(in: .whitespaces)
                    if let value = Double(cleaned), value > 0 {
                        store.deposit(value)
                    }
                }
            } message: {
                Text("超过目标的部分会被截断到目标金额。")
            }
        }
    }

    // MARK: 工具

    private func categoryColor(_ name: String) -> Color {
        switch name {
        case "餐饮":
            return Brand.accent
        case "交通":
            return Brand.ink
        case "日用":
            return Color(red: 0.553, green: 0.596, blue: 0.639)
        case "娱乐":
            return Color(red: 0.290, green: 0.420, blue: 0.322)
        default:
            return Brand.muted
        }
    }

    private func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm"
        return formatter.string(from: date)
    }

    private var todayText: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "M 月 d 日"
        return "今天 · " + formatter.string(from: Date())
    }

    private var ledgerEmptyText: String {
        store.isCurrentMonth
            ? "这个月还没有记账。\n上面输入金额，十秒就能记下第一笔。"
            : "\(store.monthTitle) 没有记账记录。"
    }
}
