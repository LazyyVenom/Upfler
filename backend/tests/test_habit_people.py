import uuid

from tests.test_habit_suggestions import catalog, follow, register, take

__all__ = ["catalog"]


def people(client, template_id, headers=None):
    response = client.get(f"/habits/templates/{template_id}/people", headers=headers)
    assert response.status_code == 200, response.text
    return response.json()


def count(client, template_id, headers=None):
    response = client.get(f"/habits/templates/{template_id}", headers=headers)
    assert response.status_code == 200, response.text
    return response.json()["people_count"]


def test_counts_and_lists_only_public_habits_of_others(client, catalog):
    habit = catalog["Music 1"]
    me_name, me = register(client)
    public, public_headers = register(client)
    _, private_headers = register(client)
    _, friends_headers = register(client)
    take(client, me, habit)
    take(client, public_headers, habit)
    take(client, private_headers, habit, "PRIVATE")
    take(client, friends_headers, habit, "FRIENDS")
    follow(client, me, public)

    assert count(client, habit, me) == 1
    listed = people(client, habit, me)
    assert listed["total"] == 1
    assert listed["items"][0]["username"] == public
    assert listed["items"][0]["you_follow"] is True
    assert count(client, catalog["Music 2"], me) == 0

    assert count(client, habit) == 2
    assert {item["username"] for item in people(client, habit)["items"]} == {me_name, public}


def test_blocked_people_are_left_out(client, catalog):
    habit = catalog["Music 1"]
    _, me = register(client)
    other, other_headers = register(client)
    take(client, other_headers, habit)
    assert client.post(f"/users/{other}/block", headers=me).status_code == 204
    assert count(client, habit, me) == 0
    assert people(client, habit, me)["items"] == []


def test_lists_carry_the_count(client, catalog):
    _, me = register(client)
    _, other = register(client)
    take(client, other, catalog["Garden 1"])
    found = client.get(
        "/habits/templates", params={"category_id": str(catalog["Garden"].id)}, headers=me
    ).json()["items"]
    assert {item["name"]: item["people_count"] for item in found} == {"Garden 1": 1, "Garden 2": 0}


def test_unknown_habit_is_missing(client):
    assert client.get(f"/habits/templates/{uuid.uuid4()}/people").status_code == 404
