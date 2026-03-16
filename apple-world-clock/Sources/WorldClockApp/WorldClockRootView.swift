import SwiftUI
import apple_world_clock

@available(iOS 16.0, macOS 13.0, *)
struct WorldClockRootView: View {
    @ObservedObject var model: WorldClockAppViewModel
    @State private var showingSettings = false
    @State private var contactManagingCityID: UUID?
    #if os(iOS)
    @State private var editMode: EditMode = .inactive
    #endif

    var body: some View {
        NavigationStack {
            List {
                ForEach(model.snapshots, id: \.city.id) { snapshot in
                    VStack(alignment: .leading, spacing: 4) {
                        if model.isPinned(snapshot.city.id) {
                            Label("置顶", systemImage: "pin.fill")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                                .padding(.leading, 18)
                        }
                        NavigationLink {
                            CityDetailView(
                                cityID: snapshot.city.id,
                                timeText: snapshot.localTimeText,
                                dayLabel: snapshot.dayLabel,
                                offsetHours: snapshot.offsetHours,
                                displayStyle: model.contactDisplayStyle,
                                model: model
                            )
                        } label: {
                            CityClockRowView(
                                city: snapshot.city,
                                dayLabel: snapshot.dayLabel,
                                offsetHours: snapshot.offsetHours,
                                localTimeText: snapshot.localTimeText,
                                suitability: snapshot.suitability,
                                remoteHour: snapshot.remoteHour,
                                timeFontSize: model.timeFontSize
                            )
                        }
                        HomeContactPreview(
                            city: snapshot.city,
                            displayStyle: model.contactDisplayStyle
                        )
                        .padding(.leading, 18)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button {
                            contactManagingCityID = snapshot.city.id
                        } label: {
                            Text("联系人")
                        }
                        .tint(.blue)
                        Button {
                            model.togglePin(snapshot.city.id)
                        } label: {
                            Text(model.isPinned(snapshot.city.id) ? "取消置顶" : "置顶")
                        }
                        .tint(.orange)
                        Button(role: .destructive) {
                            model.removeCity(id: snapshot.city.id)
                        } label: {
                            Text("删除")
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 16))
                }
                .onMove(perform: model.moveCities)
            }
            .listStyle(.plain)
            .navigationTitle("World Clock")
            #if os(iOS)
            .environment(\.editMode, $editMode)
            #endif
            .toolbar {
                ToolbarItem(placement: leadingPlacement) {
                    Button("设置") {
                        showingSettings = true
                    }
                }
                ToolbarItem(placement: trailingPlacement) {
                    Button {
                        model.isPresentingAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $model.isPresentingAddSheet) {
                AddCityView(model: model)
            }
            .sheet(isPresented: $showingSettings) {
                AwakeSettingsView(model: model)
            }
            .sheet(isPresented: contactEditorPresented) {
                if let cityID = contactManagingCityID {
                    CityContactEditorView(cityID: cityID, model: model)
                }
            }
            .task {
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(30))
                    model.refreshNow()
                }
            }
        }
    }

    private var leadingPlacement: ToolbarItemPlacement {
#if os(iOS)
        return .topBarLeading
#else
        return .automatic
#endif
    }

    private var trailingPlacement: ToolbarItemPlacement {
#if os(iOS)
        return .topBarTrailing
#else
        return .primaryAction
#endif
    }

    private var contactEditorPresented: Binding<Bool> {
        Binding(
            get: { contactManagingCityID != nil },
            set: { presented in
                if !presented {
                    contactManagingCityID = nil
                }
            }
        )
    }
}

@available(iOS 16.0, macOS 13.0, *)
private struct AddCityView: View {
    @ObservedObject var model: WorldClockAppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var showingCustomCitySheet = false

    var body: some View {
        NavigationStack {
            List {
                if !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Section("找不到就自定义添加") {
                        Button {
                            showingCustomCitySheet = true
                        } label: {
                            Label("添加 “\(query)”", systemImage: "plus.circle")
                        }
                    }
                }

                Section("城市搜索结果") {
                    ForEach(filtered) { entry in
                        Button {
                            model.addCity(entry.cityClock)
                            dismiss()
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(entry.countryNameZh) - \(entry.cityNameEn)")
                                Text(entry.timeZoneID)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .searchable(text: $query, prompt: "搜索国家/城市")
            .navigationTitle("添加城市")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .sheet(isPresented: $showingCustomCitySheet) {
                CustomCityCreateView(
                    model: model,
                    initialCityName: query,
                    onDone: { dismiss() }
                )
            }
        }
    }

    private var filtered: [CitySearchEntry] {
        let existing = Set(model.state.cities.map { "\($0.timeZoneID)#\($0.cityNameEn.lowercased())" })
        return CityCatalog.search(query).filter { entry in
            !existing.contains("\(entry.timeZoneID)#\(entry.cityNameEn.lowercased())")
        }
    }
}

@available(iOS 16.0, macOS 13.0, *)
private struct CustomCityCreateView: View {
    @ObservedObject var model: WorldClockAppViewModel
    let initialCityName: String
    let onDone: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var countryName = "自定义"
    @State private var cityName = ""
    @State private var beijingOffsetHoursText = "0"

    var body: some View {
        NavigationStack {
            Form {
                Section("城市信息") {
                    TextField("国家（中文）", text: $countryName)
                    TextField("城市（英文）", text: $cityName)
                }

                Section("时区（必填）") {
                    TextField("相对北京时间（HRS），如 +2 / -5 / 0", text: $beijingOffsetHoursText)
                    Text(offsetSummary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if !isOffsetValid {
                        Text("请输入 -20 到 +6 的整数小时")
                            .font(.caption2)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("自定义城市")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let country = countryName.trimmingCharacters(in: .whitespacesAndNewlines)
                        let city = cityName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !country.isEmpty,
                              !city.isEmpty,
                              let timeZoneID = selectedZoneID else { return }
                        model.addCity(
                            CityClock(
                                countryNameZh: country,
                                cityNameEn: city,
                                timeZoneID: timeZoneID
                            )
                        )
                        dismiss()
                        onDone()
                    }
                    .disabled(!canSave)
                }
            }
            .onAppear {
                if !initialCityName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    cityName = initialCityName
                }
            }
        }
    }

    private var normalizedOffsetHours: Int? {
        TimeZoneOffsetFormatter.parseBeijingRelativeHours(beijingOffsetHoursText)
    }

    private var isOffsetValid: Bool {
        selectedZoneID != nil
    }

    private var canSave: Bool {
        !countryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        && !cityName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        && selectedZoneID != nil
    }

    private var selectedZoneID: String? {
        guard let offset = normalizedOffsetHours else { return nil }
        return TimeZoneOffsetFormatter.timeZoneID(relativeToBeijingHours: offset)
    }

    private var offsetSummary: String {
        guard let offset = normalizedOffsetHours else {
            return "北京时间 ±0HRS"
        }
        return "北京时间 \(TimeZoneOffsetFormatter.hourOffsetToken(hours: offset))"
    }
}

@available(iOS 16.0, macOS 13.0, *)
private struct AwakeSettingsView: View {
    @ObservedObject var model: WorldClockAppViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("我的清醒时段") {
                    Picker("开始", selection: $model.localAwakeStart) {
                        ForEach(0..<24, id: \.self) { hour in
                            Text(hourLabel(hour)).tag(hour)
                        }
                    }
                    Picker("结束", selection: $model.localAwakeEnd) {
                        ForEach(0..<24, id: \.self) { hour in
                            Text(hourLabel(hour)).tag(hour)
                        }
                    }
                }

                Section("城市默认清醒时段") {
                    Picker("开始", selection: $model.cityAwakeStart) {
                        ForEach(0..<24, id: \.self) { hour in
                            Text(hourLabel(hour)).tag(hour)
                        }
                    }
                    Picker("结束", selection: $model.cityAwakeEnd) {
                        ForEach(0..<24, id: \.self) { hour in
                            Text(hourLabel(hour)).tag(hour)
                        }
                    }
                }

                Section("时间字号") {
                    Stepper(value: $model.timeFontSize, in: 36...72, step: 2) {
                        Text("当前 \(Int(model.timeFontSize))")
                    }
                }

                Section("联系人展示") {
                    Picker("显示方式", selection: $model.contactDisplayStyle) {
                        Text("文字").tag(ContactDisplayStyle.text)
                        Text("图标").tag(ContactDisplayStyle.icon)
                        Text("图标 + 文字").tag(ContactDisplayStyle.iconAndText)
                    }
                }
            }
            .navigationTitle("清醒规则")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        model.applyAwakeSettings()
                        dismiss()
                    }
                }
            }
        }
    }

    private func hourLabel(_ hour: Int) -> String {
        String(format: "%02d:00", hour)
    }
}

@available(iOS 16.0, macOS 13.0, *)
private struct CityContactEditorView: View {
    private enum ContactInputKind: String, CaseIterable, Identifiable {
        case username
        case phone

        var id: String { rawValue }

        var title: String {
            switch self {
            case .username: return "用户名"
            case .phone: return "手机号"
            }
        }
    }

    let cityID: UUID
    @ObservedObject var model: WorldClockAppViewModel

    @Environment(\.dismiss) private var dismiss
    @State private var username = ""
    @State private var phone = ""
    @State private var platform: ContactPlatform = .telegram
    @State private var inputKind: ContactInputKind = .username

    private var city: CityClock? {
        model.city(id: cityID)
    }

    private var selectedRawValue: String {
        if platform == .telegram {
            switch inputKind {
            case .username: return username
            case .phone: return phone
            }
        }
        return ""
    }

    private var selectedValue: String {
        if platform == .telegram {
            return selectedRawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return platform.displayName
    }

    private var validationError: String? {
        guard platform == .telegram else {
            return nil
        }
        guard !selectedValue.isEmpty else {
            return "请填写\(inputKind.title)"
        }

        if inputKind == .phone {
            let digits = selectedValue.unicodeScalars.filter { CharacterSet.decimalDigits.contains($0) }
            if digits.count < 7 {
                return "手机号格式不正确"
            }
        }

        return platform.targetValidationError(selectedRawValue)
    }

    private var canSubmit: Bool {
        city != nil && validationError == nil
    }

    private var recentTargets: [String] {
        guard platform == .telegram else {
            return []
        }
        let all = model.recentTargets(for: platform, excludingCityID: cityID)
        switch inputKind {
        case .username:
            return all.filter { value in
                let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
                return !trimmed.isEmpty && trimmed.rangeOfCharacter(from: CharacterSet.decimalDigits.inverted) != nil
            }
        case .phone:
            return all.filter { value in
                let digits = value.unicodeScalars.filter { CharacterSet.decimalDigits.contains($0) }
                return digits.count >= 7
            }
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("已有联系人") {
                    if let city, city.contacts.isEmpty {
                        Text("暂无联系人")
                            .foregroundStyle(.secondary)
                    } else if let city {
                        ForEach(city.contacts) { contact in
                            HStack {
                                Text(contactDisplayText(contact))
                                Spacer()
                                Button("删除") {
                                    model.removeContact(cityID: cityID, contactID: contact.id)
                                }
                                .buttonStyle(.borderless)
                                .foregroundStyle(.red)
                            }
                        }
                    } else {
                        Text("城市不存在")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("新增联系人") {
                    Picker("App", selection: $platform) {
                        ForEach(ContactPlatform.allCases, id: \.self) { app in
                            Text(app.displayName).tag(app)
                        }
                    }
                    if platform == .telegram {
                        Picker("使用字段", selection: $inputKind) {
                            ForEach(ContactInputKind.allCases) { kind in
                                Text(kind.title).tag(kind)
                            }
                        }
                        .pickerStyle(.segmented)

                        if inputKind == .username {
                            TextField("用户名", text: $username)
                                .autocorrectionDisabled()
                        } else {
                            TextField("手机号", text: $phone)
                                .autocorrectionDisabled()
                        }
                        Text("先在 App 里复制用户名或手机号，再粘贴到这里。")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("非 Telegram 仅保存 App 快捷入口。")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    if let validationError {
                        Text(validationError)
                            .font(.caption2)
                            .foregroundStyle(.red)
                    }
                }

                if platform == .telegram {
                    Section("快捷模板") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(platform.quickExamples, id: \.self) { example in
                                    Button(example) {
                                        if inputKind == .phone {
                                            phone = example
                                        } else {
                                            username = example
                                        }
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                }
                            }
                        }
                    }

                    if !recentTargets.isEmpty {
                        Section("最近使用") {
                            ForEach(recentTargets, id: \.self) { item in
                                Button(item) {
                                    if inputKind == .phone {
                                        phone = item
                                    } else {
                                        username = item
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("城市联系人")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("添加") {
                        model.addContact(
                            to: cityID,
                            label: selectedValue,
                            platform: platform,
                            target: selectedRawValue
                        )
                        if platform == .telegram {
                            if inputKind == .phone {
                                phone = ""
                            } else {
                                username = ""
                            }
                        }
                    }
                    .disabled(!canSubmit)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let city {
                    Text(city.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 8)
                }
            }
        }
    }

    private func contactDisplayText(_ contact: CityContact) -> String {
        if contact.platform == .telegram {
            return "\(contact.platform.displayName) · \(contact.label)"
        }
        return contact.platform.displayName
    }
}

@available(iOS 16.0, macOS 13.0, *)
private struct CityDetailView: View {
    let cityID: UUID
    let timeText: String
    let dayLabel: String
    let offsetHours: Int
    let displayStyle: ContactDisplayStyle
    @ObservedObject var model: WorldClockAppViewModel

    private var city: CityClock? {
        model.city(id: cityID)
    }

    private var holiday: HolidayItem? {
        guard let city else { return nil }
        return HolidayCatalog.currentHoliday(for: city)
    }

    var body: some View {
        List {
            Section("城市") {
                if let city {
                    Text("\(city.timeZoneID) · \(dayLabel), \(ClockEngine.offsetLabel(hours: offsetHours)) · \(timeText)")
                }
            }

            Section("联系人") {
                if let city, city.contacts.isEmpty {
                    Text("暂无联系人")
                        .foregroundStyle(.secondary)
                } else if let city {
                    ForEach(city.contacts) { contact in
                        if let url = contact.platform.launchURL(target: contact.target) {
                            Link(destination: url) {
                                ContactShortcutLabel(contact: contact, displayStyle: displayStyle)
                            }
                        }
                    }
                } else {
                    Text("城市不存在")
                        .foregroundStyle(.secondary)
                }
            }

            Section("当前节日") {
                if let holiday {
                    HStack {
                        Text("\(holiday.name) (\(holiday.dateText))")
                        Spacer()
                        if let wikiURL = holiday.wikiURL, let url = URL(string: wikiURL) {
                            Link("Wiki", destination: url)
                        }
                    }
                } else {
                    Text("今日无节假日")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(city?.cityNameEn ?? "City")
    }
}

@available(iOS 16.0, macOS 13.0, *)
private struct HomeContactPreview: View {
    let city: CityClock
    let displayStyle: ContactDisplayStyle

    private var preview: CityContactPreview {
        CityContactPreview.make(from: city.contacts, limit: 2)
    }

    var body: some View {
        if preview.visibleContacts.isEmpty {
            EmptyView()
        } else {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(preview.visibleContacts) { contact in
                    if let url = contact.platform.launchURL(target: contact.target) {
                        Link(destination: url) {
                            ContactShortcutLabel(contact: contact, displayStyle: displayStyle)
                        }
                        .buttonStyle(.plain)
                    }
                }
                if preview.overflowCount > 0 {
                    Text("+\(preview.overflowCount)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

@available(iOS 16.0, macOS 13.0, *)
private struct ContactShortcutLabel: View {
    let contact: CityContact
    let displayStyle: ContactDisplayStyle

    var body: some View {
        HStack(spacing: 6) {
            if displayStyle != .text {
                Image(systemName: contact.platform.symbolName)
                    .font(.caption)
            }
            if displayStyle != .icon {
                Text(displayTitle)
                    .font(.caption)
                    .lineLimit(1)
            }
        }
        .foregroundStyle(.red)
    }

    private var displayTitle: String {
        if contact.platform == .telegram {
            return "\(contact.platform.displayName) · \(contact.label)"
        }
        return contact.platform.displayName
    }
}
