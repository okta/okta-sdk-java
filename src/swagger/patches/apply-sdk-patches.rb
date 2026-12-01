#!/usr/bin/env ruby
# Re-applies the SDK-specific fixes that the upstream spec needs in order to
# generate compilable Java with openapi-generator 7.15.0.
#
# Usage: ruby src/swagger/patches/apply-sdk-patches.rb src/swagger/api.yaml
#
# Every patch is idempotent: re-running on an already-patched file is a no-op.
# Each is upstream-reportable; see src/swagger/patches/README.md.
f = ARGV[0] or abort "usage: #{$0} <api.yaml>"
s = File.read(f)
log = []

blk = ->(name) { s[/^    #{Regexp.escape(name)}:\n(?:(?!    [A-Za-z0-9_]+:\n).*\n)*/] }
sub_blk = ->(name, &edit) {
  b = blk.(name) or return nil
  nb = edit.call(b)
  return nil if nb == b
  s.sub!(b) { nb }; name
}

# [1] SamlAttributeStatement{Expression,Group}: the oneOf parent declares a
# `type` discriminator, but the subtypes dropped the matching enum. The
# generator NPEs on the missing allowableValues. Restore the single-value enum.
%w[Expression Group].each do |t|
  name = "SamlAttributeStatement#{t}"
  r = sub_blk.(name) { |b|
    next b if b =~ /^          enum:\n            - #{t.upcase}\n/
    b.sub(/(        type:\n          type: string\n          description: The type of attribute statements object\n)/) {
      "#{$1}          enum:\n            - #{t.upcase}\n"
    }
  }
  log << "[1] #{name}: restored type enum" if r
end

# [2] UserFactor* subtypes: each re-declares factorType/provider, narrowing the
# parent's types. Generated getters then cannot override UserFactor's, and
# `example:`-only factorType emits an unquoted bare word (`of(token:hotp)`).
# Drop the overrides and inherit from UserFactor.
s = s.gsub(/^    (UserFactor[A-Za-z0-9]*):\n(?:(?!    [A-Za-z0-9_]+:\n).*\n)*/) { |b|
  name = $1
  next b if %w[UserFactor UserFactorType].include?(name)
  b2 = b
    .gsub(/^            factorType:\n              example: [^\n]+\n/, "")
    .gsub(/^            provider:\n(?:              type: string\n)?              enum:\n(?:                - [A-Z_]+\n)+/, "")
  log << "[2] #{name}: dropped factorType/provider override" if b2 != b
  b2
}

# [3] UserFactorVerifyResponse._embedded: the allOf-wrapped additionalProperties
# generates `this.embedded = ;` (no initialiser). Use a plain typed map.
r = sub_blk.("UserFactorVerifyResponse") { |b|
  b.sub(/(        _embedded:\n)          allOf:\n            - additionalProperties:\n                type: object\n                nullable: true\n                readOnly: true\n/) {
    "#{$1}          type: object\n          additionalProperties:\n            type: object\n            nullable: true\n            readOnly: true\n"
  }
}
log << "[3] UserFactorVerifyResponse: unwrapped _embedded allOf" if r

# [4] AccessPolicy / DeviceSignalCollectionPolicy: both re-declare _embedded
# with a narrower type than Policy's, so getEmbedded() cannot override.
%w[AccessPolicy DeviceSignalCollectionPolicy].each do |name|
  r = sub_blk.(name) { |b|
    b.sub(/^            _embedded:\n(?:              .*\n|                .*\n|                  .*\n)+/, "")
  }
  log << "[4] #{name}: dropped _embedded override" if r
end

# [5] createPolicy/replacePolicy: upstream switched the request/response to
# CreateOrUpdatePolicy, which is not a supertype of PasswordPolicy or
# OktaSignOnPolicy, so the hand-written policy builders cannot pass their
# objects. Point both back at Policy.
%w[createPolicy replacePolicy].each do |op|
  before = s.dup
  s.sub!(/(operationId: #{op}\n(?:(?!      operationId:).*\n)*?)(?=      operationId:|\z)/m) {
    $1.gsub("schemas/CreateOrUpdatePolicy", "schemas/Policy")
  }
  log << "[5] #{op}: CreateOrUpdatePolicy -> Policy" if s != before
end

# [6] GroupProfile / OktaUserGroupProfile / OktaActiveDirectoryGroupProfile:
# upstream turned GroupProfile into a discriminator-less anyOf and dropped
# `additionalProperties: true`, `objectClass`, and the AD fields groupScope,
# groupType, managedBy and objectSid. Custom group attributes then have nowhere
# to land and impl's Group(Profile) (de)serializers no longer compile.
# Restore the pre-refresh definitions (kept verbatim in group-profiles.yaml).
saved = File.read(File.join(__dir__, "group-profiles.yaml"))
%w[GroupProfile OktaUserGroupProfile OktaActiveDirectoryGroupProfile].each do |name|
  want = saved[/^    #{name}:\n(?:(?!    [A-Za-z0-9_]+:\n).*\n)*/] or abort "missing #{name} in group-profiles.yaml"
  have = blk.(name) or abort "missing #{name} in spec"
  next if have == want
  s.sub!(have) { want }; log << "[6] #{name}: restored SDK definition"
end

File.write(f, s)
puts log.empty? ? "no changes (already patched)" : log.join("\n")
