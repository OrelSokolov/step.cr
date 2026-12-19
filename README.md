# step.cr

`step` — a named step inside a method: compact code meant for reading
by humans. It helps break big methods into readable named pieces and
separates the method itself from the steps inside it.

Expands to a `private def self` inside a module and a `private def`
(instance level) inside a class. Argument types are left unannotated —
the compiler infers them from the call sites.

```crystal
require "step"

module Views
  def self.load(dir : String)
    pages = [] of String
    collect(dir).each { |p| pages << p }
    pages
  end

  step collect(path) do
    Dir[File.join(path, "*.exml")].sort
  end
end
```

A receiver-less call that resolves to a real method (e.g. `Spring#step`)
still calls the method — the macro only expands where no method matches.

## Installation

```yaml
dependencies:
  step:
    github: OrelSokolov/step.cr
```
