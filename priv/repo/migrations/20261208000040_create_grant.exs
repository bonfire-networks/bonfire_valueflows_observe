defmodule ValueFlows.Observe.Repo.Migrations.CreateGrant do
  @moduledoc false
  use Ecto.Migration

  # Gives local users `:create` under the observable properties root on instances that seeded it before the seed granted it.
  def up, do: ValueFlows.Observe.CreateGrantDataMigration.up()
  def down, do: :ok
end
