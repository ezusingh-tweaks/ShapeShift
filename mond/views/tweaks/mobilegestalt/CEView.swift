//
//  CEView.swift
//  ShapeShift
//
//  Created by ruter on 17.08.26.
//

import SwiftUI
import PartyUI

enum ce_type: String, CaseIterable, Identifiable {
    case str, int, bool, data
    var id: String { rawValue }

    var label: String {
        switch self {
            case .str: NSLocalizedString("type_string", tableName: "CEView", comment: "")
            case .int: NSLocalizedString("type_integer", tableName: "CEView", comment: "")
            case .bool: NSLocalizedString("type_boolean", tableName: "CEView", comment: "")
            case .data: NSLocalizedString("type_data_base64", tableName: "CEView", comment: "")
        }
    }

    static func from(_ value: Any?) -> ce_type {
        switch value {
            case is String: .str
            case let n as NSNumber:
                CFGetTypeID(n) == CFBooleanGetTypeID() ? .bool : .int
            case is Data: .data
            default: .str
        }
    }
}

func ce_encode(_ value: Any?, as type: ce_type) -> String {
    switch type {
        case .str:
            value as? String ?? ""
        case .int:
            (value as? NSNumber)?.stringValue ?? ""
        case .bool:
            ((value as? NSNumber)?.boolValue == true) ? "true" : "false"
        case .data:
            (value as? Data)?.base64EncodedString() ?? ""
    }
}

func ce_parse(_ text: String, as type: ce_type) throws -> Any {
    let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
    
    switch type {
        case .str:
            return text
        case .int:
            guard let v = Int64(t) else { throw ce_err.bad_val(NSLocalizedString("invalid_integer", tableName: "CEView", comment: "")) }
            return NSNumber(value: v)
        case .bool:
            switch t.lowercased() {
                case "true", "1", "yes": return NSNumber(value: true)
                case "false", "0", "no": return NSNumber(value: false)
                default: throw ce_err.bad_val(NSLocalizedString("enter_true_false", tableName: "CEView", comment: ""))
            }
        case .data:
            guard let d = Data(base64Encoded: t) else { throw ce_err.bad_val(NSLocalizedString("invalid_base64", tableName: "CEView", comment: "")) }
            return d
    }
}

enum ce_err: LocalizedError {
    case bad_val(String)

    var errorDescription: String? {
        switch self {
            case .bad_val(let m): m
        }
    }
}

struct CEView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var search = ""
    @State private var editing: CEField?
    @State private var showing_add = false
    @State private var showing_library = false

    private var keys: [String] {
        let cache = mg_dict_now["CacheExtra"] as? [String: Any] ?? [:]
        let all = cache.keys.sorted()
        guard !search.isEmpty else { return all }
        
        return all.filter {
            $0.localizedCaseInsensitiveContains(search) ||
            ce_summary(cache[$0]).localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        List {
            if keys.isEmpty {
                Text(search.isEmpty ? NSLocalizedString("no_cache_extra_fields", tableName: "CEView", comment: "") : NSLocalizedString("no_results", tableName: "CEView", comment: ""))
                    .foregroundStyle(.secondary)
            } else {
                ForEach(keys, id: \.self) { key in
                    let cache = mg_dict_now["CacheExtra"] as? [String: Any] ?? [:]
                    Button { editing = CEField(key: key, value: cache[key]) } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(key)                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Text(ce_summary(cache[key]))
                                    .monospaced()
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            
                            Spacer()
                            
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .onDelete { offsets in
                    guard let cache = mg_dict_now["CacheExtra"] as? NSMutableDictionary else { return }
                    let sorted = keys
                    for i in offsets {
                        cache.removeObject(forKey: sorted[i])
                    }
                    
                    mg_dict_now["CacheExtra"] = cache
                }
            }
        }
        .searchable(text: $search, prompt: NSLocalizedString("search_for_keys_or_values", tableName: "CEView", comment: ""))
        .navigationTitle("CacheExtra")
        .onAppear() {
            mg_load()
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack {
                    Button {
                        showing_library = true
                    } label: {
                        Image(systemName: "books.vertical")
                    }

                    Button {
                        showing_add = true
                    } label: {
                        Image(systemName: "plus")
                    }

                    Button {
                        save()
                    } label: {
                        Image(systemName: "checkmark")
                    }
                }
            }
        }
        .sheet(item: $editing) { field in
            CEEditSheet(key: field.key, value: field.value) { key, value in
                guard let cache = mg_dict_now["CacheExtra"] as? NSMutableDictionary else { return }
                cache[key] = value
                mg_dict_now["CacheExtra"] = cache
            }
        }
        .sheet(isPresented: $showing_add) {
            CEAddSheet { key, value in
                guard let cache = mg_dict_now["CacheExtra"] as? NSMutableDictionary else { return }
                cache[key] = value
                mg_dict_now["CacheExtra"] = cache
            }
        }
        .sheet(isPresented: $showing_library) {
            CELibrarySheet { item in
                guard let cache = mg_dict_now["CacheExtra"] as? NSMutableDictionary else { return }
                for (k, v) in item.pairs { cache[k] = v }
                mg_dict_now["CacheExtra"] = cache
            }
        }
    }

    private func save() {
        do {
            let data = try PropertyListSerialization.data(fromPropertyList: mg_dict_now, format: .xml, options: 0)
            try mg_write(data)
            
            AlertinatorLocalized.shared.alert(
                title: NSLocalizedString("saved", tableName: "CEView", comment: ""),
                body: NSLocalizedString("you_must_respring", tableName: "CEView", comment: ""),
                actionLabel: NSLocalizedString("respring", comment: ""),
                action: {
                    state.respring()
                }
            )
        } catch {
            AlertinatorLocalized.shared.alert(title: NSLocalizedString("save_failed", comment: ""), body: error.localizedDescription)
        }
    }
}

private struct CEField: Identifiable {
    let key: String
    let value: Any?
    var id: String { key }
}

private struct CEEditSheet: View {
    @Environment(\.dismiss) private var dismiss

    let key: String
    let save: (String, Any) -> Void

    @State private var type: ce_type
    @State private var text: String
    @State private var error: String?

    init(key: String, value: Any?, save: @escaping (String, Any) -> Void) {
        self.key = key
        self.save = save
        let t = ce_type.from(value)
        _type = State(initialValue: t)
        _text = State(initialValue: ce_encode(value, as: t))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(NSLocalizedString("type", tableName: "CEView", comment: "")) {
                    Picker(NSLocalizedString("type", tableName: "CEView", comment: ""), selection: $type) {
                        ForEach(ce_type.allCases) { t in Text(t.label).tag(t) }
                    }
                    .pickerStyle(.menu)
                    .onChange(of: type) { _, _ in
                        error = nil
                    }
                }
                Section(NSLocalizedString("value", tableName: "CEView", comment: "")) {
                    TextEditor(text: $text)
                        .font(.system(.body, design: .monospaced))
                        .frame(minHeight: 120)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
                if let error {
                    Section { Text(error).foregroundStyle(.red) }
                }
            }
            .navigationTitle(key)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(NSLocalizedString("cancel", comment: "")) { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(NSLocalizedString("done", comment: "")) {
                        do {
                            save(key, try ce_parse(text, as: type))
                            dismiss()
                        } catch {
                            self.error = error.localizedDescription
                        }
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

private struct CEAddSheet: View {
    @Environment(\.dismiss) private var dismiss

    let save: (String, Any) -> Void

    @State private var key = ""
    @State private var type: ce_type = .str
    @State private var text = ""
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section(NSLocalizedString("key", tableName: "CEView", comment: "")) {
                    TextField(NSLocalizedString("key_name", tableName: "CEView", comment: ""), text: $key)
                        .font(.system(.body, design: .monospaced))
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
                Section(NSLocalizedString("type", tableName: "CEView", comment: "")) {
                    Picker(NSLocalizedString("type", tableName: "CEView", comment: ""), selection: $type) {
                        ForEach(ce_type.allCases) { t in Text(t.label).tag(t) }
                    }
                    .pickerStyle(.menu)
                }
                Section(NSLocalizedString("value", tableName: "CEView", comment: "")) {
                    TextEditor(text: $text)
                        .font(.system(.body, design: .monospaced))
                        .frame(minHeight: 100)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
                if let error {
                    Section { Text(error).foregroundStyle(.red) }
                }
            }
            .navigationTitle(NSLocalizedString("add_field", tableName: "CEView", comment: ""))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(NSLocalizedString("cancel", comment: "")) { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(NSLocalizedString("add", tableName: "CEView", comment: "")) {
                        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else {
                            error = NSLocalizedString("key_cant_be_empty", tableName: "CEView", comment: "")
                            return
                        }
                        guard (mg_dict_now["CacheExtra"] as? [String: Any])?[trimmed] == nil else {
                            error = NSLocalizedString("key_already_exist", tableName: "CEView", comment: "")
                            return
                        }
                        do {
                            save(trimmed, try ce_parse(text, as: type))
                            dismiss()
                        } catch {
                            self.error = error.localizedDescription
                        }
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

private func ce_summary(_ value: Any?) -> String {
    switch value {
    case let s as String: s.isEmpty ? NSLocalizedString("empty_str", tableName: "CEView", comment: "") : s
    case let n as NSNumber:
        CFGetTypeID(n) == CFBooleanGetTypeID()
            ? (n.boolValue ? "true" : "false")
            : n.stringValue
    case let d as Data: String(format: NSLocalizedString("data_bytes", tableName: "CEView", comment: ""), d.count)
    default: String(describing: value ?? "nil")
    }
}

// MARK: - Known Keys Library (ShapeShift)
//
// A catalog of MobileGestalt keys that are verified in the wild: every entry
// below is a key used as a standalone CacheExtra write in this app's own
// GestaltView tweaks and/or in leminlimez/Nugget's tweak loader. No unknown or
// guessed keys are included — an unverified key can do nothing or corrupt the
// cache. To add a key you discovered yourself, use the "+" (Add Field) button.

struct GestaltLibraryItem: Identifiable {
    let id = UUID()
    let category: String
    let label: String
    let note: String
    let pairs: [(String, Int)]   // CacheExtra key -> Integer value
}

let gestalt_library: [GestaltLibraryItem] = [
    // Software / UI
    .init(category: "Software & UI", label: "Dynamic Island Capability",
          note: "Enables the Dynamic Island UI on devices without it.",
          pairs: [("YlEtTtHlNesRBMal1CqRaA", 1)]),
    .init(category: "Software & UI", label: "Always-On Display",
          note: "Enables AOD. Can increase burn-in risk on unsupported panels.",
          pairs: [("2OOJf1VhaM7NxfRok3HbWQ", 1), ("j8/Omm6s1lsmTDFsXjsBfA", 1)]),
    .init(category: "Software & UI", label: "AOD Vibrancy",
          note: "Fixes incorrect rendering of the Always-On Display.",
          pairs: [("ykpu7qyhqFweVMKtxNylWA", 1)]),
    .init(category: "Software & UI", label: "Disable Wallpaper Parallax",
          note: "Stops the wallpaper moving when you tilt the device.",
          pairs: [("UIParallaxCapability", 0)]),
    .init(category: "Software & UI", label: "Liquid Glass Low-Performance Mode",
          note: "Intended for iOS 26+. Enables the low-performance Liquid Glass mode.",
          pairs: [("SAGvsp6O6kAQ4fEfDJpC4Q", 1)]),
    .init(category: "Software & UI", label: "Boot & Shutdown Chime",
          note: "Adds the chime sound on power on / shut down.",
          pairs: [("QHxt+hGLaBPbQJbXiUJX3w", 1)]),
    .init(category: "Software & UI", label: "Charge Limit Menu",
          note: "Reveals the charge-limit setting. Actual limiting depends on hardware.",
          pairs: [("37NVydb//GP/GrhuTN+exg", 1)]),

    // Hardware
    .init(category: "Hardware", label: "Tap to Wake",
          note: "For devices (e.g. iPhone SE) where tap-to-wake is otherwise absent.",
          pairs: [("yZf3GTRMGTuwSV/lD7Cagw", 1)]),
    .init(category: "Hardware", label: "Camera Control",
          note: "Exposes iPhone 16 Camera Control settings and capabilities.",
          pairs: [("CwvKxM2cEogD3p+HYgaW0Q", 1), ("oOV1jhJbdV3AddkcCg0AEA", 1)]),
    .init(category: "Hardware", label: "Action Button",
          note: "Reveals the Action Button settings page.",
          pairs: [("cT44WE1EohiwRzhsZ8xEsw", 1)]),
    .init(category: "Hardware", label: "Collision SOS",
          note: "Reveals collision-detection options in SOS settings.",
          pairs: [("HCzWusHQwZDea6nNhaKndw", 1)]),
    .init(category: "Hardware", label: "Pulse Width Modulation",
          note: "Exposes the PWM capability flag.",
          pairs: [("6IejgN+1Fmu5/QrZFOIeNw", 1)]),

    // Eligibility
    .init(category: "Eligibility", label: "Security Research Device Mode",
          note: "Flags the device as an Apple Security Research Device (iOS 26+).",
          pairs: [("XYlJKKkj2hztRP1NWWnhlw", 1)]),
    .init(category: "Eligibility", label: "Apple Intelligence",
          note: "Sets the Apple Intelligence eligibility flag. See the Eligibility tab for the full spoof procedure.",
          pairs: [("A62OafQ85EJAiiqKn4agtg", 1)]),

    // iPadOS
    .init(category: "iPadOS", label: "Stage Manager Support",
          note: "Flags the device as Stage Manager capable.",
          pairs: [("qeaj75wk3HF4DwQ8qbIi7g", 1)]),
    .init(category: "iPadOS", label: "Apple Pencil Settings",
          note: "Reveals the Apple Pencil settings page.",
          pairs: [("yhHcB0iH0d1XzPO/CFd3ow", 1)]),

    // Internal (Apple debug)
    .init(category: "Internal", label: "Apple Internal Install",
          note: "Flags the build as an Apple-internal install. Exposes hidden options; can be unstable.",
          pairs: [("EqrsVvjcYDdxHBiQmGhAWw", 1)]),
    .init(category: "Internal", label: "Internal Storage View",
          note: "Enables the internal storage debugging view.",
          pairs: [("LBJfwOEzExRxzlAnSuI7eg", 1)]),

    // Disable / Revert — same verified keys, set to 0. Useful for turning a
    // capability back off (e.g. AOD for battery) without a full revert.
    .init(category: "Disable / Revert", label: "Disable Dynamic Island",
          note: "Turns the Dynamic Island capability back off.",
          pairs: [("YlEtTtHlNesRBMal1CqRaA", 0)]),
    .init(category: "Disable / Revert", label: "Disable Always-On Display",
          note: "Turns AOD off — useful to reclaim battery.",
          pairs: [("2OOJf1VhaM7NxfRok3HbWQ", 0), ("j8/Omm6s1lsmTDFsXjsBfA", 0)]),
    .init(category: "Disable / Revert", label: "Disable Boot & Shutdown Chime",
          note: "Silences the power on / shut down chime.",
          pairs: [("QHxt+hGLaBPbQJbXiUJX3w", 0)]),
    .init(category: "Disable / Revert", label: "Disable Charge Limit Menu",
          note: "Hides the charge-limit setting again.",
          pairs: [("37NVydb//GP/GrhuTN+exg", 0)]),
    .init(category: "Disable / Revert", label: "Disable Action Button",
          note: "Hides the Action Button settings page.",
          pairs: [("cT44WE1EohiwRzhsZ8xEsw", 0)]),
    .init(category: "Disable / Revert", label: "Disable Collision SOS",
          note: "Hides the collision-detection SOS options.",
          pairs: [("HCzWusHQwZDea6nNhaKndw", 0)]),
    .init(category: "Disable / Revert", label: "Disable Tap to Wake",
          note: "Turns the tap-to-wake capability back off.",
          pairs: [("yZf3GTRMGTuwSV/lD7Cagw", 0)]),
    .init(category: "Disable / Revert", label: "Disable Camera Control",
          note: "Hides the Camera Control settings and capability.",
          pairs: [("CwvKxM2cEogD3p+HYgaW0Q", 0), ("oOV1jhJbdV3AddkcCg0AEA", 0)]),
    .init(category: "Disable / Revert", label: "Disable Stage Manager",
          note: "Removes the Stage Manager capability flag.",
          pairs: [("qeaj75wk3HF4DwQ8qbIi7g", 0)]),
    .init(category: "Disable / Revert", label: "Re-enable Wallpaper Parallax",
          note: "Restores wallpaper parallax (undo of the Disable Parallax tweak).",
          pairs: [("UIParallaxCapability", 1)]),
]

struct CELibrarySheet: View {
    @Environment(\.dismiss) private var dismiss

    let add: (GestaltLibraryItem) -> Void

    @State private var search = ""
    @State private var added: Set<UUID> = []

    private var categories: [String] {
        var seen: [String] = []
        for item in gestalt_library where !seen.contains(item.category) {
            seen.append(item.category)
        }
        return seen
    }

    private func items(in category: String) -> [GestaltLibraryItem] {
        gestalt_library.filter { item in
            guard item.category == category else { return false }
            guard !search.isEmpty else { return true }
            return item.label.localizedCaseInsensitiveContains(search)
                || item.note.localizedCaseInsensitiveContains(search)
                || item.pairs.contains { $0.0.localizedCaseInsensitiveContains(search) }
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Tap a feature to add its MobileGestalt key(s) to CacheExtra, then press the checkmark on the previous screen to save and respring. Every key here is community-verified.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                ForEach(categories, id: \.self) { category in
                    let rows = items(in: category)
                    if !rows.isEmpty {
                        Section(category) {
                            ForEach(rows) { item in
                                Button {
                                    add(item)
                                    added.insert(item.id)
                                } label: {
                                    HStack(alignment: .top) {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(item.label)
                                                .foregroundStyle(.primary)
                                            Text(item.note)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                            Text(item.pairs.map { $0.0 }.joined(separator: ", "))
                                                .font(.caption2)
                                                .monospaced()
                                                .foregroundStyle(.tertiary)
                                                .lineLimit(1)
                                                .truncationMode(.middle)
                                        }

                                        Spacer()

                                        Image(systemName: added.contains(item.id) ? "checkmark.circle.fill" : "plus.circle")
                                            .foregroundStyle(added.contains(item.id) ? Color.green : Color("AccentColor"))
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .searchable(text: $search, prompt: "Search known keys")
            .navigationTitle("Known Keys")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }
}
