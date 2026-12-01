# SDK spec patches

`src/swagger/api.yaml` is the upstream
[`management-minimal.yaml`](https://github.com/okta/okta-management-openapi-spec/blob/master/dist/current/management-minimal.yaml)
plus the fixes below. They are needed for openapi-generator 7.15.0 to emit
compilable Java, or to keep hand-written `impl` code working.

To refresh the spec:

```bash
{ head -15 src/swagger/api.yaml; curl -fsSL <upstream-url>; } > /tmp/api.yaml
mv /tmp/api.yaml src/swagger/api.yaml
ruby src/swagger/patches/apply-sdk-patches.rb src/swagger/api.yaml
```

The script is idempotent and prints each patch it applies. A patch that no
longer matches is silently skipped, so check its output after every refresh.

| # | Schema / operation | Upstream problem | Patch |
|---|---|---|---|
| 1 | `SamlAttributeStatementExpression`, `SamlAttributeStatementGroup` | Subtype `type` lacks the enum its parent's discriminator needs; generator NPEs | Restore single-value enum |
| 2 | `UserFactor*` subtypes | Re-declare `factorType` / `provider` with narrower types; getters can't override, `example:` emits bare identifiers | Drop the overrides |
| 3 | `UserFactorVerifyResponse._embedded` | `allOf`-wrapped map generates `this.embedded = ;` | Plain `additionalProperties` map |
| 4 | `AccessPolicy`, `DeviceSignalCollectionPolicy` | Re-declare `_embedded`, incompatible with `Policy.getEmbedded()` | Drop the override |
| 5 | `createPolicy`, `replacePolicy` | Body/response is `CreateOrUpdatePolicy`, not a supertype of the policy subclasses the builders create | Point back at `Policy` |
| 6 | `GroupProfile`, `OktaUserGroupProfile`, `OktaActiveDirectoryGroupProfile` | Discriminator, `additionalProperties`, `objectClass` and AD fields removed; custom group attributes are lost | Restore 25.x definitions from `group-profiles.yaml` |

All six should be reported upstream so they can eventually be dropped.

## Local bug fixes (`apply-local-fixes.rb`)

Fixes merged into this repo's spec since 25.0.0 that upstream does not carry
yet. Run after `apply-sdk-patches.rb`. Schemas restored wholesale are kept
verbatim in `local-fixes.yaml`; only restore a schema wholesale when upstream
adds nothing to it (`ProtocolOidc` is the 25.x body plus upstream's new
`issuer`).

| Fix | What is re-applied |
|---|---|
| #1717 | `UserFactorVerifyResult.WAITING` |
| #1700 | `DomainValidationStatus.FAILED_TO_VERIFY`; `DevicePostureChecks` with typed `include`, and `DeviceAssurance.devicePostureChecks` |
| #1710 | `getDevice` `expand=providers`; `Device.providers` now typed with upstream's `DeviceProvider` |
| #1711 | `listUserGroups` `after`/`limit`, with `x-preserve-compat` |
| #1712 | `listDevices` `fields`, with `x-preserve-compat`, appended last to keep 25.x positional order |
| #1695 | `IdentityProviderProtocol` discriminator base for `IdentityProvider.protocol` and the five `Protocol*` subtypes |
| #1622 | `expirePasswordWithTempPassword` returns `TempPassword` (upstream points at lowercase `tempPassword`) |
| #1615 | `LinksResend.resend` is `List<HrefObject>` |
| #1653 | `LogAuthenticationContext.rootSessionId` |
| #1684 | `UserFactorActivateResponse` fields |
| #1686 | `User/GroupSchemaAttribute` enum items and `unique` as `string` |
| #1672 | OAuth2 client JWK request `kty` discriminator, EC `crv`, `nullabe` typo |
| compat | `getUser` returns `User` (not `UserGetSingleton`), `getDevice` returns `Device` (not `DeviceWithProviders`). Upstream's `allOf` wrappers generate as unrelated classes, not subclasses, so the new return types break every caller. |
