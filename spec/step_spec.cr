require "spec"
require "../src/step"

module StepSpecViews
  def self.load(x : Int32)
    double(x)
  end

  step double(v) do
    v * 2
  end
end

class StepSpecCounter
  def initialize
    @total = 0
  end

  def add(items : Array(Int32), bonus : Int32)
    @total = merge_into(items, 7) + double(bonus) # a step touching @ivar, calling another step
    @total
  end

  step merge_into(arr, doc) do
    arr << doc
    arr.sum
  end

  step double(v) do
    v * 2
  end
end

# A real #step method must not be hijacked by the macro.
class StepSpecSpring
  def step(dt : Int32)
    dt * 2
  end

  def go
    step(3)
  end
end

describe "step" do
  it "expands to private def self in a module" do
    StepSpecViews.load(3).should eq 6
  end

  it "expands to a private instance def in a class" do
    StepSpecCounter.new.add([1], 3).should eq 14
  end

  it "leaves real #step methods alone" do
    StepSpecSpring.new.go.should eq 6
  end
end
