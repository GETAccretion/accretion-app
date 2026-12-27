# Apple ID signing bridge

The app embeds the pinned Impactor source and applies its local patches through
`apply-patches.sh` before building the framework. Keep the gitlink pinned; local
changes belong in reviewed patch files, not an unpushed submodule commit.

The default Anisette service is Mac-backed and speaks the existing v3 protocol.
The service supplies its client description and User-Agent; header lookup preserves
value case and keeps transport metadata out of the authentication payload. TLS
certificate validation is enabled. Provisioning state is isolated by service host
in the app's existing private state directory. The state keeps the Mac description it was
provisioned with; a new sign-in provisions again when the description has changed. A
signed-in session keeps its state, and nothing is deleted.

Apple's sign-in servers answer HTTP 503, before looking at the account, when
`X-Mme-Client-Info` names the system `macOS` (since 2026-11-20); `Mac OS X` is accepted.
Apple documents neither, so the service's description is corrected in one place,
`AnisetteClientInfo::validated`, whatever the service sends.

Only failures obtaining initial device data may advance to the next service.
Apple credential-exchange failures stop immediately. Diagnostics retain the stage
and numeric Apple error, without response text, credentials, codes or header values.

Run `bash AppleIDBridge/test-auth.sh` from the repository root for offline regression
tests. They use fictional data and never provision or authenticate an account.
The Swift Core tests and final iPhone framework/app build require the Mac CI runner.
Passing offline tests is not proof of live Apple sign-in acceptance.
