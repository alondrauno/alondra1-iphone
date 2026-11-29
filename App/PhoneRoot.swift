import Alondra1Kit
import Alondra1UI
import SwiftUI

/// The four tabs of the Android app: My Day, Planned, Lists, Notes (SHELL-NAV-01).
enum Tab: String, CaseIterable, Identifiable {
    case myDay = "myday", planned = "planned", lists = "lists", notes = "notes"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .myDay: return "My Day"
        case .planned: return "Planned"
        case .lists: return "Lists"
        case .notes: return "Notes"
        }
    }
    var symbol: String {
        switch self {
        case .myDay: return "sun.max"
        case .planned: return "calendar"
        case .lists: return "list.bullet"
        case .notes: return "note.text"
        }
    }
}

/// Modules beyond To-do and Notes, reached from the module switcher in every tab's toolbar.
enum PhoneModule: String, Identifiable, CaseIterable {
    case mail = "Mail", calendar = "Calendar", contacts = "Contacts"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .mail: return "envelope"
        case .calendar: return "calendar"
        case .contacts: return "person.crop.circle"
        }
    }
}

struct PhoneRoot: View {
    @Environment(AppModel.self) var model
    @Environment(\.colorScheme) var scheme
    let contacts: ContactsSource
    @State var tab: Tab
    @State private var module: PhoneModule?
    @State private var showSearch = false
    @State private var showSettings = false
    @State private var showPlan = false
    @State private var openTask: String?
    @State private var openNote: String?
    @State private var plannedMode = 0
    let select: String?

    init(contacts: ContactsSource, initialTab: Tab, select: String?) {
        self.contacts = contacts
        _tab = State(initialValue: initialTab)
        self.select = select
    }

    var body: some View {
        let p = model.palette
        TabView(selection: $tab) {
            ForEach(Tab.allCases) { t in
                NavigationStack {
                    screen(t)
                        .background(WorkspaceBackground(enabled: model.showBackground && t != .notes))
                        .toolbar { toolbar }
                        .navigationDestination(item: $openTask) { id in TaskDetailView(taskId: id).navigationTitle("Task").navigationBarTitleDisplayMode(.inline) }
                        .navigationDestination(item: $openNote) { id in NoteScreen(noteId: id, touch: true).navigationBarTitleDisplayMode(.inline) }
                }
                .tabItem { Label(t.title, systemImage: t.symbol) }
                .tag(t)
                .accessibilityIdentifier("tab-\(t.rawValue)")
            }
        }
        .tint(p.accent)
        .overlay(alignment: .bottom) { UndoBar().padding(.bottom, 52) }
        .environment(\.palette, p)
        .preferredColorScheme(model.theme.colorScheme)
        .onAppear {
            model.systemIsDark = scheme == .dark
            applySelection()
        }
        .onChange(of: scheme) { _, s in model.systemIsDark = s == .dark }
        .onChange(of: model.route) { _, r in route(r) }
        .sheet(item: $module) { m in moduleSheet(m).environment(model).environment(\.palette, p).preferredColorScheme(model.theme.colorScheme) }
        .sheet(isPresented: $showSearch) {
            NavigationStack { SearchSheet { hit in showSearch = false; open(hit) } }
                .environment(model).environment(\.palette, p).preferredColorScheme(model.theme.colorScheme)
        }
        .sheet(isPresented: $showSettings) {
            NavigationStack { SettingsView(compact: true).toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showSettings = false } } } }
                .environment(model).environment(\.palette, p).preferredColorScheme(model.theme.colorScheme)
        }
        .sheet(isPresented: $showPlan) { PlanForMeView().environment(model).environment(\.palette, p).preferredColorScheme(model.theme.colorScheme) }
        .fullScreenCover(isPresented: Binding(get: { !model.onboarded }, set: { _ in })) {
            WelcomeView().environment(model).environment(\.palette, p).preferredColorScheme(model.theme.colorScheme)
        }
    }

    @ViewBuilder func screen(_ t: Tab) -> some View {
        switch t {
        case .myDay:
            TaskListView(source: .view(.myDay), selection: $openTask, compact: true)
        case .planned:
            VStack(spacing: 0) {
                Picker("View", selection: $plannedMode) { Text("List").tag(0); Text("Calendar").tag(1) }
                    .pickerStyle(.segmented).padding(.horizontal, Space.screen).padding(.top, Space.s)
                    .accessibilityIdentifier("planned-mode")
                if plannedMode == 0 { TaskListView(source: .view(.planned), selection: $openTask, compact: true) }
                else { CalendarView(compact: true) { id in openTask = id } }
            }
        case .lists:
            ListsTab(openTask: $openTask)
        case .notes:
            NotesTab(openNote: $openNote)
        }
    }

    @ToolbarContentBuilder var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Menu {
                Button { module = nil } label: { Label("To-do and Notes", systemImage: "checklist") }
                ForEach(PhoneModule.allCases) { m in Button { module = m } label: { Label(m.rawValue, systemImage: m.symbol) } }
            } label: {
                HStack(spacing: 6) {
                    BrandImages.logo.resizable().frame(width: 24, height: 24)
                    Image(systemName: "chevron.down").font(.caption2.weight(.semibold))
                }
            }
            .accessibilityLabel("Switch module")
            .accessibilityHint("Mail, Calendar, Contacts")
            .accessibilityIdentifier("module-switcher")
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button { showPlan = true } label: { Image(systemName: "sparkles") }.accessibilityLabel("Plan for me")
            Button { showSearch = true } label: { Image(systemName: "magnifyingglass") }.accessibilityLabel("Search").accessibilityIdentifier("search")
            Button { showSettings = true } label: { Image(systemName: "gearshape") }.accessibilityLabel("Settings").accessibilityIdentifier("settings")
        }
    }

    @ViewBuilder func moduleSheet(_ m: PhoneModule) -> some View {
        NavigationStack {
            Group {
                switch m {
                case .mail: MailUnavailableView()
                case .calendar: CalendarView(compact: true) { id in module = nil; openTask = id }
                case .contacts: ContactsView(source: contacts, compact: true)
                }
            }
            .background(model.palette.chrome)
            .navigationTitle(m.rawValue)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { module = nil } } }
        }
    }

    func open(_ hit: SearchHit) {
        switch hit.kind {
        case .task: tab = .lists; openTask = hit.objectId
        case .note: tab = .notes; openNote = hit.objectId
        case .event: module = .calendar; model.route = .event(hit.objectId)
        default: break
        }
    }

    func route(_ r: Route?) {
        guard let r else { return }
        switch r {
        case .task(let id): openTask = id; model.route = nil
        case .note(let id): tab = .notes; openNote = id; model.route = nil
        case .event: if module != .calendar && !(tab == .planned && plannedMode == 1) { module = .calendar }
        }
    }

    /// UI tests open a screen directly: a task or note by title, a module, Settings, search or the calendar.
    func applySelection() {
        guard let select else { return }
        if select == "calendar" { tab = .planned; plannedMode = 1 }
        else if let m = PhoneModule.allCases.first(where: { $0.rawValue.lowercased() == select }) { module = m }
        else if select == "settings" { showSettings = true }
        else if select == "plan" { showPlan = true }
        else if select == "search" { showSearch = true }
        else if let t = model.tasks.first(where: { $0.title == select }) { openTask = t.id }
        else if let n = model.notes.first(where: { $0.title == select }) { tab = .notes; openNote = n.id }
    }
}

/// Lists tab: smart views and lists; a list opens its tasks (TODO-LIST-01…03).
struct ListsTab: View {
    @Environment(AppModel.self) var model
    @Binding var openTask: String?
    @State private var source: TaskSource?
    var body: some View {
        ListsManager { source = $0 }
            .navigationTitle("Lists")
            .navigationDestination(item: $source) { s in
                TaskListView(source: s, selection: $openTask, compact: true)
                    .background(WorkspaceBackground(enabled: model.showBackground))
                    .navigationBarTitleDisplayMode(.inline)
            }
    }
}

/// Notes tab: the chooser (All notes, Favorites, folders, Archive, Trash) as a menu above the list.
struct NotesTab: View {
    @Environment(AppModel.self) var model
    @Environment(\.palette) var p
    @Binding var openNote: String?
    @State private var scope: NotesScope = .all
    @State private var showScopes = false
    var body: some View {
        NotesList(scope: scope, selection: $openNote, compact: true)
            .background(p.chrome)
            .safeAreaInset(edge: .top) {
                HStack {
                    Button { showScopes = true } label: {
                        Label(model.scopeTitle(scope), systemImage: "folder").font(.subheadline.weight(.medium))
                    }
                    .accessibilityIdentifier("notes-scope")
                    Spacer()
                }
                .padding(.horizontal, Space.screen).padding(.top, 4)
            }
            .sheet(isPresented: $showScopes) {
                NavigationStack {
                    NotesScopes(scope: $scope) { showScopes = false }
                        .navigationTitle("Notes")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showScopes = false } } }
                }
                .environment(model).environment(\.palette, p)
                .presentationDetents([.medium, .large])
            }
    }
}

struct SearchSheet: View {
    @Environment(\.dismiss) var dismiss
    @State private var query = ""
    let open: (SearchHit) -> Void
    var body: some View {
        SearchView(query: $query, open: open)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search tasks, notes, events")
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .onAppear { if let q = ProcessInfo.processInfo.environment["ALONDRA1_QUERY"] { query = q } }
    }
}
