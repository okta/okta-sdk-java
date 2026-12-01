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
# Re-applies the SDK-specific fixes that the upstream spec needs in order to
# generate compilable Java with openapi-generator 7.15.0.
#
# Usage: ruby src/swagger/patches/apply-sdk-patches.rb src/swagger/api.yaml
#
# Idempotent: re-running on an already-patched file is a no-op.
# Each patch is upstream-reportable; see src/swagger/patches/README.md.
require_relative "spec_edit"

f = ARGV[0] or abort "usage: #{$0} <api.yaml>"
e = SpecEdit.new(File.read(f))

# [1] SamlAttributeStatement{Expression,Group}: the parent's `type` discriminator
# needs a matching enum on each subtype; without it the generator NPEs.
%w[Expression Group].each do |t|
  name = "SamlAttributeStatement#{t}"
  changed = e.edit_schema(name) do |b|
    next b if b.match?(/^          enum:\n            - #{t.upcase}\n/)
    b.sub(/(        type:\n          type: string\n          description: The type of attribute statements object\n)/) {
      "#{$1}          enum:\n            - #{t.upcase}\n"
    }
  end
  e.note "[1] #{name}: restored type enum" if changed
end

# [2] UserFactor* subtypes re-declare factorType/provider with narrower types:
# getters can't override UserFactor's, and `example:`-only factorType emits a
# bare identifier (`of(token:hotp)`). Drop the overrides.
e.each_schema("UserFactor[A-Za-z0-9]*") do |name, b|
  next b if %w[UserFactor UserFactorType].include?(name)
  nb = b
    .gsub(/^            factorType:\n              example: [^\n]+\n/, "")
    .gsub(/^            provider:\n(?:              type: string\n)?              enum:\n(?:                - [A-Z_]+\n)+/, "")
  e.note "[2] #{name}: dropped factorType/provider override" if nb != b
  nb
end

# [3] UserFactorVerifyResponse._embedded: allOf-wrapped additionalProperties
# generates `this.embedded = ;`. Use a plain typed map.
changed = e.edit_schema("UserFactorVerifyResponse") do |b|
  b.sub(/(        _embedded:\n)          allOf:\n            - additionalProperties:\n                type: object\n                nullable: true\n                readOnly: true\n/) {
    "#{$1}          type: object\n          additionalProperties:\n            type: object\n            nullable: true\n            readOnly: true\n"
  }
end
e.note "[3] UserFactorVerifyResponse: unwrapped _embedded allOf" if changed

# [4] AccessPolicy / DeviceSignalCollectionPolicy re-declare _embedded with a
# type incompatible with Policy.getEmbedded().
%w[AccessPolicy DeviceSignalCollectionPolicy].each do |name|
  changed = e.edit_schema(name) do |b|
    b.sub(/^            _embedded:\n(?:              .*\n|                .*\n|                  .*\n)+/, "")
  end
  e.note "[4] #{name}: dropped _embedded override" if changed
end

# [5] createPolicy/replacePolicy use CreateOrUpdatePolicy, which is not a
# supertype of PasswordPolicy/OktaSignOnPolicy; the builders can't pass them.
%w[createPolicy replacePolicy].each do |op|
  changed = e.edit_operation(op) { |b| b.gsub("schemas/CreateOrUpdatePolicy'", "schemas/Policy'") }
  e.note "[5] #{op}: CreateOrUpdatePolicy -> Policy" if changed
end

# [6] Group profiles: upstream made GroupProfile a discriminator-less anyOf and
# dropped additionalProperties, objectClass and the AD fields, so custom group
# attributes are lost. Restore the 25.x definitions from group-profiles.yaml.
saved = File.read(File.join(__dir__, "group-profiles.yaml"))
%w[GroupProfile OktaUserGroupProfile OktaActiveDirectoryGroupProfile].each do |name|
  want = SpecEdit.schema_in(saved, name) or abort "#{name} missing from group-profiles.yaml"
  e.note "[6] #{name}: restored SDK definition" if e.replace_schema(name, want)
end

File.write(f, e.to_s)
puts e.log.empty? ? "no changes (already patched)" : e.log.join("\n")
