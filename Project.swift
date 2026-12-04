import ProjectDescription

let project = Project(
    name: "merlot_tracking_app",
    organizationName: "Tteam",
    options: .options(automaticSchemesOptions: .disabled),
    packages: [
        .remote(
            url: "https://github.com/Moya/Moya.git",
            requirement: .upToNextMajor(from: "15.0.0")
        )
    ],
    settings: .settings(
        base: [
            "IPHONEOS_DEPLOYMENT_TARGET": "18.4",
            "SWIFT_VERSION": "5.0",
            "SWIFT_APPROACHABLE_CONCURRENCY": "YES",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
            "SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY": "YES",
            "TARGETED_DEVICE_FAMILY": "1,2"
        ],
        configurations: [
            .debug(name: "Debug-Development", xcconfig: "Configs/Debug-Development.xcconfig"),
            .release(name: "Release-Development", xcconfig: "Configs/Release-Development.xcconfig"),
            .debug(name: "Debug-Staging", xcconfig: "Configs/Debug-Staging.xcconfig"),
            .release(name: "Release-Staging", xcconfig: "Configs/Release-Staging.xcconfig"),
            .debug(name: "Debug-Production", xcconfig: "Configs/Debug-Production.xcconfig"),
            .release(name: "Release-Production", xcconfig: "Configs/Release-Production.xcconfig")
        ],
        defaultConfiguration: "Debug-Development"
    ),
    targets: [
        .target(
            name: "Domain",
            destinations: .iOS,
            product: .staticFramework,
            bundleId: "com.Tteam.merlot-tracking-domain",
            infoPlist: .default,
            sources: ["merlot_tracking_app/Domain/**/*.swift"]
        ),
        .target(
            name: "Data",
            destinations: .iOS,
            product: .staticFramework,
            bundleId: "com.Tteam.merlot-tracking-data",
            infoPlist: .default,
            sources: ["merlot_tracking_app/Data/**/*.swift"],
            dependencies: [
                .target(name: "Domain")
            ]
        ),
        .target(
            name: "merlot_tracking_app",
            destinations: .iOS,
            product: .app,
            bundleId: "$(APP_BUNDLE_ID)",
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": [
                        "UIColorName": "",
                        "UIImageName": ""
                    ],
                    // Custom keys must be written explicitly. INFOPLIST_KEY_* build
                    // settings are not emitted by every Xcode/Tuist combination.
                    "APP_ENVIRONMENT": "$(APP_ENVIRONMENT)",
                    "API_BASE_URL": "$(API_BASE_URL)"
                ]
            ),
            sources: [
                "merlot_tracking_app/Application/**/*.swift",
                "merlot_tracking_app/Core/**/*.swift",
                "merlot_tracking_app/Presentation/**/*.swift",
                "merlot_tracking_app/Shared/**/*.swift"
            ],
            resources: [
                "merlot_tracking_app/Core/Assets/**",
                "merlot_tracking_app/Core/Localization/**/*.strings"
            ],
            dependencies: [
                .target(name: "Domain"),
                .target(name: "Data"),
                .package(product: "Moya"),
                .package(product: "CombineMoya")
            ],
            settings: .settings(
                base: [
                    "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
                    "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
                    "GENERATE_INFOPLIST_FILE": "YES",
                    "INFOPLIST_KEY_CFBundleDisplayName": "$(APP_DISPLAY_NAME)",
                    "INFOPLIST_KEY_APP_ENVIRONMENT": "$(APP_ENVIRONMENT)",
                    "INFOPLIST_KEY_API_BASE_URL": "$(API_BASE_URL)",
                    "MARKETING_VERSION": "1.0",
                    "CURRENT_PROJECT_VERSION": "1"
                ]
            )
        ),
        .target(
            name: "merlot_tracking_appTests",
            destinations: .iOS,
            product: .unitTests,
            bundleId: "com.Tteam.merlot-tracking-appTests",
            infoPlist: .default,
            sources: ["merlot_tracking_appTests/**/*.swift"],
            dependencies: [
                .target(name: "merlot_tracking_app"),
                .target(name: "Domain"),
                .target(name: "Data")
            ]
        ),
        .target(
            name: "merlot_tracking_appUITests",
            destinations: .iOS,
            product: .uiTests,
            bundleId: "com.Tteam.merlot-tracking-appUITests",
            infoPlist: .default,
            sources: ["merlot_tracking_appUITests/**/*.swift"],
            dependencies: [
                .target(name: "merlot_tracking_app")
            ]
        )
    ],
    schemes: [
        .scheme(
            name: "Development",
            shared: true,
            buildAction: .buildAction(targets: ["merlot_tracking_app"]),
            testAction: .targets(["merlot_tracking_appTests", "merlot_tracking_appUITests"], configuration: "Debug-Development"),
            runAction: .runAction(configuration: "Debug-Development"),
            archiveAction: .archiveAction(configuration: "Release-Development"),
            profileAction: .profileAction(configuration: "Release-Development"),
            analyzeAction: .analyzeAction(configuration: "Debug-Development")
        ),
        .scheme(
            name: "Staging",
            shared: true,
            buildAction: .buildAction(targets: ["merlot_tracking_app"]),
            testAction: .targets(["merlot_tracking_appTests", "merlot_tracking_appUITests"], configuration: "Debug-Staging"),
            runAction: .runAction(configuration: "Debug-Staging"),
            archiveAction: .archiveAction(configuration: "Release-Staging"),
            profileAction: .profileAction(configuration: "Release-Staging"),
            analyzeAction: .analyzeAction(configuration: "Debug-Staging")
        ),
        .scheme(
            name: "Production",
            shared: true,
            buildAction: .buildAction(targets: ["merlot_tracking_app"]),
            testAction: .targets(["merlot_tracking_appTests", "merlot_tracking_appUITests"], configuration: "Debug-Production"),
            runAction: .runAction(configuration: "Debug-Production"),
            archiveAction: .archiveAction(configuration: "Release-Production"),
            profileAction: .profileAction(configuration: "Release-Production"),
            analyzeAction: .analyzeAction(configuration: "Debug-Production")
        )
    ]
)
