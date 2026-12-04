import ProjectDescription

let tuist = Tuist(
    project: .tuist(
        compatibleXcodeVersions: [.upToNextMajor(of: "26.0")]
    )
)
