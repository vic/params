defmodule Params.DefOverrideTest do
  use ExUnit.Case

  # Mimics libraries such as Phoenix.Component that replace Kernel.def/2
  # with a macro wrapping each single argument in a call to another macro.
  defmodule Annotate do
    defmacro __using__(_) do
      quote do
        import Kernel, except: [def: 2]
        import Params.DefOverrideTest.Annotate, only: [def: 2]
      end
    end

    defmacro def(call, body) do
      quote do
        Kernel.def(unquote(annotate(call)), unquote(body))
      end
    end

    defp annotate({name, meta, [arg]}) do
      {name, meta, [quote(do: Params.DefOverrideTest.Annotate.pattern!(unquote(arg)))]}
    end

    defp annotate(call), do: call

    defmacro pattern!(arg), do: arg
  end

  defmodule WithOverriddenDef do
    use Annotate
    use Params

    defparams(kitten(%{name!: :string}))

    defparams puppy(%{name: :string}) do
      def changeset(ch, params) do
        ch
        |> Ecto.Changeset.cast(params, [:name])
        |> Ecto.Changeset.validate_length(:name, min: 3)
      end
    end

    def hello(name), do: "hello #{name}"
  end

  test "defparams works in modules that override def" do
    assert WithOverriddenDef.kitten(%{"name" => "Garfield"}).valid?
    refute WithOverriddenDef.kitten(%{}).valid?
    assert WithOverriddenDef.puppy(%{"name" => "Rex"}).valid?
    refute WithOverriddenDef.puppy(%{"name" => "R"}).valid?
    assert "hello world" == WithOverriddenDef.hello("world")
  end
end
