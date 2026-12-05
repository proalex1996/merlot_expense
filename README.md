# Merlot Expense Tracker

Merlot is a local-first iOS app for tracking personal expenses. It is built with SwiftUI and supports email/password authentication, expense management, custom categories, filtering, sorting, and responsive layouts.

The assignment does not require a deployed backend. Authentication, expenses, and categories currently use local storage. A Moya/Combine network adapter is present for future integrations, but the app's current user flows do not use it.

## Platform and toolchain

The app deployment target is iOS 18.4 and it supports iPhone and iPad. To run the iOS 18.4 Simulator on macOS 15, use macOS 15.2 or later with Xcode 16.3 (which provides the iOS 18.4 Simulator runtime). The project is also compatible with newer Xcode and iOS Simulator versions. Tuist 4.218.7 was used to generate the project.

## Install Tuist

Tuist is required to generate the Xcode workspace and project from `Project.swift` and `Workspace.swift`. macOS users can install the verified Tuist major version with Homebrew:

    brew install tuist

Verify the installation and version:

    tuist version

The project was verified with Tuist 4.218.7. If Homebrew installs a newer compatible 4.x release, that version can be used. From the repository root, generate the workspace with:

    tuist generate --no-open

Then open the generated workspace:

    open merlot_tracking_app.xcworkspace

## Run the app

From the repository root:

    tuist generate
    open merlot_tracking_app.xcworkspace

In Xcode, select the shared **Development** scheme and an iPhone or iPad simulator, then run the app. On first launch, choose **Create account** and provide a display name, valid email address, and password of at least eight characters.

Tuist project files are defined in Project.swift and Workspace.swift. Regenerate the Xcode project and workspace with tuist generate after changing those manifests.

## Schemes and environments

Tuist defines three shared schemes:

| Scheme | Run and test configuration | Archive configuration |
| --- | --- | --- |
| Development | Debug-Development | Release-Development |
| Staging | Debug-Staging | Release-Staging |
| Production | Debug-Production | Release-Production |

Each environment has a matching xcconfig in Configs with its display name, bundle identifier, API base URL placeholder, and Swift compilation condition. Separate bundle identifiers allow the environment builds to be installed side by side.

Build the Development app for the iOS Simulator:

    xcodebuild -workspace merlot_tracking_app.xcworkspace -scheme Development -configuration Debug-Development -sdk iphonesimulator build

Run tests on the iOS 18.4 Simulator (for example, iPhone 16):

    xcodebuild -workspace merlot_tracking_app.xcworkspace -scheme Development -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.4' test

Run the complete test suite across the configured iPad/iPhone matrix (available simulators run automatically; missing models are reported and skipped):

    ./Scripts/run-device-matrix.sh

Use `REQUIRE_ALL_DEVICES=1 ./Scripts/run-device-matrix.sh` in CI when every named simulator must be installed.

Use the corresponding scheme and configuration names for Staging or Production. The API URLs in the xcconfig files are placeholders and must be replaced before connecting a service.

## Features

### Authentication

- Email/password registration and login.
- Validation for display name, email format, and password length.
- Passwords are stored in Keychain as salted PBKDF2-HMAC-SHA256 hashes. Legacy salted SHA-256 hashes are upgraded after a successful login.
- One local account is stored per app environment/bundle identifier.
- Signing out clears the active session while retaining the local account.

### Expenses

- Create, list, edit, and delete expenses.
- Expense details include title, date, amount, category, location, and notes.
- Amounts are positive whole Vietnamese đồng values. Enter digits only, for example 125000. The app displays the value with Vietnamese thousands separators and no decimal digits.
- Future dates, empty or oversized titles, invalid amounts, missing categories, and oversized location/notes are rejected with inline form feedback.
- The Overview screen shows total spending and current-month spending; the Entries quick action opens the complete list.

### Categories and expense list

- Built-in categories are Food, Transportation, Entertainment, Utilities, Shopping, and Other.
- Users can create, rename, and delete custom categories.
- Built-in categories cannot be renamed or deleted. A custom category cannot be deleted while it is referenced by an expense.
- Search matches expense title, location, and notes. Closing Search clears its query.
- Expenses can be filtered by category and date (all dates, today, this month, or the last 30 days), and sorted by date, amount, or title.

### Interface and localization

- Responsive SwiftUI layouts support iPhone and iPad in portrait and landscape orientations.
- English and Vietnamese strings are stored in localized .strings files and exposed through Tuist-generated typed accessors.
- Asset catalog icons are stored under Core/Assets/Icons, and the brand logo/app icon are referenced through Tuist-generated typed asset accessors.

## Architecture

The project uses layered Clean Architecture with flat VIPER feature modules:

    Application
      ├── Core
      ├── Presentation ───> Domain <─── Data
      └── Shared

- **Application** — SwiftUI entry point, root view, composition root, and app coordinator.
- **Core** — environment configuration, design tokens, localization, formatting, assets, and the Moya/Combine transport adapter.
- **Domain** — app entities, repository protocols, validation rules, and use cases.
- **Data** — persistence DTOs and data sources, entity mappers, and repository implementations.
- **Presentation/Authentication** — authentication View, Presenter, Interactor, Router, and protocols.
- **Presentation/Expenses** — one flat Expenses VIPER module containing ExpenseView, ExpensePresenter, ExpenseInteractor, ExpenseRouter, and ExpenseProtocols. The View owns the dashboard, forms, and category child sheet.
- **Shared/Views/UIComponents** — reusable controls, forms, lists, error states, and toasts.
- **Shared/Views/BusinessComponents** — shared views that intentionally depend on business models, including ExpenseCategoryIcon.

AppContainer and AppCoordinator are in Application/Composition. The app target depends on the separate Domain and Data static frameworks. Data maps persisted DTOs to Domain entities at repository boundaries.

## Persistence

- Credentials are stored in Keychain using WhenUnlockedThisDeviceOnly accessibility.
- The active email, expenses, and categories are stored in UserDefaults. Expense and category lists are keyed by normalized account email.
- Signing out retains account credentials and expense data. Removing the app clears its UserDefaults data, while Keychain credentials may remain until explicitly removed.

## Tests

The unit test target uses Swift Testing. Its 15 tests cover VND parsing and formatting, expense validation and persistence, authentication registration/session state, date-filter date windows, category validation and CRUD behavior, and concurrent category creation.

The XCTest UI targets verify the authentication screen and app launch, measure launch performance, and exercise launch configurations for portrait/landscape and light/dark appearance. They do not yet drive the app through its main expense or category workflows.

Run just the unit test target with:

    xcodebuild -workspace merlot_tracking_app.xcworkspace -scheme Development -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.4' -only-testing:merlot_tracking_appTests test

## Test coverage and requirement status

### Latest measured line coverage

Measured with Xcode code coverage enabled for the **Development** scheme on the **iPhone 11 Pro Simulator (iOS 27.2)**. Production coverage below aggregates executable lines from the app, Data, and Domain targets; test-target lines are excluded.

| Production target | Covered lines | Line coverage |
| --- | ---: | ---: |
| App (including Presentation) | 1,774 / 3,669 | 48.35% |
| Data | 324 / 430 | 75.35% |
| Domain | 145 / 152 | 95.39% |
| **Production total** | **2,243 / 4,251** | **52.76%** |

### Assignment requirement review

| Requirement | Current implementation | Remaining test/verification gap |
| --- | --- | --- |
| Email/password registration and authentication | Implemented locally; passwords use salted PBKDF2-HMAC-SHA256 hashes stored in Keychain. | Automated tests cover registration/session state, but not login success/failure end-to-end or the real Keychain store. |
| Expense details and validation | Create/edit/delete supports title, date, amount, category, location, and notes; validation is implemented. | Add tests for location/notes length limits and UI tests proving validation feedback is visible inside the expense form. |
| Predefined and custom categories | Implemented, including custom create/rename/delete and protection for built-in or in-use categories. | Domain/repository behavior is tested; category management UI flows are not automated. |
| Expense list, sorting, filtering, edit, and delete | Implemented; date and category filters, search, sorting, and expense CRUD are available. | Date-window logic and repository CRUD have unit coverage; search, category filtering, sort options, and list UI actions need dedicated tests. |
| Responsive and user-friendly interface | iPhone/iPad layouts and iPhone Duo folded/open layouts are implemented and have simulator screenshots in this README. | Add automated layout/visibility assertions across device sizes and orientations; screenshots are manual visual evidence. |
| Testing on devices, error handling, and feedback | Validation/error handling is implemented; a multi-device test script is available at `Scripts/run-device-matrix.sh`. | The recorded coverage run used one simulator. Broader automated workflow tests and a completed full device-matrix run remain outstanding. |
| README setup, architecture, and demo evidence | Setup/architecture instructions and screenshots are included above. | The assignment accepts screenshots instead of a demo video, so a video is not required. |

**Unimplemented assignment functionality:** none identified in this source review. The assignment permits a local backend and explicitly says deployment is not required; this app currently uses local storage. The outstanding items above are test-coverage and verification gaps, not claims that those user-facing features are absent.

## Screenshots

The current app was run on the iPhone 11 Pro, iPad (A16), and iPhone Duo Simulators. These screenshots show the iPhone overview with sample local expense data, the iPad (A16) authentication layout, and both folded and open iPhone Duo layouts.

### Login

![Current Merlot login screen](Screenshots/current-login.png)

### Expense overview

![Expense overview with sample expenses](Screenshots/dashboard.png)

### Expense form

![New expense form using whole-VND amounts](Screenshots/expense-form.png)

### Category management

![Built-in and custom categories](Screenshots/categories.png)

### iPad layout

![Merlot login screen on iPad (A16)](Screenshots/ipad.png)

### iPhone Duo layout

The app was run on the iPhone Duo Simulator in both folded and open states. The folded state uses the outer portrait display; opening the device switches to the larger landscape display, where the overview adapts to the available width.

| Folded (outer display) | Open (large display) |
| --- | --- |
| ![Merlot expense overview on folded iPhone Duo](Screenshots/iphone-duo-folded.png) | ![Merlot expense overview on open iPhone Duo](Screenshots/iphone-duo-open.png) |
