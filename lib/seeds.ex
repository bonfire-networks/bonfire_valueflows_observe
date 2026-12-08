defmodule ValueFlows.Observe.Seeds do
  import Ecto.Query
  import Bonfire.Common.Config, only: [repo: 0]
  import Untangle

  alias ValueFlows.Observe.Classifications
  alias ValueFlows.Observe.ObservableProperties
  alias ValueFlows.Observe.ObservablePhenomenons

  def up(_repo) do
    debug("Seeding valueflows_observe")

    Classifications.create(
      nil,
      %{
        id: ObservableProperties.id(),
        label: "Observable Properties",
        username: ObservableProperties.facet()
      },
      "Facet"
    )

    # Classifications.create(nil, %{id: ObservablePhenomenons.id()}, "Facet")

    grant_create_to_local_users()
  end

  @doc """
  Lets local users create categories under the seeded root (a new observable property is filed under it), which nobody may do by default: the root has no creator and its preset grants only see, read and interact. Granting again changes nothing, so it also fits a root seeded earlier.
  """
  def grant_create_to_local_users() do
    root = ObservableProperties.id()

    with {:ok, acl} <-
           Bonfire.Boundaries.Acls.get_or_create_object_custom_acl(root,
             skip_boundary_check: true
           ) do
      Bonfire.Boundaries.Grants.grant(
        Bonfire.Boundaries.Circles.get_id!(:local),
        acl,
        :create,
        true,
        skip_boundary_check: true
      )
    end
  end

  def down(_repo) do
    debug("Un-seeding valueflows_observe")

    # id = ObservableProperties.id()
    # from(x in Needle.Pointer, where: x.id == ^id) |> repo().delete_all
    # Bonfire.Classify.Categories.soft_delete(ObservableProperties.facet())

    with {:ok, c} <-
           Bonfire.Classify.Categories.get(ObservableProperties.facet()) do
      Bonfire.Common.Repo.Delete.hard_delete(c)
    end

    name = ObservableProperties.facet()

    from(x in Bonfire.Data.Identity.Character, where: x.username == ^name)
    |> repo().delete_all()
  end
end
