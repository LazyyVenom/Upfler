from collections.abc import Iterable
from uuid import UUID

from fastapi import HTTPException, status
from sqlalchemy import or_
from sqlalchemy.orm import Session, joinedload

from app.models.comments import PostComment
from app.models.moderation import Report, ReportTargetType
from app.models.notifications import NotificationType
from app.models.posts import Post
from app.models.users import User
from app.schemas.social.comments import CommentCreate, CommentListResponse, CommentResponse
from app.services.comment_likes import like_state
from app.services.comment_visibility import listed_comment_clause
from app.services.mentions import (
    can_view_post,
    notify_mentions,
    resolve_mentions,
    shown_mentions,
    snippet,
    visible_handles,
)
from app.services.notifications import notify, retract_for_everyone, retract_pointing_at
from app.services.post_visibility import visible_post_clause
from app.services.posts import _LevelLookup, author_info
from app.utils.mentions import extract_mentions


def _visible_post_or_404(db: Session, post_id: UUID, viewer_id: UUID | None) -> Post:
    post = db.query(Post).filter(Post.id == post_id, visible_post_clause(viewer_id)).first()
    if post is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Post not found")
    return post


def _build_responses(
    db: Session, post: Post, comments: Iterable[PostComment], viewer_id: UUID | None
) -> list[CommentResponse]:
    comments = list(comments)
    level_of = _LevelLookup(db)
    likes, liked = like_state(db, [comment.id for comment in comments], viewer_id)
    handles = visible_handles(db, (comment.mentions for comment in comments), viewer_id)
    return [
        CommentResponse(
            id=comment.id,
            post_id=comment.post_id,
            parent_id=comment.parent_id,
            content=comment.content,
            mentions=shown_mentions(comment.mentions, handles),
            created_at=comment.created_at,
            author=author_info(comment.author, level_of),
            can_delete=viewer_id is not None and viewer_id in (comment.user_id, post.user_id),
            likes_count=likes.get(comment.id, 0),
            liked=comment.id in liked,
        )
        for comment in comments
    ]


def list_comments(
    db: Session, post_id: UUID, current_user: User | None, page: int, size: int
) -> CommentListResponse:
    viewer_id = current_user.id if current_user else None
    post = _visible_post_or_404(db, post_id, viewer_id)
    query = db.query(PostComment).filter(
        PostComment.post_id == post.id, listed_comment_clause(viewer_id)
    )
    total = query.count()
    comments = (
        query.options(joinedload(PostComment.author).joinedload(User.user_avatar))
        .order_by(PostComment.created_at.asc(), PostComment.id)
        .offset((page - 1) * size)
        .limit(size)
        .all()
    )
    return CommentListResponse(items=_build_responses(db, post, comments, viewer_id), total=total)


def _reply_target(
    db: Session, post: Post, comment_id: UUID | None, viewer_id: UUID
) -> PostComment | None:
    if comment_id is None:
        return None
    target = (
        db.query(PostComment)
        .filter(
            PostComment.id == comment_id,
            PostComment.post_id == post.id,
            listed_comment_clause(viewer_id),
        )
        .with_for_update(read=True, key_share=True, of=PostComment)
        .first()
    )
    if target is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Comment not found")
    return target


def create_comment(
    db: Session, post_id: UUID, current_user: User, data: CommentCreate
) -> CommentResponse:
    post = _visible_post_or_404(db, post_id, current_user.id)
    target = _reply_target(db, post, data.parent_id, current_user.id)
    mentioned = resolve_mentions(db, extract_mentions(data.content))
    comment = PostComment(
        post_id=post.id,
        user_id=current_user.id,
        parent_id=(target.parent_id or target.id) if target else None,
        content=data.content,
        mentions=[user.username for user in mentioned],
    )
    db.add(comment)
    db.flush()
    payload = {
        "post_id": str(post.id),
        "comment_id": str(comment.id),
        "snippet": snippet(data.content),
    }
    replied_to = target.user_id if target else None
    if replied_to and can_view_post(db, post.id, replied_to):
        notify(
            db,
            replied_to,
            NotificationType.COMMENT,
            actor_id=current_user.id,
            entity_id=comment.id,
            payload={**payload, "reply": True},
        )
    if replied_to != post.user_id:
        notify(
            db,
            post.user_id,
            NotificationType.COMMENT,
            actor_id=current_user.id,
            entity_id=post.id,
            payload=payload,
            refresh=True,
        )
    notify_mentions(
        db,
        post=post,
        actor=current_user,
        users=mentioned,
        comment_id=comment.id,
        text=data.content,
        already_notified=replied_to,
    )
    db.commit()
    db.refresh(comment)
    return _build_responses(db, post, [comment], current_user.id)[0]


def delete_comment(db: Session, comment_id: UUID, current_user: User) -> None:
    row = (
        db.query(PostComment, Post.user_id)
        .join(Post, Post.id == PostComment.post_id)
        .filter(
            PostComment.id == comment_id,
            or_(PostComment.user_id == current_user.id, Post.user_id == current_user.id),
        )
        .with_for_update(of=PostComment)
        .first()
    )
    if row is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Comment not found")
    comment, post_owner_id = row
    remove_comment(db, comment, post_owner_id)
    db.commit()


def remove_comment(db: Session, comment: PostComment, post_owner_id: UUID) -> None:
    for reply in db.query(PostComment).filter(PostComment.parent_id == comment.id).all():
        remove_comment(db, reply, post_owner_id)
    db.flush()
    retract_for_everyone(db, NotificationType.MENTION, comment.id)
    retract_for_everyone(db, NotificationType.COMMENT, comment.id)
    retract_pointing_at(
        db,
        post_owner_id,
        NotificationType.COMMENT,
        comment.user_id,
        comment.post_id,
        "comment_id",
        comment.id,
    )
    db.query(Report).filter(
        Report.target_type == ReportTargetType.COMMENT, Report.target_id == comment.id
    ).delete(synchronize_session=False)
    db.delete(comment)
