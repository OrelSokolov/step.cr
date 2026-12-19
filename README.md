# step.cr

`step` — a named step inside a method: compact code meant for reading
by humans. It breaks big methods into readable named pieces and
separates the method itself — the public API — from the steps inside it.

Inside a module a `step` expands to a `private def self`, inside a
class — to a `private def` (instance level). Argument types are left
unannotated: the compiler infers them from the call sites, so a step
stays fully statically typed without a wall of annotations.

Below is the real evolution of one method — a views loader — taken
verbatim from the git history of the project it was born in.

## Stage 1: the monolith

The first committed version: one method does all the work. The merge
logic sits inline in a combined loop, the partial-name convention is
checked inline (with a `base[1..-6]?` magic-suffix hack), warning
strings are mixed with control flow. Readable only line by line; the
structure is invisible.

```crystal
module QuickSync::Views
  # Собрать Document из конвенционного каталога views.
  def self.load(dir : String) : Egui::Exml::Document
    pages = [] of Egui::Exml::Node
    partials = {} of String => Egui::Exml::Node

    page_files = Dir[File.join(dir, "pages", "*.exml")].sort
    partial_files = Dir[File.join(dir, "partials", "_*.exml")].sort

    (page_files + partial_files).each do |path|
      doc = Egui::Exml::Document.load(path)
      doc.pages.each { |p| pages << p }
      doc.partials.each { |k, v| partials[k] = v }

      # конвенция имени партиала: _<id>.exml ↔ <partial id="<id>">
      base = File.basename(path)
      if base.starts_with?('_')
        want = base[1..-6]? || ""
        if doc.partials.empty?
          STDERR.puts "views: #{path}: нет <partial id> — файл пропущен"
        elsif !doc.partials.has_key?(want)
          STDERR.puts "views: #{path}: <partial id> не совпадает " \
                      "с именем файла (ждали #{want})"
        end
      end
      if doc.pages.empty? && doc.partials.empty?
        STDERR.puts "views: #{path}: ни страниц, ни партиалов — пусто"
      end
    end

    Egui::Exml::Document.new(pages, partials)
  end
end
```

## Stage 2: private helpers

The chunks are factored out — and each one drags a full typed
signature. The duplication is gone, but the private plumbing is
visually identical to the public API, soon outnumbers it, and the one
published method drowns in `private def self` walls.

```crystal
module QuickSync::Views
  def self.load(dir : String) : Egui::Exml::Document
    pages = [] of Egui::Exml::Node
    partials = {} of String => Egui::Exml::Node

    Dir[File.join(dir, "pages", "*.exml")].sort.each do |path|
      doc = Egui::Exml::Document.load(path)
      merge_into(pages, partials, doc)
      warn_if_empty(path, doc)
    end

    Dir[File.join(dir, "partials", "_*.exml")].sort.each do |path|
      doc = Egui::Exml::Document.load(path)
      merge_into(pages, partials, doc)
      warn_if_empty(path, doc)
      warn_if_id_mismatch(path, doc)
    end

    Egui::Exml::Document.new(pages, partials)
  end

  # Дописать содержимое разобранного файла в общий набор.
  private def self.merge_into(pages : Array(Egui::Exml::Node),
                              partials : Hash(String, Egui::Exml::Node),
                              doc : Egui::Exml::Document)
    doc.pages.each { |page| pages << page }
    doc.partials.each { |id, node| partials[id] = node }
  end

  private def self.warn_if_empty(path : String, doc : Egui::Exml::Document)
    if doc.pages.empty? && doc.partials.empty?
      warn path, "ни страниц, ни партиалов — пусто"
    end
  end

  # Конвенция: файл partials/_<id>.exml обязан содержать <partial id="<id>">.
  private def self.warn_if_id_mismatch(path : String, doc : Egui::Exml::Document)
    want = File.basename(path, ".exml")[1..] # "_<id>" → "<id>"
    if doc.partials.empty?
      warn path, "нет <partial id> — файл пропущен"
    elsif !doc.partials.has_key?(want)
      warn path, "<partial id> не совпадает с именем файла (ждали #{want})"
    end
  end

  private def self.warn(path : String, message : String)
    STDERR.puts "views: #{path}: #{message}"
  end
end
```

## Stage 3: `step`

The same factoring, one-line step headers. `load` stays the only
method that reads as API; `merge_into` is reused by both loops, `warn`
is called by two other steps, and no step can be mistaken for a public
method — or for a plain private one.

```crystal
require "step"

module QuickSync::Views
  def self.load(dir : String) : Egui::Exml::Document
    pages = [] of Egui::Exml::Node
    partials = {} of String => Egui::Exml::Node

    # страницы: что бы ни лежало в pages/, собираем как есть
    Dir[File.join(dir, "pages", "*.exml")].sort.each do |path|
      doc = Egui::Exml::Document.load(path)
      merge_into(pages, partials, doc)
      warn_if_empty(path, doc)
    end

    # партиалы: конвенция имени — _<id>.exml ↔ <partial id="<id>">
    Dir[File.join(dir, "partials", "_*.exml")].sort.each do |path|
      doc = Egui::Exml::Document.load(path)
      merge_into(pages, partials, doc) # шаг переиспользуется обоими циклами
      warn_if_empty(path, doc)
      warn_if_id_mismatch(path, doc)
    end

    Egui::Exml::Document.new(pages, partials)
  end

  # Дописать содержимое разобранного файла в общий набор.
  step merge_into(pages, partials, doc) do
    doc.pages.each { |page| pages << page }
    doc.partials.each { |id, node| partials[id] = node }
  end

  step warn_if_empty(path, doc) do
    if doc.pages.empty? && doc.partials.empty?
      warn path, "ни страниц, ни партиалов — пусто"
    end
  end

  # Конвенция: файл partials/_<id>.exml обязан содержать <partial id="<id>">.
  step warn_if_id_mismatch(path, doc) do
    want = File.basename(path, ".exml")[1..] # "_<id>" → "<id>"
    if doc.partials.empty?
      warn path, "нет <partial id> — файл пропущен"
    elsif !doc.partials.has_key?(want)
      warn path, "<partial id> не совпадает с именем файла (ждали #{want})"
    end
  end

  step warn(path, message) do
    STDERR.puts "views: #{path}: #{message}"
  end
end
```

Steps can call other steps, touch instance state (in a class) and be
reused from several places — they are ordinary private methods under
the hood, just declared in a form that reads like a method and is
impossible to mistake for the public API.

## Precedence

A receiver-less call that resolves to a real method (e.g. `Spring#step`)
still calls the method — the macro only expands where no method
matches, so existing `#step` methods keep working.

## Installation

```yaml
dependencies:
  step:
    github: OrelSokolov/step.cr
```
