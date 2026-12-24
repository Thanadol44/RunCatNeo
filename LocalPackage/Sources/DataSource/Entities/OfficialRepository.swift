import Foundation

public enum OfficialRepository {
    // The newest official commit merged into this fork. Update it after every merge of upstream/main.
    public static let mergedCommit = "4fa7ad5a0e1806aa8eddf52c419099055f2814ff"

    public static let comparisonURL = URL(
        string: "https://api.github.com/repos/runcat-dev/RunCatNeo/compare/\(mergedCommit)...main?per_page=1"
    )!
}
