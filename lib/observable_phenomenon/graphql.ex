# SPDX-License-Identifier: AGPL-3.0-only
if Code.ensure_loaded?(Bonfire.API.GraphQL) do
  defmodule ValueFlows.Observe.ObservablePhenomenonsGraphQL do
    alias Bonfire.API.GraphQL

    import Untangle

    # resolvers

    def create_observable_phenomenon(
          %{observable_phenomenon: %{choice_of: choice_of} = params},
          info
        ) do
      with {:ok, user} <- GraphQL.current_user_or_not_logged_in(info),
           {:ok, observable_property} <-
             ValueFlows.Observe.ObservablePropertiesGraphQL.observable_property(
               %{id: choice_of},
               info
             ) do
        ValueFlows.Observe.ObservablePhenomenons.create(
          user,
          observable_property,
          params
        )
      end
    end

    def update_observable_phenomenon(
          %{observable_phenomenon: %{id: id} = params},
          info
        ) do
      with {:ok, user} <- GraphQL.current_user_or_not_logged_in(info) do
        ValueFlows.Observe.ObservablePhenomenons.update(user, id, params)
      end
    end

    def delete_observable_phenomenon(%{id: id}, info) do
      with {:ok, user} <- GraphQL.current_user_or_not_logged_in(info),
           {:ok, observable_phenomenon} <-
             Bonfire.Classify.Categories.one(id: id, current_user: user),
           # `soft_delete/2` checks that the user may update the category
           {:ok, _} <-
             Bonfire.Classify.Categories.soft_delete(observable_phenomenon, user) do
        {:ok, true}
      end
    end

    # TODO: unused since the `observablePhenomenonPages` field was replaced by the `observablePhenomenons` connection
    # def observable_phenomenons(page_opts, info) do
    #   # TODO: query ONLY catagories with facet==ObservablePhenomenon
    #   pages =
    #     if Bonfire.Common.Extend.module_enabled?(Bonfire.Classify.GraphQL.CategoryResolver) do
    #       with {:ok, pages} <-
    #              Bonfire.Classify.GraphQL.CategoryResolver.categories(
    #                Map.put(
    #                  page_opts,
    #                  :facet,
    #                  ValueFlows.Observe.ObservablePhenomenons.facet()
    #                ),
    #                info
    #              ) do
    #         items =
    #           Enum.map(
    #             pages.edges,
    #             &(&1
    #               |> ValueFlows.Observe.Classifications.from_classification())
    #           )
    #
    #         %{pages | edges: items}
    #       end
    #     else
    #       %{
    #         edges: [],
    #         page_info: nil,
    #         total_count: 0
    #       }
    #     end
    #
    #   {:ok, pages}
    # end

    # without pagination
    # def all_observable_phenomenons(%{}, info) do
    #   {:ok, Bonfire.Classify.Categories.list()}
    # end

    def get(%{id: id}, _info) do
      ValueFlows.Observe.ObservablePhenomenons.one(id: id)
    end

    def formula_quantifier_edge(%{formula_quantifier: num} = _thing, _, _)
        when not is_nil(num) do
      {:ok, num}
    end

    def formula_quantifier_edge(thing, _, _) do
      {:ok, nil}
    end

    def choice_of_edge(%{parent_category: %{id: _} = choice_of} = _thing, _, _) do
      {:ok, ValueFlows.Observe.Classifications.from_classification(choice_of)}
    end

    def choice_of_edge(%{parent_category_id: id} = _thing, _, _)
        when is_binary(id) do
      ValueFlows.Observe.ObservableProperties.one(id: id)
    end

    def choice_of_edge(%{"choice_of" => id} = _thing, _, _)
        when is_binary(id) do
      # deprecated
      ValueFlows.Observe.ObservableProperties.one(id: id)
    end

    def choice_of_edge(thing, _, _) do
      {:ok, nil}
    end
  end
end
