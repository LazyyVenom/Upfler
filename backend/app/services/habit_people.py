from uuid import UUID

from sqlalchemy.orm import Session
from sqlalchemy.orm.query import RowReturningQuery

from app.models.avatars import UserAvatar
from app.models.habits.user_habits import UserHabit
from app.models.users import User
from app.services.habits import get_template_or_404, shared_habit_clause
from app.services.social import display_name, viewer_relationship


def list_habit_people(db: Session, template_id: UUID, viewer_id: UUID | None) -> RowReturningQuery:
    get_template_or_404(db, template_id, viewer_id)
    you_follow, follows_you = viewer_relationship(viewer_id)
    return (
        db.query(
            User.username.label("username"),
            display_name().label("name"),
            UserAvatar.svg_data.label("avatar_url"),
            you_follow,
            follows_you,
        )
        .select_from(UserHabit)
        .join(User, User.id == UserHabit.user_id)
        .outerjoin(UserAvatar, UserAvatar.user_id == User.id)
        .filter(UserHabit.template_id == template_id, shared_habit_clause(viewer_id))
        .order_by(UserHabit.last_logged_date.desc().nullslast(), UserHabit.created_at, UserHabit.id)
    )
