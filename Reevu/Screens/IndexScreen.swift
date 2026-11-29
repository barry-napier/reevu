import SwiftData
import SwiftUI

/// The index of collections (custom lists), and each list when opened.
struct IndexScreen: View {
    @Query(sort: \JournalCollection.createdAt) private var lists: [JournalCollection]
    @Environment(\.palette) private var p
    @Environment(\.modelContext) private var context
    @Environment(AppState.self) private var app
    @State private var adding = false
    @State private var newTitle = ""

    var body: some View {
        Group {
            if let id = app.openCollection, let list = lists.first(where: { $0.persistentModelID == id }) {
                CollectionPage(list: list)
            } else {
                index
            }
        }
        .alert("New collection", isPresented: $adding) {
            TextField("Books to read", text: $newTitle)
            Button("Cancel", role: .cancel) { newTitle = "" }
            Button("Add") {
                let title = newTitle.trimmingCharacters(in: .whitespaces)
                if !title.isEmpty {
                    let list = JournalCollection(title: title)
                    context.insert(list)
                    app.openCollection = list.persistentModelID
                }
                newTitle = ""
            }
        }
    }

    private var index: some View {
        VStack(alignment: .leading, spacing: 0) {
            PageTitle(title: "Index", subtitle: "Collections · \(lists.count)")

            VStack(spacing: 0) {
                ForEach(Array(lists.enumerated()), id: \.element.id) { i, list in
                    Button { app.openCollection = list.persistentModelID } label: {
                        HStack(spacing: 10) {
                            DayNum(n: i + 1).frame(width: 28, alignment: .leading)
                            Tick(height: 18).frame(width: 14)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(list.title).font(.manrope(15, .medium)).foregroundStyle(p.ink)
                                Text("\(list.items?.count ?? 0) items").font(.manrope(11)).foregroundStyle(p.ink3)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 11)).foregroundStyle(p.ink3)
                        }
                        .padding(.vertical, 12)
                        .overlay(alignment: .bottom) { RuleLine(soft: true) }
                    }
                    .buttonStyle(TapStyle())
                    .contextMenu {
                        Button("Delete Collection", systemImage: "trash", role: .destructive) { context.delete(list) }
                    }
                }
                DashedButton(title: "+ New collection") { adding = true }.padding(.top, 14)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
    }
}

private struct CollectionPage: View {
    let list: JournalCollection
    @Environment(\.palette) private var p
    @Environment(\.modelContext) private var context
    @Environment(AppState.self) private var app
    @State private var draft = ""
    @FocusState private var typing: Bool

    var body: some View {
        let items = list.sortedItems
        VStack(alignment: .leading, spacing: 0) {
            Button { app.openCollection = nil } label: {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.left").font(.system(size: 12))
                    Caps("Index", size: 11, weight: .semibold, tracking: 0.12, color: p.ink2)
                }
                .foregroundStyle(p.ink2)
                .padding(.vertical, 6)
            }
            .buttonStyle(TapStyle())
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 8)

            VStack(alignment: .leading, spacing: 0) {
                DisplayText(list.title, size: 56).padding(.bottom, 4)
                Caps("\(items.count) items", size: 11, weight: .semibold, tracking: 0.16).padding(.bottom, 20)
                RuleLine()
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(items) { item in
                        Button { withAnimation { item.done.toggle() } } label: {
                            HStack(alignment: .top, spacing: 12) {
                                BulletGlyph(kind: item.done ? .done : .task)
                                    .foregroundStyle(item.done ? p.ink3 : p.ink)
                                    .padding(.top, 5)
                                Text(item.text)
                                    .font(.manrope(15))
                                    .foregroundStyle(item.done ? p.ink3 : p.ink)
                                    .strikethrough(item.done, color: p.ink3)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .multilineTextAlignment(.leading)
                            }
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(TapStyle())
                        .contextMenu {
                            Button("Delete", systemImage: "trash", role: .destructive) { context.delete(item) }
                        }
                    }
                    HStack(spacing: 12) {
                        Image(systemName: "plus").font(.system(size: 10, weight: .medium))
                            .foregroundStyle(p.ink4).frame(width: 13)
                        TextField("new item", text: $draft)
                            .textFieldStyle(.plain)
                            .font(.manrope(15))
                            .foregroundStyle(p.ink)
                            .focused($typing)
                            .onSubmit(add)
                    }
                    .padding(.vertical, 9)
                }
                .padding(.vertical, 10)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
    }

    private func add() {
        let text = draft.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        let item = CollectionItem(text: text)
        context.insert(item)
        item.collection = list
        draft = ""
        typing = true
    }
}
