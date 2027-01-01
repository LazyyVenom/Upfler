from collections.abc import Iterable
from uuid import UUID

from sqlalchemy import func
from sqlalchemy.orm import Session, aliased

from app.models.enums import PublishingType
from app.models.follows import Follow
from app.models.habits.habit_templates import HabitTemplate
from app.models.habits.user_habits import UserHabit
from app.models.user_interests import UserInterest
from app.models.users import User
from app.schemas.habits import HabitTemplateResponse, SuggestedHabitResponse
from app.services.blocks import not_blocked_clause
from app.services.habits import build_template_query
from app.services.visibility import active_user_clause

POPULAR_FROM = 3
SIGNAL_CAP = 3
POPULARITY_CAP = 5
FOLLOWING_WEIGHT = 3
INTEREST_WEIGHT = 4
SIMILAR_WEIGHT = 1
POPULARITY_WEIGHT = 0.3
SAME_KIND_PENALTY = 2


def _public_habit_counts(db: Session, user: User):
    return (
        db.query(UserHabit.template_id, func.count())
        .join(User, User.id == UserHabit.user_id)
        .filter(
            UserHabit.user_id != user.id,
            UserHabit.is_active.is_(True),
            UserHabit.publishing_type == PublishingType.PUBLIC,
            active_user_clause(),
            not_blocked_clause(user.id, UserHabit.user_id),
        )
        .group_by(UserHabit.template_id)
    )


def _reason(category: str, following: int, interested: bool, similar: int, popular: int):
    if following == 1:
        return "Someone you follow does this"
    if following:
        return f"{following} people you follow do this"
    if interested:
        return f"You like {category}"
    if similar:
        return "People with your habits do this"
    if popular >= POPULAR_FROM:
        return "Popular on UpFler"
    return None


def _mixed(ranked: Iterable, size: int) -> list:
    first, rest, seen = [], [], set()
    for template in ranked:
        (rest if template.category_id in seen else first).append(template)
        seen.add(template.category_id)
    return (first + rest)[:size]


def suggest_habits(db: Session, user: User, size: int) -> list[SuggestedHabitResponse]:
    mine: set[UUID] = {
        row.template_id
        for row in db.query(UserHabit.template_id).filter(UserHabit.user_id == user.id)
    }
    templates = (
        build_template_query(db, user.id)
        .filter(HabitTemplate.is_approved.is_(True), HabitTemplate.id.notin_(mine))
        .all()
    )
    interests = {
        row.category_id
        for row in db.query(UserInterest.category_id).filter(UserInterest.user_id == user.id)
    }
    my_kinds = {
        row.category_id
        for row in db.query(HabitTemplate.category_id).filter(HabitTemplate.id.in_(mine))
    }
    counts = _public_habit_counts(db, user)
    followed_ids = db.query(Follow.following_id).filter(Follow.follower_id == user.id)
    theirs = aliased(UserHabit)
    similar_ids = db.query(theirs.user_id).filter(
        theirs.template_id.in_(mine),
        theirs.is_active.is_(True),
        theirs.publishing_type == PublishingType.PUBLIC,
    )
    popular = dict(counts.all())
    following = dict(counts.filter(UserHabit.user_id.in_(followed_ids)).all())
    similar = dict(counts.filter(UserHabit.user_id.in_(similar_ids)).all()) if mine else {}

    def score(template) -> float:
        return (
            FOLLOWING_WEIGHT * min(following.get(template.id, 0), SIGNAL_CAP)
            + INTEREST_WEIGHT * (template.category_id in interests)
            + SIMILAR_WEIGHT * min(similar.get(template.id, 0), SIGNAL_CAP)
            + POPULARITY_WEIGHT * min(popular.get(template.id, 0), POPULARITY_CAP)
            - SAME_KIND_PENALTY * (template.category_id in my_kinds)
        )

    ranked = sorted(templates, key=lambda template: (-score(template), template.name))
    return [
        SuggestedHabitResponse(
            **HabitTemplateResponse.model_validate(template).model_dump(),
            reason=_reason(
                template.category_name,
                following.get(template.id, 0),
                template.category_id in interests,
                similar.get(template.id, 0),
                popular.get(template.id, 0),
            ),
        )
        for template in _mixed(ranked, size)
    ]
