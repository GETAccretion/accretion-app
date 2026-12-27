# Apple ID signing bridge

The app embeds the pinned Impactor source and applies its local patches through
`apply-patches.sh` before building the framework. Keep the gitlink pinned; local
changes belong in reviewed patch files, not an unpushed submodule commit.

The default Anisette service is Mac-backed and speaks the existing v3 protocol.
The service supplies its client description and User-Agent; header lookup preserves
value case and keeps transport metadata out of the authentication payload. TLS
certificate validation is enabled. Provisioning state is isolated by service host
in the app's existing private state directory. A saved identity is kept, also when the
service describes another Mac: since 2026-12-22 Apple refuses most newly made ones (-29004),
and an older one keeps working. The app doesn't try to get round that refusal.

Apple's sign-in servers answer HTTP 503, before looking at the account, when
`X-Mme-Client-Info` names the system `macOS` (since 2026-11-20); `Mac OS X` is accepted.
Apple documents neither, so the service's description is corrected in one place,
`AnisetteClientInfo::validated`, whatever the service sends.

Since 2026-12-25 Apple answers the first password request with -20970, also before looking at
the account, when it names no app. Both password requests carry Accretion's own name and
bundle ID (`password_headers` in `login.rs`). SideInstaller reports the later requests working
without them, and the developer token is Xcode's, so those stay as they were.

Only failures obtaining initial device data may advance to the next service.
Apple credential-exchange failures stop immediately. Diagnostics retain the stage
and numeric Apple error, without response text, credentials, codes or header values.

Run `bash AppleIDBridge/test-auth.sh` from the repository root for offline regression
tests. They use fictional data and never provision or authenticate an account.
The Swift Core tests and final iPhone framework/app build require the Mac CI runner.
Passing offline tests is not proof of live Apple sign-in acceptance.
