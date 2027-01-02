import uuid

from tests.test_comments import comment, listed, make_post, register


def like(client, headers, comment_id):
    return client.put(f"/social/comments/{comment_id}/like", headers=headers)


def unlike(client, headers, comment_id):
    return client.delete(f"/social/comments/{comment_id}/like", headers=headers)


def like_alerts(client, headers):
    items = client.get("/notifications?size=100", headers=headers).json()["items"]
    return [item for item in items if (item["payload"] or {}).get("like")]


def test_like_and_unlike(client):
    _, owner = register(client)
    _, writer = register(client)
    _, fan = register(client)
    post_id = make_post(client, owner)
    comment_id = comment(client, writer, post_id, "so true").json()["id"]

    assert like(client, fan, comment_id).json() == {"likes_count": 1, "liked": True}
    assert like(client, fan, comment_id).json() == {"likes_count": 1, "liked": True}
    assert like(client, owner, comment_id).json()["likes_count"] == 2

    item = listed(client, post_id, fan)["items"][0]
    assert (item["likes_count"], item["liked"]) == (2, True)
    item = listed(client, post_id)["items"][0]
    assert (item["likes_count"], item["liked"]) == (2, False)

    alerts = like_alerts(client, writer)
    assert len(alerts) == 2
    assert alerts[0]["type"] == "COMMENT"
    assert alerts[0]["payload"]["post_id"] == post_id
    assert alerts[0]["payload"]["snippet"] == "so true"

    assert unlike(client, fan, comment_id).json() == {"likes_count": 1, "liked": False}
    assert unlike(client, fan, comment_id).json() == {"likes_count": 1, "liked": False}
    assert len(like_alerts(client, writer)) == 1


def test_liking_your_own_comment_sends_no_alert(client):
    _, owner = register(client)
    post_id = make_post(client, owner)
    comment_id = comment(client, owner, post_id).json()["id"]
    assert like(client, owner, comment_id).json()["likes_count"] == 1
    assert like_alerts(client, owner) == []


def test_only_comments_you_can_see(client):
    _, owner = register(client)
    _, stranger = register(client)
    post_id = make_post(client, owner, "FRIENDS")
    comment_id = comment(client, owner, post_id).json()["id"]
    assert like(client, stranger, comment_id).status_code == 404
    assert like(client, stranger, uuid.uuid4()).status_code == 404
    assert like(client, {}, comment_id).status_code == 401


def test_blocked_people_are_not_counted(client):
    _, owner = register(client)
    name, fan = register(client)
    post_id = make_post(client, owner)
    comment_id = comment(client, owner, post_id).json()["id"]
    like(client, fan, comment_id)
    assert client.post(f"/users/{name}/block", headers=owner).status_code == 204
    assert listed(client, post_id, owner)["items"][0]["likes_count"] == 0
    assert like_alerts(client, owner) == []


def test_deleting_a_liked_comment_removes_its_alerts(client):
    _, owner = register(client)
    _, fan = register(client)
    post_id = make_post(client, owner)
    comment_id = comment(client, owner, post_id).json()["id"]
    like(client, fan, comment_id)
    assert client.delete(f"/social/comments/{comment_id}", headers=owner).status_code == 204
    assert like_alerts(client, owner) == []
    assert like(client, fan, comment_id).status_code == 404
