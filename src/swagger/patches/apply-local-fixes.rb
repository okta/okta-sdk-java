#!/usr/bin/env ruby
#
# Copyright 2026-Present Okta, Inc.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#
# Re-applies bug fixes merged into this SDK's spec since 25.0.0 that upstream
# management-minimal.yaml does not (yet) carry. Run after apply-sdk-patches.rb.
#
# Usage: ruby src/swagger/patches/apply-local-fixes.rb src/swagger/api.yaml
#
# Idempotent. Schema bodies restored wholesale live verbatim in local-fixes.yaml.
# Only restore a schema wholesale when upstream adds nothing to it; otherwise
# edit it in place so new upstream properties survive.
require_relative "spec_edit"

f = ARGV[0] or abort "usage: #{$0} <api.yaml>"
e = SpecEdit.new(File.read(f))
saved = File.read(File.join(__dir__, "local-fixes.yaml"))
# Comment lines in local-fixes.yaml document the file; never copy them into the spec.
saved_schema = ->(n) {
  (SpecEdit.schema_in(saved, n) or abort "#{n} missing from local-fixes.yaml").gsub(/^ *#.*\n/, "")
}

restore = ->(name, tag) {
  want = saved_schema.(name)
  if e.schema(name)
    e.note "#{tag} #{name}: restored" if e.replace_schema(name, want)
  elsif e.add_schema(name, want)
    e.note "#{tag} #{name}: added"
  end
}

add_enum = ->(name, value, desc, tag) {
  changed = e.edit_schema(name) do |b|
    next b if b.match?(/^        - #{Regexp.escape(value)}\n/)
    nb = b.sub(/(      enum:\n(?:        - .*\n)*)/) { "#{$1}        - #{value}\n" }
    nb = nb.sub(/(      x-enumDescriptions:\n(?:        .*\n)*)/) { "#{$1}        #{value}: #{desc}\n" } if desc
    nb
  end
  e.note "#{tag} #{name}: +#{value}" if changed
}

# Add query parameters to an operation (and optionally x-preserve-compat, which
# makes api.mustache also emit the old required-only overloads).
add_params = ->(id, params_yaml, tag, compat: false, at_end: false) {
  marker = params_yaml[/name: (\w+)/, 1] || params_yaml[/\/(\w+)'/, 1]
  changed = e.edit_operation(id) do |b|
    if compat && !b.include?("x-preserve-compat:")
      b = b.sub(/^      operationId: #{id}\n/) { "#{$&}      x-preserve-compat: true\n" }
    end
    unless b.match?(/^        - (?:name: #{marker}\n|\$ref: '[^']*\/#{marker}')/)
      b = if b.match?(/^      parameters:\n/)
            if at_end
              # after the last existing parameter, so positional Java args keep their order
              # (blank lines occur inside multi-line descriptions; keep any trailing ones after the insert)
              b.sub(/^      parameters:\n(?:        .*\n|\n)*/) { |block|
                body = block.sub(/\n+\z/, "\n")
                body + params_yaml + block.delete_prefix(body)
              }
            else
              b.sub(/^      parameters:\n/) { $& + params_yaml }
            end
          else
            b.sub(/^      responses:\n/) { "      parameters:\n#{params_yaml}#{$&}" }
          end
    end
    b
  end
  e.note "#{tag} #{id}: query params restored" if changed
}

# [#1717] UserFactorVerifyResult.WAITING (async push verification polling)
add_enum.("UserFactorVerifyResult", "WAITING", "Verification is in progress", "[#1717]")

# [#1700] DomainValidationStatus.FAILED_TO_VERIFY
add_enum.("DomainValidationStatus", "FAILED_TO_VERIFY", nil, "[#1700]")

# [#1700] DevicePostureChecks with a typed `include`. Upstream dropped both the
# schema and DeviceAssurance.devicePostureChecks.
restore.("DevicePostureCheckMapping", "[#1700]")
restore.("DevicePostureChecks", "[#1700]")
changed = e.edit_schema("DeviceAssurance") do |b|
  next b if b.include?("        devicePostureChecks:\n")
  b.sub(/^(        displayRemediationMode:\n)/) {
    "        devicePostureChecks:\n          $ref: '#/components/schemas/DevicePostureChecks'\n#{$1}"
  }.tap { |nb| abort "DeviceAssurance: displayRemediationMode anchor not found" if nb == b }
end
e.note "[#1700] DeviceAssurance.devicePostureChecks: restored" if changed

# [#1710] getDevice ?expand=providers. Upstream now returns DeviceWithProviders
# (Device + providers), which supersedes our Device.providers/DeviceProviderInfo
# fix; only the missing query parameter needs re-adding.
add_params.("getDevice", <<-Y, "[#1710]")
        - name: expand
          in: query
          description: Includes associated device provider data for the device in the `providers` attribute
          schema:
            type: string
            example: providers
            enum:
              - providers
            x-enumDescriptions:
              providers: Includes associated device provider data for the device
Y

# [#1711] listUserGroups after/limit pagination, keeping the old overload
add_params.("listUserGroups", <<-Y, "[#1711]", compat: true, at_end: true)
        - $ref: '#/components/parameters/queryAfter'
        - name: limit
          in: query
          description: Specifies the number of group results in a page
          schema:
            type: integer
            format: int32
Y

# [#1712] listDevices `fields` projection, keeping the old overload. The long
# description is parked verbatim in local-fixes.yaml under __listDevices_fields.
fields = saved[/^    __listDevices_fields:\n((?:      .*\n|\n)+)/, 1] or abort "__listDevices_fields missing"
# 25.0.6 signature: listDevices(after, limit, search, expand, fields)
add_params.("listDevices", fields.gsub(/^      /, "        "), "[#1712]", compat: true, at_end: true)

# [#1695] IdentityProvider.protocol: a named discriminator base so Jackson
# resolves the Protocol* subtype. ProtocolOidc in local-fixes.yaml also carries
# upstream's new `issuer`.
restore.("IdentityProviderProtocol", "[#1695]")
%w[ProtocolSaml ProtocolOAuth ProtocolOidc ProtocolMtls ProtocolIdVerification].each { |n| restore.(n, "[#1695]") }
changed = e.edit_schema("IdentityProvider") do |b|
  b.sub(/^        protocol:\n(?:          .*\n|            .*\n|              .*\n)+/) {
    "        protocol:\n          $ref: '#/components/schemas/IdentityProviderProtocol'\n"
  }
end
e.note "[#1695] IdentityProvider.protocol: -> IdentityProviderProtocol" if changed

# [#1622] expirePasswordWithTempPassword returns TempPassword (capital T)
changed = e.edit_operation("expirePasswordWithTempPassword") { |b| b.gsub("schemas/tempPassword'", "schemas/TempPassword'") }
e.note "[#1622] expirePasswordWithTempPassword: -> TempPassword" if changed

# [#1615] LinksResend.resend is an array of HrefObject
restore.("LinksResend", "[#1615]")

# [#1653] LogAuthenticationContext.rootSessionId
restore.("LogAuthenticationContext", "[#1653]")

# [#1684] UserFactorActivateResponse id/created/lastUpdated/profile/provider/...
restore.("UserFactorActivateResponse", "[#1684]")

# [#1686] User/GroupSchemaAttribute enum items as string; `unique` as string
%w[UserSchemaAttribute GroupSchemaAttribute].each { |n| restore.(n, "[#1686]") }

# [#1672] OAuth2 client JWKs: kty discriminator on the parent, EC crv,
# `nullabe` typo fixed. Responses too: upstream moved alg/use/crv onto
# request/response bases that don't generate as superclasses, so the getters
# JwkResponseDeserializer and ApplicationSSOPublicKeysIT use disappear.
%w[OAuth2ClientJsonSigningKeyRequest OAuth2ClientJsonWebKeyECRequest OAuth2ClientJsonWebKeyRsaRequest
   OAuth2ClientJsonSigningKeyResponse OAuth2ClientJsonWebKeyECResponse OAuth2ClientJsonWebKeyRsaResponse].each { |n| restore.(n, "[#1672]") }

# [compat] getUser / getDevice response types. Upstream returns UserGetSingleton
# and DeviceWithProviders, both `allOf: [User|Device, {...}]`. openapi-generator
# only emits `extends` for discriminated parents, so both generate as unrelated
# copies and every `User u = userApi.getUser(..)` / `Device d = getDevice(..)`
# breaks. Keep 25.x return types:
# - getUser -> User. UserGetSingleton only narrows _embedded to {blocks}; User's
#   _embedded map still carries it.
# - getDevice -> Device, with upstream's `providers` (List<DeviceProvider>) added
#   to Device so expand=providers data is still typed.
changed = e.edit_operation("getUser") { |b| b.gsub("schemas/UserGetSingleton'", "schemas/User'") }
e.note "[compat] getUser: UserGetSingleton -> User" if changed
changed = e.edit_operation("getDevice") { |b| b.gsub("schemas/DeviceWithProviders'", "schemas/Device'") }
e.note "[compat] getDevice: DeviceWithProviders -> Device" if changed
changed = e.edit_schema("Device") do |b|
  next b if b.include?("        providers:\n")
  b.sub(/^(        resourceAlternateId:\n)/) {
    "        providers:\n" \
    "          type: array\n" \
    "          description: List of providers for the device when the `expand=providers` query parameter is specified\n" \
    "          readOnly: true\n" \
    "          items:\n" \
    "            $ref: '#/components/schemas/DeviceProvider'\n#{$1}"
  }.tap { |nb| abort "Device: resourceAlternateId anchor not found" if nb == b }
end
e.note "[compat] Device.providers: added (List<DeviceProvider>)" if changed

File.write(f, e.to_s)
puts e.log.empty? ? "no changes (already patched)" : e.log.join("\n")
