# `step` — a named step inside a method. The goal is compact code meant
# for READING BY HUMANS: it helps make big methods readable by breaking
# them into named pieces, and separates the method itself — the public
# API — from the STEPS inside it: a `step` declaration is impossible to
# mistake for a public or plain private method.
#
# Expands to a `private def self.<name>` inside a module and a
# `private def <name>` (instance method) inside a class. Argument types
# are left unannotated — the compiler infers them from the call sites.
# The full before/after example lives in the README.
#
#   step merge_into(pages, partials, doc) do
#     doc.pages.each { |page| pages << page }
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
