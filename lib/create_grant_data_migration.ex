defmodule ValueFlows.Observe.CreateGrantDataMigration do
  @moduledoc """
  Gives local users the `:create` grant on the observable properties root, on instances that seeded the root before the seed granted it: without it, filing a new property under the root is refused.

  An instance that never ran the seed has no root, so the query finds nothing and nothing is done. Safe to re-run: granting again changes nothing.
  """
  import Ecto.Query
  alias EctoSparkles.DataMigration
  use DataMigration

  @impl DataMigration
  def base_query do
    root = ValueFlows.Observe.ObservableProperties.id()

    from(p in Needle.Pointer, where: p.id == ^root, select: %{id: p.id})
  end

  @impl DataMigration
  def config do
    %DataMigration.Config{
      async: false,
      batch_size: 1,
      throttle_ms: 0,
      repo: Bonfire.Common.Repo,
      first_id: "00000000000000000000000000"
    }
  end

  @impl DataMigration
  def migrate(results) do
    # the query holds at most the root, so this runs at most once
    if results != [], do: ValueFlows.Observe.Seeds.grant_create_to_local_users()

    :ok
  end
end
