# Merlot Architecture

Merlot is a local-first iOS application built with SwiftUI, Clean Architecture, and flat VIPER feature modules. Tuist describes the project graph, target dependencies, build configurations, and shared schemes.

## Repository structure

    merlot_tracking_app/
    ├── Application/
    │   ├── merlot_tracking_appApp.swift
    │   ├── AppRootView.swift
    │   └── Composition/
    │       ├── AppContainer.swift
    │       └── AppCoordinator.swift
    ├── Core/
    │   ├── Assets/Icons/
    │   ├── Configuration/
    │   ├── DesignSystem/
    │   ├── Formatting/
    │   ├── Localization/
    │   └── Network/
    ├── Domain/
    │   ├── Entities/
    │   ├── Repositories/
    │   └── UseCases/
    ├── Data/
    │   ├── DataSources/
    │   ├── DTOs/
    │   ├── Mappers/
    │   └── Repositories/
    ├── Presentation/
    │   ├── Authentication/
    │   └── Expenses/
    └── Shared/
        └── Views/
            ├── UIComponents/
            └── BusinessComponents/

## Dependency direction

    Application
       ├── Core
       ├── Presentation ───> Domain <─── Data
       └── Shared

The Domain target is framework-independent and defines entities, repository contracts, validation rules, and use cases. Data implements those contracts. The app target composes Application, Core, Presentation, Shared, Domain, and Data.

Presentation can depend on Domain models and use-case concepts through its interactors. It does not access UserDefaults, Keychain, DTOs, or repository implementations directly. Data does not depend on Presentation.

## Application layer

Application owns process startup and session composition.

- merlot_tracking_appApp.swift creates the SwiftUI WindowGroup and the AppContainer.
- AppRootView switches between AuthView and ExpenseView from the current AppCoordinator route.
- AppContainer creates the local repositories, use cases, interactors, presenters, and routers.
- AppCoordinator observes authentication routing, creates the expense module for the authenticated user, and returns to authentication after logout.

The composition root and session coordinator live under Application/Composition.

## Core layer

Core contains cross-cutting concerns that do not represent a business feature.

- Configuration/AppConfiguration.swift reads the environment API base URL.
- DesignSystem/AppColors.swift defines shared colors and gradients.
- Formatting/CurrencyFormatter.swift formats whole Vietnamese đồng values and validates digit-only amount input.
- Localization contains English/Vietnamese resources, domain error localization, and category display formatting. Tuist generates typed string accessors.
- Assets contains the brand logo, app icon, and the renamed Icons catalog. Tuist generates typed asset accessors.
- Network contains NetworkClient and MoyaNetworkClient, a Combine-based transport adapter for future remote integrations.

The current authentication, expense, and category flows are local-first and do not call MoyaNetworkClient.

## Domain layer

Domain contains business rules without SwiftUI, Security, UserDefaults, or Moya imports.

### Entities

- AppUser identifies the local account.
- Expense stores a title, date, Decimal amount, category snapshot, location, and notes.
- ExpenseCategory stores the stable category ID, name, and custom-category flag.

### Repository contracts

- AuthRepository defines registration, login, session lookup, and logout.
- ExpenseRepository defines expense fetch, save, and delete.
- CategoryRepository defines category fetch, create, rename, and delete.

### Use cases

Use cases are organized one business operation per file. Protocol and implementation files are split for the category operations that need separate implementations, while simpler operations keep their default implementation beside the protocol. Category operations validate names, preserve IDs on rename, protect built-in categories, prevent deletion of categories referenced by expenses, and serialize category persistence updates.

SaveExpenseUseCase validates title, positive amount, date, category, location, and notes. New amounts use whole VND values. Existing legacy fractional values can remain unchanged when editing another field.

## Data layer

Data implements Domain contracts and owns persistence details.

- DataSources/Local/Authentication stores credentials in Keychain.
- DataSources/Local/Expenses stores JSON-encoded expenses and categories in UserDefaults.
- DTOs/Responses contains persistence representations such as ExpenseDTO and ExpenseCategoryDTO.
- Mappers converts DTOs to Domain entities and entities back to DTOs.
- Repositories/Authentication/AuthRepositoryImpl implements AuthRepository.
- Repositories/Expenses/ExpenseRepositoryImpl and CategoryRepositoryImpl implement local expense and category persistence.

The active session stores a normalized email. Expense and category lists are scoped by that normalized account email. A Keychain record stores one local account per app environment bundle. Sign out clears the active session while leaving credentials and local expense data available for the next login.

## Presentation layer

Each feature is a VIPER module. Expenses stays in a flat `Presentation/Expenses` folder with one file per VIPER component; the View boundary owns the dashboard, form, and category child sheet.

### Authentication

- AuthView renders the responsive login and registration forms.
- AuthPresenter owns observable form state and validation feedback.
- AuthInteractor calls registration and login use cases.
- AuthRouter sends authenticated users to the application coordinator.
- AuthProtocols defines interactor output and authentication state types.

### Expenses

- ExpenseView renders the Overview dashboard, expense rows, search, filter/sort menu, expense form sheet, and category sheet.
- ExpenseView also exposes typed empty states, category/date filters, and a floating add-expense action with bottom safe-area clearance.
- ExpensePresenter owns expenses, categories, form drafts, search/filter/sort state, and toast/error state.
- ExpenseInteractor coordinates loading and mutations through Domain use cases.
- ExpenseOperationQueue serializes related local operations; the category data source actor performs each category read-modify-write atomically.
- ExpenseRouter sends logout events to AppCoordinator.
- ExpenseProtocols, ExpenseViewState, ExpenseSortOption, ExpenseRoute, and ExpenseToast define the feature contracts and presentation state.

Presentation views use generated asset and localization accessors. They do not use raw asset names or hard-coded localized error strings.

## Shared views

Shared/Views/UIComponents contains reusable, domain-agnostic components such as AppFormView, AppListView, AppTextFieldStyle, AppButtonStyle, AppToastView, InlineErrorView, LoadingStateView, and ErrorStateView.

Shared/Views/BusinessComponents contains views that intentionally understand business models. ExpenseCategoryIcon maps ExpenseCategoryKind to the correct catalog icon.

## Persistence flow

    View
      → Presenter
      → Interactor
      → Domain use case
      → Repository protocol
      → Data repository implementation
      → Local data source
      → DTO ↔ Mapper ↔ Domain entity

For example, saving an expense starts in ExpenseView, passes through ExpensePresenter and ExpenseInteractor, validates in SaveExpenseUseCase, persists through ExpenseRepositoryImpl, and encodes an ExpenseDTO in UserDefaults.

## Project generation

Project.swift defines the Domain, Data, app, unit-test, and UI-test targets. Workspace.swift defines the generated workspace. Configs contains the Development, Staging, and Production xcconfig files.

The shared schemes are Development, Staging, and Production. Their run/test and archive configurations are paired by environment. Regenerate the Xcode project and workspace after changing the Tuist manifests:

    tuist generate

The generated project can exist in a working checkout for Xcode use, but Project.swift and Workspace.swift remain the source of truth.

## Testing

The unit test target uses Swift Testing and covers amount formatting, expense validation and persistence, authentication session state, category validation, category rename/delete rules, category concurrency, and router behavior.

The XCTest UI targets cover authentication launch, launch performance, and launch screenshot capture. The application supports iPhone and iPad device families and portrait/landscape interface orientations.

When adding a feature, add its Domain contracts and use cases first, implement persistence in Data, compose dependencies in Application/Composition/AppContainer.swift, then add the feature VIPER files under Presentation and tests in the appropriate target.
