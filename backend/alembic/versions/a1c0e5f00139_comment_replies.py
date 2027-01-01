"""comment_replies

Revision ID: a1c0e5f00139
Revises: a1c0e5f00138
Create Date: 2027-01-01 17:00:00.000000

"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "a1c0e5f00139"
down_revision: str | Sequence[str] | None = "a1c0e5f00138"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column("post_comments", sa.Column("parent_id", sa.Uuid(), nullable=True))
    op.create_foreign_key(
        "post_comments_parent_id_fkey",
        "post_comments",
        "post_comments",
        ["parent_id"],
        ["id"],
        ondelete="CASCADE",
    )
    op.create_index("ix_post_comments_parent_id", "post_comments", ["parent_id"])


def downgrade() -> None:
    op.drop_index("ix_post_comments_parent_id", table_name="post_comments")
    op.drop_constraint("post_comments_parent_id_fkey", "post_comments", type_="foreignkey")
    op.drop_column("post_comments", "parent_id")
