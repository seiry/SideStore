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
| Anisette: use the jkcoxson server, on-device anisette off | `AppConstants.swift`, `UserDefaults+AltStore.swift` | Defaults only, saved settings win |
| Ignore a saved serial number of `0` | `AnisetteConfigManager.swift` | "Save as Overrides" stores the one of the server, which turns off upstream's set-up serial |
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

Upstream handles this since 2026-12-29 (41ced8cb), so this fork uses its code and its
[LiveContainer/SideSign](https://github.com/LiveContainer/SideSign) unchanged. seiry/SideSign is no longer used.

| Answer | Cause | Handling |
|---|---|---|
| `-20970`, "account information was entered incorrectly" | `X-Apple-I-Client-Bundle-Id` and `X-Apple-Client-App-Name` are missing | SideSign sends both |
| `-29004` | The identity was set up with the serial number `0` or none | Set up with `C02000000000`, then retried with new identities and servers |
| HTTP 503 | `X-MMe-Client-Info` says `<macOS;` | It is sent as `<Mac OS X;`, then retried as another client |
| HTTP 502 or 503 from an anisette server | The server is down, not Apple | The next server is tried. SideStore's own servers were down from 2026-12-29 to 2026-12-31, hence our default |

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
- Take upstream's `Dependencies/SideSign` and `.gitmodules` as they are.
- If upstream moves the profile installation out of `RefreshAppOperation`, move `requireSignedAppGroups` with it.
- Run "Refresh in the trigger state" from
  [TESTING.md](https://github.com/seiry/LiveContainer/blob/main/fork/TESTING.md) before a release.
