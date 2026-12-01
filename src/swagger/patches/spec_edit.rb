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
# Shared helpers for the src/swagger/patches/*.rb scripts.
#
# The spec is edited as text (not parsed and re-dumped) so that the diff
# against upstream stays minimal and reviewable. Every lookup is scoped to the
# right section: components/examples reuses many schema names at the same
# indentation, so an unscoped search can silently patch an example instead.
class SpecEdit
  attr_reader :log

  # A schema body: its "    Name:" header line plus every following line that
  # is not the next 4-space-indented key.
  BODY = /(?:(?!    [A-Za-z0-9_]+:\n).*\n)*/

  def initialize(text)
    @s = text
    @log = []
  end

  def to_s = @s

  def note(msg) = @log << msg

  # Range of the components/schemas section.
  def schemas_range
    a = @s.index(/^  schemas:\n/) or abort "components/schemas not found"
    b = @s.index(/^  [A-Za-z]+:\n/, a + 1) || @s.size
    a...b
  end

  def self.schema_in(text, name)
    text[/^    #{Regexp.escape(name)}:\n#{BODY}/]
  end

  def schema(name)
    self.class.schema_in(@s[schemas_range], name)
  end

  def schema!(name) = schema(name) || abort("schema #{name} not found")

  # Replace one schema body; returns true if anything changed.
  def replace_schema(name, new_body)
    old = schema!(name)
    return false if old == new_body
    r = schemas_range
    @s[r] = @s[r].sub(old) { new_body }
    true
  end

  # Yield the schema body, store whatever the block returns.
  def edit_schema(name)
    replace_schema(name, yield(schema!(name)))
  end

  # Apply a block to every schema whose name matches +pattern+.
  def each_schema(pattern)
    r = schemas_range
    @s[r] = @s[r].gsub(/^    (#{pattern}):\n#{BODY}/) { |b| yield(Regexp.last_match(1), b) }
  end

  # Insert a new schema in sorted position.
  def add_schema(name, body)
    return false if schema(name)
    r = schemas_range
    names = @s[r].scan(/^    ([A-Za-z0-9_]+):\n/).flatten
    anchor = names.find { |n| n > name } or abort "no insertion anchor for #{name}"
    pos = @s.index(/^    #{Regexp.escape(anchor)}:\n/, r.begin)
    @s.insert(pos, body)
    true
  end

  # An operation body, from its "    get:"/"    post:"... line to the next
  # method or path. Scoped to the paths section.
  def operation(id)
    a = @s.index(/^paths:\n/) or abort "paths not found"
    b = @s.index(/^[a-z]+:\n/, a + 1) || @s.size
    @s[a...b].each_line.slice_before(/^(?:  \/|    (?:get|put|post|patch|delete|head|options):\n)/)
      .map(&:join).find { |chunk| chunk.match?(/^      operationId: #{Regexp.escape(id)}\n/) }
  end

  def edit_operation(id)
    old = operation(id) or abort "operation #{id} not found"
    new = yield(old.dup)
    return false if new == old
    a = @s.index(/^paths:\n/)
    @s.sub!(old) { new } if @s.index(old, a)
    true
  end
end
