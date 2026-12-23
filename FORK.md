# Fork notes

This is an unofficial fork of [LiveContainer/SideStore](https://github.com/LiveContainer/SideStore), itself a fork
of [SideStore/SideStore](https://github.com/SideStore/SideStore). It is the store bundled in
[seiry/LiveContainer](https://github.com/seiry/LiveContainer), whose
[FORK.md](https://github.com/seiry/LiveContainer/blob/main/FORK.md) explains the background, the update source
and the tests. The default branch is `LiveContainerSupport`, as upstream.

## Differences from upstream

| Change | Files | Why |
|---|---|---|
| Keep every declared app group on a refresh | `StoreAppGroups.swift` (new), `FetchProvisioningProfilesOperation.swift` | Upstream removes the groups that contain `AltStore`. See below |
| Refuse a renewed profile that misses a signed group | `RefreshAppOperation.swift`, `OperationError.swift` | Such a profile installs without an error, and the app stops opening once the older profiles expire |
| Anisette: use the new SideStore server, on-device anisette off | `AppConstants.swift`, `UserDefaults+AltStore.swift` | Defaults only, saved settings win |
| Beta updates on by default | `UserDefaults+AltStore.swift` | This fork publishes its builds on the `nightly` track |
| Release script | `fork/` | Not present upstream |

## The app group bug

`FetchProvisioningProfilesOperation` registers `<group>.<TeamID>` for every group of the app. For SideStore itself
the groups come from the cached copy in `Apps/Payloads`. `DatabaseManager` fills that cache from the running,
signed app at startup, so the groups there already end in `.<TeamID>`. Appending it again gives a profile for
`<group>.<TeamID>.<TeamID>`.

A refresh does not sign the app again, so the signature still asks for `<group>.<TeamID>`. The app opens as long as an
older profile covers it, then iOS reports that it is no longer available. SideStore shows success all along.

Upstream replaces its own base group with the clean name and removes the groups that contain `AltStore`, with the
comment that they "cause SideStore to expire early". Any other extra group still hits the bug.
`StoreAppGroups.normalized` strips the team ID from every group instead, so nothing has to be removed.

## Release

Commit, push `LiveContainerSupport`, then run `fork/release.sh`. Release seiry/LiveContainer afterwards: it bundles
the latest release of this repository.

Keep GitHub Actions off in this fork. Upstream's workflows publish their own nightly releases.

## Follow upstream

```sh
git fetch origin
git merge origin/LiveContainerSupport
git submodule update --init --recursive
```

- The likely conflict is the `isAltStoreApp` block in `FetchProvisioningProfilesOperation.swift`. Keep the call to
  `StoreAppGroups.normalized` unless upstream now strips the team ID itself. In that case drop ours.
- If upstream moves the profile installation out of `RefreshAppOperation`, move `requireSignedAppGroups` with it.
- Run "Refresh in the trigger state" from
  [TESTING.md](https://github.com/seiry/LiveContainer/blob/main/fork/TESTING.md) before a release.
