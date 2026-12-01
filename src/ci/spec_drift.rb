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
# Reports how the latest upstream management-minimal.yaml differs from the
# spec this SDK is generated from.
#
# To avoid flagging our own deliberate edits, the upstream file is first run
# through src/swagger/patches/*.rb, exactly as a refresh would, and then
# compared structurally (operations, parameters, schemas, properties, enums)
# with src/swagger/api.yaml. Only real upstream changes remain.
#
# Usage:
#   ruby src/ci/spec_drift.rb [--upstream FILE|URL] [--json OUT] [--markdown OUT]
#
# Exit status: 0 = no drift, 3 = drift found, anything else = error.

require "json"
require "net/http"
require "optparse"
require "tmpdir"
require "uri"
require "yaml"

UPSTREAM_URL = "https://raw.githubusercontent.com/okta/okta-management-openapi-spec/master/dist/current/management-minimal.yaml"
ROOT = File.expand_path("../..", __dir__)
LOCAL_SPEC = File.join(ROOT, "src/swagger/api.yaml")
PATCHES = %w[apply-sdk-patches.rb apply-local-fixes.rb].map { |p| File.join(ROOT, "src/swagger/patches", p) }

opts = { upstream: UPSTREAM_URL }
OptionParser.new do |o|
  o.on("--upstream SRC", "Upstream spec file or URL") { |v| opts[:upstream] = v }
  o.on("--json OUT", "Write a JSON report") { |v| opts[:json] = v }
  o.on("--markdown OUT", "Write a Markdown report") { |v| opts[:markdown] = v }
  o.on("--slack OUT", "Write a Slack Block Kit payload (no channel)") { |v| opts[:slack] = v }
  o.on("--report-url URL", "Link included in the Slack message") { |v| opts[:report_url] = v }
end.parse!

def fetch(src)
  return File.read(src) unless src.start_with?("http")
  uri = URI(src)
  5.times do
    res = Net::HTTP.get_response(uri)
    case res
    when Net::HTTPSuccess then return res.body
    when Net::HTTPRedirection then uri = URI(res["location"])
    else abort "failed to fetch #{src}: HTTP #{res.code}"
    end
  end
  abort "too many redirects fetching #{src}"
end

def parse_spec(text) = YAML.unsafe_load(text)

def version(spec) = spec.dig("info", "version").to_s

def operations(spec)
  ops = {}
  (spec["paths"] || {}).each do |path, item|
    item.each do |method, op|
      next unless op.is_a?(Hash) && op["operationId"]
      params = (op["parameters"] || []).map { |p| p["name"] || p["$ref"].to_s.split("/").last }
      ops[op["operationId"]] = { "method" => method.upcase, "path" => path, "tag" => (op["tags"] || ["?"]).first, "params" => params }
    end
  end
  ops
end

# Flattened view of a schema: own + allOf properties, enum, required.
def schema_shape(schemas, name)
  s = schemas[name] || {}
  props = {}
  [s, *(s["allOf"] || [])].each { |part| props.merge!(part["properties"] || {}) if part.is_a?(Hash) }
  {
    "props" => props.transform_values { |v| v["$ref"]&.split("/")&.last || v["type"] || (v["allOf"] || v["oneOf"] || v["anyOf"]) && "composed" },
    "enum" => Array(s["enum"]).map(&:to_s),
    "required" => Array(s["required"]),
  }
end

local_text = File.read(LOCAL_SPEC)
upstream_raw = fetch(opts[:upstream])
header = local_text[/\A(?:#.*\n)+/].to_s

# Apply the SDK patches to a copy of upstream, as a refresh would.
patched_text, patch_log = Dir.mktmpdir do |dir|
  path = File.join(dir, "api.yaml")
  File.write(path, header + upstream_raw)
  logs = PATCHES.map { |script|
    out = IO.popen(["ruby", script, path], err: [:child, :out], &:read)
    abort "#{File.basename(script)} failed:\n#{out}" unless $?.success?
    "#{File.basename(script)}:\n#{out}"
  }
  [File.read(path), logs.join("\n")]
end

local = parse_spec(local_text)
upstream = parse_spec(patched_text)
lo, uo = operations(local), operations(upstream)
ls, us = local.dig("components", "schemas") || {}, upstream.dig("components", "schemas") || {}

report = {
  "local_version" => version(local),
  "upstream_version" => version(upstream),
  "upstream_source" => opts[:upstream],
  "baseline_commit" => nil,
  "operations_added" => (uo.keys - lo.keys).sort.map { |k| uo[k].merge("operationId" => k) },
  "operations_removed" => (lo.keys - uo.keys).sort.map { |k| lo[k].merge("operationId" => k) },
  "operations_changed" => [],
  "schemas_added" => (us.keys - ls.keys).sort,
  "schemas_removed" => (ls.keys - us.keys).sort,
  "schemas_changed" => [],
}

(lo.keys & uo.keys).sort.each do |id|
  a, b = lo[id], uo[id]
  diff = {}
  diff["moved"] = "#{a["method"]} #{a["path"]} -> #{b["method"]} #{b["path"]}" if a.values_at("method", "path") != b.values_at("method", "path")
  diff["params_added"] = b["params"] - a["params"] unless (b["params"] - a["params"]).empty?
  diff["params_removed"] = a["params"] - b["params"] unless (a["params"] - b["params"]).empty?
  report["operations_changed"] << { "operationId" => id }.merge(diff) unless diff.empty?
end

(ls.keys & us.keys).sort.each do |name|
  a, b = schema_shape(ls, name), schema_shape(us, name)
  diff = {}
  diff["props_added"] = b["props"].keys - a["props"].keys
  diff["props_removed"] = a["props"].keys - b["props"].keys
  diff["props_retyped"] = (a["props"].keys & b["props"].keys).filter_map { |p| "#{p}: #{a["props"][p]} -> #{b["props"][p]}" if a["props"][p] != b["props"][p] }
  diff["enum_added"] = b["enum"] - a["enum"]
  diff["enum_removed"] = a["enum"] - b["enum"]
  diff["newly_required"] = b["required"] - a["required"]
  diff.reject! { |_, v| v.empty? }
  report["schemas_changed"] << { "schema" => name }.merge(diff) unless diff.empty?
end
# Patches that applied cleanly to the spec we ship but did nothing to the new
# upstream file: either fixed upstream (drop the patch) or no longer matching
# (fix the patch). The tags are the "[n]" / "[#1234]" prefixes each script logs.
applied_tags = ->(log) { log.scan(/^(\[[^\]]+\]) /).flatten.uniq }
pin = File.read(File.join(ROOT, "src/swagger/patches/UPSTREAM")).scan(/^(\w+)=(.*)$/).to_h
baseline_url = "https://raw.githubusercontent.com/#{pin["repo"]}/#{pin["commit"]}/#{pin["path"]}"
baseline_log = Dir.mktmpdir do |dir|
  path = File.join(dir, "api.yaml")
  File.write(path, header + fetch(baseline_url))
  PATCHES.map { |sc| IO.popen(["ruby", sc, path], err: [:child, :out], &:read) }.join
end
report["baseline_commit"] = pin["commit"]
report["patches_not_applied"] = applied_tags.(baseline_log) - applied_tags.(patch_log)

counts = %w[operations_added operations_removed operations_changed schemas_added schemas_removed schemas_changed patches_not_applied].to_h { |k| [k, report[k].size] }
report["counts"] = counts
drift = counts.values.sum.positive? || report["local_version"] != report["upstream_version"]
# Breaking = anything removed, or a property/enum/param removed or retyped, or a newly required field.
report["breaking"] = counts["operations_removed"].positive? || counts["schemas_removed"].positive? ||
  report["operations_changed"].any? { |c| c["params_removed"] || c["moved"] } ||
  report["schemas_changed"].any? { |c| c["props_removed"] || c["props_retyped"] || c["enum_removed"] || c["newly_required"] }
report["drift"] = drift

File.write(opts[:json], JSON.pretty_generate(report)) if opts[:json]

if opts[:markdown]
  md = +"## OpenAPI spec drift: #{report["local_version"]} (SDK) → #{report["upstream_version"]} (upstream)\n\n"
  md << "Upstream `management-minimal.yaml`, after applying `src/swagger/patches/*.rb`, compared with `src/swagger/api.yaml`.\n\n"
  md << "| | count |\n|---|---|\n" + counts.map { |k, v| "| #{k.tr("_", " ")} | #{v} |" }.join("\n") + "\n\n"
  md << "**Potentially breaking: #{report["breaking"] ? "yes" : "no"}**\n\n"
  list = ->(title, items, &fmt) {
    next if items.empty?
    md << "### #{title} (#{items.size})\n\n"
    items.first(100).each { |i| md << "- #{fmt ? fmt.(i) : i}\n" }
    md << "- …and #{items.size - 100} more\n" if items.size > 100
    md << "\n"
  }
  list.("Operations removed", report["operations_removed"]) { |o| "`#{o["operationId"]}` #{o["method"]} `#{o["path"]}` [#{o["tag"]}]" }
  list.("Operations added", report["operations_added"]) { |o| "`#{o["operationId"]}` #{o["method"]} `#{o["path"]}` [#{o["tag"]}]" }
  list.("Operations changed", report["operations_changed"]) { |o| "`#{o["operationId"]}`: " + o.except("operationId").map { |k, v| "#{k} #{Array(v).join(", ")}" }.join("; ") }
  list.("Schemas removed", report["schemas_removed"]) { |s| "`#{s}`" }
  list.("Schemas added", report["schemas_added"]) { |s| "`#{s}`" }
  list.("Patches that no longer apply (fixed upstream, or need updating)", report["patches_not_applied"]) { |t| "`#{t}` — see src/swagger/patches/README.md" }
  list.("Schemas changed", report["schemas_changed"]) { |s| "`#{s["schema"]}`: " + s.except("schema").map { |k, v| "#{k} #{v.first(10).join(", ")}#{" …" if v.size > 10}" }.join("; ") }
  md << "<details><summary>Patch script output</summary>\n\n```\n#{patch_log}```\n</details>\n"
  File.write(opts[:markdown], md)
end

if opts[:slack]
  c = report["counts"]
  head = if !report["drift"] then ":white_check_mark: *Okta Java SDK: OpenAPI spec is up to date with upstream*"
         elsif report["breaking"] then ":warning: *Okta Java SDK: upstream OpenAPI spec has drifted (potentially breaking)*"
         else ":information_source: *Okta Java SDK: upstream OpenAPI spec has drifted*"
         end
  text = [
    head,
    "SDK `#{report["local_version"]}` → upstream `#{report["upstream_version"]}`",
    "Operations: +#{c["operations_added"]} / -#{c["operations_removed"]} / ~#{c["operations_changed"]}   " \
      "Schemas: +#{c["schemas_added"]} / -#{c["schemas_removed"]} / ~#{c["schemas_changed"]}",
  ]
  text << "Patches no longer applying: #{report["patches_not_applied"].map { |t| "`#{t}`" }.join(", ")}" unless report["patches_not_applied"].empty?
  blocks = [{ "type" => "section", "text" => { "type" => "mrkdwn", "text" => text.join("\n") } }]
  if opts[:report_url]
    blocks << { "type" => "actions", "elements" => [
      { "type" => "button", "text" => { "type" => "plain_text", "text" => "View full report" }, "url" => opts[:report_url] },
    ] }
  end
  File.write(opts[:slack], JSON.generate({ "text" => text.first, "blocks" => blocks }))
end

puts "SDK spec #{report["local_version"]}, upstream #{report["upstream_version"]}: " +
  counts.map { |k, v| "#{k}=#{v}" }.join(" ") + " breaking=#{report["breaking"]}"
exit(drift ? 3 : 0)
