defmodule ValueFlows.Observe.Classifications do
  alias Bonfire.Classify.Categories
  import Bonfire.Common.Config, only: [repo: 0]
  use Bonfire.Common.Utils
  alias Bonfire.Common.Utils

  def one(filters, opts \\ []) do
    Categories.one(filters, opts) |> from_classification()
  end

  @doc """
  Resolves a Relay connection of the categories as observable properties or phenomenons: one query per page, plus a count only when `pageInfo.totalCount` is requested.

  TODO: categories are not told apart by facet yet (the previous paged lists did not either), so every category is listed.
  """
  def categories_connection(args, info) do
    query =
      Bonfire.Classify.Category.Queries.query(Bonfire.Classify.Category, [
        :default,
        user: Bonfire.API.GraphQL.current_user(info)
      ])

    with {:ok, connection} <-
           Bonfire.API.GraphQL.Pagination.connection_paginate_with_count(query, args, info) do
      {:ok,
       update_in(connection.edges, fn edges ->
         # one preload for the page, so `from_classification/1` finds them loaded
         nodes = repo().maybe_preload(Enum.map(edges, & &1.node), [:profile, :extra_info, :tree])

         edges
         |> Enum.zip(nodes)
         |> Enum.map(fn {edge, node} -> %{edge | node: from_classification(node)} end)
       end)}
    end
  end

  def create(user, attrs, facet, extra_info \\ nil) do
    Categories.create(
      user,
      attrs
      |> to_classification(facet)
      |> Enums.maybe_put(:extra_info, extra_info)
      # |> IO.inspect
    )
    |> from_classification()

    # |> IO.inspect
  end

  def update(user, %{id: id}, attrs, facet) do
    update(user, id, attrs, facet)
  end

  def update(user, id, attrs, facet) when is_binary(id) do
    with {:ok, obj} <- Bonfire.Classify.Categories.one(id: id, current_user: user) do
      Categories.update(user, obj, to_classification(attrs, facet))
      |> from_classification()
    end
  end

  def to_classification(attrs, facet \\ nil) do
    attrs
    |> Enums.maybe_put(:name, Map.get(attrs, :label))
    |> Enums.maybe_put(:summary, Map.get(attrs, :note))
    |> Enums.maybe_put(:facet, facet)
  end

  def from_classification({_ = ret, %{} = attrs}) do
    {ret, from_classification(attrs)}
  end

  def from_classification(%{} = attrs) do
    attrs = flatten(attrs)

    attrs
    |> Enums.maybe_put(:label, Map.get(attrs, :name))
    |> Enums.maybe_put(:note, Map.get(attrs, :summary))

    # |> IO.inspect
  end

  def from_classification(other), do: other

  def flatten(obj) do
    # IO.inspect(obj)
    obj = repo().maybe_preload(obj, [:profile, :extra_info, :tree])

    obj
    |> Map.merge(Map.get(obj, :extra_info) || %{})
    |> Map.merge(Map.get(obj, :profile, %{}))
    # a phenomenon's `formula_quantifier` is kept in the `info` of its `extra_info`, and its choice of property is the parent in the category's tree
    |> Enums.maybe_put(:formula_quantifier, e(obj, :extra_info, :info, "formula_quantifier", nil))
    |> Enums.maybe_put(:parent_category_id, e(obj, :tree, :parent_id, nil))

    # |> Map.merge(Map.get(obj, :character))
  end

  def to_ecto_struct(module, map) do
    struct(module)
    |> Ecto.Changeset.cast(
      Enums.stringify_keys(map, false),
      module.__schema__(:fields)
    )
    |> Ecto.Changeset.apply_changes()
  end

  def preload(thing, fields) do
    repo().preload(thing, fields) |> from_classification()
  end
end
