//
//  AppListView.swift
//  merlot_tracking_app
//

import SwiftUI

struct AppListView<Item: Identifiable, HeaderContent: View, EmptyContent: View, RowContent: View>: View {
    let items: [Item]
    let onRefresh: () -> Void
    private let headerContent: HeaderContent?
    private let emptyContent: EmptyContent
    private let rowContent: (Item) -> RowContent

    init(
        items: [Item],
        onRefresh: @escaping () -> Void = {},
        @ViewBuilder headerContent: () -> HeaderContent?,
        @ViewBuilder emptyContent: () -> EmptyContent,
        @ViewBuilder rowContent: @escaping (Item) -> RowContent
    ) {
        self.items = items
        self.onRefresh = onRefresh
        self.headerContent = headerContent()
        self.emptyContent = emptyContent()
        self.rowContent = rowContent
    }

    var body: some View {
        List {
            if let headerContent {
                headerContent
            }

            if items.isEmpty {
                emptyContent
                    .listRowBackground(Color.clear)
            } else {
                ForEach(items) { item in
                    rowContent(item)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(AppColors.neutralBackground)
        .tint(AppColors.primary)
        .refreshable {
            onRefresh()
        }
    }
}
