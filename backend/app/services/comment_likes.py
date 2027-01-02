from uuid import UUID

from fastapi import HTTPException, status
from sqlalchemy import func
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.orm import Session

from app.models.comments import CommentLike, PostComment
from app.models.notifications import NotificationType
from app.models.posts import Post
from app.models.users import User
from app.schemas.social.comments import CommentLikeResponse
from app.services.blocks import not_blocked_clause
from app.services.comment_visibility import listed_comment_clause
from app.services.mentions import can_view_post, snippet
from app.services.notifications import notify, retract
from app.services.post_visibility import visible_post_clause
from app.services.visibility import active_user_clause


def like_state(
    db: Session, comment_ids: list[UUID], viewer_id: UUID | None
) -> tuple[dict[UUID, int], set[UUID]]:
    if not comment_ids:
        return {}, set()
    counts = dict(
        db.query(CommentLike.comment_id, func.count())
        .join(User, User.id == CommentLike.user_id)
        .filter(
            CommentLike.comment_id.in_(comment_ids),
            active_user_clause(),
            not_blocked_clause(viewer_id, CommentLike.user_id),
        )
        .group_by(CommentLike.comment_id)
        .all()
    )
    if viewer_id is None:
        return counts, set()
    mine = db.query(CommentLike.comment_id).filter(
        CommentLike.comment_id.in_(comment_ids), CommentLike.user_id == viewer_id
    )
    return counts, {row.comment_id for row in mine}


def set_like(db: Session, comment_id: UUID, user: User, liked: bool) -> CommentLikeResponse:
    comment = (
        db.query(PostComment)
        .join(Post, Post.id == PostComment.post_id)
        .filter(
            PostComment.id == comment_id,
            visible_post_clause(user.id),
            listed_comment_clause(user.id),
        )
        .with_for_update(read=True, key_share=True, of=PostComment)
        .first()
    )
    if comment is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Comment not found")
    if liked:
        added = db.execute(
            insert(CommentLike)
            .values(comment_id=comment.id, user_id=user.id)
            .on_conflict_do_nothing()
        ).rowcount
        if added and can_view_post(db, comment.post_id, comment.user_id):
            notify(
                db,
                comment.user_id,
                NotificationType.COMMENT,
                actor_id=user.id,
                entity_id=comment.id,
                payload={
                    "post_id": str(comment.post_id),
                    "comment_id": str(comment.id),
                    "snippet": snippet(comment.content),
                    "like": True,
                },
            )
    else:
        db.query(CommentLike).filter(
            CommentLike.comment_id == comment.id, CommentLike.user_id == user.id
        ).delete(synchronize_session=False)
        retract(db, comment.user_id, NotificationType.COMMENT, user.id, comment.id)
    counts, mine = like_state(db, [comment.id], user.id)
    db.commit()
    return CommentLikeResponse(likes_count=counts.get(comment_id, 0), liked=comment_id in mine)
