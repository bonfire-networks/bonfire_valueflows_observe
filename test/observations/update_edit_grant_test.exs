defmodule ValueFlows.Observe.UpdateEditGrantTest do
  @moduledoc """
  The GraphQL `updateObservation` mutation checks the `:edit` verb: someone granted `:edit` on the observation may update it without being its creator, someone with no grant may not, and the creator always may.
  """
  use ValueFlows.Observe.DataCase, async: true
  import ValueFlows.Observe.Simulate
  import ValueFlows.Observe.Test.Faking
  alias ValueFlows.Observe.Observations

  setup do
    owner = fake_user!()
    {:ok, owner: owner, other: fake_user!(), observation: fake_observation!(owner)}
  end

  defp vars(observation, note), do: %{observation: %{"id" => observation.id, "note" => note}}

  test "someone granted :edit may update it", %{other: other, observation: observation} do
    grants =
      Bonfire.Boundaries.Controlleds.grant_role(other.id, observation, :edit,
        skip_boundary_check: true
      )

    assert [_ | _] = grants
    assert Enum.all?(grants, &match?({:ok, _}, &1))

    assert grumble_post_key(
             update_observation_mutation(),
             user_conn(other),
             :update_observation,
             vars(observation, "edited by grantee")
           )

    assert {:ok, %{note: "edited by grantee"}} = Observations.one(id: observation.id)
  end

  test "someone with no grant is refused", %{other: other, observation: observation} do
    assert [_ | _] =
             grumble_post_errors(
               update_observation_mutation(),
               user_conn(other),
               vars(observation, "nope")
             )

    assert {:ok, %{note: note}} = Observations.one(id: observation.id)
    assert note != "nope"
  end

  test "the creator may (control)", %{owner: owner, observation: observation} do
    assert grumble_post_key(
             update_observation_mutation(),
             user_conn(owner),
             :update_observation,
             vars(observation, "by owner")
           )

    assert {:ok, %{note: "by owner"}} = Observations.one(id: observation.id)
  end
end
