# SPDX-License-Identifier: AGPL-3.0-only
defmodule ValueFlows.Observe.Phenomenons.GraphQLTest do
  use ValueFlows.Observe.DataCase, async: true

  import Bonfire.Common.Simulation
  import ValueFlows.Observe.Simulate
  import ValueFlows.Observe.Test.Faking
  # import CommonsPub.Utils.Trendy

  alias ValueFlows.Observe.Observations

  describe "observable_phenomenon" do
    test "fetches an existing observable_phenomenon by ID" do
      user = fake_user!()
      observable_phenomenon = fake_observable_phenomenon!(user)

      q = observable_phenomenon_query()
      conn = user_conn(user)

      assert_observable_phenomenon(
        grumble_post_key(q, conn, :observable_phenomenon, %{
          id: observable_phenomenon.id
        })
      )
    end

    test "creates a new observable_phenomenon" do
      user = fake_user!()
      observable_property = fake_observable_property!(user)

      q = create_observable_phenomenon_mutation()
      conn = user_conn(user)

      vars = %{
        observable_phenomenon: observable_phenomenon_input(observable_property)
      }

      # 
      r = grumble_post_key(q, conn, :create_observable_phenomenon, vars)
      assert_observable_phenomenon(r)
    end

    test "a created observable_phenomenon's formula_quantifier is stored and read back" do
      user = fake_user!()
      observable_property = fake_observable_property!(user)
      conn = user_conn(user)

      input = observable_phenomenon_input(observable_property, %{"formulaQuantifier" => 2.5})

      created =
        grumble_post_key(
          create_observable_phenomenon_mutation(),
          conn,
          :create_observable_phenomenon,
          %{
            observable_phenomenon: input
          }
        )

      assert created["formulaQuantifier"] == 2.5

      assert 2.5 ==
               grumble_post_key(observable_phenomenon_query(), conn, :observable_phenomenon, %{
                 id: created["id"]
               })["formulaQuantifier"]
    end

    test "updates an existing observable_phenomenon" do
      user = fake_user!()
      observable_property = fake_observable_property!(user)

      observable_phenomenon = fake_observable_phenomenon!(user, observable_property)

      q = update_observable_phenomenon_mutation()
      conn = user_conn(user)

      vars = %{
        observable_phenomenon:
          Map.put(
            observable_phenomenon_input(observable_property, %{
              "note" => "updated"
            }),
            "id",
            observable_phenomenon.id
          )
      }

      # 
      r = grumble_post_key(q, conn, :update_observable_phenomenon, vars)
      assert_observable_phenomenon(r)
    end

    test "deletes an existing observable_phenomenon" do
      user = fake_user!()
      observable_phenomenon = fake_observable_phenomenon!(user)

      q = delete_observable_phenomenon_mutation()
      conn = user_conn(user)

      fetch_q = observable_phenomenon_query()

      assert_observable_phenomenon(
        grumble_post_key(fetch_q, conn, :observable_phenomenon, %{id: observable_phenomenon.id})
      )

      assert grumble_post_key(q, conn, :delete_observable_phenomenon, %{
               id: observable_phenomenon.id
             })

      assert [%{"status" => 404}] =
               grumble_post_errors(fetch_q, conn, %{id: observable_phenomenon.id})
    end

    test "pages through the observable phenomenons, and counts them" do
      user = fake_user!()

      observable_property = fake_observable_property!(user)

      observable_phenomenons =
        some(5, fn -> fake_observable_phenomenon!(user, observable_property) end)

      # the connection lists every category, as it is not told apart by facet yet, so the property they are of, and the seeded root it is filed under, are listed with them
      assert_connection_paging(
        user_conn(user),
        "observablePhenomenons",
        [
          ValueFlows.Observe.ObservableProperties.id(),
          observable_property.id | Enum.map(observable_phenomenons, & &1.id)
        ]
      )
    end

    test "the old observablePhenomenonPages field is gone" do
      assert_old_field_gone(
        user_conn(fake_user!()),
        "observablePhenomenons",
        "observablePhenomenonPages"
      )
    end
  end
end
