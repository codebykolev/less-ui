defmodule LessUiTest do
  use ExUnit.Case, async: true

  @moduledoc """
  AC8.3: the app binds to loopback by default; all interfaces only when
  explicitly opted in.
  """

  describe "bind_ip/1 (AC8.3)" do
    test "nil (unset) -> loopback" do
      assert LessUi.bind_ip(nil) == {127, 0, 0, 1}
    end

    test "any value other than \"1\" -> loopback" do
      assert LessUi.bind_ip("true") == {127, 0, 0, 1}
      assert LessUi.bind_ip("yes") == {127, 0, 0, 1}
      assert LessUi.bind_ip("") == {127, 0, 0, 1}
    end

    test "\"1\" -> all interfaces (explicit opt-in)" do
      assert LessUi.bind_ip("1") == {0, 0, 0, 0}
    end
  end

  describe "endpoint config in this environment (dev/test)" do
    test "binds to loopback" do
      {:ok, http} = Application.get_env(:less_ui, LessUiWeb.Endpoint) |> Keyword.fetch(:http)
      assert Keyword.get(http, :ip) == {127, 0, 0, 1}
    end
  end
end
