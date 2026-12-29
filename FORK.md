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
| Send the app identity headers when signing in | `Dependencies/SideSign`, now [seiry/SideSign](https://github.com/seiry/SideSign) | Apple rejects a sign-in without them. See below |
| Anisette: use the jkcoxson server, on-device anisette off, serial number `C02000000000` | `AppConstants.swift`, `UserDefaults+AltStore.swift` | Defaults only, saved settings win |
| Replace client values that Apple rejects | `AnisetteConfigManager.swift` | Anisette servers return them, and "Save as Overrides" stores them |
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

## Signing in since December 2026

Around 2026-12-25 Apple began to check the client identity in requests to `gsa.apple.com/grandslam/GsService2`.

| Answer | Cause | Our handling |
|---|---|---|
| `-20970`, "account information was entered incorrectly" | `X-Apple-I-Client-Bundle-Id` and `X-Apple-Client-App-Name` are missing | SideSign sends both |
| `-29004` | The serial number is `0` or empty | An empty or `0` value becomes `C02000000000` |
| HTTP 503 | `X-MMe-Client-Info` says `<macOS;` | It is sent as `<Mac OS X;` |
| HTTP 502 | The anisette server is down, not Apple | All servers run by SideStore were down on 2026-12-29, hence the new default |

`main` of seiry/SideSign is upstream's 752d1ef plus the commit of
[SideStore/SideSign#15](https://github.com/SideStore/SideSign/pull/15). Once upstream merges a fix, point the
submodule in `.gitmodules` back to SideStore/SideSign.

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
- Keep `Dependencies/SideSign` on seiry/SideSign until upstream sends the identity headers itself.
- If upstream moves the profile installation out of `RefreshAppOperation`, move `requireSignedAppGroups` with it.
- Run "Refresh in the trigger state" from
  [TESTING.md](https://github.com/seiry/LiveContainer/blob/main/fork/TESTING.md) before a release.
