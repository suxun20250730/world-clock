import SwiftUI
import apple_world_clock

@available(iOS 16.0, macOS 13.0, *)
struct WorldClockRootView: View {
    @ObservedObject var model: WorldClockAppViewModel
    @State private var showingSettings = false
    @State private var noteEditingCity: CityClock?
    #if os(iOS)
    @State private var editMode: EditMode = .inactive
    #endif

    var body: some View {
        NavigationStack {
            List {
                ForEach(model.snapshots, id: \.city.id) { snapshot in
                    NavigationLink {
                        CityDetailView(
                            city: snapshot.city,
                            timeText: snapshot.localTimeText,
                            dayLabel: snapshot.dayLabel,
                            offsetHours: snapshot.offsetHours
                        )
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            if model.isPinned(snapshot.city.id) {
                                Label("置顶", systemImage: "pin.fill")
                                    .font(.caption2)
                                    .foregroundStyle(.orange)
                            }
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
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button {
                            noteEditingCity = snapshot.city
                        } label: {
                            Text("备注")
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
                    .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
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
                #if os(iOS)
                ToolbarItem(placement: .principal) {
                    Button(editMode == .active ? "完成排序" : "排序") {
                        withAnimation {
                            editMode = editMode == .active ? .inactive : .active
                        }
                    }
                    .font(.caption)
                }
                #endif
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
            .sheet(item: $noteEditingCity) { city in
                CityNoteEditorView(
                    city: city,
                    onSave: { text in
                        model.updateCityNote(id: city.id, note: text)
                    }
                )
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
    @State private var zoneQuery = ""
    @State private var selectedZoneID = TimeZone.current.identifier

    var body: some View {
        NavigationStack {
            Form {
                Section("城市信息") {
                    TextField("国家（中文）", text: $countryName)
                    TextField("城市（英文）", text: $cityName)
                }

                Section("时区（必选）") {
                    TextField("搜索时区，如 America/Chicago", text: $zoneQuery)
                    Picker("选择时区", selection: $selectedZoneID) {
                        ForEach(filteredTimeZones, id: \.self) { zone in
                            Text(zone).tag(zone)
                        }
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
                        guard !country.isEmpty, !city.isEmpty else { return }
                        model.addCity(
                            CityClock(
                                countryNameZh: country,
                                cityNameEn: city,
                                timeZoneID: selectedZoneID
                            )
                        )
                        dismiss()
                        onDone()
                    }
                }
            }
            .onAppear {
                if !initialCityName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    cityName = initialCityName
                }
            }
        }
    }

    private var filteredTimeZones: [String] {
        CityCatalog.searchTimeZoneIDs(zoneQuery).prefix(80).map { $0 }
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
private struct CityNoteEditorView: View {
    let city: CityClock
    let onSave: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var noteText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section(city.displayName) {
                    TextField("写点备注（如：客户已入睡）", text: $noteText, axis: .vertical)
                        .lineLimit(3...5)
                }
            }
            .navigationTitle("城市备注")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        onSave(noteText)
                        dismiss()
                    }
                }
            }
            .onAppear {
                noteText = city.note ?? ""
            }
        }
    }
}

@available(iOS 16.0, macOS 13.0, *)
private struct CityDetailView: View {
    let city: CityClock
    let timeText: String
    let dayLabel: String
    let offsetHours: Int

    private var holiday: HolidayItem? {
        HolidayCatalog.currentHoliday(for: city)
    }

    var body: some View {
        List {
            Section("城市") {
                Text("\(city.timeZoneID) · \(dayLabel), \(ClockEngine.offsetLabel(hours: offsetHours)) · \(timeText)")
            }

            Section("备注") {
                Text(city.note?.isEmpty == false ? city.note! : "暂无备注")
                    .foregroundStyle(city.note?.isEmpty == false ? .red : .secondary)
                if let appLink = NoteAppRouter.detect(from: city.note) {
                    Link("打开 \(appLink.appName)", destination: appLink.url)
                        .font(.subheadline.weight(.semibold))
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
        .navigationTitle(city.cityNameEn)
    }
}
