defmodule ValueFlows.Observe.CreateGrantDataMigrationTest do
  @moduledoc "A properties root seeded before local users were granted `:create` under it has no such grant, so nobody may file a property under it: the data migration adds the grant, once, and does nothing where the root was never seeded."
  use ValueFlows.Observe.DataCase, async: false

  import Bonfire.Common.Config, only: [repo: 0]
  import ValueFlows.Observe.Simulate
  alias ValueFlows.Observe.CreateGrantDataMigration, as: Migration
  alias ValueFlows.Observe.ObservableProperties

  defp migrate!, do: Migration.migrate(repo().all(Migration.base_query()))

  defp revoke_grant! do
    {:ok, acl} =
      Bonfire.Boundaries.Acls.get_or_create_object_custom_acl(ObservableProperties.id(),
        skip_boundary_check: true
      )

    Bonfire.Boundaries.Grants.remove_subject_from_acl(
      Bonfire.Boundaries.Circles.get_id!(:local),
      acl,
      skip_boundary_check: true
    )

    acl
  end

  # the grants the migration adds: the local circle's, on the root's own ACL
  defp grants_count(acl) do
    local = Bonfire.Boundaries.Circles.get_id!(:local)

    repo().aggregate(
      from(g in Bonfire.Data.AccessControl.Grant,
        where: g.acl_id == ^acl.id and g.subject_id == ^local
      ),
      :count
    )
  end

  test "a root with no grant lets a local user create a property under it after the migration" do
    user = fake_user!()
    revoke_grant!()

    refute Bonfire.Boundaries.can?(user, :create, ObservableProperties.id()) == true
    assert {:error, _} = ObservableProperties.create(user, observable_property())

    migrate!()

    assert Bonfire.Boundaries.can?(user, :create, ObservableProperties.id()) == true
    assert {:ok, property} = ObservableProperties.create(user, observable_property())
    assert property.parent_category_id == ObservableProperties.id()
  end

  test "running it twice adds no second grant and raises nothing" do
    user = fake_user!()
    acl = revoke_grant!()
    assert grants_count(acl) == 0

    migrate!()
    once = grants_count(acl)
    assert once == 1

    migrate!()

    assert grants_count(acl) == once
    assert Bonfire.Boundaries.can?(user, :create, ObservableProperties.id()) == true
  end

  test "where the root was never seeded it does nothing and does not fail" do
    root = ObservableProperties.id()
    repo().delete_all(from(p in Needle.Pointer, where: p.id == ^root))

    assert repo().all(Migration.base_query()) == []
    assert :ok = Migration.migrate(repo().all(Migration.base_query()))
  end
end
