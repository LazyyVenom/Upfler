import uuid

import pytest


def register(client):
    name = f"s{uuid.uuid4().hex[:8]}"
    response = client.post(
        "/auth/register",
        json={
            "email": f"{name}@example.com",
            "username": name,
            "first_name": "Sam",
            "password": "password123",
        },
    )
    assert response.status_code == 201, response.text
    return name, {"Authorization": f"Bearer {response.json()['access_token']}"}


@pytest.fixture()
def catalog(db, habit_fixtures):
    from app.models.categories import Category
    from app.models.habits.habit_templates import HabitTemplate

    made = {}
    for kind in ("Focus", "Music", "Garden"):
        category = Category(
            name=f"{kind} {uuid.uuid4().hex[:6]}", icon_id=habit_fixtures["icon"].id
        )
        db.add(category)
        db.flush()
        made[kind] = category
        for number in (1, 2):
            template = HabitTemplate(
                category_id=category.id,
                name=f"{kind} {number}",
                unit_id=habit_fixtures["unit"].id,
                is_approved=True,
            )
            db.add(template)
            db.flush()
            made[template.name] = str(template.id)
    db.commit()
    yield made
    ids = [value for value in made.values() if isinstance(value, str)]
    from app.models.habits.user_habits import UserHabit

    db.query(UserHabit).filter(UserHabit.template_id.in_(ids)).delete(synchronize_session=False)
    db.query(HabitTemplate).filter(HabitTemplate.id.in_(ids)).delete(synchronize_session=False)
    db.commit()


def take(client, headers, template_id, publishing_type="PUBLIC"):
    response = client.post(
        "/habits",
        json={
            "template_id": template_id,
            "target_value": 1,
            "publishing_type": publishing_type,
        },
        headers=headers,
    )
    assert response.status_code < 300, response.text


def suggested(client, headers, size=10):
    response = client.get(f"/habits/templates/suggested?size={size}", headers=headers)
    assert response.status_code == 200, response.text
    return response.json()


def follow(client, headers, username):
    assert client.put(f"/users/me/following/{username}", headers=headers).status_code == 200


def test_needs_sign_in(client):
    assert client.get("/habits/templates/suggested").status_code == 401


def test_habits_of_people_you_follow_come_first(client, catalog):
    _, me = register(client)
    friend, friend_headers = register(client)
    take(client, friend_headers, catalog["Music 2"])
    take(client, friend_headers, catalog["Garden 1"], "PRIVATE")
    follow(client, me, friend)

    items = suggested(client, me)
    assert items[0]["name"] == "Music 2"
    assert items[0]["reason"] == "Someone you follow does this"
    garden = next((item for item in items if item["name"] == "Garden 1"), None)
    assert garden is None or garden["reason"] is None


def test_interests_rank_and_kinds_are_mixed(client, db, catalog):
    from app.models.user_interests import UserInterest
    from app.models.users import User

    name, me = register(client)
    user = db.query(User).filter(User.username == name).one()
    db.add(UserInterest(user_id=user.id, category_id=catalog["Garden"].id))
    db.commit()

    items = suggested(client, me, 3)
    assert items[0]["name"] == "Garden 1"
    assert items[0]["reason"] == f"You like {catalog['Garden'].name}"
    assert len({item["category_id"] for item in items}) == 3


def test_your_own_habits_are_left_out_and_similar_people_count(client, catalog):
    _, me = register(client)
    _, other = register(client)
    take(client, me, catalog["Focus 1"])
    take(client, other, catalog["Focus 1"])
    take(client, other, catalog["Music 1"])

    items = suggested(client, me)
    assert "Focus 1" not in [item["name"] for item in items]
    assert items[0]["name"] == "Music 1"
    assert items[0]["reason"] == "People with your habits do this"


def test_blocked_people_do_not_count(client, catalog):
    _, me = register(client)
    name, other = register(client)
    take(client, me, catalog["Focus 1"])
    take(client, other, catalog["Focus 1"])
    take(client, other, catalog["Music 1"])
    assert client.post(f"/users/{name}/block", headers=me).status_code == 204
    assert all(item["reason"] is None for item in suggested(client, me))
