//
//  ExpenseView.swift
//  merlot_tracking_app
//

import SwiftUI
import Domain

struct ExpenseView: View {
    @StateObject private var presenter: ExpensePresenter
    @State private var isSearchVisible = false
    @State private var showsAllEntries = false
    @State private var isPresentingEntries = false
    @State private var isPresentingCategoryEditor = false
    @State private var categoryBeingEdited: ExpenseCategory?
    @State private var categoryToDelete: ExpenseCategory?
    @State private var isDeletingCategory = false
    @State private var categoryError: String?
    @State private var categoryName = ""
    @State private var isSavingCategory = false
    @State private var categoryEditorError: String?

    init(presenter: ExpensePresenter) {
        _presenter = StateObject(wrappedValue: presenter)
    }

    var body: some View {
        ScrollViewReader { proxy in
            ZStack(alignment: .bottomTrailing) {
                VStack(spacing: 0) {
                    dashboardHeader
                    content(scrollProxy: proxy)
                }
                .background(AppColors.neutralBackground)

                if presenter.state == .loaded {
                    addExpenseBubble
                        .padding(.trailing, 22)
                        .padding(.bottom, 28)
                }

                if let toast = presenter.toast, !presenter.isPresentingCategories {
                    AppToastView(kind: toast.kind, title: toast.title, message: toast.message) {
                        presenter.clearToast()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(1)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .tint(AppColors.primary)
            .animation(.easeOut(duration: 0.2), value: presenter.toast)
        }
        .task {
            presenter.onAppear()
        }
        .sheet(isPresented: $presenter.isPresentingForm) {
            expenseForm
                .presentationCornerRadius(24)
                .presentationBackground(.white)
        }
        .sheet(isPresented: $presenter.isPresentingCategories) {
            categoryManagementSheet
        }
        .sheet(isPresented: $isPresentingEntries) {
            allEntriesSheet
        }
        .task(id: presenter.toast) {
            guard let toast = presenter.toast else { return }
            // Auto-dismiss success/info toasts; keep danger toasts persistent
            guard toast.kind != .danger else { return }
            try? await Task.sleep(for: .seconds(3))
            presenter.clearToast()
        }
    }

    // MARK: - Category management (the Expense VIPER View owns its child sheets)

    private var categoryManagementSheet: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let categoryError {
                    InlineErrorView(message: categoryError)
                        .padding(.horizontal)
                }

                AppListView(
                    items: sortedCategories,
                    headerContent: {
                        Section {
                            Button(action: beginCreatingCategory) {
                                Label {
                                    Text(MerlotTrackingAppStrings.Expenses.addCustomCategory)
                                } icon: {
                                    MerlotTrackingAppAsset.icPlus.swiftUIImage
                                        .resizable()
                                        .renderingMode(.template)
                                        .scaledToFit()
                                        .frame(width: 20, height: 20)
                                }
                            }
                            .accessibilityIdentifier("category.add")
                        }
                    },
                    emptyContent: { EmptyView() },
                    rowContent: categoryRow
                )
                .disabled(isDeletingCategory)
            }
            .background(AppColors.neutralBackground)
            .navigationTitle(MerlotTrackingAppStrings.Expenses.categories)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(MerlotTrackingAppStrings.Common.done) {
                        presenter.isPresentingCategories = false
                    }
                    .disabled(isDeletingCategory)
                }
            }
            .alert(
                MerlotTrackingAppStrings.Category.deleteTitle,
                isPresented: isConfirmingCategoryDeletion,
                presenting: categoryToDelete
            ) { category in
                Button(MerlotTrackingAppStrings.Common.delete, role: .destructive) {
                    deleteCategory(category)
                }
                Button(MerlotTrackingAppStrings.Common.cancel, role: .cancel) {}
            } message: { category in
                Text(MerlotTrackingAppStrings.Category.deleteConfirmation(categoryDisplayName(for: category)))
            }
        }
        .sheet(isPresented: $isPresentingCategoryEditor) {
            categoryEditorSheet
        }
        .interactiveDismissDisabled(isDeletingCategory)
        .presentationDetents([.medium, .large])
        .presentationCornerRadius(24)
        .presentationBackground(.white)
    }

    private var categoryEditorSheet: some View {
        AppFormView(
            title: categoryBeingEdited == nil
                ? MerlotTrackingAppStrings.Expenses.addCustomCategory
                : MerlotTrackingAppStrings.Category.edit,
            cancelTitle: MerlotTrackingAppStrings.Common.cancel,
            saveTitle: MerlotTrackingAppStrings.Common.save,
            onSave: saveCategory
        ) {
            Section {
                TextField(MerlotTrackingAppStrings.Expenses.categoryName, text: $categoryName)
                    .textFieldStyle(AppTextFieldStyle())
                    .textInputAutocapitalization(.words)
                    .submitLabel(.done)
                    .onSubmit(saveCategory)
                    .accessibilityIdentifier("category.name")

                if let categoryEditorError {
                    InlineErrorView(message: categoryEditorError)
                }
            }
        }
        .disabled(isSavingCategory)
        .interactiveDismissDisabled(isSavingCategory)
        .onAppear {
            categoryName = categoryBeingEdited?.name ?? ""
            categoryEditorError = nil
        }
    }

    private var sortedCategories: [ExpenseCategory] {
        presenter.categories.sorted {
            categoryDisplayName(for: $0).localizedCaseInsensitiveCompare(categoryDisplayName(for: $1)) == .orderedAscending
        }
    }

    private var isConfirmingCategoryDeletion: Binding<Bool> {
        Binding(
            get: { categoryToDelete != nil },
            set: { if !$0 { categoryToDelete = nil } }
        )
    }

    private func categoryRow(_ category: ExpenseCategory) -> some View {
        let displayName = categoryDisplayName(for: category)
        return HStack(spacing: 12) {
            ExpenseCategoryIcon(category: category.kind)
                .accessibilityHidden(true)

            Text(displayName)
                .font(.body.weight(.semibold))
                .foregroundStyle(AppColors.neutralContent)

            Spacer(minLength: 0)

            if category.isCustom {
                Menu {
                    Button(MerlotTrackingAppStrings.Common.edit) {
                        beginEditingCategory(category)
                    }
                    Button(MerlotTrackingAppStrings.Common.delete, role: .destructive) {
                        categoryError = nil
                        categoryToDelete = category
                    }
                } label: {
                    MerlotTrackingAppAsset.icMoreHorizontal.swiftUIImage
                        .resizable()
                        .renderingMode(.template)
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(MerlotTrackingAppStrings.Category.actions(displayName))
            }
        }
    }

    private func beginCreatingCategory() {
        categoryError = nil
        categoryBeingEdited = nil
        categoryName = ""
        categoryEditorError = nil
        isPresentingCategoryEditor = true
    }

    private func beginEditingCategory(_ category: ExpenseCategory) {
        categoryError = nil
        categoryBeingEdited = category
        categoryName = category.name
        categoryEditorError = nil
        isPresentingCategoryEditor = true
    }

    private func saveCategory() {
        guard !isSavingCategory else { return }
        categoryEditorError = nil
        isSavingCategory = true
        Task {
            defer { isSavingCategory = false }
            do {
                try await presenter.saveCategory(named: categoryName, editing: categoryBeingEdited)
                isPresentingCategoryEditor = false
            } catch {
                categoryEditorError = error.localizedDescription
            }
        }
    }

    private func deleteCategory(_ category: ExpenseCategory) {
        guard !isDeletingCategory else { return }
        isDeletingCategory = true
        Task {
            defer { isDeletingCategory = false }
            do {
                try await presenter.deleteCategory(category)
            } catch {
                categoryError = error.localizedDescription
            }
        }
    }

    private var dashboardHeader: some View {
        HStack {
            Text(MerlotTrackingAppStrings.Expenses.overview)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(AppColors.neutralContent)
            Spacer()
            Menu {
                Text(presenter.user.email)
                Divider()
                Button(MerlotTrackingAppStrings.Expenses.signOut, role: .destructive) {
                    presenter.logout()
                }
            } label: {
                MerlotTrackingAppAsset.icProfile.swiftUIImage
                    .resizable()
                    .renderingMode(.template)
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .padding(8)
                    .background(AppColors.primary, in: Circle())
            }
            .accessibilityLabel(MerlotTrackingAppStrings.Expenses.accountMenuAccessibility)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 14)
        .background(AppColors.neutralWhite)
    }

    @ViewBuilder
    private func content(scrollProxy: ScrollViewProxy) -> some View {
        switch presenter.state {
        case .idle, .loading:
            LoadingStateView(message: MerlotTrackingAppStrings.Expenses.loading)

        case .failed(let message):
            ErrorStateView(
                title: MerlotTrackingAppStrings.Expenses.unableToLoad,
                message: message,
                actionTitle: MerlotTrackingAppStrings.Common.tryAgain,
                action: presenter.refresh
            )

        case .loaded:
            expenseList(scrollProxy: scrollProxy)
        }
    }

    private func expenseList(scrollProxy: ScrollViewProxy) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                summaryCards
                quickActions
                latestEntries(scrollProxy: scrollProxy)
            }
            .padding(.top, 16)
            // Keep the last row clear of the floating add action.
            .padding(.bottom, 172)
        }
        .background(AppColors.neutralBackground)
        .refreshable {
            presenter.refresh()
        }
    }

    private var summaryCards: some View {
        LazyVGrid(
            columns: [GridItem(.flexible()), GridItem(.flexible())],
            spacing: 12,
            
        ) {
            overviewCard(title: MerlotTrackingAppStrings.Expenses.totalSpending, value: CurrencyFormatter.string(from: presenter.totalAmount), highlighted: false)
            overviewCard(title: MerlotTrackingAppStrings.Expenses.thisMonth, value: CurrencyFormatter.string(from: presenter.monthlyAmount), highlighted: true)
        }
        .padding(.horizontal, 20)
    }

    private func overviewCard(title: String, value: String, highlighted: Bool) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            MerlotTrackingAppAsset.icWallet.swiftUIImage
                .resizable()
                .renderingMode(.template)
                .foregroundStyle(highlighted ? .white : AppColors.neutralContent)
                .frame(width: 24, height: 24)
            Text(title)
                .font(.system(size: 14))
                .foregroundStyle(highlighted ? .white : AppColors.neutralContent)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            Text(value)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(highlighted ? .white : AppColors.neutralContent)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(highlighted ? AnyShapeStyle(AppColors.gradientBrand) : AnyShapeStyle(AppColors.neutralWhite))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: AppColors.toastShadow, radius: 20, y: 8)
    }

    private var quickActions: some View {
        VStack(spacing: 16) {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 96), spacing: 8)],
                spacing: 8
            ) {
                quickAction(
                    title: MerlotTrackingAppStrings.Expenses.search,
                    icon: MerlotTrackingAppAsset.icSearch.swiftUIImage,
                    highlighted: isSearchVisible,
                    action: toggleSearch
                )
                .accessibilityIdentifier("expense.toggleSearch")
                quickAction(title: MerlotTrackingAppStrings.Expenses.categories, icon: MerlotTrackingAppAsset.icNotes.swiftUIImage) {
                    manageCategories()
                }
                .accessibilityIdentifier("expense.manageCategories")
                quickAction(title: MerlotTrackingAppStrings.Expenses.entries, icon: MerlotTrackingAppAsset.icTask.swiftUIImage) {
                    showsAllEntries = true
                    isPresentingEntries = true
                }
                .accessibilityIdentifier("expense.entries")
            }
        }
        .padding(20)
        .background(AppColors.neutralWhite, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func manageCategories() {
        presenter.isPresentingCategories = true
    }

    private func toggleSearch() {
        if isSearchVisible {
            presenter.searchText = ""
            withAnimation {
                isSearchVisible = false
            }
        } else {
            withAnimation {
                isSearchVisible = true
            }
        }
    }

    private func quickAction(title: String, icon: Image, highlighted: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                icon
                    .resizable()
                    .renderingMode(.template)
                    .foregroundStyle(highlighted ? .white : AppColors.neutralContent)
                    .frame(width: 20, height: 20)
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(1)
                    .allowsTightening(true)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(highlighted ? .white : AppColors.neutralContent)
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(highlighted ? AnyShapeStyle(AppColors.gradientBrand) : AnyShapeStyle(AppColors.neutralBackground))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var allEntriesSheet: some View {
        NavigationStack {
            Group {
                if presenter.visibleExpenses.isEmpty {
                    VStack(spacing: 12) {
                        MerlotTrackingAppAsset.icTask.swiftUIImage
                            .resizable()
                            .renderingMode(.template)
                            .foregroundStyle(AppColors.neutralGray)
                            .frame(width: 32, height: 32)
                        Text(MerlotTrackingAppStrings.Expenses.noExpenses)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(AppColors.neutralGray)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(32)
                    .background(AppColors.neutralBackground)
                } else {
                    List {
                        ForEach(presenter.visibleExpenses) { expense in
                            expenseRow(expense)
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .background(AppColors.neutralBackground)
                }
            }
            .navigationTitle(MerlotTrackingAppStrings.Expenses.entries)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(MerlotTrackingAppStrings.Common.done) {
                        isPresentingEntries = false
                    }
                }
            }
        }
        .presentationDetents([.large])
        .presentationCornerRadius(24)
        .presentationBackground(.white)
    }

    private func latestEntries(scrollProxy: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            if isSearchVisible {
                TextField(MerlotTrackingAppStrings.Expenses.searchExpenses, text: $presenter.searchText)
                    .textFieldStyle(AppTextFieldStyle())
                    .padding(.horizontal, 20)
                    .accessibilityIdentifier("expense.searchField")
            }

            HStack {
                Text(MerlotTrackingAppStrings.Expenses.latestEntries)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(AppColors.neutralContent)
                Spacer()
                Menu {
                    Button(MerlotTrackingAppStrings.Expenses.allCategories) {
                        presenter.selectedCategoryID = nil
                    }
                    ForEach(presenter.categories) { category in
                        Button(categoryDisplayName(for: category)) {
                            presenter.selectedCategoryID = category.id
                        }
                    }
                    Divider()
                    Menu(MerlotTrackingAppStrings.Expenses.dateFilter) {
                        ForEach(ExpenseDateFilter.allCases) { filter in
                            Button(filter.localizedTitle) { presenter.dateFilter = filter }
                        }
                    }
                    ForEach(ExpenseSortOption.allCases) { option in
                        Button(option.localizedTitle) { presenter.sortOption = option }
                    }
                } label: {
                    MerlotTrackingAppAsset.icMoreHorizontal.swiftUIImage
                        .resizable()
                        .renderingMode(.template)
                        .foregroundStyle(AppColors.neutralContent)
                        .frame(width: 24, height: 24)
                        .padding(10)
                        .overlay { RoundedRectangle(cornerRadius: 14).stroke(AppColors.neutralGrayLight) }
                }
            }

            if presenter.visibleExpenses.isEmpty {
                VStack(spacing: 12) {
                    MerlotTrackingAppAsset.icSearch.swiftUIImage
                        .resizable()
                        .renderingMode(.template)
                        .foregroundStyle(AppColors.neutralGray)
                        .frame(width: 32, height: 32)
                    Text(presenter.searchText.isEmpty
                         ? MerlotTrackingAppStrings.Expenses.noExpenses
                         : MerlotTrackingAppStrings.Expenses.noSearchResults)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(AppColors.neutralGray)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                ForEach(showsAllEntries ? presenter.visibleExpenses : Array(presenter.visibleExpenses.prefix(5))) { expense in
                    expenseRow(expense)
                }
                if !showsAllEntries && presenter.visibleExpenses.count > 5 {
                    Button(MerlotTrackingAppStrings.Expenses.viewAll) {
                        withAnimation { showsAllEntries = true }
                        scrollProxy.scrollTo("latestEntries", anchor: .top)
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppColors.primary)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .id("latestEntries")
        .padding(.horizontal, 20)
    }

    private var addExpenseBubble: some View {
        Button {
            presenter.beginCreatingExpense()
        } label: {
            MerlotTrackingAppAsset.icPlus.swiftUIImage
                .resizable()
                .renderingMode(.template)
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .frame(width: 64, height: 64)
                .background(AppColors.gradientBrand, in: Circle())
                .shadow(color: AppColors.buttonShadow, radius: 16, y: 8)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(MerlotTrackingAppStrings.Expenses.addExpenseAccessibility)
        .accessibilityIdentifier("expense.add")
    }

    private func expenseRow(_ expense: Expense) -> some View {
        let category = presenter.category(for: expense)
        return HStack(alignment: .center, spacing: 14) {
            ExpenseCategoryIcon(category: category.kind)

            VStack(alignment: .leading, spacing: 8) {
                Text(expense.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.neutralContent)
                    .lineLimit(1)

                Text(expense.date, format: .dateTime.day().month().year())
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(AppColors.neutralGray)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: 8) {
                Text(CurrencyFormatter.string(from: expense.amount))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppColors.neutralContent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(expense.location.isEmpty ? categoryDisplayName(for: category) : expense.location)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(AppColors.neutralGray)
                    .lineLimit(1)
            }
            .frame(minWidth: 0, alignment: .trailing)

            Menu {
                Button(MerlotTrackingAppStrings.Common.edit) {
                    presenter.beginEditing(expense)
                }
                Button(MerlotTrackingAppStrings.Common.delete, role: .destructive) {
                    presenter.delete(expense)
                }
            } label: {
                MerlotTrackingAppAsset.icMoreHorizontal.swiftUIImage
                    .resizable()
                    .renderingMode(.template)
                    .foregroundStyle(AppColors.neutralGray)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(MerlotTrackingAppStrings.Expenses.accountMenuAccessibility)
        }
        .padding(.top, 8)
        .padding(.bottom, 20)
        .contentShape(Rectangle())
        .onTapGesture {
            presenter.beginEditing(expense)
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(AppColors.neutralGrayLight.opacity(0.68))
                .frame(height: 0.5)
        }
        .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                presenter.delete(expense)
            } label: {
                Label {
                    Text(MerlotTrackingAppStrings.Common.delete)
                } icon: {
                    MerlotTrackingAppAsset.icDelete.swiftUIImage
                }
            }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: false) {
            Button {
                presenter.beginEditing(expense)
            } label: {
                Label {
                    Text(MerlotTrackingAppStrings.Common.edit)
                } icon: {
                    MerlotTrackingAppAsset.icEdit.swiftUIImage
                }
            }
            .tint(.blue)
        }
    }

    private var expenseForm: some View {
        AppFormView(
            title: presenter.editingExpense == nil ? MerlotTrackingAppStrings.Expenses.newExpense : MerlotTrackingAppStrings.Expenses.editExpense,
            cancelTitle: MerlotTrackingAppStrings.Common.cancel,
            saveTitle: MerlotTrackingAppStrings.Common.save,
            onSave: presenter.saveDraft
        ) {
            Section(MerlotTrackingAppStrings.Expenses.details) {
                if let message = presenter.errorMessage {
                    InlineErrorView(message: message)
                        .accessibilityIdentifier("expense.formError")
                }

                TextField(MerlotTrackingAppStrings.Expenses.titleField, text: $presenter.draftTitle)
                    .textFieldStyle(AppTextFieldStyle())
                    .accessibilityIdentifier("expense.titleField")
                TextField(MerlotTrackingAppStrings.Expenses.amount, text: amountBinding)
                    .textFieldStyle(AppTextFieldStyle())
                    .keyboardType(.numberPad)
                    .accessibilityIdentifier("expense.amountField")

                DatePicker(
                    MerlotTrackingAppStrings.Expenses.date,
                    selection: $presenter.draftDate,
                    in: ...Date(),
                    displayedComponents: .date
                )
                Picker(MerlotTrackingAppStrings.Expenses.category, selection: $presenter.draftCategoryID) {
                    ForEach(presenter.categories) { category in
                        Text(categoryDisplayName(for: category))
                            .tag(Optional(category.id))
                    }
                }
            }

            Section(MerlotTrackingAppStrings.Expenses.optional) {
                TextField(MerlotTrackingAppStrings.Expenses.location, text: $presenter.draftLocation)
                    .textFieldStyle(AppTextFieldStyle())
                TextField(MerlotTrackingAppStrings.Expenses.notes, text: $presenter.draftNotes, axis: .vertical)
                    .lineLimit(3...6)
                    .textFieldStyle(AppTextFieldStyle())
            }
        }
    }

    private var amountBinding: Binding<String> {
        Binding(
            get: { presenter.draftAmountText },
            set: { presenter.draftAmountText = CurrencyFormatter.editingString(from: $0) }
        )
    }

}

