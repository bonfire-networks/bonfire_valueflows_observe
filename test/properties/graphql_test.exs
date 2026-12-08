# SPDX-License-Identifier: AGPL-3.0-only
defmodule ValueFlows.Observe.Properties.GraphQLTest do
  use ValueFlows.Observe.DataCase, async: true

  import Bonfire.Common.Simulation
  import ValueFlows.Observe.Simulate
  import ValueFlows.Observe.Test.Faking
  # import CommonsPub.Utils.Trendy

  alias ValueFlows.Observe.Observations

  describe "observable_property" do
    test "fetches an existing observable_property by ID" do
      user = fake_user!()
      observable_property = fake_observable_property!(user)

      q = observable_property_query()
      conn = user_conn(user)

      assert_observable_property(
        grumble_post_key(q, conn, :observable_property, %{
          id: observable_property.id
        })
      )
    end

    test "creates an observable property" do
      user = fake_user!()

      q = create_observable_property_mutation()
      conn = user_conn(user)
      vars = %{observable_property: observable_property_input()}
      # 
      r =
        grumble_post_key(
          q,
          conn,
          :create_observable_property,
          vars,
          "test",
          false
        )

      assert_observable_property(r)
    end

    test "updates an existing observable_property" do
      user = fake_user!()
      observable_property = fake_observable_property!(user)

      q = update_observable_property_mutation()
      conn = user_conn(user)

      vars = %{
        observable_property: Map.put(observable_property_input(), "id", observable_property.id)
      }

      # 
      r =
        grumble_post_key(
          q,
          conn,
          :update_observable_property,
          vars,
          "test",
          false
        )

      assert_observable_property(r)
    end

    test "deletes an existing observable_property" do
      user = fake_user!()
      observable_property = fake_observable_property!(user)

      q = delete_observable_property_mutation()
      conn = user_conn(user)

      fetch_q = observable_property_query()

      assert_observable_property(
        grumble_post_key(fetch_q, conn, :observable_property, %{id: observable_property.id})
      )

      assert grumble_post_key(q, conn, :delete_observable_property, %{
               id: observable_property.id
             })

      assert [%{"status" => 404}] =
               grumble_post_errors(fetch_q, conn, %{id: observable_property.id})
    end

    test "pages through the observable properties, and counts them" do
      user = fake_user!()
      observable_properties = some(5, fn -> fake_observable_property!(user) end)

      # the connection lists every category, as it is not told apart by facet yet, so the seeded root they are filed under is listed with them
      assert_connection_paging(
        user_conn(user),
        "observableProperties",
        [ValueFlows.Observe.ObservableProperties.id() | Enum.map(observable_properties, & &1.id)]
      )
    end

    test "the old observablePropertiesPages field is gone" do
      assert_old_field_gone(
        user_conn(fake_user!()),
        "observableProperties",
        "observablePropertiesPages"
      )
    end
  end
end
