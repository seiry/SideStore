//
//  StoreAppGroups.swift
//  SideStore
//

import Foundation

enum StoreAppGroups {
    /// Portal group IDs without the team suffix. A refresh installs profiles without re-signing,
    /// so every group in the installed binary has to map back to the same portal group each time.
    static func normalized(_ declaredGroups: [String], baseGroup: String, teamID: String) -> [String] {
        var groups = declaredGroups.map { removingTeamSuffix(from: $0, teamID: teamID) }
        let usesWidgetGroup = groups.contains { $0.contains("AltWidget") }
        let storeGroup = usesWidgetGroup ? baseGroup + ".AltWidget" : baseGroup

        if let index = groups.firstIndex(where: { $0.contains(baseGroup) }) {
            groups[index] = storeGroup
        } else {
            groups.append(storeGroup)
        }
        return groups
    }

    /// iOS stops launching an app once no installed profile covers every group in its signature.
    static func firstMissing(from profileGroups: [String], signedGroups: [String]) -> String? {
        signedGroups.first { !profileGroups.contains($0) }
    }

    private static func removingTeamSuffix(from group: String, teamID: String) -> String {
        let suffix = "." + teamID
        return group.hasSuffix(suffix) ? String(group.dropLast(suffix.count)) : group
    }
}
