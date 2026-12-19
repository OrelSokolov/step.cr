# `step` — a named step inside a method. The goal is compact code meant
# for READING BY HUMANS: it helps make big methods readable by breaking
# them into named pieces, and separates the method itself from the STEPS
# inside it.
#
# Expands to a `private def self.<name>` inside a module and a
# `private def <name>` (instance method) inside a class. Argument types
# are left unannotated — the compiler infers them from the call sites.
#
#   module Views
#     def self.load(dir)
#       collect(dir) # a step, called like any method
#     end
#
#     step collect(path) do
#       Dir[File.join(path, "*.exml")].sort
#     end
#   end
#
# Precedence: a receiver-less call that resolves to a real method (say,
# `Spring#step`) still calls the method — the macro only expands where no
# method matches, so existing `#step` methods keep working.

macro step(call, &body)
  {% if @type.module? %}
    private def self.{{call.name.id}}({{call.args.map(&.id).splat}})
      {{body.body}}
    end
  {% else %}
    private def {{call.name.id}}({{call.args.map(&.id).splat}})
      {{body.body}}
    end
  {% end %}
end
