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
