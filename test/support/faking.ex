# # SPDX-License-Identifier: AGPL-3.0-only
defmodule ValueFlows.Observe.Test.Faking do
  @moduledoc false

  import ValueFlows.Observe.Simulate

  # import ExUnit.Assertions
  import Bonfire.API.GraphQL.Test.GraphQLAssertions
  import Bonfire.API.GraphQL.Test.GraphQLFields

  # import CommonsPub.Utils.Trendy

  import Grumble

  alias ValueFlows.Observe.Observation
  alias ValueFlows.Observe.Observations

  ## Observation
  ### Graphql fields

  def observation_subquery(options \\ []) do
    gen_subquery(:id, :observation, &observation_fields/1, options)
  end

  def observation_query(options \\ []) do
    options = Keyword.put_new(options, :id_type, :id)
    gen_query(:id, &observation_subquery/1, options)
  end

  def observation_fields(extra \\ []) do
    extra ++ ~w(id note)a
  end

  # TODO: unused since the `observations` list and the `observationsPages` field were replaced by the `observations` connection (see `fetch_connection/3`)
  # def observations_query(options \\ []) do
  #   params =
  #     [
  #       after: list_type(:cursor),
  #       before: list_type(:cursor),
  #       limit: :int
  #     ] ++ Keyword.get(options, :params, [])
  #
  #   gen_query(&observations_subquery/1, [{:params, params} | options])
  # end
  #
  # def observations_subquery(options \\ []) do
  #   args = [
  #     after: var(:after),
  #     before: var(:before),
  #     limit: var(:limit)
  #   ]
  #
  #   page_subquery(
  #     :observations_pages,
  #     &observation_fields/1,
  #     [{:args, args} | options]
  #   )
  # end

  @doc "Runs the Relay connection query for the root field `field` (a camelCase string) with the variables `first`, `after`, `last` and `before`, and returns the connection (edges and pageInfo)."
  def fetch_connection(conn, field, vars) do
    query = """
    query test($first: Int, $after: String, $last: Int, $before: String) {
      #{field}(first: $first, after: $after, last: $last, before: $before) {
        edges { cursor node { id } }
        pageInfo { startCursor endCursor hasPreviousPage hasNextPage totalCount }
      }
    }
    """

    import ExUnit.Assertions

    assert %{"data" => %{^field => connection}} =
             ValueFlows.Observe.Test.ConnHelpers.gql_post_200(conn, %{
               query: query,
               variables: vars
             })

    connection
  end

  @doc "Asserts the Relay paging of the root connection `field` for `conn`'s user, who must see exactly the items with `expected_ids` (at least 5): `first: 2` gives 2 edges, `hasNextPage` and a string `endCursor`; `after: endCursor` gives the following items without the cursor's item; `totalCount` counts all of them."
  def assert_connection_paging(conn, field, expected_ids) do
    import ExUnit.Assertions
    ids = fn connection -> Enum.map(connection["edges"], & &1["node"]["id"]) end

    all_ids = ids.(fetch_connection(conn, field, %{first: 20}))
    assert Enum.sort(all_ids) == Enum.sort(expected_ids)

    page1 = fetch_connection(conn, field, %{first: 2})
    assert [%{"cursor" => cursor}, _] = page1["edges"]
    assert is_binary(cursor)
    assert %{"hasNextPage" => true, "endCursor" => end_cursor} = page1["pageInfo"]
    assert is_binary(end_cursor)
    assert ids.(page1) == Enum.take(all_ids, 2)

    page2 = fetch_connection(conn, field, %{first: 2, after: end_cursor})
    assert ids.(page2) == Enum.slice(all_ids, 2, 2)
    refute List.last(ids.(page1)) in ids.(page2)
    assert page2["pageInfo"]["hasPreviousPage"] == true

    assert fetch_connection(conn, field, %{first: 1})["pageInfo"]["totalCount"] ==
             length(expected_ids)
  end

  @doc "Asserts that the root query field `old_field` is gone while `field` is listed (from introspection)."
  def assert_old_field_gone(conn, field, old_field) do
    import ExUnit.Assertions

    assert %{"data" => %{"__schema" => %{"queryType" => %{"fields" => fields}}}} =
             ValueFlows.Observe.Test.ConnHelpers.gql_post_200(conn, %{
               query: "{ __schema { queryType { fields { name } } } }"
             })

    names = Enum.map(fields, & &1["name"])
    assert field in names, "control: the connection field is there"
    assert "observation" in names, "control: other fields are listed"
    refute old_field in names
  end

  def create_observation_mutation(options \\ []) do
    gen_mutation(
      [observation: type!(:observation_create_params)],
      &create_observation_submutation/1,
      options
    )
  end

  def create_observation_submutation(options \\ []) do
    gen_submutation(
      [observation: var(:observation)],
      :create_observation,
      &observation_fields/1,
      options
    )
  end

  def update_observation_mutation(options \\ []) do
    gen_mutation(
      [observation: type!(:observation_update_params)],
      &update_observation_submutation/1,
      options
    )
  end

  def update_observation_submutation(options \\ []) do
    gen_submutation(
      [observation: var(:observation)],
      :update_observation,
      &observation_fields/1,
      options
    )
  end

  def delete_observation_mutation(options \\ []) do
    gen_mutation([id: type!(:id)], &delete_observation_submutation/1, options)
  end

  def delete_observation_submutation(_options \\ []) do
    field(:delete_observation, args: [id: var(:id)])
  end

  ### Observation assertion

  def assert_observation(observation) do
    assert_object(observation, :assert_observation, [id: &assert_ulid/1],
      note: &assert_binary/1

      # has_result_id: &assert_ulid/1
    )
  end

  def assert_observation(%Observation{} = observation, %{id: _} = obs2) do
    assert_observations_eq(observation, obs2)
  end

  def assert_observation(%Observation{} = observation, %{} = obs2) do
    assert_observations_eq(observation, assert_observation(obs2))
  end

  def assert_observations_eq(%Observation{} = observation, %{} = obs2) do
    assert_maps_eq(observation, obs2, :assert_observation, [:id, :note])
    obs2
  end

  ## ObservableProperties

  def observable_property_fields(extra \\ []) do
    extra ++ ~w(id label note)a
  end

  @doc """
  Same as `observable_property_fields/1`, but with the parameter being nested inside of
  another type.
  """
  def observable_property_response_fields(extra \\ []) do
    # [observable_property: observable_property_fields(extra)]
    observable_property_fields(extra)
  end

  def observable_property_subquery(options \\ []) do
    gen_subquery(
      :id,
      :observable_property,
      &observable_property_fields/1,
      options
    )
  end

  def observable_property_query(options \\ []) do
    options = Keyword.put_new(options, :id_type, :id)
    gen_query(:id, &observable_property_subquery/1, options)
  end

  # TODO: unused since the `observablePropertiesPages` field was replaced by the `observableProperties` connection (see `fetch_connection/3`)
  # def observable_properties_pages_query(options \\ []) do
  #   params =
  #     [
  #       after: list_type(:cursor),
  #       before: list_type(:cursor),
  #       limit: :int
  #     ] ++ Keyword.get(options, :params, [])
  #
  #   gen_query(&observable_properties_pages_subquery/1, [
  #     {:params, params} | options
  #   ])
  # end
  #
  # def observable_properties_pages_subquery(options \\ []) do
  #   args = [
  #     after: var(:after),
  #     before: var(:before),
  #     limit: var(:limit)
  #   ]
  #
  #   page_subquery(
  #     :observable_properties_pages,
  #     &observable_property_fields/1,
  #     [{:args, args} | options]
  #   )
  # end

  def create_observable_property_mutation(options \\ []) do
    gen_mutation(
      [observable_property: type!(:observable_property_create_params)],
      &create_observable_property_submutation/1,
      options
    )
  end

  def create_observable_property_submutation(options \\ []) do
    gen_submutation(
      [observable_property: var(:observable_property)],
      :create_observable_property,
      &observable_property_response_fields/1,
      options
    )
  end

  def update_observable_property_mutation(options \\ []) do
    gen_mutation(
      [observable_property: type!(:observable_property_update_params)],
      &update_observable_property_submutation/1,
      options
    )
  end

  def update_observable_property_submutation(options \\ []) do
    gen_submutation(
      [observable_property: var(:observable_property)],
      :update_observable_property,
      &observable_property_response_fields/1,
      options
    )
  end

  def delete_observable_property_mutation(options \\ []) do
    gen_mutation([id: type!(:id)], &delete_observable_property_submutation/1, options)
  end

  def delete_observable_property_submutation(_options \\ []) do
    field(:delete_observable_property, args: [id: var(:id)])
  end

  def assert_observable_property(%{__struct__: _type} = observable_property) do
    assert_observable_property(Map.from_struct(observable_property))
  end

  def assert_observable_property(observable_property) do
    assert_object(observable_property, :assert_observable_property, label: &assert_binary/1)
  end

  def assert_observable_property(
        %{} = observable_property,
        %{} = observable_property2
      ) do
    assert_observable_properties_eq(
      observable_property,
      assert_observable_property(observable_property2)
    )
  end

  def assert_observable_properties_eq(
        %{} = observable_property,
        %{} = observable_property2
      ) do
    assert_maps_eq(
      observable_property,
      observable_property2,
      :assert_observable_property,
      [
        :label
        # a category has neither `published_at` (being removed across Bonfire) nor `disabled_at` (commented out of its schema)
      ]
    )
  end

  ## ObservablePhenomenons

  def observable_phenomenon_fields(extra \\ []) do
    extra ++ ~w(id label note formula_quantifier)a
  end

  @doc """
  Same as `observable_phenomenon_fields/1`, but with the parameter being nested inside of
  another type.
  """
  def observable_phenomenon_response_fields(extra \\ []) do
    # [observable_phenomenon: observable_phenomenon_fields(extra)]
    observable_phenomenon_fields(extra)
  end

  def observable_phenomenon_subquery(options \\ []) do
    gen_subquery(
      :id,
      :observable_phenomenon,
      &observable_phenomenon_fields/1,
      options
    )
  end

  def observable_phenomenon_query(options \\ []) do
    options = Keyword.put_new(options, :id_type, :id)
    gen_query(:id, &observable_phenomenon_subquery/1, options)
  end

  # TODO: unused since the `observablePhenomenonPages` field was replaced by the `observablePhenomenons` connection (see `fetch_connection/3`)
  # def observable_phenomenon_pages_query(options \\ []) do
  #   params =
  #     [
  #       after: list_type(:cursor),
  #       before: list_type(:cursor),
  #       limit: :int
  #     ] ++ Keyword.get(options, :params, [])
  #
  #   gen_query(&observable_phenomenon_pages_subquery/1, [
  #     {:params, params} | options
  #   ])
  # end
  #
  # def observable_phenomenon_pages_subquery(options \\ []) do
  #   args = [
  #     after: var(:after),
  #     before: var(:before),
  #     limit: var(:limit)
  #   ]
  #
  #   page_subquery(
  #     :observable_phenomenon_pages,
  #     &observable_phenomenon_fields/1,
  #     [{:args, args} | options]
  #   )
  # end

  def create_observable_phenomenon_mutation(options \\ []) do
    gen_mutation(
      [observable_phenomenon: type!(:observable_phenomenon_create_params)],
      &create_observable_phenomenon_submutation/1,
      options
    )
  end

  def create_observable_phenomenon_submutation(options \\ []) do
    gen_submutation(
      [observable_phenomenon: var(:observable_phenomenon)],
      :create_observable_phenomenon,
      &observable_phenomenon_response_fields/1,
      options
    )
  end

  def create_observable_phenomenon_with_property_mutation(options \\ []) do
    gen_mutation(
      [
        observable_phenomenon: type!(:observable_phenomenon_create_params),
        choice_of: type!(:id)
      ],
      &create_observable_phenomenon_with_property_submutation/1,
      options
    )
  end

  def create_observable_phenomenon_with_property_submutation(options \\ []) do
    gen_submutation(
      [
        observable_phenomenon: var(:observable_phenomenon),
        choice_of: var(:choice_of)
      ],
      :create_observable_phenomenon,
      &observable_phenomenon_response_fields/1,
      options
    )
  end

  def update_observable_phenomenon_mutation(options \\ []) do
    gen_mutation(
      [observable_phenomenon: type!(:observable_phenomenon_update_params)],
      &update_observable_phenomenon_submutation/1,
      options
    )
  end

  def update_observable_phenomenon_submutation(options \\ []) do
    gen_submutation(
      [observable_phenomenon: var(:observable_phenomenon)],
      :update_observable_phenomenon,
      &observable_phenomenon_response_fields/1,
      options
    )
  end

  def delete_observable_phenomenon_mutation(options \\ []) do
    gen_mutation([id: type!(:id)], &delete_observable_phenomenon_submutation/1, options)
  end

  def delete_observable_phenomenon_submutation(_options \\ []) do
    field(:delete_observable_phenomenon, args: [id: var(:id)])
  end

  def assert_observable_phenomenon(%{__struct__: _type} = observable_phenomenon) do
    assert_observable_phenomenon(Map.from_struct(observable_phenomenon))
  end

  def assert_observable_phenomenon(observable_phenomenon) do
    assert_object(observable_phenomenon, :assert_observable_phenomenon, label: &assert_binary/1)
  end

  def assert_observable_phenomenon(
        %{} = observable_phenomenon,
        %{} = observable_phenomenon2
      ) do
    assert_observable_phenomenons_eq(
      observable_phenomenon,
      assert_observable_phenomenon(observable_phenomenon2)
    )
  end

  def assert_observable_phenomenons_eq(
        %{} = observable_phenomenon,
        %{} = observable_phenomenon2
      ) do
    assert_maps_eq(
      observable_phenomenon,
      observable_phenomenon2,
      :assert_observable_phenomenon,
      [
        :label,
        :formula_quantifier
        # a category has neither `published_at` (being removed across Bonfire) nor `disabled_at` (commented out of its schema)
      ]
    )
  end
end
