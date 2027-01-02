from datetime import datetime
from typing import Annotated
from uuid import UUID

from pydantic import BaseModel, StringConstraints

from app.schemas.social.author import AuthorInfo

COMMENT_MAX_LENGTH = 2000


class CommentCreate(BaseModel):
    content: Annotated[
        str, StringConstraints(strip_whitespace=True, min_length=1, max_length=COMMENT_MAX_LENGTH)
    ]
    parent_id: UUID | None = None


class CommentResponse(BaseModel):
    id: UUID
    post_id: UUID
    parent_id: UUID | None = None
    content: str
    mentions: list[str] = []
    created_at: datetime
    author: AuthorInfo
    can_delete: bool = False
    likes_count: int = 0
    liked: bool = False


class CommentLikeResponse(BaseModel):
    likes_count: int
    liked: bool


class CommentListResponse(BaseModel):
    items: list[CommentResponse]
    total: int
